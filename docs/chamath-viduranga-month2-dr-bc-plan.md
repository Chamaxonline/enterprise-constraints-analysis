# Disaster Recovery Strategy
## DataVault Financial Services — Enterprise Resilience Architecture
**Document Type:** Enterprise Architecture — Business Continuity and Disaster Recovery
**Author:** Senior Enterprise Resilience, Security, and DR Architect
**Date:** 2026-04-20
**Status:** Final v1.0
**Owner:** CISO + CTO (joint ownership)
**Review Cycle:** Annual + after every declared disaster event
**Related:** `docs/chamath-viduranga-month2-multi-cloud-architecture.md` · `docs/chamath-viduranga-month2-multi-cloud-architecture.md` · `docs/chamath-viduranga-month2-compliance-requirements.md`

---

## 1. Executive Summary

This document defines DataVault Financial Services' enterprise disaster recovery strategy — the authoritative reference for how the platform survives, responds to, and recovers from any event that materially disrupts operations or threatens data integrity.

**Business continuity targets:**

| Metric | Target | Scope |
|--------|--------|-------|
| **Recovery Time Objective (RTO)** | **4 hours** | Tier 1 business-critical systems |
| **Recovery Point Objective (RPO)** | **15 minutes** | All systems with transactional data |
| RTO — Tier 0 (customer API, entitlements) | < 5 minutes | Automated failover architecture |
| RTO — Tier 2 (reporting, portal) | < 8 hours | Warm restore |
| RTO — Tier 3 (internal tools) | < 24 hours | Cold restore |

**The primary DR design principle:** DataVault's data residency constraints are not suspended during a disaster. EU customer data never moves to US infrastructure — not in normal operation, not under DR conditions. A disaster that makes the EU environment completely unavailable results in EU customer service interruption, not cross-boundary data transfer. This is a contractual and regulatory obligation, and the DR architecture is designed accordingly.

**Ransomware as the primary threat scenario:** Given DataVault's legacy estate (EOL operating systems, Java 6 applications, unencrypted credential stores), ransomware is the highest-probability, highest-impact DR scenario. The backup architecture is designed to survive a complete encryption of all production and DR environments — with isolated, immutable, multi-vault recovery points that no attacker can reach even with full domain administrator compromise.

---

## 2. Threat Model and Risk Classification

### 2.1 Disaster Scenario Taxonomy

```
THREAT LANDSCAPE — PROBABILITY × IMPACT MATRIX
═══════════════════════════════════════════════════════════════════════

CATASTROPHIC IMPACT
│
│  [Ransomware     ]  [Nation-state    ]  [Cascade data  ]
│  [double extortion]  [supply chain   ]  [corruption    ]
│                      [attack         ]
│
HIGH IMPACT
│  [Single region  ]  [Data breach     ]  [Regulatory    ]
│  [cloud failure  ]  [(exfiltration)  ]  [enforcement   ]
│                                         [action        ]
│  [ExpressRoute   ]  [CMK key         ]  [Insider       ]
│  [dual circuit   ]  [compromise      ]  [threat        ]
│  [failure        ]
│
MODERATE IMPACT
│  [Single AZ      ]  [Database        ]  [DDoS          ]
│  [failure        ]  [corruption      ]  [(volumetric)  ]
│
│  [Certificate    ]  [DNS hijacking   ]  [API gateway   ]
│  [expiry         ]                      [failure       ]
│
LOW IMPACT
│  [Service        ]  [Non-critical    ]  [Capacity      ]
│  [degradation    ]  [system outage   ]  [limit hit     ]
│
└──────────────────────────────────────────────────────────────────
   LOW PROBABILITY          MEDIUM              HIGH PROBABILITY
════════════════════════════════════════════════════════════════════

RISK PRIORITY ORDER FOR DR DESIGN:
  P1: Ransomware / destructive malware
  P2: Single region failure (cloud platform)
  P3: Data corruption (silent, detected late)
  P4: Security breach with data exfiltration
  P5: ExpressRoute complete failure
  P6: Single availability zone failure
  P7: Regulatory enforcement triggering service suspension
  P8: Key management failure (CMK access lost)
```

### 2.2 Recovery Tier Classification

```
SYSTEM TIER CLASSIFICATION
═══════════════════════════════════════════════════════════════════════

TIER 0 — MISSION CRITICAL (RTO: < 5 minutes, RPO: 0 — active redundancy)
────────────────────────────────────────────────────────────────────────
Systems:    Customer API Gateway (SYS-07 → APIM cloud)
            Entitlement Service (SYS-11 cloud)
            Identity / Authentication (SYS-20 → Entra ID)
            Real-time Data Delivery (SYS-08 cloud streaming)
Recovery:   Automated — zone-redundant + active-passive DR region
            No human intervention required
Business    Revenue stops immediately. SLA breach within minutes.
impact:     Regulatory clock starts if data delivery fails.

TIER 1 — BUSINESS CRITICAL (RTO: 4 hours, RPO: 15 minutes)
─────────────────────────────────────────────────────────────────────
Systems:    Historical Data Warehouse (SYS-03)
            Data Normalization Engine (SYS-02)
            Market Data Feed Handler (SYS-01)
            Data Quality Engine (SYS-05)
            Regulatory Reporting System (SYS-15)
            Corporate Actions System (SYS-06)
            Audit Logging System (SYS-14)
Recovery:   Warm restore — automated failover scripts + manual validation
Business    Significant revenue impact. Data delivery delayed.
impact:     Regulatory reporting at risk if > 24hr outage.

TIER 2 — IMPORTANT (RTO: 8 hours, RPO: 1 hour)
─────────────────────────────────────────────────────────────────────
Systems:    Reporting/Analytics Engine (SYS-09)
            Customer Portal (SYS-10)
            Reference Data System (SYS-04)
            Billing System (SYS-13)
            Data Archival System (SYS-19)
Recovery:   Backup restore — automated infrastructure + DB restore
Business    Customer experience degraded. No revenue loss (short-term).
impact:     SLA measurement impacted.

TIER 3 — STANDARD (RTO: 24 hours, RPO: 24 hours)
─────────────────────────────────────────────────────────────────────
Systems:    Internal BI / Analytics (SYS-17)
            Customer Onboarding (SYS-12)
            Infrastructure Monitoring (SYS-16)
            Vendor Connector Framework (SYS-18)
Recovery:   Cold restore from daily backups
Business    Internal productivity impact only.
impact:     No customer or regulatory impact.
═══════════════════════════════════════════════════════════════════════
```

---

## 3. Backup Strategy

### 3.1 Backup Architecture Overview

```
BACKUP ARCHITECTURE — DEFENSE IN DEPTH
═══════════════════════════════════════════════════════════════════════

LAYER 1: OPERATIONAL BACKUPS (Azure-native, automated)
  Purpose: Fast recovery from operational failures (accidental delete, corruption)
  Location: Same Azure region as primary; zone-redundant storage
  Retention: 7–35 days (service dependent)
  Access: Production team (with approval)

LAYER 2: REGIONAL DR BACKUPS (Geo-replicated, within compliance boundary)
  Purpose: Region-level failure recovery
  Location: DR region within same compliance boundary (EU→EU, US→US)
  Retention: 35–90 days
  Access: CISO + CTO authorization required

LAYER 3: IMMUTABLE COMPLIANCE ARCHIVE (WORM, isolated vault)
  Purpose: Ransomware resilience; regulatory retention; legal hold
  Location: Separate Azure subscription (isolated from production tenant)
  Retention: 7 years (SOX + GDPR minimum)
  Immutability: Azure Blob WORM — time-locked, cannot be deleted or modified
  Access: CISO + Legal only; deletion requires multi-party authorization

LAYER 4: OFFLINE / AIR-GAPPED BACKUP (on-premise systems only)
  Purpose: Ultimate recovery from complete cloud+on-prem compromise
  Location: Physical media (encrypted LTO-9 tape) in bank-grade secure vault
  Retention: 12-month rolling (last 12 monthly full backups)
  Access: Physical key + dual control (CISO + CTO must both authorize)

RANSOMWARE KILL SWITCH:
  Azure Backup Vault: Protected by Resource Guard in separate Azure AD tenant
  Resource Guard:     Admin in production tenant CANNOT approve backup deletion
                      Requires admin in isolated "vault guardian" tenant
  Effect:             Ransomware with full production AD compromise cannot
                      delete or modify any WORM backup
═══════════════════════════════════════════════════════════════════════
```

### 3.2 Backup Schedule by Data Store

#### Azure SQL Hyperscale (SYS-03 Historical DW, SYS-11 Entitlements)

