#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  strategy="$root/strategies/pick/strategy.sh"
  # A fake model that records each question and answers with REPLY.
  script "$tmp/ask" <<'ASK'
#!/bin/bash
{ cat; echo "--"; } >>"$STUB_LOG"
printf '%b\n' "${REPLY-2}"
ASK
  # Candidates that print their NAME option, else their own name, and record what they get.
  local candidate
  for candidate in one two three empty; do
    script "$tmp/$candidate" <<CANDIDATE
#!/bin/bash
input="\$(cat)"
echo "$candidate picking=\${AGENT_BABY_NAMES_PICKING:-} options=\$AGENT_BABY_NAMES_OPTIONS input=\$input" >>"\$tmp/ran"
[[ "$candidate" == empty ]] || jq -r '.name // "$candidate"' <<<"\$AGENT_BABY_NAMES_OPTIONS"
CANDIDATE
  done
  export tmp
  from="[\"$tmp/one\", \"$tmp/two\", \"$tmp/three\"]"
}

# Runs pick with a prompt, extra options, and the name so far.
name() {
  local options extra="${2:-}"
  [[ -n "$extra" ]] || extra="{}"
  options="$(jq -cn --arg cache "$tmp/strategy-cache" --arg ask "$tmp/ask" --argjson from "$from" --argjson extra "$extra" \
    '{cache: $cache, ask: $ask, from: $from} + $extra')"
  jq -cn --arg prompt "$1" --arg name "${3:-}" '{prompt: $prompt, cwd: "/work", host: "claude", name: $name}' |
    AGENT_BABY_NAMES_OPTIONS="$options" AGENT_BABY_NAMES_HOST=claude "$strategy"
}

@test "the model picks a candidate by its number" {
  [ "$(name "fix the login")" = "two" ]
  [ "$(cat "$STUB_LOG")" = 'Pick a session title for the request below from these candidates:
1. one (the one)
2. two (the two)
3. three (the three)
A candidate fits only when it names what the request is about: a repository fits only a request about the whole project. Answer with the number of the candidate that fits, or, when none does, with 0, a space, and a new title of 2 to 4 lowercase words joined by hyphens, such as "0 plan-weekend-trip". Output only the answer, with no explanation.
Request: "fix the login"
Working directory: /work
--' ]
}

@test "0 and a title writes a new name, unless write is false" {
  [ "$(REPLY='0 Fix Login Flow' name "fix the login")" = "fix-login-flow" ]
  [ "$(REPLY='0: fix-login' name "fix the login")" = "fix-login" ]
  [ "$(REPLY='0 fix-login' name "fix the login" '{"write": false}')" = "one" ]
  grep -qx 'Answer with the number of the candidate that fits best. Output only the answer, with no explanation.' "$STUB_LOG"
}

@test "an answer that names no candidate, or none, picks the first" {
  local reply
  for reply in 4 'no idea' '' '0' '0 !!!'; do
    [ "$(REPLY="$reply" name "fix the login")" = "one" ]
  done
  [ "$(REPLY='Candidate 3.' name "fix the login")" = "three" ]
  [ "$(name "fix the login" '{"ask": "none"}')" = "one" ]
}

@test "the candidates run with their own options, the input, and the picking flag" {
  AGENT_BABY_NAMES_STRATEGIES="$(jq -cn --arg two "$tmp/two" '{($two): {name: "second"}}')" name "fix the login" >/dev/null
  grep -qF "two picking=1 options={\"name\":\"second\"} input={\"prompt\":\"fix the login\",\"cwd\":\"/work\"" "$tmp/ran"
  grep -qF "one picking=1 options={} input=" "$tmp/ran"
  grep -qx '2. second (the two)' "$STUB_LOG"
}

@test "empty, repeated, and failing candidates are left out, and each keeps its strategy" {
  script "$tmp/fails" <<<$'#!/bin/bash\necho failed\nexit 3'
  AGENT_BABY_NAMES_STRATEGIES="$(jq -cn --arg three "$tmp/three" '{($three): {name: "one"}}')" \
    from="[\"$tmp/empty\", \"$tmp/fails\", \"$tmp/one\", \"$tmp/three\", \"$tmp/two\"]" REPLY=2 run name "fix the login"
  [ "$output" = "two" ]
  [ "$(grep '^[0-9]\. ' "$STUB_LOG")" = $'1. one (the one)\n2. two (the two)' ]
}

@test "one candidate without write, or no prompt, asks nothing" {
  from="[\"$tmp/two\"]"
  [ "$(name "fix the login" '{"write": false}')" = "two" ]
  from="[\"$tmp/empty\"]"
  [ -z "$(name "fix the login" '{"write": false}')" ]
  from="[\"$tmp/one\", \"$tmp/two\"]"
  [ "$(name "")" = "one" ]
  [ ! -s "$STUB_LOG" ]
}

@test "without candidates the model writes a title" {
  from="[\"$tmp/empty\"]"
  [ "$(REPLY='0 login-flow' name "fix the login")" = "login-flow" ]
  [ "$(cat "$STUB_LOG")" = 'Write a session title for the request below: answer with 0, a space, and a title of 2 to 4 lowercase words joined by hyphens, such as "0 plan-weekend-trip". Output only the answer, with no explanation.
Request: "fix the login"
Working directory: /work
--' ]
}

@test "keeps a name it is given, and never picks inside pick" {
  [ -z "$(name "fix the login" "" "given")" ]
  [ -z "$(AGENT_BABY_NAMES_PICKING=1 name "fix the login")" ]
  [ ! -e "$tmp/ran" ]
}

@test "fails for from that is not a list, includes pick, or names an unknown strategy" {
  from='"repo"' run name "x"
  [ "$status" -eq 1 ]
  [ "$output" = "pick: from must be a list of strategies." ]
  from='["repo", "pick"]' run name "x"
  [ "$output" = "pick: from cannot include pick." ]
  from='["nope"]' run name "x"
  [ "$output" = 'pick: Unknown strategy "nope".' ]
}

@test "by default it picks from the repository, branch, issue, and folder" {
  clone "$tmp/hello-world"
  git -C "$tmp/hello-world" switch -q -c dblock/fix-login
  jq -cn --arg cwd "$tmp/hello-world" '{prompt: "fix the login", cwd: $cwd, host: "claude", name: ""}' |
    AGENT_BABY_NAMES_OPTIONS="$(jq -cn --arg cache "$tmp/strategy-cache" --arg ask "$tmp/ask" '{cache: $cache, ask: $ask}')" \
      "$strategy" >"$tmp/output"
  [ "$(cat "$tmp/output")" = "fix-login" ]
  [ "$(grep '^[0-9]\. ' "$STUB_LOG")" = $'1. hello-world (the repo)\n2. fix-login (the branch)' ]
}

@test "runs from the core with each strategy's options, before emoji" {
  echo "fix-login 🔧" >"$tmp/pins"
  config "$(jq -cn --arg ask "$tmp/ask" --arg cache "$tmp/strategy-cache" --arg one "$tmp/one" --arg two "$tmp/two" \
    --arg pins "$tmp/pins" '{
    strategy: ["pick", "emoji"],
    strategies: {pick: {ask: $ask, cache: $cache, from: [$one, $two]}, ($two): {name: "fix-login"},
      emoji: {ask: "none", cache: $cache, pins: $pins}}}')"
  run "$bin" --host claude < <(input "fix the login")
  [ "$status" -eq 0 ]
  [ "$output" = "🔧 fix-login" ]
}
