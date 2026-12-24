<div align="center">

<img src="docs/images/title.png" width="720" alt="The title screen: the word Avioncito in solid letters under the dome of the observatory, with the plane above it">

# Avioncito

**Tilt your iPhone. Ride the warm air. Don't touch the furniture.**

A gliding game in pure black and white, for everyone who misses the games of the first Macs.

[Play it](#play-it) · [The nine rooms](#the-nine-rooms) · [Make your own levels](LEVELS.md) · [Contribute](CONTRIBUTING.md)

<img src="docs/images/flight.gif" width="615" alt="The plane glides through a doorway from one room to the next">

</div>

A wooden toy plane is loose in an abandoned observatory, at night. It has no engine to speak of, so it always sinks. Oil lamps, floor vents, candles and bellows push it back up. Everything else breaks it.

- **You fly by tilting.** Lean the phone to move, level it to hover over a light, tip the top edge away to dive. There are no buttons to steer with.
- **One continuous shot.** You fly out of one room and into the next with the same height and speed. No cuts, no loading.
- **Real 3D, two colors.** Lights, shadows, camera shake, wind and blur are computed in full 3D, then reduced to black and white pixels with dot patterns and hard outlines.
- **Fair hazards.** Every coil, bellows and moth shows and sounds what it is about to do.
- **Rooms that react.** Books shed their pages, flowers turn, and the last dome opens. *Calm* scenery turns that off, and so does Reduce Motion.
- **Levels in one text file.** Edit it on your phone and fly it right away, without building the app.

## The nine rooms

| | |
| --- | --- |
| ![Vestibule](docs/images/0-vestibule.png)<br>**Vestibule.** Brake over a lamp and fly on. Crashes are free here. | ![Archive](docs/images/1-archive.png)<br>**Archive.** Over the table, under the basket. |
| ![Gallery](docs/images/2-gallery.png)<br>**Gallery.** A candle lifts you, if you keep off its flame. | ![Greenhouse](docs/images/3-greenhouse.png)<br>**Greenhouse.** Carry the star to the planets to open the door. |
| ![Bellows room](docs/images/4-bellows.png)<br>**Bellows room.** Wait for the breath, then cross. | ![Clock room](docs/images/5-clock-room.png)<br>**Clock room.** Be there when the gear is not. |
| ![Moth house](docs/images/6-moth-house.png)<br>**Moth house.** Two clockwork moths, two heights to choose. | ![Dynamo room](docs/images/7-dynamo-room.png)<br>**Dynamo room.** Cross between two bolts. |
| ![Dome](docs/images/8-dome.png)<br>**Dome.** Everything at once, then the sky. | |

Collect dew for points, but each drop makes the plane heavier. You have three planes. When they are gone, or when dew is left behind, you can practice a room on its own.

## Play it

Avioncito is not in any app store. You build it yourself, for free:

1. You need a Mac with Xcode 26 or later, and an iPhone with iOS 26 or later.
2. Clone this repository and open `Avioncito.xcodeproj`.
3. In Signing & Capabilities, choose your team and change the bundle identifier to one of your own. A free Apple account works, but the app then has to be installed again every seven days.
4. Run it on your iPhone. If you hear nothing, check silent mode.

No iPhone at hand? In the simulator, fly with the left and right arrow keys and dive with the down arrow.

The app also builds for iPad, but nobody has tried it there yet. If you do, [tell us](../../issues).

## Make your own levels

Rooms, sizes, air, hazards and timings are in one JSON file. Save your copy as `levels.json` in the app's folder in Files, and the next flight uses it. If something is wrong, the game says what and where. [LEVELS.md](LEVELS.md) explains every key.

## How it is made

| Folder | What is in it |
| --- | --- |
| `AvioncitoCore` | The flight rules, rooms and hints in plain Swift, with tests that fly every room |
| `Avioncito` | The app: SwiftUI, RealityKit and one Metal effect, `Dots.metal`, that turns the picture into dots |
| `scripts/sounds` | Code that synthesizes every sound and tune |
| `scripts/storyboard` | Draws a level file as a PDF, with plans and pictures of each room |

There are no third-party code libraries in the app.

## Credits

Avioncito is a free, open-source, non-commercial and unofficial tribute, inspired by Glider 4.0 by John Calhoun. It is not for sale and will not be published in any app store. The plane, rooms, enemies, art, sounds and music are original. It is not affiliated with or endorsed by the authors or publishers of any earlier game.

## License

- **Code:** [MIT](LICENSE).
- **Rooms, art, sounds and music:** [CC BY 4.0](LICENSE-ASSETS). That covers `levels.json`, the app icon, the pictures in `docs`, the sound files, and the models and tunes that the code generates. Credit "Avioncito" with a link to this repository.
- **Font:** [Pixelify Sans](Avioncito/Fonts/PixelifySans-OFL.txt), under the SIL Open Font License.
