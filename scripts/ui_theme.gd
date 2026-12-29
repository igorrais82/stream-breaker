class_name UITheme
extends RefCounted
## Минималистичная пиксельная тема: читаемый жирный пиксельный Ark Pixel 12px для текста и кнопок,
## Press Start 2P — для пиксель-арта карточек и старых вывесок.
## Почти квадратные панели (радиус 2–3 px), плоские тени, крупные цветные кнопки.

const BG := Color("#0a0e18")
const PANEL := Color(0.045, 0.058, 0.098, 0.9)
const PANEL_SOFT := Color(0.03, 0.04, 0.075, 0.7)
const WHITE := Color("#f6f3ea")
const MUTED := Color("#a3aec0")
const DIM := Color("#6b778c")
const PINK := Color("#ff4d8d")
const CYAN := Color("#4de8ff")
const YELLOW := Color("#ffd447")
const GREEN := Color("#62f58f")
const RED := Color("#ff5a5a")
const ORANGE := Color("#ff9b54")
const PURPLE := Color("#b596ff")

const RADIUS := 2
const RADIUS_MAX := 4

static var _font: FontFile
static var _body_font: Font
static var _gradient_cache: Dictionary = {}


## Классический пиксельный Press Start 2P (пиксель-арт карточек, старые вывески).
static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/PressStart2P.ttf") as FontFile
	return _font


## Основной шрифт интерфейса: ровный 12-пиксельный Ark Pixel (кириллица, латиница, цифры).
static func body_font() -> Font:
	if _body_font == null:
		var res := load("res://assets/fonts/ArkPixel12.ttf")
		if res is FontFile:
			var raw := res as FontFile
			# Пиксельная отрисовка без сглаживания: штрихи ровные и одинаковой толщины.
			raw.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			raw.hinting = TextServer.HINTING_NORMAL
			raw.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			# Жирный пиксельный шрифт: синтетическое утолщение штрихов (FreeType embolden).
			var fv := FontVariation.new()
			fv.base_font = raw
			fv.variation_embolden = 0.85
			_body_font = fv
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Segoe UI", "Arial", "DejaVu Sans"])
			sf.font_weight = 700
			_body_font = sf
	return _body_font


## Перевод условного кегля в читаемый размер жирного пиксельного Ark Pixel.
static func fs(size: int) -> int:
	if size <= 8:
		return 14
	if size == 9:
		return 15
	if size == 10:
		return 16
	if size == 11:
		return 17
	if size == 12:
		return 18
	if size == 13:
		return 19
	if size == 14:
		return 20
	if size == 15:
		return 21
	if size == 16:
		return 22
	if size == 17:
		return 23
	if size == 18:
		return 24
	if size == 19:
		return 25
	if size == 20:
		return 27
	if size == 22:
		return 29
	if size == 24:
		return 31
	if size == 26:
		return 34
	if size == 28:
		return 36
	return size


## Цвет текста, контрастный к заливке кнопки.
static func ink_on(c: Color) -> Color:
	var lum := 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	if lum > 0.56:
		return Color(0.035, 0.045, 0.08)
	return Color(0.98, 0.98, 1.0)


