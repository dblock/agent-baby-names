# GitHub Repo

`github-repo` names a session after a GitHub repository named in the prompt, or its own, such as `hello-world`. It knows all your repositories, including forks and those you have not cloned, and needs the [GitHub CLI](https://cli.github.com/), logged in with `gh auth login`.

```json
{
  "strategy": "github-repo",
  "strategies": {
    "github-repo": { "owners": ["acme"] }
  }
}
```

- It lists your repositories with `gh repo list`, adding those of the accounts in `owners`, and caches the list for a day. Listing hundreds of repositories takes a few seconds, once a day.
- If `gh` is missing or fails, it keeps the list it has.
- A repository named in the prompt wins over the checkout the session runs in. Names shorter than three characters are ignored.
- Outside a checkout, a prompt that names no repository leaves the session unnamed.
- A session that already has a name is left alone, without calling `gh`.

## Options

| Option   | Default                     | Description                                                                                                                                                                |
| -------- | --------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `owners` | none                        | Organizations or users whose repositories to add to your own.                                                                                                              |
| `cache`  | `~/.cache/agent-baby-names` | The folder for `github-repo.txt`, the list of repositories, which other strategies can share. With `owners`, the file is named after them, such as `github-repo-acme.txt`. |

The list is rebuilt after a day, and kept when `gh` fails; delete the file to rebuild it now.

## Examples

With `"owners": ["acme"]`, where you own `hello-world` and a fork of `spoon-knife`, and `acme` owns `acme_widgets`, none of them cloned:

| Prompt                        | Working folder                | Name           |
| ----------------------------- | ----------------------------- | -------------- |
| "speed up the hello-world CI" | `~`                           | `hello-world`  |
| "rebase my spoon-knife fork"  | `~`                           | `spoon-knife`  |
| "release acme_widgets"        | `~`                           | `acme-widgets` |
| "fix the build"               | `~/source/hello-world/master` | `hello-world`  |
| "why is my laptop fan loud"   | `~`                           | none           |
