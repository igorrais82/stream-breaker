class_name GameHud
extends Control
## Игровой HUD: стрим-панель, прогресс разрушения, контекстный чат,
## донат-карточка (яркий баннер с пиксельной картинкой и сообщением),
## инвентарь 1×N (до 6 слотов, всего 11 инструментов), голосование чата, событие эфира,
## здоровье, статус буста, подсказки, прицел, красная вспышка урона и кнопка демо-рекламы.

signal ad_requested

const TOOL_NAMES_RU := {
	"hammer": "КУВАЛДА", "drill": "ДРЕЛЬ", "jetpack": "ДЖЕТПАК", "c4": "C-4",
	"mallet": "МОЛОТОК", "pistol": "ПИСТОЛЕТ", "rpg": "РПГ", "laser": "ЛАЗЕР",
	"chainsaw": "БЕНЗОПИЛА", "jack": "ДОМКРАТ", "thermite": "ТЕРМОРЕЗ",
	"physicsgun": "ФИЗ-ПУШКА", "portal": "ПОРТАЛЬНАЯ ПУШКА", "crowbar": "ЛОМ", "ak": "АК-47",
	"grenade": "ГРАНАТА", "molotov": "КОКТЕЙЛЬ МОЛОТОВА", "jammer": "ГЛУШИЛКА",
}
const DONATION_PIC_COUNT := 13


class HudBar extends Control:
	var value := 0.0
	var fill_color := Color("#ffd447")
	var bg_color := Color(0.02, 0.03, 0.05, 0.85)
	var border_color := Color(1, 1, 1, 0.2)
	var segments := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(100, 12)

	func set_value(v: float) -> void:
		value = clampf(v, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		if size.x <= 1.0 or size.y <= 1.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), bg_color, true)
		var inner_w := maxf(0.0, (size.x - 4.0) * value)
		if inner_w > 0.5:
			draw_rect(Rect2(2, 2, inner_w, size.y - 4.0), fill_color, true)
			draw_rect(Rect2(2, 2, inner_w, maxf(1.0, (size.y - 4.0) * 0.28)), fill_color.lightened(0.22), true)
		if segments > 1:
			for i in range(1, segments):
				var x := 2.0 + (size.x - 4.0) * float(i) / float(segments)
				draw_line(Vector2(x, 2), Vector2(x, size.y - 2), Color(0, 0, 0, 0.35), 1.0)
		draw_rect(Rect2(0.5, 0.5, size.x - 1.0, size.y - 1.0), border_color, false, 1.0)


