#!/bin/bash
# Rewrites the name so far with a template, such as "{repo}: {name}" for "hello-world: loud-laptop-fan". The template's
# placeholders are {name}, the name so far; {repo}, the repository that the repo strategy gives; {branch}, the Git branch
# without the part up to the last slash; {folder}, the session's folder name; {host}, claude or copilot; and {date},
# today's date as YYYY-MM-DD. A placeholder without a value is left empty. Without a name it names nothing. It asks no
# model and keeps no cache.
#
# Options:
#   template  the template (default "{name}")
set -uo pipefail

input="$(cat)"
name="$(jq -r '.name // empty' <<<"$input")"
[[ -n "$name" ]] || exit 0
cwd="$(jq -r '.cwd // empty' <<<"$input")"
options="${AGENT_BABY_NAMES_OPTIONS:-}"
[[ -n "$options" ]] || options="{}"
template="$(jq -r '.template // "{name}" | tostring' <<<"$options")"

value() {
  case "$1" in
    repo) jq -c '.name = ""' <<<"$input" | "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../repo/strategy.sh" ;;
    branch)
      [[ -n "$cwd" && -d "$cwd" ]] || return 0
      local branch
      branch="$(git -C "$cwd" symbolic-ref --quiet --short HEAD 2>/dev/null)" && echo "${branch##*/}"
      ;;
    folder) [[ -z "$cwd" || "$cwd" == / ]] || basename "$cwd" ;;
    host) jq -r '.host // empty' <<<"$input" ;;
    date) date +%Y-%m-%d ;;
  esac
}

result="$template"
for placeholder in repo branch folder host date; do
  [[ "$result" == *"{$placeholder}"* ]] || continue
  result="${result//\{$placeholder\}/$(value "$placeholder")}"
done
unknown="${result//\{name\}/}"
if [[ "$unknown" =~ \{[a-z]+\} ]]; then
  echo "format: ${BASH_REMATCH[0]} is not a placeholder." >&2
  exit 1
fi
echo "${result//\{name\}/$name}"
