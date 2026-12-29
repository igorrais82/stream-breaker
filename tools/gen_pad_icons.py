# -*- coding: utf-8 -*-
"""Рисует PNG-иконки кнопок геймпада для Xbox и PlayStation в assets/ui/pad/.
Запуск: python tools/gen_pad_icons.py
Иконки 64x64 RGBA, рисуются с 4-кратным суперсэмплингом и сглаживанием.
"""
import math
import os
from PIL import Image, ImageDraw, ImageFont

SS = 4
SZ = 64
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "ui", "pad")
FONT_BOLD = r"C:\Windows\Fonts\arialbd.ttf"
FONT_REG = r"C:\Windows\Fonts\arial.ttf"

# Палитра
DARK = (11, 14, 24, 255)
BADGE = (34, 42, 62, 255)
BADGE_HI = (58, 72, 104, 255)
BADGE_LO = (19, 24, 38, 255)
RIM = (150, 167, 199, 255)
RIM_BRIGHT = (222, 232, 250, 255)
WHITE = (246, 248, 253, 255)
INK = (16, 20, 30, 255)
CYAN = (96, 226, 255, 255)


def new_img():
    return Image.new("RGBA", (SZ * SS, SZ * SS), (0, 0, 0, 0))


def finish(img, name):
    small = img.resize((SZ, SZ), Image.LANCZOS)
    small.save(os.path.join(OUT, name + ".png"))
    print("wrote", name + ".png")


def sc(v):
    return int(round(v * SS))


def box(x0, y0, x1, y1):
    return [sc(x0), sc(y0), sc(x1), sc(y1)]


def font(size):
    return ImageFont.truetype(FONT_BOLD, sc(size))


def text_center(d, cx, cy, s, size, fill, stroke=0, stroke_fill=None):
    f = font(size)
    if stroke:
        d.text((sc(cx), sc(cy)), s, font=f, fill=fill, anchor="mm",
               stroke_width=sc(stroke), stroke_fill=stroke_fill)
    else:
        d.text((sc(cx), sc(cy)), s, font=f, fill=fill, anchor="mm")


def circle_badge(d, cx, cy, r, fill, rim=RIM, rim_w=2.5):
    # тёмный внешний контур
    d.ellipse(box(cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2), fill=DARK)
    d.ellipse(box(cx - r, cy - r, cx + r, cy + r), fill=fill, outline=rim, width=sc(rim_w))
    # блик сверху
    d.arc(box(cx - r + 3.5, cy - r + 3.5, cx + r - 3.5, cy + r - 3.5), 200, 340, fill=(255, 255, 255, 70), width=sc(2.2))


# ------------------------------------------------------------------ Xbox face buttons
XBOX_COLORS = {
    "a": ((99, 194, 44, 255), (47, 122, 18, 255)),
    "b": ((238, 59, 59, 255), (142, 26, 26, 255)),
    "x": ((46, 144, 240, 255), (22, 79, 150, 255)),
    "y": ((245, 197, 46, 255), (150, 116, 12, 255)),
}


def make_xbox_face(letter):
    fill, dark = XBOX_COLORS[letter]
    img = new_img()
    d = ImageDraw.Draw(img)
    # внешний тёмный контур + цветной ободок
    d.ellipse(box(30 - 31, 30 - 31, 30 + 31, 30 + 31), fill=DARK)
    d.ellipse(box(30 - 28, 30 - 28, 30 + 28, 30 + 28), fill=dark)
    d.ellipse(box(30 - 25, 30 - 25, 30 + 25, 30 + 25), fill=fill, outline=dark, width=sc(1.5))
    # блик
    d.arc(box(30 - 21, 30 - 21, 30 + 21, 30 + 21), 200, 330, fill=(255, 255, 255, 95), width=sc(2.6))
    # тень снизу
    d.arc(box(30 - 21, 30 - 21, 30 + 21, 30 + 21), 20, 150, fill=(0, 0, 0, 70), width=sc(2.6))
    ink = INK if letter == "y" else WHITE
    text_center(d, 30, 31, letter.upper(), 33, ink, stroke=1.6, stroke_fill=(0, 0, 0, 90))
    finish(img, "xbox_" + letter)


