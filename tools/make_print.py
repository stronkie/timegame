#!/usr/bin/env python3
"""make_print.py - the print kit of Stronkie\'s Time Arcade -> print/
  StronkiesTimeArcade_Manual.pdf      instruction manual, A5 pages (print 2 on A4 or as a booklet)
  StronkiesTimeArcade_Box.pdf         fold-up 3D box on A3 (140 x 180 x 35 mm), cut and fold
  StronkiesTimeArcade_DiskLabels.pdf  3.5" disk labels on A4 (print at 100 %)
Headings use the game's own 8x8 font (build/gen/font8.bin), drawn as squares.
Run after tools/build.sh (it needs build/gen, the screenshots and art/src)."""
import os
from reportlab.lib.pagesizes import A3, A4, A5, landscape
from reportlab.lib.units import mm
from reportlab.lib.colors import HexColor, white, black
from reportlab.pdfgen import canvas
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.utils import ImageReader

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VER = os.environ.get('VER', '0.5')
FONT = open(os.path.join(ROOT, 'build', 'gen', 'font8.bin'), 'rb').read()
SHOT = lambda n: os.path.join(ROOT, 'screenshots', 'StronkiesTimeArcade_%s.png' % n)
ERA = lambda i: os.path.join(ROOT, 'art', 'src', ['01_stronk-ball_1972', '02_brick-breaker_1976', '03_star-invaders_1978',
                                                  '04_space-rocks_1979', '05_munch-maze_1980', '06_barrel-beast_1981',
                                                  '07_jungle-jump_1982', '08_pipe-bros_1983', '09_block-drop_1984'][i] + '.png')
LOGO = os.path.join(ROOT, 'assets', 'stronkiesoft_logo.png')
OUT = os.path.join(ROOT, 'print'); os.makedirs(OUT, exist_ok=True)

GF = '/usr/share/fonts/truetype/google-fonts/'
for n, f in (('Pop', 'Poppins-Regular.ttf'), ('PopB', 'Poppins-Bold.ttf'), ('PopI', 'Poppins-Italic.ttf')):
    pdfmetrics.registerFont(TTFont(n, GF + f))
from reportlab.lib.fonts import addMapping
addMapping('Pop', 0, 0, 'Pop'); addMapping('Pop', 1, 0, 'PopB'); addMapping('Pop', 0, 1, 'PopI')

NAVY = HexColor('#0b1033'); NAVY2 = HexColor('#1a2366'); BLUE = HexColor('#4477ee'); LBLUE = HexColor('#88bbff')
YELLOW = HexColor('#ffee33'); PINK = HexColor('#ff77cc'); CYAN = HexColor('#33ddff'); MAG = HexColor('#cc33ff')
CREAM = HexColor('#f4f0e2'); INK = HexColor('#1b1b24'); GREY = HexColor('#888899')
GOLD = ['#ffffff', '#fff7a0', '#ffee33', '#ffd21a', '#ffb000', '#ff8a00', '#d96a00', '#a04800']
SKY = ['#ffffff', '#e0f0ff', '#bbddff', '#88bbff', '#6699ff', '#4477ee', '#3355cc', '#223399']
ERAS = [('1972', 'STRONK-BALL', 'Up / Down', 'Stronkie is the left paddle, a robot the right one. One glowing ball, and it gets faster with every hit. First to 5 points wins the crystal.'),
        ('1976', 'BRICK BREAKER', 'Left / Right, fire launches', 'Stronkie holds the paddle up. Bounce the ball into the wall of blue, pink, yellow and green bricks and break them all. Capsules fall out of the bricks: laser, wide board, catch, 3 balls, slow ball and an extra ball. Lose the ball 3 times and you try again.'),
        ('1978', 'STAR INVADERS', 'Left / Right, fire shoots', 'Rows of invaders march left and right and come down. Shoot them all before they land; the 4 shields keep the bombs off you while they last. 3 lives.'),
        ('1979', 'SPACE ROCKS', 'Left / Right rotate, Up thrust, fire', 'Free flight in open space. Big rocks split into medium rocks, medium ones into small ones. The screen wraps around. Clear every rock. 3 lives.'),
        ('1980', 'MUNCH MAZE', 'Joystick in the maze', 'Eat every glowing pellet while 4 blobs chase you. A Power Star turns the tables for 10 seconds: then you chase them! 3 lives.'),
        ('1981', 'BARREL BEAST', 'Left / Right, fire jumps, Up / Down on ladders', 'Climb the girders and ladders to your friend at the top. The big friendly beast rolls barrels down: jump over them, or grab the hammer and smash them. 3 lives.'),
        ('1982', 'JUNGLE JUMP', 'Left / Right, fire or Up jumps', 'Run right through 10 jungle areas. Jump over pits, thorny vines, snakes and rolling logs. Collect the 10 Star Gems and reach the temple. 3 lives.'),
        ('1983', 'PIPE BROS.', 'Left / Right, Up jumps, fire kicks', 'Enemies come out of the pipes. Bump the platform under one to flip it, then kick it away. Your brother helps you (or a friend with a joystick in port 1). 3 rounds.'),
        ('1984', 'BLOCK DROP', 'Left / Right, fire or Up rotates, Down drops', 'Falling blocks of 4 squares in 7 shapes, in Stronkie colours. Make full lines to clear them. Clear the lines for the final crystal.')]
