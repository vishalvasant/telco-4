# Telco Microservices Comparison — With KAG vs Without KAG

**Date:** June 2026  
**Projects compared:**

| Label | Path |
|-------|------|
| **With KAG** | `Level-4/telco-microservices` |
| **Without KAG** | `Level-4/Compare/telco-microservices` |

---

> **Plain language summary (non-technical):** [TELCO-MICROSERVICES-COMPARISON-SUMMARY.md](./TELCO-MICROSERVICES-COMPARISON-SUMMARY.md)

---

## Executive Summary

**`Level-4/telco-microservices` (with KAG context) is the better project** for demos, team handoff, and representing a real mainframe-to-cloud migration.

**`Level-4/Compare/telco-microservices` (without KAG)** is useful mainly as a CAST migration narrative / early scaffold — not as a runnable end-to-end billing system.

---

## Important Naming Clarification

Neither project embeds KAG or Neo4j in the Java runtime. Both are explicit about that.

| Project | What “KAG” means here |
|---------|------------------------|
| **With KAG** (`Level-4/telco-microservices`) | Full Level-4 modernization stack, designed to run **alongside** `Level-4/knowledge-graph/` (Neo4j semantic graph of legacy COBOL/CAST). KAG is ecosystem context, not a microservice dependency. |
| **Without KAG** (`Level-4/Compare/telco-microservices`) | CAST migration **scaffold** in the Compare folder — documentation-heavy, minimal implementation, no link to the knowledge graph project. |

KAG itself lives at `Level-4/knowledge-graph/` (`build_knowledge_graph.py`, `ingest_to_neo4j.py`, `run_kg.sh`) and is run separately from either Java stack.

From the with-KAG README:

> Knowledge graph / Neo4j is **not** included in this runtime stack — see `../knowledge-graph/`.

---

## Side-by-Side Comparison

| Dimension | With KAG | Without KAG |
|-----------|----------|-------------|
| **Maturity** | Production-style demo stack (~78 Java/YAML/UI files) | Skeleton (~19 Java files) |
| **Services** | 6 microservices + API gateway + web UI | 4 services (2 are stubs) |
| **Entry point** | Gateway `:8080`, UI `:3000` | Direct ports `8081–8084` |
| **Postgres** | 16-alpine, port **5433**, DB `telco` | 15-alpine, port **5432**, DB `telcodb` |
| **CDR pipeline** | Dedicated `cdr-service` | Not implemented |
| **Rating** | Dedicated `rating-service` with `RatingEngine` | Tax/discount logic folded into `BillingService`, no rating pipeline |
| **Payments** | Full REST + disputes (TELDISP01) | Entity + boot class only — no controller |
| **Rate plans** | `PlanController` in subscriber-service | Separate `rate-plan-service` stub — no controller |
| **Daily batch** | `POST /api/pipeline/daily` (TELDAY01 chain) | None |
| **Web UI** | CSR dashboard (TINQ, TPAY, pipeline, health) | None |
| **Feature traceability** | `FEATURE_COVERAGE.md` (FR-01–FR-19) | None |
| **Smoke tests** | `scripts/test-all.sh` (10 checks via gateway) | `run.sh test` — rate-plan call fails (no API) |
| **JUnit tests** | Minimal (`spring-boot-starter-test` on subscriber) | None |
| **Inter-service calls** | REST between services (TELAPP2 decoupling) | Shared DB only — no HTTP between services |
| **Mainframe bug fixes** | Documented and implemented | Not addressed |
| **Package namespace** | `com.att.telco` | `com.telco` |
| **Spring Boot** | 3.2.5 | 3.2.0 |

---

## Architecture

### With KAG — Pipeline-Oriented Decomposition

```
┌─────────────┐     ┌──────────────┐
│  Web UI     │────▶│ API Gateway  │ :8080
│  :3000      │     └──────┬───────┘
└─────────────┘            │
     ┌─────────────────────┼─────────────────────┐
     ▼         ▼           ▼           ▼         ▼
 subscriber   cdr      rating     billing   payment
   :8081     :8082      :8083      :8084     :8085
     └─────────────────────┴─────────────────────┘
                           │
                      PostgreSQL :5433

knowledge-graph/ (Neo4j) ── separate process, migration intelligence
```

This mirrors the mainframe batch chain: **CDR ingest → aggregate/rate → bill → pay**, with TELAPP1 and TELAPP2 separated by REST instead of cross-app VSAM.

**Service-to-service flow:**

- `rating-service` → `cdr-service`, `subscriber-service`
- `billing-service` → `rating-service`
- `payment-service` → `billing-service`, `subscriber-service`
- `api-gateway` orchestrates `POST /api/pipeline/daily`

