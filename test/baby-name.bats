#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  strategy="$root/strategies/baby-name/strategy.sh"
}

name() {
  jq -cn --arg cwd "${2-$tmp}" --arg name "${3:-}" '{prompt: "x", cwd: $cwd, host: "claude", name: $name}' |
    AGENT_BABY_NAMES_OPTIONS="${1:-}" "$strategy"
}

@test "picks a name from the bundled list" {
  output="$(name)"
  [ -n "$output" ]
  grep -qxF "$output" "$root/strategies/baby-name/names.txt"
}

@test "the bundled list has unique names without spaces" {
  [ "$(sort "$root/strategies/baby-name/names.txt" | uniq -d)" = "" ]
  run ! grep -q '[[:space:]]' "$root/strategies/baby-name/names.txt"
  [ "$(wc -l <"$root/strategies/baby-name/names.txt" | tr -d ' ')" -ge 100 ]
}

@test "random picks differ between sessions" {
  printf '%s\n' Ada Bo Cy Di >"$tmp/names.txt"
  options="{\"names\": \"$tmp/names.txt\"}"
  seen="$(for _ in $(seq 40); do name "$options"; done | sort -u | wc -l | tr -d ' ')"
  [ "$seen" -gt 1 ]
}

@test "names reads a file of names, skipping blank lines, comments, and spaces around names" {
  printf '# Mine\n\n  Grace  \n' >"$HOME/names.txt"
  [ "$(name '{"names": "~/names.txt"}')" = "Grace" ]
  printf 'Linus' >"$HOME/names.txt"
  [ "$(name '{"names": "~/names.txt"}')" = "Linus" ]
}

@test "an empty list names nothing, and a missing one fails" {
  printf '# None\n' >"$tmp/names.txt"
  [ -z "$(name "{\"names\": \"$tmp/names.txt\"}")" ]
  run name "{\"names\": \"$tmp/missing.txt\"}"
  [ "$status" -eq 1 ]
  [[ "$output" == *"does not exist."* ]]
}

@test "folder gives every session in a checkout the same name" {
  clone "$tmp/foo"
  mkdir -p "$tmp/foo/lib" "$tmp/bar"
  first="$(name '{"pick": "folder"}' "$tmp/foo")"
  [ -n "$first" ]
  [ "$(name '{"pick": "folder"}' "$tmp/foo/lib")" = "$first" ]
  [ "$(name '{"pick": "folder"}' "$tmp/foo")" = "$first" ]
  [ -n "$(name '{"pick": "folder"}' "$tmp/bar")" ]
  [ -z "$(name '{"pick": "folder"}' "")" ]
}

@test "an unknown pick fails" {
  run name '{"pick": "best"}'
  [ "$status" -eq 1 ]
  [ "$output" = "baby-name: pick must be random or folder." ]
}

@test "keeps a name it is given" {
  [ -z "$(name "" "$tmp" given)" ]
}
