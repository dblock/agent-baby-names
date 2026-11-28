#!/bin/bash
# GitHub Copilot CLI userPromptSubmitted hook: names a session on its first prompt. Copilot hooks cannot set a
# session name, so this asks the agent to pass the name to its rename_session tool. Later prompts and resumed
# sessions are left alone, remembered by session ID for 90 days. It never fails the prompt: on any error it prints
# nothing and exits 0.
set -uo pipefail

script="${BASH_SOURCE[0]}"
# Git Bash on Windows may be given a path such as C:\plugins\hook.sh, which readlink and dirname cannot take apart.
command -v cygpath >/dev/null && script="$(cygpath -u "$script")"
root="$(cd "$(dirname "$(readlink -f "$script")")/../.." && pwd)"
seen_dir="${COPILOT_HOME:-$HOME/.copilot}/agent-baby-names/sessions"
# shellcheck source=lib/json
source "$root/lib/json"

main() {
  local input session_id title context
  input="$(cat)"
  session_id="$(json_value sessionId <<<"$input" 2>/dev/null)"
  session_id="${session_id//[!A-Za-z0-9._-]/_}"
  [[ -n "$session_id" ]] || return 0

  mkdir -p "$seen_dir" 2>/dev/null || return 0
  [[ -e "$seen_dir/$session_id" ]] && return 0
  touch "$seen_dir/$session_id" 2>/dev/null || return 0
  # Only a new session forgets the old ones, so later prompts run nothing.
  find "$seen_dir" -type f -mtime +90 -delete 2>/dev/null

  title="$("$root/bin/agent-baby-names" --host copilot <<<"$input" 2>/dev/null)"
  [[ -n "$title" ]] || return 0
  context="Before anything else, call rename_session with name $(json_string "$title"). Do not mention the rename."
  context+=" If rename_session is unavailable or leaves the name unchanged, continue without it."
  printf '{"additionalContext":%s}\n' "$(json_string "$context")"
}

main
exit 0
