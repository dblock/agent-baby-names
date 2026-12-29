# Design

Agent Baby Names is a plugin for Claude Code and GitHub Copilot CLI that names a new session on its first prompt.

It is written in Bash, because a plugin is installed by cloning its repository and running its hook commands directly, with no build step. It reads JSON with jq when it is installed and with awk otherwise.

## Layers

- **Host adapters** (`hosts/claude`, `hosts/copilot`) are the hooks each host runs. They read the host's hook input, leave sessions that already have a name alone unless the user asks for a new one, ask the core for a name, and reply in the host's format. `lib/babyname` recognizes rename requests for both.
- **The core** (`bin/agent-baby-names`) reads the configuration, checks every configured strategy, runs them in order, and prints the name they leave.
- **Strategies** (`strategies/<name>`) decide the name.

A strategy is any executable that reads `{"prompt", "cwd", "host", "name"}` JSON on standard input, where `name` is the name so far, and receives its own options as JSON in `AGENT_BABY_NAMES_OPTIONS`. It prints a new name, or nothing to keep the name so far. The bundled strategies that read options source `lib/strategy`.

| Strategy      | What it does                                                                                                                                |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `repo`        | Uses the name of the Git repository the session runs in, with no model, cache, or options.                                                  |
| `branch`      | Uses the Git branch the checkout is on, and names nothing on a default branch so a later strategy can.                                      |
| `git-clone`   | Finds a local clone that the prompt mentions; shares `lib/repos` with `github-repo`.                                                        |
| `github-repo` | Finds a GitHub repository that the prompt mentions; shares `lib/repos` with `git-clone`.                                                    |
| `issue`       | Reads the title of a GitHub issue or pull request that the prompt mentions with `gh`.                                                       |
| `topic`       | Asks a model for a topic.                                                                                                                   |
| `pick`        | Runs other strategies at the same time through `lib/run`, which the core uses too, and asks a model once to pick the best or write a topic. |
| `rules`       | Gives the name of the first configured rule whose expressions match the prompt and folder.                                                  |
| `baby-name`   | Picks a name from a list, at random or by folder.                                                                                           |
| `prompt`      | Asks a model a question that the user writes as a template.                                                                                 |
| `format`      | Rewrites the name with a template that can add the repository, branch, folder, host, or date.                                               |
| `truncate`    | Shortens a long name in `truncate.awk`, which counts UTF-8 code points in the C locale, so it works the same in every awk.                  |
| `unique`      | Numbers a name it gave another session recently, remembering the names it gives.                                                            |
| `tmux`        | Renames the host's tmux window after the name and keeps it.                                                                                 |
| `emoji`       | Puts an emoji before the name.                                                                                                              |
| `directory`   | Uses the folder name; a minimal example.                                                                                                    |

## Combining Strategies

`strategy` is one strategy or a list, run as a pipeline: each strategy gets the name the ones before it left.

- Strategies that find a name, such as `repo`, `branch`, `git-clone`, `github-repo`, `issue`, `topic`, `pick`, `rules`, `baby-name`, and `directory`, keep a name they are given, so a list tries them in order until one finds a name.
- Strategies that decorate a name, such as `format`, `truncate`, `emoji`, or `unique`, change it.

One rule covers both kinds, so finding a name and adding an emoji are separate strategies that you can replace one at a time, rather than every repository strategy also asking for topics and emojis.

Every strategy also gets all the strategies' options in `AGENT_BABY_NAMES_STRATEGIES`, so `pick` runs its candidates with theirs. A strategy that `pick` runs gets `AGENT_BABY_NAMES_PICKING`, and `pick` does nothing while it is set.

The core checks every strategy before running any, so a typo in the list fails before a model is asked. The first failing strategy leaves the session unnamed.

## Configuration

