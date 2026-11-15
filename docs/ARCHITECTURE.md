# Technical architecture

## Repository

```text
admin/src/             React operations console
backend/app/           FastAPI modular monolith
mobile/lib/            Flutter feature slices
docs/                  product, decisions, security, launch
```

Within each app, code is grouped by domain: identity, community, civic, marketplace, discovery, communication, moderation, and analytics. Shared UI and infrastructure live under `core` or `shared`.

## Runtime topology

Flutter and React call a versioned REST API. PostgreSQL/PostGIS is authoritative. Redis provides limits, cache, queues, and OTP state. S3-compatible storage holds private originals and derivatives. Workers process media, notifications, indexing, expiry, and escalations. FCM delivers push. OpenTelemetry exports traces, logs, and metrics.

Begin as a modular monolith; split services only when traffic or ownership proves the need.

## Identity and access

FastAPI is the single identity authority. Passwords use Argon2id. Short access JWTs and rotating hashed refresh tokens bind to device sessions. OTP/MFA is mandatory for privileged roles. Badges describe verified identity; permissions independently grant actions. Privileged writes require server-side policy and audit events.

## Data relationships

`users 1—1 profiles`; `users M—N roles`; `users 1—M posts`; `posts 1—M media/comments`; `users M—N users` through follows; `users 1—M complaints`; `complaints 1—M status_history/media`; `complaints M—1 departments`; `providers 1—M listings`; `customers 1—M bookings`; `bookings 1—1 review`; `users M—N conversations`; `conversations 1—M messages`.

Use UUIDs internally and separate human-readable complaint references. Store UTC timestamps. Store coordinates as PostGIS `geography(Point,4326)` and reduce public precision.

## API contract rules

- Base `/api/v1`, JSON, OpenAPI source of truth.
- Cursor pagination with stable `(created_at,id)` ordering.
- Errors: `{code,message,field_errors,request_id}`.
- Retryable mutations accept `Idempotency-Key`.
- `ETag`/`If-Match` protects assignment and status updates.
- Media: presigned upload → finalize → malware/moderation scan → derivatives.

| Method | Path | Purpose |
|---|---|---|
| POST | `/auth/register`, `/auth/login`, `/auth/refresh`, `/auth/otp/verify` | Identity |
| GET/PATCH | `/users/me` | Profile |
| GET/POST | `/feed`, `/posts` | Community |
| GET/POST | `/complaints` | Civic reporting |
| PATCH | `/complaints/{id}/status` | Authorized transition |
| GET | `/services/providers` | Provider search |
| POST/PATCH | `/bookings`, `/bookings/{id}` | Booking workflow |
| GET | `/places`, `/events`, `/jobs`, `/schemes` | Discovery |
| GET/POST | `/verifications` | Badge application |
| GET | `/admin/metrics`, `/admin/audit` | Operations |

## Environments and delivery

Local, preview, staging, production. CI runs formatting, static analysis, unit/integration tests, dependency/secret scans, image builds, migration checks, and signed artifacts. Production uses managed PostgreSQL with PITR, private networking, object versioning, CDN/WAF, autoscaled API/workers, and canary deployment.
