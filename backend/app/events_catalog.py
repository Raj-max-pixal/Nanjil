"""Festivals and holidays with a known date, checked on 23 December 2026.

``basis`` says how sure a date is: "official" is a government notice, "news" a
newspaper report of the programme, "calendar" the Tamil or church calendar, and
"expected" the usual pattern when the organiser has not announced it yet.
"""

from datetime import date

GAZETTE = "https://www.stationeryprinting.tn.gov.in/extraordinary/2026/437_Ex_II_1_2026.pdf"
CALENDAR = "https://www.tamildailycalendar.com/tamil_festival_dates.php?Year=2027"
CAR = "https://tamil.news18.com/spiritual/suchindrum-thanumalayan-temple-margazhi-festival-begins-with-flag-hoisting-bvm-mkn-local18-ws-b-2275790.html"
LOCAL = "https://www.newsit.live/news/kanyakumari-gets-local-holiday-on-december-23-24-6b17e9aa8ec2d2a17f20fd96"


def _event(slug: str, day: str, title: str, title_ta: str, kind: str, basis: str, source: str, place: str = "", town: str = "Whole district",
           summary: str = "", summary_ta: str = "", end: str | None = None, time: str = "", holiday: str = "") -> dict:
    start = date.fromisoformat(day)
    return dict(id=f"{slug}-{start.year}", title=title, title_ta=title_ta, kind=kind, basis=basis, link=source, place=place, town=town,
                summary=summary, summary_ta=summary_ta, day=start, end_day=date.fromisoformat(end) if end else start, time=time, holiday=holiday)


def _holiday(slug: str, day: str, title: str, title_ta: str, kind: str = "public", **more: str) -> dict:
    return _event(slug, day, title, title_ta, kind, "official", GAZETTE, holiday="state", **more)