## Пиксельный прицел: у каждого инструмента свой рисунок на сетке 17×17 «пикселей» (2 px на клетку).
## Кувалда — полая квадратная рамка, молоток — полый ромб, пистолет — короткие перекрестья,
## РПГ — уголки-скобки, дрель — вращающееся кольцо из точек, лазер — кольцо с лучами,
## бензопила — зубья пилы, домкрат — стрелка вверх на опоре, терморез — пламя, C-4 — рамка с мигающим СИД,
## джетпак — две струи. Сетка привязана к экрану, поэтому края всегда остаются резкими, «пиксельными».
class HudCrosshair extends Control:
	const PX := 2.0
	const PALETTE := [Color(1, 1, 1, 0.94), Color("#ffd447"), Color("#4de8ff"), Color("#ff8ac0"), Color("#62f58f")]
	var flash := 0.0
	var hit_kind := "hammer"
	var contact := false
	var tool := "hammer"
	var anim := 0.0
	var cross_style := 0
	var cross_color := 0
	var cross_size := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Упрощённые прицелы для режимов «УГОЛКИ» и «ТОЧКА» (не зависят от инструмента).
	func _style_pattern() -> Dictionary:
		if cross_style == 1:
			return {"main": [Rect2(2, 2, 4, 1), Rect2(2, 2, 1, 4), Rect2(11, 2, 4, 1), Rect2(14, 2, 1, 4), Rect2(2, 13, 4, 1), Rect2(2, 11, 1, 4), Rect2(11, 13, 4, 1), Rect2(14, 11, 1, 4)], "accent": [Rect2(8, 8, 1, 1)], "color": UITheme.CYAN}
		if cross_style == 2:
			return {"main": [Rect2(8, 8, 1, 1)], "accent": [Rect2(8, 6, 1, 1), Rect2(8, 10, 1, 1), Rect2(6, 8, 1, 1), Rect2(10, 8, 1, 1)], "color": Color(1, 1, 1, 0.55)}
		return {}

	## Превью прицела в окне настроек (статичный рисунок в центре c).
	static func draw_preview(canvas: CanvasItem, c: Vector2, style: int, col: Color, size_mult: float) -> void:
		var px := 2.0 * clampf(size_mult, 0.6, 1.6) * 0.75
		var origin := c - Vector2(8.5, 8.5) * px
		var main: Array = [Rect2(3, 2, 11, 3), Rect2(3, 12, 11, 3), Rect2(2, 3, 3, 11), Rect2(12, 3, 3, 11)]
		if style == 1:
			main = [Rect2(2, 2, 4, 1), Rect2(2, 2, 1, 4), Rect2(11, 2, 4, 1), Rect2(14, 2, 1, 4), Rect2(2, 13, 4, 1), Rect2(2, 11, 1, 4), Rect2(11, 13, 4, 1), Rect2(14, 11, 1, 4)]
		elif style == 2:
			main = [Rect2(8, 8, 2, 1)]
		for r in main:
			canvas.draw_rect(Rect2(origin.x + (r.position.x - 1.0) * px, origin.y + (r.position.y - 1.0) * px, (r.size.x + 2.0) * px, (r.size.y + 2.0) * px), Color(0, 0, 0, 0.68), true)
		for r in main:
			canvas.draw_rect(Rect2(origin.x + r.position.x * px, origin.y + r.position.y * px, r.size.x * px, r.size.y * px), col, true)
		if style != 2:
			canvas.draw_rect(Rect2(origin.x + 7.0 * px, origin.y + 7.0 * px, 3.0 * px, 3.0 * px), Color(0, 0, 0, 0.68), true)
			canvas.draw_rect(Rect2(origin.x + 8.0 * px, origin.y + 8.0 * px, 1.0 * px, 1.0 * px), UITheme.YELLOW, true)

	## Быстрые инструменты (вращение/мигание/дрожание пламени) перерисовываются каждый кадр.
	func is_animated() -> bool:
		return tool == "drill" or tool == "chainsaw" or tool == "thermite" or tool == "c4" or tool == "laser"

	## Рисунок прицела в клетках сетки 17×17 (центр — клетка 8,8): main — белая основа, accent — цветные детали.
	func _pattern() -> Dictionary:
		var main: Array = []
		var accent: Array = []
		var acol: Color = UITheme.YELLOW
		match tool:
			"hammer":
				# Толстая полая квадратная рамка с заклёпками по углам.
				main = [Rect2(3, 2, 11, 3), Rect2(3, 12, 11, 3), Rect2(2, 3, 3, 11), Rect2(12, 3, 3, 11)]
				accent = [Rect2(4, 4, 1, 1), Rect2(12, 4, 1, 1), Rect2(4, 12, 1, 1), Rect2(12, 12, 1, 1)]
				acol = UITheme.YELLOW
			"mallet":
				# Полый ромб (меньше и легче кувалды) с точкой в центре.
				for dy in range(-6, 7):
					for dx in range(-6, 7):
						var d: int = absi(dx) + absi(dy)
						if d == 5 or d == 6:
							main.append(Rect2(8 + dx, 8 + dy, 1, 1))
				accent = [Rect2(8, 8, 1, 1)]
				acol = UITheme.YELLOW
			"pistol":
				# Короткие перекрестья с широкой пустотой вокруг центральной точки.
				main = [Rect2(8, 2, 1, 3), Rect2(8, 12, 1, 3), Rect2(2, 8, 3, 1), Rect2(12, 8, 3, 1)]
				accent = [Rect2(8, 8, 1, 1)]
				acol = UITheme.CYAN
			"rpg":
				# Широкие угловые скобки прицела и красная прицельная сетка.
				main = [Rect2(1, 1, 4, 1), Rect2(1, 1, 1, 4), Rect2(12, 1, 4, 1), Rect2(15, 1, 1, 4), Rect2(1, 15, 4, 1), Rect2(1, 12, 1, 4), Rect2(12, 15, 4, 1), Rect2(15, 12, 1, 4)]
				accent = [Rect2(8, 8, 1, 1), Rect2(8, 4, 1, 2), Rect2(8, 11, 1, 2), Rect2(4, 8, 2, 1), Rect2(11, 8, 2, 1)]
				acol = UITheme.RED
			"drill":
				# Восемь точек по кругу, медленно вращаются (патрон дрели), и точка-бур в центре.
				for i in 8:
					var a: float = float(i) * TAU / 8.0 + anim * 2.4
					var dx2: int = int(round(cos(a) * 5.4))
					var dy2: int = int(round(sin(a) * 5.4))
					main.append(Rect2(8 + dx2, 8 + dy2, 1, 1))
				accent = [Rect2(8, 8, 1, 1)]
				acol = UITheme.YELLOW
			"laser":
				# Тонкое кольцо фокусировки и четыре луча по сторонам (лучи пульсируют).
				for dy in range(-4, 5):
					for dx in range(-4, 5):
						var dd: float = sqrt(float(dx * dx + dy * dy))
						if dd > 2.7 and dd < 4.0:
							main.append(Rect2(8 + dx, 8 + dy, 1, 1))
				accent = [Rect2(8, 0, 1, 3), Rect2(8, 14, 1, 3), Rect2(0, 8, 3, 1), Rect2(14, 8, 3, 1), Rect2(8, 8, 1, 1)]
				acol = Color(UITheme.CYAN.r, UITheme.CYAN.g, UITheme.CYAN.b, 0.72 + 0.28 * sin(anim * 6.0))
			"chainsaw":
				# Две направляющие шины сверху и снизу, зубья «бегут» по ним, в центре — оранжевая точка.
				main = [Rect2(1, 5, 6, 1), Rect2(10, 5, 6, 1), Rect2(1, 11, 6, 1), Rect2(10, 11, 6, 1)]
				var ph: int = int(floor(anim * 7.0)) % 2
				var xs: Array = [2, 4, 11, 13] if ph == 0 else [3, 5, 10, 12]
				for tx in xs:
					accent.append(Rect2(float(tx), 4, 1, 1))
					accent.append(Rect2(float(tx), 12, 1, 1))
				accent.append(Rect2(8, 8, 1, 1))
				acol = Color(1.0, 0.66, 0.2)
			"jack":
				# Стрелка вверх (шток с пяткой) на широкой жёлтой опоре.
				main = [Rect2(8, 2, 1, 1), Rect2(7, 3, 1, 1), Rect2(9, 3, 1, 1), Rect2(6, 4, 1, 1), Rect2(10, 4, 1, 1), Rect2(5, 5, 1, 1), Rect2(11, 5, 1, 1), Rect2(8, 5, 1, 6), Rect2(4, 12, 9, 1), Rect2(3, 13, 1, 1), Rect2(13, 13, 1, 1)]
				accent = [Rect2(4, 14, 9, 1)]
				acol = UITheme.YELLOW
			"thermite":
				# Пиксельное пламя над опорной линией; верхние языки подрагивают, внутри — оранжевое ядро.
				var fl: int = int(round(sin(anim * 9.0)))
				var rows: Array = [[2, 9, 1], [3, 8, 2], [4, 8, 3], [5, 7, 4], [6, 7, 5], [7, 7, 5], [8, 7, 5], [9, 8, 4], [10, 8, 3], [11, 9, 1]]
				for ri in rows.size():
					var rw: Array = rows[ri]
					var off: int = fl if ri < 3 else 0
					main.append(Rect2(float(rw[1]) + off, float(rw[0]), float(rw[2]), 1))
				main.append(Rect2(4, 13, 9, 1))
				accent = [Rect2(8, 6, 2, 3)]
				acol = Color(1.0, 0.5, 0.16)
			"c4":
				# Рамка заряда с четырьмя выводами и мигающим красным светодиодом в центре.
				main = [Rect2(4, 3, 9, 2), Rect2(4, 12, 9, 2), Rect2(3, 4, 2, 9), Rect2(12, 4, 2, 9), Rect2(8, 1, 1, 2), Rect2(8, 14, 1, 2), Rect2(1, 8, 2, 1), Rect2(14, 8, 2, 1)]
				var blink: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(anim * 5.0))
				accent = [Rect2(8, 8, 1, 1)]
				acol = Color(1.0, 0.22, 0.16, blink)
			"jetpack":
				# Два сопла с голубыми струями и точка прицеливания между ними.
				main = [Rect2(4, 4, 2, 5), Rect2(11, 4, 2, 5), Rect2(8, 8, 1, 1)]
				accent = [Rect2(4, 9, 2, 2), Rect2(11, 9, 2, 2), Rect2(5, 11, 1, 1), Rect2(12, 11, 1, 1)]
				acol = UITheme.CYAN
			"crowbar":
				# Лом: крюк сбоку и вертикальный стержень с отогнутой пяткой.
				main = [Rect2(5, 2, 5, 1), Rect2(5, 2, 1, 3), Rect2(8, 3, 1, 9), Rect2(8, 12, 4, 1), Rect2(11, 10, 1, 3)]
				accent = [Rect2(8, 8, 1, 1)]
				acol = UITheme.YELLOW
			"ak":
				# Автомат: широкие перекрестья с пустым центром, угловые метки и точка.
				main = [Rect2(8, 2, 1, 4), Rect2(8, 11, 1, 4), Rect2(1, 8, 4, 1), Rect2(12, 8, 4, 1)]
				accent = [Rect2(4, 4, 1, 1), Rect2(12, 4, 1, 1), Rect2(4, 12, 1, 1), Rect2(12, 12, 1, 1), Rect2(8, 8, 1, 1)]
				acol = UITheme.YELLOW
			"physicsgun":
				# Физ-пушка: энергетическое кольцо-«коготь» с тремя лучами-захватами и синим ядром.
				for dy in range(-6, 7):
					for dx in range(-6, 7):
						var d_pg: float = sqrt(float(dx * dx + dy * dy))
						if d_pg > 3.6 and d_pg < 4.7:
							main.append(Rect2(8 + dx, 8 + dy, 1, 1))
				for a_deg in [90.0, 210.0, 330.0]:
					var a_pg: float = deg_to_rad(a_deg)
					var px3: int = int(round(cos(a_pg) * 7.0))
					var py3: int = int(round(-sin(a_pg) * 7.0))
					accent.append(Rect2(8 + px3, 8 + py3, 1, 1))
					accent.append(Rect2(8 + px3 - (1 if px3 > 0 else (-1 if px3 < 0 else 0)), 8 + py3, 1, 1))
				accent.append(Rect2(8, 8, 1, 1))
				acol = UITheme.CYAN
			"portal":
				# Портальная пушка: разомкнутое кольцо из двух половин — синей и оранжевой — и белая точка в центре.
				var ring_a: Array = []
				var ring_b: Array = []
				for dy in range(-6, 7):
					for dx in range(-6, 7):
						var d_pt: float = sqrt(float(dx * dx + dy * dy))
						if d_pt > 3.7 and d_pt < 4.8:
							if dx < 0:
								ring_a.append(Rect2(8 + dx, 8 + dy, 1, 1))
							elif dx > 0:
								ring_b.append(Rect2(8 + dx, 8 + dy, 1, 1))
				main = [Rect2(8, 8, 1, 1)]
				accent = ring_a
				acol = UITheme.CYAN
				return {"main": main, "accent": accent, "color": acol, "accent2": ring_b, "color2": UITheme.ORANGE}
			"grenade":
				# Граната: кольцо из точек-осколков вокруг жёлтого запала.
				main = [Rect2(8, 3, 1, 1), Rect2(8, 13, 1, 1), Rect2(3, 8, 1, 1), Rect2(13, 8, 1, 1), Rect2(4, 4, 1, 1), Rect2(12, 4, 1, 1), Rect2(4, 12, 1, 1), Rect2(12, 12, 1, 1)]
				accent = [Rect2(8, 8, 1, 1), Rect2(7, 7, 3, 3)]
				acol = UITheme.ORANGE
			"molotov":
				# Коктейль Молотова: пиксельная капля пламени с оранжевым ядром.
				main = [Rect2(8, 1, 1, 2), Rect2(7, 3, 3, 1), Rect2(6, 4, 5, 2), Rect2(5, 6, 7, 4), Rect2(6, 10, 5, 3), Rect2(7, 13, 3, 2), Rect2(8, 15, 1, 1)]
				accent = [Rect2(8, 7, 1, 5), Rect2(7, 9, 3, 2), Rect2(8, 5, 1, 2)]
				acol = UITheme.ORANGE
			"jammer":
				# Глушилка: две дуги сигнала, перечёркнутые наклонной чертой, и красный центр.
				main = [Rect2(3, 5, 1, 7), Rect2(1, 7, 2, 1), Rect2(1, 9, 2, 1), Rect2(13, 5, 1,7), Rect2(14, 7, 2, 1), Rect2(14, 9, 2, 1)]
				for k_j in range(0, 9):
					main.append(Rect2(4 + k_j, 4 + k_j, 1, 1))
				accent = [Rect2(8, 8, 1, 1)]
				acol = UITheme.RED
			_:
				# Запасной вариант — простое перекрестье с точкой.
				main = [Rect2(8, 2, 1, 4), Rect2(8, 11, 1, 4), Rect2(2, 8, 4, 1), Rect2(11, 8, 4, 1)]
				accent = [Rect2(8, 8, 1, 1)]
				acol = UITheme.YELLOW
		return {"main": main, "accent": accent, "color": acol}

	func _draw() -> void:
		if size.x < 10.0 or size.y < 10.0:
			return
		var c := size * 0.5
		# Масштаб прицела из настроек (0.6…1.6 от базовой клетки 2 px).
		var px: float = PX * clampf(cross_size, 0.6, 1.6)
		# Верхний левый угол сетки 17×17: клетка 8,8 попадает точно в центр экрана.
		var origin := Vector2(round(c.x / px) * px - 8.5 * px, round(c.y / px) * px - 8.5 * px)
		var pat := _style_pattern() if cross_style != 0 else _pattern()
		var main: Array = pat["main"]
		var accent: Array = pat["accent"]
		var acol: Color = pat["color"]
		# Второй акцентный цвет (например, оранжевая половина кольца у портальной пушки).
		var accent2: Array = pat.get("accent2", [])
		var acol2: Color = pat.get("color2", acol)
		var dark := Color(0, 0, 0, 0.68)
		var col := Color(1, 1, 1, 0.94)
		if cross_color > 0 and cross_color < PALETTE.size():
			col = PALETTE[cross_color]
		# Сначала тёмная обводка на клетку вокруг всех деталей, затем заливка — прицел читается на любом фоне.
		for r in main:
			draw_rect(Rect2(origin.x + (r.position.x - 1.0) * px, origin.y + (r.position.y - 1.0) * px, (r.size.x + 2.0) * px, (r.size.y + 2.0) * px), dark, true)
		for r in accent:
			draw_rect(Rect2(origin.x + (r.position.x - 1.0) * px, origin.y + (r.position.y - 1.0) * px, (r.size.x + 2.0) * px, (r.size.y + 2.0) * px), dark, true)
		for r in accent2:
			draw_rect(Rect2(origin.x + (r.position.x - 1.0) * px, origin.y + (r.position.y - 1.0) * px, (r.size.x + 2.0) * px, (r.size.y + 2.0) * px), dark, true)
		for r in main:
			draw_rect(Rect2(origin.x + r.position.x * px, origin.y + r.position.y * px, r.size.x * px, r.size.y * px), col, true)
		for r in accent:
			draw_rect(Rect2(origin.x + r.position.x * px, origin.y + r.position.y * px, r.size.x * px, r.size.y * px), acol, true)
		for r in accent2:
			draw_rect(Rect2(origin.x + r.position.x * px, origin.y + r.position.y * px, r.size.x * px, r.size.y * px), acol2, true)
		if contact:
			# Инструмент упёрся в материал (дрель/лазер/пила): в центре загорается жёлтый пиксель.
			var ctr := Vector2(round(c.x / px) * px, round(c.y / px) * px)
			draw_rect(Rect2(ctr.x - px, ctr.y - px, px * 2.0, px * 2.0), dark, true)
			draw_rect(Rect2(ctr.x - px * 0.5, ctr.y - px * 0.5, px, px), Color(1.0, 0.84, 0.35, 0.95), true)
		if flash > 0.0:
			var a := clampf(flash, 0.0, 1.0)
			var hc := UITheme.YELLOW
			if hit_kind == "c4" or hit_kind == "rpg":
				hc = UITheme.RED
			elif hit_kind != "hammer" and hit_kind != "mallet":
				hc = UITheme.CYAN
			hc.a = a
			var sd := 9.0 + (1.0 - a) * 4.0
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var p1 := c + Vector2(sx * sd, sy * sd)
					var p2 := c + Vector2(sx * (sd + 6.0), sy * (sd + 6.0))
					draw_line(p1 + Vector2(1, 1), p2 + Vector2(1, 1), Color(0, 0, 0, 0.55 * a), 3.0)
					draw_line(p1, p2, hc, 3.0)


