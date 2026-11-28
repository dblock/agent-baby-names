#!/bin/bash
# Asks the model a question that you write, and names the session after the first line of its answer. The template's
# {prompt}, {name}, {cwd}, and {host} placeholders become the session's prompt, the name so far, its folder, and its
# host. Without a template, or without an answer, the name so far is kept.
#
# Options, all optional, besides those in lib/strategy:
#   template  the question to ask, with placeholders (default none, which keeps the name so far)
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/strategy
source "$dir/../../lib/strategy"

template="$(option template "")"
[[ -n "$template" ]] || exit 0
host="$(json_value host <<<"$input")"

# One pass, so a placeholder inside the prompt or the name is not replaced again.
question=""
rest="$template"
while [[ "$rest" == *"{"* ]]; do
  question+="${rest%%\{*}"
  rest="${rest#*\{}"
  case "$rest" in
    "prompt}"*) question+="${prompt:0:1000}" ;;
    "name}"*) question+="$name" ;;
    "cwd}"*) question+="$cwd" ;;
    "host}"*) question+="$host" ;;
    *) question+="{" && continue ;;
  esac
  rest="${rest#*\}}"
done
question+="$rest"
reply="$(ask_model "$question" | head -1)"
# Trim spaces and the quotes or backticks that models put around an answer, and keep at most 80 characters.
reply="$(sed -E 's/^[[:space:]"`'\'']+//; s/[[:space:]"`'\'']+$//' <<<"$reply")"
echo "${reply:0:80}"
