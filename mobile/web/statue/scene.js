// Kanyakumari from the sea: the Thiruvalluvar statue, the glass bridge,
// Vivekananda Rock and the shore. Everything is built here from shapes, so there
// are no model or picture files to download. An artist's view, not a survey.
import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);

// Fixed seed, so the shore looks the same on every visit.
let seed = 7;
const rnd = (a = 1, b = 0) => { seed = (seed * 16807) % 2147483647; return b + (seed / 2147483647) * (a - b); };
const hash = (x, z) => { const s = Math.sin(x * 12.9898 + z * 78.233) * 43758.5453; return s - Math.floor(s); };

// Pieces are collected by colour and merged, to keep the draw calls few.
const bins = new Map();
const mats = new Map();
function material(color, extra) {
  const key = color + JSON.stringify(extra || {});
  if (!mats.has(key)) mats.set(key, new THREE.MeshStandardMaterial({ color, roughness: .85, flatShading: false, ...extra }));
  return mats.get(key);
}
function add(geo, color, pos, rot, scale, extra) {
  const g = geo.index ? geo.toNonIndexed() : geo.clone();
  const m = new THREE.Matrix4().compose(pos || V(0, 0, 0), new THREE.Quaternion().setFromEuler(new THREE.Euler(...(rot || [0, 0, 0]))), scale || V(1, 1, 1));
  g.applyMatrix4(m);
  const mat = material(color, extra);
  if (!bins.has(mat)) bins.set(mat, []);
  bins.get(mat).push(g);
}
function flush(parent) {
  for (const [mat, list] of bins) {
    const mesh = new THREE.Mesh(mergeGeometries(list, false), mat);
    mesh.castShadow = mesh.receiveShadow = true;
    parent.add(mesh);
  }
  bins.clear();
}

const box = new THREE.BoxGeometry(1, 1, 1);
const cyl = new THREE.CylinderGeometry(.5, .5, 1, 14);
const ball = new THREE.SphereGeometry(.5, 20, 14);
const cone = new THREE.ConeGeometry(.5, 1, 12);
const B = (c, x, y, z, w, h, d, ry = 0, extra) => add(box, c, V(x, y, z), [0, ry, 0], V(w, h, d), extra);
const C = (c, x, y, z, r, h, extra) => add(cyl, c, V(x, y, z), null, V(r * 2, h, r * 2), extra);
const S = (c, x, y, z, w, h, d, rot) => add(ball, c, V(x, y, z), rot, V(w, h, d));
const K = (c, x, y, z, r, h, ry = 0) => add(cone, c, V(x, y, z), [0, ry, 0], V(r * 2, h, r * 2));

// A limb that narrows from one end to the other, with round ends.
function limb(color, a, b, ra, rb) {
  const d = b.clone().sub(a), len = d.length();
  const g = new THREE.CylinderGeometry(rb, ra, len, 16, 1, true);
  const q = new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), d.normalize());
  add(g, color, a.clone().add(b).multiplyScalar(.5), new THREE.Euler().setFromQuaternion(q).toArray().slice(0, 3));
  S(color, a.x, a.y, a.z, ra * 2, ra * 2, ra * 2);
  S(color, b.x, b.y, b.z, rb * 2, rb * 2, rb * 2);
}

function rock(x, z, rx, rz, h, color = 0x6f6259) {
  const g = new THREE.IcosahedronGeometry(1, 4);
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const v = V(p.getX(i), p.getY(i), p.getZ(i));
    const n = .82 + .34 * hash(Math.round(v.x * 4) + x, Math.round(v.z * 4 + v.y * 3) + z);
    v.multiplyScalar(n);
    p.setXYZ(i, v.x * rx, Math.min(v.y, .55) / .55 * h, v.z * rz);
  }
  g.computeVertexNormals();
  add(g, color, V(x, 0, z), null, null, { flatShading: true, roughness: 1 });
}

/* ---------------------------------------------------------------- statue -- */

const GRANITE = 0xb9ab9a, GRANITE_DARK = 0x948677, GRANITE_LIGHT = 0xcabdab;

// Height in the statue (0 feet, 29 crown) to a sideways lean: the hip swings out
// and the shoulders come back, the bent-waist stance the statue is known for.
const sway = (y) => 1.15 * Math.exp(-Math.pow((y - 13.5) / 5.2, 2)) - .25 * Math.exp(-Math.pow((y - 23) / 4, 2));

function drape(profile, segments, folds, depth, squash, color) {
  const pts = [];
  for (let i = 0; i < profile.length - 1; i++) {
    const [y0, r0] = profile[i], [y1, r1] = profile[i + 1];
    for (let t = 0; t < 6; t++) pts.push(new THREE.Vector2(r0 + (r1 - r0) * t / 6, y0 + (y1 - y0) * t / 6));
  }
  const last = profile[profile.length - 1];
  pts.push(new THREE.Vector2(last[1], last[0]));
  const g = new THREE.LatheGeometry(pts, segments);
  const p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    let x = p.getX(i), y = p.getY(i), z = p.getZ(i);
    const a = Math.atan2(x, z);
    const fold = 1 + depth * Math.sin(a * folds + y * .55) * (1 - Math.min(1, y / 17));
    x = x * fold + sway(y);
    z = z * fold * squash;
    p.setXYZ(i, x, y, z);
  }
  g.computeVertexNormals();
  add(g, color);
}

