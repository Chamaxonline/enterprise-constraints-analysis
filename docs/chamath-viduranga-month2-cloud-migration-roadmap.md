# 12-Month Migration Roadmap
## DataVault Financial Services — Cloud Transformation Program
**Document Type:** Enterprise Architecture — Transformation Program Governance  
**Author:** Senior Enterprise Transformation Architect / Program Governance Lead  
**Program Start:** July 2026 (Month 1)  
**Program End:** June 2027 (Month 12)  
**Status:** Draft v1.0  
**Classification:** Confidential — CTO, CFO, Board Distribution  
**Related:** `docs/chamath-viduranga-month2-tech-maturity-assessment.md` · `docs/chamath-viduranga-month2-multi-cloud-architecture.md` · `docs/chamath-viduranga-month2-multi-cloud-architecture.md` · `docs/chamath-viduranga-month2-dr-bc-plan.md` · `docs/chamath-viduranga-month2-tco-model.md` · `docs/chamath-viduranga-month2-tco-model.md`

---

## 1. Executive Summary

This 12-month roadmap governs the first and most critical stage of DataVault Financial Services' strategic transformation from a fragile, on-premise legacy estate to a compliant, multi-region hybrid cloud architecture on Microsoft Azure.

**Program scope:** This document covers **Months 1–12 (July 2026 – June 2027)** — the Foundation and first two migration waves. It represents the highest-risk and highest-value portion of the 5-year modernization program: establishing the cloud platform, migrating security-critical systems, and delivering the first customer-facing workloads to Azure.

**Why the first 12 months are decisive:** The architectural decisions made in Months 1–3 create the infrastructure on which all subsequent migrations depend. Errors in the landing zone, IAM design, or network topology will propagate to all 20 systems and compound in cost and complexity. Conversely, a well-executed foundation enables Months 4–12 to proceed with high velocity and low risk.

### Program-Level Financial Position

| Metric | Value |
|--------|-------|
| 12-month migration investment (Phases 0–1) | $4,110,000 |
| Infrastructure cost reduction by Month 12 | $1,840,000/year annualized |
| Break-even on first 12-month investment | Month 28 (full program break-even: Month 31) |
| Systems touched in 12 months | 12 of 20 (foundation + first two migration waves) |
| Systems fully decommissioned by Month 12 | 4 (SYS-20, SYS-18, SYS-14 legacy, SYS-16 legacy) |
| API contract disruptions to customers | Zero (APIM façade from Month 3) |
| Planned downtime windows for customers | Zero (all migrations use Strangler Fig pattern) |

### Phase-at-a-Glance

| Phase | Months | Focus | Systems | Key Milestone |
|-------|--------|-------|---------|---------------|
| **1: Foundation** | 1–3 | Landing zone, IAM, network, governance | SYS-20, SYS-18, SYS-14 (partial), SYS-07 (partial) | APIM façade live — M3 |
| **2: Non-Critical** | 4–6 | Dev/test, monitoring, internal tools, shared services | SYS-16, SYS-11, SYS-14 (complete) | Entitlement engine cloud-native — M6 |
| **3: Critical Workloads** | 7–10 | Core platform, customer-facing, data pipelines | SYS-04, SYS-02, SYS-05, SYS-08, SYS-10 | Core platform cloud-primary — M10 |
| **4: Cutover & Optimization** | 11–12 | Production cutover, optimization, governance hardening | SYS-09, SYS-13, SYS-12, SYS-17 | SOC 2 readiness certification — M12 |

---

## 2. Program Governance Structure

### 2.1 Steering Committee

| Role | Individual | Responsibility | Meeting Cadence |
|------|-----------|----------------|----------------|
| Executive Sponsor | CEO | Program authority, escalation, board reporting | Monthly milestone reviews |
| Program Chair | CTO | Technical strategy, architecture decisions, wave approvals | Bi-weekly |
| Financial Sponsor | CFO | Budget authority, TCO tracking, board reporting | Monthly |
| Security Chair | CISO | Compliance gate approvals, security sign-offs | Bi-weekly |
| Customer Impact Chair | VP Sales + VP Customer Success | Customer communication, SLA management | Per-wave |
| Legal Advisor | General Counsel | GDPR DPA amendments, contract reviews | As needed |

### 2.2 Program Management Office (PMO)

| Role | FTE | Responsibility |
|------|-----|---------------|
| Transformation Program Manager | 1.0 | Day-to-day program tracking, risk register, steering committee prep |
| Cloud Platform Lead | 1.0 | Landing zone, IaC, networking — Months 1–3 owner |
| Security & Compliance Lead | 0.5 | Compliance gate validation, audit liaison |
| FinOps Engineer | 0.5 | Cloud cost tracking, reserved instance management |
| Migration Wave Leads (rotating) | 2.0 | Per-wave technical delivery ownership |
| **Total PMO** | **5.0 FTE** | Dedicated to program; no product engineering capacity shared |

### 2.3 RACI Matrix

| Decision | CEO | CTO | CFO | CISO | Platform Lead | Wave Lead | PMO |
|----------|-----|-----|-----|------|---------------|-----------|-----|
| Architecture changes (ADR) | I | A/R | I | C | R | C | I |
| Phase gate approvals | A | R | C | C | C | R | I |
| Budget overrun >10% | A | R | A | I | I | C | R |
| Rollback execution | I | A | I | C | R | R | I |
| Customer communication | C | C | I | I | I | I | R |
| Security exception grants | I | C | I | A/R | C | C | I |
| Production cutover authorization | A | R | I | R | R | R | I |

*A=Accountable · R=Responsible · C=Consulted · I=Informed*

### 2.4 Governance Rituals

| Ritual | Frequency | Attendees | Output |
|--------|-----------|-----------|--------|
| Daily standup (wave teams) | Daily | Wave Lead + engineers | Blocker log |
| Wave team sync | Weekly | All wave leads + Platform Lead | Progress report |
| Steering committee | Bi-weekly | All steering members | Decision log + risk review |
| Phase gate review | Per phase boundary | Full steering committee | Go/No-Go decision |
| Board reporting | Monthly | CEO, CFO, CTO | Executive dashboard |
| Architecture review | Monthly | CTO, Platform Lead, CISO | ADR log update |
| Customer update | Per major milestone | VP Sales, VP CS, key customers | Customer change notice |

### 2.5 Phase Gate Criteria (Go/No-Go Framework)

Every phase boundary requires a formal Go/No-Go decision. The following gates must all be **GREEN** before phase approval:

| Gate | Description | Owner |
|------|-------------|-------|
| G1 — Security | All security controls from the phase checklist validated | CISO |
| G2 — Compliance | Regulatory requirements met; no open compliance findings | Compliance Lead |
| G3 — Availability | No P1/P2 incidents in preceding 14-day window | Platform Lead |
| G4 — Rollback | Rollback plan tested and validated in staging | Wave Lead |
| G5 — Financial | Phase budget variance < 15% | CFO |
| G6 — Customer | No outstanding customer-impacting issues; communication sent | VP Customer Success |
| G7 — Data Integrity | All data checksums validated (migrated vs. source) | Data Lead |

---

## 3. Migration Strategy Overview

### 3.1 Core Migration Principles

Eight principles, derived from the Stakeholder Analysis, govern every migration decision:

| Principle | Rule | Enforcement |
|-----------|------|------------|
| P1 — API Contract Preservation | No customer-facing API changes without 90-day deprecation notice | APIM façade from Month 3; version all breaking changes |
| P2 — Zero Planned Downtime | All production migrations use Strangler Fig; parallel run minimum 30 days | Phase gate G3 (availability) |
| P3 — Compliance Before Velocity | No workload migrates without passing security + compliance gate | CISO sign-off required |
| P4 — Data Residency First | EU data never enters US Azure subscription (and vice versa) | Azure Policy DENY; validated each wave |
| P5 — Rollback in 4 Hours | Every migrated workload must have a tested rollback path ≤ 4 hours | Gate G4 |
| P6 — Wave ARR Risk Cap | No migration wave may put >15% of ARR at simultaneous risk | Program Manager enforces |
| P7 — Prove Before Promote | All workloads run in staging for minimum 2 weeks before production | Pipeline enforcement |
| P8 — Cost Visibility Always | All Azure resources tagged before any workload runs | Azure Policy DENY on untagged resources |

### 3.2 System Migration Priority Matrix

From `chamath-viduranga-month2-tech-maturity-assessment.md`, systems are prioritized by composite score (Security Risk + Business Risk + Enablement Value):

```
PRIORITY 0 — Security Blockers (must complete before any other migration):
  SYS-20: IAM      │ Score: 15/15 │ Blocks ALL other migrations
  SYS-11: DEPE     │ Score: 14/15 │ Blocks SYS-01, SYS-08, SYS-10
  SYS-18: VDCF     │ Score: 13/15 │ Blocks key rotation for all systems
  SYS-14: ALCS     │ Score: 12/15 │ Required for SOC 2 audit trail

PRIORITY 1 — Platform Enablers (cloud infrastructure prerequisites):
  SYS-07: CAG      │ Score: 12/15 │ API façade blocks customer migration
  SYS-16: IMA      │ Score: 11/15 │ Observability required before critical systems move

PRIORITY 2 — Core Platform (value-generating, manageable risk):
  SYS-04: RDMS     │ Score: 10/15 │ Reference data unlocks SYS-02, SYS-05
  SYS-02: RTPE     │ Score: 10/15 │ Core data pipeline
  SYS-05: DQVE     │ Score: 9/15  │ Data quality on cloud pipeline

PRIORITY 3 — Customer-Facing (high value, high visibility):
  SYS-08: RDDP     │ Score: 9/15  │ Real-time distribution
  SYS-10: CSP      │ Score: 8/15  │ Customer portal
  SYS-09: RAE      │ Score: 8/15  │ Reporting and analytics

PRIORITY 4 — Supporting Systems:
  SYS-12: COCM, SYS-13: BSM, SYS-17: IABI

DEFERRED (complexity/risk too high for 12-month window):
  SYS-03: HDW (Oracle, 20yr data — Phase 3, Year 3)
  SYS-06: CAPS (COBOL mainframe — Phase 4, Year 4–5)
  SYS-01: MDFH (exchange co-location — Phase 4, Year 4–5)
  SYS-15: RRS, SYS-19: DARS (regulatory data — Phase 3)
```

### 3.3 Migration Pattern by System Type

| System Characteristic | Migration Pattern | Rationale |
|----------------------|-------------------|-----------|
| External API surface (customer-facing) | Strangler Fig via APIM | Zero API contract disruption |
| Stateless microservices | Lift-and-shift → containerize | Fast, low-risk, containerize in parallel |
| Stateful databases | Establish read replica → migrate writes → cut over | No data loss; RPO = 0 at cutover |
| COTS software (Tableau, SSRS, Splunk) | Replace with Azure-native equivalent | License elimination |
| Legacy COBOL/mainframe (SYS-06) | Parallel operation; deferred modernization | Specialist vendor required; 24–36 months |
| Batch/ETL processes | Re-platform on Azure Data Factory | Native cloud scheduling |

---

## 4. Phase 1: Foundation — Months 1–3 (July–September 2026)

### 4.1 Phase Objective

Establish the cloud foundation that every subsequent migration depends on: a fully governed Azure landing zone in both EU and US jurisdictions, a zero-trust IAM baseline, encrypted hybrid connectivity, compliance controls, and unified observability. **Nothing migrates until the foundation is production-hardened.**

### 4.2 Systems in Scope

| System | SYS Ref | Action | Completion Target |
|--------|---------|--------|-------------------|
| Identity & Access Management | SYS-20 | Full migration to Entra ID + PIM | End of Month 2 |
| Vault & Data Classification Framework | SYS-18 | Migrate credentials to Azure Key Vault; retire Python 2.7 service | End of Month 2 |
| Audit Logging & Compliance System | SYS-14 ALCS | Deploy Microsoft Sentinel (Phase 1: EU workspace); WORM log archive | End of Month 3 |
| Customer API Gateway | SYS-07 CAG | Deploy Azure APIM façade (traffic passthrough — no logic change) | End of Month 3 |

### 4.3 Technical Deliverables — Month by Month

#### Month 1: Landing Zone and Connectivity (July 2026)

**Azure Subscription Architecture:**
```
Management Group: DataVault-Root
├── Platform
│   ├── Connectivity (EU) — Hub VNet: 10.10.0.0/16
│   ├── Connectivity (US) — Hub VNet: 10.20.0.0/16
│   └── Identity — Entra ID tenant (primary)
├── Landing Zones
│   ├── Production EU (Frankfurt) — Subscription ID: dvfs-prod-eu
│   ├── Production US (East US 2) — Subscription ID: dvfs-prod-us
│   ├── DR EU (Dublin) — Subscription ID: dvfs-dr-eu
│   ├── DR US (West US 2) — Subscription ID: dvfs-dr-us
│   └── Non-Production — Subscription ID: dvfs-nonprod
└── Sandbox
    └── dvfs-sandbox (30-day auto-cleanup policy)
```

**Week 1–2: Networking and Connectivity**
- [ ] ExpressRoute circuits provisioned: Frankfurt (2Gbps) + East US 2 (1Gbps)
- [ ] Hub VNets created in EU and US (no peering between jurisdictions)
- [ ] Azure Firewall Premium deployed in both hub VNets (IDPS enabled, TLS inspection)
- [ ] VPN Gateway HA deployed (backup to ExpressRoute)
- [ ] BGP routing policy: Global Reach DISABLED (no EU↔US traffic path)
- [ ] ExpressRoute MACsec enabled (L2 encryption)
- [ ] Azure Private DNS zones created for all PaaS services (`.privatelink.*`)
- [ ] On-premise DNS conditional forwarder configured to Azure Private DNS

**Week 3–4: Governance and Policy**
- [ ] Azure Policy assignments:
  - `DENY` resource creation outside allowed regions (eu: West Europe + North Europe; us: East US 2 + West US 2)
  - `DENY` resource creation without mandatory tags (8-tag taxonomy from FinOps plan)
  - `DENY` VNet peering to out-of-jurisdiction VNets
  - `DENY` public IP assignment to non-gateway resources
  - `DENY` storage accounts without HTTPS-only and minimum TLS 1.2
  - `DENY` SQL instances without CMK configured
- [ ] Azure Blueprints applied to all production subscriptions
- [ ] Management locks on production resource groups (CanNotDelete)
- [ ] Azure Cost Management budgets configured ($95K/month EU, $65K/month US)
- [ ] Cost anomaly alerts configured (>10% daily variance → PMO alert)

#### Month 2: IAM Migration and Credential Vault (August 2026)

**SYS-20 IAM Migration — Entra ID:**

```
MIGRATION SEQUENCE (zero-downtime):
Week 1: Deploy Entra ID Connect in staging mode
  → Sync on-premise LDAP/AD users to Entra ID (shadow sync, no cutover)
  → Validate attribute mapping for all 350 users

Week 2: Enable Conditional Access policies (audit mode — log only, no block)
  → Policy: Require MFA for all admin roles
  → Policy: Block legacy authentication protocols
  → Policy: Require compliant device for privileged access
  → Monitor for false-positive blocks in audit mode

Week 3: Enable PIM for privileged roles
  → Migrate 23 privileged accounts to just-in-time activation
  → Define approval workflows (CTO approves Tier-0; CISO approves security roles)
  → Test PIM activation/deactivation cycle with all role holders

Week 4: Conditional Access enforcement (block mode)
  → Enable block mode for legacy auth protocols
  → Verify MFA enrollment: >98% of users (not 100% — allow 2% grace for travel/emergency)
  → Cut over LDAP authentication for internal applications to Entra ID
  → Retire on-premise LDAP server (keep read-only for 90-day reference)
```

**SYS-18 VDCF — Credential Migration:**
- [ ] Azure Key Vault Premium deployed (EU + US, HSM-backed)
- [ ] Customer-Managed Keys (CMK) generated in Key Vault HSM for each jurisdiction
- [ ] All 847 application credentials inventoried (from SYS-18 credential store)
- [ ] Credentials migrated to Key Vault in batches (starting with P0/P1 systems)
- [ ] Python 2.7 credential management service retired (end of Month 2)
- [ ] All applications updated to fetch secrets via Azure SDK (Key Vault reference)
- [ ] Automatic secret rotation configured (90-day cycle for service principals)
- [ ] Key Vault soft-delete + purge protection enabled on all vaults

#### Month 3: Compliance Controls and API Gateway (September 2026)

**SYS-14 ALCS — Microsoft Sentinel Deployment:**
```
EU Sentinel Workspace (Frankfurt):
  → Workspace: dvfs-sentinel-eu (West Europe)
  → Retention: 2 years hot / 7 years WORM archive (Blob + immutability policy)
  → Data connectors: Entra ID, Azure Activity, Defender for Cloud, Azure Firewall
  → Analytics rules: 7 custom rules from DR strategy doc
  → WORM archive: dedicated Storage Account with immutability lock (SOX §802)

US Sentinel Workspace (East US 2):
  → Workspace: dvfs-sentinel-us (East US 2)
  → Same configuration — SEPARATE workspace (GDPR prohibition on EU logs leaving EU)
  → Cross-workspace correlation: Sentinel cross-workspace query (metadata only, no PII)

NOTE: Legacy Splunk remains operational in parallel. Sentinel handles cloud resources.
      Splunk decommission targeted at Month 8 (after full workload migration validates Sentinel coverage).
```

**SYS-07 CAG — Azure APIM Façade:**

