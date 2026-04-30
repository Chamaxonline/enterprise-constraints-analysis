# Enterprise Integration Architecture
## DataVault Financial Services — Hybrid Integration Design

**Document Type:** Enterprise Architecture — Integration Architecture
**Author:** Senior Enterprise Architect / Integration Lead
**Prepared For:** DataVault Financial Services — CTO, VP Engineering, CISO, DPO, Platform Leadership
**Date:** 2026-04-30
**Classification:** Confidential — Architecture & Executive Distribution
**Status:** Draft v1.0 — Pending Architecture Review Board Approval
**Related:**
[chamath-viduranga-month2-stakeholder-constraint-matrix.md](docs/chamath-viduranga-month2-stakeholder-constraint-matrix.md) ·
[chamath-viduranga-month2-compliance-requirements.md](docs/chamath-viduranga-month2-compliance-requirements.md) ·
[chamath-viduranga-month2-multi-cloud-architecture.md](docs/chamath-viduranga-month2-multi-cloud-architecture.md) ·
[chamath-viduranga-month2-cloud-migration-roadmap.md](docs/chamath-viduranga-month2-cloud-migration-roadmap.md) ·
[chamath-viduranga-month2-tech-maturity-assessment.md](docs/chamath-viduranga-month2-tech-maturity-assessment.md) ·
[chamath-viduranga-month2-dr-bc-plan.md](docs/chamath-viduranga-month2-dr-bc-plan.md) ·
[chamath-viduranga-month2-ai-poc-plan.md](docs/chamath-viduranga-month2-ai-poc-plan.md)

---

## 1. Executive Summary

DataVault's integration estate is the connective tissue between 20 legacy on-premise systems, an Azure hybrid cloud target architecture, enterprise customers' data feeds, and the new AI-augmented workloads being introduced through the IDP POC. Every integration is simultaneously a feature dependency, a compliance boundary, and an operational risk surface — and historically these three concerns have been managed by different teams using different patterns, leaving DataVault with point-to-point spaghetti, inconsistent error handling, and audit gaps that the Series D scale curve will expose.

This document defines the **target integration architecture**: a four-tier model (Edge → API → Event → Data) governed by a single integration platform team, using standardized patterns that satisfy GDPR, CCPA, SOC 2, and (forthcoming) EU AI Act requirements at the protocol level rather than relying on per-integration policy.

**Headline architectural decisions:**

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Primary integration platform | **Azure API Management (APIM)** + **Azure Service Bus** + **Azure Event Grid** + **Azure Data Factory** | Aligns with the Azure-primary cloud architecture; native compliance enforcement; single billing surface |
| Integration topology | **Hub-and-spoke per compliance boundary** (EU hub, US hub) — no cross-boundary integration plane | Enforces residency at the integration layer, not just the data layer |
| Synchronous integration style | **REST + GraphQL** (external) / **gRPC** (internal high-throughput) over mTLS | REST/GraphQL for breadth; gRPC for performance-sensitive internal paths |
| Asynchronous integration style | **Event-driven** via Service Bus topics + Event Grid for ecosystem fan-out | Decouples producers from consumers; natural audit boundary |
| Hybrid connectivity | **Azure ExpressRoute** (private circuit) + **Azure Arc** (on-prem control plane extension) | Dedicated, auditable; no public internet for regulated traffic |
| Legacy adapter pattern | **Strangler façade** with adapter services per legacy system | Enables incremental modernization without big-bang migration |
| Identity & access | **OAuth 2.0 + OIDC** via Microsoft Entra ID; workload identities for service-to-service | Single identity plane; satisfies SOC 2 CC6 |
| Data movement | **Change Data Capture (CDC)** for replication; **Event Sourcing** for state changes; **batch ETL only where strictly required** | Real-time where the business needs it; batch only as legacy bridge |
| Observability | **OpenTelemetry** end-to-end with Azure Monitor + Application Insights | Distributed tracing across boundaries; vendor-portable |
| Governance | **Architecture Review Board** approval gate for every new integration | No shadow integrations |

**What this architecture explicitly rejects:**
- Direct database-to-database replication across systems (creates tight coupling and audit gaps)
- Public-internet integration paths for regulated data (residency and sniffability risk)
- Per-team API gateways or message brokers (operational fragmentation, audit gaps)
- Synchronous chains longer than 3 hops (cascading failure surface)
- Untyped JSON message contracts (schema drift causes silent corruption)

---

## 2. Integration Architecture Principles

Eight principles govern every integration design decision. Any proposed integration that cannot satisfy all eight is rejected at Architecture Review.

