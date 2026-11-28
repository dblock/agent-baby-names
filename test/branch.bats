#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  strategy="$root/strategies/branch/strategy.sh"
  clone "$tmp/foo" https://github.com/octocat/foo.git
  git -C "$tmp/foo" -c user.name=Test -c user.email=test@example.com commit -q --allow-empty -m Start
}

name() {
  jq -cn --arg cwd "${1:-$tmp/foo}" --arg name "${3:-}" '{prompt: "x", cwd: $cwd, host: "claude", name: $name}' |
    AGENT_BABY_NAMES_OPTIONS="${2:-}" "$strategy"
}

@test "names a session after its branch, without the part up to the last slash" {
  git -C "$tmp/foo" switch -q -c dblock/fix-login
  mkdir -p "$tmp/foo/lib"
  [ "$(name "$tmp/foo/lib")" = "fix-login" ]
  git -C "$tmp/foo" switch -q -c feature/ui/dark-mode
  [ "$(name)" = "dark-mode" ]
  git -C "$tmp/foo" switch -q -c plain
  [ "$(name)" = "plain" ]
}

@test "full keeps the whole branch name" {
  git -C "$tmp/foo" switch -q -c dblock/fix-login
  [ "$(name "$tmp/foo" '{"full": true}')" = "dblock/fix-login" ]
}

@test "names a linked worktree after its own branch" {
  git -C "$tmp/foo" worktree add -q -b dblock/windows "$tmp/foo-windows"
  [ "$(name "$tmp/foo-windows")" = "windows" ]
}

@test "names nothing on a default branch" {
  [ -z "$(name)" ]
  for branch in main trunk develop; do
    git -C "$tmp/foo" switch -q -c "$branch"
    [ -z "$(name)" ]
  done
}

@test "ignore chooses the branches to name nothing on" {
  git -C "$tmp/foo" switch -q -c staging
  [ -z "$(name "$tmp/foo" '{"ignore": ["staging"]}')" ]
  [ -z "$(name "$tmp/foo" '{"ignore": "staging"}')" ]
  git -C "$tmp/foo" switch -q master
  [ "$(name "$tmp/foo" '{"ignore": []}')" = "master" ]
}

@test "names nothing on a detached HEAD, outside a checkout, without a folder, or for a missing folder" {
  git -C "$tmp/foo" switch -q --detach
  [ -z "$(name)" ]
  mkdir -p "$tmp/notes"
  [ -z "$(name "$tmp/notes")" ]
  [ -z "$(name "")" ]
  [ -z "$(name "$tmp/missing")" ]
}

@test "keeps a name it is given" {
  git -C "$tmp/foo" switch -q -c dblock/fix-login
  [ -z "$(name "$tmp/foo" "" given)" ]
}

@test "runs from the core after another strategy" {
  git -C "$tmp/foo" switch -q -c dblock/fix-login
  config '{"strategy": ["branch", "repo"]}'
  run "$bin" < <(input x "$tmp/foo")
  [ "$output" = "fix-login" ]
  git -C "$tmp/foo" switch -q master
  run "$bin" < <(input x "$tmp/foo")
  [ "$output" = "foo" ]
}
