/* People of Kumari: a stylised, walkable 3D Nagercoil.
 * Real OpenStreetMap data (buildings, roads, parks, shops) from OpenFreeMap vector tiles,
 * drawn in a hand-made low-poly style with Three.js. Approved community members stand
 * in the streets as characters. Nothing about a person is invented. */
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

const P = new URLSearchParams(location.search);
const START = { lat: parseFloat(P.get('lat')) || 8.1833, lng: parseFloat(P.get('lng')) || 77.4119 };
const API = P.get('api') || 'https://namma-kumari-api-2kf8.onrender.com/api/v1';
const Z = 14, TILEJSON = 'https://tiles.openfreemap.org/planet';
const M_LAT = 111320, M_LNG = 111320 * Math.cos(START.lat * Math.PI / 180);
const toX = (lng) => (lng - START.lng) * M_LNG, toN = (lat) => (lat - START.lat) * M_LAT;
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
function hash(s) { let h = 7; s = String(s); for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) >>> 0; return h; }
function rnd(n) { const x = Math.sin(n * 12.9898) * 43758.5453; return x - Math.floor(x); }

// ---------- vector tile decoding ----------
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


// ---------- renderer, sky, light ----------
const canvas = $('gl');
let renderer;
try { renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' }); }
catch (e) { $('nogl').hidden = false; $('loader').classList.add('done'); throw e; }
renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2));
renderer.setSize(innerWidth, innerHeight);
const scene = new THREE.Scene();
const skyCanvas = document.createElement('canvas'); skyCanvas.width = 4; skyCanvas.height = 256;
const skyTex = new THREE.CanvasTexture(skyCanvas); skyTex.colorSpace = THREE.SRGBColorSpace; scene.background = skyTex;
scene.fog = new THREE.Fog(0xf0b283, 90, 520);
const hemi = new THREE.HemisphereLight(0xffe2bd, 0x6c5a7c, 1.25); scene.add(hemi);
const sun = new THREE.DirectionalLight(0xffb070, 1.5); sun.position.set(-140, 80, -60); scene.add(sun);
// stars
const starGeo = new THREE.BufferGeometry(), sp = [];
for (let i = 0; i < 700; i++) { const u = Math.random() * 2 - 1, t = Math.random() * 6.283, r = Math.sqrt(1 - u * u); sp.push(r * Math.cos(t) * 900, Math.abs(u) * 900 * .9 + 40, r * Math.sin(t) * 900); }
starGeo.setAttribute('position', new THREE.Float32BufferAttribute(sp, 3));
const stars = new THREE.Points(starGeo, new THREE.PointsMaterial({ color: 0xffffff, size: 3.2, sizeAttenuation: false, transparent: true, opacity: 0, fog: false, depthWrite: false }));
stars.frustumCulled = false; scene.add(stars);
const camera = new THREE.PerspectiveCamera(58, innerWidth / innerHeight, 0.5, 1400);
addEventListener('resize', () => { renderer.setSize(innerWidth, innerHeight); camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix(); });

const ground = new THREE.Mesh(new THREE.PlaneGeometry(6000, 6000).rotateX(-Math.PI / 2), new THREE.MeshLambertMaterial({ color: 0xd9c79c }));
ground.position.y = -0.05; scene.add(ground);

// ---------- materials ----------
const WALLS = ['#ead3b0', '#d98e73', '#cdb06c', '#a9bfd0', '#c9dba9', '#dcc3d8', '#b9514a', '#efe6cf', '#e8b55c', '#8fb8a6'];
function wallMats() {
  return WALLS.map((col, k) => {
    const mk = (lit) => {
      const c = document.createElement('canvas'); c.width = c.height = 512; const x = c.getContext('2d');
      x.fillStyle = lit ? '#000' : col; x.fillRect(0, 0, 512, 512);
      for (let r = 0; r < 4; r++) for (let q = 0; q < 4; q++) {
        const wx = q * 128 + 30, wy = r * 128 + 26, on = rnd(k * 97 + r * 7 + q * 3) < .32;
        if (lit) { if (on) { x.fillStyle = '#ffd27a'; x.fillRect(wx, wy, 68, 62); } continue; }
        x.fillStyle = '#f6f1e6'; x.fillRect(wx - 5, wy - 5, 78, 72);
        x.fillStyle = '#2d405c'; x.fillRect(wx, wy, 68, 62);
        x.fillStyle = 'rgba(255,255,255,.16)'; x.fillRect(wx, wy, 68, 20);
        if (rnd(k * 31 + r * 11 + q) < .4) { x.fillStyle = '#2a2a33'; x.fillRect(wx - 10, wy + 64, 88, 7); }
      }
      const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(1 / 12, 1 / 12.8);
      t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; return t;
    };
    return new THREE.MeshLambertMaterial({ map: mk(false), emissiveMap: mk(true), emissive: 0xffffff, emissiveIntensity: .95 });
  });
}
const WALL_MATS = wallMats();
const ROOF_MAT = new THREE.MeshLambertMaterial({ color: 0x8c8c98 });
const TANK_MAT = new THREE.MeshLambertMaterial({ color: 0x23232b });
const ROAD_MAT = new THREE.MeshLambertMaterial({ color: 0x5b5b68 });
const DASH_MAT = new THREE.MeshBasicMaterial({ color: 0xf3e9c6 });
const PATH_MAT = new THREE.MeshLambertMaterial({ color: 0xc2b08e });
const GRASS_MAT = new THREE.MeshLambertMaterial({ color: 0x78b04e });
const FIELD_MAT = new THREE.MeshLambertMaterial({ color: 0xc9cf86 });
const WOOD_MAT = new THREE.MeshLambertMaterial({ color: 0x4f8f3f });
const WATER_MAT = new THREE.MeshLambertMaterial({ color: 0x5ba9d3 });

// ---------- trees (instanced) ----------
const MAX_TREES = 5000;
const canopyGeo = new THREE.IcosahedronGeometry(1, 1);
const canopy = new THREE.InstancedMesh(canopyGeo, new THREE.MeshLambertMaterial({ flatShading: true }), MAX_TREES * 3);
const trunk = new THREE.InstancedMesh(new THREE.CylinderGeometry(.18, .28, 1, 6).translate(0, .5, 0), new THREE.MeshLambertMaterial({ color: 0x6b4a2b }), MAX_TREES);
canopy.count = 0; trunk.count = 0; canopy.frustumCulled = false; trunk.frustumCulled = false; scene.add(canopy, trunk);
const GREENS = [0x3f8f3a, 0x4a9d3f, 0x2f7d3a, 0x5aa848, 0x3a8a4f], BLOOM = [0xd9503a, 0xe2762f, 0xe8b838];
let nTrees = 0, treeDirty = false; const _m = new THREE.Matrix4(), _q = new THREE.Quaternion(), _s = new THREE.Vector3(), _p = new THREE.Vector3(), _c = new THREE.Color();
function addTree(x, z, seed) {
  if (nTrees >= MAX_TREES) return;
  const s = .85 + rnd(seed) * .7, h = 2.6 * s;
  _p.set(x, 0, z); _s.set(1, h, 1); _m.compose(_p, _q.identity(), _s); trunk.setMatrixAt(nTrees, _m);
  const bloom = rnd(seed + 5) < .12, col = bloom ? BLOOM[Math.floor(rnd(seed + 7) * BLOOM.length)] : GREENS[Math.floor(rnd(seed + 9) * GREENS.length)];
  const blobs = [[0, 0, 0, 2.3], [1.2, -.3, .4, 1.6], [-1.0, -.4, -.6, 1.5]];
  blobs.forEach((b, i) => {
    const r = b[3] * s, k = nTrees * 3 + i;
    _p.set(x + b[0] * s, h + 1.2 * s + b[1] * s, z + b[2] * s); _s.set(r, r * .88, r); _m.compose(_p, _q.identity(), _s);
    canopy.setMatrixAt(k, _m); canopy.setColorAt(k, _c.setHex(col).offsetHSL((rnd(seed + i) - .5) * .02, 0, (rnd(seed + 2 + i) - .5) * .06));
  });
  nTrees++; trunk.count = nTrees; canopy.count = nTrees * 3;
  treeDirty = true;
}


