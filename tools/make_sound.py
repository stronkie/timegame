#!/usr/bin/env python3
"""make_sound.py - the original chiptune music and sound effects of
Stronkie's Time Arcade.  Writes build/gen/sound.i.

Music: 3 channels (0 lead, 1 bass, 2 harmony or drums) of 16-sample
waveforms (square, pulse, triangle, saw) and a noise loop; channel 3 plays
the effects.  Every tune is composed here (chords + a motif that is varied),
so nothing is taken from any other game.

Channel stream: pairs of bytes (note, frames).  note 0 = rest, 1..84 = C1..B7,
$ff = back to the start, $fc = stop, $fe nn = instrument nn, $fd vv = volume vv.
Song header: 3 words offset of the streams (from the header), then per channel
instrument, volume (0-64), decay (volume/64 lost per frame x 4).
"""
import math, os, random, struct, sys

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'build', 'gen')
os.makedirs(OUT, exist_ok=True)

# ------------------------------------------------------------------ instruments
SQUARE, PULSE, TRI, SAW, NOISE, PULSE12 = range(6)
def waves():
    sq = [100 if i < 8 else -100 for i in range(16)]
    pu = [90 if i < 4 else -60 for i in range(16)]
    p12 = [90 if i < 2 else -40 for i in range(16)]
    tr = [int(-110 + 220 * (i / 8)) if i < 8 else int(110 - 220 * ((i - 8) / 8)) for i in range(16)]
    sw = [int(-110 + 220 * i / 15) for i in range(16)]
    rnd = random.Random(7)
    nz = [rnd.randrange(-110, 110) for _ in range(2048)]
    return [sq, pu, tr, sw, nz, p12]
WAVES = waves()

NOTES = {'C': 0, 'C#': 1, 'DB': 1, 'D': 2, 'D#': 3, 'EB': 3, 'E': 4, 'F': 5, 'F#': 6, 'GB': 6, 'G': 7,
         'G#': 8, 'AB': 8, 'A': 9, 'A#': 10, 'BB': 10, 'B': 11}
def note(name):            # 'C4' -> 1..84
    name = name.upper()
    pc = NOTES[name[:-1]]; octv = int(name[-1])
    return (octv - 1) * 12 + pc + 1
def period(n):
    f = 440 * 2 ** ((n - 46) / 12)
    return int(round(3546895 / (f * 16)))

QUAL = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 7, 10), 'm7': (0, 3, 7, 10), 'maj7': (0, 4, 7, 11),
        'sus': (0, 5, 7), 'dim': (0, 3, 6)}
def chord(sym):
    root = sym[0].upper(); rest = sym[1:]
    if rest[:1] in ('#', 'b'):
        root += rest[0].upper() if rest[0] == '#' else 'B'; rest = rest[1:]
    return NOTES[root], QUAL[rest]

