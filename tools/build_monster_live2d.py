"""Mythos Monster Continuous-Mesh Skeleton2D Live2D Builder (Tide Archive v5.3).

Builds ALL 13 Mythos monsters (`mon_*` + `npc_bg_ghoul_king`) into crisp 1080p (1040x1388)
continuous-mesh Skeleton2D Live2D puppets:
  - art/puppets/<id>_atlas.png         (1040x1388 RGBA8 PNG, soft mist-integrated matte — zero jagged cutout!)
  - art/puppets/<id>_atlas.png.import  (minimal importer="keep" matching APK packaging rules)
  - art/puppets/<id>_puppet.json       (mode: "monster_continuous", 13 bespoke archetype bones, 500-590 Delaunay tris,
                                        per-monster bioluminescent glow_color & eldritch distortion meta)

Source priority: full-res originals in b2ce836a-... brain dir -> fallback to art/<id>.jpg.
NEVER touches human cast_*/npc_* puppets (except npc_bg_ghoul_king) or art/mon_*.jpg!
"""
import argparse
import json
import math
import os
import re
import subprocess
import tempfile
import cv2
import numpy as np
from PIL import Image
from scipy.spatial import Delaunay

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART_DIR = os.path.join(REPO_ROOT, "art")
PUPPETS_DIR = os.path.join(ART_DIR, "puppets")
ORIG_DIR = r"C:\Users\艾莉\.gemini\antigravity\brain\b2ce836a-9eb6-431d-9ec9-91d72291e5f4"
ESRGAN_EXE = r"E:\tide-tmp\upscaler\bin\realesrgan-ncnn-vulkan.exe"
ESRGAN_MODELS = r"E:\tide-tmp\upscaler\bin\models"

# Target crisp 1080p portrait atlas (exact 4px transparent bleed -> 1040x1388 canvas = 1048x1396? Wait: keep 1040x1388 exact total with 4px inner margin!)
CANVAS_W, CANVAS_H = 1040, 1388

# Per-monster archetype, bioluminescent glow color, glow threshold & eldritch distortion
MONSTER_SPECS = {
    "mon_deep_one":        {"archetype": "humanoid_brute",  "glow_color": [0.34, 0.90, 0.80], "glow_thresh": 0.56, "distortion": 0.18, "rim_color": [0.28, 0.78, 0.82]},
    "mon_deep_one_priest": {"archetype": "humanoid_brute",  "glow_color": [0.22, 0.96, 0.72], "glow_thresh": 0.50, "distortion": 0.24, "rim_color": [0.24, 0.86, 0.68]},
    "mon_ghoul":           {"archetype": "humanoid_brute",  "glow_color": [0.92, 0.66, 0.34], "glow_thresh": 0.58, "distortion": 0.14, "rim_color": [0.76, 0.52, 0.34]},
    "mon_byakhee":         {"archetype": "winged_horror",   "glow_color": [0.94, 0.78, 0.38], "glow_thresh": 0.54, "distortion": 0.16, "rim_color": [0.68, 0.44, 0.56]},
    "mon_migo":            {"archetype": "winged_horror",   "glow_color": [0.78, 0.42, 0.96], "glow_thresh": 0.48, "distortion": 0.26, "rim_color": [0.74, 0.38, 0.88]},
    "mon_shoggoth":        {"archetype": "tentacle_mass",   "glow_color": [0.92, 0.86, 0.30], "glow_thresh": 0.48, "distortion": 0.42, "rim_color": [0.46, 0.72, 0.54]},
    "mon_hound":           {"archetype": "tentacle_mass",   "glow_color": [1.00, 0.44, 0.16], "glow_thresh": 0.50, "distortion": 0.30, "rim_color": [0.52, 0.74, 0.92]},
    "mon_dark_young":      {"archetype": "tentacle_mass",   "glow_color": [0.96, 0.16, 0.22], "glow_thresh": 0.44, "distortion": 0.34, "rim_color": [0.88, 0.22, 0.26]},
    "mon_colour":          {"archetype": "eldritch_entity", "glow_color": [0.84, 0.50, 1.00], "glow_thresh": 0.40, "distortion": 0.56, "rim_color": [0.62, 0.88, 1.00]},
    "mon_nightgaunt":      {"archetype": "winged_horror",   "glow_color": [0.56, 0.70, 0.88], "glow_thresh": 0.56, "distortion": 0.18, "rim_color": [0.48, 0.64, 0.84]},
    "mon_serpent":         {"archetype": "humanoid_brute",  "glow_color": [0.96, 0.26, 0.24], "glow_thresh": 0.48, "distortion": 0.20, "rim_color": [0.36, 0.78, 0.62]},
    "mon_king_in_yellow":  {"archetype": "eldritch_entity", "glow_color": [1.00, 0.82, 0.32], "glow_thresh": 0.48, "distortion": 0.32, "rim_color": [0.98, 0.78, 0.30]},
    "npc_bg_ghoul_king":   {"archetype": "humanoid_brute",  "glow_color": [0.96, 0.24, 0.20], "glow_thresh": 0.48, "distortion": 0.20, "rim_color": [0.90, 0.26, 0.22]},
}


