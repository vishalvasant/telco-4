# Feature Coverage — Mainframe to Microservices

Maps **Level-4 / `mainframe-hercules/projects/level4`** and **TELCO-MAINFRAME-DEMO-TIER4** features to Spring Boot services.

| FR | Mainframe | Microservice | API / UI | Status |
|----|-----------|--------------|----------|--------|
| FR-01 | TELCDR01 load CDRs | cdr-service | `POST /api/cdr/ingest` | ✅ |
| FR-02 | CDR validation | cdr-service | Rejects invalid MSISDN/type/date | ✅ Fixed fall-through |
| FR-03 | CDR error file | cdr-service | `GET /api/cdr/errors` | ✅ |
| FR-04 | SORT by MSISDN | rating-service | In-memory sort on aggregate | ✅ |
| FR-05 | TELAGG01 aggregate | rating-service | `POST /api/rating/run` | ✅ |
| FR-06 | GDG archive | cdr-service | `POST /api/cdr/archive` | ✅ |
| FR-07 | TELRAT01 plan lookup | rating-service + subscriber-service | `GET /api/plans/{code}` | ✅ |
| FR-08 | Voice/data overage | rating-service | RatingEngine | ✅ |
| FR-09 | TELTAX01 / TELDSC01 | rating-service | Tax + discount in run | ✅ No circular CALL |
| FR-10 | TELBIL01 finalize | billing-service | `POST /api/billing/finalize` | ✅ |
| FR-11 | TELEXT01 extract | billing-service | `GET /api/billing/extract` | ✅ |
| FR-12 | TELPAY01 post payment | payment-service | `POST /api/payments` | ✅ |
| FR-13 | TELPAYFN record | payment-service | Payment entity | ✅ |
| FR-14 | TELDISP01 disputes | payment-service | `POST /api/disputes` | ✅ |
| FR-15 | TELMTH01 month-end | billing-service | `POST /api/billing/month-end` | ✅ |
| FR-16 | CICS TINQ | web-ui | Subscribers + Bills views | ✅ |
| FR-17 | CICS TPAY/TCNF | web-ui | Payment form | ✅ |
| FR-18 | IDCAMS VSAM define | postgres init + JPA | Docker postgres | ✅ Replaced |
| FR-19 | ENT-UNLT zero overage | rating-service | RatingEngine | ✅ |

## Hercules lab jobs (`projects/level4/jcl`)

| Job | Mainframe | Cloud equivalent |
|-----|-----------|------------------|
| TEL4LAB | LISTCAT env check | `GET /api/health/platform` |
| TEL4V01 | Catalog scan HERC01.* | Platform health + subscriber list |
| TEL4GDG | GDG catalog | `POST /api/cdr/archive` |

## Application boundaries (modernized)

| Legacy | Cloud |
|--------|-------|
| **TELAPP1** — billing VSAM | subscriber, cdr, rating, billing services |
| **TELAPP2** — payment cross-VSAM | payment-service via **REST** to billing + subscriber |
| Cross-app VSAM coupling | **Removed** — API boundaries |

## Intentionally out of scope

| Item | Reason |
|------|--------|
| Neo4j knowledge graph | Not part of runtime microservices |
| HLASM TELPKDEC | Replaced with Java BigDecimal |
| CICS BMS 3270 screens | Replaced with web UI |
| RACF / socket JES reader | Not applicable |
| Dead code TELDEAD1–3 | Excluded |

## Known improvements over mainframe

1. **CDR fall-through bug fixed** — invalid CDRs never written to rated store  
2. **No ALTER / circular CALL** — deterministic rating pipeline  
3. **TELAPP2 decoupled** — payments use billing/subscriber APIs only  
