# Tmux

`tmux` renames the host's [tmux](https://github.com/tmux/tmux) window to match the session, such as `👋 hello-world`. It keeps the session's name as it is, and has no options.

```json
{
  "strategy": ["topic", "emoji", "tmux"]
}
```

- List it last, so the window gets the final name.
- It renames the window that holds the host's pane, found from the `TMUX_PANE` that tmux gives the programs it runs.
- Outside tmux, without `tmux` on the `PATH`, or without a name, it does nothing, and a `tmux` that fails leaves the session's name as it is.
- Renaming a window turns off its `automatic-rename` option, so tmux does not rename it back.

## Examples

| Strategy                         | Session name         | tmux window          |
| -------------------------------- | -------------------- | -------------------- |
| `["topic", "emoji", "tmux"]`     | `🔊 loud-laptop-fan` | `🔊 loud-laptop-fan` |
| `["repo", "tmux"]`               | `hello-world`        | `hello-world`        |
| `["repo", "tmux"]`, outside tmux | `hello-world`        | none                 |
