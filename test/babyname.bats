#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  claude_hook="$root/hosts/claude/hook.sh"
  copilot_hook="$root/hosts/copilot/hook.sh"
  version="$(sed -n 's/^VERSION="\(.*\)"$/\1/p' "$root/bin/agent-baby-names")"
  usage="The user asked agent-baby-names how to use it, with --help, without saying what this session is about, or with an option that it does not have. Reply only \"This is agent-baby-names $version. Type /babyname or agent baby name followed by a few words about this session to name it after them, /babyname --config to see the configuration, /babyname --init to set one up, /babyname --list to see the strategies, /babyname --version to see the version, or /rename to have the host name it from the conversation.\" and do nothing else."
  # A strategy that records its prompt and answers with NAME.
  script "$tmp/record.sh" <<'STRATEGY'
#!/bin/bash
jq -r .prompt >"$STUB_LOG.prompt"
printf '%s' "${NAME:-}"
STRATEGY
  config "{\"strategy\": \"$tmp/record.sh\"}"
}

# Runs the Claude Code hook with a prompt and an optional session title.
claude() {
  jq -cn --arg p "$1" --arg t "${2:-}" \
    '{session_id: "s1", cwd: "/work", prompt: $p} + if $t == "" then {} else {session_title: $t} end' |
    "$claude_hook"
}

# Runs the Copilot CLI hook with a prompt.
copilot() {
  jq -cn --arg p "$1" '{sessionId: "s1", timestamp: 1, cwd: "/work", prompt: $p}' | "$copilot_hook"
}

