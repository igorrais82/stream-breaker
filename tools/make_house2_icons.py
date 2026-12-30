"""Production icon set for Stream Breaker from the approved house2 render (variant A).

Inputs (1024x1024, rendered by tools/icon_render_3d, variant "ha" / "had"):
  docs/icons/candidates/3d_house2_a.png   — master for square icons (root, store, legacy)
  docs/icons/candidates/3d_house2_ad.png  — wide shot for Android adaptive layers

Outputs:
  icon.png (256), icon.ico (16..256), docs/icons/rustore_512.png,
  assets/android/icon_192.png, assets/android/adaptive_fg_432.png, assets/android/adaptive_bg_432.png,
  docs/icons/icon_masks_preview.png — QA sheet (sizes, large icons, adaptive masks)
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAND = os.path.join(ROOT, "docs", "icons", "candidates")
ANDROID = os.path.join(ROOT, "assets", "android")
ICONS = os.path.join(ROOT, "docs", "icons")
NAVY = (10, 13, 21)


def load_master(name):
    im = Image.open(os.path.join(CAND, name)).convert("RGB")
    return im


def rsize(im, size):
    if isinstance(size, int):
        size = (size, size)
    return im.resize(size, Image.Resampling.LANCZOS).convert("RGBA")


def make_square_icons(master):
    # root icon.png (256) — full-bleed opaque
    big = rsize(master, 256)
    big.save(os.path.join(ROOT, "icon.png"))
    # Windows .ico: all sizes 16..256, иначе Godot ругается при экспорте
    ico_sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    ico_images = [rsize(master, s) for s in ico_sizes]
    ico_images[-1].save(os.path.join(ROOT, "icon.ico"), format="ICO", sizes=ico_sizes, append_images=ico_images[:-1])
    # RuStore 512
    rsize(master, 512).save(os.path.join(ICONS, "rustore_512.png"))
    # legacy Android launcher 192
    rsize(master, 192).save(os.path.join(ANDROID, "icon_192.png"))
    return ico_images


def rounded_rect_alpha(size, half, corner, feather):
    """Alpha mask: 1 inside a centred rounded square (half-size, corner radius), smooth fade to 0 over `feather` px."""
    c = (size - 1) / 2.0
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
    dx = np.maximum(np.abs(xs - c) - (half - corner), 0.0)
    dy = np.maximum(np.abs(ys - c) - (half - corner), 0.0)
    d = np.sqrt(dx * dx + dy * dy) - corner
    a = np.clip(1.0 - d / feather, 0.0, 1.0)
    a = a * a * (3.0 - 2.0 * a)
    return Image.fromarray(np.round(a * 255.0).astype(np.uint8), "L")


def make_adaptive(wide):
    # ФОН: размытый и приглушённый широкий кадр — бесшовно продолжает сцену под параллакс лаунчера
    bg = rsize(wide, 432).convert("RGB").filter(ImageFilter.GaussianBlur(15))
    bg = Image.blend(bg, Image.new("RGB", (432, 432), NAVY), 0.22)
    bg = Image.eval(bg, lambda v: int(v * 0.72))
    bg.save(os.path.join(ANDROID, "adaptive_bg_432.png"))
    # ПЕРЕДНИЙ ПЛАН: чёткая центральная сцена (~296 px) с плавным растворением в фон к краям канвы 432
    # Гарантированно видимая зона лаунчера — круг d=288 px — целиком внутри чёткой зоны.
    fg = rsize(wide, 432)
    alpha = rounded_rect_alpha(432, 148, 62, 36)
    fg.putalpha(alpha)
    fg.save(os.path.join(ANDROID, "adaptive_fg_432.png"))
    return bg.convert("RGBA"), fg


def _mask_circle(n):
    c = (n - 1) / 2.0
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    return Image.fromarray(np.where((xs - c) ** 2 + (ys - c) ** 2 <= c * c, 255, 0).astype(np.uint8), "L")


def _mask_squircle(n, power=4.4):
    c = (n - 1) / 2.0
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    v = np.abs((xs - c) / c) ** power + np.abs((ys - c) / c) ** power
    return Image.fromarray(np.where(v <= 1.0, 255, 0).astype(np.uint8), "L")


def _mask_roundrect(n, radius_frac=0.22):
    im = Image.new("L", (n, n), 0)
    ImageDraw.Draw(im).rounded_rectangle([0, 0, n - 1, n - 1], radius=int(round(n * radius_frac)), fill=255)
    return im


def _viewport(comp, view=288):
    left = (comp.size[0] - view) // 2
    return comp.crop((left, left, left + view, left + view))


def _masked(comp, mask_fn, out, view=288):
    crop = _viewport(comp, view).resize((out, out), Image.Resampling.LANCZOS)
    m = mask_fn(out).resize((out, out), Image.Resampling.LANCZOS)
    res = Image.new("RGBA", (out, out), (0, 0, 0, 0))
    res.paste(crop, (0, 0), m)
    return res


def _checker(size, cell=12):
    im = Image.new("RGBA", (size, size), (205, 208, 215, 255))
    d = ImageDraw.Draw(im)
    for y in range(0, size, cell):
        for x in range(0, size, cell):
            if ((x // cell) + (y // cell)) % 2 == 0:
                d.rectangle([x, y, x + cell - 1, y + cell - 1], fill=(236, 238, 242, 255))
    return im


def build_preview(ico_images, comp, bg, fg):
    W, H = 1560, 1130
    sheet = Image.new("RGB", (W, H), (16, 19, 34))
    dr = ImageDraw.Draw(sheet)
    light = (238, 240, 246)
    dim = (185, 195, 220)
    acc = (255, 200, 120)

    def lab(x, y, text, col=dim):
        dr.text((x, y), text, fill=col)

    # --- 1. root icon.png 256 + мелкие размеры
    icon256 = Image.open(os.path.join(ROOT, "icon.png")).convert("RGBA")
    sheet.paste(icon256, (24, 40), icon256)
    lab(24, 18, "icon.png  256x256", acc)
    dr.rectangle([304, 26, 304 + 280, 26 + 280], fill=light)
    sheet.paste(icon256, (316, 38))
    lab(304, 8, "on light bg", dim)
    x = 24
    for s in (96, 64, 48, 32, 24, 16):
        t = icon256.resize((s, s), Image.Resampling.LANCZOS)
        sheet.paste(t, (x, 336), t)
        lab(x, 336 + s + 3, str(s), (140, 150, 175))
        x += s + 16
    dr.rectangle([24, 456, 24 + 300, 456 + 72], fill=light)
    x = 34
    for s in (64, 48, 32, 24, 16):
        t = icon256.resize((s, s), Image.Resampling.LANCZOS)
        sheet.paste(t, (x, 456 + (72 - s) // 2), t)
        x += s + 14
    lab(24, 440, "small sizes on light", dim)

    # --- 2. icon.ico (все размеры из файла)
    lab(620, 18, "icon.ico  128 / 64 / 48 / 32 / 24 / 16", acc)
    ico = Image.open(os.path.join(ROOT, "icon.ico"))
    x = 620
    for s in (128, 64, 48, 32, 24, 16):
        im = ico.ico.getimage((s, s)).convert("RGBA")
        sheet.paste(im, (x, 40 + (128 - s) // 2), im)
        x += s + 18
    dr.rectangle([620, 196, 620 + 420, 196 + 76], fill=light)
    x = 630
    for s in (64, 48, 32, 24, 16):
        im = ico.ico.getimage((s, s)).convert("RGBA")
        sheet.paste(im, (x, 196 + (76 - s) // 2), im)
        x += s + 14
    # иконка в рамке окна Windows (16 и 32)
    dr.rectangle([620, 292, 900, 330], fill=(32, 32, 36), outline=(70, 70, 78))
    im16 = ico.ico.getimage((16, 16)).convert("RGBA")
    im32 = ico.ico.getimage((32, 32)).convert("RGBA")
    sheet.paste(im16, (628, 303), im16)
    dr.text((652, 305), "Stream Breaker", fill=(235, 235, 235))
    sheet.paste(im32, (628, 346), im32)
    lab(620, 276, "title bar 16px / taskbar 32px on dark UI", dim)

    # --- 3. RuStore 512 (показан 256) + legacy 192
    rus = Image.open(os.path.join(ICONS, "rustore_512.png")).convert("RGBA")
    lab(1066, 18, "rustore_512.png  512 (shown 256)", acc)
    sheet.paste(rus.resize((256, 256), Image.Resampling.LANCZOS), (1066, 40))
    lab(1340, 18, "icon_192.png  192 (legacy)", acc)
    leg = Image.open(os.path.join(ANDROID, "icon_192.png")).convert("RGBA")
    sheet.paste(leg, (1340, 40), leg)
    x = 1340
    for s in (72, 48, 32):
        t = leg.resize((s, s), Image.Resampling.LANCZOS)
        sheet.paste(t, (x, 250 if s == 72 else (274 if s == 48 else 290)), t)
        x += s + 12
    lab(1340, 330, "192 -> 72 / 48 / 32", dim)

    # --- 4. adaptive: маски лаунчера (видимая зона 288 px)
    lab(24, 566, "adaptive composite, launcher viewport 288 px shown at 176 — circle / squircle / rounded 22% / square", acc)
    masks = [("circle", _mask_circle), ("squircle", _mask_squircle), ("rounded", _mask_roundrect),
             ("square", lambda n: Image.new("L", (n, n), 255))]
    x = 24
    for name, fn in masks:
        m = _masked(comp, fn, 176)
        # тёмная подложка-плитка под маской
        dr.rectangle([x - 2, 590 - 2, x + 178, 590 + 178], fill=(24, 28, 46))
        sheet.paste(m, (x, 590), m)
        lab(x, 590 + 182, name, (150, 160, 185))
        x += 196
    # circle в мелких размерах
    lab(24, 810, "adaptive circle at 96 / 64 / 48 / 32 / 24", acc)
    x = 24
    for s in (96, 64, 48, 32, 24):
        m = _masked(comp, _mask_circle, s)
        sheet.paste(m, (x, 838 + (96 - s) // 2), m)
        x += s + 16

    # --- 5. слои adaptive
    lab(900, 566, "adaptive layers (432 -> 216 fg over bg, bg, fg over checker)", acc)
    comp_small = comp.resize((216, 216), Image.Resampling.LANCZOS)
    sheet.paste(comp_small, (900, 590))
    bgs = bg.resize((216, 216), Image.Resampling.LANCZOS)
    ch = _checker(216)
    fgs = fg.resize((216, 216), Image.Resampling.LANCZOS)
    ch.alpha_composite(fgs)
    sheet.paste(ch, (1130, 590), ch)
    lab(900, 812, "fg over bg 432", (150, 160, 185))
    lab(1130, 812, "fg_432 on checker (alpha fade)", (150, 160, 185))

    # --- 6. детальный вид видимой зоны 288->248: круг и квадрат, на тёмном и светлом
    lab(24, 950, "adaptive visible area 288 px -> 248: circle (dark) / square (dark) / circle + square on light", acc)
    sheet.paste(_masked(comp, _mask_circle, 150), (24, 972), _masked(comp, _mask_circle, 150))
    sheet.paste(_masked(comp, lambda n: Image.new("L", (n, n), 255), 150), (190, 972))
    dr.rectangle([356, 968, 356 + 460, 968 + 154], fill=light)
    sheet.paste(_masked(comp, _mask_circle, 118), (372, 986), _masked(comp, _mask_circle, 118))
    sheet.paste(_masked(comp, _mask_roundrect, 118), (520, 986), _masked(comp, _mask_roundrect, 118))
    sheet.paste(_masked(comp, _mask_squircle, 118), (668, 986), _masked(comp, _mask_squircle, 118))

    out = os.path.join(ICONS, "icon_masks_preview.png")
    sheet.save(out)
    print("preview:", out, sheet.size)


def main():
    master = load_master("3d_house2_a.png")
    wide = load_master("3d_house2_ad.png")
    ico_images = make_square_icons(master)
    bg, fg = make_adaptive(wide)
    comp = Image.alpha_composite(bg, fg)
    build_preview(ico_images, comp, bg, fg)
    for p in ["icon.png", "icon.ico", "docs/icons/rustore_512.png", "docs/icons/icon_masks_preview.png",
              "assets/android/icon_192.png", "assets/android/adaptive_fg_432.png", "assets/android/adaptive_bg_432.png"]:
        fp = os.path.join(ROOT, p)
        print("%-42s %7d bytes" % (p, os.path.getsize(fp)))


if __name__ == "__main__":
    main()
