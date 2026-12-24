"""Schools and colleges, known before any of them joined.

Only facts with a named source, read on 23 December 2026. Placement figures are
what the college itself reported. Nothing is ranked by this app. Where sources
disagreed, the fact is left out or the disagreement is said.
"""

from .schools_catalog import SCHOOLS, SOURCE as DISTRICT

FB, IG, YT = "https://www.facebook.com/", "https://www.instagram.com/", "https://www.youtube.com/"
NIRF = ("NIRF 2025 list on Shiksha", "https://www.shiksha.com/humanities-social-sciences/ranking/top-colleges-colleges-in-nagercoil/570-2-0-155-0")
WIKI = "https://en.wikipedia.org/wiki/"
ENGINEERING_FEE = ("The state caps yearly fees at self-financing engineering colleges. For 2026-27: ₹55,000 for an accredited course and "
                   "₹50,000 for others on a government quota seat, and ₹85,000 for a non-accredited course on a management seat. "
                   "Hostel, bus and food are extra. Ask for the full list in writing.")
FEE_SOURCE = ("State fee limits, as published by Velalar Engineering College", "https://www.velalarengg.ac.in/fees-structure/")
TNEA = "Engineering seats: apply through TNEA counselling with your Class 12 marks."


def _place(slug: str, kind: str, stream: str, name: str, area: str, facts: dict, sources: list[tuple[str, str]], **more) -> dict:
    return dict(id=f"edu-{slug}", kind=kind, name=name, area=area, facts={"stream": stream, "items": facts, "sources": [list(s) for s in sources]},
                **{"address": "", "phone": "", "website": "", "links": {}, **more})