| # | Principle | Architectural Expression |
|---|-----------|--------------------------|
| **IP-1** | **Compliance boundary is enforced at the integration plane** | EU and US integration hubs are isolated; no cross-boundary message routing exists in infrastructure |
| **IP-2** | **No untyped contracts** | Every integration has a versioned schema (OpenAPI, AsyncAPI, Protobuf, Avro) registered in the schema registry before deployment |
| **IP-3** | **Asynchronous-first** | Synchronous integration only when the business workflow requires immediate response; everything else is event-driven |
| **IP-4** | **Idempotency is mandatory** | Every consumer must safely process a message twice; producers tag every message with an idempotency key |
| **IP-5** | **Backward compatibility for two versions** | Schema changes are additive for two release cycles; consumers migrate before producers deprecate |
| **IP-6** | **Observability is built-in, not bolted on** | Every integration emits trace, metric, and log telemetry to a unified pipeline; no integration ships without an SLO and a dashboard |
| **IP-7** | **Failure has a defined home** | Every integration has a documented retry policy, dead-letter queue, and escalation path |
| **IP-8** | **Identity is workload-scoped, not network-scoped** | mTLS + workload identity (managed identities) authenticate every call; network-only trust is rejected |

---

## 3. Four-Tier Integration Model

DataVault integrations are categorized into one of four tiers. Each tier has a designated platform component, governance owner, and SLO bracket.

```
┌───────────────────────────────────────────────────────────────────┐
│                      EDGE TIER (north-south)                       │
│   Customer-facing APIs, partner integrations, public web/mobile    │
│   Platform: Azure API Management (External Gateway)                │
│   SLO: 99.9% / p95 < 300ms                                         │
└────────────────────────────┬──────────────────────────────────────┘
                             │
┌────────────────────────────▼──────────────────────────────────────┐
│                    API TIER (east-west, sync)                      │
│   Internal microservice REST/gRPC; service-to-service mTLS         │
│   Platform: Azure API Management (Internal) + Service Mesh (Linkerd)│
│   SLO: 99.95% / p95 < 100ms                                        │
└────────────────────────────┬──────────────────────────────────────┘
                             │
┌────────────────────────────▼──────────────────────────────────────┐
│                  EVENT TIER (east-west, async)                     │
│   Domain events, integration events, command bus                   │
│   Platform: Azure Service Bus (commands) + Event Grid (fan-out)    │
│   SLO: 99.95% delivery / p95 end-to-end < 2s                       │
└────────────────────────────┬──────────────────────────────────────┘
                             │
┌────────────────────────────▼──────────────────────────────────────┐
│                   DATA TIER (state replication)                    │
│   CDC streams, batch ETL, data lake feeds                          │
│   Platform: Azure Data Factory + Debezium CDC + ADLS Gen2          │
│   SLO: 99.5% completion / freshness < 15 min for CDC, < 4h batch   │
└───────────────────────────────────────────────────────────────────┘
```

### 3.1 Edge Tier — Customer & Partner Integrations

**Purpose:** Every interface DataVault exposes outside its own trust boundary — customer APIs, partner data feeds, ecosystem webhooks, public-facing developer portals.

**Platform components:**

| Component | Function |
|-----------|----------|
| Azure API Management (Premium tier, multi-region) | TLS termination, rate limiting, OAuth introspection, response caching, schema validation, usage metering |
| Azure Front Door | Global routing, WAF, DDoS Protection, regional failover for the API plane |
| Developer Portal (APIM-bundled) | Self-service customer/partner onboarding, API documentation, key issuance |
| Azure Active Directory B2B | Customer identity federation (where customer uses their own IdP) |

**Patterns:**
- **OAuth 2.0 client-credentials** for partner-to-platform machine integrations
- **OAuth 2.0 authorization code + PKCE** for end-user application integrations
- **API key + IP allowlist** as a bottom-tier fallback for customers without OAuth capability (deprecated by 2027)
- **Webhooks (signed)** for outbound notifications to customers; HMAC-SHA-256 signature with rotating secret; every webhook delivery includes idempotency key
- **GraphQL gateway** (Azure APIM-fronted) for the unified customer-facing data API; resolves to internal REST/gRPC services

**SLO bracket:**
- Availability: 99.9% (8.7 hours downtime/year)
- p95 latency: 300ms for read; 800ms for write
- p99 latency: 800ms read; 2s write
- Error budget: enforced via release gates (no deploys when budget < 25% remaining)

**Compliance controls:**
- All Edge Tier traffic is logged with immutable audit trail (per SOC 2 CC7)
- PII fields are tokenized at the gateway for non-essential downstream paths (per GDPR Art. 32 data minimization)
- Customer namespace is enforced in the gateway, not the application — every request token carries a tenant claim that is filter-injected into downstream calls
- Region routing: customer's tenancy region is determined at authentication; subsequent calls cannot cross compliance boundary even if the customer attempts to override

### 3.2 API Tier — Internal Synchronous

**Purpose:** Internal east-west service-to-service calls where the business workflow requires a synchronous response.

