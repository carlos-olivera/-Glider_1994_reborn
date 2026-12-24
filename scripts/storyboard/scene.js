// The game's models and rooms in three.js, drawn as 1-bit pixels for the storyboard.
// Keep the shapes in step with Avioncito/Props.swift and RoomModel.swift.
import * as T from 'three';
import { blowing, center, live } from './rules.js';

const V = (x, y, z) => new T.Vector3(x, y, z);
const mats = new Map();
function grey(g, glow = 0) {
  const key = g + '/' + glow;
  if (!mats.has(key)) mats.set(key, new T.MeshLambertMaterial({ color: new T.Color(g, g, g), emissive: new T.Color(glow, glow, glow) }));
  return mats.get(key);
}
function put(geo, x, y, z, m) {
  const e = new T.Mesh(geo, m);
  e.position.set(x, y, z);
  e.castShadow = e.receiveShadow = true;
  return e;
}
const box = (w, h, d, x, y, z, m) => put(new T.BoxGeometry(w, h, d), x, y, z, m);
const rod = (h, r, x, y, z, m, r2 = r) => put(new T.CylinderGeometry(r2, r, h, 20), x, y, z, m);
const ball = (r, x, y, z, m) => put(new T.SphereGeometry(r, 20, 14), x, y, z, m);
const group = (...k) => { const g = new T.Group(); if (k.length) g.add(...k); return g; };
const UP = V(0, 1, 0);

// The hero: a balsa-wood toy plane nose towards +x.
export function plane() {
  const wood = grey(1, 0.9), dark = grey(0.45), g = group();
  const body = rod(0.72, 0.1, -0.06, 0, 0, wood, 0.045);
  body.rotation.z = Math.PI / 2;
  g.add(body, ball(0.12, 0.3, 0, 0, dark), ball(0.085, 0.06, 0.11, 0, dark));
  for (const side of [-1, 1]) {
    const wing = box(0.27, 0.035, 0.62, 0.08, 0.07, side * 0.33, wood), stripe = box(0.28, 0.045, 0.09, 0.08, 0.1, side * 0.44, dark);
    wing.rotation.x = stripe.rotation.x = -side * 0.16;
    const wheel = rod(0.04, 0.07, 0.14, -0.2, side * 0.12, dark);
    wheel.rotation.x = Math.PI / 2;
    g.add(wing, stripe, wheel);
  }
  g.add(box(0.15, 0.03, 0.42, -0.38, 0.03, 0, wood), box(0.15, 0.24, 0.035, -0.4, 0.13, 0, wood), box(0.025, 0.2, 0.02, 0.14, -0.1, 0, dark));
  const prop = group(box(0.03, 0.5, 0.06, 0, 0, 0, wood));
  prop.position.x = 0.43;
  g.add(prop);
  g.userData.prop = prop;
  return g;
}

