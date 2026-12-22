"""Salons known before any owner joined.

Only facts the salon publishes itself, or that OpenStreetMap contributors
recorded, checked on 23 December 2026. Ratings, prices and photos are never
copied from other sites: those come from owners and visitors in the app.
"""

_NATURALS = "https://salons.naturals.in/"
_LAKME = "https://salons.lakmesalon.in/"
_OSM = "https://www.openstreetmap.org/"


def _daily(opens: str, closes: str, **other: tuple[str, str]) -> list[list[str]]:
    week = [[opens, closes] for _ in range(7)]
    for name, value in other.items():
        week[("mon", "tue", "wed", "thu", "fri", "sat", "sun").index(name)] = list(value)
    return week


_WEEKDAY_930 = _daily("09:30", "21:00", fri=("09:00", "21:00"), sat=("09:00", "21:00"))

CATALOG: list[dict] = [
    dict(id="naturals-kp-road", name="Naturals Salon, KP Road", area="Nagercoil",
         address="220E/1, opposite KFC, KP Road, Nagercoil 629001. Near Palpannai bus stop.",
         latitude=8.180549, longitude=77.417692, phone="9003181003", hours=_daily("09:00", "21:00"),
         website=_NATURALS + "naturals-salon-beauty-salons-kp-road-nagercoil-487664/Home"),
    dict(id="naturals-chettikulam", name="Naturals Salon, Chettikulam", area="Nagercoil",
         address="2, B125A, RG Square, above Bata showroom, Chettikulam, Nagercoil 629001",
         latitude=8.175073, longitude=77.430226, phone="9445519644", hours=_WEEKDAY_930,
         website=_NATURALS + "naturals-salon-beauty-salons-chettikulam-nagercoil-298211/Home"),
    dict(id="lakme-nagercoil", name="Lakmé Salon, Nagercoil", area="Nagercoil",
         address="317/1152, Arun Rajalakshmi Palace, Kottar Parvathipuram Road, Nagercoil 629003",
         latitude=8.182549, longitude=77.414217, phone="04652290830", hours=_daily("10:00", "21:00"),
         website=_LAKME + "lakme-salon-kp-road-nagercoil-beauty-parlour-kottar-parvathipuram-road-nagercoil-390005/Home"),
    dict(id="toni-guy-nagercoil", name="TONI&GUY Nagercoil", area="Nagercoil",
         address="Ganix Square, 2nd floor, Kottar Parvathipuram Road, opposite the Collectorate, Nagercoil 629001",
         phone="04652422200", hours=_daily("10:00", "22:00"),
         website="https://toniandguy.com/pages/nagarcoil"),
    dict(id="xpressions-nagercoil", name="Xpressions Unisex Hair Style World", area="Nagercoil", serves="all",
         address="335, 1st floor, Joshua Street, WCC Road, opposite CSI Matric School, Nagercoil 629001",
         phone="9655369123", hours=_daily("09:00", "21:00"), website="https://xpressionshairstyle.in/"),
    dict(id="bevens-nagercoil", name="Beven's Hair Designer and Beauty Parlour", area="Nagercoil",
         latitude=8.174099, longitude=77.426316, source_url=_OSM + "node/2388381073"),
    dict(id="jees-nagercoil", name="Jees Hairdresser", area="Nagercoil",
         latitude=8.173949, longitude=77.429071, source_url=_OSM + "node/7083313859"),
    dict(id="arjun-nagercoil", name="Arjun Beauty Parlor", area="Nagercoil", address="Punnai Nagar, Nagercoil",
         latitude=8.167804, longitude=77.420372, source_url=_OSM + "way/1220038535"),
    dict(id="muthu-kanyakumari", name="Muthu Saloon", area="Kanyakumari",
         latitude=8.084020, longitude=77.549578, source_url=_OSM + "node/13503976235"),
    dict(id="naturals-kanyakumari", name="Naturals Salon, Kanyakumari", area="Kanyakumari",
         address="1st floor, Leela Balan Complex, Tirunelveli Main Road, Kanyakumari 629702",
         phone="9994441739", hours_note="Opens at 9:00 am",
         website=_NATURALS + "naturals-salon-beauty-parlour-kanyakumari-kanyakumari-593732/Home"),
    dict(id="naturals-anjugramam", name="Naturals Salon, Anjugramam", area="Anjugramam",
         address="6/120, 1st floor, Raksha Tower, above Sornams Super Market, Nagercoil Road, Anjugramam 629401",
         phone="9443776989", hours_note="Opens at 10:00 am",
         website=_NATURALS + "naturals-salon-beauty-salons-anjugramam-kanyakumari-298271/Home"),
    dict(id="naturals-marthandam", name="Naturals Salon, Marthandam", area="Marthandam",
         address="4/63, 2nd floor, Roses Complex, VM Main Road, Pammam, Marthandam 629165",
         latitude=8.302015, longitude=77.232136, phone="9445509644", hours=_WEEKDAY_930,
         website=_NATURALS + "naturals-salon-beauty-salons-marthandam-marthandam-298239/Home"),
    dict(id="lakme-marthandam", name="Lakmé Salon, Marthandam", area="Marthandam", serves="all",
         address="15/183/2, Kizhakkan Vilai, Chirayankuzhi Junction, Marthandam 629155",
         latitude=8.295357, longitude=77.249092, phone="8291014908",
         hours=_daily("10:00", "21:00", sat=("09:00", "21:00"), sun=("09:00", "21:00")),
         website=_LAKME + "lakme-salon-for-him-and-her-in-chirayankuzhi-marthandam-beauty-parlour-marthandam-kanyakumari-516880/Home"),
    dict(id="naturals-colachel", name="Naturals Unisex Salon, Colachel", area="Colachel", serves="all",
         address="3/55, 2nd floor, Gomathi Complex, Monday Market Road, near Anna Statue, Colachel 629251",
         phone="9944006662", hours_note="Opens at 9:00 am",
         website=_NATURALS + "naturals-unisex-salon-colachel-beauty-salons-colachel-kanyakumari-563773/Home"),
    dict(id="naturals-kulasekharam", name="Naturals Salon, Kulasekharam", area="Kulasekharam",
         address="Sachin Plaza, Cheruppaloor, Kulasekharam 629161",
         phone="6385909916", hours_note="Opens at 9:00 am",
         website=_NATURALS + "naturals-salon-beauty-salons-kulasekharam-kanyakumari-298274/Home"),
    dict(id="naturals-nithiravilai", name="Naturals Salon, Nithiravilai", area="Nithiravilai",
         address="1st floor, 7/8D/1, above Shalimar Jewellers, Nithiravilai 629154",
         phone="8015010263", hours_note="Opens at 10:00 am",
         website=_NATURALS + "naturals-salon-nithiravilai-beauty-parlour-nithiravilai-kanyakumari-614639/Home"),
]
