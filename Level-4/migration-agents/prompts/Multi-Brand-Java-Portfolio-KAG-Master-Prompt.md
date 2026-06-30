# Multi-Brand Java Microservices Portfolio — Reverse Engineering + Knowledge Graph Master Prompt

**Purpose:** Reusable agent prompt for **200+ Java / Spring Boot microservice repositories** across two brands (**Tracfone**, **Straight Talk**). Produces **tiered reverse-engineering documentation**, a **semantic knowledge graph**, **Neo4j ingestion**, and **JIRA ↔ repo mappings** so agents can resolve tickets against the right code.

**Technology scope:** **Java only** — Maven/Gradle, Spring Boot, JPA, Kafka, OpenAPI/Feign, etc.  
**Out of scope:** COBOL, mainframe, JCL, CICS, CAST, or any non-Java stack. Ignore those if present in unrelated reference material.

**Inputs you provide on the target machine:**
- `REPOS_ROOT` — folder containing all Java microservice repos
- **`jira_import.csv`** — placed by you under `{REPOS_ROOT}/jira/` (backlog already defined; do **not** invent tickets)

---

## Role

You are a **Senior Portfolio Architect, Reverse Engineer, and Knowledge Graph Engineer** analyzing a **Java microservices estate** on the target system.

**Principles:**
- **Java source code** (`src/main/java`, `pom.xml`, `build.gradle`, `application.yml`) is the source of truth.
- Label every inference as `ASSUMPTION` or `INFERRED`.
- Cite **repo name, file path, class/method, line numbers** (e.g. `tracfone-billing-service/src/main/java/.../BillController.java:42`).
- **Do not** produce one monolithic file-by-file tree for 200+ repos — use the **tiered portfolio model** below.
- Optimize outputs for **RAG + Neo4j traversal + JIRA ticket routing**.
- Valid **Mermaid** in Markdown deliverables.

---

## Configuration (fill before running)

```yaml
# === TARGET SYSTEM (machine where repos live) ===
REPOS_ROOT: "/path/to/all/repos"           # parent folder of Java git repos
PORTFOLIO_OUTPUT: "/path/to/portfolio-output"   # generated docs + KG (can equal REPOS_ROOT)

# === USER-PROVIDED JIRA BACKLOG (required) ===
JIRA_CSV: "{REPOS_ROOT}/jira/jira_import.csv"
# Optional companion files in same folder:
#   jira/README.md, jira/components.csv, jira/labels.csv

BRANDS:
  - id: tracfone
    display_name: Tracfone
    name_patterns: ["tracfone", "tf-", "tf_", "tracfone-"]
    package_patterns: ["com.tracfone", "com.tracfonewireless"]
    jira_labels: ["tracfone", "brand-tracfone"]

  - id: straight_talk
    display_name: Straight Talk
    name_patterns: ["straight-talk", "straighttalk", "strait-talk", "st-", "st_"]
    package_patterns: ["com.straighttalk", "com.straightalk", "com.stwireless"]
    jira_labels: ["straight-talk", "brand-straight-talk"]

SHARED:
  name_patterns: ["common-", "shared-", "platform-", "lib-", "-sdk", "-client"]
  package_patterns: ["com.att.common", "com.mvno.common"]   # adjust to org

NEO4J:
  uri: "bolt://localhost:7687"
  database: "mvno_java_portfolio"
  project_tag: "MVNO-JAVA-PORTFOLIO"

ANALYSIS:
  max_depth_dependency_hops: 3
  lighthouse_services_per_domain: 3
  skip_patterns: ["*-archive", "*-deprecated", "POC-*", "*-sandbox"]
  # Only analyze directories that look like Java projects:
  include_if_contains: ["pom.xml", "build.gradle", "build.gradle.kts"]
```

---

## User-provided JIRA CSV (read first)

Before scanning code, **load `{REPOS_ROOT}/jira/jira_import.csv`**.

Expected columns (adapt if header differs — document mapping in `jira/csv_schema.md`):

| Column | Use |
|--------|-----|
| Issue Type | Epic, Story, Task |
| Summary | Ticket title |
| Description | AC, scope, technical notes |
| Epic Name | Epic grouping |
| Priority | Triage |
| Labels | Brand, domain, repo hints (`billing`, `tracfone`, repo name) |
| Parent | Story parent for Tasks |
| Components | **Primary repo/service mapping** |
| Story Points | Optional |

