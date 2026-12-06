# Stronkie's Time Arcade (Amiga 500)

Created By Mark Stronks, Stronkie Soft (c) 2026

A Time Rift has scattered 9 Time Crystals across video game history. Stronkie,
the small blue furry hero of the Stronkie Universe, jumps through the portals of
the Time Arcade from 1972 to 1984, beats the arcade challenge of every era, wins
its Time Crystal and brings them all home. Every era is an original
look-a-like / feel-a-like of the *mechanics* of its time: no real games,
characters, titles, music or sprites.

| Year | Era | What you do |
|---|---|---|
| 1972 | STRONK-BALL | 2 paddles, 1 glowing ball, first to 5 beats the robot |
| 1976 | BRICK BREAKER | paddle + ball, break every brick (3 balls) |
| 1978 | STAR INVADERS | shoot the marching invaders, hide behind 4 shields |
| 1979 | SPACE ROCKS | rotate / thrust / fire, rocks split, screen wraps |
| 1980 | MUNCH MAZE | eat every pellet, 4 blobs, Power Star for 10 s |
| 1981 | BARREL BEAST | climb to the friend, jump barrels, hammer power-up |
| 1982 | JUNGLE JUMP | 10 jungle areas, 10 Star Gems, reach the temple |
| 1983 | PIPE BROS. | bump to flip, kick away, 3 rounds, brother helps (P2 on port 1) |
| 1984 | BLOCK DROP | falling blocks, clear 10 lines for the final crystal |

Title screen, the Time Arcade hub (portals open in order), time-jump cut scenes
with Mark's era pictures, crystal screens and the ending (YOU SAVED TIME! with
score, time and Crystals: 9/9). Original pixel art, chiptune music (a tune per
era) and sound effects.

**Machine:** Amiga 500, 68000, Kickstart 3.1 / Workbench 3.1, 1 MB chip RAM. Joystick in port 2 or keyboard.

## Files
- `StronkiesTimeArcade_V0.1.adf` - full game (packed, Stronkie Soft boot intro, hard disk installer)
- `StronkiesTimeArcade_V0.1_DEMO.adf` - free demo (eras 1972, 1976, 1978)
- `..._harddrive.zip`, `..._WHDLoad.lha/.zip` - hard drive / CF card and WHDLoad versions (F10 quits)
- `print/` - manual (A5), fold-up box (A3), disk labels (A4)
- `screenshots/`, `itch/` (cover, page background, Stronkie Soft banner)

## Controls
Joystick or cursor keys, fire or Space/Return. P pause, M music, Esc back,
Help on the title: the story. See ReadMe.txt for every era.

**Developer mode:** on the title hold CTRL + SHIFT (or CTRL + ALT) and press D.
All portals open, keys 1-9 in the arcade jump into that era, N in a game wins it.

## Build
```sh
. /home/claude/amiga-toolkit/setup.sh     # the Stronkie Soft Amiga toolkit
sh tools/build.sh                          # full game  (VER=0.1)
DEMO=1 sh tools/build.sh                   # free demo -> build/demo
python3 tools/make_print.py                # print kit
```
`tools/make_gfx.py` (sprites in `tools/art.py`, era pictures from `art/src/`),
`tools/make_sound.py` (music + effects), `src/main.s` (flow), `src/engine.s`
(double-buffered blitter BOBs, text, input, music player), `src/g1..g9_*.s`
(the games), `src/loader.s`, `src/install.s`, `src/whdload.s`.
The era pictures are files on the disk (`Era1.pic` .. `Era9.pic`), loaded when you jump.

## Changelog
### V0.6.1 (06-12-2026)
- WHDLoad: the keys (Esc, P, M, cursor keys) now work on an A1200 and other 68020+ Amigas (NoKbd flag in the slave). Thanks to the A1200 player who reported it!

### V0.6 (05-12-2026)
- Brick Breaker: power-up capsules fall out of the bricks in every level: L laser (fire shoots), E wide board, C catch (the ball sticks, fire lets go), M 3 balls, S slower ball, heart = a ball more.
- Space Rocks: fixed the small rocks that flew far too fast (a bug gave them a random speed).

### V0.5.1 (05-12-2026)
- 1972 Stronk-Ball has no boss any more (the Mega Robot was too hard): 3 levels.
- Easier bosses: Brick Boss 8 hits, mothership 10, saucer 6 (shoots less), King Blob twice, the Beast 2 climbs, fewer temple fireballs.

### V0.5 (05-12-2026)
- 3 levels and a boss in every era: the Mega Robot, the Brick Boss, the mothership, a saucer, King Blob, the Beast, the temple guardians, King Crab and the Block Boss.
- New main menu and loading picture (Stronkie at the time portal) and a new Time Arcade hall, both from Mark's pictures.
- Medal times are longer to match the longer eras.

### V0.4.1 (05-12-2026)
- Fix: after clearing an era the game froze while saving to the disk, so the next game never started. The keyboard code took the system's timer signals away; now the system gets them back, and the save and every disk load after it work.

### V0.4 (05-12-2026)
- Medals per era (time based: gold / silver / bronze), best times; medals on the cabinets.
- High score board on the hub wall (pages), name entry; Pixel the robot gives hints.
- Special menu (push down in the hub): Marathon (all 9 eras, 3 lives, best time) and the secret era 1985
  SKY FIGHTER (vertical shooter, 6 waves and a boss; opens with 9 gold medals). New src/g10_sky.s, Era10.pic.
- Space Rocks fix: the bullet y speed had the wrong sign (shots went down when facing up); rocks half as fast;
  safe respawn (waits until the middle is free).
- Save file TimeArcade.sav (on the disk with the defaults; written with dos Write, WHDLoad: resload_SaveFile).

### V0.3 (05-12-2026)
- New graphics: every era has its own palette (colours 0-21 shared, 22-31 per era) and a detailed
  background in the style of the era pictures; a copper sky (colour 31 per line); CRT corners;
  the backgrounds are in the era files on the disk (Era1-9.pic), with a clean copy for erasing.
- New Time Arcade: an arcade hall with neon, 9 cabinets (the screens show open / locked / done) and a carpet.
- Big 32x32 Stronkie in the hall, a new 16x16 Stronkie in the games.
- WHDLoad: 1 MB chip base memory.

### V0.2 (04-12-2026)
- New name: **Stronkie's Time Arcade** (was STRONKIE: TIME ARCADE) - title screen,
  loading screen, story, ending, installer, WHDLoad, readmes and print kit. Real lower case letters in the font.

### Released on itch 04-12-2026 (2 euro)
- **V0.1 (03-12-2026)** - first version: title, the Time Arcade hub, time jumps,
  all nine eras, crystal screens, the ending, developer mode, free demo
  (eras 1-3), hard disk installer, WHDLoad version, print kit.
