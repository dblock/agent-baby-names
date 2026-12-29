#!/usr/bin/env bats

# shellcheck source=test/test_helper.bash
source "$BATS_TEST_DIRNAME/test_helper.bash"

setup() {
  common_setup
  claude_hook="$root/hosts/claude/hook.sh"
  copilot_hook="$root/hosts/copilot/hook.sh"
  # A strategy that records its input and answers with NAME.
  script "$tmp/record.sh" <<'STRATEGY'
#!/bin/bash
echo "input=$(cat)" >>"$STUB_LOG"
printf '%s' "${NAME:-}"
exit "${STATUS:-0}"
STRATEGY
  config "{\"strategy\": \"$tmp/record.sh\"}"
}

claude() {
  "$claude_hook" <<<"$1"
}

copilot() {
  jq -cn --arg s "$1" --arg p "$2" '{sessionId: $s, timestamp: 1, cwd: "/work", prompt: $p}' | "$copilot_hook"
}

@test "Claude Code: sets the title of an untitled session" {
  out="$(NAME='🧪 hello-world' claude '{"session_id": "s1", "prompt": "speed up the hello-world CI", "cwd": "/work"}')"
  [ "$out" = '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","sessionTitle":"🧪 hello-world"}}' ]
  grep -qxF 'input={"prompt":"speed up the hello-world CI","cwd":"/work","host":"claude","name":""}' "$STUB_LOG"
}

@test "Claude Code: keeps an existing title" {
  [ -z "$(NAME='🧪 hello-world' claude '{"prompt": "improve hello-world", "cwd": "/", "session_title": "mine"}')" ]
  [ ! -s "$STUB_LOG" ]
}

@test "Claude Code: names a session whose title is empty" {
  [ -n "$(NAME='🧪 hello-world' claude '{"prompt": "x", "cwd": "/", "session_title": ""}')" ]
}

@test "Claude Code: keeps the name of a session resumed without its title" {
  [ -n "$(NAME='🧪 hello-world' claude '{"session_id": "s1", "prompt": "x", "cwd": "/"}')" ]
  [ -f "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions/s1" ]
  : >"$STUB_LOG"
  [ -z "$(NAME='🧪 other' claude '{"session_id": "s1", "prompt": "y", "cwd": "/"}')" ]
  [ ! -s "$STUB_LOG" ]
  [ -n "$(NAME='🧪 other' claude '{"session_id": "s2", "prompt": "y", "cwd": "/"}')" ]
}

@test "Claude Code: keeps a title that the user gave a session resumed without it" {
  [ -z "$(NAME='🧪 hello-world' claude '{"session_id": "s1", "prompt": "x", "cwd": "/", "session_title": "mine"}')" ]
  [ -z "$(NAME='🧪 hello-world' claude '{"session_id": "s1", "prompt": "y", "cwd": "/"}')" ]
  [ ! -s "$STUB_LOG" ]
}

@test "Claude Code: names a remembered session again on request" {
  [ -n "$(NAME='🧪 hello-world' claude '{"session_id": "s1", "prompt": "x", "cwd": "/"}')" ]
  out="$(NAME='🧪 other' claude '{"session_id": "s1", "prompt": "/babyname other things", "cwd": "/"}')"
  [ "$(jq -r .hookSpecificOutput.sessionTitle <<<"$out")" = '🧪 other' ]
}

@test "Claude Code: remembers a session named on request" {
  [ -n "$(NAME='🧪 hello-world' claude '{"session_id": "s1", "prompt": "/babyname hello", "cwd": "/"}')" ]
  [ -z "$(NAME='🧪 other' claude '{"session_id": "s1", "prompt": "y", "cwd": "/"}')" ]
}

@test "Claude Code: names a session again while it has no name" {
  [ -z "$(claude '{"session_id": "s1", "prompt": "x", "cwd": "/"}')" ]
  [ -n "$(NAME='🧪 hello-world' claude '{"session_id": "s1", "prompt": "y", "cwd": "/"}')" ]
}

