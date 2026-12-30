class_name VoxelWorld
extends Node3D
## Мелковоксельный разрушаемый мир (воксель 0.125 м, проектный блок 0.5 м = 4×4×4 кубика).
## - Статика хранится в cells (fine Vector3i -> material) и рендерится чанками 16×16×16 (2 м).
## - Для быстрой проверки опоры ведётся граф проектных блоков 0.5 м (block_counts):
##   BFS по блокам ~8 тыс. узлов вместо сотен тысяч вокселей.
## - Резка объёмом: carve_impact() (удар/взрыв сферой с избирательностью по твёрдости и бюджетом
##   энергии) и carve_bore() (луч/бур/пила — цилиндр вдоль направления с проникновением);
##   break_sphere() остался совместимой обёрткой над carve_impact().
## - Оторванные куски становятся DebrisBody-кластерами; при сильном контакте обломок крошит статику
##   в точке удара, крошится и раскалывается сам по трещине (контактное разрушение, как в Teardown).
## - Прогресс дома считается по мелким вокселям: выбитые статикой + оторванные обрушением.

const CELL := 0.125
const SUB := 4
## Узел графа связности/опоры (этап 3): 2×2×2 мелких вокселя = 0.25 м (половина проектного блока 0.5 м).
## Раньше связность считалась по блокам 0.5 м; теперь перевес и обрушение ловятся вдвое точнее,
## а дом/разрушение по-прежнему считаются в проектных блоках 0.5 м (house_blocks).
const LINK_SUB := 2
const CHUNK := 16
const MAX_DYNAMIC := 70
const CLUSTER_SIZE := 512
const OVERWEIGHT_CLUSTER := 176
const MAX_FIRES := 140
const FIRE_TICK := 0.16
const STABILITY_MARGIN := 0.5   # запас устойчивости в проектных блоках 0.5 м (0.25 м)
## Тот же запас 0.25 м в узлах связности 0.25 м: 0.5 блока × (SUB / LINK_SUB) = 1.0 узла.
const STABILITY_MARGIN_LINKS := 1.0
const FLOATER_MAX_CELLS := 260  # макс. размер «зависшего» куска, который отрывается локальной проверкой
const FLOATER_MARGIN := 5       # запас вокруг разрушенной зоны (в мелких вокселях 0.125 м), чтобы увидеть, за что кусок ещё держится

# --- Резка объёмом -------------------------------------------------------------
## Эталонная сила для совместимой обёртки break_sphere (селективность = сила / твёрдость).
const LEGACY_POWER := 2.5
## Сила инструментов для carve_impact (селективность по твёрдости материала).
const TOOL_POWER := {
	"hammer": 2.6, "mallet": 2.1, "jack": 3.3, "impact": 3.0,
	"drill": 2.5, "pistol": 2.5, "laser": 2.5, "chainsaw": 2.5, "thermite": 2.5,
	"c4": 2.5, "rpg": 2.5, "barrel": 2.5, "explosion": 2.5, "blast": 2.5,
	"crowbar": 2.2, "ak": 2.5, "grenade": 2.5, "molotov": 2.2,
}
## Энергия удара (Дж) для carve_impact по умолчанию.
const TOOL_ENERGY := {
	"hammer": 330.0, "mallet": 110.0, "jack": 900.0, "crowbar": 150.0,
}
## Энергия одного тика/выстрела лучевых инструментов (Дж) — работа резания carve_bore за такт.
const BORE_ENERGY := {
	"drill": 14.0, "pistol": 40.0, "laser": 12.0, "chainsaw": 14.0, "thermite": 55.0, "ak": 26.0,
}

# --- Контактное разрушение -----------------------------------------------------
const CONTACT_MIN_DV := 2.4              # минимальная потеря скорости (м/с), чтобы удар считался разрушительным
const CONTACT_FRACTURE_EFFICIENCY := 0.3 # доля кинетической энергии удара, уходящая в разрушение
const CONTACT_SELF_SHARE := 0.65         # доля энергии, которая крошит и раскалывает сам обломок
const CONTACT_STATIC_SHARE := 0.55       # доля энергии, которая достаётся статике в точке удара
const CONTACT_OTHER_SHARE := 0.5         # доля энергии для второго обломка при ударе тело-об-тело
const CONTACT_GROUND_SHARE := 0.8        # удар о некрошимую статику (земля, плиты): телу достаётся больше
const CONTACT_COOLDOWN_TICKS := 6        # пауза между событиями удара для одного тела (тики физики 60 Гц)
const CONTACT_SPAWN_GRACE_TICKS := 14    # «льготные» тики после появления тела (соседи ещё соприкасаются)
const CONTACT_MAX_PER_FRAME := 10        # сколько контактных событий обрабатываем за кадр
const CRACK_MIN_CELLS := 14              # тела меньше этого размера трещиной не раскалываем — только крошим
const CRACK_MIN_FRAGMENT := 6            # компоненты меньше этого числа вокселей рассыпаются в пыль, а не в тела
## Игровой прогресс «ДОМ РАЗРУШЕН»: 100% засчитывается, когда выбито/обрушено 25% вокселей дома
## (при мелкой сетке полный перебор всех 300–500 тыс. кубиков занял бы слишком много времени).
const PROGRESS_TARGET_RATIO := 0.25

const DIRS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]

var cells: Dictionary = {}            # fine Vector3i -> int (material)
var block_counts: Dictionary = {}     # узел связности 0.25 м Vector3i -> int (кол-во вокселей узла, 1..8)
## Тот же граф связности, но с целочисленным ключом узла (см. _link_key) — для быстрого BFS в _check_support.
var link_i: Dictionary = {}
## Супер-блоки 2 м (Vector3i(link >> 3) -> Array занятых Vector3i-узлов 0.25 м) — для быстрого поиска
## кандидатов воронки/взрыва без обхода сотен тысяч узлов (см. carve_impact).
var sur_links: Dictionary = {}
var _support_skip_accum := 0
var house_blocks: Dictionary = {}     # проектный блок 0.5 м Vector3i -> true (блоки дома для % разрушения)
var counting_house := false
var total_house := 0                  # мелкие воксели дома на старте
var destroyed_house := 0              # выбитые + обрушенные мелкие воксели дома
var destroyed_cells_total := 0

var chunk_nodes: Dictionary = {}      # Vector3i(chunk) -> StaticBody3D
var dirty_chunks: Dictionary = {}     # чанки, чью сетку/цвета/AO нужно перестроить
## Чанки, у которых изменился набор граней (нужна пересборка ConcavePolygonShape3D): только свой чанк
## и граничные соседи по одной оси; диагональным соседям достаточно перестроить цвет вершин (AO).
var dirty_collision_chunks: Dictionary = {}
## Запечённые базовые цвета вокселей чанка (Vector3i -> PackedColorArray 4096): пересчёт цвета
## (кирпич/доски/кровля/грязь) выполняется один раз, а не при каждой пересборке после удара.
var chunk_base_cols: Dictionary = {}
## Грубая карта укрытий от дождя: Vector2i(floor(x/4), floor(z/4)) -> максимальный y задетого вокселя.
var roof_dirty: Dictionary = {}
var roof_full_dirty := false
## Статистика последнего _rebuild_dirty (для профилировки/автотестов).
var last_rebuild_chunks := 0
var last_rebuild_collisions := 0
var last_rebuild_faces := 0
var last_rebuild_ms := 0.0
var dynamic_records: Array = []
var last_break_mats: Dictionary = {}
var last_carve: Dictionary = {}      # подробности последней резки: tool, count, energy, mats, depth
var fires: Dictionary = {}           # fine Vector3i -> {t, total, char, spread, char_frac}
var pending_contacts: Array = []     # события контактов от DebrisBody, ждущие обработки в _process
var contact_events := 0              # сколько контактных ударов обработано (статистика/автотесты)
var contact_static_cells := 0        # сколько статических вокселей выбито контактными ударами
var last_contact: Dictionary = {}    # последний обработанный удар (для отладки и автотестов)
var contact_debug := false           # печатать контакты тел (для отладки автотеста contact)

# Герметичная обшивка (самолёт): проектные блоки, разрушение которых означает разгерметизацию.
var breach_blocks: Dictionary = {}    # coarse block Vector3i -> true
var breach_hit_blocks: Dictionary = {} # coarse block Vector3i -> true (уже повреждённые)
var breach_pending: Dictionary = {}   # coarse block Vector3i -> true (повреждённые с прошлой проверки герметичности)
# Обломки в мировых координатах и наследование скорости носителя (самолёт в полёте):
# если задан debris_world_root, тела-обломки добавляются в него (мировые координаты) и получают
# дополнительную скорость от debris_velocity_provider.
var debris_world_root: Node = null
var debris_velocity_provider: Callable = Callable()
# Дополнительные опоры (например, фюзеляж самолёта на шасси): блоки, которые считаются стоящими на земле
# при проверке опоры/перевеса. Локальные координаты проектных блоков 0.5 м.
var extra_anchors: Dictionary = {}
# Материал стекла для этого воксельного мира (для самолёта — прозрачное авиационное стекло).
var glass_override: Material = null

var support_debug := false
var _support_pending := false
var _checking_support := false
var _support_last_ms := 0
var _support_timer_armed := false
## Проверка связности на узлах 0.25 м перебирает десятки тысяч узлов: при частых ударах/бурении
## запускаем её не чаще, чем раз в SUPPORT_MIN_INTERVAL_MS (промежуточные запросы схлопываются).
const SUPPORT_MIN_INTERVAL_MS := 120
## Большой граф (дом — 40–60 тыс. узлов 0.25 м) обходим порциями по 4000 узлов за кадр,
## чтобы проверка опоры не давала длинного фриза: BFS продолжается на следующих кадрах.
## Узлов графа опоры за кадр: после ускорения обхода (без словаря visited) 3000 узлов
## укладываются в ~10 мс на кадр — плавнее для Android при массовом обрушении (45 тыс. узлов за ~15 кадров).
const SUPPORT_SLICE_NODES := 3000
var _shape_cache: Dictionary = {}
var _phys_mat: PhysicsMaterial
var _fire_accum := 0.0
var _fire_rng := RandomNumberGenerator.new()
var _contact_sfx_ms := 0


func _ready() -> void:
	_phys_mat = PhysicsMaterial.new()
	_phys_mat.friction = 0.82
	_phys_mat.bounce = 0.02
	_fire_rng.seed = 7741


# ------------------------------------------------------------------ Построение (координаты проектных блоков 0.5 м)

func _block_of(c: Vector3i) -> Vector3i:
	return Vector3i(floori(c.x / float(SUB)), floori(c.y / float(SUB)), floori(c.z / float(SUB)))


## Узел связности 0.25 м (2×2×2 мелких вокселя) — для графа опоры и перевеса.
func _link_of(c: Vector3i) -> Vector3i:
	return Vector3i(floori(c.x / float(LINK_SUB)), floori(c.y / float(LINK_SUB)), floori(c.z / float(LINK_SUB)))


const LINK_OFFSET := 8192
const LINK_MASK := 32767
const LINK_DX := 1
const LINK_DY := 32768
const LINK_DZ := 1073741824


## Целочисленный ключ узла связности 0.25 м: (x+8192) | (y+8192)<<15 | (z+8192)<<30.
## Соседние узлы отличаются на LINK_DX / LINK_DY / LINK_DZ — BFS без Vector3i.
func _link_key(x: int, y: int, z: int) -> int:
	return (x + LINK_OFFSET) | ((y + LINK_OFFSET) << 15) | ((z + LINK_OFFSET) << 30)


func _inc_link(c: Vector3i) -> void:
	var lk := _link_of(c)
	var prev := int(block_counts.get(lk, 0))
	block_counts[lk] = prev + 1
	var ik := _link_key(lk.x, lk.y, lk.z)
	link_i[ik] = int(link_i.get(ik, 0)) + 1
	if prev == 0:
		# Новый занятый узел 0.25 м — добавляем в список своего супер-блока 2 м (быстрый поиск воронки).
		var sk := Vector3i(lk.x >> 3, lk.y >> 3, lk.z >> 3)
		var lst = sur_links.get(sk)
		if lst == null:
			sur_links[sk] = [lk]
		else:
			lst.append(lk)


func _dec_link(c: Vector3i) -> void:
	var lk := _link_of(c)
	var left := int(block_counts.get(lk, 0)) - 1
	var ik := _link_key(lk.x, lk.y, lk.z)
	if left <= 0:
		block_counts.erase(lk)
		link_i.erase(ik)
		var sk := Vector3i(lk.x >> 3, lk.y >> 3, lk.z >> 3)
		var lst = sur_links.get(sk)
		if lst != null:
			lst.erase(lk)
			if lst.is_empty():
				sur_links.erase(sk)
	else:
		block_counts[lk] = left
		link_i[ik] = left


func _rebuild_link_index() -> void:
	link_i.clear()
	sur_links.clear()
	for k in block_counts.keys():
		var v: Vector3i = k
		link_i[_link_key(v.x, v.y, v.z)] = int(block_counts[k])
		var sk := Vector3i(v.x >> 3, v.y >> 3, v.z >> 3)
		var lst = sur_links.get(sk)
		if lst == null:
			sur_links[sk] = [v]
		else:
			lst.append(v)


## Полная очистка графа связности (для тестовых миров / пересборки).
func clear_support_graph() -> void:
	block_counts.clear()
	link_i.clear()
	sur_links.clear()


## Помечает грязными чанки, в которые попадают воксели узла 0.25 м.
func _mark_link_dirty_chunks(lk: Vector3i) -> void:
	var fx0 := lk.x * LINK_SUB
	var fy0 := lk.y * LINK_SUB
	var fz0 := lk.z * LINK_SUB
	var x0 := floori(float(fx0) / float(CHUNK))
	var x1 := floori(float(fx0 + LINK_SUB - 1) / float(CHUNK))
	var y0 := floori(float(fy0) / float(CHUNK))
	var y1 := floori(float(fy0 + LINK_SUB - 1) / float(CHUNK))
	var z0 := floori(float(fz0) / float(CHUNK))
	var z1 := floori(float(fz0 + LINK_SUB - 1) / float(CHUNK))
	for cx in range(x0, x1 + 1):
		for cy in range(y0, y1 + 1):
			for cz in range(z0, z1 + 1):
				var ck := Vector3i(cx, cy, cz)
				dirty_chunks[ck] = true
				dirty_collision_chunks[ck] = true


func _note_breach_removed(c: Vector3i) -> void:
	if breach_blocks.is_empty():
		return
	var b := _block_of(c)
	if breach_blocks.has(b):
		breach_hit_blocks[b] = true
		breach_pending[b] = true


## Сброс запечённого цвета клетки в кеше чанка (если чанк уже строился) — цвет пересчитается при следующей сборке.
func _invalidate_cell_color(c: Vector3i) -> void:
	if chunk_base_cols.is_empty():
		return
	var cc := _chunk_coord(c)
	if not chunk_base_cols.has(cc):
		return
	var arr: PackedColorArray = chunk_base_cols[cc]
	var idx := posmod(c.x, CHUNK) + CHUNK * posmod(c.z, CHUNK) + CHUNK * CHUNK * posmod(c.y, CHUNK)
	arr[idx] = Color(0, 0, 0, 0)
	chunk_base_cols[cc] = arr


func _fill_block(b: Vector3i, mat: int) -> void:
	var ox := b.x * SUB
	var oy := b.y * SUB
	var oz := b.z * SUB
	for x in range(ox, ox + SUB):
		for y in range(oy, oy + SUB):
			for z in range(oz, oz + SUB):
				var c := Vector3i(x, y, z)
				if not cells.has(c):
					_inc_link(c)
				cells[c] = mat
				_invalidate_cell_color(c)


func _clear_block_fine(b: Vector3i) -> void:
	var ox := b.x * SUB
	var oy := b.y * SUB
	var oz := b.z * SUB
	for x in range(ox, ox + SUB):
		for y in range(oy, oy + SUB):
			for z in range(oz, oz + SUB):
				var c := Vector3i(x, y, z)
				if cells.has(c):
					cells.erase(c)
					_dec_link(c)
					_invalidate_cell_color(c)


