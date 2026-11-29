# SPDX-License-Identifier: GPL-3.0-or-later
# Sourced by quizgate; not run on its own.

# Checks the installation before a question is asked: every part present, unchanged since install,
# owned by root and not writable by group or others
verify_install() {
  local sums="$lib_dir/SHA256SUMS" bad extra=()
  [ -f "$sums" ] || { echo "quizgate: $sums is missing" >&2; return 1; }
  [ -x "$real_git" ] || { echo "quizgate: real git not found ($real_git)" >&2; return 1; }
  sha256sum --quiet --status -c "$sums" 2>/dev/null || { echo "quizgate: installed files have changed" >&2; return 1; }
  # The question file is optional; when it exists, it and its folder must be owned by root too
  [ -e "$qfile" ] && extra=("${qfile%/*}" "$qfile")
  bad=$(find "$sums" "$lib_dir" "$lib_dir"/*.sh /usr/local/bin/quizgate /usr/local/bin /usr/bin/git "$real_git" /usr/bin "${extra[@]}" \
          -maxdepth 0 \( ! -user 0 -o -perm /022 \) -print 2>&1) || bad="${bad:-find failed}"
  [ -z "$bad" ] || { echo "quizgate: not owned by root or writable by others: $bad" >&2; return 1; }
}
