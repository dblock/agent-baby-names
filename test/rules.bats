#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  strategy="$root/strategies/rules/strategy.sh"
}

name() {
  jq -cn --arg prompt "$1" --arg cwd "${2:-/work/hello-world}" --arg name "${4:-}" \
    '{prompt: $prompt, cwd: $cwd, host: "claude", name: $name}' | AGENT_BABY_NAMES_OPTIONS="$3" "$strategy"
}

@test "the first rule that matches the prompt names the session, without regard to case" {
  rules='{"rules": [{"prompt": "^fix ", "name": "🐛 bug"}, {"prompt": "release", "name": "🚀 release"}]}'
  [ "$(name "Fix the release script" /work "$rules")" = "🐛 bug" ]
  [ "$(name "cut a RELEASE" /work "$rules")" = "🚀 release" ]
  [ -z "$(name "add a logo" /work "$rules")" ]
}

@test "a rule can match the folder, or both the folder and the prompt" {
  rules='{"rules": [{"cwd": "/dotfiles", "prompt": "brew", "name": "🍺 brew"}, {"cwd": "/dotfiles($|/)", "name": "🏠 home"}]}'
  [ "$(name "update brew" /me/dotfiles/bin "$rules")" = "🍺 brew" ]
  [ "$(name "add an alias" /me/dotfiles "$rules")" = "🏠 home" ]
  [ -z "$(name "add an alias" /me/dotfiles-old "$rules")" ]
  [ -z "$(name "update brew" /work "$rules")" ]
}

@test "the name uses the groups that the prompt captured and the folder name" {
  rules='{"rules": [{"prompt": "^(deploy|ship) ([a-z]+)", "name": "{1} {2} in {folder}{3}"}]}'
  [ "$(name "Deploy api now" /work/hello-world "$rules")" = "Deploy api in hello-world" ]
  [ "$(name "ship web" / "$rules")" = "ship web in " ]
  [ "$(name "ship web" / '{"rules": [{"name": "{1}{folder}x"}]}')" = "x" ]
}

@test "names nothing without rules" {
  [ -z "$(name "fix it" /work "")" ]
  [ -z "$(name "fix it" /work '{"rules": []}')" ]
}

@test "fails for rules that are not a list, a rule without a name, or an invalid expression" {
  run name "fix it" /work '{"rules": {"name": "x"}}'
  [ "$status" -eq 1 ]
  [ "$output" = "rules: rules must be a list." ]
  run name "fix it" /work '{"rules": [{"prompt": "fix"}]}'
  [ "$output" = "rules: Rule 1 must have a name and text expressions." ]
  run name "fix it" /work '{"rules": [{"name": "a", "prompt": "nope"}, {"name": "b", "cwd": 3}]}'
  [ "$output" = "rules: Rule 2 must have a name and text expressions." ]
  run name "fix it" /work '{"rules": [{"name": "a", "prompt": "fix("}]}'
  [ "$status" -eq 1 ]
  [ "$output" = 'rules: "fix(" is not a valid expression.' ]
}

@test "keeps a name it is given" {
  [ -z "$(name "fix it" /work '{"rules": [{"name": "x"}]}' given)" ]
}

@test "runs from the core with its options" {
  config '{"strategy": ["rules", "repo"], "strategies": {"rules": {"rules": [{"prompt": "^why ", "name": "❓ question"}]}}}'
  run "$bin" < <(input "why is it slow" "$tmp")
  [ "$output" = "❓ question" ]
}