## Заполняет проектный блок 0.5 м (4×4×4 мелких вокселя).
func set_cell(c: Vector3i, mat: int) -> void:
	_fill_block(c, mat)
	if counting_house:
		house_blocks[c] = true


## Одиночный мелкий воксель (координаты fine-сетки 0.125 м).
func set_cell_fine(c: Vector3i, mat: int) -> void:
	if counting_house:
		house_blocks[_block_of(c)] = true
	var had := cells.has(c)
	cells[c] = mat
	if not had:
		_inc_link(c)
	_invalidate_cell_color(c)


func has_cell_fine(c: Vector3i) -> bool:
	return cells.has(c)


func clear_cell_fine(c: Vector3i) -> void:
	if cells.erase(c):
		_dec_link(c)
		_invalidate_cell_color(c)


func clear_cell(c: Vector3i) -> void:
	_clear_block_fine(c)


func fill_box(a: Vector3i, b: Vector3i, mat: int) -> void:
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				set_cell(Vector3i(x, y, z), mat)


## Заливка произвольного параллелепипеда мелких вокселей (fine-координаты, включительно).
## Используется для детализированных моделей (самолёт 0.25 м = 2×2×2 мелких вокселя).
func fill_fine_box(a: Vector3i, b: Vector3i, mat: int) -> void:
	var x0 := mini(a.x, b.x)
	var x1 := maxi(a.x, b.x)
	var y0 := mini(a.y, b.y)
	var y1 := maxi(a.y, b.y)
	var z0 := mini(a.z, b.z)
	var z1 := maxi(a.z, b.z)
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				var c := Vector3i(x, y, z)
				if not cells.has(c):
					_inc_link(c)
				cells[c] = mat
				if counting_house:
					house_blocks[_block_of(c)] = true


## Удаление мелких вокселей в fine-координатах без учёта урона/обломков (только на этапе постройки).
func clear_fine_box(a: Vector3i, b: Vector3i) -> void:
	var x0 := mini(a.x, b.x)
	var x1 := maxi(a.x, b.x)
	var y0 := mini(a.y, b.y)
	var y1 := maxi(a.y, b.y)
	var z0 := mini(a.z, b.z)
	var z1 := maxi(a.z, b.z)
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				var c := Vector3i(x, y, z)
				if cells.erase(c):
					_dec_link(c)


func carve_box(a: Vector3i, b: Vector3i, mat: int = 0) -> void:
	for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			for z in range(mini(a.z, b.z), maxi(a.z, b.z) + 1):
				var bc := Vector3i(x, y, z)
				if mat <= 0:
					_clear_block_fine(bc)
				else:
					_fill_block(bc, mat)


func _mark_block_dirty_chunks(b: Vector3i) -> void:
	var x0 := floori(float(b.x * SUB) / float(CHUNK))
	var x1 := floori(float(b.x * SUB + SUB - 1) / float(CHUNK))
	var y0 := floori(float(b.y * SUB) / float(CHUNK))
	var y1 := floori(float(b.y * SUB + SUB - 1) / float(CHUNK))
	var z0 := floori(float(b.z * SUB) / float(CHUNK))
	var z1 := floori(float(b.z * SUB + SUB - 1) / float(CHUNK))
	for cx in range(x0, x1 + 1):
		for cy in range(y0, y1 + 1):
			for cz in range(z0, z1 + 1):
				var ck := Vector3i(cx, cy, cz)
				dirty_chunks[ck] = true
				dirty_collision_chunks[ck] = true
				# Блок могли перекрасить (set_cell) — сбрасываем запечённые цвета этого чанка.
				chunk_base_cols.erase(ck)
	# Блок 4×4×4 вокселей = ровно одна колонка грубой карты укрытий 0.5 м: пересчитать её высоту
	# (постройка/снос сверху). Подсказка — верх блока, чтобы скан начал выше новых вокселей.
	var rk := Vector2i(b.x, b.z)
	var hint := (b.y + 1) * SUB
	if hint > int(roof_dirty.get(rk, -1)):
		roof_dirty[rk] = hint


func finalize_initial_build() -> void:
	destroyed_house = 0
	destroyed_cells_total = 0
	total_house = 0
	fires.clear()
	dirty_chunks.clear()
	dirty_collision_chunks.clear()
	chunk_base_cols.clear()
	roof_dirty.clear()
	roof_full_dirty = false
	for c_key in cells.keys():
		var c: Vector3i = c_key
		if house_blocks.has(_block_of(c)):
			total_house += 1
	for lk_key in block_counts.keys():
		var lk: Vector3i = lk_key
		_mark_link_dirty_chunks(lk)
	_rebuild_dirty()


# ------------------------------------------------------------------ Чанки 16×16×16 (2 м)

func _chunk_coord(c: Vector3i) -> Vector3i:
	return Vector3i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK)), floori(c.z / float(CHUNK)))


func _mark_cell_dirty(c: Vector3i) -> void:
	# Отсечение невидимой работы: сетка/AO чанка зависят от соседей только на его границе.
	# Для внутреннего вокселя перестраивается ровно один чанк (2×2×2 м) вместо семи соседних,
	# а коллизия — только у своего чанка и граничных соседей по одной оси (у диагональных меняется лишь AO-цвет).
	var cc := _chunk_coord(c)
	dirty_chunks[cc] = true
	dirty_collision_chunks[cc] = true
	var lx := posmod(c.x, CHUNK)
	var ly := posmod(c.y, CHUNK)
	var lz := posmod(c.z, CHUNK)
	if lx != 0 and lx != CHUNK - 1 and ly != 0 and ly != CHUNK - 1 and lz != 0 and lz != CHUNK - 1:
		pass
	else:
		var bx := -1 if lx == 0 else (1 if lx == CHUNK - 1 else 0)
		var by := -1 if ly == 0 else (1 if ly == CHUNK - 1 else 0)
		var bz := -1 if lz == 0 else (1 if lz == CHUNK - 1 else 0)
		var xs: Array = [0, bx] if bx != 0 else [0]
		var ys: Array = [0, by] if by != 0 else [0]
		var zs: Array = [0, bz] if bz != 0 else [0]
		for ox in xs:
			for oy in ys:
				for oz in zs:
					if ox == 0 and oy == 0 and oz == 0:
						continue
					var nc := Vector3i(cc.x + int(ox), cc.y + int(oy), cc.z + int(oz))
					dirty_chunks[nc] = true
					# Грани меняются только у соседа через общую грань (одна ненулевая ось).
					if absi(int(ox)) + absi(int(oy)) + absi(int(oz)) == 1:
						dirty_collision_chunks[nc] = true
	# Грубая карта укрытий от дождя (0.5 м): отмечаем задетую колонку и её верхнюю точку.
	var rk := Vector2i(c.x >> 2, c.z >> 2)
	var prev_y := int(roof_dirty.get(rk, -1))
	if c.y > prev_y:
		roof_dirty[rk] = c.y


func _create_chunk_node(cc: Vector3i) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Chunk_%d_%d_%d" % [cc.x, cc.y, cc.z]
	body.position = Vector3(cc) * float(CHUNK) * CELL
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("voxel_world", self)
	body.set_meta("chunk", cc)
	body.set_meta("is_static_voxel", true)

	var mi := MeshInstance3D.new()
	mi.name = "Opaque"
	mi.material_override = VoxelMaterials.structure_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	body.add_child(mi)

	var gi := MeshInstance3D.new()
	gi.name = "Glass"
	gi.material_override = glass_override if glass_override != null else VoxelMaterials.glass_material()
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(gi)

	var cs := CollisionShape3D.new()
	cs.name = "Col"
	body.add_child(cs)
	add_child(body)
	return body


func _rebuild_dirty() -> void:
	if dirty_chunks.is_empty():
		return
	var _rb_t0 := Time.get_ticks_usec()
	var _rb_chunks := 0
	var _rb_cols := 0
	var _rb_faces := 0
	var keys := dirty_chunks.keys()
	dirty_chunks.clear()
	var col_dirty := dirty_collision_chunks
	dirty_collision_chunks = {}
	for cc_key in keys:
		var cc: Vector3i = cc_key
		var bx := cc.x * CHUNK
		var by := cc.y * CHUNK
		var bz := cc.z * CHUNK
		# Быстрый сбор чанка: 4096 материалов + занятость 18³ с рамкой в 1 воксель.
		var mat_arr := PackedByteArray()
		mat_arr.resize(CHUNK * CHUNK * CHUNK)
		mat_arr.fill(0)
		var occ := PackedByteArray()
		occ.resize(VoxelMesher.OCC * VoxelMesher.OCC * VoxelMesher.OCC)
		occ.fill(0)
		var present := 0
		for ly in range(-1, CHUNK + 1):
			var gy := by + ly
			for lz in range(-1, CHUNK + 1):
				var gz = bz + lz
				var occ_row := (lz + 1) + VoxelMesher.OCC * (ly + 1)
				var inner_ok := ly >= 0 and ly < CHUNK and lz >= 0 and lz < CHUNK
				for lx in range(-1, CHUNK + 1):
					var m = cells.get(Vector3i(bx + lx, gy, gz))
					if m != null:
						occ[(lx + 1) + VoxelMesher.OCC * occ_row] = 1
						if inner_ok and lx >= 0 and lx < CHUNK:
							mat_arr[lx + CHUNK * lz + CHUNK * CHUNK * ly] = int(m)
							present += 1
		if present == 0:
			chunk_base_cols.erase(cc)
			if chunk_nodes.has(cc):
				var old_body: StaticBody3D = chunk_nodes[cc]
				chunk_nodes.erase(cc)
				old_body.queue_free()
			continue
		var ccache: PackedColorArray = chunk_base_cols.get(cc, PackedColorArray())
		var res := VoxelMesher.build_chunk(mat_arr, occ, Vector3(cc) * float(CHUNK), ccache)
		chunk_base_cols[cc] = res["base_cols"]
		var body: StaticBody3D = chunk_nodes.get(cc)
		var body_new := false
		if body == null or not is_instance_valid(body):
			body = _create_chunk_node(cc)
			chunk_nodes[cc] = body
			body_new = true
		var mi: MeshInstance3D = body.get_node("Opaque")
		var gi: MeshInstance3D = body.get_node("Glass")
		var cs: CollisionShape3D = body.get_node("Col")
		mi.mesh = res["opaque"]
		gi.mesh = res["glass"]
		_rb_chunks += 1
		_rb_faces += (res["faces"] as PackedVector3Array).size() / 3
		# Коллизия (тримеш ConcavePolygonShape3D) пересобирается не для каждого перестроенного чанка:
		# диагональным соседям, у которых изменился только AO-цвет, старая форма оставляется как есть.
		if body_new or col_dirty.has(cc) or cs.shape == null:
			var faces: PackedVector3Array = res["faces"]
			if faces.is_empty():
				cs.shape = null
			else:
				var shape := ConcavePolygonShape3D.new()
				shape.backface_collision = true
				shape.set_faces(faces)
				cs.shape = shape
				_rb_cols += 1
	last_rebuild_chunks = _rb_chunks
	last_rebuild_collisions = _rb_cols
	last_rebuild_faces = _rb_faces
	last_rebuild_ms = float(Time.get_ticks_usec() - _rb_t0) / 1000.0


func world_to_cell(world_pos: Vector3) -> Vector3i:
	var p := to_local(world_pos)
	return Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))


