#!/usr/bin/env bash
# Launch Claude Code in this playground with the local plannotator binary on PATH and
# every optional network / token-spending feature turned off.
# Usage: scripts/claude.sh [claude args...]
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"

if [[ ! -x "$here/bin/plannotator" || ! -d "$here/plugin-cmds" ]]; then
  echo "Local binary or plugin-cmds missing; run scripts/fetch.sh first." >&2
  exit 1
fi

# Binary: found by the plugin's hooks via PATH, for this process tree only.
export PATH="$here/bin:$PATH"

# State: keep plans, history, drafts and config.json inside the playground.
export PLANNOTATOR_DATA_DIR="$here/.plannotator-data"

# Network / token opt-outs.
export PLANNOTATOR_AI=disabled              # no Ask AI, review agents, guided review
export PLANNOTATOR_SHARE=disabled           # no share links / paste service
export PLANNOTATOR_JINA=0                   # no Jina Reader for URL annotation
export PLANNOTATOR_GIT_REMOTE_CHECK=0       # no git remote query for default branch
export PLANNOTATOR_REMOTE=0                 # local mode only; never listen on all interfaces
export PLANNOTATOR_UPDATE_CHECK=0           # no automatic update check; may not cover the
                                            # review page's own check (see README: Network)

# Flow: 0 = classic (Claude blocks until you finish reviewing; no Inbox reminder injected after
# compaction). 1 = non-blocking "mod" flow with the Inbox. See README: Blocking vs. non-blocking.
export PLANNOTATOR_CLAUDE_MOD="${PLANNOTATOR_CLAUDE_MOD:-0}"

cd "$here"
# The plugin is installed but disabled at repo (local) scope, so it's inert in other sessions;
# CLI --settings outranks local settings, enabling it for this session only.
exec claude \
  --settings '{"enabledPlugins":{"plannotator@plannotator":true}}' \
  --plugin-dir "$here/plugin-cmds" \
  "$@"
