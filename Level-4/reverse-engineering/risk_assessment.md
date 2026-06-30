# Risk Assessment — Telco Tier-4 Billing Demo

**Purpose:** Migration and technical-debt heat map for CAST / modernization planning.

## 1. Risk Heat Map

```mermaid
quadrantChart
    title Technical Debt vs Migration Impact
    x-axis Low Migration Impact --> High Migration Impact
    y-axis Low Technical Debt --> High Technical Debt
    quadrant-1 Address First
    quadrant-2 Plan Carefully
    quadrant-3 Monitor
    quadrant-4 Quick Wins
    Cross-app VSAM: [0.85, 0.75]
    CDR fall-through: [0.55, 0.90]
    Dynamic CALL chain: [0.60, 0.70]
    2-digit dates: [0.50, 0.65]
    Dead code TELDEAD: [0.20, 0.40]
    DB2 dual-write: [0.70, 0.55]
    CICS reference only: [0.75, 0.30]
    GDG archive: [0.45, 0.50]
```

## 2. Risk Register

| ID | Risk | Likelihood | Impact | Score | Mitigation |
|----|------|------------|--------|-------|------------|
| R-01 | TELAPP2 cannot migrate independently due to VSAM coupling | High | High | **Critical** | Define Subscriber/Bill APIs; strangler fig |
| R-02 | Invalid CDRs written to production KSDS | Medium | High | **High** | Fix EXIT in TELCDR01; add validation report |
| R-03 | Circular CALL causes runtime failure or audit gap | Medium | Medium | **High** | Refactor to directed acyclic flow |
| R-04 | Y2070 date logic errors in aggregation | Low | High | **Medium** | 4-digit date refactor |
| R-05 | VSAM/DB2 drift (subscriber/bill) | Medium | High | **High** | Reconciliation job; single source of truth |
| R-06 | ALTER statement blocks static analysis / safe refactor | High | Medium | **Medium** | Replace with EVALUATE on PLAN-CODE |
| R-07 | CAST graph noise from dead code | High | Low | **Low** | Exclude TELDEAD* from build |
| R-08 | HLASM TELPKDEC blocks Java-only team | Medium | Medium | **Medium** | Rewrite packed-decimal in Java BigDecimal |
| R-09 | GDG archival complicates cloud object model | Medium | Medium | **Medium** | Map to S3 versioned prefixes |
| R-10 | TK5 lab ≠ production RACF — false security confidence | Medium | Low | **Low** | Document environment gaps |

## 3. Migration Sequencing Risk

```mermaid
flowchart TD
    A[Phase 0: CAST discovery] --> B[Phase 1: Fix data-quality bugs]
    B --> C[Phase 2: Extract TELAPP1 billing service]
    C --> D{API boundary for TELSUBFN/TELBILLN?}
    D -->|Yes| E[Phase 3: Migrate TELAPP2 payments]
    D -->|No| F[Big-bang risk]
    F --> G[High rollback cost]
    E --> H[Phase 4: CICS → web UI]
```

## 4. Business Impact Scenarios

| Scenario | Trigger | Business effect |
|----------|---------|-----------------|
| Under-billing | CDR fall-through + invalid writes | Revenue loss |
| Over-billing | Rating ALTER path untested | Customer disputes ↑ |
| Payment desync | TELPAY01 updates VSAM not DB2 | Collections errors |
| Month-end slip | SORT space underestimate | SLA breach |

## 5. Dependency Risks

| Dependency | Risk |
|------------|------|
| DFSORT | Cloud replacement must match INCLUDE logic |
| DB2 EBCDIC | Charset migration to UTF-8 |
| PLANFILE VSAM | Must sync with RATE_PLANS seed |
| BMS maps | UI rewrite for CSR workflows |

## 6. Testing Gaps

- No automated regression for rating chain  
- No integration test for cross-app payment  
- CICS paths untested on Hercules  

## 7. Residual Risk Acceptance

For **demo/CAST only**, R-01 through R-05 may be accepted. For **production migration**, R-01 and R-02 are blockers.

## 8. Assumptions

- Leadership viz (`TELCO-DEMO-LEADERSHIP-VIZ.html`) reflects stakeholder priority on cross-app coupling — align remediation order.
