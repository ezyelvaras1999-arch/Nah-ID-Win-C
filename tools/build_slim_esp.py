#!/usr/bin/env python3
"""NahIDWin 0.50.2 - gera o NahIDWin.esp LIMPO (sem os scripts/feiticos zzz do Inpa) a partir do ESP fundido antigo.

USO (privado):  python3 tools/build_slim_esp.py <NahIDWin_antigo.esp> <NahIDWin_novo.esp> [lista_assets.txt]

  * mantem TODAS as sobreposicoes (GMST, IDLE, CSTY, IPCT, IPDS...) e os registos proprios do NahIDWin;
  * dos registos do antigo Inpa so ficam os que o codigo usa (sons, faiscas, globais) e o que eles referenciam (fecho transitivo);
  * apaga todo o VMAD que aponte para scripts zzz; renomeia os EDID zzz*/MOD* para NahIDWin_*;
  * os FormIDs NAO mudam (a DLL e o Papyrus usam-nos), por isso nada do codigo precisa de mudar;
  * sons de parry passam a usar os wav do Parry for All; as faiscas usam os nifs do Parry for All.
  * 0.50.2: o CONJUNTO INPA (sons e faiscas originais, sem scripts) fica como copias com FormIDs novos (0x7F00xx / 0x7F01xx), para o estilo
    'Inpa Sekiro' do menu; os feiticos do simbolo Perilous passam a durar 2 s (antes 30 s: o simbolo ficava preso).
"""
import struct, sys, zlib, re

SRC, DST = sys.argv[1], sys.argv[2]
ASSETS = sys.argv[3] if len(sys.argv) > 3 else None
d = open(SRC, 'rb').read()
OWN = 4

class Rec:
    __slots__ = ('type', 'flags', 'fid', 'rest', 'body')

def parse():
    tes4 = None; groups = []   # groups: [label, hdr_tail(8), [Rec]]
    i = 0
    while i < len(d):
        t = d[i:i+4]
        if t == b'GRUP':
            sz = struct.unpack('<I', d[i+4:i+8])[0]
            label = d[i+8:i+12]; gtype = struct.unpack('<I', d[i+12:i+16])[0]
            assert gtype == 0, 'grupo aninhado inesperado'
            recs = []; j = i + 24
            while j < i + sz:
                assert d[j:j+4] != b'GRUP', 'subgrupo inesperado'
                recs.append(rd(j)); j += 24 + struct.unpack('<I', d[j+4:j+8])[0]
            groups.append([label, d[i+16:i+24], recs])
            i += sz
        else:
            r = rd(i); i += 24 + struct.unpack('<I', d[i+4:i+8])[0]
            if r.type == b'TES4': tes4 = r
    return tes4, groups

def rd(j):
    sz, fl, fid = struct.unpack('<III', d[j+4:j+16])
    r = Rec(); r.type = d[j:j+4]; r.flags = fl; r.fid = fid; r.rest = d[j+16:j+24]
    body = d[j+24:j+24+sz]
    if fl & 0x40000: body = zlib.decompress(body[4:]); r.flags = fl & ~0x40000
    r.body = body
    return r

def subs(body):
    out = []; j = 0; ext = None
    while j + 6 <= len(body):
        s = body[j:j+4]; l = struct.unpack('<H', body[j+4:j+6])[0]
        if s == b'XXXX': ext = struct.unpack('<I', body[j+6:j+10])[0]; j += 10; continue
        if ext is not None: l = ext; ext = None
        out.append([s, body[j+6:j+6+l]]); j += 6 + l
    return out

def pack(sl):
    o = b''
    for s, b in sl:
        if len(b) > 0xFFFF: o += b'XXXX' + struct.pack('<HI', 4, len(b)) + s + struct.pack('<H', 0) + b
        else: o += s + struct.pack('<H', len(b)) + b
    return o

def edid(r):
    for s, b in subs(r.body):
        if s == b'EDID': return b.split(b'\0')[0].decode('latin1')
    return ''

tes4, groups = parse()
allrecs = [r for g in groups for r in g[2]]