**Platform components:**

| Component | Function |
|-----------|----------|
| Azure API Management (Internal mode) | Internal API catalog, schema validation, version routing |
| Linkerd Service Mesh | mTLS, retry, timeout, circuit-breaker policies |
| Schema Registry (Azure APIM-integrated) | OpenAPI specs versioned per service |
| Azure Front Door (Premium) | Internal-load-balancing for cross-AZ |

**Patterns:**
- **REST + JSON** for human-readable, breadth-friendly APIs
- **gRPC + Protobuf** for performance-sensitive internal paths (target latency < 50ms p99)
- **Synchronous depth limit:** maximum 3 service hops in a single user-facing request chain. Deeper chains must be redesigned around events.
- **Bulkhead pattern:** every downstream dependency has its own connection pool and timeout; one slow dependency cannot starve others
- **Circuit breaker:** open after 50% error rate over 30 seconds; half-open probe every 30 seconds
- **Retry with exponential backoff + jitter:** retry only idempotent operations; non-idempotent ops require explicit retry contract

**SLO bracket:**
- Availability: 99.95% (4.4 hours downtime/year)
- p95 latency: 100ms; p99: 250ms
- Error budget enforced per service

**Compliance controls:**
- All inter-service calls authenticated with workload identity (mTLS + JWT from Entra ID)
- Distributed tracing carries a propagation context that includes tenant ID, region, audit correlation ID
- Response payloads PII-tagged in schema; downstream consumers receive only fields they are authorized for (field-level redaction at the gateway)

### 3.3 Event Tier — Internal Asynchronous

**Purpose:** Decoupled, eventually-consistent integration where the producer should not wait for the consumer.

**Platform components:**

| Component | Function |
|-----------|----------|
| Azure Service Bus (Premium) | Command bus, work queues, transactional outbox patterns; FIFO and competing-consumer support |
| Azure Event Grid | High-fanout domain event distribution; system-event integration |
| Azure Event Hubs | High-throughput streaming (ingestion, telemetry); Kafka-compatible endpoint |
| Schema Registry (Azure Schema Registry) | AsyncAPI / Avro / Protobuf schemas for all events |
| Dead-letter Queue infrastructure | Per-topic DLQ + reaper service + DLQ inspection tooling |

**Pattern decision matrix:**

| Pattern | When to use | Platform | Example |
|---------|-------------|----------|---------|
| **Command** | Producer asks a specific consumer to do work | Service Bus queue | "Run extraction on document X" |
| **Domain Event** | Producer announces something happened; multiple consumers may care | Event Grid | "Customer onboarded" → notifies CRM, Billing, Analytics, AI POC |
| **Integration Event** | Cross-boundary system notification | Event Grid → APIM webhook | "New regulatory requirement published" |
| **Stream** | High-volume, ordered, replay-able | Event Hubs | API access logs, audit trail, telemetry |
| **Outbox** | Atomic state change + event publication | DB transaction + outbox poller → Service Bus | Always — no event without state, no state without event |
| **Saga / Choreography** | Long-running multi-service workflows | Domain events + state-tracking service | Customer onboarding (10+ steps across 6 services) |

**Mandatory event metadata (every event):**

```json
{
  "id": "uuid-v4",                           // idempotency key
  "type": "datavault.customer.onboarded.v2", // namespaced + versioned
  "source": "service-name",                  // producer
  "time": "2026-04-30T14:22:09.013Z",        // ISO-8601 UTC
  "tenantId": "...",                         // routing + isolation
  "region": "eu-west" | "us-east",           // compliance boundary
  "traceparent": "...",                      // W3C trace context
  "schemaVersion": "2.1.0",
  "data": { /* payload */ },
  "piiClassification": "none|tier3|tier2|tier1"
}
```

**SLO bracket:**
- Delivery success rate: 99.95%
- End-to-end p95 latency (publish → first consumer): 2 seconds
- DLQ message rate: < 0.1% of total volume

**Compliance controls:**
- Every event carries `tenantId` and `region`; brokers reject any event with a mismatched destination
- PII classification metadata drives auto-redaction in downstream consumers and audit logs
- Retention policy: command messages 14 days, domain events 30 days, audit stream 7 years (in Azure Storage WORM tier)

### 3.4 Data Tier — State Replication

**Purpose:** Move data between systems for analytical, regulatory, or cross-system-of-record use, where event-level integration would be prohibitively chatty.

**Platform components:**

| Component | Function |
|-----------|----------|
| Azure Data Factory | Orchestration, scheduled pipelines, hybrid connectivity via Self-Hosted Integration Runtime (SHIR) |
| Debezium (on AKS) | Database CDC for legacy systems |
| Azure Data Lake Storage Gen2 | Bronze / Silver / Gold zones |
| Azure Synapse | Analytical queries; data warehousing |
| Azure Purview | Data lineage, classification, governance |

