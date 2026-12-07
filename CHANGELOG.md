# Changelog

Galaforce 2 C64 port, newest first. `make publish TAG=vX.Y.Z[-rcN]` uses the
`## vX.Y.Z[-rcN]` section below as the GitHub release notes, so add the section
(heading plus text) before publishing. Keep unreleased work under `## Unreleased`.

## Unreleased

First C64 version of Galaforce 2, not yet released.

- The game logic is Kevin Edwards' BBC source, translated to ca65 and kept in BBC coordinates:
  waves and patterns, bosses, pick-up capsules, one or two players, galaxy select, high scores.
- Aliens and the ship are hardware sprites (a raster multiplexer); wide objects have a one-byte
  tail in the bitmap.
- Martin Galway's music driver from the BBC game drives the SID; the sound effects are made from
  the BBC's sound blocks and envelopes.
- Colours: a palette for each wave, coloured title, high-score table and score line.
- The screen flashes for a smart bomb and a lost ship; the border fades as a galaxy is entered.
- Keyboard and joystick (port 2); PAL and NTSC, at the BBC's 50 Hz pace on both.

### Known issues

- Busy waves can run a few percent slow.
- No loading screens yet.
- In crowded rows some aliens are drawn a few lines lower than they are.
- The BBC's wide/narrow screen option (f1/f5) does nothing.
- Not yet checked on real hardware.