The APIM façade is the single most important Month 3 deliverable. It is the architectural mechanism that decouples customer API contracts from the underlying system during migration.

```
APIM Configuration:
  Tier: Premium (multi-region: EU + US, zone-redundant)
  Policy: All traffic routed to on-premise backend (passthrough mode)
  Authentication: Preserve existing API key authentication (no customer change)
  Rate limiting: Inherit existing quotas
  TLS: Enforce TLS 1.2+ on inbound; allow TLS 1.2 to on-premise backend (transition)
  Monitoring: Azure Monitor → Sentinel integration (all API calls logged)
  Versioning: v1 APIs preserved; v2 namespace reserved for new features

APIM Deployment Sequence:
Week 1: Deploy APIM Premium in EU subscription; configure EU backend policies
Week 2: DNS migration — CNAME api.datavault.com → dvfs-apim.azure-api.net
         (DNS TTL reduced to 60s 48 hours before cutover; restore 3600s after)
Week 3: 5% traffic routed to APIM (90% still on-premise direct)
         → Monitor latency delta: APIM overhead must be < 8ms
Week 4: 100% traffic through APIM; on-premise remains as backend
         Customer observable change: None (same endpoints, same responses)
```

**Compliance Controls Completed in Phase 1:**

| Control | Implementation | Compliance Requirement |
|---------|---------------|----------------------|
| MFA on all privileged accounts | Entra ID Conditional Access (block mode) | SOC 2 CC6.1 |
| Audit log immutability | Sentinel WORM Storage (7-year) | SOX §802; SOC 2 CC7.2 |
| Secret management centralization | Azure Key Vault Premium (HSM) | SOC 2 CC6.7 |
| Network segmentation | Hub-spoke + Firewall Premium | SOC 2 CC6.6 |
| Data residency enforcement | Azure Policy DENY cross-jurisdiction | GDPR Art. 46 |
| Privileged access management | Entra ID PIM (JIT) | SOC 2 CC6.3 |
| Resource tagging (all 8 tags) | Azure Policy DENY on untagged | SOC 2 CC1.2 |
| Encryption in transit (TLS 1.2+) | Policy DENY on non-TLS endpoints | SOC 2 CC6.7 |
| CMK encryption at rest | Key Vault HSM + Policy DENY on non-CMK SQL | SOC 2 CC6.7 |

### 4.4 Phase 1 Resource Requirements

| Resource | Quantity | Duration | Cost |
|----------|----------|----------|------|
| Senior Cloud Platform Engineer | 2.0 FTE | 3 months | $92,500 |
| Network Engineer (ExpressRoute specialist) | 1.0 FTE | 1.5 months | $23,125 |
| Security / IAM Engineer | 1.0 FTE | 3 months | $46,250 |
| Compliance Analyst | 0.5 FTE | 3 months | $23,125 |
| DBA (Key Vault credential migration) | 0.5 FTE | 2 months | $15,417 |
| External: ExpressRoute circuit provisioning | Vendor | Fixed | $48,000 |
| External: IAM migration specialist (Entra ID) | Vendor | 4 weeks | $32,000 |
| Azure infrastructure costs (Month 1–3) | — | 3 months | $38,000 |
| **Phase 1 Total** | | | **$318,417** |

### 4.5 Phase 1 Risk Register

| Risk ID | Risk | Probability | Impact | Mitigation | Owner |
|---------|------|------------|--------|-----------|-------|
| R1-01 | ExpressRoute provisioning delay (typical: 4–8 weeks lead time) | High | High | Order circuits in pre-program Month 0; use VPN Gateway as fallback | Platform Lead |
| R1-02 | Entra ID attribute mapping breaks legacy application auth | Medium | High | Shadow sync for 4 weeks before any cutover; rollback = disable Entra ID Connect sync | IAM Lead |
| R1-03 | APIM introduces latency >10ms (breaches SLA headroom) | Low | High | Performance test at 5% traffic before full rollout; APIM Premium auto-scales | Wave Lead |
| R1-04 | Azure Policy DENY blocks legitimate workload (false positive) | Medium | Medium | Audit mode for 1 week before DENY enforcement; exception process ≤2hr SLA | Platform Lead |
| R1-05 | Credential migration misses application dependency | Medium | Medium | Full credential dependency scan using SYS-18 inventory before migration | DBA |
| R1-06 | WORM archive retention policy applied to wrong data set (irreversible) | Low | Critical | Test retention policies in non-prod; peer review required before prod apply | CISO |

### 4.6 Phase 1 Rollback Plan

| Component | Rollback Trigger | Rollback Action | Time to Rollback |
|-----------|-----------------|-----------------|-----------------|
| Entra ID (SYS-20) | MFA block >2% legitimate users | Disable Conditional Access block mode; restore LDAP | 15 minutes |
| APIM (SYS-07) | API latency >150ms p95 for >5 minutes | Revert DNS CNAME to on-premise load balancer | 5 minutes (DNS TTL=60s) |
| Azure Firewall | Traffic blocked to legitimate destination | Add NSG exception rule; alert Platform Lead | 10 minutes |
| Key Vault (SYS-18) | Application fails to fetch secret | Restore secret to application config file (emergency fallback) | 5 minutes |
| Azure Policy DENY | Legitimate resource blocked | Create policy exemption (CISO approval required) | 2 hours |

### 4.7 Phase 1 Success Criteria

| Criterion | Measurement | Target |
|-----------|-------------|--------|
| MFA enforcement | % of privileged accounts on MFA | **100%** |
| MFA enforcement (all users) | % of all users enrolled | **≥ 97%** |
| API latency via APIM | p95 API response time | **< 100ms** (baseline + <8ms APIM overhead) |
| Sentinel log coverage | % of cloud resources forwarding logs | **100%** |
| WORM integrity | WORM audit log tamper test | **Pass** |
| Policy compliance | % resources with all 8 tags | **100%** |
| Credential migration | % application credentials in Key Vault | **≥ 85%** (P0/P1 systems; remainder in Phase 2) |
| Python 2.7 elimination | SYS-18 retired | **Yes** |
| Zero customer impact | Customer-reported API changes | **Zero** |
| Phase 1 budget variance | Actual vs. planned spend | **< 15%** |

### 4.8 Phase 1 Executive Checkpoint

**Milestone M1.0 — Phase 1 Complete Review (End of Month 3)**

Steering committee formal review. Agenda:
1. Phase 1 success criteria scorecard (all gates: G1–G7)
2. Migration investment vs. budget ($318K planned)
3. Customer impact report (zero incidents)
4. Compliance posture improvement (CISO report)
5. Phase 2 wave plan approval (scope, resources, budget)
6. Board update preparation (CTO + CFO)

**Board reporting message:**  
*"Azure foundation is live in Frankfurt and East US 2. Identity is now zero-trust: 100% of privileged access requires MFA and just-in-time activation. All customer API traffic flows through APIM — the API preservation layer that protects customer contracts through all future migrations. No customer disruption occurred. We are on schedule and within budget for the first critical gate of the program."*

---

## 5. Phase 2: Non-Critical Workloads — Months 4–6 (October–December 2026)

### 5.1 Phase Objective

Migrate internal, non-customer-facing workloads to validate the cloud platform under real operational conditions before any customer-facing or revenue-generating systems are moved. Gain operational experience, refine runbooks, and complete the cloud entitlement and observability infrastructure that supports all Phase 3 migrations.

### 5.2 Systems in Scope

| System | SYS Ref | Action | Completion Target |
|--------|---------|--------|-------------------|
| Infrastructure Monitoring & Alerting | SYS-16 IMA | Replace Nagios + Grafana (on-premise) with Azure Monitor + Grafana Cloud | End of Month 4 |
| Data Entitlement & Permissioning Engine | SYS-11 DEPE | Migrate Java 6 (EOL 2013) entitlement service to cloud-native REST microservice on Azure Container Apps | End of Month 6 |
| Audit Logging & Compliance System | SYS-14 ALCS | Complete Sentinel deployment (US workspace); begin Splunk parallel operation | End of Month 5 |
| Dev/Test Environments | All systems | All developer and test environments migrated to Azure (Non-Prod subscription) | End of Month 4 |
| Internal Developer Platform | — | Deploy Backstage IDP for self-service developer provisioning | End of Month 6 |
| Azure Key Vault completion | SYS-18 remnant | Complete remaining 15% credential migration | End of Month 4 |

### 5.3 Technical Deliverables — Month by Month

#### Month 4: Observability and Dev/Test Migration (October 2026)

**SYS-16 IMA — Azure Monitor + Grafana Cloud:**

Nagios and legacy Grafana (on-premise) provide inadequate visibility into cloud resources. Replace with a unified observability stack before critical workloads move:

```
OBSERVABILITY STACK:
  Azure Monitor → Metrics (all Azure resources, 90-day retention)
  Azure Monitor Logs → Log Analytics (30-day hot + archive to Sentinel WORM)
  Application Insights → APM for .NET/Java applications (distributed tracing)
  Grafana Cloud (OSS) → Unified dashboards (Azure Monitor data source)
  Alertmanager → PagerDuty integration (P1/P2 routing)
  Azure Monitor Workbooks → Executive cost + compliance dashboards (CFO/CTO)

ALERT ROUTING:
  P1 (production down): PagerDuty → Wave Lead → CTO (if >15min unresolved)
  P2 (degraded): PagerDuty → Wave Lead
  P3 (warning): Azure Monitor → email → Wave Lead
  Cost anomaly (>10%): Azure Cost Management → FinOps Engineer → PMO

SLO TRACKING (configured from Month 4):
  API availability: 99.9% (monthly SLO window)
  API latency p95: < 100ms
  Data freshness: < 60 seconds (real-time feeds)
  Authentication service availability: 99.99%
```

**Dev/Test Environment Migration:**

All 80 engineers' development environments move to Azure Non-Production subscription in Month 4:

| Environment Type | Migration Action | Dev/Test Pricing | Monthly Saving |
|-----------------|-----------------|-----------------|----------------|
| Developer sandboxes (per-engineer) | Azure Dev Box + ephemeral ACA environments | 50% discount | $4,300/month |
| CI/CD build agents | Azure DevOps hosted agents (scalable) | Replace fixed on-premise build server | $2,100/month |
| Integration test environment | Mirror production topology in Non-Prod | Dev/Test subscription | $5,680/month |
| Performance test environment | Ephemeral (on-demand, Spot instances) | Spot pricing | $1,800/month |

#### Month 5: Entitlement Engine Migration Start and Compliance Completion (November 2026)

**SYS-11 DEPE — Data Entitlement Engine (Part 1):**

The entitlement engine (SYS-11) is the most critical technical migration in Phase 2. Java 6 (EOL 2013) with Oracle-backed entitlement rules is the single highest-attack-surface system in the estate. The migration creates a REST microservice that wraps the Oracle entitlement model before the Oracle database itself moves (Phase 3).

```
MIGRATION ARCHITECTURE:
  
  CURRENT STATE:
  Customer App → [on-premise] Java 6 EJB → Oracle 11g entitlement tables → LDAP groups

  TARGET STATE (Month 6):
  Customer App → APIM → [Azure] Entitlement API (Java 17 Spring Boot on ACA) → [on-premise] Oracle 11g (read-only)
  
  PARALLEL RUN PERIOD (5 weeks):
  All entitlement checks sent to BOTH old Java 6 service AND new Azure microservice.
  Responses compared: discrepancy triggers alert (not block — shadow mode).
  Target: 0 discrepancies before old service decommission.

ENTITLEMENT API SPEC:
  POST /v1/entitlements/check
  {
    "subjectId": "usr_abc123",          // Entra ID Object ID
    "resourceId": "dataset_us_equities", // Data product identifier
    "action": "read",
    "context": { "jurisdiction": "us" }  // Jurisdiction binding
  }
  
  Response: { "permitted": true, "basis": "CONTRACT_ID_456", "expires": "2027-03-31" }
```

**SYS-14 ALCS — Sentinel US Workspace Completion:**
- [ ] US Sentinel workspace (East US 2) fully operational
- [ ] All US subscription resources logging to US workspace (GDPR compliant)
- [ ] Cross-workspace correlation configured (EU ↔ US metadata only, no PII)
- [ ] Threat detection rules active in both workspaces
- [ ] Defender for Cloud (CSPM) enabled on all subscriptions → Sentinel integration

#### Month 6: Entitlement Engine Cutover and IDP Launch (December 2026)

**SYS-11 DEPE — Cutover:**
- [ ] Shadow mode comparison: zero discrepancies for 14 consecutive days
- [ ] Load test: 10,000 entitlement checks/second (2× peak production load)
- [ ] Rollback validated: restore Java 6 service < 10 minutes
- [ ] CISO sign-off: entitlement audit trail fully captured in Sentinel
- [ ] Cutover: route 100% traffic to Azure entitlement API
- [ ] Java 6 service retired (decommission server, eliminate CVE surface)
- [ ] Oracle 11g entitlement tables: read-only mode (writes to Azure microservice)

**Internal Developer Platform — Backstage IDP:**

Self-service developer provisioning eliminates manual infrastructure tickets and enables Phase 3 velocity:
- Software catalog: all 20 legacy systems + all new cloud services documented
- Self-service templates: new Azure Container Apps, Azure SQL instances (tagged, within budget guardrails)
- Cost visibility: per-team monthly cloud spend widget
- Pipeline: GitHub Actions template library for all standard migration patterns

### 5.4 Phase 2 Risk Register

| Risk ID | Risk | Probability | Impact | Mitigation |
|---------|------|------------|--------|-----------|
| R2-01 | SYS-11 entitlement shadow mode reveals logic discrepancy (regression) | Medium | Critical | Discrepancy triggers investigation halt; Java 6 service remains primary until resolved |
| R2-02 | Sentinel alert fatigue (too many low-quality alerts) | High | Medium | Tune analytics rules in Month 5 using 30-day baseline; suppress known-good patterns |
| R2-03 | Dev/test migration disrupts engineering velocity (tooling gaps) | Medium | Medium | Phased migration: pilot 10 engineers in Week 1; full rollout after feedback |
| R2-04 | Oracle entitlement database performance degrades (now accessed remotely) | Medium | Medium | Azure ExpressRoute provides <5ms on-premise latency; index tuning on read-only path |
| R2-05 | Key Vault credential rotation breaks legacy application mid-migration | Low | High | Stagger rotations; never rotate credentials for legacy system during active hours |

### 5.5 Phase 2 Rollback Plan

| Component | Rollback Trigger | Rollback Action | Time |
|-----------|-----------------|-----------------|------|
| SYS-11 entitlement cutover | Any entitlement decision divergence | Enable Java 6 service as primary; pause Azure API writes | 10 minutes |
| SYS-16 Nagios decommission | Azure Monitor alert missed (post-mortem) | Restore Nagios from backup (retained 90 days) | 4 hours |
| Dev/test migration | CI/CD pipeline failure in Azure | Restore on-premise build agents (retained in parallel) | 30 minutes |

### 5.6 Phase 2 Success Criteria

| Criterion | Target |
|-----------|--------|
| SYS-11 entitlement accuracy | Zero discrepancies in 14-day shadow run |
| SYS-11 cutover availability | 99.99% during cutover window |
| Developer environment satisfaction | >85% positive in engineering survey |
| Azure Monitor coverage | 100% of cloud resources monitored |
| Build pipeline migration | 100% of CI/CD pipelines running on Azure DevOps |
| Credential migration completion | 100% of all application credentials in Key Vault |
| Java 6 elimination | SYS-11 Java 6 service decommissioned |
| Python 2.7 elimination | Confirmed decommissioned from Phase 1 |
| SOC 2 audit trail | Sentinel covering 100% of cloud resources (both jurisdictions) |

### 5.7 Phase 2 Executive Checkpoint

**Milestone M2.0 — Phase 2 Complete Review (End of Month 6)**

1. SYS-11 entitlement engine: production on Azure ✓/✗
2. Sentinel dual-jurisdiction coverage: complete ✓/✗
3. Java 6 decommission: confirmed ✓/✗
4. Python 2.7 decommission: confirmed ✓/✗
5. Developer platform: live ✓/✗
6. Cumulative budget: vs. planned $846K
7. Phase 3 readiness: all gates G1–G7 for Phase 3?

**Board reporting message:**  
*"Both critical end-of-life systems (Java 6 entitlement engine, Python 2.7 credential manager) have been decommissioned and replaced with modern Azure cloud-native equivalents. Security posture is materially improved: over 800 application credentials now rotate automatically via Azure Key Vault, and full audit trail coverage is live across both EU and US jurisdictions. Engineering teams are fully operational on Azure tooling. We are ready to begin Phase 3 — the core platform migration."*

---

## 6. Phase 3: Critical Workloads — Months 7–10 (January–April 2027)

### 6.1 Phase Objective

Migrate the core revenue-generating and customer-facing platform to Azure. This is the highest-value and highest-risk phase. It requires the most rigorous parallel-run discipline, the most thorough rollback preparation, and the most active customer communication. At the end of Month 10, Azure is the **primary platform** for the DataVault core product.

### 6.2 Systems in Scope

| System | SYS Ref | Migration Wave | Completion Target |
|--------|---------|---------------|-------------------|
| Reference Data Management System | SYS-04 RDMS | Wave 3A | End of Month 8 |
| Real-Time Processing Engine | SYS-02 RTPE | Wave 3A | End of Month 8 |
| Data Quality Validation Engine | SYS-05 DQVE | Wave 3A | End of Month 8 |
| Real-Time Data Distribution Platform | SYS-08 RDDP | Wave 3B | End of Month 10 |
| Customer Self-Service Portal | SYS-10 CSP | Wave 3B | End of Month 9 |
| SYS-03 HDW: Read/Write Split | SYS-03 HDW | Partial (accelerated) | End of Month 8 (write split only) |