```
AZURE SQL HYPERSCALE BACKUP SCHEDULE
══════════════════════════════════════════════════════════════════════

Azure SQL Hyperscale provides automated backups managed by Microsoft.
DataVault configures retention and compliance settings.

Backup Type         Frequency        Retention (Prod)   Retention (Archive)
──────────────────────────────────────────────────────────────────────────
Full backup         Weekly           35 days            7 years (WORM export)
Differential        Every 12 hours   35 days            Not archived
Transaction log     Every 5–12 min   35 days            Not archived
Long-term retention Monthly full     N/A                7 years (immutable)
LTR weekly         Weekly full       N/A                1 year

Point-in-Time Restore (PITR): Any point within last 35 days
RPO achieved:       5–12 minutes (transaction log interval) → RPO < 15min ✓

Geo-redundant backup: ENABLED
  EU backups geo-replicated to: North Europe (Dublin) — EU boundary only
  US backups geo-replicated to: West US 2 — US boundary only
  Cross-boundary backup replication: DISABLED (Azure Policy)

Backup encryption:  AES-256 with service-managed key (backup key)
                    Separate from CMK used for data-at-rest

Long-Term Retention export process (monthly):
  SQL → .bacpac export → Azure Data Factory → WORM Blob (isolated subscription)
  Verification: SHA-256 hash recorded; compared on restore attempt
  Notification: CISO dashboard; backup job success/failure alert
```

#### Azure Cosmos DB (Entitlements, Reference Data, Configuration)

```
COSMOS DB BACKUP SCHEDULE
══════════════════════════════════════════════════════════════════════

Mode: Continuous backup (recommended for all DataVault Cosmos accounts)
  ● Point-in-time restore: Any point within last 30 days
  ● RPO: Near-zero (continuous backup writes alongside operations)
  ● RTO for PITR restore: 1–4 hours (depending on data volume)
  ● Geo-redundant: YES (backup copies in DR region within boundary)

Compliance archive (monthly snapshot):
  Cosmos DB → Azure Data Factory export → Parquet format
  → WORM Blob Storage (isolated archive subscription)
  → Retention: 7 years immutable

Account-level backup policy:
  Backup storage redundancy: Zone-redundant → Geo-redundant
    (within compliance boundary: EU→EU, US→US only)
  Retention period: 30 days
  Backup interval: Continuous
```

#### Azure Blob Storage (WORM Archives, Files, Market Data)

```
AZURE BLOB STORAGE BACKUP STRATEGY
══════════════════════════════════════════════════════════════════════

Primary storage redundancy: GZRS (Geo-Zone Redundant)
  → Automatically replicates to DR region within compliance boundary
  → 99.99999999999999% (16 nines) durability

WORM containers (compliance data, audit logs):
  Immutability policy: Time-based retention lock
  Retention period: 7 years (2,557 days)
  Lock status: LOCKED (cannot reduce retention period once locked)
  Legal hold: Available for regulatory/litigation hold (separate from WORM)
  Versioning: ENABLED — every overwrite creates a new version (no silent data loss)
  Soft delete: 30 days (non-WORM containers)

Archive tier lifecycle:
  Hot tier: 0–90 days (active data, recent backups)
  Cool tier: 90–365 days (recent archives, backup sets)
  Archive tier: 365+ days (compliance retention, infrequently accessed)
  Deletion: Only after retention period expires AND CISO authorization
```

#### On-Premise Systems (IBM z14, Oracle, Linux VMs)

```
ON-PREMISE BACKUP SCHEDULE
══════════════════════════════════════════════════════════════════════

IBM z14 Mainframe (SYS-06 CAPS, SYS-15 partial):
  Backup type:    IBM FlashCopy (DASD point-in-time snapshot)
  Schedule:       Full FlashCopy: Daily at 02:00 CET
                  Incremental: Every 4 hours during production windows
  Target:         IBM DS8900F on-prem storage → replicated to Azure Blob
                  via Azure Storage Mover (ExpressRoute path)
  Retention:      30 days on-prem; 7 years in Azure WORM archive
  Test:           Monthly restore drill (subset of data)
  CRITICAL RISK:  FlashCopy requires z14 to be operational.
                  If z14 hardware fails before migration: restore from tape
                  LTO-9 offline tape: Weekly full (Friday 22:00 CET)
                  Tape stored: Off-site vault (Recall/Iron Mountain equivalent)

Oracle Databases (SYS-03 HDW, SYS-11 DEPE, SYS-04 RDMS):
  Backup type:    Oracle RMAN (Recovery Manager) — industry standard
  Schedule:
    Full backup:      Sunday 01:00 local
    Level 1 incremental: Mon–Sat 01:00 local
    Archive log:      Every 15 minutes → RPO compliance
  Target:         On-prem Oracle backup location → Azure Blob Storage
                  via Azure Backup MARS agent (installed on Oracle host)
                  Encrypted in transit (TLS 1.3 over ExpressRoute)
  Retention:      35 days RMAN (on-prem), 7 years WORM (Azure archive)
  Validation:     RMAN VALIDATE DATABASE weekly (verify backup integrity)
  Restore test:   Quarterly full restore to isolated test Oracle instance

Windows Server VMs (SYS-08 RDDP, SYS-10 CSP, SYS-20 IAM):
  Backup type:    Azure Backup (MARS agent) for files + system state
                  VM-level: Azure Backup vault (application-consistent)
  Schedule:       Daily VM snapshot (00:00); hourly enhanced backup for Tier 0/1
  Retention:      30 days (daily), 12 weeks (weekly), 12 months (monthly)
  Target:         Azure Backup Vault (protected by Resource Guard)
  Encryption:     AES-256; backup encryption key in isolated Key Vault

Linux VMs (SYS-01 MDFH, SYS-02 DNE, SYS-05 DQVE):
  Backup type:    Azure Backup vault (application-consistent snapshot)
  Schedule:       Daily 00:30; transaction logs every 15 minutes (for DB hosts)
  Retention:      35 days standard; 12 months long-term
  Encryption:     Same as Windows VMs above
```

### 3.3 Backup Retention Policy Matrix

```
RETENTION POLICY — COMPLIANCE-AWARE
═══════════════════════════════════════════════════════════════════════

Data Category          Daily    Weekly   Monthly  Annual   7-Year
─────────────────────────────────────────────────────────────────────
Financial time-series  35 days  1 year   5 years  7 years  WORM lock
Customer personal data 35 days  1 year   (GDPR:   7 years  WORM lock
  (EU — GDPR)                            erasure on request possible)
Customer personal data 35 days  1 year   5 years  7 years  WORM lock
  (US — CCPA)
Audit logs (all)       35 days  1 year   5 years  7 years  WORM lock
Regulatory filings     35 days  1 year   7 years  7 years  WORM lock
Market data (raw)      7 days   3 months 1 year   7 years  WORM lock
Internal/operational   7 days   30 days  N/A      N/A      N/A
─────────────────────────────────────────────────────────────────────
MINIMUM LEGALLY REQUIRED RETENTION:
  GDPR: "No longer than necessary" (varies by purpose; min not specified)
  SOX Section 802: 7 years minimum for financial records
  FINRA Rule 4511: 6 years for most financial records
  CCPA: No statutory minimum; 2+ years recommended for litigation
ADOPTED STANDARD: 7 years for all regulated data → satisfies all frameworks
═══════════════════════════════════════════════════════════════════════
```

### 3.4 Ransomware-Resilient Backup Architecture

```
RANSOMWARE RESILIENCE MODEL — 3-2-1-1-0 RULE
═══════════════════════════════════════════════════════════════════════

3 copies of data (original + 2 backups)
2 different storage types (cloud + offline)
1 copy off-site (geographically separate region within boundary)
1 copy offline / air-gapped (immune to network-based attack)
0 errors on the last backup test (verified, not assumed)

ARCHITECTURE:
                    ┌─────────────────────────────────────────┐
                    │           PRODUCTION ENVIRONMENT         │
                    │    (Could be compromised by ransomware)  │
                    └───────────────────┬─────────────────────┘
                                        │ Continuous replication
                    ┌───────────────────▼─────────────────────┐
                    │     DR REGION (within boundary)          │
                    │  Azure SQL geo-secondary, Cosmos replica │
                    │     (Could be compromised if attacker    │
                    │      has Azure tenant admin access)      │
                    └───────────────────┬─────────────────────┘
                                        │ Daily export
                    ┌───────────────────▼─────────────────────┐
                    │  ISOLATED BACKUP SUBSCRIPTION           │
                    │  Azure Backup Vault + WORM Blob         │
                    │  Protected by Resource Guard            │
                    │  (Separate Azure AD tenant —            │
                    │   attacker with prod AD admin CANNOT    │
                    │   access or delete these backups)       │
                    └───────────────────┬─────────────────────┘
                                        │ Weekly export
                    ┌───────────────────▼─────────────────────┐
                    │  OFFLINE AIR-GAPPED (on-premise)        │
                    │  Encrypted LTO-9 tape                   │
                    │  Bank-grade physical vault              │
                    │  No network connectivity ever           │
                    │  (Immune to any network-based attack)   │
                    └─────────────────────────────────────────┘

BACKUP VAULT PROTECTION (anti-ransomware controls):
  ① Resource Guard (Multi-User Authorization):
     - Vault operations requiring authorization:
       Delete backup items, disable soft delete, change replication
     - Authorization approver: Isolated "vault-guardian" Azure AD tenant
       (separate from production tenant — cannot be compromised via prod)
     - Production tenant admin CANNOT bypass this without vault-guardian admin
  ② Soft Delete (minimum 180 days):
     - Deleted backups retained for 180 days and can be recovered
     - Cannot be disabled without Resource Guard approval
  ③ Immutable Vault (preview → GA target 2026):
     - Vault policies cannot be modified once locked
     - Provides additional protection against insider threats
  ④ Backup Monitoring Alerts:
     - Alert: any backup job failure within 30 minutes → P1 incident
     - Alert: soft delete usage → P0 security investigation
     - Alert: vault policy change attempt → P0 immediate response
```

