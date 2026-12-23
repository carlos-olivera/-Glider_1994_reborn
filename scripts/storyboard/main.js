import { rooms as read } from './levels.js';
import { Flight, Pilot } from './rules.js';
import { Camera1Bit, Row, drop, lift, obstacle, orrery, spark, stand } from './scene.js';
import { Vector3 } from 'three';
import { kinds, notes } from './texts.js';

const n = v => (Math.round(v * 100) / 100).toLocaleString('es', { useGrouping: false });
const file = await (await fetch('levels.json')).json(), rooms = read(file), row = new Row(rooms);
await document.fonts.load('20px Pixel');

// Fly the reference route through every room, exactly as the game's demo does.
let previous;
const flights = rooms.map(room => {
  const f = new Flight(room, previous), pilot = new Pilot(), track = [], marks = [];
  const mark = text => marks.push({ text, at: { ...f, dew: new Set(f.dew), open: f.open } });
  let step = 0, last = f.x;
  while (f.status === 'flying' && f.t < 60) {
    f.advance(1 / 60, pilot.controls(f));
    track.push([f.x, f.y]);
    if (!marks.length && f.t > 0.35) mark(previous ? 'Entra por la abertura de la izquierda, sin corte, a la altura y velocidad con que salió de la anterior.' : 'Empieza el vuelo en el punto de salida.');
    if (pilot.next > step) {
      const w = room.route[step++], up = room.lifts.find(l => Math.abs(l.x - w.x) <= l.width / 2);
      const passed = room.obstacles.filter(o => o.x > last && o.x < w.x && o.id !== up?.id).map(o => o.id);
      const goods = [f.spark && !f.lit && room.spark && 'Lleva la chispa.', f.lit && 'El instrumento ya está encendido y la salida, abierta.'].filter(Boolean).join(' ');
      mark(`${passed.length ? `Después de pasar ${list(passed)}, sube` : 'Sube'}${up ? ` con el aire de ${up.id}` : ''} hasta ${n(f.y)}\u00a0m. ${goods}`);
      last = w.x;
    }
  }
  if (f.status !== 'escaped') throw new Error(`${room.name}: the reference route no longer finishes the room`);
  mark(`Sale por la abertura de la derecha a ${n(f.y)}\u00a0m de altura.`);
  previous = f;
  return { track, marks, seconds: f.t };
});
function list(ids) { return ids.length < 2 ? ids.join('') : `${ids.slice(0, -1).join(', ')} y ${ids.at(-1)}`; }

const total = flights.reduce((sum, f) => sum + f.seconds, 0);
let pageNumber = 0;
const page = html => document.body.insertAdjacentHTML('beforeend', `<section data-foot="Avioncito · storyboard de niveles · ${++pageNumber}">${html}</section>`);
const tag = e => `<span class="tag ${kinds[e.type].group}">${e.id}</span>`;

// MARK: Pictures

const margin = 0.5;
/** The whole room from the front. The flight plane fills the picture, so metres map straight onto it. */
function portrait(index, wide) {
  const { width, height } = rooms[index], w = width + 2 * margin, h = height + 2 * margin;
  const camera = new Camera1Bit(wide, Math.round(wide * h / w)), at = row.parts[index].x + width / 2;
  row.pose(index);
  return camera.shoot(row.scene, new Vector3(at, height / 2, h / 2 / Math.tan(Math.PI / 8)), new Vector3(at, height / 2, 0));
}
const phone = new Camera1Bit(656, 303);
/** About what the phone shows at that moment. */
function still(index, flight) {
  const x = row.parts[index].x + flight.x, reach = 10.4 * 0.9, middle = rooms[index].height / 2;
  row.pose(index, flight);
  const eye = new Vector3(Math.min(Math.max(x + 2.2, reach), Math.max(row.width - reach, reach)), Math.min(Math.max(flight.y, middle - 0.5), middle + 0.5) + 0.2, 10.4);
  return phone.shoot(row.scene, eye, new Vector3(eye.x, eye.y - 0.25, 0));
}
const small = new Camera1Bit(360, 240);
function product(type) {
  const k = kinds[type], o = { kind: type, x: 0, y: 0, ...k.model };
  const object = k.model.top ? lift(o) : type === 'dew' ? drop() : type === 'spark' ? spark() : type === 'instrument' ? orrery() : obstacle(o, k.ceiling ?? 9);
  object.position.y += k.lower ?? 0;
  if (object.userData.bolt) object.userData.bolt.children.forEach((e, i) => { e.position.set(Math.sin(i * 5) * 0.2, i * 0.16 - 1.1, 0); e.scale.set(1, 0.24, 1); e.rotation.z = Math.cos(i * 5) * 0.8; });
  return small.shoot(...stand(object, k.size));
}

