#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

# Each check runs with jq and with lib/json.awk under every awk found on PATH, such as BWK awk on macOS, mawk and gawk
# on Linux, and BusyBox awk, each as the only awk first on PATH.
setup() {
  common_setup
  implementations=("jq:$PATH" "awk:$PATH")
  [[ "$OSTYPE" != msys* && "$OSTYPE" != cygwin* ]] || return 0
  local awk
  for awk in gawk mawk nawk original-awk busybox; do
    command -v "$awk" >/dev/null || continue
    mkdir -p "$tmp/$awk"
    ln -s "$(command -v "$awk")" "$tmp/$awk/awk"
    implementations+=("awk:$tmp/$awk:$PATH")
  done
}

# Runs a lib/json function with each implementation, given its standard input and arguments.
each() {
  local stdin="$1" implementation
  shift
  for implementation in "${implementations[@]}"; do
    PATH="${implementation#*:}" AGENT_BABY_NAMES_JSON="${implementation%%:*}" bash -c \
      'source "$1" && shift && "$@"' _ "$root/lib/json" "$@" <<<"$stdin"
    echo "status $? with ${implementation%%:*} and $(PATH="${implementation#*:}" command -v awk)"
  done
}

# Checks that each implementation prints the expected output and succeeds.
expect() {
  local expected="$1" outputs
  shift
  outputs="$(each "$@")"
  [ "$outputs" = "$(for implementation in "${implementations[@]}"; do
    [[ -z "$expected" ]] || printf '%s\n' "$expected"
    echo "status 0 with ${implementation%%:*} and $(PATH="${implementation#*:}" command -v awk)"
  done)" ]
}

@test "prints a string with its escapes decoded" {
  expect $'q"b\\s/ \n\t\bé😀🍼' '{"a": "q\"b\\s\/ \n\t\b\u00e9\ud83d\ude00🍼"}' json_value a
}

@test "prints a value that is not a string as compact JSON" {
  expect '{"b":[1,true,null],"c":"x\\y"}' '{"a": { "b" : [ 1, true, null ], "c": "x\\y" }}' json_value a
  expect '-1.5' '{"a": -1.5}' json_value a
}

@test "follows a path of keys" {
  expect deep '{"a": {"x.y": {"C:\\bin": "deep"}}, "b": 1}' json_value a x.y 'C:\bin'
  expect 2 '{"a": 1, "a": 2}' json_value a
  expect yes '{"\u0061": "yes"}' json_value a
}

@test "prints nothing for a value that is missing, null, or false" {
  local key
  for key in missing null false "string x"; do
    # shellcheck disable=SC2086 # The last key is a path of two keys.
    expect "" '{"null": null, "false": false, "string": "s"}' json_value $key
  done
}

@test "prints each element of an array on its own line" {
  expect $'a\n1\n{"b":null}\nfalse\nnull' '{"list": ["a", 1, {"b": null}, false, null]}' json_values list
  expect one '{"list": "one"}' json_values list
  expect "" '{"list": []}' json_values list
}

@test "prints a value as compact JSON" {
  expect '{"a":[1,2],"b":"s p\"a"}' '  { "a" : [ 1 , 2 ] , "b" : "s p\"a" }  ' json_compact
  expect '"x\ty"' '{"a": "x\ty"}' json_compact a
  expect false '{"a": false}' json_compact a
  expect "" '{"a": null}' json_compact a
}

@test "reads several keys into variables at once" {
  # shellcheck disable=SC2016 # eval expands the variables.
  local show='json_read a b c d e && printf "[%s]\n" "$a" "$b" "$c" "$d" "$e"'
  expect $'[q"b\\s\n\t\bé😀 \\n]\n[{"x":[1,"y\\\\z"]}]\n[]\n[2]\n[]' \
    '{"a": "q\"b\\s\n\t\b\u00e9\ud83d\ude00 \\n", "b": {"x": [1, "y\\z"]}, "c": false, "d": 1, "d": 2, "e": null}' \
    eval "$show"
  expect $'[]\n[]\n[]\n[]\n[]' '"not an object"' eval "$show"
  # shellcheck disable=SC2016 # eval expands the variables.
  expect $'[]\n[1]' '{"b": {"a": 2}, "a\\": 3, "c": 1}' eval 'json_read a c && printf "[%s]\n" "$a" "$c"'
  run each '{"a": 1} {"b": 2}' json_read a
  [ "$(grep -c '^status 0 ' <<<"$output")" -eq 0 ]
}

@test "fails on input that is not one JSON value" {
  local doc
  for doc in '' '{' '{"a": 1} {"b": 2}' '[1,]' '{"a" 1}' '"x' 'tru' '{"a": "\x"}' $'{"a": "\t"}' '{"a": "\u12"}' \
    '{} x' '[1 2]' '{"a": 1,}' '-' $'"\\'; do
    run each "$doc" json_value a
    [ "$(grep -c '^status 0 ' <<<"$output")" -eq 0 ]
  done
}

@test "prints text as a JSON string" {
  expect '"plain 🍼"' "" json_string 'plain 🍼'
  expect '"q\"uo\\te\nnl\ttab\u0001"' "" json_string $'q"uo\\te\nnl\ttab\x01'
  expect '""' "" json_string ""
}

@test "uses jq when it is installed and awk without it" {
  [[ "$OSTYPE" != msys* && "$OSTYPE" != cygwin* ]] || skip "Git Bash copies programs instead of linking them."
  mkdir -p "$tmp/nojq"
  ln -s "$(command -v dirname)" "$tmp/nojq/dirname"
  # shellcheck disable=SC2016 # The inner shell expands these.
  run env -u AGENT_BABY_NAMES_JSON PATH="$tmp/nojq" "$(command -v bash)" -c 'source "$1" && echo "$_json_tool"' _ \
    "$root/lib/json"
  [ "$output" = awk ]
  # shellcheck disable=SC2016 # The inner shell expands these.
  run env -u AGENT_BABY_NAMES_JSON bash -c 'source "$1" && echo "$_json_tool"' _ "$root/lib/json"
  [ "$output" = jq ]
}
