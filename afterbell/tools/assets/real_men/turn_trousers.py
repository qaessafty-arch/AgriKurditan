"""Turns the four trouser legs of real_men.glb the right way out.

They were wound downwards from the waist by wound_cloth.bake, which takes
upwards for outwards: until 0.15.0zy every leg showed the inside of its far
half (B39). build_real_men.py now makes them right; this mended the file that
was already made. Their tangents are written out turned too, so the folds of
the normal map still stand up rather than in.

    python3 turn_trousers.py real_men.glb tangents.json
tangents.json: what Godot made of the parts before (name: {p, t})."""
import json, struct, sys
import numpy as np
f = open(sys.argv[1], 'rb').read(); size = struct.unpack('<I', f[12:16])[0]
g = json.loads(f[20:20 + size]); buf = bytearray(f[28 + size:]); was = json.load(open(sys.argv[2]))
def span(i): a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; return v['byteOffset'], a['count']
for m in g['meshes']:
    if m['name'] not in was: continue
    e = m['primitives'][0]; a = e['attributes']; assert 'TANGENT' not in a, 'already turned'
    o, n = span(a['POSITION']); p = np.frombuffer(bytes(buf[o:o + n * 12]), '<f4').reshape(-1, 3); q = np.array(was[m['name']]['p'], 'f4')
    same = np.array([((q - r) ** 2).sum(1).argmin() for r in p]); assert np.abs(q[same] - p).max() < 1e-4      # Godot puts the points in its own order
    o, n = span(a['NORMAL']); d = -np.frombuffer(bytes(buf[o:o + n * 12]), '<f4').reshape(-1, 3); buf[o:o + n * 12] = d.astype('<f4').tobytes()
    x = g['accessors'][a['NORMAL']]; x['min'], x['max'] = d.min(0).tolist(), d.max(0).tolist()
    o, k = span(e['indices']); t = np.frombuffer(bytes(buf[o:o + k * 4]), '<u4').reshape(-1, 3)[:, ::-1]; buf[o:o + k * 4] = np.ascontiguousarray(t).tobytes()
    t = -np.array(was[m['name']]['t'], '<f4').reshape(-1, 4)[same]; t[:, :3] /= np.maximum(np.linalg.norm(t[:, :3], axis=1, keepdims=True), 1e-9); t[:, 3] = np.sign(t[:, 3])
    buf += b'\0' * (-len(buf) % 4); g['bufferViews'].append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': t.nbytes, 'target': 34962}); buf += t.tobytes()
    g['accessors'].append({'bufferView': len(g['bufferViews']) - 1, 'componentType': 5126, 'count': n, 'type': 'VEC4'}); a['TANGENT'] = len(g['accessors']) - 1
buf += b'\0' * (-len(buf) % 4); g['buffers'][0]['byteLength'] = len(buf); j = json.dumps(g, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4)
open(sys.argv[1], 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(j) + len(buf)) + struct.pack('<I', len(j)) + b'JSON' + j + struct.pack('<I', len(buf)) + b'BIN\0' + bytes(buf))
