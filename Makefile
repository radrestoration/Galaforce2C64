# Galaforce 2 - BBC Micro original and C64 port.  `make help` lists the targets.
#
# bbc/      Kevin Edwards' BBC source (beebasm), built by bbc/Makefile into build/bbc; also the read-only reference the port follows
# src-c64/  the C64 port (cc65), built into build/c64
-include tools.cfg
tilde = $(patsubst ~%,$(HOME)%,$(1))
RAD_TOOLS ?= $(firstword $(wildcard ../tools/rad-tools ../../tools/rad-tools ../../../tools/rad-tools ../rad-tools))
override RAD_TOOLS := $(call tilde,$(RAD_TOOLS))
ifneq ($(strip $(CC65_HOME)),)
CC65_HOME := $(call tilde,$(CC65_HOME))
export CC65_HOME
CL65       ?= $(CC65_HOME)/bin/cl65
endif
CL65       ?= cl65
PYTHON     ?= python3
X64SC      ?= x64sc
override CL65 := $(call tilde,$(CL65))

B    := build/c64
GEN  := src-c64/gen
PRG  := $(B)/galaforce2.prg
D64  := $(B)/galaforce2.d64
ZIP  := $(B)/Galaforce2-C64.zip
INTRO := $(B)/intro.prg
INTROSRC := intro/presents.mode5 intro/title.mode5 intro/pages.bas.txt
# OS 1.20, only for `make extract`
MOS_ROM ?= $(call tilde,$(BEM_DIR))/roms/os/os12.rom

.PHONY: all help intro extract test-intro run-intro bbc check-bbc run-bbc c64 d64 gen run run-c64 test test-game test-sound test-bullets test-strips test-tails test-ship test-effects test-tables soak speed bbc-pass sheet zip release publish clean
all: bbc c64

help:
	@echo "make            the BBC original and the C64 game"
	@echo "make c64        $(PRG) (cc65)"
	@echo "make d64        $(D64): the 1541 disk image, loading screens then the game"
	@echo "make intro      $(INTRO): the loading screens, made from intro/ (run-intro runs the d64 in VICE)"
	@echo "make extract DISC=x.ssd   remake the screens in intro/ from the original disc (needs the BBC OS 1.20 ROM: MOS_ROM=)"
	@echo "make run        run it in VICE; make run MODEL=ntsc for NTSC"
	@echo "make gen        $(GEN): graphics, keys and sound data made from the BBC source (part of the C64 build)"
	@echo "make test       the headless tests: test-game test-sound test-bullets test-strips test-tails test-ship test-effects test-tables test-intro"
	@echo "make soak       play from every start level looking for crashes (slow)"
	@echo "make speed      how close the game loop keeps to the BBC's 50 Hz, PAL and NTSC"
	@echo "make bbc        build/bbc/Galaforce2BBC.ssd, the original BBC game (beebasm)"
	@echo "make check-bbc  compare that with the shipped disc image"
	@echo "make run-bbc    build it and start b-em"
	@echo "make bbc-pass   run the BBC game headless and measure one pass of its main loop"
	@echo "make sheet      build/gfx/sprites.png: the decoded BBC sprites"
	@echo "make zip        $(ZIP): the disk image, the PRG and README.md"
	@printf '%b\n' "$(RELEASE_HELP)"
	@echo "make clean      remove build/"

bbc check-bbc run-bbc:
	$(MAKE) -C bbc $(patsubst bbc,all,$(patsubst %-bbc,%,$@))

