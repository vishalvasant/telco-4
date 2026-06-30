# Level-4 Telco Billing Demo (Tier 4) on Hercules TK5

## Source

```
Level-4/
├── TELCO-MAINFRAME-DEMO-TIER4/   ← 63-file mainframe estate
└── TELCO-DEMO-LEADERSHIP-VIZ.html ← leadership / CAST dashboard
```

## Start

```bash
./mfherc.sh start level4
./mfherc.sh status
./mfherc.sh viz          # open leadership HTML
./mfherc.sh sources level4
```

## Playbook demo (16 TK5 lab jobs)

Matches leadership viz **Hercules run order** — canonical JES names (`TELCDR01`, `TELRAT01`, … `TELMTH01`). Files use `*-LAB.jcl` suffix; stubs use `IEFBR14` / read-only `IDCAMS`.

```bash
./mainframe-hercules/scripts/test-legacy-level4.sh          # full 16 jobs
./mainframe-hercules/scripts/test-legacy-level4.sh --quick  # 3 core labs
```

| Playbook | Lab files | JES names |
|----------|-----------|-----------|
| Prerequisite | TELENV01.jcl | TELENV01 |
| Step 1 VSAM | TELVSM01-LAB … TELVSM05-LAB | TELVSM01–05 |
| Step 2 DB2 | TELDDL01-LAB.jcl | TELDDL01 |
| Steps 3–9 | TELCDR01-LAB … TELAUTOM-LAB | TELCDR01 … TELAUTOM |
| GDG + Step 10 | TELGDG01-LAB, TELMTH01-LAB | TELGDG01, TELMTH01 |

> Stubs prove **JES scheduling** with names from the viz. Real COBOL, SORT, DB2, REXX = source walkthrough + CAST + microservices UI.

See **`TK5-ALIGNMENT.md`** and **`DEMO.md`**.

## CAST loading

See `Level-4/TELCO-MAINFRAME-DEMO-TIER4/README.md` § CAST Loading Instructions.