**Patterns:**

| Pattern | When | Notes |
|---------|------|-------|
| **CDC streaming** (Debezium → Event Hubs → ADLS) | Real-time replication of legacy SQL Server / Oracle to lake | Default for legacy modernization |
| **Batch ETL (ADF)** | Scheduled aggregations, reporting feeds | Used only where freshness > 15 min is acceptable |
| **ELT (load-then-transform in Synapse)** | Analytical workloads | Preferred over ETL for new analytical pipelines |
| **Streaming ETL (Event Hubs + Stream Analytics)** | Real-time aggregation | Reserved for true streaming use cases |

**SLO bracket:**
- CDC freshness: p95 < 15 minutes from source commit
- Batch pipeline completion: 99.5% on-time per defined SLA window
- Lineage coverage: 100% of pipelines registered in Purview

**Compliance controls:**
- All Data Tier pipelines registered in Purview with PII classification
- Cross-region data movement is **structurally impossible** — pipelines are scoped to a compliance boundary; cross-boundary movement requires manual export, DPO sign-off, and external audit
- Data masking policies applied at the lake silver/gold zones; raw bronze zone access is restricted to ingestion service identity only

---

## 4. Hybrid Integration Architecture

DataVault's integration estate spans cloud (Azure target) and on-premise (legacy systems being progressively retired per the migration roadmap). Integration architecture must operate cleanly across this boundary throughout the multi-year transition.

### 4.1 Hybrid Connectivity Topology

```
╔══════════════════════════════════════════════════════════════════╗
║                       HYBRID CONNECTIVITY                         ║
╠══════════════════════════════════════════════════════════════════╣
║                                                                    ║
║   ┌─────────────────────┐         ┌─────────────────────┐         ║
║   │   ON-PREMISE DC     │         │     AZURE EU HUB    │         ║
║   │  (EU + US legacy)   │  ◄────► │  (West Europe +     │         ║
║   │                     │  ER     │   North Europe DR)  │         ║
║   │  20 legacy systems  │         │                     │         ║
║   │  + SHIR runtime     │         │  + APIM EU instance │         ║
║   │  + Azure Arc agent  │         │  + Service Bus EU   │         ║
║   └─────────────────────┘         └─────────────────────┘         ║
║                                                                    ║
║   ER = ExpressRoute (dedicated circuit, 10 Gbps,                  ║
║         BGP-filtered, no public internet)                         ║
║                                                                    ║
║   Azure Arc extends control plane: legacy on-prem hosts            ║
║   appear in Azure Resource Manager for unified policy,             ║
║   identity, monitoring, and compliance scanning.                   ║
║                                                                    ║
║   Azure Arc-enabled SQL Server: legacy DBs are CDC-streamed       ║
║   into Azure Event Hubs via Debezium without exposing the          ║
║   DB to public network.                                            ║
║                                                                    ║
║   No US-region traffic ever transits the EU ExpressRoute.          ║
║   US legacy → US Azure ER. EU legacy → EU Azure ER. Hard.          ║
║                                                                    ║
╚══════════════════════════════════════════════════════════════════╝
```

### 4.2 Self-Hosted Integration Runtime (SHIR) Deployment

For legacy systems that cannot be reached via Azure Arc (mainframe, AS/400, proprietary file shares):

- SHIR runs on-premise in a hardened VM cluster (active-passive HA)
- SHIR authenticates outbound to Azure Data Factory via managed identity (no inbound from cloud to on-prem)
- All data movement initiated by SHIR is logged, routable to a single audit pipeline
- SHIR clusters are deployed per compliance boundary — separate EU SHIR and US SHIR; never shared

### 4.3 Strangler Façade Pattern

For each legacy system in scope of modernization, an **adapter service** sits between modern callers and the legacy:

```
[Modern Service]  ─┬─►  [Legacy Adapter API]  ─►  [Legacy System]
                   │            │
                   │            ▼
                   │    [Domain Events]  ─►  [Cloud-native consumers]
                   │
                   └─►  [New Cloud Service]   (gradually replaces)
```

The adapter:
1. Exposes a modern REST/gRPC API to upstream callers
2. Translates to the legacy protocol (proprietary RPC, SOAP, file drop, etc.)
3. Emits domain events for every state change observed in the legacy
4. Provides a feature flag to redirect calls to the cloud-native replacement when ready

**This pattern is the contractual interface for legacy migration.** Engineering leadership has authority to declare a legacy system "wrapped" only when its adapter is in production with full traffic shadowing.

---

## 5. API Gateway Architecture

### 5.1 Why a Single Logical API Gateway

DataVault has historically had three different gateway implementations (NGINX-based, Kong, an internally-built one). This architecture consolidates on **Azure API Management** as the single logical gateway, with two physical instances per region (Edge Tier + Internal Tier).