// ---------- time of day ----------
const TOD = [
  { h: 0, top: '#0b1030', mid: '#151a45', low: '#232a5c', fog: '#1a2050', hs: '#4a5890', hg: '#20223a', hi: .6, sun: '#7f8fe0', si: .4, win: 1.5, star: 1, lamp: 1 },
  { h: 5, top: '#2b2f66', mid: '#9a5a85', low: '#f0a07a', fog: '#d08c8c', hs: '#c9a3b8', hg: '#4a4a62', hi: .9, sun: '#ffb79a', si: .9, win: .9, star: .4, lamp: .8 },
  { h: 7.5, top: '#6fb4ee', mid: '#a8d4f2', low: '#f6e6c0', fog: '#d9e4e8', hs: '#fff1d8', hg: '#7d8a70', hi: 1.2, sun: '#ffe0b0', si: 1.4, win: .15, star: 0, lamp: 0 },
  { h: 12, top: '#3d94ec', mid: '#7cc0f5', low: '#cfe9fb', fog: '#cfe6f2', hs: '#ffffff', hg: '#8c9a80', hi: 1.4, sun: '#fff6e0', si: 1.7, win: 0, star: 0, lamp: 0 },
  { h: 16.5, top: '#5aa3e6', mid: '#a7cdea', low: '#f7e0b4', fog: '#e6d9c0', hs: '#ffe9c8', hg: '#85806e', hi: 1.3, sun: '#ffd9a0', si: 1.5, win: .1, star: 0, lamp: 0 },
  { h: 18.2, top: '#3b3a6e', mid: '#b4617f', low: '#f7cf94', fog: '#f0b283', hs: '#ffe2bd', hg: '#6c5a7c', hi: 1.25, sun: '#ffb070', si: 1.5, win: .95, star: .1, lamp: .7 },
  { h: 20.5, top: '#0e1236', mid: '#252a5e', low: '#4b3d78', fog: '#2a2a58', hs: '#6a74b8', hg: '#26263f', hi: .7, sun: '#8090e8', si: .45, win: 1.4, star: .9, lamp: 1 }
];
const lerp = (a, b, t) => a + (b - a) * t, cA = new THREE.Color(), cB = new THREE.Color();
const mix = (a, b, t) => '#' + cA.set(a).lerp(cB.set(b), t).getHexString();
let nightLamp = 0;
function todAt(h) {
  const k = TOD.concat([Object.assign({}, TOD[0], { h: 24 })]); let i = 0; while (i < k.length - 2 && h >= k[i + 1].h) i++;
  const a = k[i], b = k[i + 1], t = Math.max(0, Math.min(1, (h - a.h) / (b.h - a.h)));
  const o = { t }; ['top', 'mid', 'low', 'fog', 'hs', 'hg', 'sun'].forEach((p) => { o[p] = mix(a[p], b[p], t); });
  ['hi', 'si', 'win', 'star', 'lamp'].forEach((p) => { o[p] = lerp(a[p], b[p], t); }); return o;
}
let todMode = 0, todHour = 18.3;
const MODES = [{ n: 'AUTO' }, { n: 'DAWN', h: 5.6 }, { n: 'DAY', h: 12 }, { n: 'DUSK', h: 18.4 }, { n: 'NIGHT', h: 22 }];
function applyTime() {
  const d = new Date(); todHour = MODES[todMode].h != null ? MODES[todMode].h : d.getHours() + d.getMinutes() / 60;
  const o = todAt(todHour), x = skyCanvas.getContext('2d'), g = x.createLinearGradient(0, 0, 0, 256);
  g.addColorStop(0, o.top); g.addColorStop(.5, o.mid); g.addColorStop(1, o.low); x.fillStyle = g; x.fillRect(0, 0, 4, 256); skyTex.needsUpdate = true;
  scene.fog.color.set(o.fog); hemi.color.set(o.hs); hemi.groundColor.set(o.hg); hemi.intensity = o.hi; sun.color.set(o.sun); sun.intensity = o.si;
  if (todHour > 6 && todHour < 18.6) { const a = (todHour - 6) / 12.6 * Math.PI; sun.position.set(-150 * Math.cos(a), 20 + 110 * Math.sin(a), -60); } else sun.position.set(80, 90, 50);
  WALL_MATS.forEach((m) => { m.emissiveIntensity = o.win; }); stars.material.opacity = o.star; nightLamp = o.lamp;
  lampBulb.color.set(mix('#55555a', '#ffd98a', Math.min(1, o.lamp))); ground.material.color.set(mix('#c9b88f', '#5c5a6a', Math.min(1, o.lamp * .8)));
  const hh = Math.floor(todHour), mm = Math.floor((todHour - hh) * 60); $('clock').textContent = '🕒 ' + MODES[todMode].n + ' · ' + String(hh).padStart(2, '0') + ':' + String(mm).padStart(2, '0');
}
$('clock').addEventListener('click', () => { todMode = (todMode + 1) % MODES.length; applyTime(); });
setInterval(() => { if (todMode === 0) applyTime(); }, 20000);

// ---------- street lamps ----------
const lampBulb = new THREE.MeshBasicMaterial({ color: 0x55555a });
const MAX_LAMPS = 900;
const lampPole = new THREE.InstancedMesh(new THREE.CylinderGeometry(.07, .09, 5.2, 6).translate(0, 2.6, 0), new THREE.MeshLambertMaterial({ color: 0x3a3a46 }), MAX_LAMPS);
const lampHead = new THREE.InstancedMesh(new THREE.SphereGeometry(.28, 8, 6).translate(0, 5.3, 0), lampBulb, MAX_LAMPS);
lampPole.count = lampHead.count = 0; lampPole.frustumCulled = lampHead.frustumCulled = false; scene.add(lampPole, lampHead);
let nLamps = 0, lampDirty = false;
function addLamp(x, z) { if (nLamps >= MAX_LAMPS) return; _p.set(x, 0, z); _s.set(1, 1, 1); _m.compose(_p, _q.identity(), _s); lampPole.setMatrixAt(nLamps, _m); lampHead.setMatrixAt(nLamps, _m); nLamps++; lampPole.count = lampHead.count = nLamps; lampDirty = true; }

// ---------- collision index ----------
const CELL = 40, grid = new Map(), allFoot = [];
function inPoly(x, n, pts) {
  let inside = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const xi = pts[i][0], yi = pts[i][1], xj = pts[j][0], yj = pts[j][1];
    if (((yi > n) !== (yj > n)) && (x < (xj - xi) * (n - yi) / (yj - yi) + xi)) inside = !inside;
  }
  return inside;
}
function addFootprint(pts) {
  let x0 = 1e9, x1 = -1e9, n0 = 1e9, n1 = -1e9;
  pts.forEach((p) => { x0 = Math.min(x0, p[0]); x1 = Math.max(x1, p[0]); n0 = Math.min(n0, p[1]); n1 = Math.max(n1, p[1]); });
  const f = { pts, x0, x1, n0, n1 }; allFoot.push(f);
  for (let ix = Math.floor(x0 / CELL); ix <= Math.floor(x1 / CELL); ix++) for (let iz = Math.floor(n0 / CELL); iz <= Math.floor(n1 / CELL); iz++) {
    const k = ix + ',' + iz; (grid.get(k) || grid.set(k, []).get(k)).push(f);
  }
}
function solid(x, n) {   // x east, n north
  const list = grid.get(Math.floor(x / CELL) + ',' + Math.floor(n / CELL)); if (!list) return false;
  for (const f of list) if (x >= f.x0 && x <= f.x1 && n >= f.n0 && n <= f.n1 && inPoly(x, n, f.pts)) return true;
  return false;
}
const R = .5;
const blocked = (x, n) => solid(x, n) || solid(x + R, n) || solid(x - R, n) || solid(x, n + R) || solid(x, n - R);

// ---------- tiles ----------
let tileUrl = null;
const tilesLoaded = new Map();      // key -> state
let pendingB = [], pendingP = [], pendingR = []; const allRoads = [];
const pois = [];
let totalBuilt = 0;
const SKIP = new Set(['parking', 'bus_stop', 'bench', 'toilets', 'waste_basket', 'drinking_water', 'bicycle_parking', 'telephone', 'post_box', 'recycling', 'fountain', 'viewpoint', 'information', 'shelter']);
const CAT = (c) => /school|college|university|kindergarten|library/.test(c) ? '#2563eb' : /office|government|townhall|town_hall|police|courthouse|post|bank|atm|insurance/.test(c) ? '#0f766e' : /hospital|clinic|doctor|pharmacy|dentist/.test(c) ? '#dc2626' : /restaurant|cafe|fast_food|bar|bakery|ice_cream|food/.test(c) ? '#ea580c' : /worship|temple|church|mosque/.test(c) ? '#a16207' : '#7c3aed';
const ROAD_W = { motorway: 11, trunk: 10, primary: 8, secondary: 7, tertiary: 6, minor: 4.6, service: 3.2, residential: 4.6, path: 2, pedestrian: 2.6, track: 2.6, footway: 1.8 };

const lonLatToTile = (lng, lat) => { const n = 2 ** Z, r = lat * Math.PI / 180; return { x: Math.floor((lng + 180) / 360 * n), y: Math.floor((1 - Math.log(Math.tan(r) + 1 / Math.cos(r)) / Math.PI) / 2 * n) }; };
const tileBounds = (x, y) => { const n = 2 ** Z, la = (yy) => Math.atan(Math.sinh(Math.PI * (1 - 2 * yy / n))) * 180 / Math.PI; return { w: x / n * 360 - 180, e: (x + 1) / n * 360 - 180, n: la(y), s: la(y + 1) }; };