BOSS = [None, 'the Brick Boss', 'the mothership', 'the saucer', 'King Blob', 'the Beast (3 climbs)', 'the temple guardians', 'King Crab', 'the Block Boss (junk rows)']
ERAS = [(a, b, c, d + (' 3 levels, then the boss: %s.' % BOSS[i] if BOSS[i] else ' 3 levels, each faster.')) for i, (a, b, c, d) in enumerate(ERAS)]

def pixtext(c, s, x, y, px, col=None, rows=None, shadow=None, center=False):
    w = len(s) * 8 * px
    if center: x -= w / 2
    passes = ([(px * .7, -px * .7, shadow)] if shadow is not None else []) + [(0, 0, None)]
    for dx, dy, sc in passes:
        for i, ch in enumerate(s):
            g = FONT[(ord(ch) - 32) % 96 * 8:(ord(ch) - 32) % 96 * 8 + 8]
            for r in range(8):
                if sc is not None: c.setFillColor(sc)
                elif rows: c.setFillColor(HexColor(rows[r % len(rows)]))
                else: c.setFillColor(col or white)
                for b in range(8):
                    if g[r] & (0x80 >> b):
                        c.rect(x + (i * 8 + b) * px + dx, y + (7 - r) * px + dy, px * 1.02, px * 1.02, stroke=0, fill=1)
    return w

def para(c, html, x, y, w, size=8.5, col=INK, lead=None):
    st = ParagraphStyle('p', fontName='Pop', fontSize=size, leading=lead or size * 1.38, textColor=col)
    p = Paragraph(html, st); _, h = p.wrap(w, 1000); p.drawOn(c, x, y - h); return y - h

def img(c, path, x, y, w, h=None, border=None):
    ir = ImageReader(path); iw, ih = ir.getSize()
    if h is None: h = w * ih / iw
    if border is not None:
        c.setFillColor(border); c.rect(x - 1.5, y - 1.5, w + 3, h + 3, stroke=0, fill=1)
    c.drawImage(ir, x, y, w, h)
    return h

def stars(c, x, y, w, h, n=120, seed=3):
    import random
    r = random.Random(seed)
    for _ in range(n):
        c.setFillColor(r.choice([white, LBLUE, CYAN, HexColor('#bbbbcc')]))
        s = r.choice((.5, .7, 1, 1.4))
        c.rect(x + r.random() * w, y + r.random() * h, s, s, stroke=0, fill=1)

def portal(c, cx, cy, rx, ry):
    cols = [CYAN, BLUE, MAG, HexColor('#99ffff')]
    for k in range(8, 0, -1):
        c.setFillColor(cols[k % 4]); c.ellipse(cx - rx * k / 8, cy - ry * k / 8, cx + rx * k / 8, cy + ry * k / 8, stroke=0, fill=1)
    c.setFillColor(white); c.ellipse(cx - rx / 5, cy - ry / 5, cx + rx / 5, cy + ry / 5, stroke=0, fill=1)

def title(c, x, y, scale, center=True):
    pixtext(c, "Stronkie's", x, y + 9.5 * scale, scale, rows=SKY, shadow=black, center=center)
    pixtext(c, 'Time Arcade', x, y, scale * 1.15, rows=GOLD, shadow=black, center=center)

