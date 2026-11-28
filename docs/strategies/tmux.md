# Tmux

`tmux` renames the [tmux](https://github.com/tmux/tmux) window that Claude Code or Copilot CLI runs in after the name the session gets, such as `👋 hello-world`, so the window matches the session. It keeps the name as it is, and has no options.

```json
{
  "strategy": ["topic", "emoji", "tmux"]
}
```

List it last, so the window gets the final name. It renames the window that holds the host's pane, found from the `TMUX_PANE` that tmux gives the programs it runs, so it works when the host runs in tmux. Outside tmux, without `tmux` on the `PATH`, or without a name, it does nothing, and a `tmux` that fails leaves the session's name as it is. Renaming a window turns off its `automatic-rename` option, so tmux does not rename it back.

## Examples

| Strategy                         | Session name         | tmux window          |
| -------------------------------- | -------------------- | -------------------- |
| `["topic", "emoji", "tmux"]`     | `🔊 loud-laptop-fan` | `🔊 loud-laptop-fan` |
| `["repo", "tmux"]`               | `hello-world`        | `hello-world`        |
| `["repo", "tmux"]`, outside tmux | `hello-world`        | none                 |
