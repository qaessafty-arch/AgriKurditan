"""Builds Rojan's horse (assets/mounts/horse).
  python3 build_horse.py shape SCAN.gltf WORK      the fine mesh (about a minute)
  python3 build_horse.py dress SCAN.gltf WORK OUT  tack, hair, skeleton, textures
Needs the bpy module, numpy, scipy, scikit-image and Pillow. SCAN is Poly
Haven's "Horse Head" (CC0)."""
import sys, os
import numpy as np
import horse_body as hb
from horse_body import sm


def scan(path):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    ob = next(o for o in bpy.data.objects if o.type == 'MESH')
    me = ob.data; me.calc_loop_triangles()
    v = np.array([ob.matrix_world @ x.co for x in me.vertices]); t = np.array([x.vertices[:] for x in me.loop_triangles])
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    n = np.cross(b - a, c - a); ar = np.linalg.norm(n, axis=1); n /= ar[:, None] + 1e-12
    r = np.random.default_rng(3); k = r.choice(len(t), 500000, p=ar / ar.sum())
    u = r.random((len(k), 2)); u[u.sum(1) > 1] = 1 - u[u.sum(1) > 1]
    vn = np.zeros_like(v); 
    for i in range(3): np.add.at(vn, t[:, i], n * ar[:, None])
    # corners at one place share a normal, or the texture seams show
    key = np.round(v, 6); _, inv = np.unique(key, axis=0, return_inverse=True); s = np.zeros((inv.max() + 1, 3)); np.add.at(s, inv.ravel(), vn); vn = s[inv.ravel()]
    vn /= np.linalg.norm(vn, axis=1)[:, None] + 1e-12
    w = np.c_[1 - u.sum(1), u]
    p = (v[t[k]] * w[..., None]).sum(1); m = (vn[t[k]] * w[..., None]).sum(1); m /= np.linalg.norm(m, axis=1)[:, None]
    keep = p[:, 0] > -.004
    return p[keep], m[keep]


def grid():
    ax = [np.arange(l, h, hb.STEP) for l, h in zip(hb.LO, hb.HI)]
    return np.stack(np.meshgrid(*ax, indexing='ij'), -1)


def _slab(i):
    ax = [np.arange(l, h, hb.STEP) for l, h in zip(hb.LO, hb.HI)]; ax[0] = ax[0][i:i + 4]
    return hb.body(np.stack(np.meshgrid(*ax, indexing='ij'), -1))


def shape(path, work):
    from skimage.measure import marching_cubes
    from scipy.ndimage import gaussian_filter
    from multiprocessing import Pool
    p = grid()
    with Pool(4) as pool:
        d = np.concatenate(pool.map(_slab, range(0, len(p), 4)))
    y, z = p[..., 1], p[..., 2]
    # share of the scan: all of the head and upper neck, none past the shoulder
    along = (z - 1.42) * .72 - (y + .50) * .69
    share = sm(.02, .30, along)
    at = share > 0
    if not os.path.exists(work + '/head.npy'):
        pts, nrm = scan(path)
        np.save(work + '/head.npy', hb.head(p[at], pts, nrm).astype(np.float32))
    e = np.full(d.shape, 9.); e[at] = np.load(work + '/head.npy')
    d = np.where(at, d * (1 - share) + e * share, d)
    full = np.concatenate([d[:0:-1], d])
    # the scan's flat facets on the neck, and creases between muscles
    soft = gaussian_filter(full, 1.6)
    s = np.concatenate([along[:0:-1], along]); zz = np.concatenate([z[:0:-1], z])
    k = (1 - sm(.42, .52, s)) * sm(.30, .75, zz)
    full = full * (1 - k) + soft * k
    v, f, _, _ = marching_cubes(full, 0, spacing=(hb.STEP,) * 3)
    v += [-(len(d) - 1) * hb.STEP, hb.LO[1], hb.LO[2]]
    np.save(work + '/field.npy', full.astype(np.float32))
    np.savez(work + '/fine.npz', v=v, f=f[:, ::-1]); print('fine', len(v), len(f))


def dress(path, work, out):
    import horse_dress
    horse_dress.build(path, work, out)


if __name__ == '__main__':
    os.makedirs(sys.argv[-1], exist_ok=True)
    globals()[sys.argv[1]](*sys.argv[2:])