class HudInventorySlot extends Control:
	var key := 1
	var tool_id := ""
	var selected := false
	var badge := ""
	## Масштаб слота: на телефоне слоты крупнее, чтобы удобно попадать пальцем.
	var render_scale := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(72, 72)

	func set_render_scale(s: float) -> void:
		if is_equal_approx(render_scale, s):
			return
		render_scale = s
		custom_minimum_size = Vector2(72.0, 72.0) * s
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(render_scale, render_scale))
		var sz := Vector2(72, 72)
		var bg_a := 0.25 if selected else 0.12
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, bg_a), true)
		draw_rect(Rect2(1, 1, sz.x - 2, sz.y - 2), Color(1, 1, 1, 0.96 if selected else 0.6), false, 4.0 if selected else 2.0)
		draw_rect(Rect2(6, 6, sz.x - 12, sz.y - 12), Color(1, 1, 1, 0.08), false, 1.0)
		if selected:
			draw_rect(Rect2(10, sz.y - 9, sz.x - 20, 4), UITheme.YELLOW, true)
		draw_string(UITheme.font(), Vector2(8, 21), str(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.9))
		if tool_id == "":
			draw_rect(Rect2(32, 35, 8, 2), Color(1, 1, 1, 0.2), true)
			draw_rect(Rect2(35, 32, 2, 8), Color(1, 1, 1, 0.2), true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		var a := 1.0 if selected else 0.82
		PixelIcons.draw_tool(self, tool_id, Vector2.ZERO, 1.0, a)
		if badge != "":
			draw_string(UITheme.font(), Vector2(44, 66), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.9, 0.35, 0.95))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

var _stream: StreamManager
var _player: PlayerController
var _world: GameWorld

var _viewers_label: Label
var _money_label: Label
var _hype_bar: HudBar
var _hype_label: Label
var _map_label: Label
var _progress_label: Label
var _progress_bar: HudBar
var _chat_label: RichTextLabel
var _chat_panel: Panel
var _chat_btn: Button
var _chat_pinned := false
var _chat_hide_t := 8.0
var _hints_timer := 45.0
## Сенсорный режим (Android): прячем клавиатурные подсказки/кнопки, чат-панель паркуем в верхний правый уступ.
var _touch_mode := false
var _chat_sep: ColorRect
var _chat_dot: HudBar
var _chat_style: StyleBoxFlat
var _inv_holder: VBoxContainer

# Донат-карточка (оригинальный яркий баннер с пиксельной картинкой и заданием)
var _donation_panel: PanelContainer
var _donation_card_style: StyleBoxFlat
var _donor_label: Label
var _amount_label: Label
var _donor_msg_label: Label
var _donor_pic: TextureRect
var _donor_pic_frame: PanelContainer
var _donor_pic_label: Label
var _task_label: Label
var _task_bar: HudBar
var _task_meta: Label
var _donation_anim := 1.0
var _donation_pics: Array = []
var _donation_base_top := 102.0

var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_time := 0.0
var _boost_panel: PanelContainer
var _boost_label: Label
var _health_panel: PanelContainer
var _health_bar: HudBar
var _health_label: Label
var _health_style: StyleBoxFlat
var _hurt_flash: ColorRect
var _hurt_flash_value := 0.0
var _ad_button: Button
var _slots: Array[HudInventorySlot] = []
var _tool_name_label: Label
var _hints_label: RichTextLabel
var _esc_hint: RichTextLabel
var _crosshair: HudCrosshair
var _vote_hint_top: RichTextLabel
var _bindings: Dictionary = {}
var _last_selected := -2
var _last_boost_text := ""
var _last_ad_text := ""
var _last_donation_id := -1
var _last_tool_label := ""
var _last_health_int := -1
var _last_c4_badge := ""
var _loadout: Array = []

# Активный слой: голосование чата и баннер события эфира.
var _vote_panel: PanelContainer
var _vote_title: Label
var _vote_opt_labels: Array = []
var _vote_opt_styles: Array = []
var _vote_opt_rows: Array = []
var _vote_hint: Label
var _vote_sig := ""
var _event_banner: PanelContainer
var _event_label: Label
var _event_style: StyleBoxFlat


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in DONATION_PIC_COUNT:
		var path := "res://assets/donations/pic_%02d.png" % (i + 1)
		if ResourceLoader.exists(path):
			_donation_pics.append(load(path))
		else:
			_donation_pics.append(null)
	_build()
	Events.hitmarker.connect(_on_hitmarker)
	Events.player_hurt.connect(_on_player_hurt)
	if not Pad.device_changed.is_connected(_on_pad_changed):
		Pad.device_changed.connect(_on_pad_changed)
	if not Pad.family_changed.is_connected(_on_pad_family_changed):
		Pad.family_changed.connect(_on_pad_family_changed)
	_refresh_pad_hints()


func _on_pad_changed(_using: bool) -> void:
	_refresh_pad_hints()


func _on_pad_family_changed(_fam: String) -> void:
	_refresh_pad_hints()


## Подсказки HUD: на клавиатуре — клавиши, на геймпаде — иконки кнопок текущей раскладки.
## Сенсорный режим: клавиатурные подсказки и верхние кнопки мыши убираются (их заменяют кнопки Touch),
## панель чата укорачивается, чтобы не пересекаться с правым блоком экранных кнопок.
func set_touch_mode(on: bool) -> void:
	_touch_mode = on
	if _esc_hint != null:
		_esc_hint.visible = not on
	if _ad_button != null:
		_ad_button.visible = not on
		_ad_button.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	if _chat_btn != null:
		_chat_btn.visible = not on
		_chat_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	if _chat_panel != null:
		# Сенсорный режим: чат — компактной колонкой в верхнем правом уступе (вровень с верхней панелью,
		# правее полосы прогресса), чтобы не свисать на кнопки действия и атаки.
		_chat_panel.offset_left = -362.0 if on else -392.0
		_chat_panel.offset_right = -16.0
		_chat_panel.offset_top = 14.0 if on else 104.0
		_chat_panel.offset_bottom = 286.0 if on else 510.0
	if _chat_dot != null:
		_chat_dot.position.x = 318.0 if on else 348.0
	if _chat_sep != null:
		_chat_sep.size.x = 322.0 if on else 348.0
	# Голосование — компактнее (0.7) и не перекрывает правый блок кнопок; подсказка — про касание.
	if _vote_panel != null:
		_vote_panel.pivot_offset = Vector2(285.0, 68.0)
		_vote_panel.scale = Vector2(0.7, 0.7) if on else Vector2.ONE
	# Чат на сенсоре — полупрозрачная подложка (сквозь неё видно бой), а не почти чёрная панель.
	if _chat_style != null:
		_chat_style.bg_color = Color(0.05, 0.065, 0.105, 0.56) if on else Color(0.02, 0.028, 0.052, 0.93)
		_chat_style.border_color = Color(0.6, 0.76, 1.0, 0.34) if on else Color(0.55, 0.72, 1.0, 0.26)
		_chat_style.shadow_color = Color(0.0, 0.0, 0.0, 0.30) if on else Color(0.0, 0.0, 0.0, 0.5)
		_chat_style.shadow_size = 8 if on else 10
	# Слоты инструментов на телефоне крупнее (1.2× = 86×86), ряд шире и чуть выше.
	var slot_k := 1.2 if on else 1.0
	for s in _slots:
		(s as HudInventorySlot).set_render_scale(slot_k)
	if _inv_holder != null:
		_inv_holder.offset_left = -300.0 if on else -245.0
		_inv_holder.offset_right = 300.0 if on else 245.0
		_inv_holder.offset_top = -142.0 if on else -116.0
	if _tool_name_label != null:
		_tool_name_label.custom_minimum_size = Vector2(600.0 if on else 480.0, 0.0)
	_apply_vote_hint()
	if _hints_label != null and on:
		_hints_label.visible = false
	# Здоровье и буст — в левый верхний угол под панель эфира, чтобы их не закрывал джойстик снизу слева.
	if _health_panel != null:
		_health_panel.anchor_top = 0.0 if on else 1.0
		_health_panel.anchor_bottom = 0.0 if on else 1.0
		_health_panel.offset_top = 88.0 if on else -158.0
		_health_panel.offset_bottom = 134.0 if on else -112.0
	if _boost_panel != null:
		_boost_panel.anchor_top = 0.0 if on else 1.0
		_boost_panel.anchor_bottom = 0.0 if on else 1.0
		_boost_panel.offset_top = 140.0 if on else -208.0
		_boost_panel.offset_bottom = 184.0 if on else -164.0