def resolve_source(cid: str) -> str:
    if os.path.isdir(ORIG_DIR):
        pat = re.compile(rf"^{re.escape(cid)}_\d+\.(jpg|png)$")
        cands = sorted(
            [os.path.join(ORIG_DIR, f) for f in os.listdir(ORIG_DIR) if pat.match(f)],
            key=os.path.getmtime,
            reverse=True,
        )
        if cands:
            return cands[0]
    fb = os.path.join(ART_DIR, f"{cid}.jpg")
    return fb if os.path.exists(fb) else ""


def upscale_to_canvas(src_path: str, use_esrgan: bool) -> np.ndarray:
    """Upscale full-res monster painting cleanly to exact CANVAS_W x CANVAS_H RGB uint8."""
    im = Image.open(src_path).convert("RGB")
    if use_esrgan and os.path.exists(ESRGAN_EXE):
        with tempfile.TemporaryDirectory() as td:
            in_p = os.path.join(td, "in.png")
            out_p = os.path.join(td, "out.png")
            im.save(in_p, "PNG")
            res = subprocess.run(
                [ESRGAN_EXE, "-i", in_p, "-o", out_p, "-m", ESRGAN_MODELS, "-n", "realesrgan-x4plus", "-s", "4", "-f", "png"],
                capture_output=True,
                timeout=120,
            )
            if res.returncode == 0 and os.path.exists(out_p):
                im = Image.open(out_p).convert("RGB")

    # Exact aspect-fill crop to CANVAS_W x CANVAS_H with high-quality Lanczos + subtle painterly clarity
    sw, sh = im.size
    scale = max(CANVAS_W / sw, CANVAS_H / sh)
    nw, nh = max(CANVAS_W, int(round(sw * scale))), max(CANVAS_H, int(round(sh * scale)))
    im_r = im.resize((nw, nh), Image.LANCZOS)
    x0 = (nw - CANVAS_W) // 2
    y0 = int(round((nh - CANVAS_H) * 0.20))
    crop = im_r.crop((x0, y0, x0 + CANVAS_W, y0 + CANVAS_H))
    arr = np.asarray(crop, dtype=np.float32)
    # Gentle edge clarity (zero ringing!)
    blur = cv2.GaussianBlur(arr, (0, 0), 1.0)
    sharp = np.clip(arr + (arr - blur) * 0.28, 0.0, 255.0).astype(np.uint8)
    return sharp


