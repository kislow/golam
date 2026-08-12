"""App icon: memoji on a twilight sky, idea-bulb switched off.

Writes the 1024 master, the Xcode asset catalog sizes, and the app
window's Icon.png. Source of truth is assets/me_emoji.png.
"""
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "assets/me_emoji.png"
OUT_DIR = ROOT / "icon"
MASTER = OUT_DIR / "gloam-icon-1024.png"
ICONSET = ROOT / "app/Gloam/Gloam/Assets.xcassets/AppIcon.appiconset"
WINDOW_ICON = ROOT / "app/Gloam/Gloam/Resources/Icon.png"


def is_bg(p):
    r, g, b, a = p
    return a > 0 and max(r, g, b) - min(r, g, b) < 14 and (r + g + b) / 3 > 195


def cut_background(img):
    """Flood fill from the borders so light pixels inside the figure survive."""
    w, h = img.size
    px = img.load()
    seen = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if is_bg(px[x, y]) and not seen[y][x]:
                seen[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if is_bg(px[x, y]) and not seen[y][x]:
                seen[y][x] = True
                q.append((x, y))
    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and is_bg(px[nx, ny]):
                seen[ny][nx] = True
                q.append((nx, ny))
    return img.crop(img.getbbox())


def bulb_gap(img):
    """The bulb is its own blob above the head; find the transparent row gap."""
    w, h = img.size
    px = img.load()
    gaps = [y for y in range(h // 2) if all(px[x, y][3] == 0 for x in range(w))]
    return max(gaps) if gaps else 0


def dusk_grade(img, bulb_end):
    """Lights out for the bulb, mild dusk grade for the figure."""
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if y < bulb_end:
                gray = int((r * 0.3 + g * 0.59 + b * 0.11) * 0.5)
                px[x, y] = (gray, gray, int(gray * 1.25), a)
            else:
                px[x, y] = (int(r * 0.88), int(g * 0.88), min(255, int(b * 0.98)), a)
    return img


def twilight_canvas(size):
    stops = [(0.0, (13, 17, 48)), (0.45, (44, 38, 80)), (0.75, (86, 57, 92)),
             (0.92, (138, 79, 90)), (1.0, (185, 107, 74))]
    bg = Image.new("RGBA", (size, size))
    d = ImageDraw.Draw(bg)
    for y in range(size):
        t = y / (size - 1)
        for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
            if t0 <= t <= t1:
                f = (t - t0) / (t1 - t0)
                d.line([(0, y), (size, y)],
                       fill=tuple(int(a + (b - a) * f) for a, b in zip(c0, c1)))
                break
    stars = [(120, 95, 3, 230), (210, 190, 2, 160), (330, 70, 2, 190), (620, 55, 3, 210),
             (760, 150, 2, 150), (880, 90, 3, 220), (930, 230, 2, 170), (80, 290, 2, 140),
             (500, 40, 2, 150), (830, 330, 2, 130)]
    for x, y, r, a in stars:
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 250, 235, a))
    return bg


def main():
    fig = Image.open(SRC).convert("RGBA")
    fig = cut_background(fig)
    fig = dusk_grade(fig, bulb_gap(fig))

    size = 1024
    bg = twilight_canvas(size)
    scale = min(780 / fig.width, 870 / fig.height)
    fig = fig.resize((int(fig.width * scale), int(fig.height * scale)), Image.LANCZOS)
    bg.paste(fig, ((size - fig.width) // 2, size - fig.height - 40), fig)

    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=232, fill=255)
    bg.putalpha(mask)

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    bg.save(MASTER)
    for pt in (16, 32, 128, 256, 512):
        for sc in (1, 2):
            s = pt * sc
            bg.resize((s, s), Image.LANCZOS).save(ICONSET / f"mac-icon-{pt}@{sc}x.png")
    bg.resize((512, 512), Image.LANCZOS).save(WINDOW_ICON)
    print(f"app icon written: {MASTER}")


if __name__ == "__main__":
    main()
