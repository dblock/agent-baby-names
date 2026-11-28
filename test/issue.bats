#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  strategy="$root/strategies/issue/strategy.sh"
  # A fake gh that records each call and prints the title of issue 26 of any repository.
  script "$tmp/stubs/gh" <<'GH'
#!/bin/bash
echo "gh $*" >>"$STUB_LOG"
[[ -z "${GH_FAIL:-}" ]] || { echo "gh: not logged in" >&2; exit 1; }
[[ "$*" == *"/issues/26 --jq .title" ]] || { echo "gh: Not Found (HTTP 404)" >&2; exit 1; }
echo "Update dependencies"
GH
}

name() {
  jq -cn --arg prompt "$1" --arg cwd "${2:-$tmp}" --arg name "${4:-}" \
    '{prompt: $prompt, cwd: $cwd, host: "claude", name: $name}' | AGENT_BABY_NAMES_OPTIONS="${3:-}" "$strategy"
}

@test "a linked issue or pull request" {
  [ "$(name "look at https://github.com/octocat/foo/issues/26 please")" = "#26 Update dependencies" ]
  grep -qxF 'gh api repos/octocat/foo/issues/26 --jq .title' "$STUB_LOG"
  [ "$(name "review https://github.com/octocat/bar/pull/26/files")" = "#26 Update dependencies" ]
  grep -qxF 'gh api repos/octocat/bar/issues/26 --jq .title' "$STUB_LOG"
}

@test "a linked issue on another host asks that host" {
  [ "$(name "fix https://ghe.example.com/acme/widgets/issues/26")" = "#26 Update dependencies" ]
  grep -qxF 'gh api --hostname ghe.example.com repos/acme/widgets/issues/26 --jq .title' "$STUB_LOG"
}

@test "an owner/repo#number reference" {
  [ "$(name "fix octocat/foo.js#26 today")" = "#26 Update dependencies" ]
  grep -qxF 'gh api repos/octocat/foo.js/issues/26 --jq .title' "$STUB_LOG"
  [ "$(name "octocat/foo#26")" = "#26 Update dependencies" ]
}

@test "a #number in the upstream, else origin, repository of the checkout" {
  clone "$tmp/foo" git@github.com:dblock/foo.git
  mkdir -p "$tmp/foo/lib"
  [ "$(name "fix #26" "$tmp/foo/lib")" = "#26 Update dependencies" ]
  grep -qxF 'gh api repos/dblock/foo/issues/26 --jq .title' "$STUB_LOG"
  git -C "$tmp/foo" remote add upstream https://github.com/octocat/foo/
  [ "$(name "#26, again" "$tmp/foo")" = "#26 Update dependencies" ]
  grep -qxF 'gh api repos/octocat/foo/issues/26 --jq .title' "$STUB_LOG"
  git -C "$tmp/foo" remote set-url upstream ssh://git@ghe.example.com/acme/foo.git
  [ "$(name "(#26)" "$tmp/foo")" = "#26 Update dependencies" ]
  grep -qxF 'gh api --hostname ghe.example.com repos/acme/foo/issues/26 --jq .title' "$STUB_LOG"
}

@test "the first mention names the session" {
  clone "$tmp/foo" https://github.com/octocat/foo.git
  name "fix https://github.com/octocat/first/issues/26 and octocat/second#26" >/dev/null
  grep -qF 'repos/octocat/first/' "$STUB_LOG"
  run ! grep -qF 'repos/octocat/second/' "$STUB_LOG"
}

@test "repo puts the repository before the number" {
  [ "$(name "octocat/foo#26" "$tmp" '{"repo": true}')" = "foo#26 Update dependencies" ]
}

@test "names nothing without a mention, a checkout, or a GitHub remote" {
  clone "$tmp/foo" https://github.com/octocat/foo.git
  for prompt in "fix the build" "issue 26" "color &#26;" "a/b#c" "see foo#26x" "go to step#26"; do
    [ -z "$(name "$prompt" "$tmp/foo")" ]
  done
  mkdir -p "$tmp/notes"
  [ -z "$(name "fix #26" "$tmp/notes")" ]
  [ -z "$(name "fix #26" "$tmp/missing")" ]
  clone "$tmp/local" /srv/git/local
  [ -z "$(name "fix #26" "$tmp/local")" ]
  [ "$(grep -c '^gh ' "$STUB_LOG" | tr -d ' ')" = 0 ]
}

@test "names nothing when gh fails or finds no title" {
  [ -z "$(name "octocat/foo#27")" ]
  [ -z "$(GH_FAIL=1 name "octocat/foo#26")" ]
  script "$tmp/stubs/gh" <<<$'#!/bin/bash\necho'
  [ -z "$(name "octocat/foo#26")" ]
}

@test "keeps a name it is given" {
  [ -z "$(name "octocat/foo#26" "$tmp" "" given)" ]
  [ "$(grep -c '^gh ' "$STUB_LOG" | tr -d ' ')" = 0 ]
}
