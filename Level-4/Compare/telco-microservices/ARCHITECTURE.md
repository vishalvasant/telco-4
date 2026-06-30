# Telco Microservices Architecture

## System Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                    Client Applications / API Gateway             │
└─────────────────────────────────────────────────────────────────┘
                              │
                              │ HTTP/REST
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                       Microservices Layer                        │
├──────────────┬──────────────┬──────────────┬───────────────────┤
│ Subscriber   │  Billing     │  Payment     │  Rate Plan        │
│ Service      │  Service     │  Service     │  Service          │
│              │              │              │                   │
│ Port: 8081   │  Port: 8082  │  Port: 8083  │  Port: 8084       │
│              │              │              │                   │
│ - CRUD       │  - Bill Gen  │  - Payment   │  - Plan Config    │
│ - Activation │  - Rating    │  - Process   │  - Pricing        │
│ - Plans      │  - Tax Calc  │  - Reconcile │  - Active/Inactive│
│              │  - Discount  │              │                   │
└──────────────┴──────────────┴──────────────┴───────────────────┘
                              │
                              │ JDBC
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                      PostgreSQL Database                         │
│                         (telcodb)                                │
├──────────────┬──────────────┬──────────────┬───────────────────┤
│ subscribers  │  bills       │  payments    │  rate_plans       │
└──────────────┴──────────────┴──────────────┴───────────────────┘
```

## Migration Mapping

### From Mainframe to Microservices

```
┌─────────────────────────────────────────────────────────────────┐
│                    MAINFRAME (Before)                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  COBOL Programs                    VSAM/DB2                      │
│  ├── TELCICS1.cbl (CICS)    ───►  SUBRECRD (VSAM KSDS)          │
│  ├── TELBIL01.cbl (Batch)   ───►  BILLREC (VSAM KSDS)           │
│  ├── TELRAT01.cbl (Batch)   ───►  PLANREC (VSAM KSDS)           │
│  ├── TELTAX01.cbl (Batch)         DB2.SUBSCRIBERS               │
│  ├── TELDSC01.cbl (Batch)         DB2.BILLS                     │
│  ├── TELPAY01.cbl (Batch)   ───►  PAYREC (VSAM)                 │
│  └── TELCICS2.cbl (CICS)          DB2.RATE_PLANS                │
│                                                                  │
│  JCL Jobs                                                        │
│  ├── TELDAY01.jcl (Daily billing)                               │
│  ├── TELMTH01.jcl (Monthly aggregation)                         │
│  └── TELPAY01.jcl (Payment processing)                          │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              │ MIGRATION
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                   MICROSERVICES (After)                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Spring Boot Services              PostgreSQL Tables            │
│  ├── subscriber-service      ───►  subscribers                  │
│  │   (TELCICS1 logic)                                           │
│  ├── billing-service         ───►  bills                        │
│  │   (TELBIL01 + TELRAT01                                       │
│  │    + TELTAX01 + TELDSC01)                                    │
│  ├── payment-service         ───►  payments                     │
│  │   (TELPAY01 + TELCICS2)                                      │
│  └── rate-plan-service       ───►  rate_plans                   │
│                                                                  │
│  REST APIs (replace CICS transactions)                          │
│  ├── GET /api/subscribers/{msisdn}                              │
│  ├── POST /api/bills/generate                                   │
│  ├── POST /api/payments/process                                 │
│  └── GET /api/rate-plans/{code}                                 │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## Component Details

### 1. Subscriber Service
**Migrated From:** SUBRECRD.cpy, TELCICS1.cbl

**Responsibilities:**
- Subscriber lifecycle management
- Account creation and updates
- Status transitions (Pending → Active → Suspended → Terminated)
- Usage tracking (voice minutes, data MB, SMS count)

**Key APIs:**
```
GET    /api/subscribers                # List all
GET    /api/subscribers/{msisdn}       # Get by MSISDN
POST   /api/subscribers                # Create
PUT    /api/subscribers/{msisdn}       # Update
POST   /api/subscribers/{msisdn}/activate
POST   /api/subscribers/{msisdn}/suspend
POST   /api/subscribers/{msisdn}/terminate
```

