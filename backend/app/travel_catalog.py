"""Places to stay and vehicles to rent, known before any owner joined.

Hotel names, places and phone numbers are from OpenStreetMap contributors
(ODbL), read on 22 December 2026. Rental firms, Vivekananda Kendra and their
prices are from their own websites, read on 23 December 2026; the app shows
that date and asks people to confirm.
"""

from datetime import date

from .salons_catalog import _daily

READ_ON = date(2026, 12, 23)
ALWAYS = _daily("00:00", "23:59")


def _hotel(slug: str, name: str, latitude: float, longitude: float, phone: str = "", area: str = "Kanyakumari") -> dict:
    return dict(id=f"stay-{slug}", kind="stay", name=name, area=area, latitude=latitude, longitude=longitude,
                phone=phone, source_url="https://www.openstreetmap.org/copyright")


def _car(name: str, price: int, details: str = "") -> dict:
    return dict(name=name, price=price, details=details, unit="day")


def _room(name: str, price: int, details: str) -> dict:
    return dict(name=name, price=price, details=details, unit="night")


def _nitesha(name: str, low: int, high: str, km: int, extra: int, deposit: str) -> dict:
    return _car(name, low, f"₹{low:,} to ₹{high} a day. {km} km a day, then ₹{extra} a km. Deposit ₹{deposit}.")


