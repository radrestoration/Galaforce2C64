# Galaforce 2 C64 port - technical notes

Source of truth: `bbc/src` (Kevin Edwards' BBC source). Verify against it, never guess. Infrastructure came from the Galaforce 1
C64 port (`../Galaforce1C64`).

## Approach
The BBC source was translated mechanically to ca65 once (`tools/bbc2ca65.py`, bbc/src -> src-c64/game/*.s; now a stand-in for
rad-tools `common/beebasm2ca65.py`, the translator shared with CrazeeRider, whose translation of the whole BBC build assembles to Kevin's bytes). Those files are now the
maintained C64 source and carry the port's edits; a `diff` against a fresh translation shows them. Only what the C64 does differently
is replaced: drawing, the OS (keys, joystick, frame timing, colours), sound, start-up. All game logic is the BBC's, in BBC
coordinates; only the display is mapped.

- `src-c64/game.s` includes everything. `hal.s` = BBC OS replacement (check_key takes the BBC's negative INKEY numbers),
  `sprite.s` = display, `sound.s` = SID, `game.cfg` = memory map.
- `game.s` sets the charmap to plain ASCII (cc65's `-t c64` maps character constants to PETSCII).
- Generated data (`src-c64/gen`, made by the Makefile): graphics (make_c64gfx.py, make_c64obj.py), keys (make_keys.py), sound
  (make_sound_g2.py, g2music.py). Each generator checks its own result.

## Memory
| Where | What |
|---|---|
| $02-$EF | game zero page ($F0-$FB: music driver and its work area) |
| $0334-$07FF | variables |
| $080D-$3FFF | code and tables |
| $4000 / $4400 / $50A0 | screen matrix / sprite shapes and strips / pattern and font data, large lookup tables |
| $6000-$7F3F | bitmap |
| $8000-$93FF | music driver and tunes (in the PRG) |
| $9400 | sprite tables (not in the PRG) |
| $A400-$ABFF | SID frequency table (made at start-up) |
| $C000-$CFFF | strip_xor's unrolled routines (made at start-up) |

## Display
VIC bank 1, multicolour bitmap. BBC MODE 5 (160 pixels, 2 bits) has the C64's cell width, so BBC pixel value v is C64 value v.
A BBC byte keeps a pixel's two bits in different nibbles, the C64 side by side: all pixel data is converted (`tools/bbcpix.py`).

- **Rows:** 25 against the BBC's 32. Sprites: C64 line = BBC line * 199/239 (`spr_ymap`). Text, score, lives: `rowmap`. Bullets and
  bombs: `rowmapG`. The play area covers the whole screen, score and lives lines included.
- **Objects:** `ObjectProcess` only moves an object and calls `ObjDraw`, which fills its sprite entry and pending strip; `ObjErase`
  when it goes. Multiplexer: 7 sprites plus the ship on sprite 7.
- **Wide objects:** 13-14 pixels wide, a multicolour sprite is 12. Sprite (first 12) + a one-byte strip XORed into the bitmap
  (pixels 12-15). `make_c64gfx.py` proves sprite + strip == the BBC graphic for both X parities. X unit = 2 pixels.
- **Strips (strip_xor):** an unrolled routine made at start-up (strip_gen) with one 9-byte block per bitmap line
  (`lda (sx_src),y / eor LINE,x / sta LINE,x / iny`), one copy for columns 0-31 and one for 32-39, entered at the first line and
  stopped by an RTS patched over the block after the last (put back afterwards; interrupts never call it). 16 rows: 403 cycles.
  Strips are clipped at line 8: nothing is XORed over the score digits.
- **Stars:** the BBC code (address based); they wrap at the bitmap's end ($7F40).

**The ship's strip** is not a plain XOR: the level flags and lives are on the ship's lines, and its right edge mixed with them
(v1.0.0, user report). `ship_mask` fills `ship_buf` with (bitmap AND strip pixels) EOR strip; XORed in, the strip comes out
solid, and XORed again it is gone, whatever else was XORed there meanwhile. Entry 0 only: `strip_erase` and `flush_one`
point `sx_src` at `ship_buf`. `make test-ship`. Alien strips stay plain XOR.
The change (erase, mask, plot, move the sprite) takes about 24 raster lines, up to 40-45, with the VIC-II's own cycle use and the
sprite interrupts (measured with a model that adds them: badlines 40 cycles, sprites 2 per line). It must be over before the beam
reaches the sprite, so `flush_window` only lets a flush start above the ship `SHIP_LEAD` (64) lines before it: the least
margin left is 36 lines. At 32 the sprite move was seen to land after the beam had started on the ship (strip and sprite a few
steps apart for a frame).

**The ship is never in the multiplexer's list** (fixed 2026-12-12; v1.0.0 had it there as well as on sprite 7): `od_entry` put every
new entry on `nl`, entry 0 included, so the ship was drawn twice, the list copy swapped in at line 30 of the next frame while sprite
7 moved at once; a moving ship showed a doubled left side with the strip (only at the new place) missing from the old copy. It also
used one of the 7 sprites. `make test-ship` checks the list never holds entry 0.

## Frame pacing
One pass of the game loop stands for one tick of the BBC's 50 Hz (NTSC: every 6th frame is not counted). The real BBC pass is
~37,500 cycles at 2 MHz, just under a frame (`make bbc-pass`); the C64 has about half that.

- `spr_frame` = ship values, `spr_build` (the sprite list), then wait for the next tick. Whenever the beam is in the blank
  (lines 251..28), `spr_present` brings the strips up to date and releases the new list, which the interrupt swaps in at line 30.
  If a released list has not been swapped yet, the next pass skips build and flush; if released between lines 30 and 42 the top
  interrupt is re-run (`SPR_RETOP_MAX`).
- The blank is not the only window: `flush_window` works out the line below every strip that changes, and `spr_present` may start
  from there on (the ship apart). Never while the beam is on the ship, forced updates included.
- The ship: `spr_ship_take` only notes it; `strip_flush` does the ship's strip first and moves sprite 7 at once (`ship_show`). Moving
  the two at different times showed as a doubled ship (user report, 2026-12-07; ~7% of frames).
- Still possible: an alien tail redraw that ends after line 42 shows new tails with the old sprite list for a frame (about 15% of
  updates PAL, 25% NTSC in a busy run). Avoiding it fully would need a bitmap double buffer or all wide objects as two sprites.
- `spr_wait` credits one tick per pass (backlog at most 2), so slow passes are made up.
- Interrupts: line 30 (swap, first sprites), then one per sprite re-use, 251, and line 8 (the BBC's vsync
  event: counters and music, with interrupts enabled so line 30 can nest).
- Measure: `make speed`, `tools/profile_slow.py`, `tools/profile_strips.py`. Test runs diverge when timing changes, so compare
  routine costs, not two games.

## Colour
The four pixel values are kept; what they look like is chosen (`hal.s`): colour 1 = matrix high nibble and D025, colour 2 = matrix
low nibble and the sprites' own colours, colour 3 = colour RAM and D026. Tails and sprites share the palette, so they match.
- `wave_palette`: tables `wp1-wp3` by (level - 1) mod 8; wave 1 is the original's.
- `title_colours`, `hs_colours`: rows of the static pages. `hud_cols`: the score line (colour RAM; nothing else draws there). The
  lives line is left alone: bullets and strips cross it and would take its colour.
- Tried and rejected (user): 15-colour stars through per-cell colour RAM (tinted text and bullets), a rainbow title.

- Dark background tints per galaxy and a gradient were tried and removed (user): the background stays black.

### Effects (`effects.s`, not in the BBC game)
- A star warp during "ENTERING GALAXY" was tried and removed (user: the look did not work).
- Border fade: `galaxy_fade` as "ENTERING GALAXY" is printed: 48 ticks, three colours of the palette's hue up and down
  (`fade_ramps`); a flash takes precedence.
- Flash: `flash_smart` (white, 3 ticks), `flash_ship` (red, 6): border and background, ended by `flash_tick` in the vsync interrupt.

## Sound
- **Music** = Martin Galway's driver from the BBC game (bbc/object/MOBJ.o, 5120 bytes with the five tunes), run unchanged.
  `tools/g2music.py` moves it from $4400 to $8000 (code operands, the command jump table, the tune table, the address operands in
  the tune streams, the vibrato-table address in the instrument blocks, zero page $C0-$C7 -> $F0-$F7) and verifies the bytes sent to
  the SN76489 are identical for all five tunes.
- Its SN76489 write routine is patched to `JMP sn_write`, which keeps a shadow of the chip; `music_tick` maps that to SID voices
  (pulse 50%; periods through a 1024-entry table made at start-up for this machine's clock; volume -> sustain level).
- Tunes: Y=4 title (loops), 10 level start, 16 life lost, 22 game over, 28 high score entry (loops).
- **Effects** = the BBC's SoundFx blocks and ENVELOPE lines played through the BBC sound model (`tools/make_sound_g2.py`) into
  per-frame (period, level) pairs. Explosions: noise on voice 3; shot and extra life: pulse on voice 2.
- Waveforms and levels are a choice; the user has approved music and effects by ear.

## Game code changes for speed
- `BullAlienCol`: with 2+ bullets the aliens that can be hit are chained once per call (`BuNext`, `bu_ok`), rebuilt after a hit.
  `PlotBull` is unrolled. `make test-bullets` compares both with the BBC's way.
- `check_key` uses a table (gen/keys.inc).

## C64-side speed work (2026-12-07)
Each change was checked against the build before it (same inputs, same outputs):
- `music_tick` puts a voice into the SID only when the driver has written to it (`sn_dirty`): -250 cycles a tick.
  `tools/test_sound_equiv.py OTHER.prg OTHER.lbl`
- Line-30 interrupt: the first 7 sprites are programmed by unrolled blocks, $D010 written once: 730 -> 455 cycles.
  `tools/test_irq_equiv.py`
- `spr_build`: dropping the gone entries and sorting are one pass (in-order entries inline, `sb_ins` for the rest), the first 7
  objects are copied without the timing constraints: -20 to -25%. `tools/test_build_equiv.py`
- `BullAlienCol`: the chain of hittable aliens now also leaves out those whose columns no bullet in the air reaches (`BuMin`,
  `BuMax`), and is used from one bullet up. `make test-bullets`.
- `PlotBull`: the address inline (a bullet's Y is a multiple of 8).
- `od_entry`: one chunk/parity index, `sp_ptr` table, Y kept: 290 -> 272 cycles. `tools/test_objdraw_equiv.py`
Remaining larger costs in slow passes: the interrupts, `spr_build`, `strip_xor`, `PlotBull`, `MoveStars`, `ObjDraw`/`od_entry`,
`strip_flush`. Ideas not tried (each around 1% of a frame): unrolled stars (room in the DATA area, $5BA8-$5FFF), unrolled sprite
re-use handlers, fewer copies in `strip_flush`. Skipping unchanged objects was measured (about a quarter of `ObjDraw` calls) and
would gain very little after the cost of the check.

**Fixed 2026-12-07:** `PlotBull` and `PlotBomb` had been calling `xycalc` (the text rows' mapping, which goes backwards at BBC row
23) instead of `xycalcG`: shots and bombs were drawn up to 27 lines from where the aliens' mapping puts them.

## Tests
`make test-tables` compares every data table of the BBC build with the C64 one. It exists because the translator turned BBC `EOR`
inside expressions into ca65 `.bitxor` without brackets (different precedence; the shared translator brackets them): the option keys (P S K CTRL) printed garbage over
the screen (user report, 2026-12-07).
`tools/test_game.py` = a 6502 interpreter with a VIC-II raster / CIA keyboard model; `tools/test_game.py FRAMES out.png keys...`
draws any moment (`NTSC=1`, `RAMINV=1`). `make test`, `make soak`.

## Loading screens
`intro/intro.s` is a program of its own, first on the disk; it loads the file "game". Made from the original disc (`Disc039-Galaforce2PIAS6.ssd`, not in the repo; the user's copy):
`Gala2In` (its BASIC calls machine code that draws the "presents" screen with the OS's plots), `Galafor` (MODE 7 instruction
pages, then `*RUN Gala2Ti`, the title picture, then `*RUN Gala2`, Kevin's protected game loader, not used here).
- Order and waits as on the disc: presents (2.55 s or a key), four pages, title picture while loading (5 s first, or a key).
- Only the extracted screens are kept (user: "just want the loading screens"): `intro/presents.mode5` (screen memory after
  `Gala2In`'s code ran on OS 1.20 in the interpreter), `title.mode5`, `pages.bas.txt`; `make extract DISC=...` remakes them.
- 200 lines: presents loses blank margins and 40 identical lines of its empty box (lossless); the title picture loses lines 29,
  40, 44, 49, 86, 89 (stars) and 2 blank ones.
- Page text changed: the C64 keys; the f1/f5 wide/narrow paragraph replaced by the joystick line;
  "SPACE or FIRE" prompts; no K line. SHIFT (smart bomb) is not
  listed, as on the disc.
- All VIC bank 3 ($C000-$FFFF), above where the game's file loads. `make test-intro`; run on real hardware by the user (2026-12-08).

## Input
Keys and joystick (port 2) together, no K option (user, real-hardware test 2026-12-08): `controls` and `PrMyB4` OR them. Fire
starts a game from the title / high scores (`new_fire`: only after the button was seen up) and ends the demo (`spc_or_fire`).
The game's GET READY wait is not skipped by fire. Galaxy select, pause, smart bomb and name entry are keyboard only.

## Big ships
Galaxies 4, 8, 12, 16 (`Sect3/7/11/15`): halves 32 lines tall (two sprite chunks each), 32+ hits per half, no visible sign of a
hit (sound only), as in the BBC code. Headless auto-aim destroys all four galaxies' (user could not, 2026-12-08). Two ships =
8 chunks on overlapping lines for 7 sprites: one lower chunk is pushed 4-6 lines down (visible gap). Not fixed.

## Open
- Crowded rows: the multiplexer pushes a sprite down when no sprite is free (typically 1-7% of sprites by up to 9 lines, level 14
  more). Its strip follows (`s_shift`, `make test-tails`). A sprite pushed off the bottom would be dropped and leave its strip; none
  was dropped in the levels measured.
- The PRG has file gaps (bitmap, sound at $8000): a loader with separate files would load faster.
- f1/f5 (`Extras`) is a stub: the BBC re-programmed the CRTC for the picture's aspect.
- Room: ~1,190 bytes free below $4000 ($3B5A-$3FFF), ~88 in the DATA area. If more is needed: the key tables (512 bytes, 15 keys
  used) or the effects data could follow the music driver at $9400 (the sprite tables would move up).

## Shared code, second round (2026-12-14)
`tools/c64shot.py`, `soundmap.py`, `modes.py` and `sim6502.py` are stand-ins for rad-tools `common/` modules (`bbcpix.py` keeps its old names on top of `common/modes.py`; `make_sound_g2.py` takes the SID / SN clocks from `common/soundmap.py`). Finding rad-tools: `tools/radtools.py` (generated bootstrap), the standard Makefile search and `mk/port.mk` (`release`, `publish`, `check-release`). The PAL/NTSC detection in `hal.s` is the same routine as rad-tools `c64/timing.s` (`c64_detect_ntsc`, `c64_frame_counts`); this port keeps its own copy, which is wired to its sprite interrupt. Built: `make gen` leaves `src-c64/gen` unchanged, the PRG, the d64 and the intro are byte-identical, the zip has the same contents.
