"""Generate original PopLoot Forever documentation artwork.

Draws documentation-only illustrations from vector primitives, system fonts and
the project's own addon icon (Media/PopLootForever.tga). No Blizzard textures,
fonts, icons or extracted game art are used. Outputs docs/images/banner.png,
banner.svg, loot-pass-flow.svg, pop-concept.png and settings-concept.png.
"""
from pathlib import Path
import base64
import io
import math

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "images"
OUT.mkdir(parents=True, exist_ok=True)
ICON = ROOT / "Media" / "PopLootForever.tga"
S = 2

BG_TOP = (21, 20, 18)
BG_BOTTOM = (9, 8, 7)
WINDOW = (11, 10, 9)
CARD = (16, 15, 13)
CARD_HEAD = (23, 22, 19)
FIELD = (29, 27, 23)
BOX_BG = (13, 12, 10)
EDGE = (54, 47, 35)
EDGE_SOFT = (88, 75, 51)
GOLD = (212, 175, 55)
GOLD_DIM = (108, 86, 32)
TEXT = (228, 221, 205)
MUTED = (143, 135, 118)
FAINT = (110, 103, 91)
RED = (216, 92, 79)
GREEN = (145, 205, 122)

QUALITY = {
    "Poor": (157, 157, 157),
    "Common": (255, 255, 255),
    "Uncommon": (30, 255, 0),
    "Rare": (0, 112, 221),
    "Epic": (163, 53, 238),
}


def font(name, size):
    paths = {
        "bold": ["C:/Windows/Fonts/georgiab.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"],
        "serif": ["C:/Windows/Fonts/georgia.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"],
        "mono": ["C:/Windows/Fonts/consolab.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"],
        "mono_r": ["C:/Windows/Fonts/consola.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"],
    }
    for path in paths.get(name, paths["serif"]):
        try:
            return ImageFont.truetype(path, int(size * S))
        except OSError:
            continue
    return ImageFont.load_default()


def sc(value):
    return int(round(value * S))


