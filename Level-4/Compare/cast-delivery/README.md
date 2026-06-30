# Level-4 Telco Tier-4 — CAST Imaging

CAST analysis for `TELCO-MAINFRAME-DEMO-TIER4` (63 files: COBOL, JCL, VSAM, DB2, CICS/BMS, REXX, HLASM).

**Replaces CardDemo** on the free CAST Imaging tier (1 application limit).

## Prerequisites

- Docker Desktop 4.37.1+
- CAST Imaging API key (`CAST.txt` at repo root, or `export CAST_IMAGING_API_KEY=...`)
- Tenant: `vishal1077440` (override with `CAST_TENANT`)

## Switch from CardDemo (required on free tier)

1. Open CAST Imaging Cloud for your tenant
2. Delete the **CardDemo** application (see [MIGRATE-FROM-CARDDEMO.md](./MIGRATE-FROM-CARDDEMO.md))
3. Run analysis below — registers **TELCO-TIER4**

## Run analysis (recommended)

```bash
cd Level-4/cast-delivery
./run-docker-analyzer.sh
```

Or from repo root:

```bash
./cast.sh
```

## What CAST analyzes

| Path | Content |
|------|---------|
| `BATCH/` | 15 COBOL batch programs (TELCDR01, TELRAT01, TELBIL01, TELDEAD1-3, …) |
| `ONLINE/` | 4 CICS programs + BMS maps |
| `JCL/` | Daily/monthly jobs, PROCS, cross-app TELPAY01 |
| `VSAM/` | IDCAMS define JCL |
| `DB2/` | DDL + BIND |
| `COPYBOOKS/` | 10 copybooks |
| `REXX/`, `HLASM/`, `PLI/` | Utilities and stubs |

Source root: `../TELCO-MAINFRAME-DEMO-TIER4/`

## Outputs

| Output | Location |
|--------|----------|
| CAST Imaging Cloud graphs | Browser — tenant `vishal1077440`, app **TELCO-TIER4** |
| Local run artifacts | `cast-results/TELCO-TIER4/` |
| Extension cache | `cast-cache/` (reuses CardDemo cache if present) |

## Console upload (alternate)

```bash
./prepare-source-zip.sh
# Upload packages/telco-tier4-cast-source.zip in CAST Console
```

## Docs

- [Docker analyzer](https://doc.castsoftware.com/imagingexpress/how-to/docker-analyzer/)
- [Mainframe Analyzer 2.0](https://doc.castsoftware.com/technologies/mainframe/extensions/com.castsoftware.mainframe/2.0/)
- Level-4 anti-patterns: `../TELCO-MAINFRAME-DEMO-TIER4/README.md`
