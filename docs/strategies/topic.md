# Topic

`topic` names a session after a short topic from the host's small model, such as `loud-laptop-fan`.

```json
{
  "strategy": "topic"
}
```

- The topic is two to four lowercase words joined by hyphens, from the first 1000 characters of the prompt.
- An empty prompt, or a model that gives no answer, leaves the session unnamed.
- A session that already has a name is left alone.

## Options

| Option  | Default                                              | Description                                                                                                                             |
| ------- | ---------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `ask`   | `auto`                                               | `auto` for the host's small model, `none` to ask nothing, or a command that reads the question on standard input and prints the answer. |
| `model` | `{"claude": "haiku", "copilot": "claude-haiku-4.5"}` | The model that `auto` asks in Claude Code and in Copilot CLI. Set one host to keep the other's default.                                 |
| `cache` | `~/.cache/agent-baby-names`                          | The folder the model runs in, which other strategies can share. `topic` stores nothing there, so every new session asks again.          |

## Examples

The model writes each topic, so yours may differ. The folder the session runs in does not matter.

| Prompt                      | Name                  |
| --------------------------- | --------------------- |
| "why is my laptop fan loud" | `loud-laptop-fan`     |
| "plan a weekend in Lisbon"  | `lisbon-weekend-trip` |
| "fix the flaky login test"  | `flaky-login-test`    |
| An empty prompt             | none                  |