def gradient(width, height, top, bottom):
    img = Image.new("RGB", (width, height))
    draw = ImageDraw.Draw(img)
    for y in range(height):
        t = y / max(1, height - 1)
        draw.line([(0, y), (width, y)], fill=tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return img.convert("RGBA")


def glow(img, cx, cy, rx, ry, color, blur):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.ellipse([sc(cx - rx), sc(cy - ry), sc(cx + rx), sc(cy + ry)], fill=color)
    layer = layer.filter(ImageFilter.GaussianBlur(blur * S))
    img.alpha_composite(layer)


def rr(draw, box, radius, fill=None, outline=None, width=1):
    draw.rounded_rectangle([sc(box[0]), sc(box[1]), sc(box[2]), sc(box[3])], radius=sc(radius), fill=fill,
                           outline=outline, width=max(1, sc(width)))


def line(draw, points, fill, width=1):
    draw.line([(sc(x), sc(y)) for x, y in points], fill=fill, width=max(1, sc(width)))


def text(draw, xy, value, fnt, fill, anchor="la"):
    draw.text((sc(xy[0]), sc(xy[1])), value, font=fnt, fill=fill, anchor=anchor)


def text_width(draw, value, fnt):
    return draw.textlength(value, font=fnt) / S


def icon_image(size):
    im = Image.open(ICON).convert("RGBA")
    return im.resize((sc(size), sc(size)), Image.LANCZOS)


def paste_icon(img, x, y, size):
    ic = icon_image(size)
    img.alpha_composite(ic, (sc(x), sc(y)))


def badge(draw, value, x=24, y=16):
    f = font("mono", 12)
    w = text_width(draw, value, f) + 26
    rr(draw, (x, y, x + w, y + 26), 5, fill=(42, 27, 21), outline=(140, 76, 56), width=1)
    text(draw, (x + 13, y + 13), value, f, (255, 198, 168), "lm")


def save(img, name):
    img = img.resize((img.width // S, img.height // S), Image.LANCZOS)
    path = OUT / name
    img.save(path, "PNG", optimize=True)
    print(path)


def switch(draw, x, y, on):
    rr(draw, (x, y, x + 38, y + 18), 9, fill=FIELD, outline=GOLD if on else EDGE, width=1)
    cx = x + 28 if on else x + 10
    cy = y + 9
    draw.ellipse([sc(cx - 6), sc(cy - 6), sc(cx + 6), sc(cy + 6)], fill=GOLD if on else (120, 112, 98))


def toggle_row(draw, x, y, w, label, on):
    text(draw, (x, y + 13), label, font("serif", 13), TEXT, "lm")
    switch(draw, x + w - 38, y + 4, on)


def card(draw, x, y, w, h, title):
    rr(draw, (x, y, x + w, y + h), 3, fill=CARD, outline=EDGE, width=1)
    draw.rectangle([sc(x + 1), sc(y + 1), sc(x + w - 1), sc(y + 32)], fill=CARD_HEAD)
    line(draw, [(x + 1, y + 32), (x + w - 1, y + 32)], (52, 46, 35), 1)
    draw.rectangle([sc(x + 1), sc(y + 1), sc(x + 3), sc(y + 32)], fill=GOLD)
    text(draw, (x + 14, y + 16), title, font("mono", 11), GOLD, "lm")


# --------------------------------------------------------------------------
# Banner
# --------------------------------------------------------------------------

def banner_png():
    W, H = 1280, 360
    img = gradient(W * S, H * S, BG_TOP, BG_BOTTOM)
    glow(img, 170, 180, 190, 150, (212, 175, 55, 42), 56)
    d = ImageDraw.Draw(img)
    rr(d, (18, 18, W - 18, H - 18), 18, outline=EDGE, width=3)
    rr(d, (27, 27, W - 27, H - 27), 13, outline=EDGE_SOFT, width=1)

    rr(d, (56, 82, 240, 266), 20, fill=(16, 15, 13), outline=GOLD, width=2)
    paste_icon(img, 64, 90, 168)
    d = ImageDraw.Draw(img)

    text(d, (286, 70), "PopLoot Forever", font("bold", 68), TEXT)
    line(d, [(290, 166), (1160, 166)], EDGE, 1)
    text(d, (290, 184), "Auto loot filter with a short pop of what was taken and left", font("serif", 23), MUTED)
    text(d, (290, 228), "World of Warcraft: Forever 1.60.1  \u00b7  Interface 16001  \u00b7  Lua 5.1",
         font("mono", 14), GOLD)

    chips = ["quality", "vendor value", "professions", "stack top-ups"]
    x = 290
    fnt = font("mono_r", 12)
    for label in chips:
        w = text_width(d, label, fnt) + 26
        rr(d, (x, 266, x + w, 294), 14, fill=(27, 25, 21), outline=EDGE, width=1)
        text(d, (x + 13, 280), label, fnt, MUTED, "lm")
        x += w + 8
    ver = "Version 1.2.1  \u00b7  MIT"
    w = text_width(d, ver, fnt) + 28
    rr(d, (x, 266, x + w, 294), 14, fill=(44, 35, 20), outline=GOLD, width=1)
    text(d, (x + 14, 280), ver, font("mono", 12), (255, 233, 190), "lm")
    save(img, "banner.png")


def banner_svg():
    ic = Image.open(ICON).convert("RGBA").resize((168, 168), Image.LANCZOS)
    buf = io.BytesIO()
    ic.save(buf, "PNG")
    data = base64.b64encode(buf.getvalue()).decode("ascii")
    chips = ["quality", "vendor value", "professions", "stack top-ups"]
    chip_svg = []
    x = 290
    for label in chips:
        w = int(len(label) * 7.4) + 26
        chip_svg.append(
            f'<rect x="{x}" y="266" width="{w}" height="28" rx="14" fill="#1b1915" stroke="#362f23"/>'
            f'<text x="{x + 13}" y="285" font-family="Consolas, monospace" font-size="12" fill="#8f8776">{label}</text>'
        )
        x += w + 8
    ver = "Version 1.2.1  \u00b7  MIT"
    vw = int(len(ver) * 7.4) + 28
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="360" viewBox="0 0 1280 360" role="img" aria-label="PopLoot Forever banner">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#151412"/><stop offset="1" stop-color="#090807"/>
    </linearGradient>
    <radialGradient id="glow" cx="0.13" cy="0.5" r="0.4">
      <stop offset="0" stop-color="#d4af37" stop-opacity="0.28"/><stop offset="1" stop-color="#d4af37" stop-opacity="0"/>
    </radialGradient>
    <clipPath id="iconclip"><rect x="64" y="90" width="168" height="168" rx="15"/></clipPath>
  </defs>
  <rect width="1280" height="360" fill="url(#bg)"/>
  <rect width="1280" height="360" fill="url(#glow)"/>
  <rect x="18" y="18" width="1244" height="324" rx="18" fill="none" stroke="#362f23" stroke-width="3"/>
  <rect x="27" y="27" width="1226" height="306" rx="13" fill="none" stroke="#584b33" stroke-width="1"/>
  <rect x="56" y="82" width="184" height="184" rx="20" fill="#100f0d" stroke="#d4af37" stroke-width="2"/>
  <image x="64" y="90" width="168" height="168" href="data:image/png;base64,{data}" clip-path="url(#iconclip)"/>
  <text x="286" y="144" font-family="Georgia, 'DejaVu Serif', serif" font-weight="700" font-size="68" fill="#e4ddcd">PopLoot Forever</text>
  <line x1="290" y1="166" x2="1160" y2="166" stroke="#362f23"/>
  <text x="290" y="207" font-family="Georgia, 'DejaVu Serif', serif" font-size="23" fill="#8f8776">Auto loot filter with a short pop of what was taken and left</text>
  <text x="290" y="242" font-family="Consolas, monospace" font-weight="700" font-size="14" fill="#d4af37">World of Warcraft: Forever 1.60.1  \u00b7  Interface 16001  \u00b7  Lua 5.1</text>
  {"".join(chip_svg)}
  <rect x="{x}" y="266" width="{vw}" height="28" rx="14" fill="#2c2314" stroke="#d4af37"/>
  <text x="{x + 14}" y="285" font-family="Consolas, monospace" font-weight="700" font-size="12" fill="#ffe9be">{ver}</text>
</svg>
'''
    (OUT / "banner.svg").write_text(svg, encoding="utf-8", newline="\n")
    print(OUT / "banner.svg")


# --------------------------------------------------------------------------
# Loot pass flow diagram (SVG)
# --------------------------------------------------------------------------

def flow_svg():
    def box(x, y, w, h, title, lines, accent="#d4af37", title_size=15):
        parts = [
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="#15140f" stroke="#584b33" stroke-width="1.5"/>',
            f'<rect x="{x}" y="{y}" width="4" height="{h}" rx="2" fill="{accent}"/>',
            f'<text x="{x + 18}" y="{y + 28}" font-family="Georgia, serif" font-weight="700" font-size="{title_size}" fill="#e4ddcd">{title}</text>',
        ]
        for i, value in enumerate(lines):
            parts.append(
                f'<text x="{x + 18}" y="{y + 52 + i * 20}" font-family="Consolas, monospace" font-size="12" fill="#8f8776">{value}</text>'
            )
        return "\n  ".join(parts)

    def arrow(x1, y1, x2, y2):
        return f'<path d="M{x1},{y1} C{x1},{(y1 + y2) // 2} {x2},{(y1 + y2) // 2} {x2},{y2}" fill="none" stroke="#d4af37" stroke-width="2" marker-end="url(#head)"/>'

    rules = [
        ("ALWAYS", "money, quest items, bags and keys, always-take list"),
        ("QUALITY", "items at or above the minimum quality"),
        ("VALUE", "cheaper items above the per-unit vendor price"),
        ("MATS", "profession materials, trade goods, gems, recipes"),
        ("SCROLLS", "unidentified mage scrolls (mages only)"),
        ("STACKS", "items that top up a partial stack in your bags"),
        ("LISTS", "never-take items are left; lists are per character"),
    ]
    rules_svg = "\n  ".join(
        f'<text x="358" y="{270 + i * 21}" font-family="Consolas, monospace" font-size="11.5" fill="#8f8776">'
        f'<tspan fill="#d4af37" font-weight="700">{key}</tspan>  {body}</text>'
        for i, (key, body) in enumerate(rules)
    )
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="700" viewBox="0 0 1120 700" role="img" aria-label="PopLoot Forever loot pass flow">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#151412"/><stop offset="1" stop-color="#090807"/>
    </linearGradient>
    <marker id="head" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto">
      <path d="M0,0 L10,5 L0,10 z" fill="#d4af37"/>
    </marker>
  </defs>
  <rect width="1120" height="700" fill="url(#bg)"/>
  <rect x="14" y="14" width="1092" height="672" rx="14" fill="none" stroke="#362f23" stroke-width="2"/>
  <text x="40" y="60" font-family="Georgia, serif" font-weight="700" font-size="26" fill="#e4ddcd">How a loot pass works</text>
  <text x="40" y="88" font-family="Consolas, monospace" font-size="13" fill="#8f8776">PopLoot Forever 1.2.1  \u00b7  World of Warcraft: Forever 1.60.1  \u00b7  Interface 16001</text>

  {box(390, 112, 340, 62, "Loot window opens", ["LOOT_READY / LOOT_OPENED events"])}

  {box(60, 226, 250, 78, "Shift held", ["Take every slot normally;", "no filter rules applied."], accent="#8f8776")}
  {box(810, 226, 250, 78, "Ctrl held", ["Leave the loot window", "open and untouched."], accent="#8f8776")}
  {box(340, 214, 440, 220, "Evaluate each slot against the rules", [], accent="#d4af37")}
  {rules_svg}

  {arrow(560, 174, 560, 214)}
  {arrow(470, 174, 185, 226)}
  {arrow(650, 174, 935, 226)}

  {box(340, 470, 440, 64, "Take wanted slots with LootSlot", ["Closes the loot window once handled (optional)"], accent="#91cd7a")}
  {arrow(560, 434, 560, 470)}

  {box(340, 566, 440, 78, "Summary pop and optional chat line", ["Shows what was taken and what was left behind", "Example:  POPLOOT   took 3  \u00b7  left 2"], accent="#d4af37")}
  {arrow(560, 534, 560, 566)}

  <text x="560" y="668" text-anchor="middle" font-family="Consolas, monospace" font-size="11" fill="#6e675b">Uncached or unknown item data is handled conservatively until the client caches it.</text>
</svg>
'''
    (OUT / "loot-pass-flow.svg").write_text(svg, encoding="utf-8", newline="\n")
    print(OUT / "loot-pass-flow.svg")


# --------------------------------------------------------------------------
# Item tile glyphs (original vector drawings)
# --------------------------------------------------------------------------

def item_tile(draw, x, y, size, border, glyph, count=""):
    rr(draw, (x, y, x + size, y + size), 2, fill=BOX_BG, outline=border, width=1)
    cx, cy = x + size / 2, y + size / 2
    if glyph == "cloth":
        rr(draw, (cx - 7, cy - 6, cx + 7, cy + 7), 2, fill=(118, 96, 68), outline=(176, 150, 112), width=1)
        line(draw, [(cx - 7, cy - 1), (cx + 7, cy - 1)], (176, 150, 112), 1)
        line(draw, [(cx - 2, cy - 6), (cx - 2, cy + 7)], (176, 150, 112), 1)
    elif glyph == "ore":
        pts = [(cx - 8, cy + 5), (cx - 5, cy - 5), (cx + 1, cy - 8), (cx + 8, cy - 3),
               (cx + 8, cy + 5), (cx + 1, cy + 8), (cx - 5, cy + 8)]
        draw.polygon([(sc(px), sc(py)) for px, py in pts], fill=(108, 70, 46), outline=(184, 132, 84))
        line(draw, [(cx - 5, cy - 5), (cx + 8, cy + 5)], (184, 132, 84), 1)
    elif glyph == "gem":
        pts = [(cx, cy - 8), (cx + 7, cy - 2), (cx + 4, cy + 7), (cx - 4, cy + 7), (cx - 7, cy - 2)]
        draw.polygon([(sc(px), sc(py)) for px, py in pts], fill=(34, 110, 196), outline=(140, 196, 255))
        line(draw, [(cx - 7, cy - 2), (cx + 7, cy - 2)], (140, 196, 255), 1)
    elif glyph == "herb":
        draw.ellipse([sc(cx - 7), sc(cy - 4), sc(cx + 5), sc(cy + 8)], fill=(52, 106, 50), outline=(140, 205, 122), width=1)
        line(draw, [(cx + 4, cy - 7), (cx - 2, cy + 4)], (140, 205, 122), 2)
        line(draw, [(cx - 2, cy + 1), (cx - 6, cy - 3)], (140, 205, 122), 1)
    elif glyph == "scroll":
        rr(draw, (cx - 6, cy - 7, cx + 6, cy + 7), 2, fill=(206, 190, 150), outline=(248, 232, 190), width=1)
        rr(draw, (cx - 8, cy - 8, cx + 8, cy - 4), 2, fill=(150, 126, 86), outline=(248, 232, 190), width=1)
        line(draw, [(cx - 2, cy - 1), (cx + 3, cy - 1)], (96, 78, 52), 1)
        line(draw, [(cx - 2, cy + 3), (cx + 2, cy + 3)], (96, 78, 52), 1)
    elif glyph == "vial":
        draw.polygon([(sc(cx - 2), sc(cy - 7)), (sc(cx + 2), sc(cy - 7)), (sc(cx + 2), sc(cy - 2)),
                      (sc(cx + 6), sc(cy + 7)), (sc(cx - 6), sc(cy + 7)), (sc(cx - 2), sc(cy - 2))],
                     fill=(70, 140, 96), outline=(170, 226, 196))
    if count:
        text(draw, (x + size - 2, y + size - 1), count, font("mono", 8), (255, 255, 255), "rs")


# --------------------------------------------------------------------------
# Concept mockups (clearly labeled, not screenshots)
# --------------------------------------------------------------------------

def pop_concept():
    W, H = 1000, 470
    img = gradient(W * S, H * S, (24, 23, 20), (11, 10, 9))
    d = ImageDraw.Draw(img)
    badge(d, "CONCEPT MOCKUP \u2014 NOT AN IN-GAME SCREENSHOT")
    text(d, (W / 2, 82), "Loot pop summary", font("bold", 26), TEXT, "ma")
    text(d, (W / 2, 118), "A short-lived panel lists what the pass took and what it left.", font("serif", 15), MUTED, "ma")

    x, y, w, h = 290, 160, 420, 190
    rr(d, (x, y, x + w, y + h), 4, fill=(13, 12, 10), outline=GOLD_DIM, width=2)
    paste_icon(img, x + 10, y + 8, 18)
    d = ImageDraw.Draw(img)
    text(d, (x + 34, y + 17), "POPLOOT", font("mono", 12), GOLD, "lm")
    text(d, (x + w - 10, y + 17), "took 3  \u00b7  left 2", font("mono_r", 12), MUTED, "rm")
    line(d, [(x + 1, y + 32), (x + w - 1, y + 32)], (54, 47, 35), 1)

    text(d, (x + 12, y + 44), "TAKEN", font("mono", 11), GOLD, "la")
    tile_size = 30
    for i, (color, glyph, count) in enumerate([
        (QUALITY["Uncommon"], "cloth", "x5"),
        (QUALITY["Uncommon"], "ore", "x3"),
        (QUALITY["Rare"], "gem", "x1"),
    ]):
        item_tile(d, x + 12 + i * (tile_size + 4), y + 62, tile_size, color, glyph, count)

    text(d, (x + 12, y + 112), "LEFT", font("mono", 11), RED, "la")
    for i, (color, glyph, count) in enumerate([
        (QUALITY["Common"], "cloth", "x2"),
        (QUALITY["Poor"], "herb", "x1"),
    ]):
        item_tile(d, x + 12 + i * (tile_size + 4), y + 130, tile_size, color, glyph, count)

    text(d, (W / 2, 392), "Hover a tile for the item tooltip; the panel fades after a few seconds.",
         font("serif", 13), MUTED, "ma")
    text(d, (W / 2, 420), "Layout and palette illustration only; actual item icons come from the game client.",
         font("serif", 12), FAINT, "ma")
    save(img, "pop-concept.png")


def settings_concept():
    W, H = 820, 1010
    img = gradient(W * S, H * S, (24, 23, 20), (10, 9, 8))
    d = ImageDraw.Draw(img)
    badge(d, "CONCEPT MOCKUP \u2014 NOT AN IN-GAME SCREENSHOT")

    x, y, w, h = 30, 64, 760, 892
    rr(d, (x, y, x + w, y + h), 4, fill=WINDOW, outline=GOLD_DIM, width=2)

    # Header band
    draw_band = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([sc(x + 2), sc(y + 2), sc(x + w - 2), sc(y + 64)], fill=(27, 25, 21))
    line(d, [(x + 1, y + 64), (x + w - 1, y + 64)], EDGE_SOFT, 1)
    rr(d, (x + 18, y + 10, x + 64, y + 56), 3, fill=FIELD, outline=GOLD_DIM, width=1)
    paste_icon(img, x + 21, y + 13, 40)
    d = ImageDraw.Draw(img)
    text(d, (x + 76, y + 24), "PopLoot", font("bold", 22), GOLD, "lm")
    text(d, (x + 76, y + 46), "FOREVER LOOT FILTER", font("mono_r", 10), FAINT, "lm")
    px, py = x + w - 150, y + 22
    rr(d, (px, py, px + 112, py + 26), 3, fill=FIELD, outline=EDGE, width=1)
    d.ellipse([sc(px + 9), sc(py + 9), sc(px + 16), sc(py + 16)], fill=GREEN)
    text(d, (px + 22, py + 13), "FILTER ON", font("mono", 11), GREEN, "lm")
    cx0, cy0 = x + w - 42, y + 10
    rr(d, (cx0, cy0, cx0 + 24, cy0 + 24), 3, fill=FIELD, outline=EDGE, width=1)
    text(d, (cx0 + 12, cy0 + 12), "X", font("mono", 11), MUTED, "mm")

    card_x, card_w = x + 28, w - 56
    inner_x, inner_w = card_x + 16, card_w - 32

    # Card 1: FILTERING
    c1y = y + 78
    card(d, card_x, c1y, card_w, 340, "FILTERING")
    hero_y = c1y + 44
    rr(d, (inner_x, hero_y, inner_x + inner_w, hero_y + 40), 2, fill=FIELD, outline=EDGE, width=1)
    text(d, (inner_x + 12, hero_y + 20), "Filter my loot", font("bold", 14), TEXT, "lm")
    text(d, (inner_x + 132, hero_y + 20), "money, quest items and the rules below", font("mono_r", 10), FAINT, "lm")
    switch(d, inner_x + inner_w - 48, hero_y + 11, True)

    qy = hero_y + 54
    text(d, (inner_x, qy), "MINIMUM QUALITY", font("mono", 10), MUTED, "la")
    text(d, (inner_x + 140, qy), "this quality and above", font("mono_r", 10), FAINT, "la")
    qnames = ["Poor", "Common", "Uncommon", "Rare", "Epic"]
    gap = 4
    qw = (inner_w - gap * 4) / 5
    qb_y = qy + 18
    for i, name in enumerate(qnames):
        bx = inner_x + i * (qw + gap)
        selected = name == "Uncommon"
        color = QUALITY[name]
        if selected:
            fill = (max(0, int(18 + color[0] * 0.18)), max(0, int(16 + color[1] * 0.18)),
                    max(0, int(14 + color[2] * 0.18)))
            rr(d, (bx, qb_y, bx + qw, qb_y + 32), 2, fill=fill, outline=color, width=1)
            d.rectangle([sc(bx + 1), sc(qb_y + 29), sc(bx + qw - 1), sc(qb_y + 31)], fill=color)
        else:
            rr(d, (bx, qb_y, bx + qw, qb_y + 32), 2, fill=FIELD, outline=EDGE, width=1)
        text(d, (bx + qw / 2, qb_y + 16), name, font("serif", 12), color if selected else MUTED, "mm")

    ty = qb_y + 44
    toggle_row(d, inner_x, ty, inner_w, "Take cheap items that sell well", True)

    py = ty + 30
    px = inner_x
    for value, coin, fw in [("0", "g", 96), ("10", "s", 64), ("0", "c", 64)]:
        rr(d, (px, py, px + fw, py + 24), 2, fill=FIELD, outline=EDGE, width=1)
        text(d, (px + fw - 16, py + 12), value, font("serif", 12), TEXT, "rm")
        coin_color = {"g": (212, 175, 55), "s": (192, 192, 192), "c": (196, 124, 84)}[coin]
        d.ellipse([sc(px + fw - 12), sc(py + 7), sc(px + fw - 4), sc(py + 15)], fill=coin_color)
        px += fw + 6
    text(d, (px + 4, py + 12), "per unit", font("mono_r", 10), MUTED, "lm")

    hy = py + 42
    line(d, [(inner_x, hy), (inner_x + inner_w, hy)], (56, 49, 37), 1)
    for i, label in enumerate([
        "Profession materials, gems, recipes",
        "Mage scrolls",
        "Top up partial stacks",
    ]):
        toggle_row(d, inner_x, hy + 10 + i * 28, inner_w, label, True)

    # Card 2: LOOT WINDOW & POP
    c2y = c1y + 340 + 12
    card(d, card_x, c2y, card_w, 180, "LOOT WINDOW & POP")
    for i, label in enumerate([
        "Pop a summary after each pass",
        "Close the window when the wanted loot is taken",
        "Report what was left in chat",
    ]):
        toggle_row(d, inner_x, c2y + 42 + i * 28, inner_w, label, True)
    rr(d, (inner_x, c2y + 146, inner_x + 150, c2y + 172), 2, fill=(62, 48, 30), outline=GOLD, width=1)
    text(d, (inner_x + 75, c2y + 159), "Preview the pop", font("serif", 12), (255, 238, 200), "mm")

    # Card 3: ITEM LISTS
    c3y = c2y + 180 + 12
    card(d, card_x, c3y, card_w, 232, "ITEM LISTS")
    text(d, (inner_x, c3y + 46), "Lists for <character>  \u00b7  saved per character", font("mono_r", 10), MUTED, "lm")
    box_y = c3y + 62
    box_h = 156
    box_w = (inner_w - 12) / 2
    for idx, (title, accent, tiles, count) in enumerate([
        ("ALWAYS TAKE", GOLD, [(QUALITY["Rare"], "scroll", ""), (QUALITY["Uncommon"], "vial", "")], "2"),
        ("NEVER TAKE", RED, [(QUALITY["Common"], "cloth", "")], "1"),
    ]):
        bx = inner_x + idx * (box_w + 12)
        rr(d, (bx, box_y, bx + box_w, box_y + box_h), 2, fill=BOX_BG, outline=EDGE, width=1)
        text(d, (bx + 10, box_y + 14), title, font("mono", 10), accent, "lm")
        text(d, (bx + box_w - 54, box_y + 14), count, font("mono_r", 10), accent, "rm")
        text(d, (bx + box_w - 8, box_y + 14), "CLEAR", font("mono", 9), FAINT, "rm")
        line(d, [(bx + 1, box_y + 26), (bx + box_w - 1, box_y + 26)], (42, 37, 29), 1)
        for i, (color, glyph, cnt) in enumerate(tiles):
            item_tile(d, bx + 10 + i * 32, box_y + 38, 30, color, glyph, cnt)
        text(d, (bx + box_w / 2, box_y + box_h - 12), "Right-click a slot to remove", font("mono_r", 9),
             FAINT, "mm")

    line(d, [(x + 1, y + h - 36), (x + w - 1, y + h - 36)], EDGE_SOFT, 1)
    text(d, (x + 18, y + h - 18), "Shift-loot takes all  \u00b7  Ctrl opens the loot window as-is  \u00b7  /poploot",
         font("mono_r", 10), FAINT, "lm")
    text(d, (x + w - 18, y + h - 18), "v1.2.1", font("mono_r", 10), FAINT, "rm")

    text(d, (W / 2, 982), "Layout and palette illustration only; actual appearance depends on UI scale and fonts.",
         font("serif", 12), FAINT, "ma")
    save(img, "settings-concept.png")


if __name__ == "__main__":
    banner_png()
    banner_svg()
    flow_svg()
    pop_concept()
    settings_concept()
