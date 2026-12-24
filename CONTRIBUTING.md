# Contributing

Bug reports, ideas and new rooms are welcome.

## Report a problem

Open an [issue](../../issues) with your device, its iOS version, the room, and what you expected. A screen recording helps a lot, because everything here moves.

## Share a room

1. Read [LEVELS.md](LEVELS.md) and edit a copy of `AvioncitoCore/Sources/AvioncitoCore/Resources/levels.json`.
2. Give the room a `demoRoute` and check the file:

       swift run --package-path AvioncitoCore levels path/to/levels.json

3. Fly it on a phone. The checker proves that a room can be crossed, not that it is fun.
4. Open an issue with the file, or a pull request.

A good room teaches one decision, and never hides what is about to hurt.

## Change the code

- Rules that can be tested without a phone go in `AvioncitoCore`. Run `swift test --package-path AvioncitoCore`.
- `scripts/build.sh` builds the app for the simulator, and `scripts/screenshots.sh` takes pictures of every room.
- Tilting stays the only way to fly, there are no cuts between rooms, and the picture stays black and white.
- Text in the game is in English.
- Send only work that is your own. Do not add art, sounds, rooms or names from other games.
- By contributing you agree to share your code under the [MIT license](LICENSE), and your rooms, art and sounds under [CC BY 4.0](LICENSE-ASSETS).
