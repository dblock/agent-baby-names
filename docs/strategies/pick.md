# Pick

`pick` runs other strategies and asks the host's small model which of their names fits the prompt best, or, when none does, to write a short topic, all with one question. It names "fix the login redirect" in `~/source/hello-world` on branch `dblock/fix-login` `fix-login` rather than `hello-world`, and "plan a weekend in Lisbon" in the same checkout `plan-lisbon-weekend`.

```json
{
  "strategy": ["pick", "emoji"]
}
```

The strategies in `from` run at the same time, each with its own options under `strategies` and an empty name, and give the candidates; empty and repeated names, and those of strategies that fail, are left out. The model gets the first 1000 characters of the prompt, the folder, and the numbered candidates, each with the strategy that gave it, and answers with the number of one, which names the session as that strategy gave it, or with `0` and a title of two to four lowercase words joined by hyphens. A candidate fits only when it names what the prompt is about, and a repository only a prompt about the whole project, so a repository or a branch left from other work doesn't name an unrelated prompt. An answer that is neither, or no answer, picks the first candidate, so `from` lists them in the order to fall back in.

Without a prompt, `pick` names the session after the first candidate without asking, and with `write` set to `false` and only one candidate it asks nothing either. A session that already has a name is left alone, and `from` cannot include `pick`. The default candidates ask no model, so naming a session asks the model once, as [`topic`](topic.md) does; a strategy in `from` that asks a model, such as `topic` or [`prompt`](prompt.md), asks it too.

## Options

| Option  | Default                                              | Description                                                                                                                                               |
| ------- | ---------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `from`  | `["repo", "branch", "issue", "directory"]`           | The strategies whose names the model picks from, each a built-in strategy or the path to [your own](custom.md).                                           |
| `write` | `true`                                               | `false` to pick only from the candidates, without a title of the model's own.                                                                             |
| `ask`   | `auto`                                               | The model to ask: `auto` for the host's small model, `none` to ask nothing, or a command that reads the question on standard input and prints the answer. |
| `model` | `{"claude": "haiku", "copilot": "claude-haiku-4.5"}` | The model that `auto` asks for each host: `claude` in Claude Code and `copilot` in Copilot CLI. Set one host to keep the other's default.                 |
| `cache` | `~/.cache/agent-baby-names`                          | The folder that the model runs in, which can be shared with other strategies. `pick` stores nothing there, and every new session asks the model again.    |

## Examples

The model picks each name, so yours may differ. These sessions run in `~/source/hello-world` on branch `dblock/fix-login`, with the default `from`.

| Prompt                         | Candidates                     | Name                      |
| ------------------------------ | ------------------------------ | ------------------------- |
| "fix the login redirect"       | `hello-world`, `fix-login`     | `fix-login`               |
| "add a README to hello-world"  | `hello-world`, `fix-login`     | `hello-world`             |
| "plan a weekend in Lisbon"     | `hello-world`, `fix-login`     | `plan-lisbon-weekend`     |
| "look at #26" in a GitHub repo | adds `#26 Update dependencies` | `#26 Update dependencies` |
| An empty prompt                | `hello-world`, `fix-login`     | `hello-world`             |
