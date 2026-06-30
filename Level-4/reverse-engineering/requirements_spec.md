# Requirements Specification — Telco Tier-4 Billing Demo

**Source:** Reverse-engineered from `TELCO-MAINFRAME-DEMO-TIER4/` COBOL, JCL, DDL, README.  
**Assumption:** Production z/OS target; demo estate may not run end-to-end on TK5 Hercules.

## Functional Requirements

| ID | Requirement | Source |
|----|-------------|--------|
| FR-01 | System shall ingest raw CDR files and load valid records into VSAM KSDS `TELCO.CDR.RATED.KSDS` | `TELCDR01.cbl`, `TELDAY01.jcl` STEP010 |
| FR-02 | System shall reject CDRs with blank MSISDN, invalid type, or zero start date | `TELCDR01.cbl` VALIDATE-CDR-RECORD |
| FR-03 | System shall write invalid CDRs to error dataset `TELCO.CDR.ERRORS.D&date` | `TELDAY01.jcl` CDRERROR DD |
| FR-04 | System shall sort unrated CDRs by MSISDN, date, time before aggregation | `TELDAY01.jcl` STEP020 SORT FIELDS |
| FR-05 | System shall aggregate voice minutes, data MB, and SMS count per subscriber/period | `TELAGG01.cbl`, STEP030 |
| FR-06 | System shall archive daily CDRs to GDG `TELARCHV.CDRS(+1)` | `TELDAY01.jcl` STEP040 |
| FR-07 | System shall rate usage using plan master (VSAM `PLANFILE` / DB2 `RATE_PLANS`) | `TELRAT01.cbl`, `TELDDL01.sql` |
| FR-08 | System shall apply voice/data/SMS overage charges per plan | `TELRAT01.cbl` CALC-*-OVERAGE |
| FR-09 | System shall apply tax and discount via subroutine chain | `TELTAX01`, `TELDSC01` |
| FR-10 | System shall finalize bills to VSAM `TELBILLN` and DB2 `TELDB.BILLS` | `TELBIL01.cbl` |
| FR-11 | System shall extract subscriber alternate-index path for reporting | `TELEXT01.cbl` |
| FR-12 | System shall post payments updating subscriber balance and bill status | `TELPAY01.cbl` |
| FR-13 | System shall record payments in `TELPAYFN` VSAM | `TELPAY01.cbl` |
| FR-14 | System shall process billing disputes against subscriber and bill files | `TELDISP01.cbl` |
| FR-15 | Operator shall run month-end close and GDG management | `TELMTH01.jcl`, `TELGDG01` |
| FR-16 | CSR shall inquire subscriber/bill via CICS transaction TINQ | `TELCICS1.cbl`, COMMAREA |
| FR-17 | CSR shall post payment via CICS TPAY → TCNF 3-screen flow | `TELCICS2/3.cbl`, COMMAREA |
| FR-18 | Operator shall define VSAM clusters via IDCAMS | `VSAM/TELVSM01`–`05` |
| FR-19 | System shall support enterprise unlimited plan with zero overage path | `TELRAT01.cbl` ALTER / ENT-UNLT |

## Non-Functional Requirements

| ID | Requirement | Evidence |
|----|-------------|----------|
| NFR-01 | Batch processing; daily CDR job `TELDAY01` orchestrates pipeline | JCL |
| NFR-02 | CICS online path uses 512-byte fixed COMMAREA | `COMMAREA.cpy` |
| NFR-03 | Bill table partitioned by billing month (12 parts) | `TELDDL01.sql` BILLTS |
| NFR-04 | VSAM KSDS with alternate index for subscriber path lookup | `TELEXT01`, VSAM JCL |
| NFR-05 | EBCDIC encoding on DB2 tables | `TELDDL01.sql` CCSID EBCDIC |
| NFR-06 | CAST Imaging shall surface call graph, dead code, cross-app coupling | `README.md` |
| NFR-07 | Mixed-language: COBOL calls HLASM `TELPKDEC` for packed-decimal ops | `TELBIL01.cbl`, `TELPKDEC.asm` |
| NFR-08 | GDG retention: 5 generations for CDR archive | README, `TELARCHV.CDRS` |

## Known Defects (documented anti-patterns)

| ID | Issue | Impact |
|----|-------|--------|
| DEF-01 | `INVALID-CDR` paragraph lacks EXIT — fall-through writes bad CDRs | Revenue / data quality |
| DEF-02 | 2-digit year in `TELAGG01`, `TELJUL01` | Y2070+ date errors |
| DEF-03 | ALTER in `TELRAT01` | Untestable control flow |
| DEF-04 | Circular dynamic CALL `TELRAT01` ↔ `TELDSC01` | Stack risk, analysis blind spot |
| DEF-05 | TELAPP2 direct VSAM on TELAPP1 files | Blocks independent migration |

## Out of Scope (current repo)

- Live payment gateway / PCI DSS implementation  
- Real-time rating (prepaid)  
- Full CICS region on TK5 Hercules (reference only)  
- DB2 runtime on TK5 (DDL reference only)  
- Network provisioning / OSS/BSS integration  
- Automated test harness / unit tests  

## Traceability Matrix (sample)

| FR | Primary module | JCL |
|----|----------------|-----|
| FR-01–06 | TELCDR01, TELAGG01 | TELDAY01 |
| FR-07–09 | TELRAT01, TELTAX01, TELDSC01 | TELRAT01 |
| FR-10–11 | TELBIL01, TELEXT01 | TELBIL01 |
| FR-12–14 | TELPAY01, TELDISP01 | TELPAY01, TELDISP01 |
| FR-16–17 | TELCICS1–3 | TELCICS |
