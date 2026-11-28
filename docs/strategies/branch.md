# Branch

`branch` names a session after the Git branch its checkout is on, without the part up to the last slash, such as `fix-login` for `dblock/fix-login`. It asks no model and keeps no cache.

```json
{
  "strategy": ["branch", "repo"],
  "strategies": {
    "branch": { "ignore": ["main", "master", "staging"] }
  }
}
```

A branch names one task, so sessions in the worktrees of one repository get different names, where [`repo`](repo.md) gives them all the repository's name. On a default branch, a detached HEAD, or outside a checkout, `branch` names nothing, so list a strategy after it to name those sessions, such as `repo` in this example. To show the repository too, follow it with [`format`](format.md) and `"{repo}/{name}"`. A session that already has a name is left alone.

## Options

| Option   | Default                                  | Description                                                        |
| -------- | ---------------------------------------- | ------------------------------------------------------------------ |
| `full`   | `false`                                  | `true` to keep the whole branch name, such as `dblock/fix-login`.  |
| `ignore` | `["main", "master", "trunk", "develop"]` | The branches to name nothing on, which the next strategy can name. |

## Examples

With `["branch", "repo"]`, in checkouts of `hello-world`:

| Branch                 | Name          | With `"full": true`    |
| ---------------------- | ------------- | ---------------------- |
| `dblock/fix-login`     | `fix-login`   | `dblock/fix-login`     |
| `feature/ui/dark-mode` | `dark-mode`   | `feature/ui/dark-mode` |
| `master`               | `hello-world` | `hello-world`          |
| A detached HEAD        | `hello-world` | `hello-world`          |
