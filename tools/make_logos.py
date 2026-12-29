# -*- coding: utf-8 -*-
"""Процедурные пиксель-арт логотипы Stream Breaker (4 варианта) + превью.
Запуск: python tools/make_logos.py
Выход: assets/logos/logo_v1..v4.png (прозрачный фон), docs/logos_preview.png
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "logos")
os.makedirs(OUT, exist_ok=True)
FONT = os.path.join(ROOT, "assets", "fonts", "PixelifySans-SemiBold.ttf")
FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "PixelifySans-SemiBold.ttf")

BG = (10, 14, 24, 255)
WHITE = (244, 246, 238, 255)
CYAN = (77, 232, 255, 255)
CYAN_L = (176, 246, 255, 255)
CYAN_D = (24, 126, 160, 255)
PINK = (255, 77, 141, 255)
PINK_D = (156, 32, 82, 255)
YELLOW = (255, 212, 71, 255)
YELLOW_D = (170, 112, 20, 255)
ORANGE = (255, 155, 84, 255)
DARK = (6, 10, 18, 255)

U = 8  # размер «пикселя» иконки (иконка 26x26 клеток = 208 px)


def icon_canvas():
    img = Image.new("RGBA", (26 * U, 26 * U), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def R(d, x, y, w, h, col):
    d.rectangle([x * U, y * U, (x + w) * U - 1, (y + h) * U - 1], fill=col)


def P(d, pts, col):
    d.polygon([(x * U, y * U) for x, y in pts], fill=col)


def icon_broken_play():
    img, d = icon_canvas()
    # Внешнее кольцо (квадрагловатое) — левая половина циан, правая розовая.
    col_l, col_ld = CYAN, CYAN_D
    col_r, col_rd = PINK, PINK_D
    # верх / низ
    R(d, 5, 2, 16, 2, col_l)
    R(d, 8, 1, 9, 1, CYAN_L)
    R(d, 4, 4, 2, 4, col_l)
    R(d, 20, 4, 2, 4, col_r)
    R(d, 3, 8, 2, 10, col_ld)
    R(d, 21, 8, 2, 10, col_rd)
    R(d, 4, 18, 2, 4, col_ld)
    R(d, 20, 18, 2, 4, col_rd)
    R(d, 5, 22, 7, 2, col_ld)
    R(d, 14, 22, 7, 2, col_rd)
    # внутренняя тень кольца
    R(d, 6, 4, 1, 18, (0, 0, 0, 70))
    # треугольник Play (белый с бликом)
    P(d, [(9, 7), (9, 19), (18, 13)], WHITE)
    P(d, [(10, 9), (10, 17), (15, 13)], (214, 246, 255, 255))
    # Трещина-зигзаг через кнопку и кольцо (тёмная + светлая грань).
    crack = [(15, 2), (14, 5), (16, 8), (13, 11), (15, 14), (12, 17), (14, 20), (12, 24)]
    for i in range(len(crack) - 1):
        x0, y0 = crack[i]
        x1, y1 = crack[i + 1]
        d.line([x0 * U + U // 2, y0 * U + U // 2, x1 * U + U // 2, y1 * U + U // 2], fill=(8, 12, 24, 255), width=U)
    for i in range(len(crack) - 2):
        x0, y0 = crack[i + 1]
        d.line([x0 * U + U + 1, y0 * U + U // 2, x0 * U + U + 1, y0 * U + U // 2 + 1], fill=CYAN_L, width=2)
    # Отломанный кусок сверху-справа.
    R(d, 20, 1, 4, 3, col_r)
    R(d, 23, 4, 2, 2, col_rd)
    # Молния (жёлтая) внизу-слева от кнопки.
    for x, y, w, h in [(6, 11, 2, 3), (5, 13, 2, 3), (7, 14, 2, 2), (6, 16, 2, 2), (5, 17, 2, 2)]:
        R(d, x, y, w, h, YELLOW)
    R(d, 6, 12, 1, 2, (255, 248, 200, 255))
    # Летящие пиксели-кубики.
    R(d, 2, 5, 1, 1, CYAN_L)
    R(d, 23, 12, 1, 1, PINK)
    R(d, 22, 20, 1, 1, YELLOW)
    R(d, 1, 21, 1, 1, CYAN)
    return img


def icon_hammer_cube():
    img, d = icon_canvas()
    # Воксельный куб (двухтоновый) внизу слева, с трещиной.
    R(d, 4, 11, 11, 11, CYAN)
    R(d, 4, 11, 11, 2, CYAN_L)
    R(d, 4, 11, 2, 11, CYAN_L)
    R(d, 13, 13, 2, 9, CYAN_D)
    R(d, 6, 20, 9, 2, CYAN_D)
    # Ряды «вокселей» на грани.
    for gy in range(13, 21, 2):
        R(d, 6, gy, 8, 1, CYAN_D)
    for gx in range(7, 13, 3):
        R(d, gx, 13, 1, 7, CYAN_D)
    # Трещина на кубе.
    for x, y in [(10, 13), (11, 14), (10, 15), (9, 16), (10, 17), (8, 18), (9, 19), (7, 20)]:
        R(d, x, y, 1, 1, DARK)
    # Верхняя крышка куба (светлая).
    P(d, [(4, 11), (8, 7), (19, 7), (15, 11)], (214, 250, 255, 255))
    P(d, [(8, 7), (19, 7), (19, 9), (15, 11)], CYAN_L)
    # Молоток сверху справа: рукоять по диагонали.
    for i in range(11):
        R(d, 15 + i, 8 + 0 - i, 2, 2, (232, 190, 120, 255) if i % 2 else (198, 148, 82, 255))
    # Обмотка рукояти.
    for i in (2, 3, 4, 7, 8):
        R(d, 15 + i, 8 - i, 2, 1, (90, 56, 34, 255))
    # Головка молотка (жёлто-оранжевая сталь) поперёк.
    P(d, [(14, 3), (22, 3), (24, 5), (24, 9), (22, 11), (14, 11), (12, 9), (12, 5)], YELLOW)
    R(d, 14, 3, 8, 2, (255, 238, 160, 255))
    R(d, 12, 8, 12, 3, ORANGE)
    R(d, 13, 10, 10, 1, YELLOW_D)
    R(d, 21, 4, 2, 5, YELLOW_D)
    R(d, 16, 5, 4, 1, (255, 248, 210, 255))
    # Летящие осколки куба и искры.
    R(d, 21, 15, 2, 2, CYAN)
    R(d, 23, 19, 2, 2, CYAN_L)
    R(d, 17, 22, 2, 2, CYAN_D)
    R(d, 3, 6, 1, 1, YELLOW)
    R(d, 8, 2, 1, 1, YELLOW)
    R(d, 2, 10, 1, 1, CYAN_L)
    return img


def icon_monitor():
    img, d = icon_canvas()
    # Монитор: корпус.
    R(d, 2, 4, 22, 15, CYAN_D)
    R(d, 3, 5, 20, 13, DARK)
    R(d, 2, 4, 22, 1, CYAN_L)
    R(d, 2, 18, 22, 1, (16, 78, 104, 255))
    # Экран: градиентные полосы и play-треугольник.
    R(d, 4, 6, 18, 11, (12, 70, 96, 255))
    R(d, 4, 6, 18, 2, (22, 104, 138, 255))
    P(d, [(9, 8), (9, 15), (16, 11.5)], WHITE)
    P(d, [(10, 9), (10, 14), (14, 11.5)], (210, 245, 255, 255))
    # Трещина на экране.
    for x, y in [(14, 6), (15, 7), (14, 8), (16, 9), (15, 10), (17, 12), (16, 13), (19, 15)]:
        R(d, x, y, 1, 1, DARK)
        R(d, x + 1, y, 1, 1, CYAN_L)
    # Подставка.
    R(d, 10, 19, 6, 2, CYAN_D)
    R(d, 7, 21, 12, 2, CYAN)
    R(d, 7, 21, 12, 1, CYAN_L)
    # Вылетающие пиксели-кубики.
    R(d, 22, 1, 2, 2, PINK)
    R(d, 19, 0, 1, 1, PINK)
    R(d, 24, 6, 1, 1, YELLOW)
    R(d, 0, 8, 1, 1, CYAN_L)
    return img


def icon_monogram():
    img, d = icon_canvas()
    # Квадратная рамка-эмблема с вырезом сверху справа.
    R(d, 2, 2, 22, 2, CYAN)
    R(d, 2, 2, 2, 22, CYAN)
    R(d, 22, 8, 2, 16, PINK)
    R(d, 8, 22, 16, 2, PINK_D)
    R(d, 2, 2, 22, 1, CYAN_L)
    # Тень внутри.
    R(d, 4, 4, 18, 1, (0, 0, 0, 80))
    # Буквы S и B из блоков (пиксельные).
    S = ["01111", "10000", "10000", "01110", "00001", "00001", "11110"]
    B = ["11110", "10001", "10001", "11110", "10001", "10001", "11110"]
    for r, row in enumerate(S):
        for c, ch in enumerate(row):
            if ch == "1":
                R(d, 5 + c, 7 + r, 1, 1, WHITE)
    for r, row in enumerate(B):
        for c, ch in enumerate(row):
            if ch == "1":
                R(d, 12 + c, 7 + r, 1, 1, PINK)
    # Молния между буквами / под ними.
    for x, y, w, h in [(11, 15, 2, 2), (12, 17, 2, 2), (10, 19, 3, 1)]:
        R(d, x, y, w, h, YELLOW)
    # Уголки-засечки.
    R(d, 6, 4, 2, 1, YELLOW)
    R(d, 18, 18, 2, 2, CYAN_L)
    R(d, 19, 13, 1, 2, CYAN_D)
    return img


def draw_text_logo(icon, lines, sizes, fills, shadows, sub=None, one_line=False, icon_scale=1.0):
    """Собирает логотип: иконка слева + текст с тёмной обводкой и тенью."""
    if icon_scale != 1.0:
        icon = icon.resize((int(icon.width * icon_scale), int(icon.height * icon_scale)), Image.NEAREST)
    fonts = [ImageFont.truetype(FONT, s) for s in sizes]
    # Замер текста.
    pad = 18
    line_h = [f.getbbox(t)[3] - f.getbbox(t)[1] for f, t in zip(fonts, lines)]
    gap = 6 if len(lines) > 1 else 0
    text_w = max(f.getlength(t) for f, t in zip(fonts, lines))
    text_h = sum((f.getbbox(t)[3] - f.getbbox(t)[1]) for f, t in zip(fonts, lines)) + gap * (len(lines) - 1)
    total_w = int(28 + icon.width + 28 + text_w + 34)
    total_h = int(max(icon.height, text_h) + 44)
    img = Image.new("RGBA", (total_w, total_h), (0, 0, 0, 0))
    ix = 26
    iy = (total_h - icon.height) // 2
    # Тень иконки.
    shadow = Image.new("RGBA", icon.size, (0, 0, 0, 0))
    shadow.paste((4, 8, 16, 170), (0, 0), icon)
    img.alpha_composite(shadow, (ix + 8, iy + 8))
    img.alpha_composite(icon, (ix, iy))
    tx = ix + icon.width + 24
    ty = (total_h - text_h) // 2
    d = ImageDraw.Draw(img)
    cur_y = ty
    for f, t, fill, sh, lh in zip(fonts, lines, fills, shadows, line_h):
        bbox = f.getbbox(t)
        # Тень (пиксельная, со сдвигом).
        d.text((tx + bbox[0] + 7, cur_y - bbox[1] + 7), t, font=f, fill=sh)
        # Обводка.
        for ox in (-4, 0, 4):
            for oy in (-4, 0, 4):
                if ox or oy:
                    d.text((tx + bbox[0] + ox, cur_y - bbox[1] + oy), t, font=f, fill=DARK)
        d.text((tx + bbox[0], cur_y - bbox[1]), t, font=f, fill=fill)
        cur_y += lh + gap
    return img


def make_all():
    icons = [icon_broken_play(), icon_hammer_cube(), icon_monitor(), icon_monogram()]
    # 1: сломанная кнопка Play, две строки.
    l1 = draw_text_logo(icons[0], ["STREAM", "BREAKER"], [118, 118], [WHITE, PINK], [CYAN_D, PINK_D])
    # 2: молоток и воксельный куб, две строки.
    l2 = draw_text_logo(icons[1], ["STREAM", "BREAKER"], [118, 118], [WHITE, YELLOW], [CYAN_D, YELLOW_D])
    # 3: монитор, одна строка.
    l3 = draw_text_logo(icons[2], ["STREAM BREAKER"], [104], [WHITE], [PINK_D], icon_scale=0.92)
    # 4: монограмма SB, две строки.
    l4 = draw_text_logo(icons[3], ["STREAM", "BREAKER"], [118, 118], [CYAN_L, WHITE], [CYAN_D, PINK_D])
    logos = [l1, l2, l3, l4]
    for i, im in enumerate(logos, 1):
        im.save(os.path.join(OUT, "logo_v%d.png" % i))
    # Превью на тёмном фоне.
    W = 1240
    H = 1320
    sheet = Image.new("RGBA", (W, H), BG)
    sd = ImageDraw.Draw(sheet)
    f = ImageFont.truetype(FONT, 26)
    y = 26
    for i, im in enumerate(logos, 1):
        maxw = W - 80
        sc = min(1.0, maxw / im.width)
        if sc < 1.0:
            im2 = im.resize((int(im.width * sc), int(im.height * sc)), Image.LANCZOS)
        else:
            im2 = im
        sheet.alpha_composite(im2, (36, y + 36))
        sd.text((38, y), "ВАРИАНТ %d" % i, font=f, fill=(150, 170, 195, 255))
        y += im2.height + 70
    sheet.save(os.path.join(ROOT, "docs", "logos_preview.png"))
    print("logos saved")


if __name__ == "__main__":
    make_all()
