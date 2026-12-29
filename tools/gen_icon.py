"""Draws the pixel-art app icon and Windows .ico."""
from PIL import Image, ImageDraw
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = 32
img = Image.new("RGBA", (S, S), (13, 17, 28, 255))
d = ImageDraw.Draw(img)

# sky gradient blocks
for y in range(S):
    k = y / (S - 1)
    col = (int(13 + 22 * k), int(17 + 14 * k), int(35 + 34 * k), 255)
    d.rectangle([0, y, S, y], fill=col)
# sunset sun + scanline tint
d.rectangle([24, 3, 28, 7], fill=(255, 96, 140, 255))
d.rectangle([26, 2, 27, 8], fill=(255, 122, 158, 255))
d.rectangle([23, 4, 29, 6], fill=(255, 122, 158, 255))
# stars
for x, y in [(4, 4), (18, 3), (11, 2), (29, 12)]:
    d.point((x, y), fill=(246, 243, 234, 255))
# ground
d.rectangle([0, 26, 32, 32], fill=(44, 104, 68, 255))
d.rectangle([0, 26, 32, 27], fill=(72, 150, 86, 255))
for x in range(2, 32, 5):
    d.point((x, 29), fill=(30, 78, 52, 255))
    d.point((x + 2, 31), fill=(30, 78, 52, 255))

# house body (brick)
d.rectangle([5, 13, 21, 25], fill=(204, 104, 70, 255))
d.rectangle([5, 13, 21, 14], fill=(236, 136, 94, 255))
for y in range(16, 25, 3):
    for x in range(6, 21, 5):
        d.rectangle([x + (2 if (y // 3) % 2 else 0), y, x + (2 if (y // 3) % 2 else 0) + 1, y], fill=(160, 72, 54, 255))
# broken right edge of house
for x0, y0, w, h in [(19, 15, 3, 2), (18, 19, 4, 2), (20, 22, 2, 3)]:
    d.rectangle([x0, y0, x0 + w - 1, y0 + h - 1], fill=(38, 32, 60, 255))
# roof
roof = [(4, 13), (14, 4), (23, 13)]
d.polygon(roof, fill=(49, 61, 97, 255))
d.line([(4, 13), (14, 4), (23, 13)], fill=(255, 88, 148, 255), width=1)
d.rectangle([14, 4, 15, 4], fill=(255, 88, 148, 255))
for x, y in [(9, 9), (12, 7), (16, 7), (19, 9), (13, 10), (17, 10)]:
    d.point((x, y), fill=(86, 104, 150, 255))
# chimney
d.rectangle([18, 6, 20, 10], fill=(78, 86, 114, 255))
d.rectangle([18, 5, 20, 5], fill=(120, 130, 160, 255))
# windows (lit cyan)
for x0 in (7, 15):
    d.rectangle([x0, 16, x0 + 3, 19], fill=(77, 232, 255, 255))
    d.rectangle([x0 + 1, 17, x0 + 2, 18], fill=(214, 251, 255, 255))
    d.point((x0 + 2, 16), fill=(28, 96, 124, 255))
    d.point((x0, 19), fill=(28, 96, 124, 255))
# door
d.rectangle([11, 20, 14, 25], fill=(58, 36, 30, 255))
d.rectangle([12, 21, 13, 25], fill=(104, 62, 42, 255))
d.point((13, 23), fill=(255, 212, 71, 255))
# porch
d.rectangle([9, 26, 16, 26], fill=(168, 178, 196, 255))
# flying bricks
for x, y, c in [(25, 9, (236, 136, 94, 255)), (28, 12, (204, 104, 70, 255)), (26, 16, (160, 72, 54, 255)), (29, 21, (236, 136, 94, 255))]:
    d.rectangle([x, y, x + 2, y + 1], fill=c)
    d.point((x, y), fill=(255, 196, 150, 255))
# hammer (diagonal handle, steel head) in front right
for i in range(9):
    x = 25 - i
    y = 30 - i
    d.rectangle([x, y, x + 1, y + 1], fill=(196, 126, 58, 255))
    d.point((x, y), fill=(255, 196, 110, 255))
# hammer head
head = Image.new("RGBA", (S * 4, S * 4), (0, 0, 0, 0))
hd = ImageDraw.Draw(head)
hd.polygon([(14 * 4, 15 * 4), (19 * 4, 11 * 4), (24 * 4, 16 * 4), (19 * 4, 20 * 4)], fill=(170, 184, 204, 255))
hd.polygon([(15 * 4, 15 * 4), (19 * 4, 12 * 4), (22 * 4, 15 * 4), (18 * 4, 18 * 4)], fill=(233, 240, 250, 255))
head = head.resize((S, S), Image.Resampling.NEAREST)
img.alpha_composite(head)
# punch a few pixels for steel facet
d = ImageDraw.Draw(img)
d.rectangle([20, 15, 22, 16], fill=(108, 124, 150, 255))

# crisp border
d.rectangle([0, 0, S - 1, S - 1], outline=(9, 12, 20, 255))
big = img.resize((256, 256), Image.Resampling.NEAREST)
big.save(os.path.join(ROOT, "icon.png"))
# ICO должен содержать все размеры (16..256), иначе Godot ругается при экспорте.
big.resize((128, 128), Image.Resampling.NEAREST).save(os.path.join(ROOT, "icon_preview.png"))
ico_sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
ico_images = [img.resize(s, Image.Resampling.NEAREST) for s in ico_sizes]
ico_images[-1].save(os.path.join(ROOT, "icon.ico"), format="ICO", sizes=ico_sizes, append_images=ico_images[:-1])
print("icon written")
