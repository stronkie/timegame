"""art.py - the pixel art of Stronkie's Time Arcade (all original, Stronkie style).

Every sprite is ASCII: one character per pixel, '.' = transparent.
The characters map to the game palette (see PAL in make_gfx.py)."""

# character -> palette index
CH = {'k': 0, 'w': 1, 'n': 2, 'N': 3, 'd': 4, 'b': 5, 'l': 6, 'c': 7, 'P': 8, 'p': 9,
      'Y': 10, 'y': 11, 'G': 12, 'g': 13, 'r': 14, 'o': 15, '1': 16, '2': 17, '3': 18,
      '4': 19, '5': 20, '6': 21, 'u': 22, 'v': 23, 's': 24, 'j': 25, 'J': 26, 't': 27,
      'R': 28, 'z': 29, 'm': 30, 'M': 31}

# ---------------------------------------------------------------- Stronkie
ST_STAND = [
    "..k.........k...",
    ".kdk.......kdk..",
    ".kbdkkkkkkkdbk..",
    ".kbbbbbbbbbbbk..",
    "kbbbbbbbbbbbbbk.",
    "kbbbwwkbbbwwkbk.",
    "kbbbwkkbbbwkkbk.",
    "kbpbbbbbbbbbpbk.",
    "kbbbbbkbkbbbbbk.",
    ".kbbbbbkbbbbbk..",
    "..kbblllllbbk...",
    ".kdblllllllbk.k.",
    ".kdbblllllbbkkbk",
    "..kdbbbbbbbdkbk.",
    "..kddk..kdddkk..",
    "...kk....kkk....",
]
ST_WALK1 = ST_STAND[:13] + [
    "..kdbbbbbbbdkbk.",
    ".kddk....kddkk..",
    ".kkk......kk....",
]
ST_WALK2 = ST_STAND[:13] + [
    "..kdbbbbbbbdkbk.",
    "...kddk.kddk.k..",
    "....kk...kk.....",
]
ST_JUMP = [
    "..k.........k...",
    ".kdk.......kdk..",
    ".kbdkkkkkkkdbk..",
    ".kbbbbbbbbbbbk..",
    "kbbbbbbbbbbbbbk.",
    "kbbbwwkbbbwwkbk.",
    "kbbbwkkbbbwkkbk.",
    "kbpbbbbbbbbbpbk.",
    "kbbbbbkkkbbbbbk.",
    "kdkbbbkpkbbbkdk.",
    "kbkbblllllbbkbk.",
    ".kdblllllllbk.kk",
    "..kbblllllbbkkbk",
    "..kdbbbbbbbdkbk.",
    ".kddk....kddk...",
    ".kk.......kk....",
]
ST_CLIMB1 = [
    "..k.........k...",
    ".kdk.......kdk..",
    ".kbdkkkkkkkdbk..",
    ".kbbbbbbbbbbbk..",
    "kbbbbbbbbbbbbbk.",
    "kbbbbbbbbbbbbbk.",
    "kdbbbbbbbbbbbdk.",
    "kbkbbbbbbbbbkbk.",
    "kbkdbbbbbbbdkbk.",
    ".kkbbbbbbbbbkk..",
    "..kbbbbbbbbbk...",
    "..kbbbbbbbbbk...",
    "..kdbbbbbbbdk...",
    "..kdbbbbbbbdk...",
    "..kddk...kddk...",
    "...kk.....kk....",
]
ST_CLIMB2 = [
    "..k.........k...",
    ".kdk.......kdk..",
    ".kbdkkkkkkkdbk..",
    ".kbbbbbbbbbbbk..",
    "kbbbbbbbbbbbbbk.",
    "kbbbbbbbbbbbbbk.",
    "kdbbbbbbbbbbbdk.",
    "kbkbbbbbbbbbkbk.",
    "kbkdbbbbbbbdkbk.",
    ".kkbbbbbbbbbkk..",
    "..kbbbbbbbbbk...",
    "..kbbbbbbbbbk...",
    "..kdbbbbbbbdk...",
    "..kddk.kdddk....",
    "...kk..kkk......",
    "................",
]
ST_HURT = [
    "..k.........k...",
    ".kdk.......kdk..",
    ".kbdkkkkkkkdbk..",
    ".kbbbbbbbbbbbk..",
    "kbbbbbbbbbbbbbk.",
    "kbbkbkbbbkbkbbk.",
    "kbbbkbbbbbkbbbk.",
    "kbbkbkbbbkbkbbk.",
    "kbbbbbbbbbbbbbk.",
    ".kbbbbkkkbbbbk..",
    "..kbblllllbbk...",
    ".kdblllllllbdk..",
    "kbkbblllllbbkbk.",
    "..kdbbbbbbbdk...",
    "..kddk...kddk...",
    "...kk.....kk....",
]