---

## 4. Replication Architecture

### 4.1 Replication by System and Boundary

```
REPLICATION MATRIX
═══════════════════════════════════════════════════════════════════════

CLOUD SYSTEMS (Azure-native replication)
─────────────────────────────────────────────────────────────────────
System               Primary           Replica           Method
──────────────────   ───────────────   ───────────────   ──────────────
Azure SQL HS (EU)    Frankfurt         Dublin (read-only) Continuous redo log
Azure SQL HS (US)    East US 2         West US 2          Continuous redo log
                                       (read-only)
Cosmos DB (EU)       Frankfurt (write) Dublin (read)      Multi-region read
Cosmos DB (US)       East US 2 (write) West US 2 (read)   Multi-region read
Event Hubs (EU)      Frankfurt         Dublin             Metadata + alias DR
Event Hubs (US)      East US 2         West US 2          Metadata + alias DR
Blob Storage (EU)    Frankfurt         Dublin             GZRS auto-geo-replicate
Blob Storage (US)    East US 2         West US 2          GZRS auto-geo-replicate
Key Vault (EU)       Frankfurt         Dublin             Soft-delete + RBAC
Key Vault (US)       East US 2         West US 2          Soft-delete + RBAC
Redis Cache (EU)     Frankfurt         Dublin             Active-passive replication
Redis Cache (US)     East US 2         West US 2          Active-passive replication

CROSS-BOUNDARY REPLICATION: ✗ PROHIBITED for ALL data stores
  Azure Policy blocks Cosmos DB multi-region write to non-EU regions
  Azure Policy blocks SQL geo-secondary in non-same-boundary regions
  Azure Policy blocks Blob GRS replication outside approved regions
  BGP routing prevents data path to wrong boundary

ON-PREMISE SYSTEMS (Oracle, z14, VMs)
─────────────────────────────────────────────────────────────────────
System               Method                        Target            RPO
──────────────────   ────────────────────────────  ───────────────   ──────
Oracle (SYS-03/11)   Oracle Data Guard (async)     On-prem DR site   < 5 min
                     + RMAN backup → Azure Blob    Azure Blob WORM   15 min
IBM z14 (SYS-06)     z/OS Global Mirror (sync      On-prem DR DASD   < 30s
                     within DC; async to DR site)  + Tape (offline)  weekly
Windows VMs          Azure Backup (MARS agent)     Azure Backup Vault 15 min
                     + VMware vSphere Replication  On-prem DR site   5 min
Linux VMs            Azure Backup                  Azure Backup Vault 15 min
                     + rsync (critical config)     On-prem DR site   60 min
═══════════════════════════════════════════════════════════════════════
```

### 4.2 Data Sovereignty During Replication

```
REPLICATION RESIDENCY CONTROLS
═══════════════════════════════════════════════════════════════════════

GDPR COMPLIANCE DURING REPLICATION:
  ✓ EU data replicates ONLY to: germanywestcentral, northeurope
  ✓ Replication itself is an intra-EU transfer (no SCCs required)
  ✓ WORM archive subscription: located in germanywestcentral (EU)
  ✓ Offline tape: physically stored in Frankfurt area vault (EU)
  ✓ Oracle Data Guard standby: on-prem EU DR site

  ✗ EU data NEVER replicates to: any US region, UK, non-EEA
  ✗ EU WORM archive NEVER copied to US (Azure Policy enforces)
  ✗ EU encryption keys (Key Vault) NEVER exported to US

CCPA COMPLIANCE DURING REPLICATION:
  ✓ US data replicates ONLY to: eastus2, westus2
  ✓ US WORM archive: located in eastus2 (US)
  ✓ Offline tape: physically stored in US (secure vault, East Coast)

AUDIT TRAIL OF REPLICATION:
  Every replication job logged to Sentinel (EU or US workspace by jurisdiction)
  Replication health dashboard: real-time lag monitoring
  Alert: replication lag > 15 minutes → P1 incident (RPO at risk)
  Evidence: replication logs available for SOC 2 auditor review
═══════════════════════════════════════════════════════════════════════
```

---

## 5. Failover Procedures

### 5.1 Automated Failover — Tier 0 Systems

```
AUTOMATED FAILOVER — TIER 0 (< 5 minutes, no human required)
═══════════════════════════════════════════════════════════════════════

TRIGGER CONDITIONS (any one sufficient to initiate):
  ● Azure Front Door health probe: 3 consecutive failures (90 seconds)
  ● APIM backend health: returning non-200 for 3 consecutive checks
  ● Container Apps liveness probe: failure threshold exceeded
  ● Azure Traffic Manager: endpoint unhealthy (DNS failover)

AUTOMATED SEQUENCE (EU example; US symmetric):

T+0s    Azure Front Door detects Frankfurt origin unhealthy
T+30s   Second consecutive probe failure
T+60s   Third failure → Frankfurt marked unhealthy
        Front Door EVENT published to Azure Event Grid:
          event: "region-failover-initiated"
          region: "EU-primary-to-DR"

T+61s   Event Grid subscribers execute simultaneously:
          ① Front Door shifts traffic to Dublin APIM
          ② PagerDuty alert → On-call engineer (P1, < 5 min response)
          ③ Sentinel incident created (auto-classified: DR event)
          ④ Container Apps Dublin: KEDA scale-up triggered
          ⑤ Status page: automated incident created (StatusPage.io)
          ⑥ CISO Slack channel: automated notification

T+90s   Container Apps Dublin at target scale (estimated)
T+120s  Container Apps health probes passing in Dublin
T+150s  Front Door confirms Dublin origin healthy
T+180s  SQL Hyperscale Failover Group: Dublin read-write promoted
        DNS alias updated: eu-sql.datavault-internal.com → Dublin endpoint
T+210s  Cosmos DB: confirms Dublin as write region (was automatic at T+61s)
T+240s  All EU Tier 0 traffic fully served from Dublin ✓

AUTOMATED ROLLBACK (when Frankfurt recovers):
  Frankfurt health probe resumes passing
  Wait: 15-minute stability window (prevents flapping)
  Automated: Traffic gradually shifted back to Frankfurt
    (weighted routing: 10% → 25% → 50% → 100% over 30 minutes)
  SQL Hyperscale: Frankfurt re-established as primary after data catch-up
  Notification: "EU primary recovered; traffic restored to Frankfurt"
═══════════════════════════════════════════════════════════════════════
```

### 5.2 Manual Failover Governance — Tier 1 Systems

```
MANUAL FAILOVER GOVERNANCE — TIER 1 (4-hour RTO)
═══════════════════════════════════════════════════════════════════════

AUTHORIZATION MATRIX (dual-control required):
  Tier 1 failover: CISO + CTO must both authorize (or designated deputies)
  Regulatory reporting failover: + Legal team notification required
  Mainframe failover (z14): CISO + CTO + Infrastructure Lead (triple control)
  Planned maintenance failover: CTO only (24-hour advance notice required)

FAILOVER DECISION CRITERIA:
  ✓ Initiate failover if:
    - Primary region unavailable > 30 minutes (Tier 1 systems offline)
    - Data corruption detected (RPO cannot be met from primary)
    - Security incident requiring environment isolation
    - Primary region scheduled maintenance > RTO threshold

  ✗ Do NOT initiate failover if:
    - Degradation is transient (< 30 minutes with recovery in progress)
    - Failover would put > 20% of ARR at simultaneous risk
    - DR region is also impaired (investigate before proceeding)
    - Issue is a security breach requiring forensics (see Section 9)

COMMUNICATION CHAIN (must be complete before failover execution):
  Step 1: Incident Commander notified (on-call escalation)
  Step 2: CISO + CTO briefed (15-minute decision window)
  Step 3: Customer Success Director notified (customer communication prep)
  Step 4: Legal notified if outage > 2 hours (regulatory notification assessment)
  Step 5: Enterprise customers notified via Status Page + direct email (Tier 1 customers)
  Step 6: Failover authorized (CISO + CTO digital sign-off in incident ticket)
  Step 7: Failover execution begins (runbook activated)
═══════════════════════════════════════════════════════════════════════
```