func cell_center_local(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL


func cell_world_center(c: Vector3i) -> Vector3:
	return to_global(cell_center_local(c))


# ------------------------------------------------------------------ Разрушение

func _cell_noise(c: Vector3i) -> float:
	var n := ((c.x * 73856093) ^ (c.y * 19349663) ^ (c.z * 83492791)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 1023) / 1023.0


## Проверка 8 вокселей одного занятого узла 0.25 м при поиске кандидатов воронки/взрыва.
func _carve_scan_block(b: Vector3i, c_local: Vector3, half_cell: Vector3, radius: float, ragged: float, p_tool: float, tool: String, glass_bonus: float, candidates: Array) -> void:
	var base_c := b * LINK_SUB
	for oy in LINK_SUB:
		for oz in LINK_SUB:
			for ox in LINK_SUB:
				var c := Vector3i(base_c.x + ox, base_c.y + oy, base_c.z + oz)
				var m = cells.get(c)
				if m == null:
					continue
				var mat: int = int(m)
				var r_eff := radius * _carve_selectivity(tool, mat, p_tool, glass_bonus)
				var d := (Vector3(c) * CELL + half_cell - c_local).length()
				if d > r_eff * (1.0 + 0.5 * ragged) + 0.0001:
					continue
				if d <= r_eff * (1.0 - ragged * 0.5 + ragged * _cell_noise(c)):
					candidates.append([d / maxf(r_eff, 0.001), c, mat])


## Совместимая обёртка «взрыв сферой»: без бюджета энергии и с эталонной силой 2.5,
## поэтому форма воронки и баланс взрывов остались прежними.
func break_sphere(world_center: Vector3, radius: float, tool: String = "hammer", ragged: float = 0.3, emit_event: bool = true, skip_support: bool = false, glass_bonus: float = 1.35) -> int:
	return carve_impact(world_center, radius, tool, ragged, LEGACY_POWER, 1.0e30, glass_bonus, emit_event, skip_support)


## Удар инструментом (кувалда/молоток/домкрат): сила и энергия берутся из TOOL_POWER/TOOL_ENERGY
## и масштабируются уровнями инструмента и разрушаемостью стримера.
func carve_tool_impact(world_center: Vector3, radius: float, tool: String, ragged: float = 0.3, power_mult: float = 1.0, energy_mult: float = 1.0, emit_event: bool = true, skip_support: bool = false) -> int:
	var p_tool := float(TOOL_POWER.get(tool, LEGACY_POWER)) * power_mult
	var e_tool := float(TOOL_ENERGY.get(tool, 300.0)) * energy_mult
	return carve_impact(world_center, radius, tool, ragged, p_tool, e_tool, 1.35, emit_event, skip_support)


## Тик/выстрел лучевого инструмента: энергия из BORE_ENERGY, масштабируется уровнями и стримером.
func carve_tool_bore(world_start: Vector3, dir: Vector3, max_length: float, radius: float, tool: String, power_mult: float = 1.0, energy_mult: float = 1.0, emit_event: bool = true, skip_support: bool = false) -> int:
	var e := float(BORE_ENERGY.get(tool, 10.0)) * energy_mult
	return carve_bore(world_start, dir, max_length, radius, tool, e, float(TOOL_POWER.get(tool, LEGACY_POWER)) * power_mult, emit_event, skip_support)


## Отношение силы инструмента к твёрдости материала с поправками на конкретный инструмент.
## При эталонной силе 2.5 совпадает с прежними коэффициентами BREAK_FACTOR.
func _carve_ratio(tool: String, mat: int, p_tool: float) -> float:
	var p := p_tool
	# Взрыв не «испаряет» крону и забор целиком: часть остаётся и загорается.
	if tool == "c4" or tool == "rpg" or tool == "barrel" or tool == "explosion" or tool == "blast":
		if mat == VoxelMaterials.Mat.LEAVES:
			p *= 0.92
		elif mat == VoxelMaterials.Mat.FENCE:
			p *= 0.85
	# Бензопила любит дерево и не любит бетон; терморез прожигает камень и бетон.
	elif tool == "chainsaw":
		if mat == VoxelMaterials.Mat.WOOD or mat == VoxelMaterials.Mat.WOOD_DARK or mat == VoxelMaterials.Mat.DECK or mat == VoxelMaterials.Mat.FENCE:
			p *= 1.35
		elif mat == VoxelMaterials.Mat.CONCRETE or mat == VoxelMaterials.Mat.STONE or mat == VoxelMaterials.Mat.BRICK_DARK:
			p *= 0.55
	elif tool == "thermite":
		if mat == VoxelMaterials.Mat.CONCRETE or mat == VoxelMaterials.Mat.STONE or mat == VoxelMaterials.Mat.BRICK_DARK:
			p *= 1.25
	return p / VoxelMaterials.hardness(mat)


## Селективность для сферической резки/удара: во сколько раз радиус воронки в этом материале
## больше/меньше эталонного радиуса. Мягкое и хрупкое крошится шире, твёрдое — узкой воронкой.
func _carve_selectivity(tool: String, mat: int, p_tool: float, glass_bonus: float = 1.35) -> float:
	if mat == VoxelMaterials.Mat.GLASS:
		return clampf(glass_bonus, 0.2, 1.6)
	return clampf(_carve_ratio(tool, mat, p_tool), 0.3, 1.6)


## Селективность для лучевой резки: канал в твёрдом материале лишь немного уже, чем в мягком
## (разницу в стойкости там решает энергия резания toughness * hardness, см. carve_bore).
func _bore_selectivity(tool: String, mat: int, p_tool: float) -> float:
	return clampf(0.72 + 0.3 * _carve_ratio(tool, mat, p_tool), 0.72, 1.3)


## Резка объёмом — удар/взрыв сферой. Работает в два слоя:
##  1) форма: воксель попадает в воронку, если расстояние до центра <= radius * селективность(материал)
##     с шумом по краю (ragged) — мягкое и хрупкое крошится шире, бетон и камень — узкой воронкой;
##  2) энергия: каждый выбитый воксель стоит VoxelMaterials.toughness(mat) джоулей; когда бюджет
##     исчерпан, воронка останавливается (сначала выбивается центр, потом края).
## power <= 0 — взять силу инструмента из TOOL_POWER; energy < 0 — из TOOL_ENERGY; energy >= 1e20 — без предела.
## Возвращает число выбитых вокселей (включая оторванные зависшие кубики).
func carve_impact(world_center: Vector3, radius: float, tool: String = "hammer", ragged: float = 0.3, power: float = -1.0, energy: float = -1.0, glass_bonus: float = 1.35, emit_event: bool = true, skip_support: bool = false) -> int:
	var p_tool := power if power > 0.0 else float(TOOL_POWER.get(tool, LEGACY_POWER))
	var budget := energy if energy >= 0.0 else float(TOOL_ENERGY.get(tool, 1.0e30))
	var c_local := to_local(world_center)
	var c_cell := Vector3i(floori(c_local.x / CELL), floori(c_local.y / CELL), floori(c_local.z / CELL))
	var frac := c_local - Vector3(c_cell) * CELL
	var half_cell := Vector3(0.5, 0.5, 0.5) * CELL
	var _tp0 := Time.get_ticks_usec()
	# Селективность ограничена сверху 1.6 — это и есть максимальный радиус поиска.
	# Вместо обхода всего куба вокселей (для взрыва это десятки тысяч ячеек) идём по занятым
	# узлам 0.25 м (block_counts) и уже внутри них проверяем 8 вокселей — взрыв перестаёт «вешать» игру.
	var limit_budget := budget < 1.0e20
	var candidates: Array = []
	if block_counts.is_empty():
		var reach_cells := ceili(radius * 1.6 / CELL) + 1
		for dx in range(-reach_cells, reach_cells + 1):
			for dy in range(-reach_cells, reach_cells + 1):
				for dz in range(-reach_cells, reach_cells + 1):
					var c := c_cell + Vector3i(dx, dy, dz)
					var m = cells.get(c)
					if m == null:
						continue
					var mat: int = int(m)
					var r_eff := radius * _carve_selectivity(tool, mat, p_tool, glass_bonus)
					var d := (Vector3(dx, dy, dz) * CELL + half_cell - frac).length()
					if d > r_eff * (1.0 + 0.5 * ragged) + 0.0001:
						continue
					if d <= r_eff * (1.0 - ragged * 0.5 + ragged * _cell_noise(c)):
						candidates.append([d / maxf(r_eff, 0.001), c, mat])
	else:
		if sur_links.is_empty():
			_rebuild_link_index()
		var reach_world := radius * 1.6 * (1.0 + 0.5 * ragged) + CELL * 1.5
		var r_cells := reach_world / CELL
		var center_cc := c_local / CELL
		# Супер-блок 2 м = 8×8×8 узлов 0.25 м = 16 клеток по ребру.
		var sscale := 1.0 / float(LINK_SUB * 8)
		var smin := Vector3i(floori((center_cc.x - r_cells) * sscale), floori((center_cc.y - r_cells) * sscale), floori((center_cc.z - r_cells) * sscale))
		var smax := Vector3i(floori((center_cc.x + r_cells) * sscale), floori((center_cc.y + r_cells) * sscale), floori((center_cc.z + r_cells) * sscale))
		var bscale := 1.0 / float(LINK_SUB)
		var bmin := Vector3i(floori((center_cc.x - r_cells) * bscale), floori((center_cc.y - r_cells) * bscale), floori((center_cc.z - r_cells) * bscale))
		var bmax := Vector3i(floori((center_cc.x + r_cells) * bscale), floori((center_cc.y + r_cells) * bscale), floori((center_cc.z + r_cells) * bscale))
		for sz in range(smin.z, smax.z + 1):
			for sy in range(smin.y, smax.y + 1):
				for sx in range(smin.x, smax.x + 1):
					var lst = sur_links.get(Vector3i(sx, sy, sz))
					if lst == null:
						continue
					for b3 in lst:
						var b: Vector3i = b3
						if b.x < bmin.x or b.x > bmax.x or b.y < bmin.y or b.y > bmax.y or b.z < bmin.z or b.z > bmax.z:
							continue
						_carve_scan_block(b, c_local, half_cell, radius, ragged, p_tool, tool, glass_bonus, candidates)
	var _tp1 := Time.get_ticks_usec()
	var removed: Array = []
	var mats := {}
	var sum_local := Vector3.ZERO
	var spent := 0.0
	if limit_budget and candidates.size() > 1:
		candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var _tp2 := Time.get_ticks_usec()
	var lo := Vector3i(0x3fffffff, 0x3fffffff, 0x3fffffff)
	var hi := Vector3i(-0x3fffffff, -0x3fffffff, -0x3fffffff)
	for item in candidates:
		var mat: int = item[2]
		if limit_budget:
			var cost := VoxelMaterials.toughness(mat)
			if cost > budget:
				break
			budget -= cost
			spent += cost
		var c: Vector3i = item[1]
		removed.append(c)
		mats[mat] = int(mats.get(mat, 0)) + 1
		sum_local += cell_center_local(c)
		lo = Vector3i(mini(lo.x, c.x), mini(lo.y, c.y), mini(lo.z, c.z))
		hi = Vector3i(maxi(hi.x, c.x), maxi(hi.y, c.y), maxi(hi.z, c.z))
	last_carve = {"tool": tool, "count": removed.size(), "energy": spent, "mats": mats, "radius": radius}
	if removed.is_empty():
		return 0
	var _tp3 := Time.get_ticks_usec()
	var _cres := _commit_carve(removed, mats, sum_local, tool, emit_event, skip_support, lo, hi)
	if OS.get_environment("SB_EXPLODE_PROFILE") != "" and removed.size() > 150:
		var _tp4 := Time.get_ticks_usec()
		print("CAND_PROF tool=%s scan=%.1fms collect=%.1fms commit=%.1fms printf=%.1fms cand=%d rem=%d" % [tool, float(_tp1 - _tp0) / 1000.0, float(_tp3 - _tp1) / 1000.0, float(_tp4 - _tp3) / 1000.0, float(last_carve.get("prof_printf_ms", 0.0)), candidates.size(), removed.size()])
	return _cres


## Резка лучом/буром/пилой: канал вдоль dir от world_start длиной до max_length и радиусом radius.
## Кандидаты (воксели в цилиндре вокруг луча) перебираются от начала луча; каждый выбитый воксель
## стоит VoxelMaterials.toughness(mat) джоулей. Эффективный радиус канала зависит от твёрдости:
## мягкое пробивается шире и насквозь, твёрдое сужает канал и останавливает выработку.
## Поэтому пистолетный выстрел проходит навылет стекло и штукатурку, вязнет в кирпиче и оставляет
## царапину на бетоне; дрель/пила/лазер за каждый тик углубляют канал на несколько сантиметров.
## Результат (глубина, потраченная энергия, материалы) — в last_carve.
func carve_bore(world_start: Vector3, dir: Vector3, max_length: float, radius: float, tool: String = "drill", energy: float = 50.0, power: float = -1.0, emit_event: bool = true, skip_support: bool = true) -> int:
	if dir.length_squared() < 0.000001 or max_length <= 0.0 or radius <= 0.0:
		return 0
	var dir_l := dir.normalized()
	var p_tool := power if power > 0.0 else float(TOOL_POWER.get(tool, LEGACY_POWER))
	var start_l := to_local(world_start)
	var end_l := start_l + dir_l * max_length
	var r_max := radius * 1.3 + CELL
	var pad := Vector3(r_max, r_max, r_max)
	var lo_f := Vector3(minf(start_l.x, end_l.x), minf(start_l.y, end_l.y), minf(start_l.z, end_l.z)) - pad
	var hi_f := Vector3(maxf(start_l.x, end_l.x), maxf(start_l.y, end_l.y), maxf(start_l.z, end_l.z)) + pad
	var lo := Vector3i(floori(lo_f.x / CELL), floori(lo_f.y / CELL), floori(lo_f.z / CELL))
	var hi := Vector3i(floori(hi_f.x / CELL), floori(hi_f.y / CELL), floori(hi_f.z / CELL))
	var t0 := -CELL * 1.5
	var t1 := max_length + CELL * 0.5
	var candidates: Array = []
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				var c := Vector3i(x, y, z)
				var m = cells.get(c)
				if m == null:
					continue
				var mat: int = int(m)
				var r_eff := radius * _bore_selectivity(tool, mat, p_tool)
				var cc := cell_center_local(c)
				var rel := cc - start_l
				var t_along := rel.dot(dir_l)
				if t_along < t0 or t_along > t1:
					continue
				var perp := (rel - dir_l * t_along).length()
				if perp > r_eff:
					continue
				# Сначала вдоль луча, внутри одного слоя — ближе к оси.
				candidates.append([t_along + perp * 0.35, c, mat])
	var budget := energy
	var removed: Array = []
	var mats := {}
	var sum_local := Vector3.ZERO
	var spent := 0.0
	var depth := 0.0
	var lo_r := Vector3i(0x3fffffff, 0x3fffffff, 0x3fffffff)
	var hi_r := Vector3i(-0x3fffffff, -0x3fffffff, -0x3fffffff)
	if not candidates.is_empty():
		candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for item in candidates:
			var mat: int = item[2]
			# Работа резания: вязкость материала; твёрдость уже сузила канал (см. _bore_selectivity).
			var cost := VoxelMaterials.toughness(mat)
			if cost > budget:
				break
			budget -= cost
			spent += cost
			var c: Vector3i = item[1]
			removed.append(c)
			mats[mat] = int(mats.get(mat, 0)) + 1
			sum_local += cell_center_local(c)
			depth = maxf(depth, (cell_center_local(c) - start_l).dot(dir_l))
			lo_r = Vector3i(mini(lo_r.x, c.x), mini(lo_r.y, c.y), mini(lo_r.z, c.z))
			hi_r = Vector3i(maxi(hi_r.x, c.x), maxi(hi_r.y, c.y), maxi(hi_r.z, c.z))
	last_carve = {"tool": tool, "count": removed.size(), "energy": spent, "mats": mats, "depth": depth}
	if removed.is_empty():
		return 0
	return _commit_carve(removed, mats, sum_local, tool, emit_event, skip_support, lo_r, hi_r)


## Тихая эрозия вокселей (разгерметизация салона: предметы рассыпаются в кубики): без урона, событий и
## обвалов — только чистка клеток, графа связности и перестройка затронутых чанков. Возвращает число удалённых.
func erode_cells(cell_list: Array) -> int:
	if cell_list.is_empty():
		return 0
	var removed := 0
	for ck in cell_list:
		var c: Vector3i = ck
		if cells.erase(c):
			_dec_link(c)
			if not fires.is_empty():
				fires.erase(c)
			_mark_cell_dirty(c)
			removed += 1
	if removed > 0:
		_rebuild_dirty()
	return removed


## Общая часть резки: убирает воксели из мира, обновляет блоки/огонь/статистику, отмечает грязные чанки,
## отрывает зависшие кубики вокруг пролома, пересобирает чанки и шлёт события.
func _commit_carve(removed: Array, mats: Dictionary, sum_local: Vector3, tool: String, emit_event: bool, skip_support: bool, lo: Vector3i, hi: Vector3i) -> int:
	var _c0 := Time.get_ticks_usec()
	var rem_blocks := {}
	for c_key in removed:
		var c: Vector3i = c_key
		cells.erase(c)
		_dec_link(c)
		if not fires.is_empty():
			fires.erase(c)
		_note_breach_removed(c)
		var b := _block_of(c)
		rem_blocks[b] = int(rem_blocks.get(b, 0)) + 1
	for b_key in rem_blocks.keys():
		var b: Vector3i = b_key
		var cnt: int = int(rem_blocks[b])
		if house_blocks.has(b):
			destroyed_house += cnt
	for c_key in removed:
		_mark_cell_dirty(c_key)
	destroyed_cells_total += removed.size()
	last_break_mats = mats
	# Сначала немедленно отрываем крупные куски, отрезанные от опоры этим ударом (крыло, верхушка дерева,
	# кусок стены) — они падают в этом же кадре, не дожидаясь полной проверки связности.
	# Затем отрываем мелкие «зависшие» кубики вокруг пролома и перестраиваем затронутые чанки.
	var prof := OS.get_environment("SB_EXPLODE_PROFILE") != "" and removed.size() > 150
	var p0 := Time.get_ticks_usec()
	if not skip_support:
		_immediate_detach_after_cut(removed)
	var p1 := Time.get_ticks_usec()
	var floaters := _sweep_region(lo, hi, FLOATER_MARGIN)
	var p2 := Time.get_ticks_usec()
	_rebuild_dirty()
	var p3 := Time.get_ticks_usec()
	if emit_event:
		var avg_world := to_global(sum_local / float(maxi(1, removed.size())))
		Events.voxels_destroyed.emit(removed.size(), tool, avg_world, mats)
		_emit_carve_fx(removed, mats, tool, avg_world)
	var p4 := Time.get_ticks_usec()
	var _pt0 := Time.get_ticks_usec()
	if prof:
		print("CARVE_PROF tool=%s removed=%d detach=%.1fms sweep=%.1fms rebuild=%.1fms fx=%.1fms total=%.1fms all=%.1fms" % [tool, removed.size(), float(p1 - p0) / 1000.0, float(p2 - p1) / 1000.0, float(p3 - p2) / 1000.0, float(p4 - p3) / 1000.0, float(p4 - p0) / 1000.0, float(p4 - _c0) / 1000.0])
		last_carve["prof_printf_ms"] = float(Time.get_ticks_usec() - _pt0) / 1000.0
	if not skip_support:
		# Лучевые инструменты бьют несколько раз в секунду: копим выбитое и запускаем тяжёлую проверку
		# связности 0.25 м, только когда накопится заметный объём (для ударов и взрывов — сразу).
		if tool == "drill" or tool == "laser" or tool == "chainsaw" or tool == "thermite":
			_support_skip_accum += removed.size() + floaters
			if _support_skip_accum >= 12:
				_support_skip_accum = 0
				queue_support_check()
		else:
			_support_skip_accum = 0
			queue_support_check()
	return removed.size() + floaters


## Событие для визуальных эффектов: центр пролома, материалы и точки осыпания.
## Точка осыпания — выбитая ячейка под оставшимся твёрдым вокселем: с её потолка сыплется крошка.
func _emit_carve_fx(removed: Array, mats: Dictionary, tool: String, avg_world: Vector3) -> void:
	var n := removed.size()
	if n == 0 or mats.is_empty():
		return
	var pts: Array = []
	var stride := maxi(1, n / 28)
	var idx := 0
	for c_key in removed:
		idx += 1
		if idx % stride != 0:
			continue
		if pts.size() >= 28:
			break
		var c: Vector3i = c_key
		var above := c + Vector3i(0, 1, 0)
		if not cells.has(above):
			continue
		var src_mat: int = int(cells[above])
		var wp := to_global(Vector3((float(c.x) + 0.5) * CELL, float(c.y + 1) * CELL, (float(c.z) + 0.5) * CELL))
		pts.append({"p": wp, "mat": src_mat})
	Events.carve_fx.emit(avg_world, tool, mats.duplicate(), pts, n)


# ------------------------------------------------------------------ Запись момента (снимок состояния)

## Снимок состояния мира для режима песочницы: все воксели (упакованные координаты + материалы),
## очаги огня, обломки с их позами и скоростями, счётчики разрушения и множители C-4.
## Дальше снимок сохраняется на диск (main.gd) и может быть загружен обратно в свежий мир.
func capture_snapshot() -> Dictionary:
	var n := cells.size()
	var coords := PackedInt32Array()
	coords.resize(n * 3)
	var mats := PackedByteArray()
	mats.resize(n)
	var i := 0
	for c_key in cells.keys():
		var c: Vector3i = c_key
		coords[i * 3] = c.x
		coords[i * 3 + 1] = c.y
		coords[i * 3 + 2] = c.z
		mats[i] = int(cells[c_key]) & 0xFF
		i += 1
	var fires_snap: Array = []
	for f_key in fires.keys():
		var fc: Vector3i = f_key
		var f: Dictionary = fires[f_key]
		fires_snap.append([fc.x, fc.y, fc.z, float(f.get("t", 1.0)), float(f.get("total", 1.0)), bool(f.get("char", false)), float(f.get("spread", 0.1)), float(f.get("char_frac", 0.36))])
	var dyn: Array = []
	for rec in dynamic_records:
		var rb = rec["rb"]
		if not is_instance_valid(rb) or not rb.has_meta("cluster_cells"):
			continue
		var cc: Dictionary = rb.get_meta("cluster_cells")
		if cc.is_empty():
			continue
		dyn.append({
			"cells": cc.duplicate(),
			"xf": rb.transform,
			"vel": rb.linear_velocity,
			"ang": rb.angular_velocity,
			"age": float(rec.get("age", 0.0)),
			"tiny_ttl": float(rb.get_meta("tiny_ttl", -1.0)),
		})
	return {
		"cells_n": n, "coords": coords, "mats": mats,
		"fires": fires_snap, "dyn": dyn,
		"destroyed_cells_total": destroyed_cells_total,
		"destroyed_house": destroyed_house,
	}


## Заменяет содержимое мира снимком. Вызывается сразу после свежей загрузки той же карты.
## Пересобирает только изменившиеся чанки (сравнение с текущей сеткой), возвращает обломки и огонь.
func apply_snapshot(snap: Dictionary) -> void:
	# 1. Убираем старые обломки и очаги.
	for rec in dynamic_records:
		var old_rb = rec["rb"]
		if is_instance_valid(old_rb):
			old_rb.queue_free()
	dynamic_records.clear()
	pending_contacts.clear()
	fires.clear()
	# 2. Новая сетка из снимка.
	var coords: PackedInt32Array = snap.get("coords", PackedInt32Array())
	var mats: PackedByteArray = snap.get("mats", PackedByteArray())
	var n: int = mini(int(coords.size() / 3), mats.size())
	var new_cells: Dictionary = {}
	for i in n:
		new_cells[Vector3i(coords[i * 3], coords[i * 3 + 1], coords[i * 3 + 2])] = int(mats[i])
	# 3. Грязными помечаем только изменившиеся чанки (и соседние — из-за граней/AO).
	dirty_chunks.clear()
	dirty_collision_chunks.clear()
	chunk_base_cols.clear()
	roof_dirty.clear()
	roof_full_dirty = true
	for c_key in cells.keys():
		var c: Vector3i = c_key
		if new_cells.get(c) != cells[c]:
			_mark_cell_dirty(c)
	for c_key in new_cells.keys():
		if not cells.has(c_key):
			_mark_cell_dirty(c_key)
	cells = new_cells
	# 4. Счётчики узлов связности 0.25 м и разрушения.
	block_counts.clear()
	link_i.clear()
	for c_key in cells.keys():
		var lk := _link_of(c_key)
		block_counts[lk] = int(block_counts.get(lk, 0)) + 1
	_rebuild_link_index()
	destroyed_cells_total = int(snap.get("destroyed_cells_total", destroyed_cells_total))
	destroyed_house = int(snap.get("destroyed_house", 0))
	# 5. Огонь (только на существующих вокселях).
	for f_entry in snap.get("fires", []):
		var fa: Array = f_entry
		var fc := Vector3i(int(fa[0]), int(fa[1]), int(fa[2]))
		if cells.has(fc):
			fires[fc] = {"t": float(fa[3]), "total": float(fa[4]), "char": bool(fa[5]), "spread": float(fa[6]), "char_frac": float(fa[7])}
	last_break_mats = {}
	last_carve = {}
	_rebuild_dirty()
	# 6. Возвращаем обломки с их позами и скоростями.
	for d_entry in snap.get("dyn", []):
		var d: Dictionary = d_entry
		var dc: Dictionary = d.get("cells", {})
		if dc.is_empty():
			continue
		var rb := _spawn_dynamic(dc.duplicate(), d.get("vel", Vector3.ZERO), d.get("ang", Vector3.ZERO), false)
		if rb != null:
			rb.transform = d.get("xf", rb.transform)
			rb.set_meta("tiny_ttl", float(d.get("tiny_ttl", -1.0)))
			rb.set_meta("shatter_cooldown", 0.3)
			for rec in dynamic_records:
				if rec["rb"] == rb:
					rec["age"] = float(d.get("age", 0.0))
					break
	_prune_dynamic()


func queue_support_check() -> void:
	_support_pending = true
	if _checking_support:
		return
	var wait := SUPPORT_MIN_INTERVAL_MS - (Time.get_ticks_msec() - _support_last_ms)
	if wait <= 0:
		call_deferred("_check_support")
	elif not _support_timer_armed:
		_support_timer_armed = true
		var sc := get_tree().create_timer(float(wait) / 1000.0)
		sc.timeout.connect(_on_support_timer)


func _on_support_timer() -> void:
	_support_timer_armed = false
	if _support_pending and not _checking_support:
		call_deferred("_check_support")


# ------------------------------------------------------------------ Локальный отрыв «зависших» кубиков
# Глобальная проверка опоры работает по проектным блокам 0.5 м, поэтому одиночные мелкие воксели,
# оставшиеся в блоке-соседе, могли формально считаться прикреплёнными и висеть в воздухе.
# Здесь мы после каждого разрушения проверяем мелкую сетку вокруг пролома: компонент, который
# не примыкает ГРАНЯМИ ни к земле, ни к вокселям за пределами области, сразу отрывается и падает.

func sweep_floating_voxels(center: Vector3i, reach: int) -> int:
	var r := Vector3i(reach, reach, reach)
	return _sweep_region(center - r, center + r, FLOATER_MARGIN)


## Отрывает все мелкие несвязанные компоненты внутри [lo - margin, hi + margin].
## Помечает затронутые чанки грязными (вызывающий код сам делает _rebuild_dirty()).
## Возвращает число оторванных вокселей.
func _sweep_region(lo: Vector3i, hi: Vector3i, margin: int) -> int:
	var span := hi - lo
	# Для очень больших проломов (взрывы) запас поменьше, чтобы не сканировать слишком много.
	var m := margin
	if span.x > 30 or span.y > 30 or span.z > 30:
		m = mini(margin, 3)
	var bmin := Vector3i(lo.x - m, maxi(lo.y - m, 0), lo.z - m)
	var bmax := Vector3i(hi.x + m, hi.y + m, hi.z + m)
	var box_cells: Dictionary = {}
	for x in range(bmin.x, bmax.x + 1):
		for y in range(bmin.y, bmax.y + 1):
			for z in range(bmin.z, bmax.z + 1):
				var c := Vector3i(x, y, z)
				var mat = cells.get(c)
				if mat != null:
					box_cells[c] = mat
	if box_cells.is_empty():
		return 0
	# Обход в ширину «выедает» посещённые клетки прямо из box_cells: отдельный словарь visited
	# не нужен. Материалы для будущего отрыва берём из cells (до удаления они там же).
	var has_extra := not extra_anchors.is_empty()
	var floating: Array = []
	for start_key in box_cells.keys():
		var start: Vector3i = start_key
		if not box_cells.has(start):
			continue
		box_cells.erase(start)
		var comp: Array = [start]
		var anchored := false
		var qh := 0
		while qh < comp.size():
			var cur: Vector3i = comp[qh]
			qh += 1
			if cur.y <= 0 or (has_extra and extra_anchors.has(_link_of(cur))):
				anchored = true
			for dd in DIRS:
				var n: Vector3i = cur + dd
				if box_cells.has(n):
					box_cells.erase(n)
					comp.append(n)
				elif n.x < bmin.x or n.x > bmax.x or n.y < bmin.y or n.y > bmax.y or n.z < bmin.z or n.z > bmax.z:
					if cells.has(n):
						# Гранью примыкает к вокселю за пределами области — прикреплён к конструкции.
						anchored = true
		if not anchored and comp.size() <= FLOATER_MAX_CELLS:
			var dict := {}
			for cc in comp:
				dict[cc] = cells.get(cc)
			floating.append(dict)
	if floating.is_empty():
		return 0
	var total := 0
	var changed_blocks := {}
	for item in floating:
		var comp_dict: Dictionary = item
		var actual: Dictionary = {}
		for c_key in comp_dict.keys():
			var c2: Vector3i = c_key
			if cells.has(c2):
				actual[c2] = cells[c2]
				cells.erase(c2)
				_dec_link(c2)
				fires.erase(c2)
				_note_breach_removed(c2)
				var b := _block_of(c2)
				changed_blocks[b] = int(changed_blocks.get(b, 0)) + 1
				_mark_cell_dirty(c2)
		if actual.is_empty():
			continue
		total += actual.size()
		destroyed_cells_total += actual.size()
		# Небольшая стартовая скорость вниз и лёгкое вращение, чтобы кубик сразу падал, а не висел.
		var rb := _spawn_dynamic(actual, Vector3(_fire_rng.randf_range(-0.12, 0.12), -0.35, _fire_rng.randf_range(-0.12, 0.12)), Vector3(_fire_rng.randf_range(-0.8, 0.8), _fire_rng.randf_range(-0.5, 0.5), _fire_rng.randf_range(-0.8, 0.8)), false)
		if rb != null:
			rb.set_meta("floater", true)
	if total == 0:
		return 0
	var house_freed := 0
	for b_key in changed_blocks.keys():
		var b: Vector3i = b_key
		if house_blocks.has(b):
			house_freed += int(changed_blocks[b])
	destroyed_house += house_freed
	return total


func _cross2(o: Vector2, a: Vector2, b: Vector2) -> float:
	return (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)


func _convex_hull_2d(points: Array) -> Array:
	if points.size() <= 1:
		return points.duplicate()
	var pts: Array = points.duplicate()
	pts.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.x < b.x - 0.0001 or (absf(a.x - b.x) <= 0.0001 and a.y < b.y))
	var uniq: Array = []
	for p in pts:
		if uniq.is_empty() or not (uniq[uniq.size() - 1] as Vector2).is_equal_approx(p):
			uniq.append(p)
	if uniq.size() <= 2:
		return uniq
	var lower: Array = []
	for p in uniq:
		while lower.size() >= 2 and _cross2(lower[lower.size() - 2], lower[lower.size() - 1], p) <= 0.0:
			lower.pop_back()
		lower.append(p)
	var upper: Array = []
	for i in range(uniq.size() - 1, -1, -1):
		var p: Vector2 = uniq[i]
		while upper.size() >= 2 and _cross2(upper[upper.size() - 2], upper[upper.size() - 1], p) <= 0.0:
			upper.pop_back()
		upper.append(p)
	lower.pop_back()
	upper.pop_back()
	lower.append_array(upper)
	return lower


