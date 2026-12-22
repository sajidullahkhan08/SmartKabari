"""Generate SmartKabari brand assets from the single source logo.

Source: `Logo - SmartKabari.png` (1254x1254 RGBA, rounded pale tile with the
emblem on top and the "SmartKabari" wordmark + tagline below).

Outputs:
  assets/brand/logo_full.png (512) + logo_full_1024.png
  assets/brand/logo_emblem.png (512)  - the rounded tile with the emblem only
                                        (wordmark removed, tile border kept)
  android/.../mipmap-*/ic_launcher.png           legacy launcher icon
  android/.../mipmap-*/ic_launcher_foreground.png adaptive foreground
  android/.../drawable-*/ic_splash_logo.png      splash mark (forest tile +
                                                 emblem, works light & dark)
  android/.../values*/colors.xml, launch_background.xml, values*-v31/styles.xml

Run from the repository root:

    py tools/generate_brand_assets.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "Logo - SmartKabari.png"
RES = ROOT / "android" / "app" / "src" / "main" / "res"
BRAND_DIR = ROOT / "assets" / "brand"

# --- Source layout constants (measured from the logo's pixel content) ------
# The emblem artwork ends at row 859; the wordmark's ascenders begin at 861.
EMBLEM_BOTTOM = 860
# Tile border thickness on straight edges (border is kept, content is not).
BORDER = 14
# Rows below this are the tagline + bottom border; kept untouched below it.
TAGLINE_KEEP_FROM = 1140

# --- Brand colours ----------------------------------------------------------
FOREST_DEEP = (3, 58, 26)  # #033A1A
SPLASH_LIGHT = "#F5F1E7"  # AppColors.paper
SPLASH_NIGHT = "#0E130F"  # AppColors.night
ICON_BG = "#033A1A"

# --- Output sizes -----------------------------------------------------------
DENSITIES = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}
LEGACY_DP = 48
FOREGROUND_DP = 108
SPLASH_DP = 120
# Fraction of the adaptive-icon canvas occupied by the emblem tile. A square
# fits inside the 66/108 circular safe zone when its side <= 46.7 %.
FOREGROUND_EMBLEM_FRACTION = 0.44


def _median(values: list[int]) -> int:
    ordered = sorted(values)
    return ordered[len(ordered) // 2]


def build_emblem_tile(logo: Image.Image) -> Image.Image:
    """Return a full-size copy of the logo with the wordmark erased.

    The rows that held "SmartKabari" and the tagline are repainted with the
    tile background gradient (sampled per row from the pale pixels of the
    original row), so the pale tile, its green border and the rounded corners
    stay intact while the emblem remains untouched.
    """
    tile = logo.copy()
    src = logo.load()
    dst = tile.load()
    width, height = tile.size

    for y in range(EMBLEM_BOTTOM, TAGLINE_KEEP_FROM):
        pale = [
            src[x, y]
            for x in range(BORDER + 30, width - BORDER - 30, 2)
            if src[x, y][0] > 205 and src[x, y][1] > 215 and src[x, y][2] > 205
        ]
        if len(pale) < 20:
            continue
        colour = (
            _median([p[0] for p in pale]),
            _median([p[1] for p in pale]),
            _median([p[2] for p in pale]),
            253,
        )
        # The side borders sit outside this interior span, so every pixel in
        # the span (pale background and wordmark ink alike) becomes background.
        for x in range(BORDER + 12, width - BORDER - 12):
            dst[x, y] = colour
    return tile


def rounded_mask(size: int, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), radius, fill=255)
    return mask


def resized(image: Image.Image, size: int) -> Image.Image:
    return image.resize((size, size), Image.Resampling.LANCZOS)


def compose_forest_tile(emblem: Image.Image, size: int) -> Image.Image:
    """Forest rounded tile with the emblem tile centred inside it."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    margin = round(size * 0.055)
    tile = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(tile).rounded_rectangle(
        (margin, margin, size - 1 - margin, size - 1 - margin),
        round(size * 0.23),
        fill=FOREST_DEEP + (255,),
    )
    canvas.alpha_composite(tile)
    emblem_size = round(size * 0.60)
    mark = resized(emblem, emblem_size)
    offset = (size - emblem_size) // 2
    canvas.alpha_composite(mark, (offset, offset))
    return canvas


