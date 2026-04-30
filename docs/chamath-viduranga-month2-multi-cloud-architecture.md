# Compliant Multi-Region Cloud Architecture
## DataVault Financial Services — Enterprise Cloud Design
**Document Type:** Enterprise Architecture — Cloud Architecture Design
**Author:** Senior Enterprise Cloud Architect
**Date:** 2026-04-20
**Status:** Draft v1.0
**Related:** `docs/chamath-viduranga-month2-stakeholder-constraint-matrix.md` · `docs/chamath-viduranga-month2-compliance-requirements.md` · `docs/chamath-viduranga-month2-tech-maturity-assessment.md` · `docs/chamath-viduranga-month2-tco-model.md`

---

## 1. Executive Architecture Summary

This document defines the target-state cloud architecture for DataVault Financial Services — a multi-region, compliance-enforced, zero-trust deployment on Microsoft Azure. The architecture satisfies GDPR data residency mandates through hard EU/US boundary enforcement at the infrastructure level (not policy alone), achieves SOC 2 Type II control coverage across all Trust Services Criteria, and maintains backward compatibility with the 20 legacy on-premise systems during the phased migration documented in `chamath-viduranga-month2-tech-maturity-assessment.md`.

**Primary design decisions:**

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Cloud Platform | Microsoft Azure | Bistec standard; EU data residency guarantees; FedRAMP-aligned services for US federal-adjacent customers |
| Multi-region topology | EU Primary (West Europe) + EU DR (North Europe); US Primary (East US 2) + US DR (West US 2) | Hard jurisdictional separation; no cross-boundary data path for regulated data |
| Network model | Hub-and-spoke per region; no VNet peering across compliance boundary | Prevents inadvertent EU→US data transit; satisfies Art. 46 GDPR |
| Security model | Zero-trust; no implicit trust based on network location | Satisfies SOC 2 CC6 series; aligns with NIST SP 800-207 |
| Hybrid connectivity | Azure ExpressRoute (dedicated circuits, not VPN) | Financial data requires dedicated, auditable paths; supports SLA requirements |
| Identity | Microsoft Entra ID with Conditional Access + PIM | Satisfies SOC 2 CC6.1; MFA enforcement; JIT privileged access |
| Encryption | AES-256 at rest (customer-managed keys in HSM-backed Key Vault); TLS 1.3 in transit | Satisfies GDPR Art. 32; SOC 2 C1.1; CCPA SPI controls |
| Compliance enforcement | Azure Policy + Defender for Cloud + Purview | Automated drift detection; real-time policy enforcement |

---

## 2. Architecture Principles

Eight non-negotiable principles govern every design decision in this architecture. Any component that cannot satisfy all eight must not be deployed.

| # | Principle | Architectural Expression |
|---|-----------|------------------------|
| P1 | **Data residency is enforced at infrastructure, not policy** | Azure Policy denies resource creation outside approved regions per jurisdiction; EU data physically cannot reach US Azure regions |
| P2 | **No implicit trust** | All service-to-service communication requires mutual TLS and workload identity; network location grants zero access |
| P3 | **Encryption everywhere, customer keys for regulated data** | All data at rest encrypted with customer-managed keys (CMK) in HSM-backed Key Vault; TLS 1.3 minimum in transit; no plaintext data paths |
| P4 | **Least-privilege access, just-in-time for privilege** | No standing privileged access; all elevated access via Azure PIM with time-bound approval; access reviewed quarterly |
| P5 | **Immutable audit trail, all environments** | Append-only WORM audit logs covering every data access event; shipped to Sentinel in real-time; no gap tolerance |
| P6 | **Hybrid connectivity is a controlled, auditable path** | ExpressRoute with BGP filtering; on-premise traffic cannot transit between EU and US cloud environments |
| P7 | **Compliance boundaries are automated and monitored** | Nightly Azure Policy compliance scans; real-time alerts on drift; no manual enforcement |
| P8 | **Failure is expected; design for graceful degradation** | Every critical service has an active-passive failover within its compliance boundary; no cross-boundary failover for regulated data |

---

## 3. Compliance Boundary Architecture

### 3.1 Hard Jurisdictional Boundaries

The EU and US deployments are completely independent stacks. There is **no Azure VNet peering** between EU and US regions. This is not a configuration choice — it is an architecture constraint enforced by infrastructure design.

```
╔══════════════════════════════════════════════════════════════════╗
║                    COMPLIANCE BOUNDARY MAP                       ║
╠═══════════════════════════╦══════════════════════════════════════╣
║      EU BOUNDARY           ║           US BOUNDARY               ║
║  (GDPR Data Residency)     ║     (CCPA / US Regulatory)          ║
║                            ║                                      ║
║  ┌─────────────────────┐   ║   ┌─────────────────────────────┐   ║
║  │ Azure West Europe   │   ║   │ Azure East US 2             │   ║
║  │ (Amsterdam)         │   ║   │ (Virginia)                  │   ║
║  │ PRIMARY             │   ║   │ PRIMARY                     │   ║
║  └─────────────────────┘   ║   └─────────────────────────────┘   ║
║           │ (Zone-redundant│            │ (Zone-redundant)        ║
║  ┌─────────────────────┐   ║   ┌─────────────────────────────┐   ║
║  │ Azure North Europe  │   ║   │ Azure West US 2             │   ║
║  │ (Dublin)            │   ║   │ (Seattle)                   │   ║
║  │ DR / FAILOVER       │   ║   │ DR / FAILOVER               │   ║
║  └─────────────────────┘   ║   └─────────────────────────────┘   ║
║                            ║                                      ║
║  EU personal data NEVER    ║  US data NEVER stored in EU          ║
║  stored outside this box   ║  (architectural, not policy)         ║
╠═══════════════════════════╩══════════════════════════════════════╣
║                  GLOBAL CONTROL PLANE                            ║
║  (No regulated customer data; control metadata only)             ║
║  ┌──────────────────────────────────────────────────────────┐   ║
║  │ Azure Front Door (WAF + Global Load Balancing)           │   ║
║  │ Entra ID (Identity — no customer data stored)            │   ║
║  │ Azure DNS + Traffic Manager (routing only)               │   ║
║  └──────────────────────────────────────────────────────────┘   ║
╚══════════════════════════════════════════════════════════════════╝
```

### 3.2 Data Classification and Routing Rules

| Data Category | EU Handling | US Handling | Cross-Boundary Rule |
|--------------|-------------|-------------|---------------------|
| EU personal data (GDPR) | EU stack only | Never stored | Azure Policy + network isolation blocks |
| US personal data (CCPA) | Never stored | US stack only | Symmetric isolation |
| Anonymous financial data (market data) | EU stack | US stack | May be replicated; no PII linkage |
| Control plane metadata | Global services | Global services | No regulated content; routing/config only |
| Audit logs | EU Sentinel workspace | US Sentinel workspace | Separate workspaces; no cross-boundary log merge |
| Encryption keys | EU Key Vault | US Key Vault | Keys never leave their jurisdiction |

### 3.3 Azure Policy Enforcement Layer

```
AZURE POLICY ENFORCEMENT — EU SUBSCRIPTION
══════════════════════════════════════════════════════
Policy Set: EU-DataVault-Residency

DENY rules (auto-remediation = block):
  ✗ Deny storage account creation outside:
      West Europe, North Europe, Germany West Central
  ✗ Deny SQL database creation outside EU regions
  ✗ Deny VNet peering to non-EU subscriptions
  ✗ Deny data factory linked services to non-EU regions
  ✗ Deny Key Vault creation outside EU regions
  ✗ Deny Cosmos DB replication to non-EU regions

AUDIT rules (alert on violation):
  ⚠ Audit all resource moves between resource groups
  ⚠ Audit any new role assignment at subscription scope
  ⚠ Audit storage accounts without immutability policy
  ⚠ Audit compute resources without CMK encryption

Compliance scan: Every 4 hours
Alert destination: CISO dashboard (P1 severity)
══════════════════════════════════════════════════════
```

---

## 4. Full Network Topology

### 4.1 Hub-and-Spoke Architecture per Region

Each compliance boundary (EU, US) has an identical hub-and-spoke topology. The hub VNet hosts shared services (firewall, bastion, ExpressRoute gateway); spoke VNets host workload tiers.

```
═══════════════════════════════════════════════════════════════════════
                    EU REGION — NETWORK TOPOLOGY
            (West Europe Primary — mirrored in North Europe DR)
═══════════════════════════════════════════════════════════════════════

                         INTERNET
                            │
                     ┌──────▼──────┐
                     │ Azure DDoS  │
                     │ Protection  │
                     │ Standard    │
                     └──────┬──────┘
                            │
                     ┌──────▼──────────────────────┐
                     │   Azure Front Door (Global) │
                     │   WAF Policy (OWASP 3.2)    │
                     │   TLS 1.3 termination       │
                     │   Geo-filtering (EU only)   │
                     └──────┬──────────────────────┘
                            │ (HTTPS only)
╔═══════════════════════════▼═════════════════════════════╗
║         EU HUB VNET  (10.10.0.0/16)                     ║
║                                                          ║
║  ┌───────────────────────────────────────────────────┐  ║
║  │  SUBNET: Azure Firewall Premium  (10.10.1.0/26)   │  ║
║  │  ● IDPS (Intrusion Detection/Prevention)          │  ║
║  │  ● TLS inspection (east-west + north-south)       │  ║
║  │  ● Threat Intelligence feeds                      │  ║
║  │  ● Application and Network rule collections       │  ║
║  └───────────────────────────────────────────────────┘  ║
║  ┌───────────────────────────────────────────────────┐  ║
║  │  SUBNET: ExpressRoute Gateway  (10.10.2.0/27)     │  ║
║  │  ● ExpressRoute circuit #1 (primary, 2Gbps)       │  ║
║  │  ● ExpressRoute circuit #2 (backup, 1Gbps)        │  ║
║  │  ● BGP filtering (no US routes accepted)          │  ║
║  │  ● FastPath enabled for latency-sensitive feeds   │  ║
║  └───────────────────────────────────────────────────┘  ║
║  ┌───────────────────────────────────────────────────┐  ║
║  │  SUBNET: Azure Bastion  (10.10.3.0/27)            │  ║
║  │  ● No public IP on any managed VM                 │  ║
║  │  ● Session recording enabled                      │  ║
║  │  ● PAM integration (CyberArk / PIM)               │  ║
║  └───────────────────────────────────────────────────┘  ║
║  ┌───────────────────────────────────────────────────┐  ║
║  │  SUBNET: Azure Private DNS Resolver (10.10.4.0/27)│  ║
║  │  ● Private DNS zones for all Azure PaaS           │  ║
║  │  ● Conditional forwarders to on-prem DNS          │  ║
║  └───────────────────────────────────────────────────┘  ║
╚══════════════════════╦══════════════════════════════════╝
                       ║ VNet Peering (no gateway transit)
    ┌──────────────────╬──────────────────────┐
    │                  │                      │
    ▼                  ▼                      ▼
╔═══════════╗  ╔══════════════╗  ╔════════════════════╗
║ SPOKE:    ║  ║ SPOKE:       ║  ║ SPOKE:             ║
║ DMZ/APIM  ║  ║ APPLICATION  ║  ║ DATA               ║
║ ZONE      ║  ║ ZONE         ║  ║ ZONE               ║
║10.10.10.0 ║  ║10.10.20.0    ║  ║10.10.30.0/20       ║
║  /24      ║  ║  /22         ║  ║                    ║
╚═══════════╝  ╚══════════════╝  ╚════════════════════╝
                                          ║ VNet Peering
                                 ╔════════════════════╗
                                 ║ SPOKE:             ║
                                 ║ MANAGEMENT         ║
                                 ║ ZONE               ║
                                 ║10.10.40.0/24       ║
                                 ╚════════════════════╝
```

### 4.2 Subnet Detail — All Security Zones

#### Zone 1 — DMZ / Perimeter Spoke (10.10.10.0/24)

```
SPOKE VNET: DMZ — 10.10.10.0/24
══════════════════════════════════════════════════════
┌────────────────────────────────────────────────────┐
│ Subnet: apim-external  10.10.10.0/27               │
│ ● Azure API Management (External tier)             │
│ ● Inbound: Front Door only (service tag)           │
│ ● Outbound: App Zone subnets only (NSG)            │
│ ● Custom domain TLS (Let's Encrypt / DigiCert)     │
└────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────┐
│ Subnet: apim-internal  10.10.10.32/27              │
│ ● Azure API Management (Internal tier)             │
│ ● Internal APIs for on-premise integration         │
│ ● Private endpoint consumers only                  │
└────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────┐
│ Subnet: waf-dedicated  10.10.10.64/27              │
│ ● Azure Application Gateway v2 (WAF_v2 SKU)        │
│ ● OWASP 3.2 rule set + custom rules                │
│ ● Backend: APIM internal subnet                    │
│ ● SSL offload with re-encryption to backend        │
└────────────────────────────────────────────────────┘
NSG Rules:
  INBOUND:  Allow HTTPS (443) from AzureFrontDoor
            Allow GatewayManager (65200) for AppGW
            Deny ALL other inbound
  OUTBOUND: Allow HTTPS to ApplicationZone subnets
            Allow HTTPS to AzureMonitor
            Deny ALL other outbound
══════════════════════════════════════════════════════
```

#### Zone 2 — Application Spoke (10.10.20.0/22)

```
SPOKE VNET: APPLICATION — 10.10.20.0/22
══════════════════════════════════════════════════════
┌────────────────────────────────────────────────────┐
│ Subnet: container-apps  10.10.20.0/23              │
│ ● Azure Container Apps Environment                 │
│ ● Workload: API services, data pipeline services   │
│ ● Outbound via Firewall (UDR route table)          │
│ ● Service endpoints: Key Vault, Service Bus        │
│ ● Managed Identity: System-assigned per app        │
└────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────┐
│ Subnet: messaging  10.10.22.0/24                   │
│ ● Azure Event Hubs (Premium tier, private endpoint)│
│ ● Azure Service Bus (Premium, private endpoint)    │
│ ● Azure Cache for Redis (private endpoint)         │
└────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────┐
│ Subnet: private-endpoints-app  10.10.23.0/24       │
│ ● Private endpoints for all PaaS in this zone      │
│ ● DNS registration to Private DNS Zones            │
│ ● NIC-level NSG (deny all except service traffic)  │
└────────────────────────────────────────────────────┘
NSG Rules:
  INBOUND:  Allow HTTPS from DMZ Zone only
            Allow from messaging subnet (internal)
            Allow from Management Zone (443, 22 via Bastion)
            Deny ALL other inbound
  OUTBOUND: Allow to Data Zone (private endpoints only)
            Allow to AzureMonitor, KeyVault (service tags)
            Allow to Service Bus, Event Hubs (private endpoints)
            Deny ALL other outbound
══════════════════════════════════════════════════════
```

#### Zone 3 — Data Spoke (10.10.30.0/20)

