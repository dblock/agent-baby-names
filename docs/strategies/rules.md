# Rules

`rules` names a session with the first of your rules that matches its prompt or folder, such as `🐛 bug` for any prompt that starts with "fix". It asks no model and keeps no cache, so it suits names you want the same every time.

```json
{
  "strategy": ["rules", "topic", "emoji"],
  "strategies": {
    "rules": {
      "rules": [
        { "prompt": "^(fix|debug) ", "name": "🐛 {folder}" },
        { "cwd": "/dotfiles($|/)", "name": "🏠 dotfiles" },
        { "prompt": "^deploy ([a-z-]+)", "name": "🚀 deploy {1}" }
      ]
    }
  }
}
```

A rule has a `prompt` and a `cwd`, which are [extended regular expressions](https://pubs.opengroup.org/onlinepubs/9799919799/basedefs/V1_chap09.html#tag_09_04) that the prompt and the session's folder must contain, matched without regard to case, and the `name` it gives. A rule without `prompt` or `cwd` matches any prompt or folder. In `name`, `{1}` to `{9}` are the groups that the `prompt` expression captured, and `{folder}` is the name of the session's folder. When no rule matches, `rules` names nothing, so list a strategy after it to name those sessions, such as `topic` in this example. A `rules` option that is not a list, a rule without a `name`, or an invalid expression leaves the session unnamed. A session that already has a name is left alone.

## Options

| Option  | Default | Description                                                    |
| ------- | ------- | -------------------------------------------------------------- |
| `rules` | none    | The list of `{"prompt", "cwd", "name"}` rules, tried in order. |

## Examples

With the rules above, in `~/source/hello-world`:

| Prompt                     | Name                  |
| -------------------------- | --------------------- |
| "fix the flaky login test" | `🐛 hello-world`      |
| "Deploy api to staging"    | `🚀 deploy api`       |
| "add a logo"               | a topic, from `topic` |

In `~/source/dotfiles`, every prompt that does not start with "fix" or "debug" names the session `🏠 dotfiles`.