**Database Table:** `subscribers`
- Primary Key: `msisdn` (VARCHAR(15))
- Indexed: `account_num`, `status_code`, `plan_code`
- 25+ columns including usage quotas, billing preferences

---

### 2. Billing Service
**Migrated From:** TELBIL01.cbl, TELRAT01.cbl, TELTAX01.cbl, TELDSC01.cbl

**Responsibilities:**
- Bill generation from CDR data
- **Rating Engine (TELRAT01):** Calculate charges per usage
  - Voice: local, long-distance, international rates
  - Data: included MB + overage charges
  - SMS: included count + overage
- **Tax Calculation (TELTAX01):** Federal (5%) + State (4%) + Local (2%)
- **Discount Calculation (TELDSC01):** Plan-based (5%-20%)
- Bill finalization with 30-day payment terms

**Key Business Logic:**
```java
// Rating (from TELRAT01.cbl)
charges = baseCharge + voiceCharge + dataCharge + smsCharge

// Discount (from TELDSC01.cbl)
discount = charges * plan.discountPct

// Tax (from TELTAX01.cbl)
tax = (charges - discount) * 0.11  // 11% total

// Total (from TELBIL01.cbl)
total = charges - discount + tax
```

**Key APIs:**
```
GET    /api/bills                      # List all bills
GET    /api/bills/{billId}             # Get by ID
GET    /api/bills/subscriber/{msisdn}  # Subscriber's bills
GET    /api/bills/overdue              # Overdue bills
POST   /api/bills/generate             # Generate new bill
```

**Database Table:** `bills`
- Primary Key: `bill_id` (VARCHAR(12))
- Indexed: `msisdn`, `status_code`, `period_start`
- Charge breakdown: base, voice, data, SMS, roaming, tax, discount

---

### 3. Payment Service
**Migrated From:** TELPAY01.cbl, TELDISP01.cbl, TELCICS2.cbl

**Responsibilities:**
- Payment processing (Cash, Check, Credit Card, ACH, Online)
- Payment application to bills
- Partial payment handling
- Payment reversal

**Key APIs:**
```
POST   /api/payments                   # Process payment
GET    /api/payments/{paymentId}       # Get payment
GET    /api/payments/bill/{billId}     # Payments for bill
```

**Database Table:** `payments`
- Primary Key: `payment_id` (BIGSERIAL)
- Indexed: `bill_id`, `msisdn`
- Status: PENDING, SUCCESS, FAILED, REVERSED

---

### 4. Rate Plan Service
**Migrated From:** PLANREC.cpy, DB2 RATE_PLANS table

**Responsibilities:**
- Rate plan configuration
- Pricing rules management
- Plan activation/deactivation
- Included allowances (minutes, MB, SMS)

**Seed Data (from TELDDL01.sql):**
```
BASIC-00  - $9.99/month  - No allowances
SILV-100  - $29.99/month - 100 mins, 1GB, 5% discount
GOLD-200  - $49.99/month - 200 mins, 5GB, 10% discount
PLAT-500  - $89.99/month - 500 mins, 20GB, 15% discount
ENT-UNLT  - $149.99/month - Unlimited, 20% discount
```

**Key APIs:**
```
GET    /api/rate-plans                 # List all plans
GET    /api/rate-plans/{planCode}      # Get plan
POST   /api/rate-plans                 # Create plan
PUT    /api/rate-plans/{planCode}      # Update plan
```

**Database Table:** `rate_plans`
- Primary Key: `plan_code` (VARCHAR(8))
- Rates: voice (local/LD/intl), data overage, SMS
- Allowances: voice minutes, data MB, SMS count

---

## Data Flow Example: Monthly Billing