### 5.3 Priority System Recovery Order

```
RECOVERY PRIORITY SEQUENCE
═══════════════════════════════════════════════════════════════════════

The sequence below is mandatory. Systems must recover in this order
because downstream systems depend on upstream recovery.

PHASE 1 — Identity and Security Foundation (0–30 minutes)
  1. Entra ID / IAM (SYS-20 cloud)   — Authentication must work first
  2. Key Vault — DR region           — CMK access required for all encrypted data
  3. Azure Firewall — DR region      — Network security baseline
  4. VPN/ExpressRoute DR circuit     — Hybrid connectivity

PHASE 2 — Data Foundation (30–90 minutes)
  5. Azure SQL Hyperscale — DR       — Primary data store
  6. Cosmos DB — DR write region     — Entitlement and reference data
  7. Azure Blob Storage — verify DR  — Archive and file access
  8. Redis Cache — DR region         — Cache warm-up (10-15 min)

PHASE 3 — Core Services (90–150 minutes)
  9. Entitlement Service (SYS-11)    — Authorization must precede API
  10. Data Access Layer API (SYS-03) — Data access foundation
  11. Market Data Pipeline (SYS-01/02/05) — Feed processing
  12. Audit Logging (SYS-14)         — Compliance logging must be active

PHASE 4 — Customer-Facing Services (150–240 minutes)
  13. Azure APIM — DR endpoint       — Customer API endpoint
  14. Azure Front Door — DR routing  — Traffic routing
  15. Real-time Delivery (SYS-08)    — Customer streaming
  16. FULL RECOVERY DECLARED ✓      — RTO 4 hours achieved

PHASE 5 — Secondary Services (240–480 minutes)
  17. Reporting Engine (SYS-09)
  18. Customer Portal (SYS-10)
  19. Reference Data (SYS-04)
  20. Billing System (SYS-13)

PHASE 6 — Support Services (8–24 hours)
  21. Internal BI (SYS-17)
  22. Onboarding System (SYS-12)
  23. Monitoring full restoration (SYS-16)
  24. Vendor Connectors (SYS-18)
═══════════════════════════════════════════════════════════════════════
```

---

## 6. Recovery Runbooks

### 6.1 Runbook: Infrastructure Recovery — Cloud Region Failover

```
RUNBOOK: EU Region Failover (Frankfurt → Dublin)
Document ID: RB-EU-001  |  Owner: Platform Engineering  |  Review: Quarterly
═══════════════════════════════════════════════════════════════════════

PRE-CONDITIONS (verify before starting):
  □ Incident ticket created in ITSM (assign Incident Commander)
  □ CISO and CTO authorization received (document in ticket)
  □ Dublin DR region health verified (all health checks green)
  □ ExpressRoute Dublin circuit operational (verify BGP session)
  □ Customer communication drafted (CS team standing by)

STEP 1 — Azure Key Vault DR Validation (T: 0–10 minutes)
─────────────────────────────────────────────────────────────────────
  1.1  Verify EU DR Key Vault (Dublin) is accessible:
         az keyvault show --name datavault-kv-eu-dr --resource-group rg-eu-dr
         Expected: "provisioningState": "Succeeded"
  1.2  Verify CMK key exists in DR Key Vault:
         az keyvault key show --vault-name datavault-kv-eu-dr --name cmk-eu
         Expected: "enabled": true
  1.3  Test Key Vault access from Container Apps managed identity:
         [Automated health check endpoint: /health/vault-connectivity]
         Expected: 200 OK

  ⚠ IF STEP 1 FAILS: Do NOT proceed. Key Vault DR must be operational
    before any database promotion. Escalate to Key Vault team immediately.

STEP 2 — Network Verification (T: 10–20 minutes)
─────────────────────────────────────────────────────────────────────
  2.1  Verify Azure Firewall is running in Dublin Hub VNet:
         az network firewall show --name fw-eu-dr --resource-group rg-hub-eu-dr
         Expected: "provisioningState": "Succeeded"
  2.2  Verify VNet peering Hub → Spokes in Dublin:
         az network vnet peering list --resource-group rg-hub-eu-dr
         Expected: All peers in "Connected" state
  2.3  Verify ExpressRoute Dublin circuit (BGP session):
         az network express-route show --name er-eu-dr --resource-group rg-hub-eu-dr
         Expected: "circuitProvisioningState": "Enabled"
  2.4  Verify private DNS resolution in Dublin VNet:
         [NSLookup test from Container App: datavault-sql-eu-dr.privatelink.database.windows.net]
         Expected: Resolves to private IP 10.11.30.x

STEP 3 — Azure SQL Hyperscale Promotion (T: 20–40 minutes)
─────────────────────────────────────────────────────────────────────
  3.1  Verify current replication lag before promotion:
         az sql db replica list-links --server datavault-sql-eu-primary
         Expected: replicationLag < 300 seconds (RPO safety check)
  3.2  Initiate failover via Failover Group:
         az sql failover-group set-primary
           --name datavault-sql-fg-eu
           --server datavault-sql-eu-dr
           --resource-group rg-data-eu-dr
         Expected: "replicationRole": "Primary" on Dublin server
  3.3  Verify failover DNS update:
         Failover Group read-write listener:
           datavault-sql-fg-eu.database.windows.net → Dublin IP
  3.4  Run database connectivity test:
         [Automated: POST /admin/db-test on Data API service in Dublin]
         Expected: 200 OK with {"status": "connected", "region": "northeurope"}
  3.5  Record: pre-failover replication lag (for RPO calculation in post-incident)

  ⚠ IF replication lag > 15 minutes: STOP. Notify CISO + Legal immediately.
    Data loss may exceed RPO target. Document before proceeding.

STEP 4 — Application Layer Recovery (T: 40–90 minutes)
─────────────────────────────────────────────────────────────────────
  4.1  Container Apps — verify current scale in Dublin:
         az containerapp show --name ca-data-api --resource-group rg-app-eu-dr
         Expected: current replicas ≥ 1 (warm standby)
  4.2  Scale Container Apps to production scale:
         az containerapp update --name ca-data-api --min-replicas 3
         az containerapp update --name ca-entitlement-svc --min-replicas 3
         [Repeat for all Tier 0/1 services in the scaling manifest]
  4.3  Wait for Container Apps health probes to pass (max 5 minutes):
         Watch: az containerapp show --name ca-data-api --query "properties.runningStatus"
         Expected: "Running"
  4.4  Run application health check suite:
         [Automated: GitHub Actions workflow 'dr-validation-eu']
         Checks: API endpoints, database connectivity, Key Vault, Event Hubs
         Expected: All checks pass (green)

STEP 5 — APIM and Traffic Routing (T: 90–120 minutes)
─────────────────────────────────────────────────────────────────────
  5.1  Verify APIM EU DR (Dublin) is serving health checks:
         curl https://apim-eu-dr.azure-api.net/health/ready
         Expected: 200 OK
  5.2  Update Front Door origin group to use Dublin as primary:
         [Via Azure Portal or Bicep deployment: increase Dublin origin priority]
         [Frankfurt origin weight: 0 (effectively removed)]
  5.3  Verify Front Door routes traffic to Dublin:
         curl -v https://api.eu.datavault.com/health/ready
         Expected: X-Azure-Ref header shows Dublin origin
  5.4  Monitor error rate for 10 minutes post-switchover:
         Azure Monitor: Container Apps requests — error rate should be < 0.5%

STEP 6 — Validation and Declaration (T: 120–150 minutes)
─────────────────────────────────────────────────────────────────────
  6.1  Run full end-to-end smoke test suite:
         [Automated: GitHub Actions workflow 'smoke-tests-eu-dr']
         Includes: Customer authentication, data API, streaming delivery check
  6.2  Confirm audit logging is active in Dublin:
         [Verify: Event Hub 'audit-eu' in Dublin namespace is receiving events]
  6.3  Confirm Sentinel EU workspace is receiving logs from Dublin:
         [Verify: Log Analytics workspace has recent logs from Dublin Container Apps]
  6.4  Declare recovery complete:
         □ Update incident ticket: "EU Region DR declared successful — Dublin active"
         □ Notify Customer Success: send customer communication
         □ Update Status Page: "Incident resolved / monitoring"
         □ Notify CISO: DR state confirmed active, audit trail confirmed
  6.5  Record actual RTO: _______ minutes (target: ≤ 240 minutes)

POST-FAILOVER MONITORING (24 hours):
  □ Monitor Dublin error rate hourly for first 4 hours (target: < 0.5%)
  □ Monitor replication lag (Dublin → Frankfurt when Frankfurt recovers)
  □ Monitor Key Vault access latency (target: < 100ms p95)
  □ Daily capacity review during DR operation
═══════════════════════════════════════════════════════════════════════
```