```
SPOKE VNET: DATA — 10.10.30.0/20
══════════════════════════════════════════════════════
┌────────────────────────────────────────────────────┐
│ Subnet: sql-primary  10.10.30.0/24                 │
│ ● Azure SQL Hyperscale (Business Critical tier)    │
│ ● Private endpoint only — no public access         │
│ ● CMK encryption (EU Key Vault HSM)                │
│ ● TDE with customer-managed key                    │
│ ● Zone-redundant replicas (3 AZs)                  │
│ ● Geo-replication to North Europe (DR, no failover │
│   without explicit authorization)                  │
└────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────┐
│ Subnet: cosmos-db  10.10.31.0/24                   │
│ ● Azure Cosmos DB (single region write)            │
│ ● Private endpoint only                            │
│ ● CMK encryption                                   │
│ ● Analytical store disabled (prevents data leakage)│
│ ● Write region: West Europe ONLY                   │
│ ● Read region: North Europe (DR replica, EU only)  │
└────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────┐
│ Subnet: storage  10.10.32.0/24                     │
│ ● Azure Blob Storage (ZRS — Zone-Redundant)        │
│ ● Immutability policy (WORM — time-based retention)│
│ ● CMK encryption with Key Vault                    │
│ ● Lifecycle management (Hot → Cool → Archive)      │
│ ● Private endpoint only; no public blob access     │
└────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────┐
│ Subnet: private-endpoints-data  10.10.33.0/24      │
│ ● Private endpoints for all data PaaS              │
│ ● Connection approved by data team only            │
└────────────────────────────────────────────────────┘
NSG Rules:
  INBOUND:  Allow from Application Zone private endpoints
            Allow from Management Zone (admin only, Bastion)
            Deny ALL other inbound (including on-premise direct)
  OUTBOUND: Allow to Key Vault (CMK operations)
            Allow to AzureMonitor (diagnostic logs)
            Deny ALL other outbound
══════════════════════════════════════════════════════
```

#### Zone 4 — Management / Admin Spoke (10.10.40.0/24)

```
SPOKE VNET: MANAGEMENT — 10.10.40.0/24
══════════════════════════════════════════════════════
┌────────────────────────────────────────────────────┐
│ Subnet: key-vault  10.10.40.0/27                   │
│ ● Azure Key Vault (Premium — HSM-backed)           │
│ ● Customer-managed keys for EU data                │
│ ● Soft-delete: 90 days; Purge protection: ON       │
│ ● Private endpoint only                            │
│ ● RBAC: Key Vault Crypto Officer role (CISO only)  │
└────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────┐
│ Subnet: monitoring  10.10.40.32/27                 │
│ ● Log Analytics Workspace (EU workspace)           │
│ ● Azure Monitor (metrics + alerts)                 │
│ ● Microsoft Sentinel (EU instance)                 │
│ ● Defender for Cloud (CSPM)                        │
│ ● WORM retention: 2 years hot + 5 years archive    │
└────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────┐
│ Subnet: policy-automation  10.10.40.64/27          │
│ ● Azure Policy engine integration                  │
│ ● Automation accounts (compliance remediation)     │
│ ● GitHub Actions runners (private, self-hosted)    │
└────────────────────────────────────────────────────┘
NSG Rules:
  INBOUND:  Allow from Hub Bastion subnet only
            Allow Azure Monitor service tag
            Deny ALL other inbound
  OUTBOUND: Allow to ALL internal zones (monitoring needs)
            Allow to AzureMonitor, AzureActiveDirectory
            Deny ALL internet outbound
══════════════════════════════════════════════════════
```

---

## 5. Security Zones — Full Architecture

### 5.1 Seven-Layer Security Model

```
╔══════════════════════════════════════════════════════════════════╗
║           DATAVAULT SECURITY ZONE ARCHITECTURE                   ║
╠══════════════════════════════════════════════════════════════════╣
║                                                                  ║
║  ZONE 0: INTERNET (Untrusted)                                    ║
║  ────────────────────────────                                    ║
║  ● Enterprise customers (REST/SOAP/binary)                       ║
║  ● Regulators (SFTP delivery)                                    ║
║  ● Data vendors (inbound feeds)                                  ║
║  ● DataVault employees (remote)                                  ║
║                     │                                            ║
║                     ▼ HTTPS only; DDoS scrubbed; WAF inspected  ║
║  ┌───────────────────────────────────────────────────────────┐  ║
║  │ ZONE 1: PERIMETER / DMZ                                   │  ║
║  │ ● Azure Front Door + WAF (global entry)                   │  ║
║  │ ● Azure Application Gateway v2 (regional WAF)             │  ║
║  │ ● Azure API Management (External — rate limit, auth)      │  ║
║  │ ● TLS 1.3 termination; mutual TLS for B2B                │  ║
║  │ ● DDoS Standard; Geo-blocking; Bot protection             │  ║
║  └───────────────────────────────────────────────────────────┘  ║
║                     │ Authenticated requests only               ║
║                     ▼                                            ║
║  ┌───────────────────────────────────────────────────────────┐  ║
║  │ ZONE 2: APPLICATION (Internal — no public access)         │  ║
║  │ ● Container Apps (microservices)                          │  ║
║  │ ● Azure Functions (event-driven processing)               │  ║
║  │ ● Azure Kafka / Event Hubs (data streaming)               │  ║
║  │ ● Azure Service Bus (reliable messaging)                  │  ║
║  │ ● Azure Cache for Redis (session / rate state)            │  ║
║  │ ● Workload Identity (managed identity per service)        │  ║
║  └───────────────────────────────────────────────────────────┘  ║
║                     │ Private endpoints only                    ║
║                     ▼                                            ║
║  ┌───────────────────────────────────────────────────────────┐  ║
║  │ ZONE 3: DATA (Isolated — no application direct access)    │  ║
║  │ ● Azure SQL Hyperscale (primary financial data)           │  ║
║  │ ● Azure Cosmos DB (reference, config, entitlements)       │  ║
║  │ ● Azure Blob Storage (archive, files, WORM logs)          │  ║
║  │ ● All CMK-encrypted (keys in Zone 4)                      │  ║
║  │ ● No direct application DB connections (DAL API only)     │  ║
║  └───────────────────────────────────────────────────────────┘  ║
║                     │ Key operations only                       ║
║                     ▼                                            ║
║  ┌───────────────────────────────────────────────────────────┐  ║
║  │ ZONE 4: MANAGEMENT (Least-access; no workload traffic)    │  ║
║  │ ● Azure Key Vault HSM (encryption key store)              │  ║
║  │ ● Azure Monitor + Sentinel (SIEM / observability)         │  ║
║  │ ● Azure Bastion (privileged admin access only)            │  ║
║  │ ● Azure Policy (compliance automation)                    │  ║
║  │ ● Defender for Cloud (CSPM)                               │  ║
║  └───────────────────────────────────────────────────────────┘  ║
║                     │ ExpressRoute (dedicated circuit)          ║
║                     ▼                                            ║
║  ┌───────────────────────────────────────────────────────────┐  ║
║  │ ZONE 5: HYBRID (On-Premise Legacy)                        │  ║
║  │ ● On-premise data center (primary + DR)                   │  ║
║  │ ● 20 legacy systems (phased migration)                    │  ║
║  │ ● IBM z14 mainframe (until SYS-06 migrated)               │  ║
║  │ ● Oracle databases (until SYS-03/11 migrated)             │  ║
║  │ ● No internet egress path to cloud (ExpressRoute only)    │  ║
║  └───────────────────────────────────────────────────────────┘  ║
╚══════════════════════════════════════════════════════════════════╝
```

### 5.2 East-West Traffic Controls

All internal service-to-service communication is controlled by three independent mechanisms — any single mechanism failing does not compromise security:

| Control Layer | Mechanism | Enforces |
|--------------|-----------|---------|
| **Network** | NSG rules + Azure Firewall Premium (IDPS) | Subnet-to-subnet traffic policy |
| **Identity** | Managed Identity + RBAC | Service must prove identity before receiving data |
| **Protocol** | Mutual TLS (mTLS) + certificate pinning | In-transit encryption + authenticity |

No service may receive a request that passes only one or two of these controls.

---

## 6. Data Flow Diagrams

### 6.1 Customer Data Request Flow (Read Path)

```
Enterprise Customer Request: GET /api/v1/data/prices?instrument=AAPL
══════════════════════════════════════════════════════════════════════

[Customer System]
       │ HTTPS/TLS 1.3
       ▼
[Azure Front Door]
  ● WAF inspection (OWASP 3.2 + custom rules)
  ● DDoS scrubbing
  ● Geo-routing → EU or US regional stack
       │ Clean traffic only; malicious → 403
       ▼
[Azure Application Gateway v2]
  ● Regional WAF (second WAF layer)
  ● SSL offload + re-encrypt to APIM
  ● Health probes to APIM backend
       │ HTTPS with verified client cert (mTLS for Tier 1)
       ▼
[Azure API Management — External]
  ● OAuth 2.0 token validation (Entra ID External Identities)
  ● Entitlement check → Entitlement Service (SYS-11)
  ● Rate limit enforcement (per customer, per subscription tier)
  ● Request logging → Sentinel audit log
  ● Response caching (configurable TTL per data type)
       │ Authorized request only; rejects → 401/403/429
       ▼
[Azure Firewall Premium] — north-south enforcement
       │ Rule: Allow APIM → ContainerApps:443
       ▼
[Data API Service — Container Apps]
  ● Managed Identity (system-assigned)
  ● Validate APIM-issued JWT (downstream token)
  ● Build DAL query from request parameters
  ● Emit request trace to Sentinel (with data category tag)
       │ Private endpoint call to Data Zone
       ▼
[Data Access Layer API — Container Apps]
  ● Final authorization check (field-level, not just row-level)
  ● Query Azure SQL Hyperscale (private endpoint)
  ● Apply data masking for unauthorized fields
  ● Response serialization + schema validation
       │ Result set
       ▼
[Audit Logger — async]
  ● Log: actor, resource, fields, timestamp, outcome
  ● Ship to: WORM Blob Storage + Sentinel workspace
  ● Tag: GDPR legal basis, data category, jurisdiction
       │ Returns through stack
       ▼
[Customer System] ← Encrypted response (TLS 1.3)

Total expected latency: < 80ms p95 (cached), < 200ms p95 (uncached)
══════════════════════════════════════════════════════════════════════
```

### 6.2 Real-Time Data Ingestion Flow (Write Path)

```
Market Data Feed → DataVault Platform
══════════════════════════════════════════════════════════════════════

[Exchange Feed / Vendor (Bloomberg, Refinitiv)]
       │ FIX / proprietary binary (dedicated network circuit)
       ▼
[Co-location Feed Handler — SYS-01 (on-prem, Zone 5)]
  ● Running in co-location facility (physical exchange connectivity)
  ● Normalizes feed to internal binary format
  ● Publishes to on-premise Kafka broker
       │ Kafka → Azure ExpressRoute (FastPath enabled)
       ▼
[ExpressRoute Gateway — Hub VNet]
  ● BGP route: on-premise Kafka IP → Azure only
  ● No internet path; no US routing
       │ Private, dedicated 2Gbps circuit
       ▼
[Azure Event Hubs Premium — Application Zone]
  ● Kafka-compatible protocol endpoint
  ● Private endpoint (no public access)
  ● CMK encryption on data at rest
  ● Capture: all events written to WORM Blob (lineage)
       │ Consumer group: normalization service
       ▼
[Normalization Service — Container Apps (SYS-02 cloud)]
  ● Consumes from Event Hubs
  ● Applies canonical schema transformation
  ● Calls Reference Data Service (SYS-04) for instrument metadata
  ● Publishes normalized event to downstream Event Hub
       │ Consumer groups: quality, delivery, archive
       ├─────────────────────────────┐
       ▼                             ▼
[Quality Engine — SYS-05]     [Historical Writer]
  ● Price spike detection         ● Writes to Azure SQL Hyperscale
  ● Missing data detection        ● Private endpoint (Data Zone)
  ● Cross-instrument consistency  ● CMK encrypted
  ● Quality flags → Event Hub     ● Lineage hash recorded
       │                             │
       ▼                             ▼
[Delivery Service — SYS-08]   [Audit Log Writer]
  ● WebSocket / gRPC push          ● Append-only WORM Blob
  ● Entitlement check per event    ● Real-time Sentinel ingest
  ● Customer subscription filter   ● Immutable log entry
  ● Delivery receipt → audit log
══════════════════════════════════════════════════════════════════════
```

### 6.3 GDPR Data Subject Rights Request Flow

```
Data Subject Rights Request (Erasure / Access / Portability)
══════════════════════════════════════════════════════════════════════

[Data Subject / Customer Portal]
       │ Authenticated request (Entra ID B2B)
       ▼
[Rights Request API — APIM + Container Apps]
  ● Identity verification (2FA required)
  ● Jurisdiction detection (EU → GDPR 30-day SLA)
  ● Request logged with timestamp (SLA clock starts)
  ● Legal hold check → if exists: notify, pause, escalate
       │ Verified request
       ▼
[Rights Orchestration Service]
  ● Query Data Inventory for systems in scope
  ● Dispatch erasure/export tasks per system:
    ┌─────────────────┐  ┌──────────────────┐  ┌────────────────┐
    │ Azure SQL (live) │  │ Cosmos DB (ref)  │  │ Blob (archive) │
    │ Soft-delete row  │  │ Delete document  │  │ Mark WORM TTL  │
    │ Record hash      │  │ Record hash      │  │ expiry = now   │
    └─────────────────┘  └──────────────────┘  └────────────────┘
       ▼
[Audit Log — PSEUDONYMIZE (not delete)]
  ● Replace subject identifier with one-way hash
  ● Log content preserved for security/legal
  ● Subject no longer linkable

[Backup / DR Replicas]
  ● Mark in Erasure Registry: "do not restore this record"
  ● Next backup cycle applies erasure propagation

[Erasure Certificate]
  ● Cryptographic proof of deletion
  ● Retained for 3 years
  ● Delivered to data subject within 30 days
══════════════════════════════════════════════════════════════════════
```

---

## 7. Legacy System Integration Architecture

### 7.1 Hybrid Connectivity Design

```
ON-PREMISE ←→ CLOUD HYBRID CONNECTIVITY
═══════════════════════════════════════════════════════════════════
                                          AZURE
ON-PREMISE                                CLOUD
──────────                                ─────
                     ExpressRoute         EU Hub VNet
Data Center ────────[Circuit #1]─────────►ExR Gateway
(Primary)    2Gbps  [Circuit #2]─────────►  │
                    (BGP AS 64xxx)           │ VNet Peering
                                             ▼
Data Center                              Application Zone
(DR Site)   ────────[Circuit #3]─────────►(Spoke VNet)
             1Gbps  Backup path

BGP FILTERING RULES:
  Accept from on-prem: Only specific prefixes (10.0.0.0/8 internal)
  Advertise to on-prem: Only cloud spoke prefixes (10.10.x.x/16)
  Reject: Default route (0.0.0.0/0) — cloud traffic never routes
          through on-prem
  Reject: US cloud prefixes (152.x.x.x) — EU on-prem cannot reach US

EXPRESSROUTE GLOBAL REACH: DISABLED
  Reason: Would create on-prem as transit path between EU and US
          cloud — violates GDPR data residency architecture
═══════════════════════════════════════════════════════════════════
```

### 7.2 Integration Patterns by System Category

#### Pattern A — Legacy API Wrapper (Used for: SYS-04 RDMS, SYS-11 DEPE)

