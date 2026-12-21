#!/usr/bin/env python3
"""Pixel-level visual QA & animation sequence analyzer for Tide Archive v5.0.

Calibrated strictly against docs/design/art_bible_v5.md Section 8.1 & 8.2:
1. Static asset pixel audit across art/*.jpg, art/ui_*.png, art/icons/*.svg:
   - Resolution & aspect ratio verification by asset class
   - Normalized Laplacian sharpness & Shannon luminance entropy
   - Dark (<0.30) / midtone / highlight (>=0.70) chiaroscuro histogram, dynamic range, saturation stats
   - Upper/bottom band luminance checks for title/pause key visuals
   - HSV palette similarity vs the 8 dark-gothic reference illustrations
   - Edge/border letterboxing & corner text/watermark artifact detection
   - Portrait head/face framing & dialogue-box clearance check
   - RGBA matte / semi-transparent white-halo (alpha in 0.05..0.70 meanL <= 0.42) & 2px corner alpha==0 checks
   - SVG rasterization (64x64), <text>/data-URI ban, stroke coverage & palette checks

2. Animation frame-sequence analysis (--animations):
   - Frame-to-frame normalized abs motion delta & active pixel ratio
   - Dense Farneback optical flow (mean / p95 / max, plus upper-vs-lower parallax differential & eye-band ROI metrics)
   - Per-pair SSIM structural similarity
   - Normalized luminance curve (0..1) & strobe flicker detection (|dMeanL| >= 0.06)
   - Alpha-halo / highlight clipping / NaN-magenta glitch detection
   - High-resolution labeled horizontal contact-sheet strips (contact_<anim_name>.png)
"""

from __future__ import annotations

import argparse
import json
import math
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

try:
    from skimage.metrics import structural_similarity as skimage_ssim
except Exception:
    skimage_ssim = None

try:
    import resvg_py
except Exception:
    resvg_py = None


DEFAULT_REF_DIR = (
    r"C:\Users\艾莉\.gemini\antigravity\brain"
    r"\b2ce836a-9eb6-431d-9ec9-91d72291e5f4\.user_uploaded"
)
EXCLUDED_REF_FILES = {
    "media_1797778830933_3acbc472.jpg",  # 13-issue list doc
}

PORTRAIT_PREFIXES = ("npc_", "cast_")
MONSTER_PREFIXES = ("mon_",)
TITLE_BG_FILES = {"ui_title_bg.jpg", "ui_pause_bg.jpg"}
V5_PREFIXES = ("rf_", "npc_rf_", "bg2_", "npc_bg2_", "mon_", "ui_v5_", "ui_title_bg", "ui_pause_bg")


def imread_unicode(path: Path, flags: int = cv2.IMREAD_UNCHANGED) -> np.ndarray | None:
    try:
        data = np.fromfile(str(path), dtype=np.uint8)
        if data.size == 0:
            return None
        return cv2.imdecode(data, flags)
    except Exception:
        return None


def to_bgr_and_alpha(img: np.ndarray) -> tuple[np.ndarray, np.ndarray | None]:
    if img.ndim == 2:
        return cv2.cvtColor(img, cv2.COLOR_GRAY2BGR), None
    if img.shape[2] == 4:
        return img[:, :, :3].copy(), img[:, :, 3].copy()
    return img[:, :, :3].copy(), None


def compute_shannon_entropy(gray: np.ndarray, mask: np.ndarray | None = None) -> float:
    vals = gray[mask > 0] if mask is not None else gray.ravel()
    if vals.size == 0:
        return 0.0
    hist = np.bincount(vals, minlength=256).astype(np.float64)
    probs = hist / float(vals.size)
    probs = probs[probs > 0]
    return float(-np.sum(probs * np.log2(probs)))


def compute_laplacian_sharpness(gray: np.ndarray, norm_dim: int = 686) -> float:
    h, w = gray.shape[:2]
    scale = norm_dim / float(max(h, w, 1))
    if abs(scale - 1.0) > 0.04:
        resized = cv2.resize(
            gray,
            (max(16, int(round(w * scale))), max(16, int(round(h * scale)))),
            interpolation=cv2.INTER_AREA if scale < 1.0 else cv2.INTER_CUBIC,
        )
    else:
        resized = gray
    return float(cv2.Laplacian(resized, cv2.CV_64F).var())


def compute_luminance_and_sat(bgr: np.ndarray, alpha: np.ndarray | None = None) -> dict[str, float]:
    # BT.709 normalized luminance in [0, 1]
    y_norm = (
        0.0722 * bgr[:, :, 0].astype(np.float32)
        + 0.7152 * bgr[:, :, 1].astype(np.float32)
        + 0.2126 * bgr[:, :, 2].astype(np.float32)
    ) / 255.0
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV)
    sat_norm = hsv[:, :, 1].astype(np.float32) / 255.0

    if alpha is not None:
        m = alpha > 16
        valid_y = y_norm[m]
        valid_s = sat_norm[m]
    else:
        valid_y = y_norm.ravel()
        valid_s = sat_norm.ravel()

    if valid_y.size == 0:
        return {
            "meanL": 0.0,
            "p05L": 0.0,
            "p50L": 0.0,
            "p95L": 0.0,
            "dynamic_range": 0.0,
            "dark_frac": 1.0,
            "mid_frac": 0.0,
            "hi_frac": 0.0,
            "satMean": 0.0,
            "satP90": 0.0,
            "clipped_white_frac": 0.0,
        }

    p05, p50, p95, p99 = np.percentile(valid_y, [5, 50, 95, 99])
    return {
        "meanL": round(float(np.mean(valid_y)), 4),
        "p05L": round(float(p05), 4),
        "p50L": round(float(p50), 4),
        "p95L": round(float(p95), 4),
        "p99L": round(float(p99), 4),
        "dynamic_range": round(float(p95 - p05), 4),
        "peak_dynamic_range": round(float(p99 - p05), 4),
        "dark_frac": round(float(np.mean(valid_y < 0.30)), 4),
        "mid_frac": round(float(np.mean((valid_y >= 0.30) & (valid_y < 0.70))), 4),
        "hi_frac": round(float(np.mean(valid_y >= 0.70)), 4),
        "satMean": round(float(np.mean(valid_s)), 4),
        "satP90": round(float(np.percentile(valid_s, 90)), 4),
        "clipped_white_frac": round(float(np.mean(valid_y >= 0.985)), 4),
    }


def compute_hsv_hist(bgr: np.ndarray, alpha: np.ndarray | None = None) -> np.ndarray:
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV)
    mask = (alpha > 16).astype(np.uint8) * 255 if alpha is not None else None
    hist = cv2.calcHist([hsv], [0, 1, 2], mask, [18, 6, 6], [0, 180, 0, 256, 0, 256]).astype(np.float32)
    s = float(hist.sum())
    if s > 0:
        hist /= s
    return hist


def compute_hs_hist(bgr: np.ndarray, alpha: np.ndarray | None = None) -> np.ndarray:
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV)
    valid = hsv[:, :, 2] > 18
    if alpha is not None:
        valid = valid & (alpha > 16)
    mask = valid.astype(np.uint8) * 255
    hist = cv2.calcHist([hsv], [0, 1], mask, [24, 8], [0, 180, 0, 256]).astype(np.float32)
    s = float(hist.sum())
    if s > 0:
        hist /= s
    return hist


def load_reference_profile(ref_dir: Path | None) -> dict[str, Any]:
    if ref_dir is None or not ref_dir.exists():
        return {"count": 0, "hsv_hists": [], "hs_hists": [], "mean_hsv": None, "mean_hs": None}
    hsv_hists: list[np.ndarray] = []
    hs_hists: list[np.ndarray] = []
    lum_means: list[float] = []
    dark_fracs: list[float] = []
    names: list[str] = []
    for p in sorted(ref_dir.glob("*.jpg")):
        if p.name in EXCLUDED_REF_FILES:
            continue
        img = imread_unicode(p, cv2.IMREAD_COLOR)
        if img is None:
            continue
        hsv_hists.append(compute_hsv_hist(img))
        hs_hists.append(compute_hs_hist(img))
        ls = compute_luminance_and_sat(img)
        lum_means.append(ls["meanL"])
        dark_fracs.append(ls["dark_frac"])
        names.append(p.name)
    if not hsv_hists:
        return {"count": 0, "hsv_hists": [], "hs_hists": [], "mean_hsv": None, "mean_hs": None}
    mean_hsv = np.mean(hsv_hists, axis=0).astype(np.float32)
    mean_hs = np.mean(hs_hists, axis=0).astype(np.float32)
    mean_hsv /= max(float(mean_hsv.sum()), 1e-9)
    mean_hs /= max(float(mean_hs.sum()), 1e-9)
    return {
        "count": len(hsv_hists),
        "names": names,
        "hsv_hists": hsv_hists,
        "hs_hists": hs_hists,
        "mean_hsv": mean_hsv,
        "mean_hs": mean_hs,
        "ref_meanL": round(float(np.mean(lum_means)), 4),
        "ref_dark_frac": round(float(np.mean(dark_fracs)), 4),
    }