### 6.2 Runbook: Database Recovery — Point-in-Time Restore

```
RUNBOOK: Database Point-in-Time Restore (Azure SQL Hyperscale)
Document ID: RB-DB-001  |  Owner: Data Engineering  |  Use: Data corruption events
═══════════════════════════════════════════════════════════════════════

TRIGGER: Data corruption detected in primary database
  Examples: Application bug writes incorrect data, SQL injection,
            administrative error deletes production records

PRE-STEPS:
  □ Confirm: exact timestamp of corruption (from application logs + audit trail)
  □ Confirm: scope of corruption (which tables, approximate row count)
  □ CISO notified if corruption may be security-related
  □ Legal notified if customer data is affected (GDPR notification assessment)
  □ Customer-impacting change freeze: no deployments during restore window

DECISION TREE:
  Corruption detected within 35 days?
    YES → Point-in-time restore from Azure SQL PITR (fastest option)
    NO  → Restore from Long-Term Retention backup (slower; use WORM archive)

PITR RESTORE PROCEDURE:
  1. Identify target restore point (T_corrupt minus safety margin; typically T_corrupt - 30 minutes)
  2. Restore to NEW database (do NOT restore over production directly):
       az sql db restore
         --dest-name datavault-db-eu-restore-YYYYMMDD
         --edition Hyperscale
         --restore-point-in-time "2026-04-20T10:30:00Z"
         --resource-group rg-data-eu-primary
         --server datavault-sql-eu-primary
         --name datavault-db-eu-primary
  3. Validate restored database:
       a. Row count comparison (compare to pre-corruption baseline)
       b. Run data validation queries (application-specific checks)
       c. Verify restore point predates corruption (check audit logs in restored DB)
  4. Application quiesce (if live restore):
       a. Put application in maintenance mode (APIM policy: return 503 with Retry-After)
       b. Allow in-flight requests to complete (max 60 seconds)
  5. Rename databases:
       a. Rename current production DB to: datavault-db-eu-primary-corrupted
       b. Rename restored DB to: datavault-db-eu-primary
  6. Validate application connectivity:
       POST /admin/db-test → Expected: 200 OK
  7. Lift maintenance mode; monitor for 30 minutes
  8. Post-restore: archive corrupted DB for forensics (30 days retention)

GDPR / COMPLIANCE CONSIDERATION:
  If PITR restore would un-erase previously erased personal data:
    → Do NOT restore that customer's records
    → Apply erasure to restored records before going live
    → Document: erasure re-applied post-restore (in compliance log)
    → This is an edge case; coordinate with Legal before restore

ACTUAL RTO (PITR):  1–3 hours (depending on data volume)
ACTUAL RPO:         Target restore point accuracy ≤ 15 minutes ✓
═══════════════════════════════════════════════════════════════════════
```

### 6.3 Runbook: Legacy System Recovery — Oracle Database

```
RUNBOOK: Oracle Database Recovery (SYS-03 HDW / SYS-11 DEPE)
Document ID: RB-ORA-001  |  Owner: Legacy Platform Engineering
═══════════════════════════════════════════════════════════════════════

SCENARIO A: Primary Oracle host hardware failure
  → Activate Oracle Data Guard standby (on-prem DR site)
  STEPS:
    1. Declare Data Guard failover (DBA required):
         DGMGRL> FAILOVER TO standby_dr_site;
    2. Verify standby is open read-write:
         SQL> SELECT DATABASE_ROLE FROM V$DATABASE;
         Expected: PRIMARY
    3. Update application connection strings:
         [RDMS API adapter: change Oracle TNS alias to DR node]
         [Redeploy API adapter Container App with updated connection string]
    4. Verify data consistency: Run RMAN VALIDATE DATABASE on DR Oracle
    5. Notify on-prem infrastructure team: restore primary hardware
    6. Re-establish Data Guard once primary hardware restored
  RTO: 2–4 hours (hardware failover + connection string update + validation)

SCENARIO B: Oracle database corruption
  → Restore from RMAN backup
  STEPS:
    1. Identify last known-good backup (RMAN LIST BACKUP)
    2. Restore to target SCN (System Change Number — Oracle equivalent of timestamp):
         RMAN> RESTORE DATABASE UNTIL SCN 12345678;
         RMAN> RECOVER DATABASE UNTIL SCN 12345678;
    3. Open database with RESETLOGS:
         SQL> ALTER DATABASE OPEN RESETLOGS;
    4. Run application-level data validation
    5. Update API adapter if connection string changed
  RPO: Archive log shipped every 15 minutes → RPO < 15 minutes ✓
  RTO: 3–6 hours (RMAN restore time depends on DB size; SYS-03 is large)

ESCALATION: If Oracle RMAN restore from on-prem fails AND Azure Blob archive
  needed → restore from WORM archive requires Legal + CISO authorization
  (WORM data is read-only accessible; restore process adds 2–4 hours)
═══════════════════════════════════════════════════════════════════════
```

### 6.4 Runbook: Compliance Validation Post-Recovery

```
RUNBOOK: Post-Recovery Compliance Validation
Document ID: RB-COMP-001  |  Owner: CISO + Legal  |  Required after EVERY DR event
═══════════════════════════════════════════════════════════════════════

PURPOSE: Confirm that recovery did not create a compliance gap, data
residency violation, or regulatory obligation.

VALIDATION CHECKLIST (complete within 2 hours of recovery declaration):

□ DATA RESIDENCY VERIFICATION
  → Run Azure Policy compliance scan: all EU resources in EU regions only
      az policy state summarize --scope /subscriptions/datavault-eu-prod
      Expected: complianceState = "Compliant" for EU-DataResidency policies
  → Confirm no EU data was accessed from US infrastructure during outage
      Query: Sentinel — EU workspace — "no logs showing US IP accessing EU data"
  → Confirm Cosmos DB write region is EU:
      Document: Cosmos DB account → Replicate data globally → write region = EU

□ AUDIT LOG CONTINUITY VERIFICATION
  → Confirm no audit log gap during outage period:
      Query: Sentinel — count of audit events per 15-minute window during outage
      Expected: No window with zero audit events (except if WORM buffer applied)
  → If gap exists: document with timestamp, reason, and CISO sign-off
      (SOC 2 CC7.2 requires evidence of gap and explanation)

□ ENCRYPTION VERIFICATION
  → Verify CMK key in DR Key Vault is active and accessible:
      az keyvault key show --vault-name datavault-kv-eu-dr
      Expected: "enabled": true, "keyOps": [encrypt, decrypt]
  → Verify SQL Hyperscale DR uses correct CMK:
      az sql db show --name datavault-db-eu-primary --server datavault-sql-eu-dr
      Expected: "encryptionProtector": DR Key Vault reference
  → Verify Blob WORM storage is still locked (immutability not broken):
      az storage container immutability-policy show
      Expected: "state": "Locked"

□ ACCESS CONTROL VERIFICATION
  → Review: any emergency access granted during outage? (PIM audit log)
  → Confirm: all emergency access has been revoked
  → Confirm: no shared accounts used during recovery

□ REGULATORY NOTIFICATION ASSESSMENT
  → Duration of outage: _____ hours
  → Customer data impact: Yes / No (if yes, which customers)
  → GDPR obligation: If personal data unavailable > 4 hours OR if data integrity risk
      → FCA / BaFin operational resilience notification assessment
      → Legal counsel review required within 24 hours of outage
  → CCPA obligation: If US consumer data affected
      → Legal review required
  → SOC 2 obligation: Document incident; update incident register

□ ENTERPRISE CUSTOMER COMMUNICATION AUDIT
  → Confirm: all Tier 1 customers ($1M+ ARR) personally contacted by CS team
  → Confirm: Status Page incident resolved and post-mortem scheduled
  → Confirm: SLA credit calculation initiated (if applicable)
  → Document: incident communication timeline for SOC 2 evidence

□ SIGN-OFF REQUIRED
  → CISO sign-off: _____________________  Date/Time: ___________
  → Legal sign-off (if customer data impact): ___________  Date: ___________
  → GRC platform updated (Drata/Vanta): incident documented ✓
═══════════════════════════════════════════════════════════════════════
```

---

## 7. Security Incident Recovery

### 7.1 Ransomware Response Playbook