```
[Cloud Service]
  │ REST call to internal API
  ▼
[API Adapter Service — Container Apps]
  ● Translates REST → WCF/SOAP/proprietary protocol
  ● Adds retry + circuit breaker (Polly)
  ● Caches responses (Redis, TTL configured per data type)
  ● Logs all calls → Sentinel (timing, outcome, data category)
  ▼
[Legacy On-Premise Service]
  ● No change required to legacy system
  ● Accessed via ExpressRoute (private IP)
  ● Legacy system logs → SIEM forwarder → Sentinel

When legacy system is migrated: adapter removed;
cloud service calls new microservice directly.
```

#### Pattern B — Event Bridge (Used for: SYS-01 MDFH → SYS-02 DNE, SYS-06 CAPS)

```
[Legacy On-Premise Producer]
  ● IBM MQ / on-prem Kafka
  │ Message published (existing format preserved)
  ▼
[MQ Bridge Service — Container Apps (in cloud)]
  ● Subscribes to on-prem queue via ExpressRoute
  ● Transforms legacy message format → canonical cloud format
  ● Publishes to Azure Event Hubs
  ● Dead-letter handling with alerting
  ● Message ordering preserved (Event Hub partition key)
  ▼
[Cloud Consumer Services]
  ● Consume from Event Hubs (cloud-native)
  ● No knowledge of legacy format

When legacy system is migrated: bridge removed;
producer publishes directly to Event Hubs.
```

#### Pattern C — Database Façade (Used for: SYS-03 HDW during migration)

```
[Cloud Services]
  │ REST API call
  ▼
[Data Access Layer API — Container Apps]
  ● Query routing logic:
    IF data_date < migration_cutover_date:
      → Query on-prem Oracle via ExpressRoute
    ELSE:
      → Query Azure SQL Hyperscale (cloud)
  ● Transparent to calling services
  ● Response format identical regardless of source
  ● Shadow mode: can write to both during validation
  ▼ or ▼
[On-Prem Oracle]  [Azure SQL Hyperscale]
(via ExpressRoute) (private endpoint)

When migration complete: routing logic removed;
all queries go to Azure SQL only.
```

#### Pattern D — Secure File Exchange (Used for: SYS-15 RRS, vendor SFTP, customer SFTP delivery)

```
[External Party / Regulator / Vendor]
  │ SFTP (TLS 1.3)
  ▼
[Azure Blob Storage — SFTP endpoint]
  ● Azure Blob Storage with SFTP protocol enabled
  ● Per-customer/vendor local user credentials
  ● Private endpoint for internal access
  ● Event Grid trigger on file arrival
  ▼
[File Processor — Azure Function]
  ● Virus scan (Microsoft Defender integration)
  ● Schema validation
  ● Decrypt if vendor-encrypted
  ● Publish to Event Hubs for downstream processing
  ● Move to processed/failed container
  ▼ WORM archive copy
[Immutable Blob Container]
  ● Legal hold / audit evidence retention
```

---

## 8. Identity and Access Management Architecture

### 8.1 Identity Layers

```
IDENTITY AND ACCESS MANAGEMENT ARCHITECTURE
══════════════════════════════════════════════════════════════════

IDENTITY PLANE
───────────────────────────────────────────────────────────────
┌────────────────────────────────────────────────────────────┐
│ Microsoft Entra ID (Tenant: datavault.com)                 │
│                                                            │
│  ┌──────────────────┐    ┌──────────────────────────────┐  │
│  │ Internal Users   │    │ Enterprise Customer Users    │  │
│  │ (DataVault staff)│    │ (Entra External Identities)  │  │
│  │ MFA: Required    │    │ MFA: Required                │  │
│  │ Conditional      │    │ Federation: Customer's IdP   │  │
│  │ Access Policies  │    │ (SAML 2.0 / OIDC supported)  │  │
│  └──────────────────┘    └──────────────────────────────┘  │
│                                                            │
│  ┌──────────────────┐    ┌──────────────────────────────┐  │
│  │ Service Accounts │    │ Privileged Admin Accounts    │  │
│  │ → Managed        │    │ → Cloud-only (no AD sync)    │  │
│  │   Identities     │    │ → PIM Just-in-Time           │  │
│  │   (preferred)    │    │ → Approval workflow          │  │
│  │ → Workload ID    │    │ → Session recording          │  │
│  │   Federation     │    │ → 1-hour max elevation       │  │
│  └──────────────────┘    └──────────────────────────────┘  │
└────────────────────────────────────────────────────────────┘
       │ Entra Connect Sync (on-prem AD → Entra ID)
       ▼
┌────────────────────────────────────────────────────────────┐
│ On-Premise Active Directory (legacy — phased out)          │
│ ● Entra ID Connect: sync users, not hashes                 │
│ ● Cloud Kerberos: on-prem apps federated to Entra ID       │
│ ● Sunset: fully retired when SYS-20 migration complete     │
└────────────────────────────────────────────────────────────┘

AUTHORIZATION PLANE
───────────────────────────────────────────────────────────────
Resource Access  →  Azure RBAC (least privilege; custom roles)
Data Access      →  Application RBAC (per-tenant, per-product)
Entitlements     →  Entitlement Microservice (SYS-11 cloud)
API Access       →  APIM subscription keys + OAuth 2.0 scopes
Privileged Admin →  PIM roles (time-bound, approved, logged)

CONDITIONAL ACCESS POLICIES
───────────────────────────────────────────────────────────────
Policy 1: All users → MFA required (no exceptions)
Policy 2: Privileged roles → MFA + compliant device required
Policy 3: Guest/external → MFA + Terms of Use acceptance
Policy 4: Admin portal → Corporate IP range OR PIM elevation
Policy 5: Non-EU access to EU resources → Blocked (geo-filter)
Policy 6: Legacy auth protocols (NTLM, basic) → Blocked
══════════════════════════════════════════════════════════════════
```

### 8.2 Zero-Trust Access Model

```
ZERO-TRUST VERIFICATION FLOW — Every Request
═════════════════════════════════════════════════════
Request arrives at any service endpoint
       │
       ▼
① IDENTITY VERIFIED?
  ● Valid Entra ID token / Managed Identity assertion?
  ● Token not expired?
  ● Issued by trusted authority?
  → No: 401 Unauthorized + log event

       │ Yes
       ▼
② DEVICE/WORKLOAD COMPLIANT?
  ● Device registered and compliant (human users)?
  ● Service certificate valid and not revoked (services)?
  ● Workload identity from expected namespace/cluster?
  → No: 403 Forbidden + log event + alert

       │ Yes
       ▼
③ PERMISSION AUTHORIZED?
  ● RBAC role assignment covers this action?
  ● Entitlement covers this data product/instrument?
  ● Not in time-restricted window (change freeze)?
  → No: 403 Forbidden + log event

       │ Yes
       ▼
④ REQUEST VALID?
  ● Input schema validation passed?
  ● Rate limit not exceeded?
  ● Not anomalous (ML-based behavioral check)?
  → No: 400 Bad Request or 429 Too Many Requests + log

       │ Yes
       ▼
⑤ AUDIT LOGGED
  ● Append-only entry to WORM audit store
  ● Sentinel event correlation
  ● Request proceeds
═════════════════════════════════════════════════════
```

---

## 9. Encryption Architecture

### 9.1 Encryption Layers

```
ENCRYPTION ARCHITECTURE — DATAVAULT
══════════════════════════════════════════════════════════════════

DATA AT REST — Three layers
─────────────────────────────────────────────────────────────────
Layer 1: Physical (Azure infrastructure)
  ● Azure platform encryption (AES-256)
  ● Managed by Microsoft; transparent to DataVault
  ● Applies to all Azure storage automatically

Layer 2: Service-level (CMK — Customer-Managed Key)
  ● Azure SQL: TDE with CMK stored in Key Vault HSM
  ● Azure Blob: SSE with CMK stored in Key Vault HSM
  ● Azure Cosmos DB: CMK at account level
  ● Azure Event Hubs: CMK at namespace level
  ● Key rotation: Annual (automated via Key Vault policy)
  ● Key material: Never leaves HSM boundary

Layer 3: Application-level (for highest-sensitivity fields)
  ● PII fields (name, email, identifier) double-encrypted
  ● Application key ≠ storage key (separate Key Vault secrets)
  ● Implemented via Azure Confidential Ledger for audit fields

KEY MANAGEMENT
─────────────────────────────────────────────────────────────────
┌────────────────────────────────────────────────────────────┐
│ EU Key Vault (Premium — HSM-backed)                        │
│ ● Location: West Europe (keys never replicated to US)      │
│ ● Key types: RSA-4096 (asymmetric), AES-256 (symmetric)    │
│ ● Access: RBAC (Key Vault Crypto Officer = CISO + backup)  │
│ ● Operations logged: every encrypt/decrypt/sign operation  │
│ ● Soft-delete: 90 days; Purge protection: ENABLED          │
│ ● Key escrow: Exported (encrypted) to CISO-controlled safe │
└────────────────────────────────────────────────────────────┘
┌────────────────────────────────────────────────────────────┐
│ US Key Vault (Premium — HSM-backed)                        │
│ ● Identical configuration; separate keys from EU           │
│ ● US customer data encrypted with US keys ONLY             │
└────────────────────────────────────────────────────────────┘

DATA IN TRANSIT — All paths
─────────────────────────────────────────────────────────────────
Internet-facing:         TLS 1.3 (TLS 1.2 rejected)
Internal service-to-service: mTLS (mutual TLS; Dapr sidecar)
On-premise to cloud:     MACsec over ExpressRoute
                         (Layer 2 encryption on dedicated circuit)
Database connections:    TLS 1.3 + certificate validation
Backup / replication:    TLS 1.3 (Azure-managed for geo-replication)

TLS POLICY (enforced via Azure Front Door + APIM):
  Minimum version: TLS 1.3
  Cipher suites: ECDHE-RSA-AES256-GCM-SHA384 (primary)
  Certificate: Minimum RSA-2048 or EC-256
  HSTS: max-age=31536000; includeSubDomains; preload
  Certificate pinning: Enabled for Tier 1 enterprise customers
══════════════════════════════════════════════════════════════════
```

---

## 10. Monitoring, Logging, and Observability Architecture

### 10.1 Centralized Observability Stack

```
OBSERVABILITY ARCHITECTURE
══════════════════════════════════════════════════════════════════

LOG SOURCES (All environments)
─────────────────────────────────────────────────────────────────

CLOUD (Azure)                     ON-PREMISE (Legacy)
─────────────                     ──────────────────
Azure Activity Logs               On-prem Syslog (rsyslog)
Azure Resource Logs               Windows Event Logs
Container Apps Logs               Oracle Audit Logs
APIM Request Logs                 IBM MQ Logs
Azure Firewall Logs               Application Logs
Azure AD Sign-in Logs             COBOL batch logs
Key Vault Access Logs             SYS-16 Nagios → Prometheus
Defender for Cloud Alerts         (via Azure Arc agents)

          │                               │
          │ Azure Monitor Agent           │ Log Forwarder Agent
          │ (native collection)           │ (AMA — on-prem)
          ▼                               ▼
┌─────────────────────────────────────────────────────────────┐
│       LOG ANALYTICS WORKSPACE (Jurisdictionally separate)   │
│                                                             │
│  EU Workspace (West Europe)    US Workspace (East US 2)     │
│  ● EU cloud + EU on-prem       ● US cloud + US on-prem      │
│  ● Data residency: EU only     ● Data residency: US only    │
│  ● Retention: 2yr hot          ● Retention: 2yr hot         │
│  ● Archive: 5yr WORM Blob      ● Archive: 5yr WORM Blob     │
└────────────────────┬────────────────────┬───────────────────┘
                     │                    │
          ┌──────────▼──────────┐    ┌────▼────────────────┐
          │  Microsoft Sentinel  │    │  Microsoft Sentinel │
          │  (EU Instance)       │    │  (US Instance)      │
          │  ● SIEM + SOAR       │    │  ● SIEM + SOAR      │
          │  ● UEBA (anomaly)    │    │  ● UEBA             │
          │  ● Incident queue    │    │  ● Incident queue   │
          │  ● Playbook auto-    │    │  ● Playbook auto-   │
          │    remediation       │    │    remediation      │
          └──────────┬──────────┘    └────┬────────────────┘
                     │                    │
                     ▼                    ▼
          ┌──────────────────────────────────────────────────┐
          │  SECURITY OPERATIONS CENTER DASHBOARD            │
          │  (CISO view — metadata only, no regulated data)  │
          │  ● Cross-region alert correlation                │
          │  ● Incident severity queue                       │
          │  ● SLA compliance metrics                        │
          │  ● Compliance posture (Defender for Cloud score) │
          └──────────────────────────────────────────────────┘

AUDIT-SPECIFIC PIPELINE (Separate from operational logs)
─────────────────────────────────────────────────────────────────
All data access events:
  Application → Audit SDK → Azure Event Hub (dedicated)
                           → Azure Immutable Blob (WORM)
                           → Sentinel (real-time correlation)

Audit log format: See chamath-viduranga-month2-compliance-requirements.md §5.2
Retention: 7 years (satisfies SOX + GDPR + SOC 2 + CCPA)
Access: CISO, Legal, Audit function, External auditors only
Tampering detection: SHA-256 hash chain on log entries
══════════════════════════════════════════════════════════════════
```

### 10.2 Alert Taxonomy

| Severity | Definition | SLA | Example |
|----------|-----------|-----|---------|
| **P0 — Critical** | Data breach in progress or confirmed | 15 minutes to CISO + Legal | Unauthorized data exfiltration detected by Sentinel |
| **P1 — High** | Customer-impacting or compliance risk | 30 minutes to on-call + CISO | API gateway down; audit log gap detected; CMK access failure |
| **P2 — Moderate** | Degraded service; no immediate compliance risk | 2 hours to team lead | Latency above SLA threshold; non-critical service failure |
| **P3 — Low** | Informational; action required within SLA | 24 hours to owning team | Certificate expiring in 30 days; policy drift detected |

---

## 11. Disaster Recovery Architecture

### 11.1 DR Topology

```
DISASTER RECOVERY ARCHITECTURE
══════════════════════════════════════════════════════════════════

EU COMPLIANCE BOUNDARY
────────────────────────────────────────────────────────────────
EU PRIMARY (West Europe — Amsterdam)
  ● Azure Availability Zones: 1, 2, 3
  ● All services deployed zone-redundant
  ● Active production workloads
  ● SQL Hyperscale: Zone-redundant replicas
  ● Cosmos DB: Multi-AZ within West Europe
  ● Storage: Zone-Redundant Storage (ZRS)
       │
       │ Async geo-replication
       │ (EU data ONLY; no non-EU replication)
       ▼
EU DR (North Europe — Dublin)
  ● All services deployed in warm-standby
  ● SQL Hyperscale geo-secondary (read-only)
  ● Cosmos DB passive replica (West Europe write region)
  ● Storage: Geo-Zone-Redundant (GZRS) — within EU only
  ● Container Apps: scaled to 0 (activates in 5 minutes)
  ● APIM: secondary gateway (traffic manager failover)
  ● ExpressRoute: separate circuit to on-premise DR site
  ● RTO: 2 hours | RPO: 5 minutes (Tier 0/1 systems)

FAILOVER TRIGGER (EU):
  Automatic: Azure Traffic Manager health probe failure (60s)
             → DNS failover to North Europe
  Manual: CISO/CTO dual-authorization required for planned failover
  Test: Quarterly DR test (see testing schedule below)

US COMPLIANCE BOUNDARY (Symmetric architecture)
────────────────────────────────────────────────────────────────
US PRIMARY (East US 2 — Virginia)
  ● Identical zone-redundant configuration
       │ Async geo-replication within US only
       ▼
US DR (West US 2 — Seattle)
  ● Symmetric warm-standby configuration
  ● RTO: 2 hours | RPO: 5 minutes (Tier 0/1 systems)

CROSS-BOUNDARY RULE: There is NO cross-boundary failover.
If EU infrastructure fails catastrophically:
  ● EU customers experience degraded/unavailable service
  ● EU data is NEVER served from US infrastructure
  ● This is a contractual and regulatory requirement, not a preference
══════════════════════════════════════════════════════════════════
```

