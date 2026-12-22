#!/usr/bin/env python3
"""Funde o ESP do Inpa Sekiro Combat LE com os registos proprios do NahIDWin num unico NahIDWin.esp.

USO (uso privado - o ESP/assets do Inpa NAO vao para o repositorio publico):
    python3 tools/merge_inpa.py <inpa_le.esp> <pasta_saida_Data>

O que faz:
  * remove o mestre VioLens.esp (renumera o indice proprio 5 -> 4) e descarta os 10 registos do VioLens
    (execucoes/killmove) e as 2 sobreposicoes de IDLE que apontavam para eles;
  * acrescenta os nossos MGEF/SPEL/QUST (staggers + ponte + MCM; FormIDs 0x800..0x805);
  * poe os globais de poise/postura do Inpa a 0 (quem gere Poise/Postura e o NahIDWin);
  * escreve NahIDWin.seq com todas as quests "Start Game Enabled" (v0.31.0: sem NahIDWin_DISTR.ini; o SPID ja nao e preciso).
"""
import os, re, struct, sys

SRC, OUT = sys.argv[1], sys.argv[2]
d = open(SRC, 'rb').read()
HERE = os.path.dirname(os.path.abspath(__file__))

# ---------- registos proprios (reutiliza make_esp.py com indice 4) ----------
mk = open(os.path.join(HERE, 'make_esp.py')).read().split('n_records =')[0]
mk = mk.replace('OWN = 0x01000000', 'OWN = 0x04000000')
mk = re.sub(r"EXPL_PARRY = .*?\n(?=\n|n_records)", '', mk, flags=re.S) if False else mk
ns = {'__file__': os.path.join(HERE, 'make_esp.py')}
exec(compile(mk, 'make_esp', 'exec'), ns)
OWN_MGEF, OWN_SPELS, OWN_QUSTS = ns['mgef'], ns['spels'], [ns['qust']]    # o menu e o nosso NahIDWinMCM (substitui o do Inpa)

# ---------- ler o ESP do Inpa ----------
tes4_sz = struct.unpack('<I', d[4:8])[0]
tes4_flags = struct.unpack('<I', d[8:12])[0]
tes4_body = d[24:24 + tes4_sz]
off = 24 + tes4_sz
groups = []          # (label, [registos em bytes])
while off < len(d):
    assert d[off:off + 4] == b'GRUP'
    sz = struct.unpack('<I', d[off + 4:off + 8])[0]
    label = d[off + 8:off + 12]
    p, rl = off + 24, []
    while p < off + sz:
        assert d[p:p + 4] != b'GRUP', 'grupo aninhado inesperado'
        rs = struct.unpack('<I', d[p + 4:p + 8])[0]
        assert not (struct.unpack('<I', d[p + 8:p + 12])[0] & 0x40000), 'registo comprimido inesperado'
        rl.append(d[p:p + 24 + rs]); p += 24 + rs
    groups.append((label, rl)); off += sz

def fid_of(r): return struct.unpack('<I', r[12:16])[0]
def subrecs(r):
    body, o, out = r[24:], 0, []
    while o < len(body):
        t = body[o:o + 4]; l = struct.unpack('<H', body[o + 4:o + 6])[0]; out.append((t, body[o + 6:o + 6 + l])); o += 6 + l
    return out

# ---------- remover o VioLens (indice 4) ----------
vl = {fid_of(r) for _, rl in groups for r in rl if fid_of(r) >> 24 == 4}
def refs_vl(r):
    for t, v in subrecs(r):
        for i in range(len(v) - 3):
            if struct.unpack('<I', v[i:i + 4])[0] in vl: return True
    return False
drop = set()
for _, rl in groups:
    for r in rl:
        if fid_of(r) in vl or refs_vl(r): drop.add(fid_of(r))
print('registos removidos (VioLens + dependentes):', len(drop), ['%08X' % x for x in sorted(drop)])
groups = [(l, [r for r in rl if fid_of(r) not in drop]) for l, rl in groups]

# ---------- renumerar indice proprio 5 -> 4 ----------
own = {fid_of(r) for _, rl in groups for r in rl if fid_of(r) >> 24 == 5}
def renum(v):
    b = bytearray(v)
    for i in range(len(b) - 3):
        x = struct.unpack_from('<I', b, i)[0]
        if x in own: struct.pack_into('<I', b, i, (x & 0xFFFFFF) | 0x04000000)
    return bytes(b)
def fix(r):
    fid = fid_of(r)
    if fid in own: fid = (fid & 0xFFFFFF) | 0x04000000
    body = b''.join(t + struct.pack('<H', len(v)) + renum(v) for t, v in subrecs(r))
    assert len(body) == len(r) - 24
    return r[:12] + struct.pack('<I', fid) + r[16:24] + body
