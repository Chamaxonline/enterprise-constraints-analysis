# DataVault Financial Services — Enterprise Architecture Documentation Suite

**Classification:** Confidential — Board and Executive Distribution Only  
**Version:** 1.0  
**Date:** April 2026  
**Prepared by:** Enterprise Architecture Team  
**Status:** Approved for Executive Review

---

## Executive Summary

This repository contains the complete Enterprise Architecture documentation suite supporting DataVault Financial Services' strategic modernization from aging on-premise infrastructure to a compliant hybrid/cloud architecture on Microsoft Azure.

The documentation suite was produced to support three concurrent imperatives:

1. **Regulatory compliance** — achieving GDPR, CCPA, and SOC 2 Type II certification required for EU enterprise expansion and Series E fundraising
2. **Infrastructure modernization** — replacing 20 legacy systems (some dating to 2003) that carry unacceptable operational and security risk at current scale
3. **IPO readiness** — reducing infrastructure COGS from 18.4% to 6.2% of ARR by Year 5, producing a board-presentable financial narrative

The architecture delivers a **net 5-year saving of $11,978,000** versus the status quo, breaks even at **Month 31**, and achieves full regulatory compliance across EU and US jurisdictions with hard data residency enforcement at the infrastructure level. An additional **$6,280,000** in incremental savings is identified through a dedicated FinOps optimization program, bringing total 5-year benefit to **$18,260,000**.

---

## Document Index

| # | Document | Architect Persona | Purpose | Audience |
|---|----------|-------------------|---------|----------|
| 1 | [Stakeholder Analysis](docs/stakeholder-analysis.md) | Enterprise Architect | Stakeholder map, conflict register, derived architecture principles | CTO, Board |
| 2 | [Regulatory Requirements](docs/regulatory-requirements.md) | Compliance Architect | GDPR / CCPA / SOC 2 requirements matrix with implementation approaches | CISO, Legal, Compliance |
| 3 | [Legacy System Assessment](docs/legacy-system-assessment.md) | Enterprise Architect | 20-system assessment with migration sequencing and critical path | CTO, Engineering VP |
| 4 | [5-Year TCO Model](docs/5-year-tco-model.md) | Architect + Financial Strategist | Full financial model with ROI, break-even, sensitivity analysis | CFO, CEO, Board |
| 5 | [Compliant Cloud Architecture](docs/compliant-cloud-architecture.md) | Senior Cloud Architect | Multi-region architecture design with compliance enforcement layers | CTO, CISO, Engineering |
| 6 | [Cloud Provider Evaluation](docs/cloud-provider-evaluation.md) | Cloud Strategist | Azure vs AWS vs GCP weighted decision matrix with recommendation | CTO, CFO, Board |
| 7 | [Multi-Region Deployment Architecture](docs/multi-region-deployment-architecture.md) | Cloud + Compliance Architect | Region topology, failover design, traffic routing, replication strategy | Engineering VP, SRE |
| 8 | [Disaster Recovery Strategy](docs/disaster-recovery-strategy.md) | Resilience + DR Architect | DR runbooks, ransomware playbook, testing schedule, governance model | CISO, CTO, Operations |
| 9 | [Cost Optimization Opportunities](docs/cost-optimization-opportunities.md) | Senior FinOps Architect | 10-category FinOps analysis, $6.28M incremental savings, prioritized roadmap | CFO, CTO, Board |
| 10 | [12-Month Migration Roadmap](docs/12-month-migration-roadmap.md) | Transformation Architect / Program Lead | Phase-by-phase migration plan, critical path, risk register, governance model | CTO, CFO, Board, Program Team |
| 11 | [Generative AI Maturity Analysis](docs/generative-ai-maturity-analysis.md) | Enterprise Technology Strategist / Innovation Architect | GenAI hype cycle position, maturity scorecard, 8 use cases, regulatory risk, 5-year ROI scenarios | CTO, CPO, Board |

---

## Reading Order

### For the Board and C-Suite (60 minutes)

```
1. Stakeholder Analysis        → Power map, conflicts, and derived principles
4. 5-Year TCO Model            → Financial case (executive summary section)
6. Cloud Provider Evaluation   → Section 10 (board decision summary)
8. Disaster Recovery Strategy  → Executive summary + escalation matrix
```

### For the CISO and Legal Team (90 minutes)

```
2. Regulatory Requirements     → Full document
5. Compliant Cloud Architecture → Compliance controls sections
8. Disaster Recovery Strategy  → Ransomware playbook + breach response
```

