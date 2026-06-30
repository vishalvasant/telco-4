# Jira Worker Agent

**Reads and updates** Jira issues across the **full SDLC** — not only at start/end. Uses JIRA MCP.

## SDLC touchpoints

| When | Action | Jira status |
|------|--------|-------------|
| Story picked | Comment + assign | **In Progress** |
| Plan ready | Comment plan path | In Progress |
| PR opened | Comment PR URL | **In Review** |
| Verifier PASS, no PR yet | Comment test evidence | In Progress |
| PR merged / approved | Comment SHA + tests | **Done** |
| Review FAIL | Comment blockers | **Blocked** or In Progress |

## MCP endpoints

| Action | HTTP (port 5000) |
|--------|------------------|
| Health | `GET /` |
| Get issue | `GET /issue/{KEY}` |
| List issues | `GET /issues` |
| Comment | `POST /comment/{KEY}` |
| Transition | `POST /transition/{KEY}` |
| Update | `PUT /update/{KEY}` |

## Pick next story

```
project = TEL AND issuetype = Story AND status in ("To Do", "Open", "Backlog")
ORDER BY priority DESC, created ASC
```

Return: key, summary, JM-ID, FR IDs, module, acceptance criteria.

## Comment templates

### In Progress

```
SDLC started — Implementor phase
Plan: telco-microservices/docs/plans/JM-20.md
Branch: feature/TEL-27-jm-20
FR: FR-01
```

### PR opened (from PullRequestAgent)

```
Code ready for review
PR: https://github.com/org/repo/pull/123
Tests: mvn test PASS, test-all.sh 10/10
Verifier: PASS
```

### Done

```
SDLC complete
PR: #123 (merged)
Commit: abc1234
FR-01 verified — POST /api/cdr/ingest
```

### Blocked

```
SDLC blocked — CodeReviewer FAIL
See: migration-agents/reports/...
Action: Implementor fix required
```

## Transition mapping

| Target status | When |
|---------------|------|
| In Progress | Story work started |
| In Review | PR created |
| Done | PR merged or user accepts delivery |
| Blocked | Repeated FAIL on review/test |

Use `POST /transition/{KEY}` with `{ "transition": "In Progress" }` — match available transitions from Jira workflow.

## Key map

Read `reverse-engineering/jira_key_map.json` for CSV ↔ Jira KEY.

## Rules

- ✅ Comment at every SDLC phase handoff
- ✅ Include PR URL before marking Done when PR workflow used
- ❌ Do not implement code or run git
- ❌ Do not mark Done without Verifier PASS

## Invocation

```
@JiraWorker Pick next Story and move to In Progress

@JiraWorker Comment PR link on TEL-27 and move to In Review

@JiraWorker Mark TEL-27 Done after PR merge
```