# ------------------------------------------------------------------ PlayStation face buttons
PS_SHAPES = {
    "a": ("cross", (124, 196, 255, 255)),
    "b": ("circle", (255, 93, 108, 255)),
    "x": ("square", (255, 134, 217, 255)),
    "y": ("triangle", (79, 227, 166, 255)),
}


def make_ps_face(key):
    shape, col = PS_SHAPES[key]
    img = new_img()
    d = ImageDraw.Draw(img)
    d.ellipse(box(30 - 31, 30 - 31, 30 + 31, 30 + 31), fill=DARK)
    d.ellipse(box(30 - 28, 30 - 28, 30 + 28, 30 + 28), fill=BADGE_HI)
    d.ellipse(box(30 - 28, 30 - 28, 30 + 28, 30 + 28), fill=BADGE, outline=RIM, width=sc(2.4))
    d.arc(box(30 - 23, 30 - 23, 30 + 23, 30 + 23), 205, 330, fill=(255, 255, 255, 60), width=sc(2.0))
    w = sc(5.2)
    if shape == "cross":
        d.line([sc(19), sc(19), sc(41), sc(41)], fill=col, width=w)
        d.line([sc(41), sc(19), sc(19), sc(41)], fill=col, width=w)
    elif shape == "circle":
        d.ellipse(box(19, 19, 41, 41), outline=col, width=w)
    elif shape == "square":
        d.rounded_rectangle(box(19.5, 19.5, 40.5, 40.5), radius=sc(2.5), outline=col, width=w)
    else:  # triangle
        pts = [(sc(30), sc(17.5)), (sc(43.5), sc(40.5)), (sc(16.5), sc(40.5)), (sc(30), sc(17.5))]
        d.line(pts, fill=col, width=w, joint="curve")
    finish(img, "ps_" + key)


# ------------------------------------------------------------------ Bumpers / triggers
def rounded_panel(d, x0, y0, x1, y1, r, fill, rim=RIM, rim_w=2.5, top_hi=True):
    d.rounded_rectangle(box(x0 - 2, y0 - 2, x1 + 2, y1 + 2), radius=sc(r + 2), fill=DARK)
    d.rounded_rectangle(box(x0, y0, x1, y1), radius=sc(r), fill=fill, outline=rim, width=sc(rim_w))
    if top_hi:
        d.rounded_rectangle(box(x0 + 3, y0 + 2.5, x1 - 3, y1 - 3), radius=sc(max(1, r - 2)), outline=(255, 255, 255, 36), width=sc(1.4))


def make_bumper(prefix, label, shape="bumper"):
    img = new_img()
    d = ImageDraw.Draw(img)
    if shape == "bumper":
        rounded_panel(d, 4, 16, 60, 48, 10, BADGE, RIM, 2.6)
        text_center(d, 32, 32.5, label, 19, WHITE, stroke=1.2, stroke_fill=(0, 0, 0, 130))
    else:  # trigger
        pts = [(7, 12), (57, 12), (55, 42), (43, 54), (21, 54), (9, 42)]
        outer = [(sc(x), sc(y)) for x, y in pts]
        d.line(outer + [outer[0]], fill=DARK, width=sc(11), joint="curve")
        d.polygon(outer, fill=BADGE)
        d.line(outer + [outer[0]], fill=RIM, width=sc(3.2), joint="curve")
        d.line([(sc(14), sc(18)), (sc(50), sc(18))], fill=(255, 255, 255, 45), width=sc(1.6))
        text_center(d, 32, 31, label, 17, WHITE, stroke=1.2, stroke_fill=(0, 0, 0, 130))
    finish(img, prefix + "_" + ("lb" if shape == "bumper" and label in ("LB", "L1") else
                                "rb" if shape == "bumper" else
                                "lt" if label in ("LT", "L2") else "rt"))


