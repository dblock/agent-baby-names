#!/bin/bash
# Claude Code UserPromptSubmit hook: names a session that has no title yet. Sessions that already have a title,
# because this hook or the user named them, are left alone. It never fails the prompt: on any error it prints
# nothing and exits 0.
set -uo pipefail

IFS= read -r -d '' input
# Every prompt after the first has a title, so it stops here without running anything. A quote inside a JSON string
# is escaped, so a prompt cannot look like a title.
titled='"session_title"[[:space:]]*:[[:space:]]*"[^"]'
[[ ! "$input" =~ $titled ]] || exit 0

script="${BASH_SOURCE[0]}"
# Git Bash on Windows may be given a path such as C:\plugins\hook.sh, which readlink and dirname cannot take apart.
command -v cygpath >/dev/null && script="$(cygpath -u "$script")"
root="$(cd "$(dirname "$(readlink -f "$script")")/../.." && pwd)"
# shellcheck source=lib/json
source "$root/lib/json"

main() {
  local title
  title="$(json_value session_title <<<"$input" 2>/dev/null)" && [[ -z "$title" ]] || return 0
  title="$("$root/bin/agent-baby-names" --host claude <<<"$input" 2>/dev/null)"
  [[ -n "$title" ]] || return 0
  printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","sessionTitle":%s}}\n' "$(json_string "$title")"
}

main
exit 0