func _refresh_pad_hints() -> void:
	if _hints_label != null:
		PadHint.apply(_hints_label, _hints_text(_bindings), _hints_pad_text())
	if _esc_hint != null:
		PadHint.apply(_esc_hint, "ESC", "{start}")
	if _vote_hint_top != null:
		PadHint.apply(_vote_hint_top,
			Loc.t("%s / %s — ТВОЙ ГОЛОС") % [InputSetup.label_for("vote_1", _bindings), InputSetup.label_for("vote_2", _bindings)],
			"{dpad_left} / {dpad_right} — ТВОЙ ГОЛОС")
	if _ad_button != null:
		_refresh_ad_button()
	_refresh_chat_button()


func _hints_pad_text() -> String:
	return "{ls} — идти · {l3} — бег · {a} — прыжок / джетпак · {dpad_up} — чат\n{rt} — действие · {lt} — C-4 · {lb}/{rb} — инструмент · {dpad_left}/{dpad_right} — голос · {start} — пауза"


func _refresh_ad_button() -> void:
	if _ad_button == null:
		return
	if Pad.using_gamepad:
		_ad_button.text = Loc.t("РЕКЛАМА +$%d") % Monetization.REWARD_AD_BONUS
		_ad_button.icon = Pad.glyph_tex("dpad_down")
		_ad_button.expand_icon = true
		_ad_button.add_theme_constant_override("icon_max_width", 20)
	else:
		_ad_button.text = Loc.t("РЕКЛАМА [%s] +$%d") % [InputSetup.label_for("ad", _bindings), Monetization.REWARD_AD_BONUS]
		_ad_button.icon = null
	_last_ad_text = _ad_button.text


func set_stream(stream: StreamManager) -> void:
	_stream = stream
	if _stream == null:
		return
	if not _stream.chat_updated.is_connected(_on_chat_updated):
		_stream.chat_updated.connect(_on_chat_updated)
		_stream.donation_result.connect(_on_donation_result)
		_stream.toast_requested.connect(_on_toast_requested)


## Задаёт активный набор инструментов (до 6 слотов) — вызывается при старте раунда/смене стримера.
func set_loadout(tools: Array) -> void:
	_loadout = tools.duplicate()
	_last_selected = -2
	_last_tool_label = ""
	_last_c4_badge = "__"
	for i in _slots.size():
		var slot := _slots[i]
		if i < _loadout.size():
			slot.visible = true
			slot.tool_id = str(_loadout[i])
			slot.badge = ""
			slot.key = i + 1
		else:
			slot.visible = false
			slot.tool_id = ""
		slot.selected = false
		slot.queue_redraw()
	if _hints_label != null:
		PadHint.apply(_hints_label, _hints_text(_bindings), _hints_pad_text())


func bind(player: PlayerController, world: GameWorld) -> void:
	_player = player
	_world = world
	_last_selected = -2
	_last_boost_text = ""
	_last_donation_id = -1
	_last_tool_label = ""
	_last_health_int = -1
	_last_c4_badge = "__"
	_toast_time = 0.0
	_hurt_flash_value = 0.0
	_donation_anim = 1.0
	_chat_pinned = false
	_chat_hide_t = 9.0
	_hints_timer = 0.0
	if _chat_panel != null:
		_chat_panel.visible = true
	if _hints_label != null:
		_hints_label.visible = false
		_hints_label.modulate.a = 1.0
	if _toast_panel != null:
		_toast_panel.visible = false
	if _donation_panel != null:
		_donation_panel.visible = false
	_refresh_chat_button()
	if _stream != null:
		_on_chat_updated()


func unbind() -> void:
	_player = null
	_world = null


# ====================================================================== ПОСТРОЕНИЕ

func _build() -> void:
	_hurt_flash = ColorRect.new()
	_hurt_flash.color = Color(0.9, 0.04, 0.04, 0.0)
	_hurt_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hurt_flash)
	_hurt_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_stream_panel()
	_build_progress_panel()
	_build_chat_panel()
	_build_donation_and_toast()
	_build_inventory()
	_build_vote_panel()
	_build_event_banner()
	_build_boost_and_hints()
	_build_health()
	_build_top_right()
	_crosshair = HudCrosshair.new()
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_stream_panel() -> void:
	var p := PanelContainer.new()
	p.position = Vector2(20, 16)
	p.custom_minimum_size = Vector2(322, 0)
	p.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.PANEL, Color(1, 1, 1, 0.15), 2, 14, 10))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	v.add_child(row1)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UITheme.style(UITheme.PINK, Color(0, 0, 0, 0), 0, 0, 0, 8, 4, 8, 4))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_child(UITheme.label("LIVE", 10, Color.WHITE))
	row1.add_child(chip)
	_viewers_label = UITheme.label("0", 16, UITheme.WHITE, 0)
	_viewers_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_viewers_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row1.add_child(_viewers_label)
	_money_label = UITheme.label("$0", 16, UITheme.YELLOW, 0)
	_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_money_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row1.add_child(_money_label)
	_hype_bar = HudBar.new()
	_hype_bar.custom_minimum_size = Vector2(150, 10)
	_hype_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hype_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hype_bar.fill_color = UITheme.PINK
	v.add_child(_hype_bar)
	_hype_label = UITheme.label("18%", 8, UITheme.WHITE, 0)
	_hype_label.visible = false
	v.add_child(_hype_label)


func _build_progress_panel() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.PANEL, Color(1, 1, 1, 0.15), 2, 14, 10))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.0
	p.anchor_bottom = 0.0
	p.offset_left = -270.0
	p.offset_right = 270.0
	p.offset_top = 14.0
	p.offset_bottom = 86.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_map_label = UITheme.label("ДВА ЭТАЖА", 9, UITheme.CYAN, 0)
	_map_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_map_label)
	_progress_label = UITheme.label("0%", 10, UITheme.YELLOW, 0)
	row.add_child(_progress_label)
	_progress_bar = HudBar.new()
	_progress_bar.custom_minimum_size = Vector2(490, 14)
	_progress_bar.fill_color = UITheme.YELLOW
	_progress_bar.segments = 20
	v.add_child(_progress_bar)


func _build_chat_panel() -> void:
	# Чат стрима: тёмная почти непрозрачная панель с тенью, крупный (16 px) шрифт и светлый текст —
	# сообщения хорошо читаются даже поверх яркой сцены (дождь, окна, взрывы). Панель автоматически
	# прячется, если несколько секунд нет сообщений; H или кнопка «ЧАТ» фиксируют/скрывают её вручную.
	var p := Panel.new()
	_chat_panel = p
	var chat_bg := UITheme.style(Color(0.02, 0.028, 0.052, 0.93), Color(0.55, 0.72, 1.0, 0.26), 1, 0, 0, 12, 10, 12, 10, 3)
	chat_bg.shadow_color = Color(0, 0, 0, 0.5)
	chat_bg.shadow_size = 10
	chat_bg.shadow_offset = Vector2(0, 3)
	_chat_style = chat_bg
	p.add_theme_stylebox_override("panel", chat_bg)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.anchor_top = 0.0
	p.anchor_bottom = 0.0
	p.offset_left = -392.0
	p.offset_right = -16.0
	p.offset_top = 104.0
	p.offset_bottom = 510.0
	var title := UITheme.label("ЧАТ", 10, UITheme.PINK, 0)
	title.position = Vector2(14, 10)
	p.add_child(title)
	var live_dot := HudBar.new()
	live_dot.position = Vector2(348, 16)
	live_dot.size = Vector2(8, 8)
	live_dot.value = 1.0
	live_dot.fill_color = UITheme.PINK
	live_dot.border_color = Color(0, 0, 0, 0)
	live_dot.segments = 0
	p.add_child(live_dot)
	_chat_dot = live_dot
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.position = Vector2(14, 38)
	sep.size = Vector2(348, 1)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(sep)
	_chat_sep = sep
	_chat_label = RichTextLabel.new()
	_chat_label.bbcode_enabled = true
	_chat_label.scroll_active = false
	_chat_label.scroll_following = true
	_chat_label.selection_enabled = false
	_chat_label.context_menu_enabled = false
	_chat_label.fit_content = false
	_chat_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_label.add_theme_font_override("normal_font", UITheme.body_font())
	_chat_label.add_theme_font_size_override("normal_font_size", UITheme.fs(10))
	_chat_label.add_theme_font_override("bold_font", UITheme.body_font())
	_chat_label.add_theme_font_size_override("bold_font_size", UITheme.fs(10))
	_chat_label.add_theme_color_override("default_color", Color("#e9efff"))
	_chat_label.add_theme_constant_override("line_separation", 6)
	_chat_label.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_chat_label.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	p.add_child(_chat_label)
	_chat_label.anchor_left = 0.0
	_chat_label.anchor_top = 0.0
	_chat_label.anchor_right = 1.0
	_chat_label.anchor_bottom = 1.0
	_chat_label.offset_left = 12.0
	_chat_label.offset_top = 46.0
	_chat_label.offset_right = -10.0
	_chat_label.offset_bottom = -10.0