# Matches the expanded skill prompt Copilot passes to userPromptSubmitted hooks.
copilot_skill() {
  local prompt
  prompt="The user explicitly invoked the \"${2:-/agent-baby-names:babyname}\" skill. Follow its instructions now."
  prompt+=$'\n\n<skill-context name="babyname">\n'
  prompt+="Base directory for this skill: $root/skills/babyname"
  prompt+=$'\n\n# Baby Name\n\nFollow the naming hook context.\n'
  [[ $# -eq 0 ]] || prompt+=$'\n\nARGUMENTS: '"$1"$'\n'
  prompt+='</skill-context>'
  copilot "$prompt"
}

@test "Claude Code: names a titled session again after the text that follows the request, in any case" {
  out="$(NAME='🧹 lint-cache' claude '/babyname  cache the lint job ' 'old-name')"
  [ "$(cat "$STUB_LOG.prompt")" = 'cache the lint job' ]
  [ "$out" = '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","sessionTitle":"🧹 lint-cache","additionalContext":"agent-baby-names named this session \"🧹 lint-cache\" at the user'"'"'s request. Reply only \"Named the session 🧹 lint-cache.\" and do nothing else."}}' ]
  out="$(NAME='⚡ fast-ci' claude 'Agent  Baby NAME the fast CI' 'old-name')"
  [ "$(cat "$STUB_LOG.prompt")" = 'the fast CI' ]
  [ "$(jq -r .hookSpecificOutput.sessionTitle <<<"$out")" = '⚡ fast-ci' ]
}

@test "Claude Code: names an untitled session from a prompt that only looks like a request" {
  out="$(NAME='📝 naming-notes' claude 'agent baby named the file')"
  [ "$out" = '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","sessionTitle":"📝 naming-notes"}}' ]
  [ -z "$(NAME='x' claude 'agent baby named the file' 'old-name')" ]
  [ -z "$(NAME='x' claude 'please agent baby name' 'old-name')" ]
  [ -z "$(NAME='x' claude 'agent baby names are fun' 'old-name')" ]
  [ -z "$(NAME='x' claude '/babynames' 'old-name')" ]
  [ -z "$(NAME='x' claude '/other:babyname x' 'old-name')" ]
  [ -z "$(NAME='x' claude '/agent-baby-names:babynames x' 'old-name')" ]
}

@test "Claude Code and Copilot CLI: recognize the plugin's namespaced command" {
  out="$(NAME='lint-cache' claude '/agent-baby-names:babyname cache the lint job' 'old-name')"
  [ "$(jq -r .hookSpecificOutput.sessionTitle <<<"$out")" = 'lint-cache' ]
  [ "$(cat "$STUB_LOG.prompt")" = 'cache the lint job' ]
  out="$(NAME='fast-ci' copilot '/agent-baby-names:babyname the fast CI')"
  [[ "$(jq -r .additionalContext <<<"$out")" == *'"fast-ci"'* ]]
  [ "$(cat "$STUB_LOG.prompt")" = 'the fast CI' ]
}

@test "Copilot CLI: expanded skill with no arguments gives usage without naming the session" {
  out="$(NAME='wrong-name' copilot_skill)"
  [ "$(jq -r .additionalContext <<<"$out")" = "$usage" ]
  [ ! -e "$STUB_LOG.prompt" ]
  [ ! -e "$COPILOT_HOME/agent-baby-names/sessions/s1" ]
}

@test "Copilot CLI: expanded skill names an existing session using only its arguments" {
  NAME='first' copilot 'first task' >/dev/null
  words=$'cache the "lint" job\nARGUMENTS: keep this line'
  out="$(NAME='lint-cache' copilot_skill "$words")"
  [[ "$(jq -r .additionalContext <<<"$out")" == 'The user asked agent-baby-names to name this session.'*'"lint-cache"'* ]]
  [ "$(cat "$STUB_LOG.prompt")" = "$words" ]
  [ -z "$(NAME='wrong-name' copilot 'and the tests')" ]
}

@test "Copilot CLI: expanded skills preserve options and support the short command" {
  for option in --config --init --list --version --help --nope; do
    [ "$(copilot_skill "$option")" = "$(copilot "/babyname $option")" ]
  done
  [ "$(copilot_skill --help /babyname | jq -r .additionalContext)" = "$usage" ]
  [ ! -e "$STUB_LOG.prompt" ]
}

@test "Copilot CLI: does not treat another plugin's expanded skill as a naming request" {
  NAME='first' copilot 'first task' >/dev/null
  [ -z "$(NAME='wrong-name' copilot_skill --help /other:babyname)" ]
}

@test "Claude Code: explains how to name a session after a request with no text" {
  out="$(NAME='x' claude '/babyname' 'old-name')"
  [ "$(jq -r .hookSpecificOutput.additionalContext <<<"$out")" = "$usage" ]
  [ "$(jq -r '.hookSpecificOutput.sessionTitle // "none"' <<<"$out")" = 'none' ]
  [ ! -e "$STUB_LOG.prompt" ]
}

@test "Claude Code: stays quiet when no name is found" {
  [ -z "$(claude 'agent baby name the lint job' 'old-name')" ]
  config '{"strategy": "nope"}'
  run --separate-stderr claude 'agent baby name the lint job' 'old-name'
  [ "$status" -eq 0 ] && [ -z "$output" ] && [ -z "$stderr" ]
}

@test "Copilot CLI: names a session it named before again, after the text that follows the request" {
  NAME='first' copilot 'fix the flaky CI' >/dev/null
  out="$(NAME='🧹 lint-cache' copilot 'agent baby name cache the lint job')"
  [ "$(cat "$STUB_LOG.prompt")" = 'cache the lint job' ]
  [ "$(jq -r .additionalContext <<<"$out")" = 'The user asked agent-baby-names to name this session. Call rename_session with name "🧹 lint-cache", then reply only "Named the session 🧹 lint-cache." and do nothing else. If rename_session is unavailable or leaves the name unchanged, say that the session could not be named.' ]
}

@test "Copilot CLI: names a session on request on its first prompt, which is then not named again" {
  out="$(NAME='⚡ fast-ci' copilot '/babyname the fast CI')"
  [[ "$(jq -r .additionalContext <<<"$out")" == *'"⚡ fast-ci"'* ]]
  [ -z "$(NAME='x' copilot 'and the tests')" ]
}

@test "Copilot CLI: explains how to name a session after a request with no text, and stays quiet when no name is found" {
  out="$(NAME='x' copilot 'agent baby name')"
  [ "$(jq -r .additionalContext <<<"$out")" = "$usage" ]
  [ ! -e "$STUB_LOG.prompt" ]
  [ -z "$(copilot 'agent baby name the lint job')" ]
}

@test "Claude Code: shows the configuration for --config, and usage for an unknown option" {
  config '{"strategy": ["directory", "unique"]}'
  out="$(claude '/babyname --config' 'old-name')"
  [ "$(jq -r '.hookSpecificOutput.sessionTitle // "none"' <<<"$out")" = 'none' ]
  [ "$(jq -r .hookSpecificOutput.additionalContext <<<"$out")" = "The user asked agent-baby-names for its configuration, which agent-baby-names --config prints below. First read $root/docs/strategies/<strategy>.md for each bundled strategy in it, and $root/README.md for the configuration; a strategy given by path is the program at that path. Then keep the reply short and simple: copy the text verbatim into a code block, say in one line each what each strategy does, in order, and what its options change, and give one example of a name for a typical prompt, not for this request. If the text is an error, say in a line or two how to fix the configuration instead. Do not run agent-baby-names, change nothing, and do nothing else.

Config file: $tmp/config.json
Strategy: directory, unique
Options: {}" ]
  out="$(claude 'agent baby name --nope')"
  [ "$(jq -r .hookSpecificOutput.additionalContext <<<"$out")" = "$usage" ]
  out="$(claude '/babyname --help')"
  [ "$(jq -r .hookSpecificOutput.additionalContext <<<"$out")" = "$usage" ]
  [ "$(jq -r .additionalContext <<<"$(copilot 'agent baby name --help')")" = "$usage" ]
}

@test "Claude Code and Copilot CLI: write a configuration for --init, then ask how to change it" {
  rm "$AGENT_BABY_NAMES_CONFIG"
  out="$(claude '/babyname --init' 'old-name')"
  [ "$(jq -r '.hookSpecificOutput.sessionTitle // "none"' <<<"$out")" = 'none' ]
  [ "$(jq -r .hookSpecificOutput.additionalContext <<<"$out")" = "The user asked agent-baby-names to set up its configuration, and agent-baby-names --init, which writes a file with the default strategies unless there is one, prints below what it did and the configuration. First read $root/docs/strategies/<strategy>.md for each bundled strategy in it, and $root/README.md for the configuration; a strategy given by path is the program at that path. Then keep the reply short and simple: copy the text verbatim into a code block, say in one line each what each strategy does, in order, and what its options change, and give one example of a name for a typical prompt, not for this request. If the text is an error, say in a line or two how to fix the configuration instead. Then ask how the user would like to change the configuration, suggesting two or three bundled strategies or options that may suit them. When they answer, edit the file, keeping it a JSON object, and check it with $root/bin/agent-baby-names --config. Do nothing else until they answer.

Wrote $tmp/config.json.
Config file: $tmp/config.json
Strategy: topic, emoji
Options: {}" ]
  out="$(copilot 'agent baby name --init')"
  [[ "$(jq -r .additionalContext <<<"$out")" == *"

$tmp/config.json already exists, so it is unchanged.
Config file: $tmp/config.json"* ]]
}

@test "Claude Code and Copilot CLI: give the version for --version" {
  [ -n "$version" ]
  out="$(claude '/babyname --version' 'old-name')"
  [ "$(jq -r '.hookSpecificOutput.sessionTitle // "none"' <<<"$out")" = 'none' ]
  [ "$(jq -r .hookSpecificOutput.additionalContext <<<"$out")" = "The user asked which version of agent-baby-names this is. Reply only \"This is agent-baby-names $version.\" and do nothing else." ]
  [ "$(copilot 'agent baby name --version' | jq -r .additionalContext)" = "The user asked which version of agent-baby-names this is. Reply only \"This is agent-baby-names $version.\" and do nothing else." ]
}

@test "Claude Code and Copilot CLI: list the strategies for --list" {
  out="$(claude '/babyname --list' 'old-name')"
  [ "$(jq -r '.hookSpecificOutput.sessionTitle // "none"' <<<"$out")" = 'none' ]
  [ "$(jq -r .hookSpecificOutput.additionalContext <<<"$out")" = "The user asked agent-baby-names which strategies it has, which agent-baby-names --list prints below. Copy the text verbatim into a code block, then say in one line that /babyname --init sets up a configuration and /babyname --config explains the current one. Do not run agent-baby-names, change nothing, and do nothing else.

$("$root/bin/agent-baby-names" --list)" ]
  [[ "$(copilot 'agent baby name --list' | jq -r .additionalContext)" == *$'\n\nbaby-name      names a session'* ]]
}

@test "Copilot CLI: shows why a configuration is invalid for --config, and names the session on its next prompt" {
  config '[1]'
  out="$(copilot 'agent baby name --config')"
  [[ "$(jq -r .additionalContext <<<"$out")" == *"

agent-baby-names: $tmp/config.json is not a JSON object." ]]
  config "{\"strategy\": \"$tmp/record.sh\"}"
  [[ "$(NAME='first' copilot 'fix the flaky CI' | jq -r .additionalContext)" == *'"first"'* ]]
}
