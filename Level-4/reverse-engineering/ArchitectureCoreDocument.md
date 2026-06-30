# Architecture Core Document — Telco Tier-4 Billing Demo

**Project:** `Level-4/TELCO-MAINFRAME-DEMO-TIER4`  
**Domain:** Telecom billing & payments (mainframe batch + CICS)  
**Stack:** COBOL, JCL, VSAM, DB2, CICS/BMS, REXX, HLASM, PL/I (stub)

## 1. Executive Summary

A **synthetic telco billing estate** designed for CAST reverse-engineering and modernization demos. Two logical applications share VSAM files:

- **TELAPP1 (Billing)** — CDR ingest, aggregation, rating, tax/discount, bill finalization, month-end
- **TELAPP2 (Payments)** — payment posting and disputes; **directly reads TELAPP1 VSAM** (primary migration blocker)

**Source:** `TELCO-MAINFRAME-DEMO-TIER4/README.md` lines 69–84

## 2. Technology Stack

| Layer | Technology | Evidence |
|-------|------------|----------|
| Batch runtime | z/OS JES2 | `JCL/TELDAY01.jcl` |
| Online | CICS TS + BMS | `ONLINE/TELCICS*.cbl`, `ONLINE/BMS/*.bms` |
| Data — files | VSAM KSDS/ESDS, GDG | `VSAM/TELVSM*.jcl`, `JCL/TELGDG01.jcl` |
| Data — RDBMS | DB2 for z/OS | `DB2/TELDDL01.sql` |
| Utilities | DFSORT, IDCAMS, IEBGENER | `JCL/TELDAY01.jcl`, `VSAM/` |
| Scripting | REXX | `REXX/*.rexx` |
| Mixed language | HLASM subroutine | `HLASM/TELPKDEC.asm` → called from `TELBIL01.cbl` |

## 3. System Context

```mermaid
flowchart TB
    subgraph External
        SW[Network Switches / Mediation]
        CSR[CSR / Payment Gateway]
        Op[Operations Scheduler]
    end

    subgraph TELAPP1_Billing
        CDR[TELCDR01]
        AGG[TELAGG01]
        RAT[TELRAT01]
        TAX[TELTAX01]
        DSC[TELDSC01]
        BIL[TELBIL01]
        MTH[TELMTH01]
    end

    subgraph TELAPP2_Payments
        PAY[TELPAY01]
        DSP[TELDISP01]
    end

    subgraph Online
        CICS[CICS TMEN/TINQ/TPAY/TCNF]
    end

    subgraph Data
        VSAM[(VSAM TELSUBFN TELBILLN TELCDRFN ...)]
        DB2[(DB2 TELDB)]
        GDG[(GDG TELARCHV.CDRS)]
    end

    SW -->|CDR files| CDR
    Op -->|JCL| CDR
    CDR --> VSAM
    AGG --> RAT
    RAT --> TAX --> DSC
    DSC --> BIL
    BIL --> VSAM
    BIL --> DB2
    CSR -->|payments| PAY
    PAY --> VSAM
    DSP --> VSAM
    CICS --> VSAM
    CICS --> DB2
    MTH --> GDG
```

## 4. Application Boundaries

### TELAPP1 — Billing

| Owns | Programs |
|------|----------|
| `TELSUBFN`, `TELBILLN`, `TELCDRFN`, `TELCDRIN`, `TELCO.PLAN.MASTER.KSDS` | TELCDR01, TELAGG01, TELRAT01, TELTAX01, TELDSC01, TELBIL01, TELEXT01, TELMTH01, TELJUL01, TELGDG01, TELDEAD1–3 |

CICS: TMEN, TINQ, TPAY, TCNF (`ONLINE/`)

### TELAPP2 — Payments

| Owns | Shares from TELAPP1 |
|------|---------------------|
| `TELPAYFN` | `TELSUBFN`, `TELBILLN` |

Programs: TELPAY01, TELDISP01 (`BATCH/TELPAY01.cbl` lines 7–12)

## 5. Batch Pipeline (Run Order)

```mermaid
flowchart LR
    V1[TELVSM01-05] --> D[TELDAY01]
    D --> R[TELRAT01]
    R --> B[TELBIL01]
    B --> P[TELPAY01]
    B --> M[TELMTH01]
```

| # | Job / step | Program(s) | Purpose |
|---|------------|--------------|---------|
| 1–5 | `VSAM/TELVSM01`–`05` | IDCAMS | Define CDR, subscriber, bill, payment VSAM |
| 6 | `JCL/TELDAY01` | TELCDR01, SORT, TELAGG01 | Daily CDR load + aggregate |
| 7 | `JCL/TELRAT01` | TELRAT01 chain via PROC | Rating |
| 8 | `JCL/TELBIL01` | TELEXT01, TELBIL01 | Bill finalization |
| 9 | `JCL/TELPAY01` | TELPAY01 | Payment posting (cross-app) |
| 10 | `JCL/TELMTH01` | TELMTH01 | Month-end close |

**Source:** `README.md` lines 107–120; `JCL/TELDAY01.jcl` lines 6–12

## 6. Component Call Graph (Rating Chain)

```mermaid
flowchart LR
    RAT[TELRAT01] -->|CALL| TAX[TELTAX01]
    TAX -->|CALL| DSC[TELDSC01]
    DSC -->|dynamic CALL| RAT
```

**Anti-pattern:** circular dynamic dependency (`TELRAT01.cbl` line 187; `TELDSC01.cbl` — see BusinessLogicDocumentation.md)

## 7. Proposed Cloud Decomposition (from README)

| Mainframe | Cloud target |
|-----------|--------------|
| CICS TINQ/TPAY/TCNF | subscriber-account-service (REST) |
| TELCDR01 + TELAGG01 | cdr-ingestion-service + Kafka |
| TELRAT01 + TELTAX01 + TELDSC01 | rating-engine-service |
| TELBIL01 | billing-service + Aurora |
| TELMTH01 | Spring Batch / ECS |
| TELPAY01 / TELDISP01 | payment-service / dispute-service |

**Migration sequence:** subscriber → rating → billing → payment → dispute → decommission VSAM

## 8. Design Patterns & Gaps

| Pattern | Present? | Notes |
|---------|----------|-------|
| Batch pipeline | Yes | JCL-orchestrated |
| Shared copybooks | Yes | High coupling via `CDRRECRD.cpy` |
| Stored procedures | No | Logic in COBOL |
| API gateway | No | CICS 3270 only |
| Dead code modules | Yes | TELDEAD1–3 intentionally orphaned |

## 9. Integration Risks

| Risk | Severity | Reference |
|------|----------|-----------|
| Cross-app VSAM coupling (TELAPP2 → TELAPP1 files) | Critical | `TELPAY01.cbl` DD TELSUBFN, TELBILLN |
| Dynamic CALL targets invisible to static analysis | High | `TELBIL01.cbl`, `TELDSC01.cbl` |
| ALTER / GO TO manipulation | High | `TELRAT01.cbl` lines 143–151 |
| Paragraph fall-through bug | High | `TELCDR01.cbl` lines 162–164 |
| 2-digit date fields | Medium | `TELAGG01.cbl`, `TELJUL01.cbl` |
| DB2 + VSAM dual-write in TELBIL01 | Medium | `TELBIL01.cbl` header comments |
