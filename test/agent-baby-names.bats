#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  # A strategy that records what it receives and answers with NAME.
  script "$tmp/record.sh" <<'STRATEGY'
#!/bin/bash
{
  echo "input=$(cat)"
  echo "options=$AGENT_BABY_NAMES_OPTIONS"
  echo "host=$AGENT_BABY_NAMES_HOST"
  echo "root=$AGENT_BABY_NAMES_ROOT"
} >>"$STUB_LOG"
printf '%b' "${NAME:-}"
exit "${STATUS:-0}"
STRATEGY
}

@test "--version prints the version" {
  run "$bin" --version
  [ "$status" -eq 0 ]
  [ "$output" = "agent-baby-names $(jq -r .version <"$root/package.json")" ]
}

@test "--help prints usage" {
  run "$bin" --help
  [ "$status" -eq 0 ]
  [[ "$output" == "Usage: agent-baby-names"* ]]
}

@test "an unknown argument prints usage to stderr and fails" {
  run --separate-stderr "$bin" --nope
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [[ "$stderr" == "Usage: agent-baby-names"* ]]
}

@test "--host needs a value" {
  run --separate-stderr "$bin" --host
  [ "$status" -eq 1 ]
  [ "$stderr" = "agent-baby-names: --host needs a value." ]
}