### Mainframe (Original)
```
1. TELCDR01.cbl  - Read CDRs from VSAM
2. TELAGG01.cbl  - Aggregate by subscriber
3. TELRAT01.cbl  - Apply rate plan pricing
   ├─► TELTAX01.cbl  - Calculate taxes
   └─► TELDSC01.cbl  - Calculate discounts
4. TELBIL01.cbl  - Generate final bill
5. TELEXT01.cbl  - Extract for reporting
6. JCL TELMTH01   - Monthly archive to GDG
```

### Microservices (Modernized)
```
1. CDR Ingestion API (future: Kafka consumer)
2. Billing Service REST call:
   POST /api/bills/generate
   {
     "msisdn": "15551234567",
     "periodStart": "2024-01-01",
     "periodEnd": "2024-01-31",
     "voiceMinutes": 150,
     "dataMB": 3072,
     "smsCount": 250
   }
3. Service internally:
   - Fetch rate plan via Rate Plan Service
   - Calculate charges (voice + data + SMS)
   - Apply discount based on plan
   - Calculate tax (11%)
   - Generate bill ID
   - Save to PostgreSQL
4. Return bill JSON
5. Async: Send bill notification (future)
```

---

## Technology Stack Comparison

| Aspect | Mainframe | Microservices |
|--------|-----------|---------------|
| **Language** | COBOL | Java 17 |
| **Framework** | CICS, JCL | Spring Boot 3.2 |
| **Database** | DB2 + VSAM | PostgreSQL 15 |
| **Data Access** | EXEC SQL | Spring Data JPA |
| **API** | CICS Transactions | REST/JSON |
| **Batch** | JCL Jobs | Spring Batch (future) |
| **Deployment** | z/OS | Docker Containers |
| **Orchestration** | MVS Scheduler | Docker Compose / Kubernetes |
| **Monitoring** | CICS Stats | Spring Actuator + Prometheus |
| **Scaling** | Vertical (LPAR) | Horizontal (Containers) |

---

## Anti-Patterns Eliminated

### 1. ALTER Statement (TELRAT01.cbl)
**Original:**
```cobol
ALTER APPLY-RATE-PARA TO PROCEED TO SPECIAL-RATE-CALC.
```
**Problem:** Dynamic GO TO target invisible to static analysis

**Modernized:**
```java
if (planCode.startsWith("ENT")) {
    applySpecialRateCalc();
} else {
    applyStandardRateCalc();
}
```

### 2. Dynamic CALL (TELBIL01.cbl)
**Original:**
```cobol
MOVE 'TELPKDEC' TO WS-PACK-PGMNAME.
CALL WS-PACK-PGMNAME USING WS-DATA.
```
**Problem:** CAST shows call target as '?'

**Modernized:**
```java
@Autowired
private DecimalService decimalService;

decimalService.unpack(data);
```

### 3. Circular Dependencies
**Original:**
```
TELRAT01 → TELTAX01 → TELDSC01 → (dynamic call) TELRAT01
```
**Problem:** Circular call chain

**Modernized:**
```java
@Service
public class BillingService {
    // All logic in one service, no circular calls
    private BigDecimal calculateTax(...) { ... }
    private BigDecimal calculateDiscount(...) { ... }
    private BigDecimal applyRating(...) { ... }
}
```

### 4. 2-Digit Year (TELAGG01.cbl)
**Original:**
```cobol
05 WS-PERIOD-YY  PIC 99.   *> Y2K risk in 2070+
```

**Modernized:**
```java
private LocalDate periodStart;  // yyyy-MM-dd
private LocalDate periodEnd;
```

---

## Deployment Architecture

### Docker Compose (Local Development)
```
┌──────────────────────────────────────────┐
│         Docker Host (localhost)          │
│                                          │
│  ┌────────────┐  ┌────────────┐         │
│  │ subscriber │  │  billing   │         │
│  │  service   │  │  service   │         │
│  │  :8081     │  │  :8082     │         │
│  └────────────┘  └────────────┘         │
│                                          │
│  ┌────────────┐  ┌────────────┐         │
│  │  payment   │  │ rate-plan  │         │
│  │  service   │  │  service   │         │
│  │  :8083     │  │  :8084     │         │
│  └────────────┘  └────────────┘         │
│                                          │
│  ┌──────────────────────────┐           │
│  │   PostgreSQL :5432       │           │
│  │   Database: telcodb      │           │
│  │   Volume: postgres-data  │           │
│  └──────────────────────────┘           │
│                                          │
│  Network: telco-network (bridge)        │
└──────────────────────────────────────────┘
```

