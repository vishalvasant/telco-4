# CardDemo on Hercules MVS TK5

## Source location
`aws-mainframe-modernization-carddemo/app/` — COBOL, JCL, CSD, copybooks

## Compatibility
| Component | TK5 | z/OS (as designed) |
|-----------|-----|---------------------|
| CICS online (BMS) | **No** — use KICKS on VM370 or mock UI | CICS TS |
| VSAM | Simulated indexed files in GnuCOBOL path | Native VSAM |
| Batch COBOL (CBCUS01C) | Partial — port required | Enterprise COBOL |
| IMS / DB2 / MQ modules | **No** on TK5 | Optional modules |

**CardDemo is a z/OS + CICS application.** This Hercules slot mounts JCL references and lab notes for batch exploration on TK5. For full online CardDemo use z/OS, AWS M2, or the GnuCOBOL mock (`mfemu.sh start carddemo`).

## TK5 lab ideas
- Study JCL in `app/jcl/` (POSTTRAN, INTCALC, etc.)
- Port simple batch program CBCUS01C to MVS 3.8j COBOL
- Compare copybook layouts under `app/cpy/` with TK5 catalog

## JCL folder
Reference jobs copied from project paths — submit after adapting DSN names to your TK5 catalog.
