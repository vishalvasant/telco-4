# Security Analysis — Telco Tier-4 Billing Demo

**Method:** STRIDE-lite on batch/CICS/VSAM/DB2 estate. Demo code — not production-hardened.

## 1. Asset Inventory

| Asset | Classification | Location |
|-------|----------------|----------|
| MSISDN | PII / subscriber identifier | CDRRECRD, SUBRECRD, DB2 |
| Subscriber name | PII | SUBRECRD, SUBSCRIBERS table |
| Account number | Sensitive | BILLREC, COMMAREA |
| Payment card method codes | PCI-adjacent (no PAN in repo) | COMMAREA CA-PAY-METHOD |
| Bill amounts | Business confidential | BILLREC, BILLS |
| RACF profiles | Platform security | `JCL/TELRACF.jcl` (reference) |

## 2. Trust Boundaries

```mermaid
flowchart TB
    subgraph Ops["Operations / Batch"]
        JES[JES submitter]
        BATCH[Batch programs]
    end
    subgraph Online["CICS region"]
        TSO[CSR terminal]
        CICS[CICS programs]
    end
    subgraph Data["Data tier"]
        VSAM[(VSAM)]
        DB2[(DB2)]
    end
    JES --> BATCH --> VSAM
    JES --> BATCH --> DB2
    TSO --> CICS --> VSAM
    TSO --> CICS --> DB2
```

## 3. STRIDE Findings

| ID | Category | Finding | Severity | Evidence |
|----|----------|---------|----------|----------|
| SEC-01 | Spoofing | Batch jobs use `NOTIFY=&SYSUID` — socket submit on TK5 required hardcoded `HERC01` | Low (lab) | Hercules lab notes |
| SEC-02 | Tampering | TELAPP2 updates TELAPP1 VSAM without API validation layer | **High** | `TELPAY01.cbl` TELSUBFN/TELBILLN |
| SEC-03 | Tampering | Invalid CDRs may be written to KSDS (fall-through bug) | **High** | `TELCDR01.cbl` 162–164 |
| SEC-04 | Repudiation | COMMAREA audit fields (USER-ID, TERMINAL-ID) — persistence not shown | Medium | `COMMAREA.cpy` |
| SEC-05 | Info disclosure | CDR error file may contain PII in clear text sequential | Medium | CDRERROR DD |
| SEC-06 | DoS | Circular dynamic CALL chain risk | Medium | TELDSC01 → TELRAT01 |
| SEC-07 | Elevation | RACF dataset profiles referenced in VSAM JCL — TK5 blocks socket create | Medium | TK5 RAKF000A |
| SEC-08 | Info disclosure | SYSPRINT/SYSOUT may log MSISDN in DISPLAY | Low | Various COBOL |

## 4. Authentication & Authorization

| Layer | Mechanism | Gap |
|-------|-----------|-----|
| z/OS batch | User ID on JOB card, RACF dataset profiles | Cross-app DD access not restricted in code |
| CICS | Inferred RACF transaction security | `TELRACF.jcl` reference only |
| DB2 | Plan binding to auth ID | Not validated in repo |
| Application | No in-program auth checks in batch | Any job with DD access can update bills |

## 5. Data Protection

| Control | Status |
|---------|--------|
| Encryption at rest | Not in application code |
| Field-level masking | Not implemented |
| Tax exempt flag | `TAX_EXEMPT_FLAG` in DDL — used by rating chain |
| Credit limit | `CREDIT_LIMIT` on SUBSCRIBERS — enforcement not traced in TELPAY01 |

## 6. PII Flow (MSISDN)

```mermaid
flowchart LR
    IN[CDR input file] --> CDR[TELCDR01]
    CDR --> KSDS[CDR KSDS]
    KSDS --> AGG[TELAGG01]
    AGG --> RAT[TELRAT01]
    RAT --> BIL[TELBIL01]
    BIL --> VSAM[TELBILLN]
    BIL --> DB2[TELDB.BILLS]
    PAY[TELPAY01] --> VSAM
```

## 7. Recommendations (modernization)

1. **Decouple TELAPP2** — payment service calls billing API with OAuth2/mTLS; no direct VSAM.  
2. **Fix DEF-01** — prevent invalid CDR persistence.  
3. **Central audit** — append-only payment audit log (S3 + immutability).  
4. **Secrets** — no credentials in JCL; use vault for DB2 auth in cloud target.  
5. **Least privilege** — separate RACF profiles for batch vs payment updater.  

## 8. Compliance Notes (inferred)

| Regulation | Relevance |
|------------|-----------|
| GDPR / CCPA | MSISDN + name = personal data |
| PCI DSS | If card data added beyond method code — scope expands |
| SOX | Bill amount integrity — tampering risk SEC-02, SEC-03 |

## 9. Assumptions

- `TELRACF.jcl` defines intended production RACF model but was not executed in analysis.  
- No penetration test or runtime RACF audit performed.