# ------------------------------------------------------------------ composer
def compose(seed, chords, tempo, style):
    """chords: one per bar (16 sixteenths).  Returns 3 lists of (note, 16ths)."""
    rnd = random.Random(seed)
    lead_oct = style.get('lead_oct', 5)
    rhythms = style.get('rhythms', [[4, 2, 2, 4, 4], [2, 2, 2, 2, 4, 4], [4, 4, 2, 2, 4], [6, 2, 4, 4], [2, 2, 4, 2, 2, 4]])
    def scale_notes(key_pc, minor):
        steps = (0, 2, 3, 5, 7, 8, 10) if minor else (0, 2, 4, 5, 7, 9, 11)
        return sorted(set((key_pc + s) % 12 for s in steps))
    key_pc, key_min = style['key']
    sc = scale_notes(key_pc, key_min)
    def nearest_tone(prev, pcs, up=None):
        cands = []
        for o in range(lead_oct - 1, lead_oct + 2):
            for pc in pcs:
                n = (o - 1) * 12 + pc + 1
                if note('A%d' % (lead_oct - 1)) <= n <= note('E%d' % (lead_oct + 1)): cands.append(n)
        if up is not None:
            c2 = [c for c in cands if (c > prev if up else c < prev)]
            if c2: cands = c2
        return min(cands, key=lambda c: abs(c - prev) + rnd.random() * 2)
    def bar_motif(ch, prev, rhythm):
        root, q = chord(ch)
        tones = [(root + i) % 12 for i in q]
        out = []
        up = rnd.random() < 0.5
        for k, ln in enumerate(rhythm):
            if k == 0 or ln >= 4:
                n = nearest_tone(prev, tones, up if k else None)
            else:
                n = nearest_tone(prev, sc, up)
            if rnd.random() < 0.12 and k > 0: n = 0          # a little breath
            out.append((n, ln)); prev = n or prev
            if rnd.random() < 0.3: up = not up
        return out, prev
    # motif A for the first 2 bars, repeated (transposed onto the chords) with a new ending
    lead = []
    prev = note('E%d' % lead_oct)
    rA = [rnd.choice(rhythms) for _ in range(2)]
    nb = len(chords)
    state = rnd.getstate()
    for b, ch in enumerate(chords):
        if b % 4 < 2:
            rnd.setstate(state) if b % 4 == 0 else None
            m, prev = bar_motif(ch, prev, rA[b % 2])
        else:
            m, prev = bar_motif(ch, prev, rnd.choice(rhythms))
        if b == nb - 1:            # end on the root, long
            root, q = chord(ch)
            m = m[:-1] if len(m) > 1 else m
            used = sum(l for _, l in m)
            m.append((nearest_tone(prev, [root]), 16 - used))
        lead += m
        if b % 4 == 1: state = rnd.getstate()
    # bass
    bass = []
    bstyle = style.get('bass', 'root8')
    for ch in chords:
        root, q = chord(ch)
        r = (style.get('bass_oct', 2) - 1) * 12 + root + 1
        if bstyle == 'root8': pat = [(r, 2)] * 8
        elif bstyle == 'oct': pat = [(r, 2), (r + 12, 2)] * 4
        elif bstyle == 'walk': pat = [(r, 4), (r + q[1], 4), (r + q[2], 4), (r + 12, 4)]
        elif bstyle == 'march': pat = [(r, 3), (0, 1), (r + 7, 3), (0, 1), (r + 12, 3), (0, 1), (r + 7, 3), (0, 1)]
        elif bstyle == 'sparse': pat = [(r, 4), (0, 4), (r + 7, 4), (0, 4)]
        elif bstyle == 'gallop': pat = [(r, 2), (r, 1), (r, 1), (r + 7, 2), (r + 7, 1), (r + 7, 1)] * 2
        bass += pat
    # channel 2: harmony arpeggio or drums
    third = []
    if style.get('drums'):
        for ch in chords:
            third += [('K', 2), ('H', 2), ('S', 2), ('H', 2), ('K', 2), ('K', 2), ('S', 2), ('H', 2)]
    else:
        astyle = style.get('arp', 'arp16')
        for ch in chords:
            root, q = chord(ch)
            base = (style.get('arp_oct', 4) - 1) * 12 + root + 1
            tones = [base + i for i in q]
            if astyle == 'arp16': pat = [(tones[i % len(tones)], 1) for i in range(16)]
            elif astyle == 'arp8': pat = [(tones[i % len(tones)], 2) for i in range(8)]
            elif astyle == 'stab': pat = [(0, 2), (tones[1], 2), (0, 2), (tones[2], 2)] * 2
            elif astyle == 'pad': pat = [(tones[1], 8), (tones[2], 8)]
            third += pat
    return lead, bass, third

def stream(events, tempo, drums=False):
    out = bytearray()
    for n, ln in events:
        frames = ln * tempo
        if drums:
            if n == 'K': seq = [(0xfd, 64), (note('C3'), 3), (0, frames - 3)]
            elif n == 'S': seq = [(0xfd, 50), (note('A4'), 4), (0, frames - 4)]
            else: seq = [(0xfd, 22), (note('C7'), 2), (0, frames - 2)]
            for a, b in seq:
                if b > 0 or a >= 0xfd: out += bytes([a, b])
            continue
        while frames > 250:
            out += bytes([n, 250]); frames -= 250
        out += bytes([n, frames])
    out += bytes([0xff, 0])
    return bytes(out)