function figure() {
  // lower garment with its folds, then waist, chest and shoulders
  drape([[0, 3.5], [1, 3.25], [5, 2.75], [9, 2.95], [13, 3.3], [15.4, 2.75]], 72, 17, .085, .72, GRANITE);
  drape([[15.2, 2.75], [17, 2.4], [19.5, 2.9], [21.8, 3.45], [23, 2.9], [23.9, 1.15], [24.8, 1.05]], 48, 0, 0, .66, GRANITE);
  const at = (x, y, z) => V(x + sway(y), y, z);
  // waistband, sash hanging in front, and the cloth over the left shoulder
  for (const [y, r] of [[15.1, 2.86], [15.7, 2.72]]) add(new THREE.TorusGeometry(r, .22, 8, 48), GRANITE_DARK, at(0, y, 0), [Math.PI / 2, 0, 0], V(1, .72, 1));
  // flat folds of cloth, not rods
  const cloth = (a, b, wa, wb) => {
    for (let i = 0; i < 14; i++) {
      const t = i / 13, p = a.clone().lerp(b, t), w = wa + (wb - wa) * t;
      S(i % 2 ? GRANITE : GRANITE_LIGHT, p.x, p.y, p.z, w, a.distanceTo(b) / 8, .34);
    }
  };
  cloth(at(0, 14.8, 2.1), at(.15, 4, 2.4), .9, 1.7);
  cloth(at(2.3, 22.7, 1.45), at(.3, 19, 2.0), 1.1, 1.0);
  cloth(at(.3, 19, 2.0), at(-2.0, 16, 1.55), 1.0, .85);
  cloth(at(2.3, 22.9, -1.6), at(2.5, 12, -2.3), 1.4, 2.2);
  for (const x of [-1.6, 1.6]) S(GRANITE, x + sway(0), .45, 3, 1.5, .9, 2.6);

  // head
  S(GRANITE, sway(25.9), 26, .05, 3.0, 3.6, 2.9);
  S(GRANITE_DARK, sway(27), 27.15, -.25, 3.15, 2.0, 3.0);            // hair
  S(GRANITE_DARK, sway(28), 28.35, -.3, 1.7, 1.35, 1.7);             // top knot
  add(new THREE.TorusGeometry(.72, .16, 8, 24), GRANITE_LIGHT, at(0, 27.85, -.3), [Math.PI / 2, 0, 0]);
  for (const s of [-1, 1]) {
    S(GRANITE, sway(25.8) + s * 1.5, 25.8, 0, .45, 1.25, .6);        // ear
    S(GRANITE_LIGHT, sway(25) + s * 1.55, 25.05, .05, .42, .42, .42);
    S(GRANITE_DARK, sway(26.4) + s * .55, 26.35, 1.36, .6, .24, .2); // eye
    limb(GRANITE_DARK, at(s * .15, 26.75, 1.45), at(s * 1.05, 26.68, 1.2), .13, .08);
    limb(GRANITE_DARK, at(s * .08, 25.3, 1.55), at(s * 1.0, 24.7, 1.25), .24, .12); // moustache
  }
  limb(GRANITE, at(0, 26.35, 1.4), at(0, 25.55, 1.68), .14, .24);    // nose
  // long beard
  S(GRANITE_DARK, sway(24.6), 24.55, .95, 2.35, 1.7, 1.45);
  for (let i = -3; i <= 3; i++) limb(GRANITE_DARK, at(i * .3, 24.5, 1.15), at(i * .2, 22.2 + Math.abs(i) * .28, 1.95), .3, .07);
  // necklaces
  for (const [y, r] of [[23.55, 1.35], [22.7, 1.9]]) add(new THREE.TorusGeometry(r, .12, 6, 40), GRANITE_LIGHT, at(0, y, .25), [Math.PI / 2 + .32, 0, 0], V(1, .85, 1));

  // right arm raised, three fingers to the sky for the three books
  limb(GRANITE, at(-3.0, 22.2, 0), at(-4.6, 18.6, .5), .95, .75);
  limb(GRANITE, at(-4.6, 18.6, .5), at(-3.7, 21.4, 2.5), .75, .48);
  S(GRANITE, sway(21.9) - 3.6, 22.0, 2.75, 1.15, 1.35, .7);
  for (let i = 0; i < 3; i++) limb(GRANITE_LIGHT, at(-3.95 + i * .36, 22.45, 2.8), at(-4.02 + i * .42, 24.1 + (i === 1 ? .25 : 0), 2.85), .18, .13);
  limb(GRANITE, at(-3.1, 22.0, 2.95), at(-2.95, 21.6, 3.15), .2, .17);
  add(new THREE.TorusGeometry(.62, .13, 6, 20), GRANITE_LIGHT, at(-4.0, 20.4, 1.85), [Math.PI / 2 - .6, 0, .2]);

  // left arm down, holding the palm-leaf book
  limb(GRANITE, at(3.0, 22.2, 0), at(4.15, 17.8, .35), .95, .72);
  limb(GRANITE, at(4.15, 17.8, .35), at(2.7, 15.9, 2.35), .72, .46);
  S(GRANITE, sway(15.8) + 2.55, 15.85, 2.55, 1.2, .8, 1.0);
  for (let i = 0; i < 5; i++) B(i % 2 ? GRANITE_DARK : GRANITE_LIGHT, sway(16.4) + 2.35, 16.35 + i * .2, 2.65, 2.9, .17, 1.05, .15);
}