/** The room with its measures, hit boxes, air and labels on top. */
function map(index) {
  const room = rooms[index], w = room.width + 2 * margin, h = room.height + 2 * margin, X = x => x + margin, Y = y => room.height - y + margin;
  const out = [], labels = [];
  const box = (x, y, bw, bh, colour, dash = '') => `<rect x="${X(x - bw / 2)}" y="${Y(y + bh / 2)}" width="${bw}" height="${bh}" fill="none" stroke="#fff" stroke-width=".11" /><rect x="${X(x - bw / 2)}" y="${Y(y + bh / 2)}" width="${bw}" height="${bh}" fill="none" stroke="${colour}" stroke-width=".06" stroke-dasharray="${dash}"/>`;
  for (const l of room.lifts) {
    out.push(`<rect x="${X(l.x - l.width / 2)}" y="${Y(l.top)}" width="${l.width}" height="${l.top - l.bottom}" fill="var(--air)" fill-opacity=".16"/>`, box(l.x, (l.top + l.bottom) / 2, l.width, l.top - l.bottom, 'var(--air)', '.22 .14'));
  }
  const track = flights[index].track.map(([x, y]) => `${X(x).toFixed(2)},${Y(y).toFixed(2)}`).join(' ');
  out.push(`<polyline points="${track}" fill="none" stroke="#000" stroke-width=".17"/><polyline points="${track}" fill="none" stroke="#fff" stroke-width=".08"/>`);
  for (const o of room.obstacles) {
    if (o.sway) out.push(box(o.x, o.y, o.width + 2 * o.sway.dx, o.height + 2 * o.sway.dy, 'var(--danger)', '.1 .12'));
    out.push(box(o.x, o.y, o.width, o.height, 'var(--danger)'));
  }
  const { bottom, top } = room.exit;
  out.push(`<line x1="${X(room.width)}" x2="${X(room.width)}" y1="${Y(bottom)}" y2="${Y(top)}" stroke="#fff" stroke-width=".26"/><line x1="${X(room.width)}" x2="${X(room.width)}" y1="${Y(bottom)}" y2="${Y(top)}" stroke="var(--good)" stroke-width=".16"/>`);
  const say = (text, x, y, colour) => {
    const lw = 0.2 + text.length * 0.235;
    x = Math.min(Math.max(x, lw / 2 + 0.05), room.width - lw / 2 - 0.05);
    // Labels step aside until none covers another.
    for (let tries = 0; tries < 30 && labels.some(b => Math.abs(b.x - x) < (b.w + lw) / 2 + 0.05 && Math.abs(b.y - y) < 0.5); tries++) y += 0.5;
    labels.push({ x, y, w: lw });
    out.push(`<rect x="${X(x - lw / 2)}" y="${Y(y + 0.22)}" width="${lw}" height=".44" fill="${colour}" stroke="#fff" stroke-width=".05"/><text x="${X(x)}" y="${Y(y - 0.135)}" font-size=".37" font-weight="700" fill="#fff" text-anchor="middle">${text}</text>`);
  };
  for (const e of room.elements) {
    const k = kinds[e.type], colour = `var(--${k.group})`, o = room.obstacles.find(o => o.id === e.id), l = room.lifts.find(l => l.id === e.id);
    if (o) say(e.id, e.x, e.type === 'moth' ? o.y + o.height : o.y, colour);
    else if (l) say(e.id, e.x, 1.15, colour);
    else say(e.id, e.x, e.y + 0.62, colour);
  }
  say('Salida', room.width, top + 0.4, 'var(--good)');
  if (index === 0) say('Inicio', room.start.x, room.start.y, '#000'); else say('Reintento', room.start.x, room.start.y, '#000');
  for (let x = 0; x <= room.width; x++) out.push(`<rect x="${X(x) - 0.24}" y="${h - 0.4}" width=".48" height=".36" fill="#fff"/><text x="${X(x)}" y="${h - 0.12}" font-size=".3" text-anchor="middle">${x}</text>`);
  for (let y = 1; y <= room.height; y++) out.push(`<rect x=".06" y="${Y(y) - 0.18}" width=".34" height=".36" fill="#fff"/><text x=".23" y="${Y(y) + 0.1}" font-size=".3" text-anchor="middle">${y}</text>`);
  return `<svg class="map" viewBox="0 0 ${w} ${h}"><image href="${portrait(index, 1360)}" width="${w}" height="${h}" style="image-rendering:pixelated"/>${out.join('')}</svg>`;
}

