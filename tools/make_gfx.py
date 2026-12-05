#!/usr/bin/env python3
"""make_gfx.py - all graphics of Stronkie's Time Arcade.

  build/gen/bobs.bin      every sprite as a blitter BOB (interleaved, + mask)
  build/gen/*.lz          backgrounds and pictures (320x256x5, interleaved,
                          packed with the toolkit's lz packer)
  build/gen/font8.bin     8x8 font (Ghost Zappers font, Stronkie Soft)
  build/gen/gfx.i         palette, BOB offsets, level tables, includes
  build/gen/preview_*.png
Everything is original pixel art (tools/art.py) or made from Mark's own
era pictures (art/src/*.png).
"""
import math, os, random, re, struct, subprocess, sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'build', 'gen')
os.makedirs(OUT, exist_ok=True)
VERSION = os.environ.get('VER', '0.5')
DEMO = os.environ.get('DEMO') == '1'
TK = os.environ.get('AMIGA_TK', '/home/claude/amiga-toolkit')
LZ = os.path.join(TK, 'tools', 'pack', 'lz')
sys.path.insert(0, HERE)
import art
from palette import PAL, rgb
random.seed(1984)

T = 255           # transparent in work images
W, H = 320, 256
CYCLE = (25, 26, 27, 31)    # palette entries the title/hub portals cycle (hub_pal)
PORTAL_COLS = (0x3df, 0x36f, 0xc3f, 0x9ff)

# ------------------------------------------------------------------ font
def load_font():
    txt = open(os.path.join(ROOT, 'assets', 'font_gz.txt')).read()
    vals = [int(v, 16) for v in re.findall(r'\$([0-9a-f]{2})', txt)]
    g = [vals[i * 8:i * 8 + 8] for i in range(96)]
    fix = {'$': [0x18, 0x3e, 0x60, 0x3c, 0x06, 0x7c, 0x18, 0x00], '?': [0x3c, 0x66, 0x06, 0x0c, 0x18, 0x00, 0x18, 0x00],
           "'": [0x18, 0x18, 0x30, 0x00, 0x00, 0x00, 0x00, 0x00], '_': [0, 0, 0, 0, 0, 0, 0, 0x7e],
           '@': [0x3c, 0x66, 0x6e, 0x6e, 0x60, 0x62, 0x3c, 0x00],
           '[': [0x10, 0x38, 0xfe, 0x7c, 0x38, 0x6c, 0x44, 0x00],    # star
           '^': [0x18, 0x3c, 0x7e, 0xff, 0x18, 0x18, 0x18, 0x00],    # up
           '`': [0x18, 0x18, 0x18, 0xff, 0x7e, 0x3c, 0x18, 0x00],    # down
           '{': [0x00, 0x10, 0x30, 0x7f, 0x30, 0x10, 0x00, 0x00],    # left
           '}': [0x00, 0x08, 0x0c, 0xfe, 0x0c, 0x08, 0x00, 0x00],    # right
           '~': [0x3c, 0x42, 0x99, 0xa1, 0xa1, 0x99, 0x42, 0x3c],    # (c)
           '|': [0x18, 0x3c, 0x7e, 0xff, 0x7e, 0x3c, 0x18, 0x00],    # crystal
           '*': [0x00, 0x7e, 0x7e, 0x7e, 0x7e, 0x7e, 0x7e, 0x00],    # block
           '<': [0x6c, 0xfe, 0xfe, 0xfe, 0x7c, 0x38, 0x10, 0x00],    # heart
           '>': [0x00, 0x66, 0x3c, 0x18, 0x3c, 0x66, 0x00, 0x00]}    # cross
    for ch, gl in fix.items(): g[ord(ch) - 32] = gl
    # real lower case (used for the game name "Stronkie's Time Arcade"; all other text is upper case)
    lower = {
        'a': [0x00, 0x00, 0x3c, 0x06, 0x3e, 0x66, 0x3e, 0x00], 'b': [0x00, 0x60, 0x60, 0x7c, 0x66, 0x66, 0x7c, 0x00],
        'c': [0x00, 0x00, 0x3c, 0x60, 0x60, 0x60, 0x3c, 0x00], 'd': [0x00, 0x06, 0x06, 0x3e, 0x66, 0x66, 0x3e, 0x00],
        'e': [0x00, 0x00, 0x3c, 0x66, 0x7e, 0x60, 0x3c, 0x00], 'f': [0x00, 0x0e, 0x18, 0x3e, 0x18, 0x18, 0x18, 0x00],
        'g': [0x00, 0x00, 0x3e, 0x66, 0x66, 0x3e, 0x06, 0x7c], 'h': [0x00, 0x60, 0x60, 0x7c, 0x66, 0x66, 0x66, 0x00],
        'i': [0x00, 0x18, 0x00, 0x38, 0x18, 0x18, 0x3c, 0x00], 'j': [0x00, 0x06, 0x00, 0x06, 0x06, 0x06, 0x06, 0x3c],
        'k': [0x00, 0x60, 0x60, 0x6c, 0x78, 0x6c, 0x66, 0x00], 'l': [0x00, 0x38, 0x18, 0x18, 0x18, 0x18, 0x3c, 0x00],
        'm': [0x00, 0x00, 0x66, 0x7f, 0x7f, 0x6b, 0x63, 0x00], 'n': [0x00, 0x00, 0x7c, 0x66, 0x66, 0x66, 0x66, 0x00],
        'o': [0x00, 0x00, 0x3c, 0x66, 0x66, 0x66, 0x3c, 0x00], 'p': [0x00, 0x00, 0x7c, 0x66, 0x66, 0x7c, 0x60, 0x60],
        'q': [0x00, 0x00, 0x3e, 0x66, 0x66, 0x3e, 0x06, 0x06], 'r': [0x00, 0x00, 0x7c, 0x66, 0x60, 0x60, 0x60, 0x00],
        's': [0x00, 0x00, 0x3e, 0x60, 0x3c, 0x06, 0x7c, 0x00], 't': [0x00, 0x18, 0x7e, 0x18, 0x18, 0x18, 0x0e, 0x00],
        'u': [0x00, 0x00, 0x66, 0x66, 0x66, 0x66, 0x3e, 0x00], 'v': [0x00, 0x00, 0x66, 0x66, 0x66, 0x3c, 0x18, 0x00],
        'w': [0x00, 0x00, 0x63, 0x6b, 0x7f, 0x3e, 0x36, 0x00], 'x': [0x00, 0x00, 0x66, 0x3c, 0x18, 0x3c, 0x66, 0x00],
        'y': [0x00, 0x00, 0x66, 0x66, 0x66, 0x3e, 0x0c, 0x78], 'z': [0x00, 0x00, 0x7e, 0x0c, 0x18, 0x30, 0x7e, 0x00]}
    for ch, gl in lower.items(): g[ord(ch) - 32] = gl
    return g
FONT = load_font()

def text(im, x, y, s, col, shadow=None, scale=1, outline=None):
    px = im.load()
    def put(cx, cy, c):
        for gy in range(8):
            row = FONT[ord(ch) - 32][gy] if 32 <= ord(ch) < 128 else 0
            for gx in range(8):
                if row & (0x80 >> gx):
                    for sy in range(scale):
                        for sx in range(scale):
                            X, Y = cx + gx * scale + sx, cy + gy * scale + sy
                            if 0 <= X < im.width and 0 <= Y < im.height: px[X, Y] = c
    for i, ch in enumerate(s):
        cx = x + i * 8 * scale
        if outline is not None:
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                put(cx + dx, y + dy, outline)
        if shadow is not None: put(cx + scale, y + scale, shadow)
        put(cx, y, col)

