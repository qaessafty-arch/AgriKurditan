#!/usr/bin/env python3
"""Fetch the Rojan map's Poly Haven assets (CC0) from the zuujis-cc0 GitHub mirrors.

For every mirror repository used, the repository's own LICENSE is read and
must be the CC0 1.0 text; the mirror's .mirror.json must name Poly Haven as
the source. Each file is checked against the SHA-256 in the mirror's
MANIFEST.tsv. Every asset gets a SOURCE.txt with its Poly Haven page, its
authors and the original download address of each file.

--alpha: the glTF packages hold JPEG colour maps, which have no alpha, so
leaves come out as squares. For every model whose glTF cuts surfaces out
(alphaMode MASK or BLEND), the colour map is also fetched as PNG (with its
alpha) from Poly Haven itself (api.polyhaven.com lists it with its MD5,
dl.polyhaven.org serves it), checked, and saved beside the JPEG as
<same name>.png, where the bake tool finds it. Where that PNG has no alpha
of its own, Poly Haven keeps the cut-out as a separate Alpha map
(<name>_alpha_<res>.png): it is fetched and checked too, and put into the
PNG's alpha channel.

Usage: fetch_rojan.py [--res 1k] [--only name,name] [--alpha]
Writes into game/assets/rojan/{textures,rocks,plants,weapons,structures}/<asset>/.
"""
import argparse, hashlib, io, json, os, re, subprocess, sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "game", "assets", "rojan")
RAW = "https://raw.githubusercontent.com/zuujis-cc0/{repo}/HEAD/{path}"
TEX_MAPS = ("diff", "nor_gl", "arm")   # albedo, OpenGL normal, AO/rough/metal


def get(url: str) -> bytes:
    r = subprocess.run(["curl", "-fsSL", "--retry", "3", url], capture_output=True)
    if r.returncode != 0:
        raise RuntimeError(f"download failed: {url}: {r.stderr.decode()[:200]}")
    return r.stdout


_repos: dict = {}


def repo_info(repo: str) -> dict:
    if repo in _repos:
        return _repos[repo]
    lic = get(RAW.format(repo=repo, path="LICENSE")).decode("utf-8", "replace")
    if "CC0 1.0 Universal" not in lic:
        raise RuntimeError(f"{repo}: LICENSE is not CC0 1.0")
    mirror = json.loads(get(RAW.format(repo=repo, path=".mirror.json")))
    if mirror.get("source") != "polyhaven" or "polyhaven.com/license" not in mirror.get("license", ""):
        raise RuntimeError(f"{repo}: .mirror.json does not name Poly Haven")
    manifest = {}
    for line in get(RAW.format(repo=repo, path="MANIFEST.tsv")).decode().splitlines()[1:]:
        f = line.split("\t")
        if len(f) >= 5:
            manifest[f[0]] = {"bytes": int(f[1]), "sha256": f[2], "source": f[4]}
    readme = get(RAW.format(repo=repo, path="README.md")).decode("utf-8", "replace")
    _repos[repo] = {"manifest": manifest, "readme": readme}
    return _repos[repo]


def authors(readme: str, asset: str) -> str:
    m = re.search(r'alt="[^"]*"></a><br><b><a href="%s">([^<]*)</a></b><br><sub>by ([^·<]*)' % re.escape(asset), readme)
    return (m.group(1).strip(), m.group(2).strip()) if m else (asset, "unknown")


def wanted(path: str, asset: str, res: str, texture: bool) -> bool:
    if not path.startswith(f"{asset}/{res}/"):
        return False
    name = os.path.basename(path)
    if texture:
        return any(name == f"{asset}_{k}_{res}.jpg" for k in TEX_MAPS)
    # a model: the .gltf, its .bin, and its colour, normal and ARM maps
    return name.endswith((".gltf", ".bin")) or any(f"_{k}_{res}." in name for k in TEX_MAPS)


def fetch(entry: dict, kind: str, res: str) -> None:
    repo, asset = entry["repo"], entry["asset"]
    if repo == "polyhaven":
        return fetch_direct(entry, kind, res)
    info = repo_info(repo)
    files = [p for p in info["manifest"] if wanted(p, asset, res, kind == "textures")]
    if not files:
        raise RuntimeError(f"{asset}: nothing at {res} in {repo}")
    dest = os.path.join(OUT, kind, asset)
    lines = []
    for p in sorted(files):
        m = info["manifest"][p]
        target = os.path.join(dest, os.path.relpath(p, f"{asset}/{res}"))
        os.makedirs(os.path.dirname(target), exist_ok=True)
        if os.path.exists(target) and hashlib.sha256(open(target, "rb").read()).hexdigest() == m["sha256"]:
            data = None
        else:
            data = get(RAW.format(repo=repo, path=p))
            if hashlib.sha256(data).hexdigest() != m["sha256"]:
                raise RuntimeError(f"{p}: SHA-256 does not match the mirror's manifest")
            open(target, "wb").write(data)
        lines.append(f"  {os.path.relpath(target, dest)}  sha256 {m['sha256']}  from {m['source']}")
    title, by = authors(info["readme"], asset)
    with open(os.path.join(dest, "SOURCE.txt"), "w") as f:
        f.write(f"{title}\nby {by}\nhttps://polyhaven.com/a/{asset}\n")
        f.write("Licence: CC0 1.0 (https://polyhaven.com/license). Mirror: "
                f"https://github.com/zuujis-cc0/{repo} (its LICENSE checked: CC0 1.0).\n")
        f.write(f"Used for: {entry['use']}\nResolution: {res}\nFiles:\n" + "\n".join(lines) + "\n")
    print(f"ok  {kind}/{asset}  ({title}, by {by}, {len(files)} files)")