# --- Донат-карточка: яркая градиентная карточка, рамка, пиксельная картинка,
#     сумма-пилюля, сообщение донатера, задание с прогрессом. Появляется с «выпрыгиванием».
func _build_donation_and_toast() -> void:
	_donation_panel = PanelContainer.new()
	_donation_card_style = UITheme.style(Color(0.33, 0.11, 0.62, 0.97), Color(1.0, 0.38, 0.8, 1.0), 4, 22, 16, 16, 14, 16, 14)
	_donation_card_style.shadow_color = Color(0.45, 0.12, 0.75, 0.55)
	_donation_card_style.shadow_size = 18
	_donation_card_style.shadow_offset = Vector2(0, 6)
	_donation_panel.add_theme_stylebox_override("panel", _donation_card_style)
	_donation_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_donation_panel.visible = false
	add_child(_donation_panel)
	_donation_panel.anchor_left = 0.5
	_donation_panel.anchor_right = 0.5
	_donation_panel.anchor_top = 0.0
	_donation_panel.anchor_bottom = 0.0
	_donation_panel.offset_left = -350.0
	_donation_panel.offset_right = 290.0
	_donation_panel.offset_top = _donation_base_top
	_donation_panel.offset_bottom = _donation_base_top

	var outer := HBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	_donation_panel.add_child(outer)

	# Левая колонка: пиксельная картинка-мем в яркой рамке + подпись.
	var pic_col := VBoxContainer.new()
	pic_col.add_theme_constant_override("separation", 5)
	pic_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	outer.add_child(pic_col)
	_donor_pic_frame = PanelContainer.new()
	_donor_pic_frame.add_theme_stylebox_override("panel", UITheme.style(Color(0.09, 0.04, 0.18, 1.0), Color(1.0, 0.84, 0.3, 1.0), 3, 16, 8, 10, 8, 10, 8))
	_donor_pic_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic_col.add_child(_donor_pic_frame)
	_donor_pic = TextureRect.new()
	_donor_pic.custom_minimum_size = Vector2(130, 130)
	_donor_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_donor_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_donor_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_donor_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_donor_pic_frame.add_child(_donor_pic)
	_donor_pic_label = UITheme.label("", 7, Color(1.0, 0.86, 0.36), 3)
	_donor_pic_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_donor_pic_label.custom_minimum_size = Vector2(146, 0)
	_donor_pic_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pic_col.add_child(_donor_pic_label)

	# Правая колонка: плашка VIBESTREAM + сумма, донатер, сообщение, задание.
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var alert_chip := PanelContainer.new()
	alert_chip.add_theme_stylebox_override("panel", UITheme.style(Color(1.0, 0.3, 0.68, 1.0), Color(0, 0, 0, 0), 0, 0, 0, 10, 5, 10, 5))
	alert_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	alert_chip.add_child(UITheme.label("VIBESTREAM · ДОНАТ", 8, Color.WHITE, 0))
	row.add_child(alert_chip)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var amount_box := PanelContainer.new()
	amount_box.add_theme_stylebox_override("panel", UITheme.style(Color(0.15, 0.86, 0.44, 1.0), Color(1, 1, 1, 0.75), 2, 14, 6, 14, 6))
	amount_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_amount_label = UITheme.label("+$500", 18, Color(0.03, 0.12, 0.06), 0)
	amount_box.add_child(_amount_label)
	row.add_child(amount_box)

	_donor_label = UITheme.label("ДОНАТ ОТ ЗРИТЕЛЯ", 12, Color(1.0, 0.86, 0.3), 3)
	_donor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_donor_label.custom_minimum_size = Vector2(430, 0)
	v.add_child(_donor_label)

	var msg_box := PanelContainer.new()
	msg_box.add_theme_stylebox_override("panel", UITheme.style(Color(0.2, 0.06, 0.4, 0.9), Color(1, 1, 1, 0.14), 2, 12, 8, 12, 6))
	msg_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(msg_box)
	_donor_msg_label = UITheme.label("", 11, Color(0.98, 0.97, 0.94), 0)
	_donor_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_donor_msg_label.custom_minimum_size = Vector2(400, 0)
	msg_box.add_child(_donor_msg_label)

	_task_label = UITheme.label("ЗАДАНИЕ", 9, Color(1, 1, 1), 3)
	_task_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_task_label.custom_minimum_size = Vector2(430, 0)
	v.add_child(_task_label)
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 10)
	v.add_child(row3)
	_task_bar = HudBar.new()
	_task_bar.custom_minimum_size = Vector2(280, 14)
	_task_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_task_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_task_bar.fill_color = Color(1.0, 0.86, 0.3)
	row3.add_child(_task_bar)
	_task_meta = UITheme.label("0/10 · 10.0с", 9, Color.WHITE, 3)
	row3.add_child(_task_meta)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.06, 0.1, 0.94), Color(1, 1, 1, 0.35), 2))
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	add_child(_toast_panel)
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -300.0
	_toast_panel.offset_right = 300.0
	_toast_panel.offset_top = 320.0
	_toast_panel.offset_bottom = 364.0
	_toast_label = UITheme.label("", 11, UITheme.GREEN, 3)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)


func _build_inventory() -> void:
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 6)
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_inv_holder = holder
	holder.anchor_left = 0.5
	holder.anchor_right = 0.5
	holder.anchor_top = 1.0
	holder.anchor_bottom = 1.0
	holder.offset_left = -245.0
	holder.offset_right = 245.0
	holder.offset_top = -116.0
	holder.offset_bottom = -14.0
	_tool_name_label = UITheme.label("КУВАЛДА", 9, UITheme.WHITE, 4)
	_tool_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tool_name_label.custom_minimum_size = Vector2(480, 0)
	holder.add_child(_tool_name_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(row)
	for i in 6:
		var slot := HudInventorySlot.new()
		slot.key = i + 1
		slot.tool_id = ""
		slot.visible = i < 4
		row.add_child(slot)
		_slots.append(slot)


func _build_vote_panel() -> void:
	_vote_panel = PanelContainer.new()
	_vote_panel.name = "VotePanel"
	_vote_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.035, 0.05, 0.09, 0.94), Color(0.43, 0.9, 1.0, 0.95), 3, 14, 10))
	_vote_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vote_panel.visible = false
	add_child(_vote_panel)
	_vote_panel.anchor_left = 0.5
	_vote_panel.anchor_right = 0.5
	_vote_panel.anchor_top = 0.0
	_vote_panel.anchor_bottom = 0.0
	_vote_panel.offset_left = -285.0
	_vote_panel.offset_right = 285.0
	_vote_panel.offset_top = 96.0
	_vote_panel.offset_bottom = 232.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_vote_panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	_vote_title = UITheme.label("ГОЛОСОВАНИЕ ЧАТА", 10, UITheme.CYAN, 4)
	_vote_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_vote_title)
	var hint_top := PadHint.make_rich(8, Color(1.0, 0.86, 0.32), 3, "right")
	hint_top.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint_top.custom_minimum_size = Vector2(210, 0)
	hint_top.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(hint_top)
	_vote_hint_top = hint_top
	PadHint.apply(_vote_hint_top,
		Loc.t("%s / %s — ТВОЙ ГОЛОС") % [InputSetup.label_for("vote_1", _bindings), InputSetup.label_for("vote_2", _bindings)],
		"{dpad_left} / {dpad_right} — ТВОЙ ГОЛОС")
	for i in 2:
		var row := PanelContainer.new()
		var sb := UITheme.style(Color(0.08, 0.1, 0.17, 0.95), Color(1, 1, 1, 0.2), 2, 0, 0, 12, 7, 12, 7)
		row.add_theme_stylebox_override("panel", sb)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(row)
		var lbl := UITheme.label("", 10, UITheme.WHITE, 3)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		_vote_opt_rows.append(row)
		_vote_opt_styles.append(sb)
		_vote_opt_labels.append(lbl)
	_vote_hint = UITheme.label("", 7, Color(0.78, 0.84, 0.94), 2)
	v.add_child(_vote_hint)