**Rationale:**
- Single audit surface for all API traffic
- Single billing surface for cost attribution
- Native Azure integration (Entra ID, Key Vault, Monitor, Defender)
- Schema validation, rate limiting, transformation, and OAuth introspection in one product
- Multi-region support natively; no custom replication infrastructure

### 5.2 Gateway Capabilities Matrix

| Capability | Edge Tier (External) | API Tier (Internal) |
|------------|:--:|:--:|
| TLS termination + mTLS | ✓ | ✓ |
| OAuth 2.0 / OIDC introspection | ✓ | ✓ |
| Rate limiting (per-tenant + global) | ✓ | ✓ |
| Schema validation (request + response) | ✓ | ✓ |
| Response caching | ✓ | Limited |
| Transformation (XML ↔ JSON, field redaction) | ✓ | ✓ |
| WAF integration (Front Door + Defender for APIs) | ✓ | – |
| Quota management + monetization metering | ✓ | – |
| Developer Portal | ✓ | Internal only |
| API versioning routing (path / header / query) | ✓ | ✓ |
| Circuit breaker policies | ✓ | ✓ |
| Distributed tracing injection | ✓ | ✓ |

### 5.3 API Versioning Strategy

- **URL-path versioning** for major versions (`/v1/`, `/v2/`) — externally visible, breaking-change boundary
- **Header-based versioning** for minor variations (`Accept: application/vnd.datavault.customer.v2+json`)
- **Two-version support window:** previous major version supported for 18 months after new major release
- **Deprecation policy:** deprecation header (`Sunset:`, `Deprecation:`) emitted for 6 months before retirement
- **Customer notification:** every customer using a deprecated version receives quarterly notification + migration support

### 5.4 Anti-Corruption Layer

The Edge Tier gateway acts as the anti-corruption layer between external callers and internal domain models:

- External API contracts are **stable**; internal domain models evolve freely
- Schema transformations live in the gateway, not in services
- This isolates internal refactoring from customer-visible breaking changes

---

## 6. Event Bus Architecture

### 6.1 Service Bus vs Event Grid vs Event Hubs — Decision Tree

```
Need: deliver a message to a specific consumer ───► Azure Service Bus (queue)
                                                        │
Need: notify many consumers of an event ───────────────► Azure Event Grid
                                                        │
Need: high-throughput streaming (>1000/sec/partition) ─► Azure Event Hubs
                                                        │
Need: replayable log for >7 days ──────────────────────► Azure Event Hubs (capture)
                                                        │
Need: ordered processing per partition ────────────────► Service Bus FIFO or
                                                        Event Hubs (per partition)
```

### 6.2 Topic Naming Convention

```
{compliance-boundary}.{domain}.{aggregate}.{event-name}.{version}

Examples:
  eu.customer.onboarding.completed.v2
  us.document.extraction.requested.v1
  eu.compliance.regulation.updated.v1
```

This convention:
- Encodes compliance boundary in the topic itself (no cross-boundary subscription possible)
- Enables wildcard subscriptions per domain (`eu.customer.>`)
- Versions explicitly to allow parallel consumers during migration

### 6.3 Schema Evolution

**Rules:**
1. New fields are always optional (additive)
2. Fields are never removed in a minor version
3. Field types are never changed; rename + deprecate instead
4. Every event has a `schemaVersion` field
5. Producers may emit multiple versions in parallel during migration windows
6. Schema registry rejects incompatible schema submissions at registration time

### 6.4 Outbox Pattern (Mandatory)

Every state-changing service operation that publishes an event must use the **transactional outbox** pattern:

```
1. Begin DB transaction
2. Insert state change row
3. Insert outbox row (event payload + metadata)
4. Commit DB transaction
5. (Async) Outbox poller publishes the event to Service Bus / Event Grid
6. Outbox poller marks the row as published on broker ack
```

This guarantees: state and event are atomic. No event without state. No state without event.

---

## 7. Data Integration Patterns

### 7.1 Pattern Selection

| Source | Target | Volume | Freshness need | Pattern |
|--------|--------|:--:|:--:|---------|
| Legacy SQL DB | Cloud data lake | High | < 15 min | **CDC** (Debezium → Event Hubs → ADLS) |
| Cloud microservice | Cloud data lake | Medium | Real-time | **Event-sourced** (domain events → Event Hubs Capture) |
| Customer SFTP feed | Cloud data lake | Low (daily) | 4 hours | **ADF batch pipeline** |
| Cloud microservice | Cloud microservice | Low (transactional) | Immediate | **Direct API call (Edge/API Tier)** |
| Cloud microservice | Cloud microservice | Medium-high (work) | Async | **Service Bus queue** |
| Cloud microservice | Multiple cloud consumers | Any | Async | **Event Grid** |
| Cloud microservice | Customer (outbound) | Any | Real-time | **Webhook (signed)** |
| Customer (inbound) | Cloud microservice | High | Real-time | **Edge API + Event Grid (downstream fan-out)** |