def ctext(im, y, s, col, **kw):
    sc = kw.get('scale', 1)
    text(im, (W - len(s) * 8 * sc) // 2, y, s, col, **kw)

# ------------------------------------------------------------------ helpers
def parse(rows):
    w = len(rows[0])
    for r in rows: assert len(r) == w, rows
    return [[None if c == '.' else art.CH[c] for c in r] for r in rows]

def mirror(pix):
    return [list(reversed(r)) for r in pix]

def img_from_pix(pix):
    im = Image.new('P', (len(pix[0]), len(pix)), T)
    for y, r in enumerate(pix):
        for x, c in enumerate(r):
            if c is not None: im.putpixel((x, y), c)
    return im

def paste(im, pix, x, y):
    px = im.load()
    for yy, r in enumerate(pix):
        for xx, c in enumerate(r):
            if c is not None and 0 <= x + xx < im.width and 0 <= y + yy < im.height:
                px[x + xx, y + yy] = c

def bob_bytes(pix):
    """dc.w words (incl. one extra for the shift), rows; then gfx and mask,
    both interleaved (row: plane 0..4), words per row-plane = words."""
    h = len(pix); w = len(pix[0])
    gw = (w + 15) // 16
    words = gw + 1
    gfx = bytearray(); msk = bytearray()
    for y in range(h):
        mrow = []
        for wd in range(words):
            v = 0
            for i in range(16):
                x = wd * 16 + i
                if x < w and pix[y][x] is not None: v |= 0x8000 >> i
            mrow.append(v)
        for p in range(5):
            for wd in range(words):
                v = 0
                for i in range(16):
                    x = wd * 16 + i
                    if x < w and pix[y][x] is not None and (pix[y][x] >> p) & 1: v |= 0x8000 >> i
                gfx += struct.pack('>H', v)
            for v in mrow: msk += struct.pack('>H', v)
    return struct.pack('>HH', words, h) + bytes(gfx) + bytes(msk)

def planar(im):
    """320x256 palette image -> interleaved planes (row: plane 0..4)."""
    px = im.load(); out = bytearray()
    for y in range(H):
        for p in range(5):
            for xb in range(40):
                b = 0
                for i in range(8):
                    if (px[xb * 8 + i, y] >> p) & 1: b |= 0x80 >> i
                out.append(b)
    return bytes(out)

def lzpack(data, name):
    raw = os.path.join(OUT, name + '.raw'); dst = os.path.join(OUT, name + '.lz')
    open(raw, 'wb').write(data)
    subprocess.check_output([LZ, raw, dst])
    os.remove(raw)
    n = os.path.getsize(dst)
    if n & 1: open(dst, 'ab').write(b'\0')
    return os.path.getsize(dst)

def preview(im, name, pal=PAL):
    p = im.copy()
    flat = []
    for c in pal: flat += [(c >> 8) * 17, ((c >> 4) & 15) * 17, (c & 15) * 17]
    p.putpalette(flat + [0] * (768 - len(flat)))
    p.convert('RGB').resize((640, 512), Image.NEAREST).save(os.path.join(OUT, 'preview_' + name + '.png'))

PALRGB = [rgb(i) for i in range(32)]
def nearest(c, allowed=None):
    best = None; bd = 1e9
    for i in (allowed if allowed is not None else range(32)):
        p = PALRGB[i]
        d = (c[0] - p[0]) ** 2 * 3 + (c[1] - p[1]) ** 2 * 4 + (c[2] - p[2]) ** 2 * 2
        if d < bd: bd = d; best = i
    return best

def to_game_pal(rgbimg, allowed=None, transparent_bg=None, tol=60):
    """RGB image -> palette indices of the game palette (T where background)."""
    w, h = rgbimg.size; src = rgbimg.load()
    out = Image.new('P', (w, h), T); px = out.load()
    cache = {}
    for y in range(h):
        for x in range(w):
            c = src[x, y]
            if transparent_bg is not None and transparent_bg[x][y]: continue
            k = (c[0] >> 2, c[1] >> 2, c[2] >> 2)
            if k not in cache: cache[k] = nearest(c, allowed)
            px[x, y] = cache[k]
    return out

def cut_out(rgbimg, tol=70):
    """Background mask: flood fill from the border over colours close to the
    border colour."""
    w, h = rgbimg.size; src = rgbimg.load()
    bg = [[False] * h for _ in range(w)]
    seeds = [(x, 0) for x in range(w)] + [(x, h - 1) for x in range(w)] + [(0, y) for y in range(h)] + [(w - 1, y) for y in range(h)]
    def close(a, b): return sum((p - q) ** 2 for p, q in zip(a, b)) < tol * tol
    stack = list(seeds)
    for s in seeds: bg[s[0]][s[1]] = True
    while stack:
        x, y = stack.pop()
        c = src[x, y]
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            X, Y = x + dx, y + dy
            if 0 <= X < w and 0 <= Y < h and not bg[X][Y]:
                d = src[X, Y]
                if close(c, d) and sum(d) < 330 and (d[2] > d[0]):     # dark blue/navy background only
                    bg[X][Y] = True; stack.append((X, Y))
    return bg

# ------------------------------------------------------------------ BOBs
BOBS = []          # (name, bytes)
def add_bob(name, rows_or_pix):
    pix = parse(rows_or_pix) if isinstance(rows_or_pix[0], str) else rows_or_pix
    BOBS.append((name, bob_bytes(pix)))
    BOBUSE[name] = set(c for row in pix for c in row if c is not None)
    return pix
BOBUSE = {}

def stronkie_set(prefix, mapping=None, band=False):
    frames = [('STAND', art.ST_STAND), ('WALK1', art.ST_WALK1), ('WALK2', art.ST_WALK2),
              ('JUMP', art.ST_JUMP), ('CLIMB1', art.ST_CLIMB1), ('CLIMB2', art.ST_CLIMB2), ('HURT', art.ST_HURT)]
    for nm, rows in frames:
        if band: rows = art.headband(rows)
        if mapping: rows = art.recolor(rows, mapping)
        p = parse(rows)
        add_bob('%s_%s_R' % (prefix, nm), p)
        add_bob('%s_%s_L' % (prefix, nm), mirror(p))

stronkie_set('ST')
stronkie_set('BRO', band=True)                         # the brother (yellow headband)
stronkie_set('FRI', mapping={'d': 'P', 'b': 'p', 'l': 's'})   # the friend (pink)
add_bob('CRYSTAL', [r.ljust(16, '.') for r in art.CRYSTAL])
add_bob('HEART', [r.ljust(16, '.') for r in art.HEART])
# 1972
paddle_l = ["kddk"] + ["kblk"] * 38 + ["kddk"]
add_bob('PADDLE_L', [("." + r + "...") for r in paddle_l])
paddle_r = ["k12k"] + ["k32k"] * 38 + ["k11k"]
add_bob('PADDLE_R', [("..." + r + ".") for r in paddle_r])
add_bob('BALL', art.BALL)
add_bob('ROBOT', art.ROBOT)
# 1976: Stronkie riding his board
board = [r for r in art.ST_STAND[:14]] + [
    "................",
]
brd = ["." * 32 for _ in range(15)]
brd = ["..kkkkkkkkkkkkkkkkkkkkkkkkkkkk..",
       ".kcllllllllllllllllllllllllllck.",
       ".kbbbbbbbbbbbbbbbbbbbbbbbbbbbbk.",
       ".kddddddddddddddddddddddddddddk.",
       "..kkkkkkkkkkkkkkkkkkkkkkkkkkkk.."]
_arms = [r for r in art.ST_JUMP[:14]]          # Stronkie holds the paddle up
brd += [("........" + r + "........") for r in _arms]
add_bob('BOARD', brd)
# V0.6: the wide board (expand capsule), the laser bolt and the capsules
brdw = [r[:16] + r[8:24] + r[16:] for r in brd[:5]] + [("." * 8 + r + "." * 8) for r in brd[5:]]
add_bob('BOARDW', brdw)
add_bob('LASER', ["ry".ljust(16, '.'), "yy".ljust(16, '.'), "yr".ljust(16, '.'), "rr".ljust(16, '.'), "r.".ljust(16, '.'), ".r".ljust(16, '.')])
CAP_LET = {'S': ["www", "w..", "www", "..w", "www"], 'L': ["w..", "w..", "w..", "w..", "www"],
           'E': ["www", "w..", "ww.", "w..", "www"], 'C': ["www", "w..", "w..", "w..", "www"],
           'M': ["w.w", "www", "w.w", "w.w", "w.w"]}
CAP_COL = {'S': 'o', 'L': 'r', 'E': 'b', 'C': 'g', 'M': 'c'}
for let, rows in CAP_LET.items():
    c = CAP_COL[let]
    cap = ["..kkkkkkkkkk....", ".k" + c * 10 + "k...", "k" + c * 12 + "k.."]
    body = []
    for r in rows:
        line = "k" + c * 4 + "".join('w' if ch == 'w' else c for ch in r) + c * 5 + "k.."
        body.append(line)
    cap = cap[:2] + body + [".k" + c * 10 + "k...", "..kkkkkkkkkk...."]
    add_bob('CAP_' + let, cap)
add_bob('BALL2', ["..kkkk..", ".kwwwck.", "kwwwwcck", "kwwwcclk", "kwwcclck", "kccllcck", ".kclcck.", "..kkkk.."])
# 1978
add_bob('SHIP', art.SHIP)
for nm in ('INV_A1', 'INV_A2', 'INV_B1', 'INV_B2', 'INV_C1', 'INV_C2', 'BOOM'):
    add_bob(nm, getattr(art, nm))
add_bob('SHOT', [r.ljust(16, '.') for r in art.SHOT])
add_bob('BOMB', [r.ljust(16, '.') for r in art.BOMB])
# 1979: the ship in 16 directions, the rocks
def rocket_frames():
    base = [
        "......kk........",
        ".....kcck.......",
        ".....kwck.......",
        "....kcbbck......",
        "....kbllbk......",
        "...kbbllbbk.....",
        "...kbwwbbbk.....",
        "...kbwkbbbk.....",
        "..kmbbbbbbmk....",
        "..kmbbbbbbmk....",
        ".kmmkbbbbkmmk...",
        ".kmk.kbbk.kmk...",
        ".kk..kyyk..kk...",
        "......kk........",
    ]
    src = parse(base)
    frames = []
    cx, cy = 6.5, 7.0
    for d in range(16):
        a = -d * 2 * math.pi / 16
        out = [[None] * 16 for _ in range(16)]
        for y in range(16):
            for x in range(16):
                dx, dy = x - 7.5, y - 7.5
                sx = dx * math.cos(a) - dy * math.sin(a) + cx
                sy = dx * math.sin(a) + dy * math.cos(a) + cy
                ix, iy = int(round(sx)), int(round(sy))
                if 0 <= iy < len(src) and 0 <= ix < 16:
                    out[y][x] = src[iy][ix]
        frames.append(out)
    return frames
for d, f in enumerate(rocket_frames()):
    add_bob('ROCKET%d' % d, f)
add_bob('FLAME', ["..koyk..", "..kyok..", "...kk...", "........"])
def rock(size, seed):
    rnd = random.Random(seed)
    r0 = size / 2 - 1
    pts = []
    n = 10
    for i in range(n):
        a = i * 2 * math.pi / n
        r = r0 * rnd.uniform(0.72, 1.0)
        pts.append((size / 2 - 0.5 + r * math.cos(a), size / 2 - 0.5 + r * math.sin(a)))
    im = Image.new('P', (size, size), T); d = ImageDraw.Draw(im)
    d.polygon(pts, fill=16, outline=18)
    # vector style: bright outline, dark inside, a few craters
    px = im.load()
    for i in range(size // 8 + 1):
        cx, cy = rnd.uniform(size * .3, size * .7), rnd.uniform(size * .3, size * .7)
        rr = max(1, size // 10)
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=17)
    d.polygon(pts, outline=7)
    pix = [[None if px[x, y] == T else px[x, y] for x in range(size)] for y in range(size)]
    return pix
for s, nm in ((32, 'ROCK_B'), (16, 'ROCK_M'), (8, 'ROCK_S')):
    for k in range(2):
        add_bob('%s%d' % (nm, k), rock(s, s * 10 + k))
add_bob('BULLET', [".kwk", "kwwk", ".kk."])
# 1980
for nm in ('BLOB_RED', 'BLOB_GRN', 'BLOB_PNK', 'BLOB_ORA'):
    a, b = getattr(art, nm)
    add_bob(nm + '1', a); add_bob(nm + '2', b)
add_bob('SCARED1', art.SCARED); add_bob('SCARED2', art.SCARED2)
add_bob('EYES', art.EYES)
# 1981
add_bob('BARREL1', art.BARREL1); add_bob('BARREL2', art.BARREL2)
add_bob('HAMMER', art.HAMMER)
add_bob('BEAST1', art.BEAST1); add_bob('BEAST2', art.BEAST2)
# 1982
add_bob('GEM', art.GEM)
add_bob('SNAKE1', art.SNAKE1); add_bob('SNAKE2', art.SNAKE2)
add_bob('LOG1', art.LOG1); add_bob('LOG2', art.LOG2)
# 1983
add_bob('CRAB1', art.CRAB1); add_bob('CRAB2', art.CRAB2); add_bob('CRAB_FLIP', art.CRAB_FLIP)
add_bob('CRAB1_L', mirror(parse(art.CRAB1))); add_bob('CRAB2_L', mirror(parse(art.CRAB2)))
add_bob('COIN', [r.ljust(16, '.') for r in art.COIN])
# V0.4: medals; 1985 the secret era
for nm in ('MEDAL_G', 'MEDAL_S', 'MEDAL_B'): add_bob(nm, [r.ljust(16, '.') for r in getattr(art, nm)])
add_bob('JET1', art.JET1); add_bob('JET2', art.JET2)
add_bob('BOSS', art.BOSS)
add_bob('CLOUD', art.CLOUD)
add_bob('ESHOT', [r.ljust(16, '.') for r in art.ESHOT])
add_bob('POWER', [r.ljust(16, '.') for r in art.POWER])
# V0.5 bosses
add_bob('BRICKBOSS', art.BRICKBOSS)
add_bob('CROWN', art.CROWN)

# ------------------------------------------------------------------ backgrounds
IMGS = []          # (label, bytes) lz files, all 320x256 game palette
PICS = []          # (label, palette, lz name) pictures with their own palette

def new_bg(col=0):
    return Image.new('P', (W, H), col)

def hud(im, title):
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W - 1, 15], fill=3)
    d.line([0, 15, W - 1, 15], fill=30)
    ctext(im, 4, title, 11, shadow=0)