# ===================================================================== the manual
def manual():
    W, H = A5
    c = canvas.Canvas(os.path.join(OUT, 'StronkiesTimeArcade_Manual.pdf'), pagesize=A5)
    c.setTitle('Stronkie\'s Time Arcade - Instruction manual'); c.setAuthor('Mark Stronks - Stronkie Soft')
    def page(head=None):
        c.setFillColor(CREAM); c.rect(0, 0, W, H, stroke=0, fill=1)
        c.setFillColor(NAVY); c.rect(0, H - 22 * mm, W, 22 * mm, stroke=0, fill=1)
        if head: pixtext(c, head, W / 2, H - 15 * mm, 1.9, rows=GOLD, shadow=black, center=True)
    def foot(n):
        c.setFillColor(GREY); c.setFont('Pop', 7)
        c.drawCentredString(W / 2, 8 * mm, 'Stronkie\'s Time Arcade  -  %d' % n)
    # 1 cover
    c.setFillColor(NAVY); c.rect(0, 0, W, H, stroke=0, fill=1)
    stars(c, 0, 0, W, H, 260)
    title(c, W / 2, H - 42 * mm, 3.2)
    portal(c, W / 2 + 20 * mm, H * .45, 46 * mm, 38 * mm)
    img(c, SHOT('01_title'), W / 2 - 52 * mm, 50 * mm, 46 * mm)
    c.setFillColor(YELLOW); c.setFont('PopB', 11); c.drawCentredString(W / 2, 32 * mm, 'INSTRUCTION MANUAL')
    c.setFillColor(white); c.setFont('Pop', 8)
    c.drawCentredString(W / 2, 25 * mm, 'Commodore Amiga 500  -  Version %s' % VER)
    c.drawImage(ImageReader(LOGO), W / 2 - 20 * mm, 8 * mm, 40 * mm, 12 * mm, mask='auto', preserveAspectRatio=True)
    c.showPage()
    # 2 the story
    page('THE STORY')
    y = para(c, '<b>A Time Rift has torn through the Stronkie Universe!</b> Nine Time Crystals - the crystals that keep the '
             'Timeline together - have been scattered across video game history, from 1972 to 1984.', 14 * mm, H - 30 * mm, W - 28 * mm, 9.5)
    y = para(c, 'Only one small blue furry hero can fix it: <b>Stronkie</b>. In the Time Arcade nine portals lead to nine eras. '
             'Jump through each portal, beat the arcade challenge of that year, win its Time Crystal and come back for the next jump. '
             'The portals open one by one, in the order of history.', 14 * mm, y - 6, W - 28 * mm, 9.5)
    y = para(c, 'Bring all nine crystals home and the Rift closes. The Stronkie Universe is saved... and so is time itself.',
             14 * mm, y - 6, W - 28 * mm, 9.5)
    h = img(c, SHOT('02_time_arcade'), 14 * mm, y - 8 - (W - 28 * mm) * .8, W - 28 * mm, border=NAVY)
    foot(2); c.showPage()
    # 3 getting started
    page('GETTING STARTED')
    y = para(c, '<b>Requirements:</b> Amiga 500 (68000), Kickstart 3.1 / Workbench 3.1, 1 MB chip memory. Joystick in port 2 '
             '(or the keyboard). A second joystick in port 1 lets a friend play Stronkie\'s brother in Pipe Bros.', 14 * mm, H - 30 * mm, W - 28 * mm, 8.8)
    y = para(c, '<b>Loading:</b> boot the disk; the Stronkie Soft intro plays, then the game loads. From Workbench double click '
             '<b>TimeArcade</b>. <b>Install-HD</b> on the disk copies the game to your hard disk or CF card. There is also a WHDLoad '
             'version (F10 quits).', 14 * mm, y - 6, W - 28 * mm, 8.8)
    y = para(c, '<b>Controls:</b> joystick or cursor keys to move, fire or Space / Return. <b>P</b> pause, <b>M</b> music on/off, '
             '<b>Esc</b> back (in a game: back to the Time Arcade; on the title: back to Workbench). <b>Help</b> on the title shows the story.',
             14 * mm, y - 6, W - 28 * mm, 8.8)
    y = para(c, '<b>The Time Arcade:</b> walk left and right and push up (or fire) in front of an open cabinet. A cabinet with a '
             'crystal can be played again for points and a better medal. After the time jump you see the picture of the era: press fire to start. '
             'Lose and you can try again at once - or go back to the arcade. <b>Medals:</b> finish an era fast for gold, silver or bronze. '
             '<b>Push down</b> in the arcade for the special menu: <b>Marathon</b> (all nine eras in a row, 3 lives) and the '
             '<b>secret era 1985</b> (for nine gold medals). Medals and high scores are saved on the disk.', 14 * mm, y - 6, W - 28 * mm, 8.8)
    sw = (W - 34 * mm) / 2
    img(c, SHOT('03_time_jump'), 14 * mm, y - 10 - sw * .8, sw, border=NAVY)
    img(c, SHOT('13_crystal'), 20 * mm + sw, y - 10 - sw * .8, sw, border=NAVY)
    foot(3); c.showPage()
    # 4-8 the eras, two per page (the last page has one + scoring)
    shots = ['04_stronk_ball', '05_brick_breaker', '06_star_invaders', '07_space_rocks', '08_munch_maze',
             '09_barrel_beast', '10_jungle_jump', '11_pipe_bros', '12_block_drop']
    pn = 4
    for p in range(0, 9, 2):
        page('THE NINE ERAS')
        y = H - 28 * mm
        for i in range(p, min(p + 2, 9)):
            yr, name, ctrl, txt = ERAS[i]
            pixtext(c, '%s  %s' % (yr, name), 14 * mm, y - 9, 1.1, rows=SKY, shadow=HexColor('#99aacc'))
            sw = 46 * mm
            img(c, SHOT(shots[i]), W - 14 * mm - sw, y - 6 - sw * .8, sw, border=NAVY)
            yy = para(c, txt, 14 * mm, y - 14, W - 34 * mm - sw, 8.2)
            para(c, '<b>Controls:</b> ' + ctrl, 14 * mm, yy - 4, W - 34 * mm - sw, 8.2, NAVY2)
            y -= sw * .8 + 14 * mm
        if p == 8:
            y = para(c, '<b>Score:</b> every era has its own points (bricks, invaders, rocks, pellets, gems, enemies, lines...). '
                     'Every Time Crystal is worth a bonus of 1000. The clock runs while you are in the arcade and in the games: '
                     'the ending shows your score, your time and Crystals: 9/9. Can you save time faster?', 14 * mm, y, W - 28 * mm, 8.6)
        foot(pn); pn += 1; c.showPage()
    # credits
    page('CREDITS')
    y = para(c, '<b>Created By Mark Stronks, Stronkie Soft</b> (c) 2026', 14 * mm, H - 32 * mm, W - 28 * mm, 10)
    y = para(c, 'Game design, the era pictures and the Stronkie Universe: Mark Stronks. All in-game graphics, the chiptune '
             'music and the sound effects are original. Every era is an original look-a-like / feel-a-like inspired by the '
             '<i>mechanics</i> of its time - no real games, characters, titles, music or sprites are used.', 14 * mm, y - 6, W - 28 * mm, 8.8)
    y = para(c, 'Boot intro music: "intro numma" by Animal of Superior Art Creations (1996).', 14 * mm, y - 6, W - 28 * mm, 8.8)
    y = para(c, 'Testers wanted! Tell me what you think on itch.io or on the Stronkie Soft Discord.', 14 * mm, y - 6, W - 28 * mm, 8.8)
    img(c, SHOT('14_ending'), W / 2 - 40 * mm, y - 12 - 64 * mm, 80 * mm, border=NAVY)
    c.drawImage(ImageReader(LOGO), W / 2 - 22 * mm, 16 * mm, 44 * mm, 14 * mm, mask='auto', preserveAspectRatio=True)
    c.setFillColor(GREY); c.setFont('Pop', 7); c.drawCentredString(W / 2, 10 * mm, 'stronkie.itch.io')
    c.showPage()
    c.save()