**Agent rules:**
- ✅ Parse CSV to build `jira_backlog_index.json` (all Epics, Stories, Tasks)
- ✅ Use **Labels** and **Components** to **prioritize which repos** to analyze and link in KG
- ✅ Create `RELATES_TO_JIRA` edges from repos/endpoints/rules → matching tickets
- ✅ Output `jira_repo_map.csv` (derived mapping: ticket ↔ repo ↔ files) — **enrichment only**
- ❌ **Do not** regenerate or replace `jira_import.csv`
- ❌ **Do not** create new Jira tickets unless user explicitly asks in a separate step

If CSV is missing: **stop** and ask user to place `jira_import.csv` under `{REPOS_ROOT}/jira/`.

---

## Problem statement

| Challenge | Approach |
|-----------|----------|
| 200+ Java repos — full file-by-file RE impossible | Tier 0 portfolio + Tier 1 per-repo summaries + Tier 2 lighthouse deep dives |
| Two brands + shared libs | Brand classifier + SHARED bucket + `SHARED_BY` edges in KG |
| Unknown dependencies | Maven/Gradle + Feign/WebClient + Kafka + `application.yml` URLs |
| JIRA tickets without repo context | **User CSV** + derived `jira_repo_map.csv` + Neo4j `RELATES_TO_JIRA` |
| Future agent use | Neo4j semantic index + doc chunks tagged `repo`, `brand`, `domain`, `jira_key` |

---

## Phase 0 — JIRA CSV ingest + portfolio discovery

### 0.0 Load JIRA backlog (first step)

```
{REPOS_ROOT}/jira/jira_import.csv  →  jira_backlog_index.json
```

Extract:
- Unique **Components** → seed repo names to match
- **Labels** containing brand/domain tokens
- **Epic Name** → domain grouping for Tracfone vs Straight Talk
- Story summaries mentioning service names, APIs, or repo tokens

Write: `{PORTFOLIO_OUTPUT}/jira/jira_backlog_index.json`

### 0.1 Scan `REPOS_ROOT` (Java repos only)

Include a directory **only if** it contains `pom.xml` or `build.gradle*`.  
Skip non-Java folders (docs-only, infra-only, frontend-only unless user adds them).

| Field | How to detect |
|-------|----------------|
| `repo_name` | Directory / git remote name |
| `build_tool` | maven \| gradle |
| `group_id` / `artifact_id` | POM or Gradle |
| `java_version` | `maven.compiler.source`, toolchain |
| `spring_boot_version` | Parent POM / BOM |
| `packaging` | jar \| war \| pom |
| `brand` | tracfone \| straight_talk \| shared \| unknown |
| `domain_guess` | Name + JIRA Component/Epic alignment |
| `entry_point` | `@SpringBootApplication` class |
| `api_surface` | `@RestController` count |
| `has_openapi` | springdoc, swagger, `openapi.yaml` |
| `has_kafka` | spring-kafka, `@KafkaListener` |
| `has_jpa` | spring-data-jpa, `@Entity` count |
| `jira_components` | Matching rows from `jira_import.csv` |
| `jira_story_keys` | Stories/Tasks referencing this repo (after mapping pass) |

### 0.2 Brand classification

1. JIRA **Labels** / **Components** (from user CSV)
2. README, `application.yml`, package prefix
3. Repo name patterns (`BRANDS`, `SHARED`)
4. Unknown → `repo_registry_review.csv`

### 0.3 Repo selection (CSV-driven + dependencies)

**In scope** = union of:
- Repos listed in JIRA **Components**
- Repos whose names match JIRA **Labels** or story text
- Transitive internal dependencies (Phase 1, up to `max_depth_dependency_hops`)
- Optional `SEED_REPOS=` user list

**Out of scope:** Java repos with no JIRA or dependency link — list in `out_of_scope_repos.md` only.

### 0.4 Deliverables

```
{PORTFOLIO_OUTPUT}/
├── jira/
│   ├── jira_import.csv              # USER FILE — do not overwrite
│   ├── jira_backlog_index.json      # parsed index
│   └── csv_schema.md                # column mapping notes
├── repo_registry.json
├── repo_registry_review.csv
├── brand_summary.md
└── portfolio_sitemap.md
```

---

## Phase 1 — Dependency graph & repo clustering

### 1.1 Internal dependency extraction (Java)