```
RANSOMWARE INCIDENT RESPONSE PLAYBOOK
Document ID: SEC-RB-001  |  Owner: CISO  |  Classification: Confidential
═══════════════════════════════════════════════════════════════════════

PHASE 1: DETECTION AND CONTAINMENT (0–2 hours)
────────────────────────────────────────────────
DETECTION SIGNALS (any one triggers playbook):
  ● Sentinel alert: mass file extension change (.locked, .encrypted, etc.)
  ● Sentinel alert: unusual volume of file writes/reads (ransomware staging)
  ● Sentinel alert: Entra ID admin account compromise (precursor to ransomware)
  ● Customer reports: data API returning garbage/encrypted content
  ● Monitoring: sudden spike in disk I/O across multiple systems
  ● Direct: ransom note found in accessible storage locations

IMMEDIATE ACTIONS (T+0 — within 15 minutes of detection):
  □ DECLARE: P0 Security Incident (Incident Commander = CISO or deputy)
  □ NOTIFY: CISO, CTO, CEO, Legal (all simultaneously; do NOT delay)
  □ DO NOT REBOOT affected systems (preserves volatile forensic evidence)
  □ DO NOT PAY RANSOM without board and legal authorization

CONTAINMENT — NETWORK ISOLATION:
  Priority: Isolate affected systems WITHOUT shutting down backup infrastructure
  □ Azure NSGs: block all outbound traffic from affected resource groups
      az network nsg rule create --name BLOCK-ALL-OUTBOUND --priority 100
        --direction Outbound --access Deny [for affected NSG]
  □ Disconnect affected on-premise systems from ExpressRoute:
      [Physical disconnection of network at switch level — NOT BGP shutdown]
      [BGP shutdown is too slow; physical isolation is immediate]
  □ Revoke ALL Entra ID tokens for suspected compromised accounts:
      az ad user revoke-sign-in-sessions --id {compromised-account}
  □ Enable Entra ID Conditional Access: require MFA re-authentication ALL users
  □ PRESERVE: Backup vaults (do NOT touch Resource Guard vault)
  □ PRESERVE: Azure Sentinel workspace (read-only; do not isolate monitoring)

FORENSIC PRESERVATION (T+0 — concurrent with containment):
  □ Export: All Sentinel logs for last 72 hours (download before isolation)
  □ Snapshot: Affected Azure VMs (forensic copy, do not modify)
  □ Capture: Network flow logs, firewall logs, Entra ID sign-in logs
  □ Document: Initial spread assessment (which systems are confirmed encrypted)
  □ Engage: Digital forensics retainer (pre-contracted; contact details in DR vault)

PHASE 2: ASSESSMENT AND DECISION (2–6 hours)
─────────────────────────────────────────────
  □ Determine: initial infection vector (phishing, CVE exploitation, insider)
  □ Map: blast radius (which systems are confirmed/suspected affected)
  □ Verify: backup integrity (critical — do this BEFORE any recovery decision)
      → Access ISOLATED backup vault (Resource Guard tenant — separate credentials)
      → Verify last known-good backup predates infection
      → Do NOT access backups from compromised environment
  □ Assess: is Tier 0 infrastructure (cloud-native Azure) affected?
      → Ransomware on on-premise cannot affect Azure-native services directly
      → Azure SQL, Cosmos DB, Blob Storage: natively protected (not file-based)
      → Container Apps: affected if attacker has Azure tenant admin
  □ Decision gate: Can we restore from isolated backups? (Yes/No)
      YES → Proceed to Phase 3 (Clean Room Recovery)
      NO  → Escalate to board; engage cyber insurance; consider regulatory disclosure

PHASE 3: CLEAN ROOM RECOVERY (6–48 hours depending on scope)
──────────────────────────────────────────────────────────────
  □ Provision CLEAN environment:
      New Azure subscription (fresh, no connection to compromised environment)
      New Entra ID tenant (isolated — no federation to compromised tenant)
      Deploy infrastructure from GitHub IaC (Bicep) — code is in GitHub, not in compromised infra
      Apply baseline security hardening BEFORE restoring any data
  □ Restore from WORM backup (isolated vault — different tenant):
      Authorize: CISO + CTO in vault-guardian tenant (not production tenant)
      Restore: Most recent pre-infection backup
      Verify: Hash comparison against backup catalog (prove backup integrity)
  □ Validate clean environment:
      Run security baseline scan (Defender for Cloud secure score > 80)
      Run access review (no legacy service accounts recreated)
      Verify: MFA enforced for all accounts before restoring customer access
  □ Cutover:
      DNS update: api.eu.datavault.com → clean environment
      Notify customers: "Service restored following security incident"

PHASE 4: POST-INCIDENT (48 hours–30 days)
──────────────────────────────────────────
  □ Root cause analysis: independent forensic firm (not internal team)
  □ Regulatory notification: GDPR 72-hour clock (starts at T+0 detection)
      EU DPA notification if personal data at risk
      Enterprise customer notification per DPA terms
  □ SOC 2 documentation: incident report for auditors
  □ Lessons learned: architecture hardening recommendations
  □ Cyber insurance claim: engage within 24 hours of incident declaration
  □ Board report: within 48 hours of incident

WHAT RANSOMWARE CANNOT TOUCH (by design):
  ✓ WORM Blob Storage — immutable; cannot be modified or deleted
  ✓ Resource Guard vault — separate tenant; production compromise cannot reach it
  ✓ LTO-9 offline tape — no network; physically inaccessible to attacker
  ✓ GitHub repository (IaC code) — separate SaaS; not on DataVault infrastructure
  ✓ Azure SQL built-in backups — managed by Microsoft; not exposed to tenant admin
═══════════════════════════════════════════════════════════════════════
```

### 7.2 Data Breach Response

```
DATA BREACH INCIDENT RESPONSE (Exfiltration)
Document ID: SEC-RB-002  |  Owner: CISO + Legal
═══════════════════════════════════════════════════════════════════════

GDPR 72-HOUR CLOCK (starts at moment of reasonable belief breach occurred):
  T+0h    Breach detected or reasonably suspected
  T+4h    Breach Coordinator convened (CISO + Legal + DPO if appointed)
  T+24h   Preliminary notification to supervisory authority (if 72h at risk)
  T+72h   Full notification to supervisory authority (mandatory)
  T+72h+  High-risk to individuals: notify data subjects (no undue delay)

IMMEDIATE BREACH RESPONSE:
  □ Stop the exfiltration: identify and close the data exfiltration channel
  □ Preserve evidence: do NOT delete attacker access logs
  □ Quantify: what data? whose data? how much? which systems?
  □ Classify: is this GDPR-notifiable? (personal data + accidental/unlawful disclosure)
  □ Engage: Legal counsel immediately

REGULATORY NOTIFICATION CONTENT (GDPR Art. 33):
  ① Nature of breach (categories and approx. number of data subjects affected)
  ② DPO contact details (or CISO if no DPO appointed)
  ③ Likely consequences of breach
  ④ Measures taken or proposed to address breach and mitigate effects

ENTERPRISE CUSTOMER NOTIFICATION:
  Per DPA contractual terms: 72-hour maximum (most DPAs are stricter than GDPR)
  Template: pre-drafted breach notification template (in Legal repository)
  Delivery: Secure email to customer's designated security contact
  Follow-up: 1:1 call with Tier 1 customers ($1M+ ARR) within 24 hours of notification
═══════════════════════════════════════════════════════════════════════
```

---

## 8. Legacy System Continuity During DR

### 8.1 On-Premise System DR Map

```
LEGACY SYSTEM DR CONTINUITY
═══════════════════════════════════════════════════════════════════════

SYSTEM         DR OPTION                     RTO      LIMITATIONS
──────────────────────────────────────────────────────────────────────
SYS-01 MDFH   On-prem DR server              4 hours  Requires physical
(Market Feed) (pre-configured standby)                co-location failover
              Exchange circuit rerouting              (30-90 min vendor SLA)

SYS-02 DNE    Cloud (if migrated) or         6 hours  If cloud migration
(Normalizer)  Rebuild from IaC on DR host             complete: 30 min

SYS-03 HDW    Oracle Data Guard standby       4 hours  Data Guard must be
(Historical)  On-prem DR site                         pre-configured and
              RMAN restore from Azure Blob            tested quarterly

SYS-04 RDMS   SQL Server 2014 failover        6 hours  SQL Always On AG
(Reference)   cluster (on-prem DR)                    if configured; else
              Or: Azure SQL MI (if migrated)           manual restore

SYS-05 DQVE   Rebuild from Docker image       8 hours  Python 2.7 image
(Quality)     PostgreSQL restore from backup           archived in ACR

SYS-06 CAPS   z/OS Global Mirror failover     8 hours  IBM z14 DR hardware
(COBOL)       On-prem DR z14 LPAR                     must be available
              LTO tape restore (ultimate fallback)     Tape: 48–72 hours

SYS-07 CAG    Cloud APIM (if migrated) or    4 hours  NGINX config must
(API Gateway) NGINX restart from config                be version controlled
              backup in Azure Blob

SYS-11 DEPE   Entitlement Microservice        30 min   Cloud microservice
(Entitlements)(cloud) continues serving               over DR Oracle = OK
              Oracle DR standby for DB                 until DB migrated

SYS-20 IAM    Entra ID (cloud) — always up   0 min    On-prem AD sync
(Identity)    On-prem AD DR: RODC at DR site           interruption OK for
                                                        cloud services

──────────────────────────────────────────────────────────────────────
LEGACY SYSTEM DR PRINCIPLE:
  "The DR state is better than the on-premise failure state."
  Cloud microservices continue operating during on-premise DR.
  Legacy systems that have been cloud-migrated have < 30 min RTO.
  Remaining on-premise systems follow traditional DR procedures.
═══════════════════════════════════════════════════════════════════════
```

