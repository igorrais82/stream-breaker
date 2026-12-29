class_name PixelIcons
extends RefCounted
## Общие пиксельные иконки (72×72 «дизайнерских» пикселя, масштабируются через sc):
## 11 инструментов и портреты стримеров. Используются в HUD и в магазине.


static func _c(col: Color, alpha: float) -> Color:
	return Color(col.r, col.g, col.b, col.a * alpha)


static func _r(c: CanvasItem, o: Vector2, sc: float, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(o.x + x * sc, o.y + y * sc, w * sc, h * sc), col, true)


static func draw_tool(c: CanvasItem, tool_id: String, o: Vector2, sc: float = 1.0, alpha: float = 1.0) -> void:
	match tool_id:
		"hammer":
			_hammer(c, o, sc, alpha)
		"mallet":
			_mallet(c, o, sc, alpha)
		"drill":
			_drill(c, o, sc, alpha)
		"jetpack":
			_jetpack(c, o, sc, alpha)
		"c4":
			_c4(c, o, sc, alpha)
		"pistol":
			_pistol(c, o, sc, alpha)
		"rpg":
			_rpg(c, o, sc, alpha)
		"laser":
			_laser(c, o, sc, alpha)
		"chainsaw":
			_chainsaw(c, o, sc, alpha)
		"jack":
			_jack(c, o, sc, alpha)
		"thermite":
			_thermite(c, o, sc, alpha)
		"physicsgun":
			_physicsgun(c, o, sc, alpha)
		"portal":
			_portal(c, o, sc, alpha)
		"crowbar":
			_crowbar(c, o, sc, alpha)
		"ak":
			_ak(c, o, sc, alpha)
		"grenade":
			_grenade(c, o, sc, alpha)
		"molotov":
			_molotov(c, o, sc, alpha)
		"jammer":
			_jammer(c, o, sc, alpha)