SONGS = {}
def song(name, chords, tempo, style, inst=(SQUARE, TRI, PULSE), vols=(40, 44, 22), decays=(3, 1, 6), seed=None):
    lead, bass, third = compose(seed if seed is not None else hash(name) & 0xffff, chords, tempo, style)
    dr = bool(style.get('drums'))
    s = [stream(lead, tempo), stream(bass, tempo), stream(third, tempo, drums=dr)]
    i3 = NOISE if dr else inst[2]
    SONGS[name] = (s, (inst[0], inst[1], i3), vols, decays)

def jingle(name, notes, tempo, inst=SQUARE, vol=48, decay=2, bassnotes=None):
    lead = [(note(n) if n != '-' else 0, l) for n, l in notes]
    bass = [(note(n) if n != '-' else 0, l) for n, l in (bassnotes or [('-', sum(l for _, l in notes))])]
    s = [stream(lead, tempo)[:-2] + bytes([0, 250, 0xfc, 0]),       # $fc: stop (jingle ends)
         stream(bass, tempo)[:-2] + bytes([0, 250, 0xfc, 0]),
         bytes([0, 250, 0xfc, 0])]
    SONGS[name] = (s, (inst, TRI, PULSE), (vol, 40, 0), (decay, 1, 0))

C = lambda *a: list(a)
song('title', C('C', 'Am', 'F', 'G', 'C', 'Am', 'F', 'G', 'F', 'G', 'Em', 'Am', 'F', 'G', 'C', 'C'), 6,
     dict(key=(0, False), bass='oct', arp='arp16', lead_oct=5), inst=(SQUARE, TRI, PULSE12), vols=(44, 46, 18), seed=11)
song('hub', C('Am', 'F', 'C', 'G', 'Am', 'F', 'Dm', 'E'), 8,
     dict(key=(9, True), bass='walk', arp='arp8', lead_oct=5), inst=(TRI, TRI, PULSE), vols=(46, 42, 18), decays=(1, 1, 4), seed=21)
song('era1', C('C', 'C', 'G', 'G', 'F', 'F', 'G', 'C'), 9,
     dict(key=(0, False), bass='sparse', arp='stab', lead_oct=5, rhythms=[[4, 4, 4, 4], [8, 4, 4], [4, 4, 8]]),
     inst=(SQUARE, SQUARE, SQUARE), vols=(36, 34, 18), decays=(4, 4, 8), seed=72)
song('era2', C('D', 'Bm', 'G', 'A', 'D', 'Bm', 'G', 'A'), 6,
     dict(key=(2, False), bass='root8', arp='arp16', lead_oct=5), inst=(PULSE, SQUARE, PULSE12), vols=(40, 38, 16), seed=76)
song('era3', C('Em', 'Em', 'C', 'B', 'Em', 'Am', 'B', 'Em'), 7,
     dict(key=(4, True), bass='march', arp='stab', lead_oct=5), inst=(PULSE12, SQUARE, PULSE), vols=(38, 44, 16), seed=78)
song('era4', C('Dm', 'Bb', 'C', 'Am', 'Dm', 'Bb', 'C', 'Dm'), 8,
     dict(key=(2, True), bass='sparse', arp='arp16', lead_oct=5), inst=(TRI, SAW, TRI), vols=(46, 34, 20), decays=(1, 2, 3), seed=79)
song('era5', C('F', 'Dm', 'Bb', 'C', 'F', 'Dm', 'Bb', 'C'), 5,
     dict(key=(5, False), bass='oct', arp='arp8', lead_oct=5), inst=(SQUARE, TRI, PULSE), vols=(40, 44, 16), seed=80)
