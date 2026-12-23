// Every sound and both pieces of music, computed as 8-bit, 22 kHz samples. No recordings.
export const RATE = 22050;
const TAU = Math.PI * 2;
const buffer = s => new Float32Array(Math.ceil(s * RATE));
// Rounding to 256 levels gives the grain of an old sound chip.
const crush = a => { for (let i = 0; i < a.length; i++) a[i] = Math.round(Math.max(-1, Math.min(1, a[i])) * 127) / 127; return a; };
const noise = () => { let s = 7; return () => { s = (Math.imul(s, 1664525) + 1013904223) >>> 0; return s / 2147483648 - 1; }; };
const square = (p, duty = 0.5) => (p % 1 < duty ? 1 : -1);
const triangle = p => 4 * Math.abs((p % 1) - 0.5) - 1;

function tone(out, at, length, freq, level, wave, decay = 3) {
  const start = Math.floor(at * RATE), n = Math.floor(length * RATE);
  for (let i = 0; i < n && start + i < out.length; i++) {
    const t = i / RATE, f = typeof freq === 'function' ? freq(t) : freq;
    const edge = Math.min(1, i / 60, (n - i) / 200);
    out[start + i] += wave(f * t) * level * edge * Math.exp(-decay * t);
  }
}
function wind(out, shape, cut) {
  const r = noise(); let a = 0, b = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / RATE, k = cut(t);
    a += (r() - a) * k; b += (a - b) * k;
    out[i] += b * shape(t);
  }
}

const buzz = p => square(p, 0.35) * 0.7 + square(p * 3.01, 0.5) * 0.3;
// A whole number of waves, so that it loops without a click.
function hum(f) { const o = buffer(1); for (let i = 0; i < o.length; i++) { const t = i / RATE; o[i] = (square(f * t, 0.35) * 0.7 + square(f * 3 * t) * 0.3) * 0.3 * (square(14 * t) > 0 ? 1 : 0.6); } return crush(o); }
function fade(f) { const o = buffer(0.6); tone(o, 0, 0.5, t => f * (1 - t * 0.5), 0.35, buzz, 1.5); tone(o, 0.5, 0.05, 1900, 0.5, square, 50); return crush(o); }
function charge(f) { const o = buffer(0.5); tone(o, 0, 0.5, t => f * (1.5 + t * 1.5), 0.3, p => square(p, 0.2), 0.2); return crush(o); }

export const effects = {
  gust() { const o = buffer(1.1); wind(o, t => 2.6 * Math.sin(Math.min(t / 1.1, 1) * Math.PI) ** 1.5, t => 0.06 + 0.22 * Math.sin(t / 1.1 * Math.PI)); return crush(o); },
  bellows() { const o = buffer(0.9); wind(o, t => (t < 0.12 ? t / 0.12 : Math.exp(-(t - 0.12) * 4)) * 2.4, t => 0.3 - 0.2 * t); tone(o, 0, 0.12, 70, 0.5, triangle, 10); return crush(o); },
  dew() { const o = buffer(0.35); tone(o, 0, 0.09, 880, 0.3, square, 6); tone(o, 0.07, 0.28, 1318.5, 0.3, square, 9); return crush(o); },
  spark() { const o = buffer(0.6); [784, 988, 1175, 1568, 1976].forEach((f, i) => tone(o, i * 0.06, 0.3, f, 0.2, p => square(p, 0.25), 9)); return crush(o); },
  instrument() { const o = buffer(1.6); [220, 277.2, 329.6, 440, 554.4].forEach((f, i) => tone(o, i * 0.11, 1.1, f, 0.17, i % 2 ? triangle : square, 3)); for (let i = 0; i < 12; i++) tone(o, 0.5 + i * 0.07, 0.02, 2400, 0.12, square, 40); return crush(o); },
  crash() { const o = buffer(0.8); wind(o, t => 3 * Math.exp(-t * 7), t => 0.5 * Math.exp(-t * 4) + 0.03); tone(o, 0, 0.7, t => 330 * Math.exp(-t * 2.4), 0.35, square, 5); return crush(o); },
  exit() { const o = buffer(0.9); [587.3, 698.5, 880, 1174.7].forEach((f, i) => tone(o, i * 0.1, 0.5, f, 0.22, square, 5)); return crush(o); },
  zap() { const o = buffer(0.7), r = noise(); let v = 0; for (let i = 0; i < o.length; i++) { const t = i / RATE; if (i % 9 === 0) v = r(); o[i] = (v * 0.35 + square(118 * t) * 0.22) * (square(31 * t) > 0 ? 1 : 0.35) * Math.exp(-t * 3); } return crush(o); },
  // Two coils sound apart, so that each rhythm can be learned: hum while live, fall and click as it stops, rise before it strikes.
  'hum-1': () => hum(98), 'hum-2': () => hum(147),
  'fade-1': () => fade(98), 'fade-2': () => fade(147),
  'charge-1': () => charge(98), 'charge-2': () => charge(147),
  brake() { const o = buffer(0.3); tone(o, 0, 0.25, 659.3, 0.2, triangle, 8); tone(o, 0.06, 0.22, 987.8, 0.2, triangle, 8); return crush(o); },
  moth() { const o = buffer(0.9); for (let i = 0; i < 9; i++) { tone(o, i * 0.095, 0.05, t => 210 - 900 * t, 0.3, triangle, 20); tone(o, i * 0.095, 0.012, 1900, 0.16, square, 80); } return crush(o); },
  propeller() { const o = buffer(1.1); tone(o, 0, 1.1, t => 62 + 26 * Math.sin(t * 2.8), 0.4, p => square(p, 0.2), 1); return crush(o); },
  clock() { const o = buffer(2); for (let i = 0; i < 4; i++) { tone(o, i * 0.5, 0.03, i % 2 ? 900 : 1300, 0.4, square, 60); tone(o, i * 0.5, 0.05, 160, 0.4, triangle, 40); } return crush(o); },
};