# ---- data made from the BBC source (each generator checks its own result) ----
GENTOOLS := $(addprefix tools/,make_keys.py make_c64gfx.py make_c64obj.py make_sound_g2.py g2gfx.py g2music.py bbcpix.py sim6502.py)
gen: $(GEN)/stamp
$(GEN)/stamp: $(GENTOOLS) $(wildcard bbc/src/*.asm bbc/object/*.o bbc/object/Section/*.o)
	@mkdir -p $(GEN)
	$(PYTHON) tools/make_keys.py
	$(PYTHON) tools/make_c64gfx.py
	$(PYTHON) tools/make_c64obj.py
	$(PYTHON) tools/make_sound_g2.py
	@touch $@

# ---- the C64 game ----
c64: $(PRG)
$(PRG): src-c64/game.s src-c64/hal.s src-c64/sprite.s src-c64/sound.s src-c64/effects.s src-c64/game.cfg $(wildcard src-c64/game/*.s) $(GEN)/stamp
	@mkdir -p $(B)
	$(CL65) -g -t c64 -C src-c64/game.cfg --asm-include-dir src-c64 --asm-include-dir $(RAD_C64) --bin-include-dir bbc --bin-include-dir src-c64 -m $(B)/map.txt -Ln $(B)/galaforce2.lbl -o $@ src-c64/game.s

# ---- the loading screens: a program of their own (intro/intro.s); it loads the file "game" from the same disk ----
extract:
	@test -n "$(DISC)" || { echo "extract: DISC=the original .ssd needed"; exit 1; }
	$(PYTHON) -I tools/extract_disc.py $(DISC) $(MOS_ROM)
$(B)/intro_data.inc: tools/make_intro.py $(INTROSRC)
	@mkdir -p $(B)
	$(PYTHON) -I tools/make_intro.py $@
intro: $(INTRO)
$(INTRO): intro/intro.s intro/intro.cfg $(B)/intro_data.inc
	$(CL65) -t c64 -C intro/intro.cfg -Ln $(B)/intro.lbl -o $@ intro/intro.s
	@rm -f intro/intro.o

d64: $(D64)
$(D64): $(PRG) $(INTRO)
	$(RAD_D64) $@ "galaforce 2,g2" $(INTRO) galaforce2 $(PRG) game

run-intro: $(D64)
	$(X64SC) $(if $(MODEL),-model $(MODEL)) -VICIIfilter 0 -autostartprgmode 1 -virtualdev8 +drive8truedrive +autostart-handle-tde -8 $(D64) $(INTRO)

# MODEL=ntsc (or pal, ...): VICE's -model; unset = VICE's default
run run-c64: $(PRG)
	$(X64SC) $(if $(MODEL),-model $(MODEL)) -autostartprgmode 1 -VICIIfilter 0 $(PRG)

# ---- headless tests (tools/test_game.py: a 6502 interpreter with a small VIC-II/CIA model; no emulator) ----
test: test-game test-sound test-bullets test-strips test-tails test-ship test-effects test-tables test-intro
# the loading screens, their loader, and the game started in the memory they leave behind
test-intro: $(INTRO) $(PRG)
	$(PYTHON) -I tools/test_intro.py
	$(PYTHON) -I tools/test_intro.py skip
	$(PYTHON) -I tools/test_intro.py pickey
	NTSC=1 $(PYTHON) -I tools/test_intro.py
# the first wave: every object on screen against the BBC graphic it should be
test-game: $(PRG)
	$(PYTHON) -I tools/check_objs.py 600 space@120-130 x@300-340 return@300-600
# the music driver sends the SN76489 what the BBC's does, the SID follows, the effects play and end
test-sound: $(PRG)
	$(PYTHON) -I tools/test_sound.py 1500
# the bullet shortcut gives the BBC's result, PlotBull draws what the BBC's loop does
test-bullets: $(PRG)
	$(PYTHON) -I tools/test_bullets.py 300
# strip_xor against a plain model of it
test-strips: $(PRG)
	$(PYTHON) -I tools/test_strips.py 4000
# a wide object's tail stays with its sprite when the multiplexer moves it
test-tails: $(PRG)
	$(PYTHON) -I tools/test_tails.py
# the ship's right edge covers the flags and lives as its sprite does, and leaves them as they were
test-ship: $(PRG)
	$(PYTHON) -I tools/test_ship.py 500
# the flashes and the border fade end and put the colours back
test-effects: $(PRG)
	$(PYTHON) -I tools/test_effects.py
# the data tables against Kevin's BBC build: the translation kept them
test-tables: $(PRG)
	BEEBASM="$(BEEBASM)" $(PYTHON) -I tools/test_tables.py
soak: $(PRG)
	$(PYTHON) -I tools/soak_levels.py 1500
speed: $(PRG)
	$(PYTHON) -I tools/speed.py
	NTSC=1 $(PYTHON) -I tools/speed.py

# the real BBC game, run headless: how long is one pass of its main loop (the speed the C64 has to keep)
bbc-pass:
	tools/bbc_trace.sh
	$(PYTHON) -I tools/bbc_pass.py 1500

sheet:
	$(PYTHON) -I tools/g2gfx.py sheet build/gfx

# ---- releases (the same rules as the other ports) ----
# make zip                      the disk image, the PRG, README.md
# make release                  the zip named with the version, VERSION.txt inside it, SHA256SUMS -> build/release/
# make publish TAG=v1.0.0       tag it, push the tag, and a GitHub release with that zip (gh, logged in); a "-" in
#                               the tag makes it a pre-release. The release notes are that tag's "## vX.Y.Z" section
#                               of CHANGELOG.md. DRY=1 prints what it would do.
# (the zips are written fresh each time: a new staging folder, so nothing stale gets in)
zip: $(ZIP)
$(ZIP): $(PRG) $(D64) README.md
	@d=$$(mktemp -d $(B)/zip.XXXXXX) && cp $(D64) $$d/Galaforce2-C64.d64 && cp $(PRG) $$d/Galaforce2-C64-game-only.prg && \
	  cp README.md $$d/ && (cd $$d && zip -q new.zip Galaforce2-C64.d64 Galaforce2-C64-game-only.prg README.md) && mv -f $$d/new.zip $@
	@unzip -l $@

# --- Releases: the shared rules in rad-tools/release.mk (make release, make publish TAG=vX.Y.Z; see its header) ---
RELEASE_NAME      := Galaforce2-C64
RELEASE_ZIPS      := $(ZIP)
RELEASE_BUILD_CMD = $(MAKE) -B zip
-include $(RAD_TOOLS)/mk/port.mk
ifndef RAD_PORT_MK
release publish check-release:
	@echo "$@: needs rad-tools (RAD_TOOLS=/path/to/rad-tools in tools.cfg, or a tools/rad-tools folder beside the ports)" >&2; exit 1
endif
# the C64 game (c64/timing.s) and the disk image (c64/d64.py) come from rad-tools too
RAD_C64 ?= $(error the C64 build needs rad-tools with c64/timing.s (RAD_TOOLS=/path/to/rad-tools in tools.cfg))
RAD_D64 ?= $(error make d64 needs rad-tools with c64/d64.py (RAD_TOOLS=/path/to/rad-tools in tools.cfg))

clean:
	rm -rf build
