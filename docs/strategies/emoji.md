# Emoji

`emoji` puts an emoji before the name a session already has, such as `👋 hello-world`. It names nothing on its own, so list it after a strategy that gives a name, as described in [Configuration](../../README.md#configuration).

```json
{
  "strategies": {
    "emoji": { "pins": "~/.config/agent-baby-names/emojis.txt" }
  }
}
```

- Pins choose an emoji yourself: a file of `<name> <emoji>` lines, using the lowercase-hyphenated name, such as `acme-widgets 🧩`. The bundled [`emojis.txt`](../../strategies/emoji/emojis.txt) pins `🏠` for `dotfiles`.
- For other names, the host's small model picks an emoji once, and the cache remembers it.
- Without a pin or an answer from the model, the emoji is 💬.

## Options

| Option     | Default                                              | Description                                                                                                                             |
| ---------- | ---------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `pins`     | [`emojis.txt`](../../strategies/emoji/emojis.txt)    | A file of `<name> <emoji>` lines that choose a name's emoji.                                                                            |
| `position` | `left`                                               | `left` to put the emoji before the name, or `right` to put it after.                                                                    |
| `cache`    | `~/.cache/agent-baby-names`                          | The folder for `emojis.txt`, the model's picks, which other strategies can share. The model also runs there.                            |
| `ask`      | `auto`                                               | `auto` for the host's small model, `none` to ask nothing, or a command that reads the question on standard input and prints the answer. |
| `model`    | `{"claude": "haiku", "copilot": "claude-haiku-4.5"}` | The model that `auto` asks in Claude Code and in Copilot CLI. Set one host to keep the other's default.                                 |

Picks in the cache's `emojis.txt` are `<name> <emoji>` lines that never expire: delete a line, or the file, for a new pick, or pin an emoji to override one.

## Examples

The model picks each emoji once, so yours may differ, apart from the pinned 🏠 for `dotfiles`.

| Name so far        | Name                 |
| ------------------ | -------------------- |
| `hello-world`      | `👋 hello-world`     |
| `dotfiles`, pinned | `🏠 dotfiles`        |
| `acme-widgets`     | `🧩 acme-widgets`    |
| `loud-laptop-fan`  | `🔊 loud-laptop-fan` |
| `Downloads`        | `📥 Downloads`       |
| none               | none                 |

With `"ask": "none"`, every name without a pin gets 💬, such as `💬 hello-world`. With `"position": "right"`, the emoji goes after the name, such as `hello-world 👋`.
