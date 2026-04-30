# Regulatory Requirements — DataVault Financial Services
**Document Type:** Enterprise Architecture — Compliance Framework
**Author:** Enterprise Architect (Compliance-Focused)
**Date:** 2026-04-20
**Status:** Draft v1.0
**Related:** `docs/chamath-viduranga-month2-stakeholder-constraint-matrix.md`

---

## 1. Purpose and Scope

This document defines the regulatory requirements that DataVault Financial Services must satisfy, and maps each requirement to concrete architectural implementation approaches. It covers three primary frameworks:

| Framework | Jurisdiction | Trigger |
|-----------|-------------|---------|
| **GDPR** (General Data Protection Regulation) | EU / EEA | Any EU data subject data processed, regardless of DataVault's location |
| **CCPA / CPRA** (California Consumer Privacy Act / Rights Act) | California, USA | > $25M revenue OR > 100K consumers OR 50%+ revenue from data sales |
| **SOC 2 Type II** (Service Organization Control 2) | USA (global applicability) | Enterprise customer contractual requirement; IPO due diligence prerequisite |

DataVault operates a hybrid architecture: on-premise legacy infrastructure serving existing enterprise customers, with a phased migration to cloud (Azure-primary). Every implementation approach in this document must be viable across **both** environments and must not create compliance gaps during the transition period.

**Out of scope for this document (covered separately):**
- SEC Rule 17a-4 / FINRA 4511 recordkeeping
- MiFID II data quality obligations
- SOX IT General Controls (ITGC) for IPO readiness
- FCA PS21/3 operational resilience

---

## 2. GDPR — General Data Protection Regulation

### 2.1 Applicability Assessment

DataVault processes personal data in the following contexts:

| Data Category | Examples | GDPR Applicability |
|--------------|----------|-------------------|
| Enterprise customer employee data | Admin user accounts, API key holders, contact persons | Yes — B2B contact data is personal data |
| EU data subject financial data | Anonymized market data linked to identifiable individuals | Yes — if re-identification is reasonably possible |
| Customer-uploaded data | Client portfolios, trade histories containing individual positions | Yes — DataVault acts as Data Processor |
| DataVault employee data (EU-based) | HR records, access logs, email | Yes — DataVault is Data Controller |
| System metadata | IP addresses, session tokens, audit log entries | Yes — pseudonymous data remains personal data |

**Role determination:**
- For EU enterprise customers' data: DataVault is a **Data Processor**; the enterprise customer is the Data Controller
- For DataVault's own employee and admin data: DataVault is the **Data Controller**
- This dual role creates distinct obligations and must be architecturally reflected

---

### 2.2 GDPR Requirements Matrix

#### Article 5 — Principles of Processing

| Principle | Requirement | Implementation Approach |
|-----------|-------------|------------------------|
| **Lawfulness** | Processing must have a legal basis | Document lawful basis for each processing activity in Records of Processing Activities (RoPA); for B2B: legitimate interest or contractual necessity |
| **Purpose Limitation** | Data collected for one purpose cannot be reused for another | Classify data at ingestion with purpose tags; enforce purpose boundaries at API and database query layers |
| **Data Minimisation** | Collect only what is necessary | Schema review process before new data types onboarded; automated PII detection at ingestion to flag over-collection |
| **Accuracy** | Keep data accurate and up to date | Data lineage tracking for all financial data; TTL policies on cached copies; customer-facing data correction API |
| **Storage Limitation** | Do not retain data longer than necessary | Retention schedules enforced by automated purge jobs; retention metadata stored alongside data; exception process for legal hold |
| **Integrity and Confidentiality** | Protect against unauthorized access and accidental loss | Encryption at rest (AES-256) and in transit (TLS 1.3 minimum); access control via RBAC; immutable audit logs |

**Legacy system constraint:** On-premise databases were not designed with purpose tags or retention enforcement. Retrofitting requires a metadata layer, not schema modifications (which risk contract violations). Implement a **compliance metadata sidecar** — a separate store keyed by record identifier that carries purpose, retention date, and legal basis — queryable by both legacy and cloud systems.

---

#### Article 13/14 — Transparency and Privacy Notices

**Requirement:** Data subjects must be informed of processing activities, purposes, retention periods, and their rights.

**Implementation approach:**
- Maintain a **machine-readable privacy notice registry** that maps data types to retention periods and legal bases
- Enterprise customer DPAs must reference DataVault's sub-processor list (Article 28)
- For admin/employee data: publish layered privacy notices (summary + full detail)
- Automate notice version tracking — when processing changes, flag notices requiring update

---

#### Article 17 — Right to Erasure ("Right to be Forgotten")

**Requirement:** Data subjects may request deletion of personal data. Processing must cease and data deleted unless a legal exception applies (e.g., legal obligation, freedom of expression).