static func _physicsgun(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	# Синяя физ-пушка: корпус, светящееся ядро, три когтя-захвата, рукоять и приклад.
	var blue := Color(0.22, 0.42, 0.72)
	var blue_l := Color(0.36, 0.6, 0.9)
	var glow := Color(0.35, 0.72, 1.0)
	var dark := Color(0.13, 0.15, 0.19)
	var steel := Color(0.55, 0.6, 0.68)
	_r(c, o, sc, 22, 26, 34, 20, _c(blue, a))
	_r(c, o, sc, 22, 26, 34, 5, _c(blue_l, a))
	_r(c, o, sc, 26, 46, 26, 4, _c(dark, a))
	_r(c, o, sc, 56, 28, 10, 16, _c(dark, a))
	_r(c, o, sc, 64, 30, 4, 12, _c(steel, a))
	# ядро и захваты слева
	_r(c, o, sc, 10, 32, 12, 9, _c(dark, a))
	_r(c, o, sc, 10, 34, 7, 5, _c(glow, a))
	_r(c, o, sc, 4, 22, 8, 4, _c(steel, a))
	_r(c, o, sc, 2, 24, 4, 5, _c(glow, a))
	_r(c, o, sc, 4, 48, 8, 4, _c(steel, a))
	_r(c, o, sc, 2, 47, 4, 5, _c(glow, a))
	# рукоять
	_r(c, o, sc, 36, 50, 8, 14, _c(dark, a))
	_r(c, o, sc, 38, 52, 4, 10, _c(Color(0.2, 0.21, 0.24), a))
	_r(c, o, sc, 32, 22, 14, 3, _c(glow, a))


static func _portal(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	# Портальная пушка: белый кожух, тёмное нутро, захваты и сине-оранжевая линза.
	var white := Color(0.86, 0.88, 0.9)
	var white_d := Color(0.62, 0.65, 0.7)
	var dark := Color(0.14, 0.16, 0.2)
	var steel := Color(0.45, 0.48, 0.54)
	var blue := Color(0.3, 0.62, 1.0)
	var orange := Color(1.0, 0.52, 0.16)
	_r(c, o, sc, 22, 24, 32, 22, _c(white, a))
	_r(c, o, sc, 22, 42, 32, 4, _c(white_d, a))
	_r(c, o, sc, 26, 30, 20, 12, _c(dark, a))
	_r(c, o, sc, 54, 26, 12, 20, _c(white, a))
	_r(c, o, sc, 60, 28, 6, 16, _c(dark, a))
	# захваты
	_r(c, o, sc, 10, 20, 12, 4, _c(steel, a))
	_r(c, o, sc, 4, 22, 5, 8, _c(dark, a))
	_r(c, o, sc, 10, 48, 12, 4, _c(steel, a))
	_r(c, o, sc, 4, 44, 5, 8, _c(dark, a))
	_r(c, o, sc, 30, 16, 12, 5, _c(white, a))
	# линза
	_r(c, o, sc, 14, 33, 8, 4, _c(blue, a))
	_r(c, o, sc, 14, 37, 8, 4, _c(orange, a))
	_r(c, o, sc, 18, 35, 5, 4, _c(white, a))
	# рукоять
	_r(c, o, sc, 34, 46, 8, 16, _c(dark, a))
	_r(c, o, sc, 36, 48, 4, 12, _c(Color(0.24, 0.26, 0.3), a))
	_r(c, o, sc, 26, 50, 5, 10, _c(white, a))
	_r(c, o, sc, 46, 20, 6, 5, _c(steel, a))


static func _crowbar(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	# Красный лом по диагонали с загнутым клювом и резиновой рукоятью.
	var red := Color(0.68, 0.24, 0.2)
	var red_l := Color(0.86, 0.34, 0.27)
	var steel := Color(0.62, 0.65, 0.7)
	var dark := Color(0.16, 0.17, 0.2)
	# клюв
	_r(c, o, sc, 4, 8, 14, 5, _c(steel, a))
	_r(c, o, sc, 6, 13, 6, 6, _c(dark, a))
	_r(c, o, sc, 2, 12, 5, 4, _c(steel, a))
	# стержень
	for i in 11:
		_r(c, o, sc, 14 + i * 4, 12 + i * 4, 6, 6, _c(red if i % 2 == 0 else red_l, a))
	# пятка и рукоять
	_r(c, o, sc, 56, 54, 10, 9, _c(dark, a))
	_r(c, o, sc, 58, 60, 6, 6, _c(dark, a))
	for i in 3:
		_r(c, o, sc, 46 + i * 4, 46 + i * 4, 4, 4, _c(Color(0.12, 0.13, 0.15), a))
	_r(c, o, sc, 62, 50, 6, 4, _c(steel, a))


static func _ak(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	# Автомат Калашникова: тёмная коробка, дерево, изогнутый магазин, ствол и мушка.
	var dark := Color(0.17, 0.19, 0.23)
	var steel := Color(0.45, 0.49, 0.56)
	var wood := Color(0.62, 0.38, 0.2)
	var wood_d := Color(0.44, 0.26, 0.14)
	_r(c, o, sc, 14, 26, 34, 12, _c(dark, a))
	_r(c, o, sc, 14, 26, 34, 3, _c(steel, a))
	_r(c, o, sc, 48, 26, 18, 12, _c(wood, a))
	_r(c, o, sc, 62, 24, 5, 18, _c(wood_d, a))
	_r(c, o, sc, 4, 28, 12, 9, _c(wood, a))
	_r(c, o, sc, 2, 30, 8, 4, _c(steel, a))
	_r(c, o, sc, 4, 24, 5, 4, _c(dark, a))
	# магазин
	_r(c, o, sc, 28, 38, 10, 10, _c(dark, a))
	_r(c, o, sc, 26, 46, 10, 8, _c(steel, a))
	_r(c, o, sc, 22, 52, 10, 7, _c(dark, a))
	# рукоять и спуск
	_r(c, o, sc, 42, 38, 8, 14, _c(wood_d, a))
	_r(c, o, sc, 34, 38, 8, 4, _c(dark, a))
	_r(c, o, sc, 40, 42, 3, 4, _c(steel, a))


static func _grenade(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	# Граната: оливковый гранёный корпус, охристый поясок, стальная головка и рычаг.
	var olive := Color(0.4, 0.46, 0.28)
	var olive_l := Color(0.54, 0.6, 0.38)
	var ochre := Color(0.78, 0.62, 0.28)
	var steel := Color(0.55, 0.6, 0.66)
	var dark := Color(0.16, 0.18, 0.2)
	for iy in 6:
		for ix in 6:
			if (ix == 0 or ix == 5) and (iy == 0 or iy == 5):
				continue
			_r(c, o, sc, 14 + ix * 7, 26 + iy * 6, 7, 6, _c(olive if (ix + iy) % 2 == 0 else olive_l, a))
	_r(c, o, sc, 16, 36, 40, 5, _c(ochre, a))
	_r(c, o, sc, 28, 18, 16, 9, _c(steel, a))
	_r(c, o, sc, 30, 16, 12, 4, _c(dark, a))
	_r(c, o, sc, 44, 18, 16, 4, _c(steel, a))
	_r(c, o, sc, 58, 22, 5, 8, _c(steel, a))
	_r(c, o, sc, 24, 20, 5, 5, _c(Color(0.8, 0.66, 0.3), a))
	_r(c, o, sc, 18, 30, 8, 3, _c(olive_l, a))
	_r(c, o, sc, 20, 56, 30, 5, _c(dark, a))


static func _molotov(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	# Коктейль Молотова: бутылка с этикеткой и горящим фитилём.
	var glass := Color(0.2, 0.34, 0.26)
	var glass_l := Color(0.32, 0.5, 0.36)
	var label := Color(0.86, 0.82, 0.66)
	var fire := Color(1.0, 0.56, 0.16)
	var fire_l := Color(1.0, 0.9, 0.5)
	_r(c, o, sc, 24, 28, 22, 32, _c(glass, a))
	_r(c, o, sc, 24, 28, 6, 32, _c(glass_l, a))
	_r(c, o, sc, 26, 36, 18, 12, _c(label, a))
	_r(c, o, sc, 28, 40, 14, 3, _c(Color(0.5, 0.2, 0.16), a))
	_r(c, o, sc, 28, 60, 14, 4, _c(glass, a))
	_r(c, o, sc, 30, 20, 10, 8, _c(glass, a))
	_r(c, o, sc, 33, 12, 4, 8, _c(Color(0.8, 0.76, 0.62), a))
	_r(c, o, sc, 30, 8, 6, 7, _c(fire, a))
	_r(c, o, sc, 37, 4, 5, 8, _c(fire, a))
	_r(c, o, sc, 33, 9, 4, 4, _c(fire_l, a))
	_r(c, o, sc, 38, 6, 3, 4, _c(fire_l, a))
	_r(c, o, sc, 44, 24, 4, 8, _c(glass_l, a))


static func _jammer(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	# Глушилка: тёмный прибор с красным экраном, антенной и решёткой.
	var body_c := Color(0.2, 0.22, 0.27)
	var body_l := Color(0.36, 0.4, 0.47)
	var dark := Color(0.11, 0.12, 0.15)
	var red := Color(1.0, 0.3, 0.24)
	var amber := Color(1.0, 0.68, 0.24)
	var steel := Color(0.5, 0.55, 0.62)
	_r(c, o, sc, 16, 24, 34, 26, _c(body_c, a))
	_r(c, o, sc, 16, 24, 34, 5, _c(body_l, a))
	_r(c, o, sc, 20, 32, 26, 10, _c(dark, a))
	_r(c, o, sc, 22, 35, 16, 4, _c(red, a))
	_r(c, o, sc, 44, 35, 4, 4, _c(amber, a))
	_r(c, o, sc, 20, 44, 26, 2, _c(dark, a))
	_r(c, o, sc, 22, 48, 22, 2, _c(dark, a))
	# антенна
	_r(c, o, sc, 46, 6, 4, 20, _c(steel, a))
	_r(c, o, sc, 46, 4, 4, 4, _c(red, a))
	# рукоять и курок
	_r(c, o, sc, 28, 50, 9, 15, _c(dark, a))
	_r(c, o, sc, 30, 52, 5, 11, _c(Color(0.24, 0.26, 0.3), a))
	_r(c, o, sc, 38, 50, 8, 5, _c(steel, a))
	_r(c, o, sc, 52, 26, 8, 4, _c(steel, a))
	# волны подавления
	_r(c, o, sc, 60, 16, 4, 4, _c(red, a))
	_r(c, o, sc, 64, 22, 4, 4, _c(red, a))
	_r(c, o, sc, 60, 30, 4, 4, _c(red, a))


static func _hammer(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var wood := Color(0.84, 0.7, 0.48)
	var wood_d := Color(0.66, 0.52, 0.34)
	var steel := Color(0.25, 0.27, 0.31)
	var steel_l := Color(0.4, 0.43, 0.48)
	var steel_d := Color(0.13, 0.14, 0.17)
	for i in 8:
		var x := 52.0 - i * 3.4
		var y := 64.0 - i * 4.6
		_r(c, o, sc, x, y, 5, 5, _c(wood if i < 5 else wood_d, a))
	_r(c, o, sc, 10, 12, 9, 18, _c(steel_d, a))
	_r(c, o, sc, 53, 10, 10, 17, _c(steel, a))
	_r(c, o, sc, 18, 11, 36, 13, _c(steel, a))
	_r(c, o, sc, 18, 11, 36, 3, _c(steel_l, a))
	_r(c, o, sc, 18, 21, 36, 3, _c(steel_d, a))
	_r(c, o, sc, 53, 10, 10, 3, _c(steel_l, a))
	_r(c, o, sc, 53, 23, 10, 4, _c(steel_d, a))
	_r(c, o, sc, 24, 14, 5, 3, _c(steel_l, a))
	_r(c, o, sc, 41, 16, 4, 3, _c(steel_l, a))
	_r(c, o, sc, 30, 17, 4, 3, _c(steel_d, a))
	_r(c, o, sc, 33, 11, 5, 13, _c(wood_d, a))


static func _mallet(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var wood := Color(0.86, 0.72, 0.5)
	var wood_d := Color(0.68, 0.54, 0.36)
	var steel := Color(0.3, 0.32, 0.36)
	var steel_l := Color(0.5, 0.53, 0.58)
	var steel_d := Color(0.15, 0.16, 0.19)
	var rubber := Color(0.1, 0.11, 0.13)
	for i in 8:
		var x := 53.0 - i * 3.6
		var y := 65.0 - i * 5.6
		_r(c, o, sc, x, y, 5, 5, _c(rubber if i < 2 else (wood if i % 2 == 0 else wood_d), a))
	_r(c, o, sc, 13, 12, 10, 15, _c(steel_d, a))
	_r(c, o, sc, 13, 12, 10, 4, _c(steel_l, a))
	_r(c, o, sc, 23, 14, 17, 12, _c(steel, a))
	_r(c, o, sc, 23, 14, 17, 3, _c(steel_l, a))
	_r(c, o, sc, 40, 15, 12, 3, _c(steel, a))
	_r(c, o, sc, 40, 22, 12, 3, _c(steel, a))
	_r(c, o, sc, 52, 12, 5, 3, _c(steel_l, a))
	_r(c, o, sc, 52, 24, 5, 4, _c(steel_d, a))
	_r(c, o, sc, 28, 25, 5, 9, _c(wood_d, a))


static func _drill(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var yellow := Color(0.95, 0.66, 0.16)
	var yellow_l := Color(1.0, 0.82, 0.36)
	var dark := Color(0.13, 0.15, 0.19)
	var dark_l := Color(0.24, 0.27, 0.33)
	var steel := Color(0.82, 0.86, 0.93)
	var steel_d := Color(0.46, 0.52, 0.62)
	var white := Color(0.85, 0.86, 0.83)
	_r(c, o, sc, 3, 35, 18, 4, _c(steel, a))
	_r(c, o, sc, 2, 36, 3, 2, _c(steel, a))
	for i in 4:
		_r(c, o, sc, 6 + i * 4, 35, 2, 4, _c(steel_d, a))
	_r(c, o, sc, 21, 30, 8, 13, _c(dark_l, a))
	_r(c, o, sc, 26, 29, 4, 15, _c(yellow, a))
	_r(c, o, sc, 30, 27, 27, 19, _c(dark, a))
	_r(c, o, sc, 30, 27, 27, 4, _c(dark_l, a))
	_r(c, o, sc, 30, 32, 5, 14, _c(yellow, a))
	_r(c, o, sc, 31, 33, 3, 5, _c(yellow_l, a))
	_r(c, o, sc, 37, 34, 12, 8, _c(white, a))
	_r(c, o, sc, 39, 36, 8, 1, _c(dark, a))
	_r(c, o, sc, 39, 39, 5, 1, _c(dark, a))
	for i in 3:
		_r(c, o, sc, 53, 31 + i * 4, 4, 2, _c(dark_l, a))
	_r(c, o, sc, 57, 26, 5, 22, _c(dark_l, a))
	_r(c, o, sc, 36, 46, 12, 6, _c(dark, a))
	_r(c, o, sc, 37, 51, 12, 6, _c(dark, a))
	_r(c, o, sc, 38, 56, 12, 5, _c(dark, a))
	_r(c, o, sc, 39, 48, 3, 10, _c(yellow, a))
	_r(c, o, sc, 31, 43, 4, 5, _c(yellow, a))
	_r(c, o, sc, 34, 59, 28, 8, _c(dark_l, a))
	_r(c, o, sc, 34, 65, 28, 3, _c(yellow, a))
	_r(c, o, sc, 41, 60, 12, 4, _c(white, a))
	_r(c, o, sc, 43, 61, 8, 1, _c(dark, a))


static func _jetpack(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var metal := Color(0.3, 0.33, 0.38)
	var metal_l := Color(0.48, 0.52, 0.58)
	var dark := Color(0.1, 0.11, 0.14)
	var yellow := Color(0.95, 0.72, 0.22)
	var flame := Color(0.35, 0.88, 1.0)
	var flame_l := Color(0.82, 0.98, 1.0)
	_r(c, o, sc, 25, 20, 22, 30, _c(dark, a))
	_r(c, o, sc, 25, 20, 22, 4, _c(metal_l, a))
	_r(c, o, sc, 25, 34, 22, 6, _c(yellow, a))
	_r(c, o, sc, 29, 43, 14, 5, _c(metal, a))
	for sx in [12.0, 44.0]:
		_r(c, o, sc, sx, 18, 16, 34, _c(yellow, a))
		_r(c, o, sc, sx, 18, 5, 34, _c(Color(1.0, 0.86, 0.46), a))
		_r(c, o, sc, sx, 16, 16, 5, _c(metal_l, a))
		_r(c, o, sc, sx, 42, 16, 5, _c(dark, a))
		_r(c, o, sc, sx + 3, 52, 10, 6, _c(metal, a))
	_r(c, o, sc, 15, 59, 10, 5, _c(flame, a))
	_r(c, o, sc, 17, 64, 6, 5, _c(flame_l, a))
	_r(c, o, sc, 47, 59, 10, 5, _c(flame, a))
	_r(c, o, sc, 49, 64, 6, 5, _c(flame_l, a))


static func _c4(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var olive := Color(0.3, 0.33, 0.25)
	var olive_d := Color(0.2, 0.22, 0.17)
	var tape := Color(0.09, 0.095, 0.1)
	var dark := Color(0.1, 0.11, 0.13)
	var white := Color(0.8, 0.8, 0.74)
	var yellow := Color(0.95, 0.68, 0.2)
	var red := Color(0.98, 0.16, 0.1)
	_r(c, o, sc, 11, 24, 46, 11, _c(olive_d, a))
	_r(c, o, sc, 12, 34, 44, 11, _c(olive, a))
	_r(c, o, sc, 11, 44, 46, 11, _c(olive_d, a))
	_r(c, o, sc, 19, 22, 6, 36, _c(tape, a))
	_r(c, o, sc, 42, 22, 6, 36, _c(tape, a))
	_r(c, o, sc, 27, 29, 14, 20, _c(dark, a))
	_r(c, o, sc, 29, 31, 10, 4, _c(Color(0.2, 0.55, 0.36), a))
	for r in 3:
		for cl in 3:
			var col := white if (r + cl) % 2 == 0 else yellow
			_r(c, o, sc, 29 + cl * 4, 37 + r * 4, 3, 3, _c(col, a))
	_r(c, o, sc, 13, 19, 3, 6, _c(red, a))
	_r(c, o, sc, 17, 18, 3, 7, _c(yellow, a))
	_r(c, o, sc, 21, 20, 3, 5, _c(Color(0.25, 0.62, 0.86), a))
	_r(c, o, sc, 52, 22, 9, 9, _c(Color(0.35, 0.05, 0.05), a))
	_r(c, o, sc, 54, 24, 5, 5, _c(red, a))
	_r(c, o, sc, 55, 25, 2, 2, _c(Color(1.0, 0.75, 0.65), a))


static func _pistol(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var steel := Color(0.3, 0.32, 0.37)
	var steel_l := Color(0.52, 0.55, 0.6)
	var steel_d := Color(0.14, 0.15, 0.18)
	var poly := Color(0.16, 0.17, 0.2)
	var rub := Color(0.09, 0.095, 0.11)
	var gold := Color(0.95, 0.8, 0.32)
	_r(c, o, sc, 12, 22, 46, 12, _c(steel, a))
	_r(c, o, sc, 12, 22, 46, 3, _c(steel_l, a))
	_r(c, o, sc, 12, 31, 46, 3, _c(steel_d, a))
	_r(c, o, sc, 5, 26, 8, 5, _c(steel_l, a))
	_r(c, o, sc, 5, 29, 8, 2, _c(steel_d, a))
	for i in 4:
		_r(c, o, sc, 47 + i * 3, 25, 2, 7, _c(steel_d, a))
	_r(c, o, sc, 19, 34, 30, 7, _c(poly, a))
	for i in 6:
		_r(c, o, sc, 34 + i * 1.2, 40 + i * 4, 13, 5, _c(poly if i % 2 == 0 else rub, a))
	_r(c, o, sc, 27, 41, 3, 10, _c(poly, a))
	_r(c, o, sc, 27, 49, 15, 3, _c(poly, a))
	_r(c, o, sc, 34, 42, 3, 7, _c(steel_l, a))
	_r(c, o, sc, 15, 18, 5, 4, _c(steel_d, a))
	_r(c, o, sc, 52, 18, 6, 4, _c(steel_d, a))
	_r(c, o, sc, 53, 19, 3, 2, _c(gold, a))


static func _rpg(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var olive := Color(0.34, 0.38, 0.26)
	var olive_l := Color(0.48, 0.53, 0.36)
	var olive_d := Color(0.2, 0.23, 0.15)
	var wood := Color(0.45, 0.31, 0.2)
	var tip := Color(0.52, 0.56, 0.48)
	var dark := Color(0.1, 0.11, 0.13)
	var yellow := Color(0.95, 0.75, 0.25)
	for i in 8:
		var x := 57.0 - i * 5.2
		var y := 58.0 - i * 5.2
		_r(c, o, sc, x, y - 5, 9, 13, _c(olive if i % 2 == 0 else olive_l, a))
		_r(c, o, sc, x, y - 5, 9, 3, _c(olive_l, a))
		_r(c, o, sc, x, y + 5, 9, 3, _c(olive_d, a))
	_r(c, o, sc, 37, 33, 12, 5, _c(wood, a))
	_r(c, o, sc, 47, 23, 12, 5, _c(wood, a))
	_r(c, o, sc, 8, 9, 12, 12, _c(olive_d, a))
	_r(c, o, sc, 4, 13, 5, 5, _c(tip, a))
	_r(c, o, sc, 2, 15, 3, 3, _c(tip.lightened(0.2), a))
	_r(c, o, sc, 17, 16, 4, 10, _c(yellow, a))
	_r(c, o, sc, 28, 34, 5, 8, _c(dark, a))
	_r(c, o, sc, 32, 42, 7, 14, _c(dark, a))
	_r(c, o, sc, 33, 44, 2, 9, _c(olive_l, a))
	_r(c, o, sc, 44, 40, 6, 10, _c(dark, a))


static func _laser(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var body := Color(0.19, 0.21, 0.25)
	var body_l := Color(0.34, 0.37, 0.43)
	var dark := Color(0.09, 0.1, 0.12)
	var cyan := Color(0.3, 0.9, 1.0)
	var cyan_l := Color(0.82, 0.98, 1.0)
	_r(c, o, sc, 22, 25, 36, 17, _c(body, a))
	_r(c, o, sc, 22, 25, 36, 4, _c(body_l, a))
	_r(c, o, sc, 8, 30, 18, 6, _c(body_l, a))
	_r(c, o, sc, 4, 32, 5, 3, _c(cyan_l, a))
	for i in 3:
		_r(c, o, sc, 12 + i * 6, 26, 4, 14, _c(cyan, a))
		_r(c, o, sc, 13 + i * 6, 28, 2, 10, _c(cyan_l, a))
	_r(c, o, sc, 27, 16, 17, 8, _c(cyan, a))
	_r(c, o, sc, 29, 18, 13, 3, _c(cyan_l, a))
	_r(c, o, sc, 25, 17, 3, 6, _c(body_l, a))
	_r(c, o, sc, 43, 17, 3, 6, _c(body_l, a))
	_r(c, o, sc, 26, 34, 24, 3, _c(cyan, a))
	_r(c, o, sc, 55, 28, 7, 11, _c(body_l, a))
	_r(c, o, sc, 38, 42, 8, 16, _c(dark, a))
	_r(c, o, sc, 40, 45, 2, 10, _c(cyan, a))
	_r(c, o, sc, 30, 40, 9, 4, _c(cyan, a))


static func _chainsaw(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var orange := Color(0.92, 0.48, 0.12)
	var orange_l := Color(1.0, 0.68, 0.3)
	var dark := Color(0.13, 0.14, 0.17)
	var dark_l := Color(0.26, 0.28, 0.33)
	var steel := Color(0.72, 0.76, 0.82)
	var steel_d := Color(0.42, 0.46, 0.53)
	# корпус
	_r(c, o, sc, 30, 24, 30, 26, _c(orange, a))
	_r(c, o, sc, 30, 24, 30, 5, _c(orange_l, a))
	_r(c, o, sc, 34, 16, 24, 8, _c(dark, a))
	_r(c, o, sc, 36, 18, 20, 3, _c(dark_l, a))
	_r(c, o, sc, 62, 26, 7, 14, _c(dark_l, a))
	_r(c, o, sc, 64, 30, 4, 22, _c(dark, a))
	for i in 4:
		_r(c, o, sc, 33, 32 + i * 4, 24, 2, _c(dark, a))
	# шина и цепь
	_r(c, o, sc, 4, 34, 32, 10, _c(steel_d, a))
	_r(c, o, sc, 4, 36, 32, 4, _c(steel, a))
	for i in 7:
		_r(c, o, sc, 6 + i * 4, 31, 2, 3, _c(steel, a))
		_r(c, o, sc, 8 + i * 4, 44, 2, 3, _c(steel_d, a))
	_r(c, o, sc, 56, 48, 8, 12, _c(dark, a))


static func _jack(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var red := Color(0.84, 0.18, 0.16)
	var red_d := Color(0.55, 0.1, 0.1)
	var yellow := Color(0.98, 0.78, 0.22)
	var steel := Color(0.78, 0.82, 0.88)
	var steel_d := Color(0.4, 0.44, 0.5)
	var dark := Color(0.13, 0.14, 0.17)
	# основание
	_r(c, o, sc, 14, 56, 34, 10, _c(red_d, a))
	_r(c, o, sc, 14, 56, 34, 3, _c(red, a))
	_r(c, o, sc, 20, 66, 22, 3, _c(dark, a))
	# цилиндр и шток
	_r(c, o, sc, 22, 34, 18, 22, _c(red, a))
	_r(c, o, sc, 22, 34, 6, 22, _c(Color(1.0, 0.36, 0.3), a))
	_r(c, o, sc, 20, 32, 22, 4, _c(yellow, a))
	_r(c, o, sc, 26, 16, 10, 18, _c(steel, a))
	_r(c, o, sc, 26, 16, 3, 18, _c(steel_d, a))
	_r(c, o, sc, 18, 10, 26, 7, _c(yellow, a))
	_r(c, o, sc, 18, 10, 26, 2, _c(Color(1.0, 0.92, 0.5), a))
	# рукоять насоса
	for i in 6:
		_r(c, o, sc, 40 + i * 4, 44 - i * 3, 5, 5, _c(steel_d if i % 2 == 0 else steel, a))
	_r(c, o, sc, 62, 16, 6, 10, _c(dark, a))


static func _thermite(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var fire := Color(1.0, 0.56, 0.16)
	var fire_l := Color(1.0, 0.9, 0.55)
	var steel := Color(0.42, 0.46, 0.53)
	var steel_l := Color(0.7, 0.75, 0.82)
	var dark := Color(0.12, 0.13, 0.16)
	var olive := Color(0.36, 0.42, 0.26)
	var yellow := Color(0.98, 0.8, 0.25)
	# длинная труба-горелка по диагонали
	for i in 8:
		_r(c, o, sc, 8 + i * 5, 36 - i * 3, 9, 8, _c(steel if i % 2 == 0 else steel_l, a))
	_r(c, o, sc, 48, 10, 14, 12, _c(steel, a))
	_r(c, o, sc, 60, 6, 6, 10, _c(dark, a))
	# пламя на острие
	_r(c, o, sc, 64, 2, 5, 7, _c(fire, a))
	_r(c, o, sc, 66, 4, 3, 4, _c(fire_l, a))
	_r(c, o, sc, 60, 14, 3, 6, _c(fire, a))
	# баллон с реагентом
	_r(c, o, sc, 26, 42, 24, 16, _c(olive, a))
	_r(c, o, sc, 26, 42, 24, 4, _c(Color(0.5, 0.58, 0.36), a))
	_r(c, o, sc, 30, 46, 4, 10, _c(yellow, a))
	_r(c, o, sc, 40, 46, 6, 3, _c(dark, a))
	_r(c, o, sc, 18, 46, 10, 6, _c(dark, a))
	_r(c, o, sc, 22, 58, 4, 8, _c(dark, a))
	_r(c, o, sc, 48, 38, 5, 8, _c(steel_l, a))
	for i in 3:
		_r(c, o, sc, 22 + i * 12, 22 - i * 6, 5, 8, _c(yellow, a))


## Пиксельные портреты стримеров для иконок магазина (в том же 72×72 пространстве).
static func draw_streamer(c: CanvasItem, id: String, o: Vector2, sc: float = 1.0, alpha: float = 1.0) -> void:
	if id == "tokha":
		_streamer_tokha(c, o, sc, alpha)
	elif id == "engineer":
		_streamer_engineer(c, o, sc, alpha)
	elif id == "clipper":
		_streamer_clipper(c, o, sc, alpha)
	elif id == "builder":
		_streamer_builder(c, o, sc, alpha)
	else:
		_streamer_hero(c, o, sc, alpha)


## «Строитель» (песочница): белая фигура без лица в оранжевой каске.
static func _streamer_builder(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var white := Color(0.95, 0.95, 0.97)
	var white_l := Color(0.99, 0.99, 1.0)
	var white_d := Color(0.8, 0.82, 0.87)
	var line := Color(0.58, 0.61, 0.69)
	var hat := Color(1.0, 0.52, 0.12)
	var hat_l := Color(1.0, 0.68, 0.3)
	var hat_d := Color(0.78, 0.36, 0.06)
	# плечи и торс
	_r(c, o, sc, 8, 51, 56, 18, _c(line, a))
	_r(c, o, sc, 10, 51, 52, 15, _c(white, a))
	_r(c, o, sc, 10, 61, 52, 5, _c(white_d, a))
	_r(c, o, sc, 34, 55, 4, 11, _c(white_d, a))
	# шея и голова без лица
	_r(c, o, sc, 29, 43, 14, 10, _c(line, a))
	_r(c, o, sc, 30, 43, 12, 9, _c(white, a))
	_r(c, o, sc, 19, 21, 34, 27, _c(line, a))
	_r(c, o, sc, 21, 22, 30, 25, _c(white_l, a))
	_r(c, o, sc, 21, 41, 30, 6, _c(white_d, a))
	# оранжевая каска: поля, купол, блик, гребень и козырёк
	_r(c, o, sc, 12, 17, 48, 6, _c(hat_d, a))
	_r(c, o, sc, 14, 16, 44, 5, _c(hat, a))
	_r(c, o, sc, 20, 7, 32, 11, _c(hat, a))
	_r(c, o, sc, 24, 5, 22, 4, _c(hat_l, a))
	_r(c, o, sc, 34, 4, 4, 13, _c(hat_d, a))
	_r(c, o, sc, 40, 20, 15, 4, _c(hat, a))


static func _streamer_hero(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var teal := Color(0.1, 0.42, 0.47)
	var teal_d := Color(0.07, 0.28, 0.32)
	var skin := Color(0.8, 0.62, 0.5)
	var skin_d := Color(0.68, 0.5, 0.4)
	var hair := Color(0.2, 0.13, 0.08)
	var dark := Color(0.08, 0.085, 0.1)
	var yellow := Color(0.94, 0.74, 0.24)
	# плечи-худи
	_r(c, o, sc, 10, 52, 52, 16, _c(teal, a))
	_r(c, o, sc, 10, 62, 52, 6, _c(teal_d, a))
	_r(c, o, sc, 18, 54, 36, 5, _c(teal_d, a))
	_r(c, o, sc, 30, 56, 12, 8, _c(yellow, a))
	# шея и голова
	_r(c, o, sc, 30, 44, 12, 10, _c(skin_d, a))
	_r(c, o, sc, 20, 22, 32, 26, _c(skin, a))
	# волосы
	_r(c, o, sc, 18, 14, 36, 12, _c(hair, a))
	_r(c, o, sc, 20, 24, 8, 10, _c(hair, a))
	_r(c, o, sc, 44, 24, 8, 10, _c(hair, a))
	_r(c, o, sc, 26, 22, 20, 5, _c(hair, a))
	# наушники
	_r(c, o, sc, 14, 28, 8, 14, _c(dark, a))
	_r(c, o, sc, 50, 28, 8, 14, _c(dark, a))
	_r(c, o, sc, 16, 31, 4, 8, _c(Color(0.2, 0.75, 0.85), a))
	_r(c, o, sc, 52, 31, 4, 8, _c(Color(0.2, 0.75, 0.85), a))
	_r(c, o, sc, 18, 16, 36, 4, _c(dark, a))
	# глаза, брови, улыбка
	_r(c, o, sc, 27, 32, 4, 5, _c(dark, a))
	_r(c, o, sc, 41, 32, 4, 5, _c(dark, a))
	_r(c, o, sc, 26, 29, 6, 2, _c(hair, a))
	_r(c, o, sc, 40, 29, 6, 2, _c(hair, a))
	_r(c, o, sc, 32, 41, 8, 3, _c(Color(0.45, 0.25, 0.22), a))


static func _streamer_tokha(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var hoodie := Color(0.11, 0.115, 0.15)
	var hoodie_d := Color(0.07, 0.075, 0.1)
	var skin := Color(0.82, 0.63, 0.5)
	var skin_d := Color(0.7, 0.52, 0.41)
	# светлые волосы Грома
	var hair := Color(0.84, 0.74, 0.47)
	var hair_l := Color(0.97, 0.9, 0.66)
	var brow := Color(0.6, 0.48, 0.28)
	var gold := Color(0.98, 0.8, 0.28)
	var dark := Color(0.06, 0.06, 0.08)
	var white := Color(0.93, 0.93, 0.9)
	var lens := Color(0.56, 0.75, 0.87)
	# широкие плечи и пузо
	_r(c, o, sc, 6, 50, 60, 18, _c(hoodie, a))
	_r(c, o, sc, 10, 64, 52, 5, _c(hoodie_d, a))
	_r(c, o, sc, 14, 54, 16, 12, _c(hoodie, a))
	_r(c, o, sc, 42, 54, 16, 12, _c(hoodie, a))
	_r(c, o, sc, 30, 56, 12, 5, _c(gold, a))
	_r(c, o, sc, 26, 61, 8, 4, _c(gold, a))
	_r(c, o, sc, 38, 61, 8, 4, _c(gold, a))
	_r(c, o, sc, 34, 58, 4, 4, _c(white, a))
	# цепь
	_r(c, o, sc, 24, 47, 24, 4, _c(gold, a))
	# голова и щёки, второй подбородок
	_r(c, o, sc, 16, 20, 40, 28, _c(skin, a))
	_r(c, o, sc, 20, 44, 32, 8, _c(skin_d, a))
	_r(c, o, sc, 10, 30, 6, 10, _c(skin_d, a))
	_r(c, o, sc, 56, 30, 6, 10, _c(skin_d, a))
	# светлые волосы (блики сверху и по бокам)
	_r(c, o, sc, 14, 12, 44, 12, _c(hair, a))
	_r(c, o, sc, 18, 14, 22, 4, _c(hair_l, a))
	_r(c, o, sc, 12, 22, 8, 18, _c(hair, a))
	_r(c, o, sc, 52, 22, 8, 18, _c(hair, a))
	_r(c, o, sc, 14, 24, 3, 9, _c(hair_l, a))
	_r(c, o, sc, 55, 24, 3, 9, _c(hair_l, a))
	_r(c, o, sc, 22, 22, 28, 5, _c(hair, a))
	# очки с золотой оправой
	for sx in [20.0, 38.0]:
		_r(c, o, sc, sx, 30, 14, 10, _c(gold, a))
		_r(c, o, sc, sx + 2, 32, 10, 6, _c(lens, a))
		_r(c, o, sc, sx + 5, 33, 3, 4, _c(dark, a))
	_r(c, o, sc, 34, 34, 4, 3, _c(gold, a))
	_r(c, o, sc, 24, 26, 8, 3, _c(brow, a))
	_r(c, o, sc, 40, 26, 8, 3, _c(brow, a))
	# ухмылка
	_r(c, o, sc, 27, 43, 18, 3, _c(Color(0.4, 0.22, 0.2), a))
	_r(c, o, sc, 34, 44, 6, 2, _c(white, a))


static func _streamer_engineer(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var work := Color(0.15, 0.26, 0.25)
	var orange := Color(0.88, 0.46, 0.16)
	var orange_l := Color(0.98, 0.6, 0.22)
	var orange_d := Color(0.6, 0.3, 0.1)
	var skin := Color(0.79, 0.6, 0.48)
	var skin_d := Color(0.66, 0.48, 0.38)
	var skin_l := Color(0.86, 0.68, 0.56)
	var hair := Color(0.5, 0.5, 0.54)
	var hair_l := Color(0.72, 0.72, 0.76)
	var reflect := Color(0.88, 0.9, 0.74)
	var dark := Color(0.07, 0.08, 0.1)
	var white := Color(0.93, 0.93, 0.9)
	var lens := Color(0.48, 0.72, 0.84)
	# плечи: тёмная куртка и оранжевый жилет со светоотражающими полосами
	_r(c, o, sc, 8, 51, 56, 17, _c(work, a))
	_r(c, o, sc, 14, 52, 12, 16, _c(orange, a))
	_r(c, o, sc, 46, 52, 12, 16, _c(orange, a))
	_r(c, o, sc, 14, 58, 12, 3, _c(reflect, a))
	_r(c, o, sc, 46, 58, 12, 3, _c(reflect, a))
	_r(c, o, sc, 30, 56, 12, 4, _c(reflect, a))
	_r(c, o, sc, 34, 52, 4, 16, _c(Color(0.3, 0.33, 0.38), a))
	# шея и голова
	_r(c, o, sc, 29, 44, 14, 10, _c(skin_d, a))
	_r(c, o, sc, 19, 22, 34, 26, _c(skin, a))
	_r(c, o, sc, 13, 32, 6, 9, _c(skin_d, a))
	_r(c, o, sc, 53, 32, 6, 9, _c(skin_d, a))
	# седые волосы и борода с усами
	_r(c, o, sc, 17, 28, 7, 14, _c(hair, a))
	_r(c, o, sc, 48, 28, 7, 14, _c(hair, a))
	_r(c, o, sc, 22, 44, 28, 9, _c(hair, a))
	_r(c, o, sc, 28, 42, 16, 5, _c(hair_l, a))
	_r(c, o, sc, 26, 44, 20, 3, _c(hair_l, a))
	# глаза, брови, нос
	_r(c, o, sc, 26, 32, 6, 5, _c(white, a))
	_r(c, o, sc, 40, 32, 6, 5, _c(white, a))
	_r(c, o, sc, 28, 33, 3, 3, _c(dark, a))
	_r(c, o, sc, 42, 33, 3, 3, _c(dark, a))
	_r(c, o, sc, 24, 28, 9, 3, _c(hair_l, a))
	_r(c, o, sc, 39, 28, 9, 3, _c(hair_l, a))
	_r(c, o, sc, 34, 34, 4, 7, _c(skin_l, a))
	_r(c, o, sc, 32, 40, 8, 2, _c(hair, a))
	# защитные очки на лбу
	_r(c, o, sc, 21, 26, 13, 5, _c(dark, a))
	_r(c, o, sc, 23, 27, 9, 3, _c(lens, a))
	_r(c, o, sc, 38, 26, 13, 5, _c(dark, a))
	_r(c, o, sc, 40, 27, 9, 3, _c(lens, a))
	# оранжевая каска с полями, гребнем и эмблемой
	_r(c, o, sc, 10, 18, 52, 6, _c(orange_d, a))
	_r(c, o, sc, 34, 20, 4, 22, _c(orange_l, a))
	_r(c, o, sc, 14, 10, 44, 10, _c(orange, a))
	_r(c, o, sc, 18, 6, 36, 6, _c(orange_l, a))
	_r(c, o, sc, 22, 3, 28, 5, _c(orange_l, a))
	_r(c, o, sc, 28, 12, 16, 5, _c(orange_d, a))
	_r(c, o, sc, 31, 13, 10, 3, _c(white, a))


static func _streamer_clipper(c: CanvasItem, o: Vector2, sc: float, a: float) -> void:
	var jacket := Color(0.8, 0.2, 0.43)
	var jacket_l := Color(0.95, 0.36, 0.58)
	var cream := Color(0.89, 0.85, 0.84)
	var cream_d := Color(0.72, 0.68, 0.7)
	var skin := Color(0.82, 0.64, 0.52)
	var skin_d := Color(0.69, 0.51, 0.41)
	var hair := Color(0.13, 0.1, 0.11)
	var cyan := Color(0.2, 0.78, 0.9)
	var cyan_l := Color(0.5, 0.93, 1.0)
	var cyan_d := Color(0.1, 0.46, 0.58)
	var dark := Color(0.07, 0.075, 0.1)
	var white := Color(0.93, 0.93, 0.9)
	# плечи: розовая куртка с кремовыми вставками
	_r(c, o, sc, 9, 52, 54, 16, _c(jacket, a))
	_r(c, o, sc, 9, 54, 12, 11, _c(cream, a))
	_r(c, o, sc, 51, 54, 12, 11, _c(cream, a))
	_r(c, o, sc, 12, 64, 48, 4, _c(cream, a))
	_r(c, o, sc, 16, 64, 40, 2, _c(cyan, a))
	# эмблема-плей и нашивка REC
	_r(c, o, sc, 22, 55, 13, 9, _c(white, a))
	_r(c, o, sc, 26, 57, 3, 5, _c(cyan, a))
	_r(c, o, sc, 28, 58, 4, 3, _c(cyan, a))
	_r(c, o, sc, 38, 55, 8, 4, _c(dark, a))
	_r(c, o, sc, 39, 56, 2, 2, _c(Color(1.0, 0.3, 0.45), a))
	_r(c, o, sc, 42, 56, 3, 2, _c(white, a))
	# наушники на шее
	_r(c, o, sc, 18, 47, 36, 4, _c(dark, a))
	_r(c, o, sc, 13, 46, 8, 10, _c(cyan_d, a))
	_r(c, o, sc, 51, 46, 8, 10, _c(cyan_d, a))
	_r(c, o, sc, 14, 49, 3, 4, _c(cyan_l, a))
	_r(c, o, sc, 55, 49, 3, 4, _c(cyan_l, a))
	# шея и голова
	_r(c, o, sc, 30, 42, 12, 9, _c(skin_d, a))
	_r(c, o, sc, 20, 22, 32, 25, _c(skin, a))
	_r(c, o, sc, 15, 31, 6, 9, _c(skin_d, a))
	_r(c, o, sc, 51, 31, 6, 9, _c(skin_d, a))
	# волосы, голубая чёлка
	_r(c, o, sc, 17, 27, 7, 9, _c(hair, a))
	_r(c, o, sc, 48, 27, 7, 9, _c(hair, a))
	_r(c, o, sc, 21, 28, 13, 5, _c(cyan, a))
	_r(c, o, sc, 34, 27, 12, 5, _c(cyan_l, a))
	_r(c, o, sc, 45, 28, 7, 5, _c(cyan_d, a))
	# глаза, ухмылка, румянец
	_r(c, o, sc, 27, 33, 5, 5, _c(dark, a))
	_r(c, o, sc, 40, 33, 5, 5, _c(dark, a))
	_r(c, o, sc, 28, 34, 2, 2, _c(white, a))
	_r(c, o, sc, 41, 34, 2, 2, _c(white, a))
	_r(c, o, sc, 25, 30, 8, 2, _c(hair, a))
	_r(c, o, sc, 39, 30, 8, 2, _c(hair, a))
	_r(c, o, sc, 31, 42, 12, 3, _c(Color(0.45, 0.25, 0.25), a))
	_r(c, o, sc, 33, 43, 8, 2, _c(white, a))
	_r(c, o, sc, 23, 39, 4, 2, _c(Color(0.9, 0.5, 0.52), a))
	_r(c, o, sc, 45, 39, 4, 2, _c(Color(0.9, 0.5, 0.52), a))
	# бирюзовая кепка с козырьком
	_r(c, o, sc, 26, 17, 20, 5, _c(cyan_d, a))
	_r(c, o, sc, 15, 21, 42, 8, _c(cyan_d, a))
	_r(c, o, sc, 18, 15, 36, 8, _c(cyan, a))
	_r(c, o, sc, 23, 11, 26, 5, _c(cyan_l, a))
	_r(c, o, sc, 31, 24, 22, 4, _c(cyan_d, a))
	_r(c, o, sc, 31, 18, 9, 5, _c(white, a))
	_r(c, o, sc, 34, 19, 4, 3, _c(jacket_l, a))
	# селфи-палка с кольцевой лампой в правом нижнем углу
	_r(c, o, sc, 61, 50, 2, 16, _c(Color(0.3, 0.33, 0.38), a))
	_r(c, o, sc, 59, 45, 6, 8, _c(dark, a))
	_r(c, o, sc, 60, 46, 4, 5, _c(Color(0.52, 0.86, 1.0), a))
	_r(c, o, sc, 54, 38, 16, 3, _c(Color(1.0, 0.82, 0.78), a))
	_r(c, o, sc, 54, 46, 16, 3, _c(Color(1.0, 0.82, 0.78), a))
	_r(c, o, sc, 53, 41, 3, 5, _c(Color(1.0, 0.82, 0.78), a))
	_r(c, o, sc, 68, 41, 3, 5, _c(Color(1.0, 0.82, 0.78), a))
