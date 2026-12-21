"""Detect exact normalized 2D Anime Live2D rig anchors for Tide Archive v5.0 portraits.
Uses lineart-sealed anime face oval segmentation + symmetric twin-eye lash/iris peak detection
+ anime chin/mouth/neck-pinch geometry. Works cleanly on OpenCV 5.x and Unicode Windows paths.
Outputs art/maps/rig_anchors.json:
  {
    "<id>": {
      "left_eye": [x, y],
      "right_eye": [x, y],
      "mouth": [x, y],
      "head_center": [x, y],
      "neck_y": y,
      "shoulder_y": y,
      "eye_radius": [rx, ry],
      "mouth_radius": [mx, my],
      "is_human": bool
    }
  }
"""
import argparse
import glob
import json
import os
import cv2
import numpy as np
from PIL import Image

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART_DIR = os.path.join(REPO_ROOT, "art")
MAPS_DIR = os.path.join(ART_DIR, "maps")
OUT_JSON = os.path.join(MAPS_DIR, "rig_anchors.json")


def detect_anchors(jpg_path: str, debug_dir: str = "") -> dict:
    base = os.path.splitext(os.path.basename(jpg_path))[0]
    is_monster = base.startswith("mon_") or "ghoul_king" in base

    rgb = np.asarray(Image.open(jpg_path).convert("RGB"), dtype=np.uint8)
    bgr = cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR)
    h, w = bgr.shape[:2]
    gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY).astype(np.float32) / 255.0

    dn_path = os.path.join(MAPS_DIR, f"{base}_dn.png")
    if os.path.exists(dn_path):
        dn_im = Image.open(dn_path)
        if dn_im.mode == "RGBA":
            dn_a = np.asarray(dn_im.split()[-1], dtype=np.float32) / 255.0
            alpha = cv2.resize(dn_a, (w, h), interpolation=cv2.INTER_LINEAR)
        else:
            alpha = np.ones((h, w), dtype=np.float32)
    else:
        alpha = np.ones((h, w), dtype=np.float32)

    fg = alpha > 0.45
    ys, xs = np.where(fg)
    if len(ys) < 200:
        fg = np.ones((h, w), dtype=bool)
        ys, xs = np.where(fg)

    head_top = int(ys.min())
    fg_bot = int(ys.max())
    fg_h = max(60, fg_bot - head_top)

    # Row-by-row silhouette width profile from head_top downward
    widths = np.zeros(h, dtype=np.float32)
    for y in range(head_top, min(h, head_top + int(fg_h * 0.70))):
        row_xs = np.where(fg[y])[0]
        if len(row_xs) > 10:
            widths[y] = float(row_xs[-1] - row_xs[0])
    widths_s = cv2.GaussianBlur(widths.reshape(-1, 1), (1, 11), 2.5).flatten()

    # Step 1: Detect lineart-sealed anime skin face blob in upper 42% of foreground!
    # Crucially, subtract dark anime ink lineart (gray < 0.42) so chin outline NEVER merges with collar/neck!
    ycrcb = cv2.cvtColor(bgr, cv2.COLOR_BGR2YCrCb)
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV)
    not_ink = gray > 0.48
    skin = (
        fg
        & not_ink
        & (hsv[:, :, 2] > 145)
        & (hsv[:, :, 1] < 105)
        & (ycrcb[:, :, 1] >= 127) & (ycrcb[:, :, 1] <= 168)
        & (ycrcb[:, :, 2] >= 96) & (ycrcb[:, :, 2] <= 136)
    )

    # Restrict search window to upper 38% of foreground (pure head/face zone, above chest/hands!)
    roi = np.zeros((h, w), dtype=bool)
    roi[head_top:min(h, head_top + int(fg_h * 0.36)), int(w * 0.25):int(w * 0.75)] = True
    skin_u8 = (skin & roi).astype(np.uint8)
    # Mild open to break any 1px collar leak
    skin_u8 = cv2.morphologyEx(skin_u8, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))

    n_cc, cc_lbl, stats, cents = cv2.connectedComponentsWithStats(skin_u8, connectivity=4)
    best_c, best_sc = -1, -1.0
    for c in range(1, n_cc):
        area = stats[c, cv2.CC_STAT_AREA]
        if area < 400:
            continue
        cx_c, cy_c = cents[c]
        # Prefer horizontally centered face blob in upper third
        dist_cx = abs(cx_c - w * 0.5) / w
        y_norm = (cy_c - head_top) / max(1.0, float(fg_h))
        if y_norm > 0.33:
            continue
        sc = area * max(0.15, 1.0 - dist_cx * 3.0)
        if sc > best_sc:
            best_sc, best_c = sc, c

    if not is_monster and best_c > 0:
        fx = int(stats[best_c, cv2.CC_STAT_LEFT])
        fy = int(stats[best_c, cv2.CC_STAT_TOP])
        fw = int(stats[best_c, cv2.CC_STAT_WIDTH])
        fh = int(stats[best_c, cv2.CC_STAT_HEIGHT])
        face_cx = float(cents[best_c][0])
        chin_y = float(fy + fh)
        # On anime faces with bangs, visible skin starts around upper-eyelid/brow,
        # so visible skin height fh is ~0.55..0.75 of full cheek-width fw.
        # Compute clean cheek width from lower-mid of the face blob
        face_mask = (cc_lbl == best_c)
        mid_row = int(fy + fh * 0.55)
        mxs = np.where(face_mask[max(0, mid_row - 4):min(h, mid_row + 5)].any(axis=0))[0]
        cheek_w = float(mxs[-1] - mxs[0]) if len(mxs) > 10 else float(fw)
        face_cx = float(mxs[0] + mxs[-1]) * 0.5 if len(mxs) > 10 else face_cx

        # Anime eyes sit at y ∈ [chin_y - 0.80*cheek_w, chin_y - 0.38*cheek_w],
        # symmetrically around face_cx at ±[0.14..0.40]*cheek_w!
        ey0 = max(head_top, int(chin_y - cheek_w * 0.80))
        ey1 = min(h - 1, int(chin_y - cheek_w * 0.36))

        def find_eye(side: int):
            # side = -1 (left), +1 (right)
            if side < 0:
                ex0 = max(0, int(face_cx - cheek_w * 0.44))
                ex1 = max(ex0 + 5, int(face_cx - cheek_w * 0.11))
            else:
                ex0 = min(w - 6, int(face_cx + cheek_w * 0.11))
                ex1 = min(w - 1, int(face_cx + cheek_w * 0.44))
            patch = gray[ey0:ey1, ex0:ex1]
            if patch.size < 25:
                return (face_cx + side * cheek_w * 0.25, chin_y - cheek_w * 0.54)
            # Strong dark lash + iris contrast inside eye window
            # Note: suppress thin vertical glasses chain edges; emphasize horizontal upper lash + dark iris!
            sy = np.abs(cv2.Sobel(patch, cv2.CV_32F, 0, 1, ksize=3))
            dark = np.clip(0.84 - patch, 0.0, 1.0)
            ph, pw = patch.shape
            py, px = np.mgrid[0:ph, 0:pw].astype(np.float32)
            # Gaussian prior centered at ideal anime eye position (x=0.52 inward, y=0.52)
            tx = 0.55 if side < 0 else 0.45
            prior = np.exp(-(((px / max(1, pw - 1) - tx) / 0.36) ** 2 + ((py / max(1, ph - 1) - 0.52) / 0.36) ** 2))
            resp = cv2.GaussianBlur((dark * 0.85 + sy * 0.90) * prior, (5, 5), 1.5)
            iy, ix = np.unravel_index(np.argmax(resp), resp.shape)
            # Return exact iris/lash center (no downward bias!)
            return (float(ex0 + ix), float(ey0 + iy + 1.0))

        lx, ly = find_eye(-1)
        rx, ry = find_eye(+1)
        eye_y = (ly + ry) * 0.5
        ly = ly * 0.3 + eye_y * 0.7
        ry = ry * 0.3 + eye_y * 0.7
        eye_mid_x = (lx + rx) * 0.5
        eye_dist = max(cheek_w * 0.36, rx - lx)

        # Anime mouth: small horizontal dark/pink stroke between eye_y + 0.34*(chin_y - eye_y) and chin_y - 0.14*(chin_y - eye_y)
        ey_to_chin = max(14.0, chin_y - eye_y)
        my0 = max(0, int(eye_y + ey_to_chin * 0.46))
        my1 = min(h - 1, int(chin_y - ey_to_chin * 0.14))
        mx0 = max(0, int(eye_mid_x - cheek_w * 0.14))
        mx1 = min(w - 1, int(eye_mid_x + cheek_w * 0.14))
        mouth_x = eye_mid_x
        mouth_y = eye_y + ey_to_chin * 0.68
        if my1 > my0 + 3 and mx1 > mx0 + 3:
            mpatch = gray[my0:my1, mx0:mx1]
            msy = np.abs(cv2.Sobel(mpatch, cv2.CV_32F, 0, 1, ksize=3))
            mdark = np.clip(0.92 - mpatch, 0.0, 1.0)
            mh = mpatch.shape[0]
            yprior = np.exp(-(((np.arange(mh, dtype=np.float32) / max(1, mh - 1)) - 0.55) / 0.38) ** 2)
            row_sc = (msy * 1.1 + mdark * 1.2).mean(axis=1) * yprior
            mouth_y = float(my0 + int(np.argmax(row_sc)))

        # Neck & shoulder directly below chin
        neck_y = float(min(h - 1, chin_y + cheek_w * 0.16))
        # Refine shoulder_y where silhouette widens sharply below neck_y
        sy0 = min(h - 2, int(neck_y))
        sy1 = min(h - 1, int(neck_y + cheek_w * 0.75))
        if sy1 > sy0 + 5:
            dw = np.diff(widths_s[sy0:sy1])
            shoulder_y = float(sy0 + int(np.argmax(dw)) + 6)
            shoulder_y = max(neck_y + cheek_w * 0.18, min(neck_y + cheek_w * 0.60, shoulder_y))
        else:
            shoulder_y = float(min(h - 1, neck_y + cheek_w * 0.38))

        head_cx = eye_mid_x
        head_cy = float(head_top + chin_y) * 0.5
        eye_rx = max(0.028, min(0.058, (eye_dist * 0.34) / w))
        eye_ry = max(0.011, min(0.024, (ey_to_chin * 0.19) / h))
        mouth_rx = max(0.016, min(0.040, (cheek_w * 0.14) / w))
        mouth_ry = max(0.008, min(0.020, (ey_to_chin * 0.12) / h))
    else:
        head_cx, head_cy = w * 0.5, h * 0.32
        lx, ly = w * 0.42, h * 0.31
        rx, ry = w * 0.58, h * 0.31
        mouth_x, mouth_y = w * 0.50, h * 0.43
        neck_y, shoulder_y = h * 0.48, h * 0.56
        eye_rx, eye_ry = 0.055, 0.028
        mouth_rx, mouth_ry = 0.045, 0.022

    anchor = {
        "left_eye": [round(lx / w, 4), round(ly / h, 4)],
        "right_eye": [round(rx / w, 4), round(ry / h, 4)],
        "mouth": [round(mouth_x / w, 4), round(mouth_y / h, 4)],
        "head_center": [round(head_cx / w, 4), round(head_cy / h, 4)],
        "neck_y": round(neck_y / h, 4),
        "shoulder_y": round(shoulder_y / h, 4),
        "eye_radius": [round(eye_rx, 4), round(eye_ry, 4)],
        "mouth_radius": [round(mouth_rx, 4), round(mouth_ry, 4)],
        "is_human": not is_monster,
    }

    if debug_dir:
        os.makedirs(debug_dir, exist_ok=True)
        vis = bgr.copy()
        cv2.ellipse(vis, (int(lx), int(ly)), (int(eye_rx * w), int(eye_ry * h)), 0, 0, 360, (0, 255, 0), 2)
        cv2.ellipse(vis, (int(rx), int(ry)), (int(eye_rx * w), int(eye_ry * h)), 0, 0, 360, (0, 255, 0), 2)
        cv2.ellipse(vis, (int(mouth_x), int(mouth_y)), (int(mouth_rx * w), int(mouth_ry * h)), 0, 0, 360, (0, 0, 255), 2)
        cv2.line(vis, (0, int(neck_y)), (w, int(neck_y)), (255, 255, 0), 1)
        cv2.line(vis, (0, int(shoulder_y)), (w, int(shoulder_y)), (0, 220, 255), 1)
        Image.fromarray(cv2.cvtColor(vis, cv2.COLOR_BGR2RGB)).save(os.path.join(debug_dir, f"{base}_anchors.jpg"), quality=90)

    return anchor


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*", help="Optional specific portrait IDs (without .jpg).")
    ap.add_argument("--debug-dir", default="", help="Optional directory to save debug anchor overlays.")
    args = ap.parse_args()

    os.makedirs(MAPS_DIR, exist_ok=True)
    anchors = {}
    if os.path.exists(OUT_JSON) and args.ids:
        with open(OUT_JSON, "r", encoding="utf-8") as f:
            anchors = json.load(f)

    if args.ids:
        files = [os.path.join(ART_DIR, f"{i}.jpg") for i in args.ids if os.path.exists(os.path.join(ART_DIR, f"{i}.jpg"))]
    else:
        files = []
        for pat in ("cast_*.jpg", "npc_*.jpg", "mon_*.jpg"):
            files.extend(sorted(glob.glob(os.path.join(ART_DIR, pat))))

    for fp in files:
        cid = os.path.splitext(os.path.basename(fp))[0]
        anchors[cid] = detect_anchors(fp, debug_dir=args.debug_dir)

    with open(OUT_JSON, "w", encoding="utf-8", newline="\n") as f:
        json.dump(anchors, f, indent=2, sort_keys=True)
    print(f"[RIG-ANCHORS] Wrote {len(anchors)} entries to {OUT_JSON}")


if __name__ == "__main__":
    main()
