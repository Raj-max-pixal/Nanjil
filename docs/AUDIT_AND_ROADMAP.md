# Audit and roadmap (December 2026)

Audited against the NAANJIL / NAMMA KUMARI master brief. "Implemented" means
backed by the API and database, not just a screen.

## Implemented (backend + database + tests)
- Registration/login, Argon2id, 15-minute JWT, rotating refresh sessions, RBAC permissions.
- Feed: posts, comments, likes, saves, follows. Secure media upload pipeline.
- Civic complaints: submit, list, guarded status transitions, history, official acknowledgement.
- Places + reviews, service providers + bookings, threads, jobs, rentals, events, news, FM stations.
- **New:** verification-badge workflow (request → admin review → badge/role), content reports and
  moderation queue, official announcements, append-only audit log, live admin metrics,
  rate limiting on auth/report/verification endpoints. Migration `0007_trust_and_safety`.

## Partially implemented
- **Flutter app** (`mobile/lib/main.dart`, ~7,400 lines in one file): rich UI, but several hub features
  (Voice, Pulse, Polls, Help Network, Blood Connect, Lost & Found, Alerts) are UI previews with no backend.
  Needs splitting into feature modules before it becomes maintainable.
- **Admin dashboard:** now has real sign-in and live metrics/complaints. Still read-only: no
  assign/update-status form, verification queue, moderation queue, announcements or audit screens
  (the APIs for all of these exist).
- **Jobs / rentals / events / news:** read-only APIs. Users and businesses cannot post listings yet.
- **Complaints:** no duplicate detection, "me too" support, GPS/PostGIS nearby queries, before/after evidence, or escalation.
- **Verification:** badge colours exist in the enum; the mobile app does not yet show a request screen or the new badge types consistently.

## Not implemented
- Push notifications, Redis jobs, Tamil localisation, stories backend, clips backend (video upload/transcoding),
  business directory + owner-managed profiles, volunteer network, live alerts delivery, AI civic assistant,
  PostGIS in the running app (SQLAlchemy models use plain lat/lng; `docs/schema.sql` is not what runs).

## Known risks to fix before real public launch
1. Demo accounts (`admin` / `Admin@123`) are created whenever `SEED_DEMO_DATA=true`. Confirm it is `false` on Render and rotate/remove the admin password.
2. Rate limiter is per-process memory. Fine for one Render instance; move to Redis for more.
   Verify `true-client-ip` actually reaches the API after deploying, otherwise all users share one bucket.
3. Render free tier sleeps and uses a shared Postgres: not suitable for a district-wide launch.
4. Public `GET /complaints` exposes all complaint details without auth. Decide what is public before launch.
5. Media is stored on local disk; Render's disk is ephemeral. Move to object storage.
6. Report "actioned" records the moderator's decision only; it does not yet hide the content.

## Suggested order
1. Admin screens for the new APIs (verification, moderation, announcements, complaint assignment).
2. Mobile: badge request screen, report button on posts, announcements banner, complaint tracking.
3. Object storage + production hardening (items above).
4. Complaint duplicate detection + support + PostGIS nearby queries.
5. User-posted jobs/rentals/business directory with verification.
6. Tamil localisation, push notifications, then AI assistance.
