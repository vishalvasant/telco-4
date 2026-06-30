# Migration Solutions — Anti-Pattern Gallery → Java Microservices

**Purpose:** Show the team how each Anti-Pattern Gallery item (from `TELCO-DEMO-LEADERSHIP-VIZ.html`) is addressed in the **migrated Spring Boot stack** — which service, which file, and what design choice replaces the mainframe risk.

**Java codebase root:** `Level-4/telco-microservices/`  
**Runtime UI:** http://localhost:3000  
**API gateway:** http://localhost:8080/api  

**Companion doc:** `Level-4/CAST-ANTI-PATTERN-VALIDATION.md` (how CAST did or did not detect each pattern)

---

## Modernized architecture (summary)

| Legacy | Java replacement |
|--------|------------------|
| TELAPP1 — COBOL batch + VSAM + DB2 | `telco-subscriber-service`, `telco-cdr-service`, `telco-rating-service`, `telco-billing-service` |
| TELAPP2 — payments/disputes + cross-VSAM | `telco-payment-service` (REST to billing + subscriber) |
| JCL nightly chain (TELDAY01 → TELRAT01 → TELBIL01) | `telco-api-gateway` → `POST /api/pipeline/daily` |
| CICS online (TINQ / TPAY / TCNF) | `telco-web-ui` — Subscribers, Bills, Payment forms |
| VSAM / DB2 files | PostgreSQL + JPA (`docker-compose.yml`, port **5433**) |

---

## CAST Partial (6)

---

### 1. Dynamic CALL with Variable Target

**Legacy problem:** `TELBIL01` calls `CALL WS-PACK-PGMNAME` (JCL `PARM` → `TELPKDEC` HLASM). `TELDSC01` builds program name via `STRING` + dynamic `CALL`. CAST cannot resolve targets.

**Migration solution:**  
No dynamic program invocation. Packing, rating, discount, and tax run as **plain Java methods** with fixed call paths. HLASM `TELPKDEC` is replaced by **`BigDecimal`** arithmetic (no external routine name at runtime).

| What | Where |
|------|--------|
| Rating + discount + tax in one deterministic class (replaces TELRAT01 / TELDSC01 / TELTAX01 chain) | `telco-rating-service/src/main/java/com/att/telco/rating/RatingEngine.java` |
| Orchestrates rating per MSISDN (no CALL between COBOL programs) | `telco-rating-service/.../RatingService.java` → `runRating()` |
| Bill amounts use `BigDecimal` (replaces pack routine for billing display/storage) | `telco-billing-service/.../BillingService.java`, `Bill.java` |

**How to demo:** Run daily pipeline → rating step uses `RatingEngine.rate()` — no `?` in call graph; stack is visible in IDE.

---

### 2. Paragraph Fall-Through

**Legacy problem:** `TELCDR01` — `INVALID-CDR` has no `EXIT`; invalid CDRs can fall through to `WRITE-CDR-RECORD`.

**Migration solution:**  
Explicit validation with **`continue`** — invalid records go to an **error table only**, never to the rated CDR store.

| What | Where |
|------|--------|
| Validate MSISDN, type, date; on failure save `CdrError` and **skip** write | `telco-cdr-service/.../CdrService.java` — `ingest()`, `validate()` (see comment line 38) |
| Error queue API (replaces CDR error file) | `GET /api/cdr/errors` — `CdrController.java` |
| CDR entity uses `ratedFlag = 'N'` only after successful validation | `telco-cdr-service/.../CdrRecord.java` |

**How to demo:** POST invalid CDR to `/api/cdr/ingest` → appears in errors; `unrated` count does not include bad rows.

---

### 3. 2-Digit Year (Y2K Latent)

**Legacy problem:** `TELAGG01` uses `WS-PERIOD-YY` PIC 9(2) with pivot `< 70` — breaks after 2069.

**Migration solution:**  
All billing periods use **`java.time.LocalDate`** (ISO-8601, 4-digit year). Aggregation derives period start/end from CDR `startDate` fields — no 2-digit century pivot.

| What | Where |
|------|--------|
| CDR dates as `LocalDate` | `telco-cdr-service/.../CdrIngestRequest.java`, `CdrRecord.java` |
| Period min/max in aggregation | `telco-rating-service/.../RatingService.java` — `aggregate()` |
| Bill period on finalize | `telco-billing-service/.../BillingService.java` — `finalizeBills()` |
| Pipeline sample data uses `LocalDate.now()` | `telco-api-gateway/.../PipelineController.java` |

**How to demo:** Inspect DB/API — dates like `2026-06-16`, not `YY` fields.

---

### 4. Cross-Application VSAM Coupling

**Legacy problem:** `TELPAY01` / `TELDISP01` (TELAPP2) open `TELSUBFN` and `TELBILLN` owned by TELAPP1 — blocks independent migration.

**Migration solution:**  
**Decoupled microservices.** Payment service does **not** read VSAM. It calls **REST APIs**:

- `BillingClient` → get bill, apply payment  
- `SubscriberClient` → adjust subscriber balance  

