# Nagercoil / Kanyakumari place directory

Categories: Places (tourist spots), Shops, Markets, Schools, Colleges, Hospitals,
Offices (government), Restaurants, Banks, Worship, Transport, Hotels.

## Where the data comes from
1. **Curated** places (the original 11, hand-entered).
2. **OpenStreetMap import**: real names and coordinates only. No ratings, prices or
   photos are invented; imported places show "New" until people review them.
3. **Community submissions**: any signed-in user can add a place; it stays hidden until an
   admin approves it (`/admin/places/pending`). Limits: 10 pending per user, duplicates
   at the same spot are refused, coordinates must be inside the district, links must be https.

## Loading the OpenStreetMap data (once, then occasionally to refresh)
Render's free tier has no shell, so download locally and upload through the API.

```bash
cd backend && pip install -r requirements.txt
python -m app.import_osm --fetch overpass.json      # needs internet; takes a minute or two

# Sign in as admin and upload (replace the password; use your real API URL)
API=https://namma-kumari-api-2kf8.onrender.com/api/v1
TOKEN=$(curl -s $API/auth/login -H 'Content-Type: application/json' \
  -d '{"username":"admin","password":"YOUR_ADMIN_PASSWORD"}' | python -c 'import sys,json;print(json.load(sys.stdin)["access_token"])')
curl -s -X POST $API/admin/places/import -H "Authorization: Bearer $TOKEN" \
  -H 'Content-Type: application/json' --data-binary @overpass.json
```
The reply shows `{"created":…, "updated":…, "skipped":…}`. Re-running is safe.
Imported data is © OpenStreetMap contributors (ODbL); keep the map attribution visible.
Quality varies: small shops are often missing from OSM, which is why community
submissions exist.

## Deploying to nanjil.earth
`render.yaml` already attaches `nanjil.earth` to the web service. After Render deploys:
1. Render dashboard → the `namma-kumari-web` service → Settings → Custom Domains. Add
   `nanjil.earth` and `www.nanjil.earth` if not listed; Render shows the DNS records.
2. At your domain registrar, add exactly those records (an A/ALIAS for the apex and a
   CNAME for `www`). Remove any old parking records for the same names.
3. Wait for Render to show the certificate as issued (minutes to a few hours).
The migration `0008_place_directory` runs automatically on deploy (`alembic upgrade head`).