# ===================================================================== the box
def box():
    PW, PH = landscape(A3)
    c = canvas.Canvas(os.path.join(OUT, 'StronkiesTimeArcade_Box.pdf'), pagesize=(PW, PH))
    c.setTitle('Stronkie\'s Time Arcade - Fold-up box'); c.setAuthor('Mark Stronks - Stronkie Soft')
    BW, BH, BD, GL = 140 * mm, 180 * mm, 35 * mm, 12 * mm
    def front(x, y, w, h):
        c.setFillColor(NAVY); c.rect(x, y, w, h, stroke=0, fill=1)
        stars(c, x, y, w, h, 200, 5)
        title(c, x + w / 2, y + h - 34 * mm, 2.6)
        portal(c, x + w / 2 + 14 * mm, y + h * .45, 44 * mm, 36 * mm)
        img(c, SHOT('01_title'), x + 8 * mm, y + 34 * mm, 58 * mm, border=CYAN)
        c.setFillColor(YELLOW); c.setFont('PopB', 9)
        c.drawCentredString(x + w / 2, y + 22 * mm, '9 ERAS  -  9 TIME CRYSTALS  -  1972 TO 1984')
        c.setFillColor(white); c.setFont('Pop', 7.5); c.drawCentredString(x + w / 2, y + 15 * mm, 'COMMODORE AMIGA 500')
        c.drawImage(ImageReader(LOGO), x + w / 2 - 18 * mm, y + 3 * mm, 36 * mm, 10 * mm, mask='auto', preserveAspectRatio=True)
    def back(x, y, w, h):
        c.setFillColor(NAVY); c.rect(x, y, w, h, stroke=0, fill=1)
        pixtext(c, 'SAVE THE TIMELINE!', x + w / 2, y + h - 14 * mm, 1.9, rows=GOLD, shadow=black, center=True)
        yy = para(c, '<b>A Time Rift has scattered 9 Time Crystals across video game history.</b> Stronkie jumps through the '
                  'portals of the Time Arcade, from 1972 to 1984, beats the arcade challenge of every era and brings the crystals home.',
                  x + 8 * mm, y + h - 20 * mm, w - 16 * mm, 8.3, white)
        sw = (w - 22 * mm) / 3
        for k, n in enumerate(('05_brick_breaker', '08_munch_maze', '09_barrel_beast')):
            img(c, SHOT(n), x + 8 * mm + k * (sw + 3 * mm), yy - 6 - sw * .8, sw, border=CYAN)
        yy -= sw * .8 + 10
        for k, n in enumerate(('06_star_invaders', '10_jungle_jump', '12_block_drop')):
            img(c, SHOT(n), x + 8 * mm + k * (sw + 3 * mm), yy - 6 - sw * .8, sw, border=CYAN)
        yy -= sw * .8 + 14
        for f in ('9 original arcade challenges: paddles, bricks, invaders, rocks,', '   mazes, barrels, jungle, pipes and falling blocks',
                  'The Time Arcade hub, time jumps and an ending', 'Original pixel art and chiptune music, a tune for every era',
                  'Score and time - can you save time faster?', 'Hard disk installer and WHDLoad version'):
            if not f.startswith('   '):
                c.setFillColor(YELLOW); c.circle(x + 10 * mm, yy - 3, 1.6, stroke=0, fill=1)
            c.setFillColor(white); c.setFont('Pop', 8); c.drawString(x + 13 * mm, yy - 6, f.strip()); yy -= 11
        c.setFillColor(HexColor('#050a22')); c.rect(x + 8 * mm, y + 22 * mm, w - 16 * mm, 20 * mm, stroke=0, fill=1)
        c.setFillColor(YELLOW); c.setFont('PopB', 8); c.drawString(x + 11 * mm, y + 37 * mm, 'SYSTEM REQUIREMENTS')
        c.setFillColor(white); c.setFont('Pop', 7.5)
        for i, t in enumerate(('Amiga 500 (68000), Kickstart 3.1 / Workbench 3.1, 1 MB chip memory',
                               'Joystick in port 2 or keyboard  -  1 player (Pipe Bros.: 2 players)')):
            c.drawString(x + 11 * mm, y + (31 - i * 5) * mm, t)
        c.drawImage(ImageReader(LOGO), x + 8 * mm, y + 5 * mm, 30 * mm, 14 * mm, mask='auto', preserveAspectRatio=True)
        c.setFillColor(white); c.setFont('Pop', 7)
        c.drawRightString(x + w - 8 * mm, y + 13 * mm, 'Created By Mark Stronks, Stronkie Soft (c) 2026')
        c.drawRightString(x + w - 8 * mm, y + 8 * mm, 'stronkie.itch.io')
    def spine(x, y, w, h):
        c.setFillColor(BLUE); c.rect(x, y, w, h, stroke=0, fill=1)
        c.saveState(); c.translate(x + w / 2, y + h / 2); c.rotate(90)
        pixtext(c, 'Stronkie\'s Time Arcade', 0, -6, 1.5, rows=GOLD, shadow=black, center=True)
        c.restoreState()
    def top(x, y, w, h):
        c.setFillColor(NAVY); c.rect(x, y, w, h, stroke=0, fill=1)
        stars(c, x, y, w, h, 40, 9)
        pixtext(c, 'Stronkie\'s Time Arcade', x + w / 2, y + h / 2 - 6, 1.5, rows=GOLD, shadow=black, center=True)
    x0 = (PW - (GL + 2 * BD + 2 * BW)) / 2; y0 = (PH - (BH + 2 * BD)) / 2
    xs = [x0 + GL, x0 + GL + BD, x0 + GL + BD + BW, x0 + GL + 2 * BD + BW]
    spine(xs[0], y0 + BD, BD, BH); front(xs[1], y0 + BD, BW, BH); spine(xs[2], y0 + BD, BD, BH); back(xs[3], y0 + BD, BW, BH)
    top(xs[1], y0 + BD + BH, BW, BD); top(xs[1], y0, BW, BD)
    c.setFillColor(HexColor('#dddddd'))
    for fx in (xs[0], xs[2]):
        c.rect(fx + 2 * mm, y0 + BD + BH, BD - 4 * mm, BD * .7, stroke=0, fill=1)
        c.rect(fx + 2 * mm, y0 + BD * .3, BD - 4 * mm, BD * .7, stroke=0, fill=1)
    c.rect(xs[3] + 4 * mm, y0 + BD + BH, BW - 8 * mm, 14 * mm, stroke=0, fill=1)
    c.rect(xs[3] + 4 * mm, y0 + BD - 14 * mm, BW - 8 * mm, 14 * mm, stroke=0, fill=1)
    c.rect(x0, y0 + BD + 4 * mm, GL, BH - 8 * mm, stroke=0, fill=1)
    c.setFillColor(GREY); c.setFont('Pop', 6)
    c.drawCentredString(x0 + GL / 2, y0 + BD + BH / 2, 'GLUE')
    c.setStrokeColor(black); c.setLineWidth(.6)
    c.setDash(); c.rect(xs[0], y0 + BD, 2 * BD + 2 * BW, BH, stroke=1, fill=0)
    c.setDash(3, 2)
    for xx in xs[1:]: c.line(xx, y0 + BD, xx, y0 + BD + BH)
    c.setFont('PopB', 9); c.setFillColor(INK)
    c.drawString(12 * mm, PH - 12 * mm, 'Stronkie\'s Time Arcade - FOLD-UP BOX (140 x 180 x 35 mm).  Solid lines: cut.  Dashed lines: fold.  Print on A3 at 100 %.')
    c.save()

