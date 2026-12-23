"""Every school on the district school education department's public list.

Read on 23 December 2026 from https://kkschools.org/login/default/school. Only
names, places and landline numbers were taken: mobile numbers there may belong
to one person. Rows for test entries, offices and schools without a place are
left out, and so are those that education_catalog describes in full.

Each line is: number, kind, name; place; phone. Kinds: g and h are government
(up to Class 12, up to Class 10), m and n matriculation, s and t other state
board, c CBSE, o not known. A phone starts with 1 for 04651 or 2 for 04652.
"""

SOURCE = ("District school education department list", "https://kkschools.org/login/default/school")
ENDS = {
    "g": ("Government Higher Secondary School", "govt", "Government school, up to Class 12."),
    "h": ("Government High School", "govt", "Government school, up to Class 10."),
    "m": ("Matriculation Higher Secondary School", "matric", "Matriculation school, up to Class 12."),
    "n": ("Matriculation School", "matric", "Matriculation school."),
    "s": ("Higher Secondary School", "state", "State board school, up to Class 12."),
    "t": ("High School", "state", "State board school, up to Class 10."),
    "c": ("", "cbse", "CBSE school."),
    "o": ("", "other", "Ask the school which board it follows."),
}
LIST = """
1 g;Thovalai;2263533
2 n Ramalekshmi Vidyalaya;Thovalai;2290638
3 g;Madhavalayam;2285051
4 g;Chenbagaramanputhoor;
5 n Bethel Ashram Star;Chenbagaramanputhoor;2263244
6 h;Vellamadam;2285277
7 h;Thirupathisaram;2276242
8 g;Thazhakudy;2281275
9 s Sir C.P. Memorial;Boothapandi;2282339
10 g;Thittuvilai;2281515
11 m St. Francis Assisi;Marthal;2296994
12 m Carol;Thittuvilai;2282392
13 h P. Jeevanantham Girls;Boothapandi;
14 m Zion Jeba Thottam;Esanthimangalam;2283063
15 g;Arumanalloor;2289189
16 h;Pottiyoor;2281400
17 g;Kurathiyarai;2282008
18 g Adi Dravidar Welfare;Vazhayathuvayal;2280101
19 t Christian Welfare;Thadikarankonam;2280149
20 m Ruben;Thadikarankonam;
21 h;Ananthapuram;2283790
22 h;Kattuputhoor;2283822
23 h;Erachakulam;2281003
24 h;Aral Perumalpuram;2262649
25 g;Aralvaimozhi;2263240
26 m Rajas;Aralvaimozhi;2263848
27 h;Aral Kumarapuram;
28 o Comorin International School;Aralvaimozhi;2290933
29 n St. Anne's;Aralkurusady;2263310
30 g;Ottayalvilai;2246616
31 h;Mahadanapuram;2270752
32 t Mary Immaculate;Kanyakumari;2247189
33 s St. Antony's;Kanyakumari;2246608
34 m Vivekananda Kendra Vidyalaya;Vivekanandapuram, Kanyakumari;2246361
35 h;Elanthayadivilai;2257012
36 g;Agastheeswaram;2270510
37 m Carmel Matha;Kovalam;2270748
38 m Gnanadeepam;Agastheeswaram;2270975
39 t St. Ignatius;Kovalam;2246112
41 h;North Thamaraikulam;2295604
42 h;Kottaiyadi;2257157
43 s LMS;South Thamaraikulam;2258221
44 m Good Shepherd;Therivilai;2257882
45 m Siva;Chithenkudiyiruppu;2257826
46 h;Kulasekarapuram;2258282
47 s Ringeltaube;Mylaudy;2267079
48 m Moses;Mylaudy;2266014
49 m St. Theresa's;Vazhukkamparai;2258105
50 m S.M.;Mylaudy;2257660
51 g;Kumarapuram Thoppur;2254337
52 t St. Michael's;Rajavoor;2254011
53 h;Ramapuram;2285236
54 n Fatima Convent;Ramapuram;2285033
55 h;Nalloor, Suchindram;2254215
56 m Pearl;Thirupathisaram;
57 o The Rajas International School;Ozhuginasery, Nagercoil;2277087
58 m Isha Vidhya;Kurandy, Theroor;
59 h;Eraviputhoor;2254481
60 s SMSM;Suchindram;2240417
61 g;Variyoor;2266420
62 t St. Joseph's Girls;Azhagappapuram;2266621
63 s LMS;Jamestown;2267458
64 s St. Antony's;Azhagappapuram;2267069
65 m Sacred Heart;Azhagappapuram;2267729
66 m St. Stella's;Anjugramam;2266166
67 h;Kanagappapuram;2267280
68 h;Eachanvilai;2257612
69 g;Kottaram;2270753
70 t CSI High School for the Deaf;Kottaram;2270263
71 s Anbu Illam School for Speech and Hearing Impaired;Vetturnimadam, Nagercoil;2233727
72 m Ponjesly Public;Nagercoil;2235533
73 s The Salvation Army;Vetturnimadam, Nagercoil;2272647
74 m E.D. Willmott Memorial SDA;Vetturnimadam, Nagercoil;2228831
75 m The Salvation Army;Vetturnimadam, Nagercoil;2272534
77 m Alpha;Henry Road, Nagercoil;2230756
78 o S.N.M. Hindu Vidyalaya;Krishnankoil, Nagercoil;2272575
79 s S.M.R.V.;Vadasery, Nagercoil;2274751
80 g;Vadasery, Nagercoil;2294714
81 n Rock Fhellar;Vadasery, Nagercoil;2274816
82 n S.M.R.V.;Nagercoil;2272728
83 t St. Xavier's;Kottar, Nagercoil;2240700
84 h;Ezhagaram;2240916
85 g S.S. Pavalar;Edalakudi, Nagercoil;2241486
86 m Kumari;Nagercoil;2245175
87 t St. Michael's;Vethakarankudiyiruppu;2241599
88 n St. Francis;Sarakkalvilai, Nagercoil;
89 h;Irulappapuram, Nagercoil;2279695
90 g;Vallankumaravilai, Nagercoil;2222648
91 m Hebron;Pavalar Nagar, Nagercoil;2225289
92 s Bishop Arockiasamy;Maravankudiyiruppu;2265181
93 o Creative School;Keezha Maravankudiyiruppu;2264002
94 h;Mela Soorankudy;2235080
95 s St. Antony's;Kurusadi, Nagercoil;2260639
96 t Concordia;Nagercoil;
97 m St. Joseph's;Nagercoil;2279252
98 o IELC Public School;K.P. Road, Nagercoil;2235050
99 s Pioneer;Nagercoil;2223451
100 s St. Aloysius;Chayakaranparappuvilai;2223224
102 m CSI;Nagercoil;2230906
103 s Oral Higher Secondary School for the Deaf;Trowel Street, Nagercoil;2279240
104 h;Vadasery, Nagercoil;2277902
105 h KNSK;Ozhuginasery, Nagercoil;2277628
106 h;Meenakshipuram, Nagercoil;2232302
108 g KDVP Girls Model;Kottar, Nagercoil;2295315
109 n Malick Dhinar;Kottar, Nagercoil;2240400
110 s DVD;Chidambara Nagar, Kottar, Nagercoil;2232543
111 n D.V.D.;Kottar, Nagercoil;
112 h SLB Girls;Nagercoil;2237382
113 s St. Francis;Nagercoil;2227696
115 m Sree Narayana Guru;Nagercoil;2240135
116 h;Vadalivilai, Nagercoil;2233177
117 s Little Flower Girls;Ramanputhur, Nagercoil;2264111
119 m Good Shepherd;Holy Cross College Road, Nagercoil;2260433
120 c Bishop Remigius School;Carmel Nagar, Nagercoil;2265434
121 g SLB;Nagercoil;2232867
122 t Home Church Girls;Nagercoil;2234769
123 s Duthie Girls;Nagercoil;2279076
124 h;Parakkai;2287079
125 m ISED;Parakkai;2288865
126 m St. Francis;Vellalanvilai;
127 g;Thengamputhoor;2287400
128 t Little Flower;Manakudy;2288285
129 s L.M.P.C.;Puthalam;2286462
130 m Kannan;Thengamputhoor;2286756
131 h;Puthoor;2250840
132 g;Soorankudy;2250810
133 g;Sundapattivilai;2252351
134 t St. Mary's;Kesavanputhanthurai;2253165
135 s LMS;Zionpuram;2251136
136 m Bharath Advanced;Koyyanvilai;2252323
137 h;Parvathipuram, Nagercoil;2259713
138 h;Putheri;2275449
139 n Holy Mother;Parthivapuram;2224424
140 g;Peruvilai;2235986
141 s St. Joseph's;Asaripallam, Nagercoil;2236025
142 m Belfield;Asaripallam, Nagercoil;
143 n Saccer;Erumpukadu;2253295
144 m CMC;Thammathukonam;2291776
145 g;Eathamozhi;2251818
146 g;Rajakkamangalam;2296983
147 t St. Joseph's;Rajakkamangalam Thurai;2251713
148 s AVD;Ganapathipuram;2252975
149 m Sri Ramji;Ganapathipuram;2251616
150 h;Alankottai;1239399
151 g;Manikattipottal;2252932
152 s St. Jude Thaddaeus;Pallam;2286586
153 m Swami Vivekananda;Athikattuvilai;
154 m Evans;N.G.O. Colony, Nagercoil;2259040
155 m Our Lady of Miracles Bethany;Annai Nagar;2286171
156 g;Anandanadarkudy;2251664
157 t LMS Girls;Santhapuram;1231525
158 s Dr. Samuel;Santhapuram;1230908
159 h;Vembanoor;1231180
160 n St. Rosellos;Sadayalputhoor;1231514
161 g;Aloor;
162 g;Koduppaikuzhi;1230495
163 o Corpus Christi School;Peruvilai;
164 g;Eraniel;1222409
165 s St. Xavier's;Pattarivilai;1222320
166 s St. Francis Xavier;Mankuzhi;1222019
167 h;Thalakulam;1210240
168 h;Vellichanthai;1200050
169 g;Ammandivilai;1239199
170 t St. Joseph's;Saral;1239739
171 t Sacred Heart;Kadiapattanam;1239423
172 s Sarojini Memorial;Orappanavilai;1238209
173 s All Saints;Muttom;1239149
174 n Kalaivani;Chethoor;1239509
175 m Athithiya;Ammandivilai;1239313
176 m Arunachala;Kattuvilai, Vellichanthai;1200229
177 h;Cheramangalam;1239488
178 g Girls;Kadiapattanam, Manavalakurichi;1238689
179 s Bapuji;Manavalakurichi;1237769
180 s Devaswom;Mandaikadu;1222598
181 m Maria Rafols;Mandaikadu;1239965
182 g;Anakuzhi, Palappallam;1296008
183 t St. Michael's;Kodimunai;1228444
184 s Providence;Reethapuram;1228474
185 s Devi;Kunnankal;1226249
186 s St. Ignatius;Kurumpanai;1226146
187 m Joseph's;Sasthankarai, Colachel;1226247
188 s V.K.P.;Colachel;1226224
189 m Carmel Jyothi;Colachel;1225577
190 m St. Anne's;Reethapuram;1227281
191 n Orient;Colachel;1226405
192 h;Elappavilai, Colachel;1226678
193 s St. Mary's;Colachel;1226342
194 t St. James;Vaniakudy;1228662
195 m St. Mary's;Simon Colony, Colachel;1227085
196 s R.C.;Konamcadu;1228044
197 h;Villukuri;1258131
198 s St. Lawrence;Madathattuvilai;1258056
199 m Adline;Madathattuvilai;1258187
200 s St. Aloysius;Karankadu;1208380
201 s LMS Girls;Neyyoor;1222250
202 s Myrna Memorial;Bethelpuram;1222346
203 m Nava Jothi;Mandaikadu;1314250
204 m Sree Vivekananda;Koottumangalam;1237563
205 n CSI;Moolachel;1256566
206 n Jochebed;Kallukoottam;1222634
207 m CSI Christian;Kallukoottam;1295912
208 h;Vathiyarkonam;1248073
209 s St. Joseph's MSC;Chellamkonam;1268829
210 m Hindu Vidyalaya;Kappiyarai, Karungal;
211 t R.C.;Palliyadi;1267788
212 s Christucoil LMS;Palliyadi;
213 m St. John's;Palliyadi;1267036
214 m St. Michael's;Kattathurai;1276635
215 m A.G.;Cherikadai, Palliyadi;
216 n Little Meads;Palliyadi;
217 g;Kalkulam;1252680
218 g;Thuckalay;1250770
219 m May Flower;Manali, Thuckalay;1256358
220 m Smt. R.P. Rajalakshmi Hindu Vidyalaya;Thuckalay;
221 n Devi;Ramanparampu, Thuckalay;1252640
222 s Amala Convent Girls;Thuckalay;1257010
223 m Amala;Thuckalay;1251220
224 h;Moolachi, Mekkamandapam;1256392
225 m V.N. Memorial;Moolachal;
226 t R.C.;Chemparuthivilai;
227 s Carmel Girls;Manalikarai;1289273
228 s LMS;Kadamalaikuntu;1250880
229 h;Kumarapuram;1289009
230 s St. Mary Goretti;Manalikarai;1289274
231 n Oxford;Kumarapuram;
232 h Girls;Eraniel;1223379
233 h;Peyankuzhi;
234 g;Kandanvilai;1221395
235 s Hacker Memorial;Neyyoor;1223140
236 m Sreeram;Parasery;1292336
237 m Uma;Alwarkoil;
238 o Victory Public School;Alencode;1222163
239 g;Thiruvithancode;1248348
240 g;Kannattuvilai;1253871
241 t Infant Jesus Girls;Mulagumoodu;1249155
242 s St. Joseph's;Mulagumoodu;1248601
243 m Islamic Model;Thiruvithancode;1248102
244 m St. Joseph's;Mulagumoodu;1249549
245 m Mother Theresa;Mylacode;
246 m Victory;Mylode;1222164
247 m Sree Ramakrishna;Paraicode;1251025
248 m Vivekananda;Vaikundapuram;1253423
249 m CSI Public;Azhagiamandapam;1251122
250 h;Perunchilambu;1288686
251 h;Villunnikonam, Attoor;1283737
252 s Yettacode;Yettacode, Veeyannoor;1283047
254 h;Cherukole;1275187
255 h;Poovancode;1289112
256 t Mahadeva Vilasom;Chenkody;
257 m Hari Sree;Thiruvattar;1283036
258 h;Thachoor;1282570
259 h;Cheruppaloor;1279687
260 h;Thiruvarambu;1212358
261 h;Thiruvattar;1283093
262 s Arunachalam;Thiruvattar;1282442
263 m Calvary;Kolvel, Thiruvarambu;1296688
264 n Islamic Model;Kulasekharam;
265 m CSI;Kulasekharam;1221146
266 m Seventh-day Adventist;Pulierranghy, Thiruvattar;1277470
267 m Mount Carmel;Kolvel, Thiruvarambu;1283347
268 o SMR National School;Thiruvattar;1277740
269 o Excel Central School;Thiruvattar;1282312
270 h;Kesavapuram;1283302
271 s Excel;Thiruvattar;1282319
272 t Devaswom;Thirparappu;1281044
273 g Tribal Residential;Pechiparai;1281002
274 s St. Peter's R.C.;Chekkal;1278606
275 m St. Thomas Marthoma;Kollarai, Kulasekharam;1279560
276 h;Ponmanai;1278325
277 h;Mangalam;1279124
278 g;Kulasekharam;1278003
279 m S.R.K.B.V.;Kulasekharam;1277704
280 h;Veeyannoor;1276147
281 h;Eraviputhoorkadai, Kattathurai;1275167
282 g;Swamiyarmadam, Kattathurai;1275140
283 t St. Joseph's;Mulavilai;1276785
284 t St. Joseph's;Pilankalai;1213404
285 t Aided;Kattathurai;1370247
286 n Good Shepherd;Poovancode;
287 m Vedavyasa;Vellicode;1275469
288 n Little Flower;Chetticharvilai;1203037
289 h;Thirunanthikarai;1280003
290 s St. Ursula's Girls;Kulasekharam;1280313
291 o SBJ Vidya Bhavan International School;Kulasekharam;
292 m John Paul II;Kulasekharam;1279848
293 t St. Antony's;Surulacode;2289011
294 h;Kothayar Lower Camp;1259219
295 h;Chemmankalai;1260109
296 h;Melpuram, Pacode;1218397
297 g;Thickurichy;
298 t Sacred Heart;Pacode;1260657
299 s Abraham Memorial;Maruthancode;1260655
300 m Royal;Pacode;1262905
301 m Abraham James Memorial;Gnaramvilai, Pacode;1260647
302 m Sacred Heart Convent;Kazhuvanthittai;1260373
303 m Holy Angels';Melpuram;1217522
304 h;Kaliyakkavilai;1245111
305 h;Mecode, Kaliyakkavilai;1245575
306 s T.C.K.;Padanthalumoodu;1244238
307 m Friends;Panamkalai, Kaliyakkavilai;1245133
308 m Devakala Nilayam;Maruthancode;1260007
309 m Sacred Heart;Padanthalumoodu;1260020
310 m Kids Oxford;Kuzhithurai;1260991
311 s St. Joseph's;Thirithuvapuram;1260070
312 n Sree Vidyadhi Raja Vidya Vikas;Kuzhithurai;1262354
313 g;Vilavancode;1262014
314 g Boys;Marthandam;1212721
315 g Girls;Marthandam;1270635
316 s LMS Boys;Marthandam;1270686
317 s LMS Girls;Marthandam;1292536
318 m Good Shepherd;North Street, Marthandam;1270888
319 s M.J.K.M. MSC;Christurajapuram, Marthandam;1272617
321 g;Palugal;1236037
322 t St. James;Parakunnu;1262751
323 n B.R. Memorial;Palugal;
324 m Christ the King;Kannumamoodu;1236330
325 t M.N.M.;Edaicode;
326 s St. Mary's;Melpalai;1284682
327 s Aided Higher Secondary School, Mottakkalai;Edaicode;1284389
328 s Aided;Kallupalam;
329 s Holy Family;Mukkuttukal;1287698
330 n Smile St. Antony's;Kuracode;1284280
331 h B.F.M.;Devicode;1284321
332 g;Kadayal;1281232
333 g Tribal Residential;Pathukani;1285026
334 t Holy Family;Arukani;1285051
335 t St. Thomas;Netta;
336 s St. Mary's;Kaliyal;1217299
337 m The Winner's Residential;Kilathoor, Kaliyal;1287533
338 s P.P.M.;Anducode;1286320
339 m Sharon;Melpuram;1261076
340 h;Vellamcode, Chitharal;1287654
341 g;Arumanai;1286475
342 s Aided;Arumanai;1286182
343 s Kamaraj Memorial;Panthaluvilai, Manjalumoodu;1287459
344 m Mount Carmel;Muzhucode, Arumanai;1287977
345 n National;Arumanai;
346 n Arunodaya Vidyalaya;Manjalumoodu;1287592
348 g;Nalloor, Marthandam;1271048
349 n White Memorial;Marthandam;1273312
350 n Seventh-day Adventist;Viricode, Marthandam;1270883
351 m Hindu Vidyalaya;Marthandam;1270331
352 m Vidya Jothi;Marthandam;1270644
353 m St. Anne's;Elavuvilai;1270018
355 m Artesia;Kappukadu;
356 t St. Francis Xavier;Alanchi;1255488
357 s St. Aloysius Girls;Velliavilai;1255998
358 s LMS;Mathicode;1290970
359 s K.T.P.;Midalakadu;1290247
360 m Don Bosco;Midalakadu;1291666
361 n Ringeltaube;Mathicode, Palappallam;1254410
362 h;Udayamarthandam;1207122
363 g;Mathicode;1292255
364 t St. Joseph's;Mathiravilai, Thickanamcode;
365 t St. Antony's;Thundathuvilai;1267075
366 s St. Bernadette's;Mangalakuntu;1255921
367 m A.P.J.M.;Soosaipuram, Karungal;1254759
368 n Sainik's;Karungal;
369 m S.G.S. Memorial Public;Karungal;1267962
370 n Rose of Sharon;Thozhicode;1268412
371 g;Keezhkulam;1268290
372 t St. Helena's;Enayam;
373 s St. Antony's;Enayam Puthenthurai;1203956
374 t St. Joseph's;Ramanthurai;1203995
375 m Holy Angels;Chentharai;1204160
376 h;Keezhkulam West;1203390
377 t St. James;Valiavilai;1213182
378 s St. Joseph's;Vizhunthayambalam;
379 s St. Francis;Vencode;1232637
380 m Oxford;Tholayavattam;1274470
381 m Bethany Navajeevan;Vencode;
382 h;Kanjiracode;1271498
383 h;Unnamalaikadai;1274397
384 g;Nattalam;1273413
385 s St. John Vianney's Girls;Palliyadi;1269307
386 t St. Mary's MSC;Nattalam;1273414
387 t St. Aloysius;Elavuvilai;1270157
388 o CSI School for the Blind;Irenipuram;
389 m Child Jesus;Unnamalaikadai;1271598
390 m Infant Jesus;Mamoottukadai;1274328
391 n S.V.K.;Viricode, Marthandam;1218138
392 m NAM;Nelveli;
393 n Sacred Heart;Idayapuram, Viricode;1273003
394 n Sree Chenbaga;Payanam, Unnamalaikadai;1222898
395 n CSI Hacker;Unnamalaikadai;
396 g;Karungal;1267018
397 t St. Antony's;Mullanginavilai;
398 s Concordia;Pootteti;1268212
399 m Bethlahem;Karungal;1267501
400 n Kalladai Shri Krishna;Kalladai, Pootteti;
401 g;Kollencode;1247017
402 t St. Joseph's;Siluvaipuram;1246072
403 t Concordia Lutheran;Kalparapottai, Kollencode;
404 t Mar Gregorios MSC;Kirathoor;1206802
405 t St. Stephen;South Palavilai, Kollencode;
406 s Sree Devi Girls;Kollencode;1246451
407 s St. Aloysius;Marthandanthurai;1246239
408 s R.T.M. LMS;Venkanji, Kollencode;1247233
409 n Shree Vidyadhiraja Vidya Vikas;Manjathoppu, Kollencode;1246315
410 m ABC;Kollencode;1247077
411 m Little Flower;Pushpagiri;1242398
412 n John Bonal;Marthandanthurai;1247225
413 t St. Nicholas;Neerodithurai;1246256
414 g;Ezhudesapattu, Kanjampuram;1241106
415 t St. Joseph;Karunyapuram;1242864
416 s Pius XI;Thoothoor;1242313
417 m Mar Gregorios;Kirathoor;1240037
418 n S.R.;Kanjampuram;
419 n Jayamatha;Christurajapuram, Nithiravilai;1243126
420 n St. Little Flower;Kanjampuram;1242356
421 n St. Jude's;Chinnathurai;1240179
422 m St. Antony's;Manavila, Kirathoor;1206311
423 g Adi Dravidar Welfare;Kalingarajapuram;1240003
424 n St. John's;Thoothoor;1296132
425 h;Ananthamangalam;1218713
426 g;Thengapattanam;
427 t Amsi;Amsi;
428 n Al Ameen;Thengapattanam;1203599
429 s K.A.B.D.M.;Painkulam;1235203
430 g;Munchirai;1235015
431 s St. Francis;Vavarai;1240495
432 m Janet;Munchirai;1234070
433 n Sahaya Matha;Vavarai;1240933
434 m Munchirai Punitha Arockiya Matha;Puthukkadai;1234844
435 s St. Ephrem's MSC;Sooriacode;1243530
436 m St. Mary's;Mariagiri;1244388
437 n Badharul Islam;Kaliyakkavilai;1245633
438 m Sree Bhagavathy Vidyalaya;Mekkadu, Sooriacode;1240017
439 h;Marayapuram;
440 t St. Antony's;Kappukadu;1271525
441 s CSI V.V.;Irenipuram;1212498
442 t CSI V.V. Girls;Irenipuram;1272678
443 m Sri Vigneswara;Kappukadu;1274477
444 m Sree Krishna Hindu Vidyalaya;Kanchinagar, Marayapuram;1233285
445 h;Palkulam, Kulappuram;1244250
446 h;Athencode;1263693
447 t Christ the King;Piracode;
448 t Mar Mathew Kavukatt Memorial;Varuthattu;1244497
449 c LHL CBSE School;Visuvasapuram, Thovalai;
451 h;Uthiramcode, Anducode;
452 m Aldrin;Kandanvilai;
453 n Sree Krishna Vidyalaya;Alambadi, Maruthancode;
454 h;Puliyoorsalai;1284505
456 n Islamic Model;Thittuvilai;
457 s Oxford;Azhagiamandapam;
458 n Congregational Christian;Valavachakoshtam;
459 o Evans School of Excellence;Parakkai;2259039
460 n CSI Gnanasiromony;Irenipuram;
461 m Arumai Appa Thangam;Thiruvattar;
463 n Barath;Ananvilai, Killiyoor;
464 n St. Stephen's;South Palavilai;
465 o Gnana Vidya Mandir;Keelakattuvilai;
466 c Mount Litera Zee School;Mylode, Neyyoor;1290794
467 o St. Mary's Central School;Kaliyal;
468 o Christ CMI Central School;Anjugramam;
469 o Kanyakumari Public School;Mahadanapuram, Kanyakumari;
470 c St. Joseph Calasanz School;Church Road, Kanyakumari;
471 o Dr. Abdul Kalam International School and Research Academy;Periavilai;
472 o Belief Central School;Thengamputhoor;
473 o St. Joseph's School;Attinkarai, Manavalakurichi;
474 c N.M. Vidya Kendra;Melpuram;
475 o Holy Trinity International School;Melpalai;
476 o Trinity Central School;Chithrencode;
477 o SRK International School;Kulasekharam;
478 o Gardencourt Cambridge School;Kattadithattu;
479 o VINS School of Excellence;Chunkankadai;
480 c Mount Litera Zee School;Mylaudy;
481 o Nanjil Catholic School;Vizhuthalampallam;
482 o The Packianath Public School;Kattathurai;
483 o St. Joseph International School;Aralvaimozhi;
484 c Little Champion CBSE School;Pambanvilai;
485 c St. Mary's CBSE School;Mariagiri;
486 o St. Paula Montal School;Mukkalampadu;
487 c Mar Ivanios CBSE School;Kuzhithurai;
488 o RPA Central School;Mamoottukadai;
489 c Stella Mary's CBSE School;Vellamodi;
490 c Sree Vivekananda CBSE School;Koottumangalam;
491 o Thrayambika Vidya Mandir;Padanilam, Kulasekharam;
493 n St. Sebastian;Madathattuvilai;
494 o Excel Global School;Thiruvattar;
495 o Johns Central School;Anjugramam;
496 c BEST School (CBSE);Paloor;
497 h Tribal Residential;Manalodai;
498 n Bishop Gnanadhason CSI;Thittuvilai;
499 n Philips;Nagercoil;
501 n St. Antony's;Chemparuthivilai;
503 c Ponjesly Public School;Parvathipuram, Nagercoil;2296496
506 n Santhidam Bethania;Agastheeswaram;
507 n Carmel;Mathapuram, Tholayavattam;
508 g Kanniyakumari District Government Model School;Navalkadu;
509 c Bethlahem New CBSE Central School;Karungal;
"""


def _school(line: str) -> dict:
    head, place, phone = line.split(";")
    number, code, *name = head.split(" ", 2)
    end, stream, about = ENDS[code]
    base = name[0] if name else ""
    if "School" not in base:
        base = f"{base} {end}".strip()
    return dict(
        id=f"edu-kk-{number}", kind="school", name=f"{base}, {place.split(', ')[0]}", area=place.split(", ")[-1],
        address=f"{place}, Kanniyakumari district", phone={"1": "04651", "2": "04652"}[phone[0]] + phone[1:] if phone else "", website="", links={},
        facts={"stream": stream, "items": {"status": about}, "sources": [list(SOURCE)]})


SCHOOLS = tuple(_school(line) for line in LIST.strip().splitlines())
