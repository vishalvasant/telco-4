# Telco Billing Microservices

## Overview

This is a **modernized Java microservices architecture** migrated from the mainframe COBOL/CICS/DB2 Telco Billing System. The original system (analyzed using CAST) has been completely rewritten as Spring Boot microservices with PostgreSQL, containerized using Docker.

### Original Mainframe Stack
- **Language:** COBOL (batch & CICS online programs)
- **Database:** DB2 + VSAM files
- **Job Control:** JCL batch jobs
- **Transaction Manager:** CICS
- **Analysis:** CAST Imaging (see `/cast-delivery` folder)

### Modern Stack
- **Language:** Java 17
- **Framework:** Spring Boot 3.2
- **Database:** PostgreSQL 15
- **API:** REST (JSON)
- **Containerization:** Docker & Docker Compose
- **Build Tool:** Maven

---

## Architecture

### Microservices

#### 1. **Subscriber Service** (Port 8081)
- **Migrated From:** SUBRECRD.cpy, TELCICS1.cbl (CICS transaction TINQ)
- **Responsibilities:**
  - Subscriber CRUD operations
  - Account management
  - Plan assignment
  - Status management (Active/Suspended/Terminated)
- **Endpoints:**
  - `GET /api/subscribers` - List all subscribers
  - `GET /api/subscribers/{msisdn}` - Get subscriber by MSISDN
  - `GET /api/subscribers/account/{accountNum}` - Get by account number
  - `POST /api/subscribers` - Create new subscriber
  - `PUT /api/subscribers/{msisdn}` - Update subscriber
  - `POST /api/subscribers/{msisdn}/activate` - Activate subscriber
  - `POST /api/subscribers/{msisdn}/suspend` - Suspend subscriber
  - `POST /api/subscribers/{msisdn}/terminate` - Terminate subscriber

#### 2. **Billing Service** (Port 8082)
- **Migrated From:** TELBIL01.cbl, TELRAT01.cbl, TELTAX01.cbl, TELDSC01.cbl, BILLREC.cpy
- **Responsibilities:**
  - Bill generation
  - CDR (Call Detail Record) processing
  - Rating engine (charge calculation)
  - Tax calculation
  - Discount calculation
- **Business Logic:**
  - **Rating (TELRAT01.cbl):** Calculates voice, data, SMS charges based on rate plans
  - **Tax (TELTAX01.cbl):** Federal (5%) + State (4%) + Local (2%) taxes
  - **Discount (TELDSC01.cbl):** Plan-based discounts (5%-20%)
  - **Bill Generation (TELBIL01.cbl):** Finalizes bills with 30-day payment terms
- **Endpoints:**
  - `GET /api/bills` - List all bills
  - `GET /api/bills/{billId}` - Get bill by ID
  - `GET /api/bills/subscriber/{msisdn}` - Get bills for subscriber
  - `GET /api/bills/overdue` - Get overdue bills

#### 3. **Payment Service** (Port 8083)
- **Migrated From:** TELPAY01.cbl, TELDISP01.cbl, TELCICS2.cbl
- **Responsibilities:**
  - Payment processing
  - Payment method handling (Cash/Check/CC/ACH/Online)
  - Payment reconciliation
- **Endpoints:**
  - `POST /api/payments` - Process payment
  - `GET /api/payments/{paymentId}` - Get payment details
  - `GET /api/payments/bill/{billId}` - Get payments for bill

#### 4. **Rate Plan Service** (Port 8084)
- **Migrated From:** PLANREC.cpy, DB2 RATE_PLANS table
- **Responsibilities:**
  - Rate plan management
  - Pricing configuration
  - Plan activation/deactivation
- **Endpoints:**
  - `GET /api/rate-plans` - List all plans
  - `GET /api/rate-plans/{planCode}` - Get plan by code
  - `POST /api/rate-plans` - Create new plan
  - `PUT /api/rate-plans/{planCode}` - Update plan

---

## Database Schema

### Tables
- **subscribers** - Subscriber master data (from SUBRECRD.cpy)
- **bills** - Bill records (from BILLREC.cpy)
- **payments** - Payment transactions (from TELPAY01.cbl)
- **rate_plans** - Rate plan configuration (from DB2 RATE_PLANS)

All tables use PostgreSQL with proper indexing, foreign keys, and constraints.

---

## Quick Start

### Prerequisites
- Docker & Docker Compose
- Java 17 (if running locally without Docker)
- Maven 3.9+ (if building locally)

### Run with Docker Compose (Recommended)

```bash
# Navigate to the project directory
cd telco-microservices

# Build and start all services
docker-compose up --build

# Or run in detached mode
docker-compose up -d --build

# Check logs
docker-compose logs -f

# Stop all services
docker-compose down

# Stop and remove volumes (clean slate)
docker-compose down -v
```

### Service URLs
- Subscriber Service: http://localhost:8081
- Billing Service: http://localhost:8082
- Payment Service: http://localhost:8083
- Rate Plan Service: http://localhost:8084
- PostgreSQL: localhost:5432 (telcodb/telco/telco123)

### Health Checks
- http://localhost:8081/actuator/health
- http://localhost:8082/actuator/health
- http://localhost:8083/actuator/health
- http://localhost:8084/actuator/health

---

## Testing the Services

### Sample API Calls

#### Get All Subscribers
```bash
curl http://localhost:8081/api/subscribers
```

