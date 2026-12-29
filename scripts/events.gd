extends Node
## Глобальная шина событий между миром, игроком и стрим-директором.

signal voxels_destroyed(count: int, tool: String, world_pos: Vector3, materials: Dictionary)
signal prop_destroyed(kind: String, tool: String, world_pos: Vector3)
signal structure_collapsed(count: int, world_pos: Vector3)
signal boost_triggered(kind: String)
signal tool_used(tool: String, did_hit: bool)

signal explosion_requested(pos: Vector3, radius: float, power: float, tool: String)
signal explosion_visual(pos: Vector3, radius: float)
signal debris_burst(pos: Vector3, colors: Array, count: int, power: float)
signal impact_fx(pos: Vector3, normal: Vector3, tool: String, color: Color, big: bool)
# Визуальные эффекты разрушения (дым, пыль, сыплющаяся крошка, угли, искры) — только графика.
signal carve_fx(world_center: Vector3, tool: String, mats: Dictionary, points: Array, count: int)
signal contact_fx(world_pos: Vector3, normal: Vector3, mats: Dictionary, energy: float, kind: String, points: Array)
signal camera_shake(amount: float)
signal hitmarker(kind: String)

# Здоровье, смерть и мебель-в-кубики
signal damage_player(amount: float, kind: String, source_pos: Vector3)
signal player_hurt(amount: float)
signal player_health(hp: float, max_hp: float)
signal player_died(kind: String)
signal prop_voxelize(xf: Transform3D, half_extents: Vector3, colors: Array, count: int, base_vel: Vector3, dir: Vector3, chip: bool)

# Контекст для чата и событий инструментов
signal fire_started(world_pos: Vector3)
signal c4_placed(world_pos: Vector3)
signal c4_detonated(count: int)
signal jetpack_state(active: bool)
signal overhang_collapsed(count: int, world_pos: Vector3)

# Самолёт VIBE-747: этапы рейса и разгерметизация.
signal plane_state_changed(state: String)
signal decompression_started(pos: Vector3)
# Глушилка: сигнал эфира подавлен (чат молчит 10 с, задание доната сбрасывается, лайнер падает).
signal jammer_activated