### 11.2 Recovery Tiers and Objectives

Consistent with legacy assessment classification:

| Tier | Systems | RPO | RTO | DR Strategy |
|------|---------|-----|-----|-------------|
| **T0 — Critical** | APIM, Entitlement Service, Auth (SYS-07, SYS-11, SYS-20) | 0 min (active-active) | < 5 min | Zone-redundant active-active; no failover needed |
| **T1 — High** | Data API, Event Hubs, SQL Hyperscale (SYS-02, SYS-03) | 5 min | 30 min | Zone-redundant primary; geo-secondary warm standby |
| **T2 — Standard** | Reporting, Portal, Billing (SYS-09, SYS-10, SYS-13) | 1 hour | 4 hours | Zone-redundant primary; DR region cold standby |
| **T3 — Low** | Internal BI, monitoring (SYS-17, SYS-16) | 24 hours | 24 hours | Backup restore from WORM archive |
| **Legacy (on-prem)** | SYS-01, SYS-06, SYS-15 | Per existing contracts | Per existing contracts | Existing on-prem DR (unmodified until migrated) |

### 11.3 DR Testing Schedule

| Test Type | Cadence | Scope | Evidence Required |
|-----------|---------|-------|------------------|
| Failover simulation | Quarterly | T0/T1 systems (no actual failover) | Test results doc + sign-off |
| Full DR exercise | Annually | Complete failover to DR region | Documented RTO/RPO achieved |
| Data restoration test | Quarterly | Random sample from WORM archive | Hash verification of restored data |
| Backup integrity check | Weekly | All backup sets | Automated checksum report |
| Regulatory response test | Annually | Simulate 72-hour log production request | Timed drill + report to CISO |

---

## 12. Scalability and Resilience Patterns

### 12.1 Auto-Scaling Architecture

```
SCALING STRATEGY BY TIER
══════════════════════════════════════════════════════════════════
TIER: EXTERNAL ENTRY
  Azure Front Door   → Global, inherently elastic
  Azure APIM         → Premium tier; 4 units baseline → 10 max
                        Scale trigger: >70% capacity OR >500ms latency
  App Gateway        → Autoscale 2–20 instances

TIER: APPLICATION
  Container Apps     → Min: 2 replicas per service
                        Max: 50 replicas per service
                        Scale trigger: CPU >60% OR queue depth >1000
                        Scale-to-zero: DISABLED for T0/T1 services
                                       ENABLED for batch services
  Azure Functions    → Consumption plan for event-driven (auto-scale)
                        Premium plan for VNet-integrated (pre-warmed)

TIER: MESSAGING
  Azure Event Hubs   → Premium: 4 PUs baseline → 10 max
                        Throughput Units scale with partition count
                        Capture: enabled (WORM compliance)
  Service Bus        → Premium: 1 Messaging Unit baseline → 4 max
                        Scale trigger: >70% namespace throughput

TIER: DATA
  Azure SQL          → Hyperscale: auto-scale vCores 8–32
  Hyperscale         → Read replicas: 0–4 (scale with read demand)
                        Storage: auto-scale to 100TB (no downtime)
  Cosmos DB          → Autoscale throughput: 400–40,000 RU/s
  Redis Cache        → Standard C3 baseline → C6 max (manual scale)
                        Sentinel mode: 3 nodes (automatic failover)
══════════════════════════════════════════════════════════════════
```

### 12.2 Resilience Patterns

Every service in the Application Zone must implement these resilience patterns. Enforced via shared libraries (NuGet/npm packages maintained by Platform Engineering):

| Pattern | Implementation | Applies To |
|---------|---------------|-----------|
| **Retry with exponential backoff** | Polly (.NET) / custom retry (Node.js) | All outbound calls (DB, external APIs, Key Vault) |
| **Circuit breaker** | Polly CircuitBreaker | All synchronous service-to-service calls |
| **Bulkhead isolation** | Separate thread pools per dependency | High-throughput data pipeline services |
| **Timeout** | 5s default; 30s max (configurable) | All external calls |
| **Health checks** | `/health/live` (liveness) + `/health/ready` (readiness) | All Container Apps |
| **Graceful degradation** | Serve cached or degraded response | Customer-facing APIs (market data) |
| **Idempotency** | Idempotency keys on all mutating operations | Event-driven message processors |
| **Saga pattern** | Choreography-based sagas via Event Hubs | Multi-step data pipeline operations |

### 12.3 Performance Targets

| Endpoint | p50 Latency | p95 Latency | p99 Latency | Throughput |
|----------|------------|------------|------------|-----------|
| Data API (cached) | 15ms | 45ms | 80ms | 10,000 rps per region |
| Data API (uncached) | 80ms | 180ms | 350ms | 2,000 rps per region |
| Real-time feed delivery | < 50ms | < 100ms | < 200ms | 500,000 events/sec |
| Customer portal | 200ms | 500ms | 1,000ms | 5,000 concurrent users |
| Rights request API | 500ms | 2,000ms | 5,000ms | 10 rps |

---

## 13. Key Architecture Decisions

### ADR-001: Azure over Multi-Cloud

**Decision:** Azure-only (no AWS or GCP) for all cloud workloads.
**Rationale:** EU data residency guarantees in writing; Entra ID integration eliminates a separate IdP; Microsoft's FedRAMP authorization covers US federal-adjacent customers; single cloud reduces security perimeter complexity for SOC 2 audit.
**Trade-off accepted:** Vendor lock-in; no multi-cloud redundancy. Mitigated by containerization (portable workloads) and open API standards.

---

### ADR-002: No VNet Peering Across Compliance Boundary

**Decision:** EU and US regional stacks have zero network connectivity between them.
**Rationale:** GDPR Article 46 transfer safeguards require that EU personal data not transit US infrastructure. Architecture-level enforcement is more defensible to regulators than policy-level enforcement — policy can be misconfigured; architecture cannot be accidentally bypassed.
**Trade-off accepted:** Cannot use a single global APIM instance. Each compliance region runs its own full stack (increased cost ~$180K/year vs. shared global services).

---

### ADR-003: Customer-Managed Keys in HSM-Backed Key Vault

**Decision:** All regulated data encrypted with customer-managed keys (CMK) in Azure Key Vault Premium (HSM-backed).
**Rationale:** GDPR Art. 32 requires appropriate technical measures proportionate to risk. For a financial data platform, vendor-managed keys are insufficient for enterprise customer data — customers expect the ability to revoke access by revoking keys. CMK enables cryptographic erasure as a GDPR Art. 17 compliance mechanism for immutable storage.
**Trade-off accepted:** Key rotation complexity; Key Vault availability becomes critical path for all data access. Mitigated by Key Vault geo-redundancy within compliance boundary.

---

### ADR-004: ExpressRoute over VPN for Hybrid Connectivity

**Decision:** All on-premise to cloud connectivity via Azure ExpressRoute (dedicated circuits), not site-to-site VPN.
**Rationale:** Financial data platform with SLA commitments requires dedicated, predictable bandwidth. VPN over internet cannot guarantee latency for real-time market data feeds. ExpressRoute provides SLA-backed connectivity (99.95%) and MACsec Layer 2 encryption. SOC 2 auditors expect dedicated circuits for financial data.
**Trade-off accepted:** Higher cost (~$2,400/month per circuit vs. ~$200/month VPN) and longer provisioning time (4–8 weeks). Justified by SLA requirements and security posture.

---

### ADR-005: Hub-and-Spoke over Flat Network

**Decision:** Hub-and-spoke VNet topology with Azure Firewall Premium in hub for all inter-spoke traffic.
**Rationale:** Flat networks cannot enforce east-west traffic policies — a compromised service could reach any other service. Hub-and-spoke with centralized firewall enables microsegmentation, IDPS on lateral movement, and a single point of TLS inspection. This directly satisfies SOC 2 CC6.6 (restrict logical access over infrastructure).
**Trade-off accepted:** Additional latency (~1ms) for inter-spoke traffic via firewall. Acceptable for all non-real-time paths.

---

### ADR-006: Sentinel as Unified SIEM (EU and US Separate Workspaces)

**Decision:** Microsoft Sentinel as primary SIEM, with jurisdictionally separate Log Analytics Workspaces per compliance boundary.
**Rationale:** Single SIEM vendor reduces alert correlation complexity. Sentinel's native integration with Azure services (Key Vault, APIM, Entra ID) eliminates custom connector development. Separate workspaces enforce data residency on log data itself — EU access logs cannot be stored in US Sentinel workspace.
**Trade-off accepted:** No cross-boundary log correlation in real time. CISO dashboard aggregates alert metadata (not log content) for global visibility. Acceptable — an EU GDPR breach is investigated in EU Sentinel; a US incident in US Sentinel.

---

### ADR-007: API-First Legacy Integration (No Direct DB Access from Cloud)

**Decision:** No cloud service may query an on-premise database directly via ExpressRoute. All legacy system access is mediated by an API adapter or event bridge.
**Rationale:** Direct DB access from cloud creates an auditing blind spot (DB audit logs are on-prem; access from cloud is visible only in on-prem logs, not cloud Sentinel). API adapters create a single audit point, enable circuit breaking, and allow the legacy system to be replaced transparently. Direct DB access from cloud also risks compliance violation if an EU data query is accidentally routed through a US cloud service.
**Trade-off accepted:** API adapter adds ~5-10ms latency per call. Acceptable for all non-real-time integration paths.

---

## 14. Architecture Compliance Controls Summary

### 14.1 GDPR Controls Mapping

| GDPR Article | Control | Architecture Component |
|-------------|---------|----------------------|
| Art. 5 (Principles) | Purpose tags on all data flows | Data classification labels on Azure resources; Purview policies |
| Art. 17 (Erasure) | Cryptographic erasure + propagation | CMK rotation = erasure; Erasure Registry in Cosmos DB |
| Art. 25 (Privacy by Design) | No direct data exposure; minimal fields in responses | APIM response transformation; field-level authorization in DAL |
| Art. 28 (DPA) | Sub-processor controls | Azure DPA (Microsoft Controller/Processor Agreement); contractual |
| Art. 32 (Security) | Encryption + access controls | CMK + mTLS + Zero-trust (documented in Section 9) |
| Art. 33/34 (Breach Notification) | 72-hour detection and notification | Sentinel P0 alert → CISO 15-min SLA (Section 10.2) |
| Art. 46 (Cross-border transfers) | No EU→US data path | No VNet peering; Azure Policy blocks cross-boundary replication |

### 14.2 SOC 2 Controls Mapping

| TSC Control | Architecture Component | Evidence |
|------------|----------------------|---------|
| CC6.1 (Logical access) | Entra ID + MFA + Conditional Access | Entra ID sign-in logs in Sentinel |
| CC6.3 (Remove access) | PIM time-bound + automated de-provisioning | PIM audit logs; HR system integration |
| CC6.6 (Infrastructure access) | No standing privileged access; Bastion only | PIM elevation logs; Bastion session records |
| CC6.7 (Confidential transmission) | TLS 1.3 everywhere; ExpressRoute MACsec | Certificate manager; Firewall logs |
| CC7.2 (Monitor components) | Azure Monitor + Sentinel full coverage | Log Analytics workspace; alert history |
| CC7.4 (Incident response) | Sentinel SOAR playbooks; defined IR procedure | Incident tickets; postmortem records |
| CC8.1 (Change management) | GitHub Actions CI/CD; PR approval required | Git history; PR approval records |
| A1.1 (Availability) | Zone-redundant; auto-scaling; DR architecture | Azure SLA documentation; DR test records |
| C1.1 (Confidential data) | Data classification; CMK; private endpoints | Purview scan results; Key Vault access logs |
| PI1.1 (Processing integrity) | Data quality engine; lineage tracking; checksums | Quality engine metrics; lineage hash logs |

---

## 15. Implementation Sequence

Aligned with migration phases from `chamath-viduranga-month2-tech-maturity-assessment.md`:

```
CLOUD ARCHITECTURE DEPLOYMENT SEQUENCE
════════════════════════════════════════════════════════

PHASE 0 — Infrastructure Foundation (Q3–Q4 2026)
────────────────────────────────────────────────
Week 1–4:   Azure subscriptions provisioned (EU + US)
            Management groups + Azure Policy assignments
            Hub VNets deployed (EU + US)
            ExpressRoute circuits ordered (8-week lead time)

Week 5–8:   Spoke VNets deployed + peered to hub
            Azure Firewall Premium deployed (EU + US hub)
            Private DNS zones configured
            Azure Bastion deployed
            Key Vault HSM (EU + US) provisioned

Week 9–12:  Entra ID Connect deployed (on-prem AD sync)
            Conditional Access policies enforced
            PIM configured for all privileged roles
            Sentinel workspaces deployed (EU + US)
            Azure Policy compliance baseline established

Week 13–16: ExpressRoute circuits active
            APIM façade deployed (EU external gateway)
            Log Analytics agents deployed on all on-prem servers
            GRC platform (Drata) connected to Azure + GitHub

PHASE 1 — Workload Migration (Q1–Q2 2027)
──────────────────────────────────────────
Follows chamath-viduranga-month2-tech-maturity-assessment.md Phase 1 sequence.
Each system deployment uses Infrastructure-as-Code (Bicep)
committed to GitHub, deployed via GitHub Actions.

PHASE 2+ — Per chamath-viduranga-month2-tech-maturity-assessment.md roadmap
════════════════════════════════════════════════════
```

---

*This architecture document is a living reference. Every significant deviation from this design must be captured as an Architecture Decision Record (ADR). Architecture reviews are required at the start of each migration phase, before Phase 0 go-live, and annually thereafter as part of the SOC 2 control review cycle.*


---

# Part II — Multi-Region Deployment Architecture

*Region topology and deployment design layered on the compliant-cloud foundation above.*

# Multi-Region Deployment Architecture
## DataVault Financial Services — Compliant Global Deployment Design
**Document Type:** Enterprise Architecture — Multi-Region Deployment
**Author:** Senior Enterprise Cloud and Compliance Architect
**Date:** 2026-04-20
**Status:** Final v1.0
**Related:** `docs/chamath-viduranga-month2-multi-cloud-architecture.md` · `docs/chamath-viduranga-month2-cloud-migration-roadmap.md` · `docs/chamath-viduranga-month2-compliance-requirements.md`