Configuration lives in `~/.config/agent-baby-names/config.json`, under `XDG_CONFIG_HOME` when it is set; `AGENT_BABY_NAMES_CONFIG` points to another file. It is a file rather than environment variables because Claude Code sessions dispatched from its agent view do not inherit the shell environment.

A missing file means defaults. The default strategy is `["topic", "emoji"]`, so a new install names each session after its own task, such as `🔊 loud-laptop-fan`, rather than giving every session in a repository the same name. Topics and emojis come from the host's own small model, so the first prompt of a session goes to that model; `repo` names sessions without asking one. `git-clone` has no default `root`, because where checkouts live differs from person to person.

```json
{
  "strategy": ["git-clone", "topic", "emoji"],
  "strategies": {
    "git-clone": { "root": "~/source" },
    "topic": { "ask": "auto" }
  }
}
```

Each strategy is a bundled strategy name or a path to an executable, and its options are under that name in `strategies`. The `ask` option sets how a strategy that needs a model asks one:

- `"auto"` asks the host that ran the hook, using its small model.
- `"none"` turns asking off.
- Any other value is run as a command that reads the question on standard input.

## Plugin Manifests

Claude Code reads `.claude-plugin/plugin.json`. GitHub Copilot CLI reads `.github/plugin/plugin.json`, which it finds before `.claude-plugin/plugin.json`, so each host gets its own hook format.