def rect(im, x0, y0, x1, y1, c):
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=c)

def stars(im, n, y0=16, y1=255, cols=(17, 18, 1, 7), seed=1, avoid=None):
    rnd = random.Random(seed); px = im.load()
    for _ in range(n):
        x, y = rnd.randrange(W), rnd.randrange(y0, y1)
        if avoid and avoid(x, y): continue
        if px[x, y] in (0, 2): px[x, y] = rnd.choice(cols)

def add_img(label, im):
    n = lzpack(planar(im), label)
    IMGS.append((label, n))
    if label in ('bg_hub', 'pic_title', 'pic_ending'):
        hp = list(PAL)
        for i, c in zip(CYCLE, PORTAL_COLS): hp[i] = c
        preview(im, label, hp)
    else:
        preview(im, label)

# ---- 1972 STRONK-BALL
def bg_ball():
    im = new_bg(0); hud(im, 'STRONK-BALL  1972')
    rect(im, 0, 20, W - 1, 23, 18); rect(im, 0, 248, W - 1, 251, 18)
    for y in range(28, 246, 12): rect(im, 159, y, 160, y + 6, 17)
    return im
add_img('bg_ball', bg_ball())

# ---- 1976 BRICK BREAKER
BRICK_X0, BRICK_Y0, BRICK_W, BRICK_H, BRICK_COLS, BRICK_ROWS = 16, 40, 24, 10, 12, 6
BRICK_COL = [(4, 5, 6), (8, 9, 24), (10, 11, 29), (12, 13, 29), (4, 5, 6), (8, 9, 24)]
def draw_brick(im, cx, cy, cols):
    x0 = BRICK_X0 + cx * BRICK_W; y0 = BRICK_Y0 + cy * BRICK_H
    d, m, l = cols
    rect(im, x0, y0, x0 + BRICK_W - 2, y0 + BRICK_H - 2, m)
    rect(im, x0, y0, x0 + BRICK_W - 2, y0, l); rect(im, x0, y0, x0, y0 + BRICK_H - 2, l)
    rect(im, x0 + 1, y0 + BRICK_H - 2, x0 + BRICK_W - 2, y0 + BRICK_H - 2, d)
    rect(im, x0 + BRICK_W - 2, y0 + 1, x0 + BRICK_W - 2, y0 + BRICK_H - 2, d)