export function obstacle(o, ceiling = 9) {
  const { width: w, height: h } = o, g = group(), wood = grey(0.5), dark = grey(0.16), pale = grey(0.9);
  if (o.kind === 'table') {
    g.add(box(w, 0.16, 1.5, 0, h / 2 - 0.08, 0, pale), box(w * 0.8, 0.3, 1.2, 0, h / 2 - 0.32, 0, wood), box(w - 0.3, h - 0.45, 0.9, 0, -0.2, 0, grey(0.3)), ball(0.07, 0, h / 2 - 0.32, 0.63, pale));
    for (const x of [-1, 1]) for (const z of [-0.6, 0.6]) g.add(rod(h - 0.16, 0.05, x * (w / 2 - 0.15), -0.08, z, dark, 0.1));
  } else if (o.kind === 'shelf') {
    g.add(box(w, h * 0.6, 3.2, 0, 0, -1.2, pale));
    for (const x of [-1, 1]) g.add(box(0.1, 0.6, 0.6, x * w * 0.36, -0.4, -2.5, dark));
    for (let i = 0; i < 5; i++) g.add(box(0.16, 0.6 + i % 3 * 0.12, 0.5, w * 0.4 - i * 0.2, 0.45, -2.2, grey(i % 2 ? 0.6 : 0.2)));
  } else if (o.kind === 'candle') {
    const wax = h - 0.4, flame = group(ball(0.1, 0, 0, 0, grey(1, 2)), put(new T.ConeGeometry(0.09, 0.34, 14), 0, 0.18, 0, grey(1, 2)));
    flame.position.y = h / 2 - 0.3;
    g.add(rod(wax, w * 0.42, 0, -h / 2 + wax / 2, 0, pale), rod(0.08, w * 1.3, 0, -h / 2 + 0.04, 0, grey(0.2)), rod(0.1, 0.02, 0, h / 2 - 0.38, 0, grey(0.05)), flame);
  } else if (o.kind === 'coatStand') {
    g.add(rod(h, 0.07, 0, 0, 0, wood), rod(0.14, 0.42, 0, -h / 2 + 0.07, 0, dark));
    for (let i = 0; i < 5; i++) { const a = i * 1.257 + 0.4; g.add(ball(0.09, Math.cos(a) * 0.24, h / 2 - 0.12, Math.sin(a) * 0.24, pale)); }
  } else if (o.kind === 'planter') {
    const pot = Math.min(h * 0.45, 1.1), rows = Math.max(Math.floor((h - pot) / 0.5), 1);
    g.add(rod(pot, w * 0.36, 0, -h / 2 + pot / 2, 0, wood, w * 0.48), rod(0.16, w * 0.5, 0, -h / 2 + pot, 0, pale));
    for (let r = 0; r < rows; r++) for (let i = 0; i < 6; i++) {
      const a = i * 1.047 + r * 0.6, y = -h / 2 + pot + (h - pot) * (r + 0.45) / rows;
      const leaf = ball(0.5, Math.cos(a) * w * 0.27, y, Math.sin(a) * 0.4, r % 2 ? grey(0.35) : grey(0.75));
      leaf.scale.set(w * 0.4, 0.26, 0.4);
      leaf.rotation.z = Math.cos(a) * 0.6;
      g.add(leaf);
    }
  } else if (o.kind === 'basket') {
    const b = ball(0.5, 0, -h / 2 + 0.45, 0, wood);
    b.scale.set(w, 0.9, w);
    g.add(b, rod(h, 0.03, 0, 0.45, 0, dark));
    for (let i = 0; i < 5; i++) g.add(ball(0.16, Math.cos(i * 1.257) * 0.42, -h / 2 + 0.85, Math.sin(i * 1.257) * 0.42, grey(0.85)));
  } else if (o.kind === 'pendulum') {
    const L = ceiling - o.y, disc = rod(0.16, w / 2, 0, 0, 0, pale), rim = rod(0.2, w / 2 - 0.12, 0, 0, 0, wood);
    disc.rotation.x = rim.rotation.x = Math.PI / 2;
    g.add(disc, rim, rod(L, 0.04, 0, L / 2, -0.05, dark));
  } else if (o.kind === 'coil') {
    g.add(rod(0.3, w * 0.6, 0, -h / 2 + 0.15, 0, dark), rod(h - 0.5, w * 0.26, 0, 0, 0, wood), ball(w * 0.42, 0, h / 2 - 0.3, 0, pale));
    for (let i = 0; i < 6; i++) { const ring = put(new T.TorusGeometry(w * 0.3, 0.045, 6, 18), 0, -h / 2 + 0.5 + i * (h - 1.3) / 5, 0, dark); ring.rotation.x = Math.PI / 2; g.add(ring); }
  } else if (o.kind === 'arc') {
    const bolt = group();
    for (let i = 0; i < 14; i++) { const e = box(0.075, 1, 0.075, 0, 0, 0, grey(1, 2.5)); e.castShadow = false; bolt.add(e); }
    g.add(bolt, ball(0.16, 0, h / 2 + 0.1, 0, dark), rod(Math.max(ceiling - o.y - h / 2, 0.1), 0.04, 0, h / 2 + Math.max(ceiling - o.y - h / 2, 0.1) / 2 + 0.1, 0, dark));
    g.userData.bolt = bolt; g.userData.h = h;
  } else if (o.kind === 'moth') {
    // A clockwork moth: riveted body, wind-up key and stiff tin wings.
    const body = ball(0.16, 0, 0, 0, wood), key = group(rod(0.16, 0.02, 0, 0.2, 0, dark), box(0.2, 0.1, 0.03, 0, 0.3, 0, pale));
    body.scale.set(2, 1, 1);
    g.add(body, key, ball(0.11, -0.34, 0.03, 0, dark), ball(0.045, -0.41, 0.06, 0.07, pale));
    g.userData.wings = [-1, 1].map(side => {
      const wing = group(box(0.46, 0.03, 0.5, 0.02, 0, side * 0.28, pale), box(0.3, 0.035, 0.34, 0.24, -0.02, side * 0.2, wood), rod(0.05, 0.09, -0.02, 0.01, side * 0.3, dark));
      g.add(wing);
      return wing;
    });
    g.userData.key = key;
  } else {
    const spin = gear(w * 0.5, 10);
    g.add(spin);
    g.userData.spin = spin;
  }
  return g;
}

