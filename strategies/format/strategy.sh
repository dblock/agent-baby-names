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

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/json
source "$dir/../../lib/json"

input="$(cat)"
name="$(json_value name <<<"$input")"
[[ -n "$name" ]] || exit 0
cwd="$(json_value cwd <<<"$input")"
options="${AGENT_BABY_NAMES_OPTIONS:-}"
[[ -n "$options" ]] || options="{}"
template="$(json_value template <<<"$options")"
[[ -n "$template" ]] || template="{name}"

value() {
  case "$1" in
    repo) printf '{"cwd":%s,"name":""}\n' "$(json_string "$cwd")" | "$dir/../repo/strategy.sh" ;;
    branch)
      [[ -n "$cwd" && -d "$cwd" ]] || return 0
      local branch
      branch="$(git -C "$cwd" symbolic-ref --quiet --short HEAD 2>/dev/null)" && echo "${branch##*/}"
      ;;
    folder) [[ -z "$cwd" || "$cwd" == / ]] || basename "$cwd" ;;
    host) json_value host <<<"$input" ;;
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
