# Telco Tier-4 Migration — Cursor Instructions (Full SDLC)

> All agents under `Level-4/migration-agents/` follow this SDLC.

## SDLC overview

| # | Phase | Agent(s) |
|---|-------|----------|
| 0 | Discover | KAGDiscovery |
| 1 | Backlog CSV | BacklogPlanner |
| 2 | Jira create | JiraSync |
| 3 | Pick story | JiraWorker → **In Progress** |
| 4 | Design | MigrationPlanner |
| 5 | Scaffold | ProjectScaffolder (if needed) |
| 6 | Implement | Implementor |
| 7 | Unit test | UnitTester |
| 8 | Code review | CodeReviewer |
| 9 | Integration test | IntegrationTester |
| 10 | Validate | Verifier |
| 11 | Git | GitWorker |
| 12 | Merge request | PullRequestAgent |
| 13 | Jira close | JiraWorker → **Done** + PR link |

Detail: `docs/SDLC-WORKFLOW.md`

## Project paths

| Item | Path |
|------|------|
| Scope | `migration-agents/projects/level4-telco-scope.md` |
| Legacy source | `Level-4/TELCO-MAINFRAME-DEMO-TIER4/` |
| Reverse-engineering | `Level-4/reverse-engineering/` |
| Knowledge graph | `Level-4/knowledge-graph/` |
| Java target | `Level-4/telco-microservices/` |
| Story plans | `telco-microservices/docs/plans/JM-XX.md` |
| Jira CSV | `reverse-engineering/jira_import.csv` |
| SDLC reports | `migration-agents/reports/` |

## Jira (MCP)

- Project: **TEL**
- API: `http://127.0.0.1:5000`
- Sync script: `migration-agents/scripts/jira_sync_from_csv.py`

## Git & PR

| Item | Convention |
|------|------------|
| Branch | `feature/TEL-{key}-{jm-id}` |
| Commit | `feat(scope): [JM-XX] summary (TEL-YY)` |
| PR tool | `gh pr create` |
| Merge | User approval only |

## Quality gates (blocking)

1. `mvn clean compile`
2. `mvn test` (touched modules)
3. CodeReviewer PASS
4. `test-all.sh` PASS
5. Verifier PASS
6. No secrets in git diff

## Traceability

```java
// Migrated from: TELCDR01.cbl lines 162-164
// Jira: TEL-27 [JM-20] FR-01
```

## Agent boundaries

| Agent | May do | Must not |
|-------|--------|----------|
| BacklogPlanner | Write CSV | Push Jira, write Java |
| JiraSync | Create Jira issues | Write Java |
| Implementor | Production code | Unit tests, git push |
| UnitTester | Test code only | Change production code |
| GitWorker | Branch, commit, push | Create PR, Jira |
| PullRequestAgent | `gh pr create` | Merge without approval |
| JiraWorker | Jira read/update | Write code |

## Orchestrator

Use **@SDLCOrchestrator** for end-to-end runs.