func _dist_point_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.000001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Лежит ли центр масс (com) внутри опорного контура с запасом margin (в блоках 0.5 м).
func _is_point_supported(com: Vector2, anchors: Array, margin: float) -> bool:
	if anchors.is_empty():
		return false
	# Для выпуклой оболочки из всех опорных узлов достаточно двух крайних по z на каждый x:
	# промежуточные точки лежат на отрезке между ними и внутрь оболочки не выходят.
	# Это сильно ускоряет проверку опоры на узлах 0.25 м (тысячи опорных узлов → сотни).
	var hull_pts: Array = anchors
	if anchors.size() > 16:
		var lo := {}
		var hi := {}
		for p in anchors:
			var pt: Vector2 = p
			var xk := int(round(pt.x))
			if not lo.has(xk) or pt.y < (lo[xk] as Vector2).y:
				lo[xk] = pt
			if not hi.has(xk) or pt.y > (hi[xk] as Vector2).y:
				hi[xk] = pt
		hull_pts = []
		for k in lo.keys():
			hull_pts.append(lo[k])
		for k in hi.keys():
			hull_pts.append(hi[k])
	var hull := _convex_hull_2d(hull_pts)
	if hull.size() <= 1:
		return com.distance_to(hull[0]) <= margin
	if hull.size() == 2:
		return _dist_point_segment(com, hull[0], hull[1]) <= margin
	for i in hull.size():
		var a: Vector2 = hull[i]
		var b: Vector2 = hull[(i + 1) % hull.size()]
		var edge := b - a
		var cross := edge.x * (com.y - a.y) - edge.y * (com.x - a.x)
		if cross < -margin * edge.length():
			return false
	return true