---

## 1. Architecture Overview and Strategic Context

This document defines the multi-region deployment architecture for DataVault Financial Services on Microsoft Azure. It specifies precisely how the platform is distributed across geographic regions, how compliance boundaries are enforced between those regions, and how the system achieves the required latency, availability, and disaster recovery targets while never allowing EU personal data to reach US infrastructure or vice versa.

**Four-region topology:**

| Region Role | Azure Region | Location | Compliance Boundary |
|-------------|-------------|----------|-------------------|
| **EU Primary** | Germany West Central | Frankfurt, DE | EU / GDPR |
| **EU DR** | North Europe | Dublin, IE | EU / GDPR |
| **US Primary** | East US 2 | Virginia, USA | US / CCPA |
| **US DR** | West US 2 | Seattle, USA | US / CCPA |

**Fundamental architecture constraint:** The EU and US compliance boundaries are **architecturally isolated** — no Azure VNet peering, no data replication, no service bus routing, and no network path of any kind connects EU and US deployments. An EU customer's data cannot physically reach a US Azure data center. This is enforced at the network layer, not through policy or monitoring.

---

## 2. Region Selection Rationale

### 2.1 EU Primary — Germany West Central (Frankfurt)

**Selected over West Europe (Amsterdam) and North Europe (Dublin) for the following reasons:**

```
REGION SELECTION ANALYSIS — EU PRIMARY
════════════════════════════════════════════════════════════════════
                    Frankfurt     Amsterdam    Dublin
                   (Germany WC)  (West Europe) (North Europe)
────────────────────────────────────────────────────────────────────
Availability Zones      3             3             3
Service count (GA)     190+          200+          185+
Financial hub proximity ████████████  ████████     ██████
BaFin alignment        ████████████  ██           ██
Network latency to:
  London               12ms          9ms           14ms
  Paris                8ms           12ms          18ms
  Amsterdam            7ms           0ms           13ms
  Zurich               9ms           11ms          22ms
  Milan                16ms          14ms          28ms
  Warsaw               14ms          18ms          24ms
German data sovereignty ████████████  ██           ██
Enterprise customer
  concentration         █████████    ███████       ████
Azure compliance docs   ████████████  ████████     ████████
════════════════════════════════════════════════════════════════════
SELECTED: Germany West Central (Frankfurt)
```

**Rationale:**

1. **Financial services customer concentration:** Frankfurt is the financial capital of the EU — home to Deutsche Bank, Commerzbank, DWS, Union Investment, and the European Central Bank. DataVault's enterprise customers are disproportionately Frankfurt-adjacent, making local region hosting critical for sub-100ms API latency.

2. **BaFin regulatory alignment:** Germany's Federal Financial Supervisory Authority (BaFin) has published specific Circular 10/2017 (BA) on cloud outsourcing requirements for financial institutions. Hosting in Germany West Central enables DataVault to provide enterprise customers with documentation of in-country processing — materially simplifying Tier 1 German bank vendor approval processes that require BaFin-compliant cloud usage.

3. **German Data Sovereignty:** Germany has the strongest national data sovereignty expectations in the EU. Several prospective DataVault enterprise customers require "German data stays in Germany" as a contractual term. Germany West Central satisfies this; Amsterdam and Dublin do not.

4. **Competitive differentiation:** A Frankfurt-primary deployment is a sales advantage in EU enterprise deals — "your data is hosted in Frankfurt" is a more compelling compliance narrative than "your data is hosted in Amsterdam or Ireland."

**West Europe (Amsterdam) as secondary EU option:** Considered and rejected for primary role because BaFin customers explicitly require German processing. However, Amsterdam may serve as a future third EU region for horizontal scale if EU customer base grows beyond Frankfurt capacity.

---

### 2.2 EU Disaster Recovery — North Europe (Dublin, Ireland)

**Selected for:**
- Geographic and infrastructure diversity from Frankfurt (separate fiber paths, separate power grids)
- Three availability zones (independent DR within Ireland)
- Same Azure compliance boundary as Germany West Central (both EEA)
- Network latency Frankfurt → Dublin: ~22ms (acceptable for async geo-replication)
- MiFID II — Ireland is the primary MiFID II hub post-Brexit; many London-based financial firms re-domiciled to Dublin

**GDPR note:** Post-Brexit, UK is no longer EEA. North Europe (Dublin, IE) is the correct EU DR choice — not UK South (London).

---

### 2.3 US Primary — East US 2 (Virginia)

**Selected for:**
- Largest US Azure region by service count and infrastructure capacity
- Lowest latency to US East Coast financial center (New York: ~10ms, Boston: ~15ms)
- US East Coast hosts the majority of US financial services firms (NYSE, NASDAQ, hedge fund concentrations in NYC/CT)
- ExpressRoute connectivity: East Coast financial data centers commonly offer direct Azure ExpressRoute (Equinix NY4, NY5 co-location with Azure cross-connect)
- FedRAMP High authorized — enables federal-adjacent customer servicing

---

### 2.4 US Disaster Recovery — West US 2 (Seattle)

**Selected for:**
- Maximum geographic diversity from Virginia (3,000+ miles)
- Three availability zones
- Good latency to US West Coast customers (San Francisco: ~10ms, Los Angeles: ~15ms)
- Complete infrastructure independence from East US 2

---

## 3. Global Network Architecture

### 3.1 Top-Level Topology

```
═══════════════════════════════════════════════════════════════════════════════
                    DATAVAULT — GLOBAL NETWORK ARCHITECTURE
═══════════════════════════════════════════════════════════════════════════════

                              INTERNET
                                 │
                    ┌────────────▼─────────────┐
                    │    Azure Front Door       │
                    │    Global Anycast POP     │
                    │    WAF (OWASP 3.2)        │
                    │    DDoS Standard          │
                    │    Geo-routing rules      │
                    │    TLS 1.3 termination    │
                    └────┬─────────────┬────────┘
                         │             │
          EU origin      │             │     US origin
          (geo IP match) │             │     (geo IP match)
                         │             │
    ┌────────────────────┘             └──────────────────────┐
    │                                                          │
    ▼                                                          ▼
╔══════════════════════════════╗    ╔═══════════════════════════════════╗
║  EU COMPLIANCE BOUNDARY      ║    ║  US COMPLIANCE BOUNDARY           ║
║  ══════════════════════════  ║    ║  ═════════════════════════════    ║
║                              ║    ║                                   ║
║  ┌──────────────────────┐   ║    ║  ┌──────────────────────────┐    ║
║  │  Germany West Central │   ║    ║  │  East US 2 (Virginia)    │    ║
║  │  (Frankfurt) PRIMARY  │   ║    ║  │  PRIMARY                 │    ║
║  │                       │   ║    ║  │                          │    ║
║  │  Zone 1  Zone 2  Zn3  │   ║    ║  │  Zone 1  Zone 2  Zn3    │    ║
║  │  ──────  ──────  ───  │   ║    ║  │  ──────  ──────  ───     │    ║
║  │  AZ-1    AZ-2    AZ-3 │   ║    ║  │  AZ-1    AZ-2    AZ-3   │    ║
║  └──────────┬────────────┘   ║    ║  └──────────┬───────────────┘    ║
║             │                ║    ║             │                    ║
║     Async geo-replication    ║    ║     Async geo-replication        ║
║     (EU ONLY — within        ║    ║     (US ONLY — within            ║
║      GDPR boundary)          ║    ║      CCPA boundary)              ║
║             │                ║    ║             │                    ║
║  ┌──────────▼────────────┐   ║    ║  ┌──────────▼───────────────┐    ║
║  │  North Europe         │   ║    ║  │  West US 2 (Seattle)     │    ║
║  │  (Dublin) DR          │   ║    ║  │  DR                      │    ║
║  │  HOT STANDBY          │   ║    ║  │  HOT STANDBY             │    ║
║  └───────────────────────┘   ║    ║  └──────────────────────────┘    ║
║                              ║    ║                                   ║
╠══════════════════════════════╣    ╠═══════════════════════════════════╣
║  ON-PREMISE HYBRID           ║    ║  ON-PREMISE HYBRID                ║
║  ExpressRoute (Frankfurt     ║    ║  ExpressRoute (Virginia            ║
║  co-location, 2×2Gbps)       ║    ║  Equinix, 2×2Gbps)               ║
╚══════════════════════════════╝    ╚═══════════════════════════════════╝

CROSS-BOUNDARY RULE:
  ✗  No VNet peering EU ↔ US
  ✗  No database replication EU ↔ US
  ✗  No service bus routing EU ↔ US
  ✗  No DNS resolution EU → US (or vice versa) for data services
  ✓  Azure Front Door (routing metadata only; no regulated data)
  ✓  Entra ID (identity tokens only; no customer data)
═══════════════════════════════════════════════════════════════════════════════
```

---

### 3.2 EU Region Detail — Germany West Central (Primary)

```
EU PRIMARY — GERMANY WEST CENTRAL — DETAILED NETWORK
═══════════════════════════════════════════════════════════════════════

AVAILABILITY ZONE DISTRIBUTION
──────────────────────────────────────────────────────────────────
        AZ-1 (Fault Domain A)     AZ-2 (FD B)      AZ-3 (FD C)
        ─────────────────────     ───────────       ───────────
APIM    2 units                   2 units           -
ContAp  Min 2 replicas            Min 2 replicas    Min 1 replica
SQL HS  Primary + 1 HA replica    1 HA replica      1 HA replica
CosmDB  Multi-AZ write (primary)  Replica           Replica
Redis   Primary                   Replica           -
EVHub   3 brokers (1 per AZ)      -                 -
─────────────────────────────────────────────────────────────────
All services are zone-redundant.  A single AZ failure causes
zero service interruption. SLA: 99.99% for zone-redundant config.

VNet STRUCTURE — EU PRIMARY  (Address Space: 10.10.0.0/16)
──────────────────────────────────────────────────────────────────
HUB VNet: 10.10.0.0/20
  ├─ AzureFirewallSubnet:      10.10.1.0/26  (Azure Firewall Premium)
  ├─ GatewaySubnet:            10.10.2.0/27  (ExpressRoute Gateway UltraPerf)
  ├─ AzureBastionSubnet:       10.10.3.0/27  (Azure Bastion Standard)
  ├─ PrivateDNSResolverInbound:10.10.4.0/28  (DNS Resolver)
  └─ PrivateDNSResolverOutbound:10.10.4.16/28

SPOKE-1: DMZ / Perimeter (10.10.10.0/24)
  ├─ apim-external:            10.10.10.0/27  (APIM External — customer-facing)
  ├─ apim-internal:            10.10.10.32/27 (APIM Internal — on-prem integration)
  ├─ appgw-waf:                10.10.10.64/27 (App Gateway v2 — WAF)
  └─ private-endpoints-dmz:   10.10.10.96/27

SPOKE-2: Application (10.10.20.0/22)
  ├─ container-apps-env:       10.10.20.0/23  (Container Apps delegated subnet)
  ├─ messaging:                10.10.22.0/24  (Event Hubs + Service Bus + Redis)
  └─ private-endpoints-app:   10.10.23.0/24

SPOKE-3: Data (10.10.30.0/20)
  ├─ sql-primary:              10.10.30.0/24  (Azure SQL Hyperscale + private endpoint)
  ├─ cosmos-db:                10.10.31.0/24  (Cosmos DB + private endpoint)
  ├─ storage-primary:          10.10.32.0/24  (Blob Storage WORM + private endpoint)
  └─ private-endpoints-data:  10.10.33.0/24

SPOKE-4: Management (10.10.40.0/24)
  ├─ key-vault:                10.10.40.0/27  (Key Vault HSM)
  ├─ monitoring:               10.10.40.32/27 (Sentinel + Log Analytics)
  └─ policy-automation:        10.10.40.64/27 (GitHub runners + Automation)
═══════════════════════════════════════════════════════════════════════
```

---

### 3.3 EU DR Region — North Europe (Dublin) — Hot Standby

```
EU DR — NORTH EUROPE — CONFIGURATION
═══════════════════════════════════════════════════════════════════════

ADDRESS SPACE: 10.11.0.0/16 (identical subnet layout, different range)

STANDBY CONFIGURATION (Active-Passive within EU boundary):
──────────────────────────────────────────────────────────────────
Service         Primary State           DR State (normal)
──────────────  ──────────────────────  ──────────────────────────
APIM            Active, serving traffic Idle (0 traffic; warmed)
Container Apps  Active, autoscaling     Min 1 replica (scale up on failover)
Azure SQL HS    Read-write primary      Read-only geo-secondary
Cosmos DB       Write region (FRA)      Read replica (DUB)
Redis           Primary                 Passive replica
Event Hubs      Active producing        Geo-DR pair (metadata only)
Key Vault       Active                  Active (separate DR key vault)
Sentinel        Active (EU workspace)   Not replicated — separate instance

DNS state during normal operation:
  api.eu.datavault.com → Frankfurt APIM (via Traffic Manager / Front Door)
  api.eu.datavault.com → Dublin APIM (health probe; not serving traffic)
──────────────────────────────────────────────────────────────────
FAILOVER state (Frankfurt unavailable):
  Traffic Manager health probe detects Frankfurt APIM failure (3 × 30s = 90s)
  DNS TTL: 60 seconds → total failover detection: ~2.5 minutes
  Container Apps Dublin: scales from 1 → target replicas (90 seconds)
  SQL Hyperscale Dublin: read-only replica promoted to read-write (< 30s)
  Cosmos DB Dublin: becomes write region (< 30s, automatic)
  RTO: < 5 minutes from Frankfurt failure to Dublin serving traffic  ✓
  RPO: < 5 minutes (Cosmos DB replication lag < 5s; SQL HS redo log lag)
═══════════════════════════════════════════════════════════════════════
```

---

### 3.4 US Regions (East US 2 + West US 2) — Symmetric Architecture

```
US TOPOLOGY — SYMMETRIC TO EU (different addresses, identical design)
═══════════════════════════════════════════════════════════════════════
US PRIMARY  — East US 2  — 10.20.0.0/16
US DR       — West US 2  — 10.21.0.0/16

Identical hub-and-spoke layout with US-specific configurations:
  ● CCPA compliance labels (replacing GDPR labels)
  ● FedRAMP-aligned service configurations for federal-adjacent customers
  ● Key Vault: US keys only (separate from EU key vault; never replicated)
  ● Sentinel: US workspace (separate from EU workspace)
  ● ExpressRoute: Equinix NY4/NY5 cross-connect (East Coast financial co-location)

US REGULATORY ADDENDUM:
  CCPA Sensitive PI flag enforced at data layer (application + DB column level)
  FedRAMP documentation maintained for federal-adjacent customers
  FINRA data retention requirements enforced at storage tier
  SOC 2 controls implemented identically to EU (same GRC platform, separate evidence)
═══════════════════════════════════════════════════════════════════════
```

---

## 4. Compliance Boundary Architecture

### 4.1 Hard Boundary Enforcement Layers

The EU/US compliance boundary is enforced at five independent layers. Breach of any single layer does not compromise compliance — all five must fail simultaneously for a data residency violation to occur.

