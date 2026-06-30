# SDLC Migration Agents — Telco Tier-4 (Cursor)

End-to-end delivery: **Jira creation → project code → test → validation → MR → Jira update**.

Invoke with `@AgentName` in Cursor.

## Orchestrator (start here)

| Agent | File | Use when |
|-------|------|----------|
| **SDLCOrchestrator** | `agents/SDLCOrchestrator.agent.md` | Full SDLC or per-story through PR |
| MigrationOrchestrator | `agents/MigrationOrchestrator.agent.md` | Legacy alias → prefer SDLCOrchestrator |

## Phase 0–2 — Discover, plan, Jira

| Agent | File | Output |
|-------|------|--------|
| KAGDiscovery | `agents/KAGDiscovery.agent.md` | `reports/kag-discovery-*.md` |
| BacklogPlanner | `agents/BacklogPlanner.agent.md` | `reverse-engineering/jira_import.csv` |
| JiraSync | `agents/JiraSync.agent.md` | Jira TEL board + sync report |
| JiraWorker | `agents/JiraWorker.agent.md` | Status transitions + comments |

## Phase 3–6 — Design, scaffold, build

| Agent | File | Output |
|-------|------|--------|
| MigrationPlanner | `agents/MigrationPlanner.agent.md` | `telco-microservices/docs/plans/JM-XX.md` |
| ProjectScaffolder | `agents/ProjectScaffolder.agent.md` | New modules / Docker / config |
| Implementor | `agents/Implementor.agent.md` | Java in `telco-microservices/` |

## Phase 7–10 — Test, review, validate

| Agent | File | Gate |
|-------|------|------|
| UnitTester | `agents/UnitTester.agent.md` | `mvn test` |
| CodeReviewer | `agents/CodeReviewer.agent.md` | PASS / FAIL |
| IntegrationTester | `agents/IntegrationTester.agent.md` | `test-all.sh` |
| Verifier | `agents/Verifier.agent.md` | Jira AC + FR |

## Phase 11–13 — Git, MR, Jira close

| Agent | File | Output |
|-------|------|--------|
| GitWorker | `agents/GitWorker.agent.md` | Branch, commit, push |
| PullRequestAgent | `agents/PullRequestAgent.agent.md` | GitHub PR via `gh` |
| JiraWorker | `agents/JiraWorker.agent.md` | PR link comment, Done |

## Per-story SDLC order

```
JiraWorker (In Progress)
  → MigrationPlanner
  → ProjectScaffolder (if needed)
  → Implementor
  → UnitTester
  → CodeReviewer
  → IntegrationTester
  → Verifier
  → GitWorker
  → PullRequestAgent
  → JiraWorker (In Review / Done)
```

## Configuration

| Item | Value |
|------|-------|
| Instructions | `cursor-instructions.md` |
| SDLC workflow | `docs/SDLC-WORKFLOW.md` |
| Scope | `projects/level4-telco-scope.md` |
| Jira project | `TEL` |
| JIRA MCP | `http://127.0.0.1:5000` |
| Java target | `Level-4/telco-microservices/` |
| Branch pattern | `feature/TEL-{key}-{jm-id}` |

## Example commands

```
@SDLCOrchestrator Bootstrap project

@SDLCOrchestrator Run next open story full SDLC through PR

@BacklogPlanner Regenerate jira_import.csv

@JiraSync Ingest CSV to TEL

@GitWorker Commit and push TEL-27

@PullRequestAgent Open PR for feature/TEL-27-jm-20
```
