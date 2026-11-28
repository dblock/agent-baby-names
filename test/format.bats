#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  strategy="$root/strategies/format/strategy.sh"
  clone "$tmp/hello-world/master" https://github.com/octocat/hello-world.git
  git -C "$tmp/hello-world/master" -c user.name=Test -c user.email=test@example.com commit -q --allow-empty -m Start
  git -C "$tmp/hello-world/master" switch -q -c dblock/fix-login
}

name() {
  jq -cn --arg cwd "${3-$tmp/hello-world/master}" --arg name "${2-loud-laptop-fan}" \
    '{prompt: "x", cwd: $cwd, host: "copilot", name: $name}' |
    AGENT_BABY_NAMES_OPTIONS="$(jq -cn --arg t "$1" '{template: $t}')" "$strategy"
}

@test "fills in the name, repository, branch, folder, host, and date" {
  [ "$(name "{repo}: {name}")" = "hello-world: loud-laptop-fan" ]
  [ "$(name "{repo}/{branch}")" = "hello-world/fix-login" ]
  [ "$(name "{name} ({folder}, {host})")" = "loud-laptop-fan (master, copilot)" ]
  [ "$(name "{date} {name}")" = "$(date +%Y-%m-%d) loud-laptop-fan" ]
  [ "$(name "{name} {name}")" = "loud-laptop-fan loud-laptop-fan" ]
}

@test "leaves a placeholder without a value empty" {
  git -C "$tmp/hello-world/master" switch -q --detach
  [ "$(name "{name}@{branch}")" = "loud-laptop-fan@" ]
  [ "$(name "{name}|{repo}|{branch}|{folder}" loud /)" = "loud|||" ]
  [ "$(name "{name}|{branch}" loud "")" = "loud|" ]
}

@test "a name with braces is kept as it is" {
  [ "$(name "{repo}: {name}" "{branch} {nope}")" = "hello-world: {branch} {nope}" ]
}

@test "fails for an unknown placeholder" {
  run name "{name} {repository}"
  [ "$status" -eq 1 ]
  [ "$output" = "format: {repository} is not a placeholder." ]
}

@test "keeps the name without a template, and names nothing without a name" {
  [ "$(jq -cn '{prompt: "x", cwd: "/", name: "given"}' | "$strategy")" = "given" ]
  [ -z "$(name "{repo}: {name}" "")" ]
}

@test "runs from the core after a strategy that names" {
  config '{"strategy": ["branch", "format"], "strategies": {"format": {"template": "{repo}/{name}"}}}'
  run "$bin" < <(input x "$tmp/hello-world/master")
  [ "$output" = "hello-world/fix-login" ]
}