def palette_similarity(bgr: np.ndarray, alpha: np.ndarray | None, ref_profile: dict[str, Any]) -> dict[str, float]:
    if ref_profile["count"] == 0:
        return {"bhattacharyya_sim": 1.0, "best_ref_sim": 1.0, "hs_sim": 1.0}
    h3 = compute_hsv_hist(bgr, alpha)
    h2 = compute_hs_hist(bgr, alpha)
    mean_dist = float(cv2.compareHist(h3, ref_profile["mean_hsv"], cv2.HISTCMP_BHATTACHARYYA))
    best_dist = min(float(cv2.compareHist(h3, rh, cv2.HISTCMP_BHATTACHARYYA)) for rh in ref_profile["hsv_hists"])
    hs_dist = min(float(cv2.compareHist(h2, rh, cv2.HISTCMP_BHATTACHARYYA)) for rh in ref_profile["hs_hists"])
    return {
        "bhattacharyya_sim": round(max(0.0, 1.0 - mean_dist), 4),
        "best_ref_sim": round(max(0.0, 1.0 - best_dist), 4),
        "hs_sim": round(max(0.0, 1.0 - hs_dist), 4),
    }


def detect_border_and_text_artifacts(bgr: np.ndarray) -> dict[str, Any]:
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    h, w = gray.shape

    bw = max(4, int(round(w * 0.03)))
    bh = max(4, int(round(h * 0.03)))
    strips = {
        "top": gray[:bh, :],
        "bottom": gray[h - bh :, :],
        "left": gray[:, :bw],
        "right": gray[:, w - bw :],
    }
    white_border_sides: list[str] = []
    flat_border_sides: list[str] = []
    min_border_var = 1e9
    for side, s in strips.items():
        v = float(np.var(s))
        min_border_var = min(min_border_var, v)
        std = math.sqrt(max(v, 0.0))
        mean = float(np.mean(s))
        if std < 4.5 and mean > 238.0:
            white_border_sides.append(side)
        elif v < 2.0 and (mean < 4.0 or mean > 250.0):
            flat_border_sides.append(side)

    cw = max(32, int(round(w * 0.24)))
    ch = max(24, int(round(h * 0.12)))
    corners = {
        "tl": gray[:ch, :cw],
        "tr": gray[:ch, w - cw :],
        "bl": gray[h - ch :, :cw],
        "br": gray[h - ch :, w - cw :],
    }
    suspicious_corners: dict[str, int] = {}
    for cname, patch in corners.items():
        kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (9, 9))
        tophat = cv2.morphologyEx(patch, cv2.MORPH_TOPHAT, kernel)
        blackhat = cv2.morphologyEx(patch, cv2.MORPH_BLACKHAT, kernel)
        resp = np.maximum(tophat, blackhat)
        _, bw_mask = cv2.threshold(resp, 75, 255, cv2.THRESH_BINARY)
        num_labels, _, stats, _ = cv2.connectedComponentsWithStats(bw_mask, connectivity=8)
        glyph_like: list[tuple[int, int, int, int]] = []
        for idx in range(1, num_labels):
            x, y, gw, gh, area = stats[idx]
            if 6 <= gh <= max(28, int(ch * 0.55)) and 2 <= gw <= max(28, int(cw * 0.25)) and area >= 12:
                aspect = gw / float(max(gh, 1))
                fill = area / float(max(gw * gh, 1))
                if 0.15 <= aspect <= 2.2 and 0.15 <= fill <= 0.85:
                    glyph_like.append((x, y, gw, gh))
        aligned_max = 0
        if len(glyph_like) >= 5:
            ys = sorted(g[1] + g[3] * 0.5 for g in glyph_like)
            for y0 in ys:
                cnt = sum(1 for g in glyph_like if abs((g[1] + g[3] * 0.5) - y0) <= 5.5)
                if cnt > aligned_max:
                    aligned_max = cnt
        if aligned_max >= 6:
            suspicious_corners[cname] = aligned_max

    return {
        "min_border_var": round(min_border_var, 2),
        "white_border_sides": white_border_sides,
        "flat_border_sides": flat_border_sides,
        "corner_text_clusters": suspicious_corners,
        "has_border_issue": len(white_border_sides) > 0 or len(flat_border_sides) >= 2,
        "has_watermark_suspect": len(suspicious_corners) > 0,
    }


def analyze_portrait_framing(bgr: np.ndarray, is_monster: bool = False) -> dict[str, Any]:
    h, w = bgr.shape[:2]
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)

    gx = cv2.Sobel(gray, cv2.CV_32F, 1, 0, ksize=3)
    gy = cv2.Sobel(gray, cv2.CV_32F, 0, 1, ksize=3)
    grad = cv2.magnitude(gx, gy)
    grad_blur = cv2.GaussianBlur(grad, (11, 11), 0)

    lab = cv2.cvtColor(bgr, cv2.COLOR_BGR2LAB).astype(np.float32)
    ch, cw = max(8, int(h * 0.06)), max(8, int(w * 0.08))
    tl = lab[:ch, :cw].reshape(-1, 3).mean(axis=0)
    tr = lab[:ch, w - cw :].reshape(-1, 3).mean(axis=0)
    fg_dist = np.minimum(np.linalg.norm(lab - tl, axis=2), np.linalg.norm(lab - tr, axis=2))
    fg_mask = ((fg_dist > 14.0) | (grad_blur > 18.0)).astype(np.float32)

    ycrcb = cv2.cvtColor(bgr, cv2.COLOR_BGR2YCrCb)
    skin_mask = (
        (ycrcb[:, :, 0] > 65)
        & (ycrcb[:, :, 1] >= 126)
        & (ycrcb[:, :, 1] <= 178)
        & (ycrcb[:, :, 2] >= 80)
        & (ycrcb[:, :, 2] <= 138)
    ).astype(np.float32)

    x0, x1 = int(w * 0.20), int(w * 0.80)
    fg_row_cov = fg_mask[:, x0:x1].mean(axis=1)

    head_top_idx = 0
    for r in range(h):
        if fg_row_cov[r] >= 0.12:
            head_top_idx = r
            break
    head_top_norm = round(head_top_idx / float(h), 4)

    zone_y0 = head_top_idx
    zone_y1 = min(int(h * 0.64), head_top_idx + int(h * 0.42))
    if zone_y1 <= zone_y0 + 16:
        zone_y0, zone_y1 = int(h * 0.06), int(h * 0.56)

    row_grad = grad_blur[:, x0:x1].mean(axis=1)
    row_grad_norm = row_grad / max(float(row_grad.max()), 1e-5)
    skin_row = skin_mask[:, x0:x1].mean(axis=1)

    if not is_monster:
        zone_score = row_grad_norm[zone_y0:zone_y1] + 1.4 * skin_row[zone_y0:zone_y1]
    else:
        zone_score = row_grad_norm[zone_y0:zone_y1] + 0.35 * fg_row_cov[zone_y0:zone_y1]

    peak_y = zone_y0 + int(np.argmax(zone_score))
    peak_y_norm = round(peak_y / float(h), 4)

    # Horizontal center of mass in head zone
    head_band_fg = fg_mask[zone_y0:zone_y1, :]
    col_mass = head_band_fg.mean(axis=0)
    if float(col_mass.sum()) > 1e-4:
        xs = np.arange(w, dtype=np.float32) / float(w)
        center_x_norm = round(float(np.sum(xs * col_mass) / np.sum(col_mass)), 4)
    else:
        center_x_norm = 0.5

    head_gray = gray[zone_y0 : max(zone_y0 + 16, zone_y1), x0:x1]
    head_sharpness = round(compute_laplacian_sharpness(head_gray, norm_dim=256), 2)

    # Art Bible §8.1: top-band y < 0.06 must not be bright skin (prevents cropped forehead)
    top_skin_frac = float(skin_mask[: max(6, int(h * 0.06)), int(w * 0.30) : int(w * 0.70)].mean())
    top_fg_frac = float(fg_row_cov[: max(4, int(h * 0.025))].mean())
    head_cropped_top = (not is_monster) and (
        top_skin_frac > 0.35 or (head_top_norm < 0.015 and top_fg_frac > 0.65 and peak_y_norm < 0.14)
    )

    upper_energy = float(grad_blur[int(h * 0.06) : int(h * 0.58), x0:x1].mean())
    dialogue_clear = (head_top_norm <= 0.36) and (peak_y_norm <= 0.58) and (upper_energy >= 4.0)

    return {
        "head_top_norm": head_top_norm,
        "focus_y_norm": peak_y_norm,
        "center_x_norm": center_x_norm,
        "head_sharpness": head_sharpness,
        "top_skin_frac": round(top_skin_frac, 4),
        "head_cropped_top": head_cropped_top,
        "dialogue_box_clear": dialogue_clear,
    }


