# CAST Anti-Pattern Validation — Tier-4 Telco Billing Demo

**Purpose:** Share how we validated the Anti-Pattern Gallery categories in `TELCO-DEMO-LEADERSHIP-VIZ.html` against real CAST Imaging output — not assumptions.

**CAST delivery used:** `Level-4/cast-delivery/cast-results/TELCO-TIER4/20260616-124415/`  
**Source estate:** `Level-4/TELCO-MAINFRAME-DEMO-TIER4/`

---

## How we validated

For each gallery item we compared **two sources**:

1. **Source code** — confirm the anti-pattern exists in the intended program or JCL.
2. **CAST delivery** — open the matching `resultByFile/*.json` for that artifact and check whether CAST raised a **pattern-specific** quality rule (rule name, rule ID, line bookmarks).

**Evidence locations:**

| What we checked | Where |
|-----------------|--------|
| Per-file violations | `cast-results/.../deep-analysis/deep-analysis/resultByFile/<artifact>.json` |
| Rule catalogue | `.../RuleSummary.json` |
| Source anti-pattern | `TELCO-MAINFRAME-DEMO-TIER4/BATCH/`, `JCL/`, `ONLINE/`, `COPYBOOKS/` |

**Reading the verdict:**

| Verdict | Meaning |
|---------|---------|
| **Partial — confirmed** | CAST flags something related, but not the full business risk or root cause. |
| **Partial — weak** | CAST shows structural hints (file access, empty paragraph, etc.) without naming the pattern. |
| **Human / Miss — confirmed** | No CAST rule in this delivery covers the pattern semantics. |

---

## CAST Partial (6)

CAST surfaces **part** of the problem. A human analyst must confirm impact, scope, and modernization consequence.

---

### 1. Dynamic CALL with Variable Target

**Programs:** `TELBIL01.cbl`, `TELDSC01.cbl`

**What the code does:**  
The called program name is not literal — it is set at runtime (`CALL WS-PACK-PGMNAME` in billing; `STRING` + `CALL WS-PROMO-PGMNAME` in discount). CAST cannot statically know the target is `TELPKDEC` or `TELRAT01`.

**Why CAST is only partial:**  
CAST does not resolve variable CALL targets to a definitive callee in this delivery.

**CAST evidence (run `20260616-124415`):**

| File | What CAST flagged | What CAST did **not** flag |
|------|-------------------|----------------------------|
| `TELBIL01.cbl` | Generic rules only (e.g. uninitialized working storage, multiple OPEN) | No unresolved / dynamic CALL violation on `CALL WS-PACK-PGMNAME` |
| `TELDSC01.cbl` | Rule **8470** — STRING without overflow check (lines building the program name); rule **8146** on a different static CALL (line 56) | No violation on the dynamic `CALL WS-PROMO-PGMNAME` (line 90) |

**Takeaway for team:** CAST may flag **nearby** code-quality issues (STRING, static CALL hygiene) but **cannot prove** which program is invoked — that requires tracing JCL `PARM` and `STRING` logic manually.

---

### 2. Paragraph Fall-Through

**Program:** `TELCDR01.cbl`

**What the code does:**  
The `INVALID-CDR` paragraph has no `EXIT` or `GO TO`. After a validation failure, control can fall through into `WRITE-CDR-RECORD`, so invalid CDRs may be written to the rated output file.

**Why CAST is only partial:**  
CAST detects an **empty / suspicious paragraph**, not the **business defect** (bad data in production).

**CAST evidence:**

| Rule ID | Rule name | Bookmark |
|---------|-----------|----------|
| **5080** | Avoid Procedure Paragraphs that contains no statements | Lines **157–162** (`INVALID-CDR` block) |
| **5144** | Avoid using GOTO statement | 3 occurrences |
| **7274** | Avoid GOTO jumps out of PERFORM range | 6 occurrences |

**Takeaway for team:** CAST gives a **code-structure signal**; confirming that invalid CDRs are actually written requires reading the fall-through path in source.

---

### 3. 2-Digit Year (Y2K Latent)

**Program:** `TELAGG01.cbl`

**What the code does:**  
Billing period uses `WS-PERIOD-YY` (PIC 9(2)) with pivot logic (`IF WS-PERIOD-YY < 70` → 2000s, else 1900s). Dates after **2069** are misclassified.

**Why CAST is only partial (in theory):**  
CAST *can* sometimes flag 2-digit year fields via data-quality rules — but impact and the **2069 cliff** need human interpretation.

**CAST evidence:**

- On `TELAGG01_cbl_51.json`: **no** violation mentioning year, Y2K, century, Julian, or PIC 9(2) date fields.
- Only generic maintainability rules fired (complexity, buffer, EVALUATE, etc.).

**Takeaway for team:** In **this** CAST run, the 2-digit year risk is **documented in source comments** but **not called out by a dedicated CAST rule**. Gallery “partial” reflects CAST *capability in general*; this delivery did not produce a year-specific finding.

---

### 4. Cross-Application VSAM Coupling

**Programs:** `TELPAY01.cbl`, `TELDISP01.cbl` (TELAPP2)