def recolor(rows, mapping):
    return [''.join(mapping.get(c, c) for c in r) for r in rows]

def headband(rows, col='y'):
    """The brother: a yellow headband over the forehead."""
    r = list(rows)
    r[3] = r[3][:2] + ''.join(col if c == 'b' else c for c in r[3][2:13]) + r[3][13:]
    return r

# ---------------------------------------------------------------- common
CRYSTAL = [
    "......kk......",
    ".....kcck.....",
    "....kcwcck....",
    "...kcwccclk...",
    "..kcwcccclmk..",
    ".kcwccccclmmk.",
    "kcwcccccclmmmk",
    "kccccccccllmmk",
    ".kcccccclmmmk.",
    "..kcccclmmmk..",
    "...kcclmmmk...",
    "....kclmmk....",
    ".....kmmk.....",
    "......kk......",
]
HEART = [
    ".kk..kk.",
    "kppkkppk",
    "kpwppppk",
    "kppppppk",
    ".kppppk.",
    "..kppk..",
    "...kk...",
]

# ---------------------------------------------------------------- 1972 STRONK-BALL
BALL = [
    "..kyyk..",
    ".kyzzyk.",
    "kyzwwzyk",
    "kyzwwzyk",
    "kyzzzzyk",
    ".kyzzyk.",
    "..kyyk..",
    "........",
]
ROBOT = [
    ".......kk.......",
    ".......kr.......",
    "....kkkkkkkk....",
    "...k32222223k...",
    "...k2kc22kc2k...",
    "...k2cc22cc2k...",
    "...k22222222k...",
    "...k2rrrrrr2k...",
    "....kkkkkkkk....",
    "..kk12222221kk..",
    ".k31k2rgy22k13k.",
    ".k21k222222k12k.",
    ".kk.k111111k.kk.",
    "....k1k..k1k....",
    "...kk1k..k1kk...",
    "...kkkk..kkkk...",
]