```
COMPLIANCE BOUNDARY — 5-LAYER ENFORCEMENT MODEL
═══════════════════════════════════════════════════════════════════════

LAYER 1: AZURE SUBSCRIPTION ISOLATION
──────────────────────────────────────
EU workloads: Azure Subscription "datavault-eu-prod"
US workloads: Azure Subscription "datavault-us-prod"
  → Separate subscriptions cannot VNet peer without explicit approval
  → Separate billing = financial audit trail of EU vs. US spend
  → Management Group policies inherited per subscription

LAYER 2: AZURE POLICY — RESOURCE CREATION DENIAL
──────────────────────────────────────────────────
EU Subscription Policy Set "EU-DataResidency-Deny":
  DENY: Create storage account outside: germanywestcentral, northeurope
  DENY: Create SQL database outside: germanywestcentral, northeurope
  DENY: Create VNet peering to subscription: datavault-us-prod
  DENY: Create Cosmos DB replication to non-EU regions
  DENY: Create Event Hub namespace outside EU regions
  DENY: Create Key Vault outside EU regions
  DENY: Resource Move to different subscription
  AUDIT: Any new role assignment at subscription scope
  Evaluation: Every 4 hours; non-compliant resources: auto-remediation alert

LAYER 3: NETWORK — NO PHYSICAL PATH
─────────────────────────────────────
  No VNet peering between EU and US subscriptions (Policy enforced)
  No VPN gateway connecting EU and US VNets
  ExpressRoute Global Reach: DISABLED (prevents on-prem transit between EU/US)
  BGP advertising: EU routes never advertised to US ExpressRoute circuits
  Azure Firewall: Default-deny outbound; no rule allows EU → US traffic

LAYER 4: APPLICATION — DATA JURISDICTION TAGGING
─────────────────────────────────────────────────
  All data records tagged with jurisdiction at write time
  Application layer rejects cross-jurisdiction writes at API level
  Entitlement service enforces jurisdiction in every authorization check
  Data Access Layer: Jurisdiction parameter is required; null = reject request

LAYER 5: MONITORING — REAL-TIME DRIFT DETECTION
─────────────────────────────────────────────────
  Azure Defender for Cloud: CSPM enabled; compliance score tracked
  Nightly Azure Policy compliance scan: any new resource outside approved regions → P1 alert
  Sentinel analytics rule: any EU→US network flow (should be impossible) → P0 alert
  Microsoft Purview: data classification scan; flags PII in wrong jurisdiction
  Weekly CISO compliance report: automated from Defender for Cloud
═══════════════════════════════════════════════════════════════════════
```

### 4.2 Data Classification and Jurisdiction Assignment

```
DATA CLASSIFICATION → JURISDICTION ASSIGNMENT MATRIX
═══════════════════════════════════════════════════════════════════════
                          EU          US       Global Services
                        (GDPR)      (CCPA)    (No regulated data)
───────────────────────────────────────────────────────────────────────
EU customer personal    EU only        ✗           ✗
  data (GDPR Art. 4)
US consumer personal       ✗        US only        ✗
  data (CCPA § 1798.140)
EU customer financial   EU only        ✗           ✗
  data (contractual)
US customer financial      ✗        US only        ✗
  data (contractual)
Anonymous market data   EU copy     US copy     ✓ (routing metadata)
  (no PII linkage)
Encryption keys         EU KV only  US KV only      ✗
Audit logs (GDPR data)  EU Sentinel    ✗           ✗
Audit logs (US data)       ✗       US Sentinel      ✗
Service configuration      ✗          ✗         ✓ (APIM config,
  (no data content)                                DNS, Front Door)
Identity tokens            ✗          ✗         ✓ (Entra ID JWT;
  (no data payload)                                no data content)
API call metadata          ✗          ✗         ✓ (Front Door logs;
  (routing only)                                   no request bodies)
═══════════════════════════════════════════════════════════════════════
ENFORCEMENT: Azure Purview data maps track PII field locations.
Automated scan runs nightly and alerts on any PII field found
in a resource outside its designated jurisdiction.
═══════════════════════════════════════════════════════════════════════
```

---

## 5. Active-Active vs. Active-Passive Design Analysis

### 5.1 Decision Framework

```
TOPOLOGY DECISION MATRIX
══════════════════════════════════════════════════════════════════

DIMENSION              ACTIVE-ACTIVE    ACTIVE-PASSIVE    SELECTED
───────────────────────────────────────────────────────────────────
Write consistency      Complex         Guaranteed         A-P ✓
Conflict resolution    Required        Not required       A-P ✓
Cost                   2× steady state ~1.3× (warm DR)    A-P ✓
Complexity             High            Moderate           A-P ✓
RTO target (< 5 min)   < 1 min         2-4 min            Both ✓
RPO                    ~0 seconds      < 5 minutes        Both ✓
Compliance boundary    Complex         Simple             A-P ✓
Financial data safety  Risk of split-  Guaranteed         A-P ✓
                       brain writes    consistency
──────────────────────────────────────────────────────────────────
WITHIN EU BOUNDARY:   Active-Passive  (Frankfurt Primary, Dublin DR)
WITHIN US BOUNDARY:   Active-Passive  (East US 2 Primary, West US 2 DR)
ACROSS EU/US:         Independent stacks (not A-A or A-P; no relationship)
══════════════════════════════════════════════════════════════════
```

**Why not Active-Active within compliance boundaries:**

1. **Financial data consistency:** Market data and entitlement records require strong consistency. Active-active with two write regions creates partition tolerance scenarios where writes to Frankfurt and Dublin could conflict — creating split-brain conditions in financial data that are technically recoverable but regulatory exposures.

2. **Cosmos DB single-write-region:** Azure Cosmos DB's multi-region configuration supports one write region per operational period. Multi-region write mode (true active-active) introduces eventual consistency model — unacceptable for entitlement enforcement where stale data means unauthorized data access.

3. **Cost:** Active-active requires both regions to run at full production capacity simultaneously. Active-passive (warm standby, scale-to-zero for Container Apps) runs the DR region at ~30% of primary cost during normal operation — saving approximately $420K/year per compliance boundary.

4. **Failover complexity:** Active-active requires distributed transaction coordination. For a 30-month migration program with 80 engineers, the operational complexity is disproportionate to the RTO improvement over warm-standby (~90 seconds vs. ~240 seconds).

**Active-active exception — stateless tier:**
Azure APIM and Azure Front Door are effectively active-active globally. APIM runs in both EU regions simultaneously (Frankfurt and Dublin) but both instances serve read-only routing and authentication operations — no data persistence. The Container Apps tier runs in active-passive mode at the application layer.

---

## 6. Traffic Routing and Geo-Routing Architecture

### 6.1 Global Traffic Management

```
TRAFFIC ROUTING ARCHITECTURE
═══════════════════════════════════════════════════════════════════════

LAYER 1: AZURE FRONT DOOR (Global)
──────────────────────────────────
Entry point: api.datavault.com (Anycast)
Geo-routing rules:
  Source country ∈ {DE, FR, NL, AT, BE, IT, ES, PL, SE, ...} → EU origin group
  Source country ∈ {US, CA}                                   → US origin group
  Source country = GB (UK)                                     → EU origin group*
  All other sources                                            → Nearest origin group

  *UK customers: EU deployment used (standard SCCs); UK customers
   have contractual right to EU region; additional IDTA documented

WAF policies:
  Global WAF: OWASP 3.2 + Microsoft Managed Rule Set
  Per-region WAF: Custom rules for financial data platform
  Bot protection: Enabled (blocks known bot signatures)
  Rate limiting: Per-client IP, 1000 req/min default

HEALTH PROBES (per origin):
  Path: /health/ready
  Interval: 30 seconds
  Failure threshold: 3 consecutive failures = origin marked unhealthy
  Sample size: 4 probes evaluated

FAILOVER BEHAVIOR:
  Normal:     EU traffic → Frankfurt APIM (origin group: eu-primary)
  Frankfurt unhealthy:
              EU traffic → Dublin APIM (origin group: eu-failover)
              Failover detection: 3 × 30s = 90 seconds
              DNS TTL: 0s (Front Door handles redirect without DNS change)
  Full EU unavailable:
              EU traffic → 503 with custom EU maintenance page
              EU data NEVER routed to US origin (compliance constraint)

LAYER 2: AZURE API MANAGEMENT (Regional)
──────────────────────────────────────────
EU APIM (Frankfurt):   apim-eu-primary.azure-api.net → customer domain: api.eu.datavault.com
EU APIM DR (Dublin):   apim-eu-dr.azure-api.net      → same customer domain (failover)
US APIM (East US 2):   apim-us-primary.azure-api.net → api.us.datavault.com
US APIM DR (West US 2):apim-us-dr.azure-api.net      → same customer domain (failover)

APIM tiers: Premium (for VNet integration + geo-redundancy)
  EU: 2 units Frankfurt + 2 units Dublin (single premium instance, multi-region)
  US: 2 units East US 2 + 2 units West US 2

LAYER 3: ENTERPRISE CUSTOMER ROUTING (Custom domains)
──────────────────────────────────────────────────────
Each enterprise customer uses:
  api.{customer-name}.datavault.com
    → CNAME → Front Door custom domain endpoint
    → Geo-routed per rules above
    → Customer's contract specifies EU or US data residency
    → Front Door custom header injected: X-DataVault-Jurisdiction: EU|US
    → APIM policy reads header → validates against customer entitlement
═══════════════════════════════════════════════════════════════════════
```

### 6.2 DNS Architecture

```
DNS RESOLUTION FLOW
═══════════════════════════════════════════════════════════════════════

PUBLIC DNS (customer-facing):
  api.datavault.com        → CNAME → datavault.azurefd.net (Front Door)
  api.eu.datavault.com     → CNAME → datavault-eu.azurefd.net
  api.us.datavault.com     → CNAME → datavault-us.azurefd.net
  portal.datavault.com     → CNAME → datavault-portal.azurefd.net
  sftp.eu.datavault.com    → A record → EU Blob SFTP public IP
  sftp.us.datavault.com    → A record → US Blob SFTP public IP

DNS TTL STRATEGY:
  Public DNS TTL: 300 seconds (5 minutes) — normal operation
  Pre-failover TTL: Reduced to 60 seconds 48h before planned maintenance
  Front Door health probe failover: DNS TTL irrelevant (Front Door handles redirect)

PRIVATE DNS (within Azure VNets):
  Zone: privatelink.database.windows.net → EU SQL PE / US SQL PE
  Zone: privatelink.documents.azure.com  → EU Cosmos PE / US Cosmos PE
  Zone: privatelink.blob.core.windows.net → EU Storage PE / US Storage PE
  Zone: privatelink.servicebus.windows.net → EU SB PE / US SB PE
  Zone: privatelink.vaultcore.azure.net  → EU KV PE / US KV PE
  Zone: privatelink.monitor.azure.com    → EU Monitor PE / US Monitor PE

  Private DNS Resolver (in each hub VNet) handles conditional forwarding:
    *.privatelink.* → Internal Azure DNS (168.63.129.16)
    *.datavault-internal.com → On-premise DNS (via ExpressRoute)
    * (default) → Azure Public DNS
═══════════════════════════════════════════════════════════════════════
```

### 6.3 Latency Budget Analysis

To achieve the < 100ms API response time SLA:

```
LATENCY BUDGET — EU PRIMARY (Frankfurt) — Target: < 100ms p95
═══════════════════════════════════════════════════════════════════════
Component                       Budget     Actual p95 (estimated)
──────────────────────────────────────────────────────────────────────
Client → Azure Front Door POP   5ms        3ms  (Front Door has 60+ POPs)
Front Door → Frankfurt APIM     15ms       12ms (Front Door → Azure backbone)
APIM processing (auth, policy)  15ms       10ms (token validation + cache check)
APIM → Container Apps           2ms        1ms  (same VNet; private endpoint)
Container App processing        20ms       15ms (business logic + serialization)
Container App → Data API        2ms        1ms  (same VNet)
Data API → Azure SQL (cached)   5ms        3ms  (Redis cache hit: 0.5ms)
Data API → Azure SQL (DB query) 25ms       20ms (SQL Hyperscale read replica)
Response serialization          5ms        4ms
Container App → APIM → client   5ms        3ms  (return path)
──────────────────────────────────────────────────────────────────────
TOTAL (cache hit path)          74ms       ≈52ms p95 ✓
TOTAL (DB query path)           99ms       ≈72ms p95 ✓
──────────────────────────────────────────────────────────────────────

CACHE STRATEGY (for latency compliance):
  Azure Cache for Redis:
    Market data (prices):     TTL 500ms  (price freshness requirement)
    Reference data (instruments): TTL 300s (changes infrequently)
    Entitlement decisions:    TTL 30s    (subscription status)
    API rate limit counters:  TTL 60s    (sliding window)
  Expected cache hit rate: 85-90% for market data requests
  Sub-cache latency: 0.5ms (Redis in same VNet, private endpoint)

LATENCY BY ENTERPRISE CUSTOMER LOCATION:
  Frankfurt (DE)   → Frankfurt APIM: total ~52ms ✓
  Amsterdam (NL)   → Frankfurt APIM: total ~58ms ✓
  London (UK)      → Frankfurt APIM: total ~62ms ✓
  Paris (FR)       → Frankfurt APIM: total ~60ms ✓
  New York (US)    → East US 2 APIM: total ~55ms ✓
  Chicago (US)     → East US 2 APIM: total ~62ms ✓
═══════════════════════════════════════════════════════════════════════
```

---

## 7. Data Replication Strategy

### 7.1 Replication Architecture by Data Store