### 7.2 Ingestion Zones (Lake)

```
[Source]  ─►  Bronze (raw, encrypted, immutable, lineage-tagged)
              │
              ▼
         Silver (cleansed, de-duplicated, conformed schema)
              │
              ▼
         Gold (aggregated, business-ready, masked per role)
```

- Bronze: write-once, machine identity only, 10-year retention (audit basis)
- Silver: cleansed, joined, schema-conformed; access via Purview-governed roles
- Gold: per-domain marts; PII masking enforced at the row/column level

### 7.3 Master Data Management

DataVault's MDM strategy is intentionally minimal:
- **Customer ID** is sourced from Salesforce (system of record); all other systems consume via event
- **Document ID** is sourced from the new cloud-native DMS; legacy DMS IDs are mapped via adapter
- **Employee ID** is sourced from Workday → Entra ID
- No standalone MDM platform is justified at current scale; MDM is a *capability* of the existing systems of record

---

## 8. Security Architecture for Integrations

### 8.1 Identity & Access Boundaries

| Caller Type | Identity | Authorization |
|-------------|----------|----------------|
| Customer application (machine) | OAuth 2.0 client credentials → Entra ID B2B | Tenant-scoped scopes; per-API permissions |
| Customer end user | OAuth 2.0 auth code + PKCE → Entra ID B2C | User claims + tenant claims |
| Internal service (workload) | Managed identity → Entra ID | RBAC on resource + per-API scopes |
| Internal user (admin) | Entra ID + PIM JIT | Just-in-time elevated access |
| Partner | OAuth 2.0 client credentials with mTLS | Partner-specific scopes; signed webhooks for callback |

### 8.2 Encryption

- **TLS 1.3** mandatory on all integration paths (no TLS 1.2 fallback for new integrations)
- **mTLS** mandatory for all internal service-to-service calls
- **mTLS** offered (and recommended) for partner integrations
- Data at rest in brokers / queues / lakes encrypted with **customer-managed keys** in HSM-backed Key Vault
- Field-level encryption for Tier 1 PII fields in transit through brokers (decryption only at authorized consumers)

### 8.3 Threat Model — Integration-Specific Threats

| Threat | Mitigation |
|--------|------------|
| Replay attack on webhooks | Signed payloads with timestamp; consumer rejects messages > 5 min old |
| Cross-tenant data leakage via shared queue | Per-tenant subscriptions; tenant ID enforced in broker filter rules |
| Schema injection (untyped JSON) | Mandatory schema validation at gateway and broker |
| Slow-consumer DoS on broker | Bounded queue depth; producer back-pressure; circuit breaker on producer side |
| Compromised partner credential | Per-partner rate limits; anomaly detection; instant revocation via Key Vault rotation |
| Eavesdropping on hybrid path | ExpressRoute private circuit; encryption regardless |
| Audit log tampering | WORM blob storage; signed log entries; SIEM correlation |

---

## 9. Observability Architecture

### 9.1 Three Pillars

| Pillar | Tool | What's captured |
|--------|------|-----------------|
| **Tracing** | OpenTelemetry → Application Insights | Every Edge/API request, every event publish/consume, every CDC pipeline step — with W3C trace context propagated end-to-end |
| **Metrics** | Azure Monitor + Prometheus (on AKS) | RED metrics (Rate, Errors, Duration) per service + USE metrics (Utilization, Saturation, Errors) per platform component |
| **Logs** | Azure Monitor Logs (Log Analytics) → Sentinel | Structured logs with correlation IDs; sensitive logs PII-scrubbed; immutable archive in WORM |

### 9.2 Distributed Tracing — Mandatory Propagation

Every integration must propagate W3C `traceparent` and `tracestate` headers / event metadata. Coverage is enforced via integration tests; PRs that break propagation fail CI.

### 9.3 SLOs and Error Budgets

Each integration has:
- A documented SLO (availability + latency)
- A monthly error budget (1 - SLO)
- A budget burn-rate alert (page on-call when 50% of monthly budget consumed in < 4 days)
- A release gate (no deploys when budget < 25% remaining; exceptions only via on-call lead)

### 9.4 Audit Telemetry

Distinct from operational telemetry, every integration emits an **audit event** for:
- Authentication outcomes (success / failure / anomaly)
- Authorization decisions (especially deny)
- Data access (per-row for Tier 1, sampled for Tier 2/3)
- Configuration changes (per change)
- Schema changes (per change)

Audit events are signed, written WORM, and shipped to Sentinel for SOC 2 evidence.

---

