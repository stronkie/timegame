#!/usr/bin/env python3
"""make_whd.py - the WHDLoad version of Stronkie's Time Arcade.

  build/whd/TimeArcade.dat   the game, linked for the slave: a chip part and a
                            fast part, each one block, plus a relocation table
  build/whd/TimeArcade.slave the WHDLoad slave (src/whdload.s)
  build/StronkiesDarts_V<ver>_WHDLoad.lha   ready to install (LhA, stored)

TimeArcade.dat:
  'DWHD', chip size, chip bytes to load, fast size, fast bytes to load,
  number of relocations, entry (bit 31 = in the fast part), 0
  then the chip bytes, the fast bytes and the relocations: one long each,
  bit 31 = the long to fix is in the fast part, bit 30 = it points into the
  fast part, bits 0-29 = its offset in its part.
"""
import os, struct, subprocess, sys, time, zipfile

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
B = os.environ.get('BUILD') or os.path.join(ROOT, 'build')
VER = sys.argv[1] if len(sys.argv) > 1 else '2.0'
# the free demo: python3 tools/make_whd.py 1.0 --demo <demo Darts.game>
DEMO_GAME = sys.argv[sys.argv.index('--demo') + 1] if '--demo' in sys.argv else None
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import make_disk as MD


def link(path):
    d = open(path, 'rb').read()
    p = 0
    def L():
        nonlocal p
        v = struct.unpack('>I', d[p:p + 4])[0]; p += 4; return v
    assert L() == 0x3f3
    assert L() == 0
    n = L(); L(); L()
    sizes = [L() for _ in range(n)]
    chip = [bool(s & 0x40000000) for s in sizes]
    nbytes = [(s & 0x3fffffff) * 4 for s in sizes]
    place = []                                  # (part, offset)
    top = [0, 0]                                # chip, fast
    for i in range(n):
        part = 0 if chip[i] else 1
        place.append((part, top[part]))
        top[part] = (top[part] + nbytes[i] + 7) & ~7
    img = [bytearray(top[0]), bytearray(top[1])]
    loaded = [0, 0]
    relocs = []
    h = 0
    while p < len(d):
        t = L() & 0x3fffffff
        if t in (0x3e9, 0x3ea):
            nl = L(); part, off = place[h]
            img[part][off:off + nl * 4] = d[p:p + nl * 4]; p += nl * 4
            loaded[part] = max(loaded[part], off + nl * 4)
        elif t == 0x3eb:
            L()
        elif t == 0x3ec:
            while True:
                cnt = L()
                if cnt == 0: break
                tgt = L(); tpart, toff = place[tgt]
                part, off = place[h]
                for _ in range(cnt):
                    o = L(); a = off + o
                    v = struct.unpack('>I', img[part][a:a + 4])[0] + toff
                    img[part][a:a + 4] = struct.pack('>I', v & 0xffffffff)
                    relocs.append((part << 31) | (tpart << 30) | a)
        elif t == 0x3f2:
            h += 1
        elif t == 0x3f0:
            while True:
                nl = L()
                if nl == 0: break
                p += nl * 4 + 4
        else:
            raise SystemExit('unknown hunk %x' % t)
    epart, eoff = place[0]
    entry = (epart << 31) | eoff
    hdr = b'DWHD' + struct.pack('>7I', top[0], loaded[0], top[1], loaded[1], len(relocs), entry, 0)
    data = hdr + bytes(img[0][:loaded[0]]) + bytes(img[1][:loaded[1]]) + b''.join(struct.pack('>I', r) for r in relocs)
    link.place = place
    return data, top, loaded, len(relocs)


# ---------------------------------------------------------------- LhA (level 2 headers, stored)
def crc16(data, crc=0):
    for b in data:
        crc ^= b
        for _ in range(8):
            crc = (crc >> 1) ^ 0xA001 if crc & 1 else crc >> 1
    return crc

def lha_entry(path, data, mtime):
    """path with '/' between drawers; data None = a drawer."""
    parts = path.split('/')
    if data is None:
        dirs, name, method, body = parts, '', b'-lhd-', b''
    else:
        dirs, name, method, body = parts[:-1], parts[-1], b'-lh0-', data
    # the sizes run one ahead: base header ends with the size of the first
    # extension, every extension ends with the size of the next one
    exts = []
    if name: exts.append(b'\x01' + name.encode('latin-1'))
    if dirs: exts.append(b'\x02' + b'\xff'.join(x.encode('latin-1') for x in dirs) + b'\xff')
    chain = b''
    for i, e in enumerate(exts):
        nxt = len(exts[i + 1]) + 2 if i + 1 < len(exts) else 0
        chain += e + struct.pack('<H', nxt)
    first = len(exts[0]) + 2 if exts else 0
    size = 26 + len(chain)
    assert size % 256, 'LhA: a header of a multiple of 256 bytes'
    hdr = struct.pack('<H', size) + method + struct.pack('<IIIBBH', len(body), len(body), int(mtime), 0x20, 2,
                                                        crc16(body) if data is not None else 0)
    hdr += b'A' + struct.pack('<H', first)
    assert len(hdr) == 26
    return hdr + chain + body

