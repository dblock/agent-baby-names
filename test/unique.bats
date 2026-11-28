#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  strategy="$root/strategies/unique/strategy.sh"
  names="$XDG_CACHE_HOME/agent-baby-names/names.txt"
}

name() {
  jq -cn --arg name "$1" '{prompt: "x", cwd: "/", host: "claude", name: $name}' |
    AGENT_BABY_NAMES_OPTIONS="${2:-}" "$strategy"
}

@test "numbers a name given before, from the second session on" {
  [ "$(name hello-world)" = "hello-world" ]
  [ "$(name hello-world)" = "hello-world-2" ]
  [ "$(name hello-world)" = "hello-world-3" ]
  [ "$(name "👋 other")" = "👋 other" ]
  [ "$(cut -d' ' -f2- "$names")" = "$(printf '%s\n' hello-world hello-world-2 hello-world-3 "👋 other")" ]
}

@test "fills the first free number" {
  name hello-world >/dev/null
  echo "$(date +%s) hello-world-3" >>"$names"
  [ "$(name hello-world)" = "hello-world-2" ]
  [ "$(name hello-world)" = "hello-world-4" ]
}

@test "forgets names older than the days it looks back" {
  mkdir -p "$(dirname "$names")"
  now="$(date +%s)"
  printf '%s\n' "$((now - 90000)) hello-world" "$((now - 3600)) widgets" >"$names"
  [ "$(name hello-world)" = "hello-world" ]
  [ "$(wc -l <"$names" | tr -d ' ')" = 2 ]
  printf '%s\n' "$((now - 90000)) old" >>"$names"
  [ "$(name old '{"days": 2}')" = "old-2" ]
}

@test "separator sets the text before the number" {
  name "hello world" >/dev/null
  [ "$(name "hello world" '{"separator": " #"}')" = "hello world #2" ]
}

@test "matches whole names, not patterns" {
  name "a.b" >/dev/null
  [ "$(name "a-b")" = "a-b" ]
  [ "$(name "-n")" = "-n" ]
  [ "$(name "-n")" = "-n-2" ]
}

@test "cache sets the folder of names.txt" {
  name hello-world "{\"cache\": \"$tmp/unique\"}" >/dev/null
  [ -f "$tmp/unique/names.txt" ]
  [ ! -f "$names" ]
}

@test "fails for days that are not a whole number of days" {
  for options in '{"days": 0}' '{"days": "x"}' '{"days": 1.5}'; do
    run name hello-world "$options"
    [ "$status" -eq 1 ]
    [ "$output" = "unique: days must be a whole number of days." ]
  done
}

@test "names nothing without a name" {
  [ -z "$(name "")" ]
}

@test "runs from the core last" {
  config '{"strategy": ["directory", "unique"]}'
  mkdir -p "$tmp/hello-world"
  run "$bin" < <(input x "$tmp/hello-world")
  [ "$output" = "hello-world" ]
  run "$bin" < <(input x "$tmp/hello-world")
  [ "$output" = "hello-world-2" ]
}
