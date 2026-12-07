# Galaforce 2 for the BBC Micro (Master or B), built from Kevin Edwards' source with beebasm. `make help` lists the targets.
# Output goes to ../build/bbc.
-include ../tools.cfg
tilde = $(patsubst ~%,$(HOME)%,$(1))
BEEBASM ?= beebasm
BEM     ?= b-em
override BEEBASM := $(call tilde,$(BEEBASM))
BEM_DIR := $(call tilde,$(BEM_DIR))
B       := $(abspath ../build/bbc)
SSD     := $(B)/Galaforce2BBC.ssd

.PHONY: all check run clean help
all: $(SSD)

help:
	@echo "make        $(SSD)"
	@echo "make check  compare it with the shipped image (reference/Galaforce2BBC.ssd)"
	@echo "make run    start b-em on it"
	@echo "make clean"

$(SSD): $(wildcard src/*.asm object/*.o object/Section/*.o) Master.mak Prebuild.mak bas_extra/L.bas.txt G2_BLANK.ssd
	@mkdir -p $(B)
	$(BEEBASM) -i Prebuild.mak
	$(BEEBASM) -i Master.mak -di G2_BLANK.ssd -do $@

check: $(SSD)
	cmp $(SSD) reference/Galaforce2BBC.ssd && echo "identical to the shipped Galaforce2BBC.ssd"

run: $(SSD)
	cd $(BEM_DIR) && $(BEM) $(SSD)

clean:
	rm -rf $(B)