async function loadTile(tx, ty) {
  const key = tx + ':' + ty; if (tilesLoaded.has(key)) return; tilesLoaded.set(key, 'loading');
  try {
    if (!tileUrl) tileUrl = (await fetch(TILEJSON).then((r) => r.json())).tiles[0];
    const buf = await fetch(tileUrl.replace('{z}', Z).replace('{x}', tx).replace('{y}', ty)).then((r) => { if (!r.ok) throw new Error('tile'); return r.arrayBuffer(); });
    const L = decodeTile(buf, ['building', 'poi', 'park', 'landcover', 'water', 'transportation']);
    ingest(tx, ty, L); tilesLoaded.set(key, 'ok');
  } catch (e) { tilesLoaded.delete(key); setTimeout(() => loadTile(tx, ty), 2500); }
}
function ingest(tx, ty, L) {
  const b = tileBounds(tx, ty);
  const loc = (pt, ext) => [toX(b.w + pt[0] / ext * (b.e - b.w)), toN(b.n - pt[1] / ext * (b.n - b.s))];
  const polys = (layer, filt) => { const out = []; if (!L[layer]) return out; L[layer].feats.forEach((f) => { if (f.type !== 3 || (filt && !filt(f))) return;
      f.rings.forEach((r) => { if (r.length >= 3 && ringArea(r) < 0) out.push({ pts: r.map((q) => loc(q, L[layer].extent)), p: f.props }); }); }); return out; };
  // buildings -> pending + collision
  polys('building').forEach((o) => {
    const h = Math.max(5, Math.min(o.p.render_height != null ? o.p.render_height : 9, 60)), mh = Math.min(o.p.render_min_height || 0, h - 3);
    addFootprint(o.pts); pendingB.push({ pts: o.pts, h, mh, x: o.pts[0][0], n: o.pts[0][1] });
  });
  // ground cover merged per tile
  const groups = { grass: [], field: [], wood: [], water: [] };
  const flat = (pts, y) => { try { const s = new THREE.Shape(); pts.forEach((p, i) => i ? s.lineTo(p[0], p[1]) : s.moveTo(p[0], p[1])); return new THREE.ShapeGeometry(s).rotateX(-Math.PI / 2).translate(0, y, 0); } catch (e) { return null; } };
  polys('landcover').forEach((o) => { const c = o.p.class;
    if (c === 'wood' || c === 'forest') { const g = flat(o.pts, .03); g && groups.wood.push(g); pendingP.push({ pts: o.pts, dens: 11 }); }
    else if (c === 'farmland') { const g = flat(o.pts, .02); g && groups.field.push(g); }
    else if (c === 'grass' || c === 'wetland') { const g = flat(o.pts, .03); g && groups.grass.push(g); } });
  polys('park').forEach((o) => { const g = flat(o.pts, .04); g && groups.grass.push(g); pendingP.push({ pts: o.pts, dens: 13 }); });
  polys('water').forEach((o) => { const g = flat(o.pts, .05); g && groups.water.push(g); });
  [['grass', GRASS_MAT], ['field', FIELD_MAT], ['wood', WOOD_MAT], ['water', WATER_MAT]].forEach(([k, m]) => { if (groups[k].length) { const mesh = new THREE.Mesh(mergeGeometries(groups[k]), m); scene.add(mesh); } });
  // roads
  if (L.transportation) {
    const pos = [], idx = [], ppos = [], pidx = [], dpos = [], didx = [];
    L.transportation.feats.forEach((f) => { if (f.type !== 2) return; const cls = f.props.class; const w = ROAD_W[cls]; if (!w || f.props.brunnel === 'tunnel') return;
      const isPath = w < 3.5 || cls === 'path' || cls === 'pedestrian' || cls === 'footway' || cls === 'track';
      f.rings.forEach((r) => { if (r.length < 2) return; const pts = r.map((q) => loc(q, L.transportation.extent));
        const P = isPath ? ppos : pos, I = isPath ? pidx : idx;
        { const cum = [0]; for (let q = 1; q < pts.length; q++) cum.push(cum[q - 1] + Math.hypot(pts[q][0] - pts[q - 1][0], pts[q][1] - pts[q - 1][1])); if (cum[cum.length - 1] > 12) allRoads.push({ pts, w, isPath, cum }); }
        for (let i = 0; i + 1 < pts.length; i++) {
          const a = pts[i], c = pts[i + 1], dx = c[0] - a[0], dn = c[1] - a[1], len = Math.hypot(dx, dn); if (len < .01) continue;
          const px = -(-dn) / len * w / 2, pz = dx / len * w / 2, base = P.length / 3;   // perpendicular in world (x, z=-n)
          P.push(a[0] + px, .06, -a[1] + pz, a[0] - px, .06, -a[1] - pz, c[0] + px, .06, -c[1] + pz, c[0] - px, .06, -c[1] - pz);
          I.push(base, base + 1, base + 2, base + 1, base + 3, base + 2, base, base + 2, base + 1, base + 1, base + 2, base + 3);
        }
        if (!isPath && w >= 6) for (let i = 0; i + 1 < pts.length; i++) {   // dashed centre line
          const a = pts[i], c = pts[i + 1], dx = c[0] - a[0], dn = c[1] - a[1], len = Math.hypot(dx, dn); if (len < 4) continue;
          const ux = dx / len, un = dn / len, hx = -un * .12, hz = ux * .12;
          for (let t = 1; t + 2.6 < len; t += 7) { const x0 = a[0] + ux * t, n0 = a[1] + un * t, x1 = a[0] + ux * (t + 2.6), n1 = a[1] + un * (t + 2.6), b = dpos.length / 3;
            dpos.push(x0 + hx, .075, -n0 + hz, x0 - hx, .075, -n0 - hz, x1 + hx, .075, -n1 + hz, x1 - hx, .075, -n1 - hz);
            didx.push(b, b + 1, b + 2, b + 1, b + 3, b + 2, b, b + 2, b + 1, b + 1, b + 2, b + 3); } }
        if (!isPath && w >= 4) pendingR.push({ pts, w, x: pts[0][0], n: pts[0][1] }); }); });
    const mk = (p, i, m) => { if (!p.length) return; const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.setIndex(i); g.computeVertexNormals();
      const nrm = g.attributes.normal; for (let k = 0; k < nrm.count; k++) nrm.setXYZ(k, 0, 1, 0); scene.add(new THREE.Mesh(g, m)); };
    mk(pos, idx, ROAD_MAT); mk(ppos, pidx, PATH_MAT); mk(dpos, didx, DASH_MAT);
  }
  // shops & places
  if (L.poi) L.poi.feats.forEach((f) => { const p = f.props; if (!p.name || !f.rings.length || SKIP.has(p.class) || SKIP.has(p.subclass)) return;
    const q = loc(f.rings[0][0], L.poi.extent); pois.push({ name: p.name, kind: String(p.subclass || p.class || '').replace(/_/g, ' '), cat: CAT(String(p.class || '') + ' ' + String(p.subclass || '')), x: q[0], n: q[1], id: pois.length }); });
}

// ---------- streaming builders ----------
const wallGroups = []; for (let i = 0; i < WALL_MATS.length; i++) wallGroups.push([]);
function buildBatch(px, pn, radius, max) {
  const r2 = radius * radius; let built = 0; const roofs = [], tanks = [];
  const keep = [];
  for (const it of pendingB) {
    if (built >= max || (it.x - px) ** 2 + (it.n - pn) ** 2 > r2) { keep.push(it); continue; }
    built++;
    try {
      const s = new THREE.Shape(); it.pts.forEach((p, i) => i ? s.lineTo(p[0], p[1]) : s.moveTo(p[0], p[1]));
      const g = new THREE.ExtrudeGeometry(s, { depth: it.h - it.mh, bevelEnabled: false }); g.rotateX(-Math.PI / 2); g.translate(0, it.mh, 0);
      const caps = g.groups[0], sides = g.groups[1], part = (grp) => { const o = new THREE.BufferGeometry();
        ['position', 'normal', 'uv'].forEach((nme) => { const a = g.attributes[nme], k = a.itemSize; o.setAttribute(nme, new THREE.BufferAttribute(a.array.slice(grp.start * k, (grp.start + grp.count) * k), k)); }); return o; };
      const st = hash(Math.round(it.x * 3) + ',' + Math.round(it.n * 3)) % WALL_MATS.length;
      wallGroups[st].push(part(sides)); roofs.push(part(caps)); g.dispose();
      if (it.h > 6 && hash(Math.round(it.x) + ':' + Math.round(it.n)) % 3 === 0) {
        let cx = 0, cn = 0; it.pts.forEach((p) => { cx += p[0]; cn += p[1]; }); cx /= it.pts.length; cn /= it.pts.length;
        if (inPoly(cx, cn, it.pts)) tanks.push(new THREE.CylinderGeometry(.8, .8, 1.3, 8).translate(cx, it.h + .65, -cn));
      }
    } catch (e) {}
  }
  pendingB = keep;
  wallGroups.forEach((list, i) => { if (list.length) { scene.add(new THREE.Mesh(mergeGeometries(list), WALL_MATS[i])); list.length = 0; } });
  if (roofs.length) scene.add(new THREE.Mesh(mergeGeometries(roofs), ROOF_MAT));
  if (tanks.length) scene.add(new THREE.Mesh(mergeGeometries(tanks), TANK_MAT));
  totalBuilt += built; return built;
}
function streamTrees(px, pn, radius) {
  const r2 = radius * radius, keepP = [], keepR = [];
  for (const it of pendingP) {
    const c = it.pts[0]; if ((c[0] - px) ** 2 + (c[1] - pn) ** 2 > r2) { keepP.push(it); continue; }
    let x0 = 1e9, x1 = -1e9, n0 = 1e9, n1 = -1e9; it.pts.forEach((p) => { x0 = Math.min(x0, p[0]); x1 = Math.max(x1, p[0]); n0 = Math.min(n0, p[1]); n1 = Math.max(n1, p[1]); });
    let cnt = 0; const seed = Math.abs(Math.floor(x0 * 7 + n0 * 3));
    for (let x = x0; x < x1 && cnt < 140; x += it.dens) for (let n = n0; n < n1 && cnt < 140; n += it.dens) {
      const jx = x + (rnd(x * 3.1 + seed) - .5) * it.dens, jn = n + (rnd(n * 2.7 + seed) - .5) * it.dens;
      if (inPoly(jx, jn, it.pts) && !solid(jx, jn)) { addTree(jx, -jn, seed + cnt); cnt++; } }
  }
  pendingP = keepP;
  for (const it of pendingR) {
    const near = it.pts.some((p) => (p[0] - px) ** 2 + (p[1] - pn) ** 2 < r2); if (!near) { keepR.push(it); continue; }
    let acc = 0, side = 1;
    for (let i = 0; i + 1 < it.pts.length; i++) {
      const a = it.pts[i], c = it.pts[i + 1], dx = c[0] - a[0], dn = c[1] - a[1], len = Math.hypot(dx, dn); if (len < 1) continue;
      for (let t = acc; t < len; t += 13) {
        const sd = Math.floor(a[0] * 5 + a[1] * 3 + t); side = -side;
        if (Math.floor(t / 13) % 3 === 0) { const lx = a[0] + dx / len * t + (-dn / len) * (it.w / 2 + 1) * -side, ln = a[1] + dn / len * t + (dx / len) * (it.w / 2 + 1) * -side; if (!solid(lx, ln)) addLamp(lx, -ln); }
        if (rnd(sd) > .8) continue;
        const off = it.w / 2 + 2.4, tx = a[0] + dx / len * t + (-dn / len) * off * side, tn = a[1] + dn / len * t + (dx / len) * off * side;
        if (!solid(tx, tn) && !solid(tx + 2, tn) && !solid(tx - 2, tn)) addTree(tx, -tn, sd);
        else if (rnd(sd + 3) < .3) addLamp(tx, -tn);
      }
      acc = ((len - acc) % 13 + 13) % 13;
    }
  }
  pendingR = keepR;
}

