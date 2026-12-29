# Changelog

## 0.5.2 (Next)

- Your contribution here.

## 0.5.1 (2026/12/29)

- [#58](https://github.com/dblock/agent-baby-names/pull/58): Explain declined Copilot CLI naming requests and provide the generated name in a manual `/rename` command - [@dblock](https://github.com/dblock).
- [#59](https://github.com/dblock/agent-baby-names/pull/59): Update development dependencies, including `@eslint/markdown` 9, npm-package-release 0.6.0, and ShellCheck 0.12.0 - [@dblock](https://github.com/dblock).
- [#60](https://github.com/dblock/agent-baby-names/pull/60): Update Node.js for development and CI to 26.14.0 - [@dblock](https://github.com/dblock).
- [#62](https://github.com/dblock/agent-baby-names/pull/62): Pin GitHub Actions to commit SHAs, and have Dependabot update npm-package-release and its release workflow in one pull request - [@dblock](https://github.com/dblock).
- [#64](https://github.com/dblock/agent-baby-names/pull/64): Fix Claude Code naming a session again when it is resumed without its title - [@dblock](https://github.com/dblock).

## 0.5.0 (2026/11/30)

- [#57](https://github.com/dblock/agent-baby-names/pull/57): Add host setup with `/babyname --setup` and explain how to enable an unavailable Copilot CLI rename tool - [@dblock](https://github.com/dblock).
- [#56](https://github.com/dblock/agent-baby-names/pull/56): Find Git Bash automatically for Copilot CLI hooks on Windows, even when WSL is first on `PATH` - [@dblock](https://github.com/dblock).
- [#52](https://github.com/dblock/agent-baby-names/pull/52): Show the version with `/babyname --version`, and in `/babyname --help` - [@dblock](https://github.com/dblock).
- [#53](https://github.com/dblock/agent-baby-names/pull/53): Talk about naming sessions, not renaming them, in the code, replies, and documentation - [@dblock](https://github.com/dblock).
- [#55](https://github.com/dblock/agent-baby-names/pull/55): Fix the Copilot CLI hook's plugin root and handle namespaced and expanded `/babyname` skill requests - [@dblock](https://github.com/dblock).

## 0.4.0 (2026/11/29)

- [#43](https://github.com/dblock/agent-baby-names/pull/43): Name a session again with `/babyname` or `agent baby name` followed by a few words about it - [@dblock](https://github.com/dblock).
- [#44](https://github.com/dblock/agent-baby-names/pull/44): Show the configuration in effect with `/babyname --config` or `agent-baby-names --config` - [@dblock](https://github.com/dblock).
- [#46](https://github.com/dblock/agent-baby-names/pull/46): Set up a configuration file with `/babyname --init` or `agent-baby-names --init` - [@dblock](https://github.com/dblock).
- [#47](https://github.com/dblock/agent-baby-names/pull/47): Explain the `/babyname` requests with `/babyname --help` - [@dblock](https://github.com/dblock).
- [#48](https://github.com/dblock/agent-baby-names/pull/48): List the bundled strategies with `/babyname --list` or `agent-baby-names --list` - [@dblock](https://github.com/dblock).
- [#50](https://github.com/dblock/agent-baby-names/pull/50): Make the README and documentation easier to read, with tables and lists - [@dblock](https://github.com/dblock).
- [#51](https://github.com/dblock/agent-baby-names/pull/51): Make the baby in the logo cry now and then - [@dblock](https://github.com/dblock).

## 0.3.0 (2026/11/28)

- [#26](https://github.com/dblock/agent-baby-names/pull/26): Update development dependencies and Node.js to 26.13.1 - [@dblock](https://github.com/dblock).
- [#27](https://github.com/dblock/agent-baby-names/pull/27): Add a `branch` strategy that names a session after its Git branch - [@dblock](https://github.com/dblock).
- [#28](https://github.com/dblock/agent-baby-names/pull/28): Add a `baby-name` strategy that names a session with a baby name from a list, without a model - [@dblock](https://github.com/dblock).
- [#29](https://github.com/dblock/agent-baby-names/pull/29): Add an `issue` strategy that names a session after a GitHub issue or pull request that its prompt mentions - [@dblock](https://github.com/dblock).
- [#30](https://github.com/dblock/agent-baby-names/pull/30): Add a `rules` strategy that names a session with the first configured rule that matches its prompt or folder - [@dblock](https://github.com/dblock).
- [#31](https://github.com/dblock/agent-baby-names/pull/31): Add a `format` strategy that rewrites the name with a template of the name, repository, branch, folder, host, and date - [@dblock](https://github.com/dblock).
- [#32](https://github.com/dblock/agent-baby-names/pull/32): Add a `truncate` strategy that shortens a long name with an ellipsis - [@dblock](https://github.com/dblock).
- [#33](https://github.com/dblock/agent-baby-names/pull/33): Add a `unique` strategy that numbers a name given to another session recently, such as `hello-world-2` - [@dblock](https://github.com/dblock).
- [#34](https://github.com/dblock/agent-baby-names/pull/34): Add a `tmux` strategy that renames the host's tmux window after the session - [@dblock](https://github.com/dblock).
- [#35](https://github.com/dblock/agent-baby-names/pull/35): Add recipes that combine strategies and examples of your own strategies - [@dblock](https://github.com/dblock).
- [#37](https://github.com/dblock/agent-baby-names/pull/37): Use jq when it is installed and a built-in awk JSON parser otherwise, so the plugin no longer needs jq - [@dblock](https://github.com/dblock).
- [#38](https://github.com/dblock/agent-baby-names/pull/38): Add a `pick` strategy that asks a model to pick the best name that other strategies give, or to write a topic - [@dblock](https://github.com/dblock).
- [#39](https://github.com/dblock/agent-baby-names/pull/39): Add `npm run benchmark` and make the hook about a third faster, with fewer jq and awk calls and processes - [@dblock](https://github.com/dblock).
- [#40](https://github.com/dblock/agent-baby-names/pull/40): Sort the built-in strategies in the README alphabetically - [@dblock](https://github.com/dblock).
- [#41](https://github.com/dblock/agent-baby-names/pull/41): Ask `pick`'s question with the strategy that gave each candidate, so that the small model picks the branch or issue that a prompt is about rather than the repository, and writes a title when none fits rather than answering a bare 0 - [@dblock](https://github.com/dblock).
- [#42](https://github.com/dblock/agent-baby-names/pull/42): Add a 30-second promo video to the README, with its sources in `promo` - [@dblock](https://github.com/dblock).

## 0.2.0 (2026/11/27)

- [#22](https://github.com/dblock/agent-baby-names/pull/22): Make `["topic", "emoji"]` the default strategy, and remove `git-clone`'s default `root` - [@dblock](https://github.com/dblock).
- [#25](https://github.com/dblock/agent-baby-names/pull/25): Check that the Windows test job runs the lines that run only in Git Bash - [@dblock](https://github.com/dblock).

## 0.1.0 (2026/11/27)

- [#2](https://github.com/dblock/agent-baby-names/pull/2): Name new Claude Code and Copilot CLI sessions with the configurable `project-emoji` and `directory` strategies - [@dblock](https://github.com/dblock).
- [#3](https://github.com/dblock/agent-baby-names/pull/3): Check spelling in the scripts with CSpell and run a standalone ShellCheck - [@dblock](https://github.com/dblock).
- [#5](https://github.com/dblock/agent-baby-names/pull/5): Replace `project-emoji` with `git-clone`, which names checkouts after their remote, and add the `github-repo` strategy - [@dblock](https://github.com/dblock).
- [#6](https://github.com/dblock/agent-baby-names/pull/6): Name sessions after their Git repository with the new default `repo` strategy - [@dblock](https://github.com/dblock).
- [#7](https://github.com/dblock/agent-baby-names/pull/7): Combine strategies in a list, with the new `topic` and `emoji` strategies taking over topics and emojis from `git-clone` and `github-repo` - [@dblock](https://github.com/dblock).
- [#8](https://github.com/dblock/agent-baby-names/pull/8): Add examples to each strategy's documentation, explain what each strategy caches and when it expires, and use generic example names - [@dblock](https://github.com/dblock).
- [#9](https://github.com/dblock/agent-baby-names/pull/9): Show demo videos of Claude Code and Copilot CLI in the README - [@dblock](https://github.com/dblock).
- [#10](https://github.com/dblock/agent-baby-names/pull/10): Rename the `git-clones` and `github-repos` strategies to `git-clone` and `github-repo` - [@dblock](https://github.com/dblock).
- [#11](https://github.com/dblock/agent-baby-names/pull/11): Put examples last in each strategy's documentation - [@dblock](https://github.com/dblock).
- [#12](https://github.com/dblock/agent-baby-names/pull/12): Add a `position` option to the `emoji` strategy to put the emoji before or after the name - [@dblock](https://github.com/dblock).
- [#13](https://github.com/dblock/agent-baby-names/pull/13): Replace the `claude_model` and `copilot_model` options with a nested `model` option keyed by host - [@dblock](https://github.com/dblock).
- [#14](https://github.com/dblock/agent-baby-names/pull/14): Add an Examples heading above the demo videos in the README - [@dblock](https://github.com/dblock).
- [#15](https://github.com/dblock/agent-baby-names/pull/15): Add a `prompt` strategy that asks a model a question you write as a template, and can change the name so far - [@dblock](https://github.com/dblock).
- [#16](https://github.com/dblock/agent-baby-names/pull/16): Install from the `dblock` marketplace in dblock/agent-marketplace as `agent-baby-names@dblock`, and drop the repository's own marketplace - [@dblock](https://github.com/dblock).
- [#17](https://github.com/dblock/agent-baby-names/pull/17): Add a logo - [@dblock](https://github.com/dblock).
- [#18](https://github.com/dblock/agent-baby-names/pull/18): Cancel superseded CI runs on pull requests - [@dblock](https://github.com/dblock).
- [#19](https://github.com/dblock/agent-baby-names/pull/19): Link the introductory blog post from the README - [@dblock](https://github.com/dblock).
- [#20](https://github.com/dblock/agent-baby-names/pull/20): Support Windows in Git Bash - [@dblock](https://github.com/dblock).
- [#21](https://github.com/dblock/agent-baby-names/pull/21): Release with npm-package-release as a GitHub Release - [@dblock](https://github.com/dblock).
