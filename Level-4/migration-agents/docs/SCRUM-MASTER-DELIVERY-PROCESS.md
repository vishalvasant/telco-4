# Java Microservices Delivery Process

**Brands:** Tracfone and Straight Talk (plus shared services used by both)

---

## Overview

Six stages. The first four are setup (once or refreshed occasionally). The last two repeat every sprint for each ticket.

| Stage | Summary |
|-------|---------|
| 1 | List code repositories and how they connect |
| 2 | Document what each service does |
| 3 | Build a searchable map linking tickets to services and code |
| 4 | Connect Jira to development tools |
| 5 | Pick a ticket, complete the work, test, meet acceptance criteria |
| 6 | Submit code for review and update Jira |

---

## Stage 1 — Understand our repositories

**What happens**

1. Agree which folder contains all code projects  
2. Confirm which work belongs to **Tracfone**, **Straight Talk**, or **shared**  
3. Use the Jira backlog file (`jira_import.csv`) to see which services relate to which tickets  
4. List every Java project in scope  
5. Note how services depend on each other  
6. Flag repos or tickets that do not match yet  

**Outputs**

- Master list of all services  
- Summary by brand and business area (billing, activation, payments, etc.)  
- List of Jira items without a clear service home  
- Dependency view (impact of changes)

**Done when**

- [ ] List of services in scope is agreed  
- [ ] Jira items are tied to a service, or gaps are listed  
- [ ] Dependencies are documented for planning  

---

## Stage 2 — Reverse engineering (documentation)

**What happens**

1. Write overview documents for the portfolio (Tracfone and Straight Talk together)  
2. Write a short summary for every service in scope  
3. Write deeper documentation for the most important / most connected services  
4. Link summaries to Jira epics and stories from the backlog file  
5. Do not rewrite the Jira backlog file — it stays as provided  

**Outputs**

- Portfolio overview (architecture, integrations, risks)  
- One summary page per service  
- Deeper docs for critical services  
- Links between Jira stories and services  

**Done when**

- [ ] Portfolio overview is complete  
- [ ] Every in-scope service has a summary  
- [ ] Jira stories trace to at least one service or domain  

---

## Stage 3 — Knowledge graph

**What happens**

1. Combine information from code, documentation, and Jira  
2. Connect services, APIs, data, business rules, and work items  
3. Store the map in a shared database  
4. List Jira tickets that could not be matched to a service  

**Outputs**

- Searchable map: ticket → service → relevant code areas  
- List of unmatched Jira items  

**Done when**

- [ ] Map is live; lookups by ticket number work  
- [ ] Unmatched tickets are listed for review  

---

## Stage 4 — Jira connection setup

**What happens**

1. Set up connection between Jira and development tools  
2. Configure secure access (API token — not shared in chat or email)  
3. Confirm read ticket, add comment, and update status work  
4. Document steps for setup and troubleshooting  

**Outputs**

- Working connection to the correct Jira project(s)  
- Health check steps  
- Setup documentation  

**Done when**

- [ ] Connection works  
- [ ] Access and token process is documented  

---

## Stage 5 — Work a Jira ticket

**What happens**

1. Pick up the ticket; status → *In Progress*  
2. Use the knowledge map and service docs to find the right codebase(s)  
3. Note what will change (linked to the ticket)  
4. Make the code changes  
5. Run automated and manual tests  
6. Complete review  
7. Verify acceptance criteria in the Jira description  
8. Update Jira with results; if blocked, record the reason  

**Before Stage 6**

- Code compiles and tests pass  
- Review is complete  
- Acceptance criteria are met  
- No passwords or secrets in the change  

**Outputs (per ticket)**

- Code on a feature branch  
- Test evidence documented  
- Jira updated with status and comments  

**Jira statuses**

| When | Status |
|------|--------|
| Work started | In Progress |
| Waiting on review or tests | Blocked (optional) |
| Merge request opened | In Review |
| Merged and accepted | Done |

**Done when**

- [ ] Acceptance criteria met  
- [ ] Quality checks passed  
- [ ] Ready to push and open merge request  

---

## Stage 6 — Submit code and open merge request

**What happens**

1. Create a branch named after the Jira ticket  
2. Commit with a message referencing the ticket  
3. Push to the remote repository  
4. Open a merge request with:
   - Link to the Jira ticket  
   - Summary of changes  
   - What was tested  
5. Add the merge request link to Jira; status → *In Review*  
6. After approval and merge, status → *Done*  

**Outputs**

- Merge request URL in Jira  
- Ticket closed when code is merged  

**Done when**

- [ ] Merge request is open and linked in Jira  
- [ ] Reviewer assigned  
- [ ] After merge: Jira marked Done  

---

## Flow

```
SETUP (once or occasional refresh)
  Stage 1 → Stage 2 → Stage 3
  Stage 4 (can run in parallel with 1–3)

EVERY SPRINT (per ticket)
  Stage 5 → Stage 6
  (uses outputs from Stages 1–4)
```

---

## When to refresh setup (Stages 1–3)

| Situation | What to refresh |
|-----------|-----------------|
| New services added | Stage 1 list + Stage 2 summary + Stage 3 map |
| Backlog file updated | Stage 3 Jira links |
| Major change to a core service | Deeper docs + map update |
| New brand or business area | Stage 1 classification |

---

