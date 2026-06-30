# Migrate CAST from CardDemo → Level-4 Telco

The free CAST Imaging tier allows **one application**. This repo now uses **TELCO-TIER4** instead of CardDemo.

## 1. Delete CardDemo in CAST Imaging Cloud

1. Sign in to [CAST Imaging](https://castimaging.io) (tenant: `vishal1077440`)
2. On the applications landing page, find **CardDemo**
3. Open the action menu (⋮) → **Delete**
4. Confirm deletion (do not keep schemas unless you need them for audit)

There is no scripted delete API on the free tier — use the portal.

## 2. Run Level-4 analysis

```bash
cd "/Users/vishal/Desktop/Radiant/AT&T/Level-4/cast-delivery"
./run-docker-analyzer.sh
```

This registers **TELCO-TIER4** and uploads results to CAST Imaging Cloud.

## 3. What changed locally

| Before (CardDemo) | After (Level-4) |
|-------------------|-----------------|
| `aws-mainframe-modernization-carddemo/cast-delivery/` | `Level-4/cast-delivery/` |
| App name `CardDemo` | App name `TELCO-TIER4` |
| Source `app/` (~240 files) | Source `TELCO-MAINFRAME-DEMO-TIER4/` (63 files) |
| `./cast.sh` → CardDemo | `./cast.sh` → Level-4 |

CardDemo CAST scripts are **deprecated** — kept for reference only.

## 4. Verify in CAST Imaging

After analysis completes, search for:

- **TELDAY01** — daily CDR pipeline JCL
- **TELRAT01** — rating (ALTER anti-pattern)
- **TELBIL01** — billing
- **TELDEAD1** — dead code
- **TELPAY01** — cross-application call to payments
