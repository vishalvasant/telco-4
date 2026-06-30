# Data Model — Telco Tier-4 Billing Demo

## 1. Storage Topology

```mermaid
flowchart LR
    subgraph VSAM["VSAM KSDS / AIX"]
        CDR[TELCO.CDR.RATED.KSDS]
        SUB[TELSUBFN]
        BILL[TELBILLN]
        PAY[TELPAYFN]
        PLAN[PLANFILE]
    end
    subgraph DB2["DB2 TELDB"]
        SUBS[(SUBSCRIBERS)]
        BILLS[(BILLS)]
        PLANS[(RATE_PLANS)]
    end
    subgraph SEQ["Sequential / GDG"]
        RAW[TELCO.CDR.INPUT]
        AGG[TELCO.USAGE.AGG]
        ARCH[TELARCHV.CDRS GDG]
    end
    CDR --> AGG
    AGG --> BILL
    BILL --> BILLS
    SUB --> SUBS
    PLAN --> PLANS
    CDR --> ARCH
```

## 2. Entity Relationship (logical)

```mermaid
erDiagram
    SUBSCRIBER ||--o{ CDR : generates
    SUBSCRIBER ||--o{ BILL : receives
    SUBSCRIBER }o--|| RATE_PLAN : subscribes
    BILL ||--o{ PAYMENT : settled_by
    BILL {
        char BILL_ID PK
        char MSISDN FK
        date PERIOD_START
        date PERIOD_END
        decimal TOTAL_AMOUNT
        char STATUS_CODE
    }
    SUBSCRIBER {
        char MSISDN PK
        char ACCOUNT_NUM
        char PLAN_CODE FK
        char STATUS_CODE
        decimal CURRENT_BALANCE
    }
    CDR {
        char CDR_SEQ_NUM PK
        char MSISDN FK
        char CDR_TYPE_CODE
        char RATED_FLAG
        packed CHARGE_AMOUNT
    }
    RATE_PLAN {
        char PLAN_CODE PK
        decimal MONTHLY_FEE
        int VOICE_INCL_MINS
        int DATA_INCL_MB
    }
    PAYMENT {
        char PAY_ID PK
        char BILL_ID FK
        decimal PAY_AMOUNT
    }
```

## 3. Copybook Structures

### CDRRECRD (`COPYBOOKS/CDRRECRD.cpy`)

| Field | PIC | Notes |
|-------|-----|-------|
| CDR-SEQ-NUM | X(12) | KSDS key |
| CDR-MSISDN | X(15) | Subscriber |
| CDR-TYPE-CODE | X(2) | VO/DA/SM/RV/RD/IV |
| CDR-START-DATE | 9(8) | CCYYMMDD |
| CDR-RATED-FLAG | X(1) | N/Y/E |
| CDR-CHARGE-AMOUNT | S9(7)V99 COMP-3 | |
| CDR-DETAIL-AREA | 60 bytes | **REDEFINES** voice/data/SMS |

**Consumers:** TELCDR01, TELAGG01, TELRAT01, TELMTH01, +5 others (README: 9+ programs).

### SUBRECRD (`COPYBOOKS/SUBRECRD.cpy`)

| Field | PIC | DB2 map |
|-------|-----|---------|
| SUB-MSISDN | X(15) | MSISDN |
| SUB-ACCOUNT-NUM | X(10) | ACCOUNT_NUM |
| SUB-PLAN-CODE | X(8) | PLAN_CODE |
| SUB-STATUS | X(2) | STATUS_CODE (AC/SU/TR/PE) |
| SUB-CURRENT-BALANCE | S9(7)V99 COMP-3 | CURRENT_BALANCE |

### BILLREC (`COPYBOOKS/BILLREC.cpy`)

| Field | PIC | DB2 map |
|-------|-----|---------|
| BILL-ID | X(12) | BILL_ID |
| BILL-MSISDN | X(15) | MSISDN |
| BILL-STATUS | X(2) | OP/PD/PT/OD/DS/WO |
| BILL-TOTAL-AMOUNT | S9(7)V99 COMP-3 | TOTAL_AMOUNT |
| BILL-AMOUNT-DUE | S9(7)V99 COMP-3 | AMOUNT_DUE |

### PLANREC (`COPYBOOKS/PLANREC.cpy`)

VSAM plan master mirror of `TELDB.RATE_PLANS` seed rows (BASIC-00, SILV-100, GOLD-200, PLAT-500, ENT-UNLT).

## 4. DB2 Schema (`DB2/TELDDL01.sql`)

### Tablespaces

| Tablespace | Table | Notes |
|------------|-------|-------|
| SUBSTS | SUBSCRIBERS | ROW lock, compress |
| BILLTS | BILLS | 12 partitions by month, BP32K |
| RATETS | RATE_PLANS | TABLE lock |

### Constraints

- `SUBS_STATUS_CK`: AC, SU, TR, PE  
- `BILLS_STATUS_CK`: OP, PD, PT, OD, DS, WO  
- `BILLS_SUB_FK`: MSISDN → SUBSCRIBERS  

### Indexes

| Index | Columns |
|-------|---------|
| XSUBS1 (cluster) | MSISDN |
| XSUBS2 | ACCOUNT_NUM |
| XBILLS1 (cluster) | BILL_ID |
| XBILLS2 | MSISDN, PERIOD_START DESC |

## 5. VSAM Catalog (from JCL / VSAM define)

| Dataset | Type | Owner app | Programs |
|---------|------|-----------|----------|
| TELCO.CDR.RATED.KSDS | KSDS | TELAPP1 | TELCDR01, SORT |
| TELSUBFN | KSDS + AIX | TELAPP1 | TELBIL01, TELPAY01, TELDISP01 |
| TELBILLN | KSDS | TELAPP1 | TELBIL01, TELPAY01, TELDISP01 |
| TELPAYFN | KSDS | TELAPP2 | TELPAY01 |
| TELCO.PLAN.MASTER.KSDS | KSDS | TELAPP1 | TELRAT01 |
| TELARCHV.CDRS | GDG base | TELAPP1 | TELDAY01, TELMTH01 |

## 6. Cross-Store Consistency

| Concern | VSAM | DB2 | Gap |
|---------|------|-----|-----|
| Subscriber | TELSUBFN | SUBSCRIBERS | Dual-write in TELBIL01; no sync job documented |
| Bill | TELBILLN | BILLS | TELBIL01 INSERT + WRITE |
| Plan | PLANFILE | RATE_PLANS | Seed in DDL; VSAM load JCL not in repo |

## 7. CICS COMMAREA (`COMMAREA.cpy`)

512-byte structure carrying subscriber, bill, payment, audit across TINQ → TPAY → TCNF. Not persisted — session state only.

## 8. Assumptions

- DCLGEN copybooks (`DCLSUBS`, `DCLBILLS`, etc.) align 1:1 with DDL.  
- Payment record layout in `TELPAYFN` inferred from `TELPAY01.cbl` (not separate copybook in manifest).  
- `TELDEAD*` file layouts are legacy/orphan — exclude from production ER.
