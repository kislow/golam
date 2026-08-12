"""Safari-facing icons from the memoji.

Toolbar sizes (16/19/38) get a composite with the off-bulb pulled close
over the beanie — the source memoji floats it too high to survive tiny
sizes. Pane/popup sizes (48/128/256) reuse the full app-icon scene.
"""
from pathlib import Path

from PIL import Image

from gen_appicon import bulb_gap, cut_background, dusk_grade

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "assets/me_emoji.png"
MASTER = ROOT / "icon/gloam-icon-1024.png"
OUT = ROOT / "icon/toolbar"

BULB_WIDTH = 0.34   # bulb width as a share of the icon side
BULB_OVERLAP = 0.72  # head starts this far down the bulb's height


def toolbar_composite():
    fig = Image.open(SRC).convert("RGBA")
    fig = cut_background(fig)
    gap = bulb_gap(fig)
    fig = dusk_grade(fig, gap)
    w, h = fig.size

    bulb = fig.crop((0, 0, w, gap))
    bulb = bulb.crop(bulb.getbbox())
    head = fig.crop((int(w * 0.30), gap, w, h))
    head = head.crop(head.getbbox())

    side = max(head.width, head.height) + 160
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    bw = int(side * BULB_WIDTH)
    bulb = bulb.resize((bw, int(bulb.height * bw / bulb.width)), Image.LANCZOS)
    canvas.paste(head, ((side - head.width) // 2, int(bulb.height * BULB_OVERLAP)), head)
    canvas.paste(bulb, ((side - bw) // 2, 0), bulb)
    canvas = canvas.crop(canvas.getbbox())
    s = max(canvas.size)
    sq = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    sq.paste(canvas, ((s - canvas.width) // 2, (s - canvas.height) // 2), canvas)
    return sq


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sq = toolbar_composite()
    sq.resize((16, 16), Image.LANCZOS).save(OUT / "gloam_16.png")
    for size in (19, 38):
        icon = sq.resize((size, size), Image.LANCZOS)
        icon.save(OUT / f"gloam_active_{size}.png")
        icon.save(OUT / f"gloam_active_light_{size}.png")

    master = Image.open(MASTER)
    for size in (48, 128, 256):
        master.resize((size, size), Image.LANCZOS).save(OUT / f"gloam_{size}.png")
    print(f"toolbar icons written: {OUT}")


if __name__ == "__main__":
    main()
