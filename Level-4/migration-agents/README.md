# Telco Tier-4 — End-to-End SDLC Migration Agents

Cursor agent pack for **full software delivery lifecycle**: KAG → Jira backlog → design → scaffold → implement → unit test → review → integration test → validate → **git push → MR/PR** → Jira Done.

> Folder: `Level-4/migration-agents/`  
> Reference: `migration-agent/` (Payroll/CardDemo patterns)

## SDLC pipeline

```
 DISCOVER          PLAN & JIRA           DEVELOP              QUALITY              DELIVER
┌──────────┐    ┌─────────────┐    ┌──────────────┐    ┌──────────────┐    ┌─────────────┐
│KAGDiscovery│──▶│BacklogPlanner│──▶│MigrationPlanner│──▶│ CodeReviewer │──▶│  GitWorker  │
└──────────┘    │  JiraSync    │    │ProjectScaffold │    │ UnitTester   │    │PullRequest  │
                │  JiraWorker  │    │ Implementor    │    │IntegrationT. │    │ JiraWorker  │
                └─────────────┘    └──────────────┘    │  Verifier    │    └─────────────┘
                                                        └──────────────┘
                              ▲
                    SDLCOrchestrator (coordinates all phases)
```

## Quick start

### Full SDLC (one story)

```
@SDLCOrchestrator Run story TEL-27 end-to-end through merge request
```

### Bootstrap (new project / refresh backlog)

```
@SDLCOrchestrator Bootstrap project — KAG, CSV, Jira sync, scaffold check
```

### Prerequisites

| Tool | Purpose |
|------|---------|
| KAG / Neo4j | `Level-4/knowledge-graph/` |
| Reverse-engineering | `Level-4/reverse-engineering/` |
| Java target | `Level-4/telco-microservices/` |
| JIRA MCP | `http://127.0.0.1:5000`, project **TEL** |
| Git + `gh` | Branch, push, create PR |

## Agent roster (15 agents)

| SDLC | Agent | Role |
|------|-------|------|
| Orchestration | **SDLCOrchestrator** | Full lifecycle coordinator |
| Discover | **KAGDiscovery** | Knowledge graph queries |
| Plan | **BacklogPlanner** | `jira_import.csv` |
| Jira | **JiraSync** | Create issues via MCP |
| Jira | **JiraWorker** | Pick, transition, comment, Done |
| Design | **MigrationPlanner** | Technical plan per story |
| Scaffold | **ProjectScaffolder** | Maven / Docker / module setup |
| Build | **Implementor** | Spring Boot code |
| Test | **UnitTester** | JUnit + `mvn test` |
| Review | **CodeReviewer** | COBOL parity review |
| Test | **IntegrationTester** | Docker + `test-all.sh` |
| Validate | **Verifier** | Jira AC + FR sign-off |
| Deliver | **GitWorker** | Branch, commit, push |
| Deliver | **PullRequestAgent** | `gh pr create`, link Jira |
| Legacy | **MigrationOrchestrator** | Alias → use SDLCOrchestrator |

See [AGENTS.md](./AGENTS.md), [docs/SDLC-WORKFLOW.md](./docs/SDLC-WORKFLOW.md), and [docs/SCRUM-MASTER-DELIVERY-PROCESS.md](./docs/SCRUM-MASTER-DELIVERY-PROCESS.md) (share with Scrum Master).

## Portfolio prompts (other systems)

| Prompt | Use when |
|--------|----------|
| [prompts/Multi-Brand-Java-Portfolio-KAG-Master-Prompt.md](./prompts/Multi-Brand-Java-Portfolio-KAG-Master-Prompt.md) | **200+ Java microservice repos** — Tracfone + Straight Talk: place `jira/jira_import.csv` in repo root, tiered RE, Neo4j KG, JIRA↔repo mapping |

## Scripts

| Script | Purpose |
|--------|---------|
| [scripts/jira_sync_from_csv.py](./scripts/jira_sync_from_csv.py) | Bulk Jira create from CSV |

## Reports output

`Level-4/migration-agents/reports/` — KAG, test, verify, PR, SDLC status per story.
