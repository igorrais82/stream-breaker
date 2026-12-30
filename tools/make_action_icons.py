# -*- coding: utf-8 -*-
"""Процедурные 2D-иконки Stream Breaker в направлении «крупный экшен-кадр».

Рисуются на сетке 64x64 «пикселей» и увеличиваются NEAREST-фильтром до 1024x1024.
Сюжет всех вариантов: кувалда врезается в кирпичную воксельную стену, из пролома
летят кубики, по стене расходятся светящиеся циановые трещины.

Запуск: python tools/make_action_icons.py
Выход:  docs/icons/candidates/2d_action_{a,b,c}.png      (1024x1024)
        docs/icons/candidates/preview_64/2d_action_*.png  (64x64, проверка читаемости)
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "docs", "icons", "candidates")
PREVIEW_DIR = os.path.join(OUT_DIR, "preview_64")
G = 64
SCALE = 16

OUTLINE = (9, 12, 20)
CYAN = (77, 232, 255)
CYAN_L = (214, 251, 255)
CYAN_D = (28, 126, 170)
PINK = (255, 77, 141)
PINK_L = (255, 150, 190)
PINK_D = (156, 32, 82)
YELLOW = (255, 212, 71)
AMBER = (255, 176, 74)
WHITE = (246, 248, 255)

STEEL = {
    "hi": (240, 246, 255), "base": (178, 192, 214), "mid": (120, 136, 164),
    "dk": (74, 88, 116), "deep": (42, 52, 78),
}
STEEL_WARM = {
    "hi": (255, 236, 214), "base": (222, 196, 178), "mid": (168, 144, 138),
    "dk": (106, 86, 96), "deep": (58, 46, 64),
}
WOOD = {
    "hi": (255, 198, 112), "base": (198, 126, 58), "dk": (120, 70, 36),
    "wrap": (74, 44, 28),
}
BRICK = {
    "hi": (236, 138, 96), "base": (202, 100, 68), "dk": (160, 72, 54),
    "deep": (112, 46, 40), "mortar": (62, 34, 36), "rim": (84, 40, 38),
    "hot": (255, 108, 124),
}
BRICK_COOL = {
    "hi": (214, 112, 108), "base": (164, 82, 92), "dk": (120, 58, 76),
    "deep": (80, 40, 60), "mortar": (46, 28, 44), "rim": (66, 36, 54),
    "hot": (255, 96, 150),
}
BRICK_GREY = {
    "hi": (214, 210, 206), "base": (164, 158, 158), "dk": (122, 114, 122),
    "deep": (86, 78, 92), "mortar": (52, 46, 60), "rim": (66, 60, 74),
    "hot": (255, 110, 150),
}

YY, XX = np.mgrid[0:G, 0:G].astype(np.float32)


# ----------------------------------------------------------------------------- утилиты

def blank():
    return np.zeros((G, G, 3), np.float32)


def put(img, mask, color, alpha=1.0):
    a = (np.clip(mask, 0.0, 1.0) * alpha)[..., None]
    img[:] = img * (1.0 - a) + np.array(color, np.float32) * a


def add_glow(img, cx, cy, radius, color, strength=1.0, bands=12):
    d = np.hypot(XX - cx, YY - cy)
    k = np.clip(1.0 - d / radius, 0.0, 1.0) ** 2 * strength
    k = np.round(k * bands) / bands
    img += np.array(color, np.float32) * k[..., None] * 0.5


def poly(pts):
    im = Image.new("L", (G, G), 0)
    ImageDraw.Draw(im).polygon([(int(round(x)), int(round(y))) for x, y in pts], fill=255)
    return np.asarray(im, np.float32) / 255.0


def rect(x0, y0, x1, y1):
    m = np.zeros((G, G), np.float32)
    x0 = max(0, int(round(min(x0, x1))))
    y0 = max(0, int(round(min(y0, y1))))
    x1 = min(G - 1, int(round(max(x0, x1))))
    y1 = min(G - 1, int(round(max(y0, y1))))
    if x1 >= 0 and y1 >= 0 and x0 < G and y0 < G:
        m[y0:y1 + 1, x0:x1 + 1] = 1.0
    return m


def dilate(mask, k=1):
    im = Image.fromarray((np.clip(mask, 0.0, 1.0) * 255).astype(np.uint8))
    for _ in range(k):
        im = im.filter(ImageFilter.MaxFilter(3))
    return np.asarray(im, np.float32) / 255.0


def bg_gradient(top, bottom, glow=None):
    img = blank()
    k = (YY / (G - 1))[..., None]
    img[:] = np.array(top, np.float32) * (1 - k) + np.array(bottom, np.float32) * k
    if glow:
        for gx, gy, rad, col, st in glow:
            add_glow(img, gx, gy, rad, col, st)
    return img


def sparkle(img, x, y, color=WHITE, size=1):
    put(img, rect(x, y, x + size - 1, y + size - 1), color)


# ----------------------------------------------------------------------------- стена и пролом

def brick_color(x, y, pal, seed=0):
    bh, bw = 4, 8
    row = y // bh
    off = (row % 2) * (bw // 2)
    bx = (x + off) % bw
    if y % bh == bh - 1 or bx == bw - 1:
        return pal["mortar"]
    bid = (x + off) // bw * 37 + row * 101 + seed * 17
    h = (bid * 2654435761) & 0xFFFF
    r = (h % 23) - 11
    base = np.array(pal["base"], np.float32) + r
    ly = y % bh
    if ly == 0:
        base = np.array(pal["hi"], np.float32) + r * 0.6
    elif ly == bh - 2:
        base = np.array(pal["dk"], np.float32) + r * 0.5
    if h % 29 == 0:
        base = base * 0.82
    return tuple(int(np.clip(c, 0, 255)) for c in base)


def hole_field(cx, cy, base, jag=0.20, phase=0.0, squash=1.0):
    """Возвращает (d - R(theta)) для каждого пикселя: <0 — внутри пролома."""
    dx = XX - cx
    dy = (YY - cy) * squash
    d = np.hypot(dx, dy)
    th = np.arctan2(dy, dx)
    r = base * (1.0 + jag * (0.55 * np.sin(3 * th + phase) + 0.30 * np.sin(7 * th + 1.7 + phase)
                             + 0.18 * np.sin(11 * th + 4.1 + phase)))
    return d - r, d, th


def draw_wall(img, pal, hole, seed=0, region=None, shade=None):
    """Рисует кирпичную стену, пропуская пиксели пролома (hole < 0)."""
    rim = dilate((hole < 0).astype(np.float32), 1) * (hole >= 0)
    for y in range(G):
        for x in range(G):
            if region is not None and not region[y, x]:
                continue
            if hole[y, x] < 0:
                continue
            if rim[y, x] > 0.5:
                c = np.array(pal["rim"], np.float32) * (0.85 + 0.3 * ((x * 7 + y * 13) % 5) / 4.0)
            else:
                c = np.array(brick_color(x, y, pal, seed), np.float32)
            if shade is not None:
                c = c * shade[y, x]
            img[y, x] = np.clip(c, 0, 255)


def draw_inner_shadow(img, hole, depth=5):
    """Затемняет внутренний край пролома, чтобы чувствовалась толщина стены."""
    k = np.clip(-hole / depth, 0.0, 1.0)  # 1 у самого края, 0 в глубине
    m = hole < 0
    img[m] = img[m] * (1.0 - 0.62 * (k[m][:, None] ** 1.4))


def carve_cracks(hole, cx, cy, angles, lengths, rng, branch=2):
    """Прокладывает трещины от края пролома наружу. Возвращает маску трещин."""
    m = np.zeros((G, G), np.float32)
    for ang, ln in zip(angles, lengths):
        a = ang
        x, y = cx, cy
        steps = 0
        while steps < 6:
            x += math.cos(a)
            y += math.sin(a)
            steps += 1
            if 0 <= int(round(x)) < G and 0 <= int(round(y)) < G and hole[int(round(y)), int(round(x))] >= 0:
                break
        total = int(ln) + rng.randint(0, 3)
        for i in range(total):
            if i > 0:
                a += rng.uniform(-0.45, 0.45)
                a = a * 0.8 + ang * 0.2
            x += math.cos(a) * 1.1
            y += math.sin(a) * 1.1
            xi, yi = int(round(x)), int(round(y))
            if 0 <= xi < G and 0 <= yi < G:
                m[yi, xi] = 1.0
                if rng.random() < 0.35:
                    m[yi, max(0, xi - 1)] = max(m[yi, max(0, xi - 1)], 0.6)
            if branch and i == int(total * 0.45):
                ba = a + rng.choice([-1, 1]) * rng.uniform(0.6, 1.0)
                bx, by = x, y
                for _ in range(rng.randint(2, 4)):
                    bx += math.cos(ba)
                    by += math.sin(ba)
                    bxi, byi = int(round(bx)), int(round(by))
                    if 0 <= bxi < G and 0 <= byi < G:
                        m[byi, bxi] = 1.0
                    ba += rng.uniform(-0.3, 0.3)
    return m


def paint_cracks(img, mask, glow_color=CYAN, hot=CYAN_L):
    d = dilate(mask, 1)
    put(img, d, (10, 26, 44), 0.55)
    put(img, mask, glow_color)
    # белые «горячие» точки
    rng = random.Random(7)
    hot_mask = np.zeros((G, G), np.float32)
    ys, xs = np.nonzero(mask > 0)
    for x, y in zip(xs, ys):
        if rng.random() < 0.34:
            hot_mask[y, x] = 1.0
    put(img, hot_mask, hot)


# ----------------------------------------------------------------------------- кувалда

def draw_hammer(img, cx, cy, ang_deg, hl, hw, cap_w, handle_len, handle_w, steel=STEEL, wood=WOOD,
                rim=None, glow_side=None):
    a = math.radians(ang_deg)
    u = np.array([math.cos(a), math.sin(a)], np.float32)   # от головы к концу рукояти
    v = np.array([-u[1], u[0]], np.float32)                # вдоль головы
    c = np.array([cx, cy], np.float32)

    def quad(c0, ax0, half0, ax1, half1):
        """Прямоугольник: центр c0, длина вдоль ax0 (±half0), толщина вдоль ax1 (±half1)."""
        p = [c0 + ax0 * half0 + ax1 * half1, c0 + ax0 * half0 - ax1 * half1,
             c0 - ax0 * half0 - ax1 * half1, c0 - ax0 * half0 + ax1 * half1]
        return [(float(x), float(y)) for x, y in p]

    # --- рукоять
    h0 = c - u * (hw * 0.25)
    h1 = c + u * handle_len
    hc = (h0 + h1) * 0.5
    handle = poly(quad(hc, u, float(np.linalg.norm(h1 - h0)) * 0.5, v, handle_w * 0.5))
    put(img, dilate(handle, 1), OUTLINE)
    put(img, handle, wood["base"])
    # светлая грань (со стороны света) и тёмная
    light_strip = poly(quad(hc - v * (handle_w * 0.5 - 0.9), u, float(np.linalg.norm(h1 - h0)) * 0.5, v, 0.55))
    dark_strip = poly(quad(hc + v * (handle_w * 0.5 - 0.6), u, float(np.linalg.norm(h1 - h0)) * 0.5, v, 0.7))
    put(img, light_strip * handle, wood["hi"])
    put(img, dark_strip * handle, wood["dk"])
    # обмотка у головы
    for t in (hw * 0.5 + 2.0, hw * 0.5 + 5.0, hw * 0.5 + 8.0):
        band = poly(quad(c + u * t, u, 0.55, v, handle_w * 0.5))
        put(img, band * handle, wood["wrap"])

    # --- головка: центральный блок + две усиленные «щёки»
    center = poly(quad(c, v, hl * 0.5 - cap_w, u, hw * 0.5))
    cap_l = poly(quad(c + v * (hl * 0.5 - cap_w * 0.5), v, cap_w * 0.5, u, hw * 0.5 + 1.0))
    cap_r = poly(quad(c - v * (hl * 0.5 - cap_w * 0.5), v, cap_w * 0.5, u, hw * 0.5 + 1.0))
    head = np.clip(center + cap_l + cap_r, 0, 1)
    put(img, dilate(head, 1), OUTLINE)
    put(img, center, steel["mid"])
    put(img, np.clip(cap_l + cap_r - 0.0, 0, 1), steel["base"])

    # светлая верхняя грань (сторона -u) и тёмная нижняя (+u)
    lit = poly(quad(c - u * (hw * 0.5 - 1.2), v, hl * 0.5, u, 1.2))
    dark = poly(quad(c + u * (hw * 0.5 - 1.3), v, hl * 0.5, u, 1.4))
    put(img, lit * head, steel["hi"])
    put(img, dark * head, steel["dk"])
    # тёмные швы между центром и щеками
    for sgn in (-1, 1):
        seam = poly(quad(c + v * sgn * (hl * 0.5 - cap_w), v, 0.45, u, hw * 0.5 + 1.0))
        put(img, seam * head, steel["deep"], 0.85)
    # блик-полоска на светлой грани
    shine = poly(quad(c - u * (hw * 0.5 - 2.2) - v * (hl * 0.5 - cap_w - 1.4), v, min(hl * 0.22, 3.2), u, 0.55))
    put(img, shine * head, WHITE)
    # пара пиксельных искр-бликов
    for px, py in ((c - v * (hl * 0.5 - 2.0) - u * (hw * 0.5 - 2.0)) + np.array([0.0, 0.0], np.float32),):
        sparkle(img, px, py, WHITE, 1)
    if rim is not None:
        rim_col, rim_side = rim
        edge = poly(quad(c + v * rim_side * (hl * 0.5 - 0.4), v, 0.9, u, hw * 0.5 + 1.0))
        put(img, edge * head, rim_col, 0.85)
    if glow_side is not None:
        gs = glow_side
        edge2 = poly(quad(c + u * gs * (hw * 0.5 - 0.2), v, hl * 0.5, u, 0.8))
        put(img, edge2 * head, CYAN, 0.9)


# ----------------------------------------------------------------------------- кубики и искры

def draw_cube(img, x, y, s, pal, lit_side=1):
    x, y, s = int(round(x)), int(round(y)), max(2, int(s))
    body = rect(x, y, x + s - 1, y + s - 1)
    put(img, dilate(body, 1), OUTLINE, 0.92)
    put(img, body, pal["base"])
    put(img, rect(x, y, x + s - 1, y), pal["hi"])
    put(img, rect(x, y, x, y + s - 1), pal["hi"])
    put(img, rect(x, y + s - 1, x + s - 1, y + s - 1), pal["dk"])
    put(img, rect(x + s - 1, y, x + s - 1, y + s - 1), pal["dk"])
    if s >= 4:
        put(img, rect(x + 1, y + 1, x + 1, y + 1), pal["hi"])


def draw_debris(img, cubes, rng):
    """cubes: список (x, y, size, palette_key)."""
    glow_pal = {"hi": CYAN_L, "base": CYAN, "dk": CYAN_D}
    gold_pal = {"hi": (255, 244, 190), "base": YELLOW, "dk": (170, 112, 20)}
    pals = {"brick": BRICK, "cool": BRICK_COOL, "grey": BRICK_GREY, "cyan": glow_pal, "gold": gold_pal}
    # дымка-штрихи за кубиками (скорость)
    for x, y, s, key in cubes:
        pal = pals[key]
        dx = 1 if x > 32 else -1
        dy = 1 if y > 32 else -1
        streak = np.zeros((G, G), np.float32)
        for k in range(1, 4 + int(rng.random() * 3)):
            sx = int(round(x + (s / 2) + dx * (s * 0.6 + k)))
            sy = int(round(y + (s / 2) + dy * (s * 0.6 + k) * 0.6))
            if 0 <= sx < G and 0 <= sy < G:
                streak[sy, sx] = max(streak[sy, sx], 0.55 - k * 0.12)
        put(img, streak, pal["base"], 0.5)
    for x, y, s, key in cubes:
        draw_cube(img, x, y, s, pals[key])


def draw_sparks(img, points, color=CYAN_L):
    for x, y, c in points:
        put(img, rect(x, y, x, y), c if c is not None else color)


# ----------------------------------------------------------------------------- варианты

def variant_a():
    """«Кувалда в стене»: пролом в центре, кувалда снизу-справа, веер кубиков."""
    rng = random.Random(101)
    img = bg_gradient((11, 16, 32), (24, 24, 54), glow=[(30, 31, 30, CYAN, 0.7)])
    # небо в проломе + звёзды
    inner = blank()
    k = np.clip((YY - 16) / 32.0, 0, 1)[..., None]
    inner[:] = np.array((10, 14, 30), np.float32) * (1 - k) + np.array((34, 34, 78), np.float32) * k
    for sx, sy in ((27, 26), (31, 29), (25, 34), (32, 23)):
        inner[sy, sx] = WHITE
    img[:] = inner

    cx, cy, base = 28.0, 30.0, 10.2
    hole, d, th = hole_field(cx, cy, base, jag=0.22, phase=0.6)
    hole_mask = (hole < 0).astype(np.float32)
    # тёмная глубина пролома
    depth_k = np.clip(-hole / 9.0, 0, 1)
    img += np.array((18, 30, 60), np.float32) * (depth_k * hole_mask)[..., None] * 0.8

    shade = 1.0 - 0.28 * np.clip((np.hypot(XX - 30, YY - 31) - 18) / 30.0, 0, 1)
    draw_wall(img, BRICK, hole, seed=3, shade=shade)
    draw_inner_shadow(img, hole, depth=4.0)

    # трещины
    angles = [-2.75, -2.05, -1.25, -0.55, 0.25, 1.0, 1.75, 2.45]
    lens = [15, 9, 17, 10, 14, 8, 16, 11]
    cracks = carve_cracks(hole, cx, cy, angles, lens, rng)
    paint_cracks(img, cracks)
    add_glow(img, cx, cy, 26, CYAN, 0.55)

    # вспышка удара (за головкой кувалды)
    put(img, poly([(cx - 13, cy), (cx - 3, cy - 2.2), (cx, cy - 12), (cx + 2.4, cy - 2), (cx + 12, cy),
                   (cx + 2.4, cy + 2), (cx, cy + 11), (cx - 3, cy + 2.2)]), CYAN_L, 0.85)
    put(img, poly([(cx - 6, cy), (cx - 1.6, cy - 1.4), (cx, cy - 6), (cx + 1.6, cy - 1.4), (cx + 6, cy),
                   (cx + 1.6, cy + 1.4), (cx, cy + 6), (cx - 1.6, cy + 1.4)]), WHITE, 0.95)

    # кубики: веер влево-вверх-вниз
    cubes = [
        (11, 9, 4, "brick"), (19, 4, 3, "brick"), (40, 8, 4, "brick"), (46, 15, 3, "cool"),
        (8, 19, 3, "brick"), (4, 27, 4, "brick"), (9, 38, 3, "brick"), (16, 46, 4, "brick"),
        (27, 52, 3, "brick"), (36, 48, 5, "brick"), (45, 55, 3, "cool"), (52, 22, 4, "brick"),
        (49, 9, 2, "cyan"), (14, 53, 2, "cyan"), (5, 12, 2, "gold"), (42, 40, 3, "brick"),
        (21, 17, 2, "gold"), (55, 36, 3, "brick"),
    ]
    draw_debris(img, cubes, rng)

    # кувалда
    ang = math.degrees(math.atan2(63 - 26.0, 63 - 36.0))
    draw_hammer(img, 36.0, 26.0, ang, hl=27, hw=11, cap_w=5, handle_len=56, handle_w=5,
                steel=STEEL, wood=WOOD, rim=(PINK, 1))

    # искры
    sparks = [(15, 30, CYAN_L), (19, 44, WHITE), (34, 12, YELLOW), (48, 30, CYAN_L), (24, 47, CYAN_L),
              (41, 5, WHITE), (13, 23, YELLOW), (52, 44, WHITE), (31, 44, CYAN_L), (7, 33, CYAN)]
    draw_sparks(img, sparks)
    # блики-звёздочки
    for sx, sy in ((12, 9), (49, 22), (38, 46)):
        put(img, rect(sx, sy, sx, sy), WHITE)
    return img


def variant_b():
    """«Удар по диагонали»: тёплое окно слева, кувалда сверху-справа, розовое свечение."""
    rng = random.Random(202)
    img = bg_gradient((22, 12, 34), (44, 20, 62), glow=[(44, 38, 34, PINK, 0.75), (26, 32, 26, CYAN, 0.35)])
    # внутренность пролома
    k = np.clip((YY - 18) / 30.0, 0, 1)[..., None]
    inner = np.array((20, 12, 32), np.float32) * (1 - k) + np.array((96, 34, 86), np.float32) * k
    img[:] = inner
    for sx, sy in ((31, 28), (36, 33), (33, 24), (39, 29)):
        img[sy, sx] = (255, 210, 230)

    cx, cy, base = 33.0, 35.0, 10.6
    hole, d, th = hole_field(cx, cy, base, jag=0.2, phase=2.0)
    hole_mask = (hole < 0).astype(np.float32)
    depth_k = np.clip(-hole / 9.0, 0, 1)
    img += np.array((50, 20, 50), np.float32) * (depth_k * hole_mask)[..., None] * 0.8

    shade = 1.0 - 0.22 * np.clip((np.hypot(XX - 33, YY - 35) - 18) / 30.0, 0, 1)
    draw_wall(img, BRICK_COOL, hole, seed=5, shade=shade)
    draw_inner_shadow(img, hole, depth=4.0)

    # тёплое окно в стене слева-сверху
    frame = rect(4, 7, 17, 22)
    put(img, dilate(frame, 1), (26, 16, 30))
    put(img, frame, (255, 170, 74))
    put(img, rect(5, 8, 16, 21), (255, 186, 92))
    put(img, rect(5, 8, 16, 10), (255, 214, 132))
    put(img, rect(10, 7, 11, 22), (40, 22, 34))
    put(img, rect(4, 14, 17, 15), (40, 22, 34))
    put(img, rect(6, 12, 9, 13), (255, 232, 168))
    add_glow(img, 11, 15, 20, AMBER, 0.5)

    angles = [-2.9, -2.25, -1.45, -0.75, 0.05, 0.7, 1.45, 2.2, 2.75]
    lens = [10, 15, 9, 16, 12, 17, 9, 15, 10]
    cracks = carve_cracks(hole, cx, cy, angles, lens, rng)
    paint_cracks(img, cracks)
    add_glow(img, cx, cy, 26, PINK, 0.45)
    add_glow(img, cx, cy, 18, CYAN, 0.5)

    # вспышка
    put(img, poly([(cx - 13, cy), (cx - 3, cy - 2.2), (cx, cy - 12), (cx + 2.4, cy - 2), (cx + 12, cy),
                   (cx + 2.4, cy + 2), (cx, cy + 11), (cx - 3, cy + 2.2)]), CYAN_L, 0.85)
    put(img, poly([(cx - 6, cy), (cx - 1.6, cy - 1.4), (cx, cy - 6), (cx + 1.6, cy - 1.4), (cx + 6, cy),
                   (cx + 1.6, cy + 1.4), (cx, cy + 6), (cx - 1.6, cy + 1.4)]), WHITE, 0.95)

    # кувалда: рукоять уходит в верхний правый угол, головка в проломе
    C = np.array([40.0, 27.0])
    u = np.array([0.70, -0.71])
    v = np.array([0.71, 0.70])
    hole_c = C + v * 7.0
    cubes = [
        (40, 44, 4, "cool"), (47, 40, 3, "cool"), (52, 49, 4, "cool"), (44, 55, 3, "cool"),
        (56, 34, 3, "cool"), (37, 52, 3, "brick"), (50, 57, 2, "gold"), (58, 42, 2, "cyan"),
        (26, 49, 4, "cool"), (19, 54, 3, "cool"), (10, 49, 3, "cool"), (4, 41, 3, "brick"),
        (8, 31, 3, "brick"), (3, 24, 2, "brick"), (16, 57, 2, "gold"), (22, 7, 3, "brick"),
        (30, 5, 2, "brick"), (13, 3, 2, "cool"), (59, 22, 2, "cyan"), (54, 12, 2, "gold"),
        (7, 58, 2, "cyan"),
    ]
    draw_debris(img, cubes, rng)

    draw_hammer(img, C[0], C[1], math.degrees(math.atan2(u[1], u[0])), hl=27, hw=11, cap_w=5,
                handle_len=52, handle_w=5, steel=STEEL_WARM, wood=WOOD, rim=(CYAN, -1))
    sparks = [(24, 38, CYAN_L), (43, 37, PINK_L), (17, 44, WHITE), (31, 47, CYAN_L), (45, 30, WHITE),
              (23, 24, PINK_L), (52, 26, CYAN_L), (14, 37, YELLOW), (39, 58, WHITE), (6, 18, YELLOW)]
    draw_sparks(img, sparks)
    return img


def variant_c():
    """«Пролом с луной»: сквозь дыру видно ночное небо и розовую луну, кувалда крупным планом."""
    rng = random.Random(303)
    img = bg_gradient((10, 14, 30), (22, 24, 54), glow=[(25, 28, 28, CYAN, 0.55), (44, 38, 26, PINK, 0.45)])
    # небо в проломе
    cx, cy, base = 25.0, 28.0, 11.6
    hole, d, th = hole_field(cx, cy, base, jag=0.2, phase=4.0)
    hole_mask = (hole < 0).astype(np.float32)
    k = np.clip((YY - 14) / 30.0, 0, 1)[..., None]
    sky = np.array((10, 13, 30), np.float32) * (1 - k) + np.array((36, 34, 84), np.float32) * k
    img[:] = np.where(hole_mask[..., None] > 0.5, sky, img)
    for sx, sy, c in ((17, 20, WHITE), (34, 22, WHITE), (33, 34, CYAN_L), (18, 36, PINK_L), (21, 16, WHITE)):
        if hole[sy, sx] < -1:
            img[sy, sx] = c
    # пиксельная розовая луна
    moon_c = np.array((27.5, 28.0))
    md = np.hypot(XX - moon_c[0], YY - moon_c[1])
    moon = (md < 5.6) & (hole < -0.5)
    img[moon] = np.array((255, 96, 150), np.float32)
    img[(md < 4.6) & (hole < -0.5)] = np.array((255, 124, 170), np.float32)
    img[(md < 3.2) & (hole < -0.5)] = np.array((255, 150, 190), np.float32)
    for sx, sy in ((25, 26), (28, 27), (29, 30), (25, 30), (27, 24)):
        if hole[sy, sx] < -1:
            img[sy, sx] = (214, 78, 128)

    shade = 1.0 - 0.3 * np.clip((np.hypot(XX - 28, YY - 30) - 18) / 30.0, 0, 1)
    draw_wall(img, BRICK_GREY, hole, seed=9, shade=shade)
    draw_inner_shadow(img, hole, depth=4.5)

    angles = [-2.8, -2.1, -1.3, -0.6, 0.1, 0.8, 1.5, 2.2, 2.9]
    lens = [14, 9, 16, 11, 15, 10, 17, 9, 13]
    cracks = carve_cracks(hole, cx, cy, angles, lens, rng)
    paint_cracks(img, cracks)
    add_glow(img, cx, cy, 28, CYAN, 0.6)

    # вспышка
    put(img, poly([(cx - 14, cy + 2), (cx - 3, cy), (cx + 1, cy - 12), (cx + 3, cy), (cx + 14, cy + 2),
                   (cx + 3, cy + 4), (cx + 1, cy + 14), (cx - 3, cy + 4)]), CYAN_L, 0.85)
    put(img, poly([(cx - 7, cy + 2), (cx - 1.6, cy + 0.6), (cx + 1, cy - 6), (cx + 2, cy + 0.6), (cx + 7, cy + 2),
                   (cx + 2, cy + 3.4), (cx + 1, cy + 8), (cx - 1.6, cy + 3.4)]), WHITE, 0.95)

    cubes = [
        (6, 12, 4, "grey"), (14, 5, 3, "grey"), (45, 6, 4, "grey"), (52, 14, 3, "cool"),
        (4, 23, 3, "grey"), (3, 34, 4, "grey"), (8, 46, 3, "grey"), (17, 55, 4, "grey"),
        (29, 57, 3, "grey"), (47, 56, 3, "cool"), (56, 47, 4, "grey"), (55, 26, 3, "grey"),
        (9, 9, 2, "cyan"), (42, 4, 2, "cyan"), (60, 36, 2, "gold"), (40, 62, 2, "gold"),
        (23, 11, 3, "grey"), (61, 20, 2, "cool"),
    ]
    draw_debris(img, cubes, rng)

    # крупная кувалда: головка в центре-справа, рукоять в нижний правый угол
    ang = math.degrees(math.atan2(63 - 36.0, 63 - 38.0))
    draw_hammer(img, 38.0, 36.0, ang, hl=30, hw=13, cap_w=6, handle_len=56, handle_w=6,
                steel=STEEL, wood=WOOD, rim=(PINK, 1), glow_side=-1)

    sparks = [(14, 30, CYAN_L), (16, 41, WHITE), (33, 12, YELLOW), (50, 32, CYAN_L), (10, 52, WHITE),
              (38, 8, CYAN_L), (57, 42, CYAN_L), (22, 57, YELLOW), (46, 18, PINK_L), (5, 17, CYAN)]
    draw_sparks(img, sparks)
    return img


# ----------------------------------------------------------------------------- сохранение

def to_image(arr):
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def save_variant(name, arr):
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    img = to_image(arr)
    big = img.resize((G * SCALE, G * SCALE), Image.Resampling.NEAREST)
    big.save(os.path.join(OUT_DIR, name + ".png"))
    img.save(os.path.join(PREVIEW_DIR, name + ".png"))
    print("saved", name)


def main():
    save_variant("2d_action_a", variant_a())
    save_variant("2d_action_b", variant_b())
    save_variant("2d_action_c", variant_c())


if __name__ == "__main__":
    main()