const names = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
const hz = n => { const m = /^([A-G])([#b]?)(\d)$/.exec(n); return 440 * 2 ** ((names[m[1]] + (m[2] === '#') - (m[2] === 'b') + 12 * m[3] - 57) / 12); };
const chord = { Dm: ['D3', 'F4', 'A4'], Am: ['A2', 'E4', 'C5'], Bb: ['Bb2', 'F4', 'D5'], Gm: ['G2', 'G4', 'Bb4'], A: ['A2', 'E4', 'C#5'], F: ['F2', 'F4', 'A4'], C: ['C3', 'E4', 'G4'], Eb: ['Eb3', 'G4', 'Bb4'], D: ['D3', 'F#4', 'A4'] };

function line(out, beat, text, level, wave, decay) {
  let at = 0;
  for (const word of text.trim().split(/\s+/)) {
    if (word === '|') continue;
    const [n, b = 1] = word.split(':');
    if (n !== '-') tone(out, at * beat, b * beat * 0.95, hz(n), level, wave, decay);
    at += +b;
  }
  return at * beat;
}

export const music = {
  // "La cúpula": a music-box waltz.
  title() {
    const beat = 60 / 138, o = buffer(48 * beat + 1);
    line(o, beat, `D5:2 A4 | F5:2 E5 | C5 D5 E5 | A4:3 | Bb4:2 D5 | G5:2 F5 | E5 C#5 E5 | D5:3 |
                   F5 G5 A5 | C6:2 A5 | G5 E5 C5 | F5:3 | D5 F5 Bb5 | A5:2 F5 | E5 G5 C#5 | D5:3`, 0.24, p => square(p, 0.25), 1.8);
    'Dm Dm Am Am Bb Gm A Dm F F C F Bb Dm A Dm'.split(' ').forEach((c, i) => {
      const [b, x, y] = chord[c];
      tone(o, i * 3 * beat, beat * 2.6, hz(b), 0.34, triangle, 1.2);
      for (const k of [1, 2]) { tone(o, (i * 3 + k) * beat, beat * 0.5, hz(x), 0.07, square, 7); tone(o, (i * 3 + k) * beat, beat * 0.5, hz(y), 0.07, square, 7); }
    });
    return crush(o);
  },
  // "Corriente arriba": a light ostinato for flying.
  flight() {
    const beat = 60 / 112, o = buffer(32 * beat + 0.6);
    'Gm F Eb F Gm Bb C D'.split(' ').forEach((c, i) => {
      const [b, x, y] = chord[c];
      [0, 1.5, 3].forEach(k => tone(o, (i * 4 + k) * beat, beat * 0.9, hz(b), 0.34, triangle, 2.2));
      for (let k = 0; k < 8; k++) tone(o, (i * 4 + k / 2) * beat, beat * 0.4, hz([x, y, x, y][k % 4]) * (k % 4 === 2 ? 2 : 1), 0.08, square, 6);
      for (let k = 0; k < 4; k++) tone(o, (i * 4 + k + 0.5) * beat, 0.02, 3100, 0.06, square, 50);
    });
    line(o, beat, `-:1 D5:.5 G5:1 F5:.5 D5:1 | C5:1.5 A4:.5 C5:2 | -:1 Bb4:.5 Eb5:1 D5:.5 Bb4:1 | A4:1 C5:1 F5:2 |
                   -:1 G5:.5 Bb5:1 A5:.5 G5:1 | F5:1.5 D5:.5 F5:2 | E5:1 G5:1 C5:1 E5:1 | D5:1.5 F#5:.5 A5:2`, 0.2, p => square(p, 0.25), 1.6);
    return crush(o);
  },
};