static func label(text: String, size: int = 12, color: Color = WHITE, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = Loc.t(text)
	l.add_theme_font_override("font", body_font())
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", 3)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.92))
		l.add_theme_constant_override("outline_size", maxi(2, outline - 1))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Пиксельная надпись (для логотипа и вывесок).
static func pixel_label(text: String, size: int = 12, color: Color = WHITE, outline: int = 0) -> Label:
	var l := label(text, size, color, outline)
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("line_spacing", 0)
	return l


static func style(bg: Color, border: Color = Color(0, 0, 0, 0), border_w: int = 0, pad_x: int = 0, pad_y: int = 0, margin_l: int = -1, margin_t: int = -1, margin_r: int = -1, margin_b: int = -1, radius: int = RADIUS) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	if border_w > 0:
		s.border_color = border
		s.set_border_width_all(border_w)
	# Квадратный интерфейс: скругление не больше 3–4 px, независимо от запрошенного радиуса.
	s.set_corner_radius_all(clampi(radius, 0, RADIUS_MAX))
	s.corner_detail = 4
	s.anti_aliasing = true
	s.content_margin_left = float(margin_l if margin_l >= 0 else pad_x)
	s.content_margin_top = float(margin_t if margin_t >= 0 else pad_y)
	s.content_margin_right = float(margin_r if margin_r >= 0 else pad_x)
	s.content_margin_bottom = float(margin_b if margin_b >= 0 else pad_y)
	return s


static func panel_style(bg: Color = PANEL, border: Color = Color(1, 1, 1, 0.14), border_w: int = 2, pad_x: int = 14, pad_y: int = 10) -> StyleBoxFlat:
	var s := style(bg, border, border_w, 0, 0, pad_x, pad_y, pad_x, pad_y)
	s.shadow_color = Color(0, 0, 0, 0.3)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s


static func outline_style(bg: Color, border: Color, border_w: int = 3) -> StyleBoxFlat:
	var s := style(bg, border, border_w, 0, 0, 20, 16, 20, 16)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	return s


static func style_button(b: Button, size: int = 12, accent: Color = PINK, pad_x: int = 20, pad_y: int = 12) -> void:
	var ink := ink_on(accent)
	var normal := accent.darkened(0.06)
	var hover := accent.lightened(0.16)
	var pressed := accent.darkened(0.16)
	b.add_theme_font_override("font", body_font())
	b.add_theme_font_size_override("font_size", fs(size))
	var sb_n := style(normal, Color(1, 1, 1, 0.16), 1, 0, 0, pad_x, pad_y, pad_x, pad_y)
	var sb_h := style(hover, Color(1, 1, 1, 0.38), 1, 0, 0, pad_x, pad_y, pad_x, pad_y)
	var sb_p := style(pressed, Color(1, 1, 1, 0.28), 1, 0, 0, pad_x, pad_y, pad_x, pad_y)
	for sb in [sb_n, sb_h, sb_p]:
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 2
		sb.shadow_offset = Vector2(0, 2)
	b.add_theme_stylebox_override("normal", sb_n)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_p)
	var sb_d := style(Color(0.11, 0.13, 0.17, 0.9), Color(1, 1, 1, 0.1), 1, 0, 0, pad_x, pad_y, pad_x, pad_y)
	b.add_theme_stylebox_override("disabled", sb_d)
	# Фокус (навигация с геймпада): ярче кнопка и белая рамка 2 px.
	var sb_f := style(hover, Color(1, 1, 1, 0.95), 2, 0, 0, pad_x, pad_y, pad_x, pad_y)
	sb_f.shadow_color = Color(0, 0, 0, 0.4)
	sb_f.shadow_size = 3
	sb_f.shadow_offset = Vector2(0, 2)
	b.add_theme_stylebox_override("focus", sb_f)
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", ink_on(hover))
	b.add_theme_color_override("font_pressed_color", ink_on(pressed))
	b.add_theme_color_override("font_focus_color", ink_on(hover))
	b.add_theme_color_override("font_disabled_color", Color(0.62, 0.67, 0.76, 0.7))
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func make_button(text: String, size: int = 12, accent: Color = PINK, pad_x: int = 20, pad_y: int = 12) -> Button:
	var b := Button.new()
	b.text = Loc.t(text)
	style_button(b, size, accent, pad_x, pad_y)
	return b