func _build_event_banner() -> void:
	_event_banner = PanelContainer.new()
	_event_banner.name = "EventBanner"
	_event_style = UITheme.style(Color(0.13, 0.06, 0.03, 0.94), Color(1.0, 0.6, 0.3, 0.95), 3, 0, 0, 16, 8, 16, 8)
	_event_banner.add_theme_stylebox_override("panel", _event_style)
	_event_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_banner.visible = false
	add_child(_event_banner)
	_event_banner.anchor_left = 0.5
	_event_banner.anchor_right = 0.5
	_event_banner.anchor_top = 0.0
	_event_banner.anchor_bottom = 0.0
	_event_banner.offset_left = -300.0
	_event_banner.offset_right = 300.0
	_event_banner.offset_top = 242.0
	_event_banner.offset_bottom = 280.0
	_event_label = UITheme.label("", 11, Color(1.0, 0.9, 0.72), 3)
	_event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_event_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_event_banner.add_child(_event_label)


func _build_health() -> void:
	_health_panel = PanelContainer.new()
	_health_style = UITheme.panel_style(Color(0.05, 0.06, 0.09, 0.86), Color(0.35, 0.86, 0.5), 2, 10, 6)
	_health_panel.add_theme_stylebox_override("panel", _health_style)
	_health_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_health_panel)
	_health_panel.anchor_left = 0.0
	_health_panel.anchor_right = 0.0
	_health_panel.anchor_top = 1.0
	_health_panel.anchor_bottom = 1.0
	_health_panel.offset_left = 20.0
	_health_panel.offset_right = 258.0
	_health_panel.offset_top = -158.0
	_health_panel.offset_bottom = -112.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_health_panel.add_child(row)
	var hl := UITheme.label("HP", 9, Color(0.75, 0.95, 0.8), 3)
	hl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hl)
	_health_bar = HudBar.new()
	_health_bar.custom_minimum_size = Vector2(140, 14)
	_health_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_health_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_health_bar.fill_color = Color(0.3, 0.86, 0.48)
	_health_bar.value = 1.0
	_health_bar.segments = 10
	row.add_child(_health_bar)
	_health_label = UITheme.label("100", 10, UITheme.WHITE, 3)
	_health_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_health_label.custom_minimum_size = Vector2(42, 0)
	_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_health_label)


func _build_boost_and_hints() -> void:
	_boost_panel = PanelContainer.new()
	_boost_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.04, 0.07, 0.11, 0.82), UITheme.YELLOW, 2, 10, 6))
	_boost_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boost_panel.visible = false
	add_child(_boost_panel)
	_boost_panel.anchor_left = 0.0
	_boost_panel.anchor_right = 0.0
	_boost_panel.anchor_top = 1.0
	_boost_panel.anchor_bottom = 1.0
	_boost_panel.offset_left = 20.0
	_boost_panel.offset_right = 452.0
	_boost_panel.offset_top = -208.0
	_boost_panel.offset_bottom = -164.0
	_boost_label = UITheme.label("", 8, UITheme.YELLOW, 0)
	_boost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boost_panel.add_child(_boost_label)

	_hints_label = PadHint.make_rich(8, Color(0.9, 0.92, 0.96, 0.86), 2)
	add_child(_hints_label)
	_hints_label.visible = false
	_hints_label.anchor_left = 0.0
	_hints_label.anchor_right = 0.0
	_hints_label.anchor_top = 1.0
	_hints_label.anchor_bottom = 1.0
	_hints_label.offset_left = 20.0
	_hints_label.offset_top = -118.0
	_hints_label.offset_right = 690.0
	_hints_label.offset_bottom = -12.0
	PadHint.apply(_hints_label, _hints_text(_bindings), _hints_pad_text())


func _build_top_right() -> void:
	_ad_button = UITheme.make_button("РЕКЛАМА [%s] +$%d" % [InputSetup.label_for("ad"), Monetization.REWARD_AD_BONUS], 9, UITheme.YELLOW, 12, 9)
	_ad_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_ad_button.pressed.connect(func() -> void: ad_requested.emit())
	add_child(_ad_button)
	_ad_button.anchor_left = 1.0
	_ad_button.anchor_right = 1.0
	_ad_button.anchor_top = 0.0
	_ad_button.anchor_bottom = 0.0
	_ad_button.offset_left = -288.0
	_ad_button.offset_right = -18.0
	_ad_button.offset_top = 14.0
	_ad_button.offset_bottom = 52.0
	_esc_hint = PadHint.make_rich(8, Color(0.85, 0.88, 0.93, 0.85), 0, "right")
	add_child(_esc_hint)
	_esc_hint.anchor_left = 1.0
	_esc_hint.anchor_right = 1.0
	_esc_hint.anchor_top = 0.0
	_esc_hint.anchor_bottom = 0.0
	_esc_hint.offset_left = -210.0
	_esc_hint.offset_right = -22.0
	_esc_hint.offset_top = 62.0
	_esc_hint.offset_bottom = 96.0
	PadHint.apply(_esc_hint, "ESC", "{start}")
	_chat_btn = UITheme.make_button("ЧАТ [%s]" % InputSetup.label_for("chat"), 8, Color(0.35, 0.4, 0.5), 10, 5)
	_chat_btn.name = "ChatToggleButton"
	_chat_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_chat_btn.pressed.connect(toggle_chat)
	add_child(_chat_btn)
	_chat_btn.anchor_left = 1.0
	_chat_btn.anchor_right = 1.0
	_chat_btn.anchor_top = 0.0
	_chat_btn.anchor_bottom = 0.0
	_chat_btn.offset_left = -108.0
	_chat_btn.offset_right = -18.0
	_chat_btn.offset_top = 62.0
	_chat_btn.offset_bottom = 92.0


## Ручное управление чатом (клавиша H или кнопка): закрепить или свернуть панель.
func toggle_chat() -> void:
	if _chat_panel == null:
		return
	if _chat_pinned:
		_chat_pinned = false
		_chat_panel.visible = false
	else:
		_chat_pinned = true
		_chat_panel.visible = true
		_chat_hide_t = 0.0
	_refresh_chat_button()


func _refresh_chat_button() -> void:
	if _chat_btn == null:
		return
	if Pad.using_gamepad:
		_chat_btn.text = "ЧАТ ✓" if _chat_pinned else "ЧАТ"
		_chat_btn.icon = Pad.glyph_tex("dpad_up")
		_chat_btn.expand_icon = true
		_chat_btn.add_theme_constant_override("icon_max_width", 18)
	elif _chat_pinned:
		_chat_btn.text = "ЧАТ ✓"
		_chat_btn.icon = null
	else:
		_chat_btn.text = "ЧАТ [%s]" % InputSetup.label_for("chat", _bindings)
		_chat_btn.icon = null


## Текст подсказок управления собирается из текущих биндов InputMap.
func _hints_text(bnd: Dictionary = {}) -> String:
	if bnd.is_empty():
		bnd = _bindings
	var k := func(action: String) -> String:
		return InputSetup.label_for(action, bnd)
	return "%s %s %s %s — идти · %s — бег · %s — прыжок / джетпак · %s — чат\n%s — действие · %s — C-4 · 1–6 — инструмент · %s / %s — голос в опросе" % [
		k.call("move_forward"), k.call("move_left"), k.call("move_back"), k.call("move_right"),
		k.call("sprint"), k.call("jump"), k.call("chat"),
		k.call("primary"), k.call("secondary"), k.call("vote_1"), k.call("vote_2")]


## Обновляет подписи клавиш после переназначения (вызывается из main.gd).
func refresh_bind_hints(bnd: Dictionary) -> void:
	_bindings = bnd
	if _hints_label != null:
		PadHint.apply(_hints_label, _hints_text(bnd), _hints_pad_text())
	if _ad_button != null:
		_refresh_ad_button()
	_apply_vote_hint()
	_refresh_chat_button()


func _donation_k() -> float:
	return 0.68 if _touch_mode else 1.0


func _apply_vote_hint() -> void:
	if _vote_hint_top == null:
		return
	if _touch_mode:
		PadHint.apply(_vote_hint_top, "ТАП — ТВОЙ ГОЛОС", "ТАП — ТВОЙ ГОЛОС")
	else:
		PadHint.apply(_vote_hint_top,
			Loc.t("%s / %s — ТВОЙ ГОЛОС") % [InputSetup.label_for("vote_1", _bindings), InputSetup.label_for("vote_2", _bindings)],
			"{dpad_left} / {dpad_right} — ТВОЙ ГОЛОС")


## Применяет настройки прицела (форма, цвет, размер).
func apply_crosshair_settings(style: int, color_idx: int, size_mult: float) -> void:
	if _crosshair == null:
		return
	_crosshair.cross_style = clampi(style, 0, 2)
	_crosshair.cross_color = clampi(color_idx, 0, HudCrosshair.PALETTE.size() - 1)
	_crosshair.cross_size = clampf(size_mult, 0.6, 1.6)
	_crosshair.queue_redraw()


func toggle_hints() -> void:
	if _hints_label == null:
		return
	_hints_timer = 0.0
	_hints_label.visible = not _hints_label.visible
	_hints_label.modulate.a = 1.0


# ====================================================================== ОБНОВЛЕНИЕ

