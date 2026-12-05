#!/bin/sh
# Build Stronkie's Time Arcade:  sh tools/build.sh          (VER=0.5 by default)
#                               DEMO=1 sh tools/build.sh   (the free demo)
# Needs the Stronkie Soft Amiga toolkit:  . /home/claude/amiga-toolkit/setup.sh
#   tools/make_gfx.py    -> build/gen: bobs, backgrounds, era pictures, font, loading picture
#   tools/make_sound.py  -> build/gen/sound.i: the music and the effects
#   vasmm68k_mot -m68000 -> TimeArcade (loader), TimeArcade.game, Install-HD
#   crunch.py            -> the packed game (floppy only)
#   tools/make_disk.py   -> .adf + hard drive zip;  tools/make_whd.py -> WHDLoad
#   tools/add_intro.py   -> the Stronkie Soft boot intro on the floppy
set -e
cd "$(dirname "$0")/.."
TK=${AMIGA_TK:?run . amiga-toolkit/setup.sh first}
VER=${VER:-0.5}
if [ "$DEMO" = "1" ]; then B=build/demo; SUF="${VER}_DEMO"; DF="-DDEMO=1"; else B=build; SUF="$VER"; DF=""; fi
export VER DEMO BUILD=$B
mkdir -p $B/gen
python3 tools/make_gfx.py $B/gen
python3 tools/make_sound.py $B/gen
ASM="vasmm68k_mot -quiet -m68000 -Fhunkexe -kick1hunks -nosym -I$B/gen -Isrc $DF"
$ASM -o $B/TimeArcade.game src/main.s
$ASM -o $B/TimeArcade src/loader.s
$ASM -o $B/Install-HD src/install.s
python3 $TK/tools/pack/crunch.py $B/TimeArcade.game $B/TimeArcade.game.packed
python3 tools/make_disk.py "$SUF"
if [ "$DEMO" = "1" ]; then
  python3 tools/make_whd.py "$VER" --demo $B/TimeArcade.game
else
  python3 tools/make_whd.py "$VER"
fi
# the Stronkie Soft boot intro (floppy only)
[ -f $TK/intro/disk/SSIntro ] || (cd $TK/intro && ./build.sh)
python3 $TK/tools/add_intro.py $B/StronkiesTimeArcade_V$SUF.adf $B/intro.adf
mv $B/intro.adf $B/StronkiesTimeArcade_V$SUF.adf
echo "built $B/StronkiesTimeArcade_V$SUF.adf"
