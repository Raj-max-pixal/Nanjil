/* People of Kumari: stylised 3D district map (CesiumJS).
 * No Cesium Ion token is needed: flat terrain, free OSM/CARTO basemap, and
 * buildings generated from the app's own place directory. */
(function () {
  'use strict';
  var params = new URLSearchParams(location.search);
  var API = params.get('api') || 'https://namma-kumari-api-2kf8.onrender.com/api/v1';

  var TOWNS = {
    'Kanyakumari': [8.0883, 77.5385], 'Nagercoil': [8.1833, 77.4119],
    'Suchindram': [8.1590, 77.4660], 'Thuckalay': [8.2500, 77.3000],
    'Marthandam': [8.3050, 77.2230], 'Colachel': [8.1770, 77.2570],
    'Muttom': [8.1235, 77.3204], 'Padmanabhapuram': [8.2480, 77.3260]
  };

  // Used until the shared directory has real places in it.
  var SAMPLE_PLACES = [
    { name: 'Vivekananda Rock Memorial', area: 'Kanyakumari', category: 'Places', latitude: 8.078, longitude: 77.5551 },
    { name: 'Muttom Lighthouse', area: 'Muttom', category: 'Places', latitude: 8.1235, longitude: 77.3204 },
    { name: 'Thirparappu Falls', area: 'Thirparappu', category: 'Places', latitude: 8.3921, longitude: 77.2594 },
    { name: 'Cape Road Bazaar', area: 'Kanyakumari', category: 'Shops', latitude: 8.0851, longitude: 77.5485 },
    { name: 'Nagercoil Handicrafts', area: 'Nagercoil', category: 'Shops', latitude: 8.1833, longitude: 77.4119 },
    { name: 'Vadasery Market', area: 'Nagercoil', category: 'Markets', latitude: 8.191, longitude: 77.418 },
    { name: 'Monday Market', area: 'Thingal Nagar', category: 'Markets', latitude: 8.2041, longitude: 77.3047 },
    { name: 'S.L.B. Government School', area: 'Nagercoil', category: 'Schools', latitude: 8.1786, longitude: 77.4302 },
    { name: 'St. Joseph Convent School', area: 'Nagercoil', category: 'Schools', latitude: 8.1761, longitude: 77.421 },
    { name: 'Scott Christian College', area: 'Nagercoil', category: 'Colleges', latitude: 8.1809, longitude: 77.4075 },
    { name: 'Pioneer Kumaraswamy College', area: 'Nagercoil', category: 'Colleges', latitude: 8.2001, longitude: 77.4298 }
  ];

  // category -> [colour, footprint metres, height metres]
  var STYLE = {
    'Places': ['#ff4d8d', 70, 120], 'Shops': ['#ffa85c', 34, 26], 'Markets': ['#f9ce34', 60, 20],
    'Schools': ['#22d3ee', 56, 40], 'Colleges': ['#7c3aed', 70, 62], 'Hospitals': ['#ef4444', 62, 56],
    'Offices': ['#64748b', 50, 70], 'Restaurants': ['#fb7185', 30, 24], 'Banks': ['#14b8a6', 40, 38],
    'Worship': ['#a78bfa', 46, 80], 'Transport': ['#3b82f6', 56, 18], 'Hotels': ['#34d399', 50, 52]
  };
  var DEFAULT_STYLE = ['#94a3b8', 40, 30];

  function esc(s) {
    return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }
  function hash(s) { var h = 7; for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0; return h; }
  function initials(name) {
    var parts = String(name).trim().split(/\s+/);
    return ((parts[0] || '?')[0] + (parts.length > 1 ? parts[parts.length - 1][0] : '')).toUpperCase();
  }
  function getJson(path) {
    return fetch(API + path).then(function (r) {
      if (!r.ok) throw new Error('HTTP ' + r.status);
      return r.json();
    });
  }

  var webgl = (function () {
    try { var c = document.createElement('canvas'); return !!(c.getContext('webgl2') || c.getContext('webgl')); }
    catch (e) { return false; }
  })();
  if (!webgl || typeof Cesium === 'undefined') {
    document.getElementById('loader').classList.add('done');
    document.getElementById('nowebgl').hidden = false;
    return;
  }

  var basemap = new Cesium.OpenStreetMapImageryProvider({
    url: 'https://tile.openstreetmap.org/', maximumLevel: 18,
    credit: '© OpenStreetMap contributors'
  });
  var baseLayer = new Cesium.ImageryLayer(basemap);
  // soften the map so the coloured buildings and people pop (stylised look)
  baseLayer.saturation = 0.55;
  baseLayer.brightness = 1.08;
  baseLayer.contrast = 0.92;

  // satellite imagery (Esri World Imagery) so real trees, roofs and roads are visible
  var satLayer = new Cesium.ImageryLayer(new Cesium.UrlTemplateImageryProvider({
    url: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
    maximumLevel: 17, credit: 'Imagery © Esri, Maxar, Earthstar Geographics'
  }));
  window.__satellite = true;

  var viewer = new Cesium.Viewer('stage', {
    baseLayer: baseLayer,
    animation: false, timeline: false, baseLayerPicker: false, geocoder: false,
    homeButton: false, sceneModePicker: false, navigationHelpButton: false,
    fullscreenButton: false, infoBox: false, selectionIndicator: false,
    requestRenderMode: false, msaaSamples: 4
  });
  var scene = viewer.scene;
  viewer.imageryLayers.add(satLayer);
  var satBtn = document.getElementById('sat');
  satBtn.addEventListener('click', function () {
    window.__satellite = !window.__satellite; satLayer.show = window.__satellite;
    satBtn.textContent = window.__satellite ? '🗺 Map' : '🛰 Satellite';
  });
  satBtn.textContent = '🗺 Map';
  scene.globe.baseColor = Cesium.Color.fromCssColorString('#cfe8f3');
  scene.globe.enableLighting = true;
  scene.skyAtmosphere.show = true;
  scene.fog.density = 0.00012;
  scene.screenSpaceCameraController.minimumZoomDistance = 150;
  scene.screenSpaceCameraController.maximumZoomDistance = 160000;
  viewer.clock.shouldAnimate = false;

  var walker = window.KumariWalkInit ? window.KumariWalkInit(viewer, { onMeet: function (p) { showPerson(p); } }) : null;
  function startWalk(lat, lng) {
    window.location.href = '../walk/index.html?lat=' + lat.toFixed(6) + '&lng=' + lng.toFixed(6);
  }
  document.getElementById('walk').addEventListener('click', function () {
    var c = viewer.camera.pickEllipsoid(new Cesium.Cartesian2(viewer.canvas.clientWidth / 2, viewer.canvas.clientHeight / 2));
    var lat = TOWNS['Nagercoil'][0], lng = TOWNS['Nagercoil'][1];
    if (c) {
      var g = Cesium.Cartographic.fromCartesian(c), la = Cesium.Math.toDegrees(g.latitude), lo = Cesium.Math.toDegrees(g.longitude);
      if (la > 7.95 && la < 8.65 && lo > 77.0 && lo < 77.7) { lat = la; lng = lo; }
    }
    startWalk(lat, lng);
  });

  // ----- time of day -----
  var MOODS = [
    ['🌅 Morning', 1, 30], ['☀️ Noon', 6, 30], ['🌇 Evening', 12, 0], ['🌙 Night', 14, 30]
  ]; // UTC hours; district is UTC+5:30
  var moodIndex = 2;
  function applyMood() {
    var m = MOODS[moodIndex], d = new Date();
    viewer.clock.currentTime = Cesium.JulianDate.fromDate(
      new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate(), m[1], m[2])));
    document.getElementById('mood').textContent = m[0];
  }
  applyMood();
  document.getElementById('mood').addEventListener('click', function () {
    moodIndex = (moodIndex + 1) % MOODS.length; applyMood();
  });

  // ----- camera helpers -----
  function flyTown(name, seconds) {
    var t = TOWNS[name];
    viewer.camera.flyToBoundingSphere(
      new Cesium.BoundingSphere(Cesium.Cartesian3.fromDegrees(t[1], t[0], 0), 1),
      { duration: seconds == null ? 2.4 : seconds,
        offset: new Cesium.HeadingPitchRange(Cesium.Math.toRadians(25), Cesium.Math.toRadians(-34), 3000) });
  }
  function overview(instant) {
    viewer.camera.flyTo({
      destination: Cesium.Cartesian3.fromDegrees(77.42, 7.80, 42000),
      orientation: { heading: Cesium.Math.toRadians(8), pitch: Cesium.Math.toRadians(-36), roll: 0 },
      duration: instant ? 0 : 2.5
    });
  }
  overview(true);

  var townBar = document.getElementById('towns');
  Object.keys(TOWNS).forEach(function (name) {
    var b = document.createElement('button');
    b.className = 'chip'; b.textContent = name;
    b.addEventListener('click', function () { stopTour(); flyTown(name); });
    townBar.appendChild(b);
    // floating town label
    viewer.entities.add({
      position: Cesium.Cartesian3.fromDegrees(TOWNS[name][1], TOWNS[name][0], 220),
      label: {
        text: name, font: '700 15px system-ui, sans-serif', fillColor: Cesium.Color.WHITE,
        outlineColor: Cesium.Color.fromCssColorString('#1c1f2b'), outlineWidth: 4,
        style: Cesium.LabelStyle.FILL_AND_OUTLINE, verticalOrigin: Cesium.VerticalOrigin.BOTTOM,
        disableDepthTestDistance: Number.POSITIVE_INFINITY,
        distanceDisplayCondition: new Cesium.DistanceDisplayCondition(1500, 52000)
      }
    });
  });

  // ----- tour -----
  var tourTimer = null, tourIdx = 0, tourBtn = document.getElementById('tour');
  function stopTour() { if (tourTimer) { clearInterval(tourTimer); tourTimer = null; } tourBtn.textContent = '▶ Tour'; }
  tourBtn.addEventListener('click', function () {
    if (tourTimer) { stopTour(); return; }
    var names = Object.keys(TOWNS);
    tourBtn.textContent = '■ Stop';
    flyTown(names[tourIdx++ % names.length], 4);
    tourTimer = setInterval(function () { flyTown(names[tourIdx++ % names.length], 4); }, 8000);
  });
  ['mousedown', 'wheel', 'touchstart'].forEach(function (ev) {
    viewer.canvas.addEventListener(ev, stopTour, { passive: true });
  });

  // ----- places as stylised buildings -----
  var placePrimitive = null, peopleEntities = [], placeData = [];
  function buildPlaces(places) {
    var instances = [];
    placeData = [];
    places.forEach(function (p) {
      if (typeof p.latitude !== 'number' || typeof p.longitude !== 'number') return;
      var st = STYLE[p.category] || DEFAULT_STYLE;
      var w = st[1] * 1.9, h = st[2] * 1.7, base = Cesium.Color.fromCssColorString(st[0]);
      var enu = Cesium.Transforms.eastNorthUpToFixedFrame(
        Cesium.Cartesian3.fromDegrees(p.longitude, p.latitude, 0));
      var mat = Cesium.Matrix4.multiplyByTranslation(enu, new Cesium.Cartesian3(0, 0, h / 2), new Cesium.Matrix4());
      var info = { kind: 'place', data: p };
      instances.push(new Cesium.GeometryInstance({
        geometry: Cesium.BoxGeometry.fromDimensions({ dimensions: new Cesium.Cartesian3(w, w, h), vertexFormat: Cesium.PerInstanceColorAppearance.VERTEX_FORMAT }),
        modelMatrix: mat, id: info,
        attributes: { color: Cesium.ColorGeometryInstanceAttribute.fromColor(base) }
      }));
      // lighter roof slab gives each building a toy-like silhouette
      var roofMat = Cesium.Matrix4.multiplyByTranslation(enu, new Cesium.Cartesian3(0, 0, h + 2), new Cesium.Matrix4());
      instances.push(new Cesium.GeometryInstance({
        geometry: Cesium.BoxGeometry.fromDimensions({ dimensions: new Cesium.Cartesian3(w * 1.12, w * 1.12, 4), vertexFormat: Cesium.PerInstanceColorAppearance.VERTEX_FORMAT }),
        modelMatrix: roofMat, id: info,
        attributes: { color: Cesium.ColorGeometryInstanceAttribute.fromColor(base.brighten(0.45, new Cesium.Color())) }
      }));
      placeData.push(p);
    });
    if (placePrimitive) scene.primitives.remove(placePrimitive);
    placePrimitive = new Cesium.Primitive({
      geometryInstances: instances,
      appearance: new Cesium.PerInstanceColorAppearance({ translucent: false, closed: true }),
      asynchronous: false
    });
    scene.primitives.add(placePrimitive);
    placePrimitive.show = document.getElementById('showPlaces').checked;
  }

  // ----- people as floating avatars -----
  function avatarImage(name) {
    var h = hash(name) % 360, c = document.createElement('canvas');
    c.width = 112; c.height = 132;
    var x = c.getContext('2d');
    var ring = x.createConicGradient ? x.createConicGradient(0, 56, 56) : x.createLinearGradient(0, 0, 112, 112);
    ['#f9ce34', '#ff4d8d', '#7c3aed', '#22d3ee', '#f9ce34'].forEach(function (col, i) { ring.addColorStop(i / 4, col); });
    x.beginPath(); x.moveTo(56, 130); x.lineTo(40, 100); x.lineTo(72, 100); x.closePath();
    x.fillStyle = '#ff4d8d'; x.fill();
    x.beginPath(); x.arc(56, 56, 54, 0, Math.PI * 2); x.fillStyle = ring; x.fill();
    x.beginPath(); x.arc(56, 56, 46, 0, Math.PI * 2);
    x.fillStyle = 'hsl(' + h + ',70%,42%)'; x.fill();
    x.fillStyle = '#fff'; x.font = '700 38px system-ui, sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle';
    x.fillText(initials(name), 56, 58);
    return c;
  }
  function buildPeople(people) {
    peopleEntities.forEach(function (e) { viewer.entities.remove(e); });
    peopleEntities = [];
    var t0 = performance.now();
    people.forEach(function (p) {
      var phase = (hash(p.id) % 628) / 100;
      var ground = Cesium.Cartesian3.fromDegrees(p.longitude, p.latitude, 0);
      var beam = viewer.entities.add({
        polyline: { positions: [ground, Cesium.Cartesian3.fromDegrees(p.longitude, p.latitude, 90)],
          width: 2, material: Cesium.Color.WHITE.withAlpha(0.55) }
      });
      var e = viewer.entities.add({
        position: new Cesium.CallbackProperty(function () {
          var s = (performance.now() - t0) / 1000;
          return Cesium.Cartesian3.fromDegrees(p.longitude, p.latitude, 110 + 9 * Math.sin(s * 1.6 + phase));
        }, false),
        billboard: {
          image: avatarImage(p.name), width: 56, height: 66,
          verticalOrigin: Cesium.VerticalOrigin.BOTTOM,
          scaleByDistance: new Cesium.NearFarScalar(800, 1.5, 60000, 0.45),
          disableDepthTestDistance: Number.POSITIVE_INFINITY
        },
        properties: { person: p }
      });
      e.__beam = beam; e.__person = p;
      peopleEntities.push(e, beam);
    });
    var show = document.getElementById('showPeople').checked;
    peopleEntities.forEach(function (e) { e.show = show; });
  }

  // ----- cards -----
  var card = document.getElementById('card'), body = document.getElementById('cardBody');
  document.getElementById('close').addEventListener('click', function () { card.hidden = true; });
  function showPerson(p) {
    var link = p.link && /^https:\/\//.test(p.link)
      ? '<a class="btn" target="_blank" rel="noopener noreferrer" href="' + esc(p.link) + '">Say hi 👋</a>' : '';
    body.innerHTML = '<div class="avatar">' + esc(initials(p.name)) + '</div>' +
      '<h2>' + esc(p.name) + '</h2><p class="sub">' + esc(p.headline) + '</p>' +
      '<p><span class="tag">📍 ' + esc(p.town) + '</span></p>' +
      '<p><b>Building:</b> ' + esc(p.building) + '</p>' + link +
      ' <button class="btn" id="walkTo">🚶 Walk to them</button>';
    var wt = document.getElementById('walkTo');
    if (wt) wt.addEventListener('click', function () { startWalk(p.latitude, p.longitude); });
    card.hidden = false;
  }
  function showPlace(p) {
    var dir = 'https://www.google.com/maps/dir/?api=1&destination=' + p.latitude + ',' + p.longitude;
    body.innerHTML = '<h2>' + esc(p.name) + '</h2><p class="sub">' + esc(p.category) + ' · ' + esc(p.area || p.locality || '') + '</p>' +
      (p.summary ? '<p>' + esc(p.summary) + '</p>' : '') +
      (p.hours ? '<p><b>Hours:</b> ' + esc(p.hours) + '</p>' : '') +
      (p.phone ? '<p><b>Phone:</b> ' + esc(p.phone) + '</p>' : '') +
      '<a class="btn" target="_blank" rel="noopener noreferrer" href="' + dir + '">Directions</a> ' +
      '<button class="btn" id="walkHere">🚶 Walk here</button>';
    card.hidden = false;
    var wh = document.getElementById('walkHere');
    if (wh) wh.addEventListener('click', function () { startWalk(p.latitude, p.longitude); });
  }
  new Cesium.ScreenSpaceEventHandler(viewer.canvas).setInputAction(function (click) {
    var picked = scene.pick(click.position);
    if (!picked) { return; }
    if (picked.id instanceof Cesium.Entity && picked.id.__person) { showPerson(picked.id.__person); return; }
    if (picked.id && picked.id.kind === 'place') { showPlace(picked.id.data); }
  }, Cesium.ScreenSpaceEventType.LEFT_CLICK);

  document.getElementById('showPeople').addEventListener('change', function (e) {
    peopleEntities.forEach(function (x) { x.show = e.target.checked; });
  });
  document.getElementById('showPlaces').addEventListener('change', function (e) {
    if (placePrimitive) placePrimitive.show = e.target.checked;
  });

  // ----- data -----
  var count = document.getElementById('count');
  function updateCount(people, places, sample) {
    count.textContent = people + (people === 1 ? ' person' : ' people') + ' · ' + places + ' places' + (sample ? ' (sample)' : '');
  }
  buildPlaces(SAMPLE_PLACES); updateCount(0, SAMPLE_PLACES.length, true);
  Promise.all([
    getJson('/places?limit=2000').catch(function () { return []; }),
    getJson('/city/people').catch(function () { return []; })
  ]).then(function (res) {
    var places = res[0], people = res[1], sample = false;
    if (!places.length) { places = SAMPLE_PLACES; sample = true; }
    buildPlaces(places); buildPeople(people); if (walker) walker.setPeople(people);
    updateCount(people.length, places.length, sample);
  });

  // reveal once the first frames are drawn
  var frames = 0;
  scene.postRender.addEventListener(function ready() {
    if (++frames === 8) {
      document.getElementById('loader').classList.add('done');
      scene.postRender.removeEventListener(ready);
    }
  });
})();
