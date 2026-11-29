# SPDX-License-Identifier: GPL-3.0-or-later
# Sourced by quizgate; not run on its own.

# Decides whether a git call is destructive; sets the variable destructive (0/1)
classify_git() {
  local args=("$@") i=0 a
  while [ $i -lt ${#args[@]} ]; do
    case "${args[$i]}" in
      -C|-c|--git-dir|--work-tree|--namespace|--exec-path|--super-prefix|--config-env) i=$(( i + 2 )) ;;
      -*) i=$(( i + 1 )) ;;
      *) break ;;
    esac
  done
  local sub="${args[$i]:-}"
  local rest=("${args[@]:$(( i + 1 ))}")

  has_arg() {
    local x p
    for x in "${rest[@]}"; do
      for p in "$@"; do
        case "$x" in $p) return 0 ;; esac
      done
    done
    return 1
  }

  destructive=0
  case "$sub" in
    ''|status|log|show|diff|blame|grep|shortlog|describe|whatchanged|cherry|range-diff|\
    ls-files|ls-tree|ls-remote|cat-file|rev-parse|rev-list|for-each-ref|show-ref|\
    show-branch|merge-base|name-rev|diff-tree|diff-index|diff-files|check-ignore|\
    check-attr|check-mailmap|check-ref-format|count-objects|verify-commit|verify-tag|\
    fsck|var|help|version|fetch|credential|format-patch|archive|add)
      ;;
    symbolic-ref)
      local n=0
      for a in "${rest[@]}"; do case "$a" in -*) ;; *) n=$(( n + 1 )) ;; esac; done
      [ $n -ge 2 ] && destructive=1 ;;
    update-ref)
      # The VS Code agent's checkpoints (refs/agents/*) touch neither branches nor working files
      destructive=1
      local r
      for r in "${rest[@]}"; do
        case "$r" in -*) ;; refs/agents/*) destructive=0; break ;; *) break ;; esac
      done ;;
    checkout)
      # Passes only when it cannot throw away changes: it creates a branch with -b/--orphan,
      # names nothing (as in "checkout -"), or names exactly one thing the real git confirms is a commit
      destructive=1
      if ! has_arg '-f' '--force' '-B' '--' '.' '-p' '--patch' '--ours' '--theirs' \
                   '-m' '--merge' '--pathspec-from-file*'; then
        local names=()
        for a in "${rest[@]}"; do case "$a" in -*) ;; *) names+=("$a") ;; esac; done
        if has_arg '-b' '--orphan' || [ ${#names[@]} -eq 0 ]; then
          destructive=0
        elif [ ${#names[@]} -eq 1 ] && "$real_git" "${args[@]:0:$i}" rev-parse --verify --quiet "${names[0]}^{commit}" >/dev/null 2>&1; then
          destructive=0
        fi
      fi ;;
    switch)
      has_arg '-f' '--force' '--discard-changes' '-C' '--force-create' && destructive=1 ;;
    branch)
      has_arg '-d' '-D' '--delete' '-m' '-M' '--move' '-c' '-C' '--copy' '-f' '--force' \
              '--set-upstream-to*' '-u' '--unset-upstream' && destructive=1
      # A name only creates a branch when no listing option is given
      has_arg '-l' '--list' '-a' '--all' '-r' '--remotes' '--contains*' '--no-contains*' \
              '--merged*' '--no-merged*' '--points-at*' '--show-current' || {
        for a in "${rest[@]}"; do case "$a" in -*) ;; *) destructive=1 ;; esac; done
      } ;;
    tag)
      has_arg '-l' '--list' '-n*' '--contains*' '--points-at*' || {
        [ ${#rest[@]} -gt 0 ] && destructive=1
      } ;;
    stash)
      case "${rest[0]:-push}" in list|show) ;; *) destructive=1 ;; esac ;;
    config)
      # The newer form names the action first: git config get|list|set|unset|...
      case "${rest[0]:-}" in
        get|list) ;;
        set|unset|rename-section|remove-section|edit) destructive=1 ;;
        *)
          has_arg '--get*' '-l' '--list' '--show-origin' '--show-scope' || {
            [ ${#rest[@]} -ge 2 ] && destructive=1
            has_arg '--unset*' '--remove-section' '--rename-section' '--replace-all' '--add' '-e' '--edit' && destructive=1
          } ;;
      esac ;;
    remote)
      case "${rest[0]:-}" in add|remove|rm|rename|set-url|set-head|set-branches|prune) destructive=1 ;; esac ;;
    worktree)
      case "${rest[0]:-}" in remove|prune|move) destructive=1 ;; esac ;;
    reflog)
      case "${rest[0]:-}" in expire|delete) destructive=1 ;; esac ;;
    notes)
      case "${rest[0]:-}" in add|append|copy|edit|merge|remove|prune) destructive=1 ;; esac ;;
    submodule)
      case "${rest[0]:-}" in deinit|update|sync|add|absorbgitdirs) destructive=1 ;; esac ;;
    *)
      destructive=1
      # An alias is looked up one level and classified as the command it stands for;
      # an alias starting with ! runs a shell command and is always asked about
      local alias words
      alias=$("$real_git" "${args[@]:0:$i}" config --get "alias.$sub" 2>/dev/null)
      if [ -n "$alias" ] && [ "${alias:0:1}" != '!' ] && [ "${in_alias:-0}" -eq 0 ]; then
        read -r -a words <<< "$alias"
        in_alias=1 classify_git "${args[@]:0:$i}" "${words[@]}" "${rest[@]}"
      fi ;;
  esac
}
