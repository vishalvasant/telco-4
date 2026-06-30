# Level-4 Telco — Migration Scope

**Objective:** Modernize `TELCO-MAINFRAME-DEMO-TIER4` to `Level-4/telco-microservices` (Spring Boot 3.2, PostgreSQL, Docker).

## In scope

| Area | Legacy | Target |
|------|--------|--------|
| CDR ingest / validation | TELCDR01 | `telco-cdr-service` |
| Rating / tax / discount | TELRAT01, TELTAX01, TELDSC01 | `telco-rating-service` |
| Billing / extract / month-end | TELBIL01, TELEXT01, TELMTH01 | `telco-billing-service` |
| Payments / disputes | TELPAY01, TELDISP01 | `telco-payment-service` |
| Subscribers / plans | SUBRECRD, PLANFILE | `telco-subscriber-service` |
| Daily batch | TELDAY01 JCL | `POST /api/pipeline/daily` |
| CSR online | CICS TINQ, TPAY | `telco-web-ui` |
| Data store | VSAM + DB2 | PostgreSQL + JPA |

## Functional requirements

FR-01 through FR-19 — see `reverse-engineering/requirements_spec.md` and `telco-microservices/FEATURE_COVERAGE.md`.

## Inputs for agents

| Input | Path | Used by |
|-------|------|---------|
| COBOL / JCL / copybooks | `TELCO-MAINFRAME-DEMO-TIER4/` | BacklogPlanner, Implementor, CodeReviewer |
| Reverse-engineering | `reverse-engineering/*.md` | BacklogPlanner, MigrationPlanner |
| Knowledge graph JSON | `knowledge-graph/level4_knowledge_graph.json` | KAGDiscovery, BacklogPlanner |
| Neo4j | `knowledge-graph/` DB `telecom` | KAGDiscovery |
| Jira backlog CSV | `reverse-engineering/jira_import.csv` | BacklogPlanner (output), JiraSync (input) |

## Out of scope (Jira backlog)

- CAST Imaging analysis tickets
- KAG build / Neo4j ingest tickets
- Hercules TK5 lab operations
- Reverse-engineering documentation authoring (assumed done before migration agents run)

## Jira conventions

- Project key: **TEL**
- Story IDs: **`[JM-XX]`** (Java Migration)
- Epics: service / platform workstreams (see `jira_import.csv`)
- Components: `cdr-service`, `rating-service`, etc.

## Success criteria

1. All FR-01–FR-19 mapped in `FEATURE_COVERAGE.md` with ✅
2. `scripts/test-all.sh` — 10/10 pass
3. `mvn test` pass on all touched modules
4. Web UI demo at `http://localhost:3000`
5. Each story: PR opened (or user-approved direct merge) + Jira **Done** with PR link
6. Git branch `feature/TEL-{key}-{jm-id}` per story

## SDLC agents

Full roster: `migration-agents/AGENTS.md`  
Workflow: `migration-agents/docs/SDLC-WORKFLOW.md`  
Orchestrator: `@SDLCOrchestrator`

## Application boundaries

- **TELAPP1** → subscriber, cdr, rating, billing
- **TELAPP2** → payment via REST (no cross-VSAM)
- Payment decoupling is **Critical** priority in backlog
