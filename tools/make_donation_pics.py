"""Рисует 13 оригинальных пиксельных картинок 26×26 для донат-карточек
(assets/donations/pic_01..13.png) и превью-лист docs/donation_pics_preview.png.

Никаких внешних изображений и мемов из интернета: вся графика процедурная,
нарисована примитивами прямо в этом скрипте специально для Stream Breaker.
Запуск: python tools/make_donation_pics.py
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "donations")
DOCS = os.path.join(ROOT, "docs")
os.makedirs(OUT, exist_ok=True)
os.makedirs(DOCS, exist_ok=True)

PX = 26
SCALE = 5

WHITE = (245, 245, 240)
DARK = (28, 24, 34)
PINK = (250, 110, 160)
YELLOW = (255, 212, 80)
RED = (226, 70, 62)
GREEN = (90, 190, 96)
GREEN_D = (48, 130, 70)
BLUE = (70, 150, 230)
CYAN = (110, 225, 240)
PURPLE = (130, 80, 200)
ORANGE = (240, 150, 50)
BROWN = (130, 86, 52)


def canvas(top, bottom):
    im = Image.new("RGB", (PX, PX), top)
    d = ImageDraw.Draw(im)
    for y in range(PX // 2, PX):
        d.line([(0, y), (PX - 1, y)], fill=bottom)
    return im, d


def sparkle(d, x, y, col=YELLOW):
    d.point((x, y), fill=col)
    d.point((x - 1, y), fill=col)
    d.point((x + 1, y), fill=col)
    d.point((x, y - 1), fill=col)
    d.point((x, y + 1), fill=col)


def cat_base(d, fur, fur_d, ear_in=PINK):
    d.polygon([(5, 10), (6, 3), (11, 7)], fill=fur)
    d.polygon([(20, 10), (19, 3), (14, 7)], fill=fur)
    d.polygon([(6, 8), (7, 5), (9, 7)], fill=ear_in)
    d.polygon([(19, 8), (18, 5), (16, 7)], fill=ear_in)
    d.ellipse([4, 7, 21, 22], fill=fur)
    d.ellipse([8, 15, 17, 22], fill=(250, 220, 180))
    d.rectangle([11, 7, 14, 9], fill=fur_d)
    d.line([(7, 8), (8, 10)], fill=fur_d)
    d.line([(18, 8), (17, 10)], fill=fur_d)
    # усы
    d.line([(1, 15), (5, 16)], fill=WHITE)
    d.line([(1, 18), (5, 18)], fill=WHITE)
    d.line([(20, 16), (24, 15)], fill=WHITE)
    d.line([(20, 18), (24, 18)], fill=WHITE)
    # носик
    d.rectangle([12, 14, 13, 15], fill=PINK)


def pic_cat_shock():
    im, d = canvas((52, 36, 104), (30, 22, 64))
    cat_base(d, (240, 150, 48), (190, 100, 30))
    # огромные круглые глаза
    for ex in (8, 15):
        d.ellipse([ex, 10, ex + 4, 14], fill=WHITE)
        d.rectangle([ex + 2, 11, ex + 2, 13], fill=DARK)
    # открытый рот
    d.ellipse([10, 17, 15, 21], fill=(90, 30, 40))
    d.rectangle([11, 18, 14, 19], fill=PINK)
    # лапки у щёк
    d.ellipse([1, 19, 5, 24], fill=(240, 150, 48))
    d.ellipse([20, 19, 24, 24], fill=(240, 150, 48))
    sparkle(d, 3, 4)
    sparkle(d, 22, 6)
    return im


def pic_cat_laugh():
    im, d = canvas((34, 96, 84), (18, 60, 58))
    cat_base(d, (226, 176, 96), (170, 120, 60), (250, 170, 180))
    # зажмуренные глаза ^ ^
    d.line([(7, 13), (9, 11)], fill=DARK)
    d.line([(9, 11), (11, 13)], fill=DARK)
    d.line([(14, 13), (16, 11)], fill=DARK)
    d.line([(16, 11), (18, 13)], fill=DARK)
    # смеющийся рот
    d.pieslice([9, 15, 16, 22], 0, 180, fill=(110, 30, 44))
    d.rectangle([11, 18, 14, 18], fill=WHITE)
    # слёзы
    d.rectangle([5, 14, 5, 16], fill=CYAN)
    d.rectangle([20, 14, 20, 16], fill=CYAN)
    # лапка на пузе
    d.ellipse([10, 22, 15, 25], fill=(250, 220, 180))
    return im


def pic_dog_glasses():
    im, d = canvas((70, 120, 200), (40, 74, 140))
    fur = (176, 120, 70)
    fur_d = (120, 78, 44)
    # уши-висюльки
    d.ellipse([1, 9, 6, 22], fill=fur_d)
    d.ellipse([19, 9, 24, 22], fill=fur_d)
    # голова
    d.ellipse([4, 5, 21, 22], fill=fur)
    d.ellipse([7, 13, 18, 23], fill=(236, 206, 168))
    d.rectangle([11, 14, 14, 16], fill=DARK)
    # улыбка
    d.arc([8, 15, 17, 22], 20, 160, fill=DARK)
    d.rectangle([12, 19, 13, 21], fill=PINK)
    # очки
    d.rectangle([5, 9, 11, 14], outline=DARK, width=2)
    d.rectangle([14, 9, 20, 14], outline=DARK, width=2)
    d.line([(11, 11), (14, 11)], fill=DARK)
    d.rectangle([7, 10, 8, 11], fill=WHITE)
    d.rectangle([16, 10, 17, 11], fill=WHITE)
    return im


def pic_capybara():
    im, d = canvas((120, 190, 140), (72, 140, 100))
    fur = (168, 118, 70)
    fur_d = (120, 80, 46)
    # тело
    d.ellipse([6, 12, 23, 25], fill=fur)
    # голова
    d.ellipse([2, 8, 14, 18], fill=fur)
    d.rectangle([2, 12, 5, 16], fill=fur_d)
    # уши
    d.ellipse([7, 6, 9, 8], fill=fur_d)
    d.ellipse([11, 6, 13, 8], fill=fur_d)
    # глаз и нос
    d.point((7, 11), fill=DARK)
    d.rectangle([3, 13, 4, 14], fill=DARK)
    d.line([(4, 16), (8, 16)], fill=fur_d)
    # лапки
    d.rectangle([8, 23, 10, 25], fill=fur_d)
    d.rectangle([16, 23, 18, 25], fill=fur_d)
    # мандарин на голове
    d.ellipse([9, 3, 13, 7], fill=ORANGE)
    d.point((11, 3), fill=GREEN)
    sparkle(d, 22, 5, WHITE)
    return im


def pic_frog():
    im, d = canvas((46, 110, 80), (26, 70, 56))
    g = (110, 200, 90)
    gd = (64, 150, 64)
    # глаза-шишки
    d.ellipse([3, 5, 10, 12], fill=g)
    d.ellipse([15, 5, 22, 12], fill=g)
    d.ellipse([5, 7, 8, 10], fill=WHITE)
    d.ellipse([17, 7, 20, 10], fill=WHITE)
    d.rectangle([6, 8, 7, 9], fill=DARK)
    d.rectangle([18, 8, 19, 9], fill=DARK)
    # морда
    d.ellipse([3, 10, 22, 23], fill=g)
    d.ellipse([6, 14, 19, 22], fill=(170, 226, 140))
    # улыбка
    d.arc([6, 12, 19, 20], 15, 165, fill=DARK)
    d.point((5, 14), fill=DARK)
    d.point((20, 14), fill=DARK)
    # «палец вверх» — лапка справа
    d.rectangle([22, 8, 24, 14], fill=g)
    d.rectangle([22, 6, 22, 9], fill=g)
    # болотные кочки
    d.ellipse([1, 22, 24, 25], fill=gd)
    return im


def pic_facepalm():
    im, d = canvas((236, 196, 70), (190, 140, 40))
    # жёлтый смайл
    d.ellipse([3, 3, 22, 22], fill=YELLOW)
    d.ellipse([3, 3, 22, 22], outline=(190, 130, 30))
    # один глаз виден
    d.ellipse([14, 8, 18, 12], fill=DARK)
    d.point((15, 9), fill=WHITE)
    # рот-полоска
    d.rectangle([11, 17, 17, 18], fill=DARK)
    # ладонь на лбу
    d.polygon([(4, 10), (12, 6), (13, 12), (9, 18), (5, 16)], fill=(240, 190, 140))
    d.line([(6, 12), (11, 9)], fill=(180, 130, 90))
    d.line([(7, 15), (12, 11)], fill=(180, 130, 90))
    # рукав
    d.polygon([(2, 17), (8, 18), (7, 24), (2, 24)], fill=BLUE)
    return im


def pic_mind_blown():
    im, d = canvas((40, 28, 80), (24, 16, 52))
    # облако взрыва
    cloud = (250, 210, 80)
    cloud_d = (230, 130, 50)
    for cx, cy, r in [(6, 7, 4), (11, 5, 5), (16, 6, 4), (20, 8, 4), (13, 9, 5), (8, 10, 3)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=cloud)
    d.ellipse([10, 7, 16, 11], fill=cloud_d)
    d.ellipse([11, 8, 15, 10], fill=WHITE)
    # голова снизу с раскрытым ртом
    d.ellipse([5, 12, 20, 25], fill=(250, 200, 150))
    d.ellipse([5, 12, 20, 25], outline=(190, 130, 90))
    d.ellipse([7, 13, 10, 16], fill=WHITE)
    d.ellipse([15, 13, 18, 16], fill=WHITE)
    d.point((8, 14), fill=DARK)
    d.point((16, 14), fill=DARK)
    d.ellipse([10, 18, 15, 23], fill=(90, 30, 40))
    # искры
    for sx, sy in [(2, 3), (23, 4), (2, 12), (23, 13)]:
        d.line([(sx - 1, sy), (sx + 1, sy)], fill=YELLOW)
        d.line([(sx, sy - 1), (sx, sy + 1)], fill=YELLOW)
    return im


def pic_babah():
    im, d = canvas((70, 26, 30), (36, 14, 20))
    # зубчатая вспышка
    pts = []
    import math
    for i in range(24):
        ang = i * math.pi / 12.0
        r = 12.5 if i % 2 == 0 else 7.0
        pts.append((13 + math.cos(ang) * r, 13 + math.sin(ang) * r))
    d.polygon(pts, fill=(255, 140, 40))
    pts2 = []
    for i in range(24):
        ang = i * math.pi / 12.0 + 0.13
        r = 8.5 if i % 2 == 0 else 4.6
        pts2.append((13 + math.cos(ang) * r, 13 + math.sin(ang) * r))
    d.polygon(pts2, fill=YELLOW)
    # центр-белый и восклицательный знак
    d.ellipse([9, 8, 17, 16], fill=WHITE)
    d.rectangle([12, 8, 14, 13], fill=RED)
    d.rectangle([12, 15, 14, 17], fill=RED)
    # обломки
    for bx, by in [(3, 5), (22, 6), (4, 21), (21, 21)]:
        d.rectangle([bx, by, bx + 1, by + 1], fill=(240, 190, 90))
    return im


def pic_popcorn():
    im, d = canvas((40, 80, 140), (24, 50, 96))
    # попкорн
    for cx, cy, r in [(8, 8, 3), (12, 6, 3), (16, 7, 3), (19, 9, 3), (6, 10, 2), (11, 10, 3), (15, 10, 3)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 248, 224))
    d.ellipse([11, 7, 13, 9], fill=YELLOW)
    d.ellipse([16, 8, 18, 10], fill=(250, 220, 160))
    # полосатая коробка
    d.polygon([(5, 12), (21, 12), (19, 25), (7, 25)], fill=WHITE)
    for i in range(4):
        x0 = 7 + i * 4
        d.polygon([(x0, 12), (x0 + 2, 12), (x0 + 1, 25), (x0 - 1, 25)], fill=RED)
    d.rectangle([6, 12, 20, 13], fill=(255, 236, 190))
    return im


def pic_cat_monitor():
    im, d = canvas((28, 36, 70), (16, 20, 46))
    # светящийся монитор
    d.rectangle([2, 4, 23, 17], fill=(30, 40, 60), outline=CYAN, width=1)
    d.rectangle([4, 6, 21, 15], fill=(40, 110, 160))
    # строчки «кода» на экране
    for i, ln in enumerate([6, 10, 4, 8, 12]):
        d.line([(5, 7 + i * 1.6), (5 + ln, 7 + i * 1.6)], fill=CYAN)
    # подставка
    d.rectangle([11, 17, 14, 21], fill=(60, 66, 82))
    d.rectangle([8, 21, 17, 22], fill=(60, 66, 82))
    # кот сбоку, морда на переднем плане
    d.polygon([(16, 22), (17, 16), (21, 19)], fill=(240, 150, 48))
    d.polygon([(24, 21), (25, 16), (20, 18)], fill=(240, 150, 48))
    d.ellipse([15, 19, 25, 26], fill=(240, 150, 48))
    d.ellipse([17, 22, 24, 26], fill=(250, 220, 180))
    d.ellipse([17, 20, 19, 22], fill=WHITE)
    d.ellipse([21, 20, 23, 22], fill=WHITE)
    d.point((18, 21), fill=DARK)
    d.point((22, 21), fill=DARK)
    return im


def pic_no_way():
    im, d = canvas((40, 120, 120), (24, 74, 82))
    cat_base(d, (110, 120, 130), (70, 80, 92), (220, 160, 170))
    # брови и глаза в шоке
    d.line([(7, 9), (11, 11)], fill=DARK)
    d.line([(18, 9), (14, 11)], fill=DARK)
    d.ellipse([8, 11, 11, 14], fill=WHITE)
    d.ellipse([14, 11, 17, 14], fill=WHITE)
    d.rectangle([9, 12, 10, 13], fill=DARK)
    d.rectangle([15, 12, 16, 13], fill=DARK)
    # рот буквой О
    d.ellipse([11, 17, 14, 21], fill=(60, 26, 36))
    sparkle(d, 3, 6, WHITE)
    sparkle(d, 22, 4, WHITE)
    return im


def pic_crab():
    im, d = canvas((30, 80, 140), (18, 50, 96))
    c = (232, 82, 68)
    cd = (170, 48, 46)
    # лапы
    for lx in (7, 10, 13, 16, 19):
        d.line([(lx, 18), (lx - 1, 23)], fill=cd)
        d.line([(lx, 18), (lx + 1, 23)], fill=cd)
    # клешни
    d.ellipse([1, 9, 7, 15], fill=c)
    d.rectangle([5, 10, 7, 11], fill=(30, 80, 140))
    d.ellipse([18, 9, 24, 15], fill=c)
    d.rectangle([18, 10, 20, 11], fill=(30, 80, 140))
    # панцирь
    d.ellipse([5, 12, 20, 22], fill=c)
    d.ellipse([8, 16, 17, 21], fill=(250, 150, 120))
    # глаза на стебельках
    for ex in (9, 15):
        d.line([(ex + 1, 12), (ex + 1, 8)], fill=c)
        d.ellipse([ex, 6, ex + 3, 9], fill=WHITE)
        d.point((ex + 1, 7), fill=DARK)
    # улыбка
    d.arc([9, 15, 16, 20], 20, 160, fill=DARK)
    sparkle(d, 3, 4, CYAN)
    sparkle(d, 22, 5, CYAN)
    return im


def pic_dance_monster():
    im, d = canvas((84, 40, 140), (50, 24, 96))
    body = (150, 100, 225)
    body_d = (104, 64, 170)
    # поднятые руки
    d.line([(7, 13), (3, 5)], fill=body)
    d.ellipse([1, 2, 5, 6], fill=body)
    d.line([(18, 13), (22, 5)], fill=body)
    d.ellipse([20, 2, 24, 6], fill=body)
    # тело
    d.ellipse([6, 10, 19, 25], fill=body)
    d.ellipse([8, 16, 17, 24], fill=(190, 150, 240))
    # рожки
    d.polygon([(8, 10), (6, 5), (10, 8)], fill=body_d)
    d.polygon([(17, 10), (19, 5), (15, 8)], fill=body_d)
    # глаза и рот
    d.ellipse([8, 12, 11, 15], fill=WHITE)
    d.ellipse([14, 12, 17, 15], fill=WHITE)
    d.rectangle([9, 13, 10, 14], fill=DARK)
    d.rectangle([15, 13, 16, 14], fill=DARK)
    d.arc([9, 15, 16, 21], 15, 165, fill=DARK)
    d.rectangle([11, 18, 14, 18], fill=WHITE)
    # ноги в танце
    d.line([(9, 24), (5, 25)], fill=body_d)
    d.line([(16, 24), (20, 25)], fill=body_d)
    # ноты
    d.rectangle([21, 12, 22, 16], fill=YELLOW)
    d.rectangle([20, 12, 21, 12], fill=YELLOW)
    d.rectangle([2, 14, 3, 18], fill=YELLOW)
    return im


PICTURES = [
    ("КОТ В ШОКЕ", pic_cat_shock),
    ("СМЕЮЩИЙСЯ КОТ", pic_cat_laugh),
    ("ПЁС В ОЧКАХ", pic_dog_glasses),
    ("КАПИБАРА-СПОКОЙСТВИЕ", pic_capybara),
    ("ЖАБА ОДОБРЯЕТ", pic_frog),
    ("РУКА-ЛИЦО", pic_facepalm),
    ("ВЗРЫВ МОЗГА", pic_mind_blown),
    ("БАБАХ!", pic_babah),
    ("ПОПКОРН", pic_popcorn),
    ("КОТ У МОНИТОРА", pic_cat_monitor),
    ("НЕ МОЖЕТ БЫТЬ", pic_no_way),
    ("КРАБ-РЕЙВ", pic_crab),
    ("ТАНЦУЮЩИЙ МОНСТР", pic_dance_monster),
]


def main():
    cells = []
    for i, (caption, fn) in enumerate(PICTURES):
        im = fn()
        big = im.resize((PX * SCALE, PX * SCALE), Image.NEAREST)
        dst = os.path.join(OUT, f"pic_{i + 1:02d}.png")
        big.save(dst)
        cells.append(big)
        print("wrote", dst, "-", caption)

    # Превью-лист 5×3
    cols = 5
    cw, ch = PX * SCALE + 16, PX * SCALE + 24
    rows = (len(cells) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cw, rows * ch), (26, 14, 46))
    dr = ImageDraw.Draw(sheet)
    for i, big in enumerate(cells):
        x = (i % cols) * cw + 8
        y = (i // cols) * ch + 6
        sheet.paste(big, (x, y))
        dr.text((x, y + PX * SCALE + 4), f"{i + 1}", fill=(255, 255, 255))
    out = os.path.join(DOCS, "donation_pics_preview.png")
    sheet.save(out)
    print("preview:", out)


if __name__ == "__main__":
    main()
