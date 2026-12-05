"""eras.py - the new era backgrounds of Stronkie's Time Arcade (V0.3).

Every era is drawn in full colour (RGB) in the style of Mark's era pictures,
then gets its own palette: colours 0-21 are the shared sprite / text colours
(game palette), the free entries of 22-31 are picked for the background.
Colour 31 can be a copper sky: it changes on every line (SKY pixels).

build(G) is called from make_gfx.py with its globals (geometry, PAL, helpers).
"""
import math, random
from PIL import Image, ImageDraw

W, H = 320, 256
SKY = (255, 0, 254)          # marker: copper sky (colour 31)

def C(h):                    # '#rgb' 12 bit or (r,g,b)
    if isinstance(h, tuple): return h
    h = h.lstrip('#')
    if len(h) == 3: return tuple(int(c, 16) * 17 for c in h)
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

def lerp(a, b, t):
    a, b = C(a), C(b)
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))

def new(col='#000'):
    return Image.new('RGB', (W, H), C(col))

def R(im, x0, y0, x1, y1, col):
    if x1 < x0 or y1 < y0: return
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=C(col))

def P(im, x, y, col):
    if 0 <= x < W and 0 <= y < H: im.putpixel((x, y), C(col))

def vgrad(im, x0, y0, x1, y1, cols, dither=True):
    """vertical gradient through the colour list, banded with a 2x2 dither between bands"""
    cols = [C(c) for c in cols]
    n = len(cols) - 1
    hgt = max(1, y1 - y0)
    px = im.load()
    for y in range(y0, y1 + 1):
        t = (y - y0) / hgt * n
        i = min(int(t), n - 1); f = t - i
        for x in range(x0, x1 + 1):
            if dither:
                thr = ((x & 1) * 2 + (y & 1)) / 4 + 0.125
                px[x, y] = cols[i + 1] if f > thr else cols[i]
            else:
                px[x, y] = cols[i + 1] if f >= 0.5 else cols[i]