song('era6', C('G', 'G', 'C', 'D', 'G', 'Em', 'C', 'D'), 6,
     dict(key=(7, False), bass='walk', drums=True, lead_oct=5), inst=(PULSE, TRI, NOISE), vols=(40, 44, 30), decays=(3, 1, 10), seed=81)
song('era7', C('Am', 'G', 'F', 'G', 'Am', 'G', 'F', 'E'), 6,
     dict(key=(9, True), bass='gallop', drums=True, lead_oct=5), inst=(SQUARE, SAW, NOISE), vols=(38, 34, 30), decays=(3, 2, 10), seed=82)
song('era8', C('C', 'F', 'G', 'C', 'Am', 'F', 'G', 'C'), 6,
     dict(key=(0, False), bass='oct', arp='stab', lead_oct=5), inst=(SQUARE, TRI, PULSE), vols=(40, 44, 18), seed=83)
song('era9', C('Dm', 'A', 'Dm', 'C', 'F', 'C', 'Gm', 'A'), 5,
     dict(key=(2, True), bass='root8', arp='arp16', lead_oct=5), inst=(PULSE, TRI, PULSE12), vols=(40, 42, 14), seed=84)
song('ending', C('C', 'G', 'Am', 'F', 'C', 'G', 'F', 'C'), 9,
     dict(key=(0, False), bass='walk', arp='arp16', lead_oct=5), inst=(SQUARE, TRI, PULSE12), vols=(44, 44, 18), decays=(1, 1, 4), seed=99)
jingle('j_crystal', [('C5', 2), ('E5', 2), ('G5', 2), ('C6', 2), ('E6', 2), ('G6', 2), ('C7', 8)], 4, inst=PULSE12, vol=46,
       bassnotes=[('C3', 6), ('G3', 6), ('C4', 8)])
jingle('j_lose', [('G5', 4), ('F#5', 4), ('F5', 4), ('E5', 12)], 6, inst=SQUARE, vol=40,
       bassnotes=[('C3', 12), ('C2', 12)])
jingle('j_start', [('G4', 2), ('C5', 2), ('E5', 2), ('G5', 6)], 4, inst=SQUARE, vol=40)

# ------------------------------------------------------------------ effects
RATE = 11025                     # period 322
def sfx_tone(f0, f1, ms, vol=110, wave='sq', noise=0.0, decay=True, vib=0):
    n = int(RATE * ms / 1000); out = []; ph = 0.0
    rnd = random.Random(int(f0 + f1 + ms))
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t
        if vib: f *= 1 + 0.03 * math.sin(i / RATE * 2 * math.pi * vib)
        ph += f / RATE
        if wave == 'sq': v = 1 if (ph % 1) < 0.5 else -1
        elif wave == 'tri': v = 4 * abs((ph % 1) - 0.5) - 1
        else: v = math.sin(ph * 2 * math.pi)
        v = v * (1 - noise) + rnd.uniform(-1, 1) * noise
        a = (1 - t) if decay else (1 if t < 0.8 else (1 - t) * 5)
        out.append(int(max(-127, min(127, v * vol * a))))
    return out
def sfx_noise(ms, vol=120, lowpass=0.5, rise=False):
    n = int(RATE * ms / 1000); out = []; rnd = random.Random(ms); y = 0
    for i in range(n):
        t = i / n
        k = lowpass * ((1 - t) if not rise else t) + 0.05
        y += (rnd.uniform(-1, 1) - y) * k
        a = (1 - t) ** 1.5 if not rise else math.sin(t * math.pi)
        out.append(int(max(-127, min(127, y * vol * 2.2 * a))))
    return out
def seq(*parts):
    o = []
    for p in parts: o += p
    return o