# ===================================================================== the disk labels
def labels():
    PW, PH = A4
    c = canvas.Canvas(os.path.join(OUT, 'StronkiesTimeArcade_DiskLabels.pdf'), pagesize=A4)
    c.setTitle('Stronkie\'s Time Arcade - Disk labels'); c.setAuthor('Mark Stronks - Stronkie Soft')
    LW, LH = 70 * mm, 70 * mm
    c.setFont('PopB', 9); c.setFillColor(INK)
    c.drawString(14 * mm, PH - 12 * mm, 'Stronkie\'s Time Arcade - 3.5" DISK LABELS.  Print at 100 % and cut along the lines.')
    for k in range(6):
        col, row = k % 2, k // 2
        x = 30 * mm + col * (LW + 10 * mm); y = PH - 30 * mm - (row + 1) * (LH + 10 * mm) + 10 * mm
        demo = k >= 4
        c.setFillColor(NAVY); c.rect(x, y, LW, LH, stroke=0, fill=1)
        stars(c, x, y, LW, LH, 60, k)
        portal(c, x + LW / 2, y + LH * .42, 22 * mm, 16 * mm)
        title(c, x + LW / 2, y + LH - 17 * mm, 1.05)
        c.setFillColor(YELLOW if not demo else PINK); c.setFont('PopB', 7)
        c.drawCentredString(x + LW / 2, y + 8 * mm, ('FREE DEMO  V' if demo else 'VERSION ') + VER)
        c.setFillColor(white); c.setFont('Pop', 5.5)
        c.drawCentredString(x + LW / 2, y + 3.5 * mm, 'Created By Mark Stronks, Stronkie Soft (c) 2026  -  Amiga 500')
        c.setStrokeColor(GREY); c.setLineWidth(.4); c.rect(x, y, LW, LH, stroke=1, fill=0)
    c.save()

if __name__ == '__main__':
    manual(); box(); labels()
    print('print kit: ' + ', '.join(sorted(os.listdir(OUT))))
