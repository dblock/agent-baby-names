#!/bin/bash
# GitHub Copilot CLI userPromptSubmitted hook: names a session on its first prompt. Copilot hooks cannot set a
# session name, so this asks the agent to pass the name to its rename_session tool. Later prompts and resumed
# sessions are left alone, remembered by session ID for 90 days, unless the prompt is a /babyname or agent baby name
# request: then it names the session again after the text that follows, shows the configuration for --config, or
# writes a configuration file for --init, unless there is one, and shows it, lists the strategies for --list, or gives
# the version for --version. It never fails the prompt: on any error it prints nothing and exits 0.
set -uo pipefail

script="${BASH_SOURCE[0]}"
# Git Bash on Windows may be given a path such as C:\plugins\hook.sh, which readlink and dirname cannot take apart.
command -v cygpath >/dev/null && script="$(cygpath -u "$script")"
root="$(cd "$(dirname "$(readlink -f "$script")")/../.." && pwd)"
copilot_home="${COPILOT_HOME:-$HOME/.copilot}"
seen_dir="$copilot_home/agent-baby-names/sessions"
# shellcheck source=lib/json
source "$root/lib/json"
# shellcheck source=lib/rename
source "$root/lib/rename"

# Prints additionalContext that asks the agent to rename the session.
reply() {
  printf '{"additionalContext":%s}\n' "$(json_string "$1")"
}

babyname() {
  local context
  case "$rename_hint" in
    --config | --init) context="$(rename_config "$root" "$rename_hint")" && reply "$context" ;;
    --list) context="$(rename_list "$root")" && reply "$context" ;;
    --version) context="$(rename_version "$root")" && reply "$context" ;;
    "" | --*) reply "$(rename_usage "$root")" ;;
    *) rename ;;
  esac
}

# Names the session again after the text of the request.
rename() {
  local title context
  title="$(printf '{"prompt":%s,"cwd":%s}' "$(json_string "$rename_hint")" "$(json_string "$cwd")" |
    "$root/bin/agent-baby-names" --host copilot 2>/dev/null)"
  [[ -n "$title" ]] || return 0
  # A session renamed on its first prompt is not named again on its next one.
  mkdir -p "$seen_dir" 2>/dev/null && touch "$seen_dir/$session_id" 2>/dev/null
  context="The user asked agent-baby-names to rename this session."
  context+=" Call rename_session with name $(json_string "$title"), then reply only \"Renamed the session to $title.\""
  context+=" and do nothing else."
  context+=" If rename_session is unavailable or leaves the name unchanged, say that the session could not be renamed."
  reply "$context"
}

main() {
  local input sessionId="" session_id prompt="" cwd="" title context
  input="$(cat)"
  json_read sessionId prompt cwd <<<"$input" 2>/dev/null || return 0
  session_id="${sessionId//[!A-Za-z0-9._-]/_}"
  [[ -n "$session_id" ]] || return 0
  if rename_requested "$prompt"; then
    babyname
    return 0
  fi

  mkdir -p "$seen_dir" 2>/dev/null || return 0
  [[ -e "$seen_dir/$session_id" ]] && return 0
  touch "$seen_dir/$session_id" 2>/dev/null || return 0
  # Only a new session forgets the old ones, so later prompts run nothing.
  find "$seen_dir" -type f -mtime +90 -delete 2>/dev/null

  title="$("$root/bin/agent-baby-names" --host copilot <<<"$input" 2>/dev/null)"
  [[ -n "$title" ]] || return 0
  context="Before anything else, call rename_session with name $(json_string "$title"). Do not mention the rename."
  context+=" If rename_session is unavailable or leaves the name unchanged, continue without it."
  reply "$context"
}

main
exit 0
