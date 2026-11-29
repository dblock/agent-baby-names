# Truncate

`truncate` shortens a name longer than `length`, such as `#25 Check that the Windows test job…`. It names nothing on its own, so list it after the strategies that give and decorate a name, as described in [Configuration](../../README.md#configuration). It asks no model and keeps no cache.

```json
{
  "strategy": ["issue", "topic", "truncate", "emoji"],
  "strategies": {
    "truncate": { "length": 30 }
  }
}
```

- A shortened name ends with the ellipsis, and the length includes it.
- It cuts at the last space, hyphen, underscore, or slash in the name's second half, so words stay whole, else in the middle of a word.
- Spaces in a row become one, whatever the length.
- Each Unicode code point counts as one character, so an emoji usually counts as one or two.

## Options

| Option     | Default | Description                                                  |
| ---------- | ------- | ------------------------------------------------------------ |
| `length`   | `40`    | The longest name to keep, ellipsis included.                 |
| `ellipsis` | `…`     | The text that ends a shortened name, such as `...`, or none. |

## Examples

| Name so far                                                        | Length | Name                                   |
| ------------------------------------------------------------------ | ------ | -------------------------------------- |
| `loud-laptop-fan`                                                  | `40`   | `loud-laptop-fan`                      |
| `#25 Check that the Windows test job runs the Git Bash-only lines` | `40`   | `#25 Check that the Windows test job…` |
| `loud-laptop-fan`                                                  | `12`   | `loud-laptop…`                         |
| `understanding`                                                    | `6`    | `under…`                               |