**Implementation challenges for DataVault:**
1. **Distributed data stores:** On-premise databases, cloud storage, backup sets, and analytics caches may all hold copies. Erasure must propagate to all.
2. **Financial record retention conflicts:** SOX Section 802 requires 7-year retention of certain financial records. GDPR Article 17(3)(b) exempts erasure where retention is required by law — but this must be documented and defensible.
3. **Backup propagation:** GDPR does not require immediate erasure from encrypted backups if the backup is inaccessible without breaking encryption — but restoration of that backup must re-apply the erasure.

**Implementation approach:**

```
ERASURE WORKFLOW
─────────────────────────────────────────────────────────
1. Subject Access / Deletion Request received
   → Log request with timestamp (triggers 30-day clock)
   → Check for legal hold or retention obligation
      → If exception: document, notify subject, close

2. Identify all data stores containing subject's data
   → Query the Data Inventory / RoPA for system list
   → Run erasure across: primary DB, read replicas,
     analytics DB, audit logs (pseudonymize, not delete),
     cache layers, file storage

3. Propagate to cloud and on-premise
   → On-premise: direct DB erasure job with cryptographic confirmation
   → Cloud: Azure Purge API or soft-delete with TTL enforcement
   → Backup sets: mark for exclusion on next restoration cycle

4. Verify and record
   → Generate erasure certificate with hash of deletion log
   → Store certificate for 3 years (proof of compliance)
   → Notify data subject within 30 days of receipt

AUDIT LOGS: Pseudonymize rather than delete — replace
subject identifier with one-way hash. Log content
preserved for security and legal; subject unlinkable.
─────────────────────────────────────────────────────────
```

**Legacy system constraint:** On-premise databases without soft-delete or logical partitioning require application-layer erasure jobs. Do not implement erasure as direct SQL DELETE in production — use a **deletion queue service** that batches, logs, and confirms erasure with idempotency guarantees.

---

#### Article 20 — Right to Data Portability

**Requirement:** Data subjects may request their data in a structured, commonly used, machine-readable format (e.g., JSON, CSV).

**Implementation approach:**
- Expose a **Data Export API** endpoint returning subject data as JSON with a standardized schema
- Cover all systems in scope (on-premise and cloud) via a unified export orchestration layer
- Response must be delivered within 30 days; target < 5 business days for standard requests
- Exclude derived data (analytics outputs not provided directly by the subject)

---

#### Article 25 — Privacy by Design and Default

**Requirement:** Data protection must be integrated into system design from the outset, not bolted on.

**Implementation approach for new cloud workloads:**
- **Architecture gate:** Every new service or data pipeline must complete a Data Protection Impact Assessment (DPIA) checklist before production deployment
- **Default to minimum exposure:** API responses must not return fields beyond what the requesting party is authorized to receive — enforce at the API gateway level, not left to individual service implementations
- **Pseudonymization first:** Where analytics can operate on pseudonymized data, do so. Re-identification keys stored separately with stricter access controls

**Legacy system constraint:** Legacy systems predate Privacy by Design. Apply compensating controls:
- API gateway as a data filter between legacy backends and external consumers
- Data masking layer for non-production environments (dev, staging must never contain production PII)

---

#### Article 28 — Data Processing Agreements (DPAs)

**Requirement:** When DataVault processes data on behalf of a controller (enterprise customer), a DPA is required specifying subject matter, duration, nature, purpose, type of data, and data subject categories.

**Implementation approach:**
- Maintain a **DPA template library** versioned in a contract management system
- Every new cloud sub-processor (Azure, any SaaS tool touching customer data) must be added to the sub-processor list with 30-day customer notification
- **Sub-processor change workflow:**

```
Sub-processor Addition Request
  → Legal review (max 5 business days)
  → Security questionnaire of sub-processor
  → Update sub-processor register
  → Send 30-day advance notification to all affected customers
  → If no objection after 30 days: proceed
  → If customer objects: assess contractual options
    (alternatives, contract amendment, or termination clause)
```

**Legacy system constraint:** Existing DPAs reference on-premise processing. Adding cloud sub-processors requires DPA amendments for all EU customers — coordinate with the cloud migration timeline so amendments are sent once (not per migration wave).

---

#### Article 32 — Security of Processing

**Requirement:** Implement appropriate technical and organizational measures relative to the risk — pseudonymization, encryption, confidentiality, integrity, availability, and resilience.

**Implementation approach:**

| Measure | On-Premise | Cloud (Azure) |
|---------|-----------|---------------|
| Encryption at rest | LUKS / BitLocker on storage volumes | Azure Storage Service Encryption (SSE) with CMK |
| Encryption in transit | TLS 1.3, internal network TLS for DB connections | TLS 1.3; Azure Private Endpoints for DB access |
| Key management | Hardware Security Module (HSM) on-premise | Azure Key Vault (HSM-backed) |
| Access control | AD group-based, quarterly review | Entra ID RBAC, Privileged Identity Management (PIM) |
| Pseudonymization | Application-layer hashing for analytics workloads | Same pattern; enforced at pipeline ingestion |
| Resilience | Redundant storage arrays, DR site | Azure Zone-Redundant Storage; cross-region replication |