func _check_support() -> void:
	if _checking_support:
		_support_pending = true
		return
	_support_pending = false
	_checking_support = true
	_support_last_ms = Time.get_ticks_msec()
	if block_counts.is_empty():
		_checking_support = false
		return

	# 1. Компоненты связности по узлам 0.25 м (2×2×2 мелких вокселя, этап 3).
	#    Компонент без опоры (y <= 0) падает; компонент с опорой, но с центром масс
	#    за пределами опорного контура (перевес) тоже опрокидывается и рассыпается.
	#    Чтобы проверка не тормозила (45+ тыс. узлов), узлы кодируются одним целым ключом
	#    (x+8192) | (y+8192)<<15 | (z+8192)<<30: сосед — это ключ ±1 / ±32768 / ±1073741824,
	#    без создания Vector3i на каждом шаге BFS.
	var dbg_t0 := Time.get_ticks_msec()
	if link_i.size() != block_counts.size():
		_rebuild_link_index()
	# Очередь непосещённых узлов: узел удаляется из словаря в момент попадания в обход, поэтому
	# отдельный словарь visited не нужен (на 45 тыс. узлов это экономит десятки тысяч вставок и хешей).
	# Пока идёт пошаговый обход (с паузами на кадры), мир может продолжать разрушаться;
	# удалённые за это время воксели просто не попадут в выборку при сборе клеток.
	var remaining := link_i.duplicate()
	var dbg_t1 := Time.get_ticks_msec()
	var dbg_hull_ms := 0
	var dbg_anchors_max := 0
	var unstable: Array = []
	var has_extra := not extra_anchors.is_empty()
	var slice_budget := SUPPORT_SLICE_NODES if remaining.size() > 6000 else 0
	for ik_start in remaining.keys():
		var start: int = ik_start
		if not remaining.has(start):
			continue
		remaining.erase(start)
		var comp: Array = [start]
		var anchors: Array = []
		var qh := 0
		var wsum := 0
		var com_x := 0
		var com_z := 0
		while qh < comp.size():
			var cur: int = comp[qh]
			qh += 1
			if slice_budget > 0:
				slice_budget -= 1
				if slice_budget <= 0:
					slice_budget = SUPPORT_SLICE_NODES
					await get_tree().process_frame
			var wi: int = int(link_i.get(cur, 0))
			var cx := (cur & LINK_MASK) - LINK_OFFSET
			var cy := ((cur >> 15) & LINK_MASK) - LINK_OFFSET
			var cz := ((cur >> 30) & LINK_MASK) - LINK_OFFSET
			wsum += wi
			com_x += cx * wi
			com_z += cz * wi
			if cy <= 0 or (has_extra and extra_anchors.has(Vector3i(cx, cy, cz))):
				anchors.append(Vector2(cx, cz))
			var nk: int = cur + LINK_DX
			if remaining.has(nk):
				remaining.erase(nk)
				comp.append(nk)
			nk = cur - LINK_DX
			if remaining.has(nk):
				remaining.erase(nk)
				comp.append(nk)
			nk = cur + LINK_DY
			if remaining.has(nk):
				remaining.erase(nk)
				comp.append(nk)
			nk = cur - LINK_DY
			if remaining.has(nk):
				remaining.erase(nk)
				comp.append(nk)
			nk = cur + LINK_DZ
			if remaining.has(nk):
				remaining.erase(nk)
				comp.append(nk)
			nk = cur - LINK_DZ
			if remaining.has(nk):
				remaining.erase(nk)
				comp.append(nk)
		if anchors.is_empty():
			unstable.append({"blocks": comp, "overweight": false, "dir": Vector2.ZERO})
			continue
		var com := Vector2(float(com_x) / float(maxi(1, wsum)), float(com_z) / float(maxi(1, wsum)))
		var dbg_h0 := Time.get_ticks_msec()
		dbg_anchors_max = maxi(dbg_anchors_max, anchors.size())
		var sup_ok_tmp := _is_point_supported(com, anchors, STABILITY_MARGIN_LINKS)
		dbg_hull_ms += Time.get_ticks_msec() - dbg_h0
		if sup_ok_tmp:
			continue
		var ac := Vector2.ZERO
		for p in anchors:
			ac += p
		ac /= float(anchors.size())
		var dir2 := com - ac
		if dir2.length() < 0.05:
			dir2 = Vector2(1, 0)
		unstable.append({"blocks": comp, "overweight": true, "dir": dir2.normalized()})

	if unstable.is_empty():
		if support_debug:
			print("SUPPORTDBG counts=%d build=%dms loop=%dms hull=%dms anchors_max=%d total=%dms" % [link_i.size(), dbg_t1 - dbg_t0, Time.get_ticks_msec() - dbg_t1, dbg_hull_ms, dbg_anchors_max, Time.get_ticks_msec() - dbg_t0])
		_checking_support = false
		if _support_pending:
			queue_support_check()
		return

	var overweight_count := 0
	for info in unstable:
		if bool(info.get("overweight", false)):
			for b in info["blocks"]:
				overweight_count += int(link_i.get(b, 0))

	# 2. Собираем мелкие воксели нестабильных компонентов.
	var block_owner := {}
	for idx in unstable.size():
		for b in unstable[idx]["blocks"]:
			block_owner[b] = idx
	var comp_cells: Array = []
	var comp_house: Array = []
	for idx in unstable.size():
		comp_cells.append({})
		comp_house.append(0)
	var total_pos := Vector3.ZERO
	var total_count := 0
	var rem_min := Vector3i(0x3fffffff, 0x3fffffff, 0x3fffffff)
	var rem_max := Vector3i(-0x3fffffff, -0x3fffffff, -0x3fffffff)
	for c_key in cells.keys():
		var c: Vector3i = c_key
		var lk := _link_of(c)
		var ik: int = _link_key(lk.x, lk.y, lk.z)
		if block_owner.has(ik):
			var idx: int = int(block_owner[ik])
			var d: Dictionary = comp_cells[idx]
			d[c] = cells[c]
			total_pos += cell_center_local(c)
			total_count += 1
			rem_min.x = mini(rem_min.x, c.x)
			rem_min.y = mini(rem_min.y, c.y)
			rem_min.z = mini(rem_min.z, c.z)
			rem_max.x = maxi(rem_max.x, c.x)
			rem_max.y = maxi(rem_max.y, c.y)
			rem_max.z = maxi(rem_max.z, c.z)
			if house_blocks.has(_block_of(c)):
				comp_house[idx] = int(comp_house[idx]) + 1

	for idx in unstable.size():
		var d: Dictionary = comp_cells[idx]
		for c_key in d.keys():
			var cc: Vector3i = c_key
			cells.erase(cc)
			_dec_link(cc)
			_note_breach_removed(cc)
			_mark_cell_dirty(cc)
			if not fires.is_empty():
				fires.erase(cc)
		destroyed_house += int(comp_house[idx])

	# 3. Нарезаем на физические кластеры. Перевесные конструкции дополнительно
	#    «надламываются» на более мелкие куски и получают импульс опрокидывания.
	for idx in unstable.size():
		var info: Dictionary = unstable[idx]
		_spawn_collapse_clusters(comp_cells[idx], bool(info["overweight"]), info["dir"])

	# После обрушения вокруг него тоже не должно оставаться «зависших» одиночных вокселей.
	if total_count > 0:
		var ext := rem_max - rem_min + Vector3i(1, 1, 1)
		if ext.x > 0 and ext.y > 0 and ext.z > 0 and ext.x * ext.y * ext.z <= 520000:
			_sweep_region(rem_min, rem_max, 2)

	_rebuild_dirty()
	_checking_support = false
	_support_last_ms = Time.get_ticks_msec()

	if total_count > 0:
		var avg_world := to_global(total_pos / float(total_count))
		Events.structure_collapsed.emit(total_count, avg_world)
		if overweight_count > 0:
			Events.overhang_collapsed.emit(overweight_count, avg_world)
		Events.camera_shake.emit(clampf(0.1 + float(total_count) / 5000.0, 0.12, 0.65))
		if total_count >= 1200:
			Sfx.play("collapse", -1.0, 1.0, 0.06)
		elif total_count >= 16:
			Sfx.play("creak", -3.0, 1.0, 0.12)
		if total_count >= 16:
			Sfx.play("debris", -8.0, 0.9, 0.1)
	if _support_pending:
		queue_support_check()


## Нарезает оторванный набор клеток d на физические кластеры и создаёт тела-обломки.
## Не больше 16 новых тел за один обвал: мелкие куски подклеиваются к ближайшим крупным.
## overweight = true — перевесная конструкция: куски мельче (OVERWEIGHT_CLUSTER) и с импульсом опрокидывания.
func _spawn_collapse_clusters(d: Dictionary, overweight: bool, dir: Vector2) -> void:
	if d.is_empty():
		return
	var pending: Array = []
	var max_cluster: int = OVERWEIGHT_CLUSTER if overweight else CLUSTER_SIZE
	var seen := {}
	for c_key in d.keys():
		var cc: Vector3i = c_key
		if seen.has(cc):
			continue
		var comp: Array = [cc]
		seen[cc] = true
		var qh := 0
		while qh < comp.size():
			var cur: Vector3i = comp[qh]
			qh += 1
			for dd in DIRS:
				var n := cur + dd
				if d.has(n) and not seen.has(n):
					seen[n] = true
					comp.append(n)
		# Дерево (ствол + листва) отрывается целиком одним телом и плавно заваливается;
		# на куски оно раскалывается уже при ударе о землю, а не «взрывается» в момент отрыва.
		var wood_cnt := 0
		for ck in comp:
			var wm := int(d[ck])
			if wm == VoxelMaterials.Mat.WOOD or wm == VoxelMaterials.Mat.WOOD_DARK or wm == VoxelMaterials.Mat.LEAVES or wm == VoxelMaterials.Mat.BARK or wm == VoxelMaterials.Mat.DECK:
				wood_cnt += 1
		var is_tree: bool = comp.size() >= 64 and comp.size() <= 4200 and float(wood_cnt) / float(comp.size()) >= 0.55
		var clusters := [comp] if is_tree else _split_component(comp, max_cluster)
		for cl in clusters:
			var dict := {}
			for cell_key in cl:
				dict[cell_key] = d[cell_key]
			pending.append({"dict": dict, "over": overweight and not is_tree, "dir": dir, "tree": is_tree})
	const MAX_NEW_CLUSTERS := 16
	if pending.size() > MAX_NEW_CLUSTERS:
		pending.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return (a["dict"] as Dictionary).size() > (b["dict"] as Dictionary).size())
		var keep_n := 10
		var kept: Array = pending.slice(0, keep_n)
		var small: Array = pending.slice(keep_n)
		var cents: Array = []
		for rec in kept:
			cents.append(_cluster_centroid((rec["dict"] as Dictionary).keys()))
		for sm in small:
			var sd: Dictionary = sm["dict"]
			var sc := _cluster_centroid(sd.keys())
			var best := 0
			var best_d := 1e30
			for j in cents.size():
				var dd2: float = sc.distance_squared_to(cents[j])
				if dd2 < best_d:
					best_d = dd2
					best = j
			var target: Dictionary = kept[best]["dict"]
			var old_n := target.size()
			for cell_key in sd.keys():
				target[cell_key] = sd[cell_key]
			cents[best] = (cents[best] * float(old_n) + sc * float(sd.size())) / float(maxi(1, old_n + sd.size()))
		pending = kept
	for rec in pending:
		var dict2: Dictionary = rec["dict"]
		var vel := Vector3.ZERO
		var ang := Vector3.ZERO
		if bool(rec.get("tree", false)):
			# Отрезанное дерево плавно заваливается набок, без рывка и разлёта частей.
			ang = Vector3(_fire_rng.randf_range(-0.4, 0.4), _fire_rng.randf_range(-0.1, 0.1), _fire_rng.randf_range(-0.4, 0.4))
		elif bool(rec["over"]):
			var kd: Vector2 = rec["dir"]
			vel = Vector3(kd.x, 0.16, kd.y) * (0.9 + _fire_rng.randf() * 0.7)
			ang = Vector3(_fire_rng.randf_range(-0.7, 0.7), _fire_rng.randf_range(-0.3, 0.3), _fire_rng.randf_range(-0.7, 0.7))
		_spawn_dynamic(dict2, vel, ang, false)


## Немедленная проверка отрыва сразу после удара/взрыва/огня: ищет компоненты, отрезанные от опоры,
## и в тот же кадр превращает их в падающие обломки (не дожидаясь полной проверки _check_support).
## Обход идёт только от соседей опустевших узлов 0.25 м: если компонент дошёл до опоры (земля/extra_anchors) —
## он на месте; если замкнулся, не дойдя до опоры, — он оторван. Не уложились в бюджет — решает полная проверка.
## Возвращает число немедленно оторванных вокселей.
func _immediate_detach_after_cut(removed: Array) -> int:
	if removed.is_empty() or link_i.is_empty():
		return 0
	# Бюджеты: крыло лайнера — это тысячи узлов 0.25 м, поэтому на компонент даём запас побольше;
	# при этом обычный удар по стене находит опору за десятки-сотни узлов и бюджет не расходует.
	const PROBE_BUDGET := 26000
	const PROBE_TOTAL_BUDGET := 42000
	# 1. Узлы 0.25 м, полностью опустевшие из-за этого удара, и их уцелевшие соседи — затравки обхода.
	var seeds: Array = []
	var seed_seen := {}
	for c_key in removed:
		var c: Vector3i = c_key
		var lk := _link_of(c)
		var ik := _link_key(lk.x, lk.y, lk.z)
		if link_i.has(ik):
			continue
		for dlt in [LINK_DX, -LINK_DX, LINK_DY, -LINK_DY, LINK_DZ, -LINK_DZ]:
			var nk: int = ik + int(dlt)
			if link_i.has(nk) and not seed_seen.has(nk):
				seed_seen[nk] = true
				seeds.append(nk)
	if seeds.is_empty():
		return 0
	var attached_seen := {}
	var total_detached := 0
	var total_explored := 0
	var deltas := [LINK_DX, -LINK_DX, LINK_DY, -LINK_DY, LINK_DZ, -LINK_DZ]
	for s_key in seeds:
		var seed_k: int = s_key
		if attached_seen.has(seed_k) or not link_i.has(seed_k):
			continue
		if total_explored >= PROBE_TOTAL_BUDGET:
			break
		# Обход с приоритетом вниз: сначала идём по узлам ниже (стопка down), затем по остальным —
		# так удар по стене/полу высоко над землёй находит опору за десятки шагов, а не за тысячи.
		var local := {}
		var visited_keys: Array = [seed_k]
		local[seed_k] = true
		var stack_down: Array = []
		var stack_other: Array = [seed_k]
		var attached := false
		var overflow := false
		while not stack_down.is_empty() or not stack_other.is_empty():
			var cur: int = 0
			if not stack_down.is_empty():
				cur = stack_down.pop_back()
			else:
				cur = stack_other.pop_back()
			total_explored += 1
			var cy := ((cur >> 15) & LINK_MASK) - LINK_OFFSET
			var cx := (cur & LINK_MASK) - LINK_OFFSET
			var cz := ((cur >> 30) & LINK_MASK) - LINK_OFFSET
			if cy <= 0 or (not extra_anchors.is_empty() and extra_anchors.has(Vector3i(cx, cy, cz))):
				attached = true
				break
			for dlt in deltas:
				var nk: int = cur + int(dlt)
				if not link_i.has(nk) or local.has(nk):
					continue
				if attached_seen.has(nk):
					attached = true
					break
				local[nk] = true
				visited_keys.append(nk)
				if nk == cur - LINK_DY:
					stack_down.append(nk)
				else:
					stack_other.append(nk)
			if attached:
				break
			if visited_keys.size() > PROBE_BUDGET or total_explored >= PROBE_TOTAL_BUDGET:
				overflow = true
				break
		if attached or overflow:
			for k in visited_keys:
				attached_seen[k] = true
			continue
		# Компонент замкнулся и опоры в нём нет — отрываем немедленно.
		var comp_cells := {}
		var sum_local := Vector3.ZERO
		var house_cnt := 0
		for k in visited_keys:
			var lk2 := Vector3i((int(k) & LINK_MASK) - LINK_OFFSET, ((int(k) >> 15) & LINK_MASK) - LINK_OFFSET, ((int(k) >> 30) & LINK_MASK) - LINK_OFFSET)
			var bx := lk2.x * LINK_SUB
			var by := lk2.y * LINK_SUB
			var bz := lk2.z * LINK_SUB
			for dx in LINK_SUB:
				for dy in LINK_SUB:
					for dz in LINK_SUB:
						var c2 := Vector3i(bx + dx, by + dy, bz + dz)
						var m = cells.get(c2)
						if m == null:
							continue
						comp_cells[c2] = m
						sum_local += cell_center_local(c2)
						if house_blocks.has(_block_of(c2)):
							house_cnt += 1
		if comp_cells.is_empty():
			continue
		var count := comp_cells.size()
		for c_key in comp_cells.keys():
			var cc: Vector3i = c_key
			cells.erase(cc)
			_dec_link(cc)
			_note_breach_removed(cc)
			_mark_cell_dirty(cc)
			if not fires.is_empty():
				fires.erase(cc)
		destroyed_house += house_cnt
		_spawn_collapse_clusters(comp_cells, false, Vector2.ZERO)
		total_detached += count
		var avg_world := to_global(sum_local / float(count))
		Events.structure_collapsed.emit(count, avg_world)
		if count >= 16:
			Events.camera_shake.emit(clampf(0.08 + float(count) / 6000.0, 0.1, 0.4))
			Sfx.play("creak", -4.0, 1.0, 0.12)
			Sfx.play("debris", -8.0, 0.9, 0.1)
		if count >= 1200:
			Sfx.play("collapse", -1.0, 1.0, 0.06)
	return total_detached


func _cluster_centroid(cl: Array) -> Vector3:
	var s := Vector3.ZERO
	for c in cl:
		s += Vector3(c)
	return s / float(maxi(1, cl.size()))


func _split_component(comp: Array, max_size: int) -> Array:
	var remaining := {}
	for c in comp:
		remaining[c] = true
	var clusters: Array = []
	while not remaining.is_empty():
		var seed_cell: Vector3i = remaining.keys()[0]
		remaining.erase(seed_cell)
		var cluster: Array = [seed_cell]
		var qh := 0
		while qh < cluster.size() and cluster.size() < max_size:
			var cur: Vector3i = cluster[qh]
			qh += 1
			for d in DIRS:
				if cluster.size() >= max_size:
					break
				var n := cur + d
				if remaining.has(n):
					remaining.erase(n)
					cluster.append(n)
		clusters.append(cluster)
	if clusters.size() <= 1:
		return clusters

	# BFS-нарезка может оставить крошечные «хвосты» (1–20 вокселей). Подклеиваем их
	# к ближайшему крупному куску, чтобы физика не плодила десятки одиночных тел.
	var min_keep := maxi(18, int(float(max_size) * 0.16))
	var big_cells: Array = []
	var big_cent: Array[Vector3] = []
	var small: Array = []
	for cl in clusters:
		if cl.size() >= min_keep:
			big_cells.append(cl)
			big_cent.append(_cluster_centroid(cl))
		else:
			small.append(cl)
	if big_cells.is_empty():
		big_cells.append(clusters[0])
		big_cent.append(_cluster_centroid(clusters[0]))
		small = clusters.slice(1)
	for sm in small:
		var sc := _cluster_centroid(sm)
		var best := 0
		var best_d := 1e30
		for j in big_cent.size():
			var dd := sc.distance_squared_to(big_cent[j])
			if dd < best_d:
				best_d = dd
				best = j
		for cell in sm:
			big_cells[best].append(cell)
		big_cent[best] = (big_cent[best] * float(big_cells[best].size() - sm.size()) + sc * float(sm.size())) / float(big_cells[best].size())
	return big_cells


