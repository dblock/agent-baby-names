#!/bin/bash
# Claude Code UserPromptSubmit hook: names a session that has no title yet. Sessions that already have a title,
# because this hook or the user named them, are left alone, and so are resumed sessions that come back without their
# title, remembered by session ID for 90 days after their last prompt, unless the prompt is a /babyname or agent baby name
# request: then it names the session again after the text that follows, shows the configuration for --config, or
# writes a configuration file for --init, unless there is one, and shows it, lists the strategies for --list, or
# gives the version for --version, or explains host setup for --setup.
# It never fails the prompt: on any error it prints nothing and exits 0.
set -uo pipefail

IFS= read -r -d '' input
# A /babyname or agent baby name request starts the prompt, in any case; lib/babyname checks it exactly.
phrase='[Aa][Gg][Ee][Nn][Tt][[:space:]]+[Bb][Aa][Bb][Yy][[:space:]]+[Nn][Aa][Mm][Ee]'
plugin='[Aa][Gg][Ee][Nn][Tt]-[Bb][Aa][Bb][Yy]-[Nn][Aa][Mm][Ee][Ss]'
request="\"prompt\"[[:space:]]*:[[:space:]]*\"[[:space:]]*(/($plugin:)?[Bb][Aa][Bb][Yy][Nn][Aa][Mm][Ee]|$phrase)[^[:alnum:]]"
action=""
[[ ! "$input" =~ $request ]] || action=babyname
# Every prompt after the first has a title, so it stops here without running anything. A quote inside a JSON string
# is escaped, so a prompt cannot look like a title.
titled='"session_title"[[:space:]]*:[[:space:]]*"[^"]'
# Claude Code can resume a session without its title, so sessions that had one are remembered by ID.
seen_dir="${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}/agent-baby-names/sessions"
seen=""
session='"session_id"[[:space:]]*:[[:space:]]*"([^"\\]+)"'
[[ ! "$input" =~ $session ]] || seen="$seen_dir/${BASH_REMATCH[1]//[!A-Za-z0-9._-]/_}"

# Remembers that the session has a title. Writing the file again keeps a session in use from being forgotten, and
# runs nothing once the folder is there.
remember() {
  [[ -n "$seen" ]] || return 0
  { : >"$seen"; } 2>/dev/null || { mkdir -p "$seen_dir" && : >"$seen"; } 2>/dev/null
  return 0
}

if [[ "$input" =~ $titled ]]; then
  remember
  [[ -n "$action" ]] || exit 0
fi

script="${BASH_SOURCE[0]}"
# Git Bash on Windows may be given a path such as C:\plugins\hook.sh, which readlink and dirname cannot take apart.
command -v cygpath >/dev/null && script="$(cygpath -u "$script")"
root="$(cd "$(dirname "$(readlink -f "$script")")/../.." && pwd)"
# shellcheck source=lib/json
source "$root/lib/json"
# shellcheck source=lib/babyname
source "$root/lib/babyname"

# Prints additionalContext for the model.
reply() {
  printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit"%s,"additionalContext":%s}}\n' "$1" \
    "$(json_string "$2")"
}

babyname() {
  local prompt="" cwd="" context
  json_read prompt cwd <<<"$input" 2>/dev/null || return 0
  babyname_requested "$prompt" || {
    main
    return 0
  }
  case "$babyname_args" in
    --setup)
      reply "" 'The user asked to set up agent-baby-names for Claude Code. Reply only "Claude Code needs no additional host setup after installing agent-baby-names. Use /babyname --init to configure naming strategies." Do not name the session or change any settings.'
      ;;
    --config | --init) context="$(babyname_config "$root" "$babyname_args")" && reply "" "$context" ;;
    --list) context="$(babyname_list "$root")" && reply "" "$context" ;;
    --version) context="$(babyname_version "$root")" && reply "" "$context" ;;
    "" | --*) reply "" "$(babyname_usage "$root")" ;;
    *) name_session "$cwd" ;;
  esac
}

# Names the session again after the text of the request, in the folder given.
name_session() {
  local title context
  title="$(printf '{"prompt":%s,"cwd":%s}' "$(json_string "$babyname_args")" "$(json_string "$1")" |
    "$root/bin/agent-baby-names" --host claude 2>/dev/null)"
  [[ -n "$title" ]] || return 0
  remember
  # Claude Code ignores sessionTitle when a hook blocks the prompt, so the model confirms the name instead.
  context="agent-baby-names named this session \"$title\" at the user's request."
  context+=" Reply only \"Named the session $title.\" and do nothing else."
  reply ",\"sessionTitle\":$(json_string "$title")" "$context"
}

main() {
  local title
  title="$(json_value session_title <<<"$input" 2>/dev/null)" && [[ -z "$title" ]] || return 0
  if [[ -n "$seen" && -e "$seen" ]]; then
    remember
    return 0
  fi
  title="$("$root/bin/agent-baby-names" --host claude <<<"$input" 2>/dev/null)"
  [[ -n "$title" ]] || return 0
  remember
  # Only a new session forgets the old ones, so later prompts run nothing.
  find "$seen_dir" -type f -mtime +90 -delete 2>/dev/null
  printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","sessionTitle":%s}}\n' "$(json_string "$title")"
}

case "$action" in
  babyname) babyname ;;
  *) main ;;
esac
exit 0
