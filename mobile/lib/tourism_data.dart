// Generated from OpenStreetMap coordinates. Popular and hidden are editorial picks.
class TourSpot {
  final String id, name, type, kind, area, blurb;
  final double lat, lng;
  const TourSpot(this.id, this.name, this.type, this.kind, this.area, this.lat, this.lng, this.blurb);
  bool get hidden => type == 'hidden';
}

const tourSpots = [
  TourSpot('vivekananda-rock', 'Vivekananda Rock Memorial', 'popular', 'Memorial', 'Kanyakumari', 8.0783, 77.555, 'Rock memorial for Swami Vivekananda on an island just off the shore. Reached by ferry.'),
  TourSpot('thiruvalluvar-statue', 'Thiruvalluvar Statue', 'popular', 'Landmark', 'Kanyakumari', 8.0777, 77.554, 'Tall stone statue of the Tamil poet Thiruvalluvar on the island next to the rock memorial.'),
  TourSpot('gandhi-mandapam', 'Gandhi Mandapam', 'popular', 'Memorial', 'Kanyakumari', 8.0788, 77.55, 'Memorial where the ashes of Mahatma Gandhi were kept before they were immersed.'),
  TourSpot('sunrise-point', 'Sunrise Point', 'popular', 'Viewpoint', 'Kanyakumari', 8.0794, 77.5513, 'The scenic spot on Kanyakumari Beach where people gather for the sunrise.'),
  TourSpot('tsunami-memorial', 'Tsunami Memorial', 'popular', 'Memorial', 'Kanyakumari', 8.0787, 77.551, 'Memorial on the beach road remembering the 2004 tsunami.'),
  TourSpot('kanyakumari-lighthouse', 'Kanyakumari Lighthouse', 'popular', 'Landmark', 'Kanyakumari', 8.0814, 77.547, 'Lighthouse close to the shore on Light House Main Road.'),
  TourSpot('our-lady-of-ransom', 'Shrine of Our Lady of Ransom', 'popular', 'Church', 'Kanyakumari', 8.0855, 77.5525, 'Seaside church in Kanyakumari, easy to spot with its tall spire.'),
  TourSpot('wax-museum', 'Mayapuri Wax Museum', 'popular', 'Museum', 'Kanyakumari', 8.0876, 77.5489, 'Wax museum on the main road in Kanyakumari.'),
  TourSpot('kanyakumari-beach', 'Kanyakumari Beach', 'popular', 'Beach', 'Kanyakumari', 8.0792, 77.5425, 'Beach at the southern tip, where three seas meet.'),
  TourSpot('padmanabhapuram-palace', 'Padmanabhapuram Palace', 'popular', 'Heritage', 'Thuckalay', 8.2507, 77.3271, 'Historic wooden palace complex near Thuckalay, one of the best heritage sites in the district.'),
  TourSpot('suchindram-temple', 'Thanumalayan Temple, Suchindram', 'popular', 'Temple', 'Suchindram', 8.1548, 77.4653, 'Temple that enshrines Shiva, Vishnu and Brahma together.'),
  TourSpot('nagaraja-temple', 'Nagaraja Temple', 'popular', 'Temple', 'Nagercoil', 8.1869, 77.4331, 'Temple for the serpent deity Nagaraja, the one that gives Nagercoil its name.'),
  TourSpot('vattakottai-fort', 'Vattakottai Fort', 'popular', 'Fort', 'Vattakottai', 8.1258, 77.565, 'Circular seaside fort with sea views.'),
  TourSpot('udayagiri-fort', 'Udayagiri Fort', 'popular', 'Fort', 'Puligramam', 8.2414, 77.3382, 'Historic fort near Puligramam, close to Padmanabhapuram.'),
  TourSpot('thirparappu-falls', 'Thirparappu Waterfalls', 'popular', 'Waterfall', 'Thirparappu', 8.3913, 77.2594, 'Waterfalls with a pool and an old Shiva temple close by. Best after the rains.'),
  TourSpot('pechiparai-dam', 'Pechiparai Dam', 'popular', 'Dam', 'Pechiparai', 8.4515, 77.3081, 'Dam built between 1897 and 1906, set among forested hills.'),
  TourSpot('muttom-point', 'Muttom Point and Lighthouse', 'popular', 'Beach', 'Muttom', 8.1244, 77.3167, 'Rocky west-coast beach with a lighthouse, about 16 km from Nagercoil.'),
  TourSpot('kumarakoil', 'Kumarakoil Murugan Temple', 'popular', 'Temple', 'Kumarakoil', 8.2434, 77.3501, 'Murugan temple at Kumarakoil, near Thuckalay.'),
  TourSpot('rasthakaadu-beach', 'Rasthakaadu Beach', 'hidden', 'Beach', 'Anjugramam', 8.1367, 77.5773, 'Quiet beach near Anjugramam that most visitors skip.'),
  TourSpot('sanguthurai-beach', 'Sanguthurai Beach', 'hidden', 'Beach', 'Rajakkamangalam', 8.1007, 77.4223, 'Peaceful beach near Rajakkamangalam, good for a calm evening.'),
  TourSpot('maruthwamalai', 'Maruthwamalai', 'hidden', 'Hill', 'Mantharamputhur', 8.1343, 77.51, 'Hill linked in legend to the Ramayana and known for medicinal plants. A short climb with wide views.'),
  TourSpot('manakudy-estuary', 'Manakudy Estuary', 'hidden', 'Nature', 'Manakudy', 8.089, 77.4903, 'Village where the river meets the sea, quiet and good for birdwatching.'),
  TourSpot('colachel', 'Colachel Beach and Port', 'hidden', 'Beach', 'Colachel', 8.1753, 77.2519, 'Old port town with a calm beach on the west coast.'),
  TourSpot('thengapattinam', 'Thengapattinam Beach', 'hidden', 'Beach', 'Thengapattinam', 8.2387, 77.1731, 'Less-explored sandy beach fringed by coconut groves.'),
  TourSpot('eraniel-palace', 'Eraniel Palace', 'hidden', 'Heritage', 'Thuckalay', 8.2078, 77.3178, 'Old palace near Thuckalay, far fewer visitors than Padmanabhapuram.'),
  TourSpot('perunchani-dam', 'Perunchani Dam', 'hidden', 'Dam', 'Thiruvattar', 8.3644, 77.3577, 'Dam with a picnic area, surrounded by rubber and forest.'),
  TourSpot('kalikesam', 'Kalikesam', 'hidden', 'Nature', 'Thiruvattar', 8.4091, 77.3911, 'Forest area where land and water ecosystems meet.'),
  TourSpot('keeriparai', 'Keeriparai', 'hidden', 'Hill', 'Thovalai', 8.3973, 77.412, 'Hill hamlet in the Western Ghats foothills, cool and green.'),
  TourSpot('chittar-dam', 'Chittar Dam', 'hidden', 'Dam', 'Vilavancode', 8.4354, 77.2859, 'Earthen dam in the hills, a quiet drive away from the crowds.'),
  TourSpot('kodayar-dam', 'Upper Kodayar Dam', 'hidden', 'Dam', 'Thiruvattar', 8.5219, 77.3595, 'Remote dam deep in the Western Ghats forest. Plan a full day.'),
];