| What | Where |
|------|--------|
| Payment posting via HTTP (replaces TELPAY01 VSAM updates) | `telco-payment-service/.../PaymentService.java` — `postPayment()` |
| Billing API client | `telco-payment-service/.../client/BillingClient.java` |
| Subscriber balance API client | `telco-payment-service/.../client/SubscriberClient.java` |
| Bill payment endpoint | `telco-billing-service/.../BillingService.java` — `applyPayment()` |
| Gateway routes `/api/payments/**` to payment-service | `telco-api-gateway/.../ProxyController.java` |

**How to demo:** Web UI **Post Payment** — UI message notes decoupled REST (no cross-app VSAM). Payment service never imports billing JPA entities.

---

### 5. Dormant Dead Code — 19-Year-Old Flag

**Legacy problem:** `TELDEAD1` — `WS-SETTLEMENT-FLAG` never `'Y'`; large settlement paragraph unreachable.

**Migration solution:**  
**Intentionally not ported.** Dead / dormant programs (`TELDEAD1`, `TELDEAD2`, `TELDEAD3`) are excluded from the Java estate — no API, no tables, no UI.

| What | Where |
|------|--------|
| Explicit out-of-scope list | `telco-microservices/FEATURE_COVERAGE.md` — “Dead code TELDEAD1–3 \| Excluded” |

**How to demo:** Modernization removes unreachable legacy surface area rather than re-implementing it.

---

### 6. DB2 + VSAM in Same Batch Execution

**Legacy problem:** `TELBIL01` mixes DB2 cursor and VSAM updates — no single commit boundary.

**Migration solution:**  
**Single persistence model:** PostgreSQL + JPA per service, with **`@Transactional`** service methods. Bill finalization reads rated usage via REST and writes bills in **one billing-service transaction** (no split VSAM/DB2 protocols).

| What | Where |
|------|--------|
| Bill creation in one `@Transactional` method | `telco-billing-service/.../BillingService.java` — `finalizeBills()` |
| Rated usage from rating-service API | `telco-billing-service/.../client/RatingClient.java` |
| Shared database host (all services → `telco` DB) | `telco-microservices/docker-compose.yml` |
| Payment + bill update also transactional per service | `PaymentService.postPayment()`, `BillingService.applyPayment()` |

**How to demo:** `POST /api/billing/finalize` — atomic bill rows; payment updates bill status via API without dual-store risk.

---

## Human Required (3)

These required SME knowledge on mainframe; Java migration **replaces the mechanism** so the risk class disappears or becomes explicit in code/API contracts.

---

### 7. YYDDD Julian Date Semantics

**Legacy problem:** `TELJUL01` — YYDDD arithmetic and cross-century sort issues.

**Migration solution:**  
**No Julian YYDDD in runtime.** Standard **`LocalDate`** everywhere (ingest, rating periods, bill issue/due dates, payments). Java `java.time` handles leap years and ordering correctly.

| What | Where |
|------|--------|
| CDR `startDate` | `CdrIngestRequest.CdrInput.startDate` |
| Bill `issueDate` / `dueDate` | `Bill.java`, `BillingService.finalizeBills()` |
| Month-end uses `LocalDate.now()` | `BillingService.monthEnd()` |
| Payment timestamps | `PaymentService` — `LocalDate` + `LocalTime` |

**Note:** `TELJUL01.cbl` is not reimplemented; Julian conversion is **eliminated** by using modern date types in APIs and JSON (`"startDate": "2026-06-16"`).

---

### 8. Doubly-Dead Hardcoded Disable Flag

**Legacy problem:** `TELDEAD3` — `WS-PREMIUM-ENABLED = 'N'` cascades to nested dead paragraphs.

**Migration solution:**  
Same as item 5 — **not migrated.** Premium SMS / reverse-charge logic from `TELDEAD3` is out of scope; no feature flag or dead branches in Java.

| What | Where |
|------|--------|
| Scope documentation | `telco-microservices/FEATURE_COVERAGE.md` |

---

### 9. CICS COMMAREA Lifecycle

**Legacy problem:** 512-byte `COMMAREA` passed across `TELCICS1` → `TELCICS2` → `TELCICS3` XCTL chain; field lifecycle needs CICS SME.

**Migration solution:**  
**Stateless HTTP + explicit DTOs** instead of COMMAREA. CSR flow is split into **Web UI views** with JSON request bodies — each step sends only the fields needed (bill ID, MSISDN, amount, reference).

| What | Where |
|------|--------|
| Subscriber / bill inquiry (replaces TINQ) | `telco-web-ui/` — Subscribers + Bills views; `GET /api/subscribers`, `GET /api/billing/bills` |
| Payment entry (replaces TPAY) | `telco-web-ui/index.html` — CSR Payment form; `POST /api/payments` |
| Payment request contract | `telco-payment-service/.../PaymentRequest.java` |
| Confirmation / status (replaces TCNF) | Payment `status`, bill `status` codes (`OP`, `PT`, `PD`) on `Bill` entity + UI refresh |

