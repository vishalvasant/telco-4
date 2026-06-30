# User Stories (Jira-ready) — Telco Tier-4 Billing Demo

Modernization and remediation stories traced to real modules in `TELCO-MAINFRAME-DEMO-TIER4/`.

> **Jira backlog for Java migration:** see [jira_import.csv](./jira_import.csv) — 9 Epics, 29 Stories, 43 Tasks (`[JM-XX]` IDs). CAST/KAG/Hercules items removed. This file provides narrative detail for the original discovery stories (TEL4-1 through TEL4-16).

## Epic: TEL4-DISC — Discovery & CAST

### TEL4-1 Load estate into CAST Imaging
**As an** enterprise architect  
**I want** to load BATCH, ONLINE, JCL, COPYBOOKS, HLASM, REXX into CAST  
**So that** call graphs and cross-app coupling are visible  

**Acceptance:** CAST shows TELRAT01 call chain and TELSUBFN dual-app access per README CAST instructions  

---

### TEL4-2 Document TELAPP1 / TELAPP2 boundaries
**As a** migration lead  
**I want** application boundary documentation with owned vs shared datasets  
**So that** payment service extraction scope is clear  

**Acceptance:** ArchitectureCoreDocument.md lists TELSUBFN, TELBILLN as shared coupling points  

---

## Epic: TEL4-DATA — Data quality & CDR pipeline

### TEL4-3 Fix CDR validation fall-through
**As a** billing operations manager  
**I want** invalid CDRs rejected without writing to KSDS  
**So that** rating is not run on corrupt records  

**Acceptance:** `INVALID-CDR` paragraph ends with EXIT or GOBACK; invalid records only in CDRERROR file — `TELCDR01.cbl` lines 162–164  

---

### TEL4-4 Daily CDR pipeline
**As a** batch operator  
**I want** TELDAY01 to load, sort, aggregate, and archive CDRs  
**So that** usage is ready for rating  

**Acceptance:** STEP010–040 RC=0; GDG +1 generation created — `TELDAY01.jcl`  

---

### TEL4-5 Migrate 2-digit year logic
**As a** platform engineer  
**I want** 4-digit year in TELAGG01 and TELJUL01  
**So that** billing periods remain correct after 2070  

**Acceptance:** WS-PERIOD uses CCYY; Julian routines use full year  

---

## Epic: TEL4-RATE — Rating engine

### TEL4-6 Rate subscriber usage per plan
**As a** product owner  
**I want** voice/data/SMS charges computed from PLANFILE  
**So that** bills reflect plan entitlements and overage  

**Acceptance:** BASIC-00 default when plan missing; ENT-UNLT zero overage — `TELRAT01.cbl`  

---

### TEL4-7 Remove ALTER and circular CALL
**As a** developer  
**I want** static control flow for tax/discount chain  
**So that** unit tests and CAST analysis are reliable  

**Acceptance:** No ALTER; no TELDSC01 → TELRAT01 circular CALL  

---

## Epic: TEL4-BILL — Billing & DB2

### TEL4-8 Finalize bill to VSAM and DB2
**As a** finance analyst  
**I want** TELBIL01 to write BILLREC and INSERT TELDB.BILLS  
**So that** reports and online inquiry stay consistent  

**Acceptance:** Bill status OP; totals match rated input — `TELBIL01.cbl`, `BILLREC.cpy`  

---

### TEL4-9 Replace HLASM TELPKDEC
**As a** cloud developer  
**I want** packed-decimal logic in high-level language  
**So that** the billing service does not depend on assembler  

**Acceptance:** TELBIL01 equivalent uses BigDecimal / DECIMAL without dynamic CALL  

---

## Epic: TEL4-PAY — Payments (TELAPP2)

### TEL4-10 Post payment with cross-app updates
**As a** payments clerk  
**I want** TELPAY01 to update subscriber balance and bill status  
**So that** accounts reflect payment  

**Acceptance:** TELSUBFN balance reduced; TELBILLN status PD/PT; TELPAYFN record written  

---

### TEL4-11 Decouple payment from VSAM
**As a** solution architect  
**I want** Payment Service to call Billing APIs instead of TELSUBFN/TELBILLN DDs  
**So that** TELAPP2 can deploy independently  

**Acceptance:** No direct VSAM DD in payment microservice; REST events documented in api_and_integration_docs.md  

---

### TEL4-12 CICS payment dialog
**As a** CSR  
**I want** TINQ → TPAY → TCNF flow with COMMAREA  
**So that** I can take phone payments  

**Acceptance:** 512-byte COMMAREA passes MSISDN, bill, payment method CC/DC/AC — `COMMAREA.cpy`  

---

## Epic: TEL4-OPS — Operations & lab

### TEL4-13 Hercules catalog lab
**As a** demo presenter  
**I want** TK5 LISTCAT jobs via mfherc.sh submit  
**So that** I can show mainframe integration without full compile  

**Acceptance:** TEL4LAB, TEL4V01, TEL4GDG jobs RC=0000 — `mainframe-hercules/projects/level4/jcl/`  

---

### TEL4-14 Retire dead code from build
**As a** CAST administrator  
**I want** TELDEAD1–3 excluded from analysis scope  
**So that** dead-code reports focus on live paths  

**Acceptance:** CAST dead-code report empty for settlement/orphan/premium SMS modules  

---

## Epic: TEL4-MIG — Cloud target

### TEL4-15 Map VSAM to Aurora
**As a** data engineer  
**I want** ER mapping from copybooks and TELDDL01 to relational schema  
**So that** migration scripts can be generated  

**Acceptance:** data_model.md tables align SUBRECRD, BILLREC, DDL  

---

### TEL4-16 Spring Boot service decomposition
**As a** modernization lead  
**I want** target microservices: CDR Ingest, Rating, Billing, Payment  
**So that** AWS/Azure deployment matches README Spring Boot target  

**Acceptance:** Service boundaries respect TELAPP1/TELAPP2 split with API between them  