---

#### Article 33/34 — Breach Notification

**Requirement:** Notify the supervisory authority within 72 hours of becoming aware of a personal data breach. If high risk to individuals: notify data subjects without undue delay.

**Implementation approach:**

```
BREACH NOTIFICATION WORKFLOW
────────────────────────────────────────────────────────
T+0h   Incident detected (SIEM alert, manual report,
       customer notification)

T+0-4h Triage: Is personal data involved?
       → No personal data: follow security incident process
       → Personal data involved: activate breach protocol

T+4h   Breach Coordinator (CISO + Legal) convened
       Initial impact assessment:
       - Data categories affected
       - Approximate number of data subjects
       - Likely consequences
       - Measures taken / planned

T+24h  Interim notification to supervisory authority
       (if 72-hour deadline at risk of being missed)
       Note: Article 33(4) allows phased notification

T+72h  Full notification to supervisory authority
       Required fields: nature, DPO contact, likely
       consequences, measures taken

T+72h+ If high risk to individuals: direct notification
       to affected data subjects (no undue delay)

Documentation: All breaches (reported and assessed-not-
reportable) must be logged in the Breach Register
with full evidence chain. Retention: minimum 3 years.
────────────────────────────────────────────────────────
```

**Legacy system constraint:** MTTD (mean time to detect) on legacy on-premise infrastructure is typically higher due to limited centralized logging. Deploy a SIEM aggregation layer that ingests on-premise syslog and application logs alongside cloud SIEM — this is a prerequisite for meeting 72-hour notification obligations.

---

#### Article 46 — Cross-Border Data Transfers

**Requirement:** Personal data may not be transferred outside the EU/EEA without an appropriate safeguard (adequacy decision, Standard Contractual Clauses (SCCs), Binding Corporate Rules).

**Current safeguards:**

| Transfer Route | Safeguard Mechanism | Status |
|---------------|--------------------|---------| 
| EU → USA (Azure US regions) | EU SCCs (2021 version) + Transfer Impact Assessment | Required |
| EU → UK | UK Adequacy Regulations / IDTA | Required post-Brexit |
| EU → DataVault US operations | Intra-group SCCs | Required |

**Implementation approach:**
- **Architecture enforcement:** EU customer data must never be processed in non-EU Azure regions. Enforce with Azure Policy rules that deny deployment of data services outside approved EU regions (West Europe, North Europe, Germany West Central)
- **Data residency labeling:** Tag all storage resources with data residency classification at provisioning time; automated compliance scan (Azure Policy / Defender for Cloud) runs nightly to detect drift
- **Transfer Impact Assessments (TIAs):** Maintain a TIA for each US sub-processor; review annually or on material change to sub-processor's legal environment
- **Schrems II monitoring:** Track regulatory developments; maintain contingency plan for data repatriation to EU-only infrastructure if US adequacy framework changes

---

### 2.3 GDPR Architecture Summary

```
GDPR COMPLIANCE ARCHITECTURE LAYERS
═══════════════════════════════════════════════════════════

  ┌─────────────────────────────────────────────────────┐
  │           DATA SUBJECT RIGHTS PORTAL                │
  │   Access · Rectification · Erasure · Portability    │
  └────────────────────┬────────────────────────────────┘
                       │
  ┌────────────────────▼────────────────────────────────┐
  │           RIGHTS ORCHESTRATION SERVICE              │
  │   Request routing · 30-day SLA tracking             │
  │   Cross-system coordination · Certificate generation│
  └──────┬──────────────┬──────────────┬───────────────┘
         │              │              │
  ┌──────▼──────┐ ┌─────▼──────┐ ┌───▼─────────────────┐
  │  On-Premise │ │   Cloud    │ │   Backup / Archive   │
  │  Legacy DBs │ │  Azure DBs │ │   Erasure Marking    │
  └─────────────┘ └────────────┘ └─────────────────────┘
         │              │
  ┌──────▼──────────────▼──────────────────────────────┐
  │          COMPLIANCE METADATA SIDECAR                │
  │   Purpose tags · Retention dates · Legal basis      │
  │   Erasure status · Legal hold flags                 │
  └─────────────────────────────────────────────────────┘
         │
  ┌──────▼──────────────────────────────────────────────┐
  │              AUDIT LOG STORE (WORM)                  │
  │   All processing activities · Immutable             │
  │   Pseudonymized subject references                  │
  └─────────────────────────────────────────────────────┘
```

---

## 3. CCPA / CPRA — California Consumer Privacy Act

### 3.1 Applicability Assessment

DataVault meets CCPA thresholds if it:
- Has annual gross revenue > $25M, **OR**
- Annually buys, sells, or shares personal information of 100,000+ consumers or households, **OR**
- Derives 50%+ of annual revenue from selling/sharing personal information

