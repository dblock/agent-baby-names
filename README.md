<img src="assets/logo.svg" alt="A baby's head whose face is a terminal prompt" width="160">

# Agent Baby Names

[![Test](https://github.com/dblock/agent-baby-names/actions/workflows/test.yml/badge.svg)](https://github.com/dblock/agent-baby-names/actions/workflows/test.yml) [![Lint](https://github.com/dblock/agent-baby-names/actions/workflows/lint.yml/badge.svg)](https://github.com/dblock/agent-baby-names/actions/workflows/lint.yml) [![Package](https://github.com/dblock/agent-baby-names/actions/workflows/package.yml/badge.svg)](https://github.com/dblock/agent-baby-names/actions/workflows/package.yml)

A plugin for Claude Code and GitHub Copilot CLI that names each new session after what it works on, such as `📧 gmail-toggle` or `🔊 loud-laptop-fan`. You choose how names are made, or write your own. Read the [introductory blog post](https://code.dblock.org/2026/11/27/naming-claude-code-and-copilot-sessions-after-their-project.html) for the story behind it.

<https://github.com/user-attachments/assets/9a372d70-9a9e-41f0-8807-adb266d7e747>

<sub>Agents Are People Too: three real sessions named by the `pick` strategy. See [promo](promo/README.md) for how it was made.</sub>

## Installation

The plugin is in the [dblock marketplace](https://github.com/dblock/agent-marketplace), which you add once.

### Claude Code

```sh
claude plugin marketplace add dblock/agent-marketplace
claude plugin install agent-baby-names@dblock
```

In Claude Code 2.1.275 and later, you can also run `/plugin install agent-baby-names --marketplace dblock/agent-marketplace` in a session.

### GitHub Copilot CLI

```sh
copilot plugin marketplace add dblock/agent-marketplace
copilot plugin install agent-baby-names@dblock
```

Copilot CLI runs plugin hooks only in folders you have trusted.

Copilot CLI also needs session-management tools enabled so the agent can name the session. Run `/settings sessionManagementTools.enabled on`, or invoke `/agent-baby-names:babyname --setup` to ask the agent to enable it while preserving your other settings. Restart Copilot afterward. This enables peer-session access as well as renaming. Plugin installation does not change this global setting automatically. In Claude Code, `/babyname --setup` explains that no additional host setup is needed.

### Requirements

- Bash. [jq](https://jqlang.org/) is used when it is installed, but it isn't required.
- On Windows, Git Bash, which comes with [Git for Windows](https://gitforwindows.org/). The Copilot CLI hook finds Git Bash automatically, even when the WSL `bash` comes first on `PATH`. It checks `COPILOT_BASH_PATH`, Git on `PATH`, the Git for Windows registry entries, and standard installation folders. For a custom installation it cannot find, set `COPILOT_BASH_PATH` to Git Bash's `bash.exe`.

## Usage

Start a session and send a prompt. The first prompt names the session, such as `🔊 loud-laptop-fan` for "why is my laptop so loud". By default, the host's small model, such as Haiku, writes the topic and picks the emoji.

Sessions that already have a name are left alone, unless you ask for a new one with `/babyname`, the plugin's [`babyname`](skills/babyname/SKILL.md) skill:

| Type                  | To                                                                        |
| --------------------- | ------------------------------------------------------------------------- |
| `/babyname --setup`   | Set up host prerequisites, if needed, with the agent's help.              |
| `/babyname --init`    | Create a configuration file, then change it with the agent's help.        |
| `/babyname --config`  | See the configuration, with an explanation of each strategy.              |
| `/babyname --list`    | See the built-in strategies, marking the ones you use.                    |
| `/babyname <words>`   | Name the session again after a few words, such as `/babyname lint cache`. |
| `/babyname --version` | See the version.                                                          |
| `/babyname --help`    | See the version and these requests.                                       |

You can type `agent baby name` instead of `/babyname`. If the host lists the skill as `/agent-baby-names:babyname`, use that command with the same words or options. To name a session from its conversation instead, use the host's own `/rename`.

The rename tool in Copilot CLI preserves user-chosen session names and cannot override them. If an explicit naming request generates a name but the tool does not apply it, the agent explains the limitation and gives you `/rename <generated name>` to run by hand. It does not change session metadata to bypass that protection.

### Examples

<https://github.com/user-attachments/assets/a650ddbc-4070-443d-9946-073782ed6852>

<sub>Claude Code with `["git-clone", "topic", "emoji"]`: each prompt names a checkout, which becomes the session's name with an emoji.</sub>

<https://github.com/user-attachments/assets/18a7e7e6-b3e5-4364-b250-1a5111a56ed8>

<sub>Copilot CLI with `["git-clone", "topic", "emoji"]`: each new session names itself, then starts on its prompt.</sub>

## Configuration

Configuration is optional. It lives in `~/.config/agent-baby-names/config.json`, under `XDG_CONFIG_HOME` when that is set, or in the file that `AGENT_BABY_NAMES_CONFIG` names. Type `/babyname --init` to create one.

```json
{
  "strategy": ["git-clone", "topic", "emoji"],
  "strategies": {
    "git-clone": { "root": "~/code" }
  }
}
```

| Key          | Value                                                                                                          | Default              |
| ------------ | -------------------------------------------------------------------------------------------------------------- | -------------------- |
| `strategy`   | A strategy or a list of them: a built-in strategy below, or the path to [your own](docs/strategies/custom.md). | `["topic", "emoji"]` |
| `strategies` | The options of each strategy, under its name.                                                                  | `{}`                 |

The strategies run in order. Each one gets the name so far and keeps it, changes it, or gives one. The example above:

1. `git-clone` names the session after a checkout in `~/code` that the prompt mentions, or the one it runs in.
2. `topic` writes a topic when there is no checkout.
3. `emoji` puts an emoji before the name.

See [Recipes](docs/recipes.md) for more combinations. Configuration and information requests also work outside a session: `agent-baby-names --init`, `--config`, `--list`, `--version`, and `--help`. Host setup with `--setup` is available only through the session skill.

### Built-in Strategies

These name a session, unless an earlier strategy already did:

| Strategy                                        | Names a session                                                  | Asks a model |
| ----------------------------------------------- | ---------------------------------------------------------------- | ------------ |
| [`topic`](docs/strategies/topic.md)             | After a short topic of its prompt, such as `loud-laptop-fan`.    | Yes          |
| [`repo`](docs/strategies/repo.md)               | After the Git repository it runs in.                             | No           |
| [`git-clone`](docs/strategies/git-clone.md)     | After a checkout that the prompt mentions, else the current one. | No           |
| [`github-repo`](docs/strategies/github-repo.md) | After one of your GitHub repositories that the prompt mentions.  | No           |
| [`issue`](docs/strategies/issue.md)             | After a GitHub issue or pull request that the prompt mentions.   | No           |
| [`branch`](docs/strategies/branch.md)           | After the Git branch it runs on.                                 | No           |
| [`directory`](docs/strategies/directory.md)     | After the folder it runs in.                                     | No           |
| [`rules`](docs/strategies/rules.md)             | With the first of your rules that matches its prompt or folder.  | No           |
| [`baby-name`](docs/strategies/baby-name.md)     | With a baby name, such as `Olivia`.                              | No           |
| [`prompt`](docs/strategies/prompt.md)           | With the answer to a question that you write.                    | Yes          |
| [`pick`](docs/strategies/pick.md)               | With the best name from other strategies, or a topic.            | Yes          |

These change a name that an earlier strategy produced:

| Strategy                                  | Does                                                                       | Asks a model |
| ----------------------------------------- | -------------------------------------------------------------------------- | ------------ |
| [`emoji`](docs/strategies/emoji.md)       | Adds an emoji, such as `👋 hello-world`.                                   | Yes          |
| [`format`](docs/strategies/format.md)     | Rewrites the name with a template, such as `{repo}: {name}`.               | No           |
| [`truncate`](docs/strategies/truncate.md) | Shortens a long name, with an ellipsis.                                    | No           |
| [`unique`](docs/strategies/unique.md)     | Numbers a name given to another session recently, such as `hello-world-2`. | No           |
| [`tmux`](docs/strategies/tmux.md)         | Renames the tmux window after the session.                                 | No           |

## Contributing

See [CONTRIBUTING](CONTRIBUTING.md), [DESIGN](DESIGN.md), [RELEASING](RELEASING.md), [CHANGELOG](CHANGELOG.md), and [AGENTS](AGENTS.md).

## License

MIT, see the [license](LICENSE).
