# Baby Name

`baby-name` names a session with a baby name, such as `Olivia`, picked from a [list of 147 given names](../../strategies/baby-name/names.txt). It asks no model, uses no network, and keeps no cache, so it is the quickest way to tell sessions apart when their tasks or repositories do not matter.

```json
{
  "strategy": ["baby-name", "emoji"],
  "strategies": {
    "baby-name": { "names": "~/.config/agent-baby-names/names.txt", "pick": "folder" }
  }
}
```

By default each session gets a random name, and two sessions can get the same one. With `"pick": "folder"`, every session in a checkout, or in a folder outside one, gets the same name, which stays the same until the list changes. A session that already has a name is left alone.

## Options

| Option  | Default                                             | Description                                                                                                        |
| ------- | --------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| `names` | [`names.txt`](../../strategies/baby-name/names.txt) | A file of names, one per line. Blank lines and lines that start with `#` are skipped; an empty list names nothing. |
| `pick`  | `random`                                            | `random` for a new name each session, or `folder` for the same name for every session in a checkout or folder.     |

## Examples

Random picks differ from session to session, so yours will too.

| Strategy                               | Name          |
| -------------------------------------- | ------------- |
| `"baby-name"`                          | `Olivia`      |
| `["baby-name", "emoji"]`               | `🌸 Daisy`    |
| `["repo", "baby-name"]`, in a checkout | `hello-world` |
| `["repo", "baby-name"]`, in `/`        | `Theo`        |
