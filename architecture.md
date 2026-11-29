# Flow Diagram

```
[Client Apps: Web / iOS / Android]
        │  (TLS 1.3 + Certificate Pinning)
        ▼
   [API Gateway & Edge WAF]
        │
        ├──► [OPSEC & PII Scrubbing Middleware] ──► Blocks unit codes, grid coords, SSNs/service IDs
        │
        ├──► [Auth & Identity Vault] (Zero-knowledge auth, pseudonymous user handles)
        │
        ├──► [Core Services]
        │      ├── Directory & Localization Service (Read-heavy, CDN-cached, 90-day audit worker)
        │      ├── Transition & Checklist Engine (Stateless rule engine + encrypted user state)
        │      ├── Family Coordination Service (E2EE calendar/task payloads)
        │      └── Community & Moderation Service (Topic channels, automated + human review queue)
        │
        └──► [Telemetry & Impact Pipeline] (Differential privacy / k-anonymity aggregation)
```


| Role                | Scope                   | Permitted Actions                                                                                                                           | Restricted / Forbidden Actions                                                                                 |
| ------------------- | ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| family_admin        | Household               | "Manage household members, invite/revoke caregivers, create/edit/delete all calendar events & relocation tasks, post in communities"        | "View unverified draft resources, access provider analytics"                                                   |
| family_member       | Household               | "View/edit shared household tasks & events, manage personal relocation checklist, post in communities"                                      | "Delete household, revoke family_admin, modify billing/org settings"                                           |
| extended_caregiver  | Household (Scoped)      | View/complete only calendar events and tasks explicitly tagged scope: caregiver                                                             | "View household_only or private events, access relocation documents, post in regional communities"             |
| provider_editor     | Organization            | "Draft and update welfare directory entries, submit entries for verification, view aggregated regional click/call metrics for own listings" | "Publish directly without verification (unless pre-approved), view individual user profiles or household data" |
| provider_verifier   | Organization / Regional | "Approve/reject directory updates, certify 90-day freshness audits, manage organization staff roles"                                        | "Access private family calendars, read direct community messages"                                              |
| community_moderator | Regional / Global       | "Hide/remove flagged posts, issue user timeouts, review OPSEC filter alerts"                                                                | "View household records, edit official welfare directory entries"                                              |
| platform_admin      | System                  | "Manage organization onboarding, audit system health, configure OPSEC filter rules"                                                         | "Decrypt household payloads, query individual user activity logs"                                              |