// ---------- characters ----------
function makeChar(shirt, pants, skin, pack) {
  const g = new THREE.Group(), mat = (c) => new THREE.MeshLambertMaterial({ color: c, flatShading: true });
  const box = (w, h, d, c, x, y, z) => { const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat(c)); m.position.set(x, y, z); return m; };
  const torso = box(.55, .72, .32, shirt, 0, 1.12, 0), head = new THREE.Mesh(new THREE.SphereGeometry(.24, 10, 8), mat(skin)); head.position.y = 1.72;
  const hair = new THREE.Mesh(new THREE.SphereGeometry(.25, 10, 8, 0, Math.PI * 2, 0, Math.PI / 2), mat(0x2b2230)); hair.position.y = 1.76;
  const mkLimb = (w, h, c, x, y) => { const pv = new THREE.Group(); pv.position.set(x, y, 0); const m = box(w, h, w, c, 0, -h / 2, 0); pv.add(m); return pv; };
  g.userData.legL = mkLimb(.22, .8, pants, -.15, .8); g.userData.legR = mkLimb(.22, .8, pants, .15, .8);
  g.userData.armL = mkLimb(.16, .7, shirt, -.38, 1.46); g.userData.armR = mkLimb(.16, .7, shirt, .38, 1.46);
  g.add(torso, head, hair, g.userData.legL, g.userData.legR, g.userData.armL, g.userData.armR);
  if (pack) g.add(box(.42, .5, .2, pack, 0, 1.15, -.26));
  return g;
}
function label(text, bg, fs = 30) {
  const c = document.createElement('canvas'), x = c.getContext('2d'); x.font = `800 ${fs}px 'Barlow Condensed', Impact, sans-serif`;
  const w = Math.ceil(x.measureText(text).width) + 36; c.width = w; c.height = fs + 22; x.font = `800 ${fs}px 'Barlow Condensed', Impact, sans-serif`;
  x.fillStyle = bg; x.fillRect(0, 0, w, c.height); x.fillStyle = '#fff'; x.textBaseline = 'middle'; x.fillText(text, 18, c.height / 2 + 2);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
  const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: t, depthTest: false, transparent: true, fog: false })); sp.scale.set(w / 26, c.height / 26, 1); sp.renderOrder = 10; return sp;
}

// ---------- player ----------
const me = makeChar(0x7c3aed, 0x2f3b52, 0xf0c7a0, 0xffa85c); scene.add(me);
const state = { x: 0, n: 0, yaw: 0, cam: 0, pitch: .5, dist: 10, moving: false, t: 0 };
const keys = {}; const stick = { x: 0, y: 0 };
addEventListener('keydown', (e) => { const k = e.key.toLowerCase(); keys[k] = true; if (k === 'e') tryMeet(); if (k === 'escape') $('card').hidden = true; if (['arrowup', 'arrowdown', 'arrowleft', 'arrowright', ' '].includes(k)) e.preventDefault(); });
addEventListener('keyup', (e) => { keys[e.key.toLowerCase()] = false; });
addEventListener('blur', () => { for (const k in keys) keys[k] = false; });
let drag = null;
canvas.addEventListener('pointerdown', (e) => { drag = { x: e.clientX, y: e.clientY }; canvas.setPointerCapture(e.pointerId); });
canvas.addEventListener('pointermove', (e) => { if (!drag) return; state.cam -= (e.clientX - drag.x) * .006; state.pitch = Math.max(.12, Math.min(1.1, state.pitch + (e.clientY - drag.y) * .004)); drag = { x: e.clientX, y: e.clientY }; });
canvas.addEventListener('pointerup', () => { drag = null; });
canvas.addEventListener('wheel', (e) => { state.dist = Math.max(4, Math.min(22, state.dist + e.deltaY * .01)); e.preventDefault(); }, { passive: false });
const pad = $('stick'), knob = $('knob'); let padOn = false;
function movePad(e) { const r = pad.getBoundingClientRect(); let x = (e.clientX - r.left - r.width / 2) / (r.width / 2), y = (e.clientY - r.top - r.height / 2) / (r.height / 2); const m = Math.hypot(x, y); if (m > 1) { x /= m; y /= m; } stick.x = x; stick.y = y; knob.style.transform = `translate(${x * 36}px,${y * 36}px)`; }
pad.addEventListener('pointerdown', (e) => { padOn = true; pad.setPointerCapture(e.pointerId); movePad(e); e.stopPropagation(); });
pad.addEventListener('pointermove', (e) => { if (padOn) movePad(e); });
pad.addEventListener('pointerup', () => { padOn = false; stick.x = stick.y = 0; knob.style.transform = ''; });
$('invite').addEventListener('click', () => {
  const url = location.origin + '/?join=1', text = 'I am putting myself on the People of Kumari map. Join the city of Nagercoil and Kanyakumari:';
  if (navigator.share) { navigator.share({ title: 'People of Kumari', text, url }).catch(() => {}); return; }
  window.open('https://www.linkedin.com/sharing/share-offsite/?url=' + encodeURIComponent(url), '_blank', 'noopener');
});
$('meet').addEventListener('click', () => tryMeet());
$('cardx').addEventListener('click', () => { $('card').hidden = true; });


// ---------- city quests ----------
const QUESTS = [
  { id: 'explore', t: 'Explorer', d: 'Discover 5 places', n: 5 },
  { id: 'scholar', t: 'Scholar', d: 'Visit 2 schools or colleges', n: 2, cat: '#2563eb' },
  { id: 'foodie', t: 'Foodie', d: 'Find 2 food spots', n: 2, cat: '#ea580c' },
  { id: 'care', t: 'Care', d: 'Find a hospital or pharmacy', n: 1, cat: '#dc2626' },
  { id: 'social', t: 'Social', d: 'Meet 3 residents', n: 3 },
  { id: 'rider', t: 'Rider', d: 'Unlock the car', n: 1 },
  { id: 'tourist', t: 'Tourist', d: 'Visit 2 popular spots', n: 2 },
  { id: 'gem', t: 'Gem hunter', d: 'Find 1 hidden spot', n: 1 },
];
let qp = {}, met = new Set();
try { qp = JSON.parse(localStorage.getItem('kumari_quests') || '{}') || {}; met = new Set(JSON.parse(localStorage.getItem('kumari_met') || '[]')); } catch (e) {}
function saveQ() { try { localStorage.setItem('kumari_quests', JSON.stringify(qp)); localStorage.setItem('kumari_met', JSON.stringify([...met])); } catch (e) {} }
function renderQuests() {
  const done = QUESTS.filter((q) => (qp[q.id] || 0) >= q.n).length;
  $('quests').innerHTML = `<b>QUESTS ${done}/${QUESTS.length}</b>` + QUESTS.map((q) => { const v = Math.min(q.n, qp[q.id] || 0), ok = v >= q.n;
    return `<div class="${ok ? 'ok' : ''}"><span>${ok ? '✅' : '⭐'} ${q.t}</span><small>${q.d} · ${v}/${q.n}</small></div>`; }).join('');
}
function bump(id) {
  const q = QUESTS.find((x) => x.id === id); if (!q || (qp[id] || 0) >= q.n) return;
  qp[id] = (qp[id] || 0) + 1; saveQ();
  if (qp[id] >= q.n) { xp += 50; renderXp(); toast('🏆 QUEST COMPLETE · ' + q.t + '\n+50 XP'); }
  renderQuests();
}
const activeCat = () => { const q = QUESTS.find((x) => x.cat && (qp[x.id] || 0) < x.n); return q ? q.cat : null; };

