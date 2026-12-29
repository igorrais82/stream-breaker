class_name C4Charge
extends Node3D
## Заложенный заряд C-4: та же воксельная модель, что и C-4 в руках (ItemVoxModels.build_c4 —
## три брикета в промасленной бумаге, обвязка тёмной лентой, клавиатура с экраном, провода),
## только в мировом масштабе. Мигает красный светодиод, тикает зуммер.
## Локальная ось +Z направлена от поверхности (к наблюдателю), тыл модели на z≈0.

var _led_mat: StandardMaterial3D
var _t := 0.0
var _beep_cd := 0.0


func _ready() -> void:
	var mats: Dictionary = ItemVoxModels.build_c4(self, 0.02)
	_led_mat = mats.get(ToolVox.GLOW_RED, null) as StandardMaterial3D
	# Модель C-4 в руке повёрнута плашмя к камере; у заложенного заряда плоскость параллельна поверхности,
	# а детонатор с экраном должен смотреть наружу — для этого немного поворачиваем модель вокруг Z.
	rotation_degrees = Vector3(0.0, 0.0, 0.0)


func _process(delta: float) -> void:
	_t += delta
	if _led_mat != null:
		_led_mat.emission_energy_multiplier = 3.4 if fmod(_t, 1.0) < 0.5 else 0.35
	_beep_cd -= delta
	if _beep_cd <= 0.0:
		_beep_cd = rng_beep_delay()
		if is_inside_tree() and is_visible_in_tree():
			Sfx.play("c4_tick", -25.0, 1.0, 0.05, 0.5)


func rng_beep_delay() -> float:
	return 1.1 + _t * 0.17
