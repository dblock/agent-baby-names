#!/bin/bash
# Times the Claude Code hook naming a session with common configurations, with jq and with lib/json.awk. The model is
# a command that answers at once, so the times are the plugin's own. Usage: scripts/benchmark.sh [runs], default 20.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
runs="${1:-20}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# A checkout of hello-world on a topic branch, for the strategies that read Git.
git init -q -b main "$work/hello-world"
git -C "$work/hello-world" remote add origin https://github.com/octocat/hello-world.git
git -C "$work/hello-world" switch -q -c dblock/fix-login
input="{\"session_id\":\"s\",\"session_title\":\"\",\"prompt\":\"fix the login redirect\",\"cwd\":\"$work/hello-world\"}"

# The model answers 1 when it is asked to pick, an emoji for emoji, and a topic otherwise.
cat >"$work/ask" <<'ASK'
#!/bin/bash
case "$(cat)" in
  Pick*) echo 1 ;;
  *emoji*) echo "🔧" ;;
  *) echo "fix-login-redirect" ;;
esac
ASK
chmod +x "$work/ask"

scenarios=(
  'topic, emoji|["topic", "emoji"]'
  'repo, emoji|["repo", "emoji"]'
  'branch, repo, format, truncate|["branch", "repo", "format", "truncate"]'
  'rules, topic|["rules", "topic"]'
  'pick, emoji|["pick", "emoji"]'
)
options="{\"cache\": \"$work/cache\", \"ask\": \"$work/ask\"}"
strategies="{\"topic\": $options, \"emoji\": $options, \"pick\": $options, \"format\": {\"template\": \"{repo}: {name}\"},
  \"rules\": {\"rules\": [{\"name\": \"docs\", \"prompt\": \"readme|docs\"}, {\"name\": \"ci\", \"prompt\": \"ci|workflow\"}]}}"

printf '%-34s %8s %8s\n' "Strategies" "jq (ms)" "awk (ms)"
for scenario in "${scenarios[@]}"; do
  printf '{"strategy": %s, "strategies": %s}\n' "${scenario#*|}" "$strategies" >"$work/config.json"
  printf '%-34s' "${scenario%%|*}"
  for tool in jq awk; do
    export AGENT_BABY_NAMES_CONFIG="$work/config.json" AGENT_BABY_NAMES_JSON="$tool"
    # A first run fills the caches, as an earlier session would have.
    output="$("$root/hosts/claude/hook.sh" <<<"$input")"
    [[ "$output" == *sessionTitle* ]] || { echo "No name from ${scenario%%|*} with $tool: $output" >&2; exit 1; }
    TIMEFORMAT=%R
    seconds="$({ time for ((i = 0; i < runs; i++)); do "$root/hosts/claude/hook.sh" <<<"$input" >/dev/null; done; } 2>&1)"
    printf ' %8.0f' "$(awk -v s="$seconds" -v n="$runs" 'BEGIN { print s * 1000 / n }')"
  done
  echo
done