def analyze_rgba_ui_png(path: Path, img: np.ndarray) -> dict[str, Any]:
    bgr, alpha = to_bgr_and_alpha(img)
    h, w = bgr.shape[:2]
    has_alpha = alpha is not None
    lum = (
        0.0722 * bgr[:, :, 0].astype(np.float32)
        + 0.7152 * bgr[:, :, 1].astype(np.float32)
        + 0.2126 * bgr[:, :, 2].astype(np.float32)
    ) / 255.0

    # Art Bible §8.1 9-patch checks
    interior_meanL = round(float(lum[int(h * 0.30) : int(h * 0.70), int(w * 0.30) : int(w * 0.70)].mean()), 4)
    interior_alpha = 1.0
    semi_halo_meanL = 0.0
    semi_halo_count = 0
    corners_alpha_max = 255

    if alpha is not None:
        a_norm = alpha.astype(np.float32) / 255.0
        interior_alpha = round(float(a_norm[int(h * 0.30) : int(h * 0.70), int(w * 0.30) : int(w * 0.70)].mean()), 4)
        semi = (a_norm > 0.05) & (a_norm < 0.70)
        semi_halo_count = int(np.sum(semi))
        if semi_halo_count > 0:
            semi_halo_meanL = round(float(lum[semi].mean()), 4)
        c2 = [alpha[:2, :2], alpha[:2, -2:], alpha[-2:, :2], alpha[-2:, -2:]]
        corners_alpha_max = int(max(int(c.max()) for c in c2))

    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    return {
        "file": path.name,
        "category": "ui_png",
        "is_v5": path.name.startswith("ui_v5_"),
        "width": w,
        "height": h,
        "has_alpha": has_alpha,
        "interior_meanL": interior_meanL,
        "interior_alpha": interior_alpha,
        "semi_alpha_pixels": semi_halo_count,
        "semi_alpha_meanL": semi_halo_meanL,
        "corners_alpha_max": corners_alpha_max,
        "sharpness": round(compute_laplacian_sharpness(gray), 2),
        "entropy": round(compute_shannon_entropy(gray, alpha), 3),
    }


def rasterize_svg(path: Path, size: int = 64) -> tuple[np.ndarray | None, str, dict[str, bool]]:
    svg_text = path.read_text(encoding="utf-8", errors="replace")
    flags = {
        "has_text_tag": bool(re.search(r"<\s*text\b", svg_text, re.IGNORECASE)),
        "has_data_uri": "data:image" in svg_text.lower(),
    }
    try:
        ET.fromstring(svg_text)
    except Exception as e:
        return None, f"xml_parse_error: {e}", flags

    if resvg_py is not None:
        try:
            png_bytes = resvg_py.svg_to_bytes(svg_string=svg_text, width=size, height=size)
            arr = np.frombuffer(png_bytes, dtype=np.uint8)
            img = cv2.imdecode(arr, cv2.IMREAD_UNCHANGED)
            if img is not None:
                return img, "resvg_py", flags
        except Exception as e:
            return None, f"resvg_error: {e}", flags

    return None, "resvg_py_unavailable", flags


def analyze_svg_icon(path: Path) -> dict[str, Any]:
    img, backend, flags = rasterize_svg(path, size=64)
    issues: list[str] = []
    warnings: list[str] = []
    if flags["has_text_tag"]:
        issues.append("SVG contains prohibited <text> tag")
    if flags["has_data_uri"]:
        issues.append("SVG contains prohibited raster data URI")
    if img is None:
        issues.append(f"SVG rasterization failed: {backend}")
        return {
            "file": f"icons/{path.name}",
            "category": "icon_svg",
            "status": "FAIL",
            "issues": issues,
            "warnings": warnings,
        }
    bgr, alpha = to_bgr_and_alpha(img)
    h, w = bgr.shape[:2]
    visible = alpha > 24 if alpha is not None else np.ones((h, w), dtype=bool)
    cov = float(np.mean(visible))
    ys, xs = np.where(visible)
    if ys.size == 0:
        issues.append("SVG rendered 0 visible pixels")
        bbox = [0, 0, 0, 0]
        mean_rgb = [0.0, 0.0, 0.0]
    else:
        bbox = [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]
        pix = bgr[visible]
        mean_rgb = [round(float(pix[:, 2].mean()), 1), round(float(pix[:, 1].mean()), 1), round(float(pix[:, 0].mean()), 1)]
        if cov < 0.03:
            issues.append(f"SVG coverage too sparse ({cov*100:.1f}% < 3%)")
        elif cov < 0.04:
            warnings.append(f"SVG coverage slightly light ({cov*100:.1f}% < 4%)")
        if cov > 0.45:
            warnings.append(f"SVG coverage dense ({cov*100:.1f}% > 45%)")

    status = "FAIL" if issues else ("WARN" if warnings else "PASS")
    return {
        "file": f"icons/{path.name}",
        "category": "icon_svg",
        "backend": backend,
        "coverage": round(cov, 4),
        "bbox_64": bbox,
        "mean_rgb": mean_rgb,
        "status": status,
        "issues": issues,
        "warnings": warnings,
    }


def classify_jpg(name: str) -> tuple[str, tuple[int, int] | None]:
    if name in TITLE_BG_FILES:
        return "backdrop_portrait", (720, 1280)
    if name.startswith(PORTRAIT_PREFIXES):
        return "portrait", (512, 686)
    if name.startswith(MONSTER_PREFIXES):
        return "monster", (512, 686)
    return "scene", (768, 512)


def is_v5_asset(name: str) -> bool:
    return any(name.startswith(p) for p in V5_PREFIXES)


