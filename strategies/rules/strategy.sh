#!/bin/bash
# Names a session with the first of your rules that matches it. A rule is {"prompt", "cwd", "name"}: prompt and cwd are
# extended regular expressions, matched without regard to case, that the prompt and the session's folder must contain,
# and name is the name it gives, in which {1} to {9} are the groups that the prompt expression captured and {folder} is
# the session's folder name. A rule without prompt or cwd matches any prompt or folder. It names nothing when no rule
# matches, and it leaves a session that already has a name alone. It asks no model and keeps no cache.
#
# Options:
#   rules  the list of rules (default none)
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/json
source "$dir/../../lib/json"

input="$(cat)"
[[ -z "$(json_value name <<<"$input")" ]] || exit 0
prompt="$(json_value prompt <<<"$input")"
cwd="$(json_value cwd <<<"$input")"
options="${AGENT_BABY_NAMES_OPTIONS:-}"
[[ -n "$options" ]] || options="{}"

fail() {
  echo "rules: $1" >&2
  exit 1
}

list="$(json_compact rules <<<"$options" 2>/dev/null)" || fail "rules must be a list."
[[ -z "$list" || "$list" == false || "$list" == "["* ]] || fail "rules must be a list."
# shellcheck disable=SC2119 # json_values without keys reads each element of the whole list.
rules="$(json_values <<<"${list:-[]}")"

# Succeeds when the rule's key is a string, or, given a second argument, is missing, null, or false.
text() {
  local value
  value="$(json_compact "$2" <<<"$1")"
  [[ "$value" == '"'* ]] || [[ $# -gt 2 && ( -z "$value" || "$value" == false ) ]]
}

# Succeeds when the text matches the expression and fails when it does not, leaving the groups in BASH_REMATCH.
# Newer Bash also reports an invalid expression on standard error, which the message below replaces.
matches() {
  { [[ "$1" =~ $2 ]]; } 2>/dev/null
  local status=$?
  [[ $status -le 1 ]] || fail "\"$2\" is not a valid expression."
  return $status
}

shopt -s nocasematch
i=0
while IFS= read -r rule; do
  i=$((i + 1))
  if ! [[ "$rule" == "{"* ]] || ! text "$rule" name || ! text "$rule" prompt "" || ! text "$rule" cwd ""; then
    fail "Rule $i must have a name and text expressions."
  fi
  cwd_re="$(json_value cwd <<<"$rule")"
  prompt_re="$(json_value prompt <<<"$rule")"
  [[ -z "$cwd_re" ]] || matches "$cwd" "$cwd_re" || continue
  groups=()
  if [[ -n "$prompt_re" ]]; then
    matches "$prompt" "$prompt_re" || continue
    groups=("${BASH_REMATCH[@]}")
  fi
  name="$(json_value name <<<"$rule")"
  for n in 1 2 3 4 5 6 7 8 9; do
    name="${name//\{$n\}/${groups[$n]:-}}"
  done
  folder=""
  [[ -z "$cwd" || "$cwd" == / ]] || folder="$(basename "$cwd")"
  name="${name//\{folder\}/$folder}"
  echo "$name"
  exit 0
done <<<"$rules"