### Without KAG — Monolithic Billing Logic in a Thin Shell

```
subscriber-service :8081  ──┐
billing-service    :8082  ──┼──▶ PostgreSQL :5432 (shared)
payment-service    :8083  ──┤     (stub — no REST)
rate-plan-service  :8084  ──┘     (stub — no REST)
```

All four services share one database. Rating, CDR, and payment are described in README but not wired as a pipeline.

---

## Feature Coverage (Mainframe → Java)

The with-KAG version maps **19 functional requirements** with explicit status in `FEATURE_COVERAGE.md`.

| FR | Mainframe | With KAG | Without KAG |
|----|-----------|----------|-------------|
| FR-01 | TELCDR01 load CDRs | ✅ `POST /api/cdr/ingest` | ❌ Not implemented |
| FR-02 | CDR validation | ✅ Fixed fall-through bug | ❌ |
| FR-03 | CDR error file | ✅ `GET /api/cdr/errors` | ❌ |
| FR-04 | SORT by MSISDN | ✅ rating-service | ❌ |
| FR-05 | TELAGG01 aggregate | ✅ `POST /api/rating/run` | ❌ |
| FR-06 | GDG archive | ✅ `POST /api/cdr/archive` | ❌ |
| FR-07 | TELRAT01 plan lookup | ✅ plans API | ⚠️ Stub service only |
| FR-08 | Voice/data overage | ✅ RatingEngine | ❌ |
| FR-09 | TELTAX01 / TELDSC01 | ✅ No circular CALL | ⚠️ Inlined in BillingService |
| FR-10 | TELBIL01 finalize | ✅ `POST /api/billing/finalize` | ⚠️ `generateBill()` not exposed |
| FR-11 | TELEXT01 extract | ✅ `GET /api/billing/extract` | ❌ |
| FR-12 | TELPAY01 post payment | ✅ `POST /api/payments` | ❌ No controller |
| FR-13 | TELPAYFN record | ✅ Payment entity | ❌ |
| FR-14 | TELDISP01 disputes | ✅ `POST /api/disputes` | ❌ |
| FR-15 | TELMTH01 month-end | ✅ `POST /api/billing/month-end` | ❌ |
| FR-16 | CICS TINQ | ✅ Web UI | ❌ |
| FR-17 | CICS TPAY/TCNF | ✅ Web UI | ❌ |
| FR-18 | IDCAMS VSAM define | ✅ Postgres + JPA | ✅ Postgres + JPA |
| FR-19 | ENT-UNLT zero overage | ✅ RatingEngine | ❌ |

### Hercules Lab Job Equivalents (With KAG Only)

| Job | Mainframe | Cloud equivalent |
|-----|-----------|------------------|
| TEL4LAB | LISTCAT env check | `GET /api/health/platform` |
| TEL4V01 | Catalog scan HERC01.* | Platform health + subscriber list |
| TEL4GDG | GDG catalog | `POST /api/cdr/archive` |

### Application Boundaries (With KAG)

| Legacy | Cloud |
|--------|-------|
| **TELAPP1** — billing VSAM | subscriber, cdr, rating, billing services |
| **TELAPP2** — payment cross-VSAM | payment-service via **REST** to billing + subscriber |
| Cross-app VSAM coupling | **Removed** — API boundaries |

---

## API Surface Comparison

### With KAG — Implemented REST Endpoints (via Gateway `:8080`)

| Service | Key endpoints |
|---------|---------------|
| **Gateway** | `GET /api/health/platform`, `POST /api/pipeline/daily` |
| **Subscriber** | `GET /api/subscribers`, `GET /api/subscribers/{msisdn}`, `PATCH /api/subscribers/{msisdn}/balance` |
| **Plans** | `GET /api/plans`, `GET /api/plans/{code}` |
| **CDR** | `POST /api/cdr/ingest`, `GET /api/cdr/unrated`, `GET /api/cdr/stats`, `GET /api/cdr/errors`, `POST /api/cdr/archive` |
| **Rating** | `POST /api/rating/run`, `GET /api/rating/rated`, `GET /api/rating/unbilled`, `POST /api/rating/mark-billed` |
| **Billing** | `POST /api/billing/finalize`, `GET /api/billing/bills`, `GET /api/billing/extract`, `POST /api/billing/month-end`, `POST /api/billing/{billId}/payment` |
| **Payment** | `POST /api/payments`, `GET /api/payments`, `GET /api/payments/msisdn/{msisdn}`, `GET /api/payments/stats` |
| **Disputes** | `POST /api/disputes`, `GET /api/disputes`, `GET /api/disputes/msisdn/{msisdn}` |