### Kubernetes (Production - Future)
```
┌──────────────────────────────────────────┐
│          Kubernetes Cluster              │
│                                          │
│  ┌────────────────────────────┐         │
│  │   Ingress Controller       │         │
│  │   (API Gateway)            │         │
│  └────────────────────────────┘         │
│            ▼        ▼                    │
│  ┌─────────────┐  ┌─────────────┐       │
│  │ subscriber  │  │  billing    │       │
│  │ deployment  │  │ deployment  │       │
│  │ (replicas:3)│  │ (replicas:5)│       │
│  └─────────────┘  └─────────────┘       │
│                                          │
│  ┌────────────┐  ┌─────────────┐        │
│  │  payment   │  │ rate-plan   │        │
│  │ deployment │  │ deployment  │        │
│  │ (replicas:2)│  │ (replicas:2)│       │
│  └────────────┘  └─────────────┘        │
│                                          │
│  ┌──────────────────────────┐           │
│  │  PostgreSQL StatefulSet  │           │
│  │  PersistentVolume        │           │
│  └──────────────────────────┘           │
│                                          │
│  ┌──────────────────────────┐           │
│  │  ConfigMaps & Secrets    │           │
│  └──────────────────────────┘           │
└──────────────────────────────────────────┘
```

---

## Future Roadmap

1. **API Gateway** - Spring Cloud Gateway for unified entry point
2. **Service Discovery** - Eureka for dynamic service registration
3. **Config Server** - Centralized configuration management
4. **Event-Driven** - Kafka/RabbitMQ for async processing
5. **Batch Jobs** - Spring Batch for monthly billing automation
6. **Authentication** - OAuth2/JWT for API security
7. **Monitoring** - Prometheus + Grafana dashboards
8. **Logging** - ELK stack (Elasticsearch, Logstash, Kibana)
9. **Tracing** - Zipkin/Jaeger for distributed tracing
10. **CI/CD** - Jenkins/GitLab CI for automated deployments
11. **Load Balancing** - Nginx for service load distribution
12. **Caching** - Redis for rate plan and subscriber caching

---

## Lessons Learned

### Benefits of Migration
✅ **Scalability:** Horizontal scaling vs. vertical mainframe scaling
✅ **Maintainability:** Modern IDE support, easier debugging
✅ **Performance:** Optimized for cloud, faster API responses
✅ **Cost:** Reduced mainframe MIPS costs
✅ **Agility:** Faster feature development and deployment
✅ **Skills:** Modern Java developers vs. COBOL specialists

### Challenges
⚠️ **Business Logic Complexity:** COBOL's compute-intensive logic required careful translation
⚠️ **Data Types:** COMP-3 packed decimals → BigDecimal precision handling
⚠️ **Transaction Boundaries:** CICS unit-of-work → Spring @Transactional
⚠️ **Testing:** Needed comprehensive test suite to validate migration
⚠️ **Integration:** Cross-app coupling (TELAPP1 ↔ TELAPP2) required API design

---

## References

- **Original Mainframe Code:** `../TELCO-MAINFRAME-DEMO-TIER4/`
- **CAST Analysis:** `../cast-delivery/cast-results/`
- **DB2 DDL:** `../TELCO-MAINFRAME-DEMO-TIER4/DB2/TELDDL01.sql`
- **COBOL Programs:** `../TELCO-MAINFRAME-DEMO-TIER4/BATCH/`, `../TELCO-MAINFRAME-DEMO-TIER4/ONLINE/`
- **Copybooks:** `../TELCO-MAINFRAME-DEMO-TIER4/COPYBOOKS/`