The repository declares no marketplace of its own. The `dblock` marketplace in [dblock/agent-marketplace](https://github.com/dblock/agent-marketplace) lists it from GitHub, so one marketplace can hold several plugins without their names colliding.

## Hosts

- **Claude Code** passes `session_title` in the hook input, so its adapter names a session only while that is empty, and replies with `sessionTitle`. A resumed session can come back without its title, so the adapter also remembers the ID of each session that has one in `$CLAUDE_CONFIG_DIR/agent-baby-names/sessions` (default `~/.claude`), forgetting them 90 days after their last prompt, and leaves those alone.
- **Copilot CLI** passes no name and its hooks cannot set one, so its adapter remembers each session ID it has seen in `~/.copilot/agent-baby-names/sessions`, forgetting them after 90 days. On a session's first prompt it replies with `additionalContext` asking the agent to call `rename_session`.

Each host finds its hook through the plugin root. Claude Code expands `${CLAUDE_PLUGIN_ROOT}` in the hook command. Copilot CLI provides `COPILOT_PLUGIN_ROOT` in the hook's environment, so its registration uses that directly rather than mapping a custom variable through the hook's `env`. Copilot loads plugin hooks only in trusted folders. Both hosts read the marketplace and install the plugin from this repository's default branch.

Copilot CLI requires `sessionManagementTools.enabled` for the agent to rename a session. Installation does not change host settings. The `/babyname --setup` request explicitly opts in: the Copilot hook asks the agent to set that value in `$COPILOT_HOME/settings.json` (default `~/.copilot/settings.json`), preserve other settings, and verify the result. Invalid existing JSON or settings objects must be left unchanged. Setup explains the broader peer-session access and asks for a restart. An unavailable rename tool gives the manual enable command and this setup request instead of a generic naming failure. In Claude Code, the same request explains that no additional host setup is needed and leaves settings and the session title unchanged.

## Naming on Request

A prompt that starts with `/babyname`, the plugin's `babyname` skill, or `agent baby name`, in any case, names the session again, whether or not it has a name. The text after the request is the prompt that the strategies get.

- The skill has a name of its own because both hosts' `/rename`, and Claude Code's `/name`, never reach a plugin's hook and hide a plugin skill of the same name.
- Claude Code gives a hook a typed skill as the line the user typed, so one check in `lib/babyname` covers the skill and the phrase, including `/agent-baby-names:babyname`. Copilot CLI can expand the skill before running the hook; its adapter recognizes this plugin's skill context and extracts the trailing `ARGUMENTS:` text, or asks for usage when there are no arguments. The skill makes the request discoverable; its text, which the model sees only when the hook gave no name, says so.
- A request without any words asks the agent to explain how to name a session, rather than reading the session's history, because the hosts' `/rename` already names a session from its conversation and their history files are internal formats that can change.
- The strategies get the same input as for a new session, so a request that gives a session the name it has may make `unique` number it.

Claude Code ignores `sessionTitle` from a hook that blocks the prompt, so the Claude Code adapter sets the title and adds context asking the model only to confirm the name. The Copilot CLI adapter asks the agent to call `rename_session` and confirm.

For an explicit Copilot naming request, the agent confirms success only when the rename is applied. If the tool returns `applied: false` or leaves the name unchanged, the agent explains that the tool protects user-chosen names and provides the generated name in a manual `/rename` command. It must not claim a specific cause was verified unless the tool reports it, edit session metadata, or repeat the failed call. Automatic first-prompt naming remains silent when a rename is not applied.

### Options

Text after the request that starts with `--` is an option rather than words for a name, so that more can follow.

| Option      | What it does                                                                                                                                                                     |
| ----------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `--setup`   | Sets up host prerequisites: enables session-management tools with the agent's help in Copilot CLI, or explains that no additional host setup is needed in Claude Code.           |
| `--init`    | Writes the defaults, `{"strategy": ["topic", "emoji"]}`, when there is no config file, then shows and explains it like `--config` and asks how the user would like to change it. |
| `--config`  | Asks the agent to show and explain what `agent-baby-names --config` prints: the config file, the strategy list, and the strategies' options, or the error that stops them.       |
| `--list`    | Asks the agent to show what `agent-baby-names --list` prints: each bundled strategy with the first sentence of its documentation, marking those the configuration lists.         |
| `--version` | Asks the agent to give the version that `agent-baby-names --version` prints, so the user can tell which release the host loaded.                                                 |
| `--help`    | Gets the same usage reply as a request without words, as does an unknown option, starting with the version.                                                                      |

`--init` leaves an existing file alone, so it is safe to repeat. When the user answers, the agent edits the file and checks it with `--config`. The file is minimal so that the agent, with the strategies' documentation, suggests the options that matter to the user rather than every default.

For `--config`, the model shows the output verbatim and explains it short and simple: a line for each strategy in order with what its options change and one example name, or how to fix the error. It reads the strategies' documentation in `docs/strategies`, which ships with the plugin. This surfaces errors that the hook otherwise hides. A Claude Code hook that blocks the prompt could show the text without a model, but could not explain it, and Claude Code adds a header and the prompt around it.

`--list` takes each description from the strategy's documentation, which stays the one place that describes it. It reads the configuration only as far as it can, so the list still shows while the configuration is broken.

## JSON

Both hosts hand hooks JSON, but jq is not installed everywhere, so `lib/json` reads and writes JSON with jq when it is on `PATH` and with `lib/json.awk` otherwise. The scripts and Bash strategies call its functions rather than jq:

| Function        | What it does                                               |
| --------------- | ---------------------------------------------------------- |
| `json_value`    | Prints the value at a path of object keys.                 |
| `json_values`   | Prints each element of an array.                           |
| `json_compact`  | Prints the value as JSON.                                  |
| `json_read`     | Reads several top-level keys into variables with one call. |
| `json_string`   | Prints text as a JSON string.                              |
| `json_may_have` | Rules out a key whose quoted name is not in the text.      |

Their callers only take values apart and put strings together, so neither needs the query language of jq.

Each call starts jq or awk, which costs more than anything else the hook does before a model is asked. So `json_may_have` skips reading a key whose quoted name is not in the text, unless the text has a backslash that could escape it, and the default configuration, `{}`, needs no call to read. The core builds each strategy's input from strings, and a name or folder with nothing to escape becomes a JSON string without running either.

`lib/json.awk` is a strict parser in POSIX awk, run in the C locale so that each character is a byte. It works in BWK awk on macOS, mawk and gawk on Linux, BusyBox awk, and gawk in Git Bash. Its decoded strings go through Bash's `printf %b`, with `\u` escapes written as the octal escapes of their UTF-8 bytes, because awk implementations disagree on how `printf %c` writes a byte above 127.

The two can differ where JSON is loose: jq accepts numbers such as `01` and rewrites `1e3` as `1000`, while the awk parser rejects the first and keeps the second as written. `AGENT_BABY_NAMES_JSON=jq` or `awk` picks one, which the tests use.

## Windows

On Windows both hosts run the hooks in Git Bash, so the same scripts run there. Copilot CLI starts `hosts/copilot/hook.ps1` in PowerShell first, which finds Git Bash through `COPILOT_BASH_PATH`, Git on `PATH`, the Git for Windows registry entries, or standard installation folders. It checks for Git Bash's companion `cygpath.exe` rather than running the WSL `bash.exe`, which would lose the Windows hook environment. The launcher forwards JSON input and output as UTF-8 and selects the same Bash for nested Copilot calls. When Git Bash is missing, it returns setup guidance in `additionalContext` without failing the prompt. Non-Windows hosts keep the Bash registration. Four other differences are handled where they enter:

- A Windows checkout keeps LF line endings through `.gitattributes`.
- The hooks and the folder in the input may be paths such as `C:\work\project`, which `cygpath -u` turns into `/c/work/project` before anything takes them apart.
- Git Bash turns arguments that look like paths, such as `/work`, into Windows paths when it runs a native program. Git needs that for its folders, but it would change the strings given to `jq.exe` and `copilot.exe`, so those run with `MSYS2_ARG_CONV_EXCL=*` and jq reads files on standard input.
- A native `jq.exe` ends lines with CRLF, so `lib/json` defines and exports a `jq` function that runs it with `--binary`, which the strategies inherit.

The awk in Git Bash is not a native program, so neither of the last two reaches it. A custom strategy that is not a Bash script calls jq itself and must handle CRLF.

## Failure

A hook never fails a prompt. The core reports configuration and strategy errors on standard error with a non-zero status, so they show when it runs by hand, and the adapters discard them, print nothing, and exit 0.

## Asking a Model

`lib/ask` asks the host's small model in a subprocess: `claude -p` with hooks, tools, and session saving turned off, or `copilot -p` in a throwaway `COPILOT_HOME` with no tools. It runs in the cache folder with `AGENT_BABY_NAMES_NESTED` set, and the core names nothing while that is set, so the nested session never names itself or recurses.

## Logo

The logo in `assets/logo.svg` is a baby's head whose face is a `> _` prompt, drawn for this project. `scripts/logo.sh` prints it, so regenerate it with `scripts/logo.sh >assets/logo.svg`; a test checks that the two match. A `prefers-color-scheme: dark` style lightens the head and darkens the prompt so it stays visible on dark backgrounds. Every five seconds, CSS keyframes swap the `_` for a `∩` as tall as the `>` for a second, like a crying baby's eye; the animation stops for viewers who prefer reduced motion, and the promo video keeps its own still copy in `promo/shots/logo.svg`.

## Repository Strategies

`git-clone` and `github-repo` differ only in where their list of repository names comes from. `lib/repos` matches the prompt against the list and falls back to the checkout that holds the working directory. A checkout is named after its `origin` remote, else `upstream`, else its folder, so the clones, forks, and worktrees of one repository share a name without guessing from folder names.

- `git-clone` reads Git configuration and never uses the network, and rebuilds its list when the root folder changes or after a day.
- `github-repo` asks `gh`, which takes seconds for hundreds of repositories, so its list is cached for a day, keyed by `owners`, and a failed listing keeps the old one.

`emoji` asks for a name's emoji once and caches it by the lowercase-hyphenated name; pins override the cache.
