from PIL import Image, ImageDraw
import os
d = r"C:\Projects\Stream Breaker\docs\icons\candidates"
names = ["a", "b", "c"]
imgs = [Image.open(os.path.join(d, "3d_house2_%s.png" % n)).convert("RGB") for n in names]
W = 3 * 512 + 4 * 24
H = 24 + 512 + 22 + 100 + 18 + 76 + 24
sheet = Image.new("RGB", (W, H), (13, 16, 32))
dr = ImageDraw.Draw(sheet)
for i, im in enumerate(imgs):
    x = 24 + i * (512 + 24)
    sheet.paste(im.resize((512, 512), Image.LANCZOS), (x, 24))
    dr.text((x + 4, 6), "3d_house2_%s  1024->512" % names[i], fill=(190, 200, 225))
    # row 1: dark bg
    px = x
    for s in (96, 64, 48, 32):
        t = im.resize((s, s), Image.LANCZOS)
        sheet.paste(t, (px, 558))
        px += s + 18
    # row 2: on light bg
    dr.rectangle([x, 672, x + 270, 672 + 74], fill=(236, 238, 245))
    px = x + 8
    for s in (64, 48, 32):
        t = im.resize((s, s), Image.LANCZOS)
        sheet.paste(t, (px, 672 + (74 - s) // 2))
        px += s + 16
    # save previews
    pv = os.path.join(d, "preview_64")
    os.makedirs(pv, exist_ok=True)
    im.resize((64, 64), Image.LANCZOS).save(os.path.join(pv, "3d_house2_%s_64.png" % names[i]))
    im.resize((48, 48), Image.LANCZOS).save(os.path.join(pv, "3d_house2_%s_48.png" % names[i]))
out = os.path.join(d, "contact_sheet_house2.png")
sheet.save(out)
print(out, sheet.size)
