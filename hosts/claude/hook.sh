#!/bin/bash
# Claude Code UserPromptSubmit hook: names a session that has no title yet. Sessions that already have a title,
# because this hook or the user named them, are left alone, unless the prompt asks for a rename with /babyname or
# agent baby name: then it names the session again after the text that follows and asks the model only to confirm.
# It never fails the prompt: on any error it prints nothing and exits 0.
set -uo pipefail

IFS= read -r -d '' input
# A rename request starts the prompt, in any case; lib/rename checks it exactly.
phrase='[Aa][Gg][Ee][Nn][Tt][[:space:]]+[Bb][Aa][Bb][Yy][[:space:]]+[Nn][Aa][Mm][Ee]'
request="\"prompt\"[[:space:]]*:[[:space:]]*\"[[:space:]]*(/[Bb][Aa][Bb][Yy][Nn][Aa][Mm][Ee]|$phrase)[^[:alnum:]]"
action=""
[[ ! "$input" =~ $request ]] || action=rename
# Every prompt after the first has a title, so it stops here without running anything. A quote inside a JSON string
# is escaped, so a prompt cannot look like a title.
titled='"session_title"[[:space:]]*:[[:space:]]*"[^"]'
[[ -n "$action" || ! "$input" =~ $titled ]] || exit 0

script="${BASH_SOURCE[0]}"
# Git Bash on Windows may be given a path such as C:\plugins\hook.sh, which readlink and dirname cannot take apart.
command -v cygpath >/dev/null && script="$(cygpath -u "$script")"
root="$(cd "$(dirname "$(readlink -f "$script")")/../.." && pwd)"
# shellcheck source=lib/json
source "$root/lib/json"
# shellcheck source=lib/rename
source "$root/lib/rename"

# Prints additionalContext for the model.
reply() {
  printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit"%s,"additionalContext":%s}}\n' "$1" \
    "$(json_string "$2")"
}

rename() {
  local prompt="" cwd="" title context
  json_read prompt cwd <<<"$input" 2>/dev/null || return 0
  rename_requested "$prompt" || {
    main
    return 0
  }
  if [[ -z "$rename_hint" ]]; then
    reply "" "$(rename_usage)"
    return 0
  fi
  title="$(printf '{"prompt":%s,"cwd":%s}' "$(json_string "$rename_hint")" "$(json_string "$cwd")" |
    "$root/bin/agent-baby-names" --host claude 2>/dev/null)"
  [[ -n "$title" ]] || return 0
  # Claude Code ignores sessionTitle when a hook blocks the prompt, so the model confirms the rename instead.
  context="agent-baby-names renamed this session to \"$title\" at the user's request."
  context+=" Reply only \"Renamed the session to $title.\" and do nothing else."
  reply ",\"sessionTitle\":$(json_string "$title")" "$context"
}

main() {
  local title
  title="$(json_value session_title <<<"$input" 2>/dev/null)" && [[ -z "$title" ]] || return 0
  title="$("$root/bin/agent-baby-names" --host claude <<<"$input" 2>/dev/null)"
  [[ -n "$title" ]] || return 0
  printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","sessionTitle":%s}}\n' "$(json_string "$title")"
}

case "$action" in
  rename) rename ;;
  *) main ;;
esac
exit 0
