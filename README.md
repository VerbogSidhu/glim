# Glim

A little lantern creature who lives on your Mac. Glim is a tamagotchi-style pet with a pixel-art lantern home, and a desktop
buddy who wanders along your Dock and the tops of your windows, gets up to mischief, and dances to your music.

![Glim with a flaming sword](docs/fiery-pose-preview.png)

## What he does

- **Grows up** from an egg through several forms, based on how you look after him: food, baths, sleep, play, and attention.
- **Lives in a lantern**: an all pixel-art home with rooms, a pantry, a garden, a closet, mini-games, trips, an album and awards.
- **Roams your desktop**: walks the Dock line, climbs onto windows, naps, reads, paints, fishes, and has dozens of little hobbies.
  How lively he is (Chill, Playful, Wild) is up to you. Chill is the default: company, not a show.
- **Wears outfits**: one thing per spot (neck, ears, hat, eyes, clip), so a scarf, a crown and sunglasses all at once.
- **Plays ball**, and about 1 throw in 5 isn't really a ball: bombs, bowling balls, eggs that hatch angry chickens, jelly,
  magnets, paint, ice, gum, a disco ball and more, each with rare twists.
- **Gets visitors**: birds, snails, frogs, a flying saucer, ghosts at night, snow in winter, presents, letters.
- **Remembers things** that happened to him, and brings them up later.
- **Dances to Music.app**: he finds the beat of whatever's playing and bobs, headbangs, air-guitars and waves a lighter along,
  reacts to drops, skips and your favourite artists, and sings a line or two of the chorus.

| | |
|---|---|
| ![Outfits](docs/outfits-preview.png) | ![Music moves](docs/music-moves-preview.png) |
| ![Visitors](docs/visitors-preview.png) | ![Joke balls](docs/joke-balls-preview.png) |

## Install

1. Download **Glim.zip** from the [latest release](https://github.com/VerbogSidhu/glim/releases/latest) and unzip it.
2. Move **Glim.app** to your Applications folder.
3. The first time, **right-click Glim.app and choose Open**, then Open again. Glim isn't signed with an Apple developer
   certificate, so macOS asks once. (Or run `xattr -dr com.apple.quarantine /Applications/Glim.app`.)

Glim updates himself: he checks GitHub once a day and asks before installing anything. You can also use
**Check for Updates…** in his menu. His save lives in `~/Library/Application Support/Glim/`, so updates never touch it.

Requires macOS 15 or later, on Apple silicon.

## Privacy

- **Window outlines**: to walk on your windows, Glim reads where windows are on screen. Never their titles or contents.
- **Music**: Music.app announces what's playing to the whole Mac; Glim listens for that. To find the beat he asks macOS for
  permission to hear Music's audio, and keeps only how loud it is from moment to moment. Nothing is recorded.
  Say no and he still dances, just to a steady groove. Turn it all off with **Dance to Music** in his menu.
- **Lyrics**: to sing along, Glim asks [LRCLIB](https://lrclib.net), a free public lyrics library, sending the song's title,
  artist, album and length. Turn it off with **Sing Along** in his menu.
- **Updates**: once a day he asks GitHub for the latest release of this repo.

Nothing else leaves your Mac.

## Build it yourself

You need the Xcode command-line tools (Swift 6) and macOS 15.

```bash
./build.sh            # builds Glim.app here
open Glim.app
```

The rule checks run without the app:

```bash
swiftc -swift-version 5 -parse-as-library Sources/{PixelCanvas,GlimArt,Model,Life,LifeArt,LanternArt,SceneArt,Brain,BeatTracker,Lyrics,Version}.swift Tests/tests.swift -o build/tests
./build/tests
```

## Releasing

Bump the number in `VERSION`, commit, then `./release.sh` (optionally with a notes file). It builds, tags, and publishes a
GitHub release with `Glim.zip` attached, which is what the built-in updater looks for.