function elephant(x, z, ry, y) {
  const g = new THREE.Group();
  const at = (px, py, pz) => V(px, py, pz).applyAxisAngle(V(0, 1, 0), ry).add(V(x, y, z));
  const body = at(0, 1.6, .1);
  add(ball, GRANITE_DARK, body, [0, ry, 0], V(2.3, 2.3, 2.4));
  add(ball, GRANITE_DARK, at(0, 2.05, 1.5), [0, ry, 0], V(1.7, 1.8, 1.4));
  for (const s of [-1, 1]) {
    add(ball, GRANITE, at(s * 1.0, 2.1, 1.35), [0, ry + s * .25, 0], V(.3, 1.6, 1.2));
    limb(0xe8e0d0, at(s * .4, 1.45, 2.05), at(s * .5, 1.05, 2.75), .13, .05);
    limb(GRANITE_DARK, at(s * .7, 1.4, .8), at(s * .7, .1, .85), .42, .4);
  }
  limb(GRANITE_DARK, at(0, 1.8, 2.1), at(0, .9, 2.45), .35, .24);
  limb(GRANITE_DARK, at(0, .9, 2.45), at(0, .45, 2.95), .24, .15);
  return g;
}

function statue() {
  const rockTop = 6;
  rock(0, 0, 27, 24, rockTop + 1.2);
  rock(-22, 9, 9, 7, 4); rock(17, -17, 8, 6, 3.4); rock(8, 21, 10, 6, 2.6);
  B(GRANITE_DARK, 0, rockTop + .4, 0, 31, 2.4, 31);
  B(GRANITE, 0, rockTop + 1.9, 0, 27, .8, 27);
  // boundary wall
  for (const s of [-1, 1]) { B(GRANITE_DARK, s * 15, rockTop + 2.1, 0, .5, 1, 30); B(GRANITE_DARK, 0, rockTop + 2.1, -s * 15, 30, 1, .5); }

  // Alankara Mandapam: the 11.5 m pedestal, a pillared hall with ten elephants
  const floor = rockTop + 2.3;
  B(GRANITE, 0, floor + 3.6, 0, 13.5, 7.2, 13.5);
  for (let s = 0; s < 4; s++) {
    const a = s * Math.PI / 2;
    for (let i = -3; i <= 3; i++) {
      const p = V(i * 2.6, 0, 8.7).applyAxisAngle(V(0, 1, 0), a);
      C(GRANITE_LIGHT, p.x, floor + 3.7, p.z, .34, 6.2);
      B(GRANITE_LIGHT, p.x, floor + .35, p.z, .95, .7, .95, a);
      B(GRANITE_LIGHT, p.x, floor + 6.95, p.z, 1.2, .45, 1.2, a);
    }
    for (let i = -2; i <= 2; i++) {
      const p = V(i * 2.6, 0, 6.8).applyAxisAngle(V(0, 1, 0), a);
      B(0x3f352e, p.x, floor + 2.6, p.z, 1.4, 4.4, .15, a);
    }
  }
  B(GRANITE_DARK, 0, floor + 7.55, 0, 19.6, .75, 19.6);
  B(GRANITE_LIGHT, 0, floor + 8.2, 0, 18, .55, 18);
  B(GRANITE, 0, floor + 9.2, 0, 14.5, 1.5, 14.5);
  B(GRANITE_DARK, 0, floor + 10.2, 0, 15.6, .5, 15.6);
  for (let s = 0; s < 4; s++) for (let i = -5; i <= 5; i++) {
    const p = V(i * 1.7, 0, 9.3).applyAxisAngle(V(0, 1, 0), s * Math.PI / 2);
    S(GRANITE_LIGHT, p.x, floor + 8.05, p.z, .7, .9, .7);
  }
  // ten elephants: three on the sea side and the front, two on each flank
  for (const x of [-7.4, 0, 7.4]) { elephant(x, 10.2, 0, rockTop + 2.3); elephant(x, -10.2, Math.PI, rockTop + 2.3); }
  for (const z of [-4.2, 4.2]) { elephant(10.2, z, Math.PI / 2, rockTop + 2.3); elephant(-10.2, z, -Math.PI / 2, rockTop + 2.3); }

  // lotus seat
  C(GRANITE_DARK, 0, floor + 10.75, 0, 5.3, .7);
  for (let i = 0; i < 28; i++) {
    const a = i / 28 * Math.PI * 2;
    S(GRANITE_LIGHT, Math.cos(a) * 5.2, floor + 10.95, Math.sin(a) * 5.2, 1.0, 1.1, 1.0);
  }
  return floor + 11.4;
}

/* ------------------------------------------------- bridge and the memorial -- */

