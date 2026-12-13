#!/usr/bin/env python3
"""Patch generation artifacts out of the portrait PNGs.

Two things the image model reliably leaves behind on these avatars:

1. A translucent "AI 生成 / WORKBUDD>" corner stamp in the bottom-right.
2. Occasional graphic debris in the backdrop — straight rim-light lines, a
   stray ring — because "teal rim light" gets literal.

Both sit on a smooth background, so a diffusion solve fills them invisibly:
the masked pixels are seeded with the mean of the surrounding ring and then
relaxed to the 4-neighbour average until they match. No OpenCV needed.

Usage:
  python bin/fix-avatar-artifacts.py avatars/wuxia/amazing-software-lead.png
  python bin/fix-avatar-artifacts.py img.png --box 886,942,1024,1024 --box 300,220,760,240
"""

import argparse
import sys

import numpy as np
from PIL import Image, ImageFilter

# Bottom-right corner stamp, as a fraction of the frame so 512 and 1024 inputs
# both work. Slightly larger than the stamp itself.
DEFAULT_BOX_RATIO = (0.862, 0.916, 1.0, 1.0)
MARGIN = 32      # context ring the solver pulls from
ITER = 4000      # neighbour-averaging passes; 4k is plenty for a ~140px patch


def inpaint_region(arr, mask, y0, y1, x0, x1):
    win = arr[y0:y1, x0:x1].copy()
    m = mask[y0:y1, x0:x1]
    # Pad so the 4-neighbour rolls never wrap around the frame edge. Edge
    # replication is the correct boundary here: the mask touches the real
    # image border, so there is literally nothing beyond it to borrow.
    win = np.pad(win, ((MARGIN, MARGIN), (MARGIN, MARGIN), (0, 0)), mode="edge")
    m = np.pad(m, MARGIN, constant_values=False)
    win[m] = win[~m].reshape(-1, win.shape[2]).mean(axis=0)
    for _ in range(ITER):
        avg = (np.roll(win, 1, 0) + np.roll(win, -1, 0)
               + np.roll(win, 1, 1) + np.roll(win, -1, 1)) * 0.25
        win[m] = avg[m]
    return win[MARGIN:-MARGIN, MARGIN:-MARGIN]


def fix(path, boxes):
    img = Image.open(path).convert("RGB")
    arr = np.asarray(img).astype(np.float32) / 255.0
    h, w = arr.shape[:2]

    if boxes is None:
        boxes = [(int(round(x0 * w)), int(round(y0 * h)),
                  int(round(x1 * w)), int(round(y1 * h)))
                 for x0, y0, x1, y1 in [DEFAULT_BOX_RATIO]]

    mask = np.zeros((h, w), dtype=bool)
    for x0, y0, x1, y1 in boxes:
        mask[max(0, y0):min(y1, h), max(0, x0):min(x1, w)] = True

    ys, xs = np.nonzero(mask)
    if not len(ys):
        print("skipped %s (box outside frame)" % path)
        return
    wy0, wy1 = max(0, ys.min() - MARGIN), min(h, ys.max() + 1 + MARGIN)
    wx0, wx1 = max(0, xs.min() - MARGIN), min(w, xs.max() + 1 + MARGIN)
    arr[wy0:wy1, wx0:wx1] = inpaint_region(arr, mask, wy0, wy1, wx0, wx1)

    res = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8))
    # The solve leaves a flat patch; a soft-edged blur *inside the mask only*
    # hides the seam without touching real detail around it.
    alpha = Image.fromarray((mask * 255).astype(np.uint8)).filter(
        ImageFilter.GaussianBlur(3))
    res = Image.composite(res.filter(ImageFilter.GaussianBlur(2.5)), res, alpha)
    res.save(path, "PNG", optimize=True)
    print("fixed %s" % path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("images", nargs="+")
    ap.add_argument("--box", action="append", metavar="X0,Y0,X1,Y1",
                    help="region to patch; repeatable. Defaults to the corner stamp.")
    args = ap.parse_args()

    boxes = [tuple(int(v) for v in b.split(",")) for b in args.box] \
        if args.box else None
    for img in args.images:
        fix(img, boxes)


if __name__ == "__main__":
    sys.exit(main())