SFX = [
    ('BOUNCE', sfx_tone(880, 860, 45)),
    ('HIT', sfx_tone(1320, 1300, 40)),
    ('BREAK', seq(sfx_tone(700, 300, 40, noise=0.4), sfx_noise(70, 90, 0.6))),
    ('SHOOT', sfx_tone(1800, 300, 130, vol=90)),
    ('BOOM', sfx_noise(380, 125, 0.35)),
    ('EAT', seq(sfx_tone(500, 700, 35, wave='tri'), sfx_tone(700, 500, 35, wave='tri'))),
    ('POWER', sfx_tone(300, 1500, 300, vol=90, vib=12)),
    ('JUMP', sfx_tone(300, 900, 110, vol=90)),
    ('KICK', seq(sfx_tone(200, 80, 60, wave='sin', vol=127), sfx_noise(40, 60, 0.3))),
    ('WIN', seq(sfx_tone(523, 523, 70), sfx_tone(659, 659, 70), sfx_tone(784, 784, 70), sfx_tone(1046, 1046, 160))),
    ('LOSE', sfx_tone(600, 90, 550, vol=110)),
    ('WARP', sfx_noise(900, 100, 0.08, rise=True)),
    ('SELECT', sfx_tone(1000, 1000, 25, vol=80)),
    ('LIFE', seq(sfx_tone(988, 988, 50), sfx_tone(1319, 1319, 120))),
    ('GEM', seq(sfx_tone(1568, 1568, 40, wave='tri'), sfx_tone(2093, 2093, 90, wave='tri'))),
    ('STEP', sfx_tone(220, 180, 20, vol=60, wave='tri')),
    ('ROTATE', sfx_tone(600, 900, 30, vol=70)),
    ('LINE', seq(sfx_tone(400, 1600, 160, vol=100), sfx_noise(60, 60, 0.7))),
    ('THRUST', sfx_noise(60, 50, 0.2)),
    ('SPLAT', seq(sfx_tone(400, 100, 120, noise=0.5))),
]

# ------------------------------------------------------------------ output
def main():
    L = ['; generated by tools/make_sound.py - do not edit']
    L.append('\tsection\tsound_c,data_c')
    for i, w in enumerate(WAVES):
        L.append('wave%d:\tdc.b\t%s' % (i, ','.join(str(v & 255) for v in w)))
    L.append('\teven')
    L.append('silence:\tdc.w\t0,0')
    for name, smp in SFX:
        if len(smp) & 1: smp = smp + [0]
        L.append('sfx_%s:' % name.lower())
        for k in range(0, len(smp), 32):
            L.append('\tdc.b\t' + ','.join(str(v & 255) for v in smp[k:k + 32]))
    L.append('\tsection\tsound,data')
    L.append('wave_tab:\t; pointer, length in words')
    for i, w in enumerate(WAVES): L.append('\tdc.l\twave%d\n\tdc.w\t%d' % (i, len(w) // 2))
    L.append('sfx_tab:\t; pointer, length in words')
    for name, smp in SFX: L.append('\tdc.l\tsfx_%s\n\tdc.w\t%d' % (name.lower(), (len(smp) + 1) // 2))
    for i, (name, _) in enumerate(SFX): L.append('SFX_%s\tequ\t%d' % (name, i))
    L.append('SFX_PERIOD\tequ\t%d' % int(round(3546895 / RATE)))
    L.append('periods:\tdc.w\t0,' + ','.join(str(min(65535, period(n))) for n in range(1, 85)))
    for name, (streams, inst, vols, decs) in SONGS.items():
        L.append('song_%s:' % name)
        off = 16
        offs = []
        for s in streams: offs.append(off); off += len(s)
        L.append('\tdc.w\t%d,%d,%d' % tuple(offs))
        L.append('\tdc.b\t%d,%d,%d,%d,%d,%d,%d,%d,%d,0' % (inst[0], vols[0], decs[0], inst[1], vols[1], decs[1], inst[2], vols[2], decs[2]))
        assert off >= 14
        for s in streams:
            for k in range(0, len(s), 32): L.append('\tdc.b\t' + ','.join(str(b) for b in s[k:k + 32]))
        L.append('\teven')
    open(os.path.join(OUT, 'sound.i'), 'w').write('\n'.join(L) + '\n')
    tot = sum(len(s) for _, s in SFX)
    print('sound: %d songs, %d effects (%d bytes)' % (len(SONGS), len(SFX), tot))
main()
