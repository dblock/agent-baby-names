---
name: babyname
description: Names this session again with agent-baby-names, after the words given, shows its configuration with --config, sets one up with --init, lists its strategies with --list, gives its version with --version, or explains itself with --help.
argument-hint: "<words about this session> | --config | --init | --list | --version | --help"
disable-model-invocation: true
---

# Baby Name

The agent-baby-names hook names the session again when the user types this command, and adds context that says what to do: follow it. Without that context, the hook found no name: reply briefly that agent-baby-names could not rename the session, and that running `agent-baby-names` by hand with the words given shows why. Do nothing else.
