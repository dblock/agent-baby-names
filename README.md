<img src="assets/logo.svg" alt="A baby's head whose face is a terminal prompt" width="160">

# Agent Baby Names

[![Test](https://github.com/dblock/agent-baby-names/actions/workflows/test.yml/badge.svg)](https://github.com/dblock/agent-baby-names/actions/workflows/test.yml) [![Lint](https://github.com/dblock/agent-baby-names/actions/workflows/lint.yml/badge.svg)](https://github.com/dblock/agent-baby-names/actions/workflows/lint.yml) [![Package](https://github.com/dblock/agent-baby-names/actions/workflows/package.yml/badge.svg)](https://github.com/dblock/agent-baby-names/actions/workflows/package.yml)

A plugin for Claude Code and GitHub Copilot CLI that names each new session after the project it works on, such as `📧 gmail-toggle`, using a naming strategy you can choose or write yourself. Read the [introductory blog post](https://code.dblock.org/2026/11/27/naming-claude-code-and-copilot-sessions-after-their-project.html) for the story behind it.

<https://github.com/user-attachments/assets/9a372d70-9a9e-41f0-8807-adb266d7e747>

<sub>Agents Are People Too: three real sessions named by the `pick` strategy. See [promo](promo/README.md) for how it was made.</sub>

## Installation

The plugin needs only Bash, and uses [jq](https://jqlang.org/) to read JSON when it is installed. On Windows it runs in Git Bash, which comes with [Git for Windows](https://gitforwindows.org/); GitHub Copilot CLI runs hooks with the first `bash` on `PATH`, so set `COPILOT_BASH_PATH` to Git Bash's `bash.exe` if the WSL `bash` comes first. It is listed in the [dblock marketplace](https://github.com/dblock/agent-marketplace), which you add once.

### Claude Code

```sh
claude plugin marketplace add dblock/agent-marketplace
claude plugin install agent-baby-names@dblock
```

Claude Code 2.1.275 and later can also install it in one step from a session with `/plugin install agent-baby-names --marketplace dblock/agent-marketplace`.

### GitHub Copilot CLI

```sh
copilot plugin marketplace add dblock/agent-marketplace
copilot plugin install agent-baby-names@dblock
```

Copilot CLI runs plugin hooks only in folders you have trusted.

## Usage

Start a session and send a prompt. The first prompt of a session without a name gives it one, and later prompts and sessions you have named yourself are left alone until you ask for a new name.

To name a session again, type `/babyname`, the plugin's [`babyname`](skills/babyname/SKILL.md) skill, or `agent baby name`, followed by a few words about the session, such as `/babyname the lint cache`. The configured strategies name the session after those words, and the agent only confirms it. To name a session from its conversation, use the host's own `/rename`.

By default, a session is named after a short topic of its first prompt, with an emoji, such as `🔊 loud-laptop-fan` for "why is my laptop so loud". The topic and emoji come from the host's small model, Haiku; use the `repo` strategy to name sessions after their repository without asking a model.

### Examples

<https://github.com/user-attachments/assets/a650ddbc-4070-443d-9946-073782ed6852>

<sub>Claude Code with `["git-clone", "topic", "emoji"]`: each prompt names a checkout, which becomes the session's name with an emoji.</sub>

<https://github.com/user-attachments/assets/18a7e7e6-b3e5-4364-b250-1a5111a56ed8>

<sub>Copilot CLI with `["git-clone", "topic", "emoji"]`: each new session renames itself, then starts on its prompt.</sub>

## Configuration

Configuration is optional and lives in `~/.config/agent-baby-names/config.json`, or under `XDG_CONFIG_HOME` when it is set. Set `AGENT_BABY_NAMES_CONFIG` to use another file. Type `/babyname --config` in a session, or run `agent-baby-names --config`, to check the configuration and see the file, strategies, and options in effect. Type `/babyname --init`, or run `agent-baby-names --init`, to write a file with the default strategies to start from, unless there is one; in a session, the agent then asks how you would like to change it. Type `/babyname --list`, or run `agent-baby-names --list`, to see the bundled strategies with a line about each, marking the ones you use, and `/babyname --help` for the requests it understands.

```json
{
  "strategy": ["git-clone", "topic", "emoji"],
  "strategies": {
    "git-clone": { "root": "~/code" }
  }
}
```

`strategy` is a strategy or a list of strategies, each the name of a built-in strategy below or the path to [your own strategy](docs/strategies/custom.md), any executable that prints a name. The strategies run in order, and each one gets the name so far and keeps it or changes it, so this example names a session after a checkout in `~/code` that the prompt mentions or that it runs in, else a topic, and then puts an emoji before the name. `strategies` holds each strategy's options under its name. See [Recipes](docs/recipes.md) for more combinations.

### Built-in Strategies

- [`baby-name`](docs/strategies/baby-name.md) picks a baby name, such as `Olivia`, without a model.
- [`branch`](docs/strategies/branch.md) uses the Git branch the session runs on.
- [`directory`](docs/strategies/directory.md) uses the folder the session runs in.
- [`emoji`](docs/strategies/emoji.md) adds an emoji, such as `👋 hello-world`.
- [`format`](docs/strategies/format.md) rewrites the name with a template, such as `{repo}: {name}`.
- [`git-clone`](docs/strategies/git-clone.md) uses a checkout named in the prompt, else the current one.
- [`github-repo`](docs/strategies/github-repo.md) uses one of your GitHub repositories named in the prompt.
- [`issue`](docs/strategies/issue.md) uses a GitHub issue or pull request named in the prompt.
- [`pick`](docs/strategies/pick.md) asks a model to pick the best name that other strategies give, or to write a topic.
- [`prompt`](docs/strategies/prompt.md) asks a model a question that you write.
- [`repo`](docs/strategies/repo.md) uses the repository the session runs in.
- [`rules`](docs/strategies/rules.md) uses the first of your rules that matches the prompt or folder.
- [`tmux`](docs/strategies/tmux.md) renames the tmux window after the session.
- [`topic`](docs/strategies/topic.md) asks a model for a short topic.
- [`truncate`](docs/strategies/truncate.md) shortens a long name, with an ellipsis.
- [`unique`](docs/strategies/unique.md) numbers a name given to another session recently, such as `hello-world-2`.

## Contributing

See [CONTRIBUTING](CONTRIBUTING.md), [DESIGN](DESIGN.md), [RELEASING](RELEASING.md), [CHANGELOG](CHANGELOG.md), and [AGENTS](AGENTS.md).

## License

MIT, see the [license](LICENSE).
