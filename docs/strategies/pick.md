# Pick

`pick` asks the host's small model which other strategy's name fits the prompt, such as `fix-login`. When none fits, the model writes a short topic instead, such as `plan-lisbon-weekend`, all with one question.

```json
{
  "strategy": ["pick", "emoji"]
}
```

- The strategies in `from` run at the same time, each with its own options under `strategies` and an empty name, and give the candidates. Empty and repeated names, and those of strategies that fail, are left out.
- The model gets the first 1000 characters of the prompt, the folder, and the numbered candidates, each with the strategy that gave it. It answers with the number of one, which names the session as that strategy gave it, or with `0` and a title of two to four lowercase words joined by hyphens.
- A candidate fits only when it names what the prompt is about, and a repository only a prompt about the whole project, so a repository or a branch left from other work doesn't name an unrelated prompt.
- Any other answer, or none, picks the first candidate, so list `from` in the order to fall back in.
- Without a prompt, or with `"write": false` and only one candidate, it picks the first candidate without asking.
- The default candidates ask no model, so naming a session asks the model once, as [`topic`](topic.md) does. A strategy in `from` that asks a model, such as `topic` or [`prompt`](prompt.md), asks it too.
- `from` cannot include `pick`, and a session that already has a name is left alone.

## Options

| Option  | Default                                              | Description                                                                                                                             |
| ------- | ---------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `from`  | `["repo", "branch", "issue", "directory"]`           | The strategies to pick from, each a built-in strategy or the path to [your own](custom.md).                                             |
| `write` | `true`                                               | `false` to pick only from the candidates, without a title of the model's own.                                                           |
| `ask`   | `auto`                                               | `auto` for the host's small model, `none` to ask nothing, or a command that reads the question on standard input and prints the answer. |
| `model` | `{"claude": "haiku", "copilot": "claude-haiku-4.5"}` | The model that `auto` asks in Claude Code and in Copilot CLI. Set one host to keep the other's default.                                 |
| `cache` | `~/.cache/agent-baby-names`                          | The folder the model runs in, which other strategies can share. `pick` stores nothing there, so every new session asks again.           |

## Examples

The model picks each name, so yours may differ. These sessions run in `~/source/hello-world` on branch `dblock/fix-login`, with the default `from`.

| Prompt                         | Candidates                     | Name                      |
| ------------------------------ | ------------------------------ | ------------------------- |
| "fix the login redirect"       | `hello-world`, `fix-login`     | `fix-login`               |
| "add a README to hello-world"  | `hello-world`, `fix-login`     | `hello-world`             |
| "plan a weekend in Lisbon"     | `hello-world`, `fix-login`     | `plan-lisbon-weekend`     |
| "look at #26" in a GitHub repo | adds `#26 Update dependencies` | `#26 Update dependencies` |
| An empty prompt                | `hello-world`, `fix-login`     | `hello-world`             |