@test "--config prints the defaults without a configuration file, reading no input" {
  run --separate-stderr "$bin" --config </dev/null
  [ "$status" -eq 0 ] && [ -z "$stderr" ]
  [ "$output" = "Config file: $tmp/config.json, which does not exist, so the defaults apply.
Strategy: topic, emoji
Options: {}" ]
}

@test "--config prints the configured strategies and their options, and runs none" {
  config '{"strategy": ["directory", "unique"], "strategies": {"unique": {"start": 3}, "topic": {"model": "x"}}}'
  run --separate-stderr "$bin" --config
  [ "$status" -eq 0 ] && [ -z "$stderr" ]
  [ "$output" = "Config file: $tmp/config.json
Strategy: directory, unique
Options: {\"unique\":{\"start\":3},\"topic\":{\"model\":\"x\"}}" ]
  config "{\"strategy\": \"$tmp/record.sh\"}"
  run "$bin" --config
  [ "${lines[1]}" = "Strategy: $tmp/record.sh" ]
  [ ! -s "$STUB_LOG" ]
}

@test "--config fails on a configuration that cannot run" {
  config '[1]'
  run --separate-stderr "$bin" --config
  [ "$status" -eq 1 ] && [ -z "$output" ]
  [ "$stderr" = "agent-baby-names: $tmp/config.json is not a JSON object." ]
  config '{"strategy": "nope"}'
  run --separate-stderr "$bin" --config
  [ "$status" -eq 1 ] && [ "$stderr" = 'agent-baby-names: Unknown strategy "nope".' ]
}

@test "--init writes the default configuration when there is none, and prints it" {
  AGENT_BABY_NAMES_CONFIG="$tmp/new/dir/config.json" run --separate-stderr "$bin" --init </dev/null
  [ "$status" -eq 0 ] && [ -z "$stderr" ]
  [ "$output" = "Wrote $tmp/new/dir/config.json.
Config file: $tmp/new/dir/config.json
Strategy: topic, emoji
Options: {}" ]
  [ "$(cat "$tmp/new/dir/config.json")" = '{
  "strategy": ["topic", "emoji"]
}' ]
}

@test "--init leaves an existing configuration unchanged, and prints it or why it cannot run" {
  config '{"strategy": "directory"}'
  run --separate-stderr "$bin" --init
  [ "$status" -eq 0 ] && [ -z "$stderr" ]
  [ "${lines[0]}" = "$tmp/config.json already exists, so it is unchanged." ]
  [ "${lines[2]}" = "Strategy: directory" ]
  [ "$(cat "$AGENT_BABY_NAMES_CONFIG")" = '{"strategy": "directory"}' ]
  config '[1]'
  run --separate-stderr "$bin" --init
  [ "$status" -eq 1 ] && [ "$output" = "$tmp/config.json already exists, so it is unchanged." ]
  [ "$stderr" = "agent-baby-names: $tmp/config.json is not a JSON object." ]
}

@test "--init fails when it cannot write the configuration" {
  printf x >"$tmp/file"
  AGENT_BABY_NAMES_CONFIG="$tmp/file/config.json" run --separate-stderr "$bin" --init
  [ "$status" -eq 1 ] && [ -z "$output" ]
  [ "$stderr" = "agent-baby-names: Could not write $tmp/file/config.json." ]
}

@test "--list lists every bundled strategy with its description, marking the default ones without a configuration" {
  run --separate-stderr "$bin" --list </dev/null
  [ "$status" -eq 0 ] && [ -z "$stderr" ]
  # Bats leaves out the empty line before the footer.
  [ "${#lines[@]}" -eq "$(($(find "$root/strategies" -name strategy.sh | wc -l) + 1))" ]
  # shellcheck disable=SC2016 # The backticks are Markdown code, not command substitution.
  [ "${lines[0]}" = 'baby-name      names a session with a baby name, such as `Olivia`, picked from a list of 147 given names.' ]
  [[ "$output" == *$'\nemoji *        puts an emoji before the name a session already has,'* ]]
  [[ "$output" == *$'\ntopic *        names a session after a short topic'* ]]
  [[ "$output" == *$'\nrepo           names a session after the Git repository it runs in,'* ]]
  [ "${lines[${#lines[@]}-1]}" = "* is in the configuration. A strategy can also be a program of your own: see $root/docs/strategies/custom.md." ]
  for strategy in "$root"/strategies/*/; do
    strategy="${strategy%/}"
    [[ "$output" == *$'\n'"${strategy##*/} "* || "$output" == "${strategy##*/} "* ]]
  done
}

@test "--list marks the configured strategies, even in a configuration that cannot run" {
  config "{\"strategy\": \"repo\"}"
  run "$bin" --list
  [ "$status" -eq 0 ] && [ "$(grep -c ' \* ' <<<"$output")" -eq 1 ] && [[ "$output" == *$'\nrepo *  '* ]]
  config "{\"strategy\": [\"unique\", \"$tmp/record.sh\", \"nope\"], \"strategies\": [1]}"
  run "$bin" --list
  [ "$status" -eq 0 ] && [ "$(grep -c ' \* ' <<<"$output")" -eq 1 ] && [[ "$output" == *$'\nunique *  '* ]]
  config '[1]'
  run "$bin" --list
  [ "$status" -eq 0 ] && [ "$(grep -c ' \* ' <<<"$output")" -eq 2 ]
}

@test "the package, the manifests, and the script share one version" {
  version="$(jq -r .version <"$root/package.json")"
  [ "$("$bin" --version)" = "agent-baby-names $version" ]
  [ "$(jq -r .version <"$root/.claude-plugin/plugin.json")" = "$version" ]
  [ "$(jq -r .version <"$root/.github/plugin/plugin.json")" = "$version" ]
}

@test "the committed logo matches its generator" {
  diff <("$root/scripts/logo.sh") "$root/assets/logo.svg"
}

@test "runs a strategy given by path with its options, the input, and the host" {
  config "{\"strategy\": \"$tmp/record.sh\", \"strategies\": {\"$tmp/record.sh\": {\"greeting\": \"hi\"}}}"
  NAME='🍼 baby' run "$bin" --host claude < <(input "hello there" /work)
  [ "$status" -eq 0 ]
  [ "$output" = "🍼 baby" ]
  grep -qxF 'input={"prompt":"hello there","cwd":"/work","host":"claude","name":""}' "$STUB_LOG"
  grep -qxF 'options={"greeting":"hi"}' "$STUB_LOG"
  grep -qxF 'host=claude' "$STUB_LOG"
  grep -qxF "root=$root" "$STUB_LOG"
}

@test "expands ~ in a strategy path" {
  cp "$tmp/record.sh" "$HOME/mine.sh"
  config '{"strategy": "~/mine.sh"}'
  NAME='mine' run "$bin" < <(input x)
  [ "$output" = "mine" ]
  grep -qxF 'options={}' "$STUB_LOG"
  grep -qxF 'input={"prompt":"x","cwd":"/","host":"","name":""}' "$STUB_LOG"
}

@test "prints only the first line of the name, trimmed" {
  config "{\"strategy\": \"$tmp/record.sh\"}"
  NAME='  first name  \nsecond' run "$bin" < <(input x)
  [ "$output" = "first name" ]
}

@test "prints nothing when the strategy names nothing" {
  config "{\"strategy\": \"$tmp/record.sh\"}"
  NAME='  \n' run "$bin" < <(input x)
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "fails when the strategy fails" {
  config "{\"strategy\": \"$tmp/record.sh\"}"
  NAME='ignored' STATUS=3 run --separate-stderr "$bin" < <(input x)
  [ "$status" -eq 1 ]
  [ -z "$output" ]
  [ "$stderr" = "agent-baby-names: Strategy \"$tmp/record.sh\" failed with status 3." ]
}

@test "uses topic and emoji without a configuration file" {
  script "$tmp/stubs/claude" <<'STUB'
#!/bin/bash
question="$(cat)"
echo "$question" >>"$STUB_LOG"
case "$question" in
  *emoji*) echo "🍼" ;;
  *) echo "loud-fan" ;;
esac
STUB
  clone "$HOME/source/babynames/master" https://github.com/octocat/babynames.git
  run "$bin" --host claude < <(input "why is my laptop loud" "$HOME/source/babynames/master")
  [ "$status" -eq 0 ]
  [ "$output" = "🍼 loud-fan" ]
  grep -qF 'why is my laptop loud' "$STUB_LOG"
}

@test "passes strategies the Git Bash form of a Windows folder" {
  # Like cygpath in Git for Windows: C:\work\my-folder is /c/work/my-folder.
  script "$tmp/stubs/cygpath" <<'STUB'
#!/bin/bash
path="${2//\\//}"
[[ "$path" =~ ^([A-Za-z]):(.*)$ ]] && path="/$(tr '[:upper:]' '[:lower:]' <<<"${BASH_REMATCH[1]}")${BASH_REMATCH[2]}"
echo "$path"
STUB
  config '{"strategy": "directory"}'
  run "$bin" < <(input x 'C:\work\my-folder')
  [ "$output" = "my-folder" ]
}

@test "reads the configuration from the XDG config folder" {
  unset AGENT_BABY_NAMES_CONFIG
  mkdir -p "$XDG_CONFIG_HOME/agent-baby-names"
  echo '{"strategy": "directory"}' >"$XDG_CONFIG_HOME/agent-baby-names/config.json"
  run "$bin" < <(input x /work/my-folder)
  [ "$output" = "my-folder" ]
}

@test "reads the configuration from ~/.config without XDG_CONFIG_HOME" {
  unset AGENT_BABY_NAMES_CONFIG XDG_CONFIG_HOME
  mkdir -p "$HOME/.config/agent-baby-names"
  echo '{"strategy": "directory"}' >"$HOME/.config/agent-baby-names/config.json"
  run "$bin" < <(input x /work/my-folder)
  [ "$output" = "my-folder" ]
}

@test "runs a bundled strategy by name" {
  config '{"strategy": "directory", "strategies": {"directory": {"prefix": "👶 "}}}'
  run "$bin" < <(input x /work/my-folder)
  [ "$output" = "👶 my-folder" ]
}

@test "runs a list of strategies in order, each with the name so far" {
  script "$tmp/upper.sh" <<'STRATEGY'
#!/bin/bash
input="$(cat)"
echo "upper=$input" >>"$STUB_LOG"
jq -r '.name | ascii_upcase' <<<"$input"
STRATEGY
  config "{\"strategy\": [\"directory\", \"$tmp/record.sh\", \"$tmp/upper.sh\"]}"
  run "$bin" < <(input x /work/my-folder)
  [ "$status" -eq 0 ]
  [ "$output" = "MY-FOLDER" ]
  grep -qxF 'input={"prompt":"x","cwd":"/work/my-folder","host":"","name":"my-folder"}' "$STUB_LOG"
  grep -qxF 'upper={"prompt":"x","cwd":"/work/my-folder","host":"","name":"my-folder"}' "$STUB_LOG"
}

@test "a custom strategy reads its input with lib/json" {
  script "$tmp/words.sh" <<'STRATEGY'
#!/bin/bash
source "$AGENT_BABY_NAMES_ROOT/lib/json"
input="$(cat)"
[[ -z "$(json_value name <<<"$input")" ]] || exit 0
json_value prompt <<<"$input" | tr -s '[:space:]' ' ' | cut -d' ' -f1-3
STRATEGY
  config "{\"strategy\": \"$tmp/words.sh\"}"
  run "$bin" < <(input $'fix the\nflaky "login" test')
  [ "$output" = 'fix the flaky' ]
}

@test "a later strategy gets each strategy's own options" {
  config "{\"strategy\": [\"directory\", \"$tmp/record.sh\"], \"strategies\": {\"directory\": {\"prefix\": \"👶 \"}, \"$tmp/record.sh\": {\"n\": 1}}}"
  NAME='  \n' run "$bin" < <(input x /work/my-folder)
  [ "$output" = "👶 my-folder" ]
  grep -qxF 'options={"n":1}' "$STUB_LOG"
}

@test "combines the bundled strategies" {
  printf 'my-folder 🍼\n' >"$tmp/pins.txt"
  config "{\"strategy\": [\"repo\", \"topic\", \"emoji\"], \"strategies\": {\"emoji\": {\"pins\": \"$tmp/pins.txt\"}}}"
  mkdir -p "$tmp/my-folder"
  run "$bin" < <(input x "$tmp/my-folder")
  [ "$output" = "🍼 my-folder" ]
}

@test "checks every strategy before running any" {
  config "{\"strategy\": [\"$tmp/record.sh\", \"nope\"]}"
  run --separate-stderr "$bin" < <(input x)
  [ "$status" -eq 1 ]
  [ "$stderr" = 'agent-baby-names: Unknown strategy "nope".' ]
  [ ! -s "$STUB_LOG" ]
}

@test "stops at a strategy that fails" {
  config "{\"strategy\": [\"$tmp/record.sh\", \"directory\"]}"
  STATUS=2 run --separate-stderr "$bin" < <(input x /work/my-folder)
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}

@test "fails on an empty strategy list" {
  config '{"strategy": []}'
  run --separate-stderr "$bin" < <(input x)
  [ "$status" -eq 1 ]
  [ "$stderr" = "agent-baby-names: The strategy list in $AGENT_BABY_NAMES_CONFIG is empty." ]
}

@test "fails on an unknown strategy" {
  config '{"strategy": "nope"}'
  run --separate-stderr "$bin" < <(input x)
  [ "$status" -eq 1 ]
  [ "$stderr" = 'agent-baby-names: Unknown strategy "nope".' ]
}

@test "does not treat a strategy name as a path" {
  config '{"strategy": "../bin"}'
  run --separate-stderr "$bin" < <(input x)
  [ "$status" -eq 1 ]
  [ "$stderr" = 'agent-baby-names: Unknown strategy "../bin".' ]
  config '{"strategy": "Directory"}'
  run --separate-stderr "$bin" < <(input x)
  [ "$stderr" = 'agent-baby-names: Unknown strategy "Directory".' ]
}

@test "fails on a strategy path that is not executable" {
  touch "$tmp/plain.sh"
  config "{\"strategy\": \"$tmp/plain.sh\"}"
  run --separate-stderr "$bin" < <(input x)
  [ "$status" -eq 1 ]
  [ "$stderr" = "agent-baby-names: Unknown strategy \"$tmp/plain.sh\"." ]
}

@test "fails on a configuration that is not a JSON object" {
  config '["git-clone"]'
  run --separate-stderr "$bin" < <(input x)
  [ "$status" -eq 1 ]
  [ "$stderr" = "agent-baby-names: $AGENT_BABY_NAMES_CONFIG is not a JSON object." ]
  config '{ nope'
  run --separate-stderr "$bin" < <(input x)
  [ "$stderr" = "agent-baby-names: $AGENT_BABY_NAMES_CONFIG is not a JSON object." ]
}

@test "fails on strategy options that are not an object" {
  config '{"strategy": "directory", "strategies": {"directory": "nope"}}'
  run --separate-stderr "$bin" < <(input x)
  [ "$status" -eq 1 ]
  [ "$stderr" = "agent-baby-names: The value of \"directory\" in \"strategies\" in $AGENT_BABY_NAMES_CONFIG must be an object of options." ]
  config '{"strategies": ["nope"]}'
  run --separate-stderr "$bin" < <(input x)
  [ "$status" -eq 1 ]
  [ "$stderr" = "agent-baby-names: The strategies in $AGENT_BABY_NAMES_CONFIG must be an object." ]
}

@test "fails on input that is not a JSON object" {
  run --separate-stderr "$bin" <<<"not json"
  [ "$status" -eq 1 ]
  [ "$stderr" = "agent-baby-names: The input must be a JSON object." ]
  run --separate-stderr "$bin" <<<"42"
  [ "$stderr" = "agent-baby-names: The input must be a JSON object." ]
}

@test "a nested call names nothing" {
  config "{\"strategy\": \"$tmp/record.sh\"}"
  NAME='baby' AGENT_BABY_NAMES_NESTED=1 run "$bin" < <(input x)
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ ! -s "$STUB_LOG" ]
}

@test "names a session without jq" {
  [[ "$OSTYPE" != msys* && "$OSTYPE" != cygwin* ]] || skip "Git Bash copies programs instead of linking them."
  mkdir -p "$tmp/nojq"
  for tool in bash awk basename cat dirname head readlink sed; do ln -s "$(command -v "$tool")" "$tmp/nojq/$tool"; done
  config '{"strategy": ["directory"], "strategies": {"directory": {"prefix": "👶 "}}}'
  run --separate-stderr env -u AGENT_BABY_NAMES_JSON PATH="$tmp/nojq" "$tmp/nojq/bash" "$bin" < <(input x /work/my-folder)
  [ "$status" -eq 0 ]
  [ "$output" = "👶 my-folder" ]
}