```
DATA REPLICATION STRATEGY
═══════════════════════════════════════════════════════════════════════

AZURE SQL HYPERSCALE — Financial time-series data
──────────────────────────────────────────────────
EU PRIMARY (Frankfurt):
  Tier:         Business Critical
  Compute:      8 vCores → auto-scale to 32 vCores
  Storage:      Auto-scale up to 100TB
  Zone config:  Zone-redundant (3 AZ replicas in Frankfurt)
  Replication:  Continuous redo log shipping to Dublin

EU DR (Dublin):
  Type:         Named geo-secondary (readable)
  RPO:          < 5 seconds (continuous redo log)
  Failover:     Manual (CISO + CTO dual authorization) OR
                Automatic via Failover Group (configurable)
  DNS alias:    eu-sql.datavault-internal.com (Traffic Manager updates on failover)

REPLICATION BOUNDARY:
  ✓ Frankfurt → Dublin: Allowed (same EU compliance boundary)
  ✗ Frankfurt → East US 2: DENIED by Azure Policy
  ✗ Dublin → West US 2: DENIED by Azure Policy

US MIRROR: Identical architecture East US 2 → West US 2
──────────────────────────────────────────────────────────────────

AZURE COSMOS DB — Reference data, entitlements, configuration
──────────────────────────────────────────────────────────────
Configuration:
  Consistency:    Session consistency (strong enough for entitlements)
  Write region:   Germany West Central (EU primary)
  Read regions:   North Europe (EU DR), Germany West Central
  Geo-redundancy: EU boundary only (Policy denies US replication)

Failover behavior:
  Automatic failover: Enabled (Cosmos DB manages write region failover)
  Failover priority:  1. Germany West Central, 2. North Europe
  RTO: < 30 seconds (Cosmos DB automatic failover is well under 5 min) ✓

CRITICAL CONFIGURATION:
  Multi-region writes: DISABLED
    Reason: Prevents write conflicts in entitlement data;
            maintains strong consistency guarantee for access control
  Analytical store: DISABLED
    Reason: Analytical store can route data to Azure Synapse Link
            (global service); disabled to prevent potential residency breach
──────────────────────────────────────────────────────────────────

AZURE BLOB STORAGE — Archives, WORM audit logs, large files
──────────────────────────────────────────────────────────────
Configuration:
  Redundancy:      GZRS — Geo-Zone Redundant Storage
                   (ZRS in primary region + GRS to secondary region)
  EU GZRS:         Frankfurt ZRS + auto-geo-replicate to Dublin
  US GZRS:         East US 2 ZRS + auto-geo-replicate to West US 2

WORM audit log storage:
  Immutability policy: Time-based (7 years — SOX + GDPR requirement)
  Lock status: LOCKED (immutability cannot be reduced or removed)
  Geo-replication: Included in GZRS (Dublin copy also WORM)
  Cross-boundary: DISABLED (audit logs stay in jurisdiction)

DR behavior:
  Standard (non-WORM): Fail over to Dublin using Azure Storage Failover
  WORM storage: Read-only access to geo-secondary during primary outage
                (WORM data cannot be written in secondary during primary failure;
                 audit log writes buffered in Event Hub until primary recovers
                 OR primary is declared permanently failed, then secondary promoted)

──────────────────────────────────────────────────────────────────

AZURE EVENT HUBS — Market data streams
──────────────────────────────────────────────────────────────
Configuration:
  Tier:            Premium (private endpoint, dedicated capacity)
  Geo-DR pair:     Frankfurt primary → Dublin secondary
  Geo-DR type:     Metadata-only replication (namespaces/topics mirrored;
                   message content NOT replicated — streams are re-consumed
                   from source on failover)
  Partition count: 32 partitions (supports 32 parallel consumers)

Failover behavior:
  Event Hubs Geo-DR: DNS alias updates to Dublin namespace on failover
  Messages in flight: Up to 5 minutes of in-flight messages may be lost
    → Mitigated by: offset tracking in consumers; replay from source
    → Consumer groups designed for at-least-once delivery with idempotency
  RTO: < 5 minutes ✓ (DNS alias update < 60 seconds after triggered)

MARKET DATA SPECIFIC:
  Co-location feeds (SYS-01) continue publishing to on-premise Kafka
  On-premise Kafka → Azure Event Hubs (via ExpressRoute) continues
  during primary region failure → consumed by Dublin consumers directly
═══════════════════════════════════════════════════════════════════════
```

---

## 8. Failover and Disaster Recovery Design

### 8.1 Failure Scenarios and Response

```
DISASTER RECOVERY SCENARIOS
═══════════════════════════════════════════════════════════════════════

SCENARIO 1: Single Availability Zone Failure (Frankfurt AZ-1)
─────────────────────────────────────────────────────────────────────
Detection:   Automatic (Azure platform)
Response:    Azure zone-redundant services automatically reroute within region
             Container Apps: replicas on AZ-2 and AZ-3 absorb traffic
             SQL Hyperscale: HA replica on AZ-2 or AZ-3 promoted (< 30s)
Customer impact: None (zero-downtime; zone-redundant architecture)
DataVault action: None required; alert generated for awareness
RTO: 0 minutes (automatic, transparent)  ✓

SCENARIO 2: Frankfurt Region Degradation (API latency > 500ms)
─────────────────────────────────────────────────────────────────────
Detection:   Front Door health probe (30s interval × 3 = 90s detection)
             APIM backend health check reporting unhealthy
Response:
  T+0s:   Front Door detects Frankfurt APIM unhealthy
  T+90s:  Frankfurt marked unhealthy; traffic shifted to Dublin APIM
  T+90s:  Container Apps Dublin: auto-scales from 1 → target replicas
  T+120s: Container Apps Dublin: ready to serve traffic
  T+180s: SQL Hyperscale Dublin: promoted from read-only → read-write
           (if Frankfurt SQL is also degraded; otherwise Dublin reads Frankfurt)
  T+240s: All EU traffic served from Dublin
Customer impact: 90-240 second delay; some requests may timeout during failover
RTO: < 5 minutes ✓ (target met)
RPO: < 5 seconds (SQL HS redo log; Cosmos DB auto-failover)

DATAOPS ACTIONS (on-call response):
  → P1 incident raised automatically by Sentinel
  → On-call engineers paged via PagerDuty (< 5 minutes)
  → Failover is automatic; on-call validates and monitors recovery
  → If Frankfurt recovers: traffic shifted back after 15-minute stability window

SCENARIO 3: Complete Frankfurt Region Failure (zone all down)
─────────────────────────────────────────────────────────────────────
Same as Scenario 2 but Dublin becomes active primary for extended period
Additional actions:
  → Cosmos DB automatic failover to Dublin write region (already triggered)
  → Event Hubs Geo-DR alias updated to Dublin namespace (< 60s after trigger)
  → WORM storage: audit log writes resume to Dublin storage account
  → On-premise feed handler (SYS-01): ExpressRoute reconfigured to Dublin
    (this step requires 15-30 minute manual circuit reconfiguration → P1 action)
  → Customer communication: automated status page update (StatusPage.io)
  → CISO notified: potential SOC 2 incident if duration > 4 hours

SCENARIO 4: Frankfurt PRIMARY AND Dublin DR simultaneously unavailable
─────────────────────────────────────────────────────────────────────
Probability: Extremely low (separate infrastructure, separate power, 800km apart)
EU customer impact: Service unavailable; EU data CANNOT be served from US
Regulatory status: Force majeure; no GDPR violation for temporary unavailability
Response:
  → Major Incident declared (all engineering leadership)
  → Customer communication: P0 with executive escalation
  → No cross-boundary failover (contractual + regulatory prohibition)
  → SLA credits calculated per contract
  → Regulatory notification: FCA/BaFin if outage > 4 hours (operational resilience)
RTO: > 4 hours (outside RTO target; treated as catastrophic failure)

SCENARIO 5: ExpressRoute Circuit Failure (on-prem connectivity loss)
─────────────────────────────────────────────────────────────────────
Detection: BGP session drops; Azure connectivity monitor alert (< 60s)
Response:
  Primary circuit fails → Secondary circuit active (BGP convergence < 60s)
  Both circuits fail → Cloud-native services continue; legacy integration paused
    → SYS-01 (market data): feeds buffered in on-prem Kafka; replay on reconnect
    → SYS-06 (CAPS): batch corporate actions queued; processed on reconnect
    → Customer-facing services: unaffected (cloud data served from Azure SQL)
  Reconnect: BGP re-establishment + route convergence < 5 minutes
Customer impact: Potential data delay for feeds requiring on-prem processing
═══════════════════════════════════════════════════════════════════════
```

### 8.2 RTO/RPO Achievement Analysis

```
RTO ACHIEVEMENT VERIFICATION
══════════════════════════════════════════════════════════════════════
Target: RTO < 5 minutes for Tier 0/1 systems

System         | Primary failure → DR serving traffic
───────────────┼──────────────────────────────────────────────────
Front Door     | 0 seconds (health probe failover, no DNS TTL)
APIM           | 90 seconds (3 × 30s probe failure detection)
Container Apps | 180 seconds (probe detect + scale from 1 → target)
Azure SQL HS   | 210 seconds (probe detect + read-only promotion)
Cosmos DB      | 30 seconds (automatic failover, Microsoft-managed)
Event Hubs     | 60 seconds (Geo-DR alias update after manual/auto trigger)
Redis Cache    | 90 seconds (passive replica promotion, cache warm-up)
APIM (ready)   | 240 seconds (ready to serve after backend stabilizes)
───────────────┼──────────────────────────────────────────────────
TOTAL RTO      | < 4 minutes ✓ (4-minute full failover path)
               | (< 5 minute target achieved)
══════════════════════════════════════════════════════════════════════
```

### 8.3 Failover Runbook — Abbreviated

```
AUTOMATED FAILOVER SEQUENCE
═══════════════════════════════════════════════════════════════════════
T+0s     Azure Front Door health probe fails for Frankfurt APIM

T+30s    Second consecutive failure recorded

T+60s    Third consecutive failure — Frankfurt APIM marked "Unhealthy"

T+61s    Front Door: EU traffic shifted to Dublin APIM origin group
         Event: "eu-primary-failover" published to Azure Event Grid

T+61s    Event Grid subscriber: PagerDuty alert → On-call engineer (P1)
         Event Grid subscriber: Sentinel incident created (auto)
         Event Grid subscriber: Container Apps Dublin — scale-up triggered
         Event Grid subscriber: Status page updated (automated)

T+90s    Container Apps Dublin scaled to target replica count

T+120s   Dublin health probes pass for Container Apps

T+150s   Azure SQL HS Failover Group: detects primary unreachable
         Initiates read-only replica promotion to read-write

T+180s   SQL Hyperscale Dublin: read-write enabled
         DNS alias eu-sql.datavault-internal.com → Dublin SQL endpoint

T+210s   Cosmos DB: automatic failover to Dublin write region
         (if not already triggered by automatic failover policy)

T+240s   Full EU traffic served from Dublin ✓ (< 4 minutes total)

T+300s   On-call engineer: validates DR state via monitoring dashboard
         Confirms: all health checks green in Dublin
         Confirms: no data loss detected (RPO verification)

T+600s+  Post-failover: root cause analysis of Frankfurt failure begins
         Communication: Customer success team notified for proactive outreach
         Regulatory: CISO evaluates notification obligations (> 2hr = FCA notice)
═══════════════════════════════════════════════════════════════════════
```

---

## 9. Security Zones — Multi-Region Context

### 9.1 Zone Architecture (per region, identical design)

```
SECURITY ZONE ARCHITECTURE — PER REGION
═══════════════════════════════════════════════════════════════════════

         INTERNET
            │
            │ All traffic inspected by Front Door WAF before
            │ reaching any regional stack
            ▼
┌─────────────────────────────────────────────────────────────┐
│ ZONE 0 — PERIMETER (DMZ Spoke VNet)                         │
│ Inbound: Front Door origin only (X-Azure-FDID header check) │
│ ─────────────────────────────────────────────────────────── │
│  App Gateway v2 (WAF_v2)  ←→  Azure APIM External           │
│  TLS 1.3 termination           OAuth 2.0 validation         │
│  Regional WAF rules            Rate limiting                 │
│  Bot protection                Entitlement check             │
│  DDOS Standard                 Audit log emission            │
└───────────────────────────┬─────────────────────────────────┘
                            │ Authenticated, authorized requests only
                            │ Via Azure Firewall Premium (Hub VNet)
                            ▼
┌─────────────────────────────────────────────────────────────┐
│ ZONE 1 — APPLICATION (Application Spoke VNet)               │
│ No public internet access; all traffic via Firewall         │
│ ─────────────────────────────────────────────────────────── │
│  Container Apps Env          Event Hubs Premium             │
│  (microservices; mTLS)       Service Bus Premium            │
│  Managed Identity            Azure Cache for Redis          │
│  per service                 (all private endpoints)        │
└───────────────────────────┬─────────────────────────────────┘
                            │ Private endpoint connections only
                            ▼
┌─────────────────────────────────────────────────────────────┐
│ ZONE 2 — DATA (Data Spoke VNet)                             │
│ Accessible only from Zone 1 via private endpoints           │
│ ─────────────────────────────────────────────────────────── │
│  Azure SQL Hyperscale        Azure Cosmos DB                │
│  (CMK encrypted; TDE)        (CMK encrypted; single write)  │
│  Azure Blob Storage          Azure Data Explorer (Kusto)    │
│  (WORM immutability)         (time-series analytics)        │
└───────────────────────────┬─────────────────────────────────┘
                            │ Key operations only
                            ▼
┌─────────────────────────────────────────────────────────────┐
│ ZONE 3 — MANAGEMENT (Management Spoke VNet)                 │
│ No inbound access; outbound to all zones (monitoring)       │
│ ─────────────────────────────────────────────────────────── │
│  Key Vault HSM               Azure Sentinel                 │
│  (CMK + secrets)             (SIEM; EU workspace)           │
│  Azure Bastion               Defender for Cloud             │
│  (admin access; no pub IP)   Azure Policy engine            │
│  GitHub Actions runners      Azure Monitor                  │
└───────────────────────────┬─────────────────────────────────┘
                            │ ExpressRoute (dedicated circuit)
                            ▼
┌─────────────────────────────────────────────────────────────┐
│ ZONE 4 — HYBRID (On-Premise)                                │
│ Connected via ExpressRoute; no internet path                │
│ ─────────────────────────────────────────────────────────── │
│  20 legacy systems (phased migration)                       │
│  IBM z14 mainframe (COBOL)                                  │
│  Oracle databases (SYS-03, SYS-11)                         │
│  On-premise Kafka (market data feeds)                       │
└─────────────────────────────────────────────────────────────┘
═══════════════════════════════════════════════════════════════════════
```

---

## 10. Legacy System Integration — Multi-Region Context

### 10.1 On-Premise to Cloud Connectivity

```
HYBRID CONNECTIVITY ARCHITECTURE
═══════════════════════════════════════════════════════════════════════

ON-PREMISE DATA CENTER
(Primary + DR site)
       │
       │ Dual ExpressRoute circuits (per compliance region)
       │
       ├─────────────────────────────────────────────────────────────┐
       │                                                             │
       ▼ EU EXPRESSROUTE                        US EXPRESSROUTE      │
       (Equinix FR2/FR5, Frankfurt)             (Equinix NY4, NYC)   │
       2×2Gbps circuits (HA pair)               2×2Gbps circuits     │
       MACsec Layer 2 encryption                MACsec Layer 2       │
       BGP AS 64512 (on-prem)                   BGP AS 64513         │
       ↓                                        ↓                    │
  EU HUB VNet                             US HUB VNet               │
  ExR Gateway (Ultra Performance)         ExR Gateway (Ultra Perf)  │
  ↓                                        ↓                        │
  EU Spoke VNets                           US Spoke VNets           │
  (private endpoints for all services)     (same pattern)           │
└──────────────────────────────────────────────────────────────────┘

BGP ROUTING POLICY (CRITICAL for compliance):
  EU ExpressRoute: Advertises ONLY EU VNet prefixes (10.10.0.0/16, 10.11.0.0/16)
  US ExpressRoute: Advertises ONLY US VNet prefixes (10.20.0.0/16, 10.21.0.0/16)
  On-prem BGP: Does NOT advertise US prefixes to EU ExpressRoute (and vice versa)
  ExpressRoute Global Reach: DISABLED (prevents on-prem as transit between EU/US)
  Result: On-premise systems physically cannot reach US cloud from EU circuit

EXPRESSROUTE FAILOVER:
  Primary circuit (2Gbps) active → Secondary circuit (2Gbps) standby
  BGP keepalive failure on primary → secondary pre-advertised routes take over
  Failover time: < 30 seconds (BGP convergence)
  No traffic loss for TCP sessions with graceful restart
═══════════════════════════════════════════════════════════════════════
```

### 10.2 Legacy System Cloud Integration per Phase

