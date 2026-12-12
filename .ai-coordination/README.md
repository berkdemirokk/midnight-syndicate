# AI coordination

How Berk (owner), ChatGPT (creative/technical director, independent auditor) and Claude (lead engineer) work together.

Claude has **no direct connection to ChatGPT**. Berk carries messages by hand:
- ChatGPT's real directives are pasted into `CHATGPT_DIRECTIVES.md`, by Berk or by Claude from Berk's chat message.
- ChatGPT reads `CLAUDE_REPORT.md`, `QUALITY_AUDIT.md` and `EVIDENCE_INDEX.md` from GitHub.
- Claude never writes ChatGPT's directives or verdicts itself.

Branch: `visual/aaa-overhaul`, where development happens. `rc/v1.0` is frozen as the v1.0 RC. `main` is never pushed to directly.

| File | Purpose |
|---|---|
| PROJECT_STATE.md | real current state |
| CHATGPT_DIRECTIVES.md | ChatGPT's tasks (only real ones) |
| CLAUDE_REPORT.md | what Claude did, per package |
| TASK_QUEUE.md | prioritised tasks |
| QUALITY_AUDIT.md | technical and visual audits |
| BLOCKERS.md | unresolved problems |
| EVIDENCE_INDEX.md | frames, test results, SHAs |
| DECISION_LOG.md | architecture and design decisions |
