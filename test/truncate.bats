#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  strategy="$root/strategies/truncate/strategy.sh"
}

name() {
  jq -cn --arg name "$1" '{prompt: "x", cwd: "/", host: "claude", name: $name}' |
    AGENT_BABY_NAMES_OPTIONS="${2:-}" "$strategy"
}

@test "keeps a name that fits" {
  [ "$(name "loud-laptop-fan")" = "loud-laptop-fan" ]
  forty="$(printf 'a%.0s' $(seq 40))"
  [ "$(name "$forty")" = "$forty" ]
}

@test "cuts a long name at the last separator in its second half, with an ellipsis" {
  [ "$(name "#25 Check that the Windows test job runs the Git Bash-only lines")" = "#25 Check that the Windows test job…" ]
  [ "$(name "loud-laptop-fan" '{"length": 12}')" = "loud-laptop…" ]
  [ "$(name "a_b/c-d" '{"length": 6}')" = "a_b…" ]
}

@test "cuts in the middle of a word without a separator in the second half" {
  [ "$(name "understanding" '{"length": 6}')" = "under…" ]
  [ "$(name "a bookkeeper" '{"length": 6}')" = "a boo…" ]
}

@test "counts emoji and other Unicode as one character each" {
  [ "$(name "🔊 loud-laptop-fan" '{"length": 10}')" = "🔊 loud…" ]
  [ "$(name "日本語のセッション名前" '{"length": 6}')" = "日本語のセ…" ]
}

@test "makes spaces in a row one" {
  [ "$(name "  🔊   loud	fan  ")" = "🔊 loud fan" ]
}

@test "ellipsis sets the ending" {
  [ "$(name "dark-room-fan" '{"length": 12, "ellipsis": "..."}')" = "dark-room..." ]
  [ "$(name "loud-laptop-fan" '{"length": 12, "ellipsis": ""}')" = "loud-laptop" ]
}

@test "fails for a length that is not a whole number longer than the ellipsis" {
  for options in '{"length": 1}' '{"length": "10"}' '{"length": 2.5}' '{"length": 3, "ellipsis": "..."}'; do
    run name "loud-laptop-fan" "$options"
    [ "$status" -eq 1 ]
    [ "$output" = "truncate: length must be a whole number longer than the ellipsis." ]
  done
}

@test "names nothing without a name" {
  [ -z "$(name "")" ]
}

@test "runs from the core last" {
  config '{"strategy": ["directory", "truncate"], "strategies": {"truncate": {"length": 8}}}'
  mkdir -p "$tmp/a-very-long-folder-name"
  run "$bin" < <(input x "$tmp/a-very-long-folder-name")
  [ "$output" = "a-very…" ]
}