# ---------------------------------------------------------------- 1978 STAR INVADERS
SHIP = [
    ".......kk.......",
    "......kclk......",
    "......kclk......",
    ".....kcbbck.....",
    ".....kbwwbk.....",
    "....kbbkkbbk....",
    "....kblbblbk....",
    "...kmbbbbbbmk...",
    "..kmmbbbbbbmmk..",
    ".kmmlbbbbbblmmk.",
    "kmm3lbbbbbbl3mmk",
    "km33kbbbbbbk33mk",
    "kkk.kmbbbbmk.kkk",
    "....koyyyyok....",
    ".....kooook.....",
    "......kook......",
]
INV_A1 = [
    "...k........k...",
    "....k......k....",
    "...kGGGGGGGGk...",
    "..kGggggggggGk..",
    ".kGgwkggggwkgGk.",
    ".kGgkkggggkkgGk.",
    "kGggggggggggggGk",
    "kGgGgGggggGgGggk",
    ".kGgk.kGGk.kgGk.",
    ".kGk..k..k..kGk.",
    "kGk..........kGk",
    "kk............kk",
]
INV_A2 = [
    "...k........k...",
    "....k......k....",
    "...kGGGGGGGGk...",
    "..kGggggggggGk..",
    ".kGgwkggggwkgGk.",
    ".kGgkkggggkkgGk.",
    "kGggggggggggggGk",
    "kGgGgGggggGgGggk",
    ".kGgk.kGGk.kgGk.",
    "..kGk.k..k.kGk..",
    "...kGk....kGk...",
    "....kk....kk....",
]
INV_B1 = [
    "......kkkk......",
    "....kkuuuukk....",
    "...kuuvvvvuuk...",
    "..kuvwkvvwkvuk..",
    "..kuvkkvvkkvuk..",
    "..kuuvvvvvvuuk..",
    "...kuuuvvuuuk...",
    "...kuk.kk.kuk...",
    "..kuk......kuk..",
    "..kuk......kuk..",
    ".kuk........kuk.",
    ".kk..........kk.",
]
INV_B2 = [
    "......kkkk......",
    "....kkuuuukk....",
    "...kuuvvvvuuk...",
    "..kuvwkvvwkvuk..",
    "..kuvkkvvkkvuk..",
    "..kuuvvvvvvuuk..",
    "...kuuuvvuuuk...",
    "...kuk.kk.kuk...",
    "...kuk....kuk...",
    "....kuk..kuk....",
    "....kuk..kuk....",
    "....kk....kk....",
]
INV_C1 = [
    "....kkkkkkkk....",
    "..kkooooooookk..",
    ".kooyyyyyyyyook.",
    "kooywkyyyywkyook",
    "kooykkyyyykkyook",
    "koyyyyyyyyyyyyok",
    ".kooyrrrrrryook.",
    "..kkooooooookk..",
    "...kok.kk.kok...",
    "..kok..kk..kok..",
    ".kok........kok.",
    ".kk..........kk.",
]
INV_C2 = [
    "....kkkkkkkk....",
    "..kkooooooookk..",
    ".kooyyyyyyyyook.",
    "kooywkyyyywkyook",
    "kooykkyyyykkyook",
    "koyyyyyyyyyyyyok",
    ".kooyrrrrrryook.",
    "..kkooooooookk..",
    "...kok.kk.kok...",
    "...kok.kk.kok...",
    "....kok..kok....",
    "....kk....kk....",
]
BOOM = [
    "....y.....y.....",
    ".y...o...o...y..",
    "..o..yo.oy..o...",
    "...oyzyyyzyo....",
    "y..yzwwwwwzy..y.",
    ".ooyzwwwwwzyoo..",
    "..oyzwwwwwzyo...",
    "y..yzzwwwzzy..y.",
    "...oyzyyyzyo....",
    "..o..yo.oy..o...",
    ".y...o...o...y..",
    "....y.....y.....",
]
SHOT = ["kck", "kwk", "kwk", "kwk", "kck", ".k."]
BOMB = [".kok.", "kyok.", ".kyok", "kyok.", ".kok.", "..k.."]

# ---------------------------------------------------------------- 1980 MUNCH MAZE
def blob(c1, c2):
    rows = [
        ".....kkkkkk.....",
        "...kk111111kk...",
        "..k1111111111k..",
        ".k111111111111k.",
        ".k1wwk1111wwk1k.",
        "k11wkk1111wkk11k",
        "k11kkk1111kkk11k",
        "k11111111111111k",
        "k111k222222k111k",
        "k1111kkkkkk1111k",
        "k11111111111111k",
        "k11111111111111k",
        "k11111111111111k",
        "k11k111kk111k11k",
        "k1k.k1k..k1k.k1k",
        ".k...k....k...k.",
    ]
    rows2 = rows[:13] + [
        "k11111k11k11111k",
        ".k11kk.kk.kk11k.",
        "..kk........kk..",
    ]
    m = {'1': c1, '2': c2}
    return recolor(rows, m), recolor(rows2, m)
BLOB_RED = blob('r', 'R')
BLOB_GRN = blob('g', 'G')
BLOB_PNK = blob('p', 'P')
BLOB_ORA = blob('o', 'Y')
SCARED = [
    ".....kkkkkk.....",
    "...kkmmmmmmkk...",
    "..kmmmmmmmmmmk..",
    ".kmmmmmmmmmmmmk.",
    ".kmmwwmmmmwwmmk.",
    "kmmmwwmmmmwwmmmk",
    "kmmmmmmmmmmmmmmk",
    "kmmmmmmmmmmmmmmk",
    "kmmwmmwmmwmmwmmk",
    "kmwmwwmwwmwwmwmk",
    "kmmmmmmmmmmmmmmk",
    "kmmmmmmmmmmmmmmk",
    "kmmmmmmmmmmmmmmk",
    "kmmkmmmkkmmmkmmk",
    "kmk.kmk..kmk.kmk",
    ".k...k....k...k.",
]
SCARED2 = recolor(SCARED, {'m': 'w', 'w': 'r'})
EYES = [
    "................",
    "................",
    "................",
    "................",
    "...kkk....kkk...",
    "..kwwwk..kwwwk..",
    "..kwwmk..kwwmk..",
    "..kwwwk..kwwwk..",
    "...kkk....kkk...",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
]
POWERSTAR = [
    ".......k........",
    "......kyk.......",
    "......kyk.......",
    ".....kyzyk......",
    "kkkkkkyzykkkkkk.",
    ".kyyyyzwzyyyyk..",
    "..kyyzwwwzyyk...",
    "...kyzwwwzyk....",
    "...kyyzzzyyk....",
    "..kyyykkkyyyk...",
    "..kyyk...kyyk...",
    ".kyk.......kyk..",
    ".kk.........kk..",
    "................",
    "................",
    "................",
]