### 6.3 Technical Deliverables — Month by Month

#### Month 7: Wave 3A — Foundation and Data Pipeline Start (January 2027)

**SYS-04 RDMS — Reference Data Management System:**

SQL Server 2012 (EOL) → Azure SQL Managed Instance. Reference data is the dependency for SYS-02 and SYS-05; it must migrate first.

```
MIGRATION SEQUENCE:
Week 1: Deploy Azure SQL MI (General Purpose, 4 vCores) in EU and US subscriptions
         Enable Azure Database Migration Service (DMS) for schema migration
         Migrate schema + static reference tables (no data, just structure first)

Week 2: DMS continuous sync begins — on-premise SQL Server 2012 → Azure SQL MI
         Replication lag target: < 30 seconds
         Data validation: row count + checksum validation on 100% of tables

Week 3: Application read traffic redirected to Azure SQL MI (writes still on-premise)
         Monitor query performance: all queries within 110% of on-premise baseline

Week 4: Full cutover — writes to Azure SQL MI
         On-premise SQL Server 2012: read-only for 30-day reference
         Decommission: Day 31 after cutover
```

**SYS-03 HDW Oracle — Write Split (Accelerated Optimization):**

Per the FinOps optimization strategy, routing all new writes to Azure SQL Hyperscale before the full data migration enables a 75% Oracle vCPU reduction from Month 8:

```
Month 7 Action: Deploy Azure SQL Hyperscale (16 vCores) in EU subscription
                Configure data access API layer (DAL) — all new writes to Hyperscale
                Historical reads: still served from Oracle 19c (read-only path)

Month 8 Result: Oracle 19c vCPU reduced from 32 → 8 vCores
                License cost reduction: $880K/year × 75% = $660K/year saving
                Full Oracle decommission: Phase 3 (2028–2029, out of scope for 12 months)
```

#### Month 8: Wave 3A — Data Pipeline Migration (February 2027)

**SYS-02 RTPE — Real-Time Processing Engine (Java 8 → Java 17 on Azure Event Hubs):**

The RTPE consumes market data feeds and normalizes them for downstream consumers. This is the core data pipeline and the most complex migration in Phase 3.

```
CURRENT ARCHITECTURE:
  Market Data (SYS-01) → [on-premise Kafka] → SYS-02 Java 8 consumer → Normalized DB

TARGET ARCHITECTURE:
  Market Data (SYS-01) → [on-premise Kafka] → [Azure Event Hubs Premium] → 
  SYS-02 Java 17 ACA consumer → Azure Event Hubs (normalized events) → downstream

MIGRATION APPROACH (8-week parallel run):
  Week 1-2: Deploy Azure Event Hubs Premium (EU + US, 4 partitions per jurisdiction)
             Configure Kafka compatibility layer (Event Hubs is Kafka-compatible)
             No application change in Phase 1 — Kafka protocol preserved

  Week 3-4: Deploy SYS-02 Java 17 microservice on Azure Container Apps
             Shadow mode: consume same Kafka topic as on-premise Java 8 consumer
             Compare normalized output: must match on-premise within 0.001% tolerance

  Week 5-6: Route 10% of events to Azure consumer; 90% to on-premise
             Monitor: data freshness, normalization accuracy, consumer group lag

  Week 7-8: 100% of events to Azure consumer
             On-premise Java 8 consumer: standby (retained 30 days)
             Decommission: Month 9
```

**SYS-05 DQVE — Data Quality Validation Engine:**

Follows SYS-02 (dependency: validates normalized output from RTPE). Simpler migration: Java 8 stateless service → Java 17 on ACA.

```
Migration: Lift-and-shift to ACA → Java 17 upgrade → Kafka output to Event Hubs
Parallel run: 2 weeks (shorter — stateless, easier to validate)
Rollback: Route Kafka consumer group back to on-premise service (< 5 minutes)
```

#### Month 9: Wave 3B — Customer-Facing Applications (March 2027)

**SYS-10 CSP — Customer Self-Service Portal:**

Angular frontend + Java backend → Next.js + TypeScript on Azure Static Web Apps + Azure Container Apps backend.

```
MIGRATION APPROACH:
  Phase 1 (Month 9 Week 1-2): Deploy new Next.js portal in Azure
                               Feature parity with current Angular portal
                               New Entra ID SSO (Entra ID External Identities for customer login)
                               Old portal remains live

  Phase 2 (Month 9 Week 3-4): Dark launch — 5% of customers see new portal
                               A/B test via Azure Front Door header-based routing
                               Collect NPS and bug reports

  Phase 3 (Month 10 Week 1): 100% traffic to new portal
                              Old portal retained 30 days
                              Old Java backend decommissioned

CUSTOMER COMMUNICATION:
  Month 8, Week 4: Customer email "New portal preview available" (opt-in link)
  Month 9, Week 1: Customer success outreach to top 20 accounts (hands-on walkthrough)
  Month 9, Week 3: Announcement "New portal is now your default" (with migration guide)
  Month 10: Legacy portal sunset notice (30-day grace)
```

**API Contract Validation — All Wave 3A Systems:**

Before any Phase 3B workload starts, run full API contract regression:
- [ ] Postman/Newman: 100% of documented API endpoints tested against APIM
- [ ] Response schema comparison: Azure vs. on-premise response bodies match
- [ ] Performance: p95 latency ≤ on-premise baseline + 8ms APIM overhead
- [ ] Authentication: all API key + OAuth flows validated
- [ ] Rate limiting: no throttling errors below documented quotas

#### Month 10: Wave 3B — Real-Time Distribution (April 2027)

**SYS-08 RDDP — Real-Time Data Distribution Platform:**

This is the customer-facing data delivery system — 8 enterprise customers consume binary feeds via this system. Highest customer-impact migration in Phase 3.

```
CURRENT STATE: Python 3.8 gRPC server on-premise, 8 dedicated binary feed clients

MIGRATION APPROACH:
  Week 1: Deploy SYS-08 Python 3.12 on Azure Container Apps (gRPC preserved)
           Test with 2 internal test clients (no customer exposure)
           Validate: feed latency < 10ms, data fidelity 100%

  Week 2: Customer migration — 2 lowest-risk customers (mutual agreement)
           Dedicated customer success engineer during migration window
           Old feed endpoint kept live for both customers (parallel run, 2 weeks)

  Week 3: 4 more customers migrated (total 6/8)
           Monitoring: per-customer feed health dashboard (Azure Monitor)
           SLA validation: each customer's existing SLA targets must be met

  Week 4: Final 2 customers migrated (total 8/8)
           Legacy Python 3.8 server: standby 30 days
           Month 10 complete: all 8 customers on Azure-native feed

BINARY FEED CUSTOMER COMMUNICATION (8 customers):
  Month 9, Week 1: Migration guide sent + dedicated migration call scheduled
  Month 9, Week 3: Migration window confirmed per customer
  Month 10, Week 1-4: Customer-specific migration execution (with CSM present)
  Month 10, End: Migration completion certificate (contract evidence for SOC 2)
```

**SYS-03 HDW Oracle License Reduction (Month 10):**
- Oracle vCPU reduction from 32 → 8 effective (all new writes to Azure SQL Hyperscale)
- Oracle support contract renegotiation: $880K → $220K/year
- Annual saving: $660,000 — recognized from Month 10 onward

### 6.4 Phase 3 Risk Register

| Risk ID | Risk | Probability | Impact | Mitigation |
|---------|------|------------|--------|-----------|
| R3-01 | SYS-02 RTPE data normalization divergence in shadow mode | Medium | Critical | Halt migration until root cause resolved; extend parallel run; never force cutover with open discrepancies |
| R3-02 | Azure SQL MI performance worse than SQL Server 2012 (query plan regression) | Medium | High | Query store analysis pre-migration; force compatible compat level (150); index rebuild post-migration |
| R3-03 | Binary feed customer refuses migration window (contractual) | Low | High | Contract review (VP Sales + Legal) confirms migration is within agreed change control; dedicated CSM support |
| R3-04 | Event Hubs consumer group lag builds under peak load | Medium | High | Load test at 3× peak throughput in staging; autoscale consumer replicas on KEDA lag metric |
| R3-05 | APIM backend swap disrupts API consumers on cutover | Low | High | Blue-green backend deployment in APIM; monitor error rate for 15 min before old backend removed |
| R3-06 | Oracle write-split causes data consistency issue (dual-write period) | Medium | Critical | Saga pattern with compensating transactions; 72-hour monitoring post-split with DBA on-call |
| R3-07 | Phase 3 budget overrun due to extended parallel run periods | Medium | Medium | FinOps engineer tracks daily spend; reserve 20% budget contingency |

### 6.5 Phase 3 Rollback Plan

| Component | Rollback Trigger | Rollback Action | Time |
|-----------|-----------------|-----------------|------|
| SYS-04 RDMS | Query latency >150ms p95 | APIM backend swap to on-premise SQL Server 2012 (DNS: 5-min) | 10 minutes |
| SYS-02 RTPE | Normalization discrepancy >0.001% | Route 100% Kafka consumer to on-premise Java 8 consumer | 5 minutes |
| SYS-08 RDDP (per customer) | Feed latency >10ms or gap >1 second | Revert customer to on-premise feed endpoint | Per customer: 5 minutes |
| SYS-10 CSP | Customer-facing errors > 0.1% | Azure Front Door: route 100% to old portal | 2 minutes |
| Oracle write-split | Data consistency failure | Disable Azure SQL Hyperscale writes; restore Oracle as primary | 15 minutes (DBA on-call) |

### 6.6 Phase 3 Resource Requirements

| Resource | Quantity | Duration | Cost |
|----------|----------|----------|------|
| Senior Migration Engineers | 3.0 FTE | 4 months | $185,000 |
| Java/Python Migration Engineers | 3.0 FTE | 4 months | $185,000 |
| DBA (SQL MI + Oracle write-split) | 1.5 FTE | 4 months | $92,500 |
| Customer Success Engineers | 2.0 FTE | 2 months | $60,000 |
| External: Azure DMS specialist | 0.5 FTE | 2 months | $24,000 |
| Azure infrastructure costs (Month 7–10) | — | 4 months | $310,000 |
| **Phase 3 Total** | | | **$856,500** |

### 6.7 Phase 3 Success Criteria

| Criterion | Target |
|-----------|--------|
| SYS-02 normalization accuracy | 100% match (shadow mode, 14 consecutive days) |
| API latency (all migrated systems) | p95 < 100ms |
| Binary feed latency (SYS-08) | < 10ms per customer SLA |
| Customer portal migration | 100% of customers (8 binary + portal users) on Azure |
| Data integrity (SYS-04 reference data) | 100% row-count + checksum match |
| Oracle license cost reduction | $660K/year saving recognized (write-split complete) |
| Zero planned downtime | No P1 incidents attributable to migration actions |
| Rollback capability | All Phase 3 systems tested rollback ≤ stated SLAs |

### 6.8 Phase 3 Executive Checkpoint

**Milestone M3.0 — Phase 3 Complete Review (End of Month 10)**

1. Core platform cloud-primary: confirmed ✓/✗
2. All 8 binary feed customers migrated: confirmed ✓/✗
3. Oracle write-split + $660K/year saving recognized: ✓/✗
4. Zero customer-impacting incidents in Phase 3: ✓/✗
5. Cumulative 10-month spend vs. plan
6. Phase 4 readiness review

**Board reporting message:**  
*"DataVault's core data platform is now cloud-primary on Microsoft Azure. All customer-facing APIs, real-time data feeds, and the customer portal are serving production traffic from Azure. All 8 enterprise binary feed customers have migrated without a single SLA breach. Oracle licensing costs have been reduced by $660,000 per year — ahead of plan. We enter the final phase of the 12-month program with strong momentum and no material technical debt."*

---

## 7. Phase 4: Cutover and Optimization — Months 11–12 (May–June 2027)

### 7.1 Phase Objective

Complete the remaining supporting-system migrations within the 12-month window, harden production operations, establish the FinOps optimization cadence, certify SOC 2 readiness, and formally present the program results to the Board.

### 7.2 Systems in Scope

| System | SYS Ref | Action | Completion Target |
|--------|---------|--------|-------------------|
| Reporting & Analytics Engine | SYS-09 RAE | Tableau Server → Power BI Premium + Synapse Analytics | End of Month 11 |
| Billing & Subscription Management | SYS-13 BSM | Migrate to Stripe/Zuora cloud billing | End of Month 11 |
| Customer Onboarding & Contract Management | SYS-12 COCM | Modern workflow platform on Azure | End of Month 12 |
| Internal Analytics & BI | SYS-17 IABI | Crystal Reports + SSRS → Power BI cloud | End of Month 11 |
| Splunk decommission | SYS-14 | Final Splunk license elimination (Sentinel fully operational) | End of Month 11 |

### 7.3 Technical Deliverables — Month by Month

#### Month 11: Supporting System Migration Sweep (May 2027)

**SYS-09 RAE — Reporting & Analytics:**
- Tableau Server (on-premise) → Power BI Premium Per Capacity + Synapse Analytics
- All existing Tableau reports converted to Power BI (migration tool: Tableau-to-Power BI converter)
- Synapse Analytics for heavy aggregate queries (replaces Oracle reporting queries)
- Annual saving: $132,000 (Tableau → Power BI) + $216,000 (Splunk → Sentinel)

**SYS-13 BSM — Billing Migration:**
- Migrate billing data to Stripe (or Zuora — TBD by Finance team)
- Historical billing data exported and archived in Azure Blob (WORM, 7-year SOX retention)
- Customer invoicing API updated via APIM (no customer-facing change — APIM backend swap)

**SYS-17 IABI — Internal BI:**
- Crystal Reports + SSRS retired; Power BI Embedded deployed for embedded analytics in SYS-10 portal
- Annual saving: $30,000 (Crystal Reports) + $38,000 (SSRS hosting)

**Splunk Decommission:**
- Microsoft Sentinel fully operational in both jurisdictions (Phase 2)
- All SIEM use cases verified on Sentinel for 6+ months
- Splunk contract termination: annual saving $216,000
- Historical Splunk data exported to Azure Blob (WORM archive)

#### Month 12: Governance Hardening and SOC 2 Readiness (June 2027)

**SOC 2 Type II Readiness Assessment:**

```
SOC 2 OBSERVATION PERIOD STRATEGY:
  Auditor engaged: Month 10 (pre-engagement)
  Observation period start: Month 11 (auditor observes operations for 6 months)
  Observation period end: April 2028 (6 months)
  SOC 2 Type II report: May 2028

MONTH 12 READINESS ACTIONS:
  CC1.1-CC1.5: Control environment — policies finalized and published
  CC2.1-CC2.3: Communication — security policies communicated to all staff
  CC3.1-CC3.4: Risk assessment — completed in Month 1-2; reviewed in Month 12
  CC4.1-CC4.2: Monitoring — Azure Monitor + Sentinel fully operational (10 months of data)
  CC5.1-CC5.3: Control activities — automated via Azure Policy (10 months of evidence)
  CC6.1-CC6.8: Logical access — Entra ID PIM evidence (10 months of audit logs)
  CC7.1-CC7.5: System operations — incident management (10 months of records)
  CC8.1:       Change management — all changes tracked in GitHub + ADO (10 months)
  A1.1-A1.3:   Availability — SLO evidence (10 months of Azure Monitor SLO data)
  C1.1-C1.2:   Confidentiality — CMK encryption + data classification evidence
```

**FinOps Program Launch:**

Month 12 formally establishes the FinOps operational cadence:
- [ ] First Reserved Instance purchase: 1-year RI for Phase 1 workloads (stable for 6+ months)
- [ ] Azure Advisor right-sizing review #1 (90+ days of utilization data available)
- [ ] First monthly cloud cost report published to CFO (showback model)
- [ ] InfraCost CI/CD integration live in all GitHub Actions pipelines
- [ ] FinOps quarterly cadence calendar established

**SYS-12 COCM — Customer Onboarding Workflow:**
- Legacy onboarding platform → Azure Logic Apps + Power Automate workflow
- Customer contract data: migrated to Azure SQL and WORM-archived
- Integration with SYS-11 entitlement engine (automatic entitlement provisioning on contract sign)

**Program Closure and Board Presentation:**

| Closure Activity | Owner | Week |
|-----------------|-------|------|
| Final program retrospective | PMO | Month 12, Week 1 |
| Technical debt register handoff (remaining deferred systems) | CTO | Month 12, Week 2 |
| Cost savings actualization (Month 1–12 actual vs. projected) | CFO + FinOps | Month 12, Week 2 |
| DR strategy validation (full DR test for all migrated systems) | CISO | Month 12, Week 3 |
| Board presentation: 12-month program results | CEO + CTO + CFO | Month 12, Week 4 |
| Program transition to BAU operations | PMO → Platform Team | Month 12, Week 4 |

### 7.4 Phase 4 Success Criteria

