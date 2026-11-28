#!/bin/bash
# Renames the tmux window that the host runs in after the name so far, and keeps that name, so the window matches the
# session. It does nothing outside tmux or without a name, and a tmux that fails leaves the name as it is.
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/json
source "$dir/../../lib/json"

name="$(json_value name)"
[[ -n "$name" && -n "${TMUX:-}" && -n "${TMUX_PANE:-}" ]] || exit 0
type -P tmux >/dev/null || exit 0
tmux rename-window -t "$TMUX_PANE" -- "$name" >/dev/null 2>&1 || true