#### Get Sample Subscriber (MSISDN: 15551234567)
```bash
curl http://localhost:8081/api/subscribers/15551234567
```

#### Create New Subscriber
```bash
curl -X POST http://localhost:8081/api/subscribers \
  -H "Content-Type: application/json" \
  -d '{
    "msisdn": "15559876543",
    "accountNum": "ACC0002",
    "lastName": "Doe",
    "firstName": "Jane",
    "street": "456 Oak Ave",
    "city": "Los Angeles",
    "state": "CA",
    "zip": "90001",
    "planCode": "SILV-100",
    "statusCode": "PE",
    "creditLimit": 500.00,
    "billingDay": 1,
    "taxExemptFlag": "N",
    "roamingEnabled": "Y",
    "dataAllowanceMb": 1024,
    "voiceMinutesAllow": 100,
    "smsAllowance": 200
  }'
```

#### Get All Rate Plans
```bash
curl http://localhost:8084/api/rate-plans
```

#### Get Bills for Subscriber
```bash
curl http://localhost:8082/api/bills/subscriber/15551234567
```

---

## Migration Details

### Mainframe → Java Mapping

| Mainframe Component | Modern Equivalent |
|---------------------|-------------------|
| COBOL Programs | Java Spring Boot Services |
| VSAM KSDS Files | PostgreSQL Tables |
| DB2 Tables | PostgreSQL Tables |
| CICS Transactions | REST API Endpoints |
| JCL Batch Jobs | Scheduled Spring Tasks (future) |
| COPYBOOKS | JPA Entity Classes |
| EXEC SQL | Spring Data JPA |
| LINKAGE SECTION | DTOs / Request Bodies |
| WORKING-STORAGE | Service Layer Variables |
| COMP-3 (Packed Decimal) | BigDecimal |
| PIC X(n) | String |
| PIC 9(n) | Integer/Long |
| Level 88 (Conditions) | Enum / Constants |

### Anti-Patterns Eliminated

The original mainframe code had several anti-patterns flagged by CAST:

1. **ALTER Statement** (TELRAT01.cbl) → Replaced with clean conditional logic
2. **Dynamic CALL with variable** (TELBIL01.cbl) → Replaced with direct service calls
3. **Circular Dependencies** (TELRAT01 ↔ TELDSC01) → Eliminated via proper service layer
4. **2-digit Year Arithmetic** → Replaced with LocalDate (yyyy-MM-dd)
5. **Paragraph Fall-through Bugs** → Eliminated with proper method returns
6. **Dead Code** (TELDEAD1-3.cbl) → Not migrated
7. **Cross-app VSAM Coupling** → Replaced with REST API calls between services

---

## Development

### Build Locally (without Docker)

```bash
# Build all modules
mvn clean install

# Run subscriber service
cd subscriber-service
mvn spring-boot:run

# In separate terminals, run other services
cd billing-service && mvn spring-boot:run
cd payment-service && mvn spring-boot:run
cd rate-plan-service && mvn spring-boot:run
```

**Note:** You'll need PostgreSQL running locally and update `application.yml` files with local connection strings.

### Project Structure
```
telco-microservices/
├── pom.xml                      # Parent POM
├── docker-compose.yml           # Docker orchestration
├── init-db.sql                  # Database seed data
├── subscriber-service/
│   ├── src/main/java/...
│   ├── src/main/resources/application.yml
│   ├── pom.xml
│   └── Dockerfile
├── billing-service/
│   ├── src/main/java/...
│   ├── src/main/resources/application.yml
│   ├── pom.xml
│   └── Dockerfile
├── payment-service/
│   ├── src/main/java/...
│   ├── src/main/resources/application.yml
│   ├── pom.xml
│   └── Dockerfile
└── rate-plan-service/
    ├── src/main/java/...
    ├── src/main/resources/application.yml
    ├── pom.xml
    └── Dockerfile
```

---

## CAST Analysis Reference

The original mainframe code was analyzed using CAST Imaging. Analysis results are in the `/cast-delivery` folder:

- **Application Summary:** `/cast-delivery/cast-results/TELCO-TIER4/*/deep-analysis/deep-analysis/ApplicationSummary.json`
- **Call Graphs:** Shows program dependencies (TELRAT01 → TELTAX01 → TELDSC01)
- **Quality Rules:** Identifies anti-patterns and technical debt
- **Files Summary:** All 63 mainframe files analyzed

Key CAST findings that informed the migration:
- 15 batch COBOL programs → 4 microservices
- 4 CICS programs → REST endpoints
- Cross-application coupling (TELAPP1 ↔ TELAPP2) → API-based integration
- Circular dependencies → Service layer separation

---

## Future Enhancements

1. **Batch Processing:** Migrate JCL jobs (TELDAY01, TELMTH01) to Spring Batch
2. **CDR Ingestion:** Add Kafka/RabbitMQ for real-time CDR processing
3. **API Gateway:** Add Spring Cloud Gateway for unified API access
4. **Service Discovery:** Add Eureka for dynamic service registration
5. **Authentication:** Add OAuth2/JWT for API security
6. **Monitoring:** Add Prometheus + Grafana for metrics
7. **Logging:** Centralized logging with ELK stack
8. **Testing:** Unit tests, integration tests, contract tests

---

## License

Migrated from legacy mainframe system for modernization demonstration.

## Contact

For questions about the migration or CAST analysis, refer to the original mainframe code in `TELCO-MAINFRAME-DEMO-TIER4/` and CAST results in `cast-delivery/`.
