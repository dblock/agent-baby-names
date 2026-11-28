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

input="$(cat)"
[[ -n "$(jq -r '.name // empty' <<<"$input")" ]] || exit 0
options="${AGENT_BABY_NAMES_OPTIONS:-}"
[[ -n "$options" ]] || options="{}"

jq -e '(.length // 40) as $n | $n | type == "number" and . == floor and . > ((($options.ellipsis // "…") | tostring) | length)' \
  --argjson options "$options" <<<"$options" >/dev/null || {
  echo "truncate: length must be a whole number longer than the ellipsis." >&2
  exit 1
}

jq -nr --argjson input "$input" --argjson options "$options" '
  ($options.length // 40) as $n | ($options.ellipsis // "…" | tostring) as $e |
  $input.name | [splits("\\s+")] | map(select(. != "")) | join(" ") |
  if length <= $n then . else
    .[:($n - ($e | length))] as $head | ($head | explode) as $c |
    ([range(($c | length) / 2 | ceil; $c | length) | select([$c[.]] | inside([32, 45, 95, 47]))] | last) as $i |
    (if $i == null then $head else $head[:$i] end | sub("[\\s_/:,.-]+$"; "")) + $e
  end'
