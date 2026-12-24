# Levels

All rooms are in one JSON file: `AvioncitoCore/Sources/AvioncitoCore/Resources/levels.json`. They are flown in the order of the file.

## Try your own levels without building the app

1. In Files on the iPhone, open On My iPhone, Avioncito. `levels-original.json` is a copy of the built-in levels.
2. Save an edited copy as `levels.json` in the same folder. With a cable, Finder can do this too.
3. Start a flight. The game reads the file before every run. `Start` in the menu picks the first room.

If the file has a mistake, the game lists every problem with its room, element and value, and offers the built-in levels. Delete or rename `levels.json` to go back to them.

On a computer, this checks a file and flies `demoRoute` through each room:

    swift run --package-path AvioncitoCore levels path/to/levels.json

## Room

| Key | Meaning |
| --- | --- |
| `id`, `name` | A unique name, and the one the player sees |
| `width`, `height` | Metres. Width 8 to 40, height 7 to 10 |
| `background` | Optional scenery: `seeds`, `atlas`, `candles`, `flowers`, `pistons`, `clock`, `automata`, `flywheels` or `constellation`. It adapts to the elements of the room and never changes the rules |
| `guide` | Optional hints on the screen: `steer` teaches tilting and braking, `dive` shows how to drop after two crashes, if the last one was in the upper half of the room |
| `freeRetries` | Optional. `true` if a crash here costs no plane |
| `start` | Where the plane starts again after a crash. In the first room, also where the run starts |
| `exit` | Opening in the right wall, from `bottom` to `top`. `opensWith` is `"nothing"` or `"instrument"` |
| `elements` | Everything in the room |
| `demoRoute` | Optional. Reach each `x`, then wait there until at least `minY`. Used by the demo and the checker, never by the player |

## Elements

Every element needs a unique `id`, a `type` and `x`, its centre in metres from the left wall.

| Types | Other keys |
| --- | --- |
| `lamp`, `vent`, `bellows` | `air`, `pulse` (required for bellows). They stand on the floor |
| `candle` | `height`, `air`, `y` |
| `table`, `coatStand`, `planter`, `coil` | `width`, `height`, `y`, `moves`, `pulse` |
| `shelf`, `basket`, `pendulum`, `gear`, `arc`, `moth` | The same, but `y` is required |
| `dew`, `spark`, `instrument` | `y` |

- `y` is the bottom edge, and the floor if left out. For dew, spark and instrument it is the centre.
- `air`: `width` of the column, `top` it reaches, and `strength` in metres per second. The plane sinks 1.1 by itself, plus 0.12 for each drop of dew it carries.
- `moves`: how far it goes to each side of its place in `x` and `y`, and the seconds for a full trip in `every`.
- `pulse`: active for `on` seconds out of `every`. An obstacle only does harm while it is active.

## Storyboard

`scripts/storyboard` draws a level file as a PDF, in Spanish, with a plan, a table and a sequence of pictures for each room. The descriptions of the built-in rooms are in `texts.js`.

    cd scripts/storyboard && npm install && npm run build -- path/to/levels.json storyboard.pdf