// Moving parts that every scene animates the same way.
export function animate(g, o, t) {
  const { bolt, wings, key, spin, h } = g.userData;
  if (spin) spin.rotation.z = t * 0.9;
  if (wings) { wings.forEach((w, i) => { w.rotation.x = (i ? -1 : 1) * Math.sin(t * 22) * 0.8; }); key.rotation.y = t * 6; }
  if (!bolt) return;
  bolt.visible = live(o, t);
  // A new jagged path about 18 times a second.
  const beat = Math.floor(t * 18), rnd = i => { const v = Math.sin(beat * 91.7 + i * 47.3) * 43758.5; return v - Math.floor(v) - 0.5; };
  let x = 0, y = -h / 2;
  bolt.children.forEach((e, i) => {
    const main = i < 9, k = main ? i : i - 6;
    if (i === 9) { x = 0; y = -h / 2 + h * 0.3; }
    const nx = main && i === 8 ? 0 : x + rnd(i) * (main ? 0.5 : 0.75), ny = y + h / 9 * (main ? 1 : 0.5);
    e.position.set((x + nx) / 2, (y + ny) / 2, rnd(i + 40) * 0.1);
    e.scale.set(main ? 1 : 0.6, Math.hypot(nx - x, ny - y) + 0.05, 1);
    e.rotation.z = -Math.atan2(nx - x, ny - y);
    x = nx; y = ny;
  });
}

export function gear(r, teeth) {
  const g = group(), disc = rod(0.26, r * 0.82, 0, 0, 0, grey(0.55)), hub = rod(0.4, r * 0.24, 0, 0, 0, grey(0.1));
  disc.rotation.x = hub.rotation.x = Math.PI / 2;
  g.add(disc, hub);
  for (let i = 0; i < teeth; i++) {
    const a = i / teeth * 2 * Math.PI, t = box(r * 0.32, r * 0.26, 0.26, Math.cos(a) * r * 0.86, Math.sin(a) * r * 0.86, 0, grey(0.55));
    t.rotation.z = a;
    g.add(t);
  }
  return g;
}

export function lift(l) {
  if (l.kind === 'lamp') return group(rod(0.2, 0.38, 0, 0.1, 0, grey(0.25), 0.2), rod(0.12, 0.22, 0, 0.26, 0, grey(0.6)),
    rod(0.42, 0.2, 0, 0.52, 0, grey(1, 1.4), 0.13), rod(0.07, 0.17, 0, 0.76, 0, grey(0.25)));
  if (l.kind === 'candle') return group();
  if (l.kind === 'vent') {
    const w = l.width, pale = grey(0.95), g = group(box(w, 0.04, 1.5, 0, 0.02, 0.2, grey(0.02)));
    for (const z of [-0.55, 0.95]) g.add(box(w + 0.16, 0.16, 0.12, 0, 0.08, z, pale));
    for (const x of [-w / 2, w / 2]) g.add(box(0.12, 0.16, 1.5, x, 0.08, 0.2, pale));
    for (let i = 0; i < 7; i++) { const s = box(0.07, 0.08, 1.4, (i - 3) * w / 7.6, 0.08, 0.2, grey(0.8)); s.rotation.z = 0.5; g.add(s); }
    return g;
  }
  const g = group(rod(0.3, 0.16, 0, 0.62, 0, grey(0.85), 0.1));
  for (let i = 0; i < 5; i++) g.add(box(l.width * (i % 2 ? 0.44 : 0.62), 0.09, 0.9, 0, 0.05 + i * 0.1, 0, grey(i % 2 ? 0.12 : 0.75)));
  return g;
}

