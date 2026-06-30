# TK5 vs Leadership Viz — Batch Alignment

The leadership HTML Playbook lists **10 steps**. TK5 runs **16 lab jobs** (`*-LAB.jcl`) so every canonical JES name appears in syslog. Stubs use `IEFBR14` or read-only `IDCAMS` — not real COBOL/DB2/SORT/REXX.

## Full Playbook demo (16 jobs)

```bash
./mainframe-hercules/scripts/test-legacy-level4.sh
./mainframe-hercules/scripts/test-legacy-level4.sh --quick   # 3 jobs only
```

| Order | Playbook | Lab file | JES name |
|-------|----------|----------|----------|
| 0 | Prerequisite | TELENV01.jcl | TELENV01 |
| 1a–1e | Step 1 TELVSM01–05 | TELVSM01-LAB … TELVSM05-LAB | TELVSM01 … TELVSM05 |
| 2 | TELDDL01.sql | TELDDL01-LAB.jcl | TELDDL01 |
| 3 | TELCDR01 | TELCDR01-LAB.jcl | TELCDR01 |
| 4 | TELAGG01 | TELAGG01-LAB.jcl | TELAGG01 |
| 5 | TELRAT01 | TELRAT01-LAB.jcl | TELRAT01 |
| 6 | TELBIL01 | TELBIL01-LAB.jcl | TELBIL01 |
| 7 | TELPAY01 | TELPAY01-LAB.jcl | TELPAY01 |
| 8 | TELSRT01 | TELSRT01-LAB.jcl | TELSRT01 |
| 9 | TELAUTOM.rexx | TELAUTOM-LAB.jcl | TELAUTOM |
| — | GDG archive | TELGDG01-LAB.jcl | TELGDG01 |
| 10 | TELMTH01 | TELMTH01-LAB.jcl | TELMTH01 |

## Real source JCL (tested — does not run on TK5)

Submitting `Level-4/TELCO-MAINFRAME-DEMO-TIER4/` JCL as-is fails: missing LOADLIB, VSAM, DB2, JCL symbols, PROCLIB. See git history / prior test run notes.

## Demo narrative

1. **HTML** — walk Playbook table (10 steps).
2. **Terminal** — `test-legacy-level4.sh` — all names `ENDED` in syslog.
3. **Depth** — open real `.jcl` / `.cbl` + CAST + http://localhost:3000.