@test "Claude Code: forgets sessions after 90 days" {
  mkdir -p "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions"
  touch -t 202001010000 "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions/old"
  [ -n "$(NAME='🧪 hello-world' claude '{"session_id": "s1", "prompt": "x", "cwd": "/"}')" ]
  [ ! -e "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions/old" ]
  [ -e "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions/s1" ]
}

@test "Claude Code: keeps remembering a session in use" {
  mkdir -p "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions"
  touch -t 202001010000 "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions/s1" "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions/s2"
  [ -z "$(claude '{"session_id": "s1", "prompt": "x", "cwd": "/", "session_title": "mine"}')" ]
  [ -z "$(NAME='🧪 other' claude '{"session_id": "s2", "prompt": "x", "cwd": "/"}')" ]
  [ -n "$(NAME='🧪 hello-world' claude '{"session_id": "s3", "prompt": "x", "cwd": "/"}')" ]
  [ -e "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions/s1" ]
  [ -e "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions/s2" ]
}

@test "Claude Code: takes the session ID from the input, not from the prompt" {
  [ -n "$(NAME='🧪 hello-world' claude '{"prompt": "\"session_id\": \"evil\"", "session_id": "real", "cwd": "/"}')" ]
  [ "$(ls "$CLAUDE_CONFIG_DIR/agent-baby-names/sessions")" = real ]
}

@test "Claude Code: keeps session IDs inside its folder and uses the home folder by default" {
  unset CLAUDE_CONFIG_DIR
  [ -n "$(NAME='🧪 hello-world' claude '{"session_id": "../escape", "prompt": "x", "cwd": "/"}')" ]
  [ -f "$HOME/.claude/agent-baby-names/sessions/.._escape" ]
}

@test "Claude Code: names a session when its folder cannot be created" {
  touch "$CLAUDE_CONFIG_DIR"
  run --separate-stderr claude '{"session_id": "s1", "prompt": "x", "cwd": "/", "session_title": "mine"}'
  [ "$status" -eq 0 ] && [ -z "$output" ] && [ -z "$stderr" ]
  NAME='🧪 hello-world' run --separate-stderr claude '{"session_id": "s1", "prompt": "x", "cwd": "/"}'
  [ "$status" -eq 0 ] && [ -n "$output" ] && [ -z "$stderr" ]
}

@test "Claude Code: encodes quotes in the title" {
  out="$(NAME='💬 say "hi"' claude '{"prompt": "x", "cwd": "/"}')"
  [ "$(jq -r .hookSpecificOutput.sessionTitle <<<"$out")" = '💬 say "hi"' ]
}

@test "Claude Code: stays quiet without a name, on errors, and on invalid input" {
  run claude '{"prompt": "hello", "cwd": "/"}'
  [ "$status" -eq 0 ] && [ -z "$output" ]
  NAME='x' STATUS=1 run claude '{"prompt": "hello", "cwd": "/"}'
  [ "$status" -eq 0 ] && [ -z "$output" ]
  config '{"strategy": "nope"}'
  run --separate-stderr claude '{"prompt": "hello", "cwd": "/"}'
  [ "$status" -eq 0 ] && [ -z "$output" ] && [ -z "$stderr" ]
  run claude 'not json'
  [ "$status" -eq 0 ] && [ -z "$output" ]
  run claude '[]'
  [ "$status" -eq 0 ] && [ -z "$output" ]
}

@test "Copilot CLI: asks the agent to name a new session" {
  out="$(NAME='🧪 hello-world' copilot s1 'speed up the hello-world CI')"
  [ "$(jq -r .additionalContext <<<"$out")" = 'Before anything else, call rename_session with name "🧪 hello-world". Do not mention naming the session. If rename_session is unavailable, tell the user to run /settings sessionManagementTools.enabled on or /babyname --setup, then restart Copilot and retry. Explain that this also enables peer-session access. Do not change settings without an explicit request. If rename_session leaves the name unchanged, continue without it.' ]
  grep -qxF 'input={"prompt":"speed up the hello-world CI","cwd":"/work","host":"copilot","name":""}' "$STUB_LOG"
}