export const drop = () => { const g = group(ball(0.15, 0, 0, 0, grey(1, 0.5)), put(new T.ConeGeometry(0.13, 0.24, 14), 0, 0.15, 0, grey(1, 0.5))); return g; };
export function spark() {
  const g = group(ball(0.13, 0, 0, 0, grey(1, 2)));
  for (let i = 0; i < 4; i++) { const r = box(0.05, i % 2 ? 0.5 : 0.78, 0.05, 0, 0, 0, grey(1, 2)); r.rotation.z = i * Math.PI / 4; g.add(r); }
  return g;
}
export function orrery() {
  const g = group(ball(0.24, 0, 0, 0, grey(0.95)), rod(1, 0.03, 0, -0.6, 0, grey(0.3)));
  g.userData.arms = [0.45, 0.65, 0.85].map((r, i) => {
    const bar = box(r, 0.035, 0.035, r / 2, 0, 0, grey(0.7)), arm = group(bar, ball(0.08 + i * 0.02, r, 0, 0, grey(0.9)));
    arm.rotation.set(0.15 + i * 0.12, i * 2.1, 0);
    g.add(arm);
    return arm;
  });
  return g;
}

function moon(from, to, level) {
  const m = new T.DirectionalLight(0xffffff, level);
  m.position.copy(from); m.target.position.copy(to);
  m.castShadow = true;
  m.shadow.mapSize.set(1024, 1024);
  Object.assign(m.shadow.camera, { left: -13, right: 13, top: 12, bottom: -12, near: 1, far: 40 });
  m.shadow.bias = -0.002; m.shadow.normalBias = 0.05;
  return group(m, m.target);
}
function lamp(x, y, z, level, reach) { const p = new T.PointLight(0xffffff, level, reach, 1.6); p.position.set(x, y, z); return p; }