# ---------------------------------------------------------------- 1981 BARREL BEAST
BARREL1 = [
    "....kkkkkk......",
    "..kk455554kk....",
    ".k4566665554k...",
    ".k4k666655kk4k..",
    "k45k666655k654k.",
    "k455k6655k6554k.",
    "k4555k55k65554k.",
    "k45555kk655554k.",
    ".k4555kk55554k..",
    ".k455k55k5554k..",
    "..kk4k5554kk....",
    "....kkkkkk......",
]
BARREL2 = [
    "....kkkkkk......",
    "..kk455554kk....",
    ".k4555kk55k4k...",
    ".k455k66k5554k..",
    "k4555k66k55554k.",
    "kkkkkkkkkkkkkkk.",
    "k4566666665554k.",
    "kkkkkkkkkkkkkkk.",
    ".k4555kk55554k..",
    ".k45555kk5554k..",
    "..kk45555kkk....",
    "....kkkkkk......",
]
HAMMER = [
    "..kkkkkkkkkk....",
    ".k3333333332k...",
    ".k3w33333332k...",
    ".k2222222222k...",
    "..kkkk54kkkk....",
    ".....k54k.......",
    ".....k54k.......",
    ".....k54k.......",
    ".....k54k.......",
    ".....k54k.......",
    ".....k54k.......",
    ".....kkkk.......",
]
def beast(arms_up):
    top = [
        "........kkkk......kkkk..........",
        ".......k5554k....k4555k.........",
        ".......k5664kkkkkk4665k.........",
        "........k45555555555kk..........",
        ".......k5555555555555k..........",
        "......k555666555566655k.........",
        "......k55wwk6556wwk655k.........",
        "......k55wkk6556wkkk55k.........",
        "......k555666kk666655k..........",
        ".......k5566kkkk66655k..........",
        ".......k5566krrk66555k..........",
        "........k5666666665kk...........",
    ]
    if arms_up:
        body = [
            "..kk.....kk5555555kk.....kk.....",
            ".k55k..kk55555555555kk..k55k....",
            ".k555kk555666666665555kk555k....",
            "..k5555556666666666555555k......",
            "...kk5556666666666665555k.......",
            ".....k55666666666666555k........",
            ".....k55566666666665555k........",
            ".....k5555666666665555k.........",
            "......k555555555555555k.........",
            "......k55555kkkk555555k.........",
            ".....k5555kk....kk5555k.........",
            "....k5555k........k5555k........",
            "...k66665k........k56666k.......",
            "...kkkkkk..........kkkkkk.......",
        ]
    else:
        body = [
            ".........kk5555555kk............",
            ".......kk55555555555kk..........",
            "......k555666666665555k.........",
            ".....k55566666666665555k........",
            "....k555666666666666555k........",
            "...k5555666666666666555k........",
            "...k5k55566666666665k55k........",
            "...k5kk556666666655kk55k........",
            "...k66k555555555555k665k........",
            "....kk.k5555kkk5555kkkk.........",
            ".....k5555kk....kk5555k.........",
            "....k5555k........k5555k........",
            "...k66665k........k56666k.......",
            "...kkkkkk..........kkkkkk.......",
        ]
    rows = top + body
    while len(rows) < 26: rows.insert(0, '.' * 32)
    return [r[:32].ljust(32, '.') for r in rows]
BEAST1 = beast(False)
BEAST2 = beast(True)