| Criterion | Target |
|-----------|--------|
| Splunk decommission | License eliminated; $216K/year saving recognized |
| Power BI migration | All Tableau + Crystal + SSRS reports live on Power BI |
| SOC 2 readiness | Auditor pre-assessment: no critical gaps identified |
| Reserved instance coverage | ≥ 30% of cloud compute on 1-year RI |
| First right-sizing action | At least 1 right-sizing implemented and validated |
| COGS improvement (annualized) | Infrastructure COGS < 16% of ARR |
| DR test | Full DR test passed for all 12 migrated systems |
| Program budget | 12-month total within 15% of plan ($4,110,000 planned) |

### 7.5 Phase 4 Executive Checkpoint

**Milestone M4.0 — 12-Month Program Complete Review (End of Month 12)**

**Board-level presentation deck: 12-Month Migration Program Results**

```
SLIDE 1: Executive Summary
  "12 months, 12 systems migrated, zero customer SLA breaches, 
   $1.84M/year cost reduction realized."

SLIDE 2: What We Delivered
  ✅ 12 of 20 systems migrated or decommissioned
  ✅ 100% of privileged access requires MFA + JIT (was 0%)
  ✅ Java 6 (EOL 2013) eliminated
  ✅ Python 2.7 (EOL 2020) eliminated
  ✅ SQL Server 2012 (EOL) eliminated
  ✅ 800+ credentials now auto-rotating in Key Vault (was: hardcoded)
  ✅ Oracle license reduced 75% ($660K/year saving)
  ✅ All 8 binary feed customers migrated without SLA breach
  ✅ Zero unplanned customer downtime
  ✅ SOC 2 Type II observation period underway

SLIDE 3: Financial Results
  Investment: $3.94M (vs. $4.11M plan — 4.2% under budget)
  Annualized saving unlocked: $1.84M/year
  Break-even trajectory: Month 28 (ahead of Month 31 forecast)
  Infrastructure COGS: 22.8% ARR → 16.9% ARR

SLIDE 4: Remaining Program (Months 13+)
  Phase 3 (2028): Oracle historical data migration, SYS-15, SYS-19
  Phase 4 (2029-30): IBM z14 COBOL decommission, exchange co-location
  Full program break-even: Month 31 (confirmed on track)

SLIDE 5: Next 12 Months — Key Decisions Required
  [See Roadmap section 11 — Months 13–24 outlook]
```

---

## 8. Critical Path Analysis

### 8.1 Full 12-Month Critical Path

The following dependencies define the critical path. Any delay on a critical path item delays subsequent milestones with no float.

```
CRITICAL PATH (longest path — any delay slips program completion):

[Pre-M1] ExpressRoute order ──────────────► M1: ExpressRoute live
                                                      │
M1: Azure subscriptions + Management Group ──────────► M1: Policy + governance live
                                                              │
M1: VNet + Firewall ─────────────────────────────────► M1: Network baseline
                                                              │
M2: Entra ID Connect (shadow sync, 4 weeks) ─────────► M2: Entra ID enforcement live
                │                                              │
M2: Key Vault + credential migration ────────────────► M3: All P0/P1 creds migrated
                                                              │
M3: APIM façade live ────────────────────────────────► M4: Dev/test migration safe
                │                                              │
M4: Azure Monitor + observability ───────────────────► M7: Critical workload monitoring
                                                              │
M5-M6: SYS-11 entitlement engine (shadow mode 5 weeks) ─► M6: Entitlement on Azure
                                                              │
M7: SYS-04 RDMS migration (dependency for SYS-02) ──► M8: Reference data on Azure
                │
M8: SYS-02 RTPE (shadow mode 8 weeks) ────────────────────────────────────────────►
M8: SYS-05 DQVE ──────────────────────────────────────────────────────────────────► M10: Data pipeline cloud-primary
                                                              │
M8: Oracle write-split ──────────────────────────────► M10: Oracle license reduction
                                                              │
M9: SYS-10 CSP ──────────────────────────────────────► M9: Customer portal on Azure
                                                              │
M10: SYS-08 RDDP (per-customer, 4 weeks) ────────────► M10: All feeds on Azure
                                                              │
M11: SYS-09, SYS-13, SYS-17 + Splunk decommission ──► M11: Supporting systems complete
                                                              │
M12: SYS-12 + SOC 2 readiness + FinOps launch ───────► M12: PROGRAM COMPLETE
```

### 8.2 Float Analysis

| Activity | Total Float | Critical? | Risk if Delayed |
|----------|------------|-----------|-----------------|
| ExpressRoute provisioning | 0 days | **CRITICAL** | Delays ALL cloud networking |
| Entra ID Connect shadow sync | 0 days | **CRITICAL** | Delays IAM cutover and Phase 2 |
| APIM façade deployment | 0 days | **CRITICAL** | Delays all customer-facing migrations |
| SYS-11 shadow mode (5 weeks) | 0 days | **CRITICAL** | Delays core pipeline (SYS-02 dependency) |
| SYS-02 RTPE shadow mode (8 weeks) | 0 days | **CRITICAL** | Delays all downstream consumers |
| SYS-04 RDMS migration | 5 days | Near-critical | Delays SYS-02, SYS-05 start |
| SYS-10 CSP portal | 14 days | Non-critical | Independent of data pipeline |
| SYS-09 RAE (Power BI) | 21 days | Non-critical | Independent analytics system |
| SYS-13 BSM (billing) | 14 days | Non-critical | Independent of data pipeline |
| SYS-17 IABI (internal BI) | 30 days | Non-critical | Internal only, no customer impact |

### 8.3 Critical Path Risk Actions

Given zero float on five critical path items, the following pre-emptive actions are mandatory:

| Action | Deadline | Owner |
|--------|----------|-------|
| Order ExpressRoute circuits | Month -1 (June 2026, pre-program) | CTO + Procurement |
| Pre-engage Entra ID implementation partner | Month -1 | CISO |
| Pre-stage APIM Premium licenses | Month -1 | Platform Lead |
| Identify SYS-11 migration engineer (dedicated) | Month 1 | Engineering VP |
| Identify SYS-02 RTPE migration lead (Java expert) | Month 2 | Engineering VP |

---

## 9. Dependency Matrix

### 9.1 System-to-System Dependencies

| System | Depends On | Blocks | Notes |
|--------|-----------|--------|-------|
| SYS-20 IAM | None (P0 — first) | All other migrations | Must complete before any production system moves |
| SYS-18 VDCF (Key Vault) | SYS-20 (Entra ID identity for Key Vault access) | All systems with credentials | |
| SYS-14 ALCS (Sentinel) | SYS-20 (Entra ID), Networking | SOC 2 audit trail | Phase 1 EU, Phase 2 US |
| SYS-07 APIM | SYS-20, Networking | All customer-facing migration | APIM backend swap is the migration mechanism |
| SYS-16 IMA (Monitoring) | Networking, Azure Monitor baseline | Phase 3 critical workloads | Observability required before critical systems move |
| SYS-11 DEPE | SYS-20 (Entra ID auth), SYS-07 (APIM) | SYS-08 (uses entitlement), SYS-02 (entitlement check) | |
| SYS-04 RDMS | SYS-20, SYS-16, SYS-07 | SYS-02, SYS-05 (reference data consumers) | |
| SYS-02 RTPE | SYS-04, SYS-11, SYS-16 | SYS-08, SYS-09, SYS-05 | Core data pipeline |
| SYS-05 DQVE | SYS-02, SYS-04 | None (leaf node) | |
| SYS-08 RDDP | SYS-02, SYS-11 | Customer binary feeds | 8 customer migrations required |
| SYS-10 CSP | SYS-20 (SSO), SYS-11 (entitlement), SYS-07 (APIM) | None | Customer portal |
| SYS-09 RAE | SYS-02 (data source), SYS-04 (reference) | None | Analytics |
| SYS-13 BSM | SYS-20 (identity) | None | Billing |
| SYS-12 COCM | SYS-11 (entitlement provisioning), SYS-13 (billing) | None | Onboarding |
| SYS-17 IABI | SYS-09 (data source) | None | Internal BI |

### 9.2 External Dependency Register

| Dependency | Type | Owner | Lead Time | Risk if Late |
|-----------|------|-------|-----------|-------------|
| ExpressRoute circuits (EU + US) | Azure / Telco vendor | Procurement | 4–8 weeks | Delays ALL Phase 1 networking |
| Entra ID migration partner | External consultant | CISO | 2 weeks | Delays SYS-20 cutover |
| Oracle support contract renegotiation | Legal + Oracle | CFO + Legal | 4 weeks | Delays $660K/year saving recognition |
| Customer DPA amendments (GDPR) | Legal | Legal + VP Sales | 6–8 weeks | Must complete before EU customer data touches Azure |
| SOC 2 auditor engagement | External auditor | CISO | 4 weeks | Delays observation period start |
| Exchange co-location notice (NYSE, LSE) | Exchange agreements | VP Product | 90 days | Affects SYS-01 MDFH (Phase 4, not this program) |
| Binary feed customer migration agreements | Customer contracts | VP Customer Success | 4 weeks per customer | Blocks SYS-08 RDDP per-customer migration |

---

## 10. Program Risk Register

### 10.1 Full Risk Register

| Risk ID | Phase | Risk Description | Probability | Impact | Score | Mitigation | Contingency | Owner |
|---------|-------|-----------------|------------|--------|-------|-----------|-------------|-------|
| R-001 | Pre-1 | ExpressRoute provisioning >8 weeks | High | Critical | 🔴 20 | Order in Month -1; VPN Gateway as fallback | Accept 4-week delay with VPN fallback | Platform Lead |
| R-002 | 1 | Entra ID attribute mapping breaks app auth | Medium | High | 🔴 15 | 4-week shadow sync; emergency rollback procedure | Restore LDAP authentication (15 min) | IAM Lead |
| R-003 | 1 | Azure Policy DENY causes operational disruption | Medium | Medium | 🟡 9 | Audit mode 1 week before DENY; exception SLA 2hr | Policy exemption procedure (CISO approved) | Platform Lead |
| R-004 | 2 | SYS-11 entitlement shadow mode reveals regressions | Medium | Critical | 🔴 20 | Halt migration until resolved; extend parallel run | Never cut over with open discrepancies | Wave Lead |
| R-005 | 3 | SYS-02 RTPE normalization discrepancy > tolerance | Medium | Critical | 🔴 20 | 8-week shadow mode; automated comparison | Halt migration; root cause analysis | DBA + Wave Lead |
| R-006 | 3 | Oracle write-split causes data consistency issue | Medium | Critical | 🔴 20 | Saga pattern; 72-hour DBA monitoring post-split | Restore Oracle as primary (15 min) | DBA |
| R-007 | 3 | Binary feed customer refuses migration window | Low | High | 🟡 10 | Legal review of contract (90-day change notice right) | Extend old feed endpoint (no decommission) | VP Customer Success |
| R-008 | 3 | SYS-04 SQL MI performance regression | Medium | High | 🟡 15 | Query store analysis; load test in staging | APIM backend rollback to on-premise (10 min) | DBA |
| R-009 | All | Key engineering staff departure during program | Low | High | 🟡 10 | Retention packages for 8 key engineers; knowledge base | Cross-train backup for each critical role | Engineering VP |
| R-010 | All | Program budget overrun >15% | Medium | High | 🟡 12 | 20% contingency buffer; weekly FinOps tracking | CFO + Board approval for additional budget | CFO |
| R-011 | All | Customer-reported SLA breach during migration | Low | Critical | 🟡 15 | No migration during market hours; 24hr notice before any customer-touching change | SLA credit + executive escalation | VP Customer Success |
| R-012 | All | GDPR audit triggered during migration | Low | High | 🟡 10 | Compliance controls active from Month 1; DPA amendments complete | Legal + CISO response team; pre-prepared evidence pack | CISO |
| R-013 | 4 | SOC 2 readiness assessment finds critical gaps | Low | High | 🟡 10 | CISO pre-assessment in Month 10; remediation buffer in Month 11 | Delay auditor engagement start; 2-month remediation | CISO |
| R-014 | All | Ransomware attack during migration (elevated risk period) | Low | Critical | 🟡 15 | Resource Guard in separate tenant from Day 1; Sentinel ransomware detection rules | DR playbook execution; clean-room recovery | CISO |

### 10.2 Risk Treatment Summary

| Risk Level | Count | Treatment |
|-----------|-------|-----------|
| 🔴 Critical (score ≥ 20) | 4 | Active mitigation + weekly tracking at steering committee |
| 🟡 High (score 10–19) | 10 | Mitigation in place + bi-weekly tracking |
| 🟢 Medium (score <10) | 0 | Monitoring |

---

## 11. Change Management and Stakeholder Communication

### 11.1 Communication Plan

| Audience | Channel | Frequency | Owner | Content |
|---------|---------|-----------|-------|---------|
| Board | Monthly steering report + quarterly deck | Monthly | CEO + CTO | KPI dashboard, financial position, risk summary |
| CTO / CISO / CFO | Steering committee | Bi-weekly | PMO | Detailed progress, decisions, risk review |
| Engineering team (80 engineers) | All-hands + Slack #migration-program | Monthly + as needed | CTO | Technical progress, what's changing for them, tooling updates |
| Enterprise customers (top 20) | Dedicated CSM + written notice | Per-milestone | VP Customer Success | 30-day advance notice for any customer-touching change; migration guides |
| Binary feed customers (8) | 1:1 with CSM + migration guide | 6 weeks before migration | VP Customer Success | Dedicated migration plan, support contact, rollback guarantee |
| All customers | Status page + email | On incident only | Communications | Real-time status updates on any service degradation |
| Staff (all 350) | Company all-hands | Quarterly | CEO | Program vision, why it matters, timeline |

### 11.2 Customer Change Notice Standard

All customer-touching changes require a change notice 30 days in advance, following this template:

```
SUBJECT: DataVault Platform Update — [Change Description] — [Date]

Dear [Customer Name],

We are making an improvement to [system/API/endpoint] on [date].

WHAT IS CHANGING: [Specific technical change — e.g., "Your data feed endpoint 
will move from feeds.datavault.com to feeds-v2.datavault.com"]

WHAT IS NOT CHANGING: [Everything preserved — e.g., "Feed format, schema, 
latency SLA, and your existing API credentials are unchanged"]

WHAT YOU NEED TO DO: [Customer action required, if any — e.g., "No action 
required" or "Update your connection string to the new endpoint by [date]"]

MIGRATION SUPPORT: Your dedicated Customer Success Manager [Name] will 
contact you on [date] to schedule a migration call.

ROLLBACK GUARANTEE: If you experience any issue, we will revert to your 
current configuration within [X] minutes.

Questions? Contact [CSM email] or [support@datavault.com]

[CTO Signature]
```

### 11.3 Internal Engineering Change Management

| Principle | Implementation |
|-----------|---------------|
| No surprise migrations | Engineers own their system migration; changes announced 2 weeks in advance in team standups |
| Migration runbook ownership | Wave Lead owns runbook; primary engineer authors it; CISO reviews security sections |
| Change freeze windows | No production changes in final 48 hours before phase gate review |
| Migration office hours | PMO holds 2hr/week open session for engineers to raise blockers |
| Blameless post-mortems | Every P1 incident during migration gets a blameless post-mortem within 48 hours |

---

## 12. KPI Tracking Dashboard

### 12.1 Migration Health KPIs (Weekly)

| KPI | Definition | Target | Red Threshold |
|-----|-----------|--------|---------------|
| Migration Velocity | Systems migrated YTD vs. plan | On schedule (± 1 system) | >2 systems behind plan |
| API Latency | p95 API response time via APIM | < 100ms | > 130ms |
| Availability | % uptime across all migrated systems | ≥ 99.9% | < 99.5% |
| Customer Incidents | P1/P2 incidents attributable to migration | 0 | Any P1 |
| Data Integrity | Checksum match rate on migrated data | 100% | < 100% |
| Rollback Readiness | % of migrated systems with tested rollback | 100% | < 90% |
| Parallel Run Health | Discrepancy rate (shadow vs. live) | 0% | Any discrepancy |

### 12.2 Financial KPIs (Monthly)

| KPI | Target M6 | Target M12 |
|-----|-----------|------------|
| 12-month budget variance | < 10% | < 15% |
| Cloud spend vs. forecast | ± 8% | ± 10% |
| Annualized cost saving recognized | $420K | $1,840K |
| Infrastructure COGS % ARR | 23.1% | 16.9% |
| Untagged resources | 0 | 0 |
| RI coverage | 0% (no RI yet — insufficient utilization data) | ≥ 30% |

### 12.3 Security and Compliance KPIs (Monthly)

| KPI | Target |
|-----|--------|
| MFA coverage (all users) | ≥ 97% |
| Privileged access on PIM | 100% |
| WORM audit log coverage | 100% of cloud resources |
| Credentials in Key Vault | 100% (by Month 4) |
| Open critical/high Defender findings | 0 |
| Azure Policy compliance score | ≥ 98% |
| Data residency policy violations | 0 |
| CVE exposure (EOL systems eliminated) | Java 6: eliminated M6; Python 2.7: eliminated M2; SQL 2012: eliminated M8 |

### 12.4 Program KPI Executive Dashboard (Board Format)

