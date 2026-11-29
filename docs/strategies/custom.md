# Your Own Strategy

A strategy is any executable. Point `strategy` to its path, and put its options under the same path in `strategies`:

```json
{
  "strategy": "~/bin/name-session",
  "strategies": {
    "~/bin/name-session": { "style": "short" }
  }
}
```

- It reads `{"prompt", "cwd", "host", "name"}` JSON on standard input, where `host` is `claude` or `copilot`, and `name` is the name that the strategies before it gave, or empty.
- `AGENT_BABY_NAMES_OPTIONS` holds its options as JSON, and `AGENT_BABY_NAMES_STRATEGIES` those of every strategy, under their names.
- It prints a new name, or nothing to keep the name so far. Only the first line counts.
- A non-zero exit status leaves the session unnamed.
- A strategy that finds a name usually leaves an existing one alone, and one that decorates a name, like [`emoji`](emoji.md), changes it.

`AGENT_BABY_NAMES_ROOT` is the plugin's folder, so a Bash strategy can source `lib/json` there to read and write JSON whether or not jq is installed:

- `json_value` prints the value at a path of object keys, such as `json_value prompt`.
- `json_values` prints each element of an array.
- `json_compact` prints a value as compact JSON.
- `json_read` reads several top-level keys into variables of the same names, such as `json_read prompt name`.
- `json_string` prints text as a JSON string.

```sh
#!/bin/bash
# Names a session after the first three words of its prompt, unless it already has a name.
source "$AGENT_BABY_NAMES_ROOT/lib/json"
input="$(cat)"
[[ -z "$(json_value name <<<"$input")" ]] || exit 0
json_value prompt <<<"$input" | tr -s '[:space:]' ' ' | cut -d' ' -f1-3
```

See the [directory strategy](../../strategies/directory/strategy.sh) for an example that reads its options, and [Recipes](../recipes.md) for more, such as one in Python.

## Examples

With that script saved as `~/bin/name-session`:

| Prompt                     | Name so far   | Name            |
| -------------------------- | ------------- | --------------- |
| "fix the flaky login test" | none          | `fix the flaky` |
| "fix the flaky login test" | `hello-world` | `hello-world`   |
| An empty prompt            | none          | none            |