// MARK: Words

function where(e) {
  const k = kinds[e.type];
  if (k.group === 'good') return `x ${n(e.x)}, y ${n(e.y)}`;
  if (e.type === 'lamp' || e.type === 'vent' || e.type === 'bellows') return `x ${n(e.x)}, en el piso`;
  return `x ${n(e.x)}, ${e.y ? `base a ${n(e.y)}\u00a0m` : 'en el piso'}`;
}
function size(e) {
  return [e.height && (e.width ? `${n(e.width)} × ${n(e.height)}\u00a0m` : `${n(e.height)}\u00a0m de alto`), e.air && `aire: ${n(e.air.width)}\u00a0m de ancho, hasta ${n(e.air.top)}\u00a0m, fuerza ${n(e.air.strength)}`].filter(Boolean).join('; ') || '–';
}
function timing(e) {
  const m = e.moves, p = e.pulse;
  return [m && `se mueve ${[m.x && `${n(m.x)}\u00a0m a cada lado`, m.y && `${n(m.y)}\u00a0m arriba y abajo`].filter(Boolean).join(' y ')}, ida y vuelta en ${n(m.every)}\u00a0s`,
    p && `activo ${n(p.on)}\u00a0s de cada ${n(p.every)}\u00a0s`].filter(Boolean).join('; ') || 'fijo';
}

// MARK: Pages

page(`<h1>Avioncito</h1><h2>Storyboard de niveles</h2>
  <p style="margin-top:6mm">Cinco habitaciones de un observatorio abandonado, en un solo vuelo sin cortes. Todas las posiciones, medidas y tiempos salen del archivo de niveles que carga el juego. Los dibujos imitan el estilo de la app, pero no son capturas del iPhone.</p>
  <div class="row">${rooms.map((r, i) => `<div><img src="${still(i, flights[i].marks[1].at)}"><b>${'ABCDEFGHIJ'[i]}. ${r.name}</b>${notes[r.id]?.short ?? ''}</div>`).join('')}</div>
  <div class="two" style="margin-top:7mm"><div><h3>Cómo pedir cambios</h3>
  <p>Cada elemento tiene un código. Basta con decir, por ejemplo: “mueve B5 a x 9”, “quita D4”, “haz E5 más lento” o “agrega una vela entre A2 y A3”.</p>
  <h3>Lo más importante para decidir</h3>
  <p>Hoy el recorrido es corto: el piloto automático cruza las cinco habitaciones en ${Math.round(total)} segundos. Una persona tardará más, sobre todo si busca todo el rocío. Conviene decidir cuántas habitaciones quieres y si deben ser más largas; el archivo acepta hasta 40 m de ancho por habitación.</p></div>
  <div><h3>Cómo leer los planos</h3>
  <ul style="list-style:none;padding:0"><li><span class="tag air">A1</span> Aire que levanta el avión. El recuadro azul es la zona donde empuja.</li>
  <li><span class="tag danger">A4</span> Peligro: tocar el recuadro rojo rompe el avión. El punteado rojo es todo lo que recorre al moverse.</li>
  <li><span class="tag good">A6</span> Algo que se recoge o se enciende, y la salida.</li>
  <li><b>Línea blanca</b> El vuelo de referencia, que demuestra que la habitación se puede pasar.</li>
  <li><b>Reglas</b> Metros: x desde la pared izquierda, y desde el piso.</li></ul></div></div>`);

