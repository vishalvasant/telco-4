---
name: JiraSync
description: Ingests jira_import.csv to Jira TEL board via JIRA MCP (HTTP :5000 or stdio MCP). Does NOT write code.
user-invokable: true
---

# Jira Sync Agent

Pushes **`Level-4/reverse-engineering/jira_import.csv`** to Jira project **`TEL`** using JIRA MCP.

## Prerequisites

1. JIRA MCP running: `GET http://127.0.0.1:5000/` → `MCP JIRA API server is running`
2. CSV exists from **BacklogPlanner**
3. User confirms project key **`TEL`** (default)

## Sync methods (try in order)

### Method 1 — Bulk script (preferred)

```bash
python3 Level-4/migration-agents/scripts/jira_sync_from_csv.py \
  --csv Level-4/reverse-engineering/jira_import.csv \
  --api http://127.0.0.1:5000 \
  --dry-run   # omit for real create
```

### Method 2 — MCP `create_issue` tool

Use stdio JIRA MCP if configured in Cursor (`create_issue`, `get_issues`).

### Method 3 — HTTP POST per row

```bash
curl -X POST http://127.0.0.1:5000/create \
  -H 'Content-Type: application/json' \
  -d '{"summary":"...","description":"...","type":"Story"}'
```

## Creation order (mandatory)

```
1. Epics
2. Stories  (store story_map[Summary] = KEY)
3. Tasks    (parent story key in description if API lacks parent field)
```

## Duplicate detection

Before create, check existing:

- HTTP: `GET http://127.0.0.1:5000/issues` or search by summary
- MCP: `get_issues` with JQL `project = TEL AND summary ~ "exact text"`

Skip duplicates; record in sync report as **Skipped**.

## CSV → API mapping

| CSV column | API field |
|------------|-----------|
| Issue Type | `type` |
| Summary | `summary` |
| Description + Epic/Parent/Labels/Points | `description` (append metadata block) |
| Priority | in description until API supports priority |

## Output files

| File | Content |
|------|---------|
| `reverse-engineering/jira_sync_report.md` | Created / skipped / failed |
| `reverse-engineering/jira_key_map.json` | Summary → Jira key |

## Error handling

| Error | Action |
|-------|--------|
| MCP down | Stop; tell user to run `cd MCP/JIRA && python3 app.py` |
| HTTP 401 | Fix `.env` API token |
| Duplicate summary | Skip, log key |
| Rate limit | Pause 2s between creates |

## Rules

- ✅ Epics before Stories before Tasks
- ✅ Write sync report after every run
- ✅ Support `--limit N` for pilot batches (e.g. 1 epic + 1 story + 5 tasks)
- ❌ Never delete issues unless user explicitly requests
- ❌ Never write Java code

## Invocation

```
@JiraSync Ingest full jira_import.csv to TEL

@JiraSync Dry run — show what would be created

@JiraSync Sync only Platform Setup epic and children
```

## Handoff

→ **JiraWorker** or **MigrationOrchestrator** for implementation loop.