### For the Engineering Leadership Team (3–4 hours)

```
3. Legacy System Assessment    → Full document (migration sequencing)
5. Compliant Cloud Architecture → Full document
7. Multi-Region Deployment     → Full document
8. Disaster Recovery Strategy  → Runbooks + testing schedule
```

### For the CFO and Finance Team (45 minutes)

```
4. 5-Year TCO Model            → Full document
6. Cloud Provider Evaluation   → Section 6 (5-year cost comparison)
```

---

## Architecture at a Glance

### Company Profile

| Attribute | Value |
|-----------|-------|
| Company | DataVault Financial Services |
| Stage | Series D |
| ARR | $25–35M |
| Employees | 350 (80 engineers) |
| Customer base | B2B enterprise — EU and US |
| Regulatory scope | GDPR, CCPA/CPRA, SOC 2 Type II, SOX §802 |
| Infrastructure state | 20 on-premise legacy systems, aging hardware |

### Cloud Platform Decision

**Selected: Microsoft Azure**

| Provider | Weighted Score (/ 10) | 5-Year Cost |
|----------|----------------------|-------------|
| **Azure** | **8.65** | **$15.8M** |
| AWS | 8.05 | $20.1M |
| GCP | 7.30 | $19.8M |

Key differentiators: Azure Hybrid Benefit ($2.66M over 5 years), GDPR Binding Corporate Rules, superior legacy Microsoft ecosystem integration (SSIS, AD, SQL Server), and MicrosoftEntra ID Conditional Access for zero-trust.

### Target Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     GLOBAL LAYER                                │
│         Azure Front Door (WAF + Geo-Routing + CDN)             │
└──────────────────────┬──────────────────────────────────────────┘
                       │
          ┌────────────┴────────────┐
          │                         │
┌─────────▼──────────┐   ┌─────────▼──────────┐
│   EU JURISDICTION  │   │   US JURISDICTION  │
│                    │   │                    │
│  Frankfurt (Pri)   │   │  East US 2 (Pri)   │
│  Dublin    (DR)    │   │  West US 2 (DR)    │
│                    │   │                    │
│  [NO CROSS-BORDER  │   │  DATA RESIDENCY    │
│   VNet PEERING]    │   │  ENFORCED]         │
└────────────────────┘   └────────────────────┘
          │                         │
          └────────────┬────────────┘
                       │
┌──────────────────────▼──────────────────────┐
│          HYBRID CONNECTIVITY LAYER           │
│   ExpressRoute (MACsec) + VPN Gateway HA    │
│   BGP with Global Reach DISABLED            │
└──────────────────────┬──────────────────────┘
                       │
