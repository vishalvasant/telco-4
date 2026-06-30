# Payroll on Hercules MVS TK5

## Source location
`Payroll-Processing-System/` — COBOL/PAYROLL.cbl, COPY/EMPREC.cpy, JCL/*.jcl

## Compatibility
| Component | TK5 (MVS 3.8j) | z/OS (original target) |
|-----------|----------------|------------------------|
| Batch COBOL | Port and compile on TK5 | Enterprise COBOL |
| JCL | Adapt catalog names | Z79184.* datasets |
| CICS | N/A | N/A |

## Quick steps on TK5

1. Start emulator: `../../mfherc.sh start payroll`
2. Connect TSO: `../../mfherc.sh term` — login **HERC01** / **CUL8TR**
3. Upload sources (from workstation):
   - Use FTP port **8022** (if enabled) or TSO **IND$FILE** / 3270 file transfer
   - Target: `HERC01.PAYROLL.SOURCE(PAYROLL)` etc.
4. Compile COBOL (TSO):
   ```
   IKFCBL00 'HERC01.PAYROLL.SOURCE(PAYROLL)' 'SYSPUNCH' 'SYSPRINT'
   ```
5. Submit JCL from `jcl/` via TSO **SUBMIT** or Hercules console:
   ```
   devinit 00c jcl/RUNPAY.jcl
   ```

## JCL in this folder
Adapted templates — change HLQ from `Z79184` to your TK5 user catalog (e.g. `HERC01`).