function bridge() {
  // bowstring arch glass bridge between the two rocks
  const x0 = 24, x1 = 101, y = 9, n = 24;
  const xAt = (i) => x0 + (x1 - x0) * i / n;
  const arch = (i) => y + 11 * Math.sin(Math.PI * i / n);
  B(0x8fd3e8, (x0 + x1) / 2, y, 0, x1 - x0, .25, 5.2, 0, { transparent: true, opacity: .55, roughness: .1, metalness: .2 });
  for (const z of [-3.6, 3.6]) {
    B(0xd9dde2, (x0 + x1) / 2, y, z, x1 - x0, .7, .7);
    B(0xd9dde2, (x0 + x1) / 2, y + 1.3, z * .82, x1 - x0, .12, .12);
    for (let i = 0; i < n; i++) {
      limb(0xf2f4f6, V(xAt(i), arch(i), z), V(xAt(i + 1), arch(i + 1), z), .42, .42);
      if (i) limb(0xc9ced4, V(xAt(i), y, z), V(xAt(i), arch(i), z), .1, .1);
    }
  }
  for (let i = 0; i <= n; i += 2) B(0xd9dde2, xAt(i), y - .25, 0, .35, .35, 7.4);
}

function memorial() {
  const ox = 138, oz = 4, top = 8;
  rock(ox, oz, 52, 36, top + 1);
  rock(ox - 34, oz + 14, 13, 10, 5); rock(ox + 40, oz - 16, 14, 11, 4.5);
  const RED = 0x9a5243, DARK = 0x7a3f36, TRIM = 0xd9b99a, ROOF = 0x8b6a5c;
  B(0x8d7b6d, ox, top + .6, oz, 62, 1.8, 34);
  B(RED, ox + 6, top + 5.5, oz, 24, 8, 17);
  B(TRIM, ox + 6, top + 9.8, oz, 26, .7, 19);
  B(RED, ox + 6, top + 11.4, oz, 17, 2.6, 13);
  for (let i = -5; i <= 5; i++) for (const s of [-1, 1]) C(TRIM, ox + 6 + i * 2.2, top + 4.8, oz + s * 9.1, .38, 6.6);
  // the great dome
  C(TRIM, ox + 6, top + 13.2, oz, 6.4, 1.2);
  add(new THREE.SphereGeometry(6, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), DARK, V(ox + 6, top + 13.6, oz), null, V(1, 1.2, 1));
  for (let i = 0; i < 16; i++) {
    const a = i / 16 * Math.PI * 2;
    limb(TRIM, V(ox + 6 + Math.cos(a) * 6, top + 13.8, oz + Math.sin(a) * 6), V(ox + 6 + Math.cos(a) * 3.4, top + 19.6, oz + Math.sin(a) * 3.4), .16, .12);
  }
  K(TRIM, ox + 6, top + 22.3, oz, 1.5, 3); S(0xd9a441, ox + 6, top + 24.2, oz, 1.1, 1.4, 1.1);
  // entrance tower facing the bridge, corner shrines, and the second hall
  B(RED, ox - 11, top + 4.8, oz, 8, 6.6, 11); B(TRIM, ox - 11, top + 8.3, oz, 9.4, .6, 12.4);
  K(ROOF, ox - 11, top + 11.3, oz, 5.6, 5.4, Math.PI / 4); S(0xd9a441, ox - 11, top + 14.3, oz, .8, 1, .8);
  B(0x2e1d1a, ox - 15.05, top + 3.7, oz, .2, 4.4, 2.6);
  for (const [dx, dz] of [[-6, -9], [-6, 9], [19, -9], [19, 9]]) {
    B(RED, ox + dx, top + 8, oz + dz, 3.4, 13, 3.4); B(TRIM, ox + dx, top + 14.8, oz + dz, 4.2, .6, 4.2);
    add(new THREE.SphereGeometry(2, 16, 10, 0, Math.PI * 2, 0, Math.PI / 2), DARK, V(ox + dx, top + 15.1, oz + dz), null, V(1, 1.25, 1));
    K(TRIM, ox + dx, top + 18.3, oz + dz, .5, 1.8);
  }
  B(RED, ox + 30, top + 3.8, oz - 3, 11, 4.6, 12); B(TRIM, ox + 30, top + 6.4, oz - 3, 12.4, .6, 13.4);
  K(ROOF, ox + 30, top + 8.8, oz - 3, 7.4, 4.4, Math.PI / 4);
  // steps down to the ferry
  for (let i = 0; i < 10; i++) B(0x8d7b6d, ox - 4, top + .4 - i * .8, oz - 18 - i * 1.3, 12, .9, 1.6);
  B(0x6d5c4f, ox - 4, 1.2, oz - 34, 16, .8, 9);
}

/* ------------------------------------------------------------------ shore -- */

// The coast, west to east, as [x, z]. It comes to a point, as India does here.
const COAST = [[-800, -420], [-520, -330], [-300, -250], [-150, -235], [-40, -205], [40, -185], [110, -205], [230, -228], [360, -290], [560, -370], [800, -480]];
const coastZ = (x) => {
  for (let i = 1; i < COAST.length; i++) if (x <= COAST[i][0]) {
    const [a, b] = [COAST[i - 1], COAST[i]];
    return a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]);
  }
  return COAST[COAST.length - 1][1];
};

function strip(color, off0, off1, y0, y1, extra) {
  const pos = [];
  for (let x = -800; x < 800; x += 10) {
    const a = V(x, y0, coastZ(x) + off0), b = V(x + 10, y0, coastZ(x + 10) + off0);
    const c = V(x, y1, coastZ(x) + off1), d = V(x + 10, y1, coastZ(x + 10) + off1);
    for (const v of [a, b, c, b, d, c]) pos.push(v.x, v.y, v.z);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(pos.length / 3 * 2), 2));
  g.computeVertexNormals();
  add(g, color, null, null, null, { side: THREE.DoubleSide, ...extra });
}

