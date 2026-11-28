#!/bin/bash
# Names a session after the Git branch its checkout is on, without the part up to the last slash, so dblock/fix-login
# becomes "fix-login". It names nothing on a default branch such as main or master, on a detached HEAD, or outside a
# checkout, so a later strategy can name the session, and it leaves a session that already has a name alone. It asks no
# model and keeps no cache.
#
# Options, all optional:
#   full    true to keep the whole branch name, such as dblock/fix-login (default false)
#   ignore  the branches to name nothing on (default ["main", "master", "trunk", "develop"])
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/json
source "$dir/../../lib/json"

input="$(cat)"
[[ -z "$(json_value name <<<"$input")" ]] || exit 0
cwd="$(json_value cwd <<<"$input")"
[[ -n "$cwd" && -d "$cwd" ]] || exit 0
options="${AGENT_BABY_NAMES_OPTIONS:-}"
[[ -n "$options" ]] || options="{}"

branch="$(git -C "$cwd" symbolic-ref --quiet --short HEAD 2>/dev/null)" || exit 0
ignore="$(json_compact ignore <<<"$options")"
[[ -n "$ignore" && "$ignore" != false ]] || ignore='["main", "master", "trunk", "develop"]'
# shellcheck disable=SC2119 # json_values without keys reads each element of the whole list.
while IFS= read -r default; do
  [[ "$branch" != "$default" ]] || exit 0
done < <(json_values <<<"$ignore")
[[ "$(json_value full <<<"$options")" == true ]] || branch="${branch##*/}"
echo "$branch"