func _process(delta: float) -> void:
	if _hurt_flash != null:
		if _hurt_flash_value > 0.0:
			_hurt_flash_value = maxf(0.0, _hurt_flash_value - delta * 1.6)
			_hurt_flash.color = Color(0.9, 0.04, 0.04, _hurt_flash_value * 0.55)
		elif _hurt_flash.color.a > 0.0:
			_hurt_flash.color = Color(0.9, 0.04, 0.04, 0.0)
	# Чат: автоскрытие через 8 секунд без сообщений (если не закреплён кнопкой/H), подсказки — через 45 секунд.
	if _chat_panel != null:
		if _chat_panel.visible and not _chat_pinned:
			_chat_hide_t -= delta
			if _chat_hide_t <= 0.0 and _stream != null and _stream.active:
				_chat_panel.visible = false
				_refresh_chat_button()
	if _hints_label != null and _hints_label.visible and _hints_timer > 0.0:
		_hints_timer -= delta
		if _hints_timer <= 3.0:
			_hints_label.modulate.a = clampf(_hints_timer / 3.0, 0.0, 1.0)
		if _hints_timer <= 0.0:
			_hints_label.visible = false
	if _crosshair != null:
		# В машине вид от третьего лица и инструменты недоступны — прицел-перекрестие скрыт.
		if _player != null:
			_crosshair.visible = _player.vehicle == null
		if _crosshair.flash > 0.0:
			_crosshair.flash = maxf(0.0, _crosshair.flash - delta * 5.5)
			_crosshair.queue_redraw()
		if _player != null and is_instance_valid(_player) and _player.tool_view != null:
			var tv := _player.tool_view
			var c: bool = (tv._state == "drilling" or tv._state == "lasering") and tv._contact
			if c != _crosshair.contact:
				_crosshair.contact = c
				_crosshair.queue_redraw()
	if _stream == null or _player == null or _world == null or not visible:
		return
	if not is_instance_valid(_player) or not is_instance_valid(_world) or _world.target_voxel() == null:
		return

	_viewers_label.text = _stream.format_thousands(int(round(_stream.viewers)))
	_money_label.text = "$" + _stream.format_money(_stream.money)
	_hype_bar.set_value(_stream.hype / 100.0)
	_hype_label.text = "%d%%" % int(round(_stream.hype))
	_update_vote_and_event_ui()

	var tv: VoxelWorld = _world.target_voxel()
	var prog: float = tv.get_progress()
	_progress_bar.set_value(prog)
	var pct := mini(100, int(round(prog * 100.0)))
	if pct == 0 and tv.destroyed_house > 0:
		pct = 1
	_progress_label.text = "%d%%" % pct
	_map_label.text = str(_world.data.get("name", ""))

	# Здоровье
	var hp := clampf(_player.health, 0.0, _player.max_health)
	var hk := hp / maxf(1.0, _player.max_health)
	_health_bar.set_value(hk)
	var hcol := Color(0.3, 0.86, 0.48)
	if hk <= 0.3:
		hcol = Color(0.95, 0.25, 0.25)
	elif hk <= 0.6:
		hcol = Color(1.0, 0.78, 0.25)
	if _health_bar.fill_color != hcol:
		_health_bar.fill_color = hcol
		_health_bar.queue_redraw()
		_health_style.border_color = hcol
		_health_style.bg_color = Color(0.16, 0.04, 0.05, 0.9) if hk <= 0.3 else Color(0.05, 0.06, 0.09, 0.86)
	var hp_int := int(ceil(hp))
	if hp_int != _last_health_int:
		_last_health_int = hp_int
		_health_label.text = str(hp_int)
		_health_label.add_theme_color_override("font_color", hcol.lightened(0.2))

	# Донат-карточка.
	if not _stream.active_donation.is_empty():
		var d: Dictionary = _stream.active_donation
		_donation_panel.visible = true
		var did := int(d.get("id", 0))
		if did != _last_donation_id:
			_last_donation_id = did
			_donation_anim = 0.0
			_donor_label.text = "ДОНАТ ОТ " + str(d.get("donor", "ЗРИТЕЛЯ")).to_upper()
			_amount_label.text = "+$" + _stream.format_money(int(d.get("amount", 0)))
			_donor_msg_label.text = "«%s»" % str(d.get("message", ""))
			var pid := int(d.get("pic_id", 1))
			_donor_pic.texture = _donation_pics[(pid - 1 + _donation_pics.size()) % _donation_pics.size()]
			_donor_pic_label.text = str(d.get("pic_name", ""))
			var hint_tool := str(d.get("hint", ""))
			_task_label.text = "ЗАДАНИЕ: " + str(d.get("title", "")).to_upper()
			if hint_tool != "":
				_task_label.text += "   ·   " + hint_tool
			Sfx.play("story_pop", -8.0, 1.1, 0.05, 0.02)
		var target := maxi(1, int(d.get("target", 1)))
		var prog_task := clampi(int(d.get("progress", 0)), 0, target)
		_task_bar.set_value(float(prog_task) / float(target))
		var tl := maxf(0.0, float(d.get("time_left", 0.0)))
		_task_meta.text = "%d/%d · %.1fс" % [prog_task, target, tl]
		var urgent := tl < 3.2
		var fc := UITheme.RED if urgent else Color(1.0, 0.86, 0.3)
		if _task_bar.fill_color != fc:
			_task_bar.fill_color = fc
			_task_bar.queue_redraw()
		_task_meta.add_theme_color_override("font_color", UITheme.RED if urgent else UITheme.WHITE)
		# Анимация появления: «выпрыгивает» сверху с лёгким перелётом и покачиванием.
		# На сенсорном экране карточка компактнее (0.68), чтобы не закрывать обзор и правые кнопки.
		if _donation_panel.size.x > 10.0:
			_donation_panel.pivot_offset = _donation_panel.size * 0.5
		if _donation_anim < 1.0:
			_donation_anim = minf(1.0, _donation_anim + delta * 3.2)
			var k := _donation_anim
			var e := 1.0 - pow(1.0 - k, 3.0)
			var over := sin(k * PI) * 0.035
			var slide := (1.0 - e) * 90.0
			_donation_panel.offset_top = _donation_base_top - slide
			_donation_panel.offset_bottom = _donation_base_top - slide
			_donation_panel.modulate.a = clampf(k * 2.4, 0.0, 1.0)
			_donation_panel.scale = Vector2.ONE * ((lerpf(0.84, 1.0, e) + over) * _donation_k())
		else:
			_donation_panel.offset_top = _donation_base_top
			_donation_panel.offset_bottom = _donation_base_top
			_donation_panel.modulate.a = 1.0
			_donation_panel.scale = Vector2.ONE * _donation_k()
			_donation_panel.rotation = sin(Time.get_ticks_msec() * 0.004) * 0.004
	else:
		_donation_panel.visible = false
		_last_donation_id = -1

	# Тост
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast_panel.visible = _toast_time > 0.0
		if _toast_time <= 0.0:
			_toast_panel.visible = false

	# Реклама
	var ad_text := ""
	var ad_key := InputSetup.label_for("ad", _bindings)
	if Monetization.can_watch_ad():
		if Pad.using_gamepad:
			ad_text = Loc.t("РЕКЛАМА +$%d") % Monetization.REWARD_AD_BONUS
		else:
			ad_text = Loc.t("РЕКЛАМА [%s] +$%d") % [ad_key, Monetization.REWARD_AD_BONUS]
		_ad_button.disabled = false
	else:
		if Pad.using_gamepad:
			ad_text = Loc.t("РЕКЛАМА %dс") % ceili(Monetization.ad_cooldown_left)
		else:
			ad_text = Loc.t("РЕКЛАМА [%s] %dс") % [ad_key, ceili(Monetization.ad_cooldown_left)]
		_ad_button.disabled = true
	if ad_text != _last_ad_text:
		_last_ad_text = ad_text
		_ad_button.text = ad_text
		if Pad.using_gamepad:
			_ad_button.icon = Pad.glyph_tex("dpad_down")
			_ad_button.expand_icon = true
			_ad_button.add_theme_constant_override("icon_max_width", 20)
		else:
			_ad_button.icon = null

	# Инвентарь
	var tv2 := _player.tool_view
	var sel: int = tv2.get_target_slot()
	if sel != _last_selected:
		_last_selected = sel
		for i in _slots.size():
			_slots[i].selected = i == sel and i < _loadout.size()
			_slots[i].queue_redraw()
	var c4n: int = _world.get_c4_count()
	var c4_badge := str(c4n) if c4n > 0 else ""
	if c4_badge != _last_c4_badge:
		_last_c4_badge = c4_badge
		for i in _slots.size():
			if _slots[i].tool_id == "c4":
				_slots[i].badge = c4_badge
				_slots[i].queue_redraw()
	var tool_id := ""
	if sel >= 0 and sel < tv2.tools.size():
		tool_id = str(tv2.tools[sel])
	# Пиксельный прицел под выбранный инструмент; у дрели/пилы/термореза/C-4/лазера — лёгкая анимация.
	if _crosshair != null:
		if tool_id != _crosshair.tool:
			_crosshair.tool = tool_id
			_crosshair.queue_redraw()
		if _crosshair.is_animated():
			_crosshair.anim += delta
			_crosshair.queue_redraw()
	var tool_label := _tool_label_for(tool_id, c4n)
	if Pad.using_gamepad:
		# На геймпаде подсказка инструмента — про RT / LT / A вместо ЛКМ / ПКМ / SPACE.
		tool_label = tool_label.replace("ЛКМ", "RT").replace("ПКМ", "LT").replace("SPACE", "A")
	if tool_id == "jammer" and _player.has_method("jammer_cooldown_left"):
		var cd_left: float = _player.jammer_cooldown_left()
		if cd_left > 0.0:
			tool_label += " · КД %dс" % int(ceil(cd_left))
	if _touch_mode:
		# На сенсорном экране вместо «ЛКМ/ПКМ/SPACE» — только название инструмента (управление на кнопках).
		var cut := tool_label.find(" · ")
		if cut > 0:
			tool_label = tool_label.substr(0, cut)
	if _player._crouch_t > 0.5:
		tool_label = "ПРИСЕД · " + tool_label
	if tool_label != _last_tool_label:
		_last_tool_label = tool_label
		_tool_name_label.text = tool_label

	# Буст
	var btxt: String = _player.get_boost_status()
	if btxt != _last_boost_text:
		_last_boost_text = btxt
		_boost_label.text = "БУСТ: " + btxt if btxt != "" else ""
		if btxt.find("ЛУЖА") >= 0:
			_boost_label.add_theme_color_override("font_color", UITheme.CYAN)
			_boost_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.04, 0.07, 0.11, 0.82), UITheme.CYAN, 2, 10, 6))
		elif btxt.find("ЛЁД") >= 0:
			_boost_label.add_theme_color_override("font_color", Color(0.78, 0.94, 1.0))
			_boost_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.04, 0.07, 0.11, 0.82), Color(0.6, 0.88, 1.0), 2, 10, 6))
		else:
			_boost_label.add_theme_color_override("font_color", UITheme.YELLOW)
			_boost_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.04, 0.07, 0.11, 0.82), UITheme.YELLOW, 2, 10, 6))
	_boost_panel.visible = btxt != ""


