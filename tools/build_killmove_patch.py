#!/usr/bin/env python3
"""NahIDWin 0.50.0 - gera 'NahIDWin - Killmove Condition Patch.esp' a partir do patch antigo do Inpa.

USO:  python3 tools/build_killmove_patch.py <patch_antigo.esp> <patch_novo.esp>

  * troca o mestre 'Inpa Sekiro Combat.esp' por 'NahIDWin.esp' (o global killmove 0x0411AADE mantem o FormID);
  * a condicao 'HasMagicEffect(zzzSekiro_poisebreak_npc_mgef)' passa a 'GetActorValue(Variable09 = indice 76) >= 1' no alvo:
    a DLL liga essa marca no NPC enquanto ele esta em bleedout / postura quebrada (sem feiticos).
Cada IDLE do VioLens mantem as restantes condicoes tal como estavam."""
import struct, sys
src, dst = sys.argv[1], sys.argv[2]
d = open(src, 'rb').read()
sz = struct.unpack('<I', d[4:8])[0]
tes = d[24:24 + sz]
out = b''; j = 0
while j < len(tes):
    s = tes[j:j+4]; l = struct.unpack('<H', tes[j+4:j+6])[0]; b = tes[j+6:j+6+l]; j += 6 + l
    if s == b'MAST' and b.startswith(b'Inpa Sekiro Combat.esp'): b = b'NahIDWin.esp\0'
    if s == b'CNAM': b = b'NahIDWin\0'
    out += s + struct.pack('<H', len(b)) + b
old = bytes.fromhex('010000000000803fd6000000f63a2004000000000100000000000000ffffffff')
# CTDA: tipo(1)+pad(3), valor(4), funcao(2)+pad(2), param1(4), param2(4), runOn(4), ref(4), extra(4)
new = bytes([0x60, 0, 0, 0]) + struct.pack('<f', 1.0) + struct.pack('<HH', 14, 0) + struct.pack('<I', 76) + struct.pack('<I', 0) + struct.pack('<I', 1) + struct.pack('<I', 0) + b'\xff\xff\xff\xff'
assert len(old) == 32 and len(new) == 32
rest = d[24 + sz:]
n = rest.count(old)
assert n == 4, n
rest = rest.replace(old, new)
open(dst, 'wb').write(d[:4] + struct.pack('<I', len(out)) + d[8:24] + out + rest)
print('ok: %d condicoes trocadas' % n)