## 10. Error Handling, Retries, and Dead Letters

### 10.1 Retry Policy Standards

| Integration Type | Retry Pattern | Max Attempts | Backoff |
|------------------|---------------|:--:|---------|
| Sync API (idempotent GET) | Retry | 3 | Exponential 100ms / 400ms / 1.6s + jitter |
| Sync API (idempotent PUT/DELETE) | Retry | 3 | Exponential + jitter |
| Sync API (non-idempotent POST) | **No retry** unless caller has idempotency key | – | – |
| Service Bus message (consumer) | Retry → DLQ | 5 | Exponential 1s / 4s / 16s / 64s / 256s |
| Event Grid event | Retry → DLQ | Up to 24h with exponential | Per Event Grid default |
| ADF pipeline | Retry → fail | 3 | Linear 5 min |
| CDC stream | Resume from offset | ∞ | Sustained — backed by checkpoint |

### 10.2 Dead-Letter Queue Operations

- Every queue and topic has a paired DLQ
- DLQ has its own monitoring SLO: < 100 messages OR < 0.1% of source volume
- DLQ inspection tooling exposes message + redelivery attempts + last error
- Replay tooling allows safe resubmission after fix
- Quarantine messages older than 14 days for compliance review (no auto-purge)

### 10.3 Failure Modes — Documented Per Integration

Each integration has a `FAILURE_MODES.md` artifact in its repo:
- What "down" means for upstream callers
- What graceful degradation looks like
- What manual recovery steps exist
- Who is on-call

This is a hard PR review check — no integration ships without it.

---

## 11. Compliance Controls in the Integration Layer

### 11.1 Residency Enforcement at the Wire

| Control | How Enforced |
|---------|--------------|
| EU customer data never transits US infrastructure | Compliance-boundary topic naming (`eu.*`); brokers reject cross-boundary publish; APIM region-pinned routing |
| US customer data never transits EU infrastructure | Mirror controls in US |
| ExpressRoute circuits BGP-filtered | EU and US ER circuits cannot route to opposing region |
| Cross-boundary movement requires explicit export | DPO sign-off; manual ADF pipeline outside automation; logged as exception |

### 11.2 GDPR Article 5 / 25 — Privacy by Design at Integration

- **Data minimization**: gateway enforces field-level redaction by consumer scope; downstream services receive only fields they need
- **Purpose limitation**: every API and event is tagged with a purpose; cross-purpose use requires explicit approval
- **Storage limitation**: brokers enforce TTL; logs retained only as long as audit basis requires
- **Integrity & confidentiality**: encryption + mTLS; integrity via signed messages

### 11.3 SOC 2 Trust Services Criteria — Mapping

| TSC | Integration Layer Control |
|-----|--------------------------|
| CC6 (Logical Access) | OAuth + mTLS + workload identity; PIM JIT for admin |
| CC7 (System Operations) | Observability pillars; incident response; DLQ ops |
| CC8 (Change Management) | Schema registry + ARB approval gate; release-gate via error budget |
| CC9 (Risk Mitigation) | Threat model per integration; chaos testing |
| C1 (Confidentiality) | TLS 1.3, mTLS, CMK encryption, field-level redaction |
| P (Privacy) | Tenant isolation; PII classification metadata; auto-redaction |

### 11.4 EU AI Act — Integration Controls for AI Workloads

The IDP POC and future AI workloads consume from and emit into the same integration platform. Controls:

- AI-related events are tagged `aiGenerated: true` and `modelId: ...`
- AI input events are tagged `piiClassification` to drive redaction before model call
- AI output events pass through a PII output scanner before broker publish
- High-risk AI integrations (per AI Act Annex III) require ARB approval *plus* AI Governance Board approval (per AI Governance Charter)

---

## 12. Build vs Buy

| Component | Build / Buy | Rationale |
|-----------|-------------|-----------|
| API Gateway | **Buy** (Azure APIM) | Mature, native Azure integration; building our own is undifferentiated |
| Service Bus / Event Grid / Event Hubs | **Buy** (Azure-native) | Same; no business case to operate Kafka clusters today |
| Service Mesh | **Buy + Open Source** (Linkerd) | Open-source, lightweight, well-suited to our scale |
| Schema Registry | **Buy** (Azure Schema Registry + APIM) | Native integration |
| OpenTelemetry collectors | **Open Source** | Vendor-portable instrumentation; we don't depend on proprietary agents |
| Distributed tracing backend | **Buy** (Application Insights primary; Jaeger backup for OSS portability) | Native Azure |
| Adapter services (legacy strangler façades) | **Build** | Domain-specific; this is the value-add |
| Schemas / contracts / domain events | **Build** | Core IP; this is the differentiation |
| MDM platform | **Defer** (use systems of record + events) | No business case at current scale |
| Custom orchestration framework | **Avoid** | Use ADF for pipelines; use Service Bus orchestrator pattern for sagas; no custom framework |
| Webhook delivery infrastructure | **Build on Event Grid** | Event Grid + APIM webhooks covers the use case |

