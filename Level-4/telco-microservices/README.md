# Telco Tier-4 — Spring Boot Microservices

Modernized replacement for `Level-4/TELCO-MAINFRAME-DEMO-TIER4` and the Hercules `level4` lab project. Implements **TELAPP1** (billing) and **TELAPP2** (payments) as independent Spring Boot services with a professional web UI.

> Knowledge graph / Neo4j is **not** included in this runtime stack — see `../knowledge-graph/`.

## Architecture

```
┌─────────────┐     ┌──────────────┐
│  Web UI     │────▶│ API Gateway  │ :8080
│  :3000      │     └──────┬───────┘
└─────────────┘            │
     ┌─────────────────────┼─────────────────────┐
     ▼         ▼           ▼           ▼         ▼
 subscriber   cdr      rating     billing   payment
   :8081     :8082      :8083      :8084     :8085
     └─────────────────────┴─────────────────────┘
                           │
                      PostgreSQL :5433
```

## Quick start (Docker)

```bash
cd Level-4/telco-microservices

# Stop Hercules / old stack gracefully
chmod +x scripts/*.sh
./scripts/stop-other-containers.sh

# Build and start all services
docker compose up --build -d

# Wait ~2 min for Maven builds + startup, then test
./scripts/test-all.sh
```

Open **http://localhost:3000** for the operations dashboard.

| URL | Purpose |
|-----|---------|
| http://localhost:3000 | Web UI (CSR dashboard) |
| http://localhost:8080/api/health/platform | Platform health (TEL4LAB equivalent) |
| http://localhost:5433 | PostgreSQL (user/pass/db: `telco`) |

## Stop

```bash
docker compose down
# Remove DB volume: docker compose down -v
```

## Manual test commands

```bash
API=http://localhost:8080/api

# Environment check (TEL4LAB)
curl -s $API/health/platform | jq .

# Run full daily pipeline (TELDAY01 → TELRAT01 → TELBIL01)
curl -s -X POST $API/pipeline/daily | jq .

# Subscribers & plans
curl -s $API/subscribers | jq .
curl -s $API/plans | jq .

# CDR ingest
curl -s -X POST $API/cdr/ingest -H 'Content-Type: application/json' -d '{
  "batchId": "MANUAL-001",
  "records": [{
    "seqNum": 8001, "msisdn": "15551234001", "typeCode": "VO",
    "startDate": "2026-06-03", "durationSecs": 900
  }]
}' | jq .

# Rating only
curl -s -X POST $API/rating/run | jq .

# Bills
curl -s $API/billing/bills | jq .

# Payment (TELPAY01 — via REST, not VSAM)
curl -s -X POST $API/payments -H 'Content-Type: application/json' -d '{
  "billId": "<BILL_ID>", "msisdn": "15551234001",
  "amount": 25.00, "method": "CC", "reference": "DEMO-001"
}' | jq .

# Dispute
curl -s -X POST $API/disputes -H 'Content-Type: application/json' -d '{
  "billId": "<BILL_ID>", "msisdn": "15551234001", "reason": "Roaming charge dispute"
}' | jq .

# GDG archive (TEL4GDG equivalent)
curl -s -X POST $API/cdr/archive | jq .

# Month-end
curl -s -X POST $API/billing/month-end | jq .
```

## Local development (without Docker)

Requirements: Java 17, Maven 3.9+, PostgreSQL 16.

```bash
# Start Postgres locally on 5433 with db telco / user telco / pass telco

export DB_HOST=localhost DB_PORT=5433 DB_NAME=telco DB_USER=telco DB_PASSWORD=telco

cd Level-4/telco-microservices
mvn package -DskipTests

java -jar telco-subscriber-service/target/telco-subscriber-service-1.0.0.jar &
java -jar telco-cdr-service/target/telco-cdr-service-1.0.0.jar &
java -jar telco-rating-service/target/telco-rating-service-1.0.0.jar &
java -jar telco-billing-service/target/telco-billing-service-1.0.0.jar &
java -jar telco-payment-service/target/telco-payment-service-1.0.0.jar &

export SUBSCRIBER_SERVICE_URL=http://localhost:8081
export CDR_SERVICE_URL=http://localhost:8082
export RATING_SERVICE_URL=http://localhost:8083
export BILLING_SERVICE_URL=http://localhost:8084
export PAYMENT_SERVICE_URL=http://localhost:8085
java -jar telco-api-gateway/target/telco-api-gateway-1.0.0.jar &

# UI: open telco-web-ui/index.html with gateway at :8080, or use docker only for nginx
```

## Services

| Service | Port | Mainframe programs |
|---------|------|-------------------|
| telco-subscriber-service | 8081 | TELSUBFN, PLANFILE |
| telco-cdr-service | 8082 | TELCDR01 |
| telco-rating-service | 8083 | TELAGG01, TELRAT01, TELTAX01, TELDSC01 |
| telco-billing-service | 8084 | TELBIL01, TELEXT01, TELMTH01 |
| telco-payment-service | 8085 | TELPAY01, TELDISP01 |
| telco-api-gateway | 8080 | JCL orchestration |
| telco-web-ui | 3000 | CICS TMEN/TINQ/TPAY/TCNF |

See [FEATURE_COVERAGE.md](./FEATURE_COVERAGE.md) for requirement traceability.

## Related paths

| Path | Description |
|------|-------------|
| `../TELCO-MAINFRAME-DEMO-TIER4/` | Original COBOL/JCL source |
| `../reverse-engineering/` | Architecture & requirements docs |
| `../knowledge-graph/` | Neo4j semantic graph (telecom DB) |
| `../../mainframe-hercules/projects/level4/` | Hercules TK5 lab JCL |
