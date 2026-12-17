/* Walk mode for People of Kumari.
 * A low-poly avatar you steer through the district. Real OpenStreetMap
 * buildings, shops, trees and parks are fetched live (Overpass) in tiles
 * around you as you walk. Nothing here is invented: if OSM has no tree on a
 * street, there is no tree on that street. */
(function () {
  'use strict';
  var C = window.Cesium;
  
  
  var WALK_MS = 5.0, RUN_MS = 11.0, TURN_RAD = 1.9;
  var PASTELS = ['#c4b5fd', '#f9a8d4', '#fdba74', '#a5f3fc', '#fde68a', '#bbf7d0', '#fecdd3', '#ddd6fe'];

  var state = null;            // set while walking
  var tiles = {};              // "i:j" -> {prims, labels, footprints, shops}
  var queue = [], inflight = 0;

  function hash(s) { var h = 7; for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0; return h; }
  function rnd(seed) { var x = Math.sin(seed) * 10000; return x - Math.floor(x); }
  function mPerDegLon(lat) { return 111320 * Math.cos(lat * Math.PI / 180); }

  function init(viewer, ui) {
    var scene = viewer.scene;
    var hud = document.getElementById('walkHud'), near = document.getElementById('walkNear'), status = document.getElementById('walkStatus');
    var keys = {}, stick = { x: 0, y: 0 };


    // ----- data loading: OpenFreeMap vector tiles (open data, CDN, no key) -----
    var Z = 14, TILEJSON = 'https://tiles.openfreemap.org/planet', tileUrl = null;
    function getTileUrl() {
      if (tileUrl) return Promise.resolve(tileUrl);
      return fetch(TILEJSON).then(function (r) { return r.json(); }).then(function (j) { tileUrl = j.tiles[0]; return tileUrl; });
    }
    function lonLatToTile(lng, lat) {
      var n = Math.pow(2, Z), r = lat * Math.PI / 180;
      return { x: Math.floor((lng + 180) / 360 * n), y: Math.floor((1 - Math.log(Math.tan(r) + 1 / Math.cos(r)) / Math.PI) / 2 * n) };
    }
    function tileBounds(x, y) {
      var n = Math.pow(2, Z);
      function lat(yy) { return Math.atan(Math.sinh(Math.PI * (1 - 2 * yy / n))) * 180 / Math.PI; }
      return { w: x / n * 360 - 180, e: (x + 1) / n * 360 - 180, n: lat(y), s: lat(y + 1) };
    }
    // minimal Mapbox Vector Tile decoder
    function Reader(buf) { this.b = new Uint8Array(buf); this.p = 0; }
    Reader.prototype.varint = function () { var r = 0, m = 1, c; do { c = this.b[this.p++]; r += (c & 127) * m; m *= 128; } while (c & 128); return r; };
    Reader.prototype.skip = function (t) { if (t === 0) this.varint(); else if (t === 2) this.p += this.varint(); else if (t === 5) this.p += 4; else this.p += 8; };
    function zig(n) { return (n >> 1) ^ -(n & 1); }
    function decodeTile(buf, wanted) {
      var rd = new Reader(buf), out = {};
      while (rd.p < rd.b.length) {
        var tag = rd.varint(), f = tag >> 3, t = tag & 7;
        if (f !== 3) { rd.skip(t); continue; }
        var len = rd.varint(), end = rd.p + len, name = '', feats = [], keys = [], vals = [], extent = 4096, lr = rd;
        while (lr.p < end) {
          var tg = lr.varint(), lf = tg >> 3, lt = tg & 7;
          if (lf === 1) { var l = lr.varint(); name = String.fromCharCode.apply(null, Array.prototype.slice.call(lr.b.subarray(lr.p, lr.p + l))); try { name = decodeURIComponent(escape(name)); } catch (e) {} lr.p += l; }
          else if (lf === 2) { var fl = lr.varint(); feats.push([lr.p, lr.p + fl]); lr.p += fl; }
          else if (lf === 3) { var kl = lr.varint(); keys.push(utf8(lr.b, lr.p, kl)); lr.p += kl; }
          else if (lf === 4) { var vl = lr.varint(), ve = lr.p + vl, v = null; while (lr.p < ve) { var vt = lr.varint(), vf = vt >> 3, vty = vt & 7;
              if (vf === 1) { var sl = lr.varint(); v = utf8(lr.b, lr.p, sl); lr.p += sl; } else if (vf === 2) { v = new DataView(lr.b.buffer, lr.b.byteOffset + lr.p, 4).getFloat32(0, true); lr.p += 4; }
              else if (vf === 3) { v = new DataView(lr.b.buffer, lr.b.byteOffset + lr.p, 8).getFloat64(0, true); lr.p += 8; } else if (vf === 4 || vf === 5) { v = lr.varint(); } else if (vf === 6) { v = zig(lr.varint()); } else if (vf === 7) { v = !!lr.varint(); } else lr.skip(vty); }
            vals.push(v); lr.p = ve; }
          else if (lf === 5) { extent = lr.varint(); } else lr.skip(lt);
        }
        if (wanted.indexOf(name) >= 0) {
          out[name] = { extent: extent, feats: feats.map(function (fp) { return decodeFeature(lr.b, fp[0], fp[1], keys, vals); }) };
        }
        rd.p = end;
      }
      return out;
    }
    function utf8(b, p, l) { var s = String.fromCharCode.apply(null, Array.prototype.slice.call(b, p, p + l)); try { return decodeURIComponent(escape(s)); } catch (e) { return s; } }
    function decodeFeature(b, p, end, keys, vals) {
      var rd = new Reader(b); rd.p = p; var props = {}, type = 0, geom = null;
      while (rd.p < end) {
        var tg = rd.varint(), f = tg >> 3, t = tg & 7;
        if (f === 2) { var l = rd.varint(), e = rd.p + l; var ts = []; while (rd.p < e) ts.push(rd.varint()); for (var i = 0; i + 1 < ts.length; i += 2) props[keys[ts[i]]] = vals[ts[i + 1]]; }
        else if (f === 3) type = rd.varint();
        else if (f === 4) { var gl = rd.varint(), ge = rd.p + gl, g = []; while (rd.p < ge) g.push(rd.varint()); geom = g; }
        else rd.skip(t);
      }
      return { type: type, props: props, rings: geom ? rings(geom, type) : [] };
    }
    function rings(g, type) {   // returns list of point arrays [[x,y]...]
      var out = [], cur = null, x = 0, y = 0, i = 0;
      while (i < g.length) {
        var c = g[i++], id = c & 7, cnt = c >> 3;
        if (id === 7) { if (cur) { out.push(cur); cur = null; } continue; }
        for (var k = 0; k < cnt; k++) {
          x += zig(g[i++]); y += zig(g[i++]);
          if (id === 1) { if (cur && type !== 3) out.push(cur); if (type === 1) { out.push([[x, y]]); cur = null; } else cur = [[x, y]]; }
          else if (cur) cur.push([x, y]);
        }
      }
      if (cur) out.push(cur);
      return out;
    }
    function ringArea(r) { var a = 0; for (var i = 0, j = r.length - 1; i < r.length; j = i++) a += (r[j][0] + r[i][0]) * (r[j][1] - r[i][1]); return a / 2; }

    function enqueue(x, y) { var key = x + ':' + y; if (tiles[key] || queue.indexOf(key) >= 0) return; queue.push(key); pump(); }
    function pump() {
      while (state && inflight < 3 && queue.length) {
        (function (key) {
          inflight++; status.textContent = 'Loading streets…';
          loadTile(key).then(function () { inflight--; if (!inflight && !queue.length) status.textContent = ''; pump(); })
            .catch(function () { inflight--; status.textContent = 'Map data is slow, retrying…'; delete tiles[key]; setTimeout(function () { queue.push(key); pump(); }, 2500); });
        })(queue.shift());
      }
    }
    function loadTile(key) {
      var p = key.split(':'), x = +p[0], y = +p[1];
      tiles[key] = { prims: [], labels: null, footprints: [], shops: [], pending: [], loading: true };
      return getTileUrl().then(function (u) { return fetch(u.replace('{z}', Z).replace('{x}', x).replace('{y}', y)); })
        .then(function (r) { if (!r.ok) throw new Error('tile ' + r.status); return r.arrayBuffer(); })
        .then(function (buf) { return build(key, x, y, decodeTile(buf, ['building', 'poi', 'park', 'landcover'])); });
    }
    function pointInPoly(lat, lng, pts) {
      var inside = false;
      for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
        var yi = pts[i].lat, xi = pts[i].lon, yj = pts[j].lat, xj = pts[j].lon;
        if (((yi > lat) !== (yj > lat)) && (lng < (xj - xi) * (lat - yi) / (yj - yi) + xi)) inside = !inside;
      }
      return inside;
    }
    var SHOP_CLASSES = { shop: 1, restaurant: 1, cafe: 1, fast_food: 1, bar: 1, bank: 1, pharmacy: 1, hospital: 1, school: 1, college: 1, place_of_worship: 1, grocery: 1, clothing_store: 1, bakery: 1, hotel: 1, lodging: 1, fuel: 1, atm: 1, bus: 1, ice_cream: 1, library: 1, post: 1, police: 1, townhall: 1 };

    function build(key, tx, ty, layers) {
      var t = tiles[key], b = tileBounds(tx, ty), bInst = [], tInst = [], labels = new C.LabelCollection({ scene: scene });
      t.labels = labels; scene.primitives.add(labels);
      function toLL(pt, ext) { return { lon: b.w + pt[0] / ext * (b.e - b.w), lat: b.n - pt[1] / ext * (b.n - b.s) }; }
      var jobs = [];
      (layers.building ? layers.building.feats : []).forEach(function (f) { jobs.push(['b', f, layers.building.extent]); });
      ['park', 'landcover'].forEach(function (ln) { (layers[ln] ? layers[ln].feats : []).forEach(function (f) {
        var cls = f.props.class; if (ln === 'landcover' && cls !== 'wood' && cls !== 'forest') return; if (ln === 'park' && f.type !== 3) return; jobs.push(['p', f, layers[ln].extent]); }); });
      (layers.poi ? layers.poi.feats : []).forEach(function (f) { jobs.push(['s', f, layers.poi.extent]); });
      var CH = 80;
      return new Promise(function (resolve) {
        (function step() {
          for (var k = 0; k < CH && jobs.length; k++) { try { handle(jobs.shift()); } catch (e) {} }
          if (jobs.length) setTimeout(step, 0); else { finish(); resolve(); }
        })();
      });

      function handle(j) {
        var kind = j[0], f = j[1], ext = j[2], pr = f.props;
        if (kind === 's') {
          if (!pr.name || !f.rings.length) return;
          var cls = pr.class; if (!SHOP_CLASSES[cls] && !SHOP_CLASSES[pr.subclass]) return;
          var ll = toLL(f.rings[0][0], ext);
          addShop(ll.lat, ll.lon, pr.name, (pr.subclass || cls || '').replace(/_/g, ' ')); return;
        }
        f.rings.forEach(function (ring) {
          if (ring.length < 3 || ringArea(ring) >= 0) return;      // exterior rings only (y-down tile coords)
          var pts = ring.map(function (pt) { return toLL(pt, ext); });
          var cen = pts[0];
          if (kind === 'b') {
            var h = pr.render_height != null ? pr.render_height : 8, mh = pr.render_min_height || 0;
            t.pending.push({ k: 'b', pts: pts, lat: cen.lat, lon: cen.lon, h: h, mh: mh });
          } else {
            t.pending.push({ k: 'p', pts: pts, lat: cen.lat, lon: cen.lon });
          }
        });
      }
      function addTree(lat, lon, seed) {
        var enu = C.Transforms.eastNorthUpToFixedFrame(C.Cartesian3.fromDegrees(lon, lat, 0));
        var s = .8 + rnd(seed) * .6;
        tInst.push(new C.GeometryInstance({ geometry: C.CylinderGeometry.createGeometry(new C.CylinderGeometry({ length: 3 * s, topRadius: .25 * s, bottomRadius: .35 * s, vertexFormat: C.PerInstanceColorAppearance.VERTEX_FORMAT })),
          modelMatrix: C.Matrix4.multiplyByTranslation(enu, new C.Cartesian3(0, 0, 1.5 * s), new C.Matrix4()),
          attributes: { color: C.ColorGeometryInstanceAttribute.fromColor(C.Color.fromCssColorString('#8b5a2b')) } }));
        tInst.push(new C.GeometryInstance({ geometry: C.EllipsoidGeometry.createGeometry(new C.EllipsoidGeometry({ radii: new C.Cartesian3(2.4 * s, 2.4 * s, 2.8 * s), stackPartitions: 10, slicePartitions: 10, vertexFormat: C.PerInstanceColorAppearance.VERTEX_FORMAT })),
          modelMatrix: C.Matrix4.multiplyByTranslation(enu, new C.Cartesian3(0, 0, 4.2 * s), new C.Matrix4()),
          attributes: { color: C.ColorGeometryInstanceAttribute.fromColor(C.Color.fromCssColorString(rnd(seed + 3) > .5 ? '#4ade80' : '#22c55e')) } }));
      }
      function addShop(lat, lon, name, kind) {
        t.shops.push({ name: name, kind: kind, lat: lat, lon: lon });
        labels.add({ position: C.Cartesian3.fromDegrees(lon, lat, 12), text: name, font: '600 13px system-ui, sans-serif',
          fillColor: C.Color.WHITE, outlineColor: C.Color.fromCssColorString('#1c1f2b'), outlineWidth: 4, style: C.LabelStyle.FILL_AND_OUTLINE,
          showBackground: true, backgroundColor: C.Color.fromCssColorString('#7c3aed').withAlpha(.75), backgroundPadding: new C.Cartesian2(7, 4),
          verticalOrigin: C.VerticalOrigin.BOTTOM, distanceDisplayCondition: new C.DistanceDisplayCondition(0, 420),
          disableDepthTestDistance: Number.POSITIVE_INFINITY });
      }
      t.addTree = addTree; t.tInst = tInst; t.bInst = bInst;
      function finish() {
        function add(inst) {
          if (!inst.length) return;
          var p = new C.Primitive({ geometryInstances: inst, asynchronous: false,
            appearance: new C.PerInstanceColorAppearance({ translucent: !!window.__satellite, closed: true }) });
          scene.primitives.add(p); t.prims.push(p);
        }
        t.loading = false; evict();
      }
    }

    var lastStream = 0, STREAM_R = 650;
    function addPrim(inst) {
      if (!inst.length) return null;
      var p = new C.Primitive({ geometryInstances: inst, asynchronous: false,
        appearance: new C.PerInstanceColorAppearance({ translucent: !!window.__satellite, closed: true }) });
      scene.primitives.add(p); return p;
    }
    function stream() {
      var bI = [], tI = [], used = 0, MAXB = 140;
      Object.keys(tiles).forEach(function (k) {
        var t = tiles[k]; if (!t.pending.length || used >= MAXB) return;
        var keep = [];
        for (var i = 0; i < t.pending.length; i++) {
          var it = t.pending[i];
          var dy = (it.lat - state.lat) * 111320, dx = (it.lon - state.lng) * mPerDegLon(state.lat);
          if (used >= MAXB || dx * dx + dy * dy > STREAM_R * STREAM_R) { keep.push(it); continue; }
          used++;
          if (it.k === 'b') {
            var pts = it.pts, lats = pts.map(function (q) { return q.lat; }), lons = pts.map(function (q) { return q.lon; });
            t.footprints.push({ pts: pts, minLat: Math.min.apply(0, lats), maxLat: Math.max.apply(0, lats), minLon: Math.min.apply(0, lons), maxLon: Math.max.apply(0, lons) });
            var color = C.Color.fromCssColorString(PASTELS[Math.abs(Math.round(it.lat * 1e5 + it.lon * 1e5)) % PASTELS.length]);
            try {
              var g = C.PolygonGeometry.createGeometry(new C.PolygonGeometry({
                polygonHierarchy: new C.PolygonHierarchy(C.Cartesian3.fromDegreesArray(pts.reduce(function (a, q) { a.push(q.lon, q.lat); return a; }, []))),
                height: it.mh, extrudedHeight: Math.max(it.mh + 3, Math.min(it.h, 90)), vertexFormat: C.PerInstanceColorAppearance.VERTEX_FORMAT }));
              if (g) bI.push(new C.GeometryInstance({ geometry: g, attributes: { color: C.ColorGeometryInstanceAttribute.fromColor(color.withAlpha(window.__satellite ? 0.6 : 0.9)) } }));
            } catch (e) {}
          } else {
            var minLat = Infinity, maxLat = -Infinity, minLon = Infinity, maxLon = -Infinity;
            it.pts.forEach(function (q) { minLat = Math.min(minLat, q.lat); maxLat = Math.max(maxLat, q.lat); minLon = Math.min(minLon, q.lon); maxLon = Math.max(maxLon, q.lon); });
            var stepLat = 16 / 111320, stepLon = 16 / mPerDegLon(minLat), count = 0, seed = Math.floor(Math.abs(minLat * 1e4)) % 997;
            t.tInst.length = 0;
            for (var la = minLat; la < maxLat && count < 80; la += stepLat)
              for (var lo = minLon; lo < maxLon && count < 80; lo += stepLon) {
                var jl = la + (rnd(la * 1e4 + seed) - .5) * stepLat, jo = lo + (rnd(lo * 1e4 + seed) - .5) * stepLon;
                if (pointInPoly(jl, jo, it.pts)) { t.addTree(jl, jo, count + seed); count++; }
              }
            Array.prototype.push.apply(tI, t.tInst.splice(0));
          }
        }
        t.pending = keep;
        if (bI.length) { var p = addPrim(bI); if (p) t.prims.push(p); bI = []; }
      });
      if (tI.length) { var q = addPrim(tI); if (q) { var any = Object.keys(tiles)[0]; tiles[any] && tiles[any].prims.push(q); } }
    }

    function evict() {
      var ks = Object.keys(tiles); if (ks.length <= 6 || !state) return;
      var c = lonLatToTile(state.lng, state.lat);
      ks.sort(function (a, b2) { var pa = a.split(':'), pb = b2.split(':');
        return (Math.abs(pb[0] - c.x) + Math.abs(pb[1] - c.y)) - (Math.abs(pa[0] - c.x) + Math.abs(pa[1] - c.y)); });
      while (ks.length > 6) {
        var k = ks.shift(), t = tiles[k]; if (!t || t.loading) continue;
        t.prims.forEach(function (p) { scene.primitives.remove(p); });
        if (t.labels) scene.primitives.remove(t.labels);
        delete tiles[k];
      }
    }
    function ensureAround() {
      var c = lonLatToTile(state.lng, state.lat), b = tileBounds(c.x, c.y), m = 500;
      enqueue(c.x, c.y);
      var nearW = (state.lng - b.w) * mPerDegLon(state.lat) < m, nearE = (b.e - state.lng) * mPerDegLon(state.lat) < m,
          nearN = (b.n - state.lat) * 111320 < m, nearS = (state.lat - b.s) * 111320 < m;
      if (nearW) enqueue(c.x - 1, c.y); if (nearE) enqueue(c.x + 1, c.y);
      if (nearN) enqueue(c.x, c.y - 1); if (nearS) enqueue(c.x, c.y + 1);
      if (nearW && nearN) enqueue(c.x - 1, c.y - 1); if (nearE && nearN) enqueue(c.x + 1, c.y - 1);
      if (nearW && nearS) enqueue(c.x - 1, c.y + 1); if (nearE && nearS) enqueue(c.x + 1, c.y + 1);
    }

    // ----- avatar -----
    var PARTS = [   // name, dims (x forward, y side, z up), local offset (side, forward, up), colour
      ['torso', [.32, .55, .75], [0, 0, 1.1], '#7c3aed'],
      ['head', null, [0, 0, 1.78], '#fcd5b5'],
      ['visor', [.1, .36, .16], [0, .2, 1.8], '#1c1f2b'],
      ['legL', [.2, .22, .8], [-.15, 0, .4], '#334155'],
      ['legR', [.2, .22, .8], [.15, 0, .4], '#334155'],
      ['armL', [.16, .16, .7], [-.38, 0, 1.12], '#ff4d8d'],
      ['armR', [.16, .16, .7], [.38, 0, 1.12], '#ff4d8d'],
      ['pack', [.2, .4, .5], [0, -.26, 1.15], '#ffa85c']
    ];
    var partPos = {}, entities = [], origin = new C.Cartesian3(), orient = new C.Quaternion();
    function updateParts(swing) {
      var th = state.heading, lat = state.lat, lng = state.lng;
      var enu = C.Transforms.eastNorthUpToFixedFrame(C.Cartesian3.fromDegrees(lng, lat, 0));
      C.Cartesian3.fromDegrees(lng, lat, 0, undefined, origin);
      var fE = Math.sin(th), fN = Math.cos(th), rE = Math.cos(th), rN = -Math.sin(th);
      PARTS.forEach(function (p) {
        var side = p[2][0], fwd = p[2][1], up = p[2][2];
        if (p[0] === 'legL' || p[0] === 'armR') fwd += swing * .28; else if (p[0] === 'legR' || p[0] === 'armL') fwd -= swing * .28;
        var e = side * rE + fwd * fE, n = side * rN + fwd * fN;
        partPos[p[0]] = C.Matrix4.multiplyByPoint(enu, new C.Cartesian3(e, n, up), new C.Cartesian3());
      });
      state.orientation = C.Transforms.headingPitchRollQuaternion(origin, new C.HeadingPitchRoll(th - Math.PI / 2, 0, 0));
    }
    function makeAvatar() {
      state.orientation = C.Quaternion.IDENTITY;
      updateParts(0);
      PARTS.forEach(function (p) {
        var color = C.Color.fromCssColorString(p[3]);
        var ent = { position: new C.CallbackProperty(function () { return partPos[p[0]]; }, false),
          orientation: new C.CallbackProperty(function () { return state ? state.orientation : C.Quaternion.IDENTITY; }, false) };
        if (p[1]) ent.box = { dimensions: new C.Cartesian3(p[1][0], p[1][1], p[1][2]), material: color };
        else ent.ellipsoid = { radii: new C.Cartesian3(.2, .2, .22), material: color };
        entities.push(viewer.entities.add(ent));
      });
    }
    function removeAvatar() { entities.forEach(function (e) { viewer.entities.remove(e); }); entities = []; }

    // ----- people characters (approved profiles only) -----
    var peopleList = [], peopleEnts = [];
    var OUTFITS = ['#7c3aed', '#ff4d8d', '#22d3ee', '#f59e0b', '#10b981', '#6366f1'];
    function buildPeopleChars() {
      clearPeopleChars();
      peopleList.forEach(function (p) {
        var seed = hash(p.id || p.name), col = C.Color.fromCssColorString(OUTFITS[seed % OUTFITS.length]);
        var enu = C.Transforms.eastNorthUpToFixedFrame(C.Cartesian3.fromDegrees(p.longitude, p.latitude, 0));
        var q = C.Transforms.headingPitchRollQuaternion(C.Cartesian3.fromDegrees(p.longitude, p.latitude, 0), new C.HeadingPitchRoll((seed % 628) / 100, 0, 0));
        function at(e, n, u) { return C.Matrix4.multiplyByPoint(enu, new C.Cartesian3(e, n, u), new C.Cartesian3()); }
        var wave = new C.CallbackProperty(function () { return at(-.4, 0, 1.25 + .25 * Math.abs(Math.sin(performance.now() / 350))); }, false);
        [['torso', [.55, .32, .75], at(0, 0, 1.1), col], ['legs', [.4, .22, .8], at(0, 0, .4), C.Color.fromCssColorString('#334155')],
         ['armR', [.16, .16, .7], at(.38, 0, 1.12), col]].forEach(function (b) {
          peopleEnts.push(viewer.entities.add({ position: b[2], orientation: q, box: { dimensions: new C.Cartesian3(b[1][0], b[1][1], b[1][2]), material: b[3] } }));
        });
        peopleEnts.push(viewer.entities.add({ position: wave, box: { dimensions: new C.Cartesian3(.16, .16, .7), material: col } }));
        peopleEnts.push(viewer.entities.add({ position: at(0, 0, 1.78), ellipsoid: { radii: new C.Cartesian3(.2, .2, .22), material: C.Color.fromCssColorString('#fcd5b5') } }));
        peopleEnts.push(viewer.entities.add({ position: at(0, 0, 2.6),
          label: { text: p.name, font: '700 14px system-ui, sans-serif', fillColor: C.Color.WHITE, style: C.LabelStyle.FILL_AND_OUTLINE, outlineColor: C.Color.fromCssColorString('#1c1f2b'), outlineWidth: 4,
            showBackground: true, backgroundColor: C.Color.fromCssColorString('#ff4d8d').withAlpha(.85), backgroundPadding: new C.Cartesian2(8, 5),
            verticalOrigin: C.VerticalOrigin.BOTTOM, distanceDisplayCondition: new C.DistanceDisplayCondition(0, 600), disableDepthTestDistance: Number.POSITIVE_INFINITY } }));
      });
    }
    function clearPeopleChars() { peopleEnts.forEach(function (e) { viewer.entities.remove(e); }); peopleEnts = []; }
    function nearestPerson() {
      var best = null, bd = 18;
      peopleList.forEach(function (p) {
        var dy = (p.latitude - state.lat) * 111320, dx = (p.longitude - state.lng) * mPerDegLon(state.lat), d = Math.sqrt(dx * dx + dy * dy);
        if (d < bd) { bd = d; best = p; }
      });
      return best;
    }

    // ----- movement -----
    function blocked(lat, lng) {
      var ks = Object.keys(tiles);
      for (var q = 0; q < ks.length; q++) {
        var fs = tiles[ks[q]].footprints;
        for (var k = 0; k < fs.length; k++) {
          var f = fs[k];
          if (lat < f.minLat || lat > f.maxLat || lng < f.minLon || lng > f.maxLon) continue;
          if (pointInPoly(lat, lng, f.pts)) return true;
        }
      }
      return false;
    }
    var last = 0, swingT = 0, nearT = 0;
    function tick() {
      if (!state) return;
      var now = performance.now(), dt = Math.min(.05, (now - last) / 1000); last = now;
      var fwd = (keys.w || keys.arrowup ? 1 : 0) - (keys.s || keys.arrowdown ? 1 : 0) - stick.y;
      var turn = (keys.d || keys.arrowright ? 1 : 0) - (keys.a || keys.arrowleft ? 1 : 0) + stick.x;
      fwd = Math.max(-1, Math.min(1, fwd)); turn = Math.max(-1, Math.min(1, turn));
      state.heading = (state.heading + turn * TURN_RAD * dt + Math.PI * 2) % (Math.PI * 2);
      var speed = (keys.shift ? RUN_MS : WALK_MS) * fwd * dt;
      if (speed !== 0) {
        var e = Math.sin(state.heading) * speed, n = Math.cos(state.heading) * speed;
        var nl = state.lat + n / 111320, no = state.lng + e / mPerDegLon(state.lat);
        if (!blocked(nl, no)) { state.lat = nl; state.lng = no; }
        else if (!blocked(nl, state.lng)) { state.lat = nl; }
        else if (!blocked(state.lat, no)) { state.lng = no; }
        swingT += dt * (keys.shift ? 11 : 7);
        ensureAround();
      } else { swingT *= .9; }
      updateParts(Math.sin(swingT) * (speed !== 0 ? 1 : 0));
      viewer.camera.lookAt(C.Cartesian3.fromDegrees(state.lng, state.lat, 1.5),
        new C.HeadingPitchRange(state.heading, C.Math.toRadians(-32), 15));
      if (now - lastStream > 150) { lastStream = now; stream(); }
      if (now - nearT > 300) { nearT = now; showNear(); }
    }
    function showNear() {
      var best = null, bd = 70;
      Object.keys(tiles).forEach(function (k) { tiles[k].shops.forEach(function (s) {
        var dy = (s.lat - state.lat) * 111320, dx = (s.lon - state.lng) * mPerDegLon(state.lat), d = Math.sqrt(dx * dx + dy * dy);
        if (d < bd) { bd = d; best = s; }
      }); });
      var who = nearestPerson(); state.meet = who;
      if (who) { near.textContent = '👋 ' + who.name + ' is here — press E to meet'; return; }
      near.textContent = best ? '📍 ' + best.name + ' · ' + best.kind + ' · ' + Math.round(bd) + ' m' : '';
    }

    // ----- input -----
    function kd(e) {
      var k = e.key.toLowerCase();
      if (!state) return;
      if (k === 'escape') { stop(); return; }
      if (k === 'e' && state.meet && ui.onMeet) { ui.onMeet(state.meet); return; }
      if (['w', 'a', 's', 'd', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright'].indexOf(k) >= 0) e.preventDefault();
      if (k === 'shift') keys.shift = true; else keys[k] = true;
    }
    function ku(e) { var k = e.key.toLowerCase(); if (k === 'shift') keys.shift = false; else keys[k] = false; }
    window.addEventListener('keydown', kd); window.addEventListener('keyup', ku);
    window.addEventListener('blur', function () { keys = {}; });

    var pad = document.getElementById('stick'), knob = document.getElementById('knob');
    function moveStick(ev) {
      var r = pad.getBoundingClientRect(), t = ev.touches ? ev.touches[0] : ev;
      var x = (t.clientX - r.left - r.width / 2) / (r.width / 2), y = (t.clientY - r.top - r.height / 2) / (r.height / 2);
      var m = Math.sqrt(x * x + y * y); if (m > 1) { x /= m; y /= m; }
      stick.x = x; stick.y = y; knob.style.transform = 'translate(' + (x * 34) + 'px,' + (y * 34) + 'px)';
      ev.preventDefault();
    }
    function endStick() { stick.x = stick.y = 0; knob.style.transform = ''; }
    pad.addEventListener('touchstart', moveStick, { passive: false }); pad.addEventListener('touchmove', moveStick, { passive: false });
    pad.addEventListener('touchend', endStick); pad.addEventListener('pointerdown', function (e) {
      pad.setPointerCapture(e.pointerId); pad.__d = true; moveStick(e);
    });
    pad.addEventListener('pointermove', function (e) { if (pad.__d) moveStick(e); });
    pad.addEventListener('pointerup', function () { pad.__d = false; endStick(); });
    document.getElementById('walkExit').addEventListener('click', function () { stop(); });

    // ----- start / stop -----
    function start(lat, lng) {
      if (state) return;
      state = { lat: lat, lng: lng, heading: 0, orientation: null };
      document.body.classList.add('walking');
      scene.screenSpaceCameraController.enableInputs = false;
      hud.hidden = false; last = performance.now();
      makeAvatar(); buildPeopleChars(); ensureAround();
      scene.preUpdate.addEventListener(tick);
    }
    function stop() {
      if (!state) return;
      scene.preUpdate.removeEventListener(tick);
      var at = { lat: state.lat, lng: state.lng };
      removeAvatar(); clearPeopleChars(); state = null; keys = {}; endStick();
      scene.screenSpaceCameraController.enableInputs = true;
      viewer.camera.lookAtTransform(C.Matrix4.IDENTITY);
      document.body.classList.remove('walking'); hud.hidden = true; near.textContent = ''; status.textContent = '';
      viewer.camera.flyTo({ destination: C.Cartesian3.fromDegrees(at.lng, at.lat - 0.004, 900),
        orientation: { heading: 0, pitch: C.Math.toRadians(-40), roll: 0 }, duration: 1.5 });
    }
    return { setPeople: function (l) { peopleList = l || []; if (state) buildPeopleChars(); }, start: start, stop: stop, active: function () { return !!state; },
      _debug: function () { return { state: state, tiles: Object.keys(tiles).map(function (k) { var t = tiles[k]; return [k, t.footprints.length, t.shops.length]; }) }; } };
  }
  window.KumariWalkInit = init;
})();