---

## 13. Integration Governance

### 13.1 Architecture Review Board (ARB) — Integration Track

Every new integration goes through ARB review. Reviews are time-boxed (30 min) and target three questions:

1. **Necessity:** Why is this integration needed? Could an existing one be reused?
2. **Pattern Fit:** Does the proposed pattern match the four-tier model? If not, why?
3. **Compliance & Security:** Does this satisfy IP-1 through IP-8?

ARB chair: VP Engineering (or designate). Voting members: Solution Architect, Security Engineer, DPO Liaison, Platform Lead.

### 13.2 Integration Catalog

A single catalog (Azure APIM + Purview) lists every integration in production:
- Endpoint, schema version, owner team, SLO, on-call rotation
- Consumers and their use cases
- Compliance classification
- Last review date, next review due

Annual review of every integration: deprecate unused, refresh SLOs, validate compliance posture.

### 13.3 Anti-Patterns — Explicitly Prohibited

| Anti-Pattern | Why Prohibited |
|--------------|----------------|
| Direct database-to-database ETL | Tight coupling; schema break = silent corruption |
| Hard-coded service endpoints | Breaks regional failover and tenant isolation |
| Synchronous chains > 3 hops | Cascading failure surface |
| Untyped JSON contracts | Schema drift leads to runtime errors |
| Per-team queues with no governance | Audit gaps; compliance violations |
| Public-internet integration for regulated data | Residency + sniffability risk |
| Polling APIs every < 60 seconds | Use webhooks or events |
| Shared credentials between services | Breaks identity model and audit |

---

## 14. Migration of Legacy Integrations

The current estate contains an estimated **~120 integrations** (per legacy assessment), of which roughly:
- 40% are file-based (SFTP drops, CSV exports)
- 25% are direct DB queries / DB links
- 20% are SOAP / WSDL services
- 10% are custom RPC / proprietary protocols
- 5% are already REST

### 14.1 Migration Wave Plan (Aligned with Cloud Migration Roadmap)

| Wave | Scope | Pattern |
|------|-------|---------|
| **Wave 1 (Months 1–4)** | All net-new integrations use the four-tier model | New work follows new rules |
| **Wave 2 (Months 4–8)** | High-volume CDC sources from legacy DB → cloud lake | Debezium + Event Hubs |
| **Wave 3 (Months 8–14)** | SOAP services wrapped with REST adapter; original SOAP retained for direct legacy callers | Strangler façade |
| **Wave 4 (Months 14–22)** | File-based integrations replaced with API or event integration | Customer-by-customer migration support |
| **Wave 5 (Months 22–30)** | Custom RPC / proprietary protocols decommissioned with legacy systems | Coincides with legacy retirement |

### 14.2 Integration Decommissioning Checklist

For every legacy integration retired:
- Consumers identified and migrated
- Final-cutover plan executed with traffic shadowing
- Audit trail preserved (the legacy integration's event history exported to WORM)
- Legacy system inventory entry updated
- ARB notified

---

## 15. Roadmap & Investment Summary

| Phase | Months | Investment | Outcome |
|-------|:--:|--:|---------|
| Foundation | 1–4 | $480K | APIM Premium + Service Bus Premium + Event Grid + observability platform stood up; ARB chartered |
| Strangler patterns | 4–10 | $720K | Adapter services for top-5 highest-volume legacy integrations |
| CDC modernization | 4–12 | $560K | Debezium + Event Hubs replaces nightly batch for 12 systems |
| Customer integration migration | 10–22 | $640K | Customer-facing partner integrations migrate to API + signed webhooks |
| Decommissioning | 22–30 | $280K | Legacy gateway retired; legacy ESB retired; per-team brokers consolidated |
| **Total (30 months)** | | **$2.68M** | Unified integration platform; legacy integration debt eliminated |

ROI: rolled up into the cloud migration TCO; integration platform consolidation alone is projected to reduce integration-related incident volume by ~60% (per legacy assessment incident attribution data) and reduce per-integration build cost by ~40% via reuse of platform primitives.

---

## 16. Approval

| Role | Name | Approval | Date |
|------|------|----------|------|
| CTO | _____________ | ☐ Approved | _____________ |
| VP Engineering | _____________ | ☐ Approved | _____________ |
| Chief Architect | _____________ | ☐ Approved | _____________ |
| CISO | _____________ | ☐ Approved | _____________ |
| DPO | _____________ | ☐ Approved | _____________ |
| Architecture Review Board Chair | _____________ | ☐ Approved | _____________ |

---

*End of Integration Architecture v1.0 — DataVault Financial Services*