┌──────────────────────▼──────────────────────┐
│            ON-PREMISE (HYBRID)               │
│   20 Legacy Systems — Phased Decommission   │
│   (2026 Q3 → 2028+)                         │
└─────────────────────────────────────────────┘
```

### Financial Summary

| Metric | Value |
|--------|-------|
| 5-Year status quo TCO | $75,814,000 |
| 5-Year modernized TCO | $63,836,000 |
| **Net 5-year saving (baseline)** | **$11,978,000** |
| FinOps incremental saving (expected case) | $6,280,000 |
| **Total 5-year saving (modernization + FinOps)** | **$18,258,000** |
| Total migration investment | $14,830,000 |
| Break-even (baseline) | Month 31 |
| Break-even (with FinOps) | **Month 26** |
| NPV (10% discount rate) | $6,707,421 |
| Azure Hybrid Benefit saving | $2,660,000 (5-year) |
| FinOps program ROI | 13.2× (13 years savings per $1 invested) |
| Infrastructure COGS Year 5 (baseline) | 15.1% of ARR |
| Infrastructure COGS Year 5 (with FinOps) | **5.8% of ARR** (down from 18.4%) |

### Recovery Targets

| Tier | Systems | RTO Target | RPO Target |
|------|---------|-----------|-----------|
| T0 — Automated | API Gateway, Auth, Core Data | **< 5 minutes** | **< 1 minute** |
| T1 — Business Critical | Trading data, Analytics, Billing | **< 4 hours** | **< 15 minutes** |
| T2 — Operational | Reporting, Config, Audit | < 8 hours | < 1 hour |
| T3 — Administrative | HR, Dev tools, Internal portals | < 24 hours | < 4 hours |

---

## Key Architectural Decisions

The following ADRs (Architecture Decision Records) govern this architecture. Full context is documented within each referenced document.

| ADR | Decision | Rationale | Document |
|-----|----------|-----------|----------|
| ADR-01 | Azure over AWS/GCP | Hybrid Benefit, EU sovereignty, legacy integration | [Cloud Provider Evaluation](docs/cloud-provider-evaluation.md) |
| ADR-02 | No cross-jurisdiction VNet peering | GDPR Art. 46 hard data residency enforcement | [Compliant Cloud Architecture](docs/compliant-cloud-architecture.md) |
| ADR-03 | Customer-Managed Keys (CMK) via Key Vault Premium HSM | Financial data encryption compliance; breach notification threshold | [Compliant Cloud Architecture](docs/compliant-cloud-architecture.md) |
| ADR-04 | ExpressRoute over VPN for primary connectivity | Deterministic latency < 100ms p95; MACsec L2 encryption | [Multi-Region Deployment](docs/multi-region-deployment-architecture.md) |
| ADR-05 | Hub-and-spoke VNet topology per region | Centralized security control; network segmentation without mesh complexity | [Compliant Cloud Architecture](docs/compliant-cloud-architecture.md) |
| ADR-06 | Separate Sentinel workspaces per jurisdiction | GDPR prohibition on EU log data leaving EU; SOC 2 audit trail integrity | [Compliant Cloud Architecture](docs/compliant-cloud-architecture.md) |
| ADR-07 | API-first legacy integration (APIM façade Day 1) | Preserve customer contracts during Strangler Fig migration; zero-downtime | [Legacy System Assessment](docs/legacy-system-assessment.md) |
| ADR-08 | Active-passive DR (not active-active) | Active-active would require cross-border data sync, violating GDPR Art. 46 | [Multi-Region Deployment](docs/multi-region-deployment-architecture.md) |
| ADR-09 | Resource Guard in separate Azure AD tenant | Production tenant compromise cannot authorize backup deletion (ransomware resilience) | [Disaster Recovery Strategy](docs/disaster-recovery-strategy.md) |
| ADR-10 | IAM (SYS-20) and Entitlement (SYS-11) as P0 migration | All other migrations blocked until identity platform is modernized | [Legacy System Assessment](docs/legacy-system-assessment.md) |

---

## Compliance Coverage

| Regulation | Key Requirements | Coverage |
|------------|-----------------|----------|
| GDPR | Art. 5 (minimization), Art. 17 (erasure), Art. 25 (privacy by design), Art. 32 (security), Art. 46 (transfer safeguards) | Azure Policy DENY rules, CMK cryptographic erasure, separate EU subscription, Purview data classification |
| CCPA/CPRA | Right to know, delete, opt-out, correct; SPI handling; subprocessor requirements | Unified Privacy Rights Platform, consent management, DPA templates |
| SOC 2 Type II | CC1–CC8 (Common Criteria), Availability, Confidentiality, Processing Integrity | Sentinel SIEM, Defender for Cloud CSPM, PIM just-in-time access, WORM audit logs |
| SOX §802 | 7-year financial record retention | WORM immutable storage, Azure Backup with Resource Guard, air-gapped tape (LTO-9) |

---

## Migration Critical Path

```
2026 Q3–Q4 (P0): IAM Modernization (SYS-20) + Entitlement Engine (SYS-11)
     │
     ▼
2026 Q4–2027 Q1 (P1): APIM Façade live + 4 high-risk systems migrated
     │  • SYS-20: IAM → Entra ID
     │  • SYS-11: DEPE → cloud-native
     │  • SYS-14: DQE → Azure Data Factory
     │  • SYS-07: APIM gateway live
     ▼
2027 Q1–Q3 (P2): Core platform migration (7 systems)
     │  • SYS-03: HDW Oracle → Azure SQL Hyperscale (24–30 months effort)
     │  • SYS-01: FDIS, SYS-02: RTPE, SYS-04: CRS, SYS-05: RCE
     ▼
2027 Q3–2028 Q1 (P3): Analytics and secondary systems
     │  • SYS-08: AHDE, SYS-09: AMS, SYS-10: CDS
     ▼
2028+ (P4): Mainframe decommission (SYS-06 CAPS)
        • IBM z14 COBOL → cloud-native (24–36 months, separate track)
        • Requires 2 COBOL engineers retained for full duration
