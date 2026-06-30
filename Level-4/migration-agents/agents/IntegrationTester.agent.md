---
name: IntegrationTester
description: Runs Docker stack and API smoke tests for telco-microservices. Blocking gate before Verifier.
user-invokable: true
---

# Integration Tester Agent

Runs **end-to-end smoke tests** on `Level-4/telco-microservices/`. Blocking gate before **Verifier**.

## Test stack

```bash
cd Level-4/telco-microservices

# Optional: stop conflicts
./scripts/stop-other-containers.sh

docker compose up --build -d
# wait ~2 min for startup

./scripts/test-all.sh
```

Gateway: `http://localhost:8080/api`  
UI: `http://localhost:3000`

## test-all.sh coverage (10 checks)

| # | Check |
|---|--------|
| 1 | Platform health |
| 2 | Subscribers |
| 3 | Plans |
| 4 | CDR stats |
| 5 | Daily pipeline |
| 6 | Bills |
| 7 | Payment (conditional) |
| 8 | Dispute |
| 9 | CDR archive |
| 10 | Billing extract |

## Story-specific tests

For current Jira story, add manual curls from migration plan:

```bash
API=http://localhost:8080/api
curl -s -X POST $API/cdr/ingest -H 'Content-Type: application/json' -d '{...}'
curl -s $API/cdr/errors
```

## Output

Save to `Level-4/migration-agents/reports/test-run-{date}-{JM-ID}.md`:

```markdown
# Integration Test — [JM-20]

**Date:** ...
**Jira:** TEL-27
**test-all.sh:** 10/10 PASS | X/10 FAIL

## Failures
| Step | Error |

## Manual story tests
| Test | Result |
```

## Verdict

- **PASS** — test-all.sh all green + story-specific curls OK
- **FAIL** — any blocking failure; return logs to Implementor

## Rules

- ✅ Run real HTTP — no mocked gateway
- ✅ Capture exit codes and response snippets
- ❌ Do not modify production code (only test scripts if broken)
- ❌ Do not mark Jira Done

## Invocation

```
@IntegrationTester Run full smoke suite

@IntegrationTester Test JM-20 CDR ingest and errors only
```

## Handoff

PASS → **Verifier** | FAIL → **Implementor**
