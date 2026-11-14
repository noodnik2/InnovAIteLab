# Plannotator Playground

[Plannotator](https://github.com/backnotprop/plannotator) is a local, browser-based review UI for coding
agents. In Claude Code it intercepts `ExitPlanMode`, opens the plan in a browser where you can redline,
comment and label it, then either approves the plan or sends your annotations back as feedback.
It can also annotate files/URLs, the agent's last reply, and code diffs.

This playground runs it **locally**: nothing goes in `~/.local/bin`, no global skills, no other agents
configured, and the plugin is active only in sessions started by [scripts/claude.sh](scripts/claude.sh).

## Layout

| Path | Purpose | In Git? |
|---|---|---|
| [scripts/fetch.sh](scripts/fetch.sh) | Fetches binary (SHA-256 checked); builds `plugin-cmds/` | ✅ |
| [scripts/claude.sh](scripts/claude.sh) | Launches Claude with local binary, opt-outs, plugin | ✅ |
| `bin/plannotator`, `bin/VERSION` | The binary, for this machine's OS/arch | ❌ |
| `plugin-cmds/` | Session-only plugin `pn` holding the slash-command skills | ❌ |
| `.plannotator-data/` | Plans, history, drafts, `config.json` (`PLANNOTATOR_DATA_DIR`) | ❌ |

## Setup

1. Fetch the binary and slash commands (latest release, or pin one, e.g. `scripts/fetch.sh v0.28.64`):

   ```bash
   scripts/fetch.sh
   ```

2. Register the Claude Code plugin (hooks only), then **disable** it at local scope so it stays inert in
   ordinary sessions:

   ```bash
   claude plugin marketplace add backnotprop/plannotator --scope local
   claude plugin install plannotator@plannotator --scope local
   claude plugin disable plannotator@plannotator --scope local
   ```

   "Local scope" resolves to the **git root**, i.e. `InnovAIteLab/.claude/settings.local.json` (git-ignored
   via `~/.gitignore`), which ends up containing:

   ```json
   "extraKnownMarketplaces": { "plannotator": { "source": { "source": "github",
                                                             "repo": "backnotprop/plannotator" } } },
   "enabledPlugins": { "plannotator@plannotator": false }
   ```

   Leaving it enabled there would fire the hooks in every session in this repo, where `plannotator` isn't on
   `PATH` (so plan mode elsewhere would hit "command not found").

3. Launch:

   ```bash
   scripts/claude.sh            # any extra args pass through to claude
   ```

   The launcher puts `bin/` on `PATH`, sets the environment below, and enables the plugin for this session
   only via `--settings` (CLI settings outrank local settings) plus `--plugin-dir plugin-cmds`.

## What the launcher sets

| Variable | Value | Effect |
|---|---|---|
| `PATH` | `bin/` prepended | The plugin's hooks find `plannotator` |
| `PLANNOTATOR_DATA_DIR` | `.plannotator-data` | State stays in the playground, not `~/.plannotator` |
| `PLANNOTATOR_AI` | `disabled` | No Ask AI, review agents or guided review (no provider calls/tokens) |
| `PLANNOTATOR_SHARE` | `disabled` | No share links (small ones embed the plan) or paste service |
| `PLANNOTATOR_JINA` | `0` | No Jina Reader when annotating URLs |
| `PLANNOTATOR_GIT_REMOTE_CHECK` | `0` | No git-remote query for default-branch detection |
| `PLANNOTATOR_REMOTE` | `0` | Local mode; never listens on all interfaces |
| `PLANNOTATOR_UPDATE_CHECK` | `0` | No automatic update check (found in `plannotator update --help`) |
| `PLANNOTATOR_CLAUDE_MOD` | `0` (override by exporting) | Classic blocking flow; see below |

## Usage

| Feature | Trigger | Notes |
|---|---|---|
| Plan review | Plan mode (Shift+Tab), ask for a plan | Browser opens at `ExitPlanMode`; approve or deny |
| Annotate last reply | `/pn:plannotator-last` | |
| Code review | `/pn:plannotator-review [dir \| PR URL]` | Uncommitted changes by default |
| Annotate anything | `/pn:plannotator-annotate <file \| folder \| URL>` | URLs use Jina (disabled) |
| Inbox | `/pn:plannotator-inbox` | Mainly useful with the non-blocking flow |
| Sessions / archive | `bin/plannotator sessions`, `bin/plannotator archive` | |

The slash commands carry a `pn:` prefix because they come from the local `pn` plugin rather than global
skills.

### First-run check

1. `scripts/claude.sh`, then run `/hooks`: expect `PreToolUse: EnterPlanMode` and
   `PermissionRequest: ExitPlanMode` from `plannotator`.
2. Shift+Tab into plan mode and ask for something small, e.g. *"Plan adding a `--dry-run` flag to
   scripts/fetch.sh"*.
3. When Claude finishes the plan, the review page should open. Strike or comment on a line and deny: Claude
   should revise. Then approve.

### Blocking vs. non-blocking

| `PLANNOTATOR_CLAUDE_MOD` | Behavior | Token impact |
|---|---|---|
| `0` (default here) | Claude waits for your decision in the browser | Nothing extra injected |
| `1` | Non-blocking; feedback arrives via the Inbox | Inbox reminder re-injected after compaction |

Try `PLANNOTATOR_CLAUDE_MOD=1 scripts/claude.sh` to compare. (The mod imports code from Plannotator's
monorepo; whether it loads from the plugin cache is untested here.)

## Token spend

- Reviewing and approving in the browser is free: it's local UI, no model call.
- Denials cost tokens: your annotations go back to Claude as text and it rewrites the plan. Keep them terse.
- `improve-context` (on `EnterPlanMode`) can inject `additionalContext`, but printed **nothing** in a test
  with default config.
- The slash-command skills are all `disable-model-invocation: true`, so they cost no context until used.

## Network

What Plannotator may contact, beyond `localhost` between the binary and the review page:

| Activity | Status here |
|---|---|
| GitHub release check on review-page load | Always on per upstream; `PLANNOTATOR_UPDATE_CHECK=0` may help |
| AI provider, share/paste service, Jina, git remote | Disabled by the launcher |
| GitHub/GitLab API | Only if you review a PR/MR by URL |
| Notion / Obsidian / Bear | Only if configured |

To see for yourself, with a review page open:

```bash
lsof -i -n -P | grep -i plannotator
```

Avoid `plannotator update` (and the official installer): it reinstalls "the way the install script does",
i.e. globally into `~/.local/bin`. To upgrade, re-run `scripts/fetch.sh` and
`claude plugin update plannotator@plannotator --scope local`.

## What still lives outside this folder

- `~/.claude/plugins/marketplaces/plannotator/` (marketplace clone) and
  `~/.claude/plugins/cache/plannotator/` (installed plugin), plus entries in
  `~/.claude/plugins/installed_plugins.json` and `known_marketplaces.json`.
- The two keys in `InnovAIteLab/.claude/settings.local.json` shown above.

## Removal

```bash
claude plugin uninstall plannotator@plannotator --scope local
claude plugin marketplace remove plannotator
rm -rf bin plugin-cmds .plannotator-data
```
