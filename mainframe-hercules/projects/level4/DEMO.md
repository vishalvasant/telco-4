# Level-4 Telco Tier4 — Peer Demo Script

**Source repo:** `Level-4/TELCO-MAINFRAME-DEMO-TIER4/` (63 files)  
**Leadership viz:** `Level-4/TELCO-DEMO-LEADERSHIP-VIZ.html` (Business Flows — 8 batch functions; full pipeline is the z/OS target)

---

## What you showcase

| Layer | What peers see |
|-------|----------------|
| Leadership HTML | 8 batch business functions + TK5 live vs reference |
| Mac terminal | Full Playbook run — 16 jobs with **canonical JES names** (TELCDR01…TELMTH01) |
| Hercules syslog | Proof jobs ran (`$HASP395` / `IEF404I ENDED`) |
| Source tree | Full `TELDAY01` pipeline — CAST / code walkthrough |
| Microservices | http://localhost:3000 — end-to-end modern path |

---

## Commands (copy/paste)

```bash
cd "/Users/vishal/Desktop/Radiant/AT&T"

# 1) Leadership dashboard (Business Flows tab — then switch to terminal for TK5 labs)
./mfherc.sh viz

# 2) Start Level-4 on Hercules
./mfherc.sh start level4
./mfherc.sh status    # wait for "JES2: ready"

# 3) Full Playbook verification (16 labs — matches leadership viz run order)
./mainframe-hercules/scripts/test-legacy-level4.sh

# Quick check (3 core labs only):
./mainframe-hercules/scripts/test-legacy-level4.sh --quick

# File lab — .txt input/output simulating VSAM (visible before/after data):
./mainframe-hercules/scripts/demo-legacy-files.sh
./mainframe-hercules/scripts/demo-legacy-files.sh --with-hercules   # JCL + files
```

Proof: http://localhost:8038/cgi-bin/tasks/syslog — search `TELVSM01` … `TELMTH01`

> **Lab stubs:** `*-LAB.jcl` files use `IEFBR14` / read-only `IDCAMS` so every Playbook job name completes on TK5. Real COBOL, SORT, DB2, and REXX logic remain in the source tree — walk through those files + CAST + microservices for business depth.

Source walkthrough (no compile):

```bash
./mfherc.sh sources level4
sed -n '1,40p' Level-4/TELCO-MAINFRAME-DEMO-TIER4/BATCH/TELCDR01.cbl
sed -n '1,30p' Level-4/TELCO-MAINFRAME-DEMO-TIER4/JCL/TELDAY01.jcl
```

---

## Talking points — Playbook order (terminal matches viz)

| Playbook step | JES job name | TK5 lab file | Say to peers |
|---------------|--------------|--------------|--------------|
| 0 | TELENV01 | TELENV01.jcl | MVS environment live |
| 1 | TELVSM01–05 | TELVSM0x-LAB.jcl | VSAM define chain — catalog proof on TK5 |
| 2 | TELDDL01 | TELDDL01-LAB.jcl | DB2 schema stub; show `DB2/TELDDL01.sql` for real DDL |
| 3–4 | TELCDR01, TELAGG01 | *-LAB.jcl | Daily pipeline steps — open `TELDAY01.jcl` for real JCL |
| 5–7 | TELRAT01, TELBIL01, TELPAY01 | *-LAB.jcl | Rating / billing / payments — anti-patterns in `.cbl` |
| 8–9 | TELSRT01, TELAUTOM | *-LAB.jcl | SORT + REXX — show control cards / `TELAUTOM.rexx` |
| 10 | TELGDG01, TELMTH01 | TELGDG01-LAB, TELMTH01-LAB | Month-end close — GDG LISTCAT + close stub |

Then pivot to **CAST** graphs and **Spring Boot** at http://localhost:3000 for executable business logic.

---

## Full pipeline run order (reference — z/OS)

Matches Playbook tab in leadership viz:

1. TELVSM01–05 — VSAM definitions  
2. TELDDL01 — DB2 schema (reference on TK5)  
3. TELCDR01 — CDR load  
4. TELAGG01 — usage aggregation  
5. TELRAT01 via TELRATPR — rating  
6. TELBIL01 — bill finalization  
7. TELPAY01 — payments (TELAPP2)  
8. TELSRT01 — DFSORT  
9. TELAUTOM.rexx — SDSF automation  
10. TELMTH01 — month-end close  

Original JCL: `Level-4/TELCO-MAINFRAME-DEMO-TIER4/JCL/` and `VSAM/`.
