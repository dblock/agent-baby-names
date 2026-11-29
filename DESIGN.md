# Design

Agent Baby Names is a plugin for Claude Code and GitHub Copilot CLI that names a new session on its first prompt. It is written in Bash, because a plugin is installed by cloning its repository and running its hook commands directly, with no build step, and reads JSON with jq when it is installed and with awk otherwise.

## Layers

- **Host adapters** (`hosts/claude`, `hosts/copilot`) are the hooks each host runs. They read the host's hook input, leave sessions that already have a name alone unless the user asks for a rename, ask the core for a name, and reply in the host's format. `lib/rename` recognizes rename requests for both.
- **The core** (`bin/agent-baby-names`) reads the configuration, checks every configured strategy, runs them in order, and prints the name they leave.
- **Strategies** (`strategies/<name>`) decide the name. A strategy is any executable that reads `{"prompt", "cwd", "host", "name"}` JSON on standard input, where `name` is the name so far, receives its own options as JSON in `AGENT_BABY_NAMES_OPTIONS`, and prints a new name, or nothing to keep the name so far. `repo` uses the name of the Git repository the session runs in, with no model, cache, or options. `branch` uses the Git branch the checkout is on, and names nothing on a default branch so a later strategy can. `git-clone` and `github-repo` find a repository that the prompt mentions and share `lib/repos`; `issue` reads the title of a GitHub issue or pull request that the prompt mentions with `gh`; `topic` asks a model for a topic; `pick` runs other strategies at the same time through `lib/run`, which the core uses too, and asks a model once to pick the best of their names or write a topic; `rules` gives the name of the first configured rule whose expressions match the prompt and folder; `baby-name` picks a name from a list, at random or by folder; `prompt` asks a model a question that the user writes as a template; `format` rewrites the name with a template that can add the repository, branch, folder, host, or date; `truncate` shortens a long name in `truncate.awk`, which counts the Unicode code points of UTF-8 in the C locale, so it works the same in every awk; `unique` numbers a name it gave another session recently, remembering the names it gives; `tmux` renames the host's tmux window after the name and keeps it; `emoji` puts an emoji before the name; `directory` is a minimal example that uses the folder name. The bundled strategies that read options source `lib/strategy`.

## Combining Strategies

`strategy` is one strategy or a list, run as a pipeline: each strategy gets the name the ones before it left. Strategies that find a name, such as `repo`, `branch`, `git-clone`, `github-repo`, `issue`, `topic`, `pick`, `rules`, `baby-name`, and `directory`, keep a name they are given, so a list tries them in order until one finds a name; a strategy that decorates a name, such as `format`, `truncate`, `emoji`, or `unique`, changes it. One rule covers both kinds, so finding a name and adding an emoji are separate strategies that you can replace one at a time, rather than every repository strategy also asking for topics and emojis. Every strategy also gets all the strategies' options in `AGENT_BABY_NAMES_STRATEGIES`, so `pick` runs its candidates with theirs; a strategy that `pick` runs gets `AGENT_BABY_NAMES_PICKING`, and `pick` does nothing while it is set. The core checks every strategy before running any, so a typo in the list fails before a model is asked, and the first failing strategy leaves the session unnamed.

## Configuration

Configuration lives in `~/.config/agent-baby-names/config.json`, under `XDG_CONFIG_HOME` when it is set, and `AGENT_BABY_NAMES_CONFIG` points to another file. A missing file means defaults, and the default strategy is `["topic", "emoji"]`, so a new install names each session after its own task, such as `🔊 loud-laptop-fan`, rather than giving every session in a repository the same name. `git-clone` has no default `root`, because where checkouts live differs from person to person. Topics and emojis come from the host's own small model, so the first prompt of a session goes to that model; `repo` names sessions without asking one. It is a file rather than environment variables because Claude Code sessions dispatched from its agent view do not inherit the shell environment.

