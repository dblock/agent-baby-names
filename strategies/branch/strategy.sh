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

input="$(cat)"
[[ -z "$(jq -r '.name // empty' <<<"$input")" ]] || exit 0
cwd="$(jq -r '.cwd // empty' <<<"$input")"
[[ -n "$cwd" && -d "$cwd" ]] || exit 0
options="${AGENT_BABY_NAMES_OPTIONS:-}"
[[ -n "$options" ]] || options="{}"

branch="$(git -C "$cwd" symbolic-ref --quiet --short HEAD 2>/dev/null)" || exit 0
jq -e --arg b "$branch" '(.ignore // ["main", "master", "trunk", "develop"]) | if type == "array" then . else [.] end |
  map(tostring) | index($b) == null' <<<"$options" >/dev/null || exit 0
[[ "$(jq -r '.full // false' <<<"$options")" == true ]] || branch="${branch##*/}"
echo "$branch"
