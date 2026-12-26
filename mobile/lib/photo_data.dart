/// Visitor photos from Wikimedia Commons, each under the licence shown.
class Photo {
  final String path, author, licence;
  final int width;
  const Photo(this.path, this.width, this.author, this.licence);

  String get _file => path.split('/').last;

  /// A resized copy. Wikimedia only serves fixed widths.
  String at(int w) => width > w
      ? 'https://thumb.wikimedia.org/wikipedia/commons/thumb/$path/${w}px-$_file'
      : full;
  String get full => 'https://upload.wikimedia.org/wikipedia/commons/$path';
  String get best => at(3840);
  bool get is4k => width >= 3840;
  String get page => 'https://commons.wikimedia.org/wiki/File:$_file';
  String get credit => '$author · $licence';
  String get source => 'Wikimedia Commons';
}

/// A photo taken for this app and kept on its own site.
class OwnPhoto extends Photo {
  const OwnPhoto(String name, int width) : super(name, width, 'Naanjil', '');
  static const _site =
      'https://namma-kumari-web-2kf8.onrender.com/festival/';
  @override
  String at(int w) => w <= 960 ? '$_site$path-960.jpg' : full;
  @override
  String get full => '$_site$path.jpg';
  @override
  String get page => full;
  @override
  String get credit => author;
  @override
  String get source => '';
}

/// The round pictures on the home page. Each stands for a whole section, not one shop.
const tilePhotos = <String, Photo>{
  'food': Photo('8/8a/A_Thali%2C_famous_South_Indian_meal_served_on_a_banana_leaf.jpg', 2592, 'Melanie M', 'CC BY 2.0'),
  'services': Photo('7/78/India_-_Varanasi_tailor_-_0619.jpg', 3021, 'Jorge Royan', 'CC BY-SA 3.0'),
  'problems': Photo('d/df/Pothole_in_the_street.jpg', 5616, 'State Farm', 'CC BY 2.0'),
  'shops': Photo('5/57/Vadasery_market.JPG', 4608, 'Meenkulambu', 'CC BY-SA 3.0'),
  'events': OwnPhoto('suchindram-car-2026', 1397),
  'travel': Photo('d/d9/Nagercoil_Junction_Railway_Station.JPG', 3648, 'Kkdrua', 'CC BY-SA 3.0'),
};

/// Free-licence photos of listed shops, markets, hospitals and colleges, by listing id.
/// Each was looked at and shows that very place. A visitor's own photo comes first.
const listedPhotos = <String, Photo>{
  'shop-vadasery-market': Photo('5/57/Vadasery_market.JPG', 4608, 'Meenkulambu', 'CC BY-SA 3.0'),
  'shop-hospital-gmch': Photo('e/e3/KGMC-kanyakumari_govt_medical_college.jpg', 720, 'Dr.mano06', 'CC0'),
  'edu-kgmc': Photo('e/e3/KGMC-kanyakumari_govt_medical_college.jpg', 720, 'Dr.mano06', 'CC0'),
  'shop-hospital-alba': Photo('a/ae/Hospital_in_Marthandam.jpg', 3072, 'Manukrishnan80', 'CC BY-SA 4.0'),
  'shop-hospital-william-children': Photo('e/e8/Children_hospital_in_Marthandam.jpg', 4030, 'Manukrishnan80', 'CC BY-SA 4.0'),
  'shop-hospital-mookambika': Photo('d/d2/Sree_Mookambika_Medical_college_Hospital_in_Kulasekharam.jpg', 4077, 'Manukrishnan80', 'CC BY-SA 4.0'),
  'shop-jewellery-jos-alukkas': Photo('d/d6/Jos_Alukkas_jewellery%2C_marthadam%2C_kanyakumari_District%2C_tamilnadu..jpg', 3072, 'Sujithshivam511', 'CC BY-SA 4.0'),
  'edu-macet': Photo('c/c9/Marthandam_College_of_Engineering_and_Technology%2C_Kuttakuzhi%2C_Marthandam%2C_Tamil_Nadu%2C_India_%282011%29.jpg', 3573, 'Iamgoodguy', 'CC BY-SA 3.0'),
  'edu-noorul': Photo('b/b4/University_Office.jpg', 625, 'Vijairaj123', 'CC BY-SA 3.0'),
  'edu-stjudes': Photo('8/8d/St_Judes_College_Entrance_Thoothoor_Mar24_A7C_10084.jpg', 5169, 'Timothy A. Gonsalves', 'CC BY-SA 4.0'),
  'edu-ponjesly': Photo('f/f9/Ponjesly.jpg', 3218, 'Samemohamed', 'CC BY-SA 3.0'),
  'edu-kk-20': Photo('c/c5/Ruben_matriculation_school%2C_colleges%2C_teacher_training_institutes.jpg', 2304, 'Sujithshivam511', 'CC BY-SA 4.0'),
  'edu-kk-335': Photo('f/f8/St.thomas_High_School_Netta%2C_kanyakumari_District_Tamilnadu.jpg', 3072, 'Sujithshivam511', 'CC BY-SA 4.0'),
};

