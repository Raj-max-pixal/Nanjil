# People of Kumari (3D district map)

A stylised 3D map of Kanyakumari district at `/city/` (CesiumJS from a CDN, no Cesium Ion token).

- **Places** from the directory become coloured buildings (colour and height depend on category). Click one for details and directions.
- **People** appear as floating avatars. Click one to see their headline, what they are building and a "Say hi" link.
- Controls: town chips, Tour, time of day (morning, noon, evening, night), People/Places toggles.

## How people get on the map
In the app: Hub, "Put me on the map" (or the button on the 3D page, which opens `/?join=1`).
Privacy by design: the person picks a **town**, never an address. The server places the pin 150-700 m from the town centre using a stable hash, so it never reveals where anyone lives or works.
Every profile is reviewed by an admin (`moderation:manage`) before it shows; any edit goes back to review; people can delete their pin at any time.

API: `GET /city/people` (public, approved only), `GET/PUT/DELETE /city/people/mine`, `GET /admin/city/people/pending`, `POST /admin/city/people/{id}/decision`.

## Later
Real 3D buildings and terrain need a free Cesium Ion token (OSM Buildings, Cesium World Terrain). Set `Cesium.Ion.defaultAccessToken` in `mobile/web/city/city.js` and swap in `Cesium.createOsmBuildingsAsync()`.
