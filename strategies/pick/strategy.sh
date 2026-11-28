#!/bin/bash
# Names a session with the name that the host's small model picks for its prompt from the names that other strategies
# give, such as the repository, the branch, or the title of an issue that the prompt mentions, or with a short topic
# that the model writes when none fits, all with one question. The other strategies run at the same time, each with
# its own options, and the model gets the first 1000 characters of the prompt, the folder, and their names, without
# empty or repeated ones. An answer that names no candidate, or no answer, picks the first one. Without a prompt it
# picks the first candidate without asking, and a session that already has a name is left alone.
#
# Options, all optional, besides those in lib/strategy:
#   from   the strategies to pick from (default ["repo", "branch", "issue", "directory"])
#   write  false to pick only from the candidates, without a topic of the model's own (default true)
set -uo pipefail

dir="${BASH_SOURCE[0]%/*}"
[[ "$dir" == /* && ! -L "${BASH_SOURCE[0]}" ]] || dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/strategy
source "$dir/../../lib/strategy"
# shellcheck source=lib/run
source "$dir/../../lib/run"

# A strategy that pick runs never picks again.
[[ -z "$name" && -z "${AGENT_BABY_NAMES_PICKING:-}" ]] || exit 0

fail() {
  echo "pick: $1" >&2
  exit 1
}

from="$(json_compact from <<<"$options")"
[[ -n "$from" && "$from" != false ]] || from='["repo", "branch", "issue", "directory"]'
[[ "$from" == "["* ]] || fail "from must be a list of strategies."
write=true
[[ "$(json_compact write <<<"$options")" != false ]] || write=false
all_options="${AGENT_BABY_NAMES_STRATEGIES:-}"
[[ -n "$all_options" ]] || all_options="{}"

executables=()
candidate_options=()
sources=()
# shellcheck disable=SC2119 # json_values without keys reads each element of the whole list.
while IFS= read -r strategy; do
  [[ "$strategy" != pick ]] || fail "from cannot include pick."
  executable="$(strategy_executable "$strategy")" || fail "Unknown strategy \"$strategy\"."
  strategy_options="$(json_compact "$strategy" <<<"$all_options")"
  [[ "$strategy_options" == "{"* ]] || strategy_options="{}"
  executables+=("$executable")
  candidate_options+=("$strategy_options")
  sources+=("${strategy##*/}")
done < <(json_values <<<"$from")

# Each candidate's name, from the strategies run at the same time; one that fails gives none.
work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT
export AGENT_BABY_NAMES_PICKING=1
for ((i = 0; i < ${#executables[@]}; i++)); do
  run_strategy "${executables[$i]}" "${candidate_options[$i]}" "${AGENT_BABY_NAMES_HOST:-}" "$input" >"$work/$i" &
done
wait
candidates=()
candidate_sources=()
for ((i = 0; i < ${#executables[@]}; i++)); do
  candidate="$(cat "$work/$i")"
  [[ -n "$candidate" ]] || continue
  for seen in ${candidates[@]+"${candidates[@]}"}; do
    [[ "$seen" != "$candidate" ]] || continue 2
  done
  candidates+=("$candidate")
  candidate_sources+=("${sources[$i]}")
done
count=${#candidates[@]}
first="${candidates[0]:-}"

if [[ -z "$prompt" ]] || [[ "$write" == false && $count -le 1 ]]; then
  [[ -z "$first" ]] || echo "$first"
  exit 0
fi

# The candidates come first, each with the strategy that gave it, and the request last, and only a new title has an
# example: without the strategies, Haiku often picks the repository for a request about a branch, and with "0 and a new
# title" alone, or an example number, it often answers a bare 0 or the branch, whatever the request is about.
format="Output only the answer, with no explanation."
if [[ $count -gt 0 ]]; then
  question="Pick a session title for the request below from these candidates:"
  for ((i = 0; i < count; i++)); do
    question+=$'\n'"$((i + 1)). ${candidates[$i]} (the ${candidate_sources[$i]})"
  done
  if [[ "$write" == false ]]; then
    question+=$'\n'"Answer with the number of the candidate that fits best. $format"
  else
    question+=$'\n'"A candidate fits only when it names what the request is about: a repository fits only a request about the whole project."
    question+=" Answer with the number of the candidate that fits, or, when none does, with 0, a space, and a new title"
    question+=" of 2 to 4 lowercase words joined by hyphens, such as \"0 plan-weekend-trip\". $format"
  fi
else
  question="Write a session title for the request below: answer with 0, a space, and a title of 2 to 4 lowercase words"
  question+=" joined by hyphens, such as \"0 plan-weekend-trip\". $format"
fi
question+=$'\n'"Request: \"${prompt:0:1000}\""$'\n'"Working directory: $cwd"

reply="$(ask_model "$question")"
reply="$(head -1 <<<"$reply")"
if [[ "$reply" =~ ^[^0-9]*([0-9]{1,3})[^A-Za-z0-9]*(.*)$ ]]; then
  number=$((10#${BASH_REMATCH[1]}))
  if [[ $number -ge 1 && $number -le $count ]]; then
    echo "${candidates[$((number - 1))]}"
    exit 0
  elif [[ $number -eq 0 && "$write" == true ]]; then
    title="$(slug "${BASH_REMATCH[2]}")"
    if [[ -n "$title" ]]; then
      echo "$title"
      exit 0
    fi
  fi
fi
[[ -z "$first" ]] || echo "$first"