**What the code does:**  
Payment and dispute programs open VSAM files (`TELSUBFN`, `TELBILLN`) owned by TELAPP1 billing. This blocks independent migration of TELAPP2.

**Why CAST is only partial:**  
CAST can parse `SELECT` / DD usage and show **file access** when both applications sit in one CAST project. It does **not** classify this as a **cross-application migration blocker**.

**CAST evidence:**

- `TELPAY01_cbl_39.json` / `TELDISP01_cbl_45.json`: **no** “cross-app”, “VSAM coupling”, or “TELAPP” quality violations.
- CAST repository models file objects (e.g. `TELPAY01.SUBSCRIBER-FILE`, `BILL-FILE`) — structural dependency only.

**Takeaway for team:** CAST may show **who touches which dataset**; labeling it **cross-app coupling** and planning decoupling (API vs. big-bang) is **human/KAG** work.

---

### 5. Dormant Dead Code — 19-Year-Old Flag

**Program:** `TELDEAD1.cbl`

**What the code does:**  
`WS-SETTLEMENT-FLAG` is initialized `'N'` and never set `'Y'`. The `INTER-CARRIER-SETTLEMENT` paragraph is therefore permanently unreachable.

**Why CAST is only partial (in theory):**  
CAST has rule **7290** (“Avoid unreferenced Sections and Paragraphs”) for dead paragraphs — when it applies.

**CAST evidence:**

- `TELDEAD1_cbl_48.json`: **no** rule **7290** and **no** “unreferenced” violation.
- Rule **7290** appears in this delivery **only** on `TELRAT01.cbl` (different paragraphs), not on TELDEAD1.

**Takeaway for team:** Source comments describe settlement as dead code; **this CAST run did not flag TELDEAD1 settlement paragraphs as unreachable**. Business context (“shelved 19 years ago”) is outside CAST.

---

### 6. DB2 + VSAM in Same Batch Execution

**Program:** `TELBIL01.cbl`

**What the code does:**  
Same program uses a DB2 cursor (`EXEC SQL` / `CSR-SUBSCRIBER`) and VSAM I/O (`TELBILLN`) in one execution. There is no two-phase commit — an abend can leave DB2 rolled back while VSAM updates stand.

**Why CAST is only partial:**  
CAST can detect **both** SQL and VSAM access in one program separately. It does **not** reason about **mixed commit boundaries** or operational consistency risk.

**CAST evidence:**

| Rule ID | Rule name | Relevance |
|---------|-----------|-----------|
| **7644** | Avoid executing multiple OPEN statements | VSAM/file OPEN pattern |
| **8472** | Avoid using "ORDER BY" in SELECT Statement | SQL style rule on cursor SQL |
| — | — | **No** mixed DB2/VSAM transactional-risk rule |

**Takeaway for team:** CAST proves **dual persistence** exists; assessing **split-brain on failure** is human analysis.

---

## Human Required (3)

CAST does **not** detect these pattern semantics. Senior mainframe SME + documentation (KAG) is required.

---

### 7. YYDDD Julian Date Semantics

**Program:** `TELJUL01.cbl`

**What the code does:**  
Internal dates use **YYDDD** (2-digit year + day-of-year). Comparisons across century boundaries sort incorrectly (e.g. `990365` vs `000001`). Leap-year and billing-period logic depend on Julian semantics, not just field width.

**Why CAST misses it:**  
No rule in this delivery understands **YYDDD arithmetic** or cross-year comparison behaviour.

**CAST evidence:**

- `TELJUL01_cbl_41.json`: generic COBOL rules only (buffer, REFERENCE, EVALUATE, MOVE truncate, etc.).
- **No** violation naming Julian, YYDDD, or year-semantic risk.

**Takeaway for team:** CAST might flag generic date-field shapes elsewhere; **YYDDD meaning and sort/compare risk** need a human who knows telecom billing calendars.

---

### 8. Doubly-Dead Hardcoded Disable Flag

**Program:** `TELDEAD3.cbl`

**What the code does:**  
`WS-PREMIUM-ENABLED` is hardcoded `'N'`, so `PREMIUM-CONTENT` is dead. That paragraph calls `REVERSE-CHARGE-CALC`, which is **doubly dead** — unreachable through two levels of disabled logic.

**Why CAST misses it:**  
CAST does not perform **nested unreachability** analysis tied to a **hardcoded feature flag** and safe-deletion scope.

**CAST evidence:**

- `TELDEAD3_cbl_46.json`: **no** rule **7290** (unreferenced paragraphs).
- Only generic maintainability violations.

**Takeaway for team:** A human must trace **flag → paragraph → nested CALL** to confirm both levels are safe to remove.

---

### 9. CICS COMMAREA Lifecycle

**Programs:** `TELCICS1.cbl`, `TELCICS2.cbl`, `TELCICS3.cbl` + `COMMAREA.cpy`

**What the code does:**  
A **512-byte** COMMAREA carries screen, subscriber, bill, payment, and audit data across **XCTL** hops (inquiry → payment → confirmation). Which fields are set, validated, or passed through at each hop is a **lifecycle** problem, not just a call graph.

