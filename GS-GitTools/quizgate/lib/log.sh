# SPDX-License-Identifier: GPL-3.0-or-later
# Sourced by quizgate; not run on its own.

# Reads a process's command line into REPLY: separators, newlines and tabs become spaces, at most 200 characters
proc_cmd() {
  local parts=()
  REPLY=""
  [ -r "/proc/$1/cmdline" ] || return
  mapfile -d '' parts < "/proc/$1/cmdline"
  REPLY="${parts[*]}"
  REPLY="${REPLY//[$'\n\t']/ }"
  REPLY="${REPLY:0:200}"
}

# Logs every git call with the calling process to the system journal (read with: journalctl -t quizgate)
log_call() {
  local stat="" gp p_cmd gp_cmd line
  read -r stat < "/proc/$PPID/stat" 2>/dev/null
  stat="${stat##*) }"            # skip the process id and name; the name may contain spaces
  gp="${stat#* }"; gp="${gp%% *}"
  proc_cmd "$PPID"; p_cmd="$REPLY"
  proc_cmd "$gp";   gp_cmd="$REPLY"
  printf -v line 'ppid=%s\tdestructive=%s\tcwd=%s\targs=%s\tparent=%s\tgrandparent=%s' \
    "$PPID" "$1" "${PWD//[$'\n\t']/ }" "${2//[$'\n\t']/ }" "$p_cmd" "$gp_cmd"
  logger -t quizgate -- "$line" 2>/dev/null
}