def compose_foreground(emblem: Image.Image, size: int) -> Image.Image:
    """Transparent adaptive-foreground canvas with the emblem inside the safe zone."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mark_size = round(size * FOREGROUND_EMBLEM_FRACTION)
    mark = resized(emblem, mark_size)
    offset = (size - mark_size) // 2
    canvas.alpha_composite(mark, (offset, offset))
    return canvas


def write_xml(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8", newline="\n")


def main() -> None:
    if not SOURCE.exists():
        raise SystemExit(f"Source logo not found: {SOURCE}")

    logo = Image.open(SOURCE).convert("RGBA")
    if logo.size != (1254, 1254):
        raise SystemExit(f"Unexpected source logo size: {logo.size}")
    assert logo.getpixel((0, 0))[3] == 0, "source corners should be transparent"

    emblem = build_emblem_tile(logo)

    # --- Flutter bundle assets ---------------------------------------------
    BRAND_DIR.mkdir(parents=True, exist_ok=True)
    for size in (512, 1024):
        suffix = "" if size == 512 else f"_{size}"
        full = resized(logo, size)
        full.save(BRAND_DIR / f"logo_full{suffix}.png", optimize=True)
        assert full.size == (size, size) and full.mode == "RGBA"
    emblem_512 = resized(emblem, 512)
    emblem_512.save(BRAND_DIR / "logo_emblem.png", optimize=True)
    assert emblem_512.size == (512, 512) and emblem_512.mode == "RGBA"

    # --- Android launcher icons --------------------------------------------
    for density, scale in DENSITIES.items():
        folder = RES / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)

        legacy_px = round(LEGACY_DP * scale)
        legacy = resized(logo, legacy_px)
        legacy.save(folder / "ic_launcher.png", optimize=True)
        assert legacy.size == (legacy_px, legacy_px)
        assert legacy.getpixel((0, 0))[3] == 0, "legacy icon corners must be transparent"

        fg_px = round(FOREGROUND_DP * scale)
        foreground = compose_foreground(emblem, fg_px)
        foreground.save(folder / "ic_launcher_foreground.png", optimize=True)
        assert foreground.size == (fg_px, fg_px)
        assert foreground.getpixel((0, 0))[3] == 0, "foreground corners must be transparent"

        splash_px = round(SPLASH_DP * scale)
        splash = compose_forest_tile(emblem, splash_px)
        (RES / f"drawable-{density}").mkdir(parents=True, exist_ok=True)
        splash.save(RES / f"drawable-{density}" / "ic_splash_logo.png", optimize=True)
        assert splash.size == (splash_px, splash_px)

    # --- values / drawables / styles ---------------------------------------
    write_xml(
        RES / "values" / "colors.xml",
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<resources>\n"
        f'    <color name="ic_launcher_background">{ICON_BG}</color>\n'
        f'    <color name="splash_background">{SPLASH_LIGHT}</color>\n'
        "</resources>\n",
    )
    write_xml(
        RES / "values-night" / "colors.xml",
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<resources>\n"
        f'    <color name="ic_launcher_background">{ICON_BG}</color>\n'
        f'    <color name="splash_background">{SPLASH_NIGHT}</color>\n'
        "</resources>\n",
    )

    launch_background = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<!-- Launch splash: paper/night background with the centred brand mark. -->\n"
        '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <item android:drawable="@color/splash_background" />\n'
        "    <item>\n"
        "        <bitmap\n"
        '            android:gravity="center"\n'
        '            android:src="@drawable/ic_splash_logo" />\n'
        "    </item>\n"
        "</layer-list>\n"
    )
    write_xml(RES / "drawable" / "launch_background.xml", launch_background)
    write_xml(RES / "drawable-v21" / "launch_background.xml", launch_background)

    write_xml(
        RES / "mipmap-anydpi-v26" / "ic_launcher.xml",
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        "</adaptive-icon>\n",
    )

    # Android 12+ splash: system splash uses the adaptive icon in its circular
    # safe zone on the splash background colour.
    write_xml(
        RES / "values-v31" / "styles.xml",
        "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources>\n"
        '    <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">\n'
        '        <item name="android:windowBackground">@drawable/launch_background</item>\n'
        '        <item name="android:windowSplashScreenBackground">@color/splash_background</item>\n'
        '        <item name="android:windowSplashScreenAnimatedIcon">@mipmap/ic_launcher</item>\n'
        "    </style>\n"
        "</resources>\n",
    )
    write_xml(
        RES / "values-night-v31" / "styles.xml",
        "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<resources>\n"
        '    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">\n'
        '        <item name="android:windowBackground">@drawable/launch_background</item>\n'
        '        <item name="android:windowSplashScreenBackground">@color/splash_background</item>\n'
        '        <item name="android:windowSplashScreenAnimatedIcon">@mipmap/ic_launcher</item>\n'
        "    </style>\n"
        "</resources>\n",
    )

    print("Brand assets generated:")
    for item in sorted(BRAND_DIR.glob("*.png")):
        print("  assets/brand/", item.name, Image.open(item).size)
    for density, scale in DENSITIES.items():
        print(
            f"  {density}: launcher {round(LEGACY_DP * scale)}px, "
            f"foreground {round(FOREGROUND_DP * scale)}px, "
            f"splash {round(SPLASH_DP * scale)}px"
        )


if __name__ == "__main__":
    main()
