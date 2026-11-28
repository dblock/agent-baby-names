#!/bin/bash
# Adds a number to a name so far that it gave another session recently, such as "hello-world-2" for the second session
# named "hello-world" in a day, so sessions in one repository or on one topic can be told apart. It remembers the names
# it gives in names.txt in the cache, forgetting them after the days it looks back. Without a name it names nothing. It
# asks no model.
#
# Options, all optional, besides cache in lib/strategy:
#   days       the days to look back for names given before (default 1)
#   separator  the text between the name and its number (default -)
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/strategy
source "$dir/../../lib/strategy"

[[ -n "$name" ]] || exit 0
days="$(option days 1)"
[[ "$days" =~ ^[0-9]+$ && "$days" -gt 0 ]] || {
  echo "unique: days must be a whole number of days." >&2
  exit 1
}
separator="$(option separator -)"
names_file="$cache_dir/names.txt"
now="$(date +%s)"

# The names given since the days began, one "<time> <name>" line each, rewriting the file without older ones.
recent=""
if [[ -f "$names_file" ]]; then
  recent="$(awk -v since=$((now - days * 86400)) '$1 >= since' "$names_file")"
  printf '%s\n' "$recent" | sed '/^$/d' >"$names_file.$$" && mv "$names_file.$$" "$names_file"
fi
given="$(cut -d' ' -f2- <<<"$recent")"

unique="$name"
number=1
while grep -qxF -- "$unique" <<<"$given"; do
  number=$((number + 1))
  unique="$name$separator$number"
done
printf '%s %s\n' "$now" "$unique" >>"$names_file"
printf '%s\n' "$unique"