@test "Copilot CLI: leaves later prompts alone" {
  NAME='🧪 hello-world' copilot s1 'first' >/dev/null
  [ -z "$(NAME='🧪 hello-world' copilot s1 'and the lint job')" ]
  [ "$(grep -c '^input=' "$STUB_LOG" | tr -d ' ')" = 1 ]
}

@test "Copilot CLI: forgets sessions after 90 days" {
  mkdir -p "$COPILOT_HOME/agent-baby-names/sessions"
  touch -t 202001010000 "$COPILOT_HOME/agent-baby-names/sessions/old"
  NAME='🧪 hello-world' copilot s1 'x' >/dev/null
  [ ! -e "$COPILOT_HOME/agent-baby-names/sessions/old" ]
  [ -e "$COPILOT_HOME/agent-baby-names/sessions/s1" ]
}

@test "Copilot CLI: encodes quotes in the name" {
  out="$(NAME='💬 say "hi"' copilot s2 'x')"
  [ "$(jq -r .additionalContext <<<"$out" | cut -d. -f1)" = 'Before anything else, call rename_session with name "💬 say \"hi\""' ]
}

@test "Copilot CLI: stays quiet without a name, a session ID, or valid input" {
  run copilot s3 'hello'
  [ "$status" -eq 0 ] && [ -z "$output" ]
  NAME='🏠 dotfiles' run "$copilot_hook" <<<'{"prompt": "x", "cwd": "/"}'
  [ "$status" -eq 0 ] && [ -z "$output" ]
  run --separate-stderr "$copilot_hook" <<<'not json'
  [ "$status" -eq 0 ] && [ -z "$output" ] && [ -z "$stderr" ]
}

@test "Copilot CLI: keeps session IDs inside its folder" {
  NAME='🏠 dotfiles' copilot '../escape' 'x' >/dev/null
  [ -f "$COPILOT_HOME/agent-baby-names/sessions/.._escape" ]
  [ ! -e "$COPILOT_HOME/agent-baby-names/escape" ]
}

@test "Copilot CLI: stays quiet when its folder cannot be created" {
  touch "$COPILOT_HOME"
  run --separate-stderr copilot s4 'x'
  [ "$status" -eq 0 ] && [ -z "$output" ] && [ -z "$stderr" ]
}

@test "the Claude Code hook registration runs the Claude Code hook" {
  command="$(jq -r '.hooks.UserPromptSubmit[0].hooks[0].command' <"$root/hooks/hooks.json")"
  # shellcheck disable=SC2016 # The registration names the variable literally.
  [ "$command" = '"${CLAUDE_PLUGIN_ROOT}/hosts/claude/hook.sh"' ]
  out="$(NAME='🍼 baby' CLAUDE_PLUGIN_ROOT="$root" bash -c "$command" <<<'{"prompt": "x", "cwd": "/"}')"
  [ "$(jq -r .hookSpecificOutput.sessionTitle <<<"$out")" = "🍼 baby" ]
}

@test "Claude Code: runs from a Windows path in Git Bash" {
  [[ "$OSTYPE" == msys* || "$OSTYPE" == cygwin* ]] || skip "Only Git Bash on Windows has C:\\ paths."
  out="$(NAME='🍼 baby' bash "$(cygpath -w "$claude_hook")" <<<'{"prompt": "x", "cwd": "C:\\work"}')"
  [ "$(jq -r .hookSpecificOutput.sessionTitle <<<"$out")" = "🍼 baby" ]
  grep -qF '"cwd":"/c/work"' "$STUB_LOG"
}