TRAVEL: list[dict] = [
    _hotel("the-gopinivas-grand-hotel", "The Gopinivas Grand Hotel", 8.0827, 77.5510, "9843345844"),
    _hotel("canaan", "Canaan", 8.1824, 77.4312, "04652290436", area="Nagercoil"),
    _hotel("maadhini", "Maadhini", 8.0821, 77.5509, "04652246787"),
    _hotel("seeba-palace", "Seeba Palace", 8.0824, 77.5510, "04652247841"),
    _hotel("sun-world-hotel", "Sun World Hotel", 8.0817, 77.5490, "9442057000"),
    _hotel("santhi-residency", "Santhi Residency", 8.0817, 77.5483, "9894073726"),
    _hotel("hotel-vashanth-krishna", "Hotel Vashanth Krishna", 8.1779, 77.4250, "9442501505", area="Nagercoil"),
    _hotel("hotel-ganga-tamilnadu", "Hotel Ganga Tamilnadu", 8.1821, 77.4289, "04652232899", area="Nagercoil"),
    _hotel("hotel-sahana-castle", "Hotel Sahana Castle", 8.1919, 77.4290, "04652274350", area="Nagercoil"),
    _hotel("hotel-rehoboth", "Hotel Rehoboth", 8.0899, 77.5491, "9444491656"),
    _hotel("hotel-udupi-international", "Hotel Udupi International", 8.1919, 77.4285, "04652272036", area="Nagercoil"),
    _hotel("hotel-jebasakthy", "Hotel Jebasakthy", 8.0914, 77.5496, "9962360846"),
    _hotel("dhasaiyan-tourist-home", "Dhasaiyan Tourist Home", 8.0851, 77.5450, "9487774570"),
    _hotel("tri-sea-hotel", "Tri Sea Hotel", 8.0817, 77.5486, "04652246586"),
    _hotel("hotel-shri-maniya", "Hotel Shri Maniya", 8.0803, 77.5508, "04652246202"),
    _hotel("manickam-tourist-home", "Manickam Tourist Home", 8.0837, 77.5512),
    _hotel("hotel-blue-sea", "Hotel Blue Sea", 8.0810, 77.5504),
    _hotel("hotel-vkn", "Hotel VKN", 8.0895, 77.5494),
    _hotel("hotel-sun-park", "Hotel Sun Park", 8.0896, 77.5490),
    _hotel("kkm-international", "KKM International", 8.0844, 77.5459),
    _hotel("hotel-bharani", "Hotel Bharani", 8.0847, 77.5497),
    _hotel("temple-citi", "Temple Citi", 8.0833, 77.5500),
    _hotel("sun-rock", "Sun Rock", 8.0827, 77.5503),
    _hotel("hotel-raams", "Hotel Raams", 8.0825, 77.5504),
    _hotel("hotel-saagar", "Hotel Saagar", 8.0824, 77.5506),
    _hotel("hotel-samudra", "Hotel Samudra", 8.0807, 77.5511),
    _hotel("three-oceans-resort", "Three Oceans Resort", 8.0821, 77.5464),
    _hotel("cape-hotel", "Cape Hotel", 8.0877, 77.5495),
    _hotel("sea-view-hotel", "Sea View Hotel", 8.0824, 77.5513),
    _hotel("sea-land-hotel", "Sea Land Hotel", 8.0827, 77.5514),
    _hotel("government-guest-house", "Government Guest House", 8.1797, 77.4229, area="Nagercoil"),
    _hotel("countryside-inn", "Countryside Inn", 8.2552, 77.3133, "9940747921", area="Thuckalay"),
    _hotel("gomez-lodge", "Gomez Lodge", 8.0854, 77.5499),
    _hotel("sri-sai-inn", "Sri Sai Inn", 8.0817, 77.5484),
    _hotel("sea-sun-residency", "Sea Sun Residency", 8.0822, 77.5415),
    _hotel("ttr-residency", "TTR Residency", 8.0839, 77.5489),
    _hotel("rani-residency", "Rani Residency", 8.0843, 77.5454),
    _hotel("calcuta-homestay", "Calcuta Homestay", 8.0845, 77.5497),
    _hotel("kumari-residency", "Kumari Residency", 8.0816, 77.5442),
    _hotel("hotel-kumari-grande", "Hotel Kumari Grande", 8.0821, 77.5424),
    dict(id="stay-vivekananda-kendra", kind="stay", name="Vivekananda Kendra, Vivekanandapuram", area="Kanyakumari",
         address="Vivekanandapuram, Kanyakumari 629702", phone="04652246250", website="https://yatra.vrmvk.org/",
         about="Rooms are booked only on their own website. Bring a government photo ID.", prices_from=READ_ON,
         services=[
             _room("AC cottage", 5000, "Attached bath. GST extra."),
             _room("AC room, three beds", 2000, "Attached bath. GST extra."),
             _room("AC room, two beds", 1600, "Attached bath. GST extra."),
             _room("Deluxe room, four beds", 1100, "Attached bath. GST extra."),
             _room("Deluxe room, three beds", 950, "Attached bath. GST extra."),
             _room("Room, two beds", 600, "Attached bath. GST extra."),
             _room("Annex room, four beds", 500, "Attached bath. GST extra."),
             _room("Annex room, three beds", 300, "Common bath. GST extra."),
         ]),
    dict(id="stay-ttdc-kanyakumari", kind="stay", name="Hotel Tamil Nadu (TTDC)", area="Kanyakumari",
         address="Beach Road, Kanyakumari 629702", website="https://www.ttdcbooking.com/hotels"),
    dict(id="ride-nitesha", kind="vehicle", name="Nitesha Cars and Bikes", area="Nagercoil", address="Nagercoil 629001",
         phone="6374942976", hours=ALWAYS, website="https://niteshacars.in/", prices_from=READ_ON,
         about="Self-drive cars and bikes. They deliver across the district and to the railway stations at Nagercoil and Kanyakumari.",
         services=[
             _nitesha("Hyundai Santro Xing", 1000, "1,199", 200, 5, "5,000"),
             _nitesha("Suzuki Swift", 1600, "1,800", 200, 5, "5,000"),
             _nitesha("Suzuki Swift Dzire", 1700, "1,900", 200, 5, "10,000"),
             _nitesha("Toyota Glanza V, automatic", 1800, "2,000", 200, 6, "10,000"),
             _nitesha("Tata Nexon, automatic", 2000, "2,200", 200, 7, "10,000"),
             _nitesha("Toyota Innova", 2400, "2,700", 200, 7, "10,000"),
             _nitesha("Toyota Rumion, 7 seats", 2500, "2,700", 200, 7, "10,000"),
             _nitesha("BMW 520 D", 10000, "12,000", 150, 30, "40,000"),
         ]),
    dict(id="ride-sk-cars", kind="vehicle", name="SK Cars", area="Nagercoil",
         address="53, South Street, Chemponkarai Junction, Nagercoil 629501", phone="9944669009", hours=ALWAYS,
         website="https://www.skcarsnagercoil.com/", prices_from=READ_ON, about="Self-drive cars by the day, week or month.",
         services=[
             _car("Maruti Swift", 1500, "5 seats."), _car("Maruti Baleno", 2000, "5 seats."),
             _car("Swift Dzire", 2000, "5 seats."), _car("Hyundai i20", 2000, "5 seats."),
             _car("Honda City", 2000, "5 seats."), _car("Toyota Innova", 2500, "7 seats."),
             _car("Toyota Innova Crysta", 3500, "7 seats."), _car("Mahindra Thar", 4000),
         ]),
    dict(id="ride-aara", kind="vehicle", name="AARA Cars", area="Nagercoil", address="Nagercoil", phone="9363731008",
         website="https://www.aararentacar.com/", prices_from=READ_ON, about="Self-drive cars, manual and automatic.",
         services=[
             _car("Hatchback", 1500, "Starting price."), _car("Sedan", 1800, "Starting price."),
             _car("Crossover or SUV", 2000, "Starting price."), _car("7-seat SUV", 3000, "Starting price."),
         ]),
    dict(id="ride-mercury", kind="vehicle", name="Mercury Cars", area="Nagercoil",
         address="14/4/1, Brindavan Nagar, 2nd Street, Vallankumaranvilai, Nagercoil", phone="9698699929",
         website="https://www.mercurygroups.com/car.html", prices_from=READ_ON, about="Self-drive cars.",
         services=[
             _car("Maruti Swift", 2000), _car("Maruti Baleno", 2300), _car("Swift Dzire", 2300),
             _car("Hyundai i20", 2300), _car("Hyundai Verna", 2500), _car("Honda City", 2500),
             _car("Mahindra Scorpio", 2500), _car("Toyota Innova", 3000), _car("Mahindra XUV500", 3000),
             _car("BMW", 18000),
         ]),
    dict(id="ride-kumari-self-drive", kind="vehicle", name="Kumari Self Drive", area="Nagercoil",
         address="MS Road, near CSI School, Vettornimadam, Nagercoil", phone="9626066661", hours=ALWAYS,
         website="https://kumariselfdrive.in/", about="Self-drive cars and bikes."),
]
