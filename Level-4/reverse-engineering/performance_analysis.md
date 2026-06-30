# Performance Analysis — Telco Tier-4 Billing Demo

**Context:** Batch-heavy telco billing; no production metrics in repo — analysis is **design-level**.

## 1. Processing Pipeline Hot Path

```mermaid
flowchart LR
    A[TELCDR01<br/>O n CDRs] --> B[SORT<br/>O n log n]
    B --> C[TELAGG01<br/>O n]
    C --> D[TELRAT01 chain<br/>O s × plan lookup]
    D --> E[TELBIL01<br/>O s DB2+VSAM]
```

| Stage | Dominant cost | Scaling variable |
|-------|---------------|------------------|
| CDR load | VSAM WRITE per record | Daily CDR volume |
| SORT | DFSORT on KSDS extract | Unrated CDR count |
| Aggregate | Sequential read/write | Sorted CDR count |
| Rating | Plan KSDS READ + CALL chain per subscriber | Subscriber count |
| Billing | DB2 INSERT + VSAM WRITE per bill | Subscribers billed |

## 2. VSAM Access Patterns

| File | Access | Program | Concern |
|------|--------|---------|---------|
| TELCO.CDR.RATED.KSDS | Random WRITE, sequential SORT | TELCDR01 | Key hotspots on SEQ-NUM |
| TELSUBFN | Random READ/UPDATE | TELPAY01, TELBIL01 | Cross-app contention |
| TELBILLN | Random WRITE | TELBIL01 | Index cluster |
| PLANFILE | Random READ | TELRAT01 | Cache-friendly (small master) |
| TELSUBPTH (AIX) | Path READ | TELEXT01 | Alternate index maintenance |

**CI split:** CDR KSDS likely high CI — verify `VSAM/TELVSM01.jcl` for CI size vs LRECL.

## 3. SORT Steps

| Job | Step | Work data | Space |
|-----|------|-----------|-------|
| TELDAY01 | STEP020 | Sort by MSISDN+date+time | `&&CDRSORTED` CYL(50,10) |
| TELDAY01 | STEP040 | Archive to GDG | Full KSDS read |

**INCLUDE COND** on RATED-FLAG='N' reduces sort volume — good filter push-down.

## 4. DB2 Considerations (`TELDDL01.sql`)

| Object | Tuning feature |
|--------|----------------|
| BILLTS | 12 partitions by month — partition pruning possible |
| BILLTS | COMPRESS YES, BP32K |
| SUBSTS | ROW lock, SEGSIZE 32 |
| RATETS | LOCKSIZE TABLE — low churn reference data |
| XBILLS2 | (MSISDN, PERIOD_START DESC) — inquiry pattern |

**Risk:** `TELBIL01` row-at-a-time INSERT — consider batch load for cloud migration.

## 5. Anti-Pattern Performance Impact

| Pattern | Performance effect |
|---------|-------------------|
| Dynamic CALL chain | Call overhead + unpredictable inlining |
| ALTER in TELRAT01 | Branch prediction miss; blocks optimizer |
| Circular CALL | Potential stack overflow under error paths |
| 2-digit dates | Wrong period bucketing → rework batches |
| GDG 5-gen archive | I/O for full KSDS copy daily |

## 6. CICS Online (reference)

| Factor | Notes |
|--------|-------|
| COMMAREA | Fixed 512 bytes — efficient |
| Screens | 4 BMS maps — typical 3270 |
| DB2/VSAM | Not benchmarked; TINQ likely READ-heavy |

## 7. Batch Window Estimate (illustrative)

| Volume | CDRs/day | Est. batch window |
|--------|----------|-------------------|
| Small demo | 10K | Minutes |
| Medium | 1M | 1–2 hours (SORT bound) |
| Large | 50M+ | Requires parallel split / DB2 load utility |

*Assumptions: single LPAR, no parallel job streams documented.*

## 8. Modernization Performance Targets

| Legacy | Cloud target |
|--------|--------------|
| DFSORT | Spark / EMR sort or key-based aggregate |
| VSAM KSDS | DynamoDB / Aurora with GSIs on MSISDN |
| Row INSERT | COPY / bulk loader |
| GDG archive | S3 lifecycle + Glacier |

## 9. Monitoring Gaps

- No SMF/RMF excerpts in repo  
- No SLAs for TELDAY01 completion  
- No instrumentation in COBOL (timing paragraphs)

## 10. Recommendations

1. Profile SORT card — add `EQUALS` keys if duplicate MSISDN+timestamp common.  
2. Batch rating: prefetch plan records for hot PLAN_CODEs.  
3. Replace dynamic CALL with static modules for JVM/Spring equivalent.  
4. Partition billing DB2 aligns with monthly close — retain in Aurora PostgreSQL partitioning.