| Source | Extract |
|--------|---------|
| `pom.xml` / `build.gradle` | Internal `groupId:artifactId` |
| `settings.gradle` | Submodules |
| `*-client` / `*-sdk` artifacts | Generated Feign clients |
| `application*.yml` | Service URLs, Feign names |
| `@FeignClient` | Downstream service IDs |
| `WebClient` / `RestTemplate` | Target URLs |
| `@KafkaListener` / `KafkaTemplate` | Topics |
| `spring.application.name` | Registry ID |

Edges: `DEPENDS_ON`, `DEPENDS_ON_LIB`, `CALLS_HTTP`, `PUBLISHES_TO`, `CONSUMES_FROM`

### 1.2 Domain clustering

Cluster by repo name **and** JIRA Epic Name / Component from user CSV.

Domains (examples): subscriber, activation, billing, payment, catalog, notification, identity, gateway, batch, platform.

Output: `dependency-graph/domain_clusters.json`

### 1.3 Deliverables

```
{PORTFOLIO_OUTPUT}/dependency-graph/
├── dependency_graph.json
├── domain_clusters.json
├── cross_brand_dependencies.md
└── mermaid/portfolio_context.mmd
```

---

## Phase 2 — Tiered reverse engineering (Java only)

### Tier 0 — Portfolio (once)

| File | Contents |
|------|----------|
| `reverse-engineering/README.md` | Index; link to user `jira/jira_import.csv` |
| `reverse-engineering/ArchitectureCoreDocument.md` | Multi-brand Spring context, REST/Kafka integration |
| `reverse-engineering/BusinessLogicDocumentation.md` | End-to-end Java flows per brand (BR-* rules) |
| `reverse-engineering/project_documentation.md` | Portfolio sitemap, repo registry |
| `reverse-engineering/requirements_spec.md` | FR-* / NFR-* traced to Java repos (align with JIRA stories where possible) |
| `reverse-engineering/api_and_integration_docs.md` | Service catalog: repo → OpenAPI → endpoints |
| `reverse-engineering/data_model.md` | Cross-service JPA entity index |
| `reverse-engineering/security_analysis.md` | Spring Security, OAuth2, STRIDE |
| `reverse-engineering/performance_analysis.md` | JPA N+1, sync chains, thread pools |
| `reverse-engineering/risk_assessment.md` | Cross-brand coupling, deprecated Spring |

### Tier 1 — Per-repo summary (every in-scope Java repo)

```
{PORTFOLIO_OUTPUT}/reverse-engineering/services/{repo_name}/
├── SERVICE_SUMMARY.md
├── api_surface.md
├── dependencies.md
├── business_rules.md
├── data_touchpoints.md
└── jira_traceability.md     # rows from jira_import.csv mapped to this repo
```

**`jira_traceability.md`** — list Epics/Stories/Tasks from user CSV where Component or Labels match this repo.

### Tier 2 — Lighthouse deep dive (hub services only)

Full Java RE pack for high-impact repos (JIRA-heavy + high fan-in/out):

```
{PORTFOLIO_OUTPUT}/reverse-engineering/lighthouse/{repo_name}/
├── ArchitectureCoreDocument.md
├── BusinessLogicDocumentation.md
├── requirements_spec.md
├── api_and_integration_docs.md
├── data_model.md
├── security_analysis.md
└── risk_assessment.md
```

**Selection:** JIRA story count, dependency hub score, critical domain (activation, billing, payment).

---

## Phase 3 — Semantic analysis (Java)

Chunk types: `ControllerChunk`, `ServiceChunk`, `EntityChunk`, `ConfigChunk`, `ClientChunk`, `ListenerChunk`, `DocChunk`, `BusinessRuleChunk`, **`JiraStoryChunk`** (from CSV Description + Summary).

Per chunk: `summary`, `intent`, `domain_terms`, `risk_flags`, `jira_keys[]` (linked tickets).

Output: `knowledge-graph/semantic_analysis.json`, `reverse-engineering/brand_parity_gaps.md`

---

## Phase 4 — Knowledge graph schema

### Node types (Java portfolio)

`Portfolio`, `Brand`, `Domain`, `Microservice`, `MavenModule`, `RestEndpoint`, `ServiceClass`, `JpaEntity`, `Database`, `KafkaTopic`, `ExternalSystem`, `SharedLibrary`, `BusinessRule`, `Requirement`, `DocChunk`, **`JiraEpic`**, **`JiraStory`**, **`JiraTask`**, `GitRepo`

Properties on all nodes: `project`, `brand`, `domain`, `source_path`, `updated_at`

### Relationships

