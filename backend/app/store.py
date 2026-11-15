from datetime import UTC, datetime, timedelta
from uuid import uuid4
from .schemas import Author, Badge, Complaint, ComplaintCreate, ComplaintStatus, Place, Post, Provider

now = datetime.now(UTC)
authors = {
    "collector": Author(id="u-official", name="Kanyakumari District Updates", username="kk_updates", badge=Badge.official, locality="Kanyakumari"),
    "maria": Author(id="u-maria", name="Maria Selvi", username="maria_nagercoil", locality="Nagercoil"),
    "arun": Author(id="u-arun", name="Arun Kumar", username="arun_civic", badge=Badge.civic_reporter, locality="Suchindram"),
}

posts = [
    Post(id="p1", author=authors["collector"], category="Government Updates", body="Heavy rain is forecast this evening. Avoid low-lying roads and follow verified district advisories.", location="Kanyakumari District", likes=248, comments=31, created_at=now-timedelta(minutes=42), official_source="District Disaster Management"),
    Post(id="p2", author=authors["arun"], category="Public Issues", body="The damaged streetlight near the Suchindram bus stop has been reported. Reference NK-261113-0042.", location="Suchindram", likes=84, comments=12, created_at=now-timedelta(hours=2)),
    Post(id="p3", author=authors["maria"], category="Community", body="Sunrise walk at Muttom today. Please keep the beach clean and carry your waste back.", location="Muttom", likes=126, comments=18, created_at=now-timedelta(hours=4)),
]

complaints = [
    Complaint(id="c1", reference="NK-261112-0042", title="Streetlight not working", category="Streetlight", description="Two lights near the bus stop are not working.", locality="Suchindram", status=ComplaintStatus.assigned, acknowledgement="officially_acknowledged", department="Town Panchayat", created_at=now-timedelta(days=1), updated_at=now-timedelta(hours=3)),
    Complaint(id="c2", reference="NK-261111-0031", title="Garbage accumulation", category="Sanitation", description="Waste has not been collected beside the market.", locality="Nagercoil", status=ComplaintStatus.in_progress, acknowledgement="officially_acknowledged", department="Municipal Sanitation", created_at=now-timedelta(days=2), updated_at=now-timedelta(hours=8)),
    Complaint(id="c3", reference="NK-261110-0018", title="Pothole on school road", category="Road", description="Deep pothole is unsafe for two-wheelers.", locality="Vadasery", status=ComplaintStatus.awaiting_review, created_at=now-timedelta(days=3), updated_at=now-timedelta(days=3)),
]

providers = [
    Provider(id="s1", name="Johnson Electricals", category="Electrician", locality="Nagercoil", rating=4.9, jobs_completed=126, availability="Available today", starting_price=350),
    Provider(id="s2", name="Devi Home Care", category="Cleaning", locality="Vadasery", rating=4.8, jobs_completed=89, availability="Tomorrow", starting_price=600),
    Provider(id="s3", name="Kumari AC Services", category="AC repair", locality="Marthandam", rating=4.7, jobs_completed=211, availability="Available today", starting_price=450),
]

