# Galaforce 2 - Commodore 64 port

Original BBC Micro game *Galaforce 2 (Aliens' Revenge)* (c) Kevin Edwards 1987-2021, published by Superior Software
on *Play It Again Sam 6*, with music by Martin Galway. Commodore 64 port by Rad Restoration. **Version 1.0.1.**

The first game is here too: [Galaforce for the Commodore 64](https://github.com/radrestoration/Galaforce1C64).

This port is built from the source Kevin Edwards published: https://github.com/KevEdwards/Galaforce2BBC

<p align="center">
  <img src="screenshots/loading.png" alt="The loading picture" width="30%">
  <img src="screenshots/title.png" alt="The title screen" width="30%">
  <img src="screenshots/highscores.png" alt="The high-score table" width="30%">
</p>
<p align="center">
  <img src="screenshots/gameplay1.png" alt="Game play: galaxy 1" width="30%">
  <img src="screenshots/gameplay2.png" alt="Game play: galaxy 3" width="30%">
  <img src="screenshots/gameplay3.png" alt="Game play: galaxy 7" width="30%">
</p>

## Credits

- **Kevin Edwards**: *Galaforce 2*, its design, graphics data and 6502 source. The game code in `src-c64/game/` is his,
  translated to ca65 and edited for the C64; each file keeps his copyright header. `bbc/` holds his published source, changed
  only so that it builds on Linux (path separators, file name case, output paths), with a Makefile added and his README
  renamed to `bbc/README-BBC.md`.
- **Martin Galway**: the music, and the music driver (`bbc/object/MOBJ.o`), which runs here moved to another address and
  otherwise unchanged.
- **Superior Software**: the original publisher.
- **Rad Restoration**: the Commodore 64 port (display, sound output, controls, colour, tools).

The original game, its source, graphics and music remain their authors'.

## Download

Releases are on GitHub: https://github.com/radrestoration/Galaforce2C64/releases

## Running it

`make zip` builds `build/c64/Galaforce2-C64.zip`: a 1541 disk image (`LOAD"*",8,1` then `RUN`) and the game alone as a
PRG. The program detects PAL and NTSC. The game takes about a second to start.

The disk starts with the loading screens of the original disc: the "Superior Software presents" screen, four pages of
instructions (SPACE or joystick fire for the next, RUN/STOP to skip them), then the title picture while the game loads.

From the source tree, `make run` starts it in VICE (`make run MODEL=ntsc` for NTSC).

## Controls

| Key | Does |
|---|---|
| SPACE or joystick fire | start a game |
| RETURN | on the title: galaxy select. In play: fire |
| Z / X | left / right |
| `:` `;` or `=` / `/` | up / down |
| SHIFT | smart bomb, when you have one |
| P | pause |
| S | sound on / off |
| CTRL | one / two players (title and galaxy select) |
| CRSR up / down | choose the starting galaxy (galaxy select) |
| RUN/STOP | give up the game |

A joystick in port 2 works alongside the keyboard: it moves and fires, and its button starts a game.

## Differences from the BBC game

- The screen is 25 character rows to the BBC's 32: positions are squeezed vertically, and the play area runs over the
  score and lives lines.
- Colours are added: the BBC game used four.
- New: the screen flashes for a smart bomb or a lost ship, and the border fades up and down as a galaxy is entered.
- No wide/narrow screen option, and no keyboard/joystick choice (K): both work at once.

## Building

You need cc65 (`cl65`), Python 3 with Pillow, and [rad-tools](https://github.com/radrestoration/rad-tools) (the PAL / NTSC timing
and the disk image writer come from it). Copy `tools.cfg.tmpl` to `tools.cfg` if they are not on your path or beside the ports.

    make            the BBC original (needs beebasm) and the C64 game
    make c64        build/c64/galaforce2.prg only
    make d64        build/c64/galaforce2.d64: the loading screens, then the game
    make intro      build/c64/intro.prg: the loading screens
    make help       all targets

## Tests

The tests run the program in a small 6502 interpreter with a model of the VIC-II and CIA (`tools/test_game.py`): no
emulator. `test-tables` also needs beebasm; `test-intro` needs the C64 character ROM that comes with VICE.

    make test       all of the following
    make test-game  play the first wave and compare the objects on screen with their BBC graphics
    make test-sound the music driver sends what the BBC's does; effects start and end
    make test-bullets, make test-strips   the optimised routines against plain versions of them
    make test-tails, make test-effects    wide objects stay in one piece; the flashes end cleanly
    make test-ship                        the ship over the level flags and lives
    make test-tables                      the data tables against the BBC build (needs beebasm)
    make test-intro                       the loading screens and loader; the game starts correctly after them
    make soak       play from every start level looking for crashes (slow)

## Releasing

Release builds also need `zip`, `sha256sum` and Git. Commit all changes first, and add release notes under a `## vX.Y.Z`
heading in `CHANGELOG.md`.

    make release                    versioned zip and SHA256SUMS in build/release/
    make publish TAG=v1.0.0 DRY=1   check the release notes and show what would happen
    make publish TAG=v1.0.0         tag, build, push the tag and create a GitHub release (needs gh)

Tags containing a hyphen create prereleases.

## Layout

| Path | Holds |
|---|---|
| `bbc/` | the BBC source and its build: the reference the port follows |
| `src-c64/game/` | the game, translated once from `bbc/src` and maintained by hand since |
| `src-c64/hal.s` | what the BBC's OS did: keys, joystick, colours, start-up |
| `src-c64/sprite.s` | display: sprite multiplexer, bitmap tails, background |
| `src-c64/sound.s` | SID driver for the BBC's music and effects |
| `src-c64/gen/` | made by the build from the BBC source (not in git) |
| `intro/` | the loading screens: the program, and the pictures and instruction text taken from the original *Play It Again Sam 6* disc (`make extract DISC=...` remakes them) |
| `tools/` | generators, tests, profilers |

`NOTES.md` has the technical notes.