## Прозрачная «призрачная» кнопка: только текст и лёгкая подложка, для второстепенных действий.
static func style_ghost_button(b: Button, size: int = 10, color: Color = WHITE, pad_x: int = 14, pad_y: int = 8) -> void:
	b.add_theme_font_override("font", body_font())
	b.add_theme_font_size_override("font_size", fs(size))
	b.add_theme_stylebox_override("normal", style(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.14), 1, 0, 0, pad_x, pad_y, pad_x, pad_y, 8))
	b.add_theme_stylebox_override("hover", style(Color(1, 1, 1, 0.14), color, 1, 0, 0, pad_x, pad_y, pad_x, pad_y, 8))
	b.add_theme_stylebox_override("pressed", style(Color(1, 1, 1, 0.2), color, 1, 0, 0, pad_x, pad_y, pad_x, pad_y, 8))
	var sb_d := style(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.06), 1, 0, 0, pad_x, pad_y, pad_x, pad_y, 8)
	b.add_theme_stylebox_override("disabled", sb_d)
	b.add_theme_stylebox_override("focus", style(Color(1, 1, 1, 0.2), WHITE, 2, 0, 0, pad_x, pad_y, pad_x, pad_y, 8))
	b.add_theme_color_override("font_color", Color(color.r, color.g, color.b, 0.95))
	b.add_theme_color_override("font_hover_color", WHITE)
	b.add_theme_color_override("font_pressed_color", WHITE)
	b.add_theme_color_override("font_focus_color", WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.6, 0.68, 0.5))
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


## Включает навигацию с геймпада для ползунка и рисует рамку фокуса.
static func style_focus_control(c: Control, accent: Color = CYAN) -> void:
	c.focus_mode = Control.FOCUS_ALL
	c.add_theme_stylebox_override("focus", style(Color(1, 1, 1, 0.08), accent, 2, 0, 0, 4, 2, 4, 2, 4))


## Генерирует текстуру с градиентом сверху вниз и почти квадратными углами.
static func gradient_texture(colors: Array, gradient_size: Vector2i, radius: int = 4, vertical: bool = true) -> ImageTexture:
	var key := "%s|%dx%d|%d|%s" % [str(colors), gradient_size.x, gradient_size.y, radius, str(vertical)]
	if _gradient_cache.has(key):
		return _gradient_cache[key]
	var w: int = maxi(2, gradient_size.x)
	var h: int = maxi(2, gradient_size.y)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var n := colors.size()
	var rad := float(clampi(radius, 0, 3))
	for iy in h:
		for ix in w:
			# Строго вертикальный градиент сверху вниз, без диагональных примесей.
			var t: float = (float(iy) / float(h - 1)) if vertical else (float(ix) / float(w - 1))
			var ft := t * float(n - 1)
			var i0: int = clampi(int(floor(ft)), 0, n - 2)
			var c0: Color = colors[i0]
			var c1: Color = colors[mini(i0 + 1, n - 1)]
			var col := c0.lerp(c1, clampf(ft - float(i0), 0.0, 1.0))
			# Скругление углов с мягким сглаживанием.
			var px := float(ix) + 0.5
			var py := float(iy) + 0.5
			var cx := clampf(px, rad, float(w) - rad)
			var cy := clampf(py, rad, float(h) - rad)
			var d := Vector2(px - cx, py - cy).length()
			var a := clampf(rad - d + 0.5, 0.0, 1.0)
			img.set_pixel(ix, iy, Color(col.r, col.g, col.b, col.a * a))
	var tex := ImageTexture.create_from_image(img)
	_gradient_cache[key] = tex
	return tex


## StyleBox с градиентной текстурой заданного размера — для больших градиентных кнопок.
static func gradient_style(colors: Array, box_size: Vector2i, radius: int = 4, vertical: bool = true, border: Color = Color(1, 1, 1, 0.0), border_w: int = 0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = gradient_texture(colors, box_size, radius, vertical)
	sb.texture_margin_left = 0.0
	sb.texture_margin_top = 0.0
	sb.texture_margin_right = 0.0
	sb.texture_margin_bottom = 0.0
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	# У StyleBoxTexture нет рамок — градиентная текстура уже содержит скругление и лёгкий блик.
	return sb


static func format_money(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3, 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out