// ---------- tourism spots (popular + hidden) ----------
let spots = [];
const ARROWS = ['⬆️', '↗️', '➡️', '↘️', '⬇️', '↙️', '⬅️', '↖️'];
async function loadSpots() {
  try { const r = await fetch('spots.json?v=1'); spots = (await r.json()).map((q) => ({ ...q, x: toX(q.lng), n: toN(q.lat) })); } catch (e) { return; }
  spots.forEach((q) => {
    const hid = q.type === 'hidden', col = hid ? 0x19c3a6 : 0xf5b301;
    const beam = new THREE.Mesh(new THREE.CylinderGeometry(1.3, 1.3, 120, 14, 1, true), new THREE.MeshBasicMaterial({ color: col, transparent: true, opacity: .3, depthWrite: false, fog: false, side: THREE.DoubleSide }));
    beam.position.set(q.x, 60, -q.n);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(3.4, .28, 8, 28), new THREE.MeshBasicMaterial({ color: col, fog: false })); ring.rotation.x = Math.PI / 2; ring.position.set(q.x, .35, -q.n);
    const tag = label((hid ? '💎 ' : '⭐ ') + q.name, hid ? 'rgba(13,148,136,.95)' : 'rgba(176,118,0,.95)', 34); tag.position.set(q.x, 16, -q.n);
    scene.add(beam, ring, tag); q.obj = { beam, ring, tag };
  });
  renderSpotList('popular');
  const want = P.get('spot'), t = want && spots.find((q) => q.id === want); if (t) toast((t.type === 'hidden' ? '💎 ' : '⭐ ') + 'Welcome to ' + t.name);
}
function spotCard(q) {
  const hid = q.type === 'hidden';
  $('cardbody').innerHTML = `<h2>${hid ? '💎' : '⭐'} ${esc(q.name)}</h2><p class="sub">${esc(q.blurb)}</p><p><span class="tag">${hid ? 'Hidden spot' : 'Popular spot'}</span><span class="tag">${esc(q.kind)}</span><span class="tag">📍 ${esc(q.area)}</span></p><a class="btn" target="_blank" rel="noopener noreferrer" href="https://www.google.com/maps/dir/?api=1&destination=${q.lat},${q.lng}">Directions</a>`;
  $('card').hidden = false;
}
function distKm(lat, lng) { const cl = START.lat + state.n / M_LAT, cg = START.lng + state.x / M_LNG, dy = (lat - cl) * 111.32, dx = (lng - cg) * 111.32 * Math.cos(cl * Math.PI / 180); return Math.hypot(dx, dy); }
function renderSpotList(tab) {
  const rows = spots.filter((q) => tab === 'all' || q.type === tab).map((q) => ({ q, d: distKm(q.lat, q.lng) })).sort((a, b) => a.d - b.d);
  $('spotrows').innerHTML = rows.map(({ q, d }) => `<div class="row"><div><b>${q.type === 'hidden' ? '💎' : '⭐'} ${esc(q.name)}</b><small>${esc(q.kind)} · ${esc(q.area)} · ${d < 1 ? Math.round(d * 1000) + ' m' : d.toFixed(1) + ' km'}</small></div><a href="index.html?lat=${q.lat}&lng=${q.lng}&spot=${q.id}">GO</a></div>`).join('');
  document.querySelectorAll('#spottabs button').forEach((b) => b.classList.toggle('on', b.dataset.t === tab));
}
$('spotbtn').addEventListener('click', () => { const p = $('spotlist'); p.hidden = !p.hidden; if (!p.hidden) renderSpotList(document.querySelector('#spottabs button.on')?.dataset.t || 'popular'); });
$('spottabs').addEventListener('click', (e) => { const t = e.target.dataset && e.target.dataset.t; if (t) renderSpotList(t); });
$('quests').addEventListener('click', () => $('quests').classList.toggle('open'));
$('spotx').addEventListener('click', () => { $('spotlist').hidden = true; });
function updateSpotNav() {
  if (!spots.length) return; let b = null, bd = 1e9; spots.forEach((q) => { const d = Math.hypot(q.x - state.x, q.n - state.n); if (d < bd) { bd = d; b = q; } });
  const el = $('spotnav'); if (!b || bd > 6000) { el.textContent = ''; return; }
  const phi = Math.atan2(-state.n - camera.position.z, state.x - camera.position.x), a = Math.atan2(-(b.n - state.n), b.x - state.x) - phi, i = Math.round((((a % 6.2832) + 6.2832) % 6.2832) / .7854) % 8;
  el.textContent = `${b.type === 'hidden' ? '💎' : '⭐'} ${b.name} · ${bd < 1000 ? Math.round(bd) + ' m' : (bd / 1000).toFixed(1) + ' km'} ${ARROWS[i]}`;
}

// ---------- discovery XP ----------
let found = new Set(), xp = 0;
try { found = new Set(JSON.parse(localStorage.getItem('kumari_found') || '[]')); xp = [...found].reduce((t, k) => t + (k.startsWith('spot:') ? 30 : 10), 0); } catch (e) {}
function renderXp() { $('xp').textContent = 'LVL ' + (Math.floor(xp / 100) + 1) + ' · ' + [...found].filter((k) => !k.startsWith('spot:')).length + ' places · ' + [...found].filter((k) => k.startsWith('spot:')).length + ' spots'; }
function discoverSpots() {
  spots.forEach((q) => { const k = 'spot:' + q.id; if (found.has(k) || Math.hypot(q.x - state.x, q.n - state.n) > 38) return;
    found.add(k); const hid = q.type === 'hidden'; xp += hid ? 60 : 30; renderXp(); bump(hid ? 'gem' : 'tourist'); spotCard(q);
    toast((hid ? '💎 HIDDEN SPOT FOUND' : '⭐ POPULAR SPOT') + '\n' + q.name + '  +' + (hid ? 60 : 30) + ' XP');
    try { localStorage.setItem('kumari_found', JSON.stringify([...found])); } catch (e) {} });
}
function discover() {
  discoverSpots();
  pois.forEach((q) => { if (found.has(q.name + q.id) || Math.hypot(q.x - state.x, q.n - state.n) > 28) return;
    found.add(q.name + q.id); bump('explore'); QUESTS.forEach((qq) => { if (qq.cat === q.cat) bump(qq.id); }); const lvl = Math.floor(xp / 100); xp += 10; renderXp(); toast('📍 Discovered ' + q.name + '  +10 XP' + (Math.floor(xp / 100) > lvl ? '\n⭐ LEVEL UP' : ''));
    try { localStorage.setItem('kumari_found', JSON.stringify([...found])); } catch (e) {} });
}

