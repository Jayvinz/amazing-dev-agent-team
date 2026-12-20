#!/usr/bin/env python3
"""Draw the seven persona-agnostic role icons used as WorkBuddy expert avatars.

All seven persona packs share these icons — a Chinese alias changes the text in
the UI, not the picture. Only the lead portrait may be overridden per persona
(adapters/workbuddy/avatars/<persona>/amazing-dev-lead.png).

Everything is drawn at 4x and downsampled with LANCZOS, so curves stay clean
without pulling in an SVG toolchain (the repo must build on a bare Windows box).

Usage:  python bin/make-avatar-icons.py [--out DIR]
"""

import argparse
import math
import os

from PIL import Image, ImageDraw

SCALE = 4                     # supersample factor
SIZE = 512                    # final edge, px
W = SIZE * SCALE

BG = (20, 30, 43)             # deep slate, same family as the app dark theme
ACCENT = (45, 212, 191)       # teal — one accent only, keeps the set coherent
WHITE = (226, 236, 245)

ICONS = ("team", "amazing-dev-lead", "amazing-dev-product-manager",
         "amazing-dev-designer", "amazing-dev-architect",
         "amazing-dev-engineer", "amazing-dev-qa-engineer")


def px(v):
    return int(round(v * SCALE))


def canvas():
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, W - 1, W - 1], radius=px(96), fill=BG + (255,))
    return img, d


def stroke(d, pts, color, w):
    """Polyline with round caps and joins."""
    pw = px(w)
    d.line([(px(x), px(y)) for x, y in pts], fill=color, width=pw, joint="curve")
    for x, y in pts:
        r = pw / 2.0
        d.ellipse([px(x) - r, px(y) - r, px(x) + r, px(y) + r], fill=color)


def ring(d, cx, cy, r, color, w, mask_bg=True):
    """Outlined circle; optionally punch the interior so lines behind it stop."""
    box = [px(cx - r), px(cy - r), px(cx + r), px(cy + r)]
    if mask_bg:
        d.ellipse(box, fill=BG + (255,))
    d.ellipse(box, outline=color, width=px(w))


def disc(d, cx, cy, r, color):
    d.ellipse([px(cx - r), px(cy - r), px(cx + r), px(cy + r)], fill=color)


def icon_team():
    """Hub and spokes: one convener, everyone else wired to the middle."""
    img, d = canvas()
    hub = (256, 268)
    nodes = ((256, 132), (140, 356), (372, 356))
    for n in nodes:
        stroke(d, [hub, n], WHITE, 13)
    for n in nodes:
        ring(d, n[0], n[1], 38, WHITE, 15)
    disc(d, hub[0], hub[1], 30, ACCENT)
    return img


def icon_lead():
    """Org tree: the lead routes and delegates, it does not carry the work."""
    img, d = canvas()
    stroke(d, [(256, 186), (256, 274)], ACCENT, 15)
    stroke(d, [(150, 274), (362, 274)], ACCENT, 15)
    for x in (150, 256, 362):
        stroke(d, [(x, 274), (x, 330)], WHITE, 13)
    for x in (150, 256, 362):
        ring(d, x, 364, 32, WHITE, 15)
    disc(d, 256, 142, 44, ACCENT)
    return img


def icon_pm():
    """PRD: a document whose value is the ordered list, not the prose."""
    img, d = canvas()
    d.rounded_rectangle([px(150), px(96), px(362), px(416)], radius=px(28),
                        outline=WHITE, width=px(15))
    stroke(d, [(196, 168), (288, 168)], ACCENT, 17)
    for y in (246, 312, 378):
        disc(d, 194, y, 11, ACCENT)
        stroke(d, [(224, y), (322, y)], WHITE, 13)
    return img



def icon_design():
    """Pen nib: design craft — a precise tip and a clean silhouette."""
    img, d = canvas()
    pts = [(256, 108), (372, 226), (256, 408), (140, 226)]
    stroke(d, pts + [pts[0]], WHITE, 15)
    disc(d, 256, 232, 34, ACCENT)
    stroke(d, [(256, 266), (256, 398)], ACCENT, 15)
    return img


def icon_arch():
    """Layered structure — the thing an architect actually delivers."""
    img, d = canvas()
    for top in (96, 220, 344):
        d.rounded_rectangle([px(148), px(top), px(364), px(top + 64)],
                            radius=px(18), outline=ACCENT, width=px(15))
    stroke(d, [(256, 160), (256, 220)], WHITE, 12)
    stroke(d, [(256, 284), (256, 344)], WHITE, 12)
    return img


def icon_eng():
    """Gear silhouette, drawn as teeth plus a punched hub."""
    img, d = canvas()
    cx, cy = 256.0, 252.0
    teeth = 8
    for i in range(teeth):
        a = math.radians(i * (360.0 / teeth) - 90)
        half = math.radians(11)
        pts = []
        for r, da in ((92, -half), (126, -half), (126, half), (92, half)):
            pts.append((cx + r * math.cos(a + da), cy + r * math.sin(a + da)))
        d.polygon([(px(x), px(y)) for x, y in pts], fill=ACCENT + (255,))
    disc(d, cx, cy, 100, ACCENT)
    disc(d, cx, cy, 46, BG + (255,))
    return img


def icon_qa():
    """Magnifier over a check: verify, then sign off."""
    img, d = canvas()
    ring(d, 232, 232, 94, ACCENT, 24, mask_bg=False)
    stroke(d, [(296, 296), (382, 382)], ACCENT, 28)
    stroke(d, [(184, 236), (220, 272), (288, 190)], WHITE, 21)
    return img


BUILDERS = {
    "team": icon_team,
    "amazing-dev-lead": icon_lead,
    "amazing-dev-product-manager": icon_pm,
    "amazing-dev-designer": icon_design,
    "amazing-dev-architect": icon_arch,
    "amazing-dev-engineer": icon_eng,
    "amazing-dev-qa-engineer": icon_qa,
}


def main():
    repo = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=os.path.join(repo, "adapters", "workbuddy", "avatars"))
    args = ap.parse_args()

    os.makedirs(args.out, exist_ok=True)
    for name in ICONS:
        img = BUILDERS[name]().resize((SIZE, SIZE), Image.LANCZOS)
        path = os.path.join(args.out, name + ".png")
        img.save(path, "PNG", optimize=True)
        print("wrote %s (%d bytes)" % (path, os.path.getsize(path)))


if __name__ == "__main__":
    main()