def build_mist_matte(rgb_u8: np.ndarray, cid: str, rembg_session) -> np.ndarray:
    """Create a smooth organic mist-integrated alpha matte (ZERO jagged edges, preserves swirling auras/glows!)."""
    h, w, _ = rgb_u8.shape
    rgb_f = rgb_u8.astype(np.float32) / 255.0
    luma = 0.299 * rgb_f[:, :, 0] + 0.587 * rgb_f[:, :, 1] + 0.114 * rgb_f[:, :, 2]

    # 1. Soft foreground salience via u2net / isnet-general-use (or radial vignette for pure-dark eldritch entities)
    if cid in ("mon_colour", "mon_dark_young"):
        # Pure nebula (Colour) or jet-black tree horror (Dark Young) confuse u2net -> use smooth radial mist dome!
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        rx = (xx - w * 0.5) / (w * (0.44 if cid == "mon_colour" else 0.48))
        ry = (yy - h * 0.48) / (h * (0.42 if cid == "mon_colour" else 0.48))
        rdist = np.sqrt(rx * rx + ry * ry)
        radial = np.clip(1.0 - np.clip((rdist - (0.35 if cid == "mon_colour" else 0.46)) / (0.65 if cid == "mon_colour" else 0.54), 0.0, 1.0), 0.0, 1.0)
        if cid == "mon_colour":
            glow_a = np.clip((luma - 0.05) / 0.28, 0.0, 1.0) ** 0.72
            alpha = np.clip(glow_a * radial * 1.15, 0.0, 1.0)
        else:
            # Dark Young: solid towering dark tree-mass inside radial dome so crimson eyes & bark NEVER turn translucent!
            red_glow = np.clip((rgb_f[:, :, 0] - rgb_f[:, :, 2]) * 2.4, 0.0, 1.0)
            body_a = np.clip((radial - 0.05) / 0.45, 0.0, 1.0)
            alpha = np.clip(np.maximum(body_a, red_glow * np.clip(radial * 1.4, 0.0, 1.0)), 0.0, 1.0)
            alpha = cv2.GaussianBlur(alpha, (0, 0), 3.0)
    else:
        sal_a = None
        if rembg_session is not None:
            try:
                from rembg import remove
                small = Image.fromarray(rgb_u8).resize((w // 2, h // 2), Image.BILINEAR)
                mask_im = remove(small, session=rembg_session, only_mask=True)
                sal_s = np.asarray(mask_im, dtype=np.float32) / 255.0
                sal_a = cv2.resize(sal_s, (w, h), interpolation=cv2.INTER_CUBIC)
            except Exception as exc:
                print(f"  [warn] rembg fallback for {cid}: {exc}", flush=True)

        if sal_a is None:
            yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
            rx = (xx - w * 0.5) / (w * 0.46)
            ry = (yy - h * 0.46) / (h * 0.48)
            sal_a = np.clip(1.0 - (rx * rx + ry * ry) ** 1.4, 0.0, 1.0)

        # Dilate & generously Gaussian-feather salience so wings/tentacles/crowns/inner mist stay 100% intact!
        core = np.clip(sal_a * 1.35, 0.0, 1.0)
        dil = cv2.dilate((core > 0.22).astype(np.float32), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 31)))
        soft_halo = cv2.GaussianBlur(dil, (0, 0), 26.0)
        # Preserve glowing eyes/mist/plasma tendrils right around the body
        mist_keep = np.clip((luma - 0.06) / 0.26, 0.0, 1.0) * soft_halo
        alpha = np.maximum(cv2.GaussianBlur(core, (0, 0), 7.5), mist_keep * 0.88)

        # Multiply by smooth dark-border abyssal vignette so ZERO hard canvas box seam ever appears!
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        ex = np.minimum(xx, (w - 1) - xx) / (w * 0.14)
        ey_top = yy / (h * 0.10)
        ey_bot = ((h - 1) - yy) / (h * 0.22)
        edge_fade = np.clip(ex, 0.0, 1.0) * np.clip(ey_top, 0.0, 1.0) * np.clip(ey_bot, 0.0, 1.0)
        # Smoothstep curve for organic cloud dissolution
        edge_fade = edge_fade * edge_fade * (3.0 - 2.0 * edge_fade)
        # Soft inner-ellipse falloff near corners
        rx = (xx - w * 0.5) / (w * 0.56)
        ry = (yy - h * 0.48) / (h * 0.58)
        corner_vig = np.clip(1.0 - np.clip((np.sqrt(rx * rx + ry * ry) - 0.72) / 0.44, 0.0, 1.0), 0.0, 1.0)
        alpha = np.clip(alpha * edge_fade * corner_vig, 0.0, 1.0)

    # Guarantee clean 2px transparent border margin
    alpha[:2, :] = 0.0
    alpha[-2:, :] = 0.0
    alpha[:, :2] = 0.0
    alpha[:, -2:] = 0.0
    return alpha


def build_monster_mesh(alpha: np.ndarray, grid_nx: int = 18, grid_ny: int = 24) -> tuple:
    """Build dense continuous Delaunay mesh (~520-620 smooth triangles) covering the live monster."""
    h, w = alpha.shape
    xs = np.linspace(0.0, float(w - 1), grid_nx)
    ys = np.linspace(0.0, float(h - 1), grid_ny)
    pts_arr = np.array([[float(x), float(y)] for y in ys for x in xs], dtype=np.float32)
    tri = Delaunay(pts_arr)
    dil = cv2.dilate((alpha > 0.03).astype(np.uint8), np.ones((21, 21), np.uint8)) > 0

    kept = []
    for s in tri.simplices:
        tp = pts_arr[s]
        checks = [tp.mean(axis=0), (tp[0] + tp[1]) * 0.5, (tp[1] + tp[2]) * 0.5, (tp[2] + tp[0]) * 0.5, tp[0], tp[1], tp[2]]
        if any(dil[int(np.clip(round(py), 0, h - 1)), int(np.clip(round(px), 0, w - 1))] for px, py in checks):
            kept.append([int(s[0]), int(s[1]), int(s[2])])

    used = sorted({i for t in kept for i in t})
    remap = {old: new for new, old in enumerate(used)}
    verts = [[round(float(pts_arr[u, 0]), 2), round(float(pts_arr[u, 1]), 2)] for u in used]
    tris = [[remap[t[0]], remap[t[1]], remap[t[2]]] for t in kept]
    return verts, tris


