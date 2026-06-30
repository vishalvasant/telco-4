# Telco Billing Mainframe Demo — Tier 4

**Domain:** Telecom / Billing  
**Emulator:** Hercules / TK4- / MVS 3.8j  
**CAST Usage:** Live reverse-engineering  
**Demo Format:** Mixed (live CAST + scripted code walkthrough)  
**Modernization Target:** Spring Boot microservices on AWS/Azure/GCP  

---

## File Manifest (63 files)

```
TELCO-MAINFRAME-DEMO-TIER4/
├── COPYBOOKS/           10 files — shared data structures
├── BATCH/               15 files — batch COBOL programs
├── ONLINE/               4 files — CICS programs
│   └── BMS/              4 files — BMS mapsets
├── JCL/                  8 files — job streams
│   └── PROCS/            2 files — cataloged procedures
├── DB2/                  2 files — DDL + BIND JCL
├── VSAM/                 5 files — IDCAMS definitions
├── REXX/                 3 files — utility scripts
├── HLASM/                1 file  — assembler subroutine
└── PLI/                  1 file  — PL/I stub
```

---

## What Runs on Hercules vs. CAST-Only

| File | Runs on Hercules | CAST Analyzes |
|------|:---:|:---:|
| All BATCH/*.cbl | ✅ | ✅ |
| All JCL/*.jcl | ✅ | ✅ |
| VSAM/*.jcl (IDCAMS) | ✅ | ✅ |
| REXX/*.rexx | ✅ | ✅ |
| HLASM/TELPKDEC.asm | ✅ | ✅ |
| ONLINE/*.cbl (CICS) | ❌ Reference only | ✅ |
| ONLINE/BMS/*.bms | ❌ Reference only | ✅ |
| DB2/TELDDL01.sql | ❌ Reference only | ✅ |
| PLI/TELPLI01.pli | ❌ Reference only | ✅ |

---

## Anti-Pattern Index — What CAST Will Flag

| Anti-Pattern | File | Description |
|---|---|---|
| **Paragraph fall-through** | `TELCDR01.cbl` | `INVALID-CDR` label has no `EXIT` — invalid CDRs also get written to output. Bug since 1997. |
| **2-digit year (YY) arithmetic** | `TELAGG01.cbl` | `WS-PERIOD-YY` uses 2-digit year. Pivot cutoff `< 70` fails in 2070+. |
| **ALTER statement** | `TELRAT01.cbl` | `ALTER APPLY-RATE-PARA TO PROCEED TO SPECIAL-RATE-CALC` — dynamic GO TO target invisible to static analysis. |
| **Dynamic CALL (target variable)** | `TELBIL01.cbl` | `CALL WS-PACK-PGMNAME` — CAST shows call target as `?`. |
| **Circular dynamic call chain** | `TELDSC01.cbl` | `TELRAT01 → TELDSC01 → (dynamic) TELRAT01`. Cyclic dependency in CAST call graph. |
| **YYDDD Julian date arithmetic** | `TELJUL01.cbl` | All date math uses YYDDD 2-digit year. Cross-year comparisons sort wrong. |
| **Dead code (flag never set)** | `TELDEAD1.cbl` | `WS-SETTLEMENT-FLAG` initialized to `N`, never changed. `INTER-CARRIER-SETTLEMENT` paragraph never reached in 19 years. |
| **Dead code (orphaned program)** | `TELDEAD2.cbl` | No JCL references this program. Disconnected node in CAST call graph. |
| **Dead code (discontinued service)** | `TELDEAD3.cbl` | Premium SMS service discontinued 2018. `WS-PREMIUM-ENABLED` hardcoded `N`. Doubly-dead `REVERSE-CHARGE-CALC`. |
| **Cross-app VSAM coupling** | `TELPAY01.cbl`, `TELDISP01.cbl` | TELAPP2 directly accesses `TELSUBFN` and `TELBILLN` owned by TELAPP1. Visible in JCL DD statements. |
| **Nested copybook** | `WRKSTORE.cpy` | Includes both `SUBRECRD` and `ERRCODES`. Changing `SUBRECRD` forces recompile of all WRKSTORE users. |
| **REDEFINES across 3 CDR types** | `CDRRECRD.cpy` | Voice/Data/SMS records redefine same 60-byte area. 9 programs share this structure. |
| **HLASM mixed-language dependency** | `TELPKDEC.asm` | Assembler subroutine called from COBOL via dynamic call. Mixed-language dependency. |
| **PL/I in COBOL estate** | `TELPLI01.pli` | PL/I stub in mixed estate. Called from dead code path in TELDEAD1. |
| **5-generation GDG family** | `TELARCHV.CDRS` | Referenced across two job streams (TELDAY01, TELMTH01). Generational data flow hard to trace. |
| **Circular PROC library overrides** | `TELBILPR.jcl` | Proc library 2 demonstrates symbolic parameter override pattern. |

---

## Application Boundaries (CAST Will Surface These)

### TELAPP1 — Billing Application
**Owns:** `TELSUBFN`, `TELBILLN`, `TELCDRFN`, `TELCDRIN`, `TELCO.PLAN.MASTER.KSDS`  
**Programs:** TELCDR01, TELAGG01, TELRAT01, TELTAX01, TELDSC01, TELBIL01, TELEXT01, TELMTH01, TELJUL01, TELGDG01, TELDEAD1-3  
**CICS txns:** TMEN, TINQ, TPAY, TCNF  

### TELAPP2 — Payment Application
**Owns:** `TELPAYFN`  
**Shares (cross-app):** `TELSUBFN`, `TELBILLN`  
**Programs:** TELPAY01, TELDISP01  

**The cross-app coupling is the key modernization blocker.** TELAPP2 cannot be migrated to a Spring Boot Payment Service without either:
1. Exposing a Subscriber API and Bill API from TELAPP1, or
2. Migrating both applications simultaneously.

---

## CAST Loading Instructions

1. Create a new CAST Imaging application: `TELCO-BILLING-DEMO`
2. Add a technology root for **COBOL** pointing to `BATCH/` and `ONLINE/`
3. Add a technology root for **JCL** pointing to `JCL/` (including `PROCS/`)
4. Add a technology root for **REXX** pointing to `REXX/`
5. Add a technology root for **HLASM** pointing to `HLASM/`
6. Add a technology root for **PL/I** pointing to `PLI/`
7. Add copybooks path: `COPYBOOKS/`
8. Add a **second application** `TELCO-PAYMENTS-DEMO` with `BATCH/TELPAY01.cbl` and `BATCH/TELDISP01.cbl`
9. Run analysis — CAST will auto-detect the cross-application VSAM coupling between both applications.

**Key CAST views for the demo:**
- Call graph starting from `TELRAT01` → shows the 3-level chain + circular dependency
- Dependency map of `TELSUBFN` → shows TELAPP1 + TELAPP2 both accessing it
- Dead code report → finds TELDEAD1-3 and the dead paragraphs within them
- Object-level coupling → `CDRRECRD` referenced by 9+ programs

---

## Hercules Run Order

```
1. TELVSM01 — Define CDR VSAM files
2. TELVSM02 — Define Subscriber KSDS + alternate index
3. TELVSM03 — Define Bill + Payment KSDS
4. TELVSM04 — BLDINDEX (run after loading test subscriber data)
5. TELVSM05 — Define Plan VSAM
6. TELDAY01 — Daily CDR processing (TELCDR01 → SORT → TELAGG01)
7. TELRAT01 — Rating run (TELRAT01 chain via PROC)
8. TELBIL01 — Bill finalization (TELEXT01 + TELBIL01)
9. TELPAY01 — Payment posting (TELAPP2 - shows cross-app access)
10. TELMTH01 — Month-end close (run at end of month)
```

---

## Proposed Spring Boot Microservice Decomposition

```
Mainframe TELAPP1 (Billing)     →  Cloud Target
─────────────────────────────────────────────────────────────────
CICS TINQ/TPAY/TCNF             →  subscriber-account-service (Spring Boot)
                                     REST: GET /subscribers/{msisdn}
                                     REST: POST /payments
TELCDR01 + TELAGG01             →  cdr-ingestion-service (Spring Boot + Kafka)
TELRAT01 + TELTAX01 + TELDSC01  →  rating-engine-service (Spring Boot)
TELBIL01                        →  billing-service (Spring Boot + Aurora)
TELMTH01                        →  batch-orchestration (Spring Batch on ECS)
DB2 SUBSCRIBERS table           →  Amazon Aurora PostgreSQL (subscribers)
DB2 BILLS table                 →  Amazon Aurora PostgreSQL (bills)
VSAM TELSUBFN                   →  Amazon Aurora (migrated, decommission VSAM)

Mainframe TELAPP2 (Payments)    →  Cloud Target
─────────────────────────────────────────────────────────────────
TELPAY01                        →  payment-service (Spring Boot)
                                     REST: POST /payments/{billId}/post
TELDISP01                       →  dispute-service (Spring Boot)
                                     REST: POST /disputes
                                   Both call subscriber-account-service API
                                   (eliminating cross-app VSAM coupling)
```

**Migration sequence:** subscriber-account-service → rating-engine-service → billing-service → payment-service → dispute-service → decommission VSAM files

---

*Generated by Claude (Mainframe Modernization Expert) — Tier 4 v1.0 — 2026-06-12*
