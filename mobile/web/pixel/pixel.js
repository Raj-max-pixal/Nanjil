(function () {
  var $ = function (id) { return document.getElementById(id); };
  var say = function (text) { $('note').textContent = text; clearTimeout(say.t); if (text) say.t = setTimeout(function () { $('note').textContent = ''; }, 5000); };
  if (!window.maplibregl) return void ($('note').textContent = 'The map could not load. Check your internet and reload.');

  var TAMIL = {
    'vivekananda-rock': 'விவேகானந்தர் பாறை', 'thiruvalluvar-statue': 'திருவள்ளுவர் சிலை', 'gandhi-mandapam': 'காந்தி மண்டபம்',
    'sunrise-point': 'சூரிய உதய முனை', 'tsunami-memorial': 'சுனாமி நினைவகம்', 'kanyakumari-beach': 'கன்னியாகுமரி கடற்கரை',
    'padmanabhapuram-palace': 'பத்மநாபபுரம் அரண்மனை', 'suchindram-temple': 'சுசீந்திரம் கோவில்', 'nagaraja-temple': 'நாகராஜா கோவில்',
    'vattakottai-fort': 'வட்டக்கோட்டை', 'udayagiri-fort': 'உதயகிரி கோட்டை', 'thirparappu-falls': 'திற்பரப்பு அருவி',
    'pechiparai-dam': 'பேச்சிப்பாறை அணை', 'perunchani-dam': 'பெருஞ்சாணி அணை', 'chittar-dam': 'சிற்றாறு அணை',
    'muttom-point': 'முட்டம்', 'maruthwamalai': 'மருத்துவாமலை', 'colachel': 'குளச்சல்', 'thengapattinam': 'தேங்காய்ப்பட்டணம்',
    'kumari-amman-temple': 'குமரி அம்மன் கோவில்', 'mathur-aqueduct': 'மாத்தூர் தொட்டிப்பாலம்', 'chitharal': 'சிதறால் மலைக்கோவில்'
  };
  var tamil = false, spots = [], areas = {}, spotMarks = [], pins = [], pinning = false;
  var map = new maplibregl.Map({
    container: 'map', style: window.PIXEL_STYLE, center: [77.4344, 8.1777], zoom: 15.6, pitch: 55, bearing: -45,
    minZoom: 10, maxZoom: 18.5, maxBounds: [[76.9, 7.9], [77.85, 8.75]], attributionControl: false,
    pixelRatio: 0.5 // drawn small and scaled up: that is the pixel art
  });
  map.on('error', function () { say('Part of the map did not load.'); });

  var name = function (s) { return (tamil && TAMIL[s.id]) || s.name; };
  function mark(cls, text, lngLat, popup) {
    var el = document.createElement('div');
    el.className = cls; el.textContent = text;
    var m = new maplibregl.Marker({ element: el, anchor: 'bottom' }).setLngLat(lngLat);
    if (popup) m.setPopup(new maplibregl.Popup({ offset: 22 }).setDOMContent(popup));
    return m.addTo(map);
  }
  function box(title, text) {
    var d = document.createElement('div'), b = document.createElement('strong'), p = document.createElement('div');
    b.textContent = title; p.textContent = text; d.append(b, p);
    return d;
  }
  function go(s) { map.flyTo({ center: [s.lng, s.lat], zoom: 16.5 }); $('results').hidden = true; }

  function drawSpots() {
    spotMarks.forEach(function (m) { m.remove(); });
    spotMarks = spots.map(function (s) { return mark('spot', name(s), [s.lng, s.lat], box(name(s), s.blurb)); });
    $('strip').replaceChildren.apply($('strip'), spots.map(function (s, i) {
      var b = document.createElement('button');
      b.textContent = (i + 1) + ' ' + name(s); b.onclick = function () { go(s); };
      return b;
    }));
  }

  // Town and area names come from the map itself, so Tamil is shaped by the browser.
  function drawAreas() {
    if (!map.getSource('omt')) return;
    var seen = {};
    map.querySourceFeatures('omt', { sourceLayer: 'place' }).forEach(function (f) {
      var p = f.properties, key = p.name;
      if (!key || f.geometry.type !== 'Point' || seen[key] || Object.keys(seen).length >= 30) return;
      seen[key] = true;
      var text = tamil ? p['name:ta'] || p.name : p['name:latin'] || p.name;
      if (!areas[key]) areas[key] = { marker: mark('area', text, f.geometry.coordinates), at: f.geometry.coordinates, en: p['name:latin'] || p.name, ta: p['name:ta'] || '' };
      areas[key].marker.getElement().textContent = text;
    });
    Object.keys(areas).forEach(function (k) { if (!seen[k]) { areas[k].marker.remove(); delete areas[k]; } });
  }
  map.on('idle', drawAreas);

  $('q').oninput = function () {
    var w = this.value.trim().toLowerCase(), list = $('results');
    var places = Object.keys(areas).map(function (k) { var a = areas[k]; return { name: a.en, ta: a.ta, lng: a.at[0], lat: a.at[1] }; });
    var found = w.length < 2 ? [] : spots.concat(places).filter(function (s) {
      return (s.name + ' ' + (TAMIL[s.id] || s.ta || '') + ' ' + (s.area || '')).toLowerCase().indexOf(w) >= 0;
    }).slice(0, 8);
    list.replaceChildren.apply(list, found.map(function (s) {
      var li = document.createElement('li');
      li.textContent = name(s); li.onclick = function () { go(s); };
      return li;
    }));
    list.hidden = !found.length;
  };

  $('lang').onclick = function () {
    tamil = !tamil;
    this.textContent = tamil ? 'English' : 'தமிழ்';
    $('q').placeholder = tamil ? 'இடத்தைத் தேடு' : 'Search a place';
    $('title').textContent = tamil ? 'பிக்சல் நாகர்கோவில்' : 'PIXEL NAGERCOIL';
    drawSpots(); drawAreas();
  };
  $('turnl').onclick = function () { map.easeTo({ bearing: map.getBearing() - 90 }); };
  $('turnr').onclick = function () { map.easeTo({ bearing: map.getBearing() + 90 }); };
  $('names').onclick = function () {
    var off = document.body.classList.toggle('plain');
    this.setAttribute('aria-pressed', off);
    if (map.getLayer('roadname')) map.setLayoutProperty('roadname', 'visibility', off ? 'none' : 'visible');
  };
  $('full').onclick = function () {
    if (document.fullscreenElement) document.exitFullscreen();
    else if (document.documentElement.requestFullscreen) document.documentElement.requestFullscreen();
    else say('This browser has no full screen.');
  };
  $('fix').onpointerdown = $('fix').onclick = function () {
    var c = map.getCenter();
    this.href = 'https://www.openstreetmap.org/note/new#map=18/' + c.lat.toFixed(5) + '/' + c.lng.toFixed(5);
  };

  // Memories are kept on this device only.
  try { pins = JSON.parse(localStorage.getItem('pixel_pins') || '[]'); } catch (e) {}
  var save = function () { try { localStorage.setItem('pixel_pins', JSON.stringify(pins)); } catch (e) { say('This browser would not keep the pin.'); } };
  function drawPin(p) {
    var d = box('My memory', p.text), b = document.createElement('button');
    b.textContent = 'Remove'; d.append(b);
    var m = mark('memory', '●', [p.lng, p.lat], d);
    b.onclick = function () { m.remove(); pins.splice(pins.indexOf(p), 1); save(); };
  }
  pins.forEach(drawPin);
  function setPinning(on) { pinning = on; $('pin').setAttribute('aria-pressed', on); say(on ? 'Tap the place on the map. Only you will see this pin.' : ''); }
  $('pin').onclick = function () { setPinning(!pinning); };
  map.on('click', function (e) {
    if (!pinning) return;
    setPinning(false);
    var text = (window.prompt('What happened here?') || '').trim().slice(0, 200);
    if (!text) return;
    var p = { lng: e.lngLat.lng, lat: e.lngLat.lat, text: text };
    pins.push(p); save(); drawPin(p);
  });

  $('q').placeholder = 'Search a place';
  fetch('../walk/spots.json?v=2').then(function (r) { return r.json(); }).then(function (s) { spots = s; drawSpots(); })
    .catch(function () { say('The places list did not load.'); });
})();