DIRECT_TEX = {"Diffuse": "diff", "nor_gl": "nor_gl", "arm": "arm"}


def fetch_direct(entry: dict, kind: str, res: str) -> None:
    """An asset fetched from Poly Haven itself (entry "repo": "polyhaven"):
    for assets no GitHub mirror holds. Every file is checked against the
    MD5 in Poly Haven's own file list (api.polyhaven.com/files)."""
    asset = entry["asset"]
    files = json.loads(get(f"https://api.polyhaven.com/files/{asset}"))
    info = json.loads(get(f"https://api.polyhaven.com/info/{asset}"))
    dest = os.path.join(OUT, kind, asset)
    want = []   # (relative path, {url, md5})
    if kind == "textures":
        for key, short in DIRECT_TEX.items():
            f = files[key][res]["jpg"]
            want.append((f"{asset}_{short}_{res}.jpg", f))
    else:
        g = files["gltf"][res]["gltf"]
        want.append((os.path.basename(g["url"]), g))
        for rel, f in g["include"].items():
            want.append((rel, f))
    lines = []
    for rel, f in sorted(want, key=lambda w: w[0]):
        target = os.path.join(dest, rel)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        if not (os.path.exists(target) and hashlib.md5(open(target, "rb").read()).hexdigest() == f["md5"]):
            open(target, "wb").write(_checked(f))
        lines.append(f"  {rel}  md5 {f['md5']}  from {f['url']}")
    by = ", ".join(info.get("authors", {}).keys()) or "unknown"
    title = info.get("name", asset)
    with open(os.path.join(dest, "SOURCE.txt"), "w") as fo:
        fo.write(f"{title}\nby {by}\nhttps://polyhaven.com/a/{asset}\n")
        fo.write("Licence: CC0 1.0 (https://polyhaven.com/license). Fetched from Poly Haven itself "
                 "(dl.polyhaven.org), each file checked against the MD5 in api.polyhaven.com/files.\n")
        fo.write(f"Used for: {entry['use']}\nResolution: {res}\nFiles:\n" + "\n".join(lines) + "\n")
    print(f"ok  {kind}/{asset}  ({title}, by {by}, {len(want)} files, direct)")


def _listed(files: dict, stem: str, res: str):
    """The PNG entry of Poly Haven's file list whose name is stem.png."""
    for by_res in files.values():
        if isinstance(by_res, dict) and isinstance(by_res.get(res), dict):
            png = by_res[res].get("png")
            if isinstance(png, dict) and png.get("url", "").endswith("/" + stem + ".png"):
                return png
    return None


def _checked(entry: dict) -> bytes:
    data = get(entry["url"])
    if hashlib.md5(data).hexdigest() != entry.get("md5"):
        raise RuntimeError(f"{entry['url']}: MD5 does not match Poly Haven's file list")
    return data


def fetch_alpha(entry: dict, kind: str, res: str) -> int:
    asset = entry["asset"]
    dest = os.path.join(OUT, kind, asset)
    gltf = [f for f in os.listdir(dest) if f.endswith(".gltf")]
    if not gltf or '"alphaMode"' not in open(os.path.join(dest, gltf[0])).read():
        return 0
    files = json.loads(get(f"https://api.polyhaven.com/files/{asset}"))
    got = 0
    for jpg in sorted(os.listdir(os.path.join(dest, "textures"))):
        if not jpg.endswith(f"_diff_{res}.jpg"):
            continue
        stem = jpg[: -len(".jpg")]
        found = _listed(files, stem, res)
        if found is None:
            print(f"  no PNG of {jpg} listed for {asset}")
            continue
        data = _checked(found)
        target = os.path.join(dest, "textures", stem + ".png")
        open(target, "wb").write(data)
        note = f"  textures/{stem}.png  md5 {found['md5']}  from {found['url']} (the colour map as PNG)\n"
        im = Image.open(target)
        if im.mode not in ("RGBA", "LA"):
            alpha = _listed(files, stem.replace("_diff_", "_alpha_"), res)
            if alpha is None:
                print(f"  {stem}.png has no alpha and no Alpha map is listed")
                os.remove(target)
                continue
            mask = Image.open(io.BytesIO(_checked(alpha))).convert("L")
            im = im.convert("RGB")
            im.putalpha(mask.resize(im.size))
            im.save(target)
            note += f"    alpha channel from {alpha['url']}  md5 {alpha['md5']} (Poly Haven's Alpha map)\n"
        with open(os.path.join(dest, "SOURCE.txt"), "a") as f:
            f.write(note)
        print(f"ok  {kind}/{asset}  {stem}.png")
        got += 1
    return got


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--res", default="1k")
    ap.add_argument("--only", default="")
    ap.add_argument("--alpha", action="store_true")
    a = ap.parse_args()
    plan = json.load(open(os.path.join(os.path.dirname(__file__), "rojan_assets.json")))
    only = set(filter(None, a.only.split(",")))
    failed = 0
    if a.alpha:
        for e in plan["models"]:
            if not only or e["asset"] in only:
                try: fetch_alpha(e, e["kind"], a.res)
                except Exception as ex: failed += 1; print("FAIL", ex)
        return 1 if failed else 0
    for e in plan["textures"]:
        if not only or e["asset"] in only:
            try: fetch(e, "textures", a.res)
            except Exception as ex: failed += 1; print("FAIL", ex)
    for e in plan["models"]:
        if not only or e["asset"] in only:
            try: fetch(e, e["kind"], a.res)
            except Exception as ex: failed += 1; print("FAIL", ex)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