**How to demo:** Walk UI: select bill → payment form pre-filled from row → submit → bill list shows updated status. No hidden 512-byte buffer between hops.

---

## CAST Misses (2)

CAST could not analyze JCL parametrics or DFSORT cards; migration uses **code-first orchestration** and **Java stream aggregation**.

---

### 10. JCL Symbolic Parameter Override Pattern

**Legacy problem:** `TELRATPR` / `TELBILPR` — `INDSN`, `OUTDSN`, `PLANFILE`, `PACKRTN` resolved only at JCL execution.

**Migration solution:**  
**Explicit REST orchestration** in the API gateway — no symbolic parms. Pipeline steps call **fixed HTTP endpoints** with JSON bodies. Configuration is in **Spring properties** (`application.yml` / `docker-compose.yml` service URLs), not JCL override syntax.

| What | Where |
|------|--------|
| Daily chain: ingest → rate → bill | `telco-api-gateway/.../PipelineController.java` — `runDailyPipeline()` |
| Trigger from UI | `telco-web-ui/app.js` — `POST /api/pipeline/daily` |
| Service URL wiring | `telco-api-gateway/src/main/resources/application.yml` — `telco.cdr-service-url`, etc. |
| Batch ID generation in Java (replaces JCL `&DATE`) | `PipelineController.maybeIngestSampleCdrs()` |

**How to demo:** Click **Run Daily Pipeline** in UI or `curl -X POST http://localhost:8080/api/pipeline/daily` — step URLs and payloads are visible in gateway code, not buried in PROC overrides.

---

### 11. DFSORT Conditional Logic (INCLUDE / SUM / OUTREC)

**Legacy problem:** `TELSRT01` (and SORT steps in `TELDAY01`) — business logic in `INCLUDE COND`, `SUM FIELDS`, `OUTREC` control cards; CAST does not parse.

**Migration solution:**  
**In-memory aggregation and sorting in Java** — `Stream` grouping, typed filters, and sums replace DFSORT cards.

| What | Where |
|------|--------|
| Group unrated CDRs by MSISDN (replaces SORT BY MSISDN) | `telco-rating-service/.../RatingService.java` — `groupingBy(CdrRecordDto::msisdn)` |
| Sum voice secs, data KB, SMS per subscriber (replaces SUM FIELDS) | `RatingService.aggregate()` — voice/data/SMS totals |
| Filter by record type `VO`, `DA`, `SM`, etc. (replaces INCLUDE COND) | `VOICE_TYPES`, `DATA_TYPES` sets in `RatingService` |
| CDR list ordering | `CdrService.unrated()` — `OrderByMsisdnAscStartDateAsc` |
| Feature mapping note | `telco-microservices/FEATURE_COVERAGE.md` — FR-04, FR-05 |

**How to demo:** Ingest mixed CDR types → `POST /api/rating/run` → one `RatedUsage` row per MSISDN with aggregated usage.

---

## Quick reference — pattern → Java home

| Gallery # | Pattern | Primary Java location | API / UI |
|-----------|---------|----------------------|----------|
| 6 | Dynamic CALL | `RatingEngine.java` | `POST /api/rating/run` |
| 7 | Fall-through | `CdrService.java` | `POST /api/cdr/ingest`, `GET /api/cdr/errors` |
| 8 | 2-digit year | `LocalDate` across services | JSON date fields |
| 9 | Cross-app VSAM | `PaymentService.java` + clients | `POST /api/payments` |
| 10 | Dormant dead code | Not ported | — |
| 11 | DB2 + VSAM | `BillingService.java` + PostgreSQL | `POST /api/billing/finalize` |
| 12 | YYDDD | `LocalDate` (no TELJUL01) | All date APIs |
| 13 | Doubly-dead flag | Not ported | — |
| 14 | COMMAREA | `telco-web-ui/` + REST DTOs | Bills + Payment views |
| 15 | JCL symbolic | `PipelineController.java` | `POST /api/pipeline/daily` |
| 16 | DFSORT | `RatingService.aggregate()` | `POST /api/rating/run` |

---

## How to run and verify (team)

```bash
cd Level-4/telco-microservices
docker compose up --build -d
./scripts/test-all.sh          # 10/10 API checks
```

| Step | Action |
|------|--------|
| 1 | Open http://localhost:3000 |
| 2 | **CDR Pipeline** → Run Daily Pipeline (items 15, 16, 6, 8) |
| 3 | **Bills & Payments** → Post Payment (items 9, 14) |
| 4 | **Disputes** → Submit dispute (TELDISP01 → `DisputeService.java`) |
| 5 | **Platform Ops** → Month-End (TELMTH01 → `BillingService.monthEnd()`) |

**Further reading:**  
- `telco-microservices/README.md` — architecture and ports  
- `telco-microservices/FEATURE_COVERAGE.md` — mainframe FR mapping  

---

*Aligned with Anti-Pattern Gallery in `TELCO-DEMO-LEADERSHIP-VIZ.html` and validation in `CAST-ANTI-PATTERN-VALIDATION.md`.*