```json
{
  "strategy": ["git-clone", "topic", "emoji"],
  "strategies": {
    "git-clone": { "root": "~/source" },
    "topic": { "ask": "auto" }
  }
}
```

Each strategy is a bundled strategy name or a path to an executable, and its options are under that name in `strategies`. With `"ask": "auto"`, a strategy that needs a model asks the host that ran the hook, using its small model; `"none"` turns that off, and any other value is run as a command that reads the question on standard input.

## Plugin Manifests

Claude Code reads `.claude-plugin/plugin.json`. The repository declares no marketplace of its own; the `dblock` marketplace in [dblock/agent-marketplace](https://github.com/dblock/agent-marketplace) lists it from GitHub, so one marketplace can hold several plugins without their names colliding. GitHub Copilot CLI reads `.github/plugin/plugin.json`, which it finds before `.claude-plugin/plugin.json`, so each host gets its own hook format.

## Hosts

Claude Code passes `session_title` in the hook input, so its adapter names a session only while that is empty, and replies with `sessionTitle`. Copilot CLI passes no name and its hooks cannot set one, so its adapter remembers each session ID it has seen in `~/.copilot/agent-baby-names/sessions`, forgetting them after 90 days, and on a session's first prompt replies with `additionalContext` asking the agent to call `rename_session`.

Each host finds its hook through the plugin root. Claude Code expands `${CLAUDE_PLUGIN_ROOT}` in the hook command. Copilot CLI runs hooks in the plugin root but expands `${PLUGIN_ROOT}` only in a hook's `env`, so the registration maps it to `AGENT_BABY_NAMES_PLUGIN_ROOT`. Copilot CLI loads plugin hooks only in trusted folders. Both hosts read that marketplace and install the plugin from this repository's default branch.

## Renaming

A prompt that starts with `/babyname`, the plugin's `babyname` skill, or `agent baby name`, in any case, names the session again, whether or not it has a name. Both hosts have a `/rename` command, and Claude Code also has `/name`, but they never reach a plugin's hook and hide a plugin skill of the same name, so the skill has a name of its own. Claude Code gives a hook a typed skill as the line the user typed, so one check in `lib/rename` covers the skill and the phrase; the skill makes the request discoverable, and its text, which the model sees only when the hook gave no name, says so. The text after the request is the prompt that the strategies get. A request without any asks the agent to explain how to rename, rather than reading the session's history: the hosts' `/rename` already names a session from its conversation, and their history files are internal formats that can change. The strategies get the same input as for a new session, so a rename that gives a session the name it has may make `unique` number it.

Text after the request that starts with `--` is an option rather than words for a name, so that more can follow. `--config` asks the agent to show what `agent-baby-names --config` prints: the config file, the strategy list, and the strategies' options, or the error that keeps them from running, which the hook otherwise hides. The model shows it verbatim and explains it short and simple, a line for each strategy in order with what its options change and one example name, or how to fix the error, reading the strategies' documentation in the plugin's `docs/strategies`, which ships with it. A Claude Code hook that blocks the prompt could show the text without a model, but not explain it, and Claude Code adds a header and the prompt around it. `--init` writes `{"strategy": ["topic", "emoji"]}`, the defaults, to the config file when there is none, and leaves an existing file alone, so it is safe to repeat; the agent then shows and explains it the same way and asks how the user would like to change it, editing the file and checking it with `--config` when they answer. The file is minimal so that the agent, with the strategies' documentation, suggests the options that matter to the user rather than every default. `--list` asks the agent to show what `agent-baby-names --list` prints: each bundled strategy with the first sentence of its documentation, which stays the one place that describes it, marking those that the configuration lists, as far as it can be read, so that the list still shows while the configuration is broken. `--help` and an unknown option get the same usage reply as a request without words.

Claude Code ignores `sessionTitle` from a hook that blocks the prompt, so the Claude Code adapter sets the title and adds context asking the model only to confirm the rename; the Copilot CLI adapter asks the agent to call `rename_session` and confirm.

## JSON

Both hosts hand hooks JSON, but jq is not installed everywhere, so `lib/json` reads and writes JSON with jq when it is on `PATH` and with `lib/json.awk` otherwise. The scripts and Bash strategies call its functions rather than jq: `json_value` prints the value at a path of object keys, `json_values` each element of an array, `json_compact` the value as JSON, `json_read` several top-level keys into variables with one call, and `json_string` text as a JSON string. Each call starts jq or awk, which costs more than anything else the hook does before a model is asked, so `json_may_have` skips reading a key whose quoted name is not in the text, unless the text has a backslash that could escape it; the default configuration, `{}`, needs no call to read. Their callers only take values apart and put strings together, so neither needs the query language of jq. The core builds each strategy's input from strings, and a name or folder with nothing to escape becomes a JSON string without running either.

`lib/json.awk` is a strict parser in POSIX awk, run in the C locale so that each character is a byte, and works in BWK awk on macOS, mawk and gawk on Linux, BusyBox awk, and gawk in Git Bash. Its decoded strings go through Bash's `printf %b`, with `\u` escapes written as the octal escapes of their UTF-8 bytes, because awk implementations disagree on how `printf %c` writes a byte above 127. The two can differ where JSON is loose: jq accepts numbers such as `01` and rewrites `1e3` as `1000`, while the awk parser rejects the first and keeps the second as written. `AGENT_BABY_NAMES_JSON=jq` or `awk` picks one, which the tests use.

## Windows

On Windows both hosts run the hooks in Git Bash, so the same scripts run there. Four differences are handled where they enter: a Windows checkout keeps LF line endings through `.gitattributes`; the hooks and the folder in the input may be paths such as `C:\work\project`, which `cygpath -u` turns into `/c/work/project` before anything takes them apart; Git Bash turns arguments that look like paths, such as `/work`, into Windows paths when it runs a native program, which Git needs for its folders but which would change the strings given to `jq.exe` and `copilot.exe`, so those run with `MSYS2_ARG_CONV_EXCL=*` and jq reads files on standard input; and a native `jq.exe` ends lines with CRLF, so `lib/json` defines and exports a `jq` function that runs it with `--binary`, which the strategies inherit. The awk in Git Bash is not a native program, so neither difference reaches it. A custom strategy that is not a Bash script calls jq itself and must handle CRLF.

## Failure

A hook never fails a prompt. The core reports configuration and strategy errors on standard error with a non-zero status, so they show when it runs by hand, and the adapters discard them, print nothing, and exit 0.

## Asking a Model

`lib/ask` asks the host's small model in a subprocess: `claude -p` with hooks, tools, and session saving turned off, or `copilot -p` in a throwaway `COPILOT_HOME` with no tools. It runs in the cache folder with `AGENT_BABY_NAMES_NESTED` set, and the core names nothing while that is set, so the nested session never names itself or recurses.

## Logo

The logo in `assets/logo.svg` is a baby's head whose face is a `> _` prompt, drawn for this project. `scripts/logo.sh` prints it, so regenerate it with `scripts/logo.sh >assets/logo.svg`; a test checks that the two match. A `prefers-color-scheme: dark` style lightens the head and darkens the prompt so it stays visible on dark backgrounds.

## Repository Strategies

`git-clone` and `github-repo` differ only in where their list of repository names comes from; `lib/repos` matches the prompt against the list and falls back to the checkout that holds the working directory. A checkout is named after its `origin` remote, else `upstream`, else its folder, so the clones, forks, and worktrees of one repository share a name without guessing from folder names. `git-clone` reads Git configuration and never uses the network, and rebuilds its list when the root folder changes or after a day. `github-repo` asks `gh`, which takes seconds for hundreds of repositories, so its list is cached for a day, keyed by `owners`, and a failed listing keeps the old one. `emoji` asks for a name's emoji once and caches it by the lowercase-hyphenated name; pins override the cache.
