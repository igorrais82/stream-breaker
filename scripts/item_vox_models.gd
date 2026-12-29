class_name ItemVoxModels
extends RefCounted
## Воксельные модели предметов в мире: те же формы, что и у инструментов в руках
## (C-4, граната, коктейль Молотова), собранные через ToolVox в мировом масштабе.
## Используются заложенным C-4 (c4_charge.gd) и брошенными гранатой/молотовым (game_world.gd).


static func _shell_paint(v: ToolVox, x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, mat: int) -> void:
	for ix in range(x0, x1 + 1):
		for iy in range(y0, y1 + 1):
			for iz in range(z0, z1 + 1):
				var k := Vector3i(ix, iy, iz)
				if not v.solid.has(k):
					continue
				var exposed := false
				for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
					if not v.solid.has(k + (d as Vector3i)):
						exposed = true
						break
				if exposed:
					v.solid[k] = mat


## Заложенный C-4: три брикета в промасленной бумаге, обвязка тёмной лентой, клавиатура с экраном
## и проводами. Локальная ось +Z смотрит от поверхности (к наблюдателю), тыл модели на z≈0.
## Возвращает словарь материалов ToolVox (индекс -> материал).
static func build_c4(parent: Node3D, cell: float = 0.02) -> Dictionary:
	# Тот же рисунок, что у C-4 в руке (tool_view.gd _build_c4), с масштабом cell.
	var k: float = cell / 0.02
	var v := ToolVox.new(cell, 53, Vector3(0.0, 0.02 * k, 0.04 * k))
	for b in 3:
		var y0: int = -7 + b * 3
		v.box(-8, 7, y0, y0 + 2, -2, 2, ToolVox.EXPLOSIVE)
	v.paint(-8, -5, 1, 1, -2, -1, ToolVox.LABEL)
	for bx in [-5, -4, 3, 4]:
		for iy in range(-7, 2):
			for iz in range(-2, 3):
				var kk := Vector3i(int(bx), iy, iz)
				if v.solid.has(kk) and (iy == -7 or iy == 1 or iz == -2 or iz == 2):
					v.solid[kk] = ToolVox.CLOTH
	v.box(0, 5, 2, 4, 2, 4, ToolVox.PLASTIC)
	v.paint(1, 3, 4, 4, 2, 4, ToolVox.LABEL)
	v.paint(1, 3, 4, 4, 3, 3, ToolVox.PAINT_OCHRE)
	v.put(2, 4, 3, ToolVox.STEEL_DARK)
	v.paint(4, 5, 4, 4, 3, 4, ToolVox.GLASS_DARK)
	v.put(0, 4, 3, ToolVox.GLOW_RED)
	v.paint(0, 5, 2, 2, 4, 4, ToolVox.STEEL_DARK)
	for wx in range(-7, 0):
		v.put(wx, 2, 0, ToolVox.PAINT_RED)
		if wx < -2:
			v.put(wx, 3, 1, ToolVox.RUBBER)
	for wx in range(-7, 0):
		v.put(wx, 2, 1, ToolVox.PAINT_OCHRE)
	for wx in range(-6, 0):
		v.put(wx, 3, 0, ToolVox.GLASS_DARK)
	v.put(-8, -4, -1, ToolVox.BRASS)
	v.put(-8, -4, 0, ToolVox.BRASS)
	v.put(-8, -3, -1, ToolVox.STEEL_DARK)
	v.paint(6, 7, -7, 1, -2, -2, ToolVox.CLOTH)
	v.paint(6, 7, -7, 1, 2, 2, ToolVox.CLOTH)
	return v.build(parent, "C4WorldVox")


## Брошенная граната: та же «лимонка» с охристым пояском, стальной головкой, рычагом и кольцом.
static func make_grenade() -> Node3D:
	var root := Node3D.new()
	root.name = "GrenadeVoxModel"
	var cell := 0.028
	var v := ToolVox.new(cell, 151)
	for ix in range(-3, 4):
		for iy in range(-4, 5):
			for iz in range(-3, 4):
				if ix * ix + iy * iy + iz * iz <= 15:
					v.put(ix, iy, iz, ToolVox.PAINT_OLIVE)
	_shell_paint(v, -4, 4, -1, 1, -4, 4, ToolVox.PAINT_OCHRE)
	v.box(-1, 1, 5, 6, -1, 1, ToolVox.STEEL_DARK)
	v.box(-1, 1, 5, 5, 2, 6, ToolVox.STEEL)
	v.put(2, 6, -2, ToolVox.BRASS)
	v.put(2, 5, -2, ToolVox.BRASS)
	v.put(3, 6, -2, ToolVox.BRASS)
	v.build(root, "GrenadeWorldVox")
	return root


## Брошенный коктейль Молотова: та же стеклянная бутылка с этикеткой, фитилём и огоньком.
static func make_molotov() -> Node3D:
	var root := Node3D.new()
	root.name = "MolotovVoxModel"
	var cell := 0.016
	var v := ToolVox.new(cell, 157, Vector3(-0.5 * cell, -2.5 * cell, -0.5 * cell))
	for iy in range(-7, 3):
		for ix in range(-2, 3):
			for iz in range(-2, 3):
				if absi(ix) == 2 and absi(iz) == 2:
					continue
				if iy == -7 and (absi(ix) == 2 or absi(iz) == 2):
					continue
				v.put(ix, iy, iz, ToolVox.GLASS_DARK)
	for iy in range(3, 5):
		v.box(-1, 1, iy, iy, -1, 1, ToolVox.GLASS_DARK)
	for iy in range(5, 9):
		v.put(0, iy, 0, ToolVox.GLASS_DARK)
	_shell_paint(v, -2, 2, -3, 0, -2, 2, ToolVox.LABEL)
	v.put(0, 9, 0, ToolVox.CLOTH)
	v.put(0, 10, 0, ToolVox.GLOW_HOT)
	v.put(0, 11, 0, ToolVox.GLOW_ORANGE)
	v.build(root, "MolotovWorldVox")
	return root