```

---

## Stakeholder Conflict Register (Summary)

Six structural conflicts were identified and resolved through architecture principles. Full analysis is in the [Stakeholder Analysis](docs/stakeholder-analysis.md).

| Conflict | Parties | Resolution |
|----------|---------|------------|
| C-01: Migration pace vs. uptime | CTO vs. VP Engineering | Wave-based migration with APIM façade; 99.9% SLA contractual floor |
| C-02: Compliance cost vs. fiscal discipline | CISO vs. CFO | Compliance-as-enabler framing; compliance COGS amortized against EU deal value |
| C-03: Public cloud vs. data sovereignty | CISO vs. CTO | Azure sovereign regions + Policy DENY rules satisfying both |
| C-04: Platform lock-in vs. velocity | Board vs. CTO | Azure primary + portability layer; Azure Hybrid Benefit justifies lock-in |
| C-05: Legacy preservation vs. technical debt | VP Engineering vs. Product | Strangler Fig with API contract preservation; no big-bang rewrites |
| C-06: IPO cost optics vs. migration investment | CFO vs. CTO | ASC 350-40 capitalization (~$3.1M); Year 3+ OpEx below status quo |

---

## Derived Architecture Principles

Derived from stakeholder analysis and applied throughout all 8 documents:

| ID | Principle | Applied In |
|----|-----------|-----------|
| P1 | **Abstraction Before Migration** — Deploy APIM façade on Day 1; never break customer API contracts | ADR-07, legacy assessment |
| P2 | **Compliance by Construction** — Use Azure Policy DENY over detective controls | ADR-02, ADR-03, cloud architecture |
| P3 | **Jurisdiction as an Infrastructure Primitive** — Enforce data residency at network layer, not application layer | ADR-02, ADR-08, multi-region deployment |
| P4 | **Migration Waves Bound ARR Risk** — No wave proceeds if preceding wave's system carries > 15% of ARR | Legacy critical path, TCO model |
| P5 | **Zero Trust, Not Network Trust** — No implicit trust based on VNet membership; Entra ID Conditional Access on every access | Cloud architecture, DR strategy |
| P6 | **Cost Transparency** — All cloud spend tagged by workload, environment, and business unit for showback | TCO model, cloud architecture |

---

## Document Authorship and Governance

| Role | Responsibility |
|------|---------------|
| Enterprise Architecture Team | Document authorship and maintenance |
| CISO | Review and sign-off on Documents 2, 5, 8 |
| CTO | Final approval on all architectural decisions |
| CFO | Review and sign-off on Document 4 |
| Legal / Compliance | Review and sign-off on Document 2 |
| Board | Quarterly review of strategic alignment |

**Review cadence:** Architecture review board meets quarterly. Documents are versioned and updated following each review or significant infrastructure change. All ADR changes require CTO + CISO dual sign-off.

---

## Glossary of Key Terms

| Term | Definition |
|------|-----------|
| APIM | Azure API Management — the API gateway layer |
| BCP | Business Continuity Plan |
| CMK | Customer-Managed Key — encryption keys held by DataVault, not Microsoft |
| CSPM | Cloud Security Posture Management (Microsoft Defender for Cloud) |
| DR | Disaster Recovery |
| ExpressRoute | Dedicated private network circuit from on-premise to Azure (not public internet) |
| Hub-and-spoke | Network topology where a central hub VNet connects to spoke VNets for each workload zone |
| MACsec | Media Access Control Security — Layer 2 encryption on ExpressRoute circuits |
| PIM | Privileged Identity Management — just-in-time elevated access |
| PITR | Point-in-Time Restore — database recovery to any second within retention window |
| Resource Guard | Azure Backup protection mechanism in a separate tenant preventing unauthorized deletion |
| RPO | Recovery Point Objective — maximum tolerable data loss (15 minutes for Tier 1) |
| RTO | Recovery Time Objective — maximum tolerable downtime (4 hours for Tier 1) |
| SIEM | Security Information and Event Management (Microsoft Sentinel) |
| Strangler Fig | Migration pattern: route traffic through new system while legacy runs in parallel; decommission legacy when migration is complete |
| TCO | Total Cost of Ownership — all direct and indirect costs over a defined period |
| WORM | Write Once Read Many — immutable storage that cannot be modified or deleted (used for compliance archives) |
| Zero Trust | Security model: never trust, always verify — no implicit access based on network location |

---

*DataVault Financial Services — Enterprise Architecture Suite v1.0*  
*All documents are confidential. Distribution restricted to named recipients.*