def bg_bricks():
    im = new_bg(2); hud(im, 'BRICK BREAKER  1976')
    px = im.load()
    for y in range(16, H):
        for x in range(W):
            if (x // 2 + y // 2) % 8 == 0 and (x + y) % 2 == 0: px[x, y] = 3
    rect(im, 0, 16, 15, H - 1, 30); rect(im, 304, 16, W - 1, H - 1, 30)
    rect(im, 0, 16, W - 1, 23, 30)
    for x in (4, 308):
        for y in range(28, H, 16): rect(im, x, y, x + 6, y + 8, 3)
    for cy in range(BRICK_ROWS):
        for cx in range(BRICK_COLS):
            draw_brick(im, cx, cy, BRICK_COL[cy])
    return im
add_img('bg_bricks', bg_bricks())

# ---- 1978 STAR INVADERS
SHIELD_X = (48, 112, 176, 240); SHIELD_Y = 186
def bg_invaders():
    im = new_bg(0); hud(im, 'STAR INVADERS  1978')
    stars(im, 70, 16, 40, seed=3)
    for sx in SHIELD_X:
        shp = ["....uuuuuuuuuuuuuuuu....",
               "...uvvvvvvvvvvvvvvvvu...",
               "..uvvuuuuuuuuuuuuuuvvu..",
               ".uvvuuuuuuuuuuuuuuuuvvu.",
               "uvvuuuuuuuuuuuuuuuuuuvvu",
               "uvuuuuuuuuuuuuuuuuuuuuvu",
               "uvuuuuuuuuuuuuuuuuuuuuvu",
               "uvuuuuuuuuuuuuuuuuuuuuvu",
               "uvuuuuuuuuuuuuuuuuuuuuvu",
               "uvuuuuuuuuuuuuuuuuuuuuvu",
               "uvuuuuuuuuuuuuuuuuuuuuvu",
               "uvuuuuuuuuuuuuuuuuuuuuvu",
               "uvuuuuuu........uuuuuuvu",
               "uvuuuuu..........uuuuuvu",
               "uuuuuu............uuuuuu",
               "uuuuu..............uuuuu"]
        paste(im, parse(shp), sx, SHIELD_Y)
    rect(im, 0, 238, W - 1, 239, 13)
    return im
add_img('bg_invaders', bg_invaders())

# ---- 1979 SPACE ROCKS
def bg_rocks():
    im = new_bg(0); hud(im, 'SPACE ROCKS  1979')
    stars(im, 120, 16, 256, seed=4)
    return im
add_img('bg_rocks', bg_rocks())

# ---- 1980 MUNCH MAZE
MAZE = [
    "###################",
    "#o.......#.......o#",
    "#.##.###.#.###.##.#",
    "#.................#",
    "#.##.#.#####.#.##.#",
    "#....#.......#....#",
    "####.#.##g##.#.####",
    "####.#.#HHH#.#.####",
    "####.#.#####.#.####",
    "#........#........#",
    "#.##.###.#.###.##.#",
    "#o.#.....P.....#.o#",
    "##.....#####.....##",
    "###################",
]
MZ_X, MZ_Y = 8, 24
def check_maze():
    rows = len(MAZE); cols = len(MAZE[0])
    for r in MAZE: assert len(r) == cols
    start = [(x, y) for y in range(rows) for x in range(cols) if MAZE[y][x] == 'P'][0]
    seen = {start}; st = [start]
    while st:
        x, y = st.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            X, Y = x + dx, y + dy
            if MAZE[Y][X] not in '#gH' and (X, Y) not in seen: seen.add((X, Y)); st.append((X, Y))
    for y in range(rows):
        for x in range(cols):
            if MAZE[y][x] in '.o': assert (x, y) in seen, (x, y)
    # no dead ends (every open tile has 2+ open neighbours) except home
    for y in range(rows):
        for x in range(cols):
            if MAZE[y][x] in '.oP':
                n = sum(MAZE[y + dy][x + dx] != '#' for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                assert n >= 2, ('dead end', x, y)
check_maze()
def bg_maze():
    im = new_bg(2); hud(im, 'MUNCH MAZE  1980')
    rows = len(MAZE); cols = len(MAZE[0])
    for y in range(rows):
        for x in range(cols):
            X, Y = MZ_X + x * 16, MZ_Y + y * 16
            c = MAZE[y][x]
            if c == '#':
                rect(im, X, Y, X + 15, Y + 15, 5)
                rect(im, X, Y, X + 15, Y + 1, 6); rect(im, X, Y, X + 1, Y + 15, 6)
                rect(im, X, Y + 14, X + 15, Y + 15, 4); rect(im, X + 14, Y, X + 15, Y + 15, 4)
                for k in range(2): rect(im, X + 4, Y + 5 + k * 5, X + 11, Y + 5 + k * 5, 4)
            elif c == '.':
                rect(im, X + 6, Y + 6, X + 9, Y + 9, 11); rect(im, X + 7, Y + 6, X + 8, Y + 6, 29)
            elif c == 'o':
                paste(im, parse([r.ljust(16, '.') for r in art.POWERSTAR][:13]), X, Y + 1)
            elif c == 'H':
                rect(im, X, Y + 7, X + 15, Y + 8, 3)
    # the gate above home
    gx = MZ_X + 9 * 16; gy = MZ_Y + 6 * 16
    rect(im, gx, gy + 13, gx + 15, gy + 15, 9)
    return im
add_img('bg_maze', bg_maze())

# ---- 1981 BARREL BEAST
# levels: (surface y, x0, x1, roll direction of barrels +1/-1)
BB_LEVELS = [(240, 8, 311, -1), (206, 8, 279, 1), (172, 40, 311, -1), (138, 8, 279, 1),
             (104, 40, 311, -1), (70, 8, 215, 1), (44, 120, 215, 0)]
BB_LADDERS = [(240, 0), (88, 1), (232, 2), (96, 3), (184, 4), (152, 5),     # (x, from level) the way up
              (40, 0), (264, 2), (56, 3), (120, 4), (56, 1)]                  # extra ones
BB_HAMMER = (160, 2)
def bg_barrel():
    im = new_bg(2); hud(im, 'BARREL BEAST  1981')
    stars(im, 50, 16, 255, cols=(3, 30), seed=6)
    # ladders (behind the girders)
    for lx, lv in BB_LADDERS:
        y0 = BB_LEVELS[lv + 1][0]; y1 = BB_LEVELS[lv][0]
        rect(im, lx, y0, lx + 1, y1 - 1, 7); rect(im, lx + 14, y0, lx + 15, y1 - 1, 7)
        for y in range(y0 + 3, y1, 6): rect(im, lx + 2, y, lx + 13, y + 1, 6)
    for i, (sy, x0, x1, dr) in enumerate(BB_LEVELS):
        rect(im, x0, sy, x1, sy + 5, 14)
        rect(im, x0, sy, x1, sy, 9)
        rect(im, x0, sy + 5, x1, sy + 5, 28)
        for x in range(x0, x1, 8):
            ImageDraw.Draw(im).line([x, sy + 1, x + 4, sy + 4], fill=28)
            ImageDraw.Draw(im).line([x + 4, sy + 4, x + 8, sy + 1], fill=28)
    # oil drum on the floor at the left, a stack of barrels by the beast
    # the cage of the friend
    cx = 176; cy = 44 - 20
    rect(im, cx - 2, cy - 2, cx + 17, cy - 1, 17)
    for x in range(cx - 2, cx + 18, 4): rect(im, x, cy - 2, x, 43, 18)
    paste(im, parse(art.recolor(art.ST_STAND, {'d': 'P', 'b': 'p', 'l': 's'})), cx, cy + 4)
    for x in range(cx - 2, cx + 18, 4): rect(im, x, cy + 4, x, 43, 18)
    text(im, cx + 24, cy + 2, 'HELP!', 9, shadow=0)
    return im
add_img('bg_barrel', bg_barrel())

# ---- 1982 JUNGLE JUMP: 10 screens
JG_GROUND = 208
# per screen: pits [(x0,x1)], vines [x], snake x or 0, log 0/1, ledges [(x0,x1,y)], gem (x, y top)
JG_SCREENS = [
    dict(pits=[], vines=[200], snake=0, log=0, ledges=[], gem=(250, 186)),
    dict(pits=[(120, 152)], vines=[], snake=0, log=0, ledges=[], gem=(128, 150)),
    dict(pits=[], vines=[96, 224], snake=0, log=1, ledges=[(140, 196, 168)], gem=(160, 146)),
    dict(pits=[(88, 120), (200, 232)], vines=[], snake=0, log=0, ledges=[], gem=(210, 150)),
    dict(pits=[], vines=[], snake=184, log=1, ledges=[(56, 112, 168)], gem=(76, 146)),
    dict(pits=[(136, 176)], vines=[64], snake=0, log=0, ledges=[(232, 288, 168)], gem=(252, 146)),
    dict(pits=[], vines=[120, 168], snake=248, log=0, ledges=[], gem=(144, 160)),
    dict(pits=[(72, 104), (184, 216)], vines=[], snake=0, log=1, ledges=[(120, 168, 168)], gem=(136, 146)),
    dict(pits=[(152, 184)], vines=[88], snake=232, log=0, ledges=[], gem=(160, 140)),
    dict(pits=[], vines=[], snake=0, log=0, ledges=[], gem=(80, 186), temple=True),
]
def jungle_backdrop(seed):
    rnd = random.Random(seed)
    im = new_bg(2); hud(im, 'JUNGLE JUMP  1982')
    d = ImageDraw.Draw(im)
    # sky gradient bands
    for i, c in enumerate((3, 30, 3)):
        pass
    for y in range(16, 120):
        for x in range(W):
            if (x + y) % 3 == 0 and y > 60: im.putpixel((x, y), 3)
    # far trees
    for k in range(9):
        x = rnd.randrange(-20, W); w = rnd.randrange(30, 60)
        d.ellipse([x, rnd.randrange(30, 70), x + w, 150], fill=25)
    # trunks
    for k in range(5):
        x = rnd.randrange(0, W - 20)
        d.rectangle([x, 60, x + rnd.randrange(8, 14), JG_GROUND], fill=19)
        d.line([x + 2, 60, x + 2, JG_GROUND], fill=20)
    # leaves canopy
    for k in range(40):
        x = rnd.randrange(-10, W); y = rnd.randrange(14, 70); r = rnd.randrange(8, 18)
        d.ellipse([x - r, y - r // 2, x + r, y + r // 2 + 4], fill=rnd.choice((26, 25, 12)))
    # hanging vines (decoration)
    for k in range(6):
        x = rnd.randrange(8, W - 8)
        ln = rnd.randrange(30, 90)
        for y in range(40, 40 + ln):
            im.putpixel((x + int(2 * math.sin(y / 7)), y), 26)
    rect(im, 0, 0, W - 1, 15, 3); d.line([0, 15, W - 1, 15], fill=30)
    ctext(im, 4, 'JUNGLE JUMP  1982', 11, shadow=0)
    return im
def jungle_screen(i, sc):
    im = jungle_backdrop(100 + i)
    d = ImageDraw.Draw(im)
    # ground
    rect(im, 0, JG_GROUND, W - 1, H - 1, 19)
    rect(im, 0, JG_GROUND, W - 1, JG_GROUND + 3, 13)
    rect(im, 0, JG_GROUND + 4, W - 1, JG_GROUND + 5, 26)
    rnd = random.Random(i)
    for k in range(60):
        x = rnd.randrange(W); y = rnd.randrange(JG_GROUND + 8, H)
        im.putpixel((x, y), rnd.choice((20, 4 if False else 20, 16)))
    for x0, x1 in sc['pits']:
        rect(im, x0, JG_GROUND, x1 - 1, H - 1, 0)
        rect(im, x0, JG_GROUND, x0 + 1, H - 1, 4 + 15)
        rect(im, x1 - 2, JG_GROUND, x1 - 1, H - 1, 4 + 15)
        for y in range(JG_GROUND + 24, H, 6):
            for x in range(x0 + 4, x1 - 4, 6): im.putpixel((x, y), 28)
    for vx in sc['vines']:
        for k in range(16):
            h = 6 + int(5 * abs(math.sin(k * 1.3)))
            d.line([vx + k, JG_GROUND - 1, vx + k + (1 if k % 2 else -1), JG_GROUND - h], fill=26 if k % 3 else 13)
        for k in range(0, 16, 4): im.putpixel((vx + k + 1, JG_GROUND - 8), 14)
    for x0, x1, y in sc['ledges']:
        rect(im, x0, y, x1 - 1, y + 7, 20)
        rect(im, x0, y, x1 - 1, y + 1, 13)
        rect(im, x0, y + 7, x1 - 1, y + 7, 19)
        for x in range(x0 + 2, x1 - 2, 6): im.putpixel((x, y + 4), 21)
    if sc.get('temple'):
        tx = 200
        for k in range(6):
            rect(im, tx + k * 8, JG_GROUND - 80 + k * 13, W - 1 - k * 0, JG_GROUND - 1, 17 if k % 2 else 18)
        rect(im, tx, JG_GROUND - 84, W - 1, JG_GROUND - 80, 21)
        rect(im, 248, JG_GROUND - 34, 279, JG_GROUND - 1, 0)
        d.pieslice([248, JG_GROUND - 50, 279, JG_GROUND - 18], 180, 360, fill=0)
        text(im, 214, JG_GROUND - 100, 'TEMPLE', 11, shadow=0)
    # arrows: where to go
    if i < 9: text(im, 304, JG_GROUND + 20, '}', 11, shadow=0)
    if i > 0: text(im, 8, JG_GROUND + 20, '{', 18, shadow=0)
    text(im, 136, JG_GROUND + 30, 'AREA %d' % (i + 1) if i < 9 else 'TEMPLE', 21, shadow=0)
    return im
for i, sc in enumerate(JG_SCREENS):
    add_img('bg_jungle%d' % i, jungle_screen(i, sc))

# ---- 1983 PIPE BROS.
# platforms: (surface y, x0, x1)
PB_PLAT = [(232, 0, 319), (184, 0, 111), (184, 208, 319), (136, 72, 247), (88, 0, 127), (88, 192, 319)]
def bg_pipes():
    im = new_bg(2); hud(im, 'PIPE BROS.  1983')
    stars(im, 60, 16, 255, cols=(3, 30, 17), seed=8)
    for sy, x0, x1 in PB_PLAT:
        th = 16 if sy == 232 else 8
        rect(im, x0, sy, x1, sy + th - 1, 20)
        for y in range(sy, sy + th, 8):
            rect(im, x0, y, x1, y, 21)
            off = 0 if (y // 8) % 2 else 8
            for x in range(x0 + off, x1, 16): rect(im, x, y, x, y + 7, 19)
    def pipe(x, y, w, h, opening):
        rect(im, x, y, x + w - 1, y + h - 1, 13)
        rect(im, x + 2, y, x + 4, y + h - 1, 29)
        rect(im, x + w - 4, y, x + w - 2, y + h - 1, 12)
        ox, oy, ow, oh = opening
        rect(im, ox, oy, ox + ow - 1, oy + oh - 1, 13)
        rect(im, ox, oy, ox + ow - 1, oy + 1, 29)
        rect(im, ox, oy + oh - 2, ox + ow - 1, oy + oh - 1, 12)
    # top pipes: come down from the top, open sideways over the top ledges
    pipe(4, 16, 20, 52, (0, 56, 32, 16))
    pipe(296, 16, 20, 52, (288, 56, 32, 16))
    rect(im, 26, 60, 31, 69, 0); rect(im, 288, 60, 293, 69, 0)
    # bottom pipes
    pipe(0, 208, 18, 24, (0, 206, 22, 6))
    pipe(302, 208, 18, 24, (298, 206, 22, 6))
    rect(im, 0, 212, 15, 231, 0); rect(im, 304, 212, W - 1, 231, 0)
    return im
add_img('bg_pipes', bg_pipes())

# ---- 1984 BLOCK DROP
WELL_X, WELL_Y, CELL, WELL_ROWS = 104, 30, 12, 18
def bg_blocks():
    im = new_bg(2); hud(im, 'BLOCK DROP  1984')
    px = im.load()
    for y in range(16, H):
        for x in range(W):
            if (x + y) % 4 == 0: px[x, y] = 3
    WW, WH = 10 * CELL, WELL_ROWS * CELL
    rect(im, WELL_X - 8, WELL_Y - 4, WELL_X + WW + 7, WELL_Y + WH + 5, 17)
    for y in range(WELL_Y - 4, WELL_Y + WH + 6, 6):
        off = 0 if (y // 6) % 2 else 4
        for x in list(range(WELL_X - 8 + off, WELL_X, 8)) + list(range(WELL_X + WW + off, WELL_X + WW + 8, 8)):
            rect(im, x, y, x, min(y + 5, WELL_Y + WH + 5), 16)
        rect(im, WELL_X - 8, y, WELL_X - 1, y, 18); rect(im, WELL_X + WW, y, WELL_X + WW + 7, y, 18)
    rect(im, WELL_X, WELL_Y, WELL_X + WW - 1, WELL_Y + WH - 1, 0)
    for (x0, y0, x1, y1) in ((240, 30, 316, 92), (240, 102, 316, 196)):
        rect(im, x0, y0, x1, y1, 30); rect(im, x0 + 2, y0 + 2, x1 - 2, y1 - 2, 3)
    text(im, 264, 36, 'NEXT', 11, shadow=0)
    text(im, 260, 110, 'LINES', 11, shadow=0)
    text(im, 260, 146, 'SCORE', 11, shadow=0)
    return im
add_img('bg_blocks', bg_blocks())

# ---- big Stronkie (from Mark's 1984 picture)
def big_stronkie(w):
    src = Image.open(os.path.join(ROOT, 'art', 'src', '09_block-drop_1984.png')).convert('RGB')
    crop = src.crop((116, 492, 540, 958))
    h = int(w * crop.height / crop.width)
    sm = crop.resize((w, h), Image.LANCZOS)
    bgm = cut_out(sm, tol=55)
    allowed = [i for i in range(32) if i not in CYCLE]
    return to_game_pal(sm, allowed=allowed, transparent_bg=bgm)
def paste_img(im, layer, x, y):
    s = layer.load(); d = im.load()
    for yy in range(layer.height):
        for xx in range(layer.width):
            c = s[xx, yy]
            if c != T and 0 <= x + xx < W and 0 <= y + yy < H: d[x + xx, y + yy] = c

BIG80 = big_stronkie(86)
blk = Image.open(os.path.join(OUT, '..', '..', 'build', 'gen', 'x')) if False else None
def bg_blocks2():
    im = bg_blocks()
    paste_img(im, BIG80, 6, 140)
    text(im, 8, 36, 'CLEAR', 9, shadow=0); text(im, 8, 48, '10 LINES', 9, shadow=0)
    text(im, 8, 68, 'FOR THE', 6, shadow=0); text(im, 8, 80, 'FINAL', 6, shadow=0); text(im, 8, 92, 'CRYSTAL!', 6, shadow=0)
    return im
IMGS[:] = [x for x in IMGS if x[0] != 'bg_blocks']
add_img('bg_blocks', bg_blocks2())

# ---- the hub: THE TIME ARCADE
HUB_FLOOR = 200
PORTAL_X0, PORTAL_DX, PORTAL_Y = 8, 34, 148     # 9 portals 32 wide
YEARS = (1972, 1976, 1978, 1979, 1980, 1981, 1982, 1983, 1984)
def bg_hub():
    im = new_bg(2)
    px = im.load()
    for y in range(0, HUB_FLOOR):
        for x in range(W):
            if (x // 4 + y // 4) % 2 == 0 and (x + y) % 2 == 0 and y > 96: px[x, y] = 3
    stars(im, 60, 0, 96, cols=(17, 18, 1, 7, 23), seed=11)
    ctext(im, 8, 'THE TIME ARCADE', 11, shadow=10, scale=2, outline=0)
    # arcade wall strip
    rect(im, 0, 132, W - 1, 135, 22); rect(im, 0, 136, W - 1, 137, 23)
    d = ImageDraw.Draw(im)
    for i, yr in enumerate(YEARS):
        x = PORTAL_X0 + i * PORTAL_DX
        # arch frame: stone with a round top
        d.rectangle([x, PORTAL_Y + 8, x + 31, HUB_FLOOR - 1], fill=17)
        d.pieslice([x, PORTAL_Y - 4, x + 31, PORTAL_Y + 24], 180, 360, fill=17)
        d.rectangle([x + 1, PORTAL_Y + 9, x + 2, HUB_FLOOR - 1], fill=18)
        d.rectangle([x + 4, PORTAL_Y + 10, x + 27, HUB_FLOOR - 1], fill=0)
        d.pieslice([x + 4, PORTAL_Y + 2, x + 27, PORTAL_Y + 20], 180, 360, fill=0)
        text(im, x, HUB_FLOOR + 6, str(yr), 18, shadow=0)
    # floor
    rect(im, 0, HUB_FLOOR, W - 1, HUB_FLOOR + 3, 30)
    for y in range(HUB_FLOOR + 4, H):
        for x in range(W):
            px[x, y] = 3 if ((x // 16 + (y - HUB_FLOOR) // 8) % 2) else 2
    rect(im, 0, HUB_FLOOR + 4, W - 1, HUB_FLOOR + 4, 4)
    rect(im, 0, HUB_FLOOR + 16, W - 1, HUB_FLOOR + 17, 3)
    return im
add_img('bg_hub', bg_hub())

# ---- warp (cut scene) and messages: plain
def bg_plain():
    return new_bg(0)

# ------------------------------------------------------------------ pictures
def picture(label, rgbimg, ncol=32):
    im = rgbimg.convert('RGB')
    q = im.quantize(ncol, method=Image.Quantize.MAXCOVERAGE, kmeans=4)
    pal = q.getpalette()[:ncol * 3]
    pal12 = [((pal[i * 3] + 8) // 17, (pal[i * 3 + 1] + 8) // 17, (pal[i * 3 + 2] + 8) // 17) for i in range(ncol)]
    # darkest colour first (colour 0 = border)
    order = sorted(range(ncol), key=lambda i: sum(pal12[i]))
    pal12 = [pal12[i] for i in order]
    pim = Image.new('P', (1, 1))
    pim.putpalette(sum(([a * 17, b * 17, c * 17] for a, b, c in pal12), []) + [0] * (768 - ncol * 3))
    r = im.quantize(palette=pim, dither=Image.Dither.NONE)
    words = [(a << 8) | (b << 4) | c for a, b, c in pal12]
    n = lzpack(planar(r), label)
    PICS.append((label, words, n))
    preview(r, label, words)
    return r, words

ERA_FILES = ['01_stronk-ball_1972', '02_brick-breaker_1976', '03_star-invaders_1978', '04_space-rocks_1979',
             '05_munch-maze_1980', '06_barrel-beast_1981', '07_jungle-jump_1982', '08_pipe-bros_1983', '09_block-drop_1984']
for i, f in enumerate(ERA_FILES):
    src = Image.open(os.path.join(ROOT, 'art', 'src', f + '.png')).convert('RGB').resize((W, H), Image.LANCZOS)
    picture('era%d' % i, src)

# ---- the title picture (game palette, portal colours cycle)
def portal_rings(im, cx, cy, rx, ry, n=4):
    d = ImageDraw.Draw(im)
    for k in range(n * 2, 0, -1):
        c = CYCLE[k % 4]
        d.ellipse([cx - rx * k // (n * 2), cy - ry * k // (n * 2), cx + rx * k // (n * 2), cy + ry * k // (n * 2)], fill=c)
    d.ellipse([cx - rx // 5, cy - ry // 5, cx + rx // 5, cy + ry // 5], fill=1)
def title_image(with_text=True):
    im = new_bg(2)
    stars(im, 160, 0, 256, cols=(17, 18, 1, 7, 23), seed=21)
    portal_rings(im, 214, 124, 92, 64)
    big = big_stronkie(108)
    paste_img(im, big, 10, 70)
    logo = Image.open(os.path.join(ROOT, 'assets', 'stronkiesoft_logo.png')).convert('RGBA')
    lg = logo.resize((logo.width, logo.height))
    a = lg.split()[3]
    lrgb = Image.new('RGB', lg.size, (0, 0, 0)); lrgb.paste(lg, mask=a)
    mask = [[a.getpixel((x, y)) < 128 for y in range(lg.height)] for x in range(lg.width)]
    li = to_game_pal(lrgb, allowed=[i for i in range(32) if i not in CYCLE], transparent_bg=mask)
    paste_img(im, li, 152, 184)
    if with_text:
        ctext(im, 10, "Stronkie's", 6, shadow=4, scale=3, outline=0)
        ctext(im, 40, 'Time Arcade', 11, shadow=10, scale=3, outline=0)
    return im
import eras
TITLE_PHOTO = os.path.join(ROOT, 'art', 'src', 'title_portal.png')
MENU_PINS = {0, 1, 2, 6, 9, 11, 14, 18}      # the menu text colours (+ loader bar/text)
def menu_picture():
    tp = eras.title_photo(TITLE_PHOTO)
    mpal, mu = eras.build_palette([tp], list(PAL), MENU_PINS, False, keep_game=False)
    words = eras.pal_words(mpal)
    q = eras.quantize_dither(tp, mpal, mu)
    return q, words
if os.path.exists(TITLE_PHOTO):
    TITLE, MENU_PAL = menu_picture()
    n = lzpack(planar(TITLE), 'pic_title'); IMGS.append(('pic_title', n)); preview(TITLE, 'pic_title', MENU_PAL)
else:
    TITLE, MENU_PAL = title_image(), None
    add_img('pic_title', TITLE)

# ---- the ending picture
def ending_image():
    im = new_bg(0)
    stars(im, 140, 0, 256, cols=(17, 18, 1, 7, 23), seed=31)
    portal_rings(im, 160, 120, 70, 60)
    big = big_stronkie(76)
    paste_img(im, big, 160 - 38, 70)
    cr = parse([r.ljust(16, '.') for r in art.CRYSTAL])
    for k in range(9):
        a = -math.pi / 2 + k * 2 * math.pi / 9
        paste(im, cr, int(160 + 118 * math.cos(a)) - 7, int(118 + 86 * math.sin(a)) - 7)
    return im
add_img('pic_ending', ending_image())

# ---- the loading picture (for the loader: OS view, separate planes, rle)
def rle(data):
    out = bytearray(); i = 0; lit = bytearray(); n = len(data)
    def flush():
        nonlocal lit
        while lit:
            ch = lit[:128]; lit = lit[128:]; out.append(len(ch) - 1); out.extend(ch)
    while i < n:
        j = i
        while j < n and j - i < 130 and data[j] == data[i]: j += 1
        if j - i >= 3: flush(); out.append(0x80 | (j - i - 3)); out.append(data[i]); i = j
        else: lit.append(data[i]); i += 1
    flush(); return bytes(out)
BAR = (60, 190, 259, 199); TXT = (56, 202, 263, 211)
def loading():
    im = TITLE.copy() if MENU_PAL else title_image()
    d = ImageDraw.Draw(im)
    rect(im, 0, 186, W - 1, 255, 2)
    rect(im, BAR[0] - 2, BAR[1] - 2, BAR[2] + 2, BAR[3] + 2, 6 if MENU_PAL else 30)
    rect(im, BAR[0], BAR[1], BAR[2], BAR[3], 0)
    rect(im, TXT[0], TXT[1], TXT[2], TXT[3], 2)
    ctext(im, 222, 'CREATED BY MARK STRONKS', 18, shadow=0)
    ctext(im, 234, 'STRONKIE SOFT  ~ 2026', 6, shadow=0)
    if DEMO: ctext(im, 66, 'FREE DEMO', 9, shadow=0, outline=0)
    px = im.load()
    planes = bytearray()
    for p in range(5):
        for y in range(256):
            for xb in range(40):
                b = 0
                for i in range(8):
                    if (px[xb * 8 + i, y] >> p) & 1: b |= 0x80 >> i
                planes.append(b)
    open(os.path.join(OUT, 'loadpic.rle'), 'wb').write(rle(bytes(planes)))
    L = ['; generated by tools/make_gfx.py']
    L.append('loadpal:\tdc.w\t' + ','.join('$%03x' % c for c in (MENU_PAL or PAL)))
    L.append('BAR_X0\tequ\t%d\nBAR_Y0\tequ\t%d\nBAR_X1\tequ\t%d\nBAR_Y1\tequ\t%d' % BAR)
    L.append('TXT_X\tequ\t%d\nTXT_Y\tequ\t%d' % (TXT[0] // 8 + 1, TXT[1] + 1))
    L.append('C_BARBG\tequ\t0\nC_BARFG\tequ\t6\nC_TXT\tequ\t1\nC_TXTBG\tequ\t2')
    open(os.path.join(OUT, 'loadpic.i'), 'w').write('\n'.join(L) + '\n')
    preview(im, 'loading', MENU_PAL or PAL)
loading()

# ------------------------------------------------------------------ output
def main():
    open(os.path.join(OUT, 'font8.bin'), 'wb').write(bytes(b for g in FONT for b in g))
    blob = bytearray(); offs = {}
    for name, b in BOBS:
        offs[name] = len(blob); blob += b
    open(os.path.join(OUT, 'bobs.bin'), 'wb').write(blob)
    L = ['; generated by tools/make_gfx.py - do not edit']
    L.append('game_pal:\tdc.w\t' + ','.join('$%03x' % c for c in PAL))
    hp = list(PAL)
    for i, c in zip(CYCLE, PORTAL_COLS): hp[i] = c
    L.append('title_pal:\tdc.w\t' + ','.join('$%03x' % c for c in hp))
    L.append('menu_pal:\tdc.w\t' + ','.join('$%03x' % c for c in (MENU_PAL or hp)))
    L.append('MENU_CYCLE\tequ\t%d' % (0 if MENU_PAL else 1))
    L.append('hub_pal:\tdc.w\t' + ','.join('$%03x' % c for c in HUB_PAL))
    L.append('hub_sky:\tdc.w\t' + ','.join('$%03x' % c for c in HUB_SKY))
    L.append('CAB_SX\tequ\t%d\nCAB_SY\tequ\t%d\nCAB_SW\tequ\t%d\nCAB_SH\tequ\t%d' % (eras.HUB['SCR_X'], eras.HUB['SCR_Y'], eras.HUB['SCR_W'], eras.HUB['SCR_H']))
    for name, o in offs.items(): L.append('B_%s\tequ\t%d' % (name, o))
    L.append('CYC0\tequ\t%d\nCYC1\tequ\t%d\nCYC2\tequ\t%d\nCYC3\tequ\t%d' % CYCLE)
    # images
    DEMO_SKIP = ('bg_rocks', 'bg_maze', 'bg_barrel', 'bg_pipes', 'bg_blocks') + tuple('bg_jungle%d' % i for i in range(10))
    for label, n in IMGS:
        if DEMO and label in DEMO_SKIP: continue      # the free demo: only the first three eras
        L.append('\tsection\tgfx_%s,data_c' % label)
        L.append('%s:\tincbin\t"%s.lz"' % (label, label))
    # the era files on the disk: the era picture and the era backgrounds
    #   dc.l pic_offset, bg_offset
    #   pic:  32 palette words, lz
    #   bg:   dc.w flags (1 = copper sky, 2 = clean image), images; 32 palette words;
    #         [256 sky words]; dc.l offsets (images..., clean) from bg; lz data
    sizes = []
    for i, (label, words, n) in enumerate(PICS):
        pic = b''.join(struct.pack('>H', c) for c in words) + open(os.path.join(OUT, label + '.lz'), 'rb').read()
        if len(pic) & 1: pic += b'\0'
        eb = ERA_BG[i]
        lzs = [open(os.path.join(OUT, nm + '.lz'), 'rb').read() for nm in eb['imgs']]
        if eb['clean']: lzs.append(open(os.path.join(OUT, eb['clean'] + '.lz'), 'rb').read())
        flags = (1 if eb['sky'] else 0) | (2 if eb['clean'] else 0) | (4 if eb['patch'] else 0)
        head = struct.pack('>HH', flags, len(eb['imgs'])) + b''.join(struct.pack('>H', c) for c in eb['pal'])
        if eb['sky']: head += b''.join(struct.pack('>H', c) for c in eb['sky'])
        if eb['patch']: head += struct.pack('>H', eb['patch'])
        o = len(head) + 4 * len(lzs)
        offs = []
        for z in lzs:
            offs.append(o); o += len(z) + (len(z) & 1)
        bg = head + b''.join(struct.pack('>I', x) for x in offs) + b''.join(z + (b'\0' if len(z) & 1 else b'') for z in lzs)
        data = struct.pack('>II', 8, 8 + len(pic)) + pic + bg
        open(os.path.join(OUT, 'Era%d.pic' % (i + 1)), 'wb').write(data)
        sizes.append(len(data))
    print('era files:', sizes, 'total', sum(sizes))
    L.append('ERA_MAXSIZE\tequ\t%d' % (max(sizes) + 64))
    L.append('\tsection\tlevels,data')
    # 1976
    L.append('BRICK_X0\tequ\t%d\nBRICK_Y0\tequ\t%d\nBRICK_W\tequ\t%d\nBRICK_H\tequ\t%d\nBRICK_COLS\tequ\t%d\nBRICK_ROWS\tequ\t%d'
             % (BRICK_X0, BRICK_Y0, BRICK_W, BRICK_H, BRICK_COLS, BRICK_ROWS))
    # 1978
    L.append('shield_x:\tdc.w\t' + ','.join(map(str, SHIELD_X)))
    L.append('SHIELD_Y\tequ\t%d' % SHIELD_Y)
    # 1980
    L.append('MZ_X\tequ\t%d\nMZ_Y\tequ\t%d\nMZ_W\tequ\t%d\nMZ_H\tequ\t%d' % (MZ_X, MZ_Y, len(MAZE[0]), len(MAZE)))
    L.append('maze_map:')
    for r in MAZE:
        L.append('\tdc.b\t' + ','.join(str({'#': 1, '.': 2, 'o': 3, 'H': 4, 'g': 5}.get(c, 0)) for c in r))
    L.append('\teven')
    px, py = [(x, y) for y in range(len(MAZE)) for x in range(len(MAZE[0])) if MAZE[y][x] == 'P'][0]
    L.append('MZ_PX\tequ\t%d\nMZ_PY\tequ\t%d' % (px, py))
    L.append('MZ_PELLETS\tequ\t%d' % sum(r.count('.') + r.count('o') for r in MAZE))
    # 1981
    L.append('BB_NLEV\tequ\t%d' % len(BB_LEVELS))
    L.append('bb_levels:\t; surface y, x0, x1, direction')
    for sy, x0, x1, dr in BB_LEVELS: L.append('\tdc.w\t%d,%d,%d,%d' % (sy, x0, x1, dr))
    L.append('BB_NLAD\tequ\t%d' % len(BB_LADDERS))
    L.append('bb_ladders:\t; x, from level')
    for x, lv in BB_LADDERS: L.append('\tdc.w\t%d,%d' % (x, lv))
    L.append('BB_HAMX\tequ\t%d\nBB_HAMLV\tequ\t%d' % BB_HAMMER)
    # 1982
    L.append('JG_GROUND\tequ\t%d' % JG_GROUND)
    L.append('jg_screens:\t; per screen 64 bytes: see jungle.s')
    for sc in JG_SCREENS:
        pits = (sc['pits'] + [(0, 0)] * 3)[:3]
        vines = (sc['vines'] + [0] * 3)[:3]
        ledges = (sc['ledges'] + [(0, 0, 0)] * 2)[:2]
        vals = []
        for a, b in pits: vals += [a, b]
        vals += vines
        vals += [sc['snake'], sc['log']]
        for a, b, c in ledges: vals += [a, b, c]
        vals += [sc['gem'][0], sc['gem'][1], 1 if sc.get('temple') else 0]
        vals += [0] * (32 - len(vals))
        L.append('\tdc.w\t' + ','.join(map(str, vals)))
    # 1983
    L.append('PB_NPLAT\tequ\t%d' % len(PB_PLAT))
    L.append('pb_plat:\t; surface y, x0, x1')
    for sy, x0, x1 in PB_PLAT: L.append('\tdc.w\t%d,%d,%d' % (sy, x0, x1))
    # 1984
    L.append('WELL_X\tequ\t%d\nWELL_Y\tequ\t%d\nCELL\tequ\t%d\nWELL_ROWS\tequ\t%d' % (WELL_X, WELL_Y, CELL, WELL_ROWS))
    # hub
    L.append('HUB_FLOOR\tequ\t%d\nPORTAL_X0\tequ\t%d\nPORTAL_DX\tequ\t%d\nPORTAL_Y\tequ\t%d' % (HUB_FLOOR, PORTAL_X0, PORTAL_DX, PORTAL_Y))
    open(os.path.join(OUT, 'gfx.i'), 'w').write('\n'.join(L) + '\n')
    open(os.path.join(OUT, 'sin.i'), 'w').write('\n'.join('\tdc.w\t' + ','.join(str(int(round(256 * math.sin((i + k) * 2 * math.pi / 256)))) for k in range(16)) for i in range(0, 256, 16)) + '\n')
    open(os.path.join(OUT, 'version.i'), 'w').write("str_version\tdc.b\t'V%s%s',0\n\teven\n" % (VERSION, ' DEMO' if DEMO else ''))
    # sprite sheet preview
    tot = sum(n for _, n in IMGS) + sum(n for _, _, n in PICS)
    print('gfx: %d bobs (%d bytes), %d backgrounds + %d pictures (%d bytes packed)' % (len(BOBS), len(blob), len(IMGS), len(PICS), tot))

# ------------------------------------------------------------------ V0.3: the new era backgrounds
import eras
IMGS[:] = [x for x in IMGS if x[0] in ('bg_hub', 'pic_title', 'pic_ending')]
ERA_SRC = ['g1_ball', 'g2_bricks', 'g3_invaders', 'g4_rocks', 'g5_maze', 'g6_barrel', 'g7_jungle', 'g8_pipes', 'g9_blocks', 'g10_sky']
eras.ERAS.append(eras.era_sky)
picture('era9', eras.picture_sky(globals()))
ERA_BG = []
def era_pins(i):
    src = open(os.path.join(ROOT, 'src', ERA_SRC[i] + '.s')).read()
    pins = set()
    for nm in set(re.findall(r'B_(\w+)', src)):
        pins |= BOBUSE.get(nm, set())
    for m in re.findall(r'moveq\s+#(\d+),d[24]', src): pins.add(int(m))
    return {p for p in pins if p < 32}
for i, fn in enumerate(eras.ERAS):
    imgs, clean, sky, use_sky = fn(globals())
    pins = era_pins(i)
    if use_sky and 31 in pins:
        print('era %d: colour 31 is used by a sprite - no copper sky' % (i + 1)); use_sky = False
    allimgs = imgs + ([clean] if clean else [])
    pal, usable = eras.build_palette(allimgs, PAL, pins, use_sky)
    words = eras.pal_words(pal)
    if use_sky: words[31] = sky[0]
    names = []
    patch = eras.JUNGLE_PATCH if fn is eras.era_jungle else 0
    q0 = None
    for k, im in enumerate(imgs):
        q = eras.quantize(im, pal, usable, use_sky)
        nm = 'era%d_bg%d' % (i + 1, k)
        if patch and k > 0:
            # the same as screen 1 above the patch row?
            a = list(q.crop((0, 0, 320, patch)).getdata()); b = list(q0.crop((0, 0, 320, patch)).getdata())
            assert a == b, 'jungle screen %d differs above the patch row' % k
            lzpack(planar(q)[patch * 200:], nm)
        else:
            lzpack(planar(q), nm)
            q0 = q
        names.append(nm)
        if k < 3:
            pv = q.convert('RGB') if False else None
            flat = []
            for c in words: flat += [(c >> 8) * 17, ((c >> 4) & 15) * 17, (c & 15) * 17]
            qq = q.copy(); qq.putpalette(flat + [0] * (768 - len(flat))); pv = qq.convert('RGB')
            if use_sky:
                qp = q.load(); vp = pv.load()
                for yy in range(256):
                    c = sky[yy]; rgbc = ((c >> 8) * 17, ((c >> 4) & 15) * 17, (c & 15) * 17)
                    for xx in range(320):
                        if qp[xx, yy] == 31: vp[xx, yy] = rgbc
            pv.resize((640, 512), Image.NEAREST).save(os.path.join(OUT, 'preview_' + nm + '.png'))
    cn = None
    if clean:
        q = eras.quantize(clean, pal, usable, use_sky)
        cn = 'era%d_clean' % (i + 1); lzpack(planar(q), cn)
    ERA_BG.append(dict(imgs=names, clean=cn, pal=words, sky=sky if use_sky else None, patch=patch))
    print('era %d: pinned %s, free colours %s' % (i + 1, sorted(p for p in pins if p > 21), [x for x in usable if x > 21]))

# the hub: the arcade hall (own palette, the portal colours cycle, colour 30 = copper wall glow)
import bigstronkie
for nm, pix in bigstronkie.FRAMES.items():
    add_bob('BIG_%s_R' % nm, pix); add_bob('BIG_%s_L' % nm, mirror(pix))
HUB_PHOTO = os.path.join(ROOT, 'art', 'src', 'hub_hall.png')
hub_base = list(PAL)
for i, c in zip(CYCLE, PORTAL_COLS): hub_base[i] = c
if os.path.exists(HUB_PHOTO):
    # Mark's arcade hall picture: the screens on the 34 pixel grid, no copper glow
    eras.HUB.update(FLOOR=220, SCR_X=5, SCR_Y=131, SCR_W=23, SCR_H=22, PORTAL_Y=140)
    hub_img = eras.hub_photo(HUB_PHOTO)
    HUB_PAL_RGB, hub_usable = eras.build_palette([hub_img], hub_base, set(CYCLE) | {17, 18, 7, 14}, False)
    HUB_PAL = eras.pal_words(HUB_PAL_RGB)
    HUB_SKY = [HUB_PAL[30]] * 256
    hq = eras.quantize_dither(hub_img, HUB_PAL_RGB, hub_usable)
else:
    hub_img, HUB_SKY = eras.hub(globals())
    HUB_PAL_RGB, hub_usable = eras.build_palette([hub_img], hub_base, set(CYCLE) | {17, 18, 7, 14}, True, sky_idx=30)
    HUB_PAL = eras.pal_words(HUB_PAL_RGB)
    HUB_PAL[30] = HUB_SKY[0]
    hq = eras.quantize(hub_img, HUB_PAL_RGB, hub_usable, True, sky_idx=30)
IMGS[:] = [x for x in IMGS if x[0] != 'bg_hub']
IMGS.insert(0, ('bg_hub', lzpack(planar(hq), 'bg_hub')))
flat = []
for c in HUB_PAL: flat += [(c >> 8) * 17, ((c >> 4) & 15) * 17, (c & 15) * 17]
hp_ = hq.copy(); hp_.putpalette(flat + [0] * (768 - len(flat))); hpv = hp_.convert('RGB')
qp = hq.load(); vp = hpv.load()
for yy in range(256):
    c = HUB_SKY[yy]
    for xx in range(320):
        if qp[xx, yy] == 30: vp[xx, yy] = ((c >> 8) * 17, ((c >> 4) & 15) * 17, (c & 15) * 17)
hpv.resize((640, 512), Image.NEAREST).save(os.path.join(OUT, 'preview_bg_hub.png'))
HUB_FLOOR, PORTAL_X0, PORTAL_DX, PORTAL_Y = eras.HUB['FLOOR'], eras.HUB['X0'], eras.HUB['DX'], eras.HUB['PORTAL_Y']

main()
