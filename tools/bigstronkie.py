"""bigstronkie.py - the big (32x32) Stronkie for the Time Arcade hub, drawn from shapes
in the style of Mark's pictures: blue fluffy cat, pink ears, big shiny eyes, light belly, fluffy tail.
Colours are game palette indices: 0 k outline, 1 w white, 3 N navy, 4 d dark blue, 5 b blue,
6 l light blue, 7 c cyan, 8 P dark pink, 9 p pink."""
from PIL import Image, ImageDraw
import math

def frame(feet=0, bob=0, blink=False, arms=0, tail=0, jump=False):
    S = 32
    im = Image.new('P', (S, S), 255)
    d = ImageDraw.Draw(im)
    oy = 2 - bob
    # tail (left, fluffy, curls up)
    tx = 1; ty = 17 + oy + tail
    d.ellipse([tx, ty, tx + 9, ty + 9], fill=4)
    d.ellipse([tx, ty - 5 - tail, tx + 7, ty + 4], fill=5)
    d.ellipse([tx + 1, ty - 6 - tail, tx + 5, ty - 2 - tail], fill=6)
    d.ellipse([tx + 2, ty - 6 - tail, tx + 4, ty - 4 - tail], fill=1)
    # feet
    fy = 25 + oy
    if jump:
        d.ellipse([9, fy - 3, 15, fy + 1], fill=4); d.ellipse([18, fy - 1, 24, fy + 3], fill=4)
    else:
        d.ellipse([9, fy + (1 if feet == 1 else 0) - (1 if feet == 2 else 0), 15, fy + 3], fill=4)
        d.ellipse([18, fy + (1 if feet == 2 else 0) - (1 if feet == 1 else 0), 24, fy + 3], fill=4)
    # body
    d.ellipse([8, 15 + oy, 25, 28 + oy], fill=5)
    d.ellipse([11, 18 + oy, 22, 27 + oy], fill=6)          # belly
    d.ellipse([13, 19 + oy, 18, 24 + oy], fill=7)
    # arms
    if arms:
        d.ellipse([5, 12 + oy, 10, 19 + oy], fill=4); d.ellipse([23, 12 + oy, 28, 19 + oy], fill=4)
    else:
        d.ellipse([7, 19 + oy, 11, 25 + oy], fill=4); d.ellipse([22, 19 + oy, 26, 25 + oy], fill=4)
    # head with fur tufts
    d.ellipse([6, 3 + oy, 27, 20 + oy], fill=5)
    for (x, y) in ((9, 3), (13, 1), (17, 1), (21, 2), (6, 9), (26, 9), (7, 15), (25, 15)):
        d.ellipse([x - 1, y + oy, x + 2, y + 3 + oy], fill=5)
    # ears
    d.polygon([(7, 8 + oy), (8, -1 + oy), (14, 4 + oy)], fill=5)
    d.polygon([(26, 8 + oy), (25, -1 + oy), (19, 4 + oy)], fill=5)
    d.polygon([(8, 6 + oy), (9, 1 + oy), (12, 4 + oy)], fill=9)
    d.polygon([(25, 6 + oy), (24, 1 + oy), (21, 4 + oy)], fill=9)
    # face light
    d.ellipse([9, 6 + oy, 24, 18 + oy], fill=6)
    d.ellipse([10, 5 + oy, 16, 9 + oy], fill=7)
    # eyes
    if blink:
        d.line([11, 11 + oy, 14, 11 + oy], fill=0); d.line([19, 11 + oy, 22, 11 + oy], fill=0)
    else:
        d.ellipse([10, 8 + oy, 15, 14 + oy], fill=0); d.ellipse([18, 8 + oy, 23, 14 + oy], fill=0)
        d.point([(11, 9 + oy), (12, 9 + oy), (19, 9 + oy), (20, 9 + oy), (11, 10 + oy), (19, 10 + oy)], fill=1)
        d.point([(14, 13 + oy), (22, 13 + oy)], fill=3)
    # cheeks, nose, mouth
    d.point([(9, 14 + oy), (10, 15 + oy), (23, 14 + oy), (24, 15 + oy)], fill=9)
    d.point([(16, 14 + oy), (17, 14 + oy)], fill=8)
    d.line([15, 16 + oy, 18, 16 + oy], fill=0)
    d.point([(16, 17 + oy), (17, 17 + oy)], fill=8)
    px = im.load()
    # outline: every empty pixel next to a filled one
    out = [[px[x, y] for x in range(S)] for y in range(S)]
    for y in range(S):
        for x in range(S):
            if out[y][x] == 255:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    X, Y = x + dx, y + dy
                    if 0 <= X < S and 0 <= Y < S and out[Y][X] not in (255, 0):
                        px[x, y] = 0; break
    # shade: the right/bottom edge pixels one step darker
    shade = {5: 4, 6: 5, 7: 6, 4: 3}
    cur = [[px[x, y] for x in range(S)] for y in range(S)]
    for y in range(S - 1):
        for x in range(S - 1):
            c = cur[y][x]
            if c in shade and cur[y + 1][x] == 0 and cur[y][x + 1] in (0, 255) or (c in shade and cur[y][x + 1] == 0 and x > 16):
                px[x, y] = shade[c]
    return [[None if px[x, y] == 255 else px[x, y] for x in range(S)] for y in range(S)]

FRAMES = {
    'STAND': frame(),
    'WALK1': frame(feet=1, bob=1, tail=1),
    'WALK2': frame(feet=2, bob=0, tail=0),
    'WALK3': frame(feet=2, bob=1, tail=1),
    'BLINK': frame(blink=True),
    'JUMP': frame(bob=2, arms=1, jump=True, tail=2),
}