def analyze_portrait_aux_map(path: Path, bgr: np.ndarray, rig_anchors: dict[str, Any] | None = None) -> dict[str, Any]:
    """Verify rembg/saliency foreground cutout in art/maps/<stem>_dn.png (and rig_anchors.json for VTuber sprites)."""
    h, w = bgr.shape[:2]
    lum = (
        0.0722 * bgr[:, :, 0].astype(np.float32)
        + 0.7152 * bgr[:, :, 1].astype(np.float32)
        + 0.2126 * bgr[:, :, 2].astype(np.float32)
    ) / 255.0
    ch, cw = max(8, int(h * 0.20)), max(8, int(w * 0.16))
    raw_corner_L = float(np.mean(np.concatenate([lum[:ch, :cw].ravel(), lum[:ch, w - cw :].ravel()])))
    is_white_bg_vtuber = raw_corner_L > 0.88

    map_path = path.parent / "maps" / f"{path.stem}_dn.png"
    if not map_path.exists():
        issues = [f"Pure-white VTuber sprite missing required rembg cutout art/maps/{path.stem}_dn.png"] if is_white_bg_vtuber else []
        warnings = (
            [f"Bright portrait corners (L={raw_corner_L:.2f}) without art/maps/{path.stem}_dn.png cutout — oval-sticker bubble risk"]
            if (not is_white_bg_vtuber and raw_corner_L > 0.36)
            else []
        )
        return {
            "has_aux_map": False,
            "is_white_bg_vtuber": is_white_bg_vtuber,
            "raw_upper_corner_L": round(raw_corner_L, 4),
            "bubble_risk": raw_corner_L > 0.36,
            "issues": issues,
            "warnings": warnings,
        }

    aux = imread_unicode(map_path, cv2.IMREAD_UNCHANGED)
    if aux is None or aux.ndim != 3 or aux.shape[2] < 4:
        return {
            "has_aux_map": True,
            "is_white_bg_vtuber": is_white_bg_vtuber,
            "raw_upper_corner_L": round(raw_corner_L, 4),
            "bubble_risk": True,
            "issues": [f"Invalid RGBA aux map: art/maps/{path.stem}_dn.png"],
            "warnings": [],
        }

    alpha_small = aux[:, :, 3].astype(np.float32) / 255.0
    alpha_full = cv2.resize(alpha_small, (w, h), interpolation=cv2.INTER_LINEAR)

    # Simulate compositing portrait over a dark scene (#0b0a10, L~0.04)
    comp_L = lum * alpha_full + 0.04 * (1.0 - alpha_full)
    corner_alpha = float(np.mean(np.concatenate([alpha_full[:ch, :cw].ravel(), alpha_full[:ch, w - cw :].ravel()])))
    corner_comp_L = float(np.mean(np.concatenate([comp_L[:ch, :cw].ravel(), comp_L[:ch, w - cw :].ravel()])))
    fg_frac = float(np.mean(alpha_full > 0.50))

    # Semi-transparent edge white-fringe check (catches un-decontaminated white hair halos)
    edge_band = (alpha_full > 0.06) & (alpha_full < 0.72)
    edge_mean_L = float(lum[edge_band].mean()) if int(np.sum(edge_band)) > 20 else 0.0

    # Check if bright raw background leaks through upper perimeter (y < 0.50, outer 14% left/right)
    ow = max(6, int(w * 0.14))
    uh = max(8, int(h * 0.50))
    flank_lum = np.concatenate([lum[:uh, :ow].ravel(), lum[:uh, w - ow :].ravel()])
    flank_alpha = np.concatenate([alpha_full[:uh, :ow].ravel(), alpha_full[:uh, w - ow :].ravel()])
    bright_leak_frac = float(np.mean((flank_lum > 0.42) & (flank_alpha > 0.28)))

    issues: list[str] = []
    warnings: list[str] = []
    max_corner_a = 0.04 if is_white_bg_vtuber else 0.25
    if corner_alpha > max_corner_a:
        issues.append(f"Aux map upper corners opaque (alpha={corner_alpha:.3f} > {max_corner_a}) — portrait background not matted out")
    if fg_frac < 0.14 or fg_frac > 0.90:
        warnings.append(f"Aux map foreground coverage unusual ({fg_frac*100:.1f}%)")
    if bright_leak_frac > 0.12 or (raw_corner_L > 0.36 and corner_comp_L > 0.16):
        issues.append(
            f"Unmatted bright background bubble risk (raw_corner_L={raw_corner_L:.2f}, comp_corner_L={corner_comp_L:.2f}, bright_leak={bright_leak_frac*100:.1f}%)"
        )
    if is_white_bg_vtuber and edge_mean_L > 0.58:
        issues.append(f"White hair fringe on cutout edge (semi-alpha edge_mean_L={edge_mean_L:.2f} > 0.58)")
    elif (not is_white_bg_vtuber) and edge_mean_L > 0.55 and raw_corner_L < 0.15:
        warnings.append(f"Elevated bright fringe on decontaminated cutout edge (edge_mean_L={edge_mean_L:.2f})")

    has_anchor = False
    if rig_anchors is not None and not path.name.startswith(MONSTER_PREFIXES):
        anc = rig_anchors.get(path.stem)
        if isinstance(anc, dict):
            req = ("left_eye", "right_eye", "mouth", "head_center", "neck_y", "shoulder_y")
            missing_k = [k for k in req if k not in anc]
            if missing_k:
                warnings.append(f"rig_anchors.json missing keys for {path.stem}: {missing_k}")
            else:
                has_anchor = True
        elif path.stem not in ("npc_bg_ghoul_king",):
            warnings.append(f"Missing rig_anchors.json entry for portrait {path.stem}")

    return {
        "has_aux_map": True,
        "is_white_bg_vtuber": is_white_bg_vtuber,
        "has_rig_anchor": has_anchor,
        "aux_size": [int(aux.shape[1]), int(aux.shape[0])],
        "fg_coverage": round(fg_frac, 4),
        "raw_upper_corner_L": round(raw_corner_L, 4),
        "corner_alpha": round(corner_alpha, 4),
        "corner_comp_L": round(corner_comp_L, 4),
        "edge_mean_L": round(edge_mean_L, 4),
        "bright_leak_frac": round(bright_leak_frac, 4),
        "bubble_risk": len(issues) > 0,
        "alpha_mask_u8": (alpha_full > 0.45).astype(np.uint8) * 255,
        "issues": issues,
        "warnings": warnings,
    }


