"""Draws the app icon (1024x1024, no transparency) in the menu's style:
cream paper, a double rule frame and an oxblood "D" in Playfair Display.

    python3 scripts/make_app_icon.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "App/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
SIZE = 1024
PAPER, INK, ACCENT = (244, 237, 225), (29, 26, 22), (122, 46, 42)

img = Image.new("RGB", (SIZE, SIZE), PAPER)
d = ImageDraw.Draw(img)

# Double rule frame, like the cover's masthead.
for inset, width in ((92, 10), (122, 4)):
    d.rectangle([inset, inset, SIZE - inset, SIZE - inset], outline=INK, width=width)

# Monogram.
font = ImageFont.truetype(str(ROOT / "App/Fonts/PlayfairDisplay-Bold.ttf"), 600)
box = d.textbbox((0, 0), "D", font=font)
w, h = box[2] - box[0], box[3] - box[1]
d.text(((SIZE - w) / 2 - box[0], (SIZE - h) / 2 - box[1] - 30), "D", font=font, fill=ACCENT)

# A small rule and dot under it, like a menu divider.
y = 790
d.line([(SIZE / 2 - 110, y), (SIZE / 2 - 30, y)], fill=INK, width=4)
d.line([(SIZE / 2 + 30, y), (SIZE / 2 + 110, y)], fill=INK, width=4)
d.ellipse([SIZE / 2 - 9, y - 9, SIZE / 2 + 9, y + 9], fill=ACCENT)

img.save(OUT, "PNG")
print(f"Wrote {OUT.relative_to(ROOT)}")