**Why CAST misses it:**  
CAST maps XCTL and CICS statements but does **not** document **field-level COMMAREA contracts** or corruption mid-chain.

**CAST evidence:**

- CICS programs: rules **8162** (CICS return code should be checked), **7548** (incompatible CICS statements), etc.
- `COMMAREA.cpy`: generic MOVE/INITIALIZE rules only.
- **No** COMMAREA lifecycle, 512-byte layout, or hop-by-hop validation rule.

**Takeaway for team:** CAST shows **the chain exists**; modernizing to REST/APIs requires **human CICS SME** to document COMMAREA semantics.

---

## CAST Misses (2)

Complete blind spots in this delivery — logic lives outside CAST’s analysis model.

---

### 10. JCL Symbolic Parameter Override Pattern

**Artifacts:** `JCL/PROCS/TELRATPR.jcl`, `JCL/PROCS/TELBILPR.jcl` (invoked from jobs such as `TELRAT01.jcl`)

**What the code does:**  
PROCs declare symbolic parameters (`INDSN`, `OUTDSN`, `PLANFILE`, `PACKRTN`, etc.). At job execution, overrides such as `PACK_ROUTINE=&PACKRTN` and dataset names are **substituted at runtime**. The real dataset and program targets are not fixed in the static PROC text alone.

**Why CAST misses it:**  
CAST does **not evaluate JCL parametric substitution** or resolve override values from the invocation site.

**CAST evidence:**

| File | Violations in delivery |
|------|------------------------|
| `TELRATPR.jcl` | Only rule **7126** (comment/code line ratio) |
| `TELBILPR.jcl` | Only rule **7126** |
| `TELRAT01.jcl` (caller) | No symbolic-resolution or override analysis |

**Takeaway for team:** To know actual datasets and `PACKRTN` target, read **job EXEC overrides + operations runbook** — or run the JCL. CAST inventory alone is insufficient.

---

### 11. DFSORT Conditional Logic (INCLUDE / SUM / OUTREC)

**Artifact:** `JCL/TELSRT01.jcl` (and similar SORT steps elsewhere in the estate)

**What the code does:**  
DFSORT control cards in `SYSIN` implement **business logic**: filter voice CDRs (`INCLUDE COND`), aggregate duration/charges (`SUM FIELDS`), reshape records (`OUTREC`). This is transformation logic expressed in the sort utility, not COBOL.

**Why CAST misses it:**  
CAST does **not parse DFSORT card semantics** (INCLUDE, SUM, OUTREC, field positions).

**CAST evidence:**

- `TELSRT01_jcl_9.json`: **only** rule **7126** (comment ratio).
- SORT cards are stored as text in CAST repository objects; **no** quality rules reference INCLUDE, SUM, or OUTREC behaviour.

**Takeaway for team:** Replicating rating/aggregation in Java or cloud ETL requires **manual reading of SORT control cards** — CAST will not extract that logic automatically.

---

## Quick reference — gallery vs this CAST run

| # | Gallery category | Pattern | CAST in this run |
|---|------------------|---------|----------------|
| 6 | CAST Partial | Dynamic CALL | Adjacent rules only; target unresolved |
| 7 | CAST Partial | Paragraph fall-through | Rule 5080 on empty `INVALID-CDR`; not business impact |
| 8 | CAST Partial | 2-digit year | No year-specific rule on TELAGG01 |
| 9 | CAST Partial | Cross-app VSAM | File access parsed; no coupling classification |
| 10 | CAST Partial | Dormant dead code (TELDEAD1) | No rule 7290 on TELDEAD1 |
| 11 | CAST Partial | DB2 + VSAM same program | Separate SQL/VSAM rules; no commit-risk rule |
| 12 | Human Required | YYDDD semantics | No Julian/YYDDD rule |
| 13 | Human Required | Doubly-dead flag | No nested dead-code rule |
| 14 | Human Required | COMMAREA lifecycle | Generic CICS rules only |
| 15 | CAST Misses | JCL symbolic overrides | No parametric JCL analysis |
| 16 | CAST Misses | DFSORT INCLUDE/SUM/OUTREC | No SORT semantics analysis |

---

## How to reproduce (team)

```bash
# 1. Open CAST per-file result for an artifact, e.g. TELCDR01
# Path: Level-4/cast-delivery/cast-results/TELCO-TIER4/20260616-124415/
#       deep-analysis/deep-analysis/resultByFile/TELCDR01_cbl_49.json

# 2. Open matching source
# Path: Level-4/TELCO-MAINFRAME-DEMO-TIER4/BATCH/TELCDR01.cbl

# 3. Compare ViolationList[].ViolationName / ViolationId / bookmarks
#    to the anti-pattern described in TELCO-DEMO-LEADERSHIP-VIZ.html (Anti-Pattern Gallery tab)
```

**Leadership viz:** `Level-4/TELCO-DEMO-LEADERSHIP-VIZ.html` → **Anti-Pattern Gallery** tab.

---

*Document version: validated against CAST delivery `20260616-124415`. Re-run validation if a new CAST analysis is imported.*