def sky_grad(top, bottom, y0=0, y1=255, mid=None):
    """the copper table: 256 12-bit colours for colour 31"""
    out = []
    for y in range(256):
        if y < y0: c = C(top)
        elif y > y1: c = C(bottom)
        else:
            t = (y - y0) / max(1, y1 - y0)
            if mid:
                c = lerp(top, mid, t * 2) if t < .5 else lerp(mid, bottom, (t - .5) * 2)
            else:
                c = lerp(top, bottom, t)
        out.append(((c[0] + 8) // 17 << 8) | ((c[1] + 8) // 17 << 4) | ((c[2] + 8) // 17))
    return out

def stars(im, n, y0, y1, seed, cols=('#fff', '#9ef', '#8bf', '#777'), only=None, big=0.08):
    rnd = random.Random(seed); px = im.load()
    for _ in range(n):
        x, y = rnd.randrange(2, W - 2), rnd.randrange(y0, y1)
        if only is not None and px[x, y] not in only: continue
        c = C(rnd.choice(cols))
        px[x, y] = c
        if rnd.random() < big:          # a twinkle: a small cross
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if only is None or px[x + dx, y + dy] in only:
                    px[x + dx, y + dy] = lerp(c, '#000', .45)

def blob(im, cx, cy, rx, ry, col, seed, rough=0.25, only=None):
    """an organic blob (clouds, leaves, nebula)"""
    rnd = random.Random(seed); px = im.load()
    k = [rnd.uniform(0, 6.28) for _ in range(3)]
    for y in range(int(cy - ry - 2), int(cy + ry + 3)):
        for x in range(int(cx - rx - 2), int(cx + rx + 3)):
            if not (0 <= x < W and 0 <= y < H): continue
            a = math.atan2((y - cy) / ry, (x - cx) / rx)
            r = 1 + rough * (math.sin(3 * a + k[0]) * .5 + math.sin(5 * a + k[1]) * .3 + math.sin(9 * a + k[2]) * .2)
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= r * r:
                if only is None or px[x, y] in only: px[x, y] = C(col)

def nebula(im, cx, cy, rx, ry, ramp, seed, only=None, freq=1.0):
    """soft cloud: noise density with a radial falloff, ordered-dithered through the colour ramp"""
    rnd = random.Random(seed); px = im.load()
    ph = [rnd.uniform(0, 6.28) for _ in range(6)]
    ramp = [C(c) for c in ramp]; n = len(ramp)
    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    for y in range(max(0, int(cy - ry)), min(H, int(cy + ry) + 1)):
        for x in range(max(0, int(cx - rx)), min(W, int(cx + rx) + 1)):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if d >= 1: continue
            f = freq
            v = (math.sin(x * .07 * f + ph[0]) + math.sin(y * .09 * f + ph[1]) + math.sin((x + y) * .05 * f + ph[2])
                 + math.sin((x - y) * .11 * f + ph[3]) * .6 + math.sin(x * .21 * f + y * .17 * f + ph[4]) * .4) / 4.0
            dens = (1 - d) * 1.4 + v * .8 - .25
            if dens <= 0: continue
            lv = dens * n + bayer[y & 3][x & 3] / 16.0 - .5
            k = int(lv)
            if k < 0: continue
            k = min(k, n - 1)
            if only is None or px[x, y] in only or px[x, y] in ramp: 
                cur = px[x, y]
                if cur in ramp and ramp.index(cur) >= k: continue
                px[x, y] = ramp[k]

def crt(im, r=7):
    """rounded black corners: the era sits in a CRT screen"""
    px = im.load()
    for cy, sy in ((r, 1), (H - 1 - r, -1)):
        for cx, sx in ((r, 1), (W - 1 - r, -1)):
            for dy in range(r + 1):
                for dx in range(r + 1):
                    if (dx - 0.5) ** 2 + (dy - 0.5) ** 2 > r * r:
                        x = cx - sx * dx; y = cy - sy * dy
                        if 0 <= x < W and 0 <= y < H: px[x, y] = (0, 0, 0)

def hud(im, title, G, a='#123', b='#24a', edge='#8bf'):
    """the bar at the top (y 0-15): a bevelled panel with the era title"""
    vgrad(im, 0, 0, W - 1, 14, [a, b, a])
    R(im, 0, 0, W - 1, 0, lerp(edge, '#000', .3))
    R(im, 0, 15, W - 1, 15, edge)
    tim = Image.new('P', (W, 16), 255)
    G['ctext'](tim, 4, title, 11, shadow=10)
    tp = tim.load(); px = im.load()
    for y in range(16):
        for x in range(W):
            if tp[x, y] != 255: px[x, y] = G['PALRGB'][tp[x, y]]

def text_rgb(im, G, x, y, s, col, shadow=None, scale=1, centre=False):
    tim = Image.new('P', (W, H), 255)
    if centre: G['ctext'](tim, y, s, col, shadow=shadow, scale=scale)
    else: G['text'](tim, x, y, s, col, shadow=shadow, scale=scale)
    tp = tim.load(); px = im.load()
    for yy in range(H):
        for xx in range(W):
            if tp[xx, yy] != 255: px[xx, yy] = G['PALRGB'][tp[xx, yy]]

def paste_pix(im, G, pix, x, y):
    """ASCII/indexed sprite (game palette) into the RGB image"""
    for yy, row in enumerate(pix):
        for xx, c in enumerate(row):
            if c is not None and 0 <= x + xx < W and 0 <= y + yy < H:
                im.putpixel((x + xx, y + yy), G['PALRGB'][c])

def bevel_box(im, x0, y0, x1, y1, face, light, dark, inner=None):
    R(im, x0, y0, x1, y1, face)
    R(im, x0, y0, x1, y0, light); R(im, x0, y0, x0, y1, light)
    R(im, x0, y1, x1, y1, dark); R(im, x1, y0, x1, y1, dark)
    if inner: R(im, x0 + 2, y0 + 2, x1 - 2, y1 - 2, inner)

def scanlines(im, x0, y0, x1, y1, amount=.18, only=None):
    px = im.load()
    for y in range(y0, y1 + 1, 2):
        for x in range(x0, x1 + 1):
            if only is None or px[x, y] in only:
                px[x, y] = lerp(px[x, y], '#000', amount)

# =========================================================================== eras
def era_ball(G):
    """1972: an old TV studio screen - dark phosphor glow, a retro grid floor, chrome walls"""
    im = new('#000')
    R(im, 0, 16, W - 1, H - 1, SKY)
    px = im.load()
    # perspective grid in the lower half and a horizon glow
    hy = 136
    for y in range(hy, 248):
        t = (y - hy) / (248 - hy)
        if int((t ** 0.5) * 40) % 4 == 0 and t > 0.03:
            R(im, 0, y, W - 1, y, '#044')
    for k in range(-12, 13):
        x0 = 160 + k * 6; x1 = 160 + k * 40
        ImageDraw.Draw(im).line([x0, hy, x1, 248], fill=C('#044'))
    # stars (old TV snow) in the top half
    stars(im, 70, 26, hy - 4, 72, cols=('#4cc', '#188', '#9ef'), only=[SKY], big=0)
    # a soft glow behind the net
    nebula(im, 160, hy, 120, 40, ['#033', '#055', '#077'], 721, only=[SKY])
    for y in range(24, 248, 2):
        for x in range(W):
            if px[x, y] in (C('#033'), C('#055'), C('#077'), C('#044')): px[x, y] = lerp(px[x, y], '#000', .3)
    # chrome walls (B1_TOP 24, B1_BOT 248: walls 20-23, 248-251)
    for y0 in (20, 248):
        vgrad(im, 0, y0, W - 1, y0 + 3, ['#fff', '#bbb', '#777', '#333'], dither=False)
        for x in range(8, W, 32): R(im, x, y0 + 1, x + 1, y0 + 2, '#4cc')
    R(im, 0, 16, W - 1, 19, '#000'); R(im, 0, 252, W - 1, 255, '#000')
    # the net: glowing dashes
    for y in range(28, 246, 12):
        R(im, 158, y, 161, y + 6, '#188'); R(im, 159, y, 160, y + 6, '#9ef'); R(im, 159, y + 1, 160, y + 5, '#fff')
    hud(im, 'STRONK-BALL  1972', G, '#011', '#044', '#4cc')
    crt(im)
    clean = im.copy()
    return [im], clean, sky_grad('#000', '#000', y0=24, y1=247, mid='#023'), True

def era_bricks(G):
    """1976: a purple space wall with steel pipes, glossy cracked bricks"""
    BX, BY, BW, BH, NC, NR = G['BRICK_X0'], G['BRICK_Y0'], G['BRICK_W'], G['BRICK_H'], G['BRICK_COLS'], G['BRICK_ROWS']
    im = new('#000')
    hud(im, 'BRICK BREAKER  1976', G, '#112', '#33a', '#9ef')
    R(im, 16, 24, 303, H - 1, SKY)
    px = im.load()
    rnd = random.Random(76)
    # speckled backdrop like Mark's picture (dark purple noise)
    for y in range(24, H):
        for x in range(16, 304):
            v = rnd.random()
            if v < .10: px[x, y] = C('#213')
            elif v < .14: px[x, y] = C('#326')
    for k in range(5):
        blob(im, rnd.randrange(40, 280), rnd.randrange(120, 240), rnd.randrange(30, 60), rnd.randrange(14, 26),
             '#214', 760 + k, only=[SKY])
    stars(im, 50, 100, 250, 7, cols=('#fff', '#b8f', '#8bf'), only=[SKY, C('#214')])
    # steel walls with rivets
    for x0 in (0, 304):
        for x in range(x0, x0 + 16):
            t = (x - x0) / 15
            c = lerp('#8bf', '#124', abs(t - .35) * 1.6)
            R(im, x, 16, x, H - 1, c)
        for y in range(28, H, 24):
            R(im, x0 + 2, y, x0 + 13, y + 1, '#124'); R(im, x0 + 2, y + 2, x0 + 13, y + 2, '#9ef')
            P(im, x0 + 4, y + 8, '#fff'); P(im, x0 + 11, y + 8, '#fff')
            P(im, x0 + 4, y + 9, '#124'); P(im, x0 + 11, y + 9, '#124')
    vgrad(im, 16, 16, 303, 23, ['#9ef', '#47e', '#23a', '#124'], dither=False)
    for x in range(24, 300, 24): P(im, x, 19, '#fff')
    crt(im)
    clean = im.copy()
    cols = [('#12a', '#36f', '#8bf'), ('#a26', '#f5b', '#fbe'), ('#a26', '#f5b', '#fbe'),
            ('#b80', '#fd2', '#ffa'), ('#172', '#3c4', '#9f8'), ('#172', '#3c4', '#9f8')]
    for cy in range(NR):
        d, m, l = cols[cy]
        for cx in range(NC):
            x0 = BX + cx * BW; y0 = BY + cy * BH
            x1 = x0 + BW - 2; y1 = y0 + BH - 2
            R(im, x0, y0, x1, y1, m)
            R(im, x0, y0, x1, y0, l); R(im, x0, y0, x0, y1, l)
            R(im, x0 + 1, y1, x1, y1, d); R(im, x1, y0 + 1, x1, y1, d)
            P(im, x0 + 2, y0 + 2, '#fff'); P(im, x0 + 3, y0 + 2, l)
            r2 = random.Random(cx * 7 + cy * 31)
            if r2.random() < .6:            # a crack
                x = x0 + r2.randrange(6, BW - 6); y = y0 + 1
                while y < y1:
                    P(im, x, y, d); y += 1; x += r2.choice((-1, 0, 1))
    return [im], clean, sky_grad('#102', '#203', mid='#315'), True

def era_invaders(G):
    """1978: a starry night over a blue planet, purple crystal shields"""
    SX, SY = G['SHIELD_X'], G['SHIELD_Y']
    im = new('#000')
    hud(im, 'STAR INVADERS  1978', G, '#102', '#326', '#b8f')
    R(im, 0, 16, W - 1, 237, SKY)
    rnd = random.Random(78)
    # a big ringed planet top right, low contrast
    cx, cy, r = 268, 70, 34
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            d = math.hypot(x - cx, y - cy)
            if d <= r and 16 < y < 237:
                lit = ((x - cx) * -0.6 + (y - cy) * -0.5) / r
                c = '#536' if lit > .25 else ('#425' if lit > -0.25 else '#314')
                if (x // 3 + y // 5) % 4 == 0 and lit > -0.25: c = '#647'
                P(im, x, y, c)
    for t in range(0, 360, 1):
        a = math.radians(t)
        x = cx + int(56 * math.cos(a)); y = cy + int(12 * math.sin(a) - 6 * math.cos(a))
        if math.sin(a) > 0 or math.hypot(x - cx, y - cy) > r: P(im, x, y, '#869'); P(im, x, y + 1, '#536')
    stars(im, 120, 17, 230, 3, only=[SKY])
    # planet horizon at the bottom (ground line 238-239)
    for y in range(238, H):
        for x in range(W):
            c = lerp('#5e4', '#141', (y - 238) / 18)
            if (x + y) % 2 and y > 244: c = lerp(c, '#000', .3)
            P(im, x, y, c)
    R(im, 0, 238, W - 1, 238, '#9f8')
    for x in range(6, W, 22):                  # city lights
        h = rnd.randrange(3, 8)
        R(im, x, 240, x + 6, 240 + h, '#123'); P(im, x + 2, 242, '#fe3'); P(im, x + 4, 244, '#fe3')
    crt(im)
    clean = im.copy()
    # purple crystal shields (24x16)
    shp = ["....aaaaaaaaaaaaaaaa....",
           "...abbbbbbbbbbbbbbbba...",
           "..abbccccccccccccccbba..",
           ".abbccccccccccccccccbba.",
           "abbcccccccccccccccccccba",
           "abccccccdccccccdcccccccba"[:24],
           "abcccccdccccccdcccccccba",
           "abccccdccccccdccccccccba",
           "abcccccccccccccccccccdba",
           "abccccccccccccccccccdcba",
           "abcccccccccccccccccdccba",
           "abccccccccccccccccccccba",
           "abcccccc........ccccccba",
           "abccccc..........cccccba",
           "aabcca............accbaa",
           "aaaaa..............aaaaa"]
    cm = {'a': '#326', 'b': '#c8f', 'c': '#83c', 'd': '#fbf'}
    for sx in SX:
        for y, row in enumerate(shp):
            for x, ch in enumerate(row):
                if ch in cm: P(im, sx + x, SY + y, cm[ch])
    return [im], clean, sky_grad('#000', '#214', y0=16, y1=237, mid='#103'), True

def era_rocks(G):
    """1979: deep space - glowing nebula clouds, a ringed planet, star dust"""
    im = new('#000')
    R(im, 0, 16, W - 1, H - 1, SKY)
    nebula(im, 210, 90, 150, 70, ['#203', '#415', '#738', '#b5a'], 791, only=[SKY])
    nebula(im, 90, 170, 120, 60, ['#012', '#035', '#058', '#3ab'], 792, only=[SKY])
    nebula(im, 250, 200, 70, 40, ['#203', '#415', '#738'], 793, only=[SKY])
    # a planet bottom left with shading and bands
    cx, cy, r = 36, 228, 38
    for y in range(cy - r, H):
        for x in range(0, cx + r + 1):
            d = math.hypot(x - cx, y - cy)
            if d <= r and y > 16:
                lit = ((x - cx) * 0.7 + (y - cy) * -0.7) / r
                band = (y + int(3 * math.sin(x / 9))) // 5 % 3
                base = ('#fb7', '#e85', '#b53')[band] if lit > .3 else (('#e85', '#b53', '#832')[band] if lit > -0.2 else '#521')
                if lit > .3 and lit < .45 and (x + y) & 1: base = '#e85'
                P(im, x, y, base)
    stars(im, 170, 17, 255, 4, only=[SKY, C('#203'), C('#012')])
    stars(im, 30, 17, 255, 41, cols=('#fff',), only=[SKY, C('#203'), C('#012')], big=.5)
    hud(im, 'SPACE ROCKS  1979', G, '#012', '#135', '#9ef')
    crt(im)
    clean = im.copy()
    return [im], clean, sky_grad('#001', '#001', mid='#102'), True

def era_maze(G):
    """1980: raised blue brick walls like Mark's maze, a dark tiled floor"""
    MAZE, MX, MY = G['MAZE'], G['MZ_X'], G['MZ_Y']
    im = new('#000')
    hud(im, 'MUNCH MAZE  1980', G, '#012', '#24a', '#8bf')
    R(im, 0, 16, W - 1, H - 1, '#012')
    for y in range(16, H, 16):
        for x in range(0, W, 16):
            R(im, x + 8, y + 8, x + 15, y + 15, '#013') if (x // 16 + y // 16) % 2 else None
    rows, cols = len(MAZE), len(MAZE[0])
    wall = lambda x, y: 0 <= y < rows and 0 <= x < cols and MAZE[y][x] == '#'
    for y in range(rows):
        for x in range(cols):
            X, Y = MX + x * 16, MY + y * 16
            c = MAZE[y][x]
            if c == '#':
                R(im, X, Y, X + 15, Y + 15, '#23a')
                # bricks: 2 rows of 8 high, offset
                for by in range(2):
                    off = 0 if (y * 2 + by) % 2 else 4
                    yy = Y + by * 8
                    R(im, X, yy, X + 15, yy + 6, '#47e')
                    R(im, X, yy, X + 15, yy, '#8bf')
                    for bx in range(-off, 16, 8):
                        if 0 <= X + bx + 7 - 0 < W: R(im, max(X, X + bx + 7), yy, min(X + 15, X + bx + 7), yy + 6, '#23a')
                    R(im, X, yy + 7, X + 15, yy + 7, '#124')
                # 3D: the light top where open above, the dark bottom where open below
                if not wall(x, y - 1): R(im, X, Y, X + 15, Y + 1, '#9ef')
                if not wall(x, y + 1): R(im, X, Y + 14, X + 15, Y + 15, '#124')
                if not wall(x - 1, y): R(im, X, Y, X, Y + 15, '#8bf')
                if not wall(x + 1, y): R(im, X + 15, Y, X + 15, Y + 15, '#124')
    crt(im)
    clean = im.copy()
    for y in range(rows):
        for x in range(cols):
            X, Y = MX + x * 16, MY + y * 16
            c = MAZE[y][x]
            if c == '.':
                R(im, X + 6, Y + 6, X + 9, Y + 9, '#fe3'); R(im, X + 7, Y + 5, X + 8, Y + 10, '#fe3')
                R(im, X + 5, Y + 7, X + 10, Y + 8, '#fe3'); P(im, X + 7, Y + 6, '#fff'); P(im, X + 9, Y + 9, '#d90')
            elif c == 'o':
                paste_pix(im, G, G['parse']([r.ljust(16, '.') for r in G['art'].POWERSTAR][:13]), X, Y + 1)
            elif c == 'H':
                R(im, X, Y + 7, X + 15, Y + 8, '#124')
    gx = MX + 9 * 16; gy = MY + 6 * 16
    R(im, gx, gy + 13, gx + 15, gy + 15, '#f7c'); R(im, gx, gy + 13, gx + 15, gy + 13, '#fff')
    return [im], clean, None, False

def era_barrel(G):
    """1981: a building site at night - wooden scaffolding, planks with steel plates"""
    LEV, LAD = G['BB_LEVELS'], G['BB_LADDERS']
    im = new('#000')
    hud(im, 'BARREL BEAST  1981', G, '#110', '#541', '#fd8')
    R(im, 0, 16, W - 1, H - 1, SKY)
    stars(im, 60, 17, 120, 6, only=[SKY])
    # a moon
    for y in range(26, 50):
        for x in range(270, 300):
            d = math.hypot(x - 284, y - 38)
            if d < 11: P(im, x, y, '#ffd' if math.hypot(x - 280, y - 35) < 11 else '#bb8')
    # city skyline far away
    rnd = random.Random(81)
    x = 0
    while x < W:
        w = rnd.randrange(14, 30); h = rnd.randrange(30, 90)
        R(im, x, H - h, x + w - 1, H - 1, '#113')
        for wy in range(H - h + 4, H - 4, 6):
            for wx in range(x + 3, x + w - 3, 5):
                if rnd.random() < .25: P(im, wx, wy, '#a92'); P(im, wx + 1, wy, '#a92')
        x += w + rnd.randrange(0, 6)
    # the wooden scaffolding behind (dark beams and cross braces)
    beam = '#321'
    for bx in range(20, W, 56):
        R(im, bx, 40, bx + 5, H - 1, beam); R(im, bx + 1, 40, bx + 1, H - 1, '#432')
    for yy in range(60, H, 46):
        R(im, 0, yy, W - 1, yy + 3, beam)
    d = ImageDraw.Draw(im)
    for bx in range(20, W - 56, 56):
        for yy in range(60, H - 46, 46):
            d.line([bx + 5, yy + 3, bx + 56, yy + 46], fill=C('#2a1a12'), width=2)
    # ladders: steel rails
    for lx, lv in LAD:
        y0 = LEV[lv + 1][0]; y1 = LEV[lv][0]
        R(im, lx, y0, lx + 1, y1 - 1, '#8bf'); R(im, lx + 14, y0, lx + 15, y1 - 1, '#8bf')
        R(im, lx + 1, y0, lx + 1, y1 - 1, '#47e'); R(im, lx + 15, y0, lx + 15, y1 - 1, '#47e')
        for y in range(y0 + 3, y1, 6):
            R(im, lx + 2, y, lx + 13, y, '#9ef'); R(im, lx + 2, y + 1, lx + 13, y + 1, '#47e')
    # the girders: wooden planks with steel plates and bolts
    for sy, x0, x1, dr in LEV:
        R(im, x0, sy, x1, sy + 5, '#b62')
        R(im, x0, sy, x1, sy, '#fd8'); R(im, x0, sy + 1, x1, sy + 1, '#e94')
        R(im, x0, sy + 5, x1, sy + 5, '#420'); R(im, x0, sy + 4, x1, sy + 4, '#741')
        for x in range(x0, x1, 12): R(im, x, sy + 1, x, sy + 4, '#741')
        for x in range(x0 + 4, x1 - 4, 36):
            R(im, x, sy + 1, x + 6, sy + 4, '#777'); P(im, x + 1, sy + 2, '#fff'); P(im, x + 5, sy + 2, '#fff')
            P(im, x + 1, sy + 3, '#333'); P(im, x + 5, sy + 3, '#333')
        # supports under the planks
        for x in range(x0 + 10, x1 - 6, 48):
            if sy + 6 < H: R(im, x, sy + 6, x + 3, min(H - 1, sy + 14), '#521')
    # the cage of the friend
    cx = 176; cy = 44 - 20
    R(im, cx - 3, cy - 3, cx + 18, cy - 1, '#777'); R(im, cx - 3, cy - 3, cx + 18, cy - 3, '#bbb')
    paste_pix(im, G, G['parse'](G['art'].recolor(G['art'].ST_STAND, {'d': 'P', 'b': 'p', 'l': 's'})), cx, cy + 4)
    for x in range(cx - 2, cx + 18, 4):
        R(im, x, cy - 1, x, 43, '#bbb')
    text_rgb(im, G, cx + 24, cy + 2, 'HELP!', 9, shadow=0)
    crt(im)
    clean = im.copy()
    return [im], clean, sky_grad('#012', '#235', y0=16, y1=255, mid='#124'), True

def era_jungle(G):
    """1982: 10 jungle screens - misty layers, a canopy, vines, grassy ground with roots"""
    SCREENS, GY = G['JG_SCREENS'], G['JG_GROUND']
    imgs = []
    def layer(im, rnd, ytop, amp, col, edge, seed):
        """a jungle silhouette: bumpy tree tops down to the ground, a lighter top edge"""
        ph = [rnd.uniform(0, 6.28) for _ in range(3)]
        for x in range(W):
            t = (math.sin(x * .045 + ph[0]) + .6 * math.sin(x * .11 + ph[1]) + .3 * math.sin(x * .27 + ph[2])) / 1.9
            top = int(ytop - amp * (t * .5 + .5))
            R(im, x, top, x, GY - 1, col)
            P(im, x, top, edge)
            if x % 2: P(im, x, top + 1, edge)
    for i, sc in enumerate(SCREENS):
        rnd = random.Random(820)          # the same backdrop on every screen (only the ground differs)
        im = new('#000')
        R(im, 0, 16, W - 1, GY - 1, SKY)
        layer(im, rnd, 100, 40, '#486', '#6a8', 1)
        layer(im, rnd, 125, 36, '#264', '#486', 2)
        layer(im, rnd, 150, 30, '#142', '#264', 3)
        # trunks with bark and moss
        for k in range(rnd.randrange(3, 6)):
            x = rnd.randrange(0, W - 16); w = rnd.randrange(8, 14)
            R(im, x, 24, x + w, GY - 1, '#420')
            R(im, x + 1, 24, x + 2, GY - 1, '#741'); R(im, x + w, 24, x + w, GY - 1, '#310')
            for y in range(30, GY, 7): P(im, x + 4 + (y // 7) % 3, y, '#310')
            for y in range(rnd.randrange(60, 120), GY, 3): P(im, x + rnd.randrange(0, w), y, '#1a2')
        # canopy: leaf clusters with a dark underside and light top
        for k in range(60):
            x = rnd.randrange(-10, W + 10); y = rnd.randrange(14, 58); r = rnd.randrange(10, 20)
            blob(im, x, y + 3, r, r * .5, '#141', 8300 + k, rough=.35)
            blob(im, x, y, r * .85, r * .42, '#1a2', 8500 + k, rough=.35)
            blob(im, x - 3, y - 2, r * .45, r * .2, '#5e4', 8400 + k, rough=.4)
        R(im, 0, 16, W - 1, 20, '#141')
        # hanging vines with leaves
        for k in range(rnd.randrange(5, 9)):
            x = rnd.randrange(8, W - 8); ln = rnd.randrange(30, 110)
            for y in range(36, 36 + ln):
                xx = x + int(2 * math.sin(y / 7 + k))
                P(im, xx, y, '#1a2')
                if y % 8 == 0: P(im, xx + 1, y, '#5e4'); P(im, xx + 2, y - 1, '#5e4'); P(im, xx - 1, y + 1, '#1a2')
        rnd = random.Random(900 + i)      # from here on: this screen
        # ferns at the ground line (behind)
        for k in range(rnd.randrange(5, 9)):
            x = rnd.randrange(0, W)
            for a in range(-60, 61, 20):
                dx = math.sin(math.radians(a)); dy = -math.cos(math.radians(a))
                for t in range(14):
                    P(im, int(x + dx * t * 1.2), int(GY - 1 + dy * t + t * t * .03), '#1a2' if t % 3 else '#5e4')
        # ground: grass, dirt, roots, stones
        R(im, 0, GY, W - 1, H - 1, '#420')
        for y in range(GY + 6, H):
            for x in range(W):
                if (x * 7 + y * 13 + i) % 11 == 0: P(im, x, y, '#531')
                elif (x * 5 + y * 3) % 17 == 0: P(im, x, y, '#310')
        for k in range(14):
            x = rnd.randrange(W); y = rnd.randrange(GY + 10, H - 4)
            R(im, x, y, x + 4, y + 2, '#777'); R(im, x, y, x + 4, y, '#bbb'); R(im, x, y + 2, x + 4, y + 2, '#333')
        for k in range(10):
            x = rnd.randrange(W); y = GY + 6
            for _ in range(rnd.randrange(8, 20)):
                P(im, x, y, '#741'); y += 1; x += rnd.choice((-1, 0, 1))
        R(im, 0, GY, W - 1, GY + 2, '#5e4'); R(im, 0, GY + 3, W - 1, GY + 4, '#1a2'); R(im, 0, GY + 5, W - 1, GY + 5, '#141')
        for x in range(0, W, 2):
            h = (x * 7 + i) % 5
            R(im, x, GY - h, x, GY - 1, '#5e4' if x % 4 else '#1a2')
        for x0, x1 in sc['pits']:
            R(im, x0, GY - 5, x1 - 1, H - 1, '#000')
            vgrad(im, x0, GY, x1 - 1, H - 1, ['#141', '#010', '#000'])
            R(im, x0, GY - 5, x0 + 1, H - 1, '#310'); R(im, x1 - 2, GY - 5, x1 - 1, H - 1, '#310')
            for y in range(GY + 10, H, 9):
                P(im, x0 + 2, y, '#741'); P(im, x1 - 3, y + 4, '#741')
        for vx in sc['vines']:                         # thorn bushes (deadly): dark, spiky, red thorns
            blob(im, vx + 8, GY - 5, 9, 6, '#141', 7700 + vx, rough=.4)
            blob(im, vx + 7, GY - 7, 6, 3, '#1a2', 7710 + vx, rough=.4)
            for k in range(0, 17, 3):
                h = 9 + (k * 5) % 5
                ImageDraw.Draw(im).line([vx + k, GY - 2, vx + k + (1 if k % 2 else -1), GY - h], fill=C('#310'))
                P(im, vx + k + (1 if k % 2 else -1), GY - h - 1, '#e22')
            for k in range(1, 16, 4): P(im, vx + k, GY - 6, '#f82'); P(im, vx + k + 1, GY - 7, '#e22')
        for x0, x1, y in sc['ledges']:
            R(im, x0, y, x1 - 1, y + 7, '#777')
            for xx in range(x0, x1, 8): R(im, xx, y + 2, xx, y + 7, '#333')
            R(im, x0, y + 7, x1 - 1, y + 7, '#333')
            R(im, x0, y, x1 - 1, y + 1, '#5e4'); R(im, x0, y + 2, x1 - 1, y + 2, '#1a2')
            for xx in range(x0 + 3, x1 - 2, 7): R(im, xx, y + 3, xx, y + 3 + (xx % 3), '#1a2')
        if sc.get('temple'):
            tx = 200
            for k in range(6):
                y0 = GY - 80 + k * 13
                R(im, tx + k * 8, y0, W - 1, GY - 1, '#777' if k % 2 else '#bbb')
                for xx in range(tx + k * 8, W, 10): R(im, xx, y0, xx, y0 + 12, '#333')
                R(im, tx + k * 8, y0, W - 1, y0, '#ffd')
            R(im, tx, GY - 84, W - 1, GY - 80, '#da6')
            R(im, 248, GY - 34, 279, GY - 1, '#000')
            ImageDraw.Draw(im).pieslice([248, GY - 50, 279, GY - 18], 180, 360, fill=(0, 0, 0))
            for k in range(6): P(im, 250 + k * 5, GY - 44 + abs(k - 2) * 2, '#fe3')
            text_rgb(im, G, 214, GY - 100, 'TEMPLE', 11, shadow=0)
        if i < 9: text_rgb(im, G, 304, GY + 20, '}', 11, shadow=0)
        if i > 0: text_rgb(im, G, 8, GY + 20, '{', 18, shadow=0)
        text_rgb(im, G, 136, GY + 30, 'AREA %d' % (i + 1) if i < 9 else 'TEMPLE', 21, shadow=0)
        hud(im, 'JUNGLE JUMP  1982', G, '#010', '#142', '#5e4')
        crt(im)
        imgs.append(im)
    return imgs, None, sky_grad('#a6a', '#6b8', y0=16, y1=150, mid='#c9b'), True

JUNGLE_PATCH = 100      # screens 2-10 are stored as rows 100-255 over screen 1

def era_pipes(G):
    """1983: night sky with clouds, brown stone bricks, big green pipes"""
    PLAT = G['PB_PLAT']
    im = new('#000')
    hud(im, 'PIPE BROS.  1983', G, '#012', '#24a', '#8bf')
    R(im, 0, 16, W - 1, H - 1, SKY)
    stars(im, 70, 17, 200, 8, only=[SKY])
    rnd = random.Random(83)
    for k in range(9):                                 # night clouds
        x, y = rnd.randrange(0, W), rnd.randrange(110, 240)
        blob(im, x, y, rnd.randrange(30, 60), rnd.randrange(8, 14), '#124', 830 + k, only=[SKY])
        blob(im, x - 6, y - 3, rnd.randrange(20, 40), rnd.randrange(5, 9), '#23a', 840 + k, only=[C('#124')])
    for sy, x0, x1 in PLAT:                            # stone bricks like Mark's picture
        th = 16 if sy == 232 else 8
        R(im, x0, sy, x1, sy + th - 1, '#952')
        for y in range(sy, sy + th, 8):
            off = 0 if (y // 8) % 2 else 8
            R(im, x0, y, x1, y, '#da6')
            R(im, x0, y + 7, x1, y + 7, '#420')
            for x in range(x0 + off, x1 + 1, 16):
                R(im, x, y + 1, x, y + 6, '#420'); R(im, x + 1, y + 1, x + 1, y + 6, '#da6')
            for x in range(x0 + 3, x1, 11): P(im, x, y + 3 + (x % 3), '#741')
    def pipe(x, y, w, h, op):
        for xx in range(x, x + w):
            t = (xx - x) / (w - 1)
            c = '#9f8' if t < .2 else ('#5e4' if t < .45 else ('#1a2' if t < .8 else '#141'))
            R(im, xx, y, xx, y + h - 1, c)
        ox, oy, ow, oh = op
        for xx in range(ox, ox + ow):
            t = (xx - ox) / (ow - 1)
            c = '#9f8' if t < .2 else ('#5e4' if t < .45 else ('#1a2' if t < .8 else '#141'))
            R(im, xx, oy, xx, oy + oh - 1, c)
        R(im, ox, oy, ox + ow - 1, oy, '#cfc'); R(im, ox, oy + oh - 1, ox + ow - 1, oy + oh - 1, '#030')
    pipe(4, 16, 20, 52, (0, 56, 32, 16))
    pipe(296, 16, 20, 52, (288, 56, 32, 16))
    R(im, 26, 60, 31, 69, '#000'); R(im, 288, 60, 293, 69, '#000')
    pipe(0, 208, 18, 24, (0, 206, 22, 6))
    pipe(302, 208, 18, 24, (298, 206, 22, 6))
    R(im, 0, 212, 15, 231, '#000'); R(im, 304, 212, W - 1, 231, '#000')
    crt(im)
    clean = im.copy()
    return [im], clean, sky_grad('#012', '#235', y0=16, y1=255, mid='#123'), True

def era_blocks(G):
    """1984: a stone well, framed panels, big Stronkie"""
    WX, WY, CELL, ROWS = G['WELL_X'], G['WELL_Y'], G['CELL'], G['WELL_ROWS']
    im = new('#000')
    hud(im, 'BLOCK DROP  1984', G, '#012', '#24a', '#9ef')
    R(im, 0, 16, W - 1, H - 1, SKY)
    px = im.load()
    for y in range(16, H):                           # a diagonal tech pattern
        for x in range(W):
            if (x + y) % 16 == 0 or (x - y) % 16 == 0:
                if (x // 2 + y // 2) % 2: px[x, y] = C('#124')
    WW, WH = 10 * CELL, ROWS * CELL
    # stone well wall: blocks with light/dark edges
    R(im, WX - 10, WY - 6, WX + WW + 9, WY + WH + 7, '#777')
    for y in range(WY - 6, WY + WH + 8, 8):
        off = 0 if (y // 8) % 2 else 6
        R(im, WX - 10, y, WX + WW + 9, y, '#bbb'); R(im, WX - 10, y + 7, WX + WW + 9, y + 7, '#333')
        for x in list(range(WX - 10 + off, WX, 12)) + list(range(WX + WW + off - 2, WX + WW + 10, 12)):
            R(im, x, y + 1, x, y + 6, '#333'); R(im, x + 1, y + 1, x + 1, y + 6, '#bbb')
    R(im, WX - 2, WY - 2, WX + WW + 1, WY + WH + 1, '#333')
    R(im, WX, WY, WX + WW - 1, WY + WH - 1, '#000')
    # golden trim on top of the well
    R(im, WX - 12, WY - 8, WX + WW + 11, WY - 6, '#da6'); R(im, WX - 12, WY - 8, WX + WW + 11, WY - 8, '#fd8')
    # panels on the right
    for (x0, y0, x1, y1) in ((240, 30, 316, 92), (240, 102, 316, 196)):
        R(im, x0 - 1, y0 - 1, x1 + 1, y1 + 1, '#000')
        bevel_box(im, x0, y0, x1, y1, '#47e', '#9ef', '#124', inner='#124')
    text_rgb(im, G, 264, 36, 'NEXT', 11, shadow=0)
    text_rgb(im, G, 260, 110, 'LINES', 11, shadow=0)
    text_rgb(im, G, 260, 146, 'SCORE', 11, shadow=0)
    # big Stronkie and the goal text on the left (as before)
    big = G['BIG80']; bp = big.load()
    for y in range(big.height):
        for x in range(big.width):
            if bp[x, y] != G['T'] and 6 + x < W and 140 + y < H: px[6 + x, 140 + y] = G['PALRGB'][bp[x, y]]
    for (s, y, c) in (('CLEAR', 36, 9), ('THE LINES', 48, 9), ('FOR THE', 68, 6), ('FINAL', 80, 6), ('CRYSTAL!', 92, 6)):
        text_rgb(im, G, 8, y, s, c, shadow=0)
    crt(im)
    clean = im.copy()
    return [im], clean, sky_grad('#012', '#124', y0=16, y1=255, mid='#013'), True

ERAS = [era_ball, era_bricks, era_invaders, era_rocks, era_maze, era_barrel, era_jungle, era_pipes, era_blocks]

# =========================================================================== palette
def to12(c): return tuple((v + 8) // 17 for v in c)
def from12(c): return tuple(v * 17 for v in c)

def build_palette(imgs, base_pal, pinned, sky, sky_idx=31, keep_game=True):
    """base_pal: 32 12-bit words; pinned: indices that keep their game colour.
    The free entries get the colours the images need most (greedy on the error)."""
    fixed = (set(range(22)) if keep_game else set()) | set(pinned)
    if sky: fixed.add(sky_idx)
    pal = [from12(((w >> 8) & 15, (w >> 4) & 15, w & 15)) for w in base_pal]
    free = [i for i in range(32) if i not in fixed]
    # colour histogram of the images (12 bit)
    hist = {}
    for im in imgs:
        for cnt, c in im.getcolors(1 << 20):
            if c == SKY: continue
            k = to12(c); hist[k] = hist.get(k, 0) + cnt
    cols = list(hist.items())
    def dist(a, b):
        return (a[0] - b[0]) ** 2 * 3 + (a[1] - b[1]) ** 2 * 4 + (a[2] - b[2]) ** 2 * 2
    usable = [i for i in range(32) if i in fixed and not (sky and i == sky_idx)]
    best = {}
    for k, n in cols:
        best[k] = min(dist(from12(k), pal[i]) for i in usable)
    for slot in free:
        # the candidate that removes the most error
        gain, pick = 0, None
        for k, n in cols:
            if best[k] == 0: continue
            ck = from12(k)
            g = 0
            for k2, n2 in cols:
                d = dist(from12(k2), ck)
                if d < best[k2]: g += (best[k2] - d) * n2
            if g > gain: gain, pick = g, k
        if pick is None: break
        pal[slot] = from12(pick)
        for k, n in cols:
            best[k] = min(best[k], dist(from12(k), pal[slot]))
        usable.append(slot)
    return pal, usable

def quantize(im, pal, usable, sky, sky_idx=31):
    out = Image.new('P', im.size, 0)
    src = im.load(); dst = out.load()
    cache = {}
    def dist(a, b):
        return (a[0] - b[0]) ** 2 * 3 + (a[1] - b[1]) ** 2 * 4 + (a[2] - b[2]) ** 2 * 2
    for y in range(im.height):
        for x in range(im.width):
            c = src[x, y]
            if sky and c == SKY:
                dst[x, y] = sky_idx; continue
            if c not in cache:
                cache[c] = min(usable, key=lambda i: dist(c, pal[i]))
            dst[x, y] = cache[c]
    return out

def pal_words(pal):
    return [((r + 8) // 17 << 8) | ((g + 8) // 17 << 4) | ((b + 8) // 17) for r, g, b in pal]

# =========================================================================== the hub
HUB = dict(FLOOR=200, X0=8, DX=34, CAB_Y=104, SCR_X=5, SCR_Y=128, SCR_W=22, SCR_H=22, PORTAL_Y=124)
ERA_TINT = ['#4cc', '#f5b', '#b8f', '#9ef', '#fe3', '#f82', '#5e4', '#3c4', '#47e']

def hub(G):
    """THE TIME ARCADE: a neon arcade hall, 9 cabinets, a patterned carpet"""
    F, X0, DX, CY = HUB['FLOOR'], HUB['X0'], HUB['DX'], HUB['CAB_Y']
    im = new('#000')
    R(im, 0, 0, W - 1, F - 1, SKY)                      # copper: the wall glow (colour 30)
    px = im.load()
    # wall panels: vertical grooves and a dado rail
    for x in range(0, W, 40):
        R(im, x, 30, x, F - 1, '#214'); R(im, x + 1, 30, x + 1, F - 1, '#326')
    R(im, 0, 60, W - 1, 61, '#326'); R(im, 0, 62, W - 1, 62, '#103')
    # ceiling with spotlights
    R(im, 0, 0, W - 1, 3, '#103')
    for x in range(20, W, 70):
        R(im, x - 6, 2, x + 6, 5, '#777'); R(im, x - 4, 6, x + 4, 7, '#ffd')
        for y in range(8, 100):                        # light cone (dithered)
            w = (y - 8) // 3 + 3
            for xx in range(x - w, x + w + 1):
                if 0 <= xx < W and (xx + y) % 3 == 0 and px[xx, y] == C(SKY): px[xx, y] = C('#326')
    # neon sign: THE TIME ARCADE (pink tube around white letters)
    tim = Image.new('P', (W, 40), 255)
    G['ctext'](tim, 10, 'THE TIME ARCADE', 1, scale=2)
    tp = tim.load()
    glow = set()
    for y in range(40):
        for x in range(W):
            if tp[x, y] != 255:
                for dx in (-2, -1, 0, 1, 2):
                    for dy in (-2, -1, 0, 1, 2):
                        if abs(dx) + abs(dy) <= 3: glow.add((x + dx, y + dy))
    for (x, y) in glow:
        if 0 <= x < W and 0 <= y < 40:
            d = min(abs(x - xx) + abs(y - yy) for xx, yy in [(x, y)])
            px[x, y] = C('#a26') if (x + y) % 2 else C('#c38')
    for y in range(40):
        for x in range(W):
            if tp[x, y] != 255:
                px[x, y] = C('#fff')
                for dx, dy in ((1, 0), (0, 1)):
                    if 0 <= x + dx < W and y + dy < 40 and tp[x + dx, y + dy] == 255: px[x + dx, y + dy] = C('#f7c')
    # neon stripes along the wall (cyan) above the cabinets
    R(im, 0, 92, W - 1, 92, '#9ef'); R(im, 0, 91, W - 1, 91, '#27a'); R(im, 0, 93, W - 1, 93, '#27a')
    # cabinets
    for i in range(9):
        x = X0 + i * DX
        tint = ERA_TINT[i]
        # body
        R(im, x, CY, x + 31, F - 1, '#112')
        R(im, x + 1, CY + 1, x + 30, F - 2, '#224')
        R(im, x + 1, CY + 1, x + 2, F - 2, '#336'); R(im, x + 29, CY + 1, x + 30, F - 2, '#112')
        # marquee with the year
        R(im, x + 2, CY + 2, x + 29, CY + 15, lerp(tint, '#000', .55))
        R(im, x + 2, CY + 2, x + 29, CY + 2, tint)
        tim = Image.new('P', (W, 16), 255)
        G['text'](tim, x, 0, str(G['YEARS'][i]), 1)
        tp = tim.load()
        for yy in range(8):
            for xx in range(x, x + 32):
                if tp[xx, yy] != 255: P(im, xx, CY + 5 + yy, '#fff')
        # screen bezel (the screen itself is drawn by the game: open / locked / done)
        sx, sy, sw, sh = x + HUB['SCR_X'], HUB['SCR_Y'], HUB['SCR_W'], HUB['SCR_H']
        R(im, sx - 3, sy - 3, sx + sw + 2, sy + sh + 2, '#000')
        R(im, sx - 2, sy - 2, sx + sw + 1, sy - 2, '#333')
        R(im, sx, sy, sx + sw - 1, sy + sh - 1, '#012')
        # control panel: slanted, joystick and buttons
        py = sy + sh + 4
        R(im, x + 1, py, x + 30, py + 8, '#336'); R(im, x + 1, py, x + 30, py, '#558')
        R(im, x + 8, py + 1, x + 8, py + 4, '#777'); R(im, x + 7, py, x + 9, py + 1, '#e22')
        P(im, x + 18, py + 4, '#fe3'); P(im, x + 19, py + 4, '#fe3'); P(im, x + 23, py + 4, '#47e'); P(im, x + 24, py + 4, '#47e')
        # side art stripe in the era colour, coin door
        R(im, x + 3, py + 11, x + 28, py + 12, lerp(tint, '#000', .3))
        R(im, x + 11, py + 18, x + 20, py + 28, '#112'); R(im, x + 12, py + 19, x + 19, py + 27, '#333')
        P(im, x + 14, py + 22, '#e22'); P(im, x + 17, py + 22, '#e22')
    # floor: carpet with retro shapes
    R(im, 0, F, W - 1, H - 1, '#203')
    R(im, 0, F, W - 1, F, '#869'); R(im, 0, F + 1, W - 1, F + 1, '#536')
    rnd = random.Random(1972)
    shapes = ['#4cc', '#fe3', '#f5b', '#47e']
    for k in range(260):
        x = rnd.randrange(0, W); y = rnd.randrange(F + 4, H - 2)
        c = lerp(rnd.choice(shapes), '#203', .25)
        t = rnd.randrange(3)
        if t == 0:
            for j in range(5): P(im, x + j, y + (j % 2), c)
        elif t == 1:
            R(im, x, y, x + 2, y + 2, c); P(im, x + 1, y + 1, '#203')
        else:
            P(im, x, y, c); P(im, x + 1, y - 1, c); P(im, x + 2, y, c)
    for y in range(F + 2, H, 2):                     # depth: darker further down
        for x in range(W):
            if (x + y) % 4 == 0 and y > 232: px[x, y] = C('#102')
    crt(im)
    return im, sky_grad('#103', '#214', y0=0, y1=F, mid='#326')

# =========================================================================== 1985: the secret era
def era_sky(G):
    """1985 SKY FIGHTER: high in the sky - a copper blue gradient, thin far clouds, the sea far below"""
    im = new('#000')
    R(im, 0, 16, W - 1, H - 1, SKY)
    rnd = random.Random(85)
    for k in range(10):
        x, y = rnd.randrange(0, W), rnd.randrange(30, 220)
        nebula(im, x, y, rnd.randrange(30, 70), rnd.randrange(5, 10), ['#8bf', '#bdf'], 850 + k, only=[SKY])
    stars(im, 20, 17, 80, 851, cols=('#fff',), only=[SKY], big=0)
    hud(im, 'SKY FIGHTER  1985', G, '#012', '#24a', '#9ef')
    crt(im)
    return [im], im.copy(), sky_grad('#013', '#6af', y0=16, y1=255, mid='#26b'), True

def picture_sky(G):
    """the era picture of 1985 (made here: Mark's pictures stop at 1984)"""
    im = new('#000')
    vgrad(im, 0, 0, W - 1, H - 1, ['#013', '#125', '#26b', '#59e', '#9cf'])
    rnd = random.Random(1985)
    for k in range(14):
        x, y = rnd.randrange(0, W), rnd.randrange(90, 240)
        blob(im, x, y, rnd.randrange(30, 60), rnd.randrange(8, 14), '#fff', 1850 + k, rough=.4)
        blob(im, x + 4, y + 5, rnd.randrange(20, 40), rnd.randrange(5, 8), '#bdf', 1860 + k, rough=.4)
    stars(im, 60, 4, 80, 1851, cols=('#fff', '#9ef'))
    # the frame like the other era pictures
    R(im, 0, 0, W - 1, 3, '#47e'); R(im, 0, H - 4, W - 1, H - 1, '#47e')
    R(im, 0, 0, 3, H - 1, '#47e'); R(im, W - 4, 0, W - 1, H - 1, '#47e')
    R(im, 4, 4, W - 5, 4, '#9ef'); R(im, 4, H - 5, W - 5, H - 5, '#124')
    # Stronkie's jet, big (the 1978 ship x4)
    pix = G['parse'](G['art'].SHIP)
    for y, row in enumerate(pix):
        for x, c in enumerate(row):
            if c is not None: R(im, 128 + x * 4, 118 + y * 4, 131 + x * 4, 121 + y * 4, G['PALRGB'][c])
    # enemy jets
    for (jx, jy) in ((60, 70), (230, 60), (250, 110)):
        jp = G['parse'](G['art'].JET1)
        for y, row in enumerate(jp):
            for x, c in enumerate(row):
                if c is not None: R(im, jx + x * 2, jy + y * 2, jx + x * 2 + 1, jy + y * 2 + 1, G['PALRGB'][c])
    text_rgb(im, G, 0, 14, 'SKY FIGHTER', 11, shadow=10, scale=3, centre=True)
    text_rgb(im, G, 0, 44, 'YEAR 1985 - THE SECRET ERA', 6, shadow=0, centre=True)
    R(im, 8, H - 22, W - 9, H - 9, '#124'); R(im, 8, H - 22, W - 9, H - 22, '#47e')
    text_rgb(im, G, 16, H - 19, 'PRESS FIRE TO START', 11, shadow=0)
    text_rgb(im, G, 208, H - 19, 'GOLD STAR!', 9, shadow=0)
    return im

# =========================================================================== Mark's pictures
BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def quantize_dither(im, pal, usable, amp=28):
    """ordered (4x4 Bayer) dither onto the usable palette entries - for photos"""
    out = Image.new('P', im.size, 0)
    src = im.load(); dst = out.load()
    cache = {}
    def dist(a, b):
        return (a[0] - b[0]) ** 2 * 3 + (a[1] - b[1]) ** 2 * 4 + (a[2] - b[2]) ** 2 * 2
    for y in range(im.height):
        for x in range(im.width):
            r, g, b = src[x, y]
            t = (BAYER4[y & 3][x & 3] - 7.5) / 16 * amp
            c = (max(0, min(255, int(r + t))) >> 2, max(0, min(255, int(g + t))) >> 2, max(0, min(255, int(b + t))) >> 2)
            if c not in cache:
                cc = (c[0] << 2, c[1] << 2, c[2] << 2)
                cache[c] = min(usable, key=lambda i: dist(cc, pal[i]))
            dst[x, y] = cache[c]
    return out

def _fill(im, x0, y0, x1, y1, col):
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=col)

def hub_photo(path):
    """Mark's arcade hall picture as the Time Arcade: the painted text, the
    kitten and the robots go (the game draws its own), the cabinet screens
    line up with the game's 34 pixel cabinet grid."""
    im = Image.open(path).convert('RGB').resize((324, 256), Image.LANCZOS).crop((0, 0, 320, 256))
    # the kitten and the two robots: the same floor and cabinets 4 cabinets on
    im.paste(im.crop((136, 172, 136 + 86, 234)), (0, 172))
    # the stats bar (the game prints CRYSTALS / SCORE / TIME there)
    _fill(im, 34, 47, 285, 62, (36, 62, 78))
    _fill(im, 35, 48, 284, 61, (6, 9, 18))
    # the score board: dark LEDs, the game prints the pages
    _fill(im, 95, 64, 225, 90, (22, 15, 12))
    px = im.load()
    for y in range(65, 90, 2):
        for x in range(96, 225, 2):
            px[x, y] = (40, 26, 18)
    # the bottom strip (Pixel the robot's hints)
    _fill(im, 0, 234, 319, 255, (6, 7, 10))
    _fill(im, 0, 234, 319, 234, (30, 34, 44))
    return im

def title_photo(path):
    """Mark's portal picture as the main menu: 320 wide, the old version
    plaque blanked, the bottom darker for the menu text"""
    src = Image.open(path).convert('RGB')
    h = src.height * 320 // src.width
    im = src.resize((320, h), Image.LANCZOS).crop((0, 0, 320, 256))
    px = im.load()
    # the little "v0.3 created by" plaque at the lower left: no old version number
    _fill(im, 12, 217, 36, 238, (50, 46, 44))
    for y in range(226, 256):
        f = 1.0 - (y - 226) / 30 * 0.75
        for x in range(320):
            r, g, b = px[x, y]
            px[x, y] = (int(r * f), int(g * f), int(b * f))
    return im