// One room of the row. Its right wall has the exit; the room before supplies the left one.
class RoomPart {
  constructor(room) {
    this.room = room;
    const s = this.root = group(), w = room.width, h = room.height, back = -3.2;
    const wall = grey(0.45), trim = grey(0.2), pale = grey(1), side = grey(0.45);
    s.add(box(w, 0.4, 9, w / 2, -0.2, 0.5, grey(0.4)), box(w, 0.4, 5, w / 2, h + 0.2, -1, trim));
    for (let i = 0; i < Math.floor(w / 2); i++) s.add(box(0.05, 0.02, 9, i * 2 + 1, 0.005, 0.5, trim));
    s.add(box(w, 1.6, 0.3, w / 2, 0.8, back, wall), box(w, 0.9, 0.3, w / 2, h - 0.45, back, wall), box(w, 0.16, 0.6, w / 2, 1.66, back + 0.1, pale));
    const bays = Math.round(w / 4), bay = w / bays;
    for (let i = 0; i < bays; i++) {
      const x = (i + 0.5) * bay;
      for (const j of [-1, 1]) s.add(box(0.75, h, 0.36, x + j * (bay / 2 - 0.375), h / 2, back, wall));
      s.add(rod(h, 0.2, x - bay / 2, h / 2, back + 0.4, pale), box(0.7, 0.3, 0.7, x - bay / 2, h - 0.3, back + 0.4, pale), box(0.7, 0.3, 0.7, x - bay / 2, 0.15, back + 0.4, pale));
      for (const j of [-0.42, 0.42]) s.add(box(0.1, h - 2, 0.1, x + j, h / 2 + 0.3, back, wall));
      for (let j = 1; j < 4; j++) s.add(box(bay - 1.4, 0.1, 0.1, x, 1.6 + j * 1.6, back, wall));
      for (let k = 0; k < 7; k++) { const a = i * 7 + k * 13; s.add(ball(k % 3 ? 0.05 : 0.09, x + Math.sin(a) * 1.3, 5 + Math.cos(a * 1.7) * 2.7, back - 1.2, grey(1, 2))); }
    }
    const { bottom: lo, top: hi, needsSpark } = room.exit;
    s.add(box(0.3, lo, 5, w, lo / 2, -1, side), box(0.3, h - hi, 5, w, (h + hi) / 2, -1, side));
    for (const y of [lo, hi]) s.add(box(0.6, 0.2, 2.6, w, y, 0, grey(1, 0.6)));
    if (needsSpark) {
      this.door = group();
      for (let i = 0; i < 6; i++) this.door.add(box(0.16, (hi - lo) / 6 - 0.1, 2.2, w, lo + (hi - lo) * (i + 0.5) / 6, 0, trim));
      s.add(this.door);
    }
    this.items = room.obstacles.map(o => { const g = obstacle(o, h); s.add(g); return g; });
    this.lifts = room.lifts.map(l => { const g = lift(l); g.position.x = l.x; s.add(g); return g; });
    this.drops = room.dew.map(() => { const g = drop(); s.add(g); return g; });
    if (room.spark) s.add(this.spark = spark());
    if (room.instrument) {
      s.add(this.orrery = orrery());
      this.orrery.position.set(room.instrument.x, room.instrument.y, -0.9);
    }
  }
  update(f, c, dt, t) {
    const { room } = this;
    this.items.forEach((g, i) => {
      const o = room.obstacles[i], p = center(o, t);
      g.position.set(p.x, p.y, 0);
      if (o.kind === 'pendulum') g.rotation.z = Math.atan2(p.x - o.x, room.height - o.y);
      animate(g, o, t);
    });
    this.lifts.forEach((g, i) => { const l = room.lifts[i]; if (l.period) g.scale.y = blowing(l, t) ? 0.72 : 1; });
    this.drops.forEach((g, i) => { g.visible = !f?.dew.has(i); g.position.set(room.dew[i].x, room.dew[i].y + Math.sin(c * 2 + i) * 0.06, 0); });
    if (this.spark) {
      this.spark.visible = !f?.lit;
      if (f?.spark) this.spark.position.set(f.x, f.y + 0.85, -0.1); else this.spark.position.set(room.spark.x, room.spark.y, 0);
      this.spark.rotation.z = c * 2;
    }
    if (this.orrery) this.orrery.userData.arms.forEach((a, i) => { a.rotation.y += dt * (f?.lit ? 2.6 : 0.2) * (1 - i * 0.25); });
    if (this.door) { const goal = f?.open || this.passed ? room.exit.top - room.exit.bottom : 0; this.door.position.y += (goal - this.door.position.y) * Math.min(dt * 3, 1); }
  }
}


const vertex = 'varying vec2 uv0; void main(){ uv0 = uv; gl_Position = vec4(position.xy, 0., 1.); }';
const fragment = `
varying vec2 uv0;
uniform sampler2D color, depth;
uniform mat4 unproject;
uniform vec2 size;
float far(vec2 uv){ vec4 p = unproject * vec4(vec3(uv, texture2D(depth, uv).r) * 2. - 1., 1.); return p.z / p.w; }
float bayer(vec2 p){
  float v = 0., s = .25;
  for (int i = 0; i < 2; i++) { vec2 q = mod(floor(p), 2.); v += (q.x == q.y ? (q.x > .5 ? 1. : 0.) : (q.x > .5 ? 2. : 3.)) * s; p /= 2.; s /= 4.; }
  return v + .03125;
}
void main(){
  vec2 px = 1. / size;
  float light = dot(texture2D(color, uv0).rgb, vec3(.2126, .7152, .0722));
  light = clamp(pow(light / (light + .42) * 1.32, .95), 0., 1.);
  float on = floor(light * 8. + .5) / 8. > bayer(gl_FragCoord.xy) ? 1. : 0.;
  // Hard outline: black in light areas, white in shadow.
  float c = far(uv0), l = far(uv0 - vec2(px.x, 0.)), r = far(uv0 + vec2(px.x, 0.)), u = far(uv0 + vec2(0., px.y)), d = far(uv0 - vec2(0., px.y));
  float jump = max(max(l, r), max(u, d)) - c, bend = max(abs(l + r - 2. * c), abs(u + d - 2. * c));
  if (min(jump, bend) > .03 * -c) on = light < .3 && jump > .3 ? 0. : (light < .22 ? 1. : 0.);
  gl_FragColor = vec4(vec3(on), 1.);
}`;