EVENTS: list[dict] = [
    _event("suchindram-margazhi", "2026-12-15", "Suchindram Margazhi festival", "சுசீந்திரம் மார்கழி பெருந்திருவிழா", "temple", "news", CAR,
           "Thanumalayan Temple", "Suchindram", "Ten days of processions, music and dance at the Thanumalayan Temple.",
           "தாணுமாலயன் கோயிலில் பத்து நாட்கள் வாகன பவனி, இசை, நடனம்.", end="2026-12-24"),
    _event("suchindram-car", "2026-12-23", "Suchindram car festival", "சுசீந்திரம் தேரோட்டம்", "temple", "news", CAR,
           "Thanumalayan Temple", "Suchindram", "The temple cars are pulled through the streets from 8 am. Sapthavarnam follows at midnight. Expect crowds and road changes.",
           "காலை 8 மணிக்குத் தேரோட்டம், நள்ளிரவில் சப்தாவர்ணம். கூட்டமும் போக்குவரத்து மாற்றமும் இருக்கும்.", time="08:00", holiday="local"),
    _event("peer-mohamed", "2026-12-24", "Peer Mohamed Oliyullah annual festival", "ஞானமாமேதை ஷெய்கு பீர் முகமது ஒலியுல்லா ஆண்டு விழா", "mosque", "news", LOCAL,
           "Peer Mohamed Oliyullah Dargah", "Thuckalay", "Annual festival of the Tamil poet and Sufi teacher. People of every faith visit.",
           "தமிழ்க் கவிஞரும் சூஃபி ஞானியுமானவரின் ஆண்டு விழா. அனைத்து மதத்தினரும் வருவர்.", holiday="local"),
    _event("christmas", "2026-12-25", "Christmas", "கிறிஸ்துமஸ்", "church", "calendar", "https://en.wikipedia.org/wiki/Christmas",
           "Churches across the district", summary="Midnight and morning services in churches across the district.",
           summary_ta="மாவட்டம் முழுவதும் தேவாலயங்களில் நள்ளிரவு, காலை ஆராதனை.", holiday="state"),
    _holiday("new-year", "2027-01-01", "New Year's Day", "ஆங்கிலப் புத்தாண்டு"),
    _event("vivekananda-day", "2027-01-12", "Swami Vivekananda's birthday, National Youth Day", "சுவாமி விவேகானந்தர் பிறந்தநாள், தேசிய இளைஞர் நாள்", "culture",
           "calendar", "https://en.wikipedia.org/wiki/National_Youth_Day_(India)", "Vivekananda Rock Memorial", "Kanyakumari"),
    _holiday("pongal", "2027-01-15", "Pongal", "பொங்கல்", summary="Harvest festival. Thiruvalluvar Day and Uzhavar Thirunal follow, so 15 to 17 January are all holidays.",
             summary_ta="அறுவடைத் திருநாள். திருவள்ளுவர் தினம், உழவர் திருநாள் உட்பட ஜனவரி 15 முதல் 17 வரை விடுமுறை.", end="2027-01-17"),
    _holiday("thai-poosam", "2027-01-22", "Thai Poosam", "தைப்பூசம்", "temple", place="Murugan temples"),
    _event("nagaraja-car", "2027-01-22", "Nagaraja Temple Thai car festival", "நாகராஜா கோயில் தைத் தேரோட்டம்", "temple", "expected",
           "https://temple.dinamalar.com/en/new_en.php?id=634", "Nagaraja Temple", "Nagercoil",
           "The ten-day Thai festival usually has its car festival on Thai Poosam. The temple has not announced this year's programme yet.",
           "பத்து நாள் தைத் திருவிழாவில் தேரோட்டம் வழக்கமாகத் தைப்பூசத்தன்று நடக்கும். இவ்வாண்டு நிகழ்ச்சி இன்னும் அறிவிக்கப்படவில்லை."),
    _holiday("republic-day", "2027-01-26", "Republic Day", "குடியரசு தினம்"),
    _event("thai-amavasai", "2027-02-06", "Thai Amavasai", "தை அமாவாசை", "temple", "calendar", CALENDAR, "Triveni Sangamam", "Kanyakumari",
           "Families bathe in the sea and pray for their ancestors. The shore is crowded from before sunrise.",
           "முன்னோர்களுக்குத் தர்ப்பணம், கடலில் புனித நீராடல். விடியும் முன்பே கூட்டம் இருக்கும்."),
    _event("mandaikadu-kodai", "2027-02-28", "Mandaikadu Masi Kodai festival", "மண்டைக்காடு மாசிக் கொடை விழா", "temple", "expected",
           "https://www.hindu-blog.com/2014/05/mandaikadu-kodai-2015-mandaikadu-temple.html", "Bhagavathi Amman Temple", "Mandaikadu",
           "Ten days, with the main Kodai on the last Tuesday of Masi, 9 March. Wait for the temple's notice before you book travel.",
           "பத்து நாள் விழா; மாசி கடைசி செவ்வாய், மார்ச் 9 அன்று முக்கியக் கொடை. பயணத்துக்கு முன் கோயில் அறிவிப்பைப் பார்க்கவும்.", end="2027-03-09"),
    _event("ayya-vaikundar", "2027-03-04", "Ayya Vaikundar Avatharam procession", "அய்யா வைகுண்டர் அவதார தின ஊர்வலம்", "temple", "calendar",
           "https://en.wikipedia.org/wiki/Ayya_Vaikunda_Avataram", "Nagercoil to Swamithoppe", "Swamithoppe",
           "On 20 Masi a very large walking procession leaves Nagercoil for Swamithoppe early in the morning.",
           "மாசி 20 அன்று அதிகாலையில் நாகர்கோவிலிலிருந்து சுவாமித்தோப்புக்குப் பெரும் ஊர்வலம்."),
    _event("sivalaya-ottam", "2027-03-06", "Maha Shivaratri and Sivalaya Ottam", "மகா சிவராத்திரி, சிவாலய ஓட்டம்", "temple", "calendar",
           "https://en.wikipedia.org/wiki/Sivalaya_Ottam", "Twelve Shiva temples, from Thirumalai to Thirunattalam", "Kalkulam and Vilavancode",
           "Devotees go on foot to twelve Shiva temples. Many start the day before.", "பக்தர்கள் பன்னிரு சிவாலயங்களுக்கு ஓடிச் சென்று வழிபடுவர். பலர் முந்தைய நாளே தொடங்குவர்."),
    _holiday("ramzan", "2027-03-10", "Ramzan (Idu'l Fitr)", "ரம்ஜான்", "mosque", summary="The day can move by one, depending on the moon.", summary_ta="பிறை தெரிவதைப் பொறுத்து ஒரு நாள் மாறலாம்."),
    _holiday("good-friday", "2027-03-26", "Good Friday", "புனித வெள்ளி", "church"),
    _event("easter", "2027-03-28", "Easter Sunday", "ஈஸ்டர்", "church", "calendar", "https://en.wikipedia.org/wiki/List_of_dates_for_Easter", "Churches across the district"),
    _holiday("telugu-new-year", "2027-04-07", "Telugu New Year's Day", "தெலுங்கு வருடப் பிறப்பு"),
    _holiday("tamil-new-year", "2027-04-14", "Tamil New Year and Dr Ambedkar's birthday", "தமிழ்ப் புத்தாண்டு, அம்பேத்கர் பிறந்தநாள்"),
    _holiday("mahaveer-jayanthi", "2027-04-19", "Mahaveer Jayanthi", "மகாவீர் ஜெயந்தி"),
    _event("chitra-pournami", "2027-04-20", "Chitra Pournami", "சித்ரா பௌர்ணமி", "temple", "calendar", CALENDAR, "The seashore", "Kanyakumari",
           "On a clear evening you can see the sun set and the full moon rise at about the same time.",
           "வானம் தெளிவாக இருந்தால் சூரிய மறைவையும் முழு நிலவு உதயத்தையும் ஏறக்குறைய ஒரே நேரத்தில் காணலாம்."),
    _holiday("may-day", "2027-05-01", "May Day", "மே தினம்"),
    _holiday("bakrid", "2027-05-17", "Bakrid (Idul Zuha)", "பக்ரீத்", "mosque", summary="The day can move by one, depending on the moon.", summary_ta="பிறை தெரிவதைப் பொறுத்து ஒரு நாள் மாறலாம்."),
    _event("vaikasi-visakam", "2027-05-20", "Vaikasi Visakam", "வைகாசி விசாகம்", "temple", "calendar", CALENDAR, "Kumari Amman Temple", "Kanyakumari",
           "The temple keeps a ten-day festival around this day.", "இந்நாளையொட்டி கோயிலில் பத்து நாள் திருவிழா."),
    _holiday("muharram", "2027-06-15", "Muharram", "மொகரம்", "mosque", summary="The day can move by one, depending on the moon.", summary_ta="பிறை தெரிவதைப் பொறுத்து ஒரு நாள் மாறலாம்."),
    _event("aadi-amavasai", "2027-08-02", "Aadi Amavasai", "ஆடி அமாவாசை", "temple", "calendar", CALENDAR, "Triveni Sangamam", "Kanyakumari",
           "Families bathe in the sea and pray for their ancestors.", "முன்னோர்களுக்குத் தர்ப்பணம், கடலில் புனித நீராடல்."),
    _holiday("independence-day", "2027-08-15", "Independence Day and Milad-un-Nabi", "சுதந்திர தினம், மிலாதுன் நபி"),
    _holiday("krishna-jayanthi", "2027-08-25", "Krishna Jayanthi", "கிருஷ்ண ஜெயந்தி", "temple"),
    _holiday("vinayagar-chathurthi", "2027-09-04", "Vinayagar Chathurthi", "விநாயகர் சதுர்த்தி", "temple"),
    _holiday("gandhi-jayanthi", "2027-10-02", "Gandhi Jayanthi", "காந்தி ஜெயந்தி", place="Gandhi Memorial", town="Kanyakumari",
             summary="The Gandhi Memorial was built so that sunlight falls on the place where his ashes were kept at noon on this day.",
             summary_ta="இந்நாள் நண்பகலில் காந்தியின் அஸ்தி வைக்கப்பட்ட இடத்தில் சூரிய ஒளி விழுமாறு மண்டபம் அமைக்கப்பட்டுள்ளது."),
    _holiday("ayutha-pooja", "2027-10-08", "Ayutha Pooja and Vijaya Dasami", "ஆயுத பூஜை, விஜயதசமி", "temple", end="2027-10-09"),
    _holiday("deepavali", "2027-10-28", "Deepavali", "தீபாவளி"),
    _event("kottar-xavier", "2027-12-03", "St Francis Xavier feast, Kottar", "கோட்டாறு புனித சவேரியார் திருவிழா", "church", "expected",
           "https://www.dinakaran.com/news/december-kanyakumari-local-holiday/", "St Francis Xavier's Cathedral, Kottar", "Nagercoil",
           "The feast day is 3 December every year. In 2026 it was a local holiday.", "ஒவ்வோர் ஆண்டும் டிசம்பர் 3. 2026-இல் உள்ளூர் விடுமுறை அளிக்கப்பட்டது."),
    _event("karthigai-deepam", "2027-12-11", "Karthigai Deepam", "திருக்கார்த்திகை", "temple", "calendar", "https://monthlytamilcalendar.com/"),
    _holiday("christmas", "2027-12-25", "Christmas", "கிறிஸ்துமஸ்", "church", place="Churches across the district"),
]
