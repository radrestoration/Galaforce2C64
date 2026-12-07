#!/bin/bash -e
# Build the original BBC Galaforce 2 once more with the labels the headless runs need printed (build/bbctrace/syms.txt) and the
# image build/bbctrace/out.ssd; tools/bbc_pass.py then runs it in the 6502 interpreter.   tools/bbc_trace.sh
cd "$(dirname "$0")/.."
[ -f tools.cfg ] && . tools.cfg
BEEBASM=${BEEBASM:-beebasm}; BEEBASM=${BEEBASM/#\~/$HOME}
make -s bbc >/dev/null
mkdir -p build/bbctrace
cd bbc
cp Master.mak Trace.mak
printf '\n' >> Trace.mak
for s in start main_loop gogo Event VSyncMast Demo ObjSt ObjX ObjY ObjGra ObjFrm ObjHei level lives ActAliens MaxAlID UptoID counter seed; do
  printf 'PRINT "SYM %s ",~%s\n' $s $s >> Trace.mak
done
$BEEBASM -i Trace.mak -di G2_BLANK.ssd -do ../build/bbctrace/out.ssd | grep '^SYM' > ../build/bbctrace/syms.txt
rm -f Trace.mak
