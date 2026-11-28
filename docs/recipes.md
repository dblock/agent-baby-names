# Recipes

These configurations combine the [built-in strategies](../README.md#built-in-strategies) and [your own](strategies/custom.md) for common ways to name sessions. Each goes in `~/.config/agent-baby-names/config.json`.

## Task and Repository

Name a session after its task and say where it runs, such as `🔊 hello-world: loud-laptop-fan`:

```json
{
  "strategy": ["topic", "format", "truncate", "emoji"],
  "strategies": {
    "format": { "template": "{repo}: {name}" },
    "truncate": { "length": 40 }
  }
}
```

## One Name Per Branch

Name a session in a worktree after its branch and repository, such as `hello-world/fix-login`, and one on the default branch after the repository, such as `hello-world`:

```json
{
  "strategy": ["branch", "format", "repo"],
  "strategies": {
    "format": { "template": "{repo}/{name}" }
  }
}
```

[`format`](strategies/format.md) names nothing without a name, so on the default branch `repo` names the session.

## Issues First

Name a session after the GitHub issue or pull request its prompt mentions, such as `🐛 #26 Update dependencies`, else after a topic, keeping long titles short:

```json
{
  "strategy": ["issue", "topic", "truncate", "emoji"],
  "strategies": {
    "truncate": { "length": 32 }
  }
}
```

## Without a Model

Name sessions without sending the prompt to a model, after the repository, numbered when several run in a day, such as `hello-world-2`, with the tmux window renamed to match:

```json
{
  "strategy": ["rules", "repo", "baby-name", "unique", "tmux"],
  "strategies": {
    "rules": { "rules": [{ "prompt": "^(fix|debug) ", "name": "🐛 {folder}" }] }
  }
}
```

[`rules`](strategies/rules.md) names bug fixes `🐛 hello-world`, and [`baby-name`](strategies/baby-name.md) names a session outside a repository, such as one in `/`.

## Ticket Keys

Name a session after the first Jira or Linear ticket key in its prompt, such as `ABC-123`, with [your own strategy](strategies/custom.md), because ticket keys are case-sensitive and the expressions of [`rules`](strategies/rules.md) are not:

```sh
#!/bin/bash
# Names a session after the first ticket key in its prompt, such as ABC-123, unless it already has a name.
source "$AGENT_BABY_NAMES_ROOT/lib/json"
input="$(cat)"
[[ -z "$(json_value name <<<"$input")" ]] || exit 0
json_value prompt <<<"$input" | grep -oE '\b[A-Z][A-Z0-9]+-[0-9]+\b' | head -1
```

Saved as `~/bin/ticket` and listed first, it names "fix ABC-123" `hello-world/ABC-123` with `["~/bin/ticket", "branch", "repo", "format"]` and `"{repo}/{name}"`, and leaves prompts without a key to the strategies after it.

## Adjective and Animal

Name a session with a random adjective and animal, such as `brave-otter`, like [`baby-name`](strategies/baby-name.md) but with your own words:

```sh
#!/bin/bash
# Names a session with a random adjective and animal, such as brave-otter, unless it already has a name.
source "$AGENT_BABY_NAMES_ROOT/lib/json"
[[ -z "$(json_value name)" ]] || exit 0
adjectives=(brave calm eager fuzzy gentle happy jolly lucky quiet swift)
animals=(badger crane falcon gecko heron lynx otter panda tapir wombat)
echo "${adjectives[RANDOM % ${#adjectives[@]}]}-${animals[RANDOM % ${#animals[@]}]}"
```

## A File in the Prompt

A strategy can be written in any language. This one, in Python, names a session after the first file path in its prompt, such as `login.ts` for "why does src/app/login.ts crash":

```python
#!/usr/bin/env python3
"""Names a session after the first file path in its prompt, such as login.ts for src/app/login.ts."""
import json, re, sys

session = json.load(sys.stdin)
match = re.search(r"[\w./-]+/([\w-]+\.\w+)\b", session["prompt"])
if not session["name"] and match:
    print(match.group(1))
```
