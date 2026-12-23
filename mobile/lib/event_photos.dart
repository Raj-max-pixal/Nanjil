import 'city_prefs.dart';
import 'photo_data.dart';

/// A freely licensed photo with what it really shows, and when.
class FestivalPhoto {
  final Photo photo;
  final String _en, _ta;

  /// True for the festival itself, false for the place it is held.
  final bool festival;
  const FestivalPhoto(this.photo, this._en, this._ta, {this.festival = true});
  String get caption => tr(_en, _ta);
}

const _suchindram = [
  FestivalPhoto(
      OwnPhoto('suchindram-car-2026', 1397),
      'The temple car on the morning of 23 December 2026',
      '23 டிசம்பர் 2026 காலை, தேர்'),
  FestivalPhoto(
      Photo('1/18/Suchindrum_sapthavarnam.jpg', 3611, 'Balurbala', 'CC BY-SA 4.0'),
      'Sapthavarnam during the car festival, December 2020',
      'தேர்த் திருவிழா சப்தாவர்ணம், டிசம்பர் 2020'),
  FestivalPhoto(
      Photo('c/c2/Suchindram_Thanumalayan_Temple_2014_%2830%29.jpg', 4000, 'Vinayaraj', 'CC BY-SA 4.0'),
      'The temple, 2014', 'கோயில், 2014',
      festival: false),
];
const _bathing = [
  FestivalPhoto(
      Photo('9/9e/Pilgrims_Taking_Holy_Dip_at_Kanyakumari.JPG', 2816, 'Infocaster', 'CC BY-SA 3.0'),
      'Pilgrims bathing in the sea at Kanyakumari, 2007',
      'கன்னியாகுமரி கடலில் புனித நீராடல், 2007'),
];
const _ransom = [
  FestivalPhoto(
      Photo('8/88/Our_Lady_Ransom_Church_from_Jetty.jpg', 4571, 'Kondephy', 'CC BY-SA 4.0'),
      'Our Lady of Ransom Church, Kanyakumari', 'அலங்கார உபகார மாதா தேவாலயம், கன்னியாகுமரி',
      festival: false),
];

/// By festival, without the year.
const festivalPhotos = <String, List<FestivalPhoto>>{
  'suchindram-margazhi': _suchindram,
  'suchindram-car': _suchindram,
  'thai-amavasai': _bathing,
  'aadi-amavasai': _bathing,
  'christmas': _ransom,
  'easter': _ransom,
  'pongal': [
    FestivalPhoto(
        Photo('9/9b/Pongal_Festival.jpg', 4000, 'Hishampgm', 'CC BY-SA 4.0'),
        'Pongal in Tamil Nadu, January 2024', 'தமிழ்நாட்டில் பொங்கல், ஜனவரி 2024'),
    FestivalPhoto(
        Photo('4/4a/Pongal_or_Pongali_being_cooked_in_Salem%2C_Tamil_Nadu%2C_India.jpg', 2000, 'Matthew T Rader', 'CC BY-SA 4.0'),
        'Pongal being cooked in Salem, January 2010', 'சேலத்தில் பொங்கல் வைத்தல், ஜனவரி 2010'),
  ],
  'nagaraja-car': [
    FestivalPhoto(
        Photo('b/be/Nagaraja_temple%2C_Nagercoil%2C_Tamil_Nadu_India_-_2.jpg', 4000, 'A.S. Thanumaleayan', 'CC0'),
        'Nagaraja Temple, 2021', 'நாகராஜா கோயில், 2021',
        festival: false),
  ],
  'ayya-vaikundar': [
    FestivalPhoto(
        Photo('1/19/Avatara_oorvalam.jpg', 350, 'Paul Raj', 'CC BY-SA 3.0'),
        'The Masi procession from Nagercoil to Swamithoppe, shared in 2006',
        'நாகர்கோவில் – சுவாமித்தோப்பு மாசி ஊர்வலம், 2006-இல் பகிரப்பட்டது'),
  ],
  'vivekananda-day': [
    FestivalPhoto(
        Photo('5/53/Rock_memorial_of_Vivekananda.jpg', 4092, 'Shivani', 'CC BY-SA 4.0'),
        'Vivekananda Rock Memorial', 'விவேகானந்தர் பாறை',
        festival: false),
  ],
  'gandhi-jayanthi': [
    FestivalPhoto(
        Photo('6/64/GandhiMandapam_Kanyakumari.jpg', 4437, 'Arunpnair 787', 'CC BY-SA 4.0'),
        'Gandhi Memorial, Kanyakumari', 'காந்தி மண்டபம், கன்னியாகுமரி',
        festival: false),
  ],
  'kottar-xavier': [
    FestivalPhoto(
        Photo('a/a2/St._Xavier%27s_Church%2C_Kottar.JPG', 2501, 'Infocaster', 'CC BY-SA 3.0'),
        'St Francis Xavier Cathedral, Kottar, 2007', 'புனித சவேரியார் பேராலயம், கோட்டாறு, 2007',
        festival: false),
  ],
  'karthigai-deepam': [
    FestivalPhoto(
        Photo('7/7c/Karthigai_Deepam_Celebration_at_Thiru_Nizhal_Thangal_10.JPG', 1100, 'Thirumurugan', 'CC BY-SA 3.0'),
        'Karthigai Deepam at Attoor, November 2013', 'ஆற்றூரில் திருக்கார்த்திகை, நவம்பர் 2013'),
  ],
};
