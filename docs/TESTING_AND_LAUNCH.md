# Testing, security, and launch

## Verification strategy

- Unit: transitions, permissions, ranking, validation, formatting.
- Contract: OpenAPI snapshots and generated Flutter/TypeScript clients.
- Integration: PostgreSQL/Redis/storage containers; auth, complaint, booking flows.
- UI: Flutter widget/golden/accessibility and React component tests.
- End-to-end: citizen submits → operator assigns → official resolves → citizen rates.
- Non-functional: k6 load, weak-network/offline, media abuse, backup restore, failover, notification reliability.

Release gates: no critical/high exploitable findings; p95 reads below 400ms and writes below 700ms at pilot load; crash-free sessions above 99.5%; WCAG 2.2 AA; tested rollback; backup restore within RTO.

## Security and privacy

Threat-model authentication, object authorization, media, location, messaging, admin access, exports, and webhooks. Apply Argon2id, refresh-token reuse detection, MFA, rate limits, strict CORS/CSP, signed uploads, malware/MIME checks, encryption, key rotation, department-level policies, immutable audit, and least privilege.

Complete a DPIA and legal review for India's DPDP framework and applicable IT rules. Define consent, purpose, retention, correction, access, deletion, breach response, grievance contact, child safety, and processor agreements. Keep verification documents in a separate private bucket with short retention.

## Pilot and production

Pilot in Nagercoil with 50–150 citizens, 10 providers, 5 reporters, organizations, and explicitly authorized officials. Test Tamil/English on low- and mid-range Android devices and weak networks. Measure task success, report completion, official-status comprehension, service response, retention, moderation load, and support.

Before launch: legally review official wording; staff moderation/emergency/grievance playbooks; seed source-owned data; enable dashboards, alerts, runbooks, on-call and support; rehearse restore/rollback/kill switches; publish terms/privacy/deletion; roll out team → closed alpha → Nagercoil → 10% → district.

The platform remains useful without government integration and labels reports “community submitted” until an authorized department acknowledges them.