### Without KAG — Actually Implemented

| Service | Endpoints |
|---------|-----------|
| **Subscriber** (`:8081`) | Full CRUD + activate/suspend/terminate + billing-day query |
| **Billing** (`:8082`) | `GET /api/bills`, `GET /api/bills/{billId}`, `GET /api/bills/subscriber/{msisdn}`, `GET /api/bills/overdue` |
| **Payment** (`:8083`) | Actuator health only — **no REST API** |
| **Rate Plan** (`:8084`) | Actuator health only — **no REST API** |

### Without KAG — Documented but Missing

| Documented in README | Status |
|----------------------|--------|
| `POST /api/payments` | No `PaymentController` |
| `GET /api/rate-plans` | No `RatePlanController` |
| `POST /api/bills/generate` | `BillingService.generateBill()` exists but not exposed |
| CDR processing in billing | No CDR entities or ingest |

---

## Why the With-KAG Version Is Better

### 1. It Actually Runs End-to-End

```bash
cd Level-4/telco-microservices
docker compose up --build -d
./scripts/test-all.sh
# UI: http://localhost:3000
```

The Compare version's `run.sh test` calls `GET /api/rate-plans` on port 8084, but there is no `RatePlanController` — that check fails.

### 2. Correct Microservice Boundaries

The with-KAG version splits concerns the way the mainframe did (CDR, rating, billing, payment), with an API gateway orchestrating the batch chain. Payment talks to billing and subscriber over REST — matching the documented TELAPP2 decoupling.

The Compare version collapses rating/tax/discount into billing and leaves payment/rate-plan as boot-only stubs, while README still documents full APIs.

### 3. Mainframe Anti-Patterns Are Fixed, Not Just Described

**CDR fall-through bug** (invalid CDRs written to rated store on mainframe):

```java
// CdrService.java — with-KAG version
continue; // FIXED: mainframe fall-through bug — invalid CDRs NOT written to KSDS
```

**Known improvements documented in FEATURE_COVERAGE.md:**

1. **CDR fall-through bug fixed** — invalid CDRs never written to rated store
2. **No ALTER / circular CALL** — deterministic rating pipeline via consolidated `RatingEngine`
3. **TELAPP2 decoupled** — payments use billing/subscriber APIs only

The Compare version's `ARCHITECTURE.md` discusses anti-patterns but does not implement a full corrected pipeline.

### 4. Demo-Ready Operator Experience

- Professional web UI for subscribers, pipeline, bills, disputes, platform health
- `GET /api/health/platform` (TEL4LAB equivalent)
- `POST /api/pipeline/daily` (TELDAY01 → TELRAT01 → TELBIL01)
- Postgres on **5433** to avoid clashing with Hercules/other stacks
- `scripts/stop-other-containers.sh` for graceful coexistence with legacy lab

### 5. Ecosystem Fit (The Real “KAG” Value)

The with-KAG project is positioned in the full Level-4 story:

| Component | Role |
|-----------|------|
| `TELCO-MAINFRAME-DEMO-TIER4/` | Legacy COBOL source |
| `mainframe-hercules/projects/level4/` | Runnable mainframe lab |
| `cast-delivery/` | CAST Imaging analysis |
| `knowledge-graph/` | Neo4j semantic graph (programs, JCL, anti-patterns) |
| `telco-microservices/` | **Target runtime** |

`FEATURE_COVERAGE.md` ties FR IDs to APIs and documents intentional improvements. That traceability supports leadership demos where KAG explains *why* the migration was shaped this way, and the microservices show *what* was built.

The Compare version is isolated under `Compare/` and does not participate in that traceability loop.

---

## Where the Without-KAG Version Has Merit

It is not useless — it serves a different purpose:

| Strength | Detail |
|----------|--------|
| **CAST migration narrative** | Long README/ARCHITECTURE with COBOL→JPA mapping, anti-pattern tables, CAST references |
| **Subscriber CRUD depth** | Richer subscriber lifecycle (activate/suspend/terminate, billing-day query) than the with-KAG subscriber API |
| **Smaller footprint** | 4 containers vs 8 — faster to spin up if you only need subscriber + read bills |
| **Teaching scaffold** | Shows how CAST analysis might *start* a migration before full decomposition |

Treat it as documentation plus a partial prototype, not the target architecture.

---

## Docker Compose Comparison