// ---------- GTA-style minimap ----------
const mini = $('mini'), mctx = mini.getContext('2d'); let miniR = 190, miniTick = 0;
mini.addEventListener('click', () => { miniR = miniR === 190 ? 380 : miniR === 380 ? 110 : 190; });
function drawMini() {
  const S = mini.width, h = S / 2, k = (h - 6) / miniR, night = nightLamp > .5;
  const fx = state.x - camera.position.x, fz = -state.n - camera.position.z, phi = Math.atan2(fz, fx);
  mctx.clearRect(0, 0, S, S); mctx.save(); mctx.beginPath(); mctx.arc(h, h, h - 4, 0, 6.2832); mctx.clip();
  mctx.fillStyle = night ? '#1d2a2a' : '#3d5a45'; mctx.fillRect(0, 0, S, S);
  mctx.translate(h, h); mctx.rotate(-Math.PI / 2 - phi);
  const X = (x) => (x - state.x) * k, Y = (n) => (state.n - n) * k, lim = miniR * 1.5;
  // buildings
  mctx.fillStyle = night ? '#2b3a3a' : '#59705e';
  for (const f of allFoot) { if (f.x1 < state.x - lim || f.x0 > state.x + lim || f.n1 < state.n - lim || f.n0 > state.n + lim) continue;
    mctx.beginPath(); f.pts.forEach((p, i) => i ? mctx.lineTo(X(p[0]), Y(p[1])) : mctx.moveTo(X(p[0]), Y(p[1]))); mctx.closePath(); mctx.fill(); }
  // roads
  mctx.lineCap = 'round'; mctx.lineJoin = 'round';
  for (const r of allRoads) { let vis = false; for (let i = 0; i < r.pts.length; i += 2) { const p = r.pts[i]; if (Math.abs(p[0] - state.x) < lim && Math.abs(p[1] - state.n) < lim) { vis = true; break; } } if (!vis) continue;
    mctx.strokeStyle = r.isPath ? (night ? '#566' : '#b7b08c') : (night ? '#8f98a3' : '#e9e6da'); mctx.lineWidth = Math.max(r.isPath ? 1.2 : 2.2, r.w * k * .85);
    mctx.beginPath(); r.pts.forEach((p, i) => i ? mctx.lineTo(X(p[0]), Y(p[1])) : mctx.moveTo(X(p[0]), Y(p[1]))); mctx.stroke(); }
  const dot = (x, n, c, rad, ring) => { const px = X(x), py = Y(n); if (px * px + py * py > (h - 8) * (h - 8)) return; mctx.beginPath(); mctx.arc(px, py, rad, 0, 6.2832); mctx.fillStyle = c; mctx.fill(); if (ring) { mctx.lineWidth = 1.6; mctx.strokeStyle = '#fff'; mctx.stroke(); } };
  const ac = activeCat();
  if (ac) { const tg = pois.filter((q) => q.cat === ac && !found.has(q.name + q.id)).sort((a, b) => Math.hypot(a.x - state.x, a.n - state.n) - Math.hypot(b.x - state.x, b.n - state.n)).slice(0, 3);
    tg.forEach((q) => { let px = X(q.x), py = Y(q.n); const m = Math.hypot(px, py), edge = h - 16; if (m > edge) { px *= edge / m; py *= edge / m; }
      const pulse = 1 + Math.sin(state.t * 5) * .18; mctx.save(); mctx.translate(px, py); mctx.rotate(.785); mctx.scale(pulse, pulse); mctx.fillStyle = '#ffd23f'; mctx.fillRect(-7, -7, 14, 14); mctx.lineWidth = 2.4; mctx.strokeStyle = '#0e0b16'; mctx.strokeRect(-7, -7, 14, 14); mctx.restore(); }); }
  pois.forEach((q) => { if (Math.abs(q.x - state.x) < lim && Math.abs(q.n - state.n) < lim) dot(q.x, q.n, q.cat, 5, true); });
  spots.forEach((q) => { const dd = Math.hypot(q.x - state.x, q.n - state.n); if (dd > 2200) return; let px = X(q.x), py = Y(q.n); const m = Math.hypot(px, py), edge = h - 14; if (m > edge) { px *= edge / m; py *= edge / m; }
    mctx.save(); mctx.translate(px, py); mctx.beginPath(); for (let i = 0; i < 10; i++) { const r = i % 2 ? 5 : 11, an = -1.5708 + i * .6283; mctx.lineTo(Math.cos(an) * r, Math.sin(an) * r); } mctx.closePath();
    mctx.fillStyle = q.type === 'hidden' ? '#19c3a6' : '#f5b301'; mctx.fill(); mctx.lineWidth = 2; mctx.strokeStyle = '#0e0b16'; mctx.stroke(); mctx.restore(); });
  agents.forEach((a) => { if (a.kind === 'veh' && a.road && a.obj.visible) dot(a.obj.position.x, -a.obj.position.z, '#ffd23f', 3.4, false); });
  people.forEach((q) => dot(q.x, q.n, q.p.demo ? '#c084fc' : '#ff4d8d', 5.5, true));
  mctx.restore();
  // player arrow (always pointing where you face)
  mctx.save(); mctx.translate(h, h); mctx.rotate(Math.atan2(Math.cos(state.yaw), Math.sin(state.yaw)) - phi);
  mctx.beginPath(); mctx.moveTo(0, -13); mctx.lineTo(9, 10); mctx.lineTo(0, 5); mctx.lineTo(-9, 10); mctx.closePath(); mctx.fillStyle = '#c8ff4d'; mctx.fill(); mctx.lineWidth = 2.2; mctx.strokeStyle = '#0e0b16'; mctx.stroke(); mctx.restore();
  // north marker
  const na = -Math.PI - phi, nx = h + Math.cos(na) * (h - 22), ny = h + Math.sin(na) * (h - 22);
  mctx.beginPath(); mctx.arc(nx, ny, 11, 0, 6.2832); mctx.fillStyle = '#ff3b5c'; mctx.fill(); mctx.fillStyle = '#fff'; mctx.font = '800 15px sans-serif'; mctx.textAlign = 'center'; mctx.textBaseline = 'middle'; mctx.fillText('N', nx, ny + 1);
}

// ---------- vehicles: unlocked by steps walked ----------
const VEH = [
  { id: 'walk', icon: '🚶', name: 'Walking', at: 0, speed: 4.6, run: 9 },
  { id: 'scooty', icon: '🛵', name: 'Scooty', at: 10, speed: 9, run: 12 },
  { id: 'bike', icon: '🏍️', name: 'Bike', at: 20, speed: 14, run: 18 },
  { id: 'car', icon: '🚗', name: 'Car', at: 30, speed: 20, run: 26 }
];
const STEP_M = 0.75;
let steps = 0, unlocked = 1, cur = 0;
const wheels = [];
function createRide(id, color) {
  const g = new THREE.Group(), mat = (c) => new THREE.MeshLambertMaterial({ color: c, flatShading: true }); g.userData.wheels = [];
  const add = (geo, c, x, y, z) => { const m = new THREE.Mesh(geo, mat(c)); m.position.set(x, y, z); g.add(m); return m; };
  const wheel = (r, x, z) => { const m = add(new THREE.CylinderGeometry(r, r, .16, 12).rotateZ(Math.PI / 2), 0x1b1b22, x, r, z); g.userData.wheels.push(m); return m; };
  if (id === 'scooty') { add(new THREE.BoxGeometry(.5, .3, 1.5), color || 0xff4d8d, 0, .5, 0); add(new THREE.BoxGeometry(.5, .5, .3), color || 0xff4d8d, 0, .85, .55); add(new THREE.BoxGeometry(.7, .08, .08), 0x222222, 0, 1.15, .55); wheel(.3, 0, .6); wheel(.3, 0, -.6); }
  else if (id === 'bike') { add(new THREE.BoxGeometry(.3, .35, 1.7), color || 0x22b8cf, 0, .65, 0); add(new THREE.BoxGeometry(.5, .3, .55), 0x222230, 0, .9, -.1); add(new THREE.BoxGeometry(.8, .08, .08), 0x222222, 0, 1.2, .7); wheel(.36, 0, .75); wheel(.36, 0, -.75); }
  else if (id === 'auto') { add(new THREE.BoxGeometry(1.35, .8, 2.2), 0xf2c400, 0, .85, -.1); add(new THREE.BoxGeometry(1.35, .12, 2.3), 0x1d6b3a, 0, 1.75, -.1); add(new THREE.BoxGeometry(1.2, .85, .1), 0x2d405c, 0, 1.3, .98); wheel(.3, 0, 1.0); wheel(.32, -.6, -.8); wheel(.32, .6, -.8); }
  else { add(new THREE.BoxGeometry(1.9, .6, 4), color || 0xf9a826, 0, .75, 0); add(new THREE.BoxGeometry(1.7, .6, 2), color || 0xffd27a, 0, 1.3, -.2); add(new THREE.BoxGeometry(1.5, .45, 1.6), 0x2d405c, 0, 1.36, -.2); [[-.95, 1.3], [.95, 1.3], [-.95, -1.3], [.95, -1.3]].forEach(([x, z]) => wheel(.42, x, z)); }
  return g;
}
function makeVehicle(id) { const g = createRide(id); g.visible = false; scene.add(g); return g; }
const vehicles = { scooty: makeVehicle('scooty'), bike: makeVehicle('bike'), car: makeVehicle('car') };
function setVehicle(i) {
  cur = i; Object.keys(vehicles).forEach((k) => { vehicles[k].visible = VEH[i].id === k; });
  const seat = { walk: 0, scooty: .35, bike: .45, car: .55 }[VEH[i].id]; me.userData.seat = seat;
  [...document.querySelectorAll('#veh button')].forEach((b, k) => b.classList.toggle('on', k === i));
}
function renderVehBar() {
  const bar = $('veh'); bar.innerHTML = '';
  VEH.forEach((v, i) => { const b = document.createElement('button'); b.textContent = v.icon; b.title = v.name + (i < unlocked ? '' : ' (walk ' + v.at + ' steps)');
    b.disabled = i >= unlocked; b.addEventListener('click', () => setVehicle(i)); bar.appendChild(b); });
  setVehicle(cur);
}
function toast(t) { const n = $('toast'); n.textContent = t; n.classList.add('show'); clearTimeout(toast.t); toast.t = setTimeout(() => n.classList.remove('show'), 3500); }
function addSteps(m) {
  steps += m / STEP_M; $('steps').textContent = Math.floor(steps) + ' steps';
  while (unlocked < VEH.length && steps >= VEH[unlocked].at) { unlocked++; renderVehBar(); if (VEH[unlocked - 1].id === 'car') bump('rider'); toast(VEH[unlocked - 1].icon + ' ' + VEH[unlocked - 1].name + ' unlocked! Tap it or press V'); }
}
addEventListener('keydown', (e) => { if (e.key.toLowerCase() === 'v') setVehicle((cur + 1) % unlocked); });

// ---------- people ----------
const people = [];
const OUTFITS = [0xff4d8d, 0x22b8cf, 0xf59e0b, 0x10b981, 0x6366f1, 0xef4444];
async function loadPeople(attempt = 0) {
  try {
    const r = await fetch(API + '/city/people'); if (!r.ok) throw new Error('api ' + r.status);
    const list = await r.json(); if (!Array.isArray(list)) throw new Error('bad');
    list.forEach((p) => {
      const sd = hash(p.id || p.name), ch = makeChar(OUTFITS[sd % OUTFITS.length], 0x3a3f52, 0xe9b98f, null);
      const x = toX(p.longitude), n = toN(p.latitude); ch.position.set(x, 0, -n); ch.rotation.y = (sd % 628) / 100; scene.add(ch);
      const tag = label(p.name, 'rgba(255,77,141,.92)'); tag.position.set(x, 2.9, -n); scene.add(tag);
      people.push({ p, x, n, ch, phase: sd % 10 });
    });
    $('note').textContent = list.length ? '' : 'Only demo residents so far. Real people appear once they join and are approved: open the app and tap “Put me on the map”.';
  } catch (e) {
    if (attempt < 6) { $('note').textContent = 'Waking up the community…'; setTimeout(() => loadPeople(attempt + 1), 5000); }
    else $('note').textContent = 'Could not load people right now.';
  }
}