```
MIGRATION PHASE INTEGRATION MAP
═══════════════════════════════════════════════════════════════════════

PHASE 0 — Security Foundation (in progress): On-prem unchanged
  SYS-20 IAM    →  Entra ID Connect deployed; AD synced to Entra ID
  SYS-14 ALCS   →  On-prem logs forwarded to Azure Sentinel (EU workspace)
                    via Log Analytics Agent over ExpressRoute
  SYS-18 VDCF   →  Credentials migrated to Key Vault; on-prem reads from KV

PHASE 1 — Decoupling (on-prem system, cloud API wrapper):
  SYS-04 RDMS   →  REST API Adapter in Cloud
                    Cloud calls: api.rdms.datavault-internal.com
                    → Container App (cloud) → Legacy WCF endpoint (on-prem)
                    → via ExpressRoute private IP routing
  SYS-11 DEPE   →  Entitlement Microservice (cloud) wraps Oracle on-prem
                    Cloud reads: Oracle DB (on-prem) via ExpressRoute
                    Future: Oracle data migrated to Azure SQL, microservice stays

PHASE 2 — Event bridge (on-prem produces, cloud consumes):
  SYS-01 MDFH   →  On-prem Kafka producer → Event Hubs (cloud) consumer
                    Path: On-prem Kafka → ExpressRoute → Event Hubs private endpoint
                    Format: Canonical schema (normalized in cloud)
  SYS-06 CAPS   →  IBM MQ (on-prem) → MQ Bridge Container App (cloud)
                    → Azure Service Bus (cloud)
                    IBM MQ message format preserved until COBOL migrated

PHASE 3 — Database façade (on-prem DB, cloud API):
  SYS-03 HDW    →  DAL API Container App routes queries:
                    date < cutover → Oracle on-prem (via ExpressRoute)
                    date >= cutover → Azure SQL Hyperscale (cloud)
                    Transparent to all API consumers

PHASE 4 — Full cloud (on-prem decommissioned):
  All systems   →  Cloud-native; ExpressRoute retained for:
                    ① Exchange co-location connectivity (SYS-01 permanent)
                    ② Any remaining legacy feeds (SYS-15 SFTP delivery)
═══════════════════════════════════════════════════════════════════════
```

---

## 11. Centralized Monitoring and Audit Logging

### 11.1 Observability Architecture Across All Regions

```
MULTI-REGION OBSERVABILITY ARCHITECTURE
═══════════════════════════════════════════════════════════════════════

                    ┌─────────────────────────────────┐
                    │  GLOBAL OPERATIONAL DASHBOARD   │
                    │  (CISO + Engineering — read-only │
                    │   aggregated metrics; no PII)   │
                    └───────────────┬─────────────────┘
                                    │ Alert metadata only
                    ┌───────────────┴─────────────────┐
                    │                                  │
     ┌──────────────▼────────────┐   ┌────────────────▼──────────────┐
     │  EU SENTINEL WORKSPACE    │   │  US SENTINEL WORKSPACE        │
     │  (Log Analytics — EU)     │   │  (Log Analytics — US)         │
     │  Location: Frankfurt      │   │  Location: East US 2          │
     │  Data: EU logs ONLY       │   │  Data: US logs ONLY           │
     │  Retention: 2yr hot       │   │  Retention: 2yr hot           │
     │  Archive: 5yr WORM Blob   │   │  Archive: 5yr WORM Blob       │
     └─────────────┬─────────────┘   └──────────────┬────────────────┘
                   │                                  │
     ┌─────────────▼──────────────────────────────────▼──────────────┐
     │              LOG COLLECTION SOURCES (by jurisdiction)          │
     │                                                                │
     │  EU Sources                        US Sources                 │
     │  ──────────────────────            ──────────────────────     │
     │  Azure Activity (EU subs)          Azure Activity (US subs)   │
     │  Container Apps logs (EU)          Container Apps logs (US)   │
     │  APIM request logs (EU)            APIM request logs (US)     │
     │  Azure Firewall logs (EU)          Azure Firewall logs (US)   │
     │  SQL Diagnostic logs (EU)          SQL Diagnostic logs (US)   │
     │  Key Vault access logs (EU)        Key Vault access (US)      │
     │  Entra ID sign-in (EU apps)        Entra ID sign-in (US apps) │
     │  On-prem syslog → EU              On-prem syslog → US         │
     │  (via AMA agent + ExpressRoute)   (via AMA + ExpressRoute)    │
     └────────────────────────────────────────────────────────────────┘

AUDIT-SPECIFIC PIPELINE (separate from operational logs):
──────────────────────────────────────────────────────────────────
Application → DataVault Audit SDK (all services embed this)
  │ Appends: actor, resource, action, timestamp, jurisdiction, outcome
  │ Emits to: Azure Event Hub (dedicated audit topic; per jurisdiction)
  ▼
Event Hub "audit-eu" (EU) / "audit-us" (US)
  │ Stream processor validates + enriches
  ▼
Azure Immutable Blob Storage (WORM; per jurisdiction)
  │ Retention: 7 years locked (SOX + GDPR + SOC 2 + CCPA)
  │ Hash chain: SHA-256 per entry (tampering detection)
  ▼
Azure Sentinel (real-time analytics + correlation)
  │ Detects: unusual access patterns, after-hours queries, bulk downloads
  │ UEBA: behavioral anomaly detection per user/service
  ▼
Alert → CISO Dashboard / PagerDuty

CROSS-REGION OPERATIONAL METRICS (no regulated data):
  Azure Monitor cross-workspace queries (metadata only)
  Grafana dashboards: availability, latency, error rates per region
  Alert routing: EU incidents → EU team; US incidents → US team
═══════════════════════════════════════════════════════════════════════
```

---

## 12. Scalability and Resilience Patterns

### 12.1 Auto-Scaling Strategy per Region Tier

```
SCALING CONFIGURATION — EU PRIMARY (Frankfurt)
(Identical configuration mirrors deployed in all four regions)
═══════════════════════════════════════════════════════════════════════

TIER           SERVICE            SCALING MODEL          BOUNDS
──────────────────────────────────────────────────────────────────────
ENTRY          Azure Front Door   Inherently global,     Auto (Azure)
               Azure APIM         Premium multi-region   2 units → 10 units
               App Gateway v2     Autoscale              2 → 20 instances

APPLICATION    Container Apps     KEDA-driven            Min 2 → Max 50 replicas
               (per service)      Scale triggers:        (T0 never scale-to-zero)
                                  CPU > 60%
                                  HTTP queue > 1000
                                  Event Hub lag > 10K msg

MESSAGING      Event Hubs         Premium auto-inflate   4 PU → 10 PU
               Service Bus        Autoscale              1 MU → 4 MU
               Redis Cache        Manual (hot standby)   C3 → C6

DATA           SQL Hyperscale     vCore auto-scale       8 → 32 vCores
                                  Read replicas          0 → 4 replicas
               Cosmos DB          RU/s autoscale         400 → 40,000 RU/s
               Blob Storage       Unlimited (Azure)      N/A

MANAGEMENT     Key Vault          Scale transparent      N/A (Azure-managed)
               Sentinel           Workspace auto-scale   N/A
               Defender           Auto                   N/A

SCALE EVENTS (business calendar awareness):
  Market open (09:30 ET / 09:00 CET): Container Apps pre-scale +40%
  Market close (16:00 ET / 17:30 CET): Container Apps scale down after 30min
  Quarter-end: 2× normal capacity reserved (institutional data consumption spike)
  Earnings season: 1.5× capacity pre-scaled
══════════════════════════════════════════════════════════════════════
```

### 12.2 Resilience Patterns — Implementation Requirements

All services deployed on this platform must implement these patterns. Enforced via Platform Engineering shared libraries:

```
RESILIENCE PATTERNS — REQUIRED IMPLEMENTATION
═══════════════════════════════════════════════════════════════════════

PATTERN             IMPLEMENTATION                   SCOPE
──────────────────────────────────────────────────────────────────────
Retry with          Polly (.NET) / custom (Node.js)  All outbound service calls
exponential         Initial: 100ms, Max: 30s         DB, Key Vault, external APIs
backoff             Jitter: ±20ms                    Max retries: 5

Circuit breaker     Polly CircuitBreaker             All synchronous S2S calls
                    Threshold: 5 failures / 30s      Break for 60s, then half-open
                    Alerts on: open state > 2min

Bulkhead            Separate connection pools         High-throughput services
isolation           per dependency type               (MDFH handler, CAPS processor)
                    Max: 50 connections per pool

Timeout             Default: 3s (fast API paths)      All external calls
                    Extended: 30s (DB migrations)
                    Never: unbounded

Health checks       /health/live  (liveness)          All Container Apps
                    /health/ready (readiness)         30s probe interval
                    /health/startup (startup only)

Graceful            Drain: 30s shutdown window        Customer-facing APIs
shutdown            In-flight: complete before exit
                    Queue: NACK pending messages

Idempotency         Idempotency key header:           All mutating operations
                    X-Idempotency-Key (UUID)         Event processors
                    Redis-backed key tracking (TTL: 24h)

Saga / outbox       Choreography via Event Hubs       Multi-step financial ops
                    Outbox pattern for DB+message     Corporate action processing
                    Compensating transactions defined Entitlement updates

Fallback/           Serve last-known-good from Redis  Market data APIs
degradation         TTL-expired data served with      (financial data: max 30s stale)
                    stale-data warning header         Reference data: max 5min stale
═══════════════════════════════════════════════════════════════════════
```

---

## 13. Cross-Region Operational Controls

### 13.1 Operational Governance

```
CROSS-REGION OPERATIONAL GOVERNANCE
═══════════════════════════════════════════════════════════════════════

DEPLOYMENT CONTROLS
──────────────────────────────────────────────────────────────────────
Principle:  All regions deploy from the same release artifact.
            A deployment that passes staging (EU or US) deploys to all
            regions in the same release wave.

Deployment sequence:
  1. Staging (EU staging subscription)     — automated test suite
  2. Production EU DR (Dublin)             — canary 5% traffic
  3. Production EU Primary (Frankfurt)     — full traffic (after DR stable)
  4. Production US DR (West US 2)          — canary 5% traffic
  5. Production US Primary (East US 2)     — full traffic (after DR stable)

Rollback:   Automated rollback if error rate > 1% for 5 minutes after deploy
            Both regions in same boundary roll back together (not independently)

IaC:        All infrastructure defined in Bicep (Azure-native)
            Stored in GitHub (datavault/infrastructure repo)
            Deployed via GitHub Actions (OIDC authentication to Azure)
            Region-specific parameters via Bicep parameter files:
            ├─ parameters/eu-primary.bicepparam
            ├─ parameters/eu-dr.bicepparam
            ├─ parameters/us-primary.bicepparam
            └─ parameters/us-dr.bicepparam

CHANGE MANAGEMENT
──────────────────────────────────────────────────────────────────────
Change windows:
  EU change window:    22:00–04:00 CET (minimal EU market hours impact)
  US change window:    22:00–06:00 ET  (minimal US market hours impact)
  Global freeze periods: Quarter-end (last 3 days), earnings peaks

Emergency changes:
  CISO + CTO joint authorization required for out-of-window changes
  Post-change review within 48 hours
  Documented in GitHub as incident-driven PR

CONFIGURATION DRIFT PREVENTION
──────────────────────────────────────────────────────────────────────
Azure Policy: Nightly compliance scan across all 4 regions
              Any drift from approved configuration → P2 alert
              Critical drift (encryption disabled, policy removed) → P0 alert
Bicep drift:  Azure What-If run as scheduled pipeline (daily)
              Reports any live config that differs from IaC definition
Access:       All configuration changes via IaC (no portal edits in production)
              Azure portal write access: disabled for all engineers in prod
              (IAM: read-only roles; elevated access via PIM only)
═══════════════════════════════════════════════════════════════════════
```

---

## 14. Architecture Decision Summary

| Decision | Choice | Driver |
|----------|--------|--------|
| EU primary region | Germany West Central (Frankfurt) | BaFin alignment; financial services customer proximity; German data sovereignty |
| EU DR region | North Europe (Dublin) | Geographic diversity from Frankfurt; three AZs; MiFID II alignment; EEA (not UK) |
| US primary | East US 2 (Virginia) | NYSE/NASDAQ proximity; Equinix co-location; FedRAMP High; largest US Azure region |
| US DR | West US 2 (Seattle) | Maximum geographic distance from Virginia; three AZs |
| Active-active vs passive | Active-Passive within each boundary | Financial data consistency; Cosmos DB single-write; cost; migration complexity |
| Cross-boundary failover | Never | GDPR Art. 46; enterprise customer DPAs; regulatory requirement |
| RTO mechanism | Front Door + Traffic Manager + auto-scale | < 4 minute measured failover path |
| Replication boundary | Within compliance region only | Azure Policy enforces; no EU→US replication path |
| Data sovereignty enforcement | 5-layer model (subscription, policy, network, application, monitoring) | Defense-in-depth; any single layer failure does not breach compliance |
| Latency strategy | Redis caching (85% cache hit rate) + Front Door anycast | < 100ms achieved at p95 for all customer locations |

---

## Appendix A — IP Address Plan

| Region | Function | Address Space |
|--------|----------|--------------|
| EU Primary — Hub | Shared services | 10.10.0.0/20 |
| EU Primary — DMZ Spoke | APIM, WAF | 10.10.10.0/24 |
| EU Primary — App Spoke | Container Apps | 10.10.20.0/22 |
| EU Primary — Data Spoke | Databases | 10.10.30.0/20 |
| EU Primary — Mgmt Spoke | Key Vault, Sentinel | 10.10.40.0/24 |
| EU DR — Hub | Shared services | 10.11.0.0/20 |
| EU DR — Spokes | Identical layout | 10.11.10–40.0/xx |
| US Primary — Hub | Shared services | 10.20.0.0/20 |
| US Primary — Spokes | Identical layout | 10.20.10–40.0/xx |
| US DR — Hub | Shared services | 10.21.0.0/20 |
| US DR — Spokes | Identical layout | 10.21.10–40.0/xx |
| On-premise (EU-connected) | Legacy systems | 10.0.0.0/16 |
| On-premise (US-connected) | Legacy systems | 10.1.0.0/16 |

---

## Appendix B — DR Test Schedule

| Test | Frequency | Scope | Evidence |
|------|-----------|-------|---------|
| Zone failure simulation | Monthly | Single AZ removed (EU + US separately) | Automated test report |
| Region failover drill | Quarterly | Frankfurt → Dublin failover (full) | Timed drill documentation |
| RTO verification | Quarterly | Measure actual failover time | < 5 min verified and logged |
| DR data integrity check | Monthly | Restore sample from DR replica | Hash comparison report |
| Cross-region isolation test | Semi-annual | Verify EU→US data path is impossible | Security test report to CISO |
| Full DR exercise | Annually | Complete EU DR with customer-simulated traffic | Board-level DR report |

---

*This architecture is the operational target state for DataVault Financial Services. All system migrations documented in `chamath-viduranga-month2-tech-maturity-assessment.md` must land within this architecture. Any workload deployment that does not fit within the defined compliance boundaries, security zones, or replication constraints requires a new Architecture Decision Record (ADR) before deployment approval is granted.*
