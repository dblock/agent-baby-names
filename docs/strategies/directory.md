# Directory

`directory` names a session after its folder, such as `my-project` for `~/source/my-project`. It asks no model, and leaves a session in `/` unnamed.

```json
{
  "strategy": "directory",
  "strategies": {
    "directory": { "prefix": "📁 " }
  }
}
```

It uses the folder's own name, so checkouts and worktrees of one repository get different names. Its [source](../../strategies/directory/strategy.sh) is a short example for [writing your own strategy](custom.md).

## Options

| Option   | Default | Description                  |
| -------- | ------- | ---------------------------- |
| `prefix` | none    | Text to put before the name. |

## Examples

| Working folder                        | `"directory"`    | With `"prefix": "📁 "` |
| ------------------------------------- | ---------------- | ---------------------- |
| `~/source/my-project`                 | `my-project`     | `📁 my-project`        |
| `~/source/hello-world/master`         | `master`         | `📁 master`            |
| `~/source/hello-world/implementation` | `implementation` | `📁 implementation`    |
| `/`                                   | none             | none                   |