```
MONTH: [Current Month] / 12            PROGRAM STATUS: 🟢 ON TRACK / 🟡 AT RISK / 🔴 DELAYED

┌─────────────────────────────────────────────────────────────────────────────┐
│  MIGRATION PROGRESS                          FINANCIAL POSITION              │
│  Systems migrated: [X] / 12 planned         Budget YTD: $[X]K / $[X]K plan │
│  Phases complete:  [X] / 4                  Annualized saving: $[X]K/yr     │
│  Systems on critical path: ON SCHEDULE      Forecast to complete: $[X]K     │
│                                                                             │
│  AVAILABILITY                                SECURITY POSTURE               │
│  30-day uptime: [X.X]%                      Open critical findings: [X]     │
│  P1 incidents (migration-related): [X]      Policy compliance: [X]%        │
│  Customer SLA breaches: [X]                 MFA coverage: [X]%             │
│                                                                             │
│  COMPLIANCE                                  CUSTOMER IMPACT                │
│  WORM log coverage: [X]%                    Change notices sent: [X]       │
│  SOC 2 readiness (CISO rating): [RAG]       Customer incidents: [X]        │
│  DPA amendments complete: [X] / [total]     Satisfaction score: [X]/10     │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 13. Executive Milestone Calendar

### 13.1 12-Month Milestone Timeline

```
2026                                           2027
J    A    S    O    N    D    J    F    M    A    M    J
│    │    │    │    │    │    │    │    │    │    │    │
●────●────●────●────●────●────●────●────●────●────●────●
│    │    │    │    │    │    │    │    │    │    │    │
│    │    │    │    │    │    │    │    │    │    │    │
│ M1 │ M2 │ M3 │ M4 │ M5 │ M6 │ M7 │ M8 │ M9 │M10 │M11 │M12
│    │    │    │    │    │    │    │    │    │    │    │
★    ★    ★    ★    ★    ★    ★    ★    ★    ★    ★    ★
│    │    │    │    │    │    │    │    │    │    │    │
LZ  IAM APIM Dev  ENT  P2  Ref  Data CSP Feed Supp SOC2
     ↑         ↑   ↑    ↑   DB  Pipe  ↑    ↑    ↑   +
   Entra     Dev  Ent  Gate    Gate   ↑   Gate  Gate Opt
   Live     Test  EOL  M2  Cloud  M3  Cust      M4  Gate
             Go   Gate         Prim       Mig        M4
```

### 13.2 Key Milestone Summary

| Milestone | Month | Date | Description | Audience |
|-----------|-------|------|-------------|----------|
| **KM-00** | Pre-M1 | June 2026 | ExpressRoute circuits ordered; Entra ID partner engaged | CTO |
| **KM-01** | M1 | July 31 | Azure landing zone live (EU + US) | CTO, Board |
| **KM-02** | M2 | Aug 31 | Zero-trust IAM live: MFA + PIM on all privileged access | CISO, CTO |
| **KM-03** | M3 | Sep 30 | APIM façade live: API preservation layer protecting all customer contracts | CTO, VP Customer Success |
| **KM-04** | M3 | Sep 30 | **Phase 1 Gate Review** | Full Steering Committee |
| **KM-05** | M4 | Oct 31 | Developer environments migrated: all 80 engineers on Azure tooling | CTO, Engineering VP |
| **KM-06** | M6 | Dec 31 | Java 6 + Python 2.7 eliminated; entitlement engine cloud-native | CISO, CTO |
| **KM-07** | M6 | Dec 31 | **Phase 2 Gate Review** | Full Steering Committee |
| **KM-08** | M8 | Feb 28 | Core data pipeline cloud-primary (SYS-02, SYS-04, SYS-05) | CTO, Board |
| **KM-09** | M8 | Feb 28 | Oracle license cost reduced by $660K/year | CFO, Board |
| **KM-10** | M9 | Mar 31 | Customer portal live on Azure (SYS-10) | VP Customer Success |
| **KM-11** | M10 | Apr 30 | All 8 binary feed customers migrated | CEO, VP Customer Success, Board |
| **KM-12** | M10 | Apr 30 | **Phase 3 Gate Review** | Full Steering Committee |
| **KM-13** | M11 | May 31 | Splunk decommissioned ($216K/year saving); Power BI live | CFO, CISO |
| **KM-14** | M12 | Jun 30 | SOC 2 Type II observation period begun | CISO, Board |
| **KM-15** | M12 | Jun 30 | FinOps program launched; first RI purchased | CFO |
| **KM-16** | M12 | Jun 30 | **Program Complete — Board Presentation** | CEO, CTO, CFO, Board |

---

## 14. 12-Month Investment and Savings Summary

### 14.1 Investment by Phase

| Phase | Period | Systems | Investment |
|-------|--------|---------|-----------|
| Phase 1: Foundation | M1–M3 | 4 systems + infrastructure | $318,417 |
| Phase 2: Non-Critical | M4–M6 | 3 systems + dev/test | $527,583 |
| Phase 3: Critical | M7–M10 | 5 systems + Oracle split | $856,500 |
| Phase 4: Cutover + Optimization | M11–M12 | 4 systems + governance | $442,500 |
| PMO overhead (12 months, 5 FTE) | M1–M12 | Program management | $855,000 |
| Contingency (20%) | | | $1,000,000 |
| **12-Month Total Budget** | | | **$4,000,000** |

*Note: TCO model Phase 0 + Phase 1 total is $4,110,000 over 18 months. This 12-month roadmap represents the first $4.0M tranche, with Phase 1 Decoupling continuing into Month 13+.*

### 14.2 Savings Realized by Month 12 (Annualized)

| Saving Category | Annual Amount | Recognized From |
|-----------------|---------------|----------------|
| Oracle license reduction (write-split) | $660,000 | Month 10 |
| Splunk license elimination | $216,000 | Month 11 |
| Tableau → Power BI | $132,000 | Month 11 |
| Crystal Reports + SSRS elimination | $68,000 | Month 11 |
| On-premise LDAP server decommission | $42,000 | Month 2 |
| Python 2.7 server decommission | $28,000 | Month 2 |
| SQL Server 2012 license elimination | $72,000 | Month 8 |
| Infra FTE reduction (0.5 FTE) | $90,000 | Month 6 |
| Nagios license elimination | $24,000 | Month 4 |
| Dev/Test subscription saving | $56,000 | Month 4 |
| LTO tape reduction (partial) | $14,000 | Month 6 |
| Offsite DR vault elimination | $16,000 | Month 1 |
| Dev backup compression | $8,000 | Month 1 |
| **Total Annualized Saving (by Month 12)** | **$1,426,000** | |
| **Plus: FinOps optimization (first RI purchase)** | **$124,000** | Month 12 |
| **Total Annual Run Rate Saving** | **$1,550,000** | |

### 14.3 Month-by-Month Budget Burn

| Month | Planned Spend | Cumulative |
|-------|--------------|------------|
| M1 | $180,000 | $180,000 |
| M2 | $210,000 | $390,000 |
| M3 | $180,000 | $570,000 |
| M4 | $210,000 | $780,000 |
| M5 | $240,000 | $1,020,000 |
| M6 | $210,000 | $1,230,000 |
| M7 | $300,000 | $1,530,000 |
| M8 | $380,000 | $1,910,000 |
| M9 | $320,000 | $2,230,000 |
| M10 | $310,000 | $2,540,000 |
| M11 | $360,000 | $2,900,000 |
| M12 | $300,000 | $3,200,000 |
| Contingency (reserve) | $800,000 | $4,000,000 |

---

## 15. Months 13–24 Outlook (Program Continuation)

The 12-month roadmap delivers the foundation and first migration waves. The following systems and workloads are explicitly deferred and documented here for program continuity planning:

| System | SYS Ref | Reason Deferred | Earliest Start | Phase |
|--------|---------|----------------|----------------|-------|
| Historical Data Warehouse (Oracle full migration) | SYS-03 HDW | 20-year data, 2.8 TB/year — 24–30 month effort | M13 (full data migration begins) | Phase 3 |
| Regulatory Reporting System | SYS-15 RRS | Oracle dependency (SYS-03 must migrate first) | M15 | Phase 3 |
| Data Archive & Retention System | SYS-19 DARS | WORM complexity; depends on Azure Purview maturity | M16 | Phase 3 |
| Market Data Feed Handler | SYS-01 MDFH | Exchange co-location agreements; 90-day notice to NYSE/LSE/CME | M19 | Phase 4 |
| Corporate Action Processing | SYS-06 CAPS | IBM z14 COBOL; specialist vendor required; 24–36 month effort | M19 | Phase 4 |

**Program continuation decision:** A Month 12 Board decision is required to formally authorize Phase 3 ($3,520,000) and Phase 4 ($4,500,000) investment. This document provides the evidence base for that decision.

---

## Appendix A: Pre-Program Checklist (Month -1: June 2026)

The following items must be completed before Month 1 begins. Failure to complete any item delays the critical path.

| Item | Owner | Due Date | Status |
|------|-------|----------|--------|
| ExpressRoute circuits ordered (EU Frankfurt + US East) | Procurement | June 1 | ☐ |
| Azure Enterprise Agreement signed / expanded | CFO + Procurement | June 7 | ☐ |
| Entra ID implementation partner contracted | CISO | June 7 | ☐ |
| Migration PMO roles filled (5 FTE) | Engineering VP + PMO | June 14 | ☐ |
| SOC 2 auditor shortlisted | CISO | June 14 | ☐ |
| Customer DPA amendment templates drafted | Legal | June 21 | ☐ |
| Binary feed customer migration schedule discussions started | VP Customer Success | June 21 | ☐ |
| Oracle support contract renewal block placed (prevent auto-renewal) | Procurement | June 28 | ☐ |
| Azure subscription naming convention and tagging taxonomy approved | CTO + CFO | June 28 | ☐ |
| Rollback governance training (all wave leads) | PMO | June 28 | ☐ |
| Board communication: program kick-off announcement | CEO | June 30 | ☐ |

---

## Appendix B: Rollback Governance Policy

**Authorization Levels:**

| Rollback Scope | Authorization Required | Maximum Decision Time |
|---------------|----------------------|-----------------------|
| Single service rollback (no customer impact) | Wave Lead | Immediate |
| Service rollback affecting <5% of customers | Wave Lead + PMO notification | 5 minutes |
| Customer-facing service rollback | Wave Lead + CTO approval | 10 minutes |
| Full phase rollback | CTO + CISO + CFO approval | 30 minutes |
| Cross-jurisdiction rollback | CTO + CISO + CEO | 60 minutes |

**Rollback Communication:**  
All rollbacks must be logged within 15 minutes in the PMO incident log. Customer-facing rollbacks trigger an immediate customer notification within 30 minutes. Post-mortem required within 48 hours. No retry of a failed migration without post-mortem completion and steering committee approval.

---

*DataVault Financial Services — 12-Month Migration Roadmap v1.0*  
*This document is the program governance baseline. Changes require CTO approval and PMO version control.*


---

# Part II — Cloud Provider Evaluation

*Provider selection analysis informing the migration roadmap above.*

# Cloud Provider Evaluation — Decision Matrix
## DataVault Financial Services
**Document Type:** Enterprise Architecture — Strategic Provider Selection
**Author:** Senior Enterprise Cloud Strategist
**Date:** 2026-04-20
**Status:** Final — Board Review
**Related:** `docs/chamath-viduranga-month2-multi-cloud-architecture.md` · `docs/chamath-viduranga-month2-tco-model.md` · `docs/chamath-viduranga-month2-compliance-requirements.md`

---

## 1. Executive Summary

DataVault Financial Services requires a primary cloud platform capable of hosting a regulated B2B financial data platform under GDPR, CCPA, and SOC 2 constraints, with hard EU/US data residency separation, enterprise-grade financial services tooling, and a credible migration path from aging on-premise infrastructure.

**Recommendation: Microsoft Azure — Overall Score 8.65/10**

| Provider | Weighted Score | Recommendation |
|----------|---------------|---------------|
| **Microsoft Azure** | **8.65 / 10** | **SELECTED — Primary Cloud Platform** |
| Amazon Web Services | 8.15 / 10 | Runner-up; viable alternative but not recommended |
| Google Cloud Platform | 7.30 / 10 | Not recommended for this use case |

Azure wins on three decisive factors that the weighted model does not fully capture: the **Azure Hybrid Benefit** saving ~$240K/year on existing Windows Server and SQL Server licenses already carried in DataVault's infrastructure; the **EU Data Boundary product** that provides a contractually enforceable data residency commitment at the infrastructure level (not just policy); and the natural alignment with DataVault's existing technology investments (.NET stack, Active Directory, SQL Server). These combine to make Azure the lowest total-risk path to both IPO-ready infrastructure and regulatory compliance.

**This recommendation is not close on compliance or cost grounds; it is close on technical breadth grounds** — AWS matches Azure on compliance certifications and migration tooling. The decision turns on financial services-specific capabilities, existing license portability, team expertise alignment, and the EU Data Boundary commitment.

---

## 2. Evaluation Scope and Methodology

### 2.1 Evaluation Scope

This evaluation covers cloud platform selection for:
- **Primary workloads:** All 20 legacy systems documented in `chamath-viduranga-month2-tech-maturity-assessment.md` as migration targets
- **Compliance boundary:** EU (GDPR) + US (CCPA + SOC 2) multi-region deployment
- **Data types:** Regulated financial market data, enterprise customer data, audit logs, reference data
- **Integration:** Hybrid connectivity with on-premise legacy systems during 24–30 month migration
- **Timeline:** 5-year operational commitment aligned with IPO window

### 2.2 Scoring Model

| Element | Specification |
|---------|--------------|
| Scale | 1–10 per criterion (1 = unacceptable; 10 = best-in-class) |
| Weights | As specified by DataVault architecture board |
| Minimum threshold | Any score < 6 in Compliance or EU Region criteria = disqualification |
| Evaluation basis | Current capabilities as of Q2 2026; GA services only (no preview) |
| Independence | Scores derived from documented capabilities, pricing calculators, and independent analyst reports — not vendor sales claims |

### 2.3 Scoring Criteria Weights

```
EVALUATION CRITERIA WEIGHTS
══════════════════════════════════════════════════════════
Criterion                     Weight    Rationale
──────────────────────────────────────────────────────────
Compliance Certifications       20%     Non-negotiable: enterprise
                                        customer contracts require
                                        SOC 2; GDPR is regulatory law

EU Region Availability          15%     Hard constraint: EU customer
                                        DPAs require data residency;
                                        architecture cannot compensate

Financial Services Features     15%     Differentiator: financial data
                                        platform has specific needs
                                        (real-time feeds, market data
                                        integrations, FINRA tooling)

Cost (5-year projection)        15%     CFO-driven: migration budget
                                        constrained; gross margin
                                        expansion is IPO narrative

Migration Tooling               10%     20 legacy systems to migrate;
                                        tooling quality = risk reduction

Team Expertise                  10%     80 engineers; retraining cost
                                        and velocity impact are real

Vendor Lock-in Risk             10%     IPO/M&A: acquirer needs to
                                        be able to continue operating
                                        without renegotiation

Support & SLA                    5%     Enterprise customers require
                                        SLA-backed uptime; provider
                                        support is secondary backstop
