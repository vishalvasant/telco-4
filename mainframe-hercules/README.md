# Mainframe Hercules Emulator

**Separate from migration tooling.** This stack runs a **real mainframe operating system** — **MVS 3.8j (Turnkey TK5)** on **SDL Hercules 390** — in Docker. Use it to run, study, and submit JCL for Payroll, CardDemo, Telecom, and future projects.

| Stack | Path | Technology | Purpose |
|-------|------|------------|---------|
| **Hercules (this)** | `mfherc.sh` | Hercules + MVS TK5 | Real MVS OS, TN3270, JCL, TSO |
| **Migration mock** | `mfemu.sh` | GnuCOBOL + Flask | Fast legacy UI + Java migration demos |

## Quick start

```bash
# From AT&T workspace root
./mfherc.sh list
./mfherc.sh start payroll      # ~2 min first boot (image pull + IPL)
./mfherc.sh term               # TN3270 — login HERC01 / CUL8TR
./mfherc.sh console            # Hercules HTTP status
./mfherc.sh stop

./mfherc.sh start carddemo     # stops payroll, switches project mount
```

## Ports (default)

| Port | Service |
|------|---------|
| **3270** | TN3270 (TSO / MVS terminal) |
| **8038** | Hercules HTTP console |
| **8081** | MVS HTTPd (TK5) |

## One project at a time

Starting a project:
1. Stops GnuCOBOL `mainframe-emulator` (`mfemu`)
2. Stops legacy `payroll-web` / `carddemo-web`
3. Stops previous Hercules container
4. Mounts `projects/<id>/` → `/project` in container
5. Stages `projects/<id>/jcl/*` → `data/tk5/punchcards/`

## Registered projects

| ID | MVS fit | Notes |
|----|---------|-------|
| `payroll` | Partial | Batch COBOL — upload & compile on TK5 |
| `carddemo` | Reference | z/OS CICS app — JCL labs, use mfemu for UI |
| `telecom` | Reference | CAST demo — port batch before run |

## Add a project

1. Create `projects/myapp/` with `README.md` and `jcl/`
2. Add entry to `registry.json`
3. `./mfherc.sh start myapp`

## Data persistence

DASD volumes persist under `data/tk5/dasd/` — MVS catalogs and datasets survive restarts.

## Limitations (honest)

- **Not z/OS** — MVS 3.8j (1970s–80s). CardDemo/Telecom target modern z/OS + CICS + DB2.
- **No license z/OS** — would require IBM licenses and much larger setup.
- **Upload required** — COBOL source is not auto-installed; use TSO/FTP to load from `context` repo paths.
- **CICS** — use KICKS on VM370 container (`mhardingdk/mvs:vm370`) for pseudo-CICS labs, not included in default TK5 start.

## Architecture

```
mfherc.sh start payroll
    → Docker: mhardingdk/mvs:tk5
    → SDL Hercules emulates S/370 hardware
    → MVS 3.8j IPL inside container
    → /project ← projects/payroll (JCL, README)
    → You connect TN3270 :3270
```

## Files

| Path | Role |
|------|------|
| `registry.json` | Project catalog |
| `docker-compose.yml` | TK5 service |
| `scripts/mfherc.sh` | CLI |
| `projects/*/` | Per-project JCL and guides |
| `data/tk5/` | Persistent DASD, logs, punch cards |

See also: `ARCHITECTURE.md`
