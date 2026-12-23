import { effects, music, RATE } from './synth.mjs';
import fs from 'fs';
const out = process.argv[2];
for (const [prefix, set] of [['', effects], ['music-', music]]) for (const id in set) {
  const a = set[id](), b = Buffer.alloc(44 + a.length);
  b.write('RIFF', 0); b.writeUInt32LE(36 + a.length, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE, 28); b.writeUInt16LE(1, 32); b.writeUInt16LE(8, 34); b.write('data', 36); b.writeUInt32LE(a.length, 40);
  a.forEach((v, i) => { b[44 + i] = Math.round(v * 127) + 128; });
  fs.writeFileSync(`${out}/${prefix}${id}.wav`, b);
}
