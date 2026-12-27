"""Wound and gathered cloth for build_real_men.py: the sash and the trousers. Each is worked out finely (folds of a cloth wound round and round,
each turn lying over the last), then given to a coarse shape as a normal map."""
import numpy as np
TAU = 2 * np.pi


def smooth(n, k, seed):
    """A soft random loop of n samples with about k swells."""
    r = np.random.default_rng(seed); f = np.arange(1, k + 1); u = np.arange(n) / n
    v = sum(np.sin(TAU * (i * u + r.random())) * r.normal() / np.sqrt(i) for i in f); return v / (np.abs(v).max() + 1e-9)


def wound(nu, nv, length, turns, width, tilt, pleat, seed):
    """Height of the cloth (0..1), which turn is on top, and cloth coordinates, over
    (v along the height, u round)."""
    u = np.arange(nu) / nu; s = (np.arange(nv) / (nv - 1) * length)[:, None]
    best = np.full((nv, nu), -9.); top = np.zeros((nv, nu), int); across = np.zeros((nv, nu)); r = np.random.default_rng(seed)
    order = list(range(len(turns)))
    for o, i in enumerate(order):
        c = turns[i] + tilt[i] * np.sin(TAU * u + r.random() * TAU) + .12 * width * smooth(nu, 4, seed * 31 + i)
        w = width * (1 + .18 * smooth(nu, 3, seed * 17 + i))
        x = (s - c) / w                                         # -1..1 over the turn
        body = np.sqrt(np.clip(1 - np.abs(x) ** 2.6, 0, 1))
        k = pleat[i % len(pleat)]
        bend = .35 * smooth(nu, 5, seed * 7 + i) + .12 * smooth(nu, 14, seed * 5 + i)
        t = (x * .5 + .5) * k + bend * k * .25 + .5 * smooth(nu, 3, seed * 3 + i)
        ridge = 1 - np.abs(((t % 1) * 2 - 1)) ** 1.5            # pleats: round backs, sharp valleys
        deep = .55 + .45 * smooth(nu, 7, seed * 13 + i)
        h = body * (.62 + .3 * ridge * deep) + .07 * o / len(order)
        h = np.where(np.abs(x) < 1, h, -1)
        m = h > best; best = np.where(m, h, best); top = np.where(m, i, top); across = np.where(m, x * w, across)
    return np.clip(best, 0, None), top, across


def blur(a, ru, rv):
    """Soft copy; wraps round in u."""
    for _ in range(2):
        if ru:
            k = np.ones(2 * ru + 1) / (2 * ru + 1); p = np.concatenate([a[:, -ru:], a, a[:, :ru]], 1); a = np.apply_along_axis(lambda r: np.convolve(r, k, 'valid'), 1, p)
        if rv:
            k = np.ones(2 * rv + 1) / (2 * rv + 1); p = np.pad(a, ((rv, rv), (0, 0)), 'edge'); a = np.apply_along_axis(lambda r: np.convolve(r, k, 'valid'), 0, p)
    return a


def normals(P, wrap=True):
    du = np.roll(P, -1, 1) - np.roll(P, 1, 1) if wrap else np.gradient(P, axis=1); dv = np.gradient(P, axis=0)
    n = np.cross(du, dv); return n / (np.linalg.norm(n, axis=-1, keepdims=True) + 1e-12), du / (np.linalg.norm(du, axis=-1, keepdims=True) + 1e-12)


def bake(place, H, soft, cols, rows):
    """place(u, v, h) -> points. A coarse grid with the soft height and a normal
    map holding the rest. Returns (vertices, uv, triangles, normal map, shade)."""
    nv, nu = H.shape; U, V = np.meshgrid(np.arange(nu) / nu, np.arange(nv) / (nv - 1))
    hi = place(U, V, H); lowH = blur(H, *soft); N, _ = normals(hi)
    iu = (np.arange(cols + 1) * nu / cols).round().astype(int); iv = (np.linspace(0, nv - 1, rows)).round().astype(int)
    lo = place(U, V, lowH)[iv][:, iu % nu]
    # the coarse shape as the game shades it: normals and tangents blended over its cells
    ln, lt = normals(lo[:, :-1]); ln = np.concatenate([ln, ln[:, :1]], 1); lt = np.concatenate([lt, lt[:, :1]], 1)
    def over(a):
        fu = np.arange(nu) * cols / nu; fv = np.arange(nv) * (rows - 1) / (nv - 1); a0 = np.minimum(fu.astype(int), cols - 1); b0 = np.minimum(fv.astype(int), rows - 2)
        x = (fu - a0)[None, :, None]; y = (fv - b0)[:, None, None]
        return a[b0][:, a0] * (1 - x) * (1 - y) + a[b0][:, a0 + 1] * x * (1 - y) + a[b0 + 1][:, a0] * (1 - x) * y + a[b0 + 1][:, a0 + 1] * x * y
    n = over(ln); n /= np.linalg.norm(n, axis=-1, keepdims=True); t = over(lt); t -= n * (n * t).sum(-1, keepdims=True); t /= np.linalg.norm(t, axis=-1, keepdims=True); b = np.cross(n, t)
    M = np.stack([(N * t).sum(-1), (N * b).sum(-1), np.clip((N * n).sum(-1), .15, 1)], -1); M /= np.linalg.norm(M, axis=-1, keepdims=True)
    cave = blur(H, 10, 6) - H; shade = np.clip(1 - 1.5 * np.clip(cave, 0, 1) + .25 * np.clip(-cave, 0, 1), .35, 1.15)
    uv = np.stack(np.meshgrid(np.arange(cols + 1) / cols, np.linspace(0, 1, rows)), -1)
    q = np.arange((cols + 1) * rows).reshape(rows, cols + 1); a, b_, c, d = q[:-1, :-1], q[:-1, 1:], q[1:, :-1], q[1:, 1:]
    tri = np.concatenate([np.stack([a, b_, d], -1).reshape(-1, 3), np.stack([a, d, c], -1).reshape(-1, 3)])
    return lo.reshape(-1, 3), ln.reshape(-1, 3), uv.reshape(-1, 2), tri, M, shade