def write_lha(fname, entries):
    t = time.time()
    with open(fname, 'wb') as f:
        for path, data in entries:
            f.write(lha_entry(path, data, t))
        f.write(b'\x00')


def asm_str(t):
    return "'" + t.replace("'", "''") + "'"

def main():
    demo = DEMO_GAME is not None
    out = os.path.join(B, 'whd_demo' if demo else 'whd'); os.makedirs(out, exist_ok=True)
    drawer_name = 'TimeArcadeDemo' if demo else 'TimeArcade'
    slave_name = drawer_name + '.slave'
    info = ('Free demo V%s - F10 quits' % VER) if demo else ('Version %s - F10 quits' % VER)
    with open(os.path.join(out, 'whd_info.i'), 'w') as f:
        f.write("_name\tdc.b\t%s,0\n" % asm_str("Stronkie's Time Arcade" + (' Demo' if demo else '')))
        f.write("_copy\tdc.b\t'2026 Mark Stronks, Stronkie Soft',0\n")
        f.write("_info\tdc.b\t'Created By Mark Stronks, Stronkie Soft',10\n\tdc.b\t%s,0\n" % asm_str(info))
        f.write("datname\tdc.b\t'TimeArcade.dat',0\n")
    data, top, loaded, nrel = link(DEMO_GAME if demo else os.path.join(B, 'TimeArcade.game'))
    open(os.path.join(out, 'TimeArcade.dat'), 'wb').write(data)
    subprocess.check_call(['vasmm68k_mot', '-quiet', '-m68000', '-Fbin', '-I', out, '-o', os.path.join(out, 'TimeArcade.slave.bin'),
                           os.path.join(ROOT, 'src', 'whdload.s')], stdout=subprocess.DEVNULL)
    raw = open(os.path.join(out, 'TimeArcade.slave.bin'), 'rb').read()
    raw += bytes((-len(raw)) % 4)
    # one code hunk, no relocations (the slave is position independent)
    slave = struct.pack('>IIIIII', 0x3f3, 0, 1, 0, 0, len(raw) // 4) + struct.pack('>II', 0x3e9, len(raw) // 4) + raw + struct.pack('>I', 0x3f2)
    open(os.path.join(out, 'TimeArcade.slave'), 'wb').write(slave)
    readme = open(os.path.join(ROOT, 'ReadMe_Demo.txt' if demo else 'ReadMe.txt'), 'rb').read().replace(b'\r\n', b'\n')
    whd_txt = open(os.path.join(ROOT, 'ReadMe_WHDLoad_Demo.txt' if demo else 'ReadMe_WHDLoad.txt'), 'rb').read().replace(b'\r\n', b'\n')
    icon = MD.diskobject(4, MD.icon_image(), stack=10240, default_tool='WHDLoad',
                         tooltypes=['SLAVE=' + slave_name, 'PRELOAD', 'NOWRITECACHE'])
    drawer = MD.diskobject(2, MD.drawer_image())
    files = [(slave_name, slave), ('TimeArcade.dat', data), (drawer_name + '.info', icon),
             ('ReadMe.txt', readme), ('ReadMe_WHDLoad.txt', whd_txt)]
    files += [('Era%d.pic' % i, open(os.path.join(B, 'gen', 'Era%d.pic' % i), 'rb').read()) for i in range(1, 4 if demo else 11)]
    import make_disk
    files.append(('TimeArcade.sav', make_disk.default_save()))
    for n, b in files: open(os.path.join(out, n), 'wb').write(b)
    entries = [(drawer_name, None)] + [(drawer_name + '/' + n, b) for n, b in files] + [(drawer_name + '.info', drawer)]
    lha = os.path.join(B, 'StronkiesTimeArcade_V%s%s_WHDLoad.lha' % (VER, '_DEMO' if demo else ''))
    write_lha(lha, entries)
    with zipfile.ZipFile(lha[:-4] + '.zip', 'w', zipfile.ZIP_DEFLATED) as z:   # for people without LhA
        for path, b in entries:
            if b is not None: z.writestr(path, b)
    assert top[1] <= 0x20000 and top[0] <= 0x100000 - 0x2000, 'the game does not fit the WHDLoad memory'
    print('TimeArcade.dat: chip %d (load %d), fast %d (load %d), %d relocations; slave %d bytes; %s' %
          (top[0], loaded[0], top[1], loaded[1], nrel, len(slave), os.path.basename(lha)))

if __name__ == '__main__':
    main()