rooms.forEach((room, i) => {
  const name = `${'ABCDEFGHIJ'[i]}. ${room.name}`, about = notes[room.id] ?? {};
  page(`<div class="head"><h2>${name}</h2><p>${room.width} × ${room.height} m · vuelo de referencia: ${n(Math.round(flights[i].seconds * 10) / 10)}\u00a0s</p></div>${map(i)}`);
  page(`<div class="head"><h2>${name}: elementos</h2></div>
    <table><tr><th>Código</th><th>Elemento</th><th>Posición (m)</th><th>Medidas</th><th>Tiempo</th><th>Función en esta habitación</th></tr>
    ${room.elements.map(e => `<tr><td>${tag(e)}</td><td>${kinds[e.type].name}</td><td>${where(e)}</td><td>${size(e)}</td><td>${timing(e)}</td><td>${about.roles?.[e.id] ?? kinds[e.type].role}</td></tr>`).join('')}
    <tr><td><span class="tag good">Salida</span></td><td>Abertura</td><td>pared derecha</td><td>de ${n(room.exit.bottom)} a ${n(room.exit.top)}\u00a0m de altura</td><td>fijo</td><td>${room.exit.needsSpark ? 'Cerrada hasta encender el instrumento con la chispa.' : 'Siempre abierta.'}</td></tr></table>`);
  page(`<div class="head"><h2>${name}: secuencia</h2><p>El vuelo de referencia, momento a momento</p></div>
    <div class="frames">${flights[i].marks.map(m => `<div class="frame"><img src="${still(i, m.at)}"><p><b>${n(Math.round(m.at.t * 10) / 10)}\u00a0s</b> ${m.text}</p></div>`).join('')}
    ${about.idea ? `<div><h3 style="margin-top:0">La idea</h3><p>${about.idea}</p><p><b>Para revisar:</b> ${about.review}</p></div>` : ''}</div>`);
});

const names = Object.keys(kinds);
for (let i = 0; i < names.length; i += 10) {
  page(`<div class="head"><h2>Catálogo de elementos${i ? ' (continúa)' : ''}</h2><p>El nombre en inglés es el que se escribe en “type”</p></div>
    <div class="kinds">${names.slice(i, i + 10).map(t => `<div><img src="${product(t)}"><p><b>${kinds[t].name}</b> · <code>${t}</code></p><p>${kinds[t].role} ${kinds[t].how}</p><p><b>Se ajusta:</b> ${kinds[t].change}</p></div>`).join('')}</div>`);
}

page(`<h2>Cómo cambiar los niveles sin Xcode</h2><div class="two" style="margin-top:4mm"><div>
  <ol><li>En el iPhone, abre la app Archivos: En mi iPhone, Avioncito. Ahí está <code>levels-original.json</code>, una copia de los niveles del juego.</li>
  <li>Cópiala a la Mac, por ejemplo con AirDrop, y guárdala como <code>levels.json</code>.</li>
  <li>Edítala con cualquier editor de texto y cambia los números.</li>
  <li>Pon <code>levels.json</code> en la misma carpeta del iPhone. Con el cable también puedes arrastrarla desde el Finder: tu iPhone, Archivos, Avioncito.</li>
  <li>Empieza un vuelo. El juego lee el archivo de nuevo cada vez, sin volver a compilar. En el menú, “Start in” elige en qué habitación empezar.</li></ol>
  <p>Si hay un error, el juego no se cierra: dice en qué habitación, elemento y dato está, y deja volar los niveles originales. Para dejar de usar tu archivo, bórralo o cámbiale el nombre.</p>
  <h3>Lo que sale del archivo</h3>
  <p>Orden, nombre y tamaño de las habitaciones; posición, tamaño, aire, movimiento y tiempos de cada elemento; inicio y altura de la salida. También se pueden agregar, repetir o quitar elementos y habitaciones.</p></div><div>
  <h3 style="margin-top:0">Un elemento, por ejemplo la vela B5</h3>
  <pre>{"id": "B5", "type": "candle",
 "x": 7.2, "y": 1.6, "height": 1.1,
 "air": {"width": 1.2, "top": 6.4, "strength": 2.4}}</pre>
  <p><code>x</code> es el centro. <code>y</code> es la base; en rocío, chispa e instrumento es el centro. <code>top</code> es hasta dónde sube el aire. <code>strength</code> debe pasar de 1,1, que es lo que cae el avión por segundo.</p>
  <h3>Movimiento y ritmo</h3>
  <pre>"moves": {"x": 1.3, "y": 0, "every": 3.2}
"pulse": {"every": 2.6, "on": 1.3}</pre>
  <p><code>moves</code>: cuánto se aparta de su centro y cuánto tarda en ir y volver. <code>pulse</code>: cada cuánto se activa y cuánto dura activo, en segundos.</p>
  <h3>Lo que todavía necesita código</h3>
  <p>Tipos nuevos de elementos o enemigos, el decorado de fondo, la música y la física del avión. La salida siempre está en la pared derecha y la entrada en la izquierda, para que el vuelo no tenga cortes.</p></div></div>`);
await Promise.all([...document.images].map(i => i.decode()));
window.isReady = true;
