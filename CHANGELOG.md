# Changelog

Galaforce 2 C64 port, newest first. `make publish TAG=vX.Y.Z[-rcN]` uses the
`## vX.Y.Z[-rcN]` section below as the GitHub release notes, so add the section
(heading plus text) before publishing. Keep unreleased work under `## Unreleased`.

## v1.1.0 - 2026-12-11

- Fixed: the ship was drawn twice, as its own sprite and again as one of the aliens' sprites. The second copy followed a frame
  late, so a moving ship could show a doubled left side and a missing right edge. It also took one of the seven alien sprites,
  so crowded rows now have one more to use.
- Fixed: the right edge of the ship changed colour or disappeared when it passed over the level flags at the bottom left
  (and the lives at the bottom right).

## v1.0.0 - 2026-12-10

First C64 release: Galaforce2-C64.zip holds a 1541 disk image (LOAD"*",8,1 then RUN), the game alone as a PRG
(Galaforce2-C64-game-only.prg) and README.md.

- The whole game from Kevin Edwards' BBC source, translated to ca65 and kept in BBC coordinates: waves and patterns, bosses,
  pick-up capsules, one or two players, galaxy select and high scores.
- Aliens and the ship are hardware sprites (a raster multiplexer); wide objects have a one-byte tail in the bitmap.
- Martin Galway's music driver from the BBC game drives the SID; the sound effects are made from the BBC's sound blocks and
  envelopes.
- Added colour: a palette for each wave, a coloured title page, high-score table and score line.
- Added effects: the screen flashes for a smart bomb and a lost ship, and the border fades as a galaxy is entered.
- Back on the title page after a game or demo, the level flags show galaxy 1 again (the BBC leaves the last ones up).
- The original disc's loading screens: "Superior Software presents", the instructions (with the C64's keys) and the title
  picture.
- Keyboard and joystick (port 2) work at the same time, with no K option; SPACE or fire starts a game.
- PAL and NTSC, at the BBC's 50 Hz pace on both.

### Known issues

- In crowded rows some aliens are drawn a few lines lower than they are; with two big ships on screen (galaxies 8 and 12)
  one can show a thin gap across it.
- A wide alien's tail can lag its body by a frame now and then, more on NTSC.
- The busiest moments can run a little slow.
- The screen is shorter than the BBC's: objects can overlap on screen without touching in the game.
- The BBC's wide/narrow screen option (f1/f5) does nothing.
- Loading from a stock 1541 takes a couple of minutes in all.