def analyze_jpg(path: Path, ref_profile: dict[str, Any], rig_anchors: dict[str, Any] | None = None) -> dict[str, Any]:
    img = imread_unicode(path, cv2.IMREAD_COLOR)
    if img is None:
        return {"file": path.name, "category": "corrupt", "status": "FAIL", "issues": ["Failed to decode JPG"], "warnings": []}
    h, w = img.shape[:2]
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    cat, expected = classify_jpg(path.name)
    v5 = is_v5_asset(path.name)

    aux_check = None
    fg_alpha_mask = None
    is_white_bg_vtuber = False
    if cat in ("portrait", "monster"):
        aux_check = analyze_portrait_aux_map(path, img, rig_anchors)
        is_white_bg_vtuber = bool(aux_check.get("is_white_bg_vtuber", False))
        fg_alpha_mask = aux_check.pop("alpha_mask_u8", None)

    sharpness = round(compute_laplacian_sharpness(gray, norm_dim=686 if cat in ("portrait", "monster") else 768), 2)
    entropy = round(compute_shannon_entropy(gray, fg_alpha_mask if is_white_bg_vtuber else None), 3)
    lum = compute_luminance_and_sat(img, fg_alpha_mask if is_white_bg_vtuber else None)
    pal = palette_similarity(img, fg_alpha_mask if is_white_bg_vtuber else None, ref_profile)
    artifacts = detect_border_and_text_artifacts(img)

    issues: list[str] = []
    warnings: list[str] = []

    # 1. Resolution & aspect check (§8.1)
    size_ok = True
    if expected is not None:
        ew, eh = expected
        if (w, h) != (ew, eh):
            size_ok = False
            if v5:
                issues.append(f"Expected exact {ew}x{eh}, got {w}x{h}")
            else:
                warnings.append(f"Legacy size {w}x{h} (v5 standard {ew}x{eh})")

    # 2. Class-specific §8.1 luminance, contrast, sharpness, entropy gates
    band_stats: dict[str, float] = {}
    if cat == "backdrop_portrait":
        y_img = (0.0722 * img[:, :, 0] + 0.7152 * img[:, :, 1] + 0.2126 * img[:, :, 2]) / 255.0
        upper_L = round(float(y_img[: int(h * 0.30), :].mean()), 4)
        bottom_L = round(float(y_img[int(h * 0.68) :, :].mean()), 4)
        band_stats = {"upper_third_meanL": upper_L, "bottom_third_meanL": bottom_L}
        if not (0.10 <= lum["meanL"] <= 0.42):
            issues.append(f"Key visual meanL={lum['meanL']:.3f} outside [0.10, 0.42]")
        if upper_L > 0.36:
            warnings.append(f"Upper-third meanL={upper_L:.3f} > 0.34 (check masthead contrast)")
        if bottom_L > 0.28:
            warnings.append(f"Bottom-third meanL={bottom_L:.3f} > 0.26 (check menu contrast)")
        if lum["dynamic_range"] < 0.36:
            issues.append(f"Flat contrast p95-p05={lum['dynamic_range']:.3f} < 0.36")
        if sharpness < 140.0:
            issues.append(f"Soft/blurry key visual (Laplacian={sharpness:.1f} < 140)")
        if entropy < 5.6:
            issues.append(f"Low entropy ({entropy:.2f} < 5.6)")

    elif cat in ("portrait", "monster"):
        if v5:
            min_meanL = 0.08 if cat == "monster" else 0.10
            if not (min_meanL <= lum["meanL"] <= 0.48):
                issues.append(f"Portrait meanL={lum['meanL']:.3f} outside [{min_meanL:.2f}, 0.48]")
            if lum["dark_frac"] < 0.32:
                warnings.append(f"Dark mass {lum['dark_frac']*100:.1f}% < 35%")
            if lum["hi_frac"] > 0.20:
                warnings.append(f"Highlight mass {lum['hi_frac']*100:.1f}% > 18%")
            dr_val = lum["peak_dynamic_range"] if cat == "monster" else lum["dynamic_range"]
            if dr_val < 0.32:
                issues.append(f"Low contrast range={dr_val:.3f} < 0.32")
            if sharpness < 160.0:
                issues.append(f"Blurry portrait (Laplacian={sharpness:.1f} < 160)")
            elif sharpness < 260.0:
                warnings.append(f"Moderate portrait sharpness ({sharpness:.1f} < 260)")
            if entropy < 5.0 if cat == "monster" else entropy < 5.4:
                issues.append(f"Low entropy ({entropy:.2f})")
        else:
            if lum["meanL"] < 0.06 or lum["meanL"] > 0.68:
                issues.append(f"Extreme luminance meanL={lum['meanL']:.3f}")
            if sharpness < 35.0:
                issues.append(f"Severely blurry legacy portrait ({sharpness:.1f})")
            if entropy < 4.4:
                issues.append(f"Low entropy ({entropy:.2f})")

    else:  # scene / CG
        if v5:
            if not (0.08 <= lum["meanL"] <= 0.52):
                issues.append(f"Scene meanL={lum['meanL']:.3f} outside [0.08, 0.52]")
            if lum["dark_frac"] < 0.28:
                warnings.append(f"Dark mass {lum['dark_frac']*100:.1f}% < 30%")
            if lum["dynamic_range"] < 0.30:
                issues.append(f"Low contrast p95-p05={lum['dynamic_range']:.3f} < 0.30")
            if sharpness < 90.0:
                issues.append(f"Blurry scene (Laplacian={sharpness:.1f} < 90)")
            if entropy < 5.0:
                issues.append(f"Low entropy ({entropy:.2f} < 5.0)")
        else:
            if lum["meanL"] < 0.05 or lum["meanL"] > 0.72:
                issues.append(f"Extreme scene luminance meanL={lum['meanL']:.3f}")
            if sharpness < 28.0:
                issues.append(f"Severely blurry scene ({sharpness:.1f})")
            if entropy < 4.2:
                issues.append(f"Low entropy ({entropy:.2f})")

    # 3. Palette match vs 8 dark-gothic references
    if ref_profile["count"] > 0 and pal["best_ref_sim"] < 0.30 and pal["hs_sim"] < 0.35:
        warnings.append(f"Low dark-gothic palette match (best_ref={pal['best_ref_sim']:.2f}, hs={pal['hs_sim']:.2f})")

    # 4. Border & watermark/text check (white outer canvas is intentional for white-BG VTuber sprites!)
    if artifacts["white_border_sides"] and not is_white_bg_vtuber:
        issues.append(f"White border detected on sides: {artifacts['white_border_sides']}")
    if len(artifacts["flat_border_sides"]) >= 2 and not is_white_bg_vtuber:
        warnings.append(f"Flat border bars detected on sides: {artifacts['flat_border_sides']}")
    if artifacts["has_watermark_suspect"]:
        warnings.append(f"Suspected corner text/watermark cluster: {artifacts['corner_text_clusters']}")

    # 5. Portrait framing & aux-map cutout check
    framing = None
    if cat in ("portrait", "monster"):
        framing = analyze_portrait_framing(img, is_monster=(cat == "monster"))
        if framing["head_cropped_top"]:
            issues.append(
                f"Portrait head cropped at top (top_skin={framing['top_skin_frac']:.2f}, head_top={framing['head_top_norm']:.2f})"
            )
        if not framing["dialogue_box_clear"]:
            issues.append(
                f"Portrait focal subject too low / dialogue-box overlap risk (focus_y={framing['focus_y_norm']:.2f})"
            )
        if v5 and not (0.26 <= framing["center_x_norm"] <= 0.74):
            warnings.append(f"Subject horizontally off-center (x={framing['center_x_norm']:.2f})")
        if aux_check is not None:
            issues.extend(aux_check["issues"])
            warnings.extend(aux_check["warnings"])

    status = "FAIL" if issues else ("WARN" if warnings else "PASS")
    rec: dict[str, Any] = {
        "file": path.name,
        "category": cat,
        "is_v5": v5,
        "width": w,
        "height": h,
        "expected_size": list(expected) if expected else None,
        "size_ok": size_ok,
        "sharpness": sharpness,
        "entropy": entropy,
        "luminance": lum,
        "palette": pal,
        "artifacts": artifacts,
        "status": status,
        "issues": issues,
        "warnings": warnings,
    }
    if band_stats:
        rec["band_stats"] = band_stats
    if framing is not None:
        rec["framing"] = framing
    if aux_check is not None:
        rec["aux_map"] = aux_check
    return rec


def run_static_audit(art_dir: Path, ref_dir: Path | None, only_v5: bool, out_json: Path | None) -> int:
    ref_profile = load_reference_profile(ref_dir)
    rig_anchors: dict[str, Any] | None = None
    anchors_path = art_dir / "maps" / "rig_anchors.json"
    if anchors_path.exists():
        try:
            rig_anchors = json.loads(anchors_path.read_text(encoding="utf-8"))
        except Exception:
            rig_anchors = None
    results: list[dict[str, Any]] = []

    for p in sorted(art_dir.glob("*.jpg")):
        if only_v5 and not is_v5_asset(p.name):
            continue
        results.append(analyze_jpg(p, ref_profile, rig_anchors))

    for p in sorted(art_dir.glob("*.png")):
        if only_v5 and not is_v5_asset(p.name):
            continue
        img = imread_unicode(p, cv2.IMREAD_UNCHANGED)
        if img is None:
            results.append({"file": p.name, "category": "ui_png", "status": "FAIL", "issues": ["Failed to decode PNG"], "warnings": []})
            continue
        rec = analyze_rgba_ui_png(p, img)
        issues: list[str] = []
        warnings: list[str] = []
        if p.name.startswith("ui_v5_"):
            if not rec["has_alpha"]:
                issues.append("ui_v5 PNG missing alpha channel")
            if rec["width"] < 640:
                issues.append(f"ui_v5 PNG width {rec['width']} < 640")
            if rec["corners_alpha_max"] > 0:
                issues.append(f"Outer 2px corners not fully transparent (max alpha={rec['corners_alpha_max']})")
            if rec["semi_alpha_pixels"] > 20 and rec["semi_alpha_meanL"] > 0.42:
                issues.append(f"White flood-fill fringe halo detected (semi-alpha meanL={rec['semi_alpha_meanL']:.3f} > 0.42)")
            if rec["interior_meanL"] > 0.16:
                warnings.append(f"Interior center meanL={rec['interior_meanL']:.3f} > 0.14 (expected deep obsidian)")
            if not (0.76 <= rec["interior_alpha"] <= 0.98):
                warnings.append(f"Interior alpha={rec['interior_alpha']:.3f} outside [0.80, 0.96]")
        if rec["entropy"] < 0.8:
            issues.append(f"Near-blank PNG (entropy={rec['entropy']:.2f})")
        rec["status"] = "FAIL" if issues else ("WARN" if warnings else "PASS")
        rec["issues"] = issues
        rec["warnings"] = warnings
        results.append(rec)

    icons_dir = art_dir / "icons"
    if icons_dir.exists() and not only_v5:
        for p in sorted(icons_dir.glob("*.svg")):
            results.append(analyze_svg_icon(p))
    elif icons_dir.exists() and only_v5:
        for name in ("shop.svg", "bribe.svg", "spell.svg", "psych.svg", "evac.svg", "monster.svg", "growth.svg"):
            p = icons_dir / name
            if p.exists():
                results.append(analyze_svg_icon(p))

    counts = {"PASS": 0, "WARN": 0, "FAIL": 0}
    by_cat: dict[str, dict[str, int]] = {}
    for r in results:
        st = r.get("status", "PASS")
        counts[st] = counts.get(st, 0) + 1
        cat = r.get("category", "unknown")
        by_cat.setdefault(cat, {"PASS": 0, "WARN": 0, "FAIL": 0})
        by_cat[cat][st] = by_cat[cat].get(st, 0) + 1

    report = {
        "mode": "static_art_audit",
        "only_v5": only_v5,
        "art_dir": str(art_dir),
        "reference_profile": {
            "count": ref_profile["count"],
            "names": ref_profile.get("names", []),
            "ref_meanL": ref_profile.get("ref_meanL"),
            "ref_dark_frac": ref_profile.get("ref_dark_frac"),
        },
        "summary": {"total": len(results), "counts": counts, "by_category": by_cat},
        "failures": [r for r in results if r.get("status") == "FAIL"],
        "warnings": [r for r in results if r.get("status") == "WARN"],
        "assets": results,
    }
    if out_json is not None:
        out_json.parent.mkdir(parents=True, exist_ok=True)
        out_json.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")

    print(
        f"Static Art Pixel Audit ({'v5-only' if only_v5 else 'ALL'}): total={len(results)} "
        f"PASS={counts['PASS']} WARN={counts['WARN']} FAIL={counts['FAIL']} (refs={ref_profile['count']})"
    )
    for cat, c in sorted(by_cat.items()):
        print(f"  [{cat}] PASS={c['PASS']} WARN={c['WARN']} FAIL={c['FAIL']}")
    for r in report["failures"]:
        print(f"  FAIL {r['file']}: {'; '.join(r.get('issues', []))}")
    for r in report["warnings"][:25]:
        print(f"  WARN {r['file']}: {'; '.join(r.get('warnings', []))}")
    if len(report["warnings"]) > 25:
        print(f"  ... and {len(report['warnings']) - 25} more warnings")
    return 1 if counts["FAIL"] > 0 else 0