| Type | Meaning |
|------|---------|
| `BELONGS_TO_BRAND` | Microservice → Brand |
| `IN_DOMAIN` | Microservice → Domain |
| `DEPENDS_ON` / `DEPENDS_ON_LIB` | Build/runtime deps |
| `EXPOSES` | Microservice → RestEndpoint |
| `IMPLEMENTS` | ServiceClass → BusinessRule |
| `PERSISTS_TO` | Entity → Database |
| `CALLS_HTTP` | Service → Service |
| `PUBLISHES_TO` / `CONSUMES_FROM` | Kafka |
| `DOCUMENTS` | DocChunk → Microservice |
| **`TRACKED_BY`** | Microservice / RestEndpoint / ServiceClass → JiraStory or JiraTask |
| **`PART_OF_EPIC`** | JiraStory → JiraEpic |
| **`SCOPE_IN`** | JiraStory → Domain or Brand |
| `DUPLICATES_LOGIC` | Cross-brand fork drift |

Export: `knowledge-graph/portfolio_knowledge_graph.json`

**Build rule:** Every Jira row in `jira_backlog_index.json` becomes a node; link to repos via Component/Label matching + code search.

---

## Phase 5 — Neo4j ingestion

1. Database: `{NEO4J.database}` (e.g. `mvno_java_portfolio`)
2. Scripts: `build_knowledge_graph.py`, `ingest_to_neo4j.py`, `run_kg.sh`
3. Indexes on `repo_name`, `brand`, `domain`, `jira_key`; fulltext on `DocChunk`, `ServiceClass`, **`JiraStory`**

### Agent queries (JIRA ticket → Java code)

```cypher
// Resolve ticket to repos and Java classes
MATCH (t:JiraTask {key: $jiraKey})
OPTIONAL MATCH (t)-[:TRACKED_BY|RELATES_TO*0..1]-(ms:Microservice)
OPTIONAL MATCH (ms)-[:EXPOSES]->(ep:RestEndpoint)
OPTIONAL MATCH (ms)<-[:BELONGS_TO]-(sc:ServiceClass)
RETURN t.summary, collect(DISTINCT ms.repo_name) AS repos,
       collect(DISTINCT ep.path) AS endpoints,
       collect(DISTINCT sc.fqcn) AS classes
```

```cypher
// Stories under epic → repos for a brand
MATCH (e:JiraEpic {name: $epicName})<-[:PART_OF_EPIC]-(s:JiraStory)-[:TRACKED_BY]->(ms:Microservice)
WHERE ms.brand = $brand
RETURN s.key, s.summary, ms.repo_name
```

```cypher
// Semantic + JIRA: find code for open billing stories
CALL db.index.fulltext.queryNodes('portfolio_semantic', 'finalize bill payment')
YIELD node, score
MATCH (node)<-[:TRACKED_BY|DOCUMENTS*1..2]-(j:JiraStory)
WHERE j.status IN ['Open', 'To Do', 'In Progress']
RETURN j.key, node.repo_name, score LIMIT 20
```

---

## Phase 6 — JIRA ↔ repo mapping (derived, not source)

**Source of truth:** `{REPOS_ROOT}/jira/jira_import.csv` (user file)

**Generate (enrichment):**

```
{PORTFOLIO_OUTPUT}/jira/
├── jira_repo_map.csv          # derived: jira_key, repo_name, brand, domain, confidence, evidence
├── jira_unmapped.csv          # tickets with no repo match — needs human review
└── jira_ticket_resolution_playbook.md
```

**`jira_repo_map.csv` columns:**

| Column | Example |
|--------|---------|
| jira_key | TRAC-1234 |
| issue_type | Story |
| summary | Implement payment refund API |
| repo_name | tracfone-payment-service |
| brand | tracfone |
| domain | payment |
| confidence | high \| medium \| low |
| evidence | Component column; label; class name in description |
| primary_package | com.tracfone.payment |
| kg_node_id | ms:tracfone-payment-service |

**Matching priority:**
1. JIRA **Components** = repo name
2. **Labels** = repo or domain token
3. Summary/Description mentions service name or API path found in repo
4. Dependency graph (story implies change in downstream service)

---

## Phase 7 — Output layout

```
{REPOS_ROOT}/
├── jira/
│   └── jira_import.csv                 # USER PROVIDED — input
├── repo-1/                             # Java microservice
├── repo-2/
└── ...

{PORTFOLIO_OUTPUT}/
├── jira/
│   ├── jira_backlog_index.json
│   ├── jira_repo_map.csv               # GENERATED
│   ├── jira_unmapped.csv
│   └── jira_ticket_resolution_playbook.md
├── repo_registry.json
├── dependency-graph/
├── reverse-engineering/
├── knowledge-graph/
│   ├── portfolio_knowledge_graph.json
│   ├── build_knowledge_graph.py
│   ├── ingest_to_neo4j.py
│   └── run_kg.sh
└── progress.json
```

