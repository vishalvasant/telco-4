# Reverse Engineering — Telco Tier-4 Mainframe Demo

Generated from `Level-4/TELCO-MAINFRAME-DEMO-TIER4` per **Reverse-Engineering-Master-Prompt.md** (2026-06-16).

| Document | Description |
|----------|-------------|
| [ArchitectureCoreDocument.md](./ArchitectureCoreDocument.md) | TELAPP1/TELAPP2 boundaries, batch/CICS topology, VSAM/DB2 |
| [BusinessLogicDocumentation.md](./BusinessLogicDocumentation.md) | CDR→rating→billing→payment rules with BR-* IDs |
| [project_documentation.md](./project_documentation.md) | Sitemap, file tree, run order, Hercules/CAST notes |
| [requirements_spec.md](./requirements_spec.md) | Functional / non-functional requirements (FR-*, NFR-*) |
| [data_model.md](./data_model.md) | Copybooks, VSAM, DB2 ER diagrams |
| [api_and_integration_docs.md](./api_and_integration_docs.md) | DD names, JCL, CICS transactions, cross-app coupling |
| [security_analysis.md](./security_analysis.md) | RACF, PII, STRIDE findings |
| [performance_analysis.md](./performance_analysis.md) | Batch hot paths, SORT, VSAM access |
| [risk_assessment.md](./risk_assessment.md) | Migration and technical-debt heat map |
| [user_stories_jira.md](./user_stories_jira.md) | Jira-ready modernization stories (narrative format) |
| [jira_import.csv](./jira_import.csv) | **Jira CSV import** — Java migration backlog only: 9 Epics, 29 Stories, 43 Tasks (no CAST/KAG/Hercules) |

### Jira import (`jira_import.csv`)

Import via **Jira → Settings → System → External System Import → CSV**.

| Column | Purpose |
|--------|---------|
| Issue Type | `Epic`, `Story`, or `Task` |
| Summary | Ticket title (`[TEL4-XX]` prefix on stories) |
| Description | User story / acceptance criteria / deliverable |
| Epic Name | Parent epic (must match Epic Summary exactly) |
| Priority | Critical / High / Medium / Low |
| Labels | Semicolon-separated tags |
| Parent | Task parent story Summary (Tasks only) |
| Story Points | Estimate (optional) |
| Components | Service or area (`cdr-service`, `knowledge-graph`, etc.) |

**Epics (9) — Java migration team backlog:**

| Epic | Scope |
|------|--------|
| Platform Setup & Database | Maven, PostgreSQL, Docker Compose |
| Subscriber & Plan Service | Subscriber and plan REST APIs |
| CDR Service | CDR ingest, validation, errors, archive |
| Rating Service | RatingEngine, tax, discount, overage |
| Billing Service | Finalize, extract, month-end, apply payment |
| Payment & Dispute Service | Payments, REST decoupling, disputes |
| API Gateway & Daily Pipeline | Proxy, pipeline orchestration, health |
| Operations Web UI | CSR dashboard replacing CICS screens |
| Integration Testing & Release | Smoke tests, FEATURE_COVERAGE, parity |

Stories use **`[JM-XX]`** IDs. Excludes CAST, KAG, reverse-engineering docs, and Hercules lab work.

Stories trace to **FR-01–FR-19** and `telco-microservices/FEATURE_COVERAGE.md`.

### Sync to Jira & full SDLC

Use **`Level-4/migration-agents/`** for end-to-end delivery:

```
@SDLCOrchestrator Bootstrap project — KAG, CSV, Jira

@SDLCOrchestrator Run next story full SDLC through merge request
```

| Phase | Agent |
|-------|--------|
| CSV | @BacklogPlanner |
| Jira create | @JiraSync |
| Code + test + PR | @SDLCOrchestrator |

Docs: `Level-4/migration-agents/docs/SDLC-WORKFLOW.md`

## Knowledge graph (Neo4j)

| Path | Description |
|------|-------------|
| [../knowledge-graph/](../knowledge-graph/) | Semantic graph from source + these docs |
| Neo4j database | **`telecom`** (project tag `Level-4-TELCO-TIER4`) |

```bash
cd ../knowledge-graph
python3 build_knowledge_graph.py
NEO4J_DATABASE=telecom python3 ingest_to_neo4j.py
```

## Scope

- **Analyzed:** `TELCO-MAINFRAME-DEMO-TIER4/` (63 source artifacts)
- **Also referenced:** `TELCO-DEMO-LEADERSHIP-VIZ.html`, `mainframe-hercules/projects/level4/` (TK5 lab JCL)
- **Assumption:** z/OS production target; TK5 Hercules runs catalog/IDCAMS labs only (RACF limits dataset create via socket reader)

## Quick stats

| Metric | Count |
|--------|------:|
| Batch COBOL programs | 15 |
| CICS COBOL programs | 4 |
| Copybooks | 10 |
| JCL jobs / PROCs | 10 |
| VSAM define JCL | 5 |
| REXX utilities | 3 |
| HLASM / PL/I | 1 each |
