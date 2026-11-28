# Unique

`unique` adds a number to a name a session already has when it gave that name to another session recently, such as `hello-world-2` for the second session named `hello-world` in a day, so sessions in one repository or on one topic can be told apart. It names nothing on its own, so list it last, after the strategies that give and decorate a name, as described in [Configuration](../../README.md#configuration). It asks no model.

```json
{
  "strategy": ["repo", "emoji", "unique"],
  "strategies": {
    "unique": { "days": 7, "separator": " #" }
  }
}
```

The first session with a name keeps it, and later ones get the first free number from 2 on. Names are compared whole, as they are, so `👋 hello-world` and `hello-world` differ, which is why it goes after [`emoji`](emoji.md): before it, each numbered name would be a new name for `emoji` to find an emoji for.

## Options

| Option      | Default                     | Description                                                                                                                                                         |
| ----------- | --------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `days`      | `1`                         | The days to look back for names given before.                                                                                                                       |
| `separator` | `-`                         | The text between the name and its number.                                                                                                                           |
| `cache`     | `~/.cache/agent-baby-names` | The folder for `names.txt`, the names it gave, one `<time> <name>` line each, with the time in seconds since 1970. It forgets names older than `days` when it runs. |

## Examples

With `["repo", "unique"]`, for sessions in checkouts of `hello-world` on one day:

| Session | Name            | With `"separator": " #"` |
| ------- | --------------- | ------------------------ |
| First   | `hello-world`   | `hello-world`            |
| Second  | `hello-world-2` | `hello-world #2`         |
| Third   | `hello-world-3` | `hello-world #3`         |

The next day, with the default `"days": 1`, a session is `hello-world` again.
