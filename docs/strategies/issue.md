# Issue

`issue` names a session after a GitHub issue or pull request that its prompt mentions, such as `#26 Update dependencies` for "fix #26", with the title that the [GitHub CLI](https://cli.github.com/) reads. It asks no model and keeps no cache.

```json
{
  "strategy": ["issue", "topic", "emoji"],
  "strategies": {
    "issue": { "repo": true }
  }
}
```

The prompt can link an issue or pull request, such as `https://github.com/octocat/hello-world/pull/26`, name it, such as `octocat/hello-world#26`, or give its number, such as `#26`, which belongs to the `upstream`, else `origin`, repository of the checkout the session runs in, so a fork checkout finds the issues of the repository it was forked from. The first one in the prompt names the session. Links to and remotes on GitHub Enterprise hosts ask that host. `gh` must be logged in; when the prompt mentions no issue or `gh` cannot read it, `issue` names nothing, so list a strategy after it to name those sessions, such as `topic` in this example. A session that already has a name is left alone.

## Options

| Option | Default | Description                                                                                   |
| ------ | ------- | --------------------------------------------------------------------------------------------- |
| `repo` | `false` | `true` to put the repository before the number, such as `hello-world#26 Update dependencies`. |

## Examples

In a checkout of `octocat/hello-world`:

| Prompt                                               | Name                      | With `"repo": true`                  |
| ---------------------------------------------------- | ------------------------- | ------------------------------------ |
| "fix #26"                                            | `#26 Update dependencies` | `hello-world#26 Update dependencies` |
| "review <https://github.com/octocat/widgets/pull/3>" | `#3 Add a logo`           | `widgets#3 Add a logo`               |
| "why does octocat/widgets#7 fail"                    | `#7 Flaky login test`     | `widgets#7 Flaky login test`         |
| "fix the build"                                      | none                      | none                                 |
