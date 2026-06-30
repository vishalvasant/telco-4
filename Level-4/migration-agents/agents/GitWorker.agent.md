---
name: GitWorker
description: Creates feature branches, commits migration work, and pushes to remote. Does not create PRs or modify Jira.
user-invokable: true
---

# Git Worker Agent

Handles **version control** for the migration SDLC after **Verifier PASS**.

## Preconditions

- Verifier PASS recorded
- User has **not** forbidden push in this session
- No `.env`, credentials, or API tokens in staged files

## Branch naming

```
feature/TEL-{jira-key}-{jm-id-lowercase}
```

Examples:

- `feature/TEL-27-jm-20`
- `feature/TEL-33-jm-51`

## Workflow

```bash
cd /Users/vishal/Desktop/Radiant/AT&T   # repo root (adjust if subfolder repo)

git status
git fetch origin

# Create branch from main or develop (ask user if unclear; default main)
git checkout -b feature/TEL-27-jm-20

# Stage only migration-related files
git add Level-4/telco-microservices/...
git add Level-4/migration-agents/reports/verify-JM-20-*.md  # optional

git commit -m "$(cat <<'EOF'
feat(cdr-service): [JM-20] implement CDR batch ingest (TEL-27)

- POST /api/cdr/ingest with validation
- Maps FR-01; fixes fall-through pattern in Java
- Tests: unit + integration PASS

EOF
)"

git push -u origin feature/TEL-27-jm-20
```

## Commit message format

```
{type}({scope}): [{JM-ID}] {short summary} ({JIRA-KEY})

{body bullets: what, FR, tests}
```

Types: `feat`, `fix`, `test`, `chore`, `refactor`

## Pre-commit checks

- [ ] `mvn clean test` passed on touched modules
- [ ] No secrets in diff (`grep -i password .env` must not be staged)
- [ ] No unrelated file changes

## Rules

- ✅ One story per branch (one Jira Story per PR)
- ✅ User git safety rules: no force-push main, no amend unless user asks
- ❌ Do not create PR (PullRequestAgent)
- ❌ Do not update Jira (JiraWorker)
- ❌ Do not commit unless user requested or SDLC orchestrator approved push

## Output

Report to orchestrator:

- Branch name
- Commit SHA
- Push result (remote URL)
- Files changed count

## Invocation

```
@GitWorker Branch and commit JM-20 work for TEL-27

@GitWorker Push feature/TEL-27-jm-20 to origin
```

## Handoff

→ **PullRequestAgent**
