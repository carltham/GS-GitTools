#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# install.sh — installs, uninstalls or verifies quizgate, the git gate.
#
# Usage:
#   sudo ./install.sh install     install the gate
#   sudo ./install.sh uninstall   remove the gate and put the real git back
#   ./install.sh verify           check the installation (no sudo needed)

set -u

src="$(cd "$(dirname "$0")" && pwd)"
wrapper="/usr/bin/git"
real_git="/usr/bin/handleGitVersions"
bin="/usr/local/bin/quizgate"
lib_dir="/usr/local/lib/quizgate"
qdir="/etc/quizgate"
qfile="$qdir/questions.txt"
md5s="/var/lib/dpkg/info/git.md5sums"

die() { echo "install.sh: $*" >&2; exit 1; }
need_root() { [ "$(id -u)" -eq 0 ] || die "run with sudo"; }
# The gate is installed when dpkg has diverted the real git to $real_git
is_installed() { [ "$(dpkg-divert --truename "$wrapper" 2>/dev/null)" = "$real_git" ]; }

ok()  { echo "OK    $*"; }
bad() { echo "FAIL  $*"; fail=1; }

do_verify() {
  local sum
  fail=0
  if [ -r "$lib_dir/verify.sh" ]; then
    source "$lib_dir/verify.sh"
    if verify_install; then ok "parts present, unchanged and owned by root"; else bad "parts present, unchanged and owned by root"; fi
  else
    bad "$lib_dir/verify.sh is missing"
  fi
  if is_installed; then ok "real git diverted to $real_git"; else bad "real git is not diverted to $real_git"; fi
  sum=$(awk '$2 == "usr/bin/git" { print $1 }' "$md5s" 2>/dev/null)
  if [ -n "$sum" ] && [ "$(md5sum "$real_git" 2>/dev/null | cut -d' ' -f1)" = "$sum" ]; then
    ok "real git matches the git package"
  else
    bad "real git does not match the git package"
  fi
  if "$wrapper" --version >/dev/null 2>&1; then ok "git --version works"; else bad "git --version fails"; fi
  return $fail
}

do_install() {
  local t
  need_root
  for t in dpkg-divert zenity sha256sum logger; do
    command -v "$t" >/dev/null || die "$t is missing"
  done
  [ /bin -ef /usr/bin ] || die "/bin is not /usr/bin here; quizgate expects /bin/handleGitVersions to be $real_git"
  is_installed && die "quizgate is already installed"
  [ -f "$wrapper" ] || die "$wrapper not found"
  grep -q 'quizgate --git' "$wrapper" 2>/dev/null && die "$wrapper is already a quizgate wrapper (installed by hand?)"

  # The gate goes in before git is moved
  install -o root -g root -m 755 "$src/quizgate" "$bin"
  install -d -o root -g root -m 755 "$lib_dir"
  install -o root -g root -m 644 "$src"/lib/*.sh "$lib_dir/"

  dpkg-divert --local --add --rename --divert "$real_git" "$wrapper" >/dev/null || {
    rm -f "$bin"; rm -rf "$lib_dir"
    die "dpkg-divert failed; nothing is installed"
  }
  install -o root -g root -m 755 "$src/bin/git" "$wrapper"

  sha256sum "$wrapper" "$bin" "$lib_dir"/*.sh > "$lib_dir/SHA256SUMS"
  chown root:root "$lib_dir/SHA256SUMS"; chmod 644 "$lib_dir/SHA256SUMS"

  if [ ! -e "$qfile" ]; then
    install -d -o root -g root -m 755 "$qdir"
    install -o root -g root -m 644 "$src/questions.txt" "$qfile"
  fi

  if do_verify; then
    echo "quizgate is installed"
  else
    echo "install.sh: verification failed — undoing the installation" >&2
    do_uninstall
    exit 1
  fi
}

do_uninstall() {
  need_root
  is_installed || die "quizgate is not installed"
  if [ -e "$wrapper" ]; then
    grep -q 'quizgate --git' "$wrapper" || die "$wrapper is not the quizgate wrapper; nothing removed"
    rm -f "$wrapper"
  fi
  dpkg-divert --local --remove --rename --divert "$real_git" "$wrapper" >/dev/null || die "dpkg-divert --remove failed"
  rm -f "$bin"
  rm -rf "$lib_dir"
  # $qdir is left alone, so the questions survive a reinstall
  "$wrapper" --version >/dev/null 2>&1 || die "git --version fails after uninstall"
  echo "quizgate is uninstalled; $("$wrapper" --version)"
}

case "${1:-}" in
  install)   do_install ;;
  uninstall) do_uninstall ;;
  verify)    do_verify; exit $? ;;
  *)         sed -n '3,8p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