def build_monster_bones_and_weights(verts: list, archetype: str) -> tuple:
    """Create 13 bespoke anatomical bones + smooth Gaussian weights summing strictly to 1.0."""
    w, h = float(CANVAS_W), float(CANVAS_H)
    cx = w * 0.5

    if archetype == "winged_horror":
        bones = [
            {"name": "Root",     "parent": "",      "pos": [cx, h - 2.0], "rot": 0.0},
            {"name": "Hip",      "parent": "Root",  "pos": [cx, h * 0.78], "rot": 0.0},
            {"name": "Spine",    "parent": "Hip",   "pos": [cx, h * 0.62], "rot": 0.0},
            {"name": "Chest",    "parent": "Spine", "pos": [cx, h * 0.44], "rot": 0.0},
            {"name": "Neck",     "parent": "Chest", "pos": [cx, h * 0.34], "rot": 0.0},
            {"name": "Head",     "parent": "Neck",  "pos": [cx, h * 0.25], "rot": 0.0},
            {"name": "Jaw",      "parent": "Head",  "pos": [cx, h * 0.31], "rot": 0.0},
            {"name": "WingL",    "parent": "Chest", "pos": [w * 0.26, h * 0.28], "rot": 0.0},
            {"name": "WingR",    "parent": "Chest", "pos": [w * 0.74, h * 0.28], "rot": 0.0},
            {"name": "ArmL_U",   "parent": "Chest", "pos": [w * 0.30, h * 0.56], "rot": 0.0},
            {"name": "ArmR_U",   "parent": "Chest", "pos": [w * 0.70, h * 0.56], "rot": 0.0},
            {"name": "TendrilL", "parent": "Hip",   "pos": [w * 0.28, h * 0.80], "rot": 0.0},
            {"name": "TendrilR", "parent": "Hip",   "pos": [w * 0.72, h * 0.80], "rot": 0.0},
        ]
    elif archetype == "tentacle_mass":
        bones = [
            {"name": "Root",     "parent": "",      "pos": [cx, h - 2.0], "rot": 0.0},
            {"name": "Hip",      "parent": "Root",  "pos": [cx, h * 0.82], "rot": 0.0},
            {"name": "Spine",    "parent": "Hip",   "pos": [cx, h * 0.60], "rot": 0.0},
            {"name": "Chest",    "parent": "Spine", "pos": [cx, h * 0.42], "rot": 0.0},
            {"name": "Neck",     "parent": "Chest", "pos": [cx, h * 0.30], "rot": 0.0},
            {"name": "Head",     "parent": "Neck",  "pos": [cx, h * 0.22], "rot": 0.0},
            {"name": "Jaw",      "parent": "Head",  "pos": [cx, h * 0.38], "rot": 0.0},
            {"name": "TendrilL", "parent": "Chest", "pos": [w * 0.24, h * 0.36], "rot": 0.0},
            {"name": "TendrilR", "parent": "Chest", "pos": [w * 0.76, h * 0.36], "rot": 0.0},
            {"name": "ArmL_U",   "parent": "Spine", "pos": [w * 0.22, h * 0.66], "rot": 0.0},
            {"name": "ArmR_U",   "parent": "Spine", "pos": [w * 0.78, h * 0.66], "rot": 0.0},
            {"name": "WingL",    "parent": "Head",  "pos": [w * 0.28, h * 0.16], "rot": 0.0},
            {"name": "WingR",    "parent": "Head",  "pos": [w * 0.72, h * 0.16], "rot": 0.0},
        ]
    elif archetype == "eldritch_entity":
        bones = [
            {"name": "Root",     "parent": "",      "pos": [cx, h - 2.0], "rot": 0.0},
            {"name": "Hip",      "parent": "Root",  "pos": [cx, h * 0.76], "rot": 0.0},
            {"name": "Spine",    "parent": "Hip",   "pos": [cx, h * 0.56], "rot": 0.0},
            {"name": "Chest",    "parent": "Spine", "pos": [cx, h * 0.44], "rot": 0.0},
            {"name": "Neck",     "parent": "Chest", "pos": [cx, h * 0.34], "rot": 0.0},
            {"name": "Head",     "parent": "Neck",  "pos": [cx, h * 0.26], "rot": 0.0},
            {"name": "Crown",    "parent": "Head",  "pos": [cx, h * 0.14], "rot": 0.0},
            {"name": "Aura",     "parent": "Chest", "pos": [cx, h * 0.48], "rot": 0.0},
            {"name": "TendrilL", "parent": "Chest", "pos": [w * 0.26, h * 0.46], "rot": 0.0},
            {"name": "TendrilR", "parent": "Chest", "pos": [w * 0.74, h * 0.46], "rot": 0.0},
            {"name": "ArmL_U",   "parent": "Spine", "pos": [w * 0.28, h * 0.70], "rot": 0.0},
            {"name": "ArmR_U",   "parent": "Spine", "pos": [w * 0.72, h * 0.70], "rot": 0.0},
            {"name": "Jaw",      "parent": "Head",  "pos": [cx, h * 0.32], "rot": 0.0},
        ]
    else:  # humanoid_brute
        bones = [
            {"name": "Root",     "parent": "",      "pos": [cx, h - 2.0], "rot": 0.0},
            {"name": "Hip",      "parent": "Root",  "pos": [cx, h * 0.82], "rot": 0.0},
            {"name": "Spine",    "parent": "Hip",   "pos": [cx, h * 0.62], "rot": 0.0},
            {"name": "Chest",    "parent": "Spine", "pos": [cx, h * 0.45], "rot": 0.0},
            {"name": "Neck",     "parent": "Chest", "pos": [cx, h * 0.34], "rot": 0.0},
            {"name": "Head",     "parent": "Neck",  "pos": [cx, h * 0.24], "rot": 0.0},
            {"name": "Jaw",      "parent": "Head",  "pos": [cx, h * 0.32], "rot": 0.0},
            {"name": "Crown",    "parent": "Head",  "pos": [cx, h * 0.14], "rot": 0.0},
            {"name": "ArmL_U",   "parent": "Chest", "pos": [w * 0.24, h * 0.56], "rot": 0.0},
            {"name": "ArmR_U",   "parent": "Chest", "pos": [w * 0.76, h * 0.56], "rot": 0.0},
            {"name": "TendrilL", "parent": "Hip",   "pos": [w * 0.28, h * 0.78], "rot": 0.0},
            {"name": "TendrilR", "parent": "Hip",   "pos": [w * 0.72, h * 0.78], "rot": 0.0},
            {"name": "Aura",     "parent": "Chest", "pos": [cx, h * 0.48], "rot": 0.0},
        ]

    # Round bone coordinates cleanly
    for b in bones:
        b["pos"] = [round(b["pos"][0], 2), round(b["pos"][1], 2)]

    # Compute smooth Gaussian radial skinning weights across all non-Root bones
    active_bones = [b for b in bones if b["name"] != "Root"]
    weights = {b["name"]: [] for b in active_bones}
    sig_x = w * 0.24
    sig_y = h * 0.18
    for vx, vy in verts:
        vals = {}
        for b in active_bones:
            bx, by = b["pos"]
            sx = sig_x * (0.72 if b["name"] in ("Head", "Jaw", "Crown") else (1.15 if b["name"] in ("Chest", "Spine", "Aura") else 0.90))
            sy = sig_y * (0.68 if b["name"] in ("Head", "Jaw", "Crown") else (1.20 if b["name"] in ("WingL", "WingR", "TendrilL", "TendrilR") else 0.95))
            d2 = ((vx - bx) / sx) ** 2 + ((vy - by) / sy) ** 2
            wt = math.exp(-d2)
            # Pin lower hem gently to Hip so monster stays anchored on combat stage
            if b["name"] == "Hip":
                t_bot = max(0.0, min(1.0, (vy - h * 0.70) / (h * 0.30)))
                wt += 0.9 * (t_bot ** 1.5)
            vals[b["name"]] = wt
        tot = sum(vals.values()) + 1e-6
        for bn in weights:
            weights[bn].append(round(vals[bn] / tot, 4))

    return bones, {bn: ws for bn, ws in weights.items() if max(ws) > 0.001}


