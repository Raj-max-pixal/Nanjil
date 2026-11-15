# Product and UI/UX design

## Principles

1. **Trust is visible.** Badge colour is paired with text; official acknowledgement is never implied.
2. **Local first.** Locality, distance, Tamil/English, and district context precede engagement metrics.
3. **Action over browsing.** Report, book, call, save, and track are primary actions.
4. **Accessible by default.** 44px targets, 4.5:1 contrast, semantic labels, text scaling, reduced motion, icon-plus-label navigation.
5. **Privacy in context.** Location, contacts, documents, donor details, and reporter data appear only when necessary.

## Visual system

| Token | Value | Use |
|---|---:|---|
| Kumari green | `#086B4C` | Primary actions and civic trust |
| Deep green | `#064B38` | Headers and emphasis |
| Sunrise | `#F4A62A` | Highlights and tourism |
| Ocean | `#1677A6` | Links and official information |
| Sand | `#FFF8EA` | Page background |
| Ink | `#15231E` | Body text |
| Muted | `#68746F` | Secondary text |
| Surface | `#FFFFFF` | Cards and sheets |
| Danger | `#B42318` | Errors and destructive actions |

Typography uses Noto Sans Tamil/Inter on a 12–32px scale. Cards have 18px radius and subtle borders. Icons use Material Symbols Rounded. Badges: blue official, green reporter, brown provider, yellow representative, orange creator, purple organization, cyan business, grey professional, teal government employee.

## Navigation

Mobile destinations: **Home**, **Explore**, **Create**, **Messages**, **Profile**. Create opens actions for post, civic report, event, job, and service request. Deep links target complaint references, profiles, posts, places, and bookings. Admin rail: Overview, Complaints, Verifications, Content, Services, Announcements, Users, Analytics, Audit.

## Screen inventory

### Access and identity

Splash → language → welcome → login/register → OTP → locality → interests → profile. Registration is citizen-first. Privileged badges require a separate document, consent, review, and appeal flow. Every screen defines loading, empty, validation, offline, success, and blocked states.

### Home and community

Story rail, emergency banner, feed tabs (For You, Following, Official, Nearby, Community), post detail, comments, composer, reels, saves, reports, and sharing. Official content shows publisher, source, issued time, and expiry. Promotions show “Sponsored”.

### Civic reporting

Category → evidence → map/location → description/urgency → privacy review → confirmation. Tracking has reference, community-vs-official banner, department, SLA, public timeline, before/after evidence, feedback, and reopen.

### Services

Category grid → results → provider profile → enquiry/quote → slot → confirmation → timeline → review/dispute. Price is fixed, starting-at, or quote-only.

### Explorer and information

Map/list switch, place detail, hours, source/contact, directions, reviews, safety notices, saves. Directories cover businesses, jobs, schemes, events, transport, education, agriculture, and fisheries.

### Profile and communications

Profile tabs; personal dashboard for complaints, bookings, saves, verification; messages; urgency-grouped notifications; privacy; accessibility; language; blocks; export; deletion.

### Administration

Role-aware overview, complaint queue/detail/map, verification compare/review, moderation, user detail, service disputes, announcement approvals, analytics, and immutable audit. Sensitive values stay masked until a permitted operator reveals them with a reason.

## Responsive behaviour

- Under 600px: one column, bottom navigation, full-height sheets.
- 600–1024px: navigation rail, two-column discovery.
- Above 1024px: constrained content, contextual side panel, persistent admin filters.

## Content voice

Calm and accountable. Say “Report submitted” rather than “Complaint registered” until a department acknowledges it. Never use colour alone for state. Tamil copy requires human review.
