# Format

`format` rewrites the name a session already has with a template, such as `hello-world: loud-laptop-fan` for `loud-laptop-fan` with `"{repo}: {name}"`, so a name can show both what a session works on and where. It names nothing on its own, so list it after a strategy that gives a name, as described in [Configuration](../../README.md#configuration). It asks no model and keeps no cache.

```json
{
  "strategy": ["topic", "format", "emoji"],
  "strategies": {
    "format": { "template": "{repo}: {name}" }
  }
}
```

The template's placeholders are:

- `{name}`, the name so far.
- `{repo}`, the repository that [`repo`](repo.md) gives.
- `{branch}`, the Git branch without the part up to the last slash, like [`branch`](branch.md), but also on a default branch.
- `{folder}`, the name of the session's folder.
- `{host}`, `claude` or `copilot`.
- `{date}`, today's date, such as `2026-11-28`.

A placeholder without a value, such as `{branch}` outside a checkout, is left empty, and an unknown one leaves the session unnamed.

## Options

| Option     | Default  | Description                    |
| ---------- | -------- | ------------------------------ |
| `template` | `{name}` | The template for the new name. |

## Examples

For a session on the `dblock/fix-login` branch of `hello-world`, named `loud-laptop-fan` so far:

| Template          | Name                           |
| ----------------- | ------------------------------ |
| `{repo}: {name}`  | `hello-world: loud-laptop-fan` |
| `{repo}/{branch}` | `hello-world/fix-login`        |
| `{name} ({host})` | `loud-laptop-fan (claude)`     |
| `{date} {name}`   | `2026-11-28 loud-laptop-fan`   |