# ------------------------------------------------------------------ Динамические куски

func _get_box_shape(size: Vector3) -> BoxShape3D:
	var key := Vector3i(roundi(size.x * 1000.0), roundi(size.y * 1000.0), roundi(size.z * 1000.0))
	if _shape_cache.has(key):
		return _shape_cache[key]
	var shape := BoxShape3D.new()
	shape.size = size
	_shape_cache[key] = shape
	return shape


## Физ-пушка: вырывает кусок стены/пола/потолка вокруг world_center (радиус radius, метров) и
## превращает его в динамический воксельный обломок, который можно держать, замораживать и швырять.
## Клетки удаляются из статики (события разрушения, перестройка чанков и проверка опор — как при обычном ударе).
## Возвращает RigidBody3D обломка (с мета «cluster_cells») или null, если в радиусе нет вокселей.
func rip_area_to_cluster(world_center: Vector3, radius: float = 0.6, max_cells: int = 280) -> RigidBody3D:
	if cells.is_empty() or radius <= 0.0:
		return null
	var center_cell := world_to_cell(world_center)
	var rc: int = int(ceil(radius / CELL)) + 1
	var candidates: Array = []
	for dx in range(-rc, rc + 1):
		for dy in range(-rc, rc + 1):
			for dz in range(-rc, rc + 1):
				var c := center_cell + Vector3i(dx, dy, dz)
				var m = cells.get(c)
				if m == null:
					continue
				var wp := to_global(cell_center_local(c))
				var d := wp.distance_to(world_center)
				if d <= radius:
					candidates.append([d, c, int(m)])
	if candidates.is_empty():
		return null
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if candidates.size() > max_cells:
		candidates.resize(max_cells)
	var removed: Array = []
	var cluster: Dictionary = {}
	var mats: Dictionary = {}
	var sum_local := Vector3.ZERO
	var lo := Vector3i(0x3fffffff, 0x3fffffff, 0x3fffffff)
	var hi := Vector3i(-0x3fffffff, -0x3fffffff, -0x3fffffff)
	for item in candidates:
		var c2: Vector3i = item[1]
		var mat: int = int(item[2])
		removed.append(c2)
		cluster[c2] = mat
		mats[mat] = int(mats.get(mat, 0)) + 1
		sum_local += cell_center_local(c2)
		lo = Vector3i(mini(lo.x, c2.x), mini(lo.y, c2.y), mini(lo.z, c2.z))
		hi = Vector3i(maxi(hi.x, c2.x), maxi(hi.y, c2.y), maxi(hi.z, c2.z))
	# Удаляем клетки из статики с той же бухгалтерией, что и _commit_carve.
	var rem_blocks := {}
	for ck in removed:
		var c3: Vector3i = ck
		cells.erase(c3)
		_dec_link(c3)
		if not fires.is_empty():
			fires.erase(c3)
		_note_breach_removed(c3)
		var b := _block_of(c3)
		rem_blocks[b] = int(rem_blocks.get(b, 0)) + 1
	for bk in rem_blocks.keys():
		if house_blocks.has(bk):
			destroyed_house += int(rem_blocks[bk])
	for ck2 in removed:
		_mark_cell_dirty(ck2)
	destroyed_cells_total += removed.size()
	last_break_mats = mats
	# Вырванный кусок уже уносим с собой — отвалившиеся рядом «зависшие» клетки отрываются при проверке опор.
	_rebuild_dirty()
	var avg_world := to_global(sum_local / float(removed.size()))
	Events.voxels_destroyed.emit(removed.size(), "physgun", avg_world, mats)
	_emit_carve_fx(removed, mats, "mallet", avg_world)
	_support_skip_accum = 0.0
	queue_support_check()
	var rb := _spawn_dynamic(cluster, Vector3.ZERO, Vector3.ZERO, false)
	return rb


func _spawn_dynamic(cluster_cells: Dictionary, vel: Vector3 = Vector3.ZERO, ang: Vector3 = Vector3.ZERO, _can_shatter: bool = false) -> RigidBody3D:
	if cluster_cells.is_empty():
		return null
	var origin := Vector3.ZERO
	var total_mass := 0.0
	var friction_sum := 0.0
	var bounce_sum := 0.0
	for c_key in cluster_cells.keys():
		var c: Vector3i = c_key
		origin += Vector3(c) + Vector3(0.5, 0.5, 0.5)
		var cm := int(cluster_cells[c])
		var m_cell := VoxelMaterials.fine_mass(cm)
		total_mass += m_cell
		friction_sum += VoxelMaterials.friction(cm) * m_cell
		bounce_sum += VoxelMaterials.bounce(cm) * m_cell
	origin /= float(cluster_cells.size())

	# DebrisBody сам сообщает миру о сильных контактах (импульс, точка, нормаль) — см. _integrate_forces.
	var rb := DebrisBody.new()
	rb.voxel_world = self
	rb.name = "DebrisCluster"
	rb.position = origin * CELL
	# Одиночные кубики-«отщепенцы» лёгкие, остальные куски — не легче 2 кг.
	rb.mass = maxf(0.4 if cluster_cells.size() <= 8 else 2.0, total_mass)
	rb.collision_layer = 2
	rb.collision_mask = 11
	# Физический материал обломка — средневзвешенное трение/упругость его вокселей из таблицы свойств (этап 1).
	var pm_mat := PhysicsMaterial.new()
	pm_mat.friction = friction_sum / maxf(total_mass, 0.001)
	pm_mat.bounce = bounce_sum / maxf(total_mass, 0.001)
	rb.physics_material_override = pm_mat
	rb.continuous_cd = true
	rb.contact_monitor = true
	rb.max_contacts_reported = 8
	rb.contact_grace = CONTACT_SPAWN_GRACE_TICKS
	rb.add_to_group("dynamic_voxels")
	rb.set_meta("voxel_world", self)
	rb.set_meta("cluster_cells", cluster_cells)
	rb.set_meta("cluster_origin", origin)
	rb.set_meta("is_dynamic_voxel", true)
	rb.set_meta("shatter_cooldown", 0.3)
	# Совсем мелкие кубики (1–20 вокселей) живут ограниченное время, чтобы не засорять сцену и не вытеснять крупные обломки.
	rb.set_meta("tiny_ttl", 9.0 if cluster_cells.size() <= 20 else -1.0)
	var world_center := to_global(origin * CELL)
	if debris_world_root != null and is_instance_valid(debris_world_root):
		# Мировые обломки (самолёт в полёте): живут в мировых координатах и наследуют скорость носителя.
		debris_world_root.add_child(rb)
		rb.global_position = world_center
		if debris_velocity_provider.is_valid():
			var add_vel: Vector3 = debris_velocity_provider.call(world_center)
			vel += add_vel
	else:
		add_child(rb)
		rb.position = origin * CELL
	_build_cluster_children(rb, cluster_cells, origin)
	rb.linear_velocity = vel
	rb.angular_velocity = ang
	dynamic_records.append({"rb": rb, "age": 0.0})
	_prune_dynamic()
	return rb


## Максимум боксов-примитивов в составном коллайдере одного обломка (этап 4).
const MAX_CLUSTER_BOXES := 48


## Группировка вокселей в AABB по узлам сетки div (для запасного, более грубого коллайдера).
func _cluster_group_boxes(cells_dict: Dictionary, div: int) -> Array:
	var groups := {}
	for c_key in cells_dict.keys():
		var c: Vector3i = c_key
		var b := Vector3i(floori(c.x / float(div)), floori(c.y / float(div)), floori(c.z / float(div)))
		if groups.has(b):
			var a: Array = groups[b]
			if c.x < int(a[0]):
				a[0] = c.x
			if c.x > int(a[1]):
				a[1] = c.x
			if c.y < int(a[2]):
				a[2] = c.y
			if c.y > int(a[3]):
				a[3] = c.y
			if c.z < int(a[4]):
				a[4] = c.z
			if c.z > int(a[5]):
				a[5] = c.z
		else:
			groups[b] = [c.x, c.x, c.y, c.y, c.z, c.z]
	var out: Array = []
	for g_key in groups.keys():
		out.append(groups[g_key])
	return out


## Составной коллайдер обломка: набор параллелепипедов [x0,x1,y0,y1,z0,z1] в координатах клеток.
## Жадное слияние: от клетки тянем +X, затем +Z полосой, затем +Y плитой — точное покрытие без пустот
## (полный блок 4×4×4 даёт один бокс, Г-образный кусок — два вместо одного грубого AABB).
## Если кусков больше MAX_CLUSTER_BOXES, укрупняем: AABB по узлам 0.25 м, затем по блокам 0.5 м.
func _cluster_collider_boxes(cells_dict: Dictionary) -> Array:
	if cells_dict.is_empty():
		return []
	var remaining := {}
	for c_key in cells_dict.keys():
		remaining[c_key] = true
	var greedy: Array = []
	var overflow := false
	for c_key in cells_dict.keys():
		var c: Vector3i = c_key
		if not remaining.has(c):
			continue
		var x0 := c.x
		var y0 := c.y
		var z0 := c.z
		var x1 := x0
		while remaining.has(Vector3i(x1 + 1, y0, z0)):
			x1 += 1
		var z1 := z0
		while true:
			var ok_z := true
			for x in range(x0, x1 + 1):
				if not remaining.has(Vector3i(x, y0, z1 + 1)):
					ok_z = false
					break
			if not ok_z:
				break
			z1 += 1
		var y1 := y0
		while true:
			var ok_y := true
			for x in range(x0, x1 + 1):
				for z in range(z0, z1 + 1):
					if not remaining.has(Vector3i(x, y1 + 1, z)):
						ok_y = false
						break
				if not ok_y:
					break
			if not ok_y:
				break
			y1 += 1
		for x in range(x0, x1 + 1):
			for y in range(y0, y1 + 1):
				for z in range(z0, z1 + 1):
					remaining.erase(Vector3i(x, y, z))
		greedy.append([x0, x1, y0, y1, z0, z1])
		if greedy.size() > MAX_CLUSTER_BOXES:
			overflow = true
			break
	if not overflow and remaining.is_empty():
		return greedy
	# Сильное разрушение: вместо сотен мелких форм — ограниченное число более крупных боксов
	# (0.5 м → 1 м → 2 м → 4 м), а для гигантских рваных кластеров (кроны, завалы) — один AABB.
	# Порог 6000 вокселей сразу начинает с шага 2 м, чтобы не гонять весь кластер по 4 сеткам.
	var n_cells := cells_dict.size()
	var divs: Array = [SUB * 4, SUB * 8, SUB * 16] if n_cells > 6000 else [LINK_SUB, SUB, SUB * 2, SUB * 4, SUB * 8]
	for div in divs:
		var coarse := _cluster_group_boxes(cells_dict, int(div))
		if coarse.size() <= MAX_CLUSTER_BOXES:
			return coarse
	var lo := Vector3i(0x3fffffff, 0x3fffffff, 0x3fffffff)
	var hi := Vector3i(-0x3fffffff, -0x3fffffff, -0x3fffffff)
	for c_key in cells_dict.keys():
		var c: Vector3i = c_key
		lo.x = mini(lo.x, c.x)
		lo.y = mini(lo.y, c.y)
		lo.z = mini(lo.z, c.z)
		hi.x = maxi(hi.x, c.x)
		hi.y = maxi(hi.y, c.y)
		hi.z = maxi(hi.z, c.z)
	return [[lo.x, hi.x, lo.y, hi.y, lo.z, hi.z]]


func _build_cluster_children(rb: RigidBody3D, cluster_cells: Dictionary, origin: Vector3) -> void:
	var res := VoxelMesher.build(cluster_cells, cluster_cells, origin)
	var mi: MeshInstance3D = rb.get_node_or_null("Opaque")
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Opaque"
		mi.material_override = VoxelMaterials.structure_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rb.add_child(mi)
	mi.mesh = res["opaque"]
	mi.visible = res["opaque"] != null
	var gi: MeshInstance3D = rb.get_node_or_null("Glass")
	if gi == null:
		gi = MeshInstance3D.new()
		gi.name = "Glass"
		gi.material_override = glass_override if glass_override != null else VoxelMaterials.glass_material()
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(gi)
	gi.mesh = res["glass"]
	gi.visible = res["glass"] != null

	# Составной коллайдер (этап 4): CollisionShape3D — прямые дети RigidBody3D, но форма собирается
	# из нескольких боксов, точно покрывающих воксели обломка (жадное слияние клеток в параллелепипеды),
	# а не из одного грубого AABB на блок 0.5 м. Для рваных форм — запасной вариант по узлам 0.25 м,
	# затем по блокам 0.5 м, чтобы число форм оставалось разумным.
	for ch in rb.get_children():
		if ch is CollisionShape3D:
			rb.remove_child(ch)
			ch.queue_free()
	var boxes := _cluster_collider_boxes(cluster_cells)
	for b_key in boxes:
		var a: Array = b_key
		var size := Vector3(float(int(a[1]) - int(a[0]) + 1) * CELL, float(int(a[3]) - int(a[2]) + 1) * CELL, float(int(a[5]) - int(a[4]) + 1) * CELL)
		var center := Vector3((float(a[0]) + float(a[1]) + 1.0) * 0.5, (float(a[2]) + float(a[3]) + 1.0) * 0.5, (float(a[4]) + float(a[5]) + 1.0) * 0.5) - origin
		var cs := CollisionShape3D.new()
		cs.name = "ClusterShape"
		cs.shape = _get_box_shape(size)
		cs.position = center * CELL
		rb.add_child(cs)
	var total_mass := 0.0
	for c_key in cluster_cells.keys():
		total_mass += VoxelMaterials.fine_mass(int(cluster_cells[c_key]))
	rb.mass = maxf(0.4 if cluster_cells.size() <= 8 else 2.0, total_mass)


func _rebuild_cluster_body(rb: RigidBody3D) -> void:
	if not is_instance_valid(rb):
		return
	var cl: Dictionary = rb.get_meta("cluster_cells")
	var origin: Vector3 = rb.get_meta("cluster_origin")
	_build_cluster_children(rb, cl, origin)


# ------------------------------------------------------------------ Контактное разрушение

## Вызывается из DebrisBody._integrate_forces при сильном контакте обломка с чем угодно.
## Здесь только накопление события: менять сцену и коллайдеры внутри шага физики нельзя,
## поэтому обработка откладывается до _process.
func queue_body_contact(rb: RigidBody3D, point: Vector3, normal: Vector3, dv: float, vel: Vector3, other: Object) -> void:
	if pending_contacts.size() >= 120:
		return
	pending_contacts.append({"rb": rb, "point": point, "normal": normal, "dv": dv, "vel": vel, "other": other})


## Обрабатывает накопленные контакты (не больше CONTACT_MAX_PER_FRAME за кадр; остаток — на следующий).
func _process_pending_contacts() -> void:
	if pending_contacts.is_empty():
		return
	var list := pending_contacts
	pending_contacts = []
	var processed := 0
	for i in list.size():
		if processed >= CONTACT_MAX_PER_FRAME:
			pending_contacts.append_array(list.slice(i))
			break
		var ev: Dictionary = list[i]
		var rb = ev["rb"]
		if not is_instance_valid(rb) or not (rb is RigidBody3D) or not rb.has_meta("cluster_cells"):
			continue
		if (rb.get_meta("cluster_cells") as Dictionary).is_empty():
			continue
		_handle_body_contact(ev)
		processed += 1


