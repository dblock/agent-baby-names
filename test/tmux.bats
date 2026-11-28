#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  strategy="$root/strategies/tmux/strategy.sh"
  # A fake tmux that records each call.
  script "$tmp/stubs/tmux" <<'TMUX'
#!/bin/bash
echo "tmux $*" >>"$STUB_LOG"
[[ -z "${TMUX_FAIL:-}" ]] || { echo "no server running" >&2; exit 1; }
TMUX
  export TMUX=/tmp/tmux-501/default,123,0 TMUX_PANE=%3
}

name() {
  jq -cn --arg name "$1" '{prompt: "x", cwd: "/", host: "claude", name: $name}' | "$strategy"
}

@test "renames the window of the host's pane and keeps the name" {
  run name "👋 hello-world"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  [ "$(cat "$STUB_LOG")" = "tmux rename-window -t %3 -- 👋 hello-world" ]
}

@test "a name that starts with a hyphen stays a name" {
  name "-n" >/dev/null
  [ "$(cat "$STUB_LOG")" = "tmux rename-window -t %3 -- -n" ]
}

@test "does nothing outside tmux or without a name" {
  [ -z "$(TMUX="" name hello-world)" ]
  [ -z "$(TMUX_PANE="" name hello-world)" ]
  [ -z "$(name "")" ]
  [ ! -s "$STUB_LOG" ]
}

@test "does nothing without tmux, and a failing tmux keeps the name" {
  rm "$tmp/stubs/tmux"
  mkdir -p "$tmp/bin"
  local tool
  # Wrappers rather than links, since Git Bash copies a linked program away from the DLLs it needs.
  for tool in jq awk dirname readlink; do
    printf '#!%s\nexec %q "$@"\n' "$BASH" "$(type -P "$tool")" >"$tmp/bin/$tool"
    chmod +x "$tmp/bin/$tool"
  done
  run env PATH="$tmp/bin" "$BASH" "$strategy" <<<'{"name": "hello-world"}'
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  script "$tmp/stubs/tmux" <<<$'#!/bin/bash\nexit 1'
  run name hello-world
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "runs from the core last, keeping the name" {
  config '{"strategy": ["directory", "tmux"]}'
  mkdir -p "$tmp/hello-world"
  run "$bin" < <(input x "$tmp/hello-world")
  [ "$output" = "hello-world" ]
  [ "$(cat "$STUB_LOG")" = "tmux rename-window -t %3 -- hello-world" ]
}