---

## 9. Recovery Testing Framework

### 9.1 Testing Schedule

```
DR TESTING SCHEDULE — ANNUAL PROGRAM
═══════════════════════════════════════════════════════════════════════

TEST TIER 1: AUTOMATED CONTINUOUS (Daily)
──────────────────────────────────────────
  ● Backup job success verification (automated alert on failure)
  ● Health probe validation (Front Door, APIM, Container Apps DR region)
  ● Replication lag monitoring (SQL HS, Cosmos DB — alert if > 5 min lag)
  ● DR region connectivity check (ping DR endpoints; verify warm standby)
  Evidence: Automated report to GRC platform (Drata) — auto-logged

TEST TIER 2: COMPONENT TESTS (Weekly)
──────────────────────────────────────
  ● Backup integrity check: restore random record from backup → compare hash
  ● DNS failover test: modify Traffic Manager to route to DR → verify → revert
  ● Container Apps DR scale test: scale up Dublin from 1 → 5 → 1 replicas
  ● Key Vault DR access test: verify DR Key Vault decryption works correctly
  Duration: 2 hours each; Sunday 23:00 CET (low-traffic window)
  Evidence: Automated test report; linked to GRC platform

TEST TIER 3: SUBSYSTEM FAILOVER TESTS (Monthly)
─────────────────────────────────────────────────
  Jan: SQL Hyperscale failover to Dublin DR (read-write promotion test)
  Feb: Cosmos DB write region failover to Dublin (automatic failover test)
  Mar: Event Hubs Geo-DR alias failover test
  Apr: Oracle Data Guard failover test (on-prem DR)
  May: Azure Backup restore test (full VM restore in isolated environment)
  Jun: Customer API end-to-end from DR region (functional smoke test)
  Jul: IBM z14 FlashCopy restore test (on-prem)
  Aug: Redis Cache failover (passive replica promotion)
  Sep: ExpressRoute circuit failover (primary → secondary circuit switchover)
  Oct: WORM archive read test (verify long-term archive accessibility)
  Nov: Full access review + PAM test (verify all privileged access logs)
  Dec: Pre-annual DR exercise preparation test

  Duration: 4–6 hours each; requires change board approval
  Evidence: Test report with actual RTO/RPO recorded; CISO sign-off

TEST TIER 4: ANNUAL FULL DR EXERCISE
──────────────────────────────────────
  Date: March (Q1 — after January audit period)
  Duration: 8 hours (full-day exercise)
  Scope: Complete EU region failover (Frankfurt → Dublin) with simulated
         customer traffic, regulatory reporting validation, and audit log
         continuity verification

  Exercise elements:
    1. Unannounced trigger (CISO initiates without advance warning to team)
    2. Full Runbook RB-EU-001 execution (timed)
    3. Customer communication simulation (draft notifications, no real send)
    4. Regulatory notification assessment (legal team participates)
    5. Audit log continuity verified (no gap in EU Sentinel workspace)
    6. Rollback: full return to Frankfurt (timed separately)
    7. Post-exercise debrief (same day; 2 hours)

  Evidence: Full exercise report submitted to Board and SOC 2 auditors
  Minimum pass criteria:
    ✓ RTO achieved: < 4 hours
    ✓ RPO verified: < 15 minutes data loss
    ✓ No EU data crossed to US during exercise
    ✓ Audit log continuity: zero gaps
    ✓ All Tier 0/1 services serving from Dublin

TEST TIER 5: TABLETOP EXERCISES (Quarterly)
─────────────────────────────────────────────
  Q1: Ransomware scenario (CISO + CTO + Legal + CS Director)
  Q2: Regulatory examination during active DR state
  Q3: Complete EU + DR failure (both Frankfurt and Dublin down)
  Q4: Insider threat data exfiltration scenario

  Duration: 3 hours each
  Facilitator: External facilitator (independent; rotated annually)
  Participants: CISO, CTO, CPO, CFO, Legal, CS Director, on-call leads
  Evidence: Tabletop summary report; action items tracked in JIRA

SOC 2 AUDIT DR EVIDENCE PACKAGE (annual):
  ● Last 12 monthly subsystem test reports
  ● Annual full DR exercise report
  ● 4 tabletop exercise summaries
  ● Backup job success rate: target 100% (< 0.1% failure rate acceptable)
  ● RTO/RPO measurement history (trend analysis)
  ● DR runbook version history (change log)
═══════════════════════════════════════════════════════════════════════
```

---

## 10. Monitoring and Alerting for DR

### 10.1 DR-Specific Alert Rules

```
DR MONITORING ALERT CONFIGURATION
═══════════════════════════════════════════════════════════════════════

SENTINEL ANALYTICS RULES (DR-specific):

Rule: "Replication-Lag-Critical"
  Query: AzureMetrics | where MetricName == "replication_lag_seconds" | where Average > 900
  Threshold: > 15 minutes (RPO boundary)
  Severity: P1 (High)
  Action: PagerDuty → Data Engineering on-call
  Notes: 15-minute alert = 0-minute buffer before RPO breach

Rule: "Backup-Job-Failure"
  Query: AzureDiagnostics | where OperationName == "BackupJobFailed"
  Threshold: Any failure
  Severity: P1 (High)
  Action: PagerDuty → Platform Engineering + Slack #backup-alerts

Rule: "DR-Region-Health-Degraded"
  Query: Heartbeat | where Computer startswith "eu-dr" | summarize count() < 5
  Threshold: < 5 DR components reporting heartbeat
  Severity: P1 (High)
  Action: PagerDuty → Platform Engineering on-call

Rule: "Ransomware-Indicator-Mass-File-Change"
  Query: StorageFileLogs | where OperationName == "PutBlob" | summarize count() by bin(TimeGenerated, 5m) | where count_ > 10000
  Threshold: > 10,000 blob writes in 5 minutes (unusual)
  Severity: P0 (Critical)
  Action: PagerDuty + CISO Slack channel + automatic NSG lockdown trigger

Rule: "WORM-Deletion-Attempt"
  Query: StorageFileLogs | where OperationName contains "DeleteImmutable"
  Threshold: Any occurrence
  Severity: P0 (Critical — potential ransomware or insider attack)
  Action: PagerDuty → CISO immediately; security investigation initiated

Rule: "Cross-Boundary-Data-Access"
  Query: AzureDiagnostics | where Location startswith "us" and ResourceType == "MICROSOFT.STORAGE/STORAGEACCOUNTS" and ResourceGroup contains "eu"
  Threshold: Any occurrence
  Severity: P0 (Critical — compliance violation)
  Action: PagerDuty → CISO + Legal immediately

Rule: "ExpressRoute-Circuit-Down"
  Query: AzureMetrics | where MetricName == "GlobalReachBitsInPerSecond" | where Average == 0
  Threshold: Both circuits show zero throughput for > 2 minutes
  Severity: P1 (High)
  Action: PagerDuty → Network team; initiate circuit failover procedure

AZURE MONITOR ALERT RULES (infrastructure metrics):

Alert: SQL Hyperscale Replication Lag > 5 minutes → P2 warning
Alert: Container Apps DR region replicas = 0 → P1 (warm standby lost)
Alert: Key Vault DR unavailable (no successful requests in 15 min) → P1
Alert: Event Hubs geo-DR namespace behind > 30 minutes → P2
Alert: Backup vault soft-delete activated → P0 security investigation
═══════════════════════════════════════════════════════════════════════
```

---

## 11. Executive Escalation Matrix

