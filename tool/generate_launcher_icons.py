"""Generate Android launcher icons from assets/icon/icon.png.

The master artwork is a 2048x2048 RGBA image whose tile art sits centered
with transparent margins. This script:

1. Crops to the artwork bounding box (+ small padding) -> full-bleed tile.
2. Emits legacy densities mipmap-{mdpi..xxxhdpi}/ic_launcher.png.
3. Emits an adaptive icon (API 26+): solid background sampled from the
   tile, foreground tile centered on a 432x432 transparent canvas, wired
   via mipmap-anydpi-v26/ic_launcher.xml (+ round variant).

Run:  python3 tool/generate_launcher_icons.py
Requires Pillow.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MASTER = ROOT / "assets" / "icon" / "icon.png"
RES = ROOT / "android" / "app" / "src" / "main" / "res"

DENSITIES = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
FOREGROUND_CANVAS = 432  # 108dp @ xxxhdpi
FOREGROUND_TILE = 312    # ~72% of canvas, keeps tile inside safe zone


def _art_bbox(rgba: Image.Image) -> tuple[int, int, int, int]:
    """Bounding box of the solid tile, ignoring faint surround texture.

    A row/column counts as tile when at least 25% of its pixels are
    (near-)opaque; sparse speckle outside the tile never crosses that.
    """
    alpha = rgba.getchannel("A").point(lambda a: 255 if a >= 128 else 0)
    width, height = rgba.size
    min_run = width // 4

    def scan(length: int, counts: list[int]) -> tuple[int, int]:
        first = next((i for i, c in enumerate(counts) if c >= min_run), None)
        last = next(
            (i for i in range(length - 1, -1, -1) if counts[i] >= min_run),
            None,
        )
        if first is None or last is None:
            raise SystemExit("Master icon has no solid tile artwork.")
        return first, last

    row_counts = [0] * height
    col_counts = [0] * width
    px = alpha.load()
    assert px is not None
    for y in range(height):
        row = 0
        for x in range(width):
            if px[x, y]:
                row += 1
                col_counts[x] += 1
        row_counts[y] = row
    top, bottom = scan(height, row_counts)
    # Columns restricted to tile rows so corner speckles cannot widen it.
    tile_rows = sum(1 for y in range(top, bottom + 1) if row_counts[y] >= min_run)
    col_threshold = max(1, tile_rows // 4)
    left = next((x for x in range(width) if col_counts[x] >= col_threshold), 0)
    right = next(
        (x for x in range(width - 1, -1, -1) if col_counts[x] >= col_threshold),
        width - 1,
    )
    return left, top, right + 1, bottom + 1


def cropped_tile(master: Image.Image) -> Image.Image:
    rgba = master.convert("RGBA")
    x0, y0, x1, y1 = _art_bbox(rgba)
    pad = int(min(x1 - x0, y1 - y0) * 0.005) + 2
    x0 = max(0, x0 - pad)
    y0 = max(0, y0 - pad)
    x1 = min(rgba.width, x1 + pad)
    y1 = min(rgba.height, y1 + pad)
    tile = rgba.crop((x0, y0, x1, y1))
    # Force square by padding the shorter side with transparency.
    side = max(tile.width, tile.height)
    square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    square.paste(tile, ((side - tile.width) // 2, (side - tile.height) // 2))
    return square


def sample_background(tile: Image.Image) -> str:
    # Median of a top interior strip: safely inside the dark tile fill,
    # away from its cyan outline and from the calculator artwork below.
    samples: list[tuple[int, int, int]] = []
    for fy in (0.06, 0.08, 0.10, 0.12):
        for fx in (0.25, 0.40, 0.50, 0.60, 0.75):
            x = int(tile.width * fx)
            y = int(tile.height * fy)
            r, g, b, a = tile.getpixel((x, y))
            if a >= 128:
                samples.append((r, g, b))
    if not samples:
        return "#111113"
    channels = list(zip(*samples))
    medians = [sorted(c)[len(c) // 2] for c in channels]
    r, g, b = medians
    return f"#{r:02X}{g:02X}{b:02X}"


def write(path: Path, image: Image.Image) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path)
    print("wrote", path.relative_to(ROOT), image.size)


def main() -> None:
    master = Image.open(MASTER)
    tile = cropped_tile(master)
    bg_hex = sample_background(tile)
    print(f"master {master.size} -> tile {tile.size}, background {bg_hex}")

    for name, size in DENSITIES.items():
        resized = tile.resize((size, size), Image.LANCZOS)
        write(RES / name / "ic_launcher.png", resized)

    # Adaptive foreground: tile centered on transparent 432 canvas.
    foreground = Image.new("RGBA", (FOREGROUND_CANVAS, FOREGROUND_CANVAS),
                           (0, 0, 0, 0))
    scaled = tile.resize((FOREGROUND_TILE, FOREGROUND_TILE), Image.LANCZOS)
    offset = (FOREGROUND_CANVAS - FOREGROUND_TILE) // 2
    foreground.paste(scaled, (offset, offset), scaled)
    write(RES / "drawable-xxxhdpi" / "ic_launcher_foreground.png", foreground)

    bg_xml = RES / "drawable" / "ic_launcher_background.xml"
    bg_xml.parent.mkdir(parents=True, exist_ok=True)
    bg_xml.write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<shape xmlns:android="http://schemas.android.com/apk/res/android"\n'
        '    android:shape="rectangle">\n'
        f'    <solid android:color="{bg_hex}" />\n'
        "</shape>\n",
        encoding="utf-8",
    )
    print("wrote", bg_xml.relative_to(ROOT))

    adaptive = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@drawable/ic_launcher_background" />\n'
        '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'
        "</adaptive-icon>\n"
    )
    for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
        target = RES / "mipmap-anydpi-v26" / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(adaptive, encoding="utf-8")
        print("wrote", target.relative_to(ROOT))


if __name__ == "__main__":
    main()