──────────────────────────────────────────────────────────
TOTAL                          100%
══════════════════════════════════════════════════════════
```

---

## 3. Provider Profiles

### Microsoft Azure

**Market position:** Second-largest cloud provider globally (~23% market share, 2025). Dominant in enterprise, healthcare, and financial services sectors. Microsoft's enterprise relationships give Azure natural adjacency in B2B technology stacks.

**Relevant context for DataVault:** DataVault's existing technology estate is heavily Microsoft-aligned — .NET Framework backends, SQL Server databases, Windows Server VMs, Active Directory. Azure's Hybrid Benefit program converts these existing licenses into cloud credits. The acquisition of Nuance, GitHub, and LinkedIn positions Microsoft as an enterprise-first cloud operator in ways that directly benefit DataVault's architecture.

**Financial services standing:** Azure is the declared cloud provider for Goldman Sachs, HSBC, Deutsche Bank, London Stock Exchange Group, Nasdaq, and the Australian Stock Exchange. Azure's financial services industry team has purpose-built accelerators for market data platforms.

---

### Amazon Web Services

**Market position:** Largest cloud provider globally (~31% market share, 2025). Broadest service catalog; strongest developer ecosystem; dominant in startups and digital-native companies.

**Relevant context for DataVault:** AWS has the deepest financial services customer base — every major US hedge fund and investment bank runs workloads on AWS. AWS Data Exchange (marketplace for data licensing) is directly relevant to DataVault's business model. However, DataVault's technology estate is not AWS-native, and the migration tooling, while excellent for Oracle databases, does not account for the Windows Server / SQL Server license portability advantage Azure provides.

**Financial services standing:** AWS is the primary cloud for Nasdaq, BlackRock (Aladdin on AWS), Morningstar, and the majority of US sell-side firms. AWS FinSpace is a purpose-built financial analytics environment.

---

### Google Cloud Platform

**Market position:** Third-largest cloud provider (~11% market share, 2025). Strong in analytics, AI/ML, and Kubernetes-native workloads. Growing enterprise presence but historically stronger in technology companies than regulated industries.

**Relevant context for DataVault:** GCP's BigQuery is genuinely best-in-class for large-scale financial analytics. However, GCP's financial services vertical maturity lags Azure and AWS, the talent pool for regulated financial workloads is smaller, and GCP's history of product deprecation creates enterprise risk narratives that are difficult to defend to a board or enterprise customer due-diligence team.

**Financial services standing:** GCP is used by Deutsche Boerse, CME Group (analytics), and HSBC (AI initiatives). Less penetration in core financial data infrastructure compared to Azure and AWS.

---

## 4. Detailed Criteria Analysis

### 4.1 Compliance Certifications — Weight: 20%

This criterion covers the breadth and depth of third-party certifications, regulatory framework support, and audit-ready compliance documentation available to DataVault.

#### Microsoft Azure — Score: 9/10

**Certifications relevant to DataVault:**

| Certification | Status | Relevance |
|--------------|--------|-----------|
| SOC 2 Type II | ✓ Active | Enterprise customer requirement; audit evidence available |
| SOC 3 | ✓ Active | Public attestation for sales enablement |
| ISO 27001 | ✓ Active | Enterprise customer vendor assessments |
| ISO 27017 (Cloud security) | ✓ Active | Cloud-specific security controls |
| ISO 27018 (Privacy in cloud) | ✓ Active | GDPR alignment |
| GDPR EU Data Boundary | ✓ Active | Contractual EU data residency commitment — **unique to Azure** |
| FedRAMP High | ✓ Active | US federal-adjacent customers |
| PCI DSS Level 1 | ✓ Active | Payment-adjacent financial customers |
| CSA STAR Level 2 | ✓ Active | Cloud security assurance |
| FINRA Regulatory Notice | ✓ Guidance published | Broker-dealer data handling |
| SEC/CFTC compliance support | ✓ Documentation | Regulatory examination readiness |
| FFIEC guidance | ✓ Documented | Banking regulator alignment |

**Differentiating factor:** The **Azure EU Data Boundary** is a contractual commitment (not a configuration) that EU customer personal data is processed and stored within the EU. This is the only provider-level commitment of this type available as of Q2 2026 and directly satisfies the GDPR Art. 46 data transfer constraint without requiring DataVault to build all enforcement at the architecture layer.

**Justification for 9 (not 10):** Azure does not yet have a dedicated EU sovereign cloud with the same service parity as the commercial EU regions. EU-only sovereign cloud (in progress with the EU Data Boundary expansion) remains a gap for the most stringent government/financial regulators. DataVault's customer base does not require sovereign cloud — commercial EU regions with Data Boundary commitment are sufficient.

---

#### Amazon Web Services — Score: 9/10

**Certifications relevant to DataVault:**

| Certification | Status | Relevance |
|--------------|--------|-----------|
| SOC 2 Type II | ✓ Active | Enterprise requirement |
| ISO 27001 | ✓ Active | Enterprise assessments |
| ISO 27017/18 | ✓ Active | Cloud + privacy |
| GDPR DPA | ✓ Active | EU processing agreement |
| FedRAMP High (GovCloud) | ✓ Active | Federal-adjacent customers |
| PCI DSS Level 1 | ✓ Active | Financial customers |
| CSA STAR Level 2 | ✓ Active | Cloud assurance |
| FINRA guidance | ✓ Published | Broker-dealer |
| SEC/CFTC | ✓ Documentation | Regulatory support |

**Justification for 9:** AWS matches Azure on certification breadth. The gap is the absence of an EU Data Boundary equivalent — AWS's data residency is configuration-dependent and enforced through AWS Organizations Service Control Policies (SCPs), not a contractual infrastructure commitment. This creates an additional compliance assurance burden for DataVault's legal team but is technically enforceable. AWS GovCloud provides the strongest isolation for US federal data but is a separate account environment requiring significant migration planning.

---

#### Google Cloud Platform — Score: 8/10

**Certifications relevant to DataVault:**

| Certification | Status | Relevance |
|--------------|--------|-----------|
| SOC 2 Type II | ✓ Active | Enterprise requirement |
| ISO 27001/17/18 | ✓ Active | Assessments + privacy |
| GDPR DPA | ✓ Active | EU processing |
| FedRAMP High | ✓ Active | Federal customers |
| PCI DSS Level 1 | ✓ Active | Financial customers |
| CSA STAR Level 2 | ✓ Active | Cloud assurance |
| FINRA guidance | ✓ Limited | Less published guidance than Azure/AWS |
| Financial services regulatory | ✓ Growing | Fewer purpose-built compliance accelerators |

**Justification for 8:** GCP holds all standard certifications but has significantly less published regulatory guidance for financial services-specific frameworks (FINRA, FFIEC, FCA operational resilience). GCP's Assured Workloads feature provides data residency enforcement comparable to AWS's SCP approach, but again, no contractual EU Data Boundary commitment. The deficit is not in certifications held but in the depth of financial services regulatory documentation available to DataVault's compliance team and external auditors.

---

**Score Summary — Compliance:**

| Provider | Raw Score | Weighted (×0.20) |
|----------|-----------|-----------------|
| Azure | 9 | **1.80** |
| AWS | 9 | **1.80** |
| GCP | 8 | **1.60** |

---

### 4.2 EU Region Availability — Weight: 15%

This criterion evaluates the number, geographic spread, and data residency guarantees of EU regions, plus zone-redundancy and cross-EU DR capabilities.

#### Microsoft Azure — Score: 9/10

**EU Regions available:**

| Region | Location | Availability Zones | Notes |
|--------|----------|-------------------|-------|
| West Europe | Amsterdam, NL | 3 | **Primary recommendation — largest EU region** |
| North Europe | Dublin, IE | 3 | DR recommendation — data center diversity |
| Germany West Central | Frankfurt, DE | 3 | German data sovereignty requirements |
| France Central | Paris, FR | 3 | French regulatory requirements |
| Sweden Central | Stockholm, SE | 3 | Nordic customers |
| Switzerland North | Zurich, CH | 3 | Swiss financial regulatory compliance |
| Poland Central | Warsaw, PL | 3 | Eastern European expansion |
| Norway East | Oslo, NO | 2 | Nordic expansion |

**Data residency commitment:** Azure EU Data Boundary (contractual — data stays in EU for enrolled customers). Defender for Cloud, Entra ID, and Azure Monitor support EU-only data processing under this program.

**Cross-EU DR:** Zone-redundant + geo-redundant within EU. No requirement to replicate outside EU for HA/DR purposes.

**Justification for 9 (not 10):** Some Azure global services (e.g., Azure Front Door control plane, some Entra ID telemetry) have data processing that occurs outside EU in certain configurations. The EU Data Boundary program is addressing this progressively but is not fully complete for all service metadata as of Q2 2026.

---

#### Amazon Web Services — Score: 9/10

**EU Regions available:**

| Region | Location | Availability Zones | Notes |
|--------|----------|-------------------|-------|
| eu-west-1 | Dublin, IE | 3 | Large, mature EU region |
| eu-west-2 | London, UK | 3 | Post-Brexit: no longer EEA |
| eu-west-3 | Paris, FR | 3 | French data sovereignty |
| eu-central-1 | Frankfurt, DE | 3 | Largest EU region by capacity |
| eu-central-2 | Zurich, CH | 3 | Swiss financial compliance |
| eu-north-1 | Stockholm, SE | 3 | Nordic markets |
| eu-south-1 | Milan, IT | 3 | Southern European expansion |
| eu-south-2 | Madrid, ES | 3 | Iberian markets |

**Data residency commitment:** AWS Service Control Policies (SCPs) enforce region restrictions programmatically. No contractual data boundary product — enforcement is configuration-dependent (DataVault must maintain this governance).

**Note on UK region:** eu-west-2 (London) is not EEA post-Brexit. For EU GDPR compliance, UK region requires separate transfer mechanism (IDTA). This is a complexity AWS introduces that Azure avoids by clearly separating the UK South region from its EU region portfolio.

**Justification for 9:** AWS matches Azure in number of EU regions and zone-redundancy. Slight edge to Azure on data residency commitment model (contractual vs. configurationally-enforced). The actual technical enforcement capability is comparable.

---

#### Google Cloud Platform — Score: 8/10

**EU Regions available:**

| Region | Location | Availability Zones | Notes |
|--------|----------|-------------------|-------|
| europe-west1 | St. Ghislain, BE | 3 | Largest EU region |
| europe-west3 | Frankfurt, DE | 3 | German data sovereignty |
| europe-west4 | Eemshaven, NL | 3 | Netherlands |
| europe-west6 | Zurich, CH | 3 | Swiss compliance |
| europe-west8 | Milan, IT | 3 | Southern Europe |
| europe-west9 | Paris, FR | 3 | French requirements |
| europe-north1 | Hamina, FI | 3 | Nordic |
| europe-central2 | Warsaw, PL | 3 | Eastern Europe |

**Data residency:** Assured Workloads provides organizational policy enforcement — comparable to AWS SCPs. No contractual data boundary commitment.

**Justification for 8:** Strong EU region coverage — comparable geography to Azure and AWS. Score reduced due to: (1) no contractual data boundary commitment; (2) some EU regions are newer with less proven reliability track record in regulated financial workloads; (3) GCP's Assured Workloads requires manual configuration and ongoing compliance verification without the automated compliance monitoring available in Azure Defender for Cloud.

---

**Score Summary — EU Region Availability:**

| Provider | Raw Score | Weighted (×0.15) |
|----------|-----------|-----------------|
| Azure | 9 | **1.35** |
| AWS | 9 | **1.35** |
| GCP | 8 | **1.20** |

---

### 4.3 Financial Services Features — Weight: 15%

This criterion evaluates purpose-built services, marketplace integrations, and platform capabilities specifically relevant to a B2B financial data platform.

#### Microsoft Azure — Score: 9/10

**Purpose-built financial services capabilities:**

| Capability | Azure Service | Relevance to DataVault |
|-----------|--------------|----------------------|
| Real-time market data streaming | Azure Event Hubs (Kafka endpoint) | SYS-01 MDFH cloud migration; real-time feed delivery |
| Financial analytics | Azure Synapse Analytics | Historical data warehouse analytics; replaces SSRS |
| Customer self-service portal | Azure Static Web Apps + APIM | SYS-10 CSP migration |
| API marketplace | Azure API Management + Azure Marketplace | Customer-facing data API management |
| Time-series data | Azure Data Explorer (Kusto) | High-performance time-series queries for market data |
| Market data vendor integrations | Bloomberg, Refinitiv, FactSet on Azure Marketplace | SYS-18 VDCF vendor connectivity |
| COBOL modernization | Micro Focus, Blu Age on Azure Marketplace | SYS-06 CAPS COBOL migration |
| Confidential computing | Azure Confidential VMs (AMD SEV-SNP) | Sensitive financial computation isolation |
| Financial AI | Azure OpenAI (GPT-4), Azure AI Services | AI analytics product development |
| Identity for financial B2B | Entra External Identities | Enterprise customer federation |
| Regulatory reporting | Azure Data Factory + Synapse | SYS-15 RRS pipeline replacement |
| SWIFT connectivity | SWIFT on Azure | Payment-adjacent customer requirements |

**Microsoft financial services ecosystem:** Goldman Sachs, HSBC, Deutsche Bank, and London Stock Exchange Group are Azure strategic customers with publicly documented architectures. Azure's financial services industry team provides blueprint architectures, compliance accelerators, and dedicated technical advisory — valuable for DataVault's small architecture team.

**Score justification:** Near-perfect fit for DataVault's specific architecture. Azure Data Explorer is best-in-class for time-series financial data queries. The COBOL modernization ecosystem on Azure Marketplace (Micro Focus Enterprise Server, Blu Age) directly addresses SYS-06.

---

#### Amazon Web Services — Score: 8/10

**Purpose-built financial services capabilities:**

| Capability | AWS Service | Relevance to DataVault |
|-----------|------------|----------------------|
| Real-time streaming | Amazon Kinesis / Amazon MSK (Kafka) | Real-time feed delivery |
| Financial analytics | Amazon FinSpace | Financial analytics environment |
| Data marketplace | AWS Data Exchange | DataVault could list its own data products |
| Time-series data | Amazon Timestream | Market data storage (less mature than Kusto) |
| Market data integrations | Bloomberg, Refinitiv on AWS Marketplace | Vendor connectivity |
| COBOL modernization | Micro Focus on AWS | Available but less native integration |
| Confidential computing | AWS Nitro Enclaves | Sensitive computation |
| Financial AI | Amazon Bedrock | AI capabilities |
| Identity | Amazon Cognito / AWS SSO | Less enterprise B2B federation capability than Entra ID |
| Regulatory | AWS Glue + Athena | Data pipeline alternatives |

**AWS Data Exchange differentiator:** DataVault could list its own data products on AWS Data Exchange — a potential revenue channel that Azure does not offer natively. However, this is a future business consideration rather than a migration infrastructure requirement.

**Score justification:** AWS has strong financial services tooling but Amazon FinSpace is newer and less mature than Azure Synapse for enterprise financial data warehousing. Cognito/AWS SSO is significantly less capable for B2B enterprise identity federation than Entra ID External Identities — a meaningful gap for DataVault's enterprise customer authentication.

---

#### Google Cloud Platform — Score: 7/10

**Purpose-built financial services capabilities:**

| Capability | GCP Service | Relevance to DataVault |
|-----------|------------|----------------------|
| Real-time streaming | Google Pub/Sub + Dataflow | Real-time feed processing |
| Financial analytics | BigQuery | Excellent for large-scale analytics |
| Time-series data | BigQuery + Cloud Bigtable | Capable but not purpose-built for finance |
| Market data integrations | Refinitiv on GCP Marketplace (limited) | Fewer financial vendor integrations |
| COBOL modernization | Limited native tooling | No strong COBOL modernization partner ecosystem |
| Confidential computing | Confidential VMs (AMD SEV) | Available but smaller ecosystem |
| Financial AI | Vertex AI + Gemini | Strong AI capabilities |
| Identity | Cloud Identity + Identity Platform | Less enterprise B2B federation capability |

**GCP strength — BigQuery:** For pure analytics at scale, BigQuery is genuinely best-in-class. DataVault's historical data warehouse (SYS-03, 20+ years) would benefit from BigQuery's serverless architecture and columnar storage. However, BigQuery as primary OLTP/OLAP storage for a regulated platform introduces its own lock-in and compliance complexity.

**Score justification:** GCP's financial services vertical is measurably less mature. Fewer financial vendor integrations on the marketplace, no equivalent to Azure's financial services industry team, limited COBOL modernization support (critical for SYS-06), and weaker enterprise B2B identity federation.

---

**Score Summary — Financial Services Features:**

| Provider | Raw Score | Weighted (×0.15) |
|----------|-----------|-----------------|
| Azure | 9 | **1.35** |
| AWS | 8 | **1.20** |
| GCP | 7 | **1.05** |

---

### 4.4 Migration Tooling — Weight: 10%

This criterion evaluates the maturity and completeness of tools for migrating DataVault's specific legacy estate: Oracle databases, IBM z14 mainframe (COBOL), Windows Server/.NET Framework applications, Java 6/8 applications, and on-premise data.

#### Microsoft Azure — Score: 9/10

| Legacy Technology | Azure Migration Tool | Maturity |
|------------------|---------------------|---------|
| Oracle 11g/12c/19c → Azure SQL | Azure Database Migration Service (DMS) | GA; extensive Oracle-to-SQL Server conversion support |
| .NET Framework 4.x → .NET 8 | .NET Upgrade Assistant | GA; automated analysis and porting guidance |
| WCF → REST | .NET upgrade tooling + APIM | GA; well-documented migration patterns |
| Windows Server 2012/2016 → Azure | Azure Migrate (lift-and-shift) | GA; dependency mapping + wave planning |
| COBOL (IBM z14) → C#/Java | Micro Focus Enterprise Server (Azure Marketplace) + Blu Age (AWS, also available on Azure) | GA on Azure Marketplace |
| IBM MQ → Azure Service Bus | Azure Service Bus migration guides + message bridge tooling | GA |
| SSIS (SQL Server) → ADF | Azure Data Factory SSIS Integration Runtime | GA; SSIS packages can run natively on ADF |
| Java 6/8 → Java 17/21 | Java Migration Guides + Azure Spring Apps | GA; OpenRewrite automation available |
| Python 2.7 → Python 3.12 | Azure tooling + 2to3 migration tool | Standard Python migration path |
| Tableau Server → Power BI | Microsoft Power BI migration guides | GA |
| Splunk → Sentinel | Sentinel migration guides | GA |
| On-prem bulk data transfer | Azure Data Box (up to 1PB) | GA; critical for 20-year historical data |

**SSIS Integration Runtime (decisive advantage):** DataVault's data pipelines rely heavily on SSIS packages (SYS-03, SYS-04, SYS-18). Azure Data Factory's SSIS Integration Runtime runs existing SSIS packages without modification — a zero-risk migration path for this tooling. Neither AWS nor GCP offers an equivalent. AWS SSIS migration requires rewriting packages to AWS Glue; GCP requires rewriting to Dataflow.

**Score justification:** Azure has the strongest migration tooling precisely for DataVault's specific legacy estate (.NET, SQL Server, SSIS, Windows Server). The SSIS Integration Runtime alone is a significant risk reducer for the pipeline migration phases.

---

#### Amazon Web Services — Score: 8/10

| Legacy Technology | AWS Migration Tool | Maturity |
|------------------|-------------------|---------|
| Oracle → Aurora PostgreSQL | AWS Database Migration Service + Schema Conversion Tool | GA; excellent Oracle schema conversion |
| .NET Framework → .NET on AWS | AWS migration guidance + Porting Advisor | GA but less native |
| Windows Server → AWS | AWS Application Migration Service | GA |
| COBOL → Java | Blu Age (acquired by AWS, 2022) | GA — **AWS owns the best COBOL modernization tool** |
| IBM MQ → Amazon MQ | Amazon MQ (managed IBM MQ compatibility) | GA; seamless protocol support |
| Java → AWS | AWS migration tooling | Standard |
| Bulk data transfer | AWS Snowball / DataSync | GA |

**Blu Age ownership advantage:** AWS acquired Blu Age in 2022, the leading automated COBOL-to-Java/C# modernization tool. This is a genuine AWS advantage for SYS-06 (CAPS COBOL migration) — the best tool in the market is owned by AWS. However, Blu Age is also available as a service to Azure customers through Azure Marketplace partnerships, somewhat neutralizing this advantage.

**Oracle migration tooling is superior on AWS:** AWS DMS + Schema Conversion Tool has deeper Oracle-to-PostgreSQL conversion capability than Azure DMS. For DataVault's Oracle estate (SYS-03, SYS-04, SYS-11), AWS tooling would produce cleaner automated conversions — though the target database (PostgreSQL vs. SQL Server) carries its own trade-offs.

**Score justification:** Strong migration tooling, particularly for Oracle. AWS's Blu Age ownership gives a COBOL advantage. Score reduced from Azure because SSIS packages (widespread in DataVault's estate) require rewriting on AWS — a meaningful additional migration risk.

---

#### Google Cloud Platform — Score: 7/10

| Legacy Technology | GCP Migration Tool | Maturity |
|------------------|-------------------|---------|
| Oracle → Cloud SQL (PostgreSQL) | Database Migration Service | GA; less mature than AWS DMS for Oracle |
| .NET Framework → .NET on GCP | Standard .NET guidance; less GCP-specific tooling | Basic |
| Windows Server → GCP | Migrate to VMs | GA |
| COBOL → Modern | No native tooling; limited partner ecosystem | Gap — no Blu Age equivalent natively |
| Java → GCP | Standard Java guidance | Basic |
| Bulk data transfer | Transfer Appliance | GA but less enterprise-grade than Azure Data Box |

**Score justification:** GCP's migration tooling is adequate for standard workloads but has significant gaps for DataVault's specific estate. No equivalent to Azure's SSIS Integration Runtime; no native COBOL modernization; weaker Oracle migration tooling than AWS; no .NET-specific migration framework. For a 20-system migration program, these gaps translate to significant additional engineering effort and risk.

---

**Score Summary — Migration Tooling:**

| Provider | Raw Score | Weighted (×0.10) |
|----------|-----------|-----------------|
| Azure | 9 | **0.90** |
| AWS | 8 | **0.80** |
| GCP | 7 | **0.70** |

---

### 4.5 Cost — 5-Year Projection — Weight: 15%

This criterion evaluates 5-year total cost of ownership for equivalent workloads across providers, including compute, storage, networking, licensing portability, and support.

**Baseline from `docs/chamath-viduranga-month2-tco-model.md`:** Azure steady-state cloud OpEx modeled at $3.29M/year (Year 5). The following analysis models equivalent workloads on AWS and GCP for comparison.

#### Microsoft Azure — Score: 9/10

**Azure-specific cost advantages for DataVault:**

| Advantage | Mechanism | Annual Saving |
|-----------|-----------|--------------|
| **Azure Hybrid Benefit — Windows Server** | Existing Windows Server Datacenter licenses applied to Azure VMs | ~$80,000/year |
| **Azure Hybrid Benefit — SQL Server** | Existing SQL Server Enterprise licenses applied to Azure SQL | ~$140,000/year |
| **Azure Reserved Instances (1-year)** | 40% discount on committed compute; T0/T1 services | ~$320,000/year |
| **Azure Dev/Test pricing** | 60% discount on dev/staging environments | ~$110,000/year |
| **Azure EA (Enterprise Agreement) discount** | Volume licensing at Series D ARR | ~$60,000/year |
| **Total Azure-specific savings vs. pay-as-you-go** | | **~$710,000/year** |

**5-year Azure cost projection:**

| Year | Cloud OpEx (Base) | Azure-Specific Savings | Net Cloud OpEx |
|------|------------------|----------------------|---------------|
| Y1 | $1,325,000 | ($190,000) | $1,135,000 |
| Y2 | $2,355,000 | ($430,000) | $1,925,000 |
| Y3 | $3,810,000 | ($620,000) | $3,190,000 |
| Y4 | $4,820,000 | ($710,000) | $4,110,000 |
| Y5 | $5,340,000 | ($710,000) | $4,630,000 |
| **5-Year Total** | **$17,650,000** | **($2,660,000)** | **$14,990,000** |

**Score justification:** Azure Hybrid Benefit is a $2.66M 5-year saving that is not available on AWS or GCP. DataVault has already paid for Windows Server and SQL Server licenses in its on-premise estate — these licenses are portable to Azure at zero additional cost. On AWS or GCP, DataVault would pay full software license costs on top of compute.

---

#### Amazon Web Services — Score: 7/10

**AWS cost characteristics for equivalent workloads:**

| Factor | AWS Position | vs. Azure |
|--------|-------------|----------|
| Compute (equivalent SKUs) | 2–5% more expensive than Azure for equivalent vCPU/RAM | Slightly higher |
| SQL Server on AWS RDS | Full SQL Server license cost (not portable from on-prem) | Significantly higher |
| Windows Server on AWS | Windows Server license bundled into EC2 pricing (not portable) | Higher |
| Alternative: PostgreSQL (Aurora) | Lower cost than SQL Server, but migration rewrite required | Lower cost, higher migration cost |
| Enterprise Support | 10% of monthly AWS bill (minimum $15,000/month at scale) | Comparable |
| Savings Plans | 15–40% discount on committed compute | Comparable to Azure RIs |
| Data egress | $0.09/GB (comparable to Azure) | Comparable |

**AWS 5-year equivalent cost:**

| Year | Cloud OpEx (Equivalent) | No Hybrid Benefit | AWS Enterprise Support | Net |
|------|------------------------|------------------|-----------------------|-----|
| Y1 | $1,400,000 | +$0 (Y1 small) | +$180,000 | $1,580,000 |
| Y2 | $2,500,000 | +$80,000 | +$180,000 | $2,760,000 |
| Y3 | $4,100,000 | +$220,000 | +$180,000 | $4,500,000 |
| Y4 | $5,200,000 | +$350,000 | +$180,000 | $5,730,000 |
| Y5 | $5,800,000 | +$350,000 | +$180,000 | $6,330,000 |
| **5-Year Total** | | | | **$20,900,000** |

**Delta vs. Azure: +$5,910,000 over 5 years** — primarily driven by Windows Server and SQL Server license costs that Azure Hybrid Benefit eliminates.

**Score justification:** AWS is materially more expensive for DataVault's specific workload profile because DataVault's existing license portfolio has no portability value on AWS. A DataVault with a Linux/PostgreSQL/open-source stack would score AWS vs. Azure much more competitively on cost.

---

#### Google Cloud Platform — Score: 8/10

**GCP cost characteristics:**

| Factor | GCP Position | vs. Azure |
|--------|-------------|----------|
| Compute | Sustained Use Discounts (automatic, no commitment) | Slightly cheaper for variable workloads |
| Sustained Use Discount | 30% discount after 25% of month usage | Advantageous for stable workloads |
| SQL Server on GCP Cloud SQL | Full license cost (not portable) | Higher (same issue as AWS) |
| BigQuery | Serverless analytics — potentially lower cost at scale | Lower for analytics-heavy workloads |
| Premium Support | Fixed monthly fee (more predictable than AWS % model) | Potentially lower at high spend |
| Data egress | $0.08/GB (cheapest of three) | Slightly lower |

**GCP 5-year equivalent cost:**

| Year | Cloud OpEx (Equivalent) | No Hybrid Benefit | GCP Premium Support | Net |
|------|------------------------|------------------|--------------------|-----|
| Y1 | $1,300,000 | +$0 | +$150,000 | $1,450,000 |
| Y2 | $2,300,000 | +$80,000 | +$150,000 | $2,530,000 |
| Y3 | $3,900,000 | +$220,000 | +$150,000 | $4,270,000 |
| Y4 | $4,900,000 | +$350,000 | +$150,000 | $5,400,000 |
| Y5 | $5,600,000 | +$350,000 | +$150,000 | $6,100,000 |
| **5-Year Total** | | | | **$19,750,000** |

**Delta vs. Azure: +$4,760,000 over 5 years.** GCP is cheaper than AWS for DataVault but still materially more expensive than Azure once Hybrid Benefit is accounted for.

**Score justification:** GCP is not cheapest for DataVault despite its reputation for competitive pricing, because DataVault's Windows Server/SQL Server license portability advantage on Azure creates a cost profile that pure compute pricing comparisons miss.

---

**Score Summary — Cost:**

| Provider | Raw Score | Weighted (×0.15) | 5-Year Net Cost |
|----------|-----------|-----------------|----------------|
| Azure | 9 | **1.35** | $14,990,000 |
| GCP | 8 | **1.20** | $19,750,000 |
| AWS | 7 | **1.05** | $20,900,000 |

---

### 4.6 Team Expertise — Weight: 10%

This criterion evaluates DataVault's 80-engineer team's existing skills alignment, the cost of retraining, and the talent market availability for each platform.

#### Microsoft Azure — Score: 9/10

**Current team alignment:**

| Skill Area | Current Expertise | Azure Alignment |
|-----------|------------------|----------------|
| .NET / C# | High — primary backend language | Native; Azure is the primary .NET cloud |
| SQL Server | High — primary database | Azure SQL MI and Hyperscale are direct targets |
| Windows Server | High — SYS-08, SYS-10 | Azure VM lift-and-shift is direct |
| Active Directory | High — SYS-20 | Entra ID is the direct evolution; Entra Connect bridges on-prem |
| PowerShell | High — on-prem automation | Azure PowerShell and Bicep are PowerShell-native |
| Java | Medium — SYS-02, SYS-07 | Azure Spring Apps; standard Java cloud patterns |
| Python | Medium — SYS-05, SYS-18 | Standard cloud patterns |

**Training investment (Azure):** Estimated $85K for Azure certifications across 15 engineers most impacted by cloud migration (Azure Solutions Architect, Azure Developer, Azure Security Engineer). Training can be structured around the phased migration — engineers learn as they build.

**Talent market (Azure, EU + US):** Azure is the second-most-in-demand cloud skill in enterprise job postings globally. EU financial services specifically shows strong Azure hiring — London, Amsterdam, Frankfurt financial services firms predominantly use Azure. DataVault can hire Azure-skilled engineers without significant market competition.

**Score justification:** The alignment between DataVault's existing .NET/SQL Server/Windows Server estate and Azure's native tooling means the team learns cloud patterns, not new languages and frameworks. This is the path of least engineering friction.

---

#### Amazon Web Services — Score: 7/10

**Training investment (AWS):** AWS is the most common cloud certification in the market — engineers with general cloud experience often have some AWS exposure. However, DataVault's .NET-heavy team would require significant AWS-specific retraining: CDK (Infrastructure as Code), Lambda, RDS (different from SQL Server paradigm), EKS, and API Gateway — all meaningfully different from Azure equivalents.

**Training investment estimate:** $130K across 20 engineers (higher than Azure due to paradigm differences from .NET-first stack).

**Talent market (AWS):** Largest talent pool globally — AWS-certified engineers are the most available in the job market. However, AWS engineers with financial services regulatory experience are more common in the US than EU — a consideration for DataVault's EU expansion.

**Score justification:** Strong market availability but higher retraining cost from DataVault's specific starting point. AWS-native paradigms (S3, Lambda, DynamoDB) require engineers to think differently from the SQL Server / IIS / Windows paradigm the team currently operates in.

---

#### Google Cloud Platform — Score: 5/10

**Training investment (GCP):** Lowest market share means GCP skills are the least common among experienced engineers. DataVault would need to either (a) heavily invest in GCP training across the team or (b) hire specifically for GCP skills — competing with the smaller pool of GCP-specialized candidates against Google's own internal hiring and a smaller set of GCP-heavy enterprise firms.

**Training investment estimate:** $180K+ across 25 engineers, with longer ramp time due to lower availability of training materials and experienced practitioners in the financial services space.

**Talent market (GCP, EU financial services):** GCP financial services expertise is concentrated in technology companies and Google-adjacent startups. EU financial services companies predominantly use Azure or AWS; finding GCP-experienced engineers with regulated financial data platform experience is genuinely difficult.

**Score justification:** GCP expertise is a meaningful hiring and retention risk for DataVault's 80-person engineering team. The talent pool for GCP in EU financial services is insufficient to support a 30-month modernization program without material hiring risk.

---

**Score Summary — Team Expertise:**

| Provider | Raw Score | Weighted (×0.10) |
|----------|-----------|-----------------|
| Azure | 9 | **0.90** |
| AWS | 7 | **0.70** |
| GCP | 5 | **0.50** |

---

### 4.7 Vendor Lock-in Risk — Weight: 10%

This criterion evaluates the degree to which DataVault would be dependent on provider-specific services that are difficult to migrate away from, particularly relevant for IPO due diligence and M&A scenarios.

#### Microsoft Azure — Score: 6/10

**Lock-in risk areas:**

| Service | Lock-in Level | Mitigation |
|---------|--------------|-----------|
| Entra ID (identity) | High — B2B identity is deeply integrated | OIDC/SAML standards; could migrate to Okta/Ping but significant effort |
| Azure SQL Hyperscale | Medium — SQL Server dialect; no open-source equivalent | Containerized app layer; SQL dialect is portable to AWS RDS SQL Server |
| Azure API Management | Medium — APIM policies are proprietary | Workload migrates; policies would need rewriting |
| Azure Event Hubs | Low — Kafka-compatible API | Kafka protocol is open; migrating to Confluent or AWS MSK is feasible |
| Azure Blob Storage | Low — S3-compatible interface available | Storage is portable via migration tools |
| Azure Container Apps | Low — Kubernetes under the hood | Containers are portable |
| Azure Sentinel | Medium — KQL query language is proprietary | SIEM migration is painful; 18-36 month effort |

**Lock-in assessment:** Azure's lock-in is primarily through the Microsoft ecosystem: Entra ID, Azure Sentinel KQL, and Azure DevOps. A future acquirer using AWS would face non-trivial migration costs in identity and security tooling specifically.

**Score justification:** Scored 6 (not lower) because the core workload services (Container Apps = Kubernetes, Event Hubs = Kafka, Blob Storage = S3-compatible) are built on open standards. The lock-in is in observability and identity — meaningful but not existential.

---

#### Amazon Web Services — Score: 7/10

**Lock-in risk areas:**

| Service | Lock-in Level | Mitigation |
|---------|--------------|-----------|
| IAM + Cognito | Medium — different model from Azure AD | Standard OAuth/OIDC; migration possible |
| Amazon Kinesis | Medium — proprietary API (Kafka MSK is portable) | Use MSK (Kafka) to avoid Kinesis lock-in |
| DynamoDB | High — proprietary NoSQL; no portable API | Use managed PostgreSQL or DocumentDB instead |
| Lambda | Medium — serverless is portable conceptually | Container-based approach avoids Lambda lock-in |
| CloudFormation | Medium — IaC format is proprietary | Use Terraform to avoid CloudFormation lock-in |
| S3 | Low — industry standard for object storage | Most portable AWS service |
| Aurora | Medium — MySQL/PostgreSQL compatible | Reasonably portable via dump/restore |

**Lock-in assessment:** AWS lock-in is more manageable if DataVault chooses the open alternatives (MSK over Kinesis, RDS/Aurora over DynamoDB, Terraform over CloudFormation). A sophisticated AWS architecture for DataVault can be designed with significantly lower lock-in than a naïve adoption of all proprietary AWS services.

**Score justification:** Scored 7 because the open-source alternatives on AWS (Kafka, PostgreSQL, Terraform, Kubernetes) create a more portable architecture if deliberately chosen. The risk is that ease of using proprietary services leads teams to adopt them without considering portability.

---

#### Google Cloud Platform — Score: 7/10

**Lock-in risk areas:**

| Service | Lock-in Level | Mitigation |
|---------|--------------|-----------|
| BigQuery | High — proprietary SQL engine + storage format | No direct portable alternative; data can be exported |
| Pub/Sub | Medium — proprietary messaging | Kafka on GKE as alternative |
| Cloud Spanner | High — globally distributed SQL; no equivalent | Use Cloud SQL (PostgreSQL) to avoid Spanner lock-in |
| GKE (Kubernetes) | Low — Kubernetes is open | Most portable GCP service |
| Cloud Run | Low — container-based | Portable |
| Vertex AI | Medium — ML workflows are somewhat portable | Model portability exists; serving infrastructure less so |

**Lock-in assessment:** GCP's biggest lock-in risk for DataVault would be BigQuery (if adopted for the analytics warehouse). BigQuery has no direct equivalent on any other platform — migrating 20 years of financial data from BigQuery is not a trivial exercise. However, for DataVault's primary transactional and streaming workloads, GCP's lock-in risk is manageable with careful service selection.

**Score justification:** Scored 7 — GCP's Kubernetes-first architecture actually results in lower lock-in for compute workloads. The risk is concentrated in BigQuery and Pub/Sub for DataVault's specific use case.

---

**Score Summary — Vendor Lock-in Risk:**
*(Higher score = lower lock-in risk = better)*

| Provider | Raw Score | Weighted (×0.10) |
|----------|-----------|-----------------|
| AWS | 7 | **0.70** |
| GCP | 7 | **0.70** |
| Azure | 6 | **0.60** |

---

### 4.8 Support and SLA — Weight: 5%

This criterion evaluates enterprise support quality, SLA commitments, and availability of dedicated technical advisory.

#### Microsoft Azure — Score: 8/10

| Support Element | Azure Offering | Assessment |
|----------------|---------------|-----------|
| Enterprise support tier | Microsoft Unified Support (replaces Premier) | Comprehensive; expensive (~$150K-300K/year for DataVault scale) |
| SLA per service | 99.9%–99.99% per service; multi-region boosts effective SLA | Industry-standard |
| Technical Account Manager | Included in Unified Support | Single relationship owner; valuable during migration |
| Dedicated escalation | 15-minute critical response (Unified Critical) | Strong |
| Financial services specialists | Azure Financial Services Industry team | Direct access to financial services architects |
| Advisory hours | Included in Unified Support tiers | Architectural review available |

**Score justification:** Azure Unified Support replaced Premier in 2021 and is more expensive but broader. The Financial Services Industry team provides advisory resources that meaningfully reduce risk for DataVault's 4-person architecture team — effectively extending it with vendor expertise. Score 8 (not 9) because Unified Support costs have increased materially and are less predictable than AWS Enterprise Support percentage model.

---

#### Amazon Web Services — Score: 9/10

| Support Element | AWS Offering | Assessment |
|----------------|-------------|-----------|
| Enterprise support tier | AWS Enterprise Support | Well-structured; % of monthly spend model |
| SLA per service | 99.9%–99.99% per service | Industry-standard |
| Technical Account Manager | Included in Enterprise Support | Dedicated TAM |
| Dedicated escalation | 15-minute critical (business-critical workloads) | Strong |
| Concierge | AWS Enterprise concierge | Billing/account support |
| Advisory hours | Well-Architected Review (free) + paid advisory | Architectural review |

**Score justification:** AWS Enterprise Support is generally considered the most mature enterprise support offering in the market. The Well-Architected Review program provides structured architectural assessment against AWS best practices — valuable for compliance validation. The percentage-based pricing model ($180K/year at DataVault's projected cloud spend) is predictable.

---

#### Google Cloud Platform — Score: 7/10

| Support Element | GCP Offering | Assessment |
|----------------|-------------|-----------|
| Enterprise support tier | Premium Support | Fixed monthly fee + % of spend |
| SLA per service | 99.9%–99.99% per service | Industry-standard |
| Technical Account Manager | Optional (additional cost) | Less included than Azure/AWS |
| Dedicated escalation | 15-minute critical | Standard |
| Financial services advisory | Growing — less established than Azure/AWS | Smaller team |

**Score justification:** GCP Premium Support is structurally sound but the financial services advisory capability is measurably less deep than Azure's Financial Services Industry team or AWS's financial services-focused SA organization. Score reflects the maturity gap for DataVault's specific regulatory and industry requirements.

---

**Score Summary — Support and SLA:**

| Provider | Raw Score | Weighted (×0.05) |
|----------|-----------|-----------------|
| AWS | 9 | **0.45** |
| Azure | 8 | **0.40** |
| GCP | 7 | **0.35** |

---

## 5. Weighted Scoring Matrix — Final

```
╔══════════════════════════════════════════════════════════════════════════════╗
║                    CLOUD PROVIDER EVALUATION — FINAL MATRIX                 ║
╠═══════════════════════╦════════╦══════════════════╦══════════╦═════════════╣
║ Criterion             ║ Weight ║   Microsoft Azure ║    AWS   ║     GCP     ║
╠═══════════════════════╬════════╬═════════╦════════╬════╦═════╬═════╦═══════╣
║                       ║        ║  Score  ║Weighted║Score║Wtd ║Score║  Wtd  ║
╠═══════════════════════╬════════╬═════════╬════════╬════╬═════╬═════╬═══════╣
║ Compliance Certs      ║  20%   ║    9    ║  1.80  ║  9 ║1.80 ║  8  ║ 1.60  ║
║ EU Region Avail.      ║  15%   ║    9    ║  1.35  ║  9 ║1.35 ║  8  ║ 1.20  ║
║ Fin. Services Features║  15%   ║    9    ║  1.35  ║  8 ║1.20 ║  7  ║ 1.05  ║
║ Migration Tooling     ║  10%   ║    9    ║  0.90  ║  8 ║0.80 ║  7  ║ 0.70  ║
║ Cost (5-year)         ║  15%   ║    9    ║  1.35  ║  7 ║1.05 ║  8  ║ 1.20  ║
║ Team Expertise        ║  10%   ║    9    ║  0.90  ║  7 ║0.70 ║  5  ║ 0.50  ║
║ Vendor Lock-in Risk   ║  10%   ║    6    ║  0.60  ║  7 ║0.70 ║  7  ║ 0.70  ║
║ Support & SLA         ║   5%   ║    8    ║  0.40  ║  9 ║0.45 ║  7  ║ 0.35  ║
╠═══════════════════════╬════════╬═════════╬════════╬════╬═════╬═════╬═══════╣
║ WEIGHTED TOTAL        ║ 100%   ║         ║  8.65  ║    ║8.05 ║     ║ 7.30  ║
╠═══════════════════════╬════════╬═════════╬════════╬════╬═════╬═════╬═══════╣
║ RANKING               ║        ║         ║  #1    ║    ║ #2  ║     ║  #3   ║
╚═══════════════════════╩════════╩═════════╩════════╩════╩═════╩═════╩═══════╝
```

### Score Gap Analysis

| Comparison | Delta | Decisive Criteria |
|-----------|-------|------------------|
| Azure vs. AWS | +0.60 | Financial services features (+0.15), Cost (+0.30), Team expertise (+0.20) offset by Support (-0.05) and Lock-in (-0.10) |
| Azure vs. GCP | +1.35 | Financial services (+0.30), Migration tooling (+0.20), Team expertise (+0.40), Cost (+0.15) |
| AWS vs. GCP | +0.75 | Cost (+0.15 in GCP favor), but all other criteria favor AWS |

**The decision is clear against GCP.** The Azure vs. AWS margin (0.60 points) requires justification — it is driven primarily by the Azure Hybrid Benefit cost savings ($5.9M over 5 years) and team expertise alignment, not by compliance or regional superiority where both providers are equivalent.

---

## 6. Strategic Risk Assessment

### 6.1 Azure Strategic Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|-----------|
| Microsoft pricing increases (Entra ID, Unified Support) | Medium | Medium | Enterprise Agreement with 3-year price lock; review annually |
| Azure service deprecation | Low | Medium | Azure has strong enterprise backward compatibility; GAed services rarely deprecated |
| Entra ID lock-in impeding M&A | Medium | Medium | OIDC/SAML standards documented; migration playbook maintained |
| Azure outage in EU region | Low | High | Zone-redundant + EU DR region (North Europe) mitigates; covered in DR architecture |
| Microsoft acquiring a DataVault competitor | Low | Low | Azure operates as a neutral platform; DataVault IP remains DataVault's |

### 6.2 AWS Strategic Risks (if selected)

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|-----------|
| Cost overrun vs. model (no Hybrid Benefit) | High | High | Hybrid Benefit gap is unavoidable on AWS; budgeted at $5.9M over 5 years |
| SSIS rewrite scope underestimated | High | High | SSIS packages are widespread in DataVault estate; rewrite risk is material |
| .NET team productivity loss (AWS paradigm shift) | Medium | Medium | Retraining cost + 6-12 month velocity reduction |
| AWS EU support depth (financial services) | Medium | Medium | AWS financial services SA coverage in EU is less dense than US |

### 6.3 GCP Strategic Risks (if selected — not recommended)

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|-----------|
| Talent availability in EU financial services | High | High | No viable mitigation in 30-month migration window |
| COBOL migration tooling gap | High | High | SYS-06 mainframe migration would require non-GCP tooling externally |
| Financial services regulatory depth | High | Medium | Legal and compliance burden falls on DataVault to compensate |
| GCP product deprecation history | Medium | Medium | Google has deprecated 200+ products; enterprise commitment improving but unproven at 5-year horizon |

---

## 7. Provider Comparison — Decision-Critical Dimensions

```
RADAR COMPARISON — DECISION-CRITICAL DIMENSIONS
══════════════════════════════════════════════════════

                COMPLIANCE
                   10
                    │
                    │ Azure ─── AWS ─── GCP
                    │  9          9         8
    LOCK-IN    ─────┼─────────────────────── FINANCIAL SVC
    RISK            │                         FEATURES
    Azure: 6  ─────┤                         Azure: 9
    AWS: 7   ──────┤                         AWS: 8
    GCP: 7   ──────┤                         GCP: 7
                    │
    EU REGION  ─────┼─────────────────────── MIGRATION
    Azure: 9        │                         TOOLING
    AWS: 9   ───────┤                         Azure: 9
    GCP: 8   ───────┤                         AWS: 8
                    │                         GCP: 7
                    │
                   COST
                Azure: 9
                AWS: 7
                GCP: 8