function palm(x, z, y) {
  const h = rnd(13, 8), lean = rnd(2.5, -2.5);
  limb(0x6b5138, V(x, y, z), V(x + lean * .4, y + h * .6, z), .45, .34);
  limb(0x6b5138, V(x + lean * .4, y + h * .6, z), V(x + lean, y + h, z), .34, .26);
  for (let i = 0; i < 7; i++) {
    const a = i / 7 * Math.PI * 2 + rnd(.5);
    add(ball, i % 2 ? 0x2f6b3a : 0x3c7d42, V(x + lean + Math.cos(a) * 2.6, y + h - .5, z + Math.sin(a) * 2.6), [0, -a, -.32], V(5.6, .3, 1.3));
  }
  S(0x8a6a2f, x + lean, y + h - .5, z, 1.1, 1.1, 1.1);
}

function house(x, z, y) {
  const walls = [0xf2e3c9, 0xe8b7a0, 0xa9d3d6, 0xf3d77d, 0xd9a3c0, 0xffffff, 0xbcd6a3];
  const roofs = [0xa24b35, 0x8d8d8d, 0x3f6f8c, 0xb6603a];
  const w = rnd(14, 7), d = rnd(11, 7), h = rnd(10, 4), ry = rnd(.5, -.5);
  B(walls[Math.floor(rnd(walls.length))], x, y + h / 2, z, w, h, d, ry);
  B(roofs[Math.floor(rnd(roofs.length))], x, y + h + .5, z, w + 1, 1, d + 1, ry);
  for (let i = -1; i <= 1; i++) B(0x35465a, x + i * w * .28, y + h * .6, z + d / 2 + .1, 1.4, 1.7, .3, ry);
}

function shore() {
  strip(0xe3c58c, 12, -14, -.8, 1.6);          // sand running into the sea
  strip(0xc9a56b, -14, -30, 1.6, 2.6);         // dry sand
  strip(0x8f8377, -30, -36, 2.6, 4.2);         // sea wall and road
  strip(0x55585c, -36, -48, 4.2, 4.2);
  strip(0x7fa45c, -48, -180, 4.2, 6);
  strip(0x668d4f, -180, -620, 6, 9);
  // rocks along the water
  for (let x = -520; x < 520; x += 13) if (rnd() < .55) rock(x + rnd(5, -5), coastZ(x) + rnd(9, -6), rnd(5, 1.5), rnd(4, 1.5), rnd(2.6, .8));
  // breakwater and ferry jetty
  for (let i = 0; i < 20; i++) rock(172 + i * .8, coastZ(172) + i * 6, rnd(6, 4), rnd(5, 3.5), rnd(3.4, 2.2), 0x5f564f);
  B(0x9a9089, 88, 2.4, coastZ(88) + 30, 9, 1.2, 62);
  for (let i = 0; i < 6; i++) for (const s of [-4, 4]) C(0x6c625b, 88 + s, 0, coastZ(88) + 8 + i * 10, .6, 5);

  // Kumari Amman temple by the point, red and white walls
  const tx = 30, tz = coastZ(30) - 62;
  for (let i = 0; i < 22; i++) {
    const c = i % 2 ? 0xb8342c : 0xf4efe6;
    B(c, tx - 21 + i * 2, 8.5, tz + 17, 2, 8, 1.4); B(c, tx - 21 + i * 2, 8.5, tz - 17, 2, 8, 1.4);
    if (i < 17) for (const s of [-22.7, 22.7]) B(c, tx + s, 8.5, tz - 16 + i * 2, 1.4, 8, 2);
  }
  for (let i = 0; i < 5; i++) B(i % 2 ? 0xe2b15c : 0xd97f4f, tx - 8, 8 + i * 3.2, tz, 15 - i * 2.2, 3, 10 - i * 1.4);
  S(0xd9a441, tx - 8, 25, tz, 4, 2.4, 2.4);
  // Gandhi Mandapam, pale with tiered towers
  const gx = -62, gz = coastZ(-62) - 66;
  B(0xf0d9b5, gx, 9, gz, 26, 9, 15);
  for (const [dx, s] of [[-9, .75], [0, 1.2], [9, .75]]) {
    for (let i = 0; i < 4; i++) B(i % 2 ? 0xe9a98a : 0xf5e3c4, gx + dx, 14.5 + i * 3 * s, gz, (8 - i * 1.5) * s, 3 * s, (8 - i * 1.5) * s);
    K(0xd9a441, gx + dx, 14.5 + 12 * s + 1, gz, 1.6 * s, 3.4 * s);
  }
  // Our Lady of Ransom church, white with tall spires
  const cx = -215, cz = coastZ(-215) - 80;
  B(0xf7f5ef, cx, 14, cz, 20, 18, 34); B(0xdad5c8, cx, 24, cz, 22, 2.4, 36);
  B(0xf7f5ef, cx, 30, cz + 18, 9, 48, 9); K(0xf7f5ef, cx, 63, cz + 18, 5, 20); B(0x8a8376, cx, 75, cz + 18, .5, 4, .5); B(0x8a8376, cx, 75.6, cz + 18, 2.2, .5, .5);
  for (const s of [-10, 10]) { B(0xf7f5ef, cx + s, 24, cz + 18, 5, 36, 5); K(0xf7f5ef, cx + s, 48, cz + 18, 2.8, 12); }
  // lighthouse
  const lx = 300, lz = coastZ(300) - 70;
  for (let i = 0; i < 7; i++) C(i % 2 ? 0xc0392b : 0xf4f1ea, lx, 8 + i * 6, lz, 4.2 - i * .3, 6);
  C(0x333a44, lx, 50.5, lz, 3, 3); S(0xffe9a3, lx, 53.5, lz, 3.6, 3.6, 3.6); K(0xc0392b, lx, 56.5, lz, 2.6, 3);

  // town and palms, kept clear of the landmarks
  const taken = (x, z) => [[tx, tz, 42], [gx, gz, 30], [cx, cz, 38], [lx, lz, 18]].some(([a, b, r]) => Math.hypot(x - a, z - b) < r);
  for (let i = 0; i < 330; i++) {
    const x = rnd(640, -640), back = rnd(230, 62), z = coastZ(x) - back;
    if (!taken(x, z)) house(x, z, back < 180 ? 4.4 : 6.2);
  }
  for (let i = 0; i < 230; i++) {
    const x = rnd(660, -660), back = i < 90 ? rnd(34, 16) : rnd(330, 52), z = coastZ(x) - back;
    if (!taken(x, z)) palm(x, z, back < 36 ? 2 : back < 180 ? 4.4 : 6.6);
  }
  // far hills of the Western Ghats
  for (let i = 0; i < 26; i++) K(i % 2 ? 0x54708a : 0x607f96, -900 + i * 70 + rnd(30, -30), 30, -820 - rnd(120), rnd(120, 70), rnd(105, 45));
}