def write_keep_import(atlas_path: str) -> None:
    imp_path = atlas_path + ".import"
    uid_line = ""
    if os.path.exists(imp_path):
        txt = open(imp_path, "r", encoding="utf-8", errors="ignore").read()
        m = re.search(r'(uid="uid://[^"]+")', txt)
        if m:
            uid_line = m.group(1) + "\n"
    with open(imp_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("[remap]\n\nimporter=\"keep\"\n" + uid_line)


def build_monster(cid: str, spec: dict, rembg_session, use_esrgan: bool) -> dict:
    src = resolve_source(cid)
    if not src:
        raise FileNotFoundError(f"Missing source for {cid}")

    rgb = upscale_to_canvas(src, use_esrgan=use_esrgan)
    alpha = build_mist_matte(rgb, cid, rembg_session)

    rgba = np.zeros((CANVAS_H, CANVAS_W, 4), dtype=np.uint8)
    rgba[:, :, :3] = rgb
    a_u8 = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    # Zero RGB strictly far outside mist edge (a==0 and eroded) so PNG compresses cleanly with zero seam halo
    far_bg = cv2.erode((a_u8 == 0).astype(np.uint8), np.ones((7, 7), np.uint8)) > 0
    rgba[far_bg, :3] = 0
    rgba[:, :, 3] = a_u8

    atlas_path = os.path.join(PUPPETS_DIR, f"{cid}_atlas.png")
    Image.fromarray(rgba, mode="RGBA").save(atlas_path, "PNG", optimize=True)
    write_keep_import(atlas_path)

    verts, tris = build_monster_mesh(alpha, grid_nx=18, grid_ny=24)
    uvs = [[vx, vy] for vx, vy in verts]
    bones, weights = build_monster_bones_and_weights(verts, spec["archetype"])

    doc = {
        "version": 2,
        "mode": "monster_continuous",
        "id": cid,
        "canvas_size": [CANVAS_W, CANVAS_H],
        "atlas": f"{cid}_atlas.png",
        "atlas_size": [CANVAS_W, CANVAS_H],
        "bones": bones,
        "parts": [{
            "name": "00_monster",
            "z": 0,
            "bone": "Chest",
            "clip_parent": "",
            "atlas_rect": [0, 0, CANVAS_W, CANVAS_H],
            "canvas_rect": [0, 0, CANVAS_W, CANVAS_H],
            "pivot": [CANVAS_W * 0.5, CANVAS_H * 0.65],
            "vertices": verts,
            "uvs": uvs,
            "triangles": tris,
            "weights": weights,
        }],
        "meta": {
            "mode": "monster_continuous",
            "archetype": spec["archetype"],
            "part_count": 1,
            "bone_count": len(bones),
            "vertex_count": len(verts),
            "triangle_count": len(tris),
            "glow_color": spec["glow_color"],
            "glow_thresh": spec["glow_thresh"],
            "distortion": spec["distortion"],
            "rim_color": spec["rim_color"],
        },
    }
    json_path = os.path.join(PUPPETS_DIR, f"{cid}_puppet.json")
    with open(json_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(doc, f, separators=(",", ":"))

    kb = os.path.getsize(atlas_path) / 1024.0
    print(f"[MONSTER-OK] {cid:20s} arch={spec['archetype']:15s} bones={len(bones)} verts={len(verts)} tris={len(tris)} ({kb:.0f} KB)", flush=True)
    return doc["meta"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*", help="Monster IDs to build (default: all 13).")
    ap.add_argument("--no-esrgan", action="store_true", help="Skip Real-ESRGAN and use Lanczos+clarity (faster).")
    ap.add_argument("--no-rembg", action="store_true", help="Use radial mist vignette only.")
    args = ap.parse_args()

    os.makedirs(PUPPETS_DIR, exist_ok=True)
    targets = args.ids if args.ids else list(MONSTER_SPECS.keys())
    rembg_session = None
    if not args.no_rembg:
        try:
            from rembg import new_session
            rembg_session = new_session("u2net")
        except Exception as exc:
            print(f"[warn] rembg unavailable, using soft radial mist matte: {exc}", flush=True)

    for cid in targets:
        if cid in MONSTER_SPECS:
            build_monster(cid, MONSTER_SPECS[cid], rembg_session, use_esrgan=not args.no_esrgan)
    print(f"DONE: Built {len(targets)} Mythos Monster Live2D puppets into {PUPPETS_DIR}")


if __name__ == "__main__":
    main()