# ---------------------------------------------------------------- 1982 JUNGLE JUMP
GEM = [
    ".......kk.......",
    "......kyyk......",
    ".....kyzzyk.....",
    "kkkkkyzwwzykkkk.",
    "kyyyzzwwwwzzyyk.",
    ".kyyzwwwwwwzyk..",
    "..kyyzwwwwzyk...",
    "...kyzzwwzzyk...",
    "...kyyzyyzyyk...",
    "..kyyykkkkyyyk..",
    "..kyk......kyk..",
    ".kk..........kk.",
]
SNAKE1 = [
    "................",
    "................",
    "..........kkk...",
    ".........kgggk..",
    "........kgwkggk.",
    "........kgggggkr",
    ".........kGggk.r",
    "..........kgk...",
    "...kkk....kgk...",
    "..kgggk..kggk...",
    ".kgGkGgkkgGk....",
    "kgGk.kGggGk.....",
    "kgk...kkkk......",
    "kgGk............",
    ".kggkkkkkkkkk...",
    "..kkGgGgGgGggk..",
]
SNAKE2 = [
    "................",
    "................",
    "................",
    "..........kkk...",
    ".........kgggk..",
    "........kgwkggk.",
    "........kgggggk.",
    ".........kGggkrr",
    "..........kgk...",
    "...kkk...kggk...",
    "..kgggk.kgGk....",
    ".kgGkGgkgGk.....",
    "kgGk.kGgGk......",
    "kgk...kkk.......",
    ".kgkkkkkkkkkkk..",
    "..kGgGgGgGgGggk.",
]
LOG1 = [
    ".....kkkkkk.....",
    "...kk455554kk...",
    "..k45556655554k.",
    ".k4566444466554k",
    ".k5664455446654k",
    "k45644566544654k",
    "k45645666654654k",
    "k45645666654654k",
    "k45644566544654k",
    ".k5664455446654k",
    ".k4566444466554k",
    "..k45556655554k.",
    "...kk455554kk...",
    ".....kkkkkk.....",
]
LOG2 = [
    ".....kkkkkk.....",
    "...kk455554kk...",
    "..k45555555554k.",
    ".k4565444456554k",
    ".k5654455446554k",
    "k45544566544554k",
    "k45545666654554k",
    "k45545666654554k",
    "k45544566544554k",
    ".k5654455446554k",
    ".k4565444456554k",
    "..k45555555554k.",
    "...kk455554kk...",
    ".....kkkkkk.....",
]

# ---------------------------------------------------------------- 1983 PIPE BROS.
CRAB1 = [
    "................",
    "...k.k....k.k...",
    "..kok.k..k.kok..",
    "..kook.kk.kook..",
    "...kkrrrrrrkk...",
    "..krrwkrrwkrrk..",
    ".krrrkkrrkkrrrk.",
    "krorrrrrrrrrrork",
    "kroorrrrrrrroork",
    ".kkrrrrrrrrrrkk.",
    "..kRrRrRrRrRrk..",
    "..kkkkkkkkkkkk..",
    "..k.k.k..k.k.k..",
    ".k..k..kk..k..k.",
    "................",
    "................",
]
CRAB2 = [
    "................",
    "...k.k....k.k...",
    "..kok.k..k.kok..",
    "..kook.kk.kook..",
    "...kkrrrrrrkk...",
    "..krrwkrrwkrrk..",
    ".krrrkkrrkkrrrk.",
    "krorrrrrrrrrrork",
    "kroorrrrrrrroork",
    ".kkrrrrrrrrrrkk.",
    "..kRrRrRrRrRrk..",
    "..kkkkkkkkkkkk..",
    "...k.k.kk.k.k...",
    "..k.k..kk..k.k..",
    "................",
    "................",
]
CRAB_FLIP = [
    "................",
    "................",
    "................",
    "................",
    ".k..k..kk..k..k.",
    "..k.k.k..k.k.k..",
    "..kkkkkkkkkkkk..",
    "..kRrRrRrRrRrk..",
    ".kkrrrrrrrrrrkk.",
    "kroorrrrrrrroork",
    "krorrkkrrkkrrork",
    ".krrrwkrrwkrrrk.",
    "..krrkkrrkkrrk..",
    "...kkrrrrrrkk...",
    "..kook.kk.kook..",
    "..kkk......kkk..",
]
COIN = [
    "...kkkk...",
    "..kyyyyk..",
    ".kyzzzyYk.",
    "kyzyyyzyYk",
    "kyzyYYzyYk",
    "kyzyYYzyYk",
    "kyzyyyzyYk",
    ".kyzzzyYk.",
    "..kYYYYk..",
    "...kkkk...",
]