# ------------------------------------------------------------------ Sticks
def make_stick(prefix, label, click=False):
    img = new_img()
    d = ImageDraw.Draw(img)
    circle_badge(d, 32, 32, 27, BADGE, RIM, 2.4)
    # стрелки по краям (движение стика)
    if not click:
        for ang in (0, 90, 180, 270):
            a = math.radians(ang)
            cx = 32 + math.cos(a) * 24.5
            cy = 32 + math.sin(a) * 24.5
            tx = 32 + math.cos(a) * 28.5
            ty = 32 + math.sin(a) * 28.5
            px = 32 + math.cos(a + 1.2) * 3.2
            py = 32 + math.sin(a + 1.2) * 3.2
            qx = 32 + math.cos(a - 1.2) * 3.2
            qy = 32 + math.sin(a - 1.2) * 3.2
            d.polygon([(sc(tx), sc(ty)), (sc(px), sc(py)), (sc(qx), sc(qy))], fill=CYAN if click else WHITE)
    # шляпка стика
    d.ellipse(box(17, 17, 47, 47), fill=BADGE_HI, outline=RIM_BRIGHT, width=sc(2.2))
    d.ellipse(box(20, 20, 44, 44), fill=BADGE_LO, outline=RIM, width=sc(1.6))
    d.arc(box(21, 21, 43, 43), 205, 330, fill=(255, 255, 255, 60), width=sc(1.8))
    if click:
        # символ нажатия: маленькие шевроны вниз
        text_center(d, 32, 32.5, label, 19 if len(label) <= 1 else 15, WHITE)
        for dx in (-7, 0, 7):
            pass
    else:
        text_center(d, 32, 32.5, label, 23, WHITE, stroke=1.0, stroke_fill=(0, 0, 0, 110))
    finish(img, prefix + ("_l3" if click and label.startswith("L") else
                          "_r3" if click else
                          "_ls" if label == "L" else "_rs"))


# ------------------------------------------------------------------ Start / Back
def make_start(prefix):
    img = new_img()
    d = ImageDraw.Draw(img)
    rounded_panel(d, 3, 19, 61, 45, 9, BADGE, RIM, 2.5)
    for i, y in enumerate((27, 32, 37)):
        d.rounded_rectangle(box(17, y - 1.8, 47, y + 1.8), radius=sc(1.8), fill=WHITE)
    finish(img, prefix + "_start")


def make_back(prefix):
    img = new_img()
    d = ImageDraw.Draw(img)
    rounded_panel(d, 3, 19, 61, 45, 9, BADGE, RIM, 2.5)
    if prefix == "xbox":
        # две наложенные рамки (View)
        d.rounded_rectangle(box(21, 24.5, 37, 38.5), radius=sc(2), outline=WHITE, width=sc(2.4))
        d.rounded_rectangle(box(27.5, 26.5, 43.5, 40.5), radius=sc(2), fill=BADGE, outline=WHITE, width=sc(2.4))
    else:
        # Share: стрелка вверх из лотка
        d.line([(sc(32), sc(38)), (sc(32), sc(24.5))], fill=WHITE, width=sc(2.8))
        d.polygon([(sc(32), sc(22.5)), (sc(26), sc(29)), (sc(38), sc(29))], fill=WHITE)
        d.line([(sc(23), sc(32)), (sc(23), sc(39)), (sc(41), sc(39)), (sc(41), sc(32))], fill=WHITE, width=sc(2.6), joint="curve")
    finish(img, prefix + "_back")


