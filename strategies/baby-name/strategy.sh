#!/bin/bash
# Names a session with a baby name, such as "Olivia", picked from a list of names. It asks no model, uses no network,
# and keeps no cache. A session that already has a name is left alone.
#
# Options, all optional:
#   names  a file of names, one per line (default names.txt next to this file)
#   pick   random for a new name each session (default), or folder to give every session in a checkout, or in a folder
#          outside one, the same name
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/json
source "$dir/../../lib/json"
input="$(cat)"
[[ -z "$(json_value name <<<"$input")" ]] || exit 0
options="${AGENT_BABY_NAMES_OPTIONS:-}"
[[ -n "$options" ]] || options="{}"

names_file="$(json_value names <<<"$options")"
names_file="${names_file/#\~/$HOME}"
names_file="${names_file:-$dir/names.txt}"
[[ -f "$names_file" ]] || {
  echo "baby-name: $names_file does not exist." >&2
  exit 1
}
names=()
while IFS= read -r line || [[ -n "$line" ]]; do
  line="${line#"${line%%[![:space:]]*}"}"
  line="${line%"${line##*[![:space:]]}"}"
  [[ -z "$line" || "$line" == \#* ]] || names+=("$line")
done <"$names_file"
[[ ${#names[@]} -gt 0 ]] || exit 0

pick="$(json_value pick <<<"$options")"
case "${pick:-random}" in
  random) index=$(((RANDOM * 32768 + RANDOM) % ${#names[@]})) ;;
  folder)
    cwd="$(json_value cwd <<<"$input")"
    [[ -n "$cwd" ]] || exit 0
    top="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)" || top="$cwd"
    index=$(($(printf '%s' "$top" | cksum | cut -d' ' -f1) % ${#names[@]}))
    ;;
  *)
    echo "baby-name: pick must be random or folder." >&2
    exit 1
    ;;
esac
echo "${names[$index]}"