// ---------- demo residents (placeholders, NOT real people) ----------
const DEMO = [['Anbu', 'Baker'], ['Meena', 'Teacher'], ['Karthik', 'Auto driver'], ['Divya', 'Nurse'], ['Selvam', 'Fisherman'], ['Priya', 'Student'],
  ['Arun', 'Mobile shop owner'], ['Lakshmi', 'Tailor'], ['Vimal', 'Photographer'], ['Janani', 'Doctor'], ['Raj', 'Coconut seller'], ['Kavya', 'Designer'], ['Suresh', 'Bank clerk'], ['Nila', 'Artist'],
  ['Murugan', 'Bus conductor'], ['Revathi', 'Flower seller'], ['Ganesh', 'Software engineer'], ['Fathima', 'Lecturer'], ['Benny', 'Boat captain'], ['Sangeetha', 'Pharmacist'], ['Dinesh', 'Cyclist'],
  ['Mary', 'Shop keeper'], ['Hari', 'Tea master'], ['Pooja', 'Journalist'], ['Ismail', 'Fruit vendor'], ['Sharmila', 'Yoga trainer'], ['Joseph', 'Carpenter'], ['Deepa', 'Accountant'],
  ['Ravi', 'Traffic police'], ['Anitha', 'School principal'], ['Kumar', 'Electrician'], ['Sathya', 'Dancer'], ['Moses', 'Guide'], ['Bharathi', 'Poet'], ['Vignesh', 'Gamer'], ['Tamil', 'Musician']];
const OWNERS = ['Mani', 'Kala', 'Sundar', 'Rani', 'Babu', 'Geetha', 'Jothi', 'Pandi', 'Vasanth', 'Amudha', 'Siva', 'Malar', 'Prabhu', 'Selvi', 'Gopi', 'Uma', 'Ashok', 'Radha', 'Nandha', 'Kamala', 'Bala', 'Indira', 'Sakthi', 'Valli'];
function placeDemo(id, name, headline, building, x, n, i) {
  const ch = makeChar(OUTFITS[i % OUTFITS.length], 0x3a3f52, [0xe9b98f, 0xd9a273, 0xc58c5e][i % 3], null); ch.position.set(x, 0, -n); ch.rotation.y = rnd(i + 3) * 6.28; scene.add(ch);
  const tag = label(name + ' · demo', 'rgba(90,96,120,.92)'); tag.position.set(x, 2.9, -n); scene.add(tag);
  people.push({ p: { id, name, headline, town: 'Nagercoil', building, link: '', demo: true }, x, n, ch, phase: i });
}
function spawnShopkeepers() {
  const near = pois.filter((q) => Math.hypot(q.x - state.x, q.n - state.n) < 420).sort((a, b) => Math.hypot(a.x - state.x, a.n - state.n) - Math.hypot(b.x - state.x, b.n - state.n)).slice(0, 28);
  near.forEach((q, i) => { const spots = [[3, 0], [-3, 0], [0, 3], [0, -3], [4, 4], [-4, -4]]; for (const o of spots) { const x = q.x + o[0], n = q.n + o[1]; if (!solid(x, n)) { placeDemo('owner' + q.id, OWNERS[i % OWNERS.length], q.kind + ' · ' + q.name, 'Demo profile', x, n, i + 40); return; } } });
}
function spawnDemo() {
  const roads = pendingR.slice().filter((r) => Math.hypot(r.x - state.x, r.n - state.n) < 400); if (!roads.length) return;
  DEMO.forEach((d, i) => {
    const r = roads[(i * 7 + 3) % roads.length], pt = r.pts[Math.floor(rnd(i * 5 + 1) * r.pts.length)]; if (!pt || solid(pt[0], pt[1])) return;
    placeDemo('demo' + i, d[0], d[1], 'Demo profile', pt[0] + 2.5, pt[1], i);
  });
}

let near = null;
function tryMeet() {
  if (!near) return; const p = near.p; if (!met.has(p.id || p.name)) { met.add(p.id || p.name); bump('social'); }
  const link = p.link && /^https:\/\//.test(p.link) ? `<a class="btn" target="_blank" rel="noopener noreferrer" href="${esc(p.link)}">Say hi 👋</a>` : '';
  $('cardbody').innerHTML = `<h2>${esc(p.name)}</h2><p class="sub">${esc(p.headline)}</p><p><span class="tag">📍 ${esc(p.town)}</span></p>${p.demo ? '<p><i>Demo profile: a placeholder to show how the city will look. Not a real person.</i></p>' : `<p><b>Building:</b> ${esc(p.building)}</p>`}${link}`;
  $('card').hidden = false;
}


// ---------- street life: traffic and pedestrians (scenery, not real people) ----------
const agents = []; const CARCOL = [0xe0533d, 0xf2f2f2, 0x2f6fdb, 0x2a2a30, 0xc9ced6, 0x1f8f5f, 0xf2a900];
function posOn(a) {
  const r = a.road, s = Math.max(0, Math.min(r.cum[r.cum.length - 1], a.s)); let i = 0; while (i < r.cum.length - 2 && s > r.cum[i + 1]) i++;
  const p0 = r.pts[i], p1 = r.pts[i + 1], seg = r.cum[i + 1] - r.cum[i] || 1, f = (s - r.cum[i]) / seg;
  let tx = (p1[0] - p0[0]) / seg, tn = (p1[1] - p0[1]) / seg; if (a.dir < 0) { tx = -tx; tn = -tn; }
  const lx = -tn, ln = tx;    // left of travel (traffic keeps left)
  return { x: p0[0] + (p1[0] - p0[0]) * f + lx * a.off, n: p0[1] + (p1[1] - p0[1]) * f + ln * a.off, tx, tn };
}
function newAgent(kind) {
  let obj, off, speed;
  if (kind === 'ped') { obj = makeChar(OUTFITS[Math.floor(Math.random() * OUTFITS.length)], 0x3a3f52, [0xe9b98f, 0xd9a273, 0xc58c5e][Math.floor(Math.random() * 3)], null); speed = 1.2 + Math.random() * .5; }
  else { const t = ['auto', 'car', 'car', 'scooty', 'bike'][Math.floor(Math.random() * 5)]; obj = createRide(t, CARCOL[Math.floor(Math.random() * CARCOL.length)]); speed = { auto: 6, car: 9, scooty: 7, bike: 8 }[t] * (.8 + Math.random() * .4);
    if (t === 'scooty' || t === 'bike') { const rider = makeChar(OUTFITS[Math.floor(Math.random() * OUTFITS.length)], 0x2f3b52, 0xe3b48a, null); rider.position.y = t === 'bike' ? .45 : .35; obj.add(rider); } }
  scene.add(obj); const a = { kind, obj, speed, road: null, s: 0, dir: 1, off: 0 }; assignRoad(a); agents.push(a); return a;
}
function assignRoad(a) {
  const cands = [];
  for (const r of allRoads) {
    if (a.kind === 'ped' ? r.w > 8 : (r.isPath || r.w < 4)) continue;
    const L = r.cum[r.cum.length - 1], ok = [];
    for (let s = 0; s <= L; s += 15) { const q = posOn({ road: r, s, dir: 1, off: 0 }); const d = Math.hypot(q.x - state.x, q.n - state.n); if (d > 25 && d < 320) ok.push(s); }
    if (ok.length) cands.push([r, ok]);
  }
  if (!cands.length) { a.road = null; a.obj.visible = false; return; }
  const c = cands[Math.floor(Math.random() * cands.length)];
  a.road = c[0]; a.s = c[1][Math.floor(Math.random() * c[1].length)]; a.dir = Math.random() < .5 ? 1 : -1;
  a.off = a.kind === 'ped' ? a.road.w / 2 + .9 : a.road.w * .22; a.obj.visible = true;
}
function updateAgents(dt) {
  agents.forEach((a, k) => {
    if (!a.road) { if (Math.random() < .02) assignRoad(a); return; }
    a.s += a.speed * dt * a.dir; const L = a.road.cum[a.road.cum.length - 1]; if (a.s < 0 || a.s > L) { a.dir = -a.dir; a.s = Math.max(0, Math.min(L, a.s)); }
    const p = posOn(a); a.obj.position.set(p.x, 0, -p.n); a.obj.rotation.y = Math.atan2(p.tx, -p.tn);
    if (a.kind === 'ped') { const sw = Math.sin(state.t * 7 + k) * .7, u = a.obj.userData; u.legL.rotation.x = sw; u.legR.rotation.x = -sw; u.armL.rotation.x = -sw * .7; u.armR.rotation.x = sw * .7; }
    else a.obj.userData.wheels.forEach((q) => { q.rotation.x += dt * a.speed * 2; });
    if (Math.hypot(p.x - state.x, p.n - state.n) > 360) assignRoad(a);
  });
}
function ensureAgents() { if (!allRoads.length) return; while (agents.filter((a) => a.kind === 'veh').length < 26) newAgent('veh'); while (agents.filter((a) => a.kind === 'ped').length < 34) newAgent('ped'); }

