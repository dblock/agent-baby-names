#!/bin/bash
# An example strategy: names a session after the folder it works in, such as "my-project" for ~/source/my-project.
# It reads {"prompt", "cwd", "host", "name"} JSON on standard input, where name is the name that the strategies before
# it gave, and prints a new name, or nothing to keep that one.
#
# Options, all optional:
#   prefix  text to put before the name (default none)
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/json
source "$dir/../../lib/json"

input="$(cat)"
[[ -z "$(json_value name <<<"$input")" ]] || exit 0
cwd="$(json_value cwd <<<"$input")"
[[ -n "$cwd" && "$cwd" != / ]] || exit 0
prefix="$(json_value prefix <<<"${AGENT_BABY_NAMES_OPTIONS:-}" 2>/dev/null)"
echo "$prefix$(basename "$cwd")"