| Aspect | With KAG | Without KAG |
|--------|----------|-------------|
| Total services | 8 (postgres + 6 Java + nginx) | 5 (postgres + 4 Java) |
| Postgres version | 16-alpine | 15-alpine |
| Postgres port | 5433 | 5432 |
| Database name | `telco` | `telcodb` |
| API gateway | Yes (`api-gateway:8080`) | No |
| Web UI | Yes (`nginx:3000`) | No |
| CDR service | Dedicated `cdr-service:8082` | No — not implemented |
| Rating service | Dedicated `rating-service:8083` | No — inlined in billing |
| Rate plans | In `subscriber-service` | Separate `rate-plan-service:8084` (stub) |
| Inter-service URLs | Env vars (`CDR_SERVICE_URL`, etc.) | None |
| Build approach | Shared `Dockerfile.template` per module | Per-service `Dockerfile` |
| DB init | JPA `ddl-auto: update` + `DataLoader` | `init-db.sql` mounted at startup |
| Network | Default bridge | Named `telco-network` |

---

## Dependencies Comparison

### With KAG

- Java 17, Spring Boot **3.2.5**
- Modules: subscriber, cdr, rating, billing, payment, api-gateway
- Data services: `spring-boot-starter-web`, `spring-boot-starter-data-jpa`, `spring-boot-starter-actuator`, PostgreSQL
- Gateway: web + actuator only (no JPA)
- **Not present:** Neo4j driver, Spring Data Neo4j, MCP SDK, graph libraries

### Without KAG

- Java 17, Spring Boot **3.2.0**
- Modules: subscriber, billing, payment, rate-plan
- All services: web, JPA, validation, actuator, PostgreSQL, Lombok
- **Not present:** Neo4j, gateway, Feign, Kafka, Spring Security, `spring-boot-starter-test`

---

## Recommendation by Use Case

| Use case | Choose |
|----------|--------|
| Leadership / team demo | **`Level-4/telco-microservices`** |
| Side-by-side with Hercules legacy | **`Level-4/telco-microservices`** (port 5433, `stop-other-containers.sh`) |
| KAG + CAST story (migration intelligence + target runtime) | **`telco-microservices` + `knowledge-graph/`** (run separately) |
| CAST documentation / migration whitepaper source | Compare version README/ARCHITECTURE as reference |
| Quick subscriber CRUD prototype only | Compare subscriber-service (not full billing) |
| Production or further development base | **`Level-4/telco-microservices`** — extend here, not Compare |

---

## Quick Start Commands

### With KAG (Recommended)

```bash
cd Level-4/telco-microservices
chmod +x scripts/*.sh
./scripts/stop-other-containers.sh   # optional: stop Hercules / old stack
docker compose up --build -d
./scripts/test-all.sh

# Open http://localhost:3000 (Web UI)
# API: http://localhost:8080/api/health/platform
```

### Without KAG

```bash
cd Level-4/Compare/telco-microservices
./run.sh start
./run.sh test    # note: rate-plan test will fail (no controller)

# Subscriber API: http://localhost:8081/api/subscribers
# Billing API:    http://localhost:8082/api/bills
```

### KAG (Separate — Not in Either Java Stack)

```bash
cd Level-4/knowledge-graph
./run_kg.sh      # builds graph + ingests to Neo4j database 'telecom'
```

---

## Conclusion

| | With KAG | Without KAG |
|---|----------|-------------|
| **Verdict** | **Winner** — use for demos and development | Reference scaffold only |
| **Runnable pipeline** | Yes | No |
| **Web UI** | Yes | No |
| **KAG integration** | Ecosystem-adjacent (separate `knowledge-graph/`) | None |
| **CAST traceability** | Via FEATURE_COVERAGE + Level-4 docs | Via README/ARCHITECTURE only |

**`Level-4/telco-microservices`** is the operational target architecture. **`Level-4/Compare/telco-microservices`** is a CAST-oriented starter with strong documentation but incomplete implementation.

For the full Level-4 demo story, run:

1. **Legacy:** `./mfherc.sh start level4`
2. **Modern:** `cd Level-4/telco-microservices && docker compose up -d`
3. **KAG:** `cd Level-4/knowledge-graph && ./run_kg.sh`

---

## Related Documentation

| Document | Path |
|----------|------|
| Plain language summary (non-technical) | `Level-4/TELCO-MICROSERVICES-COMPARISON-SUMMARY.md` |
| Feature coverage (with KAG) | `Level-4/telco-microservices/FEATURE_COVERAGE.md` |
| CAST anti-pattern validation | `Level-4/CAST-ANTI-PATTERN-VALIDATION.md` |
| Migration anti-pattern solutions | `Level-4/MIGRATION-ANTI-PATTERN-SOLUTIONS.md` |
| Knowledge graph build | `Level-4/knowledge-graph/` |
| CAST delivery results | `Level-4/cast-delivery/cast-results/TELCO-TIER4/` |