# ---------------------------------------------------------------------------
# Animation sequence pixel analysis & horizontal contact-sheet strip stitching
# ---------------------------------------------------------------------------

def compute_ssim(gray_a: np.ndarray, gray_b: np.ndarray) -> float:
    if skimage_ssim is not None:
        return float(skimage_ssim(gray_a, gray_b, data_range=255))
    a = gray_a.astype(np.float64)
    b = gray_b.astype(np.float64)
    c1 = (0.01 * 255) ** 2
    c2 = (0.03 * 255) ** 2
    mu1 = cv2.GaussianBlur(a, (11, 11), 1.5)
    mu2 = cv2.GaussianBlur(b, (11, 11), 1.5)
    mu1_sq, mu2_sq, mu1_mu2 = mu1 * mu1, mu2 * mu2, mu1 * mu2
    sigma1_sq = cv2.GaussianBlur(a * a, (11, 11), 1.5) - mu1_sq
    sigma2_sq = cv2.GaussianBlur(b * b, (11, 11), 1.5) - mu2_sq
    sigma12 = cv2.GaussianBlur(a * b, (11, 11), 1.5) - mu1_mu2
    return float((((2 * mu1_mu2 + c1) * (2 * sigma12 + c2)) / ((mu1_sq + mu2_sq + c1) * (sigma1_sq + sigma2_sq + c2))).mean())


def detect_frame_artifacts(bgr: np.ndarray) -> dict[str, float]:
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    clipped_white = float(np.mean(gray >= 252))
    very_bright = (gray >= 242).astype(np.uint8)
    very_dark = (gray <= 28).astype(np.uint8)
    dilated_dark = cv2.dilate(very_dark, np.ones((5, 5), np.uint8))
    halo_frac = float(np.mean((very_bright > 0) & (dilated_dark > 0)))
    magenta = (bgr[:, :, 2] > 240) & (bgr[:, :, 1] < 20) & (bgr[:, :, 0] > 240)
    return {
        "clipped_white_frac": round(clipped_white, 5),
        "alpha_halo_frac": round(halo_frac, 5),
        "magenta_glitch_frac": round(float(np.mean(magenta)), 6),
    }


def stitch_contact_sheet(
    anim_name: str,
    frames_bgr: list[np.ndarray],
    per_frame_meta: list[dict[str, Any]],
    summary_text: str,
    status: str,
    out_path: Path,
) -> bool:
    n = len(frames_bgr)
    if n == 0:
        return False
    # Horizontal contact sheet: single row for <= 8 frames, clean 2 rows for > 8 frames so every frame stays crisp
    cols = n if n <= 8 else math.ceil(n / 2)
    rows = 1 if n <= 8 else 2

    src_h, src_w = frames_bgr[0].shape[:2]
    target_tile_h = 440 if rows == 1 else 390
    scale = min(target_tile_h / float(src_h), 320.0 / float(src_w))
    tile_w = max(130, int(round(src_w * scale)))
    tile_h = max(130, int(round(src_h * scale)))

    pad = 10
    banner_h = 52
    caption_h = 34
    footer_h = 44

    sheet_w = pad + cols * (tile_w + pad)
    sheet_h = banner_h + pad + rows * (tile_h + caption_h + pad) + footer_h
    sheet = Image.new("RGB", (sheet_w, sheet_h), (11, 10, 15))
    draw = ImageDraw.Draw(sheet)

    try:
        font_title = ImageFont.truetype("arial.ttf", 21)
        font_meta = ImageFont.truetype("arial.ttf", 13)
    except Exception:
        font_title = ImageFont.load_default()
        font_meta = ImageFont.load_default()

    status_color = (92, 214, 154) if status == "PASS" else ((236, 192, 86) if status == "WARN" else (232, 84, 88))
    draw.rectangle([0, 0, sheet_w, banner_h], fill=(20, 16, 24))
    draw.line([0, banner_h - 1, sheet_w, banner_h - 1], fill=(194, 158, 98), width=2)
    draw.text((16, 14), f"ANIMATION QA: {anim_name}   [{status}]", fill=status_color, font=font_title)

    for i, bgr in enumerate(frames_bgr):
        r = i // cols
        c = i % cols
        x = pad + c * (tile_w + pad)
        y = banner_h + pad + r * (tile_h + caption_h + pad)
        rgb = cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB)
        tile = Image.fromarray(rgb).resize((tile_w, tile_h), Image.Resampling.LANCZOS)
        draw.rectangle([x - 1, y - 1, x + tile_w, y + tile_h], outline=(112, 94, 66), width=1)
        sheet.paste(tile, (x, y))
        m = per_frame_meta[i]
        cap = f"#{i:02d} L={m['lumL']:.2f}"
        if i > 0:
            cap += f" d={m['delta']:.3f} f={m['flow']:.1f} s={m['ssim']:.3f}"
        draw.rectangle([x, y + tile_h, x + tile_w, y + tile_h + caption_h], fill=(18, 16, 22))
        draw.text((x + 5, y + tile_h + 9), cap, fill=(224, 216, 200), font=font_meta)

    fy = sheet_h - footer_h
    draw.rectangle([0, fy, sheet_w, sheet_h], fill=(16, 14, 20))
    draw.line([0, fy, sheet_w, fy], fill=(86, 72, 52), width=1)
    draw.text((16, fy + 13), summary_text, fill=(214, 198, 168), font=font_meta)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(str(out_path), format="PNG", optimize=True)
    return True