func _update_vote_and_event_ui() -> void:
	# Голосование чата.
	if _vote_panel != null:
		if _stream.vote_active and _stream.vote_options.size() >= 2:
			_vote_panel.visible = true
			var opts: Array = _stream.vote_options
			var c0 := int(_stream.vote_counts[0])
			var c1 := int(_stream.vote_counts[1])
			var sig := "%d|%d|%d|%d|%d|%s|%s|%s" % [_stream.vote_serial, c0, c1, _stream.vote_player_choice, int(ceil(_stream.vote_time_left)), str(opts[0].get("label", "")), str(opts[1].get("label", "")), str(Pad.using_gamepad)]
			if sig != _vote_sig:
				_vote_sig = sig
				var total := maxi(1, c0 + c1)
				_vote_title.text = "ГОЛОСОВАНИЕ ЧАТА · %dс" % int(ceil(_stream.vote_time_left))
				for i in 2:
					var cnt := c0 if i == 0 else c1
					var key := (("1" if i == 0 else "2") if _touch_mode else (("←" if i == 0 else "→") if Pad.using_gamepad else ("Z" if i == 0 else "X")))
					var lbl: Label = _vote_opt_labels[i]
					var sb: StyleBoxFlat = _vote_opt_styles[i]
					lbl.text = "[%s] %s   ·   %d%% (%d)" % [key, str(opts[i].get("label", "")), int(round(100.0 * float(cnt) / float(total))), cnt]
					var chosen: bool = int(_stream.vote_player_choice) == i
					var leading: bool = cnt >= (c1 if i == 0 else c0)
					sb.bg_color = Color(0.1, 0.3, 0.34, 0.95) if chosen else (Color(0.1, 0.24, 0.16, 0.95) if leading else Color(0.08, 0.1, 0.17, 0.95))
					sb.border_color = Color(0.4, 0.95, 1.0, 1.0) if chosen else (Color(0.45, 0.9, 0.55, 0.85) if leading else Color(1, 1, 1, 0.2))
					lbl.add_theme_color_override("font_color", UITheme.CYAN if chosen else UITheme.WHITE)
				if int(_stream.vote_player_choice) == 0:
					_vote_hint.text = Loc.t("ТВОЙ ГОЛОС ОТДАН ЗА ПЕРВЫЙ ВАРИАНТ")
				elif int(_stream.vote_player_choice) == 1:
					_vote_hint.text = Loc.t("ТВОЙ ГОЛОС ОТДАН ЗА ВТОРОЙ ВАРИАНТ")
				else:
					if _touch_mode:
						_vote_hint.text = Loc.t("КОСНИСЬ ВАРИАНТА, ЧТОБЫ ПРОГОЛОСОВАТЬ (ВЕС ГОЛОСА ×3)")
					elif Pad.using_gamepad:
						_vote_hint.text = Loc.t("ГОЛОСУЙ D-PAD ← ИЛИ →, ЧТОБЫ ПРОГОЛОСОВАТЬ (ВЕС ГОЛОСА ×3)")
					else:
						_vote_hint.text = Loc.t("НАЖМИ %s ИЛИ %s, ЧТОБЫ ПРОГОЛОСОВАТЬ (ВЕС ГОЛОСА ×3)") % [InputSetup.label_for("vote_1", _bindings), InputSetup.label_for("vote_2", _bindings)]
		else:
			_vote_panel.visible = false
			_vote_sig = ""
	# Баннер события эфира.
	if _event_banner != null:
		if _stream.active_event.is_empty():
			_event_banner.visible = false
		else:
			_event_banner.visible = true
			_event_label.text = str(_stream.active_event.get("text", ""))
			var left := float(_stream.active_event.get("time_left", 0.0))
			_event_style.border_color = Color(1.0, 0.6, 0.3, clampf(0.35 + left * 0.13, 0.35, 1.0))


func _tool_label_for(tool_id: String, c4n: int) -> String:
	var c4_note := ""
	if c4n > 0 and tool_id != "c4":
		c4_note = " · C-4: %d (ПКМ — ВЗРЫВ)" % c4n
	match tool_id:
		"hammer":
			return "КУВАЛДА" + c4_note
		"mallet":
			return "МОЛОТОК · БЫСТРЫЕ УДАРЫ" + c4_note
		"drill":
			return "ДРЕЛЬ · ЗАЖМИ ЛКМ — БУРЕНИЕ" + c4_note
		"jetpack":
			return "ДЖЕТПАК · ЗАЖМИ SPACE — ВЗЛЁТ, ОТПУСТИ — СПУСК" + c4_note
		"c4":
			return "C-4 · ЗАРЯДОВ: %d · ПКМ — ВЗРЫВ ВСЕХ" % c4n
		"pistol":
			return "ПИСТОЛЕТ · ЛКМ — ВЫСТРЕЛ" + c4_note
		"rpg":
			return "РПГ · ЛКМ — РАКЕТА" + c4_note
		"laser":
			return "ЛАЗЕР · ЗАЖМИ ЛКМ — ЛУЧ" + c4_note
		"chainsaw":
			return "БЕНЗОПИЛА · ЗАЖМИ ЛКМ — ПИЛИТЬ ДЕРЕВО" + c4_note
		"jack":
			return "ДОМКРАТ · ЛКМ — СИЛОВОЙ УДАР СНИЗУ" + c4_note
		"thermite":
			return "ТЕРМОРЕЗ · ЛКМ — ПРОЖИГАТЬ И ПОДЖИГАТЬ" + c4_note
		"crowbar":
			return "ЛОМ · ЛКМ — УДАР" + c4_note
		"ak":
			return "АК-47 · ЗАЖМИ ЛКМ — ОЧЕРЕДЬ" + c4_note
		"physicsgun":
			return "ФИЗ-ПУШКА · ЛКМ — ЗАХВАТ/ВЫРВАТЬ, ПКМ — ЗАМОРОЗКА" + c4_note
		"portal":
			return "ПОРТАЛЬНАЯ ПУШКА · ЛКМ — СИНИЙ, ПКМ — ОРАНЖЕВЫЙ" + c4_note
		"grenade":
			return "ГРАНАТА · ЛКМ — БРОСОК" + c4_note
		"molotov":
			return "КОКТЕЙЛЬ МОЛОТОВА · ЛКМ — БРОСОК" + c4_note
		"jammer":
			return "ГЛУШИЛКА · ЛКМ — ПОДАВИТЬ ЭФИР" + c4_note
	return "ИНСТРУМЕНТ" + c4_note


# ====================================================================== СОБЫТИЯ

func _on_hitmarker(kind: String) -> void:
	if _crosshair != null:
		_crosshair.flash = 1.0
		_crosshair.hit_kind = kind
		_crosshair.queue_redraw()


func _on_player_hurt(amount: float) -> void:
	_hurt_flash_value = clampf(maxf(_hurt_flash_value, 0.22 + amount / 55.0), 0.0, 0.8)


func _on_chat_updated() -> void:
	if _chat_label == null or _stream == null:
		return
	_chat_label.text = _stream.get_chat_bbcode()
	# Новое сообщение на время показывает свёрнутый чат; закреплённый чат остаётся на месте.
	if _chat_panel != null and not _chat_pinned and _stream.active:
		_chat_panel.visible = true
		_chat_hide_t = 8.0
		_refresh_chat_button()
	call_deferred("_scroll_chat_bottom")


func _scroll_chat_bottom() -> void:
	if _chat_label != null and is_instance_valid(_chat_label):
		var lines := _chat_label.get_line_count()
		if lines > 0:
			_chat_label.scroll_to_line(lines - 1)


func _on_donation_result(success: bool, donation: Dictionary, bonus: int) -> void:
	if success:
		show_toast("ЗАДАНИЕ ВЫПОЛНЕНО! БОНУС +$%s" % UITheme.format_money(bonus), UITheme.GREEN)
	else:
		show_toast("ЗАДАНИЕ ПРОВАЛЕНО: %s" % str(donation.get("title", "")).to_upper(), UITheme.RED)


func _on_toast_requested(text: String, color: Color) -> void:
	show_toast(text, color)


func show_toast(text: String, color: Color) -> void:
	if _toast_label == null:
		return
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	_toast_time = 2.7
	_toast_panel.visible = true