function boats(scene) {
  const list = [];
  const make = (x, z, hull, roof, scale) => {
    const g = new THREE.Group();
    const h = new THREE.Mesh(new THREE.SphereGeometry(1, 18, 10), material(hull));
    h.scale.set(2.2, 1.3, 7); h.position.y = .5;
    const deck = new THREE.Mesh(box, material(0xf4f1ea)); deck.scale.set(3.6, .5, 9); deck.position.y = 1.6;
    const top = new THREE.Mesh(box, material(roof)); top.scale.set(3, 1.6, 4.6); top.position.y = 2.7;
    g.add(h, deck, top); g.scale.setScalar(scale); g.position.set(x, 0, z);
    scene.add(g);
    return g;
  };
  // two ferries going round the rocks
  for (const phase of [0, Math.PI]) list.push({ mesh: make(0, 0, 0x1f5f8b, 0xd9534f, 1.3), phase });
  // fishing boats resting off the beach
  const colours = [0x1565c0, 0x2e7d32, 0xc62828, 0xf9a825, 0x00838f];
  for (let i = 0; i < 24; i++) {
    const x = rnd(430, -430);
    const g = make(x, coastZ(x) + rnd(48, 10), colours[i % 5], colours[(i + 2) % 5], rnd(.75, .45));
    g.rotation.y = rnd(3.14);
    list.push({ mesh: g, bob: rnd(6) });
  }
  return (t) => {
    for (const b of list) {
      if (b.phase !== undefined) {
        const a = t * .06 + b.phase;
        const x = 75 + Math.cos(a) * 165, z = 15 + Math.sin(a) * 85;
        b.mesh.position.set(x, .2 + Math.sin(t * 1.4) * .25, z);
        b.mesh.rotation.y = Math.atan2(-Math.sin(a) * 165, Math.cos(a) * 85);
      } else {
        b.mesh.position.y = Math.sin(t * 1.3 + b.bob) * .3;
        b.mesh.rotation.z = Math.sin(t * 1.1 + b.bob) * .05;
      }
    }
  };
}

/* ------------------------------------------------------------ sea and sky -- */

export const TIMES = {
  sunrise: { top: 0x2b4a86, mid: 0xf08a6a, low: 0xffd59a, sun: [1, .16, -.18], light: 0xffc58a, power: 2.5, fill: 0x8fa6d8, deep: 0x123b5c, shallow: 0x2a7d8c, fog: 0xe9a98a },
  day: { top: 0x2f74c8, mid: 0x8fc3ee, low: 0xd8ecf7, sun: [.35, .8, -.45], light: 0xfff3df, power: 2.6, fill: 0xbcd6ff, deep: 0x0b4a75, shallow: 0x1f93a8, fog: 0xc4def0 },
  sunset: { top: 0x1f2458, mid: 0xc9567a, low: 0xffa45c, sun: [-1, .12, -.3], light: 0xff9a66, power: 2.4, fill: 0x7a6fb8, deep: 0x16294a, shallow: 0x46607f, fog: 0xb86a78 },
};