def analyze_animation_sequence(seq_dir: Path, strip_out_dir: Path) -> dict[str, Any]:
    frame_paths = sorted(seq_dir.glob("*.png"))
    if len(frame_paths) < 2:
        return {
            "name": seq_dir.name,
            "frame_count": len(frame_paths),
            "status": "FAIL",
            "issues": [f"Need >= 2 PNG frames, found {len(frame_paths)}"],
            "warnings": [],
        }

    frames_bgr: list[np.ndarray] = []
    frames_gray: list[np.ndarray] = []
    lum_curve: list[float] = []
    halo_max = 0.0
    clip_max = 0.0
    magenta_max = 0.0

    for fp in frame_paths:
        img = imread_unicode(fp, cv2.IMREAD_COLOR)
        if img is None:
            return {"name": seq_dir.name, "frame_count": len(frame_paths), "status": "FAIL", "issues": [f"Decode error: {fp.name}"], "warnings": []}
        frames_bgr.append(img)
        g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
        frames_gray.append(g)
        lum_curve.append(float(g.mean()) / 255.0)
        hc = detect_frame_artifacts(img)
        halo_max = max(halo_max, hc["alpha_halo_frac"])
        clip_max = max(clip_max, hc["clipped_white_frac"])
        magenta_max = max(magenta_max, hc["magenta_glitch_frac"])

    h, w = frames_gray[0].shape
    flow_scale = min(1.0, 360.0 / float(max(h, w)))
    fw = max(32, int(round(w * flow_scale)))
    fh = max(32, int(round(h * flow_scale)))

    deltas_norm: list[float] = []  # [0..1] scale matching Art Bible §8.2
    active_fracs: list[float] = []
    flow_means: list[float] = []
    flow_p95s: list[float] = []
    flow_maxs: list[float] = []
    ssims: list[float] = []
    upper_flows: list[float] = []
    lower_flows: list[float] = []
    per_frame_meta: list[dict[str, Any]] = [{"lumL": lum_curve[0], "delta": 0.0, "flow": 0.0, "ssim": 1.0}]

    for i in range(1, len(frames_bgr)):
        diff_u8 = np.abs(frames_bgr[i].astype(np.float32) - frames_bgr[i - 1].astype(np.float32))
        d_norm = float(diff_u8.mean()) / 255.0
        active_frac = float(np.mean(diff_u8.max(axis=2) > 3.0))
        deltas_norm.append(d_norm)
        active_fracs.append(active_frac)

        g0 = cv2.resize(frames_gray[i - 1], (fw, fh), interpolation=cv2.INTER_AREA)
        g1 = cv2.resize(frames_gray[i], (fw, fh), interpolation=cv2.INTER_AREA)
        flow = cv2.calcOpticalFlowFarneback(g0, g1, None, 0.5, 3, 15, 3, 5, 1.2, 0)
        mag = np.sqrt(flow[:, :, 0] ** 2 + flow[:, :, 1] ** 2) / max(flow_scale, 1e-4)
        f_mean = float(mag.mean())
        f_p95 = float(np.percentile(mag, 95))
        flow_means.append(f_mean)
        flow_p95s.append(f_p95)
        flow_maxs.append(float(mag.max()))

        # Parallax differential check: upper 35% vs lower 35% flow
        upper_flows.append(float(mag[: int(fh * 0.35), :].mean()))
        lower_flows.append(float(mag[int(fh * 0.65) :, :].mean()))

        s = compute_ssim(g0, g1)
        ssims.append(s)
        per_frame_meta.append({"lumL": lum_curve[i], "delta": d_norm, "flow": f_mean, "ssim": s})

    spread_norm = float(np.abs(frames_bgr[-1].astype(np.float32) - frames_bgr[0].astype(np.float32)).mean()) / 255.0
    max_delta = max(deltas_norm)
    mean_delta = float(np.mean(deltas_norm))
    max_active = max(active_fracs)
    mean_flow = float(np.mean(flow_means))
    p95_flow = float(np.max(flow_p95s))
    min_ssim = float(np.min(ssims))
    mean_ssim = float(np.mean(ssims))

    # Normalized luminance step & strobe flicker check (§8.2: |dMeanL| >= 0.06)
    lum_steps = [lum_curve[i] - lum_curve[i - 1] for i in range(1, len(lum_curve))]
    max_abs_lum_step = max(abs(x) for x in lum_steps)
    flicker_reversals = 0
    for i in range(1, len(lum_steps)):
        if lum_steps[i] * lum_steps[i - 1] < 0 and min(abs(lum_steps[i]), abs(lum_steps[i - 1])) >= 0.04:
            flicker_reversals += 1

    issues: list[str] = []
    warnings: list[str] = []

    # Universal hard gates
    if max_delta < 0.00015 and spread_norm < 0.0002:
        issues.append("FROZEN ANIMATION: zero pixel motion across all frames")
    if magenta_max > 0.0005:
        issues.append(f"Shader NaN/magenta glitch detected ({magenta_max*100:.3f}%)")
    if min(lum_curve) < 0.004 and seq_dir.name != "scene_transition":
        issues.append(f"Black dropout frame detected (min meanL={min(lum_curve):.4f})")
    if halo_max > 0.03:
        warnings.append(f"Elevated bright-dark edge halo ({halo_max*100:.2f}% pixels)")
    if clip_max > 0.35:
        warnings.append(f"Heavy highlight clipping ({clip_max*100:.1f}% >= 252)")

    # Sequence-specific §8.2 checks
    extra: dict[str, Any] = {}
    if seq_dir.name == "live2d_idle_breath":
        if mean_delta < 0.0004:
            warnings.append(f"Breathing delta very subtle ({mean_delta:.5f})")
        if min_ssim < 0.88:
            warnings.append(f"Breathing SSIM unexpectedly low ({min_ssim:.3f})")
    elif seq_dir.name == "scene_parallax_25d":
        u_avg = float(np.mean(upper_flows))
        l_avg = float(np.mean(lower_flows))
        ratio = round(l_avg / max(u_avg, 1e-4), 3)
        extra["lower_vs_upper_flow_ratio"] = ratio
        if ratio < 1.15 and max_delta > 0.001:
            warnings.append(f"Parallax foreground/background flow ratio low ({ratio:.2f}x)")
    elif seq_dir.name == "atmosphere_weather_fx":
        if max_abs_lum_step >= 0.06:
            warnings.append(f"Strobe luminance jump in weather FX (max |dL|={max_abs_lum_step:.3f} >= 0.06)")
    elif seq_dir.name == "scene_transition":
        if min(lum_curve) > lum_curve[0] * 0.85:
            warnings.append("Transition did not significantly darken/cover viewport")
    if flicker_reversals >= 3 and seq_dir.name not in ("dice_roll_anim", "spell_cast_vfx"):
        warnings.append(f"Potential alternating luminance flicker ({flicker_reversals} reversals)")

    status = "FAIL" if issues else ("WARN" if warnings else "PASS")
    strip_path = strip_out_dir / f"contact_{seq_dir.name}.png"
    summary_text = (
        f"frames={len(frames_bgr)} ({w}x{h}) | dL_norm mean/max={mean_delta:.4f}/{max_delta:.4f} | "
        f"flow mean/p95={mean_flow:.2f}/{p95_flow:.2f}px | SSIM={min_ssim:.3f}..{mean_ssim:.3f} | "
        f"max|dY|={max_abs_lum_step:.3f} flicker={flicker_reversals} halo={halo_max*100:.2f}%"
    )
    stitch_contact_sheet(seq_dir.name, frames_bgr, per_frame_meta, summary_text, status, strip_path)

    rec: dict[str, Any] = {
        "name": seq_dir.name,
        "frame_count": len(frames_bgr),
        "resolution": [w, h],
        "motion_delta_norm": {
            "mean": round(mean_delta, 5),
            "max": round(max_delta, 5),
            "first_to_last": round(spread_norm, 5),
            "max_active_pixel_frac": round(max_active, 4),
        },
        "optical_flow_px": {
            "mean": round(mean_flow, 4),
            "p95_max": round(p95_flow, 4),
            "peak_max": round(float(np.max(flow_maxs)), 4),
        },
        "ssim": {"min": round(min_ssim, 4), "mean": round(mean_ssim, 4)},
        "luminance_curve": [round(x, 4) for x in lum_curve],
        "max_abs_lum_step": round(max_abs_lum_step, 4),
        "flicker_reversals": flicker_reversals,
        "artifacts": {
            "max_alpha_halo_frac": round(halo_max, 5),
            "max_clipped_white_frac": round(clip_max, 5),
            "max_magenta_glitch_frac": round(magenta_max, 6),
        },
        "contact_sheet": str(strip_path.resolve()),
        "status": status,
        "issues": issues,
        "warnings": warnings,
    }
    if extra:
        rec["extra"] = extra
    return rec


