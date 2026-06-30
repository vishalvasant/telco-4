# End-to-End SDLC Workflow — Telco Migration Agents

Full software delivery lifecycle from **KAG + legacy analysis** through **Jira → code → test → MR → Done**.

## SDLC phases

| Phase | Name | Agents | Artifacts |
|-------|------|--------|-----------|
| **0** | Discover | KAGDiscovery | `reports/kag-discovery-*.md` |
| **1** | Plan backlog | BacklogPlanner | `jira_import.csv` |
| **2** | Create Jira | JiraSync | `jira_sync_report.md`, `jira_key_map.json` |
| **3** | Sprint / pick work | JiraWorker | Story in **In Progress** |
| **4** | Technical design | MigrationPlanner | `docs/plans/JM-XX.md` |
| **5** | Scaffold (if needed) | ProjectScaffolder | Maven module, Dockerfile, `application.yml` |
| **6** | Implement | Implementor | Java / config in `telco-microservices/` |
| **7** | Unit test | UnitTester | `src/test/java/**` |
| **8** | Code review | CodeReviewer | PASS / FAIL verdict |
| **9** | Integration test | IntegrationTester | `reports/test-run-*.md` |
| **10** | Validate | Verifier | `reports/verify-*.md` |
| **11** | Version control | GitWorker | branch, commits, push |
| **12** | Merge request | PullRequestAgent | PR/MR URL |
| **13** | Close loop | JiraWorker | **Done** + PR link comment |

## Per-story flow (detail)

```
JiraWorker (pick TEL-XX, → In Progress)
    → MigrationPlanner
    → ProjectScaffolder (optional)
    → Implementor
    → UnitTester
    → CodeReviewer ──FAIL──► Implementor
    → IntegrationTester ──FAIL──► Implementor / UnitTester
    → Verifier ──FAIL──► prior phase
    → GitWorker (feature/TEL-XX-jm-YY)
    → PullRequestAgent (gh pr create)
    → JiraWorker (comment PR, → In Review or Done)
```

## Jira status mapping

| SDLC step | Jira status | Comment |
|-----------|-------------|---------|
| Story picked | In Progress | Plan path, branch name |
| PR opened | In Review | PR URL, test summary |
| PR merged / approved | Done | FR IDs, commit SHA, test evidence |
| Blocked on review | Blocked | Reviewer FAIL reasons |

## Git conventions

| Item | Pattern |
|------|---------|
| Branch | `feature/TEL-{key}-{jm-id}` e.g. `feature/TEL-27-jm-20` |
| Commit | `feat(cdr-service): [JM-20] implement CDR ingest (TEL-27)` |
| PR title | `[TEL-27] [JM-20] Implement CDR batch ingest API` |
| PR body | Jira link, FR ID, test results, plan link |

## Quality gates (all blocking)

1. `mvn clean compile` — Implementor
2. `mvn test` — UnitTester
3. CodeReviewer PASS
4. `test-all.sh` — IntegrationTester
5. Verifier PASS
6. No secrets in diff — GitWorker pre-push check

## Orchestrator entry

```
@SDLCOrchestrator Run full SDLC for next Jira story

@SDLCOrchestrator Phase 1 only — backlog and Jira sync

@SDLCOrchestrator Story TEL-27 end-to-end through MR
```