function water(uniforms) {
  const g = new THREE.PlaneGeometry(4000, 4000, 320, 320);
  g.rotateX(-Math.PI / 2);
  const m = new THREE.ShaderMaterial({
    uniforms,
    vertexShader: `
      uniform float uTime; varying vec3 vW;
      void main(){
        vec3 p = (modelMatrix * vec4(position,1.)).xyz;
        p.y += sin(p.x*.045+uTime*1.1)*.45 + sin(p.z*.063-uTime*1.4)*.4 + sin((p.x+p.z)*.11+uTime*1.9)*.18;
        vW = p; gl_Position = projectionMatrix * viewMatrix * vec4(p,1.);
      }`,
    fragmentShader: `
      uniform float uTime; uniform vec3 uSun, uLight, uDeep, uShallow, uSkyLow, uSkyTop, uFog;
      uniform float uCoastX[11], uCoastZ[11]; varying vec3 vW;
      float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
      float n(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
        return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x), f.y); }
      float wave(vec2 p){ return n(p*.09+uTime*.35) + .55*n(p*.23-uTime*.5) + .3*n(p*.6+uTime*.8); }
      float coast(float x){
        for(int i=1;i<11;i++) if(x<=uCoastX[i]) return mix(uCoastZ[i-1],uCoastZ[i],(x-uCoastX[i-1])/(uCoastX[i]-uCoastX[i-1]));
        return uCoastZ[10];
      }
      void main(){
        float e=.8, w=wave(vW.xz);
        float dist = length(cameraPosition - vW);
        float rough = 1.6 / (1. + dist*.004);
        vec3 N = normalize(vec3((w-wave(vW.xz+vec2(e,0)))*rough, 1., (w-wave(vW.xz+vec2(0,e)))*rough));
        vec3 Vd = normalize(cameraPosition - vW);
        float fres = .03 + .97*pow(1.-max(dot(N,Vd),0.),5.);
        vec3 R = reflect(-Vd,N); R.y = abs(R.y);
        vec3 sky = mix(uSkyLow, uSkyTop, pow(clamp(R.y,0.,1.),.55));
        float off = vW.z - coast(vW.x);
        vec3 body = mix(uShallow, uDeep, smoothstep(4.,110.,off));
        vec3 col = mix(body, sky, fres);
        col += uLight * pow(max(dot(R,normalize(uSun)),0.),220.) * 2.2;
        // surf rolling up the beach
        float surf = smoothstep(24.,0.,off) * smoothstep(.35,.9, sin(off*.55 + uTime*1.7 + n(vW.xz*.05)*5.)*.5+.5);
        surf = max(surf, smoothstep(5.,-1.,off));
        col = mix(col, vec3(.95,.97,.98), surf*(.65+.35*n(vW.xz*.7)));
        col = mix(col, uFog, smoothstep(700.,2200.,dist));
        gl_FragColor = vec4(col,1.);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`,
  });
  return new THREE.Mesh(g, m);
}