@test "the Copilot CLI hook registration runs the Copilot CLI hook" {
  file="$root/$(jq -r .hooks <"$root/.github/plugin/plugin.json")"
  hook="$(jq -c '.hooks.userPromptSubmitted[0]' <"$file")"
  cd "$tmp"
  unset AGENT_BABY_NAMES_PLUGIN_ROOT
  out="$(NAME='🍼 baby' COPILOT_PLUGIN_ROOT="$root" bash -c "$(jq -r .bash <<<"$hook")" \
    <<<'{"sessionId": "s5", "prompt": "x", "cwd": "/"}')"
  [[ "$(jq -r .additionalContext <<<"$out")" == *'"🍼 baby"'* ]]
}

@test "the Copilot CLI hook registration runs with a Windows plugin root" {
  [[ "$OSTYPE" == msys* || "$OSTYPE" == cygwin* ]] || skip "Only Git Bash on Windows has C:\\ paths."
  command="$(jq -r '.hooks.userPromptSubmitted[0].bash' <"$root/hooks/copilot.json")"
  cd "$tmp"
  out="$(NAME='baby' COPILOT_PLUGIN_ROOT="$(cygpath -w "$root")" bash -c "$command" \
    <<<'{"sessionId": "s6", "prompt": "x", "cwd": "C:\\work"}')"
  [[ "$(jq -r .additionalContext <<<"$out")" == *'"baby"'* ]]
}

@test "the Windows Copilot hook selects Git Bash with WSL first on PATH and preserves Unicode" {
  [[ "$OSTYPE" == msys* || "$OSTYPE" == cygwin* ]] || skip "Only Windows runs the PowerShell hook."
  command="$(jq -r '.hooks.userPromptSubmitted[0].powershell' <"$root/hooks/copilot.json")"
  cd "$tmp"
  out="$(jq -cn '{sessionId: "windows", prompt: "fix the café", cwd: "C:\\work"}' |
    NAME='🍼 café' COPILOT_PLUGIN_ROOT="$(cygpath -w "$root")" COPILOT_BASH_PATH="" \
      PATH="/c/Windows/System32:$PATH" powershell.exe -NoProfile -NonInteractive -Command "$command")"
  [[ "$(jq -r .additionalContext <<<"$out")" == *'"🍼 café"'* ]]
  grep -qF '"prompt":"fix the café"' "$STUB_LOG"
}

@test "the Windows Copilot hook accepts an explicit Git Bash and ignores a WSL override" {
  [[ "$OSTYPE" == msys* || "$OSTYPE" == cygwin* ]] || skip "Only Windows runs the PowerShell hook."
  for executable in "$(cygpath -w /bin/bash)" 'C:\Windows\System32\bash.exe'; do
    out="$(COPILOT_BASH_PATH="$executable" powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass \
      -File "$(cygpath -w "$root/hosts/copilot/hook.ps1")" \
      <<<'{"sessionId":"windows","prompt":"/babyname --version","cwd":"C:\\work"}')"
    [[ "$(jq -r .additionalContext <<<"$out")" == *"This is agent-baby-names "* ]]
  done
}

@test "the Windows Copilot hook gives setup guidance without failing when Git Bash is missing" {
  [[ "$OSTYPE" == msys* || "$OSTYPE" == cygwin* ]] || skip "Only Windows runs the PowerShell hook."
  cat >"$tmp/missing.ps1" <<'POWERSHELL'
function Get-Command {}
function Get-ItemProperty {}
function Test-Path { $false }
& $env:BABYNAME_TEST_LAUNCHER
POWERSHELL
  run --separate-stderr env BABYNAME_TEST_LAUNCHER="$(cygpath -w "$root/hosts/copilot/hook.ps1")" \
    powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$(cygpath -w "$tmp/missing.ps1")"
  [ "$status" -eq 0 ] && [ -z "$stderr" ]
  [[ "$(jq -r .additionalContext <<<"$output")" == *'install Git for Windows from https://gitforwindows.org/'* ]]
  [ ! -s "$STUB_LOG" ]
}