const spotPhotos = <String, List<Photo>>{
  'eraniel-palace': [
    Photo('0/0b/Eraniel_palace_view_from_the_entrance.jpg', 5184, 'Signalarun', 'CC BY-SA 4.0'),
    Photo('7/78/Inside_eraniel_palace.jpg', 4000, 'Asok MK Kerala', 'CC BY-SA 4.0'),
  ],
  'kanyakumari-lighthouse': [
    Photo('1/1f/Light_House_Kanyakumari_2.jpg', 1600, 'PP Yoonus', 'CC BY-SA 3.0'),
  ],
  'tsunami-memorial': [
    Photo('9/91/Tsunami_Memorial_Park.jpg', 4160, 'gayathri g a', 'CC BY-SA 4.0'),
    Photo('5/50/View_from_Tsunami_park.jpg', 4160, 'gayathri g a', 'CC BY-SA 4.0'),
  ],
  'manakudy-estuary': [
    Photo('f/fa/Manakudy_Lake.jpg', 4425, 'Kondephy', 'CC BY-SA 4.0'),
  ],
  'keeriparai': [
    Photo('2/21/Keeriparai_-_View_of_Hills.JPG', 2816, 'Infocaster', 'CC BY-SA 3.0'),
    Photo('5/59/Keeriparai_-_Vattaparai_falls.JPG', 2428, 'Infocaster', 'CC BY-SA 3.0'),
    Photo('0/04/Keeriparai_-_Forest_Stream.JPG', 2816, 'Infocaster', 'CC BY-SA 3.0'),
  ],
  'maruthwamalai': [
    Photo('f/ff/Maruthuvamalai.JPG', 3072, 'V.B.Manikandan', 'Public domain'),
    Photo('f/fa/Maruthuvazhmalai_Hill%2C_Kanyakumari_District.JPG', 2816, 'Infocaster', 'CC BY-SA 3.0'),
  ],
  'udayagiri-fort': [
    Photo('f/f5/Udayagiri_Fort_De_Lennoy_tomb-Kanyakumari-Tamil_Nadu-IMG_0489.jpg', 5184, 'Adsamarnalkar', 'CC BY-SA 4.0'),
    Photo('c/c0/Udayagiri_Fort_De_Lennoy_tomb-Kanyakumari-Tamil_Nadu-IMG_0495.jpg', 5184, 'Adsamarnalkar', 'CC BY-SA 4.0'),
  ],
  'vivekananda-rock': [
    Photo('5/53/Rock_memorial_of_Vivekananda.jpg', 4092, 'Shivani', 'CC BY-SA 4.0'),
    Photo('c/c4/Vivekananda_Rock_Memorial_Entrance.jpg', 5152, 'Prabhup25', 'CC BY-SA 4.0'),
    Photo('b/b8/Vivekananda_Rock_Memorial%2C_Kanyakumari%2C_India_2.jpg', 3935, 'Mr. Debapriya Hore', 'CC BY-SA 4.0'),
  ],
  'sunrise-point': [
    Photo('f/f8/Breathtaking_view_of_sunrise_at_Kanyakumari.jpg', 4032, 'Wise Droid', 'CC BY-SA 4.0'),
    Photo('9/9c/Sunrise_at_kanyakumari_beach.jpg', 4624, 'KaviyaNiranjan015', 'CC BY 4.0'),
    Photo('8/8e/Panoramic_view_of_sunrise_at_Kanyakumari.jpg', 8458, 'Wise Droid', 'CC BY-SA 4.0'),
    Photo('4/44/Beautiful_Sunrise_view.jpg', 4608, 'Elavarasi Srinivasan', 'CC BY-SA 4.0'),
  ],
  'kodayar-dam': [
    Photo('0/08/Upper_kothaiyar_dam-2-tirunelveli-India.jpg', 4608, 'Yercaud-elango', 'CC BY-SA 4.0'),
    Photo('6/6e/Upper_kothaiyar_dam-4-tirunelveli-India.jpg', 4608, 'Yercaud-elango', 'CC BY-SA 4.0'),
  ],
  'mathur-aqueduct': [
    Photo('2/2a/Mathur_Hanging_Trough.jpg', 5753, 'GopalKannan22', 'CC BY-SA 4.0'),
    Photo('c/cf/Mathur_aqueduct.jpg', 4608, 'Hellowikidoc', 'CC BY-SA 4.0'),
    Photo('6/68/Mathoor_Hanging_Aqueduct%2C_Kannyakumari.jpg', 4000, 'Selva Priamka M', 'CC BY-SA 4.0'),
    Photo('6/66/View_from_Mathur_Aqueduct.jpg', 4608, 'Hellowikidoc', 'CC BY-SA 4.0'),
  ],
  'pechiparai-dam': [
    Photo('5/5e/PECHIPARAI_RESERVOIR.jpg', 5400, 'Mamichaelraj', 'CC BY-SA 4.0'),
    Photo('4/41/Pechiparai_reservoir_Hills.jpg', 4440, 'Arunpnair 787', 'CC BY-SA 4.0'),
  ],
  'muttom-point': [
    Photo('4/43/Kanyakumari4.JPG', 4000, 'Balaji191091', 'CC BY-SA 3.0'),
    Photo('f/f0/Muttam_Sunset_Point.jpg', 4320, 'AishwaryaGovindarajan', 'CC BY-SA 4.0'),
    Photo('a/a5/Kanyakumari7.JPG', 4000, 'Balaji191091', 'CC BY-SA 3.0'),
  ],
  'kanyakumari-beach': [
    Photo('e/e1/Kanyakumari_View_Point.jpg', 4048, 'Yashwanthpyadav', 'CC BY-SA 4.0'),
    Photo('5/52/Kanyakumari_beach_2020.jpg', 4096, 'Casual clicks', 'CC0'),
    Photo('a/ac/Sunrise_at_Kanyakumari_beach_02.jpg', 3264, 'Navaneeth Krishnan S', 'CC BY-SA 4.0'),
    Photo('c/c0/Kanyakumari_IMG_20190320_175551.jpg', 4640, 'Mujeebcpy', 'CC BY-SA 4.0'),
  ],
  'thiruvalluvar-statue': [
    Photo('1/13/Thiruvalluvar_Statue%2C_Kanyakumari_2014_%284%29.jpg', 4000, 'Vinayaraj', 'CC BY-SA 4.0'),
    Photo('0/03/Indian_Temple_at_dusk_Thiruvalluvar_Statue.jpg', 6016, 'PKharote', 'CC BY-SA 4.0'),
    Photo('f/f4/Thiruvalluvar_Statue%2C_Kanyakumari_2014_%289%29.jpg', 4000, 'Vinayaraj', 'CC BY-SA 4.0'),
  ],
  'colachel': [
    Photo('4/47/Boat_Parking.jpg', 5312, 'Edwin Singh', 'CC BY-SA 4.0'),
    Photo('8/8e/Arabian_sea_at_colachel_-_panoramio.jpg', 3070, 'Suresh Babunair', 'CC BY 3.0'),
    Photo('7/77/Cholachel_Sea.jpg', 5312, 'Edwin Singh', 'CC BY-SA 4.0'),
  ],
  'gandhi-mandapam': [
    Photo('6/64/GandhiMandapam_Kanyakumari.jpg', 4437, 'Arunpnair 787', 'CC BY-SA 4.0'),
    Photo('3/3a/Gandhi_Mandapam%2C_Kanyakumari.jpg', 3200, 'SUDEEP PRAMANIK', 'CC BY-SA 4.0'),
    Photo('8/8b/Mahatma_Gandhi_Mandapam_-Kanyakumari_-Tamil_Nadu_-20190120_160701.jpg', 4032, 'Schüler1000', 'CC BY-SA 4.0'),
  ],
  'kalikesam': [
    Photo('7/72/Kalikesam_Waterfalls.jpg', 4608, 'Hellowikidoc', 'CC BY-SA 4.0'),
    Photo('f/fb/Vazhathuvayal_%2C_Kalikesam.jpg', 4096, 'Manukrishnan80', 'CC BY-SA 4.0'),
  ],
  'perunchani-dam': [
    Photo('7/7c/Perunchani_Dam_%2C_Manalodai_%2862067%29.jpg', 4096, 'Manukrishnan80', 'CC BY-SA 4.0'),
  ],
  'our-lady-of-ransom': [
    Photo('8/88/Our_Lady_Ransom_Church_from_Jetty.jpg', 4571, 'Kondephy', 'CC BY-SA 4.0'),
    Photo('8/8c/Our_Lady_of_Ransom_Church_in_Kanyakumari.jpg', 3156, 'Nikhilb239', 'CC BY-SA 4.0'),
    Photo('b/ba/Kanyakumari_Church_1.JPG', 3264, 'Julian Nyča', 'CC BY 3.0'),
  ],
  'thirparappu-falls': [
    Photo('b/ba/Thirparappu_Waterfalls_in_2023.jpg', 4160, 'Mythilinadaraj', 'CC BY-SA 4.0'),
    Photo('8/8e/Thirparappu_Waterfalls_01.jpg', 3264, 'Naagesh2509', 'CC BY-SA 4.0'),
    Photo('a/a2/Tirparappu_falls.jpg', 4160, 'Tamilarasi chinnaraj', 'CC BY 4.0'),
  ],
  'nagaraja-temple': [
    Photo('8/8c/Krishna_and_Nagaraja_shrines%2C_Nagaraja_temple%2C_Nagercoil%2C_Tamil_Nadu_India_-_7.jpg', 4000, 'A.S. Thanumaleayan', 'CC0'),
    Photo('b/be/Nagaraja_temple%2C_Nagercoil%2C_Tamil_Nadu_India_-_2.jpg', 4000, 'A.S. Thanumaleayan', 'CC0'),
    Photo('e/e6/Walkway_and_grounds%2C_Nagaraja_temple%2C_Nagercoil%2C_Tamil_Nadu_India_-_1.jpg', 4000, 'A.S. Thanumaleayan', 'CC0'),
  ],
  'padmanabhapuram-palace': [
    Photo('9/95/Padmanabhapuram_Clock_Tower.jpg', 5198, 'Shishirdasika', 'CC BY-SA 4.0'),
    Photo('5/50/Forecourt_Padmanabhapuram_Palace_Mar24_A7C_10099.jpg', 5863, 'Timothy A. Gonsalves', 'CC BY-SA 4.0'),
    Photo('b/b0/Wide_Uppirikka_Malika_Padmanabhapuram_Palace_Mar24_A7C_10158.jpg', 5414, 'Timothy A. Gonsalves', 'CC BY-SA 4.0'),
    Photo('b/b1/Homappura_Padmanabhapuram_Palace_Mar24_A7C_10120.jpg', 6000, 'Timothy A. Gonsalves', 'CC BY-SA 4.0'),
  ],
  'suchindram-temple': [
    Photo('c/c2/Suchindram_Thanumalayan_Temple_2014_%2830%29.jpg', 4000, 'Vinayaraj', 'CC BY-SA 4.0'),
    Photo('2/28/Suchindram_Thanumalayan_Temple_2014_%2824%29.jpg', 4000, 'Vinayaraj', 'CC BY-SA 4.0'),
    Photo('f/f6/Suchindram_Thanumalayan_Temple_2014_%288%29.jpg', 4000, 'Vinayaraj', 'CC BY-SA 4.0'),
  ],
  'vattakottai-fort': [
    Photo('c/c3/Vattakottai_Fort_kanyakumari_02.jpg', 3264, 'Rohith1729', 'CC BY-SA 3.0'),
    Photo('e/e5/Vattakottai_Fort_kanyakumari_06.jpg', 3264, 'Rohith1729', 'CC BY-SA 3.0'),
    Photo('d/dd/Vattakottai_Fort_Uploaded_By_Debpratim_De.JPG', 4000, 'Devasyapratimah', 'CC BY-SA 3.0'),
    Photo('5/58/Vattakottai_Fort_Inside.jpg', 5152, 'Prabhup25', 'CC BY-SA 4.0'),
  ],
  'chitharal': [
    Photo('9/9f/Chitharal_Jain_Temple_or_Chitharal_Malai_Kovil_%2873486%29.jpg', 4000, 'Athulvis', 'CC BY-SA 4.0'),
    Photo('0/03/Chitharal_Jain_Temple_or_Chitharal_Malai_Kovil_%2840360%29.jpg', 4000, 'Athulvis', 'CC BY-SA 4.0'),
    Photo('8/80/Chitharal_jain_temple1.jpg', 3648, 'Karthi.dr', 'CC BY-SA 3.0'),
  ],
};