places = [
    Place(id="l1", name="Vivekananda Rock Memorial", category="Places", locality="Kanyakumari", summary="Iconic offshore memorial reached by ferry.", distance_km=19.2, open_now=True, rating=4.8, review_count=18400, price_range="₹20–₹50", latitude=8.0780, longitude=77.5551),
    Place(id="l2", name="Muttom Lighthouse", category="Places", locality="Muttom", summary="Clifftop lighthouse, quiet beach and coastal sunset views.", distance_km=16.8, open_now=True, rating=4.6, review_count=3200, price_range="Free", latitude=8.1235, longitude=77.3204),
    Place(id="l3", name="Thirparappu Falls", category="Places", locality="Thirparappu", summary="Waterfall, bathing area and riverside temple.", distance_km=42.5, open_now=True, rating=4.5, review_count=9700, price_range="₹10–₹30", latitude=8.3921, longitude=77.2594),
    Place(id="l4", name="Cape Road Bazaar", category="Shops", locality="Kanyakumari", summary="Shell crafts, souvenirs, snacks and coastal gifts.", open_now=True, rating=4.3, review_count=1800, price_range="₹50+", latitude=8.0851, longitude=77.5485),
    Place(id="l5", name="Nagercoil Handicrafts", category="Shops", locality="Nagercoil", summary="Palm-leaf products, textiles and traditional gifts.", open_now=True, rating=4.4, review_count=860, price_range="₹100+", latitude=8.1833, longitude=77.4119),
    Place(id="l6", name="Vadasery Market", category="Markets", locality="Nagercoil", summary="Fresh produce, flowers, spices and daily goods.", open_now=True, rating=4.2, review_count=2600, price_range="₹20+", latitude=8.1910, longitude=77.4180),
    Place(id="l7", name="Monday Market", category="Markets", locality="Thingal Nagar", summary="Weekly market for produce, clothing and street food.", open_now=False, rating=4.1, review_count=1200, price_range="₹20+", latitude=8.2041, longitude=77.3047),
    Place(id="l8", name="S.L.B. Government School", category="Schools", locality="Nagercoil", summary="Established government higher secondary school in central Nagercoil.", open_now=True, rating=4.3, review_count=420, price_range="Government", latitude=8.1786, longitude=77.4302),
    Place(id="l9", name="St. Joseph Convent School", category="Schools", locality="Nagercoil", summary="Well-known local school with academics and extracurricular activities.", open_now=True, rating=4.5, review_count=610, price_range="Contact school", latitude=8.1761, longitude=77.4210),
    Place(id="l10", name="Scott Christian College", category="Colleges", locality="Nagercoil", summary="Historic autonomous college offering arts, science and research programmes.", open_now=True, rating=4.5, review_count=2100, price_range="See courses", latitude=8.1809, longitude=77.4075),
    Place(id="l11", name="Pioneer Kumaraswamy College", category="Colleges", locality="Nagercoil", summary="Local higher-education campus with undergraduate programmes.", open_now=True, rating=4.2, review_count=740, price_range="See courses", latitude=8.2001, longitude=77.4298),
]

complaint_history: list[dict] = []

ALLOWED_TRANSITIONS = {
    ComplaintStatus.submitted: {ComplaintStatus.awaiting_review, ComplaintStatus.rejected, ComplaintStatus.duplicate},
    ComplaintStatus.awaiting_review: {ComplaintStatus.verified, ComplaintStatus.rejected, ComplaintStatus.duplicate, ComplaintStatus.awaiting_information},
    ComplaintStatus.verified: {ComplaintStatus.assigned},
    ComplaintStatus.assigned: {ComplaintStatus.in_progress, ComplaintStatus.awaiting_information},
    ComplaintStatus.in_progress: {ComplaintStatus.resolved, ComplaintStatus.awaiting_information},
    ComplaintStatus.resolved: {ComplaintStatus.closed, ComplaintStatus.reopened},
    ComplaintStatus.reopened: {ComplaintStatus.assigned, ComplaintStatus.in_progress},
    ComplaintStatus.awaiting_information: {ComplaintStatus.awaiting_review, ComplaintStatus.in_progress},
}


def create_complaint(payload: ComplaintCreate) -> Complaint:
    stamp = datetime.now(UTC)
    complaint = Complaint(
        id=str(uuid4()),
        reference=f"NK-{stamp:%y%m%d}-{len(complaints)+1:04d}",
        status=ComplaintStatus.submitted,
        created_at=stamp,
        updated_at=stamp,
        **payload.model_dump(exclude={"latitude", "longitude", "urgency"}),
    )
    complaints.insert(0, complaint)
    return complaint


def update_complaint_status(complaint_id: str, next_status: ComplaintStatus, actor_id: str, department: str | None, public_note: str | None) -> Complaint:
    complaint = next((item for item in complaints if item.id == complaint_id), None)
    if not complaint:
        raise KeyError("not_found")
    if next_status not in ALLOWED_TRANSITIONS.get(complaint.status, set()):
        raise ValueError("invalid_transition")
    previous = complaint.status
    complaint.status = next_status
    complaint.updated_at = datetime.now(UTC)
    if department is not None:
        complaint.department = department
    if next_status in {ComplaintStatus.assigned, ComplaintStatus.in_progress, ComplaintStatus.resolved, ComplaintStatus.closed}:
        complaint.acknowledgement = "officially_acknowledged"
    complaint_history.append({"complaint_id": complaint.id, "from": previous, "to": next_status, "actor_id": actor_id, "public_note": public_note, "created_at": complaint.updated_at})
    return complaint
