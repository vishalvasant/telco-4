# API and Integration Documentation — Telco Tier-4 Billing Demo

**Note:** This is a **mainframe estate** — integrations are JCL DD names, VSAM datasets, DB2 SQL, CICS transactions, and dynamic CALLs — not REST APIs.

## 1. Integration Landscape

```mermaid
flowchart TB
    subgraph External["External (inferred)"]
        MSC[MSC / Switch CDR feed]
        CSR[CSR 3270 terminal]
    end
    subgraph Batch["Batch JCL"]
        DAY[TELDAY01]
        RAT[TELRAT01]
        BIL[TELBIL01]
        PAY[TELPAY01]
    end
    subgraph Online["CICS"]
        TMEN[TMEN menu]
        TINQ[TINQ]
        TPAY[TPAY]
        TCNF[TCNF]
    end
    MSC -->|sequential file| DAY
    DAY --> RAT --> BIL
    BIL --> PAY
    CSR --> TMEN --> TINQ --> TPAY --> TCNF
    BIL -->|VSAM+DB2| DS[(Data stores)]
    PAY -->|cross-app VSAM| DS
```

## 2. Batch Program Interfaces (DD → COBOL SELECT)

| Program | DD name | ASSIGN | Access | Dataset (JCL) |
|---------|---------|--------|--------|---------------|
| TELCDR01 | CDRINPUT | — | INPUT seq | TELCO.CDR.INPUT.D&date |
| TELCDR01 | CDROUTPT | — | I-O KSDS | TELCO.CDR.RATED.KSDS |
| TELCDR01 | CDRERROR | — | OUTPUT seq | TELCO.CDR.ERRORS.D&date |
| TELAGG01 | AGGINPUT | — | INPUT | &&CDRSORTED |
| TELAGG01 | AGGOUTPT | — | OUTPUT | TELCO.USAGE.AGG.D&date |
| TELRAT01 | AGGINPUT | AGG-INPUT-FILE | INPUT | From PROC |
| TELRAT01 | PLANFILE | — | INPUT KSDS | TELCO.PLAN.MASTER.KSDS |
| TELBIL01 | RATINPUT | RATED-INPUT-FILE | INPUT | Rated sequential |
| TELBIL01 | BILLFILE | BILL-VSAM-FILE | I-O KSDS | TELBILLN |
| TELPAY01 | PAYINPUT | PAYMENT-INPUT-FILE | INPUT | Payment file |
| TELPAY01 | TELSUBFN | SUBSCRIBER-FILE | I-O KSDS | **Cross-app** |
| TELPAY01 | TELBILLN | BILL-FILE | I-O KSDS | **Cross-app** |
| TELPAY01 | TELPAYFN | PAYMENT-VSAM-FILE | OUTPUT KSDS | TELAPP2 owned |
| TELDISP01 | DISPINPT | DISPUTE-INPUT-FILE | INPUT | Disputes |
| TELDISP01 | TELSUBFN, TELBILLN | — | I-O | Cross-app |

## 3. Dynamic CALL Chain

```mermaid
sequenceDiagram
    participant RAT as TELRAT01
    participant TAX as TELTAX01
    participant DSC as TELDSC01
    participant BIL as TELBIL01
    participant ASM as TELPKDEC
    RAT->>DSC: CALL (discount)
    DSC->>TAX: CALL (tax)
    Note over DSC,RAT: Circular CALL back to TELRAT01 possible
    BIL->>ASM: CALL WS-PACK-PGMNAME
```

| Caller | Callee | Mechanism | Source |
|--------|--------|-----------|--------|
| TELRAT01 | TELDSC01 | STATIC/DYNAMIC | `TELRAT01.cbl` |
| TELDSC01 | TELTAX01 | CALL | README chain |
| TELDSC01 | TELRAT01 | Dynamic (circular) | README |
| TELBIL01 | TELPKDEC | `CALL WS-PACK-PGMNAME` | `TELBIL01.cbl` |

## 4. DB2 Integration (`TELBIL01`)

Embedded SQL (inferred from header / EXEC SQL blocks):

```sql
SELECT MSISDN, ACCOUNT_NUM, ... FROM TELDB.SUBSCRIBERS WHERE MSISDN = :host-msisdn
INSERT INTO TELDB.BILLS (BILL_ID, MSISDN, ...) VALUES (...)
```

**Bind JCL:** `DB2/TELBIND01.jcl` (package plan for TELBIL01).

## 5. CICS Transaction API

| Tran ID | Program | BMS map | Function |
|---------|---------|---------|----------|
| TMEN | TELCMEN | TELBMS01 | Main menu |
| TINQ | TELCICS1 | TELBMS02 | Bill/subscriber inquiry |
| TPAY | TELCICS2 | TELBMS03 | Payment entry |
| TCNF | TELCICS3 | TELBMS04 | Payment confirmation |

### COMMAREA contract (512 bytes)

| Section | Key fields | Screen flow |
|---------|------------|-------------|
| CA-HEADER | TRAN-ID, SCREEN-NUM, FUNCTION-CODE, RETURN-CODE | All |
| CA-SUBSCRIBER-DATA | MSISDN, balance, plan | TINQ → TPAY |
| CA-BILL-DATA | BILL-ID, amount due | TINQ → TPAY |
| CA-PAYMENT-DATA | amount, method CC/DC/AC | TPAY → TCNF |
| CA-AUDIT-TRAIL | USER-ID, TERMINAL-ID | All |

**Return codes:** 0000 OK, 0004 NOT-FOUND, 0008 DUP-KEY, 0012 INVALID, 0016 DB-ERROR, 0020 TIMEOUT — `COMMAREA.cpy`.

## 6. PROC Library

| PROC | Purpose | Symbolic parms |
|------|---------|----------------|
| TELRATPR | Rating chain steps | Overrides in `TELRAT01.jcl` |
| TELBILPR | Billing + extract | `TELBIL01.jcl`; circular override demo per README |

## 7. Cross-Application Coupling (TELAPP1 ↔ TELAPP2)

```mermaid
flowchart LR
    subgraph TELAPP1
        SUB[TELSUBFN]
        BILL[TELBILLN]
    end
    subgraph TELAPP2
        PAYP[TELPAY01]
        DISP[TELDISP01]
        PAYF[TELPAYFN]
    end
    PAYP --> SUB
    PAYP --> BILL
    DISP --> SUB
    DISP --> BILL
    PAYP --> PAYF
```

**Modernization interface (target state — not in repo):**

| Legacy | Suggested API |
|--------|---------------|
| TELSUBFN read/update | `GET /subscribers/{msisdn}`, `PATCH /subscribers/{msisdn}/balance` |
| TELBILLN read/update | `GET /bills/{billId}`, `PATCH /bills/{billId}/status` |
| TELPAYFN write | `POST /payments` |

## 8. REXX / Utility Integrations

| Script | Role |
|--------|------|
| `REXX/TELRX01.rexx` | Catalog scan utility |
| `REXX/TELRX02.rexx` | Date helper |
| `REXX/TELRX03.rexx` | Report formatter |

## 9. Hercules Lab Integration

| Command | Integration |
|---------|-------------|
| `./mfherc.sh submit TEL4LAB.jcl` | Socket reader port 3505 → JES |
| Printer `prt00*.txt` | Job output capture |

## 10. Gaps

- No MQ, EDI, or REST adapters in source.  
- CICS FILE/DB2 definitions not bundled for TK5.  
- Payment file `PAYINPUT` layout not in COPYBOOKS manifest.