groups = [(l, [fix(r) for r in rl]) for l, rl in groups]

# aviso: referencias a 05xxxxxx que nao sao registos nossos (nao deviam existir)
stale = 0
for _, rl in groups:
    for r in rl:
        for t, v in subrecs(r):
            if t in (b'EDID', b'MODL', b'FULL', b'DESC', b'MODT', b'FNAM'): continue
            for i in range(0, len(v) - 3, 4):
                if v[i + 3] == 5 and struct.unpack('<I', v[i:i + 4])[0] >> 24 == 5: stale += 1
print('referencias 05xxxxxx por converter (esperado 0):', stale)

# ---------- menu unico: a quest do menu passa a usar o nosso NahIDWinMCM (nao herda do Inpa; usa as mesmas propriedades) ----------
OLD = b'\x12\x00Inpa Sekiro Combat'
NEWNAME = b'NAH-I-D-WIN'
def menu_quest(r):
    if fid_of(r) != 0x041D0F75: return r
    body = b''
    for t, v in subrecs(r):
        if t == b'VMAD':
            assert v.count(OLD) == 1
            v = v.replace(OLD, struct.pack('<H', len(NEWNAME)) + NEWNAME)
            n = struct.unpack('<H', v[6:8])[0]
            assert v[8:8 + n] == b'zzzSekiro_MCM', v[8:8 + n]
            nm = b'NahIDWinMCM'
            v = v[:6] + struct.pack('<H', len(nm)) + nm + v[8 + n:]
        body += t + struct.pack('<H', len(v)) + v
    print('  quest do menu: script NahIDWinMCM (menu proprio, mesmas propriedades), ModName', NEWNAME.decode())
    return r[:4] + struct.pack('<I', len(body)) + r[8:24] + body
groups = [(l, [menu_quest(r) for r in rl] if l == b'QUST' else rl) for l, rl in groups]

# ---------- sem cloak: o feitico-capa fica vazio (os feiticos de NPC sao dados pelo NahIDWin a quem entra em combate) ----------
def empty_cloak(r):
    if fid_of(r) != 0x041F47E3: return r
    body = b''.join(t + struct.pack('<H', len(v)) + v for t, v in subrecs(r) if t not in (b'EFID', b'EFIT', b'CTDA', b'CIS1', b'CIS2'))
    print('  cloak neutralizado (feitico sem efeitos)')
    return r[:4] + struct.pack('<I', len(body)) + r[8:24] + body
groups = [(l, [empty_cloak(r) for r in rl] if l == b'SPEL' else rl) for l, rl in groups]

# ---------- mensagem de arranque: "Inpa Sekiro Combat - Running .." passa a ter o nome do nosso mod ----------
def rename_msg(r):
    if fid_of(r) >> 24 != 4: return r
    subs = subrecs(r)
    if not any(t == b'DESC' and b'Inpa Sekiro Combat - Running' in v for t, v in subs): return r
    body = b''
    for t, v in subs:
        if t == b'DESC':
            v = b"<font color='#d48f35'>NAH-I-D-WIN - Running ..</font>\x00"
        body += t + struct.pack('<H', len(v)) + v
    print('  mensagem de arranque renomeada: NAH-I-D-WIN - Running ..')
    return r[:4] + struct.pack('<I', len(body)) + r[8:24] + body
groups = [(l, [rename_msg(r) for r in rl] if l == b'MESG' else rl) for l, rl in groups]

# ---------- globais por omissao ----------
SETS = {b'zzzSekiro_resurrection': 0.0, b'zzzSekiro_poisesystem': 0.0, b'zzzSekiro_posture_dmg_mult': 0.0, b'zzzSekiro_posture_dmg_mult_player': 0.0}
def setglob(r):
    s = subrecs(r)
    e = [v for t, v in s if t == b'EDID'][0].rstrip(b'\0')
    if e not in SETS: return r
    body = b''.join(t + struct.pack('<H', len(v)) + (struct.pack('<f', SETS[e]) if t == b'FLTV' else v) for t, v in s)
    print('  global %s -> %s' % (e.decode(), SETS[e]))
    return r[:4] + struct.pack('<I', len(body)) + r[8:24] + body
groups = [(l, [setglob(r) for r in rl] if l == b'GLOB' else rl) for l, rl in groups]

# ---------- brilho e simbolo da furia dos NPCs (reaproveitam a luz e o desenho "peril" do Inpa, sem o script de ataque perigoso) ----------
KANJI = 0x040D8DB8
kd = None
for l, rl in groups:
    for r in rl:
        if fid_of(r) == KANJI:
            kd = [v for t, v in subrecs(r) if t == b'DATA'][0]