## Один удар: кинетическая энергия удара (0.5·m·dv²·КПД) делится между статикой в точке контакта
## (если обломок пришёл в воксельный мир), самим обломком и вторым телом (если это обломок об обломок).
func _handle_body_contact(ev: Dictionary) -> void:
	var rb: RigidBody3D = ev["rb"]
	var dv: float = ev["dv"]
	var point: Vector3 = ev["point"]
	var normal: Vector3 = ev["normal"]
	if normal.length_squared() < 0.0001:
		normal = Vector3.UP
	normal = normal.normalized()
	var vel: Vector3 = ev["vel"]
	var dir := vel.normalized() if vel.length_squared() > 0.04 else -normal
	var other = ev["other"]
	if other != null and (not is_instance_valid(other)):
		other = null
	# Удар обломка об обломок обрабатываем один раз: со стороны тела с меньшим instance id.
	if other != null and other != rb and other is DebrisBody:
		if (other as Object).get_instance_id() < rb.get_instance_id():
			return
	var mass := maxf(rb.mass, 0.4)
	var energy := 0.5 * mass * dv * dv * CONTACT_FRACTURE_EFFICIENCY
	if energy < 1.0:
		return
	contact_events += 1
	last_contact = {
		"dv": dv, "point": point, "normal": normal, "energy": energy, "mass": mass,
		"other": (other as Object).get_class() if other != null else "none",
	}
	var static_energy := 0.0
	var other_energy := 0.0
	var self_energy := energy * CONTACT_SELF_SHARE
	if other != null and other is DebrisBody and other != rb and other.has_meta("cluster_cells") and not (other.get_meta("cluster_cells") as Dictionary).is_empty():
		other_energy = energy * CONTACT_OTHER_SHARE
	elif other != null and other.has_meta("voxel_world") and not other.has_meta("is_dynamic_voxel"):
		# Статический чанк воксельного мира — его и крошим.
		static_energy = energy * CONTACT_STATIC_SHARE
	else:
		# Земля, бетонные плиты, бустовые платформы, мебель: статика не крошится, обломку достаётся больше.
		self_energy = energy * CONTACT_GROUND_SHARE
		var gm := 0
		var gcl: Dictionary = rb.get_meta("cluster_cells", {})
		if not gcl.is_empty():
			gm = int(gcl[gcl.keys()[0]])
		Events.contact_fx.emit(point, normal, {gm: 1}, energy, "ground", [])
	if static_energy > 0.0:
		_contact_carve_static(point, normal, static_energy)
		_contact_sfx(static_energy)
	elif other_energy > 0.0:
		_contact_sfx(energy * 0.6)
		var om := 0
		if other != null and other.has_meta("cluster_cells"):
			var ocl: Dictionary = other.get_meta("cluster_cells")
			if not ocl.is_empty():
				om = int(ocl[ocl.keys()[0]])
		Events.contact_fx.emit(point, normal, {om: 1}, energy, "body", [])
	if contact_debug:
		print("DBG handle: energy=%.1f static=%.1f self=%.1f other=%.1f dir=%s local_pt=%s" % [energy, static_energy, self_energy, other_energy, str(dir), str(to_local(point))])
	if self_energy > 0.0:
		_damage_cluster(rb, point, dir, self_energy, dv)
	if other_energy > 0.0 and is_instance_valid(other) and other.has_meta("cluster_cells"):
		_damage_cluster(other, point, -dir, other_energy, dv)


func _contact_sfx(strength: float) -> void:
	if strength < 4.0:
		return
	var now := Time.get_ticks_msec()
	if now - _contact_sfx_ms < 130:
		return
	_contact_sfx_ms = now
	Sfx.play("debris", clampf(-12.0 + sqrt(strength) * 0.25, -14.0, -2.0), _fire_rng.randf_range(0.85, 1.15), 0.12, 0.05)


## Ближайший статический воксель вокруг точки (если контакт пришёлся ровно на грань).
func _find_solid_cell(origin: Vector3i, radius: int) -> Vector3i:
	var best := Vector3i(0x3fffffff, 0, 0)
	var best_d := 1.0e30
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			for dz in range(-radius, radius + 1):
				var c := origin + Vector3i(dx, dy, dz)
				if not cells.has(c):
					continue
				var d := float(dx * dx + dy * dy + dz * dz)
				if d < best_d:
					best_d = d
					best = c
	return best


## Контактный удар по статике: воронка-крошка в точке контакта, ограниченная энергией удара.
## Радиус растёт с энергией, но сколько вокселей реально выбьется, решает вязкость материала:
## штукатурка и стекло осыпаются широко, кирпич и бетон получают вмятину по центру.
func _contact_carve_static(point: Vector3, normal: Vector3, energy: float) -> void:
	if energy < 1.0:
		return
	var probe := world_to_cell(point - normal * (CELL * 0.35))
	if not cells.has(probe):
		probe = _find_solid_cell(probe, 2)
		if probe.x == 0x3fffffff:
			return
	var radius := clampf(0.2 + 0.03 * sqrt(energy), 0.22, 0.8)
	var center := point - normal * (radius * 0.28)
	# power = 0.0 — взять силу профиля "impact" из TOOL_POWER; энергия задана ударом.
	contact_static_cells += carve_impact(center, radius, "impact", 0.45, 0.0, energy, 1.2, true, false)
	Events.contact_fx.emit(point, normal, last_break_mats.duplicate(), energy, "static", [])


## Разрушение тела-обломка от удара или инструмента:
##  1) крошка — ближайшие к точке удара воксели, пока не потрачена половина энергии;
##  2) трещина — плоскость с нормалью вдоль направления удара; её фронт бежит от точки контакта
##     наружу и тратит оставшуюся энергию (вязкость материала решает, дойдёт ли трещина до края);
##  3) связные компоненты: одна — тело остаётся целым (обновляются меш и коллайдеры),
##     несколько — тело раскалывается на отдельные обломки с унаследованной скоростью и вращением.
func _damage_cluster(rb: RigidBody3D, world_point: Vector3, dir: Vector3, energy: float, dv: float = 0.0, emit_event: bool = true) -> void:
	if not is_instance_valid(rb) or not rb.has_meta("cluster_cells") or energy <= 0.0:
		return
	var cl: Dictionary = rb.get_meta("cluster_cells")
	if cl.is_empty():
		return
	# Клетки в cluster_cells хранятся в исходной сетке мира, а тело за время падения сместилось
	# и повернулось, поэтому точка удара переводится в «сеточные» координаты тела.
	var local_point := _cluster_grid_point(rb, world_point)
	var inward := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.DOWN
	var removed: Array = []
	var mats := {}
	var sum_local := Vector3.ZERO
	# 1. Крошка у точки удара.
	var crumb_cap := energy * 0.5
	var crumb_r := clampf(0.14 + 0.05 * sqrt(energy), 0.16, 0.48)
	var crumbs: Array = []
	var nearest := _cluster_nearest_cell(cl, local_point)
	# Точка дальше ~0.75 клетки от центра любого вокселя — это полость укрупнённого
	# коллайдера: сдвигаем её в ближайший воксель, чтобы и крошка, и плоскость трещины
	# резали реальную геометрию, а не пустоту.
	if nearest != Vector3.INF and local_point.distance_to(nearest) > CELL * 0.75:
		local_point = nearest
	for c_key in cl.keys():
		var c: Vector3i = c_key
		var d := cell_center_local(c).distance_to(local_point)
		if d <= crumb_r:
			crumbs.append([d, c])
	if crumbs.size() > 1:
		crumbs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var spent := 0.0
	for item in crumbs:
		var c: Vector3i = item[1]
		var mat: int = int(cl[c])
		var cost := VoxelMaterials.toughness(mat)
		if spent + cost > crumb_cap:
			break
		spent += cost
		cl.erase(c)
		removed.append(c)
		mats[mat] = int(mats.get(mat, 0)) + 1
		sum_local += cell_center_local(c)
	# 2. Трещина от контакта вглубь тела.
	var crack_budget := energy - spent
	if crack_budget > 0.0 and cl.size() > CRACK_MIN_CELLS:
		var cut := _crack_plane_cut(cl, local_point, inward, crack_budget)
		var cut_mats: Dictionary = cut["mats"]
		for mk in cut_mats.keys():
			mats[mk] = int(mats.get(mk, 0)) + int(cut_mats[mk])
		removed.append_array(cut["cells"])
		sum_local += cut["sum"]
	if contact_debug:
		print("DBG cluster dmg: left=%d energy=%.1f crumb_spent=%.1f removed=%d crack_budget=%.1f" % [cl.size(), energy, spent, removed.size(), crack_budget])
	if removed.is_empty():
		return
	destroyed_cells_total += removed.size()
	# 3. Раскол или обновление целого тела.
	var comps := _cluster_components(cl)
	var dust_count := 0
	var avg_world := to_global(sum_local / float(maxi(1, removed.size())))
	if comps.size() <= 1:
		_rebuild_cluster_body(rb)
	else:
		var res := _split_cluster_into_bodies(rb, comps, inward)
		dust_count = int(res.get("dust", 0))
		var dust_mats: Dictionary = res.get("dust_mats", {})
		for mk in dust_mats.keys():
			mats[mk] = int(mats.get(mk, 0)) + int(dust_mats[mk])
		destroyed_cells_total += dust_count
	if emit_event:
		# Пыль вдоль линии трещины/крошки: точки выбитых вокселей в мировых координатах.
		var pts: Array = []
		if not removed.is_empty():
			var stride := maxi(1, removed.size() / 10)
			var ri := 0
			for c_key in removed:
				ri += 1
				if ri % stride != 0:
					continue
				var cc: Vector3i = c_key
				pts.append(to_global(cell_center_local(cc)))
				if pts.size() >= 10:
					break
		Events.contact_fx.emit(avg_world, inward, mats.duplicate(), energy, "crack", pts)
		Events.voxels_destroyed.emit(removed.size() + dust_count, "impact", avg_world, mats)


## Точка мира (глобальные координаты) → локальные координаты исходной воксельной сетки тела.
## Учитывает смещение и поворот тела относительно момента отрыва (cluster_origin).
func _cluster_grid_point(rb: RigidBody3D, world_point: Vector3) -> Vector3:
	var origin_cell: Vector3 = rb.get_meta("cluster_origin", Vector3.ZERO)
	# Через global_transform: кластер может быть ребёнком не только VoxelWorld, но и
	# debris_world_root (например, на «Боинге»), тогда rb.transform в другой системе координат.
	var body_local := rb.global_transform.affine_inverse() * world_point
	return body_local + origin_cell * CELL


## Ближайший к точке (в клеточных координатах) реальный воксель кластера; Vector3.INF, если пусто.
func _cluster_nearest_cell(cl: Dictionary, point: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_d := 1.0e30
	for c_key in cl.keys():
		var c: Vector3i = c_key
		var cc := cell_center_local(c)
		var d := cc.distance_squared_to(point)
		if d < best_d:
			best_d = d
			best = cc
	return best


## Фронт трещины: выбивает воксели в полосе вокруг плоскости (нормаль ~ направление удара),
## начиная от точки контакта и пока хватает энергии. Полоса рваная (шум по ячейкам),
## поэтому раскол получается неровным. Возвращает выбитые ячейки, материалы и сумму координат.
func _crack_plane_cut(cl: Dictionary, plane_point: Vector3, normal: Vector3, budget: float) -> Dictionary:
	var n := (normal + Vector3(_fire_rng.randf_range(-0.18, 0.18), _fire_rng.randf_range(-0.18, 0.18), _fire_rng.randf_range(-0.18, 0.18))).normalized()
	var band := CELL * 0.56
	var cand: Array = []
	for c_key in cl.keys():
		var c: Vector3i = c_key
		var p := cell_center_local(c)
		var rel := p - plane_point
		var sd := rel.dot(n) + (_cell_noise(c) - 0.5) * CELL * 0.9
		if absf(sd) > band:
			continue
		var radial := (rel - n * rel.dot(n)).length()
		cand.append([radial, c])
	if cand.size() > 1:
		cand.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var cells_out: Array = []
	var mats := {}
	var sum_local := Vector3.ZERO
	var spent := 0.0
	for item in cand:
		var c: Vector3i = item[1]
		var mat: int = int(cl[c])
		# Трещина тратит не только вязкость, но и сопротивление материала её распространению (этап 1).
		var cost := VoxelMaterials.crack_cost(mat)
		if spent + cost > budget:
			break
		spent += cost
		cl.erase(c)
		cells_out.append(c)
		mats[mat] = int(mats.get(mat, 0)) + 1
		sum_local += cell_center_local(c)
	return {"cells": cells_out, "mats": mats, "sum": sum_local, "spent": spent}


## Связные компоненты набора вокселей (по общим граням), отсортированы по размеру.
func _cluster_components(cl: Dictionary) -> Array:
	var seen := {}
	var comps: Array = []
	for c_key in cl.keys():
		var start: Vector3i = c_key
		if seen.has(start):
			continue
		seen[start] = true
		var comp := {start: cl[start]}
		var queue: Array = [start]
		var qh := 0
		while qh < queue.size():
			var cur: Vector3i = queue[qh]
			qh += 1
			for d in DIRS:
				var nb: Vector3i = cur + d
				if seen.has(nb) or not cl.has(nb):
					continue
				seen[nb] = true
				comp[nb] = cl[nb]
				queue.append(nb)
		comps.append(comp)
	if comps.size() > 1:
		comps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.size() > b.size())
	return comps


## Заменяет расколовшееся тело его компонентами. Мелкая «пыль» (меньше CRACK_MIN_FRAGMENT вокселей)
## не становится отдельными телами, а осыпается. Скорость и вращение наследуются, куски слегка
## разлетаются от плоскости раскола.
func _split_cluster_into_bodies(rb: RigidBody3D, comps: Array, dir: Vector3) -> Dictionary:
	# Тело к моменту раскола уже сместилось и повернулось, а клетки в cluster_cells лежат в исходной
	# сетке. Поэтому каждый осколок ставится на место, которое он занимал в родительском теле:
	# новая позиция = transform родителя * (центр осколка − исходный центр родителя).
	var parent_xf: Transform3D = rb.transform
	var parent_origin_cell: Vector3 = rb.get_meta("cluster_origin", Vector3.ZERO)
	var parent_vel: Vector3 = rb.linear_velocity
	var parent_ang: Vector3 = rb.angular_velocity
	_remove_dynamic_record(rb)
	rb.queue_free()
	var dust := 0
	var dust_mats := {}
	var kept: Array = []
	for comp in comps:
		var comp_dict: Dictionary = comp
		if comp_dict.size() < CRACK_MIN_FRAGMENT:
			for c_key in comp_dict.keys():
				var mat: int = int(comp_dict[c_key])
				dust_mats[mat] = int(dust_mats.get(mat, 0)) + 1
			dust += comp_dict.size()
		else:
			kept.append(comp_dict)
	for comp_dict in kept:
		var f_origin_cell := Vector3.ZERO
		for c_key in comp_dict.keys():
			f_origin_cell += Vector3(c_key) + Vector3(0.5, 0.5, 0.5)
		f_origin_cell /= float(comp_dict.size())
		var delta_body: Vector3 = (f_origin_cell - parent_origin_cell) * CELL
		var offset: Vector3 = parent_xf.basis * delta_body
		var child_xf := Transform3D(parent_xf.basis, parent_xf.origin + offset)
		var away := offset
		if away.length_squared() > 0.0001:
			away = away.normalized()
		else:
			away = dir
		away.y += 0.25
		# Скорость точки тела с учётом вращения родителя + небольшой разлёт от плоскости раскола.
		var comp_vel: Vector3 = parent_vel + parent_ang.cross(offset)
		# Куски расходятся от линии раскола мягко, без «взрыва»: наследуют скорость и лишь слегка подкручиваются.
		var kick := away * clampf(comp_vel.length() * 0.03, 0.1, 0.45)
		var spin := Vector3(_fire_rng.randf_range(-0.55, 0.55), _fire_rng.randf_range(-0.55, 0.55), _fire_rng.randf_range(-0.55, 0.55)) * 0.55
		var nr := _spawn_dynamic(comp_dict, comp_vel + kick, parent_ang * 0.85 + spin, false)
		if nr != null:
			nr.transform = child_xf
			nr.set_meta("shatter_cooldown", 0.25)
	return {"kept": kept.size(), "dust": dust, "dust_mats": dust_mats}