```
ESCALATION MATRIX — WHO TO CALL AND WHEN
═══════════════════════════════════════════════════════════════════════

INCIDENT SEVERITY CLASSIFICATION:
  P0: Service down OR data breach OR ransomware OR compliance violation
  P1: Degraded service OR DR activated OR backup failure OR replication lag
  P2: Monitoring gap OR non-critical system failure OR configuration drift
  P3: Warning-level metric OR scheduled maintenance

╔═════╦══════════════════════════════╦══════════════════════════════════╗
║     ║  NOTIFICATION WITHIN         ║  NOTIFICATION CHAIN              ║
╠═════╬══════════════════════════════╬══════════════════════════════════╣
║ P0  ║  15 minutes                  ║  1. On-call engineer (PagerDuty) ║
║     ║                              ║  2. CISO (direct call)           ║
║     ║                              ║  3. CTO (direct call)            ║
║     ║                              ║  4. CEO (15 min if breach)       ║
║     ║                              ║  5. Legal (breach/regulatory)    ║
║     ║                              ║  6. Board chair (>4hr outage)    ║
╠═════╬══════════════════════════════╬══════════════════════════════════╣
║ P1  ║  30 minutes                  ║  1. On-call engineer (PagerDuty) ║
║     ║                              ║  2. Team lead (Slack)            ║
║     ║                              ║  3. CISO (if DR activated)       ║
║     ║                              ║  4. CTO (if RTO at risk)         ║
║     ║                              ║  5. CS Director (customer impact)║
╠═════╬══════════════════════════════╬══════════════════════════════════╣
║ P2  ║  2 hours                     ║  1. On-call engineer (PagerDuty) ║
║     ║                              ║  2. Team lead (Slack)            ║
║     ║                              ║  3. CISO (next business day)     ║
╠═════╬══════════════════════════════╬══════════════════════════════════╣
║ P3  ║  Next business day           ║  Engineering team (ticket)       ║
╚═════╩══════════════════════════════╩══════════════════════════════════╝

CUSTOMER COMMUNICATION SLA:
  P0 outage:     Status Page update within 30 minutes; Tier 1 customer direct
                 email within 1 hour
  P1 outage:     Status Page update within 1 hour
  Resolution:    Status Page resolved within 30 minutes of recovery
  Post-mortem:   Published within 5 business days of incident resolution
                 (Tier 1 customers receive private pre-publication version)

BOARD COMMUNICATION TRIGGERS:
  ● Any P0 incident lasting > 4 hours
  ● Any confirmed data breach (personal data affected)
  ● Any regulatory enforcement action or notification issued
  ● Any ransomware declaration
  ● DR exercise report (annual; presented at Q1 board meeting)
═══════════════════════════════════════════════════════════════════════
```

---

## 12. Governance Model

### 12.1 DR Governance Structure

```
DR GOVERNANCE MODEL
═══════════════════════════════════════════════════════════════════════

DR PROGRAM OWNERSHIP:
  Document owner:    CISO (primary) + CTO (secondary)
  Review cycle:      Annual + after every declared disaster event
  Approval:          CISO + CTO joint sign-off; Board acknowledgment annually

DR REVIEW COMMITTEE (quarterly meetings):
  Chair:        CISO
  Members:      CTO, CPO, Legal (+ Compliance), CS Director,
                Platform Engineering Lead, Data Engineering Lead
  Agenda:       RTO/RPO performance review, backup job success rates,
                test schedule execution, incident log review,
                runbook currency review, regulatory change assessment

RUNBOOK MANAGEMENT:
  Runbooks reviewed: After every use + quarterly independently
  Version control:   GitHub (datavault/runbooks repository)
  Access:            All engineering leads (read); CISO + CTO (write)
  Distribution:      Physical laminated copy in DR vault (for cyber events
                     where digital access may be unavailable)
  Currency check:    CISO signs off that each runbook is current at monthly review

CONTINUOUS IMPROVEMENT:
  Every DR test produces:
    ① Actual RTO/RPO measured (vs. target)
    ② Issues encountered (not in runbook; unexpected behavior)
    ③ Runbook improvements required
    ④ Infrastructure improvements required (filed as JIRA tickets)

  Improvement tickets: P1 = 30-day resolution; P2 = 90-day; P3 = next planning cycle
  Progress reviewed: Monthly DR Review Committee

COMPLIANCE ALIGNMENT:
  SOC 2 CC7.4/A1.2/A1.3: All test results archived in GRC platform (Drata)
  GDPR Art. 32: DR strategy is part of security measures documentation
  FCA PS21/3: DR strategy mapped to operational resilience requirements
  FINRA: DR plan available for regulatory examination within 72 hours
═══════════════════════════════════════════════════════════════════════
```

---

## 13. Cost Optimization for DR

```
DR COST OPTIMIZATION STRATEGY
═══════════════════════════════════════════════════════════════════════

DR COST MODEL (EU DR region — North Europe):
  Container Apps DR (scaled to 1 replica — warm standby):  ~$1,200/month
  SQL Hyperscale DR (geo-secondary — read-only):           ~$3,200/month
  Cosmos DB DR (read region within EU):                    ~$800/month
  Event Hubs DR (metadata namespace):                      ~$200/month
  WORM Blob Storage (archive tier after 90 days):          ~$400/month
  Key Vault DR (Premium HSM):                              ~$300/month
  Azure Firewall DR (part-time; scale-to-zero viable):     ~$1,800/month
  ──────────────────────────────────────────────────────────────────
  Total EU DR monthly cost:                                ~$7,900/month
  US DR (symmetric):                                       ~$7,900/month
  ──────────────────────────────────────────────────────────────────
  Total DR infrastructure cost:                            ~$189,600/year

OPTIMIZATION MEASURES APPLIED:
  ✓ Container Apps: scale-to-zero disabled for Tier 0 ONLY
    (Tier 1–3 DR: scale-to-zero OK; startup in < 3 minutes acceptable)
    Saving: ~$800/month (EU) — services that can afford 3-min startup
  ✓ Azure Firewall: running in DR region (cannot easily scale to zero
    without losing connection to DR ExpressRoute gateway)
  ✓ Blob Storage: lifecycle management moves DR archives to Cool then Archive
    Saving: ~$200/month after 90 days, ~$350/month after 365 days
  ✓ SQL Hyperscale DR: Business Critical read replica (required for < 5s RPO)
    No cheaper alternative for the RPO target
  ✓ Reserved Instances: 1-year RI on SQL Hyperscale DR: -40% saving = -$1,280/month

OPTIMIZED DR TOTAL (with RI and lifecycle):           ~$160,000/year (EU + US)
DR cost as % of total cloud spend:                    ~3.4% of cloud infrastructure

COST VS. BENEFIT:
  DR cost per year:              $160,000
  Average financial services     $5,900,000 (IBM Cost of Breach 2024)
  breach cost:
  Average outage cost at         $250,000/hour (estimated at $25M ARR)
  DataVault scale:
  Break-even: DR investment      < 1 day of major incident cost
  payback:
═══════════════════════════════════════════════════════════════════════
```

---

## Appendix A — DR Quick Reference Card

```
╔══════════════════════════════════════════════════════════════════════╗
║               DR QUICK REFERENCE — OPERATIONAL CARD                  ║
╠══════════════════════════════════════════════════════════════════════╣
║                                                                      ║
║  TARGETS          RTO: 4 hours (Tier 1)    RPO: 15 minutes          ║
║                   RTO: 5 minutes (Tier 0 — automated)               ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║  IMMEDIATE        1. Create incident ticket                          ║
║  ACTIONS          2. Identify affected systems                       ║
║  (any incident)   3. Notify CISO + CTO (P0/P1)                      ║
║                   4. DO NOT delete any logs                          ║
║                   5. Open DR runbook for affected tier               ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║  RANSOM-          1. ISOLATE (network, not shutdown)                 ║
║  WARE             2. CALL CISO immediately (direct phone)            ║
║                   3. DO NOT REBOOT affected systems                  ║
║                   4. DO NOT ACCESS backup vault from prod system     ║
║                   5. Open RB SEC-RB-001                              ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║  EU FAILOVER      Runbook: RB-EU-001                                 ║
║  (Frankfurt       Auth: CISO + CTO both required                     ║
║  → Dublin)        GitHub Actions: 'dr-failover-eu'                   ║
║                   Expected RTO: < 4 hours                            ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║  COMPLIANCE       EU data NEVER goes to US — even in full EU failure ║
║  NON-             Regulatory notification: 72 hours (GDPR breach)    ║
║  NEGOTIABLES      Audit log gap > 0 minutes = SOC 2 finding          ║
║                   WORM backup NEVER to be modified (immutable)       ║
║                                                                      ║
╠══════════════════════════════════════════════════════════════════════╣
║  KEY CONTACTS     CISO: [mobile on file in HR system]                ║
║  (on-call hours)  CTO: [mobile on file in HR system]                 ║
║                   Legal: [mobile on file in HR system]               ║
║                   Forensics retainer: [contact in DR vault]          ║
║                   Cyber insurance: [broker contact in DR vault]      ║
╚══════════════════════════════════════════════════════════════════════╝
```

---

*This DR strategy document is the authoritative reference for all disaster recovery activities at DataVault Financial Services. All runbooks referenced in this document must be maintained in the GitHub datavault/runbooks repository and reviewed quarterly. Physical copies of all Tier 0/1 runbooks are stored in the DR vault (accessible without network connectivity) and updated each time the digital version is changed. Non-compliance with this strategy during a DR event must be documented as a deviation with retrospective CISO authorization.*
