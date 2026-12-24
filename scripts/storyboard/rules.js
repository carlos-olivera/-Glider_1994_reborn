// The same flight rules as AvioncitoCore, for the storyboard.
export const R = 0.22, STEP = 1 / 120;
const clamp = (v, a, b) => Math.min(Math.max(v, a), b);

export const blowing = (l, t) => !l.period || (t / l.period) % 1 < (l.duty ?? 0.5);
export const live = (o, t) => !o.pulse || (t / o.pulse.period) % 1 < o.pulse.duty;
export function center(o, t) {
  if (!o.sway) return { x: o.x, y: o.y };
  const s = Math.sin(t / o.sway.period * 2 * Math.PI);
  return { x: o.x + o.sway.dx * s, y: o.y + o.sway.dy * s };
}

export class Flight {
  // `from` carries height and speed over from the previous room, so the flight never stops.
  constructor(room, from) {
    Object.assign(this, { room, x: from ? 0 : room.start.x, y: from?.y ?? room.start.y, vx: from?.vx ?? 0, vy: from?.vy ?? 0, t: 0, rest: 0,
      status: 'flying', dew: new Set(), spark: false, lit: false, gust: false });
  }
  get open() { return !this.room.exit.needsSpark || this.lit; }
  advance(dt, c) {
    const events = [];
    this.rest += clamp(dt, 0, 0.1);
    while (this.rest >= STEP && this.status === 'flying') { this.rest -= STEP; this.tick(c, events); }
    return events;
  }
  tick(c, events) {
    const { room } = this, dt = STEP;
    this.t += dt;
    const lift = room.lifts.find(l => Math.abs(this.x - l.x) <= l.width / 2 && this.y >= l.bottom && this.y <= l.top && blowing(l, this.t));
    if (lift && !this.gust) events.push('gust');
    this.gust = !!lift;
    const sink = c.dive ? 3.4 : 1.1 + 0.12 * this.dew.size;
    this.vx += (clamp(c.lean, -1, 1) * 3.2 - this.vx) * Math.min(3.5 * dt, 1);
    this.vy += ((lift ? lift.strength : 0) - sink - this.vy) * Math.min(4 * dt, 1);
    this.x += this.vx * dt; this.y += this.vy * dt;
    if (this.x < R && this.vx < 0) { this.x = Math.max(this.x, 0); this.vx = 0; }
    if (this.y > room.height - R) { this.y = room.height - R; this.vy = Math.min(this.vy, 0); }
    if (this.x > room.width - R) {
      if (this.open && this.y > room.exit.bottom + R && this.y < room.exit.top - R) {
        if (this.x >= room.width) { this.status = 'escaped'; events.push('escaped'); return; }
      } else { this.x = room.width - R; this.vx = Math.min(this.vx, 0); }
    }
    const hit = room.obstacles.some(o => {
      if (!live(o, this.t)) return false;
      const p = center(o, this.t);
      return Math.hypot(Math.max(Math.abs(this.x - p.x) - o.width / 2, 0), Math.max(Math.abs(this.y - p.y) - o.height / 2, 0)) < R;
    });
    if (this.y < R || hit) { this.status = 'crashed'; events.push('crashed'); return; }
    const near = (p, d) => p && Math.hypot(p.x - this.x, p.y - this.y) < d;
    room.dew.forEach((d, i) => { if (!this.dew.has(i) && near(d, 0.5)) { this.dew.add(i); events.push('dew'); } });
    if (!this.spark && near(room.spark, 0.55)) { this.spark = true; events.push('spark'); }
    if (this.spark && !this.lit && near(room.instrument, 0.9)) { this.lit = true; events.push('lit'); }
  }
}

export class Pilot {
  next = 0;
  controls(f) {
    while (this.next < f.room.route.length) {
      const w = f.room.route[this.next], dx = w.x - f.x;
      if (Math.abs(dx) < 0.3 && f.y >= w.minY) { this.next++; continue; }
      return { lean: clamp(dx * 1.6 - f.vx * 0.35, -1, 1), dive: false };
    }
    return { lean: 1, dive: false };
  }
}