KEY INSIGHT: Azure wins on 5 of 8 criteria.
AWS wins on 2 (Lock-in, Support). Tie on 1 (EU Regions).
GCP wins on 0.
══════════════════════════════════════════════════════
```

---

## 8. 5-Year Cost Comparison — Executive View

| | Azure | AWS | GCP |
|--|-------|-----|-----|
| **Cloud OpEx (5-year)** | $17,650,000 | $18,700,000 | $18,100,000 |
| **Azure Hybrid Benefit savings** | ($2,660,000) | — | — |
| **Migration tooling cost delta** | Baseline | +$400,000 (SSIS rewrite) | +$800,000 (SSIS + COBOL gap) |
| **Team retraining cost** | $85,000 | $130,000 | $180,000 |
| **Support (5-year)** | $750,000 | $900,000 | $750,000 |
| **5-Year Total Cloud Cost** | **$15,825,000** | **$20,130,000** | **$19,830,000** |
| **Delta vs. Azure** | — | +$4,305,000 | +$4,005,000 |

*Azure's 5-year cost advantage is $4.0M–$4.3M vs. alternatives — primarily the Hybrid Benefit (non-replicable on other platforms) and lower retraining and migration tooling costs.*

---

## 9. Final Recommendation

### 9.1 Decision

**Selected Provider: Microsoft Azure**
**Weighted Score: 8.65 / 10**
**Confidence Level: High**

### 9.2 Primary Justification

**Reason 1 — EU Data Boundary (compliance-decisive):**
Azure is the only provider offering a contractual commitment that EU customer data is processed and stored within the EU as an infrastructure guarantee, not a configuration. For a regulated financial data platform with EU enterprise customers under GDPR DPAs, this transforms a DataVault architectural responsibility into a Microsoft contractual responsibility. This is material for enterprise customer security questionnaires and regulatory examinations.

**Reason 2 — Hybrid Benefit ($5.9M decisive cost advantage):**
DataVault has invested in Windows Server Datacenter and SQL Server Enterprise licenses across its on-premise estate. These licenses are portable to Azure under the Hybrid Benefit program at zero additional cost. On AWS or GCP, DataVault pays full software licensing on top of compute. Over 5 years, this is a $5.9M difference — larger than the entire Phase 0+1 migration investment.

**Reason 3 — SSIS Integration Runtime (migration risk-decisive):**
DataVault's data pipelines are built on SQL Server Integration Services packages. Azure Data Factory runs SSIS packages natively without modification — the lowest-risk migration path for a complex, regulated pipeline. Neither AWS nor GCP offers this. Rewriting SSIS packages adds 4–6 months of migration risk to Phases 1–3.

**Reason 4 — .NET + Entra ID ecosystem alignment:**
DataVault's engineering team writes .NET/C#. Azure is the primary Microsoft .NET cloud. The tooling (Azure CLI, Azure SDKs for .NET, Visual Studio integration, Azure DevOps, GitHub Actions with Azure integration) is optimized for DataVault's existing development workflow. Retraining 80 engineers on AWS or GCP paradigms is a $100K+ cost and a 6–12 month productivity drag during a critical migration window.

**Reason 5 — Financial services ecosystem depth:**
Azure's Financial Services Industry team, Micro Focus and Blu Age COBOL modernization partnerships on Azure Marketplace, Bloomberg and Refinitiv integrations, and SWIFT on Azure represent a financial services tooling depth that AWS matches only partially and GCP does not match at series D-relevant engagement levels.

---

### 9.3 Trade-offs Accepted

| Trade-off | Magnitude | Accepted Because |
|-----------|-----------|-----------------|
| **Higher vendor lock-in risk** (Entra ID, Sentinel) than AWS | Medium | Open standards (OIDC, SAML, Kafka) preserve portability for core workloads; identity lock-in is industry-wide regardless of provider |
| **AWS Enterprise Support is marginally stronger** | Low | Azure Financial Services Industry team compensates with advisory value; delta is $50K/year — immaterial |
| **AWS owns Blu Age (best COBOL tool)** | Low | Blu Age is available on Azure Marketplace; AWS exclusive services not required |
| **AWS has the larger overall talent market** | Low | Azure talent is sufficient; financial services EU market is Azure-heavy |

### 9.4 Conditions on the Recommendation

The Azure recommendation holds under the following conditions. If these change, the evaluation should be revisited:

1. **DataVault replatforms its core technology stack away from .NET/SQL Server:** If a future CTO decides to migrate to a Go/PostgreSQL/Linux stack, the Hybrid Benefit advantage disappears and AWS becomes cost-competitive.

2. **A Tier 1 enterprise customer requires AWS-native hosting as a contractual term:** This would trigger a dual-cloud strategy evaluation. Current customer contracts do not specify cloud provider.

3. **Azure EU Data Boundary program is discontinued or materially changed:** DataVault would need to rebuild GDPR Art. 46 compliance architecture that Azure currently provides contractually. This would close the compliance advantage gap.

4. **AWS acquires a capability that eliminates the SSIS migration gap:** If AWS introduces an SSIS-compatible Integration Runtime, migration tooling scores should be re-evaluated.

---

## 10. Board-Level Strategic Summary

```
╔══════════════════════════════════════════════════════════════════════╗
║              BOARD DECISION SUMMARY — ONE PAGE VIEW                  ║
╠══════════════════════════════════════════════════════════════════════╣
║                                                                      ║
║  DECISION         Microsoft Azure — Primary Cloud Platform           ║
║  CONFIDENCE       High (8.65/10 vs. AWS 8.05/10 vs. GCP 7.30/10)   ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║                                                                      ║
║  TOP 3 REASONS TO SELECT AZURE                                       ║
║                                                                      ║
║  1. EU DATA BOUNDARY — Contractual GDPR residency commitment.        ║
║     Only Azure offers this. Reduces legal exposure for EU DPAs       ║
║     and is more defensible in regulatory examinations than any       ║
║     architecture-only enforcement approach.                          ║
║                                                                      ║
║  2. $4.3M COST ADVANTAGE over AWS over 5 years.                     ║
║     DataVault's existing Windows Server + SQL Server licenses        ║
║     are worth ~$710K/year on Azure and $0/year on AWS or GCP.       ║
║     This is not a pricing negotiation — it is a license asset        ║
║     that only Azure can utilize.                                     ║
║                                                                      ║
║  3. LOWEST MIGRATION RISK for the 20-system legacy estate.           ║
║     Azure runs SSIS packages natively; supports .NET Hybrid          ║
║     Benefit; has COBOL modernization partners on Marketplace.        ║
║     The AWS alternative requires SSIS rewrites across 6 systems,     ║
║     adding 4–6 months and $400K+ to the migration program.          ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║                                                                      ║
║  TOP 3 REASONS NOT TO SELECT ALTERNATIVES                            ║
║                                                                      ║
║  AWS: $4.3M MORE expensive over 5 years; SSIS migration risk;       ║
║       no EU Data Boundary; .NET team retraining required.            ║
║                                                                      ║
║  GCP: EU financial services talent unavailable at scale;             ║
║       no COBOL modernization tooling; financial services             ║
║       advisory depth insufficient; $4M more expensive.              ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║                                                                      ║
║  RISKS TO MONITOR                                                    ║
║                                                                      ║
║  ● Azure Unified Support cost escalation (review annually)           ║
║  ● Entra ID identity lock-in — maintain OIDC/SAML documentation     ║
║  ● Azure EU Data Boundary program scope — track service additions    ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║                                                                      ║
║  FINANCIAL IMPACT                                                    ║
║                                                                      ║
║  5-year cloud cost:    Azure $15.8M vs. AWS $20.1M vs. GCP $19.8M   ║
║  Azure advantage:      $4.0–$4.3M over 5 years                      ║
║  Break-even on migration investment: Month 31 (Q3 Year 3)           ║
║  Infrastructure COGS at Year 5: 6.2% of ARR (vs. >15% today)       ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║                                                                      ║
║  RECOMMENDED BOARD ACTION                                            ║
║                                                                      ║
║  Approve Microsoft Azure as DataVault's primary cloud platform       ║
║  for the 5-year modernization program, authorizing:                  ║
║                                                                      ║
║  ① Enterprise Agreement execution (3-year, Phase 0 commitment)       ║
║  ② Azure EU Data Boundary enrollment (for all EU subscriptions)      ║
║  ③ Unified Support agreement (Technical Account Manager access)      ║
║  ④ Phase 0 infrastructure deployment (Q3 2026 start)                 ║
║                                                                      ║
╚══════════════════════════════════════════════════════════════════════╝
```

---

*This evaluation document is the input to Architecture Decision Record ADR-001 (Cloud Platform Selection) and should be reviewed by the CFO, CISO, and CTO before board presentation. The financial analysis is based on publicly available Azure, AWS, and GCP pricing as of Q2 2026 and DataVault's documented license estate — any changes to DataVault's license position or cloud provider pricing should trigger a re-score of the Cost criterion.*