function sky(uniforms) {
  return new THREE.Mesh(new THREE.SphereGeometry(2600, 32, 20), new THREE.ShaderMaterial({
    uniforms, side: THREE.BackSide, depthWrite: false,
    vertexShader: 'varying vec3 vD; void main(){ vD=normalize(position); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `
      uniform vec3 uSun, uLight, uSkyLow, uSkyMid, uSkyTop; uniform float uTime; varying vec3 vD;
      float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
      float n(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
        return mix(mix(h(i),h(i+vec2(1,0)),f.x), mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x), f.y); }
      void main(){
        vec3 d = normalize(vD); float y = clamp(d.y,0.,1.);
        vec3 col = mix(uSkyLow, uSkyMid, smoothstep(0.,.16,y));
        col = mix(col, uSkyTop, smoothstep(.12,.6,y));
        float s = max(dot(d,normalize(uSun)),0.);
        col += uLight * (pow(s,1600.)*3. + pow(s,60.)*.35 + pow(s,6.)*.12);
        vec2 c = d.xz/(d.y+.12)*1.6 + vec2(uTime*.006,0.);
        float cl = n(c)*.55 + n(c*2.3)*.3 + n(c*5.1)*.15;
        col = mix(col, mix(uSkyLow, vec3(1.), .5), smoothstep(.55,.85,cl) * smoothstep(.02,.2,y) * .7);
        gl_FragColor = vec4(col,1.);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`,
  }));
}

/* ------------------------------------------------------------------ start -- */

// name: [camera position, what it looks at]
export const VIEWS = {
  statue: [[34, 30, -108], [0, 30, 0]],
  rocks: [[30, 46, -215], [68, 18, 0]],
  beach: [[-75, 9, coastZ(-75) - 26], [30, 16, -20]],
  aerial: [[-260, 250, -40], [40, 0, -110]],
};

export function start(canvas, { quality = 'auto', view = 'rocks', time = 'sunrise', spin = true, shadows = true } = {}) {
  seed = 7;
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.shadowMap.enabled = shadows;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;

  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(45, 1, 1, 6000);
  const col = () => ({ value: new THREE.Color() });
  const uniforms = {
    uTime: { value: 0 }, uSun: { value: V(0, 1, 0) }, uLight: col(), uDeep: col(), uShallow: col(),
    uSkyLow: col(), uSkyMid: col(), uSkyTop: col(), uFog: col(),
    uCoastX: { value: COAST.map((p) => p[0]) }, uCoastZ: { value: COAST.map((p) => p[1]) },
  };
  scene.add(sky(uniforms), water(uniforms));

  const world = new THREE.Group();
  scene.add(world);
  const feet = statue();
  flush(world);
  // The figure is built facing south, then turned to face the shore.
  figure();
  const man = new THREE.Group();
  flush(man);
  man.position.y = feet;
  man.rotation.y = Math.PI;
  world.add(man);
  bridge();
  memorial();
  shore();
  flush(world);
  const moveBoats = boats(scene);

  const hemi = new THREE.HemisphereLight(0xffffff, 0x6b5a48, 1.1);
  const sun = new THREE.DirectionalLight(0xffffff, 2.5);
  // A second soft light from the shore keeps the statue's face readable.
  const face = new THREE.DirectionalLight(0xffffff, .55);
  face.position.set(-.3, .35, -1);
  sun.castShadow = shadows;
  sun.shadow.mapSize.set(2048, 2048);
  Object.assign(sun.shadow.camera, { left: -200, right: 200, top: 140, bottom: -140, near: 50, far: 900 });
  sun.shadow.bias = -.0005;
  sun.target.position.set(60, 10, 0);
  scene.add(hemi, sun, sun.target, face);

  function setTime(name) {
    const t = TIMES[name] || TIMES.sunrise;
    uniforms.uSun.value.set(...t.sun).normalize();
    uniforms.uLight.value.set(t.light);
    uniforms.uDeep.value.set(t.deep);
    uniforms.uShallow.value.set(t.shallow);
    uniforms.uSkyLow.value.set(t.low);
    uniforms.uSkyMid.value.set(t.mid);
    uniforms.uSkyTop.value.set(t.top);
    uniforms.uFog.value.set(t.fog);
    sun.color.set(t.light); sun.intensity = t.power;
    sun.position.copy(uniforms.uSun.value).multiplyScalar(420).add(sun.target.position);
    hemi.color.set(t.fill);
    scene.fog = new THREE.Fog(t.fog, 700, 2400);
  }
  setTime(time);

  const controls = new OrbitControls(camera, canvas);
  controls.enableDamping = true;
  controls.maxPolarAngle = Math.PI * .495;
  controls.minDistance = 25;
  controls.maxDistance = 900;
  controls.autoRotate = spin;
  controls.autoRotateSpeed = .35;

  let flight = null, current = view;
  function goTo(name, smooth = true) {
    const [p, look] = VIEWS[name] || VIEWS.rocks;
    current = name;
    const to = V(...p), at = V(...look);
    // On a tall phone screen step back, so the wide scene still fits.
    const tall = Math.max(1, Math.min(1.9, 1.15 / camera.aspect));
    if (name !== 'beach') to.sub(at).multiplyScalar(tall).add(at);
    if (!smooth) { camera.position.copy(to); controls.target.copy(at); flight = null; return; }
    flight = { from: camera.position.clone(), look: controls.target.clone(), to, at, t: 0 };
  }

  let q = quality;
  function size() {
    const w = canvas.clientWidth || innerWidth, h = canvas.clientHeight || innerHeight;
    const dpr = devicePixelRatio || 1;
    // "4k" draws 3840 pixels along the long side, whatever the screen is.
    const limit = renderer.capabilities.maxTextureSize;
    const ratio = q === '4k' ? Math.min(3840, limit) / Math.max(w, h) : q === 'fast' ? Math.min(dpr, 1.25) : Math.min(dpr, 2);
    renderer.setPixelRatio(ratio);
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
  }
  size();
  goTo(view, false);
  const onResize = () => { size(); goTo(current, false); };
  addEventListener('resize', onResize);

  const clock = new THREE.Clock();
  let frames = 0, since = 0, slowCount = 0, onSlow = null, running = true;
  function draw() {
    const dt = Math.min(clock.getDelta(), .1);
    uniforms.uTime.value += dt;
    moveBoats(uniforms.uTime.value);
    if (flight) {
      flight.t = Math.min(1, flight.t + dt / 1.8);
      const k = flight.t * flight.t * (3 - 2 * flight.t);
      camera.position.lerpVectors(flight.from, flight.to, k);
      controls.target.lerpVectors(flight.look, flight.at, k);
      if (flight.t === 1) flight = null;
    }
    controls.update(dt);
    renderer.render(scene, camera);
    // Step down by itself if the device cannot keep up.
    frames++; since += dt;
    if (since > 2.5) {
      slowCount = frames / since < 20 ? slowCount + 1 : 0;
      if (slowCount >= 2 && q !== 'fast') { q = q === '4k' ? 'auto' : 'fast'; size(); slowCount = 0; if (onSlow) onSlow(q); }
      frames = 0; since = 0;
    }
  }
  renderer.setAnimationLoop(() => { if (running) draw(); });
  draw();

  return {
    setTime,
    goTo,
    setSpin(on) { controls.autoRotate = on; },
    setQuality(next) { q = next; slowCount = 0; size(); },
    set onSlow(fn) { onSlow = fn; },
    pause() { running = false; },
    // A still 3840 x 2160 picture of the present view.
    photo() {
      return new Promise((done) => {
        running = false;
        const w = Math.min(3840, renderer.capabilities.maxTextureSize), h = Math.round(w * 9 / 16);
        renderer.setPixelRatio(1);
        renderer.setSize(w, h, false);
        camera.aspect = w / h;
        camera.updateProjectionMatrix();
        renderer.render(scene, camera);
        canvas.toBlob((blob) => { size(); running = true; done(blob); }, 'image/jpeg', .93);
      });
    },
    dispose() {
      running = false;
      renderer.setAnimationLoop(null);
      removeEventListener('resize', onResize);
      controls.dispose();
      scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); });
      mats.forEach((m) => m.dispose());
      mats.clear();
      renderer.dispose();
      renderer.forceContextLoss();
    },
  };
}