EDUCATION = (
    _place("ucen", "college", "engineering", "University College of Engineering, Nagercoil", "Nagercoil", {
        "status": "Constituent college of Anna University, so it is run by the university itself. Started in 2009. TNEA code 4023.",
        "courses": "B.E. and B.Tech: Civil, Computer Science, Electronics and Communication, Electrical and Electronics, Information Technology, Mechanical. 480 seats.",
        "admission": TNEA,
        "fees": "A guide site gives ₹35,000 to ₹48,000 depending on the course. Other sites differ, so ask the college.",
        "placement": "2020-2024 batch: 197 students placed (80%), and 134 went on to higher studies. Median pay ₹2.2 lakh a year for 2023-24 and ₹6.44 lakh for 2024-25. Reported by the college to NIRF.",
        "training": "Has its own Training and Placement wing.",
    }, [("Wikipedia", WIKI + "University_College_of_Engineering,_Nagercoil"), ("Shiksha, NIRF data", "https://www.shiksha.com/college/university-college-of-engineering-nagercoil-anna-university-54778/placement"),
        ("Pick My College, NIRF 2025 data", "https://pickmycollege.co.in/college/4023-university-college-of-engineering-nagercoil")],
        address="Nagercoil Industrial Estate, Konam, Nagercoil 629004", phone="04652260511", website="http://www.ucen.ac.in", latitude=8.16658, longitude=77.41206),
    _place("sxcce", "college", "engineering", "St. Xavier's Catholic College of Engineering", "Nagercoil", {
        "status": "Autonomous, affiliated to Anna University. Started in 1998.",
        "quality": "NAAC A grade. NBA accredited: Mechanical, ECE, EEE, CSE, IT and Civil.",
        "admission": TNEA, "fees": ENGINEERING_FEE,
        "placement": "2023-24: 252 students placed (69%), median pay ₹2.8 lakh a year. 2024-25: 284 placed out of 378 who graduated, median ₹2.72 lakh.",
    }, [("College disclosure 2025", "http://mail.sxcce.edu.in/web2/assets/images/Mandatory-disclosures-2025.pdf"),
        ("Shiksha, NIRF 2025 data", "https://www.shiksha.com/college/st-xavier-s-catholic-college-of-engineering-nagercoil-23019/placement"),
        ("Careers360", "https://www.careers360.com/colleges/st-xaviers-catholic-college-of-engineering-kanyakumari"), FEE_SOURCE],
        address="Chunkankadai, Nagercoil 629003", website="https://www.sxcce.edu.in"),
    _place("rohini", "college", "engineering", "Rohini College of Engineering and Technology", "Anjugramam", {
        "status": "Autonomous, affiliated to Anna University. Started in 2012.",
        "quality": "NAAC A+ grade. NBA accredited: Civil, EEE, ECE, CSE and Mechanical.",
        "courses": "B.E. and B.Tech: Agricultural, AI and Data Science, Biomedical, Civil, CSE, CSE (AI and ML), EEE, ECE, Mechanical. Also M.E., MBA, MCA and Ph.D.",
        "admission": TNEA, "fees": ENGINEERING_FEE,
        "placement": "On 16 December 2026 the college showed 359 of 713 final-year students placed, with the season still running. Highest: Mechanical 64 of 64, Agricultural 54 of 56, ECE 60 of 67. Computer Science 29 of 124.",
        "training": "Recent: five-day PCB design and IoT training, talks on generative AI and embedded careers, and a research colloquium.",
        "events": "SPECTRA '26, TECHNOVA '26 and OYSTER 2026 fests, and the Kala Srishti 2026 championship.",
    }, [("College website", "https://rcet.org.in/home"), FEE_SOURCE],
        address="Near Anjugramam Junction, Kanyakumari Main Road, Palkulam 629401", phone="8531088888", website="https://www.rcet.org.in/",
        links={"facebook": FB + "rohinicetOfficial/", "instagram": IG + "rohinicollegeofficial/"}),
    _place("stellamarys", "college", "engineering", "Stella Mary's College of Engineering", "Nagercoil", {
        "status": "Autonomous, affiliated to Anna University.",
        "quality": "NAAC accredited. NBA accredited: CSE and Mechanical.",
        "courses": "AI and Data Science, Civil, CSE, ECE, EEE and Mechanical. Also M.E., MBA and Ph.D. in Mechanical.",
        "admission": TNEA, "fees": ENGINEERING_FEE,
        "placement": "The college names TCS, Wipro, Cognizant, Tech Mahindra, L&T, Ashok Leyland and Yamaha as recruiters. It does not show how many were placed, so ask.",
        "events": "CM Trophy 2026 medals, YUKTI 2025 innovation event, Sports Day and Freshers Day.",
        "facilities": "Hostels for boys and girls.",
    }, [("College website", "https://stellamaryscoe.edu.in/"), FEE_SOURCE],
        address="Aruthenganvilai, Kallukatti Junction, Azhikal Post 629202", phone="04651239122", website="https://stellamaryscoe.edu.in/",
        links={"facebook": FB + "smcenagercoil", "instagram": IG + "smcecoe/", "linkedin": "https://www.linkedin.com/school/27064770/", "whatsapp": "https://wa.me/917402707771"}),
    _place("arunachala", "college", "engineering", "Arunachala College of Engineering for Women", "Nagercoil", {
        "status": "Women's college, affiliated to Anna University. Started in 2009. TNEA code 4944.",
        "quality": "NAAC A grade, 3.24 out of 4.",
        "courses": "B.E. and B.Tech: ECE, CSE, IT, EEE, Civil, AI and Data Science. Also MBA and MCA.",
        "admission": TNEA, "fees": ENGINEERING_FEE,
        "placement": "Median pay ₹3.5 lakh a year for 2023-24, reported by the college to NIRF.",
    }, [("Wikipedia", WIKI + "Arunachala_College_Of_Engineering_For_Women"),
        ("Shiksha, NIRF 2025 data", "https://www.shiksha.com/college/arunachala-college-of-engineering-for-women-tamil-nadu-other-48090/placement"), FEE_SOURCE],
        address="Thanka Gardens, Manavilai, Vellichanthai 629203", website="https://www.arunachalacollege.com"),
    _place("ponjesly", "college", "engineering", "Ponjesly College of Engineering", "Nagercoil", {
        "status": "Private, affiliated to Anna University. TNEA code 4981.", "admission": TNEA, "fees": ENGINEERING_FEE,
    }, [("List of colleges, Wikipedia", WIKI + "List_of_colleges_in_Kanyakumari_district"), FEE_SOURCE], address="Near Parvathipuram, Vetturnimadam Post, Nagercoil 629003"),
    _place("macet", "college", "engineering", "Marthandam College of Engineering and Technology", "Marthandam", {
        "status": "Private, affiliated to Anna University. Started in 2006. TNEA code 4984.", "admission": TNEA, "fees": ENGINEERING_FEE,
    }, [("Wikipedia", WIKI + "Marthandam_College_of_Engineering_and_Technology"), ("List of colleges, Wikipedia", WIKI + "List_of_colleges_in_Kanyakumari_district"), FEE_SOURCE],
        address="College Road, Kuttakuzhi, Veeyannoor Post 629177", website="http://www.macet.edu.in", latitude=8.31161, longitude=77.26458),
    _place("noorul", "college", "engineering", "Noorul Islam Centre for Higher Education", "Thuckalay", {
        "status": "Private deemed university since 2008. Began in 1989 as Noorul Islam College of Engineering.",
    }, [("Target Study", "https://targetstudy.com/university/14713/noorul-islam-university/")], address="Kumaracoil, Thuckalay"),
    _place("stjudes", "college", "arts", "St. Jude's College, Thoothoor", "Thoothoor", {
        "status": "Arts and science college.",
    }, [("List of colleges, Wikipedia", WIKI + "List_of_colleges_in_Kanyakumari_district"), ("NPTEL", "https://archive.nptel.ac.in/LocalChapter/statistics/3193")],
        address="Opposite SBI, Thoothoor 629176", latitude=8.2675, longitude=77.14313),
    _place("vins", "college", "engineering", "VINS Christian College of Engineering", "Nagercoil", {
        "status": "Private, affiliated to Anna University. TNEA code 4982.", "admission": TNEA, "fees": ENGINEERING_FEE,
    }, [("List of colleges, Wikipedia", WIKI + "List_of_colleges_in_Kanyakumari_district"), FEE_SOURCE], address="VINS Nagar, Chunkankadai, Nagercoil 629807"),
    _place("scott", "college", "arts", "Scott Christian College", "Nagercoil", {
        "status": "Autonomous, for men and women, affiliated to Manonmaniam Sundaranar University. Started in 1893.",
        "quality": "NAAC A+ grade, 3.26 out of 4. NIRF 2025: rank band 101 to 150 in India.",
        "courses": "Arts, science, commerce and computer degrees, from B.A. and B.Sc. to Ph.D.",
    }, [("College website", "https://scott.ac.in/"), NIRF], address="Nagercoil 629003", phone="04652235240", website="https://scott.ac.in/",
        links={"facebook": FB + "scottautonomous/"}, latitude=8.18290, longitude=77.40638),
    _place("holycross", "college", "arts", "Holy Cross College", "Nagercoil", {
        "status": "Autonomous women's college, affiliated to Manonmaniam Sundaranar University. Started in 1965.",
        "quality": "NAAC A++ grade, 3.53 out of 4. NIRF 2025: rank band 101 to 150 in India.",
        "courses": "B.A., B.Sc. and B.Com., including AI and Data Science, Computer Science and Costume Design. Also M.A., M.Sc., M.Com. and MSW.",
        "placement": "The college lists students placed at Reliance Jio, Don Bosco School and others, but gives no total, so ask.",
        "training": "December 2026: placement screening and an international seminar on plant biotechnology.",
        "events": "Maths Mela 2026, the Kanniyakumari Hackathon with StartupTN, and an inter-school quiz.",
    }, [("College handbook 2025-26", "https://holycrossngl.edu.in/Content/pdf/calendar/2025-2026%20handbook.pdf"), NIRF],
        address="Roch Nagar, Nagercoil 629004", phone="04652261473",
        links={"facebook": FB + "profile.php?id=100063919595813", "instagram": IG + "holycrosscollegenagercoil/", "youtube": YT + "@holycrosscollegenagercoil",
               "linkedin": "https://www.linkedin.com/school/holy-cross-college-nagercoil---629-004./", "x": "https://twitter.com/HNagercoil"}),
    _place("wcc", "college", "arts", "Women's Christian College", "Nagercoil", {
        "status": "Women's college, affiliated to Manonmaniam Sundaranar University.",
        "quality": "NIRF 2025: rank band 101 to 150 in India. Websites give different NAAC grades, so ask to see the certificate.",
    }, [("Wikipedia", WIKI + "Women%27s_Christian_College,_Nagercoil"), NIRF], latitude=8.18518, longitude=77.42635),
    _place("sthindu", "college", "arts", "South Travancore Hindu College", "Nagercoil", {
        "status": "Affiliated to Manonmaniam Sundaranar University.", "quality": "NIRF 2025: rank band 151 to 200 in India.",
    }, [NIRF], website="https://sthinducollege.com"),
    _place("kgmc", "college", "medical", "Kanyakumari Government Medical College", "Nagercoil", {
        "status": "Government college, affiliated to the Tamil Nadu Dr. M.G.R. Medical University.",
        "courses": "MBBS with 150 seats a year, and M.D. and M.S. courses. Students learn in the attached government hospital.",
        "admission": "NEET is needed. 15% of MBBS seats are filled from all India and 85% by Tamil Nadu.",
        "fees": "Guide sites give about ₹13,600 to ₹18,100 a year for MBBS. Check the counselling booklet for the exact amount.",
    }, [("Wikipedia", WIKI + "Kanyakumari_Government_Medical_College"), ("Admittance Edutech", "https://admittanceedutech.in/kanyakumari-government-medical-college/"),
        ("Prime Pariksha", "https://primepariksha.com/colleges/kanyakumari-government-medical-college-asaripallam")],
        address="Asaripallam, Nagercoil 629201", phone="04652223201", latitude=8.17387, longitude=77.39388),
    _place("kvnagercoil", "school", "cbse", "PM SHRI Kendriya Vidyalaya Nagercoil", "Nagercoil", {
        "status": "Central government school, CBSE, Classes 1 to 12, boys and girls. Started in 2008.",
        "results": "2025-26: Class 10, all 129 passed. Class 12, all 110 passed. The year before, all 138 and all 111 passed.",
        "fees": "Each month: Vidyalaya Vikas Nidhi ₹500, tuition ₹200 (Class 9 and 10), ₹300 (Class 11 and 12 commerce) or ₹400 (science), computer ₹100 to ₹150. Admission ₹25. Some children pay less.",
        "admission": "Children of central government staff come first, then others. Lots are drawn for Class 1.",
        "facilities": "Atal Tinkering Lab, science and computer labs, library and playground.",
        "events": "NCC, Scouts and Guides, sports, olympiads, exhibitions and tours.",
    }, [("School website", "https://nagarcoil.kvs.ac.in/"), ("School fee page", "https://nagarcoil.kvs.ac.in/en/fee-structure/")],
        address="Next to Government ITI, Konam, Nagercoil 629004", phone="04652260100", website="https://nagarcoil.kvs.ac.in/",
        links={"facebook": FB + "people/PM-SHRI-Kendriya-Vidyalaya-Nagercoil/61565814418733/", "youtube": YT + "channel/UCfh0Cz9XWZPRgBUWZXsWzzw", "x": "https://x.com/kvnagercoil"}),
    _place("avk", "school", "cbse", "Adarsh Vidya Kendra", "Nagercoil", {
        "status": "Private school, CBSE, Classes 1 to 12, boys and girls. Started in 1985. Second campus at Punnarkulam.",
        "results": "The school says its board results are excellent but shows no figures, so ask for the last three years.",
        "facilities": "Library, science and maths labs, playground and school transport.",
    }, [("School website, read 23 Dec 2026", "")], address="Pioneer Compound, Vetturnimadam, Nagercoil 629003", phone="04652232354",
        links={"facebook": FB + "profile.php?id=100063982362114", "instagram": IG + "avk_cbse/", "youtube": YT + "@adarshvidyakendra7074"}),
    _place("carmel", "school", "state", "Carmel Higher Secondary School", "Nagercoil", {
        "status": "Government-aided school run by the Jesuits. Started in 1922.",
        "after": "The school counts more than 35,000 former students. Over 2,000 study there now.",
        "facilities": "17-acre campus with room for sport. NCC Army wing since 1999.",
        "benefits": "Fee waivers and a morning meal for children who need them, with help from the alumni association.",
    }, [("Wikipedia", WIKI + "Carmel_Higher_Secondary_School")],
        address="Rajakkamangalam Road, Ramanputhur, Nagercoil 629002", phone="04652264765",
        links={"linkedin": "https://www.linkedin.com/company/carmel-higher-secondary-school-nagercoil"}),
    _place("scotths", "school", "state", "Scott Christian Higher Secondary School", "Nagercoil", {
        "status": "Church of South India school. Started in 1819, one of the oldest in the old Travancore state.",
        "after": "Has its own alumni network, where you can ask former students.",
    }, [("Alumni network", "https://www.scottschoolalumni.com/")], phone="04652278768", website="https://www.scottschoolalumni.com/"),
    _place("alphonsa", "school", "matric", "Alphonsa Matriculation Higher Secondary School", "Nagercoil", {
        "status": "Matriculation school from kindergarten to Class 12. Started in 1990 and run by the Syro-Malabar Church.",
    }, [("Wikipedia", WIKI + "Alphonsa_Matriculation_Higher_Secondary_School,_Nagercoil")], address="A.R.P. Camp Road, Alphonsa Nagar, Nagercoil 629002", phone="04652265863", website="http://www.alphonsaschool.org"),
    _place("stjosephconvent", "school", "state", "St. Joseph's Convent Higher Secondary School", "Nagercoil", {
        "status": "Girls' school, state board, up to Class 12. Started in 1910 by the ICM sisters of Belgium.",
    }, [("Wikipedia", WIKI + "St._Joseph%27s_Convent_Higher_Secondary_School"), DISTRICT], address="Cape Road, Nagercoil 629002", phone="04652223375", latitude=8.17944, longitude=77.43472),
    _place("amrita", "school", "cbse", "Amrita Vidyalayam", "Agastheeswaram", {
        "status": "CBSE school. Started in 2011.",
        "courses": "Up to Class 12, with an integrated course under IIT Madras for Classes 11 and 12, as the school describes it.",
        "results": "The school says everyone passed Class 10 and Class 12, and more than 75% got distinction in the last three years.",
        "facilities": "5.25-acre campus, 22 smart classrooms and counselling.",
    }, [("School website", "https://amritaschool.edu.in/kanyakumari"), ("CBSE record", "https://saras.cbse.gov.in/SARAS/AffiliatedList/AfflicationDetails/1930556"), DISTRICT],
        address="Amritapuram, Saravananthery, Agastheeswaram Post 629701", phone="04652270700", website="https://amritaschool.edu.in/kanyakumari"),
    _place("nvks", "school", "cbse", "N.V.K.S. Senior Secondary School", "Attoor", {
        "status": "CBSE school, up to Class 12. Started in 1974. The school says it was the first CBSE school in the district.",
        "quality": "CBSE affiliation 1930164, valid up to 31 March 2030.",
    }, [("School website", "http://nvkssrsec.in/"), DISTRICT], address="Attoor 629177", phone="04651283125", website="http://nvkssrsec.in/"),
    _place("nvksvidyalaya", "school", "cbse", "N.V.K.S. Vidyalaya", "Marthandam", {
        "status": "Sister school of N.V.K.S. Attoor. Started in 2012. Listed as CBSE.",
        "benefits": "The school says it gives no homework up to age 7.",
    }, [("School website", "https://nvksvidyalaya.in/"), DISTRICT], address="Vettuvenni, Marthandam 629165", phone="04651274125", website="https://nvksvidyalaya.in/"),
    _place("christuraja", "school", "matric", "Christuraja Matriculation Higher Secondary School", "Marthandam", {
        "status": "Matriculation school, up to Class 12. Started on 10 August 1971.",
    }, [("School website", "http://www.christurajamhss.com"), DISTRICT],
        address="North Street, Christurajapuram, Marthandam 629165", phone="04651270556", website="http://www.christurajamhss.com"),
    _place("shis", "school", "icse", "Sacred Heart International School", "Marthandam", {
        "status": "ICSE up to Class 10 and ISC for Classes 11 and 12, from Pre-KG. Started in 2010.",
        "results": "The school says one student came second in the state in ICSE with 99.40%, and its best ISC score is 99.20%. Ask for the full class results too.",
        "facilities": "Science and computer labs, library, smart classrooms, robotics, NCC, and buses with GPS and CCTV.",
        "events": "Visit to the Kudankulam atomic power station on 15 December 2026.",
    }, [("School website", "https://www.shis.in/"), DISTRICT], address="Pammam, Marthandam 629165", phone="04651205370", website="https://www.shis.in/",
        links={"facebook": FB + "people/Shis-Marthandam/100009556267292/", "instagram": IG + "shismarthandam/"}),
    *(s for s in SCHOOLS if s["id"] != "edu-kk-107"),
)
