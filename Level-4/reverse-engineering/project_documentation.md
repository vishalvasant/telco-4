# Project Documentation — Telco Tier-4 Billing Demo

**Root:** `Level-4/TELCO-MAINFRAME-DEMO-TIER4/`  
**Generated:** 2026-06-16

## 1. Project Context

| Attribute | Value |
|-----------|-------|
| Domain | Telecom billing & payments |
| Project type | Mainframe batch + CICS reference estate |
| Primary use | CAST Imaging, modernization planning, Hercules lab |
| Stakeholders | Enterprise architect, mainframe SME, cloud migration team |
| Regulatory (inferred) | Telecom billing accuracy, PII (MSISDN, address) — not implemented in code |

**README vs repo:** `README.md` claims 63 files; glob confirms 62 under `TELCO-MAINFRAME-DEMO-TIER4/` plus `TELCO-DEMO-LEADERSHIP-VIZ.html` at `Level-4/` root.

## 2. Directory Sitemap

```
Level-4/
├── TELCO-DEMO-LEADERSHIP-VIZ.html    Leadership / CAST dashboard
├── TELCO-MAINFRAME-DEMO-TIER4/
│   ├── BATCH/          15 COBOL batch programs
│   ├── ONLINE/         4 CICS programs + BMS/
│   ├── COPYBOOKS/      10 shared copybooks
│   ├── JCL/            8 jobs + PROCS/
│   ├── VSAM/           5 IDCAMS define jobs
│   ├── DB2/            DDL + bind JCL
│   ├── REXX/           3 utilities
│   ├── HLASM/          TELPKDEC.asm
│   ├── PLI/            TELPLI01.pli (stub)
│   └── README.md
├── reverse-engineering/   ← this documentation set
└── (Hercules) mainframe-hercules/projects/level4/jcl/  TK5 lab jobs
```

## 3. File Inventory (by folder)

### BATCH/ (15)

| File | PROGRAM-ID | JCL ref | Notes |
|------|------------|---------|-------|
| TELCDR01.cbl | TELCDR01 | TELDAY01 | CDR loader; fall-through bug |
| TELAGG01.cbl | TELAGG01 | TELDAY01 | Aggregator |
| TELRAT01.cbl | TELRAT01 | TELRAT01 | Rating; ALTER anti-pattern |
| TELTAX01.cbl | TELTAX01 | PROC | Tax |
| TELDSC01.cbl | TELDSC01 | PROC | Discount; circular call |
| TELBIL01.cbl | TELBIL01 | TELBIL01 | Bill finalize; DB2+VSAM |
| TELEXT01.cbl | TELEXT01 | TELBIL01 | Extract |
| TELMTH01.cbl | TELMTH01 | TELMTH01 | Month-end |
| TELJUL01.cbl | TELJUL01 | — | Julian date utility |
| TELGDG01.cbl | TELGDG01 | — | GDG management |
| TELPAY01.cbl | TELPAY01 | TELPAY01 | TELAPP2 payments |
| TELDISP01.cbl | TELDISP01 | TELDISP01 | Disputes |
| TELDEAD1.cbl | TELDEAD1 | — | Dead code |
| TELDEAD2.cbl | TELDEAD2 | — | Orphan |
| TELDEAD3.cbl | TELDEAD3 | — | Dead premium SMS |

### ONLINE/ (4 + 4 BMS)

| File | Transaction (inferred) |
|------|------------------------|
| TELCMEN.cbl | TMEN menu |
| TELCICS1.cbl | TINQ inquiry |
| TELCICS2.cbl | TPAY payment |
| TELCICS3.cbl | TCNF confirm |
| BMS/TELBMS01–04.bms | Screen maps |

### COPYBOOKS/ (10)

CDRRECRD, SUBRECRD, BILLREC, PLANREC, COMMAREA, ERRCODES, WRKSTORE, DCLSUBS, DCLBILLS, DCLRATES, DCLPAYS

### JCL/ (8 + 2 PROC)

TELDAY01, TELRAT01, TELBIL01, TELPAY01, TELMTH01, TELGDG01, TELSRT01, TELRST01, TELDISP01, TELCICS, TELRACF, TELHLASM; PROCS: TELBILPR, TELRATPR

## 4. Operational Runbook (z/OS)

1. Run `VSAM/TELVSM01`–`05` (once per environment)
2. `JCL/TELGDG01` — GDG base
3. Daily: `TELDAY01` (CDR → sort → aggregate → archive)
4. `TELRAT01` — rating PROC
5. `TELBIL01` — billing
6. `TELPAY01` — payments (can run parallel to online)
7. Month-end: `TELMTH01`

## 5. Hercules TK5 Lab (partial)

Registry project `level4` in `mainframe-hercules/`. Runnable via:

```bash
./mfherc.sh start level4
./mfherc.sh submit TEL4LAB.jcl
./mfherc.sh submit TEL4V01.jcl
./mfherc.sh submit TEL4GDG.jcl
```

TK5 RACF blocks dataset creation from socket reader — lab JCL uses read-only IDCAMS LISTCAT. Full VSAM/GDG define requires z/OS or TSO.

## 6. Modernization Effort (high level)

| Phase | Effort | Drivers |
|-------|--------|---------|
| Discovery (CAST) | S | Estate sized for tooling demo |
| API extraction (TELAPP1) | L | VSAM + DB2 + CICS |
| Payment decoupling (TELAPP2) | L | Cross-app VSAM |
| Data migration | L | VSAM → Aurora, DB2 DDL exists |
| Batch → cloud | M | JCL orchestration → Step Functions/Spring Batch |

## 7. Prioritization Matrix

| Priority | Item | Rationale |
|----------|------|-----------|
| P0 | Fix TELCDR01 fall-through | Data quality / revenue leakage |
| P0 | Document TELAPP2 VSAM coupling | Blocks independent payment migration |
| P1 | Replace ALTER/dynamic CALL in rating | Testability |
| P1 | Retire TELDEAD* from build | Noise in CAST graphs |
| P2 | 4-digit dates in TELAGG01/TELJUL01 | Y2100 risk |

## 8. Assumptions & Gaps

- CICS program internals not line-traced in this pass (batch focus).
- DB2 DCLGEN copybooks assumed to match `TELDDL01.sql`.
- No live z/OS runtime validation performed.
- REXX/HLASM behavior summarized from README only.
