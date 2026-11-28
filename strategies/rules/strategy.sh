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

input="$(cat)"
[[ -z "$(jq -r '.name // empty' <<<"$input")" ]] || exit 0
prompt="$(jq -r '.prompt // empty' <<<"$input")"
cwd="$(jq -r '.cwd // empty' <<<"$input")"
options="${AGENT_BABY_NAMES_OPTIONS:-}"
[[ -n "$options" ]] || options="{}"

fail() {
  echo "rules: $1" >&2
  exit 1
}

rules="$(jq -c '.rules // [] | if type == "array" then .[] else error end' <<<"$options" 2>/dev/null)" ||
  fail "rules must be a list."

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
  jq -e 'type == "object" and (.name | type == "string") and ((.prompt // "") | type == "string") and
    ((.cwd // "") | type == "string")' <<<"$rule" >/dev/null || fail "Rule $i must have a name and text expressions."
  cwd_re="$(jq -r '.cwd // empty' <<<"$rule")"
  prompt_re="$(jq -r '.prompt // empty' <<<"$rule")"
  [[ -z "$cwd_re" ]] || matches "$cwd" "$cwd_re" || continue
  groups=()
  if [[ -n "$prompt_re" ]]; then
    matches "$prompt" "$prompt_re" || continue
    groups=("${BASH_REMATCH[@]}")
  fi
  name="$(jq -r .name <<<"$rule")"
  for n in 1 2 3 4 5 6 7 8 9; do
    name="${name//\{$n\}/${groups[$n]:-}}"
  done
  folder=""
  [[ -z "$cwd" || "$cwd" == / ]] || folder="$(basename "$cwd")"
  name="${name//\{folder\}/$folder}"
  echo "$name"
  exit 0
done <<<"$rules"
