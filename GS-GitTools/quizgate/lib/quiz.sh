# SPDX-License-Identifier: GPL-3.0-or-later
# Sourced by quizgate; not run on its own.

normalize() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

# Load custom questions
load_questions() {
  custom_q=()
  custom_a=()
  if [ -f "$qfile" ]; then
    while IFS= read -r line || [ -n "$line" ]; do
      case "$line" in ''|\#*) continue ;; esac
      case "$line" in *'|'*) ;; *) continue ;; esac
      custom_q+=("${line%%|*}")
      custom_a+=("${line#*|}")
    done < "$qfile"
  fi
}

# Creates a simple question; sets the variables q and a
make_question() {
  if [ ${#custom_q[@]} -gt 0 ] && [ $(( RANDOM % 2 )) -eq 0 ]; then
    local i=$(( RANDOM % ${#custom_q[@]} ))
    q="${custom_q[$i]}"
    a="${custom_a[$i]}"
    return
  fi
  local x=$(( RANDOM % 9 + 1 )) y=$(( RANDOM % 9 + 1 ))
  q="What is $x + $y?"
  a=$(( x + y ))
}

# Makes text safe for the popup: zenity reads backslash escapes and Pango markup
escape_text() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'
}

# Asks the questions; exits when an answer is wrong, cancelled or timed out
ask_questions() {
  safe_cmd=$(escape_text "$cmd_text")

  for (( n = 1; n <= count; n++ )); do
    make_question
    safe_q=$(escape_text "$q")
    answer=$(zenity --entry --title="$title" --width=480 --timeout="$timeout" \
      --text="Command:\n<tt>$safe_cmd</tt>\n\n$safe_q" 2>/dev/null) || {
      echo "quizgate: cancelled or timed out" >&2
      exit 1
    }
    ok=0
    IFS=';' read -r -a accepted <<< "$a"
    for acc in "${accepted[@]}"; do
      if [ "$(normalize "$answer")" = "$(normalize "$acc")" ]; then ok=1; break; fi
    done
    if [ $ok -ne 1 ]; then
      zenity --error --title="$title" --width=360 --text="Wrong answer. The command is not run." 2>/dev/null
      echo "quizgate: wrong answer — the command is not run" >&2
      exit 1
    fi
  done
}
