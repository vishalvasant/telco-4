# Level-4 legacy file lab (demo)

Simulates **VSAM / sequential datasets as `.txt` files** on your Mac while Hercules runs the **JCL job names** on TK5.

| Mainframe concept | Demo file | COBOL program (source) |
|-------------------|-----------|------------------------|
| Subscriber KSDS (`TELSUBFN`) | `input/subscribers.txt` | — |
| CDR input sequential | `input/cdr_input.txt` | `TELCDR01` |
| CDR rated KSDS | `output/cdr_rated.txt` | `TELCDR01` |
| CDR errors | `output/cdr_errors.txt` | `TELCDR01` |
| Usage aggregate | `output/usage_agg.txt` | `TELAGG01` |
| Rated usage | `output/rated_output.txt` | `TELRAT01` |
| Bill master | `output/bills.txt` | `TELBIL01` |
| Payments | `output/payments.txt` | `TELPAY01` |
| Run log | `output/run.log` | JCL syslog equivalent |

Run:

```bash
./mainframe-hercules/scripts/demo-legacy-files.sh
./mainframe-hercules/scripts/demo-legacy-files.sh --with-hercules   # JCL + files
```