For a Series D financial data platform with enterprise customers, the revenue threshold is almost certainly met. Additionally, DataVault likely **shares** personal information (as defined by CPRA — broadly includes making data available to third parties for cross-context behavioral advertising or analytics) which triggers obligations regardless of threshold.

**Key CPRA additions to baseline CCPA (2023+):**
- Right to correct inaccurate personal information
- Right to limit use of sensitive personal information
- New category: "sensitive personal information" (financial account numbers, SSNs, biometrics)
- California Privacy Protection Agency (CPPA) enforcement (civil penalties up to $7,500/violation)

---

### 3.2 CCPA/CPRA Requirements Matrix

#### Consumer Rights

| Right | Requirement | DataVault Implementation |
|-------|-------------|------------------------|
| **Right to Know** | Disclose categories and specific pieces of PI collected, sources, business purpose, and third parties shared with | Privacy notice covering all data collected on California residents; respond to requests within 45 days |
| **Right to Delete** | Delete personal information on request (with exceptions for completing transactions, security, legal obligations, etc.) | Aligned with GDPR erasure workflow; CCPA exceptions mapped and documented separately |
| **Right to Correct** | Correct inaccurate personal information | Correction API; propagation across all data stores; confirmation to requestor |
| **Right to Opt-Out of Sale/Sharing** | Consumer may opt-out of sale or sharing of their PI | "Do Not Sell or Share" signal processing; Global Privacy Control (GPC) honor mechanism |
| **Right to Limit Sensitive PI Use** | Limit use of sensitive PI to purposes necessary for the service | Sensitive PI classification at ingestion; access controls restrict use to declared purpose |
| **Right of Non-Discrimination** | Cannot deny service or charge different price for exercising rights | Policy enforcement; monitoring of service delivery metrics vs. rights-exercise history |

---

#### Business Obligations

**Data Inventory and Mapping:**

DataVault must maintain a current inventory of:
- Categories of personal information collected (CCPA specifies 11 categories)
- Sources of that information
- Business or commercial purposes for collection
- Categories of third parties with whom it is shared

**Implementation approach:**
- Extend the GDPR RoPA to serve as the unified data inventory (one record, multiple jurisdiction tags)
- Automated data discovery scan (on new pipeline onboarding) flags PI categories
- Quarterly review cycle; legal sign-off on changes

**Sensitive Personal Information (SPI) — CPRA:**

Financial data qualifies as SPI under CPRA. Specific obligations:
- Disclose collection of SPI
- Allow consumers to limit use of SPI to service delivery purposes
- Apply additional access controls and audit logging

**Implementation approach:**
- Tag data fields classified as SPI at schema level (not just table level)
- SPI access requires elevated authorization (separate RBAC role)
- SPI audit log entries are retained for 5 years (CPRA compliance period)
- Any use of SPI outside service delivery purpose requires documented justification and consumer notification

---

#### Service Provider vs. Third Party Distinction

CCPA distinguishes between:
- **Service Provider:** Processes PI on behalf of a business under contract; restricted from using PI for own purposes
- **Third Party:** Receives PI without contractual service provider restriction → triggers opt-out obligations

DataVault's status:
- **Acting as Service Provider** to enterprise customers who are themselves businesses → must have CCPA-compliant service provider agreements
- **Acting as Business** for its own data collection (admin users, website visitors) → direct obligations apply

