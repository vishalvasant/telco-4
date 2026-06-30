# Business Logic Documentation — Telco Tier-4 Billing Demo

**Analyst role:** Reverse-engineered from COBOL/JCL/copybooks only. Assumptions labeled.

## 1. Domain Glossary

| Term | Meaning |
|------|---------|
| CDR | Call Detail Record — voice/data/SMS usage event |
| MSISDN | Subscriber mobile number (15 char key) |
| Rating | Applying plan rates, overage, tax, discount to aggregated usage |
| TELAPP1 | Billing application boundary |
| TELAPP2 | Payment application boundary |
| GDG | Generation Data Group for CDR archive (`TELARCHV.CDRS`) |

## 2. End-to-End Business Flow

```mermaid
flowchart TD
    A[Raw CDR file arrives] --> B[TELCDR01 validate + load KSDS]
    B --> C[SORT by MSISDN]
    C --> D[TELAGG01 aggregate per subscriber/period]
    D --> E[TELRAT01 rate + plan lookup]
    E --> F[TELTAX01 tax]
    F --> G[TELDSC01 discount]
    G --> H[TELBIL01 finalize bill VSAM+DB2]
    H --> I[TELPAY01 post payment]
    H --> J[TELMTH01 month-end archive]
```

## 3. Business Rules by Module

### TELCDR01 — CDR Loader

| ID | Rule | Location |
|----|------|----------|
| BR-CDR-001 | MSISDN must not be spaces | `TELCDR01.cbl` lines 132–136 |
| BR-CDR-002 | CDR type must be VO/DA/SM/RV/RD/IV | lines 138–146 |
| BR-CDR-003 | Start date must not be zero | lines 148–152 |
| BR-CDR-004 | Valid CDRs marked UNRATED (`N`) before write | line 154 |
| BR-CDR-005 | Duplicate key → skip (status 22) | lines 172–174 |
| **BUG** | Invalid CDR branches to INVALID-CDR but **falls through** to WRITE-CDR-RECORD (no EXIT) | lines 162–164 |

```mermaid
flowchart TD
    V[VALIDATE-CDR-RECORD] -->|fail| INV[INVALID-CDR no EXIT]
    INV -->|fall-through| W[WRITE-CDR-RECORD]
    V -->|pass| W
```

### TELAGG01 — Usage Aggregator

| ID | Rule | Location |
|----|------|----------|
| BR-AGG-001 | Aggregates voice mins, data MB, SMS count per MSISDN/period | `TELAGG01.cbl` (inferred from JCL `TELDAY01` STEP030) |
| BR-AGG-002 | Uses 2-digit year `WS-PERIOD-YY` with pivot `< 70` | README anti-pattern index; verify in `TELAGG01.cbl` |

### TELRAT01 — Rate Engine

| ID | Rule | Location |
|----|------|----------|
| BR-RAT-001 | Plan lookup from VSAM `PLANFILE`; default `BASIC-00` if not found | `TELRAT01.cbl` lines 134–138 |
| BR-RAT-002 | Voice overage = (mins − included) × local rate | lines 154–163 |
| BR-RAT-003 | Data overage = (MB − included) × overage rate | lines 164–173 |
| BR-RAT-004 | Enterprise plan `ENT-UNLT` uses **ALTER** to jump to zero-overage path | lines 143–147, 176–180 |
| BR-RAT-005 | Subtotal = base + voice + data + SMS charges | lines 183–184 |
| BR-RAT-006 | Calls TELDSC01 for discount (which calls tax chain) | line 187 |

### TELTAX01 / TELDSC01

| ID | Rule | Location |
|----|------|----------|
| BR-TAX-001 | Tax applied post-rating (called from discount chain) | `TELRAT01.cbl` line 99–100 |
| BR-DSC-001 | Circular dynamic call back to TELRAT01 possible | README; `TELDSC01.cbl` |

### TELBIL01 — Bill Finalization

| ID | Rule | Location |
|----|------|----------|
| BR-BIL-001 | Reads rated sequential file; writes bill VSAM + DB2 INSERT | `TELBIL01.cbl` lines 1–15 |
| BR-BIL-002 | Dynamic CALL to HLASM `TELPKDEC` via `WS-PACK-PGMNAME` | header comments lines 8–10 |

### TELPAY01 — Payment Posting (TELAPP2)

| ID | Rule | Location |
|----|------|----------|
| BR-PAY-001 | Updates subscriber balance on `TELSUBFN` | `TELPAY01.cbl` lines 26–31 |
| BR-PAY-002 | Updates bill status on `TELBILLN` (cross-app) | lines 32–37 |
| BR-PAY-003 | Writes payment record to `TELPAYFN` | lines 38–43 |

### Dead / Legacy Modules (intentional)

| Program | Business intent (dormant) | Evidence |
|---------|---------------------------|----------|
| TELDEAD1 | Inter-carrier settlement | `WS-SETTLEMENT-FLAG` never set |
| TELDEAD2 | Orphan — no JCL reference | README line 57 |
| TELDEAD3 | Premium SMS reverse charge (discontinued 2018) | README line 58 |

## 4. Subscriber Lifecycle (SUBRECRD)

```mermaid
stateDiagram-v2
    [*] --> PE: Pending
    PE --> AC: Activation
    AC --> SU: Suspend
    SU --> AC: Reinstate
    AC --> TR: Terminate
    TR --> [*]
```

**Status codes:** `SUB-ACTIVE` AC, `SUB-SUSPENDED` SU, `SUB-TERMINATED` TR, `SUB-PENDING` PE — `COPYBOOKS/SUBRECRD.cpy` lines 24–28

## 5. CDR Record Model (CDRRECRD)

Shared by 9+ programs. **REDEFINES** voice/data/SMS detail in same 60-byte area — `CDRRECRD.cpy` lines 21–54.

| Field | Purpose |
|-------|---------|
| CDR-SEQ-NUM | KSDS primary key |
| CDR-MSISDN | Subscriber |
| CDR-TYPE-CODE | VO/DA/SM/RV/RD/IV |
| CDR-RATED-FLAG | Y/N/E |
| CDR-CHARGE-AMOUNT | S9(7)V99 packed |

## 6. Validation Summary

| Area | Validation | Gap |
|------|------------|-----|
| CDR ingest | MSISDN, type, date | Fall-through writes invalid records |
| Rating | Plan exists | Defaults to BASIC-00 silently |
| Payments | (infer from TELPAY01) | Cross-app VSAM — no API contract |
| Online CICS | BMS maps | Not analyzed in batch path |

## 7. CAST / Static Analysis Highlights

Per `README.md` anti-pattern index — use for demo narrative:

1. Paragraph fall-through (`TELCDR01`)
2. ALTER statement (`TELRAT01`)
3. Dynamic CALL (`TELBIL01`, `TELDSC01`)
4. Dead code (`TELDEAD1`–`3`)
5. Cross-app VSAM (`TELPAY01`, `TELDISP01`)
6. Shared REDEFINES copybook (`CDRRECRD`)
