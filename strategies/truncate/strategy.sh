#!/bin/bash
# Shortens a name so far that is longer than a length, counted in Unicode code points, to end with an ellipsis, cutting
# at the last space, hyphen, underscore, or slash in its second half, else in the middle of a word, so a long topic or
# issue title still fits in a session list. Spaces in a row become one. Without a name it names nothing. It asks no
# model and keeps no cache.
#
# Options, all optional:
#   length    the longest name to keep, ellipsis included (default 40)
#   ellipsis  the text that ends a shortened name (default …)
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/json
source "$dir/../../lib/json"

name="$(json_value name)"
[[ -n "$name" ]] || exit 0
options="${AGENT_BABY_NAMES_OPTIONS:-}"
[[ -n "$options" ]] || options="{}"

length="" ellipsis=""
! json_may_have "$options" length || length="$(json_compact length <<<"$options")"
[[ -n "$length" && "$length" != false ]] || length=40
! json_may_have "$options" ellipsis || ellipsis="$(json_compact ellipsis <<<"$options")"
if [[ -z "$ellipsis" || "$ellipsis" == false ]]; then ellipsis="…"; else ellipsis="$(json_value ellipsis <<<"$options")"; fi

result="$(NAME="$name" LENGTH="$length" ELLIPSIS="$ellipsis" LC_ALL=C awk -f "$dir/truncate.awk")" || {
  echo "truncate: length must be a whole number longer than the ellipsis." >&2
  exit 1
}

echo "$result"
