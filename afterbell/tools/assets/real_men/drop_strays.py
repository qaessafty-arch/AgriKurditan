"""Takes the scraps of bare foot out of real_men.glb: the source's picture of the
hands and of the coat's cloth also colours a few faces under the boots, and
build_real_men.py took them along (it leaves them out now). Only the list of
faces gets shorter; nothing else in the file changes.
    python3 -I drop_strays.py real_men.glb
"""
import json, struct, sys
import numpy as np

LOW = .3        # m: no hand or coat is this near the ground in the pose they are kept in
f = bytearray(open(sys.argv[1], 'rb').read()); n = struct.unpack('<I', f[12:16])[0]; g = json.loads(f[20:20 + n]); at = 28 + n
for node in g['nodes']:
    if node.get('name') not in ('Hands', 'Coat') or 'mesh' not in node: continue
    p = g['meshes'][node['mesh']]['primitives'][0]; pa, ia = g['accessors'][p['attributes']['POSITION']], g['accessors'][p['indices']]
    where = lambda a: at + g['bufferViews'][a['bufferView']].get('byteOffset', 0) + a.get('byteOffset', 0)
    v = np.frombuffer(f, '<f4', pa['count'] * 3, where(pa)).reshape(-1, 3); t = np.frombuffer(f, '<u4', ia['count'], where(ia)).reshape(-1, 3).copy()
    keep = t[(v[t][:, :, 1] > LOW).any(1)]; print(node['name'], len(t), '->', len(keep), 'faces')
    f[where(ia):where(ia) + keep.nbytes] = keep.tobytes(); ia['count'] = int(keep.size); g['bufferViews'][ia['bufferView']]['byteLength'] = keep.nbytes
j = json.dumps(g, separators=(',', ':')).encode(); assert len(j) <= n; j += b' ' * (n - len(j)); f[20:20 + n] = j
open(sys.argv[1], 'wb').write(f)