// ---------- shop labels (lazy, near the player) ----------
const shopObjs = new Map(); const AWN = [0xe0533d, 0x2fa6c4, 0xf2a900, 0x5bb85d, 0x9b5de5];
function refreshShops() {
  const want = pois.map((q) => ({ q, d: Math.hypot(q.x - state.x, q.n - state.n) })).filter((o) => o.d < 260).sort((a, b) => a.d - b.d).slice(0, 60);
  const keep = new Set(want.map((o) => o.q.id));
  for (const [id, o] of shopObjs) if (!keep.has(id)) { scene.remove(o); o.traverse((c) => { if (c.material) { c.material.map && c.material.map.dispose(); c.material.dispose(); } if (c.geometry && c.geometry.dispose && c.type !== 'Sprite') c.geometry.dispose(); }); shopObjs.delete(id); }
  want.forEach(({ q }) => { if (shopObjs.has(q.id)) return;
    const g = new THREE.Group(); g.position.set(q.x, 0, -q.n);
    const aw = new THREE.Mesh(new THREE.BoxGeometry(3.4, .22, 1.5), new THREE.MeshLambertMaterial({ color: new THREE.Color(q.cat), flatShading: true })); aw.position.y = 2.7; g.add(aw);
    [-1.5, 1.5].forEach((dx) => { const pl = new THREE.Mesh(new THREE.CylinderGeometry(.06, .06, 2.7, 5), new THREE.MeshLambertMaterial({ color: 0x3a3a44 })); pl.position.set(dx, 1.35, .6); g.add(pl); });
    const sp = label(q.name, q.cat, 26); sp.position.y = 7; g.add(sp);
    scene.add(g); shopObjs.set(q.id, g); });
}

// ---------- main loop ----------
const clock = new THREE.Clock(); let acc = 0, accStream = 0, lastRefresh = 0;
function ensureTiles() {
  const c = lonLatToTile(START.lng + state.x / M_LNG, START.lat + state.n / M_LAT), b = tileBounds(c.x, c.y), mm = 600;
  const lng = START.lng + state.x / M_LNG, lat = START.lat + state.n / M_LAT;
  loadTile(c.x, c.y);
  const W = (lng - b.w) * M_LNG < mm, E = (b.e - lng) * M_LNG < mm, N = (b.n - lat) * M_LAT < mm, S = (lat - b.s) * M_LAT < mm;
  if (W) loadTile(c.x - 1, c.y); if (E) loadTile(c.x + 1, c.y); if (N) loadTile(c.x, c.y - 1); if (S) loadTile(c.x, c.y + 1);
  if (W && N) loadTile(c.x - 1, c.y - 1); if (E && N) loadTile(c.x + 1, c.y - 1); if (W && S) loadTile(c.x - 1, c.y + 1); if (E && S) loadTile(c.x + 1, c.y + 1);
}
function frame() {
  requestAnimationFrame(frame);
  const dt = Math.min(clock.getDelta(), .05); state.t += dt;
  let ix = (keys['d'] || keys['arrowright'] ? 1 : 0) - (keys['a'] || keys['arrowleft'] ? 1 : 0) + stick.x;
  let iz = (keys['s'] || keys['arrowdown'] ? 1 : 0) - (keys['w'] || keys['arrowup'] ? 1 : 0) + stick.y;
  const mag = Math.hypot(ix, iz); state.moving = mag > .1;
  if (state.moving) {
    ix /= Math.max(1, mag); iz /= Math.max(1, mag);
    const V = VEH[cur], sp = (keys['shift'] ? V.run : V.speed) * Math.min(1, mag) * dt, c = Math.cos(state.cam), s = Math.sin(state.cam);
    const wx = ix * c + iz * s, wz = -ix * s + iz * c;            // world dir (x east, z south)
    const nx = state.x + wx * sp, nn = state.n - wz * sp;
    if (cur === 0) addSteps(sp);
    if (!blocked(nx, nn)) { state.x = nx; state.n = nn; } else if (!blocked(nx, state.n)) state.x = nx; else if (!blocked(state.x, nn)) state.n = nn;
    const target = Math.atan2(wx, wz); let d = target - state.yaw; d = Math.atan2(Math.sin(d), Math.cos(d)); state.yaw += d * Math.min(1, dt * 12);
  }
  const seat = me.userData.seat || 0;
  me.position.set(state.x, seat, -state.n); me.rotation.y = state.yaw;
  if (cur > 0) { const vh = vehicles[VEH[cur].id]; vh.position.set(state.x, 0, -state.n); vh.rotation.y = state.yaw; vh.userData.wheels.forEach((q) => { if (state.moving) q.rotation.x += dt * 14; }); }
  const sw = state.moving && cur === 0 ? Math.sin(state.t * (keys['shift'] ? 14 : 9)) * .8 : 0, u = me.userData;
  u.legL.rotation.x = sw; u.legR.rotation.x = -sw; u.armL.rotation.x = -sw * .8; u.armR.rotation.x = sw * .8;
  const dd = state.dist + (cur === 3 ? 4 : 0), cx = state.x - Math.sin(state.cam) * Math.cos(state.pitch) * dd, cz = -state.n + Math.cos(state.cam) * Math.cos(state.pitch) * dd, cy = 1.4 + Math.sin(state.pitch) * dd;
  camera.position.set(cx, cy, cz); camera.lookAt(state.x, 1.5, -state.n);
  ground.position.x = Math.round(state.x / 100) * 100; ground.position.z = Math.round(-state.n / 100) * 100;
  people.forEach((q) => { const w = Math.sin(state.t * 4 + q.phase) * .5; q.ch.userData.armR.rotation.z = -2.4 + w * .6; q.ch.userData.armL.rotation.x = 0; });
  if ((miniTick++ % 3) === 0) drawMini();
  updateAgents(dt); if (lampDirty) { lampDirty = false; lampPole.instanceMatrix.needsUpdate = true; lampHead.instanceMatrix.needsUpdate = true; }
  stars.position.set(camera.position.x, 0, camera.position.z);
  acc += dt; accStream += dt;
  if (accStream > .09) { accStream = 0; buildBatch(state.x, state.n, 520, 110); streamTrees(state.x, state.n, 420); }
  if (acc > .4) { acc = 0; ensureTiles(); refreshShops(); ensureAgents();
    near = null; let bd = 9; people.forEach((q) => { const d = Math.hypot(q.x - state.x, q.n - state.n); if (d < bd) { bd = d; near = q; } });
    let txt = '';
    if (near) txt = `👋 ${near.p.name} · ${near.p.headline} — press E to meet`; else { let b2 = 60, bp = null; pois.forEach((q) => { const d = Math.hypot(q.x - state.x, q.n - state.n); if (d < b2) { b2 = d; bp = q; } }); if (bp) txt = `📍 ${bp.name} · ${bp.kind} · ${Math.round(b2)} m`; }
    updateSpotNav(); discover(); $('prompt').textContent = txt; $('meet').hidden = !near; }
  if (treeDirty) { treeDirty = false; trunk.instanceMatrix.needsUpdate = true; canopy.instanceMatrix.needsUpdate = true; if (canopy.instanceColor) canopy.instanceColor.needsUpdate = true; }
  renderer.render(scene, camera);
}

// ---------- boot ----------
(async function boot() {
  const pct = (v, label) => { $('barfill').style.width = v + '%'; $('barpct').textContent = Math.round(v) + '%'; if (label) $('barlabel').textContent = label; };
  pct(8);
  const c = lonLatToTile(START.lng, START.lat); await loadTile(c.x, c.y);
  let tries = 0; while (tilesLoaded.get(c.x + ':' + c.y) !== 'ok' && tries++ < 40) { await new Promise((r) => setTimeout(r, 500)); }
  // spawn on the nearest road, so you start in a street not inside a building
  let hub = null, hc = -1; pois.forEach((q) => { let c = 0; pois.forEach((o) => { if (Math.hypot(o.x - q.x, o.n - q.n) < 120) c++; }); if (c > hc) { hc = c; hub = q; } });
  const ox = (hub && !P.get('spot')) ? hub.x : 0, on = (hub && !P.get('spot')) ? hub.n : 0;
  let best = null, bd = 1e9; pendingR.forEach((r) => r.pts.forEach((p) => { const d = Math.hypot(p[0] - ox, p[1] - on); if (d < bd && !blocked(p[0], p[1])) { bd = d; best = p; } }));
  if (best) { state.x = best[0]; state.n = best[1]; }
  pct(25, 'PAINTING THE CITY…'); frame();
  const total = Math.max(1, pendingB.filter((b) => (b.x - state.x) ** 2 + (b.n - state.n) ** 2 < 300 * 300).length);
  const t0 = performance.now();
  await new Promise((resolve) => { (function step() {
    buildBatch(state.x, state.n, 300, 160); streamTrees(state.x, state.n, 300);
    const v = 25 + 70 * Math.min(1, totalBuilt / total); pct(v);
    if (totalBuilt >= total * .98 || performance.now() - t0 > 25000) resolve(); else setTimeout(step, 30); })(); });
  pct(100); applyTime(); ensureTiles(); renderVehBar(); renderXp(); renderQuests(); spawnDemo(); spawnShopkeepers(); loadPeople(); loadSpots(); $('hud').hidden = false; $('loader').classList.add('done');
  window.__walk = { state, pois, shopObjs, scene, camera, agents, lamps: () => nLamps, counts: () => ({ built: totalBuilt, pendingB: pendingB.length, trees: nTrees, pois: pois.length, tiles: tilesLoaded.size }) };
})();