func hit_dynamic_cluster(rb: RigidBody3D, world_point: Vector3, normal: Vector3, dir: Vector3, tool: String) -> void:
	if not is_instance_valid(rb) or not rb.has_meta("cluster_cells"):
		return
	rb.sleeping = false
	var cl: Dictionary = rb.get_meta("cluster_cells")
	# Кувалда дробит и выбивает мелкие кубики в радиусе ~0.2 м, молоток — ~0.16 м,
	# дрель/пистолет — ~0.12 м, лазер — ~0.09 м за тик/выстрел.
	var center_local := _cluster_grid_point(rb, world_point - normal * (0.06 if tool == "hammer" else 0.03))
	var radius := 0.2
	if tool == "mallet":
		radius = 0.16
	elif tool == "laser":
		radius = 0.09
	elif tool == "jack":
		radius = 0.34
	elif tool == "thermite":
		radius = 0.24
	elif tool == "chainsaw":
		radius = 0.14
	elif tool != "hammer":
		radius = 0.12
	# Луч попал в укрупнённый коллайдер (бокс/AABB) в пустоте — целимся в ближайший воксель,
	# а не в воздух мимо модели: иначе инструмент откалывал 0–2 вокселя.
	var nearest := _cluster_nearest_cell(cl, center_local)
	if nearest != Vector3.INF and center_local.distance_to(nearest) > CELL * 0.75:
		center_local = nearest
	var removed: Array = []
	var mats := {}
	var sum_local := Vector3.ZERO
	for c_key in cl.keys():
		var c: Vector3i = c_key
		var center := cell_center_local(c)
		if center.distance_to(center_local) <= radius:
			removed.append(c)
			mats[cl[c]] = int(mats.get(cl[c], 0)) + 1
			sum_local += center
	for c_key in removed:
		cl.erase(c_key)
	if not removed.is_empty():
		destroyed_cells_total += removed.size()
		var avg_world := to_global(sum_local / float(removed.size()))
		Events.voxels_destroyed.emit(removed.size(), tool, avg_world, mats)
	if cl.is_empty():
		_remove_dynamic_record(rb)
		rb.queue_free()
		return
	var m := maxf(rb.mass, 2.0)
	if tool == "hammer" or tool == "mallet":
		var kick := 4.2 if tool == "hammer" else 2.2
		var up_kick := 0.7 if tool == "hammer" else 0.35
		rb.apply_impulse(dir * m * kick + Vector3.UP * m * up_kick, world_point - rb.global_position)
		# Тяжёлый удар запускает трещину: она идёт от точки попадания вглубь тела и тратит
		# энергию удара на вязкость материала (бетон и камень держатся, дерево и кирпич колются).
		if cl.size() > 8 and float(rb.get_meta("shatter_cooldown", 0.0)) <= 0.0:
			rb.set_meta("shatter_cooldown", 0.35)
			var crack_dir := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.DOWN
			var crack_energy := 300.0 if tool == "hammer" else 150.0
			call_deferred("_damage_cluster", rb, world_point - crack_dir * 0.05, crack_dir, crack_energy, 7.0)
			return
	elif tool == "jack":
		# Домкрат поддаёт обломок снизу вверх.
		var mj := maxf(rb.mass, 2.0)
		rb.apply_impulse(dir * mj * 0.9 + Vector3.UP * mj * 3.4, world_point - rb.global_position)
	elif tool == "thermite":
		var mt := maxf(rb.mass, 2.0)
		rb.apply_central_impulse(dir * maxf(0.5, float(removed.size()) * 0.15) + Vector3.UP * mt * 0.35)
	elif tool == "chainsaw":
		rb.apply_central_impulse(dir * maxf(0.4, float(removed.size()) * 0.2))
	else:
		var push_k := 0.12 if tool == "pistol" else 0.03
		rb.apply_central_impulse(dir * maxf(0.5, float(removed.size()) * push_k))
	_rebuild_cluster_body(rb)


func _remove_dynamic_record(rb: RigidBody3D) -> void:
	for i in range(dynamic_records.size() - 1, -1, -1):
		var rec: Dictionary = dynamic_records[i]
		if rec["rb"] == rb or not is_instance_valid(rec["rb"]):
			dynamic_records.remove_at(i)


func _prune_dynamic() -> void:
	while dynamic_records.size() > MAX_DYNAMIC:
		# Сначала вытесняем недействительные и совсем мелкие «отщепенцы», чтобы не потерять крупные обломки.
		var idx := -1
		for i in dynamic_records.size():
			var r = dynamic_records[i]["rb"]
			if not is_instance_valid(r):
				idx = i
				break
			if float(r.get_meta("tiny_ttl", -1.0)) > 0.0:
				idx = i
				break
		if idx < 0:
			idx = 0
		var rec: Dictionary = dynamic_records[idx]
		dynamic_records.remove_at(idx)
		var rb = rec["rb"]
		if is_instance_valid(rb):
			rb.queue_free()


func _process(delta: float) -> void:
	# Сначала контактные удары обломков (они могут добавить новые тела и грязные чанки), затем огонь.
	_process_pending_contacts()
	_update_fires(delta)
	for i in range(dynamic_records.size() - 1, -1, -1):
		var rec: Dictionary = dynamic_records[i]
		var rb = rec["rb"]
		if not is_instance_valid(rb) or rb.is_queued_for_deletion():
			dynamic_records.remove_at(i)
			continue
		rec["age"] = float(rec["age"]) + delta
		var cd := float(rb.get_meta("shatter_cooldown", 0.0)) - delta
		rb.set_meta("shatter_cooldown", cd)
		var ttl := float(rb.get_meta("tiny_ttl", -1.0))
		if ttl > 0.0:
			ttl -= delta
			rb.set_meta("tiny_ttl", ttl)
			if ttl <= 0.0:
				rb.queue_free()
				dynamic_records.remove_at(i)
				continue
		if rb.position.y < -40.0:
			rb.queue_free()
			dynamic_records.remove_at(i)


func get_dynamic_count() -> int:
	return dynamic_records.size()


# ------------------------------------------------------------------ Огонь

func add_fire(c: Vector3i, bonus_time: float = 0.0) -> bool:
	if fires.has(c) or fires.size() >= MAX_FIRES or not cells.has(c):
		return false
	var mat: int = int(cells[c])
	if not VoxelMaterials.is_flammable(mat):
		return false
	var fd := VoxelMaterials.flammable_data(mat)
	var tv: Vector2 = fd.get("time", Vector2(2.5, 4.5))
	var total := maxf(0.35, _fire_rng.randf_range(tv.x, tv.y) + bonus_time)
	fires[c] = {
		"t": total,
		"total": total,
		"char": false,
		"spread": float(fd.get("spread", 0.1)),
		"char_frac": float(fd.get("char_at", 0.36)),
	}
	return true


## Поджигает горючие поверхности, «видимые» из точки взрыва (трассировка лучей по вокселям).
func ignite_rays(world_center: Vector3, max_dist: float, ray_count: int = 110) -> void:
	if fires.size() >= MAX_FIRES:
		return
	var base := to_local(world_center)
	var step := CELL * 0.62
	var added := 0
	for i in ray_count:
		if fires.size() >= MAX_FIRES:
			break
		# Лучи чуть охотнее идут по горизонтали — так чаще загораются стены, заборы и стволы.
		var dir := Vector3(_fire_rng.randf_range(-1.0, 1.0), _fire_rng.randf_range(-0.62, 0.95), _fire_rng.randf_range(-1.0, 1.0))
		if dir.length() < 0.15:
			continue
		dir = dir.normalized()
		var d := 0.3
		while d <= max_dist:
			var p := base + dir * d
			var c := Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))
			if cells.has(c):
				if VoxelMaterials.is_flammable(int(cells[c])) and add_fire(c):
					added += 1
				break
			d += step
	if added > 0:
		Events.fire_started.emit(world_center)


## Есть ли рядом активный огонь (для урона игроку).
func heat_at(world_pos: Vector3, radius: float = 1.15) -> bool:
	if fires.is_empty():
		return false
	var r2 := radius * radius
	for c_key in fires.keys():
		if not cells.has(c_key):
			continue
		if cell_world_center(c_key).distance_squared_to(world_pos) <= r2:
			return true
	return false


func _update_fires(delta: float) -> void:
	if fires.is_empty():
		_fire_accum = 0.0
		return
	_fire_accum += delta
	if _fire_accum < FIRE_TICK:
		return
	var step := _fire_accum
	_fire_accum = 0.0
	var changed := false
	var burnt: Array = []
	var keys := fires.keys()
	for c_key in keys:
		if not fires.has(c_key):
			continue
		var c: Vector3i = c_key
		if not cells.has(c):
			fires.erase(c_key)
			continue
		var f: Dictionary = fires[c_key]
		f["t"] = float(f["t"]) - step
		var total := float(f.get("total", 1.0))
		if not bool(f.get("char", false)) and float(f["t"]) <= total * float(f.get("char_frac", 0.36)):
			f["char"] = true
			cells[c] = VoxelMaterials.Mat.CHAR
			_mark_cell_dirty(c)
			changed = true
		if float(f["t"]) <= 0.0:
			burnt.append(c_key)
			continue
		# Распространение огня на соседние горючие воксели (чуть чаще вверх).
		if fires.size() < MAX_FIRES and _fire_rng.randf() < float(f.get("spread", 0.1)):
			for attempt in 2:
				var d: Vector3i = DIRS[_fire_rng.randi() % 6]
				if d.y < 0 and _fire_rng.randf() < 0.65:
					d = Vector3i(0, 1, 0)
				var n := c + d
				if not fires.has(n) and cells.has(n) and VoxelMaterials.is_flammable(int(cells[n])):
					add_fire(n)
					if fires.size() >= MAX_FIRES:
						break
	if not burnt.is_empty():
		var mat_removed := 0
		var mats := {}
		var rem_blocks := {}
		var sum_local := Vector3.ZERO
		for c_key in burnt:
			fires.erase(c_key)
			if not cells.has(c_key):
				continue
			var c: Vector3i = c_key
			var mat: int = int(cells[c])
			cells.erase(c)
			_dec_link(c)
			_note_breach_removed(c)
			mats[mat] = int(mats.get(mat, 0)) + 1
			var b := _block_of(c)
			rem_blocks[b] = int(rem_blocks.get(b, 0)) + 1
			sum_local += cell_center_local(c)
			mat_removed += 1
			_mark_cell_dirty(c)
		if mat_removed > 0:
			for b_key in rem_blocks.keys():
				var b: Vector3i = b_key
				var cnt: int = int(rem_blocks[b])
				if house_blocks.has(b):
					destroyed_house += cnt
			destroyed_cells_total += mat_removed
			last_break_mats = mats
			changed = true
			var avg_world := to_global(sum_local / float(mat_removed))
			Events.voxels_destroyed.emit(mat_removed, "fire", avg_world, mats)
			# Сгоревшие воксели исчезли — сразу проверяем, не оторвалось ли что-то от опоры, и не висят ли кубики.
			_immediate_detach_after_cut(burnt)
			if burnt.size() <= 80:
				for bc_key in burnt:
					var bc: Vector3i = bc_key
					_sweep_region(bc, bc, FLOATER_MARGIN)
			queue_support_check()
	if changed:
		_rebuild_dirty()


# ------------------------------------------------------------------ Взрывы

## Взрыв в воксельном мире: воронка как break_sphere(pos, radius*0.7, tool, 0.35), поджог, импульс
## динамическим обломкам и урон ригидным воксельным телам (hit_bodies=false — если вызывающий код
## сам опрашивает тела, чтобы не ударить их дважды).
func explode(world_pos: Vector3, radius: float, power: float, tool: String = "explosion", hit_bodies: bool = true) -> void:
	var prof := OS.get_environment("SB_EXPLODE_PROFILE") != ""
	var t0 := Time.get_ticks_usec()
	break_sphere(world_pos, radius * 0.7, tool, 0.35, true, false)
	var t1 := Time.get_ticks_usec()
	# Дальность поджога не меньше 4.7 м: даже ослабленная C-4 надёжно поджигает забор, дерево и листву рядом.
	ignite_rays(world_pos, maxf(4.7, radius * 1.8), 150)
	var t2 := Time.get_ticks_usec()
	if hit_bodies:
		explode_bodies(world_pos, radius, power, tool)
	var t3 := Time.get_ticks_usec()
	if prof:
		print("EXPLODE_PROF %s tool=%s r=%.2f break=%.1fms ignite=%.1fms bodies=%.1fms total=%.1fms cells=%d" % [name, tool, radius, float(t1 - t0) / 1000.0, float(t2 - t1) / 1000.0, float(t3 - t2) / 1000.0, float(t3 - t0) / 1000.0, cells.size()])
	Events.explosion_visual.emit(world_pos, radius)
	Events.camera_shake.emit(clampf(radius * 0.22, 0.3, 0.95))


## Опрос ригидных воксельных тел в радиусе взрыва (radius*1.8): динамические кластеры получают импульс
## и трещину; мебель и воксельные осколки — explode_hit (та же воронка, что у стен); прочие тела с
## take_hit — прежний вызов; мелкие обломки-кубики отбрасываются.
func explode_bodies(world_pos: Vector3, radius: float, power: float, tool: String = "explosion") -> void:
	var shape := SphereShape3D.new()
	shape.radius = radius * 1.8
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(), world_pos)
	params.collision_mask = 2 | 8
	var hits := get_world_3d().direct_space_state.intersect_shape(params, 64)
	var seen := {}
	for h in hits:
		var b = h.get("collider")
		if b == null or not is_instance_valid(b):
			continue
		var id: int = b.get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		var is_rb: bool = b is RigidBody3D
		if not is_rb and not b.has_method("explode_hit"):
			continue
		var off: Vector3 = b.global_position - world_pos
		var dist := off.length()
		var falloff := clampf(1.0 - dist / (radius * 1.9), 0.0, 1.0)
		if falloff <= 0.0:
			continue
		var dir := off.normalized() if dist > 0.05 else Vector3.UP
		if is_rb and b.has_meta("is_dynamic_voxel"):
			var m := maxf(b.mass, 4.0)
			b.sleeping = false
			b.apply_central_impulse((dir + Vector3.UP * 0.4) * power * falloff * m * 0.6)
			# Взрыв запускает в ближайших обломках трещину: её фронт идёт от эпицентра и тратит энергию взрыва.
			if b.has_meta("cluster_cells") and b.get_meta("cluster_cells").size() > 24 and float(b.get_meta("shatter_cooldown", 0.0)) <= 0.0:
				b.set_meta("shatter_cooldown", 0.45)
				call_deferred("_damage_cluster", b, world_pos + dir * dist * 0.5, dir, power * falloff * 45.0, 9.0)
		elif b.has_method("explode_hit"):
			b.explode_hit(world_pos, radius, power, tool, dir, falloff)
		elif is_rb and b.has_method("take_hit"):
			b.take_hit(b.global_position, dir, 999.0, tool, maxf(8.0, b.mass * 9.0 * falloff + 6.0))
		elif is_rb and b.is_in_group("debris"):
			b.apply_central_impulse((dir + Vector3.UP * 0.45) * power * falloff * b.mass * 1.1)


# ------------------------------------------------------------------ Прогресс и статистика

func get_raw_damage_ratio() -> float:
	if total_house <= 0:
		return 0.0
	return clampf(float(destroyed_house) / float(total_house), 0.0, 1.0)


func get_progress() -> float:
	return clampf(get_raw_damage_ratio() / PROGRESS_TARGET_RATIO, 0.0, 1.0)


func is_fully_destroyed() -> bool:
	return total_house > 0 and float(destroyed_house) >= float(total_house) * PROGRESS_TARGET_RATIO


func get_static_cell_count() -> int:
	return cells.size()


func get_support_block_count() -> int:
	return block_counts.size()
