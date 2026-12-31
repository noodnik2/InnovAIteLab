---
name: exploration-scratchpad
description: Maintain a scratchpad file of verified findings during long or large-scale codebase exploration, so facts survive context growth, /compact and restarts.  Use when the user asks to investigate, trace, map, audit, or understand a large or unfamiliar codebase or subsystem; when a task will involve reading many files, tracing dependencies or call chains, or answering several follow-up questions about the same area; when resuming earlier exploration; or when the user mentions notes, findings, or "keep track of what you find." Not needed for single-file questions or quick edits.
---

Create or reuse `.claude/scratch/<topic>.md` (add it to .gitignore).  Record the date and commit hash
at the top.
After each significant discovery, append: what you found, file path and line, and how you verified it.
Keep "Confirmed" separate from "Hypotheses" and "Open questions".
Before answering any follow-up question or starting a new search, read this file first. Treat entries
as leads to re-verify if files changed since the recorded commit.