**Implementation approach:**
- CCPA Service Provider Agreement clauses in all enterprise customer contracts (confirm PI cannot be used for DataVault's own commercial purposes beyond the contracted service)
- Internal policy prohibiting use of customer PI for model training, product analytics, or any purpose outside contracted service
- Technical enforcement: customer data namespaced in separate logical partitions; access controls prevent cross-customer or cross-purpose queries

---

### 3.3 CCPA vs. GDPR Delta — What Changes Architecturally

Rather than building two parallel compliance systems, architect a **unified privacy rights platform** with jurisdiction-specific configuration. The following table shows where CCPA requires different handling from GDPR:

| Dimension | GDPR | CCPA/CPRA | Architectural Resolution |
|-----------|------|-----------|------------------------|
| Response window | 30 days (erasure, access) | 45 days (extendable 45 more) | Configurable SLA per request type, tagged with jurisdiction |
| Legal basis for processing | Explicit basis required (6 options) | No explicit basis requirement; opt-out model | Processing default is permitted; rights flow is different |
| Scope of "personal information" | Broad — any identified/identifiable natural person | Broadly similar; adds household-level data | Unified PI definition covers both |
| Sensitive data category | "Special categories" (health, religion, etc.) | "Sensitive personal information" (financial, biometric, etc.) | SPI/Special Category flag covers both; financial data flagged for both |
| Sale of data | No equivalent "sale" concept | "Sale or Sharing" — opt-out right | DataVault must assess if data sharing with analytics partners constitutes "sharing" under CPRA |
| Verification requirements | Identity verification before access | Reasonable method to verify; not overly burdensome | Two-factor verification for rights requests — satisfies both |
| Minors | Age-appropriate design obligations | Opt-in for under-16 sale/sharing | Financial data platform: negligible exposure; document assessment |

---

## 4. SOC 2 Type II

### 4.1 Framework Overview

SOC 2 is an audit standard developed by the AICPA evaluating a service organization's controls against the **Trust Services Criteria (TSC)**. Type II covers a defined **observation period** (typically 6–12 months) during which auditors test whether controls were operating effectively, not just whether they exist.

For DataVault at Series D:
- SOC 2 Type II is a **contract-blocking** requirement for enterprise customers — deals will not close without a clean report
- Investors and IPO underwriters treat a qualified opinion as a material risk
- The hybrid on-premise/cloud environment is the highest-risk factor for auditor findings — controls must be consistent across both environments

**Applicable Trust Services Criteria for DataVault:**

| Criteria | Applicability | Risk Level |
|----------|--------------|-----------|
| **CC — Common Criteria (Security)** | Mandatory | Critical |
| **A — Availability** | Mandatory for financial data platform | High |
| **C — Confidentiality** | Mandatory — customer data is confidential | High |
| **PI — Processing Integrity** | Required — data accuracy is the product | High |
| **P — Privacy** | Optional but recommended (GDPR/CCPA alignment) | Medium |

---

### 4.2 Common Criteria (Security) — CC Series

#### CC1 — Control Environment

| Control | Requirement | Implementation |
|---------|-------------|---------------|
| CC1.1 | Demonstrates commitment to integrity and ethical values | Code of conduct; annual training completion tracking; policy acknowledgment system |
| CC1.2 | Board exercises oversight of internal control | Board-level Security Committee with quarterly CISO briefings; documented in board minutes |
| CC1.3 | Management establishes structure, authority, and responsibility | Documented RACI for security functions; published security policies with named owners |
| CC1.4 | Demonstrates commitment to competence | Role-based training requirements; security certifications tracked; HR attestation |
| CC1.5 | Enforces accountability | Performance reviews include security KPIs; incidents tied to team retrospectives |

---

#### CC2 — Communication and Information

| Control | Requirement | Implementation |
|---------|-------------|---------------|
| CC2.1 | Uses relevant, quality information | Data quality controls at ingestion; error rate monitoring; pipeline health dashboards |
| CC2.2 | Communicates internally | Security policy communications log; all-hands security briefings documented |
| CC2.3 | Communicates externally | Customer-facing security page; vulnerability disclosure policy; incident notification procedures |

---

#### CC3 — Risk Assessment

| Control | Requirement | Implementation |
|---------|-------------|---------------|
| CC3.1 | Specifies suitable objectives | Annual risk assessment aligned to business objectives; risk register with owner assignment |
| CC3.2 | Identifies and analyzes risk | Quarterly risk review; threat modeling for new architecture components |
| CC3.3 | Assesses fraud risk | Fraud risk assessment covering data theft, insider threat, and financial misstatement scenarios |
| CC3.4 | Identifies and assesses significant changes | Change management process with security review gate; risk re-assessment triggered by material change |

**Implementation approach for DataVault:**
- Maintain a living **Risk Register** in the architecture repository
- Every ADR (Architecture Decision Record) must include a risk section
- Cloud migration waves require re-assessment before each wave begins

---

#### CC6 — Logical and Physical Access Controls

This is the highest-risk criteria area for DataVault given legacy access sprawl.

| Control | Requirement | Implementation |
|---------|-------------|---------------|
| CC6.1 | Implements logical access security | Entra ID SSO for all cloud resources; AD for on-premise; no shared accounts; MFA enforced |
| CC6.2 | Restricts prior to issuing credentials | Access provisioning requires manager + security team approval; Joiner/Mover/Leaver process documented |
| CC6.3 | Removes access when no longer required | Automated de-provisioning on HR termination event (< 24 hours); quarterly access review for all systems |
| CC6.6 | Implements logical access over infrastructure | No direct production database access without PAM tool (CyberArk or Azure PIM); just-in-time access |
| CC6.7 | Restricts transmission of confidential information | DLP policy on email and endpoint; TLS enforced on all data paths; no unencrypted external transfer |
| CC6.8 | Implements controls to prevent/detect malicious software | EDR on all endpoints and servers; CSPM for cloud; vulnerability scanning weekly |

**Legacy system constraint — access remediation plan:**

```
LEGACY ACCESS REMEDIATION SEQUENCE
────────────────────────────────────────────────────────
Phase 1 (Days 0–30): Discovery
  → Enumerate all service accounts and shared credentials
  → Map direct database access grants
  → Identify systems without MFA

Phase 2 (Days 31–60): Emergency Remediation
  → Rotate all shared/service account credentials
  → Enforce MFA on all admin and privileged accounts
  → Remove direct DB access for non-DBA roles
  → Deploy PAM tool for privileged session recording

Phase 3 (Days 61–90): Systematic Review
  → Quarterly access review cycle begins
  → Automated provisioning/de-provisioning connected to HR
  → Access certification campaign for all existing grants

Phase 4 (Ongoing): Continuous Control
  → Monthly access anomaly reports
  → Real-time alerting on privilege escalation attempts
  → Annual penetration test with access control scope
────────────────────────────────────────────────────────
```

---

#### CC7 — System Operations

| Control | Requirement | Implementation |
|---------|-------------|---------------|
| CC7.1 | Detects and monitors for new vulnerabilities | Vulnerability scanner (Qualys or Defender for Cloud) on all assets; weekly scan cadence; critical patch SLA: 72 hours |
| CC7.2 | Monitors system components | SIEM aggregating on-premise syslog + cloud activity logs; 24/7 alert monitoring |
| CC7.3 | Evaluates security events | Alert triage playbooks; severity classification matrix; escalation to CISO for P1 within 30 minutes |
| CC7.4 | Responds to security incidents | IR plan with roles, communications, and forensics procedures; tabletop exercise quarterly |
| CC7.5 | Identifies and addresses disclosure requirements | Breach notification SOP aligned to GDPR 72-hour and CCPA requirements |

**SIEM architecture for hybrid environment:**

```
ON-PREMISE                          CLOUD (AZURE)
───────────────                     ───────────────
Syslog → Forwarder                  Diagnostic Logs
App Logs → Agent                    Activity Logs
DB Audit Logs → Agent    ───────►   Azure Monitor / Sentinel
Windows Event Logs                  Defender for Cloud
Network Flow Logs                   
                                    ↓
                              SIEM Correlation Rules
                              Alert Triage Queue
                              Incident Ticketing
                              ↓
                         CISO Dashboard (real-time)
```

**Auditor consideration:** SOC 2 auditors will test that controls are operating in **both** environments equally. The SIEM must demonstrably cover on-premise assets — evidence of log gaps is a finding.

---

#### CC8 — Change Management

| Control | Requirement | Implementation |
|---------|-------------|---------------|
| CC8.1 | Manages changes | Documented change management process; all production changes via PR/MR with approval; emergency change procedure |

**Implementation approach:**

```
CHANGE MANAGEMENT GATES
──────────────────────────────────────────────────────
Standard Change:
  → PR opened → Peer review (≥ 1 approval)
  → Security review (for changes touching auth, data access, network)
  → Staging deployment + test verification
  → Change board notification (for customer-impacting changes)
  → Production deployment during approved window
  → Post-deploy monitoring (1-hour watch period)
  → Rollback plan documented before deploy begins

Emergency Change:
  → P1 incident declared
  → CISO or CTO verbal approval (documented retroactively)
  → Abbreviated testing (smoke test minimum)
  → Post-incident review within 48 hours
  → Change documented in change log within 24 hours

Evidence for SOC 2: Git history + PR approval records
are the primary evidence. Ensure PR approval is required
by branch protection rules — cannot be bypassed.
──────────────────────────────────────────────────────
```

---

### 4.3 Availability (A Series)

| Control | Requirement | Implementation |
|---------|-------------|---------------|
| A1.1 | Maintains current processing capacity | Capacity monitoring; auto-scaling policies; capacity review quarterly |
| A1.2 | Environmental protections over infrastructure | On-premise: data center controls (UPS, HVAC, fire suppression) — document third-party data center certifications; Cloud: Azure SLA documentation |
| A1.3 | Recovers from infrastructure disruptions | Tested DR plan; defined RTO/RPO; backup restoration testing quarterly |

**RTO/RPO targets for DataVault:**

| Tier | System | RPO | RTO |
|------|--------|-----|-----|
| Tier 0 — Critical | Real-time data feeds, API gateway | 5 minutes | 30 minutes |
| Tier 1 — High | Core data processing pipelines | 15 minutes | 2 hours |
| Tier 2 — Standard | Analytics workloads, reporting | 1 hour | 4 hours |
| Tier 3 — Low | Non-customer-facing systems | 24 hours | 24 hours |

**Auditor evidence:** DR tests must be documented with dates, participants, outcomes, and any identified gaps. Undocumented DR tests do not count.

---

### 4.4 Confidentiality (C Series)

| Control | Requirement | Implementation |
|---------|-------------|---------------|
| C1.1 | Identifies and maintains confidential information | Data classification scheme (Public, Internal, Confidential, Restricted); applied at data creation |
| C1.2 | Disposes of confidential information | Secure data deletion procedures; certificate of destruction for hardware; cloud: cryptographic erasure |

**Data classification for DataVault:**

| Classification | Examples | Controls |
|---------------|----------|---------|
| **Restricted** | Customer financial data, API keys, encryption keys | Encryption required; access logged; no export without approval |
| **Confidential** | Internal financial data, employee PII, source code | Encryption at rest; access-controlled; DLP monitoring |
| **Internal** | Internal communications, operational docs | Access-controlled; not for external sharing |
| **Public** | Marketing materials, published documentation | No special controls |

---

### 4.5 Processing Integrity (PI Series)

For a financial data platform, this is existential — the product is data accuracy.

| Control | Requirement | Implementation |
|---------|-------------|---------------|
| PI1.1 | Inputs complete, accurate, and authorized | Input validation at all ingestion points; checksums on data feeds; rejection log for malformed inputs |
| PI1.2 | System processing complete, accurate, timely, and authorized | Data reconciliation checks at pipeline stages; data quality metrics dashboard; SLA breach alerting |
| PI1.3 | Outputs complete, accurate, and authorized | Output checksums; delivery confirmation receipts; customer-facing data quality API |
| PI1.4 | Stored data protects integrity | Checksums on stored data; tampering detection (hash chain or WORM storage) |
| PI1.5 | Transmissions complete, accurate, and authorized | Message integrity verification (HMAC); delivery confirmation; retry-with-idempotency for failed deliveries |

**Data lineage implementation:**

```
DATA LINEAGE CHAIN (required for PI + regulatory audit)
──────────────────────────────────────────────────────
Source → [Ingestion Checksum] → Raw Store
       → [Transformation Log] → Processed Store
       → [Quality Gate]       → Validated Store
       → [Delivery Receipt]   → Customer API

Each stage records:
  - Input hash
  - Transformation applied
  - Output hash
  - Timestamp
  - Processing node identity

Stored in immutable lineage log (separate from
primary data store; append-only; 7-year retention)
──────────────────────────────────────────────────────
```

---

### 4.6 SOC 2 Audit Readiness — Evidence Collection Framework

SOC 2 Type II auditors test controls over a period (typically 6 months). Evidence must be **automatically collected and organized** — manual evidence gathering for 100+ controls during an audit is operationally unsustainable.

**Evidence automation requirements:**

| Control Area | Evidence Type | Collection Method | Retention |
|-------------|--------------|------------------|-----------|
| Access reviews | Quarterly review records | HR system export + access management tool | 2 years |
| MFA enforcement | Login event logs | SIEM query; % without MFA = 0 | 1 year |
| Vulnerability scans | Scan reports + remediation status | Scanner API export; ticket close dates | 1 year |
| Change management | PR approval records | GitHub/Azure DevOps API export | 2 years |
| Incident response | Incident tickets + postmortems | ITSM export | 3 years |
| Backup testing | DR test reports | Documented test results + sign-off | 2 years |
| Training completion | Security training records | LMS export | 2 years |
| Penetration tests | Annual pentest report | Third-party report + remediation plan | 3 years |

**Tooling recommendation:** Implement a **GRC platform** (Vanta, Drata, or Tugboat Logic) that integrates with GitHub, Azure, Okta/Entra ID, and ITSM tools to automate evidence collection. ROI: reduces audit preparation from ~400 hours to ~40 hours annually.

---

## 5. Cross-Framework Requirements

### 5.1 Unified Data Inventory (RoPA + CCPA Data Map)

A single data inventory serves all three frameworks. Minimum fields required:

| Field | GDPR | CCPA | SOC 2 |
|-------|------|------|-------|
| Data category | Required (RoPA) | Required (data map) | Supports C1.1 |
| Legal basis | Required | N/A | N/A |
| Purpose | Required | Required | Supports PI1.1 |
| Retention period | Required | Required | Supports C1.2 |
| Data residency / transfer | Required (Art. 30) | Required (third parties) | Supports CC6.7 |
| Sub-processors | Required (Art. 28) | Required (third parties) | Supports CC1.3 |
| Security controls | Required (Art. 32) | Implied | Required (CC6 series) |
| Sensitivity classification | Implied | Required (SPI) | Required (C1.1) |

**Quarterly review cycle:** Legal + CISO + Architecture jointly review and certify the data inventory. Changes require approval from all three functions.

---

### 5.2 Audit Log Requirements — Unified Standard

All three frameworks require audit logging. Define one standard that satisfies all:

```
AUDIT LOG ENTRY STANDARD
──────────────────────────────────────────────────────
Required fields (all events):
  timestamp:      ISO 8601 with millisecond precision
  event_type:     Enumerated (access, modify, delete, auth, export)
  actor_id:       Pseudonymized user/service identifier
  actor_ip:       Source IP (or internal service identifier)
  resource_id:    Affected resource identifier
  action:         Specific operation performed
  outcome:        success | failure | partial
  data_category:  Classification of data accessed
  jurisdiction:   EU | US-CA | US-other | APAC (for routing)
  session_id:     Correlated session identifier

GDPR-specific:
  legal_basis:    Basis for processing at time of access
  purpose:        Declared purpose tag

CCPA-specific:
  is_spi:         Boolean — sensitive personal information flag
  business_purpose: CCPA business purpose category

SOC 2-specific:
  control_point:  Relevant TSC control reference (e.g., CC6.1)
  change_ticket:  Associated change ticket reference (for CC8.1)

Storage: Append-only; WORM-compliant; encrypted at rest
Retention: 7 years (satisfies SOX + GDPR + SOC 2 + CCPA)
Access: Restricted to CISO, Legal, Audit function, and auditors
──────────────────────────────────────────────────────
```

---

### 5.3 Privacy Rights Request Platform — Unified

Build one platform that routes requests to the correct jurisdiction workflow:

```
INCOMING REQUEST
      │
      ▼
Jurisdiction Detection
  → EU/EEA resident?     → GDPR workflow (30-day SLA)
  → California resident? → CCPA workflow (45-day SLA)
  → Both?                → Apply strictest (GDPR)
  → Neither?             → Internal policy (document)
      │
      ▼
Identity Verification
  (Two-factor; consistent across jurisdictions)
      │
      ▼
Request Type Routing
  → Access     → Data Inventory Query + Export API
  → Erasure    → Deletion Queue + Legal Hold Check
  → Correction → Correction Workflow + Propagation
  → Portability → Export API (JSON/CSV)
  → Opt-Out    → CCPA sale/sharing suppression flag
      │
      ▼
SLA Tracking + Audit Logging
      │
      ▼
Response + Certificate Generation
```

---

## 6. Implementation Roadmap

### Phase 1: Foundation (Months 1–3)
Targets: Immediate compliance gaps that create enforcement or audit risk

| Workstream | Deliverable | Owner |
|------------|------------|-------|
| Access Remediation | Complete legacy access review; MFA enforced everywhere; PAM deployed | CISO + Engineering |
| Data Inventory | GDPR RoPA + CCPA data map completed and approved | Legal + Architecture |
| Audit Logging | Unified audit log standard deployed to all production systems | Engineering |
| DPA Review | All EU customer DPAs reviewed against current architecture | Legal |
| Breach Response | Incident response plan updated with 72-hour notification SOP | CISO + Legal |

### Phase 2: Operational Controls (Months 4–6)
Targets: SOC 2 observation period begins; controls must be operating consistently

| Workstream | Deliverable | Owner |
|------------|------------|-------|
| GRC Platform | Vanta/Drata deployed; evidence collection automated | CISO + Engineering |
| Rights Platform | GDPR/CCPA rights request platform live | Engineering + Legal |
| SIEM | Unified SIEM covering on-premise and cloud | Security Engineering |
| Change Management | PR-enforced change management with security gates | Engineering |
| DR Testing | First documented DR test for Tier 0/1 systems | Engineering |

### Phase 3: Cloud Migration Compliance (Months 7–12)
Targets: Ensure compliance holds through cloud migration; no gaps in hybrid state

| Workstream | Deliverable | Owner |
|------------|------------|-------|
| Sub-processor Notifications | 30-day notice sent to EU customers for Azure as sub-processor | Legal + CS |
| Data Residency Enforcement | Azure Policy rules deployed; EU data boundary verified | Architecture |
| SCCs Executed | Standard Contractual Clauses executed for US data transfers | Legal |
| SOC 2 Readiness | Pre-audit readiness assessment; gap closure | CISO |
| SOC 2 Type II Audit | Observation period complete; report issued | External Auditor |

### Phase 4: Continuous Compliance (Month 13+)
Targets: Compliance as steady-state operational practice, not project

| Workstream | Cadence | Owner |
|------------|---------|-------|
| Data Inventory Review | Quarterly | Legal + Architecture |
| Access Certification | Quarterly | CISO |
| DR Test | Quarterly (Tier 0/1); Annual (Tier 2/3) | Engineering |
| SOC 2 Observation | Continuous (12-month rolling) | CISO |
| Penetration Test | Annual | Third-party vendor |
| Privacy Impact Assessment | Per new data type / system | Architecture |
| Sub-processor Review | Annual + on change | Legal |
| Risk Assessment | Annual | CISO + Architecture |

---

## 7. Open Compliance Risks

| Risk | Framework | Probability | Impact | Mitigation |
|------|-----------|------------|--------|-----------|
| GDPR finding on legacy DPAs not reflecting cloud sub-processors | GDPR | High | High | Immediate DPA amendment campaign (Phase 1) |
| SOC 2 finding on access control gaps in on-premise systems | SOC 2 | High | Critical | Phase 1 access remediation; do not begin observation period until complete |
| CCPA non-compliance on "sharing" of data with analytics tools | CCPA | Medium | High | Audit all third-party data flows for CPRA "sharing" definition |
| Data residency violation during cloud migration | GDPR | Medium | Critical | Azure Policy enforcement before any EU data migrated |
| Breach notification failure due to MTTD > 72 hours | GDPR / CCPA | Medium | Critical | SIEM deployment is Phase 1 priority; P1 SLA for CISO notification |
| SOC 2 audit finding on hybrid environment control gaps | SOC 2 | High | High | Controls must be demonstrably equivalent on-premise and cloud before observation period begins |

---

*This document is an input to Architecture Decision Records (ADRs) for all systems that process regulated data. No new data pipeline, API endpoint, or infrastructure component may be approved for production without compliance review against this framework.*
