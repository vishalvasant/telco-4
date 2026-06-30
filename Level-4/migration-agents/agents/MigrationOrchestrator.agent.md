---
name: MigrationOrchestrator
description: DEPRECATED — use SDLCOrchestrator for full end-to-end SDLC. This agent covered Jira-through-verify only.
user-invokable: true
---

# Migration Orchestrator (Legacy)

> **Use `@SDLCOrchestrator` instead** for full SDLC including unit tests, git push, merge requests, and Jira lifecycle updates.

See:

- `agents/SDLCOrchestrator.agent.md` — **primary orchestrator**
- `docs/SDLC-WORKFLOW.md` — phase diagram
- `AGENTS.md` — full 15-agent roster

## What changed

| Old (this agent) | New (SDLC) |
|------------------|------------|
| Ends at Verifier + Jira Done | Continues through GitWorker + PullRequestAgent |
| No unit tests | **UnitTester** |
| No git / MR | **GitWorker**, **PullRequestAgent** |
| No scaffold | **ProjectScaffolder** |

If invoked, delegate to **SDLCOrchestrator** with the same user intent.