# ------------------------------------------------------------------ D-pad
def draw_dpad(img, hi=None):
    d = ImageDraw.Draw(img)
    c = 32
    arm = 24.5
    half = 10.5
    # крест (внешний контур)
    d.rounded_rectangle(box(c - half - 2, c - arm - 2, c + half + 2, c + arm + 2), radius=sc(5), fill=DARK)
    d.rounded_rectangle(box(c - arm - 2, c - half - 2, c + arm + 2, c + half + 2), radius=sc(5), fill=DARK)
    d.rounded_rectangle(box(c - half, c - arm, c + half, c + arm), radius=sc(4), fill=BADGE)
    d.rounded_rectangle(box(c - arm, c - half, c + arm, c + half), radius=sc(4), fill=BADGE)
    # обводка
    for rect in ((c - half, c - arm, c + half, c + arm), (c - arm, c - half, c + arm, c + half)):
        d.rounded_rectangle(box(*rect), radius=sc(4), outline=RIM, width=sc(2.0))
    # центральный вырез
    d.rectangle(box(c - half + 2, c - half + 2, c + half - 2, c + half - 2), fill=BADGE)
    # подсветка выбранного плеча
    if hi:
        col = CYAN
        if hi == "up":
            d.rounded_rectangle(box(c - 5.0, c - arm + 3.0, c + 5.0, c - 2.0), radius=sc(2), fill=col)
            d.polygon([(sc(c), sc(c - arm + 4.0)), (sc(c - 6.0), sc(c - 6.0)), (sc(c + 6.0), sc(c - 6.0))], fill=col)
        elif hi == "down":
            d.rounded_rectangle(box(c - 5.0, c + 2.0, c + 5.0, c + arm - 3.0), radius=sc(2), fill=col)
            d.polygon([(sc(c), sc(c + arm - 4.0)), (sc(c - 6.0), sc(c + 6.0)), (sc(c + 6.0), sc(c + 6.0))], fill=col)
        elif hi == "left":
            d.rounded_rectangle(box(c - arm + 3.0, c - 5.0, c - 2.0, c + 5.0), radius=sc(2), fill=col)
            d.polygon([(sc(c - arm + 4.0), sc(c)), (sc(c - 6.0), sc(c - 6.0)), (sc(c - 6.0), sc(c + 6.0))], fill=col)
        elif hi == "right":
            d.rounded_rectangle(box(c + 2.0, c - 5.0, c + arm - 3.0, c + 5.0), radius=sc(2), fill=col)
            d.polygon([(sc(c + arm - 4.0), sc(c)), (sc(c + 6.0), sc(c - 6.0)), (sc(c + 6.0), sc(c + 6.0))], fill=col)
    else:
        d.ellipse(box(c - 5, c - 5, c + 5, c + 5), fill=BADGE_HI, outline=RIM, width=sc(1.6))
    return img


def make_dpad(prefix):
    for suffix, hi in (("", None), ("_up", "up"), ("_down", "down"), ("_left", "left"), ("_right", "right")):
        img = draw_dpad(new_img(), hi)
        finish(img, prefix + "_dpad" + suffix)


# ------------------------------------------------------------------ Guide
def make_guide(prefix):
    img = new_img()
    d = ImageDraw.Draw(img)
    if prefix == "xbox":
        circle_badge(d, 32, 32, 27, (30, 150, 70, 255), RIM_BRIGHT, 2.4)
        # X-логотип
        d.line([(sc(20), sc(20)), (sc(44), sc(44))], fill=WHITE, width=sc(7), joint="curve")
        d.line([(sc(44), sc(20)), (sc(20), sc(44))], fill=WHITE, width=sc(7), joint="curve")
        d.ellipse(box(26, 26, 38, 38), fill=(30, 150, 70, 255))
    else:
        circle_badge(d, 32, 32, 27, (28, 86, 200, 255), RIM_BRIGHT, 2.4)
        text_center(d, 32, 33, "PS", 26, WHITE, stroke=1.0, stroke_fill=(0, 0, 0, 90))
    finish(img, prefix + "_guide")


def main():
    os.makedirs(OUT, exist_ok=True)
    for letter in ("a", "b", "x", "y"):
        make_xbox_face(letter)
        make_ps_face(letter)
    for prefix, labels in (("xbox", ("LB", "RB", "LT", "RT")), ("ps", ("L1", "R1", "L2", "R2"))):
        make_bumper(prefix, labels[0], "bumper")
        make_bumper(prefix, labels[1], "bumper")
        make_bumper(prefix, labels[2], "trigger")
        make_bumper(prefix, labels[3], "trigger")
    for prefix in ("xbox", "ps"):
        make_stick(prefix, "L", click=False)
        make_stick(prefix, "R", click=False)
        make_stick(prefix, "L3", click=True)
        make_stick(prefix, "R3", click=True)
        make_start(prefix)
        make_back(prefix)
        make_dpad(prefix)
        make_guide(prefix)


if __name__ == "__main__":
    main()
