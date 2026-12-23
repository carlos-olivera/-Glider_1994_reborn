# Avioncito

A wooden toy plane glides through an abandoned observatory. Steer by tilting your iPhone, ride the warm air from vents, lamps and candles, and keep off the furniture. Everything is 3D, drawn in pure black and white pixels.

Avioncito is a free, open-source, non-commercial and unofficial tribute, inspired by Glider 4.0 by John Calhoun. It is not for sale and will not be published in any app store. The plane, rooms, enemies, art, sounds and music are original. It is not affiliated with or endorsed by the authors or publishers of any earlier game.

## Run it

Needs Xcode 26 or later and iOS 26 or later.

1. Open `Avioncito.xcodeproj`.
2. Choose your team under Signing & Capabilities.
3. Run on an iPhone. In the simulator, use the arrow keys instead of tilting.

## Code

- `AvioncitoCore`: the flight rules and rooms, with tests. Run them with `swift test --package-path AvioncitoCore`.
- `Avioncito`: the app, in RealityKit with a Metal post effect.
- `scripts/sounds`: generates every sound and tune.
- `LEVELS.md`: how to change the rooms, which are in a JSON file that the app can also load from Files.

The font is Pixelify Sans, under the SIL Open Font License.