# ---- 0.50.2: conjunto Inpa (copias INTACTAS, antes de qualquer alteracao) com FormIDs novos. A DLL usa estes IDs (tabela INPA_* em NahIDWin.cpp).
INPA_CLONE = {
 # SNDR (som por evento do Inpa)
 0x12D0: 0x7F0001, 0x1D9D: 0x7F0002, 0x6E75: 0x7F0003, 0x7EA1: 0x7F0004, 0x3BC252: 0x7F0005, 0x56A773: 0x7F0006, 0x8947D1: 0x7F0007,
 0xE7415D: 0x7F0008, 0xE7415E: 0x7F0009, 0xF43A76: 0x7F000A, 0xF43A78: 0x7F000B, 0xFBD282: 0x7F000C, 0xFE5A85: 0x7F000D, 0xFE5A87: 0x7F000E,
 # EXPL (faiscas do Inpa)
 0xF39875: 0x7F0101, 0x579A83: 0x7F0102, 0x579A85: 0x7F0103, 0x579A81: 0x7F0104, 0xEABC64: 0x7F0105,
 0xF25473: 0x7F0106, 0x579A84: 0x7F0107, 0x579A86: 0x7F0108, 0x579A82: 0x7F0109,
}
_used = {r.fid & 0xFFFFFF for r in allrecs if r.fid >> 24 == OWN}
assert not (set(INPA_CLONE.values()) & _used), 'FormID novo ja existe'
_cl = 0
for g in groups:
    for r in list(g[2]):
        if r.fid >> 24 == OWN and (r.fid & 0xFFFFFF) in INPA_CLONE and r.type in (b'SNDR', b'EXPL'):
            c = Rec(); c.type = r.type; c.flags = r.flags; c.fid = (OWN << 24) | INPA_CLONE[r.fid & 0xFFFFFF]; c.rest = r.rest
            sl = subs(r.body)
            for x in sl:
                if x[0] == b'EDID':
                    e = x[1].split(b'\0')[0].decode('latin1')
                    for a in ('zzzSekiro_', 'zzzsekiro_', 'zzz_MOD', 'zzz'):
                        if e.startswith(a): e = e[len(a):]; break
                    x[1] = ('NahIDWin_Inpa_' + e).encode('latin1') + b'\0'
            c.body = pack(sl); g[2].append(c); _cl += 1
assert _cl == len(INPA_CLONE), 'faltam registos Inpa para clonar: %d de %d' % (_cl, len(INPA_CLONE))
allrecs = [r for g in groups for r in g[2]]
own = {r.fid: r for r in allrecs if r.fid >> 24 == OWN}
low = lambda f: f & 0xFFFFFF

ROOT_LOCAL = {
 0x11AADE, 0x486A5E,                                   # GLOB: killmove, recoil_dontdothat
 0x12D0, 0x1D9D, 0x2306, 0x6E75, 0x7EA1, 0xE7415D, 0xE7415E, 0xF43A76, 0xF43A78, 0xFBD282, 0xFE5A85, 0xFE5A87,  # SNDR
 0x2307, 0x6E76, 0x8406, 0x12D2, 0x1D9E, 0xE7415F, 0xE74160, 0xF48B79, 0xFA8E80, 0xFBD281, 0xFE5A86, 0xFE5A88,  # SOUN
 0xF39874, 0x14D503, 0x579A83,                          # EXPL (faiscas)
  0x804,                                                # QUST ponte (o menu MCM antigo precisa do ESP de reserva)
}
keep = set()
for f, r in own.items():
    e = edid(r)
    if e.startswith('NahIDWin_') or low(f) in ROOT_LOCAL or r.type == b'GMST':
        keep.add(f)
keep |= {r.fid for r in allrecs if r.fid >> 24 != OWN}

def refs(body):
    out = set()
    for k in range(0, len(body) - 3):
        v = struct.unpack_from('<I', body, k)[0]
        if v >> 24 == OWN and v in own: out.add(v)
    return out

todo = list(keep)
byfid = {r.fid: r for r in allrecs}
why = {}
while todo:
    f = todo.pop()
    for v in refs(byfid[f].body):
        if v not in keep:
            keep.add(v); todo.append(v); why[v] = f

# VMAD com scripts zzz: removido
stripped = 0
for f in keep:
    r = byfid[f]
    sl = subs(r.body); ch = False
    for s in list(sl):
        if s[0] == b'VMAD' and re.search(rb'zzz', s[1], re.I):
            sl.remove(s); ch = True; stripped += 1
    if ch: r.body = pack(sl)

# EDID
used = set(); ren = 0
def newname(e):
    n = e
    for a, b in (('zzzSekiro_', 'NahIDWin_'), ('zzzsekiro_', 'NahIDWin_'), ('zzzSekiero_', 'NahIDWin_'), ('zzz_MOD', 'NahIDWin_'), ('zzzMOD_', 'NahIDWin_'), ('zzz', 'NahIDWin_')):
        if n.startswith(a): n = b + n[len(a):]; break
    if n.startswith('sekiro_'): n = 'NahIDWin_' + n[7:]
    return n
names = {}
for f in sorted(keep):
    r = byfid[f]
    if f >> 24 != OWN: continue
    e = edid(r); n = newname(e)
    k = 2
    while n in used and n != e: n = newname(e) + '_%d' % k; k += 1
    used.add(n)
    if n != e:
        sl = subs(r.body)
        for s in sl:
            if s[0] == b'EDID': s[1] = n.encode('latin1') + b'\0'
            if s[0] == b'FULL' and s[1].startswith(b'zzz'): s[1] = newname(s[1][:-1].decode('latin1')).encode('latin1') + b'\0'
        r.body = pack(sl); ren += 1

