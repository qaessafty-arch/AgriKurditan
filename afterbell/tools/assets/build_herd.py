"""Builds Rojan's deer, goat and sheep (assets/rojan/herd).
  python3 build_herd.py shape KIND WORK       the fine mesh
  python3 build_herd.py dress KIND WORK OUT   skeleton, textures, KIND.glb
KIND is doe, stag, goat or sheep. Needs bpy, numpy, scipy, scikit-image and
Pillow. Everything is made here: no scan, no photograph, no outside model."""
import sys, os
import numpy as np
import herd_body as herd
from horse_body import sm
from herd_body import KINDS, LO, STEP


def axes(k):
    hi = (.46, 1.12, max(2.16, k['poll'][1] + .24))
    return [np.arange(l, h, STEP) for l, h in zip(LO, hi)]


def _slab(a):
    i, kind = a; ax = axes(KINDS[kind]); ax[0] = ax[0][i:i + 4]
    return herd.body(np.stack(np.meshgrid(*ax, indexing='ij'), -1), KINDS[kind])


def shape(kind, work):
    from skimage.measure import marching_cubes
    from multiprocessing import Pool
    n = len(axes(KINDS[kind])[0])
    with Pool(4) as pool: d = np.concatenate(pool.map(_slab, [(i, kind) for i in range(0, n, 4)], 1))
    # the limbs are strings of cones: even out their rings, not the face or the feet
    from scipy.ndimage import gaussian_filter
    k = KINDS[kind]; ax = axes(k); p = np.stack(np.meshgrid(*ax, indexing='ij'), -1); x, u, w = np.moveaxis(herd.to_head(p, k), -1, 0)
    keep = np.maximum(sm(-.02, .06, u), sm(.22, .16, p[..., 2]))
    ears = (u > -.18) & (x > .055) & ((w > .02) if k['ear'][2] > 0 else (x > .085) & (w > -.25)); keep = np.where(ears, 1, keep)
    if kind == 'goat': keep = np.where(p[..., 2] < 1.40, np.maximum(keep, sm(-.62, -.5, p[..., 1]) * .55), keep)
    full = np.concatenate([d[:0:-1], d]).astype(np.float32); keep = np.concatenate([keep[:0:-1], keep])
    full = full * keep + gaussian_filter(full, .9 if k.get('coat') == 'wool' else 1.8) * (1 - keep)
    if k.get('coat') != 'wool':
        neck = sm(.95, 1.2, p[..., 2]) * (sm(-.40, -.52, p[..., 1]) if k.get('coat') else 1) ; neck = np.concatenate([neck[:0:-1], neck]) * (1 - keep)
        full = full * (1 - neck) + gaussian_filter(full, 3.2) * neck
    v, f, _, _ = marching_cubes(full, 0, spacing=(STEP,) * 3); v += [-(len(d) - 1) * STEP, LO[1], LO[2]]
    # the body alone: no loose crumbs
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    c = connected_components(coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), shape=(len(v),) * 2))[1]
    keep = c == np.bincount(c).argmax(); idx = np.cumsum(keep) - 1; f = idx[f[keep[f[:, 0]]]]; v = v[keep]
    np.savez('%s/%s.npz' % (work, kind), v=v, f=f[:, ::-1]); print(kind, len(v), len(f))


def dress(kind, work, out):
    import herd_dress
    herd_dress.build(kind, work, out)


if __name__ == '__main__':
    os.makedirs(sys.argv[-1], exist_ok=True)
    globals()[sys.argv[1]](*sys.argv[2:])
