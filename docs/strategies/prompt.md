# Prompt

`prompt` names a session after the answer of the host's small model to a question that you write. List it after other strategies to change the name they give, or on its own to name a session from its prompt.

```json
{
  "strategy": "prompt",
  "strategies": {
    "prompt": { "template": "Write a short name for a session about: {prompt}. Output only the name." }
  }
}
```

- In the template, `{prompt}` is the first 1000 characters of the prompt, `{name}` the name so far, `{cwd}` the folder the session runs in, and `{host}` `claude` or `copilot`.
- The name is the first line of the answer, without the spaces, quotes, or backticks around it, and at most 80 characters.
- Without a template, or without an answer, the name so far is kept, so a strategy listed before `prompt` still names the session.
- Unlike `topic`, `prompt` also runs when there is a name so far, so the template decides whether to keep it. A session already named in the host is still left alone.

## Options

| Option     | Default                                              | Description                                                                                                                             |
| ---------- | ---------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| `template` | none                                                 | The question to ask, with the placeholders above.                                                                                       |
| `ask`      | `auto`                                               | `auto` for the host's small model, `none` to ask nothing, or a command that reads the question on standard input and prints the answer. |
| `model`    | `{"claude": "haiku", "copilot": "claude-haiku-4.5"}` | The model that `auto` asks in Claude Code and in Copilot CLI. Set one host to keep the other's default.                                 |
| `cache`    | `~/.cache/agent-baby-names`                          | The folder the model runs in, which other strategies can share. `prompt` stores nothing there, so every new session asks again.         |

## Examples

The model writes each answer, so yours may differ.

| Template                                                                                                       | Prompt                       | Name so far   | Name               |
| -------------------------------------------------------------------------------------------------------------- | ---------------------------- | ------------- | ------------------ |
| "Write a short name for a session about: {prompt}. Output only the name."                                      | "why is my laptop fan loud"  | none          | `Loud Laptop Fan`  |
| "If {prompt} mentions a ticket number, output {name} prefixed with it, such as 42-{name}; else output {name}." | "fix ticket 42 in the login" | `hello-world` | `42-hello-world`   |
| "Translate {name} to French. Output only the translation."                                                     | any                          | `hello-world` | `bonjour-le-monde` |
| "Output {name} in Title Case."                                                                                 | any                          | `hello-world` | `Hello World`      |