# sons: wav do Parry for All
PFA = 'data\\Sound\\fx\\ParryAll\\'
SND = {
 0x1D9D: ['ParryNormal1', 'parrynormal2', 'parrynormal3'],
 0xE7415E: ['ParryNormalShield1', 'ParryNormalShield2', 'ParryNormalShield3'],
 0xF43A76: ['ParryNormal1', 'parrynormal2', 'parrynormal3'],
 0xFBD282: ['ParryNormal1', 'parrynormal2', 'parrynormal3'],
 0xFE5A87: ['ParryNormal1', 'parrynormal2', 'parrynormal3'],
 0x12D0: ['ParryPerfect1', 'ParryPerfect2'], 0xE7415D: ['ParryPerfect1', 'ParryPerfect2'],
 0xF43A78: ['ParryPerfect1', 'ParryPerfect2'], 0xFE5A85: ['ParryPerfect1', 'ParryPerfect2'],
}
for f in keep:
    r = byfid[f]
    if r.type == b'SNDR' and low(f) in SND:
        sl = [s for s in subs(r.body) if s[0] != b'ANAM']
        k = [i for i, s in enumerate(sl) if s[0] == b'GNAM']
        pos = (k[0] + 1) if k else len(sl)
        new = [[b'ANAM', (PFA + n + '.wav').encode() + b'\0'] for n in SND[low(f)]]
        sl[pos:pos] = new
        r.body = pack(sl)
# faiscas: nifs do Parry for All
EXPL = {0x14D503: 'ParryFX\\sparks.nif', 0x579A83: 'ParryFX\\sparks.nif', 0xF39874: 'ParryFX\\sparksflarerings.nif'}
for f in keep:
    r = byfid[f]
    if r.type == b'EXPL' and low(f) in EXPL:
        sl = subs(r.body)
        for s in sl:
            if s[0] == b'MODL': s[1] = EXPL[low(f)].encode() + b'\0'
        sl = [s for s in sl if s[0] != b'MODT']
        r.body = pack(sl)

# 0.50.2: simbolo/brilho do Perilous duravam 30 s (ficavam presos na cabeca do NPC): agora 2 s (a janela do aviso e 1,3 s)
for f in keep:
    r = byfid[f]
    if r.type == b'SPEL' and low(f) in (0x841, 0x843):
        sl = subs(r.body)
        for x in sl:
            if x[0] == b'EFIT':
                mag, area, dur = struct.unpack('<fII', x[1][:12]); x[1] = struct.pack('<fII', mag, area, 2) + x[1][12:]
        r.body = pack(sl)

# escrever
out_groups = []
for label, tail, recs in groups:
    kept = [r for r in recs if r.fid in keep]
    if kept: out_groups.append((label, tail, kept))
nrec = sum(len(g[2]) for g in out_groups)
def wrec(r):
    return r.type + struct.pack('<III', len(r.body), r.flags, r.fid) + r.rest + r.body
buf = b''
for label, tail, recs in out_groups:
    inner = b''.join(wrec(r) for r in recs)
    buf += b'GRUP' + struct.pack('<I', 24 + len(inner)) + label + struct.pack('<I', 0) + tail + inner
# TES4
sl = subs(tes4.body)
for s in sl:
    if s[0] == b'HEDR':
        ver, cnt, nxt = struct.unpack('<fII', s[1]); s[1] = struct.pack('<fII', ver, nrec + len(out_groups), nxt)
    if s[0] == b'SNAM': s[1] = b'NAH-I-D-WIN 0.50.2 - parry, postura, poise, Kocho. Sem scripts do Inpa.\0'
tes4.body = pack(sl)
open(DST, 'wb').write(wrec(tes4) + buf)

# relatorio
from collections import Counter
print('registos mantidos:', nrec, '(antes %d)' % len(allrecs), 'grupos:', len(out_groups))
print('proprios mantidos:', Counter(byfid[f].type.decode() for f in keep if f >> 24 == OWN))
print('VMAD zzz removidos:', stripped, ' EDID renomeados:', ren)
print('arrastados por fecho (nao raiz):', sorted('%08X<-%08X' % (k, v) for k, v in why.items())[:60])
if ASSETS:
    A = set()
    for f in keep:
        for m in re.finditer(rb'[\w\\/ .\-]+\.(nif|dds|wav|xwm|hkx)', byfid[f].body, re.I): A.add(m.group(0).decode('latin1'))
    open(ASSETS, 'w').write('\n'.join(sorted(A)) + '\n'); print('assets referenciados:', len(A))