assert kd and len(kd) == 152
def fxmgef(fid, edid, name, keep_light, keep_art):
    w = list(struct.unpack('<38I', kd))
    if not keep_light: w[6] = 0
    if not keep_art: w[24] = 0
    return ns['rec']('MGEF', fid, [ns['sub']('EDID', ns['z'](edid)), ns['sub']('FULL', ns['z'](name)), ns['sub']('DATA', struct.pack('<38I', *w)), ns['sub']('DNAM', b'\x00')])
def fxspell(fid, edid, name, mgef):
    spit = struct.pack('<IIIfIIffI', 0, 0, 0, 0.0, 1, 1, 0.0, 0.0, 0)
    return ns['rec']('SPEL', fid, [ns['sub']('EDID', ns['z'](edid)), ns['sub']('OBND', b'\x00' * 12), ns['sub']('FULL', ns['z'](name)),
        ns['sub']('ETYP', struct.pack('<I', 0x00013F44)), ns['sub']('DESC', b'\x00'), ns['sub']('SPIT', spit),
        ns['sub']('EFID', struct.pack('<I', mgef)), ns['sub']('EFIT', struct.pack('<fII', 0.0, 0, 30))])
used = {fid_of(r) for _, rl in groups for r in rl}
for f in (0x04000840, 0x04000841, 0x04000842, 0x04000843): assert f not in used, hex(f)
OWN_MGEF = [OWN_MGEF, fxmgef(0x04000840, 'NahIDWin_RageGlow_mgef', 'NahIDWin rage glow', True, False),
            fxmgef(0x04000842, 'NahIDWin_RageSymbol_mgef', 'NahIDWin rage symbol', False, True)]
OWN_SPELS = OWN_SPELS + [fxspell(0x04000841, 'NahIDWin_RageGlow', 'NahIDWin rage glow', 0x04000840),
                         fxspell(0x04000843, 'NahIDWin_RageSymbol', 'NahIDWin rage symbol', 0x04000842)]
print('  efeitos da furia: brilho 0x841, simbolo 0x843')

# ---------- juntar os nossos registos ----------
add = {b'MGEF': OWN_MGEF, b'SPEL': OWN_SPELS, b'QUST': OWN_QUSTS}
groups = [(l, rl + add.get(l, [])) for l, rl in groups]

# quests Start Game Enabled
quests = []
for l, rl in groups:
    if l == b'QUST':
        for r in rl:
            dn = [v for t, v in subrecs(r) if t == b'DNAM']
            if dn and struct.unpack('<H', dn[0][:2])[0] & 1: quests.append(fid_of(r))
print('quests start-game-enabled:', ['%08X' % q for q in quests])

# ---------- cabecalho ----------
def sub(t, v=b''): return t + struct.pack('<H', len(v)) + v
hedr = [v for t, v in subrecs(d[:24 + tes4_sz]) if t == b'HEDR'][0]
nrec = sum(len(rl) for _, rl in groups) + len(groups)
maxid = max(fid_of(r) & 0xFFFFFF for _, rl in groups for r in rl if fid_of(r) >> 24 == 4)
tes4_new = (sub(b'HEDR', struct.pack('<fII', 1.7, nrec, maxid + 1)) + sub(b'CNAM', b'NahIDWin\0') +
            sub(b'SNAM', b'NahIDWin: Poise/Postura + Inpa Sekiro Combat (fundido)\0'))
for m in (b'Skyrim.esm', b'Update.esm', b'Dawnguard.esm', b'Dragonborn.esm'):
    tes4_new += sub(b'MAST', m + b'\0') + sub(b'DATA', b'\0' * 8)
tes4_new += sub(b'INTV', struct.pack('<I', 1))
tes4 = d[:4] + struct.pack('<I', len(tes4_new)) + struct.pack('<I', tes4_flags) + d[12:24] + tes4_new

out = tes4
for l, rl in groups:
    body = b''.join(rl)
    out += b'GRUP' + struct.pack('<I', len(body) + 24) + l + struct.pack('<I', 0) + struct.pack('<HH', 0, 0) + struct.pack('<HH', 0, 0) + body

os.makedirs(os.path.join(OUT, 'SEQ'), exist_ok=True)
open(os.path.join(OUT, 'NahIDWin.esp'), 'wb').write(out)
open(os.path.join(OUT, 'SEQ', 'NahIDWin.seq'), 'wb').write(b''.join(struct.pack('<I', q) for q in sorted(quests)))
# v0.31.0: o NahIDWin_DISTR.ini (SPID) JA NAO e escrito: o perk de bloqueio dos NPCs (0x00E92761) e dado pelo script do mod, so a quem combate e so com o mod ligado.
# Se o teu pacote privado ainda tem um NahIDWin_DISTR.ini antigo, APAGA-O (senao o perk volta a ficar em todos os NPCs mesmo com o mod desligado).
print('NahIDWin.esp: %d bytes, %d registos, %d grupos' % (len(out), nrec - len(groups), len(groups)))
