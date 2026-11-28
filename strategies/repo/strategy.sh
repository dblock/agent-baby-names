#!/bin/bash
# The default strategy: names a session after the repository it runs in, the last part of the checkout's origin, else
# upstream, remote URL, so ~/source/foo/master/lib and a fork checkout in ~/source/foo/octocat-foo are both "foo". A
# checkout without a remote is named after its folder, and outside a checkout the working folder names the session. It
# asks no model, keeps no cache, and has no options. A session in / or the home folder, or one that already has a name,
# is left as it is.
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/json
source "$dir/../../lib/json"

input="$(cat)"
[[ -z "$(json_value name <<<"$input")" ]] || exit 0
cwd="$(json_value cwd <<<"$input")"
[[ -n "$cwd" && -d "$cwd" ]] || exit 0

top="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)" || top="$cwd"
url="$(git -C "$top" config --get-regexp '^remote\.(origin|upstream)\.url$' 2>/dev/null |
  awk '$1 == "remote.origin.url" { o = $2 } $1 == "remote.upstream.url" { u = $2 } END { print o ? o : u }')"
url="${url%/}"
url="${url%.git}"
name="${url##*[/:]}"
if [[ -z "$name" && "$top" != / && "$top" != "$HOME" ]]; then
  name="$(basename "$top")"
fi
echo "$name"
