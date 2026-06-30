# How to Run Mainframe Projects (Hercules Only)

Use **only** `./mfherc.sh` — this is the real mainframe (Hercules + MVS 3.8j).  
Ignore `./mfemu.sh` (old GnuCOBOL web mock) unless you are doing Java migration demos.

---

## Prerequisites

1. **Docker Desktop** installed and running
2. Terminal in workspace root: `AT&T/`
3. First start downloads ~600 MB image and IPLs MVS (~2–3 minutes)

---

## Commands you need

| Command | What it does |
|---------|----------------|
| `./mfherc.sh list` | Show all projects |
| `./mfherc.sh start <project>` | Start MVS with that project (stops any other) |
| `./mfherc.sh status` | URL, ports, active project |
| `./mfherc.sh term` | Open green-screen TN3270 (TSO) |
| `./mfherc.sh console` | Hercules status in browser |
| `./mfherc.sh stop` | Shut down MVS |

**Projects:** `payroll` · `carddemo` · `telecom` · `level4`

---

## Run Level-4 Telco Tier4 demo (recommended for leadership showcase)

```bash
./mfherc.sh viz              # leadership HTML dashboard
./mfherc.sh start level4
./mfherc.sh status
./mfherc.sh demo level4      # full peer script
./mfherc.sh console
```

Submit in browser (in order):

```
devinit 00d pch/TELENV01.jcl eof trunc ascii
devinit 00d pch/TELVSM01-LAB.jcl eof trunc ascii
devinit 00d pch/TELGDG01-LAB.jcl eof trunc ascii
```

Guide: `mainframe-hercules/projects/level4/DEMO.md`

---

## Switch between projects (one at a time)

You do **not** need a separate “switch” command. Just **start the other project**:

```bash
./mfherc.sh start telecom      # running now
# ... work on telecom ...

./mfherc.sh start payroll       # automatically stops telecom, starts payroll
./mfherc.sh start carddemo      # automatically stops payroll, starts carddemo
```

Each start:
- Stops the previous Hercules container
- Mounts that project’s folder under `mainframe-hercules/projects/<id>/`
- Copies JCL to `data/tk5/punchcards/` for submission

---

## Run Telecom Billing Demo

### What “run” means on Hercules

`TelecomBillingDemo` was built for **z/OS + VSAM + DB2 + CICS**. On TK5 (MVS 3.8j) you use it for:

- **JCL study** — billing cycle, PROCs, GDG references  
- **COBOL upload & compile** — after porting syntax to MVS 3.8j  
- **CAST / analysis** — same source files in `TelecomBillingDemo/`

The **full monthly billing job chain will not run unchanged** (no DB2, no pre-defined TELCO VSAM catalogs).

### Step-by-step

**1. Start telecom slot**

```bash
cd "/Users/vishal/Desktop/Radiant/AT&T"
./mfherc.sh start telecom
```

**2. Wait for boot** — until `status` shows RUNNING (~2 min first time)

```bash
./mfherc.sh status
```

**3. Open terminal (TSO)**

```bash
./mfherc.sh term
```

Login: **HERC01** / **CUL8TR**

**4. Source files on your Mac** (not inside MVS yet)

```
TelecomBillingDemo/
├── COBOL-BATCH/     ← CDRLOD00, USAGEAGG, RATEENGN, ...
├── CICS/            ← needs z/OS CICS (not on TK5)
├── JCL/             ← BILLCYCL.JCL, BILLPRC.PROC, ...
├── COPYBOOKS/
└── DB2/             ← needs DB2 (not on TK5)
```

**5. Lab JCL on TK5** — submit the starter job:

From Hercules console (`./mfherc.sh console`) or attach:

```
devinit 00c TELELAB.jcl
```

(`TELELAB.jcl` is staged in `mainframe-hercules/projects/telecom/jcl/`)

**6. Study full billing JCL** (reference)

Open on Mac: `TelecomBillingDemo/JCL/BILLCYCL.JCL`  
Adapt dataset names from `TELCO.*` to your TK5 catalog (e.g. `HERC01.*`) before submit.

**7. Upload COBOL** (when ready to compile)

From TSO: allocate datasets, paste/upload `COBOL-BATCH/CDRLOD00.cbl`, compile with MVS COBOL.  
Start with the **simplest** program; many telecom programs use patterns TK5 does not support (ALTER, dynamic CALL, DB2).

### Telecom project guide

`mainframe-hercules/projects/telecom/README.md`

---

## Run Payroll

**1. Start**

```bash
./mfherc.sh start payroll
```

**2. Terminal**

```bash
./mfherc.sh term
```

Login: **HERC01** / **CUL8TR**

**3. Source on Mac**

```
Payroll-Processing-System/
├── COBOL/PAYROLL.cbl
├── COPY/EMPREC.cpy
└── JCL/*.jcl
```

**4. JCL templates (already adapted for TK5)**

```
mainframe-hercules/projects/payroll/jcl/
├── ALLOC.jcl    ← create datasets
└── RUNPAY.jcl   ← run PAYROLL program (after compile + load)
```

**5. Typical flow on TK5**

1. Submit `ALLOC.jcl` (create `HERC01.SOURCE`, `.LOAD`, `.INPUT`, `.OUTPUT`)
2. Upload `PAYROLL.cbl` + `EMPREC.cpy` via TSO
3. Compile COBOL → load module into `HERC01.LOAD`
4. Load employee file into `HERC01.INPUT`
5. Submit `RUNPAY.jcl`

Details: `mainframe-hercules/projects/payroll/README.md`

---

## Run CardDemo

```bash
./mfherc.sh start carddemo
```

CardDemo needs **z/OS CICS** for online screens. On TK5 use for **batch JCL labs** only.  
For a web UI, that is the old `mfemu` path — you said you only want Hercules.

Guide: `mainframe-hercules/projects/carddemo/README.md`

---

## Ports & URLs

| Port | Use | Required? |
|------|-----|-----------|
| **3270** | TN3270 green screen — `./mfherc.sh term` | **Yes** — TSO, jobs |
| **8038** | Hercules console — `./mfherc.sh console` | **Yes** — submit JCL, monitor IPL |
| **8081** | MVS HTTPd 2.0 (inside MVS) | **No** — often not up on TK5; ignore if blank |

Run `./mfherc.sh status` — it shows **UP / booting / not available** for each port.

---

## Stop everything

```bash
./mfherc.sh stop
```

---

## Add another project later

1. Add folder `mainframe-hercules/projects/myapp/` with `README.md` + `jcl/`
2. Add entry in `mainframe-hercules/registry.json`
3. `./mfherc.sh start myapp`

---

## Quick reference card

```
┌─────────────────────────────────────────────────────────┐
│  HERCULES MAINFRAME (only stack to use)                 │
├─────────────────────────────────────────────────────────┤
│  ./mfherc.sh start telecom   → Telecom billing lab      │
│  ./mfherc.sh start payroll   → Payroll batch lab        │
│  ./mfherc.sh start carddemo  → CardDemo JCL reference   │
│  ./mfherc.sh term            → Green screen TSO         │
│  ./mfherc.sh stop            → Shutdown                 │
│  Switch project = run start on the other project name   │
│  TSO user: HERC01  password: CUL8TR                       │
└─────────────────────────────────────────────────────────┘
```
