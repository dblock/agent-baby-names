#!/bin/bash
# Names a session after a GitHub issue or pull request that its prompt mentions, such as "#26 Update dependencies", with
# the title that the GitHub CLI reads. The prompt can link it, such as https://github.com/octocat/foo/issues/26, name it,
# such as octocat/foo#26, or give its number, such as #26, which belongs to the upstream, else origin, repository of the
# checkout the session runs in. The first one in the prompt names the session. It names nothing when the prompt
# mentions none or gh cannot read it, and it leaves a session that already has a name alone. It asks no model and keeps
# no cache.
#
# Options, all optional:
#   repo  true to put the repository before the number, such as "foo#26 Update dependencies" (default false)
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

part='[A-Za-z0-9_.-]+'
host="" owner="" repo="" number=""
if [[ "$prompt" =~ https?://([A-Za-z0-9.-]+)/($part)/($part)/(issues|pull)/([0-9]+) ]]; then
  host="${BASH_REMATCH[1]}" owner="${BASH_REMATCH[2]}" repo="${BASH_REMATCH[3]}" number="${BASH_REMATCH[5]}"
elif [[ "$prompt" =~ (^|[^A-Za-z0-9_./-])($part)/($part)#([0-9]+) ]]; then
  owner="${BASH_REMATCH[2]}" repo="${BASH_REMATCH[3]}" number="${BASH_REMATCH[4]}"
elif [[ "$prompt" =~ (^|[^A-Za-z0-9_&/#-])#([0-9]+)($|[^A-Za-z0-9_]) ]]; then
  number="${BASH_REMATCH[2]}"
  [[ -n "$cwd" && -d "$cwd" ]] || exit 0
  url="$(git -C "$cwd" config --get-regexp '^remote\.(origin|upstream)\.url$' 2>/dev/null |
    awk '$1 == "remote.origin.url" { o = $2 } $1 == "remote.upstream.url" { u = $2 } END { print u ? u : o }')"
  url="${url%/}"
  url="${url%.git}"
  # https://host/owner/repo, ssh://git@host/owner/repo, or git@host:owner/repo.
  [[ "$url" =~ ^([a-z+]+://)?([^@/]+@)?([^/:]+)[:/]($part)/($part)$ ]] || exit 0
  host="${BASH_REMATCH[3]}" owner="${BASH_REMATCH[4]}" repo="${BASH_REMATCH[5]}"
else
  exit 0
fi

args=()
[[ -z "$host" || "$host" == github.com || "$host" == www.github.com ]] || args=(--hostname "$host")
title="$(gh api ${args[@]+"${args[@]}"} "repos/$owner/$repo/issues/$number" --jq .title 2>/dev/null)" || exit 0
title="$(head -1 <<<"$title")"
[[ -n "$title" ]] || exit 0
if [[ "$(json_value repo <<<"$options")" == true ]]; then
  echo "$repo#$number $title"
else
  echo "#$number $title"
fi
