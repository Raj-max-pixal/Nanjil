"""Place categories, district limits and OpenStreetMap tag classification."""

import math

# "Home" in the app means "all"; it is not a stored category.
CATEGORIES = [
    "Places",       # tourist spots, beaches, parks, museums, viewpoints
    "Shops",
    "Markets",
    "Schools",
    "Colleges",
    "Hospitals",
    "Offices",      # government offices, police, post office, courts
    "Restaurants",
    "Banks",
    "Worship",      # temples, churches, mosques
    "Transport",
    "Hotels",
]

# Generous box around Kanyakumari district; used to reject far-off submissions.
DISTRICT_BBOX = (7.95, 77.0, 8.65, 77.7)  # south, west, north, east

# Approximate town centres, used only to label imported places that carry no
# address tag. Imports fall back to "Kanyakumari District" beyond 6 km.
TOWNS = {
    "Nagercoil": (8.1833, 77.4119),
    "Kanyakumari": (8.0883, 77.5385),
    "Suchindram": (8.1590, 77.4660),
    "Thuckalay": (8.2500, 77.3000),
    "Marthandam": (8.3050, 77.2230),
    "Colachel": (8.1770, 77.2570),
    "Kuzhithurai": (8.3170, 77.1960),
    "Padmanabhapuram": (8.2480, 77.3260),
    "Muttom": (8.1235, 77.3204),
    "Thirparappu": (8.3921, 77.2594),
}


def distance_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    p1, p2 = math.radians(lat1), math.radians(lat2)
    a = math.sin((p2 - p1) / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(math.radians(lon2 - lon1) / 2) ** 2
    return 6371.0 * 2 * math.asin(math.sqrt(a))


def nearest_town(lat: float, lon: float, limit_km: float = 6.0) -> str:
    name, best = "Kanyakumari District", limit_km
    for town, (tlat, tlon) in TOWNS.items():
        gap = distance_km(lat, lon, tlat, tlon)
        if gap < best:
            name, best = town, gap
    return name


def classify_osm(tags: dict[str, str]) -> str | None:
    """Map OpenStreetMap tags to an app category, or None to skip the element."""
    amenity = tags.get("amenity")
    shop = tags.get("shop")
    tourism = tags.get("tourism")
    simple = {
        "school": "Schools", "kindergarten": "Schools",
        "college": "Colleges", "university": "Colleges",
        "hospital": "Hospitals", "clinic": "Hospitals",
        "bank": "Banks",
        "restaurant": "Restaurants", "cafe": "Restaurants", "fast_food": "Restaurants",
        "place_of_worship": "Worship",
        "marketplace": "Markets",
        "bus_station": "Transport",
        "townhall": "Offices", "courthouse": "Offices", "police": "Offices",
        "post_office": "Offices", "fire_station": "Offices",
        "pharmacy": "Shops",
    }
    if amenity in simple:
        return simple[amenity]
    if tags.get("office") == "government":
        return "Offices"
    if tags.get("railway") == "station" or tags.get("public_transport") == "station":
        return "Transport"
    if shop:
        return "Markets" if shop == "marketplace" else "Shops"
    if tourism in {"hotel", "guest_house", "hostel", "motel", "resort"}:
        return "Hotels"
    if tourism in {"attraction", "viewpoint", "museum", "gallery", "zoo", "theme_park"}:
        return "Places"
    if tags.get("natural") == "beach" or tags.get("waterway") == "waterfall":
        return "Places"
    if tags.get("leisure") in {"park", "garden"} or tags.get("historic") in {"monument", "memorial", "castle", "fort", "ruins"}:
        return "Places"
    return None
