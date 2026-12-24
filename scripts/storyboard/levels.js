// Turns a level file into the rooms that rules.js and scene.js use, like LevelFile.swift does.
// Check the file first with: swift run --package-path AvioncitoCore levels <file>
const air = ['lamp', 'vent', 'bellows'];

export function rooms(file) {
  return file.rooms.map(r => {
    const room = { id: r.id, name: r.name, width: r.width, height: r.height, start: r.start, elements: r.elements, route: r.demoRoute ?? [],
      exit: { ...r.exit, needsSpark: r.exit.opensWith === 'instrument' }, lifts: [], obstacles: [], dew: [] };
    for (const e of r.elements) {
      const pulse = e.pulse && { period: e.pulse.every, duty: e.pulse.on / e.pulse.every };
      if (e.type === 'dew') room.dew.push(e);
      else if (e.type === 'spark' || e.type === 'instrument') room[e.type] = e;
      else {
        if (e.air) room.lifts.push({ id: e.id, kind: e.type, x: e.x, bottom: air.includes(e.type) ? 0 : e.y ?? 0, ...e.air, ...pulse });
        if (!air.includes(e.type)) {
          room.obstacles.push({ id: e.id, kind: e.type, x: e.x, y: (e.y ?? 0) + e.height / 2, width: e.width ?? 0.3, height: e.height, pulse,
            sway: e.moves && { dx: e.moves.x, dy: e.moves.y, period: e.moves.every } });
        }
      }
    }
    return room;
  });
}