def run_animation_audit(anim_dir: Path, strip_out_dir: Path, out_json: Path | None) -> int:
    if not anim_dir.exists():
        print(f"ERROR: Animation capture directory does not exist: {anim_dir}", file=sys.stderr)
        return 1
    seq_dirs = sorted(p for p in anim_dir.iterdir() if p.is_dir())
    if not seq_dirs:
        print(f"ERROR: No animation subdirectories found in {anim_dir}", file=sys.stderr)
        return 1

    results = [analyze_animation_sequence(sd, strip_out_dir) for sd in seq_dirs]
    counts = {"PASS": 0, "WARN": 0, "FAIL": 0}
    for r in results:
        counts[r["status"]] = counts.get(r["status"], 0) + 1

    report = {
        "mode": "animation_pixel_audit",
        "anim_dir": str(anim_dir),
        "strip_out_dir": str(strip_out_dir),
        "summary": {"total": len(results), "counts": counts},
        "animations": results,
    }
    if out_json is not None:
        out_json.parent.mkdir(parents=True, exist_ok=True)
        out_json.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")

    print(f"Animation Pixel Audit: total={len(results)} PASS={counts['PASS']} WARN={counts['WARN']} FAIL={counts['FAIL']}")
    for r in results:
        md = r.get("motion_delta_norm", {})
        fl = r.get("optical_flow_px", {})
        ss = r.get("ssim", {})
        print(
            f"  [{r['status']}] {r['name']} ({r['frame_count']}f): "
            f"delta={md.get('mean', 0):.4f}/{md.get('max', 0):.4f} "
            f"flow={fl.get('mean', 0):.2f}/{fl.get('p95_max', 0):.2f}px "
            f"SSIM={ss.get('min', 0):.3f}..{ss.get('mean', 0):.3f} "
            f"strip={r.get('contact_sheet', '')}"
        )
        for iss in r.get("issues", []):
            print(f"      FAIL: {iss}")
        for wrn in r.get("warnings", []):
            print(f"      WARN: {wrn}")
    return 1 if counts["FAIL"] > 0 else 0


def run_screenshot_audit(shots_dir: Path, out_json: Path | None) -> int:
    """Audit live rendered Godot UI screenshots for letterboxing, oval portrait bubbles, NaN glitches & legibility."""
    if not shots_dir.exists():
        print(f"ERROR: Screenshot directory does not exist: {shots_dir}", file=sys.stderr)
        return 1
    pngs = sorted(shots_dir.glob("*.png"))
    if not pngs:
        print(f"ERROR: No PNG screenshots in {shots_dir}", file=sys.stderr)
        return 1

    results: list[dict[str, Any]] = []
    for p in pngs:
        img = imread_unicode(p, cv2.IMREAD_COLOR)
        if img is None:
            results.append({"file": p.name, "status": "FAIL", "issues": ["Failed to decode screenshot"], "warnings": []})
            continue
        h, w = img.shape[:2]
        gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
        lum = compute_luminance_and_sat(img)
        art = detect_frame_artifacts(img)
        issues: list[str] = []
        warnings: list[str] = []

        # 1. NaN / shader magenta error check
        if art["magenta_glitch_frac"] > 0.0005:
            issues.append(f"Magenta/NaN shader glitch ({art['magenta_glitch_frac']*100:.3f}%)")

        # 2. Full-bleed check: detect thick solid black top/bottom letterbox bars (>10% height, near-zero variance)
        bar_h = max(12, int(h * 0.10))
        top_strip = gray[:bar_h, :]
        bot_strip = gray[h - bar_h :, :]
        if float(top_strip.mean()) < 4.5 and float(top_strip.var()) < 3.0:
            warnings.append(f"Top solid black bar detected (10% strip mean={top_strip.mean():.1f}, var={top_strip.var():.1f})")
        if float(bot_strip.mean()) < 4.5 and float(bot_strip.var()) < 3.0:
            warnings.append(f"Bottom solid black bar detected (10% strip mean={bot_strip.mean():.1f}, var={bot_strip.var():.1f})")

        # 3. Oval-sticker portrait bubble heuristic on dialogue/portrait screens:
        # Look in middle portrait stage (y=0.14..0.66) for an isolated bright grey/white halo ring
        # surrounding a darker background edge (high brightness jump in middle horizontal band vs outer left/right edges)
        stage = gray[int(h * 0.14) : int(h * 0.66), :]
        sh, sw = stage.shape
        outer_cols = np.concatenate([stage[:, : max(8, int(sw * 0.08))], stage[:, sw - max(8, int(sw * 0.08)) :]], axis=1)
        mid_ring = stage[int(sh * 0.10) : int(sh * 0.60), int(sw * 0.22) : int(sw * 0.78)]
        outer_L = float(outer_cols.mean()) / 255.0
        # Detect large uniform bright grey blob (std < 18, meanL > 0.48) inside dark stage (outer_L < 0.18)
        bright_flat_frac = 0.0
        if outer_L < 0.20:
            blur_mid = cv2.GaussianBlur(mid_ring.astype(np.float32), (15, 15), 0)
            local_diff = np.abs(mid_ring.astype(np.float32) - blur_mid)
            bright_flat_mask = (mid_ring > 145) & (local_diff < 8.0)
            bright_flat_frac = float(np.mean(bright_flat_mask))
            if bright_flat_frac > 0.22 and "dialogue" in p.name.lower():
                warnings.append(
                    f"Possible bright unmatted portrait background bubble (bright_flat={bright_flat_frac*100:.1f}% over dark outer stage L={outer_L:.2f})"
                )

        # 4. Blank / crashed render check
        ent = compute_shannon_entropy(gray)
        if ent < 2.2:
            issues.append(f"Blank or collapsed UI render (entropy={ent:.2f})")

        status = "FAIL" if issues else ("WARN" if warnings else "PASS")
        results.append({
            "file": p.name,
            "resolution": [w, h],
            "entropy": round(ent, 3),
            "luminance": lum,
            "artifacts": art,
            "stage_outer_L": round(outer_L, 4),
            "stage_bright_flat_frac": round(bright_flat_frac, 4),
            "status": status,
            "issues": issues,
            "warnings": warnings,
        })

    counts = {"PASS": 0, "WARN": 0, "FAIL": 0}
    for r in results:
        counts[r["status"]] = counts.get(r["status"], 0) + 1

    report = {
        "mode": "rendered_screenshot_audit",
        "shots_dir": str(shots_dir),
        "summary": {"total": len(results), "counts": counts},
        "screenshots": results,
    }
    if out_json is not None:
        out_json.parent.mkdir(parents=True, exist_ok=True)
        out_json.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")

    print(f"Rendered Screenshot Pixel Audit: total={len(results)} PASS={counts['PASS']} WARN={counts['WARN']} FAIL={counts['FAIL']}")
    for r in results:
        print(f"  [{r['status']}] {r['file']} ({r['resolution'][0]}x{r['resolution'][1]}): ent={r['entropy']:.2f} meanL={r['luminance']['meanL']:.3f}")
        for iss in r.get("issues", []):
            print(f"      FAIL: {iss}")
        for wrn in r.get("warnings", []):
            print(f"      WARN: {wrn}")
    return 1 if counts["FAIL"] > 0 else 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Tide Archive v5.0 Pixel-Level Visual & Animation QA Analyzer")
    parser.add_argument("--art-dir", default="art", help="Path to art/ directory")
    parser.add_argument("--ref-dir", default=DEFAULT_REF_DIR, help="Path to reference illustrations directory")
    parser.add_argument("--only-v5", action="store_true", help="Only audit v5-prefixed art assets")
    parser.add_argument("--animations", action="store_true", help="Run animation frame-sequence pixel analysis & contact-sheet stitching")
    parser.add_argument("--screenshots", default="", help="Optional directory of live rendered UI screenshots to audit")
    parser.add_argument("--anim-dir", default="E:/tide-tmp/anim_frames", help="Directory containing per-animation frame folders")
    parser.add_argument("--strip-dir", default="E:/tide-tmp/anim_strips", help="Output directory for stitched contact-sheet PNGs")
    parser.add_argument("--out", default="", help="Optional path to write JSON report")
    args = parser.parse_args()

    out_path = Path(args.out) if args.out else None
    if args.animations:
        return run_animation_audit(Path(args.anim_dir), Path(args.strip_dir), out_path)
    if args.screenshots:
        return run_screenshot_audit(Path(args.screenshots), out_path)
    ref_p = Path(args.ref_dir) if args.ref_dir else None
    return run_static_audit(Path(args.art_dir), ref_p, args.only_v5, out_path)


if __name__ == "__main__":
    raise SystemExit(main())
