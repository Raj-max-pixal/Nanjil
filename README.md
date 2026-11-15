# Namma Kumari

One District. One Platform. Everyone Connected.

Production-oriented MVP foundation for the Kanyakumari community platform.

## Applications

- `mobile/` — Flutter citizen application
- `backend/` — FastAPI service and domain contracts
- `admin/` — React + TypeScript operations dashboard
- `docs/` — product design, architecture, API, security, and launch guidance

## Quick start

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --reload
```

OpenAPI: http://127.0.0.1:8000/docs

Local demo accounts:

- Administrator: `admin` / `Admin@123`
- Citizen: `maria` / `Citizen@123`

Copy `backend/.env.example` to `backend/.env` and replace `JWT_SECRET` before any shared deployment. Complaint data persists through SQLAlchemy: local development defaults to `backend/namma_kumari.sqlite3`, while Docker and production use PostgreSQL. The complete PostGIS contract remains in `docs/schema.sql`.

Users, password hashes, refresh sessions, complaints, social posts, threads, work listings, rentals, events, news, FM stations, places, and reviews are database-backed. Apply schema migrations before a staged or production deployment:

```powershell
cd backend
python -m alembic -c alembic.ini upgrade head
```

Set `AUTO_CREATE_DB=false` and `SEED_DEMO_DATA=false` outside local development so schema changes happen only through reviewed migrations and demo accounts are never inserted.

```powershell
cd admin
npm install
npm run dev
```

```powershell
cd mobile
flutter create . --platforms=android,web --project-name namma_kumari
flutter pub get
flutter run
```

The Flutter app now has API-backed authentication, encrypted token storage, automatic refresh, real complaint submission, authenticated post creation, session restoration, and logout. Defaults:

- Flutter Web connects to `http://127.0.0.1:8000/api/v1`.
- Android Emulator connects to `http://10.0.2.2:8000/api/v1`.
- For a physical phone, use `flutter run --dart-define=API_BASE_URL=http://YOUR_PC_LAN_IP:8000/api/v1`.

Android permits clear-text HTTP only for local development. Production builds must use HTTPS and remove `android:usesCleartextTraffic="true"`.

The platform-generation command is needed once because generated Android/Web runner files are intentionally not hand-maintained in this source scaffold.

The clients contain demo content so they are useful without infrastructure. Set `VITE_API_URL` or Flutter's `--dart-define=API_BASE_URL=...` to connect the API.

The admin dashboard automatically connects to the local API, authenticates the demo administrator, and falls back to clearly labelled offline demo data when the API is unavailable. Bundled demo credentials must be replaced with an interactive login before production.

The implemented MVP covers the launch spine: community feed, civic reporting/tracking, services, explorer, identity language, and operations. See `docs/` for the complete product and scale-out plan.

## Implemented security boundary

- Argon2id password hashing
- Signed 15-minute access tokens
- One-time rotating refresh sessions
- Independent roles, badges, and permissions
- Guarded complaint state transitions
- Citizen/operator permission tests
- Community-submitted versus officially acknowledged status
