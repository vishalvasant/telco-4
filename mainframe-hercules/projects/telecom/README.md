# Telecom Billing Demo on Hercules MVS TK5

## Start (from AT&T workspace root)

```bash
./mfherc.sh start telecom
./mfherc.sh status
./mfherc.sh term          # TSO: HERC01 / CUL8TR
```

## Source on your Mac (not inside MVS until you upload)

```
TelecomBillingDemo/
├── COBOL-BATCH/    CDRLOD00.cbl, USAGEAGG.cbl, RATEENGN.cbl, ...
├── JCL/            BILLCYCL.JCL, BILLPRC.PROC, DEFVSAM.JCL, ...
├── CICS/           (z/OS CICS only — not on TK5)
├── COPYBOOKS/
└── DB2/            (DB2 for z/OS only)
```

Show paths: `./mfherc.sh sources telecom`

## What runs on TK5 today

| Item | Status |
|------|--------|
| `jcl/TELELAB.jcl` | **Runs** — IDCAMS LISTCAT lab job |
| `JCL/BILLCYCL.JCL` | **Reference** — needs VSAM + PROC setup |
| CICS programs | **No** — need z/OS CICS |
| DB2 SQL | **No** — need DB2 |

## Submit TELELAB on TK5

After `./mfherc.sh start telecom`, JCL is copied to `data/tk5/punchcards/`.

1. Open Hercules console: `./mfherc.sh console`
2. Or: `docker attach mainframe-hercules` (detach Ctrl-P Ctrl-Q)
3. At Hercules `HMC` prompt:
   ```
   devinit 00c TELELAB.jcl
   ```
4. Check job output in TSO or printer files under `data/tk5/printers/`

## Full billing cycle (advanced)

1. Adapt `TelecomBillingDemo/JCL/DEFVSAM.JCL` for TK5 catalog
2. Define VSAM clusters (IDCAMS)
3. Port batch COBOL (remove ALTER, dynamic CALL, DB2)
4. Submit adapted `BILLCYCL.JCL`

See `TelecomBillingDemo/MANIFEST.md` for program dependencies.

## Switch to Payroll or CardDemo

```bash
./mfherc.sh start payroll
./mfherc.sh start carddemo
```

No extra stop needed — start replaces the active project.