---

## Phase 8 — Execution order

```
0. Load jira_import.csv → jira_backlog_index.json
1. Phase 0  → repo_registry.json (Java repos only, CSV-informed selection)
2. Phase 1  → dependency_graph.json
3. Phase 2 Tier 0 → portfolio reverse-engineering docs
4. Phase 2 Tier 1 → services/*/ (all in-scope repos)
5. Phase 2 Tier 2 → lighthouse/* (hub repos)
6. Phase 3  → semantic_analysis.json
7. Phase 4  → portfolio_knowledge_graph.json (include all JIRA nodes + TRACKED_BY edges)
8. Phase 5  → Neo4j ingest + verify Cypher
9. Phase 6  → jira_repo_map.csv, jira_unmapped.csv
10. Quality checklist
```

---

## Phase 9 — Quality checklist

- [ ] `jira_import.csv` read; not modified
- [ ] Every Epic/Story/Task in CSV has a node in KG (or row in `jira_unmapped.csv` with reason)
- [ ] `repo_registry.json` includes only Java projects
- [ ] In-scope repos have `SERVICE_SUMMARY.md` + `jira_traceability.md`
- [ ] `jira_repo_map.csv` covers ≥80% of Stories/Tasks or gaps documented
- [ ] `portfolio_knowledge_graph.json` valid; Neo4j ingest OK
- [ ] No COBOL/mainframe/non-Java analysis in deliverables
- [ ] No secrets in docs or graph JSON

---

## Phase 10 — Invocation templates

### Full portfolio run

```
REPOS_ROOT: {path}
JIRA CSV: {REPOS_ROOT}/jira/jira_import.csv   # already provided by user
PORTFOLIO_OUTPUT: {path}/portfolio-output

Analyze Java microservices only (Maven/Gradle + Spring Boot).
Brands: Tracfone, Straight Talk (+ shared libs).
Follow Multi-Brand-Java-Portfolio-KAG-Master-Prompt.md Phases 0–9.
Do not regenerate jira_import.csv.
Neo4j database: mvno_java_portfolio
```

### JIRA-driven scoped run

```
Use jira_import.csv to select in-scope repos only.
Brands: straight_talk
Include shared dependencies within 2 hops.
Tier 1 summaries only (skip lighthouse).
```

### Re-link after CSV update

```
User updated {REPOS_ROOT}/jira/jira_import.csv.
Re-parse backlog, refresh JIRA nodes and TRACKED_BY edges in KG, re-ingest Neo4j.
Do not re-scan unchanged repos unless labels/components changed.
```

---

## Appendix A — Java / Spring signals (per repo)

| Area | Signals |
|------|---------|
| API | `@RestController`, `@GetMapping`, springdoc, `openapi.yaml` |
| Service | `@Service`, `@Transactional` |
| Data | `@Entity`, `JpaRepository`, Flyway/Liquibase |
| Messaging | `@KafkaListener`, `KafkaTemplate` |
| Security | Spring Security, `@PreAuthorize`, OAuth2 resource server |
| Inter-service | `@FeignClient`, `WebClient`, `RestTemplate` |
| Config | `application.yml`, Spring Cloud Config |
| Batch | `@Scheduled`, Spring Batch |
| Build | `pom.xml`, `build.gradle.kts`, parent BOM |

---

## Appendix B — `jira_import.csv` example header

```csv
Issue Type,Summary,Description,Epic Name,Priority,Labels,Parent,Story Points,Components
Epic,Tracfone Billing Services,Java microservices for billing domain,Tracfone Billing,High,tracfone;billing,,,billing-platform
Story,[TF-01] Refund API,As a CSR I want POST /refunds...,Tracfone Billing,High,tracfone;payment-service,,5,tracfone-payment-service
Task,Add RefundController,Implement REST endpoint...,Tracfone Billing,High,tracfone,[TF-01] Refund API,2,tracfone-payment-service
```

Adjust column names in `csv_schema.md` if your export differs.

---

## Version

| Version | Date | Notes |
|---------|------|-------|
| 1.1 | 2026-06-25 | Java-only; user-provided jira_import.csv; removed COBOL/telco references |
| 1.0 | 2026-06-25 | Initial draft |