/** Draws a scene as black and white pixels and returns a PNG data URL. */
export class Camera1Bit {
  constructor(w, h) {
    const r = this.renderer = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
    r.setPixelRatio(1);
    r.shadowMap.enabled = true;
    r.outputColorSpace = T.LinearSRGBColorSpace;
    this.camera = new T.PerspectiveCamera(45, w / h, 0.3, 60);
    this.target = new T.WebGLRenderTarget(w, h, { type: T.HalfFloatType, depthTexture: new T.DepthTexture(w, h, T.UnsignedIntType) });
    this.u = { color: { value: this.target.texture }, depth: { value: this.target.depthTexture }, unproject: { value: this.camera.projectionMatrixInverse }, size: { value: new T.Vector2(w, h) } };
    this.flat = new T.Scene().add(new T.Mesh(new T.PlaneGeometry(2, 2), new T.ShaderMaterial({ uniforms: this.u, vertexShader: vertex, fragmentShader: fragment, depthTest: false })));
    this.flat.children[0].frustumCulled = false;
    r.setSize(w, h, false);
  }
  shoot(scene, eye, aim) {
    this.camera.position.copy(eye);
    this.camera.lookAt(aim);
    this.renderer.setRenderTarget(this.target);
    this.renderer.render(scene, this.camera);
    this.renderer.setRenderTarget(null);
    this.renderer.render(this.flat, this.camera);
    return this.renderer.domElement.toDataURL('image/png');
  }
}

/** Every room in one row, as in the game. */
export class Row {
  constructor(rooms) {
    const s = this.scene = new T.Scene();
    s.background = new T.Color(0, 0, 0);
    this.sun = moon(V(-5, 11, 9), V(2, 1, -2), 2.1);
    this.lamps = [0, 1, 2, 3].map(() => lamp(0, 1.2, 0.9, 0, 6));
    s.add(new T.AmbientLight(0xffffff, 0.45), this.sun, ...this.lamps, box(0.3, 9, 5, -0.15, 4.5, -1, grey(0.45)), this.hero = plane());
    this.hero.scale.setScalar(1.6);
    let x = 0;
    this.parts = rooms.map(room => {
      const p = new RoomPart(room);
      p.root.position.x = p.x = x;
      x += room.width;
      s.add(p.root);
      return p;
    });
    this.width = x;
  }
  /** Poses room `index` as it is in `flight`; without one, everything rests at time 0. */
  pose(index, flight) {
    const part = this.parts[index], t = flight?.t ?? 0;
    this.parts.forEach((p, i) => { p.root.visible = Math.abs(i - index) < 2; p.passed = i < index; p.update(i === index ? flight : null, t, 1, t); });
    const lights = part.room.lifts.filter(l => l.kind === 'lamp').map(l => [part.x + l.x, 1.2, 15]);
    for (const o of part.room.obstacles) {
      if (o.kind === 'candle') lights.unshift([part.x + o.x, o.y + o.height / 2, 15]);
      if (o.kind === 'arc' && live(o, t)) lights.unshift([part.x + o.x, o.y, 30]);
    }
    this.lamps.forEach((l, i) => { l.intensity = lights[i]?.[2] ?? 0; if (lights[i]) l.position.set(lights[i][0], lights[i][1], 0.9); });
    this.sun.position.x = part.x + part.room.width / 2;
    this.hero.visible = !!flight;
    if (!flight) return;
    this.hero.position.set(part.x + flight.x, flight.y, 0);
    this.hero.rotation.set(0.3, -0.22, Math.min(Math.max(flight.vy * 0.13, -0.7), 0.45), 'YZX');
  }
}

/** One object on its own, for the catalogue. */
export function stand(object, size) {
  const s = new T.Scene();
  s.background = new T.Color(0.85, 0.85, 0.85);
  s.add(new T.AmbientLight(0xffffff, 0.35), moon(V(-5, 7, 6), V(0, 0, 0), 2), object);
  const d = size * 1.5;
  return [s, V(d * 0.35, d * 0.25, d), V(0, 0, 0)];
}
