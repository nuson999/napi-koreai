"""Draws the app icon: the syllable 가 in plain strokes. Needs Pillow."""
import pathlib
from PIL import Image, ImageDraw

RES = pathlib.Path(__file__).resolve().parent.parent / "android/app/src/main/res"
JADE, WHITE = (43, 107, 96, 255), (255, 255, 255, 255)
SIZES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def glyph(size, box, colour):
    """가 inside a square box given as (left, top, side) fractions of size."""
    s = size * 4
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x0, y0, k = (v * s for v in box)
    w = 0.135 * k

    def bar(a, b, c, e):
        d.rounded_rectangle((x0 + a * k, y0 + b * k, x0 + c * k, y0 + e * k), w * 0.18, colour)

    t = w / k
    bar(0.04, 0.12, 0.50, 0.12 + t)            # ㄱ, top
    bar(0.50 - t, 0.12, 0.50, 0.80)            # ㄱ, down
    bar(0.68, 0.0, 0.68 + t, 1.0)              # ㅏ, stem
    bar(0.68, 0.43, 0.98, 0.43 + t)            # ㅏ, arm
    return im.resize((size, size), Image.LANCZOS)


for name, f in SIZES.items():
    out = RES / f"mipmap-{name}"
    # Adaptive icon: 108 dp canvas, only the middle 66 dp is always visible.
    glyph(round(108 * f), (0.32, 0.32, 0.36), WHITE).save(out / "ic_launcher_foreground.png")
    n = round(48 * f)
    im = Image.new("RGBA", (n * 4, n * 4), (0, 0, 0, 0))
    ImageDraw.Draw(im).rounded_rectangle((0, 0, n * 4 - 1, n * 4 - 1), n * 0.9, JADE)
    im = im.resize((n, n), Image.LANCZOS)
    im.alpha_composite(glyph(n, (0.23, 0.23, 0.54), WHITE))
    im.save(out / "ic_launcher.png")
    small = RES / f"drawable-{name}"
    small.mkdir(exist_ok=True)
    glyph(round(24 * f), (0.1, 0.1, 0.8), WHITE).save(small / "ic_notification.png")
