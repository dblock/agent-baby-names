#!/bin/bash
# GitHub Copilot CLI userPromptSubmitted hook: names a session on its first prompt. Copilot hooks cannot set a
# session name, so this asks the agent to pass the name to its rename_session tool. Later prompts and resumed
# sessions are left alone, remembered by session ID for 90 days, unless the prompt is a /babyname or agent baby name
# request: then it names the session again after the text that follows, shows the configuration for --config, or
# writes a configuration file for --init, unless there is one, and shows it, lists the strategies for --list, or gives
# the version for --version, or asks the agent to set up host settings for --setup.
# It never fails the prompt: on any error it prints nothing and exits 0.
set -uo pipefail

script="${BASH_SOURCE[0]}"
# Git Bash on Windows may be given a path such as C:\plugins\hook.sh, which readlink and dirname cannot take apart.
command -v cygpath >/dev/null && script="$(cygpath -u "$script")"
root="$(cd "$(dirname "$(readlink -f "$script")")/../.." && pwd)"
copilot_home="${COPILOT_HOME:-$HOME/.copilot}"
seen_dir="$copilot_home/agent-baby-names/sessions"
# shellcheck source=lib/json
source "$root/lib/json"
# shellcheck source=lib/babyname
source "$root/lib/babyname"

# Prints additionalContext that asks the agent to name the session.
reply() {
  printf '{"additionalContext":%s}\n' "$(json_string "$1")"
}

babyname() {
  local context
  case "$babyname_args" in
    --setup)
      context="The user explicitly opted in to enabling Copilot CLI session management for agent-baby-names."
      context+=" Read $(json_string "$copilot_home/settings.json") and set only sessionManagementTools.enabled to true."
      context+=" Preserve every other setting, including other sessionManagementTools fields."
      context+=" If the file is missing, create its parent folder and a JSON object with that setting."
      context+=" If the existing file is invalid JSON, is not an object, or sessionManagementTools exists but is not"
      context+=" an object, explain the problem and leave it unchanged."
      context+=" Verify the saved JSON and enabled value before reporting success."
      context+=" Explain that this enables peer-session access as well as renaming, and tell the user to restart"
      context+=" Copilot and retry /babyname. Do not name the session or change any other file."
      reply "$context"
      ;;
    --config | --init) context="$(babyname_config "$root" "$babyname_args")" && reply "$context" ;;
    --list) context="$(babyname_list "$root")" && reply "$context" ;;
    --version) context="$(babyname_version "$root")" && reply "$context" ;;
    "" | --*) reply "$(babyname_usage "$root")" ;;
    *) name_session ;;
  esac
}

# Names the session again after the text of the request.
name_session() {
  local title context
  title="$(printf '{"prompt":%s,"cwd":%s}' "$(json_string "$babyname_args")" "$(json_string "$cwd")" |
    "$root/bin/agent-baby-names" --host copilot 2>/dev/null)"
  [[ -n "$title" ]] || return 0
  # A session named on its first prompt is not named again on its next one.
  mkdir -p "$seen_dir" 2>/dev/null && touch "$seen_dir/$session_id" 2>/dev/null
  context="The user asked agent-baby-names to name this session."
  context+=" Call rename_session with name $(json_string "$title")."
  context+=" Only if the rename is applied, reply \"Named the session $title.\" and do nothing else."
  context+=" If rename_session is unavailable, tell the user to run /settings sessionManagementTools.enabled on"
  context+=" or /babyname --setup, then restart Copilot and retry."
  context+=" Explain that this also enables peer-session access. Do not change settings without an explicit request."
  context+=" If rename_session returns applied: false or leaves the name unchanged, explain that the rename was not"
  context+=" applied and Copilot CLI's rename tool preserves user-chosen session names and cannot override them."
  context+=" Give the manual alternative as a code block containing $(json_string "/rename $title")."
  context+=" Do not claim to have verified a specific reason unless the tool reports it."
  context+=" Do not edit session metadata or retry the same rename."
  reply "$context"
}

main() {
  local input sessionId="" session_id prompt="" cwd="" title context
  input="$(cat)"
  json_read sessionId prompt cwd <<<"$input" 2>/dev/null || return 0
  session_id="${sessionId//[!A-Za-z0-9._-]/_}"
  [[ -n "$session_id" ]] || return 0
  # Copilot expands a typed skill before running prompt hooks, with its arguments at the end of the context.
  local skill_request='^The user explicitly invoked the "/(agent-baby-names:)?babyname" skill\. Follow its instructions now\.'
  if [[ "$prompt" =~ $skill_request &&
    "$prompt" == *$'\n\n<skill-context name="babyname">\n'*$'\n</skill-context>' ]]; then
    prompt="${prompt%$'\n</skill-context>'}"
    if [[ "$prompt" == *$'\nARGUMENTS: '* ]]; then
      prompt="/babyname ${prompt#*$'\nARGUMENTS: '}"
    else
      prompt="/babyname"
    fi
  fi
  if babyname_requested "$prompt"; then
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
  context="Before anything else, call rename_session with name $(json_string "$title")."
  context+=" Do not mention naming the session."
  context+=" If rename_session is unavailable, tell the user to run /settings sessionManagementTools.enabled on"
  context+=" or /babyname --setup, then restart Copilot and retry."
  context+=" Explain that this also enables peer-session access. Do not change settings without an explicit request."
  context+=" If rename_session leaves the name unchanged, continue without it."
  reply "$context"
}

main
exit 0
