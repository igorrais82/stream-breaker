class_name GameWorld
extends Node3D
## Локация: окружение, погода, два дома с воксельными стенами/крышей/лестницами,
## мебель, бусты, двор, деревья, забор, частицы и физические обломки.

const WATER_REFLECTION_SCRIPT := preload("res://scripts/water_reflection.gd")

const MAPS := {
	"house2": {
		"id": "house2",
		"name": "ДВУХЭТАЖНЫЙ ДОМ",
		"subtitle": "ЗАКАЗ №1 · КОТТЕДЖ",
		"client": "ЧАСТНЫЙ ЗАКАЗ",
		"order": 1,
		"peak": 0,
		"desc": "Кирпичный дом с двускатной крышей, двумя спальнями, кухней и гостиной. Отличный старт для начинающего разрушителя.",
		"viewers": 184,
		"difficulty": "ЛЕГКО",
		"floors": 2,
		"rooms": 6,
		"windows": 24,
		"sky_top": Color(0.09, 0.14, 0.23),
		"sky_horizon": Color(0.4, 0.44, 0.51),
	},
	"house3": {
		"id": "house3",
		"name": "ХРУЩЁВКА",
		"subtitle": "ЗАКАЗ №2 · ПЯТИЭТАЖКА",
		"client": "ТСЖ «БЕРЁЗКА»",
		"order": 2,
		"peak": 300,
		"desc": "Узкая пятиэтажная панельная хрущёвка: 13 м в ширину и 15 м в высоту. На каждом этаже — подъезд с бетонным крыльцом, лестничным маршем (с этажа на этаж он переходит с одной стороны подъезда на другую) и старым лифтом, встроенным в стену бетонного ядра, а по сторонам — две квартиры с кухней-прихожей и комнатой.",
		"viewers": 271,
		"difficulty": "СРЕДНЕ",
		"floors": 5,
		"rooms": 10,
		"windows": 49,
		"sky_top": Color(0.08, 0.13, 0.21),
		"sky_horizon": Color(0.36, 0.4, 0.47),
	},
	"manor": {
		"id": "manor",
		"name": "ОТЕЛЬ «ГРАНД»",
		"subtitle": "ЗАКАЗ №3 · ШИРОКИЙ ОТЕЛЬ",
		"client": "УПРАВЛЯЮЩИЙ ОТЕЛЕМ",
		"order": 3,
		"peak": 700,
		"desc": "Трёхэтажный, но очень широкий отель «Гранд»: 26 м фасада, портик с колоннами и парадной лестницей. Внутри — длинный коридор, 18 номеров с двух сторон, просторное лобби с ресепшеном, двумя парадными лестницами и большим золочёным лифтом, встроенным в стену ядра.",
		"viewers": 340,
		"difficulty": "СЛОЖНО",
		"floors": 3,
		"rooms": 19,
		"windows": 44,
		"sky_top": Color(0.1, 0.16, 0.26),
		"sky_horizon": Color(0.42, 0.47, 0.55),
	},
	"warehouse": {
		"id": "warehouse",
		"name": "СКЛАД НА СВАЯХ",
		"subtitle": "ЗАКАЗ №5 · ОПТОВЫЙ РЫНОК",
		"client": "ОПТОВЫЙ РЫНОК «ТЮКИ-КУЛИ»",
		"order": 5,
		"peak": 1800,
		"desc": "Старый деревянный склад на сваях у воды: антресоль, стеллажи, штабеля ящиков и бочки с горючим. Свай много, но перекрытия гнилые — рухнет всё красиво.",
		"viewers": 560,
		"difficulty": "ХАРД",
		"floors": 2,
		"rooms": 4,
		"windows": 18,
		"sky_top": Color(0.08, 0.13, 0.21),
		"sky_horizon": Color(0.37, 0.41, 0.47),
	},
	"factory": {
		"id": "factory",
		"name": "ЗАВОД «ГУДРОН»",
		"subtitle": "ЗАКАЗ №6 · ПРОМЗОНА",
		"client": "КОНЦЕРН «ТЯЖМАШ-ГУДРОН»",
		"order": 6,
		"peak": 2600,
		"desc": "Старый заводской цех 17×12 м: два этажа, диспетчерская со стеклянной стеной, склад-кладовка, цистерны на крыше, труба и эстакады. Бетон, кирпич и стекло — всё рассыпется по кубикам!",
		"viewers": 680,
		"difficulty": "ХАРД",
		"floors": 2,
		"rooms": 8,
		"windows": 57,
		"sky_top": Color(0.14, 0.12, 0.17),
		"sky_horizon": Color(0.56, 0.36, 0.28),
	},
	"tower": {
		"id": "tower",
		"name": "БАШНЯ VIBESTREAM",
		"subtitle": "ЗАКАЗ №7 · ФИНАЛ",
		"client": "СОВЕТ ДИРЕКТОРОВ VIBESTREAM",
		"order": 7,
		"peak": 3600,
		"desc": "Финал истории! Десятиэтажная стеклянная башня VibeStream Tower — 13×10 м, 30 м стен, 10 этажей, лифт на все 10 остановок, панорамные окна, студии на каждом уровне, корона с неоновой вывеской и антенной.",
		"viewers": 820,
		"difficulty": "ФИНАЛ",
		"floors": 10,
		"rooms": 28,
		"windows": 110,
		"sky_top": Color(0.06, 0.09, 0.24),
		"sky_horizon": Color(0.36, 0.28, 0.58),
	},
	"boeing": {
		"id": "boeing",
		"name": "ЛАЙНЕР VIBE-747",
		"subtitle": "ЗАКАЗ №8 · АВИАЛАЙНЕР",
		"client": "АВИАКОМПАНИЯ VIBE AIR",
		"order": 8,
		"peak": 4200,
		"desc": "Спецрейс после финала! На взлётной полосе стоит огромный лайнер VIBE-747: 40 м в длину, размах крыльев 38 м, салон с креслами, багажными полками и кабиной пилотов. Поднимись по трапу, войди в салон — дверь закроется, трап отъедет, и самолёт плавно взлетит. Пробоина в двери или стене запускает разгерметизацию, а при повреждении более 22% обшивки лайнер начнёт падать.",
		"viewers": 980,
		"difficulty": "ХАРД",
		"floors": 1,
		"rooms": 3,
		"windows": 49,
		"sky_top": Color(0.16, 0.26, 0.47),
		"sky_horizon": Color(0.88, 0.55, 0.36),
	},
	"office": {
		"id": "office",
		"name": "ОФИС VIBESTREAM",
		"subtitle": "ЗАКАЗ №4 · ШТАБ-КВАРТИРА",
		"client": "VIBESTREAM HQ",
		"order": 4,
		"peak": 1200,
		"desc": "Стеклянный офис платформы VibeStream: опенспейс с компьютерами, переговорные, серверная и неоновая вывеска на крыше. Личный заказ от руководства!",
		"viewers": 450,
		"difficulty": "ХАРД",
		"floors": 2,
		"rooms": 8,
		"windows": 38,
		"sky_top": Color(0.09, 0.13, 0.24),
		"sky_horizon": Color(0.33, 0.36, 0.52),
	},
	"tutorial": {
		"id": "tutorial",
		"name": "ОБУЧЕНИЕ · ДОМИК К.У.БА",
		"subtitle": "ТРЕНИРОВОЧНЫЙ ДОМ",
		"desc": "Маленький одноэтажный домик с тремя комнатами. Робот К.У.Б. научит пользоваться кувалдой и дрелью. Без стрима.",
		"viewers": 0,
		"difficulty": "ОБУЧЕНИЕ",
		"floors": 1,
		"rooms": 3,
		"windows": 6,
		"sky_top": Color(0.13, 0.22, 0.36),
		"sky_horizon": Color(0.5, 0.56, 0.63),
	},
}

## Настройки камеры и модельки стримера для меню-хаба (по центру экрана — герой, позади дом).
const HUB_SETTINGS := {
	"house2": {"streamer_pos": Vector3(0.0, 0.04, 9.7), "cam_pos": Vector3(0.0, 2.35, 15.4), "look": Vector3(0.0, 1.22, 9.7)},
	# Хрущёвка — пятиэтажка 15 м: камера хаба отъехала и поднята, чтобы здание помещалось в кадр.
	"house3": {"streamer_pos": Vector3(0.0, 0.04, 10.4), "cam_pos": Vector3(0.0, 3.6, 25.0), "look": Vector3(0.0, 7.2, 2.0)},
	# Отель — четырёхэтажный (12 м + крыша): камера хаба отъехала и поднята, чтобы здание помещалось в кадр.
	"manor": {"streamer_pos": Vector3(0.0, 0.04, 9.6), "cam_pos": Vector3(0.0, 3.0, 25.0), "look": Vector3(0.0, 4.6, 1.0)},
	"office": {"streamer_pos": Vector3(0.0, 0.04, 10.4), "cam_pos": Vector3(0.0, 2.8, 17.0), "look": Vector3(0.0, 1.95, 10.4)},
	"warehouse": {"streamer_pos": Vector3(0.0, 0.04, 10.7), "cam_pos": Vector3(0.0, 2.5, 16.5), "look": Vector3(0.0, 1.22, 10.7)},
	"factory": {"streamer_pos": Vector3(0.0, 0.04, 11.2), "cam_pos": Vector3(0.0, 2.4, 26.5), "look": Vector3(0.0, 3.6, 1.0)},
	# Башня 30 м + корона и антенна (~36 м): камера отъехала, смотрит вверх и берёт более широкий угол (fov 86),
	# чтобы в кадр целиком поместились и корона с вывеской, и стример на переднем плане.
	"tower": {"streamer_pos": Vector3(0.0, 0.04, 16.0), "cam_pos": Vector3(0.0, 3.0, 32.0), "look": Vector3(0.0, 9.2, 1.0), "fov": 86.0},
	# VIBE-747 на полосе: камера сзади-слева, видно хвост, крылья, двигатели и стримера на переднем плане.
	"boeing": {"streamer_pos": Vector3(-8.5, 0.04, 24.0), "cam_pos": Vector3(-18.0, 5.5, 44.0), "look": Vector3(0.0, 4.0, 2.0), "fov": 62.0},
}


const FENCE_COLOR := Color(0.86, 0.84, 0.77)

var map_id := "house2"
var data: Dictionary = {}
var voxel: VoxelWorld
var grid_pos := Vector3.ZERO
var house_w := 24
var house_d := 20
var porch_depth := 4
var spawn_point := Vector3(0.0, 0.05, 13.2)
var spawn_yaw := 0.0
# Воксельная машина «ВЕКТОР S4» у двухэтажного дома (только карта house2).
var vehicle: CarVehicle = null
var floor_tops: Array[float] = [0.5]

var _cam_ref: Camera3D
var _fx_root: Node3D
var _env_node: WorldEnvironment
var _water_refl: Node3D
var _sun: DirectionalLight3D
var _fill_light: DirectionalLight3D
var _rain_mm: MultiMeshInstance3D
var _rain_mat: ShaderMaterial
# Грубая карта укрытий от дождя (как в Teardown): 2D-сетка высот 0.5 м на 64×64 м вместо рейкастов
# на каждую каплю. Обновляется инкрементально (до 12 колонок 0.5 м за кадр) по dirty-списку воксельного мира.
const ROOF_N := 128
const ROOF_ORIGIN := Vector2(-32.0, -32.0)
const ROOF_SIZE := 64.0
const ROOF_MAX_H := 48.0
const ROOF_UPDATE_BUDGET := 12
var _roof_heights := PackedFloat32Array()
var _roof_img: Image
var _roof_tex: ImageTexture
# Песочница: ручное время суток, дождь и туман (поверх пресета графики).
var _sky_mat: ShaderMaterial
var _dome_mat: ShaderMaterial
var _sky_dome: MeshInstance3D
var _sky_base_top := Color(0.09, 0.14, 0.23)
var _sky_base_hor := Color(0.4, 0.44, 0.51)
var _sandbox_env_custom := false
var _sandbox_weather_custom := false
var _sandbox_time_hour := -1.0
var _sandbox_rain := false
var _sandbox_fog_mult := 1.0
var _clouds: Array = []
var _cloud_mat: StandardMaterial3D
var _sur_glow_mat: StandardMaterial3D
var _debris: Array = []
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _debris_phys: PhysicsMaterial
var _tile_mats: Dictionary = {}
var _explosion_guard := 0
var _gfx_level := -1

# C-4, огонь и воксельные обломки мебели.
# C-4 ослаблена в несколько раз: радиус 2.35 м (было 4.8), мощность 6 (было 14) —
# один заряд выбивает лишь локальную вмятину и не сносит дом за пару применений.
const C4_RADIUS := 2.35
const C4_POWER := 6.0
const MAX_DEBRIS_BODIES := 330
var c4_charges: Array = []
var c4_radius_mult := 1.0
var c4_power_mult := 1.0
# Легендарные скины взрывчатки (выставляет player._apply_legend_world()): множители радиуса и поджог после взрыва.
var legend_c4_mult := 1.0
var legend_c4_fire := false
var legend_grenade_mult := 1.0
var legend_grenade_fire := false
var legend_molotov_mult := 1.0
var legend_rpg_fire := false
var _fire_mm: MultiMeshInstance3D
var _fire_lights: Array[OmniLight3D] = []
var _dfx: DestructionFx
var _c4_sequence := 0

# Ракеты РПГ, учебные маркеры и робот К.У.Б. (только для карты tutorial)
const ROCKET_SPEED := 23.0
var _rockets: Array = []
var kub: KubRobot
var tutorial_markers: Dictionary = {}

# Лифты (хрущёвка — старый маленький, отель — большой роскошный).
var elevators: Array = []

# ====================================================================== САМОЛЁТ «ЛАЙНЕР VIBE-747» (КАРТА BOEING)
# Самолёт — отдельный воксельный мир, вложенный в plane_root: он взлетает, летит, падает и крушится,
# а статичная полоса, аэровокзал и отъезжающий трап остаются в мире.
# Падение начинается только при катастрофических разрушениях: уничтожено ≥22% вокселей самолёта
# (прочность ≤78%, прогресс контракта ≥88%). Мелкие пробоины, окна и даже разгерметизация сами по себе
# лайнер не роняют — он продолжает полёт, пока разрушения не станут действительно огромными.
const PLANE_FALL_RAW := 0.22
## Центр масс лайнера в локальных координатах plane_root: вокруг него кувыркается падающий самолёт.
const PLANE_TUMBLE_PIVOT := Vector3(0.0, 3.2, 0.0)
## Опорные точки габарита лайнера (локально): низ/верх фюзеляжа, законцовки крыльев, киль, стабилизаторы,
## нос и хвост. Нужны, чтобы при кувыркании ловить касание земли любой частью корпуса, а не только брюхом.
const PLANE_HULL_POINTS := [
	Vector3(0.0, 0.7, -20.0), Vector3(0.0, 3.0, -20.0),
	Vector3(-3.75, 1.0, -10.0), Vector3(3.75, 1.0, -10.0),
	Vector3(-3.75, 5.8, -10.0), Vector3(3.75, 5.8, -10.0),
	Vector3(-3.75, 1.0, 10.0), Vector3(3.75, 1.0, 10.0),
	Vector3(-3.75, 5.8, 10.0), Vector3(3.75, 5.8, 10.0),
	Vector3(-19.0, 2.0, 4.0), Vector3(19.0, 2.0, 4.0),
	Vector3(-19.0, 4.2, 4.0), Vector3(19.0, 4.2, 4.0),
	Vector3(-8.75, 4.2, 21.5), Vector3(8.75, 4.2, 21.5),
	Vector3(0.0, 15.0, 19.5), Vector3(0.0, 15.0, 14.0),
	Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.45, -12.5),
]
# Размер q-клетки детализированного самолёта в мелких вокселях (0.25 м = 2×2×2 вокселя 0.125 м).
const PLANE_PQ := 2
const BOEING_CRUISE_ALT := 115.0
var plane_root: Node3D
var plane_voxel: VoxelWorld
var bridge_voxel: VoxelWorld
var plane_state := "ground"          # ground / closing / roll / climb / cruise / falling / crashed
var plane_door_closed := false
var plane_time := 0.0
var plane_speed := 0.0
var plane_vy := 0.0
var plane_pitch := 0.0
var plane_roll := 0.0
var plane_fall_side := 1.0
# Свободное «кубическое» падение: угловая скорость кувыркания вокруг центра масс (тангаж, рыскание, крен), рад/с.
var plane_tumble := Vector3.ZERO
# Предметы, выпущенные/уроненные на борту летящего самолёта: мир переносит их вместе с лайнером.
var _plane_loose: Array = []
var _plane_prev_xf := Transform3D.IDENTITY
var _plane_has_prev_xf := false
var _plane_breach_blocks: Dictionary = {}
var _plane_shake_acc := 0.0
var _plane_ready := false
var _bridge_retract := 0.0
# Разгерметизация
var decompression_active := false
var decompression_time := 0.0
var _decomp_breach_world := Vector3.ZERO
var _plane_breach_local := Vector3.ZERO
var _plane_breach_normal_local := Vector3(1.0, 0.0, 0.0)
var _plane_pressure_checked := false
var _cabin_keep: Dictionary = {}
var plane_door_leaf: StaticBody3D = null
var _plane_door_anim_t := 0.0
var _plane_door_cells: Dictionary = {}
var plane_wreck_parts: Array = []
var _plane_crash_world := Vector3.ZERO
var _plane_crash_ground_cells := 0
var _plane_crash_parts := 0
var _plane_crash_shatter_cells := 0
var _plane_crash_shatter_ratio := 0.0
var _plane_crash_cubes := 0
var _plane_crash_extra_parts := 0
var _decomp_shake_acc := 0.0
var _decomp_erode_acc := 0.0
var _decomp_erode_total := 0
var _decomp_erode_cubes := 0
var _decomp_candidates: Array = []
var _decomp_near: Array = []
var _decomp_near_step := 0
var _decomp_rng := RandomNumberGenerator.new()
var _decomp_particles: CPUParticles3D
var _decomp_glow: OmniLight3D
var _base_fog_density := 0.0052
# Земля для полёта: в карте boeing она следует за камерой, чтобы самолёт мог лететь бесконечно.
var _ground_mesh: MeshInstance3D
var _ground_body: StaticBody3D
var _fx_runway_adjust := false
# Воксельная земля (кубики 0.25 м, неровности, трава/грунт): чанки вокруг фокуса + дальняя плоскость.
var _ground_terrain: GroundTerrain
var _ground_far_mat: ShaderMaterial
var _terrain_occ: Dictionary = {}
var _grass_requests: Array = []
var _ground_focus_last := Vector2(0.0, 8.0)
var _crash_focus := Vector2.ZERO
var _ground_rect_last := Rect2(-99999.0, -99999.0, 0.0, 0.0)
var _ground_rect_extra_last := Rect2(-99999.0, -99999.0, 0.0, 0.0)
var _plane_safety_floor: StaticBody3D = null
var _player_aboard_carry := false

# Бусты: перед домом, по периметру (слева/справа/сзади) и внутри дома на каждом этаже.
const HOUSE2_BOOSTS := [
	# передний двор
	["puddle", Vector3(2.4, 0.0, 10.2)],
	["trampoline", Vector3(-7.8, 0.0, 12.0)],
	["speed", Vector3(9.4, 0.035, 11.2)],
	["ice", Vector3(6.6, 0.0, 15.6)],
	# левая сторона
	["speed", Vector3(-10.2, 0.0, 0.2)],
	["puddle", Vector3(-10.0, 0.0, 6.8)],
	["trampoline", Vector3(-12.9, 0.0, -3.0)],
	# правая сторона
	["ice", Vector3(9.8, 0.0, 3.2)],
	["speed", Vector3(10.8, 0.0, 8.6)],
	["trampoline", Vector3(10.2, 0.0, -3.4)],
	# задняя сторона
	["puddle", Vector3(0.0, 0.0, -7.6)],
	["speed", Vector3(-4.2, 0.0, -7.4)],
	["ice", Vector3(4.2, 0.0, -7.4)],
	["trampoline", Vector3(11.4, 0.0, -8.3)],
	# внутри дома: 1 этаж (прихожая, гостиная, кухня), 2 этаж (спальни)
	["speed", Vector3(1.35, 0.535, 3.7)],
	["ice", Vector3(-1.05, 0.5, 2.0)],
	["puddle", Vector3(-2.7, 0.5, -2.0)],
	["speed", Vector3(2.6, 3.535, 1.0)],
	["ice", Vector3(-2.9, 3.5, 0.1)],
]
const HOUSE3_BOOSTS := [
	# передний двор (узкий)
	["puddle", Vector3(-4.4, 0.0, 8.6)],
	["trampoline", Vector3(4.8, 0.0, 9.2)],
	["speed", Vector3(-7.4, 0.035, 10.2)],
	["ice", Vector3(3.4, 0.0, 10.6)],
	# бока
	["speed", Vector3(-9.2, 0.0, 2.4)],
	["puddle", Vector3(-9.0, 0.0, -1.6)],
	["trampoline", Vector3(9.2, 0.0, 1.6)],
	["ice", Vector3(9.0, 0.0, -2.6)],
	# задний двор
	["puddle", Vector3(0.4, 0.0, -6.4)],
	["speed", Vector3(-3.6, 0.0, -6.4)],
	["ice", Vector3(3.8, 0.0, -6.4)],
	["trampoline", Vector3(7.8, 0.0, -6.4)],
	# подъезд: 1 этаж (восточная половина холла) и лестничные площадки 2–5 этажей
	["speed", Vector3(2.3, 0.5, 2.2)],
	["speed", Vector3(2.3, 3.5, 3.75)],
	["puddle", Vector3(2.3, 6.5, 3.75)],
	["speed", Vector3(2.3, 9.5, 3.75)],
	["ice", Vector3(2.3, 12.5, 3.75)],
]
const MANOR_BOOSTS := [
	# передний двор
	["puddle", Vector3(3.0, 0.0, 8.4)],
	["trampoline", Vector3(-6.0, 0.0, 9.0)],
	["speed", Vector3(9.0, 0.035, 8.6)],
	["ice", Vector3(-3.0, 0.0, 10.4)],
	["speed", Vector3(-16.2, 0.0, 2.0)],
	["puddle", Vector3(-16.4, 0.0, -2.0)],
	["trampoline", Vector3(16.4, 0.0, 2.0)],
	["ice", Vector3(16.6, 0.0, -2.2)],
	["puddle", Vector3(0.0, 0.0, -7.8)],
	["speed", Vector3(-6.0, 0.0, -7.6)],
	["ice", Vector3(6.0, 0.0, -7.6)],
	["trampoline", Vector3(12.0, 0.0, -7.8)],
	# коридоры и лобби: 1 этаж, 2 этаж, 3 этаж
	["speed", Vector3(-8.5, 0.5, 0.25)],
	["ice", Vector3(8.5, 0.5, 0.25)],
	["speed", Vector3(-8.5, 3.5, 0.25)],
	["ice", Vector3(8.5, 3.5, 0.25)],
	["puddle", Vector3(-8.5, 6.5, 0.25)],
	["speed", Vector3(8.5, 6.5, 0.25)],
]
const OFFICE_BOOSTS := [
	# передний двор
	["puddle", Vector3(2.8, 0.0, 10.4)],
	["trampoline", Vector3(-4.4, 0.0, 11.4)],
	["speed", Vector3(6.2, 0.035, 10.6)],
	["speed", Vector3(9.4, 0.035, 11.6)],
	["ice", Vector3(5.6, 0.0, 15.4)],
	["ice", Vector3(14.4, 0.0, 13.6)],
	# левая сторона
	["speed", Vector3(-10.6, 0.0, 4.4)],
	["puddle", Vector3(-11.4, 0.0, -2.6)],
	# правая сторона
	["ice", Vector3(11.4, 0.0, 2.2)],
	["trampoline", Vector3(12.8, 0.0, 6.8)],
	# задняя сторона
	["puddle", Vector3(0.0, 0.0, -8.0)],
	["speed", Vector3(-4.4, 0.0, -8.0)],
	["ice", Vector3(4.4, 0.0, -8.0)],
	["trampoline", Vector3(-12.0, 0.0, -8.0)],
	["trampoline", Vector3(12.2, 0.0, -8.0)],
	# внутри: лобби, опенспейс, серверная (1 этаж) и центр второго этажа
	["speed", Vector3(-0.5, 0.535, 3.0)],
	["ice", Vector3(-2.9, 0.5, -2.4)],
	["puddle", Vector3(3.8, 0.5, -2.1)],
	["ice", Vector3(1.2, 3.535, 2.4)],
]
const WAREHOUSE_BOOSTS := [
	# передний двор
	["puddle", Vector3(2.9, 0.0, 10.6)],
	["trampoline", Vector3(-6.2, 0.0, 11.8)],
	["speed", Vector3(8.6, 0.035, 11.0)],
	["ice", Vector3(5.8, 0.0, 15.2)],
	# левая сторона
	["speed", Vector3(-11.2, 0.0, 4.2)],
	["puddle", Vector3(-11.6, 0.0, -2.4)],
	["trampoline", Vector3(-12.4, 0.0, 8.2)],
	# правая сторона
	["ice", Vector3(11.4, 0.0, 2.6)],
	["speed", Vector3(12.2, 0.0, 6.4)],
	["trampoline", Vector3(12.8, 0.0, -2.8)],
	# задняя сторона (у воды)
	["puddle", Vector3(0.4, 0.0, -8.0)],
	["speed", Vector3(-4.6, 0.0, -7.8)],
	["ice", Vector3(4.6, 0.0, -7.8)],
	# внутри склада: 1 этаж и антресоль
	["speed", Vector3(-2.2, 0.535, 3.6)],
	["ice", Vector3(1.9, 0.5, -2.6)],
	["puddle", Vector3(-4.6, 0.5, -2.4)],
	["speed", Vector3(2.6, 3.535, -1.6)],
	["ice", Vector3(-1.6, 3.5, 3.0)],
]
const FACTORY_BOOSTS := [
	# передний двор
	["puddle", Vector3(2.8, 0.0, 9.8)],
	["trampoline", Vector3(-5.6, 0.0, 11.6)],
	["speed", Vector3(7.6, 0.035, 10.2)],
	["ice", Vector3(4.4, 0.0, 14.8)],
	# левая сторона
	["speed", Vector3(-13.4, 0.0, 3.8)],
	["puddle", Vector3(-13.8, 0.0, -2.2)],
	["trampoline", Vector3(-14.6, 0.0, 7.8)],
	# правая сторона
	["ice", Vector3(13.6, 0.0, 2.4)],
	["speed", Vector3(14.0, 0.0, 6.6)],
	["trampoline", Vector3(14.4, 0.0, -2.6)],
	# задняя сторона
	["puddle", Vector3(0.4, 0.0, -8.4)],
	["speed", Vector3(-4.6, 0.0, -8.2)],
	["ice", Vector3(4.8, 0.0, -8.2)],
	["trampoline", Vector3(11.0, 0.0, -8.4)],
	# внутри цеха: 1 этаж и 2 этаж
	["speed", Vector3(-4.8, 0.535, 4.4)],
	["ice", Vector3(4.6, 0.5, -3.6)],
	["puddle", Vector3(-5.0, 0.5, -3.2)],
	["speed", Vector3(-4.4, 3.535, 4.4)],
	["ice", Vector3(0.0, 3.5, 1.6)],
	["puddle", Vector3(4.6, 3.5, -3.6)],
]
const TOWER_BOOSTS := [
	# площадь перед башней
	["puddle", Vector3(2.4, 0.0, 8.8)],
	["trampoline", Vector3(-4.8, 0.0, 10.4)],
	["speed", Vector3(5.2, 0.035, 9.8)],
	["ice", Vector3(-3.2, 0.0, 13.8)],
	# боковые и задняя стороны
	["speed", Vector3(-9.8, 0.035, 4.0)],
	["puddle", Vector3(-10.0, 0.0, -1.8)],
	["trampoline", Vector3(-9.8, 0.0, 7.6)],
	["ice", Vector3(10.0, 0.0, 2.2)],
	["speed", Vector3(10.2, 0.0, 6.4)],
	["trampoline", Vector3(10.0, 0.0, -2.8)],
	["puddle", Vector3(0.0, 0.0, -6.6)],
	["speed", Vector3(-4.0, 0.0, -6.6)],
	["ice", Vector3(4.0, 0.0, -6.6)],
	# внутри: лобби и этажи 2, 4, 6, 8, 10
	["speed", Vector3(-3.8, 0.535, 2.6)],
	["ice", Vector3(2.3, 0.5, 3.1)],
	["puddle", Vector3(-4.0, 0.5, 0.3)],
	["ice", Vector3(1.4, 3.535, 3.3)],
	["speed", Vector3(-3.6, 9.5, 3.0)],
	["puddle", Vector3(1.6, 15.5, 3.0)],
	["speed", Vector3(-3.6, 21.5, 3.0)],
	["ice", Vector3(-3.2, 27.5, 2.8)],
]
const BOEING_BOOSTS := [
	# перрон и полоса вокруг трапа (в самолёт бусты не ставятся — он улетает)
	["speed", Vector3(-13.5, 0.035, -9.4)],
	["ice", Vector3(-14.6, 0.0, -15.2)],
	["trampoline", Vector3(-18.2, 0.0, -11.8)],
	["puddle", Vector3(-12.8, 0.0, -16.2)],
	["speed", Vector3(-24.0, 0.035, -5.0)],
	["ice", Vector3(-23.0, 0.0, -19.0)],
	["trampoline", Vector3(-28.0, 0.0, -12.5)],
	["puddle", Vector3(-9.5, 0.0, -24.0)],
	["speed", Vector3(22.0, 0.035, -8.0)],
	["ice", Vector3(24.0, 0.0, 14.0)],
	["trampoline", Vector3(20.0, 0.0, 24.0)],
	["puddle", Vector3(-6.0, 0.0, 28.0)],
]


static func map_data(id: String) -> Dictionary:
	return MAPS.get(id, MAPS["house2"])


func _ready() -> void:
	Events.explosion_requested.connect(_on_explosion_requested)
	Events.explosion_visual.connect(_on_explosion_visual)
	Events.debris_burst.connect(_on_debris_burst)
	Events.impact_fx.connect(_on_impact_fx)
	Events.prop_voxelize.connect(_on_prop_voxelize)
	_debris_phys = PhysicsMaterial.new()
	_debris_phys.friction = 0.9
	_debris_phys.bounce = 0.08


func set_camera(cam: Camera3D) -> void:
	_cam_ref = cam


func build(id: String) -> void:
	map_id = id
	data = map_data(id)
	_rng.seed = 90210 if id == "house2" else 77113
	grid_pos = Vector3(-house_w * 0.25, 0.0, -house_d * 0.25)
	_fx_root = Node3D.new()
	_fx_root.name = "FX"
	add_child(_fx_root)
	_setup_environment()
	# Планарные отражения для луж на уровне земли (ВЫСОКИЕ / УЛЬТРА): одна зеркальная камера на мир.
	_water_refl = WATER_REFLECTION_SCRIPT.new()
	_water_refl.name = "WaterReflection"
	add_child(_water_refl)
	_setup_ground()
	voxel = VoxelWorld.new()
	voxel.name = "Voxels"
	voxel.position = grid_pos
	add_child(voxel)
	# Эффекты разрушения: дым, пыль, сыплющаяся крошка, угли (только графика, см. destruction_fx.gd).
	_dfx = DestructionFx.new()
	_dfx.name = "DestructionFx"
	_dfx.voxel = voxel
	_fx_root.add_child(_dfx)
	if id == "house3":
		_build_map_house3()
	elif id == "tutorial":
		_build_map_tutorial()
	elif id == "manor":
		_build_map_manor()
	elif id == "office":
		_build_map_office()
	elif id == "warehouse":
		_build_map_warehouse()
	elif id == "factory":
		_build_map_factory()
	elif id == "tower":
		_build_map_tower()
	elif id == "boeing":
		_build_map_boeing()
	else:
		_build_map_house2()
	voxel.finalize_initial_build()
	_setup_ground_terrain()
	_spawn_vehicles(id)
	_build_surroundings()
	_setup_backdrop_and_weather()
	_setup_fire_visuals()
	# Применяем текущий пресет графики (тени, SSAO, Bloom, туман, SSR/SSIL, дождь, отражения в лужах).
	apply_graphics(Gfx.quality)


## Применяет пресет графики к миру на лету (без перезагрузки локации).
func apply_graphics(level: int = -1) -> void:
	var lvl: int = Gfx.quality if level < 0 else clampi(level, 0, Gfx.PRESETS.size() - 1)
	_gfx_level = lvl
	var p: Dictionary = Gfx.preset(lvl)
	if _env_node != null and _env_node.environment != null:
		Gfx.apply_environment(_env_node.environment, lvl)
	if _sun != null:
		Gfx.apply_sun(_sun, lvl)
	# Дождь: количество капель зависит от пресета (35% / 100% / 130% / 160%).
	if _rain_mm != null and _rain_mm.multimesh != null:
		var total := _rain_mm.multimesh.instance_count
		_rain_mm.multimesh.visible_instance_count = clampi(int(round(float(total) * float(p["rain"]))), 1, total)
	# Лужи и лёд: на высоких/ультре — зеркальные отражения (планарная камера + шейдер лужи, SSR на Ультре).
	var any_reflect := false
	for ch in get_children():
		if ch is BoostZone and ch.has_method("set_graphics"):
			ch.set_graphics(lvl)
			if ch.has_method("has_planar_reflection") and ch.has_planar_reflection():
				any_reflect = true
	if _water_refl != null and is_instance_valid(_water_refl):
		_water_refl.call("set_enabled", any_reflect)
	# Время суток и погода применяются всегда (в том числе значения по умолчанию для карты),
	# а ручные настройки из песочницы переживают смену пресета графики.
	_apply_sandbox_env()


# ====================================================================== ПЕСОЧНИЦА: ВРЕМЯ СУТОК, ПОГОДА

func default_day_hour() -> float:
	# У каждой локации своё красивое время суток (в песочнице меняется ползунком «ВРЕМЯ СУТОК»).
	match map_id:
		"tutorial":
			return 10.0   # день
		"house2":
			return 20.2   # пригород: тёплый закат/сумерки
		"house3":
			return 21.6   # город: ночь с луной и окнами
		"manor":
			return 17.6   # отель: золотой час
		"office":
			return 20.0   # офис: вечер
		"warehouse":
			return 22.0   # склад: глубокая ночь
		"factory":
			return 18.3   # завод: закат
		"tower":
			return 21.0   # башня: ночь
		"boeing":
			return 17.0   # аэродром: закат
	return 22.0


func get_sandbox_rain() -> bool:
	if _rain_mm == null:
		return false
	return _rain_mm.visible


func set_sandbox_time(hour: float) -> void:
	_sandbox_time_hour = clampf(hour, 0.0, 24.0)
	_sandbox_env_custom = true
	_apply_sandbox_env()


func set_sandbox_rain(on: bool) -> void:
	_sandbox_rain = on
	_sandbox_env_custom = true
	_sandbox_weather_custom = true
	_apply_sandbox_env()


func set_sandbox_fog(mult: float) -> void:
	_sandbox_fog_mult = clampf(mult, 0.0, 2.5)
	_sandbox_env_custom = true
	_sandbox_weather_custom = true
	_apply_sandbox_env()


## Пересчитывает небо, свет, луну, облака и туман по часу суток (0…24) и погоде.
## Ночь — глубокая тёмно-синяя, с яркой детальной луной и звёздами; утро/вечер — тёплые сумерки;
## день — яркое голубое небо с белыми воксельными облаками и тёплым солнцем.
func _apply_sandbox_env() -> void:
	if _env_node == null or _env_node.environment == null or _sun == null:
		return
	var env := _env_node.environment
	var hour := _sandbox_time_hour if _sandbox_time_hour >= 0.0 else default_day_hour()
	hour = fposmod(hour, 24.0)
	var ang := (hour - 6.0) / 12.0 * PI
	var sin_h := sin(ang)
	var day_k := smoothstep(0.0, 0.38, sin_h)
	var night_k := smoothstep(0.0, 1.0, clampf((-sin_h + 0.04) / 0.32, 0.0, 1.0))
	var morning_k := clampf(1.0 - absf(hour - 6.4) / 2.2, 0.0, 1.0)
	var evening_k := clampf(1.0 - absf(hour - 17.8) / 2.5, 0.0, 1.0)
	var twilight := clampf(morning_k + evening_k, 0.0, 1.0)
	if map_id == "boeing" and hour >= 15.0 and hour <= 20.0:
		evening_k = maxf(evening_k, clampf(1.0 - absf(hour - 17.3) / 2.7, 0.0, 1.0))
		twilight = maxf(twilight, evening_k)
	var rain_on := _sandbox_rain and map_id != "tutorial" and map_id != "boeing"
	if _rain_mm != null:
		_rain_mm.visible = rain_on
	var weather_fx := _sandbox_weather_custom
	var rain_heavy := rain_on and weather_fx
	var dim_rain := 0.84 if rain_heavy else 1.0

	# --- Небо: ночь — почти чёрный индиго с оттенком карты, день — насыщенный голубой, сумерки — тёплые.
	var sky_top_day := Color(0.12, 0.37, 0.82)
	var sky_hor_day := Color(0.63, 0.84, 0.98)
	var sky_top_night := Color(0.002, 0.005, 0.020).lerp(_sky_base_top * 0.11, 0.22)
	var sky_hor_night := Color(0.010, 0.020, 0.058).lerp(_sky_base_hor * 0.11, 0.26)
	var sky_top := sky_top_night.lerp(sky_top_day, day_k)
	var sky_hor := sky_hor_night.lerp(sky_hor_day, day_k)
	var is_evening := evening_k >= morning_k
	if twilight > 0.01:
		var warm_top := Color(0.20, 0.15, 0.42) if is_evening else Color(0.28, 0.24, 0.52)
		var warm_hor := Color(1.0, 0.47, 0.28) if is_evening else Color(1.0, 0.70, 0.58)
		sky_top = sky_top.lerp(warm_top, clampf(twilight * 0.52 * (1.0 - day_k * 0.45), 0.0, 0.52))
		sky_hor = sky_hor.lerp(warm_hor, clampf(twilight * 0.92 * (1.0 - day_k * 0.22), 0.0, 0.92))
	if rain_heavy:
		var rain_gray := Color(0.36, 0.41, 0.5)
		sky_top = sky_top.lerp(rain_gray * (0.35 if night_k > 0.5 else 0.85), 0.45)
		sky_hor = sky_hor.lerp(rain_gray * (0.5 if night_k > 0.5 else 1.0), 0.45)
	var star := clampf(night_k * 1.15 - 0.12, 0.0, 1.0) * (1.0 - twilight * 0.35)
	star *= (0.3 if rain_on else 1.0)
	var moon_amt := clampf(night_k * 0.95 + twilight * 0.12, 0.0, 1.0) * (0.25 if rain_on else 1.0)
	var moon_dir := Vector3(-0.16, 0.33, -0.93).normalized()
	if _sky_mat != null:
		_sky_mat.set_shader_parameter("top_color", Vector3(sky_top.r, sky_top.g, sky_top.b))
		_sky_mat.set_shader_parameter("horizon_color", Vector3(sky_hor.r, sky_hor.g, sky_hor.b))
		_sky_mat.set_shader_parameter("star_amount", star)
		_sky_mat.set_shader_parameter("moon_amount", moon_amt)
		_sky_mat.set_shader_parameter("moon_dir", moon_dir)
		_sky_mat.set_shader_parameter("energy", (0.95 + 0.08 * day_k) * dim_rain)
	if _dome_mat != null:
		_dome_mat.set_shader_parameter("top_color", Vector3(sky_top.r, sky_top.g, sky_top.b))
		_dome_mat.set_shader_parameter("horizon_color", Vector3(sky_hor.r, sky_hor.g, sky_hor.b))
		_dome_mat.set_shader_parameter("star_amount", star)
		_dome_mat.set_shader_parameter("moon_amount", moon_amt)
		_dome_mat.set_shader_parameter("moon_dir", moon_dir)
		_dome_mat.set_shader_parameter("energy", 1.0)

	# --- Свет: солнце днём/на рассвете/закате, холодная луна ночью.
	var sun_azim := lerpf(-1.15, 1.15, clampf((hour - 6.0) / 12.0, 0.0, 1.0))
	var sun_elev := lerpf(0.16, 0.86, day_k) + twilight * 0.04
	# Источник света — со стороны фасада/камеры (+Z), чтобы стены и двор были освещены;
	# сама луна на небе рисуется в своей точке (moon_dir выше) и задаёт лишь холодный оттенок.
	var sun_dir := Vector3(sin(sun_azim) * 0.75, sun_elev, 0.62).normalized()
	var moon_light_src := Vector3(-0.32, 0.55, 0.77).normalized()
	var sun_col := Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.70, 0.42), twilight * 0.8)
	if not is_evening:
		sun_col = sun_col.lerp(Color(1.0, 0.8, 0.7), twilight * 0.45)
	var sun_energy := lerpf(0.58, 1.62, day_k) + twilight * 0.34 * (1.0 - night_k)
	sun_energy *= (1.0 - night_k * 0.55)
	var moon_col := Color(0.5, 0.64, 1.0)
	var moon_energy := lerpf(0.4, 0.3, night_k)
	var light_src := sun_dir.lerp(moon_light_src, night_k).normalized()
	var light_col := sun_col.lerp(moon_col, night_k)
	var light_energy := lerpf(sun_energy, moon_energy, night_k) * dim_rain
	if rain_on and rain_heavy:
		light_energy *= 0.85
	if absf(light_src.y) < 0.02:
		light_src.y = 0.02
	_sun.global_transform = Transform3D(Basis.looking_at(-light_src, Vector3.UP if absf(light_src.y) < 0.98 else Vector3.FORWARD), Vector3.ZERO)
	_sun.light_color = light_col
	_sun.light_energy = light_energy
	if _fill_light != null:
		var fill_col := Color(0.12, 0.2, 0.46).lerp(Color(0.62, 0.74, 0.94), day_k)
		fill_col = fill_col.lerp(Color(0.95, 0.56, 0.42), twilight * 0.35)
		_fill_light.light_color = fill_col
		_fill_light.light_energy = lerpf(0.3, 0.22, day_k) * dim_rain
		_fill_light.rotation_degrees = Vector3(-48.0, 145.0, 0.0)

	# --- Окружение: ночью реально темно, днём ярко и тепло; дымка меняет цвет.
	env.ambient_light_color = Color(0.14, 0.2, 0.4).lerp(Color(0.56, 0.67, 0.87), day_k)
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.78, 0.6, 0.54), twilight * 0.25)
	env.ambient_light_energy = (lerpf(0.17, 0.95, day_k) + twilight * 0.2 * (1.0 - night_k * 0.6)) * dim_rain
	env.tonemap_exposure = lerpf(0.92, 1.04, day_k)
	env.fog_enabled = true
	var fog_col := Color(0.02, 0.032, 0.075).lerp(Color(0.62, 0.78, 0.93), day_k)
	fog_col = fog_col.lerp(Color(0.95, 0.54, 0.36), twilight * 0.55)
	env.fog_light_color = fog_col
	env.fog_density = maxf(0.0008, _base_fog_density * _sandbox_fog_mult * (1.55 if rain_heavy else 1.0) * lerpf(0.85, 1.0, day_k))
	# --- Воксельные облака: белые днём, золотисто-розовые на закате, тёмно-синие ночью.
	if _cloud_mat != null:
		var cloud_tint := Color(0.12, 0.16, 0.29).lerp(Color(1.0, 1.0, 1.0), day_k)
		cloud_tint = cloud_tint.lerp(Color(1.0, 0.72, 0.58), twilight * 0.7 * (1.0 - night_k * 0.5))
		if rain_on:
			cloud_tint = cloud_tint.lerp(Color(0.36, 0.4, 0.5), 0.55)
		_cloud_mat.albedo_color = cloud_tint * dim_rain
	# Окна и огни дальних фоновых зданий: днём — тёмные стёкла, вечером/ночью — тёплое свечение.
	if _sur_glow_mat != null:
		var glow_k := clampf(night_k * 0.9 + twilight * 0.35, 0.0, 1.0) * (1.0 - day_k * 0.7)
		_sur_glow_mat.albedo_color = Color(0.34, 0.38, 0.44).lerp(Color(1.28, 1.18, 0.96), glow_k)


# ====================================================================== ОКРУЖЕНИЕ

func _setup_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	# Ночное небо: собственный sky-шейдер с градиентом, звёздами и луной.
	# Раньше ProceduralSkyMaterial с тёмными цветами после тонмаппинга давал почти чёрный кадр.
	var base_top: Color = data.get("sky_top", Color(0.09, 0.14, 0.23))
	var base_hor: Color = data.get("sky_horizon", Color(0.4, 0.44, 0.51))
	var top_col := Color(clampf(base_top.r * 1.5 + 0.05, 0.0, 1.0), clampf(base_top.g * 1.5 + 0.07, 0.0, 1.0), clampf(base_top.b * 1.45 + 0.14, 0.0, 1.0))
	var hor_col := Color(clampf(base_hor.r * 1.25 + 0.06, 0.0, 1.0), clampf(base_hor.g * 1.25 + 0.08, 0.0, 1.0), clampf(base_hor.b * 1.25 + 0.14, 0.0, 1.0))
	var is_sunset := map_id == "boeing"
	_sky_base_top = top_col
	_sky_base_hor = hor_col
	var sky_sh := Shader.new()
	sky_sh.code = """shader_type sky;
uniform vec3 top_color : source_color = vec3(0.17, 0.25, 0.48);
uniform vec3 horizon_color : source_color = vec3(0.55, 0.62, 0.8);
uniform vec3 bottom_color : source_color = vec3(0.03, 0.04, 0.08);
uniform float star_amount = 1.0;
uniform float energy = 1.0;
uniform vec3 moon_dir = vec3(0.38, 0.46, -0.80);
uniform float moon_amount = 1.0;
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
vec3 sky_color(vec3 d, float t) {
	float h = d.y;
	vec3 col = mix(horizon_color, top_color, smoothstep(-0.02, 0.62, h));
	col = mix(col, bottom_color, smoothstep(0.0, -0.38, h));
	col += horizon_color * exp(-abs(h) * 7.5) * 0.2;
	if (star_amount > 0.01 && h > 0.0) {
		vec2 uv = vec2(atan(d.x, d.z), asin(clamp(h, -1.0, 1.0)));
		vec2 g = uv * vec2(150.0, 110.0);
		vec2 cell = floor(g);
		vec2 f = fract(g) - 0.5;
		float hsh = hash21(cell);
		vec2 off = vec2(hash21(cell + 3.1), hash21(cell + 7.7)) - 0.5;
		float dd = length(f - off * 0.7);
		float core = smoothstep(0.13, 0.01, dd);
		float halo = smoothstep(0.33, 0.02, dd) * 0.18;
		float star = (core + halo) * step(0.955, hsh);
		float tw = 0.62 + 0.38 * sin(t * (1.3 + hsh * 4.2) + hsh * 40.0);
		vec3 sc = mix(vec3(0.75, 0.84, 1.0), vec3(1.0, 0.9, 0.75), step(0.985, hsh));
		col += sc * star * tw * star_amount * smoothstep(0.0, 0.22, h) * (0.5 + hsh * 0.7);
	}
	vec3 md = normalize(moon_dir);
	float facing = dot(d, md);
	if (moon_amount > 0.01 && facing > 0.0) {
		vec3 up_ref = abs(md.y) > 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 1.0, 0.0);
		vec3 mrx = normalize(cross(up_ref, md));
		vec3 mry = cross(md, mrx);
		vec2 q = vec2(dot(d, mrx), dot(d, mry));
		float R = 0.058;
		float dist = length(q) / R;
		col += vec3(0.22, 0.35, 0.7) * exp(-dist * 2.0) * 0.45 * moon_amount;
		col += vec3(0.45, 0.62, 1.0) * pow(max(facing, 0.0), 260.0) * 0.65 * moon_amount;
		if (dist < 1.06) {
			float edge = 1.0 - smoothstep(0.94, 1.04, dist);
			vec2 g = floor((q / R) * 6.0 + 6.0);
			vec2 cuv = (g - 5.5) / 6.0;
			float cd = length(cuv);
			float crater = 0.0;
			if (cd < 0.9) {
				float hsh = hash21(g + 11.0);
				crater = smoothstep(0.68, 0.92, hsh) * 0.42;
				crater = max(crater, step(length(cuv - vec2(-0.3, 0.26)), 0.24) * 0.7);
				crater = max(crater, step(length(cuv - vec2(0.3, -0.08)), 0.2) * 0.65);
				crater = max(crater, step(length(cuv - vec2(-0.08, -0.4)), 0.16) * 0.6);
				crater = max(crater, step(length(cuv - vec2(0.36, 0.38)), 0.13) * 0.55);
			}
			float shade = 0.8 + 0.2 * sqrt(max(0.0, 1.0 - dist * dist * 0.8));
			vec3 mcol = vec3(0.88, 0.93, 1.0) * shade;
			mcol = mix(mcol, vec3(0.56, 0.65, 0.84), clamp(crater, 0.0, 1.0));
			col = mix(col, mcol, edge * moon_amount);
		}
	}
	return col;
}
void sky() {
	COLOR = sky_color(normalize(EYEDIR), TIME) * energy;
}
"""
	var sky_mat := ShaderMaterial.new()
	_sky_mat = sky_mat
	sky_mat.shader = sky_sh
	sky_mat.set_shader_parameter("top_color", top_col)
	sky_mat.set_shader_parameter("horizon_color", hor_col)
	sky_mat.set_shader_parameter("star_amount", 0.12 if is_sunset else 1.0)
	sky_mat.set_shader_parameter("energy", 1.0 if is_sunset else 0.95)
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# Холодный рассеянный свет: часть от неба, часть — синеватый ambient.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.5, 0.6, 0.82)
	env.ambient_light_sky_contribution = 0.72
	env.ambient_light_energy = 0.95
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.tonemap_white = 6.0
	# Лёгкий холодный туман: глубина сцены, дальние холмы и облака мягко уходят в дымку.
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.5, 0.62)
	env.fog_light_energy = 0.55
	env.fog_density = 0.0052
	env.fog_sky_affect = 0.32
	env.fog_aerial_perspective = 0.18
	# Bloom: тёплые окна, фонари, лампы и неон дают мягкое свечение.
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.9
	env.glow_strength = 1.05
	env.glow_bloom = 0.14
	env.glow_hdr_threshold = 0.9
	env.glow_hdr_scale = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for gi in 7:
		env.set_glow_level(gi, [0.0, 0.35, 1.0, 0.75, 0.45, 0.22, 0.0][gi])
	# SSAO (в Godot 4.7 работает и в GL Compatibility): мягкие контактные затемнения в углах, стыках и у пола.
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.3
	env.ssao_power = 1.6
	env.ssao_detail = 0.5
	env.ssao_horizon = 0.06
	env.ssao_sharpness = 0.98
	env.ssao_light_affect = 0.15
	# Холодный грейд: меньше насыщенности, чуть больше контраста.
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.03
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.88
	_env_node = WorldEnvironment.new()
	_env_node.environment = env
	add_child(_env_node)

	# Луна/холодное солнце: синевато-белый свет, мягкие тени.
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	_sun.light_color = Color(0.72, 0.82, 1.0)
	_sun.light_energy = 1.24
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_max_distance = 62.0
	_sun.directional_shadow_split_1 = 0.08
	_sun.directional_shadow_split_2 = 0.2
	_sun.directional_shadow_split_3 = 0.45
	_sun.directional_shadow_fade_start = 0.85
	_sun.shadow_bias = 0.045
	_sun.shadow_normal_bias = 1.4
	_sun.shadow_blur = 4.0
	_sun.shadow_opacity = 0.86
	_sun.light_angular_distance = 3.2
	# Свет и тени — от солнца/луны, но без диска на небе: иначе в планарном отражении лужи
	# (зеркальная камера смотрит вверх) огромный диск 22° пересвечивал бы половину лужи.
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_sun)
	# Дополнительный купол неба: гарантированно рисует градиент, звёзды и луну
	# (sky-материал окружения на некоторых драйверах может не отрисовываться).
	_add_sky_dome(top_col, hor_col, is_sunset)

	_fill_light = DirectionalLight3D.new()
	_fill_light.name = "FillLight"
	_fill_light.rotation_degrees = Vector3(-55.0, 135.0, 0.0)
	_fill_light.light_color = Color(0.42, 0.56, 0.92)
	_fill_light.light_energy = 0.38
	_fill_light.shadow_enabled = false
	add_child(_fill_light)

	if map_id == "boeing":
		# Закатный аэродром: низкое тёплое солнце, мягкая дымка и фиолетово-синие тени.
		env.ambient_light_color = Color(0.62, 0.56, 0.66)
		env.ambient_light_energy = 0.96
		env.fog_light_color = Color(0.82, 0.6, 0.48)
		env.fog_density = 0.0036
		env.fog_light_energy = 0.6
		_sun.rotation_degrees = Vector3(-22.0, -38.0, 0.0)
		_sun.light_color = Color(1.0, 0.8, 0.62)
		_sun.light_energy = 1.32
		_fill_light.light_color = Color(0.52, 0.6, 0.92)
		_fill_light.light_energy = 0.42
	_base_fog_density = env.fog_density


## Купол ночного неба (внутренняя сторона сферы): градиент, звёзды с мерцанием и луна.
func _add_sky_dome(top_col: Color, hor_col: Color, is_sunset: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "SkyDome"
	var sm := SphereMesh.new()
	sm.radius = 250.0
	sm.height = 500.0
	sm.radial_segments = 32
	sm.rings = 16
	mi.mesh = sm
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec3 top_color : source_color = vec3(0.17, 0.25, 0.48);
uniform vec3 horizon_color : source_color = vec3(0.55, 0.62, 0.8);
uniform vec3 bottom_color : source_color = vec3(0.03, 0.04, 0.08);
uniform float star_amount = 1.0;
uniform float energy = 1.0;
uniform vec3 moon_dir = vec3(0.38, 0.46, -0.80);
uniform float moon_amount = 1.0;
varying vec3 wdir;
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
vec3 sky_color(vec3 d, float t) {
	float h = d.y;
	vec3 col = mix(horizon_color, top_color, smoothstep(-0.02, 0.62, h));
	col = mix(col, bottom_color, smoothstep(0.0, -0.34, h));
	col += horizon_color * exp(-abs(h) * 7.0) * 0.22;
	if (star_amount > 0.01 && h > 0.0) {
		vec2 uv = vec2(atan(d.x, d.z), asin(clamp(h, -1.0, 1.0)));
		vec2 g = uv * vec2(120.0, 88.0);
		vec2 cell = floor(g);
		vec2 f = fract(g) - 0.5;
		float hsh = hash21(cell);
		vec2 off = vec2(hash21(cell + 3.1), hash21(cell + 7.7)) - 0.5;
		float dd = length(f - off * 0.6);
		float core = smoothstep(0.12, 0.0, dd);
		float halo = smoothstep(0.32, 0.0, dd) * 0.18;
		float star = (core + halo) * step(0.95, hsh);
		float tw = 0.6 + 0.4 * sin(t * (1.3 + hsh * 3.8) + hsh * 40.0);
		vec3 sc = mix(vec3(0.75, 0.84, 1.0), vec3(1.0, 0.9, 0.75), step(0.985, hsh));
		col += sc * star * tw * star_amount * smoothstep(0.0, 0.2, h) * (0.45 + hsh * 0.8);
	}
	vec3 md = normalize(moon_dir);
	float facing = dot(d, md);
	if (moon_amount > 0.01 && facing > 0.0) {
		vec3 mrx = normalize(cross(vec3(0.0, 1.0, 0.0), md));
		vec3 mry = cross(md, mrx);
		vec2 q = vec2(dot(d, mrx), dot(d, mry));
		float R = 0.062;
		float dist = length(q) / R;
		col += vec3(0.2, 0.33, 0.68) * exp(-dist * 1.9) * 0.5 * moon_amount;
		col += vec3(0.45, 0.62, 1.0) * pow(max(facing, 0.0), 240.0) * 0.7 * moon_amount;
		if (dist < 1.06) {
			float edge = 1.0 - smoothstep(0.94, 1.04, dist);
			vec2 g = floor((q / R) * 6.0 + 6.0);
			vec2 cuv = (g - 5.5) / 6.0;
			float cd = length(cuv);
			float crater = 0.0;
			if (cd < 0.9) {
				float hsh = hash21(g + 11.0);
				crater = smoothstep(0.68, 0.92, hsh) * 0.42;
				crater = max(crater, step(length(cuv - vec2(-0.3, 0.26)), 0.24) * 0.7);
				crater = max(crater, step(length(cuv - vec2(0.3, -0.08)), 0.2) * 0.65);
				crater = max(crater, step(length(cuv - vec2(-0.08, -0.4)), 0.16) * 0.6);
				crater = max(crater, step(length(cuv - vec2(0.36, 0.38)), 0.13) * 0.55);
			}
			float shade = 0.8 + 0.2 * sqrt(max(0.0, 1.0 - dist * dist * 0.8));
			vec3 mcol = vec3(0.88, 0.93, 1.0) * shade;
			mcol = mix(mcol, vec3(0.56, 0.65, 0.84), clamp(crater, 0.0, 1.0));
			col = mix(col, mcol, edge * moon_amount);
		}
	}
	return col;
}
void vertex() {
	wdir = VERTEX;
}
void fragment() {
	ALBEDO = sky_color(normalize(wdir), TIME) * energy;
}
"""
	var mat := ShaderMaterial.new()
	_dome_mat = mat
	mat.shader = sh
	# Начальные значения; точные цвета/луна/звёзды каждый раз задаёт _apply_sandbox_env() по часу суток.
	mat.set_shader_parameter("top_color", Vector3(top_col.r * 0.3, top_col.g * 0.3, top_col.b * 0.34))
	mat.set_shader_parameter("horizon_color", Vector3(hor_col.r * 0.25, hor_col.g * 0.25, hor_col.b * 0.3))
	mat.set_shader_parameter("star_amount", 0.15 if is_sunset else 1.0)
	mat.set_shader_parameter("moon_amount", 0.1 if is_sunset else 1.0)
	mat.set_shader_parameter("moon_dir", Vector3(-0.16, 0.33, -0.93).normalized())
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 100000.0
	add_child(mi)
	_sky_dome = mi


## Позиция активной камеры (игрок/меню/витрина): за ней следует купол неба, чтобы он никогда не оставался позади.
func _active_camera_position() -> Vector3:
	var vp := get_viewport()
	if vp != null:
		var vc := vp.get_camera_3d()
		if vc != null and is_instance_valid(vc):
			return vc.global_position
	if _cam_ref != null and is_instance_valid(_cam_ref):
		return _cam_ref.global_position
	return global_position


func _ghash(x: int, y: int, seed: int) -> float:
	var n := ((x * 374761393) ^ (y * 668265263) ^ (seed * 144665)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


func _gnoise(x: float, y: float, period: int, seed: int) -> float:
	var fx := floorf(x)
	var fy := floorf(y)
	var tx := x - fx
	var ty := y - fy
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var x0 := posmod(int(fx), period)
	var x1 := posmod(x0 + 1, period)
	var y0 := posmod(int(fy), period)
	var y1 := posmod(y0 + 1, period)
	return lerpf(lerpf(_ghash(x0, y0, seed), _ghash(x1, y0, seed), tx), lerpf(_ghash(x0, y1, seed), _ghash(x1, y1, seed), tx), ty)


func _make_grass_texture() -> ImageTexture:
	# Бесшовная природная трава: крупные пятна, мелкая фактура, местами сухая трава.
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var seed := 1337
	# Приглушённая холодная зелень: сизо-оливковые тона, минимум насыщенности.
	var c_dark := Color(0.13, 0.185, 0.16)
	var c_mid := Color(0.2, 0.265, 0.215)
	var c_light := Color(0.3, 0.355, 0.285)
	var c_dry := Color(0.35, 0.34, 0.28)
	for y in size:
		for x in size:
			var u := float(x) / float(size)
			var v := float(y) / float(size)
			var n := _gnoise(u * 4.0, v * 4.0, 4, seed) * 0.42 + _gnoise(u * 8.0, v * 8.0, 8, seed + 3) * 0.27 + _gnoise(u * 16.0, v * 16.0, 16, seed + 5) * 0.19 + _gnoise(u * 48.0, v * 48.0, 48, seed + 7) * 0.12
			var k := clampf((n - 0.3) / 0.42, 0.0, 1.0)
			var col := c_dark.lerp(c_mid, clampf(k * 1.8, 0.0, 1.0)).lerp(c_light, clampf((k - 0.45) * 1.8, 0.0, 1.0))
			var dry := _gnoise(u * 6.0, v * 6.0, 6, seed + 21)
			if dry > 0.62:
				col = col.lerp(c_dry, clampf((dry - 0.62) * 1.6, 0.0, 0.45))
			var fine := _ghash(x, y, seed + 11) - 0.5
			var br := 0.93 + fine * 0.16 + (n - 0.5) * 0.12
			img.set_pixel(x, y, Color(col.r * br, col.g * br, col.b * br, 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _setup_ground() -> void:
	# Дальняя земля — большая плоскость с шейдером травы: внутри окна воксельной земли она отбрасывается
	# (discard), чтобы не перекрывать воронки и неровности, а за окном сливается с рельефом.
	GroundTerrain.ensure_assets()
	_ground_terrain = GroundTerrain.new()
	_ground_terrain.name = "GroundTerrain"
	_ground_terrain.radius = 2
	_ground_terrain.occ = _terrain_occ
	add_child(_ground_terrain)
	_ground_far_mat = _ground_terrain.make_far_material()
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	var pm := PlaneMesh.new()
	pm.size = Vector2(170, 170)
	mi.mesh = pm
	mi.material_override = _ground_far_mat
	mi.position = Vector3(0, -0.02, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_ground_mesh = mi

	if map_id == "boeing":
		# Аэродрому нужна земля далеко за пределы участка: самолёт разбегается и улетает на сотни метров.
		# Большая плита 600×600 м следует за камерой рывками по 100 м (на земле стоит на месте);
		# коллизию дают чанки воксельной земли, поэтому отдельного плоского коллайдера здесь нет.
		pm.size = Vector2(600, 600)
		_ground_body = null
		# Страховочная плита под всей картой: даже если игрок окажется вне окна воксельной земли
		# (ушёл по полосе, выпал из самолёта, окно уехало за самолётом), он не провалится в пустоту.
		var floor_body := StaticBody3D.new()
		floor_body.name = "SafetyFloor"
		floor_body.collision_layer = 1
		floor_body.collision_mask = 0
		var fcs := CollisionShape3D.new()
		var fbs := BoxShape3D.new()
		fbs.size = Vector3(3600.0, 1.0, 4200.0)
		fcs.shape = fbs
		fcs.position = Vector3(0.0, -1.95, -350.0)
		floor_body.add_child(fcs)
		add_child(floor_body)
		_plane_safety_floor = floor_body
		return

	var body := StaticBody3D.new()
	body.name = "GroundBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(170, 0.6, 170)
	cs.shape = bs
	cs.position = Vector3(0, -0.3, 0)
	body.add_child(cs)
	add_child(body)
	_ground_body = body

	# Дорога за забором (декоративная), мокрый асфальт
	var road_mat := _tile_mat(VoxelMaterials.Mat.CONCRETE, Color(0.47, 0.48, 0.53), 34.0, 3.2, 0.42)
	var road := MeshInstance3D.new()
	var rbm := BoxMesh.new()
	rbm.size = Vector3(170, 0.035, 6.0)
	road.mesh = rbm
	road.material_override = road_mat
	road.position = Vector3(0, 0.004, 25.0)
	add_child(road)
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.88, 0.82, 0.55)
	line_mat.roughness = 0.6
	line_mat.emission_enabled = true
	line_mat.emission = Color(0.7, 0.62, 0.3)
	line_mat.emission_energy_multiplier = 0.15
	for i in range(-11, 12):
		var dash := MeshInstance3D.new()
		var dm := BoxMesh.new()
		dm.size = Vector3(2.4, 0.015, 0.16)
		dash.mesh = dm
		dash.material_override = line_mat
		dash.position = Vector3(i * 6.5, 0.03, 25.0)
		add_child(dash)


func _tile_mat(mat_id: int, tint: Color = Color.WHITE, rep_x: float = 1.0, rep_y: float = 1.0, rough: float = 0.62) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = VoxelMaterials.get_tile_texture(mat_id)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic_specular = 0.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.texture_repeat = true
	m.uv1_scale = Vector3(rep_x, rep_y, 1.0)
	return m


## Помечает прямоугольник (по габариту с учётом поворота) как «плоская земля» для воксельного рельефа.
func _terrain_mark_flat(wx: float, wz: float, sx: float, sz: float, pad: float = 0.6, rot: float = 0.0) -> void:
	var ca := absf(cos(rot))
	var sa := absf(sin(rot))
	var ex := (sx * ca + sz * sa) * 0.5 + pad
	var ez := (sx * sa + sz * ca) * 0.5 + pad
	for bz in range(floori(wz - ez), floori(wz + ez) + 1):
		for bx in range(floori(wx - ex), floori(wx + ex) + 1):
			_terrain_occ[Vector2i(bx, bz)] = true


func _terrain_surface_y(x: float, z: float) -> float:
	if _ground_terrain != null:
		return _ground_terrain.height_at(x, z)
	return 0.0


## Итоговая сборка воксельной земли после постройки карты: занятые зоны (постройки, сваи, плиты, бусты,
## спавн), первые чанки вокруг старта и трава/цветы, посаженные уже на поверхность рельефа.
func _setup_ground_terrain() -> void:
	if _ground_terrain == null:
		return
	_ground_terrain.occ = _terrain_occ
	# Воксельные постройки у земли: ссылки 0.25 м до высоты 2.25 м.
	if voxel != null:
		var base := voxel.position
		for key in voxel.block_counts.keys():
			var lk: Vector3i = key
			if lk.y > 9 or lk.y < 0:
				continue
			var wx := base.x + (float(lk.x) + 0.5) * 0.25
			var wz := base.z + (float(lk.z) + 0.5) * 0.25
			_terrain_occ[Vector2i(floori(wx), floori(wz))] = true
	if bridge_voxel != null:
		for key2 in bridge_voxel.block_counts.keys():
			var lk2: Vector3i = key2
			if lk2.y > 9 or lk2.y < 0:
				continue
			var wx2 := (float(lk2.x) + 0.5) * 0.25
			var wz2 := (float(lk2.z) + 0.5) * 0.25
			_terrain_occ[Vector2i(floori(wx2), floori(wz2))] = true
	# Точка старта всегда на ровной площадке.
	_terrain_mark_flat(spawn_point.x, spawn_point.z, 3.0, 3.0, 0.4)
	# Свойства рельефа по карте.
	var seed_map := {"house2": 1337, "house3": 2211, "manor": 3307, "office": 4409, "warehouse": 5519, "factory": 6607, "tower": 7723, "boeing": 8831, "tutorial": 9901}
	_ground_terrain.seed_val = int(seed_map.get(map_id, 1337))
	_ground_terrain.amp = 0.72 if map_id == "boeing" else 1.0
	_ground_terrain.radius = 2 if map_id == "boeing" else 1
	_ground_focus_last = Vector2(0.0, 8.0)
	_crash_focus = Vector2.ZERO
	_ground_terrain.update_focus(0.0, 13.0, true, true)
	_apply_ground_window_param()
	# Трава и цветы — уже с учётом высоты рельефа.
	for req in _grass_requests:
		var a: Array = req
		_spawn_grass_and_flowers(int(a[0]), float(a[1]), float(a[2]), float(a[3]), float(a[4]), a[5])
	_grass_requests.clear()


## Машина у двухэтажного дома: воксельный «ВЕКТОР S4» на парковочной площадке во дворе (справа от входа).
func _spawn_vehicles(id: String) -> void:
	vehicle = null
	if id != "house2":
		return
	var cx := 10.75
	var cz := 11.5
	var cy := _terrain_surface_y(cx, cz)
	var car := CarVehicle.new()
	car.name = "Vehicle"
	car.position = Vector3(cx, cy, cz)
	car.rotation.y = 0.0
	add_child(car)
	vehicle = car


## Фокус окна воксельной земли: у «VIBE-747а» — самолёт/место крушения, у остальных карт — игрок или машина.
func _ground_focus_target() -> Vector2:
	if map_id == "boeing":
		var p := plane_root.position if plane_root != null else Vector3.ZERO
		if plane_root == null:
			return Vector2(0.0, 8.0)
		if plane_state == "ground" or plane_state == "closing":
			# Окно земли охватывает и самолёт с трапом, и камеру хабa (она позади, z≈44).
			return Vector2(p.x, p.z + 13.0)
		if plane_state == "roll":
			return Vector2(p.x, p.z)
		if plane_state == "climb":
			if p.y < 26.0:
				return Vector2(p.x, p.z)
			return _ground_focus_last
		if plane_state == "cruise":
			return _ground_focus_last
		if plane_state == "falling":
			# Куда самолёт упадёт: время падения до земли из y + vy·t − 7.25·t² = 0 (g = 14.5 м/с²),
			# горизонталь — с учётом торможения скорости до 38 м/с (4.5 м/с²).
			var vy := plane_vy
			var t_hit := maxf(0.0, (vy + sqrt(vy * vy + 29.0 * maxf(p.y, 0.0))) / 14.5)
			var dist_z := 0.0
			if plane_speed > 38.0:
				var t_dec := (plane_speed - 38.0) / 4.5
				if t_hit <= t_dec:
					dist_z = plane_speed * t_hit - 2.25 * t_hit * t_hit
				else:
					dist_z = (plane_speed + 38.0) * 0.5 * t_dec + 38.0 * (t_hit - t_dec)
			else:
				dist_z = minf(plane_speed, 38.0) * t_hit
			var pred := Vector2(p.x, p.z - dist_z)
			_ground_focus_last = pred
			return pred
		if plane_state == "crashed":
			if _crash_focus != Vector2.ZERO:
				return _crash_focus
			return Vector2(p.x, p.z)
		return Vector2(p.x, p.z)
	if vehicle != null and is_instance_valid(vehicle) and vehicle.driver != null:
		return Vector2(vehicle.global_position.x, vehicle.global_position.z)
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null and is_instance_valid(pl) and pl.get_parent() == get_parent():
		return Vector2(pl.global_position.x, pl.global_position.z)
	return Vector2(0.0, 8.0)


func _apply_ground_window_param() -> void:
	if _ground_terrain == null or _ground_far_mat == null:
		return
	var wr: Rect2 = _ground_terrain.window_rect()
	if wr != _ground_rect_last:
		_ground_rect_last = wr
		_ground_far_mat.set_shader_parameter("window_rect", Vector4(wr.position.x + wr.size.x * 0.5, wr.position.y + wr.size.y * 0.5, wr.size.x * 0.5, wr.size.y * 0.5))
	var er: Rect2 = _ground_terrain.window_rect_extra()
	if er != _ground_rect_extra_last:
		_ground_rect_extra_last = er
		_ground_far_mat.set_shader_parameter("window_rect2", Vector4(er.position.x + er.size.x * 0.5, er.position.y + er.size.y * 0.5, er.size.x * 0.5, er.size.y * 0.5))


func _update_ground_focus() -> void:
	if _ground_terrain == null:
		return
	var tgt := _ground_focus_target()
	if map_id == "boeing" and (plane_state == "falling" or plane_state == "roll" or plane_state == "climb"):
		_ground_focus_last = tgt
	if map_id == "boeing":
		# Игрок в игре и не на борту (идёт по аэродрому, выброшен разгерметизацией, спрыгнул,
		# приземлился в стороне от места крушения): земля следует за игроком, чтобы под ним всегда
		# была твёрдая поверхность, а окно самолёта/места крушения закрепляется вторым фокусом.
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		var player_follow: bool = pl != null and is_instance_valid(pl) and pl.visible and bool(pl.get("controls_enabled")) and not _player_aboard_carry and pl.global_position.y < 80.0
		if player_follow:
			var px: float = pl.global_position.x
			var pz: float = pl.global_position.z
			if Vector2(px - tgt.x, pz - tgt.y).length() > 12.0:
				_ground_terrain.set_extra_focus(tgt.x, tgt.y, true, 2)
			else:
				_ground_terrain.set_extra_focus(0.0, 0.0, false, 2)
			_ground_terrain.update_focus(px, pz)
			_apply_ground_window_param()
			return
	_ground_terrain.set_extra_focus(0.0, 0.0, false, 2)
	_ground_terrain.update_focus(tgt.x, tgt.y)
	_apply_ground_window_param()


func _add_ground_slab(wx: float, wz: float, sx: float, sz: float, mat_id: int, tint: Color = Color.WHITE, height: float = 0.045, rot_y: float = 0.0) -> void:
	_terrain_mark_flat(wx, wz, sx, sz, 0.65, rot_y)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sx, height, sz)
	mi.mesh = bm
	mi.material_override = _tile_mat(mat_id, tint, maxf(1.0, sx * 1.1), maxf(1.0, sz * 1.1))
	mi.position = Vector3(wx, height * 0.5 - 0.002, wz)
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _add_path(z_from: float, z_to: float, seed: int = 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var z := z_from
	var i := 0
	while z < z_to:
		var off := 0.1 if i % 2 == 0 else -0.1
		var w := 1.15 + rng.randf_range(-0.08, 0.1)
		var tint := Color(0.92, 0.9, 0.86) if i % 2 == 0 else Color(0.82, 0.82, 0.82)
		_add_ground_slab(off, z, w, 0.72, VoxelMaterials.Mat.STONE, tint, 0.05, rng.randf_range(-0.035, 0.035))
		z += 0.82
		i += 1


func _make_cloud_texture(seed: int) -> ImageTexture:
	# Мягкая процедурная текстура облака (альфа-форма + подсветка сверху/снизу).
	var w := 128
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var lit := Color(0.76, 0.8, 0.88)
	var dark := Color(0.34, 0.39, 0.5)
	for y in h:
		for x in w:
			var u := (float(x) + 0.5) / float(w)
			var v := (float(y) + 0.5) / float(h)
			var dx := (u - 0.5) / 0.45
			var dy := (v - 0.52) / 0.34
			var body := clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
			var n := _gnoise(u * 5.0 + float(seed) * 0.37, v * 3.0 + float(seed) * 0.13, 64, seed) * 0.55 + _gnoise(u * 11.0 + float(seed) * 0.2, v * 6.0, 64, seed + 3) * 0.3 + _gnoise(u * 23.0, v * 12.0, 64, seed + 7) * 0.15
			var a := clampf((body * 1.15 + (n - 0.5) * 1.05 - 0.26) * 2.3, 0.0, 1.0)
			a *= clampf(body * 7.0, 0.0, 1.0)
			var shade := clampf(n * 0.7 + (1.0 - v) * 0.45 - 0.08, 0.0, 1.0)
			var col := dark.lerp(lit, shade)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a * 0.86))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ====================================================================== ФОНОВОЕ ОКРУЖЕНИЕ ЛОКАЦИЙ (фантомные кубические кварталы)

## Один кубик фоновой застройки: [Transform3D, Color]. Куб — единичный BoxMesh, масштаб в трансформе.
func _sur_box(arr: Array, cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, col: Color) -> void:
	arr.append([Transform3D(Basis.from_scale(Vector3(sx, sy, sz)), Vector3(cx, cy, cz)), col])


## Фоновое здание из кубиков: цоколь, корпус (со стеклянными поясами для офисов), крыша (плоская/ступенчатая),
## окна на 4 стенах (светятся вечером/ночью), двери, балконы/акценты. Без физики и теней — только силуэт.
func _sur_building(walls: Array, glow: Array, cx: float, cz: float, w: float, d: float, h: float, wall_col: Color, roof_col: Color, rng: RandomNumberGenerator, floors: int = 2, accent: Color = Color(0, 0, 0, 0), lit_chance: float = 0.5, flat_roof: bool = false, bands: bool = false, balconies: bool = false, neon: bool = false) -> void:
	var y0 := 0.9
	# Цоколь уходит в землю, чтобы не было щелей на воксельных кочках.
	_sur_box(walls, cx, 0.0, cz, w + 0.7, 1.8, d + 0.7, wall_col.darkened(0.38))
	if bands:
		# Стеклянная башня: чередующиеся этажи-пояса.
		var fh0 := h / float(maxi(1, floors))
		for fl in floors:
			var by := y0 + fh0 * (float(fl) + 0.5)
			var shade := wall_col.lightened(0.05 if fl % 2 == 0 else -0.04)
			_sur_box(walls, cx, by, cz, w, fh0 * 0.78, d, shade)
			_sur_box(walls, cx, y0 + fh0 * float(fl), cz, w + 0.2, 0.24, d + 0.2, roof_col)
		_sur_box(walls, cx, y0 + h, cz, w + 0.2, 0.24, d + 0.2, roof_col)
	else:
		_sur_box(walls, cx, y0 + h * 0.5, cz, w, h, d, wall_col)
		for fl in range(1, floors):
			_sur_box(walls, cx, y0 + h * float(fl) / float(floors), cz, w + 0.14, 0.18, d + 0.14, wall_col.darkened(0.2))
	var top_y := y0 + h
	if flat_roof:
		_sur_box(walls, cx, top_y + 0.28, cz, w + 0.5, 0.56, d + 0.5, roof_col)
		if w >= 8.0:
			_sur_box(walls, cx + w * 0.18, top_y + 1.0, cz - d * 0.14, w * 0.3, 0.9, d * 0.34, roof_col.lightened(0.1))
		if rng.randf() < 0.65:
			_sur_box(walls, cx - w * 0.22, top_y + 1.9, cz + d * 0.1, 0.18, 3.2, 0.18, roof_col.darkened(0.25))
	else:
		_sur_box(walls, cx, top_y + 0.34, cz, w + 1.0, 0.68, d + 1.0, roof_col)
		_sur_box(walls, cx, top_y + 0.9, cz, w * 0.72, 0.56, d + 1.0, roof_col.lightened(0.05))
		_sur_box(walls, cx, top_y + 1.42, cz, w * 0.42, 0.48, d + 1.0, roof_col.darkened(0.05))
	# Окна по этажам на всех четырёх стенах.
	var fl_n := maxi(1, floors)
	var fh := h / float(fl_n)
	var cols_x := maxi(1, int(floor(w / 2.35)))
	var cols_z := maxi(1, int(floor(d / 2.35)))
	var win_w := minf(1.15, w / float(cols_x) * 0.54)
	var win_d := minf(1.15, d / float(cols_z) * 0.54)
	var wh := minf(1.2, fh * 0.44)
	for fl in fl_n:
		var wy := y0 + fh * (float(fl) + 0.55)
		for i in cols_x:
			var wx := cx - w * 0.5 + (float(i) + 0.5) * w / float(cols_x)
			for side in [-1.0, 1.0]:
				var c := Color(1.0, 0.82, 0.45).lerp(Color(1.0, 0.58, 0.24), rng.randf_range(0.0, 0.6))
				if accent.a > 0.0 and rng.randf() < 0.35:
					c = accent
				if rng.randf() < lit_chance:
					_sur_box(glow, wx, wy, cz + side * (d * 0.5 + 0.06), win_w, wh, 0.12, c.darkened(rng.randf_range(0.0, 0.3)))
				else:
					_sur_box(walls, wx, wy, cz + side * (d * 0.5 + 0.04), win_w, wh, 0.1, wall_col.darkened(0.45))
		for i in cols_z:
			var wz := cz - d * 0.5 + (float(i) + 0.5) * d / float(cols_z)
			for side in [-1.0, 1.0]:
				var c2 := Color(1.0, 0.82, 0.45).lerp(Color(1.0, 0.58, 0.24), rng.randf_range(0.0, 0.6))
				if accent.a > 0.0 and rng.randf() < 0.35:
					c2 = accent
				if rng.randf() < lit_chance:
					_sur_box(glow, cx + side * (w * 0.5 + 0.06), wy, wz, 0.12, wh, win_d, c2.darkened(rng.randf_range(0.0, 0.3)))
				else:
					_sur_box(walls, cx + side * (w * 0.5 + 0.04), wy, wz, 0.1, wh, win_d, wall_col.darkened(0.45))
		if balconies and fl > 0:
			for bi in 2:
				var bx := cx + rng.randf_range(-0.32, 0.32) * w
				_sur_box(walls, bx, wy, cz + d * 0.5 + 0.42, 1.8, 0.16, 0.85, wall_col.darkened(0.3))
				_sur_box(walls, bx, wy + 0.42, cz + d * 0.5 + 0.82, 1.8, 0.7, 0.12, accent if accent.a > 0.0 else wall_col.lightened(0.08))
	# Дверь-вход.
	_sur_box(walls, cx - w * 0.24, y0 + 1.05, cz + d * 0.5 + 0.05, 1.15, 2.1, 0.14, wall_col.darkened(0.5))
	if neon:
		# Неоновая вывеска на крыше / фасаде башни.
		var ncol := Color(1.0, 0.28, 0.62) if rng.randf() < 0.5 else Color(0.28, 0.9, 1.0)
		_sur_box(glow, cx, top_y - 0.7, cz + d * 0.5 + 0.14, w * 0.62, 0.42, 0.12, ncol)
		if rng.randf() < 0.5:
			_sur_box(glow, cx, top_y + 0.5, cz - d * 0.5 - 0.14, w * 0.45, 0.35, 0.12, ncol.lightened(0.15))


## Фоновое воксельное дерево: ствол и ступенчатая кубическая крона.
func _sur_tree(walls: Array, cx: float, cz: float, h: float, rng: RandomNumberGenerator, conifer: bool = false) -> void:
	var th := h * (0.36 if not conifer else 0.28)
	var bark := Color(0.24, 0.18, 0.125).lerp(Color(0.33, 0.25, 0.18), rng.randf())
	_sur_box(walls, cx, th * 0.5 - 0.15, cz, 0.62, th + 0.3, 0.62, bark)
	var leaf := Color(0.105, 0.225, 0.15).lerp(Color(0.19, 0.33, 0.2), rng.randf())
	if conifer:
		for i in 4:
			var t := float(i) / 3.0
			var cw := lerpf(h * 0.46, h * 0.16, t)
			_sur_box(walls, cx, th + h * (0.18 + 0.62 * t), cz, cw, h * 0.24, cw, leaf.lightened(0.02 + t * 0.06))
	else:
		var cw := h * rng.randf_range(0.42, 0.56)
		_sur_box(walls, cx, th + cw * 0.26, cz, cw, cw * 0.5, cw, leaf)
		_sur_box(walls, cx + rng.randf_range(-0.3, 0.3), th + cw * 0.64, cz + rng.randf_range(-0.3, 0.3), cw * 0.7, cw * 0.42, cw * 0.7, leaf.lightened(0.08))
		_sur_box(walls, cx + rng.randf_range(-0.22, 0.22), th + cw * 0.92, cz + rng.randf_range(-0.22, 0.22), cw * 0.42, cw * 0.34, cw * 0.42, leaf.lightened(0.13))


## Фонарь: тонкая стойка и светящийся кубик-плафон (в glow-слое).
func _sur_lamp(walls: Array, glow: Array, cx: float, cz: float, h: float = 4.4, col: Color = Color(1.0, 0.84, 0.55)) -> void:
	_sur_box(walls, cx, h * 0.5 - 0.2, cz, 0.18, h + 0.4, 0.18, Color(0.13, 0.15, 0.18))
	_sur_box(walls, cx, h, cz, 0.75, 0.14, 0.75, Color(0.13, 0.15, 0.18))
	_sur_box(glow, cx, h - 0.22, cz, 0.5, 0.26, 0.5, col)


func _sur_add_mm(node_name: String, items: Array, material: Material) -> void:
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	mm.mesh = cube
	mm.instance_count = items.size()
	for i in items.size():
		var it: Array = items[i]
		mm.set_instance_transform(i, it[0])
		mm.set_instance_color(i, it[1])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## Фоновое окружение каждой локации: 2 MultiMesh (стены/крыши/деревья и светящиеся окна/фонари/неон)
## на всю карту — детализированные кварталы без физики, теней и коллизий, почти без нагрузки.
func _build_surroundings() -> void:
	var walls: Array = []
	var glow: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7071 + map_id.hash()
	match map_id:
		"house2":
			_sur_suburb(walls, glow, rng)
		"house3":
			_sur_city_panels(walls, glow, rng)
		"manor":
			_sur_old_town(walls, glow, rng)
		"office":
			_sur_business(walls, glow, rng)
		"warehouse":
			_sur_market(walls, glow, rng)
		"factory":
			_sur_factory_zone(walls, glow, rng)
		"tower":
			_sur_metropolis(walls, glow, rng)
		"boeing":
			_sur_airport(walls, glow, rng)
		"tutorial":
			_sur_village(walls, glow, rng)
	if walls.is_empty() and glow.is_empty():
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.93
	mat.metallic_specular = 0.12
	_sur_glow_mat = StandardMaterial3D.new()
	_sur_glow_mat.vertex_color_use_as_albedo = true
	_sur_glow_mat.vertex_color_is_srgb = true
	_sur_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sur_glow_mat.albedo_color = Color(0.34, 0.38, 0.44)
	_sur_add_mm("Surroundings", walls, mat)
	_sur_add_mm("SurroundingsGlow", glow, _sur_glow_mat)


## Пригород вокруг двухэтажного дома: соседние коты-коттеджи с двускатными крышами, заборы, деревья, фонари.
func _sur_suburb(walls: Array, glow: Array, rng: RandomNumberGenerator) -> void:
	var houses := [
		[-27.0, -3.0, 8.5, 7.0, 5.8, Color(0.52, 0.3, 0.24), Color(0.24, 0.27, 0.33)],
		[-28.5, 11.5, 9.0, 7.0, 5.4, Color(0.58, 0.5, 0.36), Color(0.32, 0.22, 0.2)],
		[27.5, -4.0, 8.5, 7.0, 6.0, Color(0.44, 0.48, 0.4), Color(0.25, 0.22, 0.28)],
		[29.0, 11.0, 9.0, 7.2, 5.5, Color(0.5, 0.36, 0.28), Color(0.28, 0.22, 0.24)],
		[-9.0, -23.5, 9.0, 7.0, 5.6, Color(0.52, 0.46, 0.38), Color(0.24, 0.2, 0.24)],
		[9.5, -24.0, 8.5, 7.0, 6.0, Color(0.42, 0.32, 0.28), Color(0.22, 0.25, 0.3)],
		[-10.5, 37.8, 9.0, 7.0, 5.5, Color(0.5, 0.44, 0.36), Color(0.3, 0.22, 0.2)],
		[10.5, 38.2, 8.5, 7.0, 5.8, Color(0.48, 0.32, 0.26), Color(0.24, 0.26, 0.32)],
	]
	for hrec in houses:
		_sur_building(walls, glow, float(hrec[0]), float(hrec[1]), float(hrec[2]), float(hrec[3]), float(hrec[4]), hrec[5], hrec[6], rng, 2, Color(0, 0, 0, 0), 0.42)
	# Дальние домики на горизонте (силуэты в тумане).
	for i in 10:
		var ang := float(i) / 10.0 * TAU + 0.3
		var dist := rng.randf_range(55.0, 82.0)
		_sur_building(walls, glow, sin(ang) * dist, cos(ang) * dist - 8.0, rng.randf_range(8.0, 11.0), rng.randf_range(6.0, 8.0), rng.randf_range(5.0, 7.0), Color(0.42, 0.42, 0.44).lerp(Color(0.52, 0.44, 0.38), rng.randf()), Color(0.24, 0.24, 0.28), rng, 2, Color(0, 0, 0, 0), 0.22)
	# Деревья и кусты вокруг участка.
	for t in 16:
		var ang2 := float(t) / 16.0 * TAU + rng.randf_range(-0.12, 0.12)
		var d2 := rng.randf_range(21.0, 43.0)
		var tx := sin(ang2) * d2
		var tz := cos(ang2) * d2
		if absf(tx) < 18.5 and tz > -12.0 and tz < 20.5:
			continue
		_sur_tree(walls, tx, tz, rng.randf_range(4.2, 7.2), rng, rng.randf() < 0.3)
	# Фонари вдоль дороги (z≈22) и у соседних домов.
	for lx in [-12.0, -4.0, 4.0, 12.0, -24.0, 24.0]:
		_sur_lamp(walls, glow, lx, 22.3, 4.3)
	_sur_lamp(walls, glow, -18.5, 4.0, 3.6)
	_sur_lamp(walls, glow, 18.5, 4.0, 3.6)


## Хрущёвка в городе: панельные пяти- и девятиэтажки вокруг двора, асфальтовые улицы, фонари, бульвар.
func _sur_city_panels(walls: Array, glow: Array, rng: RandomNumberGenerator) -> void:
	var blocks := [
		[-24.5, -3.0, 14.0, 9.0, 15.0, 5, Color(0.5, 0.51, 0.56), Color(0.28, 0.3, 0.34)],
		[-26.0, 14.5, 12.5, 9.0, 21.5, 7, Color(0.56, 0.52, 0.48), Color(0.3, 0.28, 0.3)],
		[24.5, -3.5, 13.5, 9.0, 18.0, 6, Color(0.48, 0.52, 0.56), Color(0.28, 0.3, 0.34)],
		[26.0, 14.5, 12.0, 9.0, 24.0, 8, Color(0.58, 0.55, 0.5), Color(0.3, 0.28, 0.3)],
		[-4.0, -24.5, 16.0, 9.0, 19.5, 6, Color(0.54, 0.5, 0.48), Color(0.3, 0.28, 0.3)],
		[13.0, -25.0, 13.0, 9.0, 15.5, 5, Color(0.5, 0.52, 0.56), Color(0.28, 0.3, 0.34)],
		[-21.0, -25.0, 12.5, 9.0, 13.0, 4, Color(0.56, 0.54, 0.52), Color(0.3, 0.28, 0.3)],
		[-9.5, 28.5, 14.0, 9.0, 16.5, 5, Color(0.52, 0.52, 0.56), Color(0.28, 0.3, 0.34)],
		[9.5, 29.0, 13.0, 9.0, 22.0, 7, Color(0.56, 0.5, 0.48), Color(0.3, 0.28, 0.3)],
	]
	for b in blocks:
		var accent := Color(0.35, 0.62, 0.82) if rng.randf() < 0.5 else Color(0.84, 0.64, 0.4)
		_sur_building(walls, glow, float(b[0]), float(b[1]), float(b[2]), float(b[3]), float(b[4]), b[6], b[7], rng, int(b[5]), accent, 0.52, true, false, true)
	# Асфальтовые улицы и тротуары вокруг квартала.
	var asphalt := Color(0.16, 0.175, 0.2)
	var sidewalk := Color(0.36, 0.38, 0.42)
	_sur_box(walls, -17.5, 0.04, 5.0, 4.4, 0.16, 62.0, asphalt)
	_sur_box(walls, 17.5, 0.04, 5.0, 4.4, 0.16, 62.0, asphalt)
	_sur_box(walls, 0.0, 0.04, 20.0, 39.5, 0.16, 4.4, asphalt)
	_sur_box(walls, -14.6, 0.08, 5.0, 1.4, 0.2, 62.0, sidewalk)
	_sur_box(walls, 14.6, 0.08, 5.0, 1.4, 0.2, 62.0, sidewalk)
	_sur_box(walls, 0.0, 0.08, 16.8, 39.5, 0.2, 1.4, sidewalk)
	# Разметка (тонкие светлые кубики).
	for i in 10:
		_sur_box(walls, -17.5, 0.14, -22.0 + float(i) * 6.0, 0.22, 0.04, 2.4, Color(0.78, 0.76, 0.62))
		_sur_box(walls, 17.5, 0.14, -22.0 + float(i) * 6.0, 0.22, 0.04, 2.4, Color(0.78, 0.76, 0.62))
	# Дальние высотки на горизонте.
	for i in 11:
		var ang := float(i) / 11.0 * TAU + 0.2
		var dist := rng.randf_range(58.0, 92.0)
		_sur_building(walls, glow, sin(ang) * dist, cos(ang) * dist - 8.0, rng.randf_range(10.0, 16.0), rng.randf_range(9.0, 13.0), rng.randf_range(20.0, 40.0), Color(0.45, 0.47, 0.52).lerp(Color(0.5, 0.46, 0.44), rng.randf()), Color(0.26, 0.28, 0.32), rng, rng.randi_range(7, 12), Color(0, 0, 0, 0), 0.3, true, true)
	# Деревья на бульварах, фонари вдоль улиц.
	for t in 12:
		var side := -1.0 if t % 2 == 0 else 1.0
		_sur_tree(walls, side * 13.2, -20.0 + float(t / 2) * 6.4, rng.randf_range(4.5, 6.8), rng)
	for z in [-16.0, -4.0, 8.0, 20.0]:
		_sur_lamp(walls, glow, -15.2, z, 5.0, Color(0.82, 0.88, 1.0))
		_sur_lamp(walls, glow, 15.2, z, 5.0, Color(0.82, 0.88, 1.0))


## Отель «Гранд»: старый город — соседние исторические здания, парк с деревьями, тёплые фонари.
func _sur_old_town(walls: Array, glow: Array, rng: RandomNumberGenerator) -> void:
	var houses := [
		[-32.0, -4.0, 14.0, 10.0, 11.5, Color(0.62, 0.54, 0.42), Color(0.3, 0.24, 0.22)],
		[-33.5, 12.0, 12.0, 10.0, 13.5, Color(0.58, 0.44, 0.38), Color(0.28, 0.2, 0.2)],
		[32.5, -4.5, 14.5, 10.0, 12.0, Color(0.64, 0.58, 0.48), Color(0.32, 0.25, 0.22)],
		[33.5, 12.0, 12.0, 10.0, 10.5, Color(0.52, 0.42, 0.4), Color(0.26, 0.2, 0.22)],
		[-15.0, -24.0, 13.0, 10.0, 11.0, Color(0.58, 0.52, 0.42), Color(0.3, 0.24, 0.22)],
		[8.0, -25.0, 14.0, 10.0, 13.0, Color(0.62, 0.56, 0.46), Color(0.3, 0.22, 0.22)],
		[-8.5, 31.0, 15.0, 10.0, 12.0, Color(0.6, 0.52, 0.44), Color(0.3, 0.23, 0.22)],
		[11.5, 31.5, 13.0, 10.0, 10.5, Color(0.55, 0.46, 0.42), Color(0.28, 0.21, 0.22)],
	]
	for hrec in houses:
		_sur_building(walls, glow, float(hrec[0]), float(hrec[1]), float(hrec[2]), float(hrec[3]), float(hrec[4]), hrec[5], hrec[6], rng, 3, Color(0, 0, 0, 0), 0.5)
	for i in 10:
		var ang := float(i) / 10.0 * TAU + 0.35
		var dist := rng.randf_range(58.0, 86.0)
		_sur_building(walls, glow, sin(ang) * dist, cos(ang) * dist - 8.0, rng.randf_range(11.0, 16.0), rng.randf_range(8.0, 11.0), rng.randf_range(9.0, 16.0), Color(0.48, 0.44, 0.42).lerp(Color(0.56, 0.5, 0.42), rng.randf()), Color(0.26, 0.22, 0.24), rng, 3, Color(0, 0, 0, 0), 0.25)
	for t in 22:
		var ang2 := float(t) / 22.0 * TAU + rng.randf_range(-0.1, 0.1)
		var d2 := rng.randf_range(22.0, 48.0)
		var tx := sin(ang2) * d2
		var tz := cos(ang2) * d2
		if absf(tx) < 23.0 and tz > -13.0 and tz < 15.0:
			continue
		_sur_tree(walls, tx, tz, rng.randf_range(4.5, 7.5), rng)
	# Стриженые кусты-изгороди вдоль улицы.
	for i in 7:
		_sur_box(walls, -24.0 + float(i) * 8.0, 0.75, 19.5, 4.2, 1.4, 1.2, Color(0.14, 0.27, 0.17))
		_sur_box(walls, -24.0 + float(i) * 8.0, 0.75, -14.5, 4.2, 1.4, 1.2, Color(0.14, 0.27, 0.17))
	for lx in [-20.0, -7.0, 7.0, 20.0]:
		_sur_lamp(walls, glow, lx, 17.2, 4.0, Color(1.0, 0.8, 0.5))
		_sur_lamp(walls, glow, lx, -12.2, 4.0, Color(1.0, 0.8, 0.5))


## Офис VibeStream: деловой центр — стеклянные башни с поясами и холодными/неоновыми окнами, плаза, фонари.
func _sur_business(walls: Array, glow: Array, rng: RandomNumberGenerator) -> void:
	var towers := [
		[-31.0, -5.0, 12.0, 12.0, 25.0, 10, Color(0.16, 0.3, 0.44), Color(0.24, 0.36, 0.48), Color(0.35, 0.8, 1.0)],
		[-35.0, 13.0, 13.0, 12.0, 18.0, 7, Color(0.2, 0.32, 0.42), Color(0.3, 0.4, 0.5), Color(0.6, 0.9, 1.0)],
		[31.0, -6.5, 13.0, 13.0, 29.0, 11, Color(0.14, 0.26, 0.4), Color(0.24, 0.34, 0.46), Color(0.4, 0.85, 1.0)],
		[35.0, 14.0, 12.0, 12.0, 20.0, 8, Color(0.2, 0.28, 0.42), Color(0.3, 0.36, 0.48), Color(0.72, 0.55, 1.0)],
		[-12.5, -26.5, 14.0, 12.0, 27.0, 10, Color(0.18, 0.3, 0.44), Color(0.28, 0.36, 0.48), Color(0.35, 0.85, 1.0)],
		[12.0, -27.5, 13.0, 12.0, 22.0, 8, Color(0.16, 0.28, 0.4), Color(0.26, 0.34, 0.46), Color(0.5, 0.95, 0.9)],
		[-10.0, 34.0, 14.0, 12.0, 21.0, 8, Color(0.18, 0.28, 0.42), Color(0.28, 0.34, 0.44), Color(0.4, 0.8, 1.0)],
		[12.5, 34.5, 13.0, 12.0, 33.0, 12, Color(0.15, 0.27, 0.42), Color(0.24, 0.34, 0.48), Color(0.72, 0.55, 1.0)],
	]
	for t in towers:
		_sur_building(walls, glow, float(t[0]), float(t[1]), float(t[2]), float(t[3]), float(t[4]), t[6], t[7], rng, int(t[5]), t[8], 0.36, true, true, false, true)
	for i in 10:
		var ang := float(i) / 10.0 * TAU + 0.15
		var dist := rng.randf_range(62.0, 96.0)
		_sur_building(walls, glow, sin(ang) * dist, cos(ang) * dist - 8.0, rng.randf_range(11.0, 16.0), rng.randf_range(11.0, 15.0), rng.randf_range(24.0, 48.0), Color(0.14, 0.22, 0.36).lerp(Color(0.2, 0.28, 0.42), rng.randf()), Color(0.22, 0.3, 0.42), rng, rng.randi_range(8, 14), Color(0.4, 0.8, 1.0), 0.22, true, true, true)
	# Плаза: тёмные плиты и бордюры вокруг офиса.
	var plaza := Color(0.2, 0.22, 0.27)
	var curb := Color(0.34, 0.36, 0.42)
	_sur_box(walls, -24.5, 0.03, 4.0, 11.0, 0.14, 48.0, plaza)
	_sur_box(walls, 24.5, 0.03, 4.0, 11.0, 0.14, 48.0, plaza)
	_sur_box(walls, 0.0, 0.03, 24.8, 60.0, 0.14, 8.0, plaza)
	_sur_box(walls, -21.4, 0.08, 4.0, 0.8, 0.18, 48.0, curb)
	_sur_box(walls, 21.4, 0.08, 4.0, 0.8, 0.18, 48.0, curb)
	for lx in [-21.0, -12.0, -4.0, 4.0, 12.0, 21.0]:
		_sur_lamp(walls, glow, lx, 22.5, 5.2, Color(0.72, 0.92, 1.0))
	_sur_lamp(walls, glow, -20.0, -4.0, 4.8, Color(0.58, 0.86, 1.0))
	_sur_lamp(walls, glow, 20.0, 10.0, 4.8, Color(0.58, 0.86, 1.0))
	for t in 6:
		_sur_tree(walls, (-22.8 if t % 2 == 0 else 22.8), -10.0 + float(t / 2) * 8.5, 4.2, rng)


## Склад на сваях: оптовый рынок — низкие торговые склады, разноцветные контейнеры, фонари, водонапорная башня.
func _sur_market(walls: Array, glow: Array, rng: RandomNumberGenerator) -> void:
	var sheds := [
		[-28.0, -3.0, 13.0, 9.0, 4.8, Color(0.42, 0.36, 0.32), Color(0.5, 0.28, 0.22)],
		[-30.0, 13.0, 12.0, 8.5, 5.2, Color(0.36, 0.42, 0.44), Color(0.26, 0.32, 0.34)],
		[28.5, -3.5, 13.0, 9.0, 4.6, Color(0.44, 0.4, 0.34), Color(0.28, 0.4, 0.36)],
		[30.0, 13.0, 11.0, 8.5, 5.0, Color(0.4, 0.42, 0.46), Color(0.46, 0.28, 0.22)],
		[-11.0, -23.5, 15.0, 8.0, 5.4, Color(0.44, 0.38, 0.32), Color(0.28, 0.3, 0.34)],
		[10.0, -24.0, 13.0, 8.0, 5.0, Color(0.38, 0.4, 0.44), Color(0.48, 0.3, 0.24)],
		[-8.0, 27.0, 14.0, 8.0, 5.2, Color(0.42, 0.4, 0.36), Color(0.26, 0.34, 0.38)],
		[9.0, 27.5, 12.0, 8.0, 4.8, Color(0.46, 0.36, 0.3), Color(0.46, 0.3, 0.22)],
	]
	for sh in sheds:
		_sur_building(walls, glow, float(sh[0]), float(sh[1]), float(sh[2]), float(sh[3]), float(sh[4]), sh[5], sh[6], rng, 2, Color(0, 0, 0, 0), 0.38, true)
	# Разноцветные контейнеры и штабеля ящиков на рынке (вне забора по бокам).
	var ccols := [Color(0.62, 0.24, 0.2), Color(0.2, 0.38, 0.56), Color(0.24, 0.48, 0.3), Color(0.66, 0.46, 0.18), Color(0.3, 0.5, 0.52), Color(0.5, 0.3, 0.46)]
	for ci in 16:
		var sd := -1.0 if ci % 2 == 0 else 1.0
		var bx := sd * rng.randf_range(20.8, 24.8)
		var bz := rng.randf_range(-14.0, 9.0)
		if ci < 12:
			var col: Color = ccols[ci % ccols.size()]
			var along_z := rng.randf() < 0.5
			var sx := 2.4 if along_z else 5.6
			var sz := 5.6 if along_z else 2.4
			_sur_box(walls, bx, 1.65, bz, sx, 2.5, sz, col)
			_sur_box(walls, bx, 2.96, bz, sx + 0.08, 0.16, sz + 0.08, col.lightened(0.16))
			if rng.randf() < 0.45:
				var col2: Color = ccols[(ci + 2) % ccols.size()]
				_sur_box(walls, bx + rng.randf_range(-0.2, 0.2), 4.2, bz + rng.randf_range(-0.2, 0.2), sx, 2.5, sz, col2)
		else:
			# Штабеля поддонов/ящиков.
			for ly in 3:
				_sur_box(walls, bx + rng.randf_range(-0.4, 0.4), 0.55 + float(ly) * 0.9, bz + rng.randf_range(-0.4, 0.4), 1.4, 0.8, 1.4, Color(0.5, 0.39, 0.26).darkened(float(ly) * 0.08))
	# Водонапорная башня и фонари.
	_sur_box(walls, -22.0, 2.6, -16.5, 0.4, 5.2, 0.4, Color(0.22, 0.24, 0.27))
	_sur_box(walls, -21.1, 2.6, -16.5, 0.25, 5.2, 0.25, Color(0.22, 0.24, 0.27))
	_sur_box(walls, -22.9, 2.6, -16.5, 0.25, 5.2, 0.25, Color(0.22, 0.24, 0.27))
	_sur_box(walls, -22.0, 5.9, -16.5, 3.8, 2.4, 3.8, Color(0.34, 0.4, 0.42))
	_sur_box(walls, -22.0, 7.4, -16.5, 4.0, 0.5, 4.0, Color(0.26, 0.3, 0.34))
	for lx in [-14.0, -5.0, 5.0, 14.0]:
		_sur_lamp(walls, glow, lx, 19.5, 4.5, Color(1.0, 0.78, 0.5))
	for t in 8:
		_sur_tree(walls, rng.randf_range(-42.0, 42.0), rng.randf_range(-34.0, 34.0), rng.randf_range(4.0, 6.5), rng)
	for i in 6:
		_sur_building(walls, glow, rng.randf_range(-70.0, 70.0), rng.randf_range(-75.0, -48.0), rng.randf_range(14.0, 20.0), rng.randf_range(8.0, 12.0), rng.randf_range(4.5, 7.5), Color(0.38, 0.4, 0.43), Color(0.36, 0.28, 0.26), rng, 1, Color(0, 0, 0, 0), 0.18, true)


## Завод «Гудрон»: промзона — кирпичные цеха, трубы с полосами, цистерны, эстакады, оранжевые окна.
func _sur_factory_zone(walls: Array, glow: Array, rng: RandomNumberGenerator) -> void:
	var halls := [
		[-31.0, -2.0, 19.0, 11.0, 8.5, Color(0.4, 0.25, 0.22), Color(0.24, 0.22, 0.24)],
		[-33.0, 14.0, 16.0, 10.0, 7.0, Color(0.46, 0.32, 0.26), Color(0.26, 0.24, 0.24)],
		[31.0, -3.5, 19.0, 11.0, 9.0, Color(0.38, 0.26, 0.24), Color(0.24, 0.22, 0.24)],
		[33.0, 13.0, 15.0, 10.0, 7.5, Color(0.44, 0.34, 0.28), Color(0.26, 0.24, 0.24)],
		[-11.0, -26.5, 20.0, 11.0, 10.0, Color(0.4, 0.28, 0.24), Color(0.24, 0.22, 0.24)],
		[14.0, -27.0, 16.0, 11.0, 8.0, Color(0.42, 0.32, 0.28), Color(0.24, 0.22, 0.24)],
		[-10.0, 29.0, 16.0, 10.0, 8.0, Color(0.4, 0.3, 0.26), Color(0.24, 0.22, 0.24)],
		[11.0, 29.5, 15.0, 10.0, 9.0, Color(0.36, 0.26, 0.24), Color(0.24, 0.22, 0.24)],
	]
	for hl in halls:
		_sur_building(walls, glow, float(hl[0]), float(hl[1]), float(hl[2]), float(hl[3]), float(hl[4]), hl[5], hl[6], rng, 2, Color(1.0, 0.55, 0.22), 0.42, true, false, true)
		# Ступенчатая «пила» крыши цеха.
		var cx := float(hl[0])
		var cz := float(hl[1])
		var w2 := float(hl[2])
		var d2 := float(hl[3])
		var top := 0.9 + float(hl[4]) + 0.55
		var seg := 3
		for si in seg:
			var sx := w2 / float(seg)
			var x0 := cx - w2 * 0.5 + sx * (float(si) + 0.5)
			_sur_box(walls, x0, top + 0.35, cz, sx * 0.96, 0.7, d2 + 0.4, Color(0.2, 0.22, 0.25))
			_sur_box(walls, x0 - sx * 0.22, top + 0.95, cz, sx * 0.5, 0.5, d2 + 0.4, Color(0.26, 0.28, 0.31))
	# Высокие кирпичные трубы с белыми полосами.
	var stacks := [[-38.0, -12.0, 27.0], [-19.0, -35.0, 21.0], [39.0, -19.0, 30.0], [26.0, -36.0, 23.0], [-38.0, 24.0, 18.0]]
	for st in stacks:
		var sx0 := float(st[0])
		var sz0 := float(st[1])
		var sh := float(st[2])
		_sur_box(walls, sx0, sh * 0.5, sz0, 2.6, sh, 2.6, Color(0.42, 0.25, 0.21))
		for bp in [0.55, 0.76, 0.94]:
			_sur_box(walls, sx0, sh * float(bp), sz0, 2.85, 0.8, 2.85, Color(0.8, 0.78, 0.72))
		_sur_box(glow, sx0, sh + 0.25, sz0, 2.2, 0.5, 2.2, Color(1.0, 0.42, 0.18))
	# Цистерны-газгольдеры (широкие кубические бочки) и эстакады-трубы.
	for ti in 4:
		var tx := -27.0 + float(ti) * 4.6
		_sur_box(walls, tx, 2.9, 26.0, 3.8, 5.4, 3.8, Color(0.62, 0.6, 0.56))
		_sur_box(walls, tx, 5.8, 26.0, 3.4, 0.6, 3.4, Color(0.5, 0.48, 0.46))
		_sur_box(walls, tx, 0.6, 26.0, 4.0, 0.8, 4.0, Color(0.32, 0.3, 0.3))
	_sur_box(walls, -14.0, 4.2, 24.3, 24.0, 0.7, 0.7, Color(0.4, 0.42, 0.45))
	_sur_box(walls, -14.0, 4.9, 24.3, 0.7, 1.4, 0.7, Color(0.32, 0.34, 0.36))
	_sur_box(walls, 0.0, 5.0, -18.0, 0.8, 1.0, 20.0, Color(0.42, 0.44, 0.47))
	for lx in [-16.0, -4.0, 8.0, 18.0]:
		_sur_lamp(walls, glow, lx, 17.0, 5.0, Color(1.0, 0.72, 0.42))
	for i in 8:
		var ang := float(i) / 8.0 * TAU + 0.25
		var dist := rng.randf_range(66.0, 98.0)
		_sur_building(walls, glow, sin(ang) * dist, cos(ang) * dist - 8.0, rng.randf_range(14.0, 22.0), rng.randf_range(9.0, 12.0), rng.randf_range(7.0, 12.0), Color(0.32, 0.26, 0.26), Color(0.2, 0.2, 0.22), rng, 2, Color(1.0, 0.5, 0.2), 0.22, true, false, true)


## Башня VibeStream: центр мегаполиса — небоскрёбы с неоном и стеклянными поясами, плаза, фонари.
func _sur_metropolis(walls: Array, glow: Array, rng: RandomNumberGenerator) -> void:
	var towers := [
		[-28.0, -10.0, 11.0, 11.0, 35.0, 13, Color(0.13, 0.22, 0.38), Color(0.24, 0.3, 0.44), Color(0.35, 0.78, 1.0)],
		[-33.0, 9.0, 12.0, 12.0, 26.0, 10, Color(0.16, 0.26, 0.4), Color(0.26, 0.32, 0.46), Color(0.7, 0.5, 1.0)],
		[29.0, -12.0, 12.0, 12.0, 41.0, 15, Color(0.14, 0.2, 0.36), Color(0.26, 0.3, 0.46), Color(0.35, 0.85, 1.0)],
		[34.0, 11.0, 11.0, 11.0, 30.0, 11, Color(0.17, 0.24, 0.38), Color(0.28, 0.32, 0.46), Color(1.0, 0.35, 0.7)],
		[-13.0, -31.0, 13.0, 12.0, 32.0, 12, Color(0.14, 0.22, 0.36), Color(0.24, 0.3, 0.44), Color(0.4, 0.8, 1.0)],
		[12.5, -32.0, 12.0, 12.0, 27.0, 10, Color(0.16, 0.24, 0.38), Color(0.26, 0.32, 0.46), Color(0.65, 0.5, 1.0)],
		[-14.0, 38.0, 12.0, 12.0, 26.0, 10, Color(0.15, 0.22, 0.36), Color(0.25, 0.3, 0.44), Color(0.35, 0.85, 1.0)],
		[11.0, 39.0, 13.0, 13.0, 45.0, 16, Color(0.13, 0.2, 0.35), Color(0.24, 0.28, 0.44), Color(1.0, 0.3, 0.68)],
	]
	for t in towers:
		_sur_building(walls, glow, float(t[0]), float(t[1]), float(t[2]), float(t[3]), float(t[4]), t[6], t[7], rng, int(t[5]), t[8], 0.34, true, true, true)
	for i in 12:
		var ang := float(i) / 12.0 * TAU + 0.21
		var dist := rng.randf_range(64.0, 102.0)
		_sur_building(walls, glow, sin(ang) * dist, cos(ang) * dist - 8.0, rng.randf_range(11.0, 15.0), rng.randf_range(11.0, 15.0), rng.randf_range(26.0, 56.0), Color(0.12, 0.18, 0.32).lerp(Color(0.18, 0.24, 0.4), rng.randf()), Color(0.22, 0.28, 0.42), rng, rng.randi_range(9, 16), Color(0.4, 0.75, 1.0), 0.22, true, true, true)
	# Плаза и проспекты вокруг башни.
	var plaza := Color(0.15, 0.17, 0.24)
	var curb := Color(0.32, 0.35, 0.44)
	_sur_box(walls, -21.0, 0.03, 4.0, 11.0, 0.14, 46.0, plaza)
	_sur_box(walls, 21.0, 0.03, 4.0, 11.0, 0.14, 46.0, plaza)
	_sur_box(walls, 0.0, 0.03, 25.0, 52.0, 0.14, 8.0, plaza)
	_sur_box(walls, -15.2, 0.08, 4.0, 0.8, 0.18, 46.0, curb)
	_sur_box(walls, 15.2, 0.08, 4.0, 0.8, 0.18, 46.0, curb)
	for lx in [-18.0, -8.0, 8.0, 18.0]:
		_sur_lamp(walls, glow, lx, 21.5, 5.4, Color(0.62, 0.9, 1.0))
	_sur_lamp(walls, glow, -17.0, -4.0, 5.0, Color(1.0, 0.45, 0.75))
	_sur_lamp(walls, glow, 17.0, 10.0, 5.0, Color(0.5, 0.85, 1.0))


## Аэродром VIBE-747: терминал с панорамными окнами, ангары, диспетчерская вышка, огни ВПП.
func _sur_airport(walls: Array, glow: Array, rng: RandomNumberGenerator) -> void:
	# Терминал слева от полосы (длинное низкое здание с ленточным остеклением).
	var tx := -44.0
	var tz := -12.0
	_sur_building(walls, glow, tx, tz, 26.0, 11.0, 8.5, Color(0.42, 0.46, 0.52), Color(0.3, 0.34, 0.4), rng, 2, Color(0.55, 0.85, 1.0), 0.7, true, true, false)
	_sur_box(glow, tx, 9.7, tz + 5.56, 20.0, 0.5, 0.16, Color(0.45, 0.82, 1.0))
	# Диспетчерская вышка.
	var twx := -32.0
	var twz := -33.0
	_sur_box(walls, twx, 8.0, twz, 3.2, 16.0, 3.2, Color(0.56, 0.56, 0.58))
	_sur_box(walls, twx, 16.6, twz, 5.4, 1.4, 5.4, Color(0.36, 0.38, 0.42))
	_sur_box(glow, twx, 17.9, twz, 6.2, 2.2, 6.2, Color(0.52, 0.86, 1.0))
	_sur_box(walls, twx, 19.4, twz, 6.8, 0.6, 6.8, Color(0.28, 0.3, 0.34))
	_sur_box(walls, twx, 21.8, twz, 0.22, 4.4, 0.22, Color(0.4, 0.42, 0.46))
	# Ангары справа (за таксировочной плитой).
	for i in 3:
		var hx := 34.0 + float(i) * 17.0
		var hz := -55.0
		_sur_building(walls, glow, hx, hz, 15.0, 14.0, 8.0, Color(0.44, 0.47, 0.5), Color(0.3, 0.33, 0.37), rng, 1, Color(0.55, 0.8, 1.0), 0.45, true, false, false)
		_sur_box(walls, hx, 4.6, hz + 7.1, 11.0, 7.0, 0.25, Color(0.22, 0.25, 0.29))
		_sur_box(glow, hx, 8.8, hz + 7.2, 9.0, 0.35, 0.18, Color(1.0, 0.75, 0.4))
	# Склад ГСМ: цистерны.
	for ti in 4:
		var cx := 26.0 + float(ti) * 5.5
		_sur_box(walls, cx, 2.2, 24.0, 4.2, 4.0, 4.2, Color(0.66, 0.66, 0.64))
		_sur_box(walls, cx, 4.35, 24.0, 3.8, 0.42, 3.8, Color(0.5, 0.5, 0.52))
		_sur_box(glow, cx, 4.65, 24.0, 0.5, 0.3, 0.5, Color(1.0, 0.4, 0.3))
	# Огни взлётной полосы (синие/белые/зелёные кубики) вдоль полосы.
	for i in 20:
		var lz := -92.0 + float(i) * 9.5
		_sur_box(glow, -24.0, 0.35, lz, 0.35, 0.35, 0.35, Color(0.55, 0.75, 1.0) if i % 3 != 0 else Color(0.45, 1.0, 0.6))
		_sur_box(glow, 24.0, 0.35, lz, 0.35, 0.35, 0.35, Color(0.55, 0.75, 1.0) if i % 3 != 0 else Color(1.0, 0.85, 0.45))
	for i in 7:
		_sur_box(glow, -12.0 + float(i) * 4.0, 0.32, -100.0, 0.4, 0.3, 0.4, Color(0.55, 1.0, 0.6))
	# Мачты освещения перрона, дальние ангары и здания аэропорта на горизонте.
	for mx in [-20.0, 0.0, 18.0]:
		_sur_box(walls, mx, 7.0, -34.0, 0.25, 14.0, 0.25, Color(0.32, 0.34, 0.38))
		_sur_box(glow, mx, 14.1, -34.0, 1.4, 0.28, 0.6, Color(1.0, 0.9, 0.7))
	for i in 7:
		var ang := rng.randf_range(-1.2, 1.2) + PI
		var dist := rng.randf_range(80.0, 130.0)
		_sur_building(walls, glow, sin(ang) * dist, cos(ang) * dist - 10.0, rng.randf_range(14.0, 22.0), rng.randf_range(10.0, 14.0), rng.randf_range(6.0, 12.0), Color(0.38, 0.4, 0.45).lerp(Color(0.46, 0.44, 0.4), rng.randf()), Color(0.26, 0.28, 0.32), rng, 2, Color(1.0, 0.72, 0.4), 0.25, true)


## Обучающая деревня: маленькие уютные домики и деревья вдалеке, чтобы мир не был пустым.
func _sur_village(walls: Array, glow: Array, rng: RandomNumberGenerator) -> void:
	var hlist := [
		[-20.0, -15.0, 7.5, 6.0, 4.4, Color(0.56, 0.5, 0.42), Color(0.36, 0.24, 0.22)],
		[20.5, -13.0, 7.0, 6.0, 4.8, Color(0.48, 0.44, 0.4), Color(0.28, 0.26, 0.3)],
		[-23.0, 13.0, 8.0, 6.0, 4.2, Color(0.58, 0.54, 0.46), Color(0.34, 0.24, 0.22)],
		[23.5, 14.5, 7.0, 6.0, 4.9, Color(0.52, 0.44, 0.38), Color(0.3, 0.25, 0.28)],
		[0.5, -26.0, 8.5, 6.5, 5.0, Color(0.56, 0.52, 0.44), Color(0.32, 0.24, 0.22)],
	]
	for h in hlist:
		_sur_building(walls, glow, float(h[0]), float(h[1]), float(h[2]), float(h[3]), float(h[4]), h[5], h[6], rng, 1, Color(0, 0, 0, 0), 0.25)
	for t in 16:
		var ang := float(t) / 16.0 * TAU + 0.4
		var dist := rng.randf_range(13.0, 34.0)
		var tx := sin(ang) * dist
		var tz := cos(ang) * dist
		if absf(tx) < 9.0 and tz > -6.0 and tz < 9.5:
			continue
		_sur_tree(walls, tx, tz, rng.randf_range(4.0, 6.5), rng, rng.randf() < 0.35)
	for lx in [-7.0, 7.0]:
		_sur_lamp(walls, glow, lx, 13.5, 3.6, Color(1.0, 0.85, 0.6))


## Воксельные облака: каждое облако — MultiMesh из кубиков (1 вызов отрисовки на облако).
## Нижние слои чуть темнее и голубее, верхние — ярко-белые; цвет всего неба задаёт _cloud_mat.albedo_color
## (белый днём, золотисто-розовый на закате, тёмно-синий ночью).
func _build_voxel_clouds() -> void:
	_cloud_mat = StandardMaterial3D.new()
	_cloud_mat.albedo_color = Color(1, 1, 1)
	_cloud_mat.vertex_color_use_as_albedo = true
	_cloud_mat.vertex_color_is_srgb = true
	_cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_mat.roughness = 1.0
	_cloud_mat.metallic_specular = 0.0
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var cloud_count := 18 if map_id == "boeing" else 14
	for ci in cloud_count:
		var blocks_t: Array[Transform3D] = []
		var blocks_c: Array[Color] = []
		var cell := rng.randf_range(2.4, 4.0)
		var w_cells := rng.randi_range(4, 7)
		var d_cells := rng.randi_range(2, 4)
		for gx in w_cells:
			for gz in d_cells:
				var nx := (float(gx) + 0.5) / float(w_cells) * 2.0 - 1.0
				var nz := (float(gz) + 0.5) / float(d_cells) * 2.0 - 1.0
				if nx * nx + nz * nz > 1.06 + rng.randf_range(-0.12, 0.08):
					continue
				if rng.randf() < 0.16:
					continue
				var layers := 1
				if nx * nx + nz * nz < 0.5:
					layers = rng.randi_range(2, 3)
				for ly in layers:
					var sx := cell * rng.randf_range(0.86, 1.06)
					var sy := cell * rng.randf_range(0.52, 0.7)
					var sz := cell * rng.randf_range(0.86, 1.06)
					var px := (float(gx) - float(w_cells - 1) * 0.5) * cell + rng.randf_range(-0.22, 0.22) * cell
					var pz := (float(gz) - float(d_cells - 1) * 0.5) * cell + rng.randf_range(-0.22, 0.22) * cell
					var py := float(ly) * sy * 0.92
					var shade := 0.72 + 0.07 * float(ly) + rng.randf_range(-0.025, 0.025)
					var col := Color(shade * 0.88, shade * 0.93, shade)
					if ly == layers - 1:
						col = Color(1.0, 1.0, 1.0).lerp(Color(0.94, 0.97, 1.0), rng.randf())
					blocks_t.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sx, sy, sz)), Vector3(px, py, pz)))
					blocks_c.append(col)
		if blocks_t.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = cube
		mm.instance_count = blocks_t.size()
		for i in blocks_t.size():
			mm.set_instance_transform(i, blocks_t[i])
			mm.set_instance_color(i, blocks_c[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Cloud%d" % ci
		mmi.multimesh = mm
		mmi.material_override = _cloud_mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if map_id == "boeing":
			mmi.position = Vector3(rng.randf_range(-110.0, 110.0), rng.randf_range(28.0, 52.0), rng.randf_range(-110.0, 110.0))
		else:
			var ang := (float(ci) / float(cloud_count)) * TAU + rng.randf_range(-0.25, 0.25)
			var dist := rng.randf_range(56.0, 104.0)
			mmi.position = Vector3(sin(ang) * dist, rng.randf_range(30.0, 48.0), cos(ang) * dist - 8.0)
		mmi.rotation.y = rng.randf_range(-0.35, 0.35)
		add_child(mmi)
		_clouds.append({"node": mmi, "speed": rng.randf_range(0.18, 0.45)})


func _setup_backdrop_and_weather() -> void:
	# Плавные холмы на горизонте (полусферы-эллипсоиды, уходящие в туман).
	var hill_mat := StandardMaterial3D.new()
	hill_mat.albedo_color = Color(0.14, 0.2, 0.17)
	hill_mat.roughness = 0.98
	var hill_far := StandardMaterial3D.new()
	hill_far.albedo_color = Color(0.2, 0.26, 0.27)
	hill_far.roughness = 0.98
	var rng := RandomNumberGenerator.new()
	rng.seed = 314159
	for i in 12:
		var ang := i * TAU / 12.0 + rng.randf_range(-0.16, 0.16)
		var dist := rng.randf_range(82.0, 108.0)
		var ry := rng.randf_range(5.0, 9.5)
		var rx := rng.randf_range(34.0, 56.0)
		var rz := rng.randf_range(22.0, 34.0)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 28
		sm.rings = 14
		mi.mesh = sm
		mi.material_override = hill_mat if i % 2 == 0 else hill_far
		mi.scale = Vector3(rx, ry, rz)
		mi.position = Vector3(sin(ang) * dist, -ry * 0.35, cos(ang) * dist + 8.0)
		mi.rotation.y = rng.randf_range(0.0, 1.5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	# Красивые воксельные облака из кубиков (MultiMesh на облако, один материал, копейки в нагрузке).
	_build_voxel_clouds()

	# Дождь: капли рисует шейдер (MultiMesh), а карта высот крыш не даёт им идти под крышей —
	# в комнатах, подъезде, шахте лифта и под навесами дождя нет (см. _build_rain).
	_build_rain()


## Карта высот крыш для дождя: для каждой колонки 0.25×0.25 м в квадрате ±24 м вокруг центра карты
## хранится верхняя точка вокселей (крыши, перекрытия, навесы, кроны). R-канал текстуры = высота / 32 м.
func _fill_roof_image() -> void:
	var n := ROOF_N
	if _roof_img == null or _roof_img.get_width() != n:
		_roof_img = Image.create(n, n, false, Image.FORMAT_RGBA8)
	var inv_h := 1.0 / ROOF_MAX_H
	for iz in n:
		var row := iz * n
		for ix in n:
			var v := clampf(_roof_heights[row + ix] * inv_h, 0.0, 1.0)
			_roof_img.set_pixel(ix, iz, Color(v, 0.0, 0.0, 1.0))
	if _roof_tex == null:
		_roof_tex = ImageTexture.create_from_image(_roof_img)
	else:
		_roof_tex.update(_roof_img)


func _rebuild_roof_map() -> void:
	var n := ROOF_N
	var cell_w := ROOF_SIZE / float(n)
	_roof_heights.resize(n * n)
	_roof_heights.fill(0.0)
	if voxel != null:
		var base := voxel.position
		var inv_cell := 1.0 / cell_w
		for key in voxel.cells.keys():
			var m: int = int(voxel.cells[key])
			if m == VoxelMaterials.Mat.BARK or m == VoxelMaterials.Mat.FENCE or m == VoxelMaterials.Mat.CHAR:
				continue
			var c: Vector3i = key
			var top: float = base.y + float(c.y + 1) * 0.125
			var wx := base.x + (float(c.x) + 0.5) * 0.125
			var wz := base.z + (float(c.z) + 0.5) * 0.125
			var ix := int(floor((wx - ROOF_ORIGIN.x) * inv_cell))
			var iz := int(floor((wz - ROOF_ORIGIN.y) * inv_cell))
			if ix < 0 or ix >= n or iz < 0 or iz >= n:
				continue
			var idx := iz * n + ix
			if top > _roof_heights[idx]:
				_roof_heights[idx] = top
	_fill_roof_image()


func _build_roof_texture() -> ImageTexture:
	if map_id == "tutorial" or map_id == "boeing":
		var dummy := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		dummy.fill(Color(0, 0, 0, 1))
		_roof_img = null
		_roof_heights = PackedFloat32Array()
		_roof_tex = ImageTexture.create_from_image(dummy)
		return _roof_tex
	_rebuild_roof_map()
	return _roof_tex


## Инкрементальное обновление карты укрытий: после разрушения пересчитываются только задетые
## вокселями колонки 0.5×0.5 м (дождь снова идёт в пробоины и перестаёт лить под целой крышей).
func _update_roof_map() -> void:
	if voxel == null or _roof_img == null or _roof_heights.is_empty():
		return
	if voxel.roof_full_dirty:
		voxel.roof_full_dirty = false
		voxel.roof_dirty.clear()
		_rebuild_roof_map()
		return
	if voxel.roof_dirty.is_empty():
		return
	var n := ROOF_N
	var cell_w := ROOF_SIZE / float(n)
	var base := voxel.position
	var cells := voxel.cells
	var processed := 0
	var changed := false
	for key in voxel.roof_dirty.keys():
		if processed >= ROOF_UPDATE_BUDGET:
			break
		processed += 1
		var hint_y := int(voxel.roof_dirty[key])
		voxel.roof_dirty.erase(key)
		var kk: Vector2i = key
		var ix := int(floor((base.x + (float(kk.x) + 0.5) * 0.5 - ROOF_ORIGIN.x) / cell_w))
		var iz := int(floor((base.z + (float(kk.y) + 0.5) * 0.5 - ROOF_ORIGIN.y) / cell_w))
		if ix < 0 or ix >= n or iz < 0 or iz >= n:
			continue
		var idx := iz * n + ix
		var old_h := _roof_heights[idx]
		# Скан начинается выше и прежней крыши, и подсказки dirty-списка (поставленный сверху блок).
		var y_hi := clampi(maxi(int(ceil((old_h - base.y) / 0.125)) + 1, hint_y + 1), 0, 383)
		var best := 0.0
		var cx0 := kk.x * 4
		var cz0 := kk.y * 4
		for dz in 4:
			for dx in 4:
				var bx := cx0 + dx
				var bz := cz0 + dz
				var y := y_hi
				while y >= 0:
					var mm = cells.get(Vector3i(bx, y, bz))
					if mm != null:
						var mi: int = int(mm)
						if mi != VoxelMaterials.Mat.BARK and mi != VoxelMaterials.Mat.FENCE and mi != VoxelMaterials.Mat.CHAR:
							var top := base.y + float(y + 1) * 0.125
							if top > best:
								best = top
							break
					y -= 1
		if not is_equal_approx(old_h, best):
			_roof_heights[idx] = best
			_roof_img.set_pixel(ix, iz, Color(clampf(best / ROOF_MAX_H, 0.0, 1.0), 0.0, 0.0, 1.0))
			changed = true
	if changed and _roof_tex != null:
		_roof_tex.update(_roof_img)


func _build_rain() -> void:
	var roof_tex := _build_roof_texture()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	mm.mesh = quad
	var drops := 900
	mm.instance_count = drops
	for i in drops:
		# Смещение в пятне дождя, скорость и фаза — детерминированно, чтобы дождь не «прыгал».
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\n"
	sh.code += "uniform vec3 rain_origin = vec3(0.0, 2.0, 6.0);\nuniform vec2 area = vec2(34.0, 34.0);\nuniform float fall_speed = 23.0;\nuniform float span = 15.0;\nuniform float top = 8.5;\nuniform float drop_len = 0.62;\nuniform float drop_width = 0.028;\nuniform vec3 wind = vec3(0.17, 0.0, 0.07);\nuniform sampler2D roof_tex : filter_nearest, repeat_disable;\nuniform vec4 roof_rect = vec4(-24.0, -24.0, 48.0, 32.0);\nuniform vec3 rain_col : source_color = vec3(0.74, 0.84, 0.97);\nuniform float rain_alpha = 0.5;\nvarying float v_a;\nvoid vertex() {\n\tvec4 cd = INSTANCE_CUSTOM;\n\tfloat spd = 0.8 + cd.z * 0.5;\n\tfloat k = fract(TIME * fall_speed * spd / span + cd.w * 9.0);\n\tfloat y_top = rain_origin.y + top;\n\tvec3 c;\n\tc.x = rain_origin.x + (cd.x - 0.5) * area.x + wind.x * k * span;\n\tc.z = rain_origin.z + (cd.y - 0.5) * area.y + wind.z * k * span;\n\tc.y = y_top - k * span;\n\tfloat roof_h = 0.0;\n\tvec2 ruv = (c.xz - roof_rect.xy) / roof_rect.z;\n\tif (ruv.x > 0.001 && ruv.x < 0.999 && ruv.y > 0.001 && ruv.y < 0.999) {\n\t\troof_h = texture(roof_tex, ruv).r * roof_rect.w;\n\t}\n\tfloat vis = (c.y > roof_h + 0.06) ? 1.0 : 0.0;\n\tvec3 dir = normalize(vec3(wind.x, -1.0, wind.z));\n\tvec3 to_cam = normalize(INV_VIEW_MATRIX[3].xyz - c);\n\tvec3 right = normalize(cross(dir, to_cam));\n\tfloat len = drop_len * (0.75 + 0.5 * spd);\n\tvec3 world = c + right * (VERTEX.x * drop_width) + dir * (VERTEX.y * len);\n\tVERTEX = mix(vec3(0.0, -500.0, 0.0), world, vis);\n\tv_a = vis * smoothstep(0.0, 0.05, k) * smoothstep(1.0, 0.95, k) * (0.55 + 0.45 * cd.z);\n}\nvoid fragment() {\n\tALBEDO = rain_col;\n\tALPHA = v_a * rain_alpha;\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("roof_tex", roof_tex)
	mat.set_shader_parameter("roof_rect", Vector4(ROOF_ORIGIN.x, ROOF_ORIGIN.y, ROOF_SIZE, ROOF_MAX_H))
	mat.set_shader_parameter("rain_origin", Vector3(0.0, 2.4, 6.0))
	_rain_mat = mat
	_rain_mm = MultiMeshInstance3D.new()
	_rain_mm.name = "Rain"
	_rain_mm.multimesh = mm
	_rain_mm.material_override = mat
	_rain_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain_mm.custom_aabb = AABB(Vector3(-80.0, -40.0, -80.0), Vector3(160.0, 100.0, 160.0))
	add_child(_rain_mm)
	_rain_mm.visible = map_id != "tutorial" and map_id != "boeing"


func _physics_process(delta: float) -> void:
	_update_elevators(delta)
	# Ракеты летят в такт с физикой (и с движущимся самолётом-носителем), без рассинхрона кадров.
	_update_rockets(delta)
	_update_thrown(delta)
	if map_id == "boeing":
		_update_plane(delta)


func _process(delta: float) -> void:
	_time += delta
	# Купол неба — внутренняя сфера радиусом 250 м; он обязан следовать за активной камерой (в т.ч. за
	# улетающим самолётом «VIBE-747»), иначе за пределами 250 м от аэродрома небо становится чёрным.
	if _sky_dome != null and is_instance_valid(_sky_dome):
		_sky_dome.global_position = _active_camera_position()
	if _cam_ref != null and is_instance_valid(_cam_ref) and _rain_mat != null and _rain_mm != null and _rain_mm.visible:
		_rain_mat.set_shader_parameter("rain_origin", _cam_ref.global_position)
	_update_roof_map()
	for c in _clouds:
		var n: Node3D = c["node"]
		n.position.x += float(c["speed"]) * delta
		if n.position.x > 132.0:
			n.position.x = -132.0
		if map_id == "boeing" and _cam_ref != null and is_instance_valid(_cam_ref):
			# Над аэродромом облака бесконечно повторяются вокруг камеры, чтобы небо не опустело в полёте.
			var cp := _cam_ref.global_position
			if n.position.x > cp.x + 125.0:
				n.position.x -= 250.0
			elif n.position.x < cp.x - 125.0:
				n.position.x += 250.0
			if n.position.z > cp.z + 125.0:
				n.position.z -= 250.0
			elif n.position.z < cp.z - 125.0:
				n.position.z += 250.0
	if map_id == "boeing" and _cam_ref != null and is_instance_valid(_cam_ref) and _ground_mesh != null:
		# Дальняя плоскость земли следует за камерой шагами по 100 м; на полосе (вблизи нуля) она неподвижна.
		var target := _cam_ref.global_position
		if Vector2(target.x - _ground_mesh.position.x, target.z - _ground_mesh.position.z).length() > 170.0:
			var nx: float = snapped(target.x, 100.0)
			var nz: float = snapped(target.z, 100.0)
			_ground_mesh.position = Vector3(nx, -0.02, nz)
	_update_ground_focus()
	for i in range(_debris.size() - 1, -1, -1):
		var rec: Dictionary = _debris[i]
		var rb = rec["rb"]
		if not is_instance_valid(rb) or rb.is_queued_for_deletion():
			_debris.remove_at(i)
			continue
		rec["life"] = float(rec["life"]) - delta
		if float(rec["life"]) <= 0.0 or rb.global_position.y < -12.0:
			rb.queue_free()
			_debris.remove_at(i)
	_update_fire_visuals()
	_update_fire_audio()


# ====================================================================== ОГОНЬ, C-4, ВОКСЕЛЬНЫЕ ОБЛОМКИ

func _setup_fire_visuals() -> void:
	var fm := SphereMesh.new()
	fm.radius = 0.1
	fm.height = 0.3
	fm.radial_segments = 6
	fm.rings = 3
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color.WHITE
	fmat.vertex_color_use_as_albedo = true
	fmat.vertex_color_is_srgb = true
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.material = fmat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = fm
	# Два слоя пламени на очаг: внешний язык и яркое ядро (см. _update_fire_visuals).
	mm.instance_count = VoxelWorld.MAX_FIRES * 2
	mm.visible_instance_count = 0
	for i in VoxelWorld.MAX_FIRES * 2:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	_fire_mm = MultiMeshInstance3D.new()
	_fire_mm.name = "FireFlames"
	_fire_mm.multimesh = mm
	_fire_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Инстансы пламени перемещаются по миру, поэтому задаём большой AABB,
	# иначе MultiMesh может отсекаться по начальной (пустой) ограничивающей области.
	_fire_mm.custom_aabb = AABB(Vector3(-120.0, -20.0, -120.0), Vector3(240.0, 100.0, 240.0))
	add_child(_fire_mm)
	for i in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.46, 0.14)
		l.light_energy = 0.0
		l.omni_range = 7.5
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		add_child(l)
		_fire_lights.append(l)


func _fire_worlds() -> Array:
	var out: Array = []
	if voxel != null:
		out.append(voxel)
	if plane_voxel != null and plane_voxel != voxel:
		out.append(plane_voxel)
	return out


func _update_fire_visuals() -> void:
	if _fire_mm == null or voxel == null:
		return
	var mm := _fire_mm.multimesh
	var idx := 0
	var light_count := 0
	for world in _fire_worlds():
		if idx >= VoxelWorld.MAX_FIRES:
			break
		var vw: VoxelWorld = world
		for c_key in vw.fires.keys():
			if idx >= VoxelWorld.MAX_FIRES:
				break
			if not vw.cells.has(c_key):
				continue
			var f: Dictionary = vw.fires[c_key]
			var total := maxf(0.2, float(f.get("total", 1.0)))
			var life := clampf(float(f.get("t", 1.0)) / total, 0.0, 1.0)
			var flick := 0.5 + 0.5 * sin(_time * (8.0 + float(idx % 5)) + float(idx) * 1.63)
			var flick2 := 0.5 + 0.5 * sin(_time * (11.0 + float(idx % 3)) + float(idx) * 2.37 + 1.4)
			var base_w := vw.cell_world_center(c_key)
			var mat: int = int(vw.cells[c_key])
			# Оттенок пламени зависит от материала: листва и обои горят светлее и желтее, кровля и кора — темнее.
			var warm := 0.0
			if mat == VoxelMaterials.Mat.LEAVES or mat == VoxelMaterials.Mat.WALLPAPER:
				warm = 0.16
			elif mat == VoxelMaterials.Mat.ROOF or mat == VoxelMaterials.Mat.BARK:
				warm = -0.08
			var sway := Vector3(sin(_time * 7.0 + float(idx)) * 0.026, 0.11 + flick * 0.08, cos(_time * 6.3 + float(idx) * 1.3) * 0.026)
			var pos := base_w + sway
			var sc := 0.82 + life * 0.42 + flick * 0.3
			var slot := idx * 2
			var basis := Basis.from_scale(Vector3(sc * 0.92, sc * (1.25 + flick * 0.55), sc * 0.92))
			mm.set_instance_transform(slot, Transform3D(basis, pos))
			mm.set_instance_color(slot, Color(1.0, clampf(0.3 + 0.26 * flick2 + 0.2 * life + warm, 0.0, 1.0), 0.05 + 0.08 * flick, 1.0))
			# Яркое ядро: меньше, ниже и светлее — пламя выглядит объёмным и «живым».
			var core_sc := sc * (0.5 + 0.14 * flick2)
			var core_basis := Basis.from_scale(Vector3(core_sc * 0.8, core_sc * (1.35 + flick2 * 0.35), core_sc * 0.8))
			mm.set_instance_transform(slot + 1, Transform3D(core_basis, base_w + Vector3(sway.x * 0.6, 0.04 + flick2 * 0.035, sway.z * 0.6)))
			mm.set_instance_color(slot + 1, Color(1.0, clampf(0.76 + 0.18 * flick + warm, 0.0, 1.0), 0.34 + 0.22 * flick2, 1.0))
			if light_count < _fire_lights.size() and (idx == 0 or idx == 3 or idx == 7):
				var l := _fire_lights[light_count]
				l.global_position = pos + Vector3(0, 0.35, 0)
				l.light_energy = 1.1 + flick * 0.8 + life * 0.5
				light_count += 1
			idx += 1
	mm.visible_instance_count = idx * 2
	for i in range(light_count, _fire_lights.size()):
		_fire_lights[i].light_energy = 0.0


func _update_fire_audio() -> void:
	if voxel == null:
		Sfx.set_fire(0.0)
		return
	if _cam_ref == null:
		Sfx.set_fire(0.0)
		return
	var mind := 999.0
	for world in _fire_worlds():
		var vw: VoxelWorld = world
		for c_key in vw.fires.keys():
			if not vw.cells.has(c_key):
				continue
			var d := vw.cell_world_center(c_key).distance_to(_cam_ref.global_position)
			if d < mind:
				mind = d
	Sfx.set_fire(clampf(1.0 - mind / 20.0, 0.0, 1.0))


func _on_prop_voxelize(xf: Transform3D, half_extents: Vector3, colors: Array, count: int, base_vel: Vector3, dir: Vector3, chip: bool) -> void:
	if _fx_root == null:
		return
	var n := mini(count, 42)
	while _debris.size() + n > MAX_DEBRIS_BODIES and not _debris.is_empty():
		var old: Dictionary = _debris.pop_front()
		var orb = old["rb"]
		if is_instance_valid(orb):
			orb.queue_free()
	var shades := [-0.07, 0.0, 0.07, -0.03, 0.035]
	for i in n:
		var color: Color = colors[i % colors.size()] if not colors.is_empty() else Color(0.6, 0.6, 0.6)
		color = color.lightened(float(shades[i % shades.size()]))
		var cube_size := randf_range(0.07, 0.115) if chip else randf_range(0.115, 0.14)
		var local: Vector3
		var local_scale := 0.7 if chip else 0.92
		if chip:
			# Щепки/крошка вылетают из точки удара (со стороны направления удара).
			var side := dir.normalized() * minf(half_extents.x, half_extents.z) * 0.75
			local = Vector3(randf_range(-half_extents.x, half_extents.x) * 0.8, randf_range(-half_extents.y, half_extents.y) * 0.8, randf_range(-half_extents.z, half_extents.z) * 0.8) - xf.basis.inverse() * side
		else:
			local = Vector3(randf_range(-half_extents.x, half_extents.x), randf_range(-half_extents.y, half_extents.y), randf_range(-half_extents.z, half_extents.z)) * local_scale
		var rb := RigidBody3D.new()
		rb.mass = 0.18 + cube_size * 2.2
		rb.collision_layer = 8
		rb.collision_mask = 11
		rb.add_to_group("debris")
		rb.physics_material_override = _debris_phys
		rb.angular_damp = 0.3
		rb.linear_damp = 0.05
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(cube_size, cube_size, cube_size)
		mi.mesh = bm
		mi.material_override = PropKit.mat(color, "noise")
		rb.add_child(mi)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = bm.size
		cs.shape = shape
		rb.add_child(cs)
		_fx_root.add_child(rb)
		rb.global_position = xf * local
		rb.rotation = Vector3(randf_range(0, TAU), randf_range(0, TAU), randf_range(0, TAU))
		if chip:
			rb.linear_velocity = base_vel * 0.55 + xf.basis * (local * 28.0) + Vector3(randf_range(-0.9, 0.9), randf_range(0.6, 1.8), randf_range(-0.9, 0.9)) + dir * randf_range(-0.4, 0.8)
		else:
			var scatter := xf.basis * Vector3(local.x * 2.7 + randf_range(-0.7, 0.7), randf_range(0.4, 2.0), local.z * 2.7 + randf_range(-0.7, 0.7))
			rb.linear_velocity = base_vel * 0.6 + scatter + dir * randf_range(0.5, 2.0) + Vector3.UP * 0.7
		rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
		_debris.append({"rb": rb, "life": randf_range(10.0, 15.0)})


func place_c4(world_point: Vector3, normal: Vector3, collider: Object) -> bool:
	if voxel == null:
		return false
	var z := normal.normalized()
	if z.length() < 0.5:
		z = Vector3.UP
	var up_ref := Vector3.UP if absf(z.y) < 0.92 else Vector3.FORWARD
	var x := up_ref.cross(z).normalized()
	var y := z.cross(x).normalized()
	var xf := Transform3D(Basis(x, y, z), world_point + z * 0.008)
	var charge := C4Charge.new()
	if collider is RigidBody3D and is_instance_valid(collider) and collider.is_inside_tree():
		collider.add_child(charge)
		charge.global_transform = xf
	elif _plane_collider_is_plane(collider) or (plane_state != "ground" and plane_state != "crashed" and _plane_point_aboard(world_point)):
		# Заряд на борту самолёта: крепим к plane_root, чтобы он летел вместе с лайнером.
		plane_root.add_child(charge)
		charge.global_transform = xf
	else:
		add_child(charge)
		charge.global_transform = xf
	c4_charges.append({"node": charge, "pos": xf.origin})
	Sfx.play("c4_place", -3.0, 1.0, 0.04, 0.03)
	Events.c4_placed.emit(xf.origin)
	return true


func has_c4() -> bool:
	return not c4_charges.is_empty()


func get_c4_count() -> int:
	return c4_charges.size()


func detonate_all_c4() -> int:
	if c4_charges.is_empty() or voxel == null:
		return 0
	var positions: Array[Vector3] = []
	for rec in c4_charges:
		var node = rec.get("node")
		if is_instance_valid(node):
			positions.append(node.global_position)
			node.queue_free()
		else:
			positions.append(rec.get("pos", Vector3.ZERO))
	c4_charges.clear()
	_c4_sequence += 1
	Sfx.play("c4_beep", -2.0, 1.0, 0.02, 0.05)
	Events.c4_detonated.emit(positions.size())
	_run_c4_sequence(positions, _c4_sequence)
	return positions.size()


func _run_c4_sequence(positions: Array[Vector3], seq_id: int) -> void:
	for i in positions.size():
		if not is_inside_tree() or seq_id != _c4_sequence or voxel == null:
			return
		var r_c4: float = C4_RADIUS * c4_radius_mult * legend_c4_mult
		_explode_at(positions[i], r_c4, C4_POWER * c4_power_mult, "c4")
		if legend_c4_fire:
			_ignite_after_explosion(positions[i], r_c4)
		if i < positions.size() - 1:
			await get_tree().create_timer(0.075).timeout


func _damage_player_from_explosion(pos: Vector3, radius: float) -> void:
	var pl := get_tree().get_first_node_in_group("player")
	if pl == null or not pl.has_method("take_damage"):
		return
	var center: Vector3 = (pl as Node3D).global_position + Vector3(0, 0.9, 0)
	var reach := radius * 2.0
	var dist := center.distance_to(pos)
	if dist < reach:
		var dmg := 70.0 * pow(1.0 - dist / reach, 1.35)
		if dmg > 1.0:
			Events.damage_player.emit(dmg, "explosion", pos)


# ====================================================================== РАКЕТЫ РПГ

func _make_rocket_visual() -> Node3D:
	var root := Node3D.new()
	root.name = "Rocket"
	var body_mat := PropKit.mat(Color(0.34, 0.4, 0.26), "metal")
	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_color = Color(0.55, 0.22, 0.16)
	tip_mat.metallic = 0.4
	tip_mat.roughness = 0.45
	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.95, 0.78, 0.25)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.62, 0.2)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.5, 0.15)
	flame_mat.emission_energy_multiplier = 6.0
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Ракета летит в -Z (look_at).
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.06
	cm.height = 0.34
	cm.radial_segments = 10
	body.mesh = cm
	body.material_override = body_mat
	body.rotation.x = PI * 0.5
	body.position = Vector3(0, 0, 0.02)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)
	var tip := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.004
	tc.bottom_radius = 0.062
	tc.height = 0.16
	tc.radial_segments = 10
	tip.mesh = tc
	tip.material_override = tip_mat
	tip.rotation.x = -PI * 0.5
	tip.position = Vector3(0, 0, -0.22)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tip)
	var band := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.064
	bc.bottom_radius = 0.064
	bc.height = 0.03
	bc.radial_segments = 10
	band.mesh = bc
	band.material_override = band_mat
	band.rotation.x = PI * 0.5
	band.position = Vector3(0, 0, -0.12)
	root.add_child(band)
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var fc := CylinderMesh.new()
	fc.top_radius = 0.012
	fc.bottom_radius = 0.075
	fc.height = 0.34
	fc.radial_segments = 8
	flame.mesh = fc
	flame.material_override = flame_mat
	flame.rotation.x = -PI * 0.5
	flame.position = Vector3(0, 0, 0.36)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flame)
	return root


func fire_rocket(origin: Vector3, dir: Vector3, radius: float, power: float, speed: float = ROCKET_SPEED, ignite: bool = false) -> void:
	if OS.get_environment("SB_DEBUG_ROCKET") == "1":
		print("FIRE_ROCKET t=%d fx_root=%s voxel=%s paused=%s in_tree=%s" % [Time.get_ticks_msec(), str(_fx_root != null), str(voxel != null), str(get_tree().paused), str(is_inside_tree())])
	if _fx_root == null or voxel == null:
		return
	var d := dir.normalized()
	if d.length() < 0.5:
		d = Vector3.FORWARD
	var node := _make_rocket_visual()
	_fx_root.add_child(node)
	node.global_position = origin
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	node.look_at(origin + d, up)
	# Ракета, выпущенная в салоне летящего самолёта, наследует его скорость (как в реальности):
	# относительно кабины она летит вперёд, а не отстаёт назад.
	var carrier := false
	var vel := d * speed
	if plane_root != null and plane_state != "ground" and plane_state != "crashed" and plane_state != "closing":
		if _plane_point_aboard(origin):
			carrier = true
			vel += _plane_world_velocity()
	_rockets.append({"node": node, "pos": origin, "dir": d, "speed": speed, "life": 3.0, "radius": radius, "power": power, "trail": 0.0, "vel": vel, "carrier": carrier, "ignite": ignite})
	Sfx.play("rocket_launch", -1.0, 1.0, 0.06, 0.05)
	Events.camera_shake.emit(0.22)


func _rocket_trail(pos: Vector3) -> void:
	if _fx_root == null:
		return
	var p := CPUParticles3D.new()
	p.amount = maxi(1, int(round(3.0 * Gfx.particle_mult())))
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 0.8
	p.randomness = 0.7
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0, 0.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var sm := SphereMesh.new()
	sm.radius = 0.085
	sm.height = 0.17
	sm.radial_segments = 6
	sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.62, 0.66, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	p.mesh = sm
	p.local_coords = false
	p.position = pos
	_fx_root.add_child(p)
	p.emitting = true
	_auto_free_particles(p, 0.9)


func _update_rockets(delta: float) -> void:
	if _rockets.is_empty():
		return
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	for i in range(_rockets.size() - 1, -1, -1):
		var rec: Dictionary = _rockets[i]
		var node: Node3D = rec["node"]
		if not is_instance_valid(node):
			if OS.get_environment("SB_DEBUG_ROCKET") == "1":
				print("ROCKET_NODE_INVALID t=%d i=%d" % [Time.get_ticks_msec(), i])
			_rockets.remove_at(i)
			continue
		rec["life"] = float(rec["life"]) - delta
		var pos: Vector3 = rec["pos"]
		var dir: Vector3 = rec["dir"]
		var vel: Vector3 = rec.get("vel", dir * float(rec["speed"]))
		if bool(rec.get("carrier", false)):
			# Пока самолёт в воздухе — скорость носителя обновляется каждый кадр; после крушения
			# ракета сохраняет последнюю мировую скорость (инерция).
			if plane_root != null and plane_state != "crashed" and plane_state != "ground":
				vel = dir * float(rec["speed"]) + _plane_world_velocity()
				rec["vel"] = vel
			else:
				rec["carrier"] = false
		var new_pos: Vector3 = pos + vel * delta
		var hit := false
		var hit_pos := Vector3.ZERO
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(pos, new_pos, 1 | 2)
			q.collide_with_areas = false
			q.collide_with_bodies = true
			var res := space.intersect_ray(q)
			if not res.is_empty():
				hit = true
				hit_pos = (res.get("position", new_pos) as Vector3) + dir * 0.1
				if OS.get_environment("SB_DEBUG_ROCKET") == "1":
					var lh: Vector3 = plane_root.global_transform.affine_inverse() * hit_pos if plane_root != null else hit_pos
					print("ROCKET_DEBUG t=%d from_local=%s to_local=%s hit_local=%s col=%s" % [Time.get_ticks_msec(), str(plane_root.global_transform.affine_inverse() * pos if plane_root != null else pos), str(plane_root.global_transform.affine_inverse() * new_pos if plane_root != null else new_pos), str(lh), str(res.get("collider"))])
		if not hit and new_pos.y <= 0.06:
			hit = true
			hit_pos = Vector3(new_pos.x, 0.1, new_pos.z)
		if hit or float(rec["life"]) <= 0.0:
			var ex := hit_pos if hit else new_pos
			_rockets.remove_at(i)
			node.queue_free()
			if voxel != null:
				_explode_at(ex, float(rec["radius"]), float(rec["power"]), "rpg")
				if bool(rec.get("ignite", false)):
					_ignite_after_explosion(ex, float(rec["radius"]))
			continue
		rec["pos"] = new_pos
		node.global_position = new_pos
		var flame := node.get_node_or_null("Flame")
		if flame != null:
			(flame as Node3D).scale = Vector3.ONE * (0.8 + randf() * 0.5)
		rec["trail"] = float(rec["trail"]) - delta
		if float(rec["trail"]) <= 0.0:
			rec["trail"] = 0.04
			_rocket_trail(pos + Vector3(0, 0.02, 0))


func clear_projectiles() -> void:
	for rec in _rockets:
		var n = rec.get("node")
		if is_instance_valid(n):
			n.queue_free()
	_rockets.clear()


# ====================================================================== ЭФФЕКТЫ

func _on_debris_burst(pos: Vector3, colors: Array, count: int, power: float) -> void:
	if _fx_root == null:
		return
	# Количество вылетающих обломков зависит от пресета графики (40% / 100% / 130% / 160%).
	var n := clampi(int(round(float(count) * Gfx.particle_mult())), 1, 22)
	while _debris.size() + n > MAX_DEBRIS_BODIES and not _debris.is_empty():
		var old0: Dictionary = _debris.pop_front()
		var orb0 = old0["rb"]
		if is_instance_valid(orb0):
			orb0.queue_free()
	for i in n:
		var size := randf_range(0.065, 0.145)
		var color: Color = colors[i % colors.size()] if not colors.is_empty() else Color(0.6, 0.6, 0.6)
		color = color.lightened(float([-0.08, 0.0, 0.06, -0.03][i % 4]))
		var rb := RigidBody3D.new()
		rb.mass = randf_range(0.25, 0.9)
		rb.collision_layer = 8
		rb.collision_mask = 11
		rb.physics_material_override = _debris_phys
		rb.angular_damp = 0.35
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(size * randf_range(0.7, 1.4), size * randf_range(0.5, 1.1), size * randf_range(0.7, 1.3))
		mi.mesh = bm
		mi.material_override = PropKit.mat(color, "noise")
		rb.add_child(mi)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = bm.size
		cs.shape = shape
		rb.add_child(cs)
		_fx_root.add_child(rb)
		rb.global_position = pos + Vector3(randf_range(-0.28, 0.28), randf_range(-0.08, 0.38), randf_range(-0.28, 0.28))
		rb.rotation = Vector3(randf_range(0, TAU), randf_range(0, TAU), randf_range(0, TAU))
		var dir := Vector3(randf_range(-1, 1), randf_range(0.35, 1.25), randf_range(-1, 1)).normalized()
		rb.linear_velocity = dir * power * randf_range(0.6, 1.5) + Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1))
		rb.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7))
		_debris.append({"rb": rb, "life": randf_range(6.0, 10.0)})


func _on_impact_fx(pos: Vector3, normal: Vector3, tool: String, color: Color, big: bool) -> void:
	if _fx_root == null:
		return
	if _dfx != null:
		_dfx.impact(pos, normal, tool, color, big)
	var pm: float = Gfx.particle_mult()
	var count := maxi(2, int(round((16.0 if big else 6.0) * pm)))
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = 0.5 if big else 0.26
	p.one_shot = true
	p.explosiveness = 0.94
	p.randomness = 0.5
	p.direction = normal
	p.spread = 62.0 if big else 38.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 5.2 if big else 3.2
	p.gravity = Vector3(0, -10.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.15
	var bm := BoxMesh.new()
	bm.size = Vector3(0.055, 0.055, 0.055)
	bm.material = PropKit.mat(color, "noise")
	p.mesh = bm
	p.local_coords = false
	p.position = pos + normal * 0.06
	_fx_root.add_child(p)
	p.emitting = true
	_auto_free_particles(p, 1.1)
	if tool == "drill" and pm >= 0.9:
		# Искры от дрели: на низких настройках отключены (простые частицы), на высоких/ультре — больше.
		var sp := CPUParticles3D.new()
		sp.amount = maxi(3, int(round(5.0 * pm)))
		sp.lifetime = 0.28
		sp.one_shot = true
		sp.explosiveness = 0.96
		sp.direction = normal + Vector3(0, 0.3, 0)
		sp.spread = 55.0
		sp.initial_velocity_min = 2.0
		sp.initial_velocity_max = 5.0
		sp.gravity = Vector3(0, -12.0, 0)
		var sm := BoxMesh.new()
		sm.size = Vector3(0.032, 0.032, 0.032)
		var spark_mat := StandardMaterial3D.new()
		spark_mat.albedo_color = Color(1.0, 0.82, 0.35)
		spark_mat.emission_enabled = true
		spark_mat.emission = Color(1.0, 0.65, 0.2)
		spark_mat.emission_energy_multiplier = 2.4
		sm.material = spark_mat
		sp.mesh = sm
		sp.local_coords = false
		sp.position = pos + normal * 0.07
		_fx_root.add_child(sp)
		sp.emitting = true
		_auto_free_particles(sp, 0.7)


func _auto_free_particles(p: CPUParticles3D, delay: float) -> void:
	var tw := p.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(p.queue_free)


# ====================================================================== ГРАНАТЫ И КОКТЕЙЛИ МОЛОТОВА

var _thrown: Array = []


## Бросок гранаты: отскакивает от геометрии, взрывается через fuse секунд.
func throw_grenade(origin: Vector3, vel: Vector3, fuse: float = 2.3) -> void:
	_spawn_thrown("grenade", origin, vel, fuse)


## Бросок коктейля Молотова: разбивается при первом касании и поджигает всё вокруг.
func throw_molotov(origin: Vector3, vel: Vector3) -> void:
	_spawn_thrown("molotov", origin, vel, 0.0)


func _spawn_thrown(kind: String, origin: Vector3, vel: Vector3, fuse: float) -> void:
	# В мире летит та же воксельная модель, что и в руке (ItemVoxModels), а не примитив.
	var node: Node3D = ItemVoxModels.make_grenade() if kind == "grenade" else ItemVoxModels.make_molotov()
	node.name = "Thrown_" + kind
	add_child(node)
	node.position = origin
	node.rotation = Vector3(randf_range(-0.5, 0.5), randf_range(0.0, TAU), randf_range(-0.5, 0.5))
	_thrown.append({
		"kind": kind, "node": node, "pos": origin, "vel": vel, "fuse": fuse, "age": 0.0,
		"spin": Vector3(randf_range(-8.0, 8.0), randf_range(-6.0, 6.0), randf_range(-8.0, 8.0)),
	})


func clear_thrown() -> void:
	for rec in _thrown:
		var n = rec.get("node")
		if is_instance_valid(n):
			n.queue_free()
	_thrown.clear()


func _update_thrown(delta: float) -> void:
	if _thrown.is_empty():
		return
	var space: PhysicsDirectSpaceState3D = null
	if is_inside_tree() and get_world_3d() != null:
		space = get_world_3d().direct_space_state
	for i in range(_thrown.size() - 1, -1, -1):
		var rec: Dictionary = _thrown[i]
		var node: Node3D = rec["node"] as Node3D
		if node == null or not is_instance_valid(node):
			_thrown.remove_at(i)
			continue
		rec["age"] = float(rec["age"]) + delta
		var kind := str(rec["kind"])
		var vel: Vector3 = rec["vel"]
		var pos: Vector3 = rec["pos"]
		vel.y -= 16.0 * delta
		var next: Vector3 = pos + vel * delta
		var hit_n := Vector3.ZERO
		var hit_ok := false
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(pos, next, 1 | 2)
			q.collide_with_areas = false
			q.collide_with_bodies = true
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				hit_ok = true
				hit_n = hit.get("normal", Vector3.UP)
				next = (hit.get("position", next) as Vector3) + hit_n * 0.06
		rec["pos"] = next
		node.position = next
		node.rotate_x(float((rec["spin"] as Vector3).x) * delta)
		node.rotate_z(float((rec["spin"] as Vector3).z) * delta)
		if hit_ok:
			if kind == "molotov":
				_break_molotov(next, hit_n)
				node.queue_free()
				_thrown.remove_at(i)
				continue
			var vn := vel.dot(hit_n)
			if vn < 0.0:
				vel -= hit_n * vn * 1.35
			vel *= 0.42
			if vel.length() > 1.2:
				Sfx.play("debris", -12.0, 1.1, 0.15, 0.06)
		rec["vel"] = vel
		if kind == "grenade":
			rec["fuse"] = float(rec["fuse"]) - delta
			if float(rec["fuse"]) <= 0.0:
				node.queue_free()
				_thrown.remove_at(i)
				var r_gr: float = 4.0 * legend_grenade_mult
				_explode_at(next, r_gr, 8.0, "c4")
				if legend_grenade_fire:
					_ignite_after_explosion(next, r_gr)
		elif float(rec["age"]) > 4.0:
			_break_molotov(next, Vector3.UP)
			node.queue_free()
			_thrown.remove_at(i)


## Разбитие бутылки: небольшой хлопок, звук стекла и поджог горючих вокселей вокруг.
func _break_molotov(pos: Vector3, normal: Vector3) -> void:
	Sfx.play("glass", -2.0, 1.05, 0.08, 0.05)
	Events.impact_fx.emit(pos, normal if normal.length() > 0.1 else Vector3.UP, "laser", Color(1.0, 0.6, 0.25), false)
	Events.explosion_visual.emit(pos, 1.25)
	for fw in _fire_worlds():
		var vw: VoxelWorld = fw
		if vw.cells.is_empty():
			continue
		vw.ignite_rays(pos + Vector3.UP * 0.35, 3.6 * legend_molotov_mult, 130)
		# Дополнительный поджог чуть выше — чтобы огонь цеплял стены и мебель, а не только пол.
		vw.ignite_rays(pos + Vector3.UP * 1.1, 2.6 * legend_molotov_mult, 70)


## Легендарные скины взрывчатки: после взрыва поджигает горючее вокруг (C-4 «Антиматерия», РПГ «Солнечный удар», граната «Святая граната»).
func _ignite_after_explosion(pos: Vector3, radius: float) -> void:
	for fw in _fire_worlds():
		var vw: VoxelWorld = fw
		if vw.cells.is_empty():
			continue
		vw.ignite_rays(pos + Vector3.UP * 0.4, radius * 0.9 + 1.0, 90)
		vw.ignite_rays(pos + Vector3.UP * 1.2, radius * 0.6 + 0.8, 55)


func _explode_at(pos: Vector3, radius: float, power: float, tool: String) -> void:
	if voxel == null:
		return
	var pprof := OS.get_environment("SB_EXPLODE_PROFILE") != ""
	var t0 := Time.get_ticks_usec()
	var any_cells := false
	for world in _fire_worlds():
		var vw: VoxelWorld = world
		if vw.cells.is_empty():
			continue
		any_cells = true
		# Воксельные миры взрываем без их собственного опроса ригидных тел: ниже он выполняется один раз.
		vw.explode(pos, radius, power, tool, false)
	var t1 := Time.get_ticks_usec()
	# Мебель и воксельные осколки в радиусе получают ровно ту же воронку, что и стены (radius*0.7),
	# и ровно один раз на взрыв (раньше они бились дважды — из VoxelWorld.explode и отсюда).
	voxel.explode_bodies(pos, radius, power, tool)
	var t2 := Time.get_ticks_usec()
	if pprof:
		print("EXPLODE_AT tool=%s r=%.2f worlds=%.1fms bodies=%.1fms total=%.1fms" % [tool, radius, float(t1 - t0) / 1000.0, float(t2 - t1) / 1000.0, float(t2 - t0) / 1000.0])
	if not any_cells:
		# Ни один воксельный мир не был взорван (например, после крушения самолёта) — визуал и тряска те же.
		Events.explosion_visual.emit(pos, radius)
		Events.camera_shake.emit(clampf(radius * 0.22, 0.3, 0.95))


## Учёт физических обломков мебели (PropDebris) в общем списке временных тел: чистятся по TTL/высоте.
func track_fx_body(rb: RigidBody3D, life: float = 12.0) -> void:
	if rb == null or not is_instance_valid(rb):
		return
	while _debris.size() >= MAX_DEBRIS_BODIES:
		var old0: Dictionary = _debris.pop_front()
		var orb0 = old0.get("rb")
		if is_instance_valid(orb0):
			orb0.queue_free()
	_debris.append({"rb": rb, "life": life})





func _on_explosion_requested(pos: Vector3, radius: float, power: float, _tool: String) -> void:
	if voxel == null or _explosion_guard > 6:
		return
	_explosion_guard += 1
	_explode_at(pos, radius, power, "explosion")
	get_tree().create_timer(0.1).timeout.connect(func() -> void: _explosion_guard = maxi(0, _explosion_guard - 1))


func _on_explosion_visual(pos: Vector3, radius: float) -> void:
	if _fx_root == null:
		return
	Sfx.play("explosion", 0.0, 1.0, 0.04, 0.08)
	# вспышка света
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.56, 0.22)
	light.light_energy = 11.0
	light.omni_range = maxf(10.0, radius * 4.2)
	light.omni_attenuation = 1.2
	light.position = pos + Vector3(0, 0.8, 0)
	add_child(light)
	var lt := light.create_tween()
	lt.tween_property(light, "light_energy", 0.0, 0.5)
	lt.tween_callback(light.queue_free)
	# огненный шар
	var flash := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 12
	sm.rings = 6
	flash.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.6, 0.24, 0.42)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.45, 0.12)
	fm.emission_energy_multiplier = 1.6
	flash.material_override = fm
	flash.position = pos
	flash.scale = Vector3.ONE * 0.25
	add_child(flash)
	var ft := flash.create_tween()
	ft.set_parallel(true)
	ft.tween_property(flash, "scale", Vector3.ONE * radius * 0.58, 0.34)
	ft.tween_property(fm, "albedo_color", Color(1.0, 0.3, 0.08, 0.0), 0.28)
	ft.chain().tween_callback(flash.queue_free)
	# частицы: огонь, дым, искры
	_fire_particles(pos, radius)
	if _dfx != null:
		_dfx.explosion(pos, radius)
	# обломки
	_on_debris_burst(pos, [Color(0.2, 0.2, 0.22), Color(0.85, 0.35, 0.15), Color(0.95, 0.75, 0.3), Color(0.45, 0.45, 0.48)], 14, 7.5)
	_damage_player_from_explosion(pos, radius)


var _soft_dot_tex: ImageTexture


## Мягкое круглое пятно для частиц (огонь, дым, искры): вместо плоских светящихся шаров.
func _soft_dot_texture() -> ImageTexture:
	if _soft_dot_tex != null:
		return _soft_dot_tex
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var dx := (float(x) + 0.5) / float(n) * 2.0 - 1.0
			var dy := (float(y) + 0.5) / float(n) * 2.0 - 1.0
			var r := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - r, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_soft_dot_tex = ImageTexture.create_from_image(img)
	return _soft_dot_tex


func _particle_material(color: Color, emission: float = 0.0, additive: bool = true, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.albedo_texture = _soft_dot_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.disable_receive_shadows = true
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


func _particle_fade(peak: float = 1.0) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 0.65, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, peak), Color(1, 1, 1, peak * 0.55), Color(1, 1, 1, 0.0)])
	return g


func _fire_particles(pos: Vector3, radius: float) -> void:
	# Количество частиц зависит от пресета графики:
	# НИЗКИЕ — только небольшой огненный шар (без дыма и искр), СРЕДНИЕ — обычный набор,
	# ВЫСОКИЕ/УЛЬТРА — больше огня, дыма и искр (+30% / +60%).
	var pm: float = Gfx.particle_mult()
	var rich: bool = pm >= 0.9
	# огонь
	var fire := CPUParticles3D.new()
	fire.amount = clampi(int(round(40.0 * pm)), 8, 72)
	fire.lifetime = 0.62
	fire.one_shot = true
	fire.explosiveness = 0.94
	fire.randomness = 0.6
	fire.direction = Vector3.UP
	fire.spread = 180.0
	fire.initial_velocity_min = 3.0
	fire.initial_velocity_max = 9.0 + radius * 0.7
	fire.gravity = Vector3(0, -3.0, 0)
	fire.damping_min = 2.0
	fire.damping_max = 4.0
	fire.scale_amount_min = 0.5
	fire.scale_amount_max = 1.7
	var fm := QuadMesh.new()
	fm.size = Vector2(0.46, 0.46) if rich else Vector2(0.34, 0.34)
	fm.material = _particle_material(Color(1.0, 0.52, 0.16), 1.4)
	fire.mesh = fm
	fire.color_ramp = _particle_fade(0.95)
	fire.local_coords = false
	fire.position = pos + Vector3(0, 0.3, 0)
	_fx_root.add_child(fire)
	fire.emitting = true
	_auto_free_particles(fire, 1.4)
	if rich:
		# дым (полупрозрачные округлые клубы)
		var smoke := CPUParticles3D.new()
		smoke.amount = clampi(int(round(16.0 * pm)), 8, 28)
		smoke.lifetime = 1.25
		smoke.one_shot = true
		smoke.explosiveness = 0.9
		smoke.randomness = 0.6
		smoke.direction = Vector3.UP
		smoke.spread = 90.0
		smoke.initial_velocity_min = 1.3
		smoke.initial_velocity_max = 4.2
		smoke.gravity = Vector3(0, 1.1, 0)
		smoke.damping_min = 1.2
		smoke.damping_max = 2.0
		smoke.scale_amount_min = 0.7
		smoke.scale_amount_max = 1.7
		var sm_mat := _particle_material(Color(0.24, 0.25, 0.3), 0.0, false, 0.72)
		var sm := QuadMesh.new()
		sm.size = Vector2(0.8, 0.8)
		sm.material = sm_mat
		smoke.mesh = sm
		smoke.color_ramp = _particle_fade(0.62)
		smoke.local_coords = false
		smoke.position = pos + Vector3(0, 0.7, 0)
		_fx_root.add_child(smoke)
		smoke.emitting = true
		_auto_free_particles(smoke, 2.6)
		# искры
		var sparks := CPUParticles3D.new()
		sparks.amount = clampi(int(round(28.0 * pm)), 12, 48)
		sparks.lifetime = 0.55
		sparks.one_shot = true
		sparks.explosiveness = 0.97
		sparks.randomness = 0.8
		sparks.direction = Vector3.UP
		sparks.spread = 180.0
		sparks.initial_velocity_min = 6.0
		sparks.initial_velocity_max = 15.0
		sparks.gravity = Vector3(0, -14.0, 0)
		var km := QuadMesh.new()
		km.size = Vector2(0.1, 0.1)
		km.material = _particle_material(Color(1.0, 0.82, 0.35), 2.0)
		sparks.mesh = km
		sparks.color_ramp = _particle_fade(1.0)
		sparks.local_coords = false
		sparks.position = pos + Vector3(0, 0.4, 0)
		_fx_root.add_child(sparks)
		sparks.emitting = true
		_auto_free_particles(sparks, 1.1)


# ====================================================================== ХЕЛПЕРЫ КАРТ

func _fine_x(wx: float) -> int:
	return floori((wx - grid_pos.x) / VoxelMaterials.CELL)


func _fine_z(wz: float) -> int:
	return floori((wz - grid_pos.z) / VoxelMaterials.CELL)


func _fine_world_x(cx: int) -> float:
	return grid_pos.x + (float(cx) + 0.5) * VoxelMaterials.CELL


func _fine_world_z(cz: int) -> float:
	return grid_pos.z + (float(cz) + 0.5) * VoxelMaterials.CELL


func _noise2(a: int, b: int, s: int) -> float:
	var n := ((a * 374761393) ^ (b * 668265263) ^ (s * 144665)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


func _is_perimeter(x: int, z: int, w: int, d: int) -> bool:
	return x == 0 or z == 0 or x == w - 1 or z == d - 1


func _is_corner(x: int, z: int, w: int, d: int) -> bool:
	return (x == 0 or x == w - 1) and (z == 0 or z == d - 1)


func _build_shell(w: int, d: int, roof_base: int, ext_mat: int, corner_mat: int, floor_ys: Array, floor_mats: Array) -> void:
	for y in range(0, roof_base):
		for x in range(0, w):
			voxel.set_cell(Vector3i(x, y, 0), ext_mat)
			voxel.set_cell(Vector3i(x, y, d - 1), ext_mat)
		for z in range(0, d):
			voxel.set_cell(Vector3i(0, y, z), ext_mat)
			voxel.set_cell(Vector3i(w - 1, y, z), ext_mat)
	for i in floor_ys.size():
		var fy: int = int(floor_ys[i])
		voxel.fill_box(Vector3i(0, fy, 0), Vector3i(w - 1, fy, d - 1), int(floor_mats[i]))
	# Восстанавливаем внешние стены на уровне перекрытий и угловые акценты.
	for fy in floor_ys:
		for x in range(0, w):
			voxel.set_cell(Vector3i(x, int(fy), 0), ext_mat)
			voxel.set_cell(Vector3i(x, int(fy), d - 1), ext_mat)
		for z in range(0, d):
			voxel.set_cell(Vector3i(0, int(fy), z), ext_mat)
			voxel.set_cell(Vector3i(w - 1, int(fy), z), ext_mat)
	if corner_mat > 0:
		for x in [0, w - 1]:
			for z in [0, d - 1]:
				for y in range(0, roof_base):
					voxel.set_cell(Vector3i(x, y, z), corner_mat)


func _add_plinth(w: int, d: int, mat: int) -> void:
	# Цоколь по периметру первого этажа (нижний проектный блок 0.5 м).
	for x in range(0, w):
		voxel.set_cell(Vector3i(x, 0, 0), mat)
		voxel.set_cell(Vector3i(x, 0, d - 1), mat)
	for z in range(0, d):
		voxel.set_cell(Vector3i(0, 0, z), mat)
		voxel.set_cell(Vector3i(w - 1, 0, z), mat)


func _stairs_fill(x0: int, x1: int, z0: int, base_cell_y: int, mat: int) -> void:
	for i in 6:
		for x in range(x0, x1 + 1):
			for y in range(base_cell_y, base_cell_y + i + 1):
				voxel.set_cell(Vector3i(x, y, z0 + i), mat)


func _carve_stair_hole(x0: int, x1: int, z0: int, floor_y: int) -> void:
	# Проём над лестницей шире самой лестницы на клетку с каждой стороны и на клетку назад:
	# так капсула игрока не задевает край перекрытия при подъёме.
	# Шестая (верхняя) ступень остаётся частью настила следующего этажа.
	voxel.carve_box(Vector3i(x0 - 1, floor_y, z0 - 1), Vector3i(x1 + 1, floor_y, z0 + 4), 0)


func _add_door(w: int, d: int, door_x: int, accent: int, width_blocks: int = 2) -> void:
	voxel.carve_box(Vector3i(door_x, 1, d - 1), Vector3i(door_x + width_blocks - 1, 4, d - 1), 0)
	for x in [door_x - 1, door_x + width_blocks]:
		for y in range(0, 6):
			voxel.set_cell(Vector3i(x, y, d), accent)
	for x in range(door_x - 1, door_x + width_blocks + 1):
		voxel.set_cell(Vector3i(x, 5, d), accent)
	# Тёплый фонарь под перекладиной над входом (только визуал: плафон, колпачок и OmniLight).
	var lx := grid_pos.x + (float(door_x) + float(width_blocks) * 0.5) * 0.5
	var ly := grid_pos.y + 2.36
	var lz := grid_pos.z + float(d) * 0.5 + 0.3
	_add_porch_lantern(lx, ly, lz)


## Уличный фонарь над дверью: тёплый светящийся плафон (ловит Bloom), тёмный колпачок и тёплый OmniLight.
## Без коллизий и без влияния на разрушение — чистый визуал.
func _add_porch_lantern(wx: float, wy: float, wz: float) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(1.0, 0.84, 0.56)
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.68, 0.34)
	glass.emission_energy_multiplier = 2.6
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lamp := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.17, 0.22, 0.17)
	lamp.mesh = bm
	lamp.material_override = glass
	lamp.position = Vector3(wx, wy, wz)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamp)
	var cap := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.24, 0.05, 0.24)
	cap.mesh = cm
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.11, 0.12, 0.15)
	cap_mat.roughness = 0.5
	cap_mat.metallic = 0.5
	cap.material_override = cap_mat
	cap.position = Vector3(wx, wy + 0.135, wz)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cap)
	var l := OmniLight3D.new()
	l.position = Vector3(wx, wy - 0.06, wz)
	l.light_color = Color(1.0, 0.68, 0.38)
	l.light_energy = 1.6
	l.omni_range = 6.2
	l.omni_attenuation = 1.25
	l.shadow_enabled = false
	add_child(l)


func _window_row_z(z_plane: int, starts: Array, y0: int) -> void:
	for st in starts:
		for dx in range(0, 2):
			for y in range(y0, y0 + 3):
				voxel.set_cell(Vector3i(int(st) + dx, y, z_plane), VoxelMaterials.Mat.GLASS)


func _sill_row_z(z_out: int, starts: Array, y: int, mat: int) -> void:
	for st in starts:
		for dx in range(0, 2):
			voxel.set_cell(Vector3i(int(st) + dx, y, z_out), mat)


func _window_row_x(x_plane: int, starts: Array, y0: int) -> void:
	for st in starts:
		for dz in range(0, 2):
			for y in range(y0, y0 + 3):
				voxel.set_cell(Vector3i(x_plane, y, int(st) + dz), VoxelMaterials.Mat.GLASS)


func _sill_row_x(x_out: int, starts: Array, y: int, mat: int) -> void:
	for st in starts:
		for dz in range(0, 2):
			voxel.set_cell(Vector3i(x_out, y, int(st) + dz), mat)


func _build_gable_roof(w: int, d: int, roof_base: int, roof_mat: int, _gable_mat: int, chimney_x: int, chimney_z: int) -> void:
	# Двускатная крыша ступенями из блоков ROOF (свес по 1 блоку слева и справа).
	# Фронтонные стены над крышей (щипцы) не строим: раньше они торчали над скатами
	# пустыми «ушами» у домов и усадьбы и мешали обзору — оставляем чистую крышу.
	var layers := d / 2
	for k in layers:
		var y := roof_base + k
		for x in range(-1, w + 1):
			for z in range(k, d - k):
				voxel.set_cell(Vector3i(x, y, z), roof_mat)
	# труба
	var cap_y := roof_base + layers + 2
	for y in range(roof_base, cap_y + 1):
		for dx in range(0, 2):
			for dz in range(0, 2):
				voxel.set_cell(Vector3i(chimney_x + dx, y, chimney_z + dz), VoxelMaterials.Mat.BRICK_DARK)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			voxel.set_cell(Vector3i(chimney_x + dx, cap_y, chimney_z + dz), VoxelMaterials.Mat.BRICK_DARK)


func _add_raised_step(wx: float, wz: float, sx: float, sz: float, height: float, mat_id: int, tint: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sx, height, sz)
	mi.mesh = bm
	mi.material_override = _tile_mat(mat_id, tint, maxf(1.0, sx), maxf(1.0, sz))
	mi.position = Vector3(wx, height * 0.5, wz)
	add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(sx, height, sz)
	cs.shape = bs
	cs.position = Vector3(wx, height * 0.5, wz)
	body.add_child(cs)
	add_child(body)


func _prop_height(prop: DestructibleProp) -> float:
	# Высота предмета = высота его воксельной модели (коллайдер собирается из нескольких боксов).
	return prop.body_size.y


func _place_prop(prop: DestructibleProp, wx: float, floor_top: float, wz: float, yaw: float = 0.0) -> DestructibleProp:
	prop.position = Vector3(wx, floor_top + _prop_height(prop) * 0.5 + 0.012, wz)
	prop.rotation.y = yaw
	add_child(prop)
	return prop


## Сброс ручного времени суток и погоды песочницы к исходному виду карты.
func reset_sandbox_env() -> void:
	_sandbox_env_custom = false
	_sandbox_weather_custom = false
	_sandbox_time_hour = -1.0
	_sandbox_rain = false
	_sandbox_fog_mult = 1.0
	if _rain_mm != null:
		_rain_mm.multimesh.visible_instance_count = _rain_mm.multimesh.instance_count
	if _gfx_level >= 0:
		apply_graphics(_gfx_level)
	else:
		_apply_sandbox_env()


## Спавн предмета в песочнице (мастерская Строителя): kind — barrel / crate / table / chair / sofa / tv / lamp.
func spawn_sandbox_prop(kind: String, wx: float, floor_y: float, wz: float, yaw: float = 0.0) -> DestructibleProp:
	var p: DestructibleProp = null
	match kind:
		"barrel": p = DestructibleProp.make_barrel()
		"crate": p = DestructibleProp.make_crate(0.78, randi() % 1000)
		"table": p = DestructibleProp.make_table()
		"chair": p = DestructibleProp.make_chair()
		"sofa": p = DestructibleProp.make_sofa()
		"tv": p = DestructibleProp.make_tv()
		"lamp": p = DestructibleProp.make_lamp()
	if p == null:
		return null
	_place_prop(p, wx, floor_y, wz, yaw)
	return p


## Бусты временно отключены в игре (лужи, лёд, батуты, спринт-плиты не расставляются).
## Код, модели и константы бустов сохранены: чтобы вернуть их, поставьте true
## или запустите с переменной окружения SB_BOOSTS=1.
const BOOSTS_DEFAULT_ENABLED := false


static func boosts_enabled() -> bool:
	var env := OS.get_environment("SB_BOOSTS")
	if env == "1":
		return true
	if env == "0":
		return false
	if BOOSTS_DEFAULT_ENABLED:
		return true
	# Dev-автотесты, которые специально проверяют бусты, включают их сами.
	var at := OS.get_environment("SB_AUTOTEST")
	return at == "mechanics" or at == "boostmap" or at == "gfx"


func _place_boost(kind: String, pos: Vector3) -> BoostZone:
	if not boosts_enabled():
		return null
	var z := BoostZone.create(kind, pos)
	add_child(z)
	# Под наземными бустами земля остаётся ровной (лужи, трамплины, плиты не тонут в неровностях).
	if pos.y < 0.4:
		_terrain_mark_flat(pos.x, pos.z, 2.4, 2.4, 0.0)
	return z


func _place_boost_layout(layout: Array) -> void:
	if not boosts_enabled():
		return
	for rec in layout:
		_place_boost(str(rec[0]), rec[1])


## Виды бустов, реально расставленных на карте (для фильтра заданий донатеров).
func get_boost_kinds() -> Array:
	var kinds: Array = []
	for ch in get_children():
		if ch is BoostZone:
			var k: String = str((ch as BoostZone).kind)
			if not kinds.has(k):
				kinds.append(k)
	return kinds


func get_boost_count() -> int:
	var n := 0
	for ch in get_children():
		if ch is BoostZone:
			n += 1
	return n


func _add_room_light(wx: float, wy: float, wz: float, energy: float = 0.8, rng: float = 6.5, color: Color = Color(1.0, 0.74, 0.46)) -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(wx, wy, wz)
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.0
	l.shadow_enabled = false
	add_child(l)


# ====================================================================== ДВОР

func _fence_put(c: Vector3i) -> void:
	if not voxel.has_cell_fine(c):
		voxel.set_cell_fine(c, VoxelMaterials.Mat.FENCE)


## Тонкий штакетник из мелких вокселей: столбы 0.25 м через 3 м, штакетины 0.125 м,
## две перекладины. Всё разрушается кувалдой/дрелью и держится на блоках опоры.
func _fence_line_x(xa: int, xb: int, z: int) -> void:
	if xa > xb:
		return
	var posts := {}
	var p := xa
	while p <= xb - 1:
		posts[p] = true
		p += 24
	posts[xb - 1] = true
	for x in range(xa, xb + 1):
		if posts.has(x) or posts.has(x - 1):
			continue
		_fence_put(Vector3i(x, 3, z))
		_fence_put(Vector3i(x, 8, z))
		if (x - xa) % 2 == 0:
			for y in range(0, 12):
				_fence_put(Vector3i(x, y, z))
	for p_key in posts.keys():
		var px: int = p_key
		for dx in range(0, 2):
			for dz in range(0, 2):
				for y in range(0, 17):
					_fence_put(Vector3i(px + dx, y, z + dz))


func _fence_line_z(za: int, zb: int, x: int) -> void:
	if za > zb:
		return
	var posts := {}
	var p := za
	while p <= zb - 1:
		posts[p] = true
		p += 24
	posts[zb - 1] = true
	for z in range(za, zb + 1):
		if posts.has(z) or posts.has(z - 1):
			continue
		_fence_put(Vector3i(x, 3, z))
		_fence_put(Vector3i(x, 8, z))
		if (z - za) % 2 == 0:
			for y in range(0, 12):
				_fence_put(Vector3i(x, y, z))
	for p_key in posts.keys():
		var pz: int = p_key
		for dx in range(0, 2):
			for dz in range(0, 2):
				for y in range(0, 17):
					_fence_put(Vector3i(x + dx, y, pz + dz))


func _build_fence(x_min_w: float, x_max_w: float, z_min_w: float, z_max_w: float) -> void:
	var x0 := _fine_x(x_min_w)
	var x1 := _fine_x(x_max_w)
	var z0 := _fine_z(z_min_w)
	var z1 := _fine_z(z_max_w)
	# Ворота: проём 2 метра по центру переднего забора.
	var gap_start := -1
	var gap_end := -1
	for x in range(x0, x1 + 1):
		if absf(_fine_world_x(x)) < 1.0:
			if gap_start < 0:
				gap_start = x
			gap_end = x
	if gap_start >= 0:
		_fence_line_x(x0, gap_start - 1, z1)
		_fence_line_x(gap_end + 1, x1, z1)
	else:
		_fence_line_x(x0, x1, z1)
	_fence_line_x(x0, x1, z0)
	_fence_line_z(z0, z1, x0)
	_fence_line_z(z0, z1, x1)


func _fill_disc(cx: int, cy: int, cz: int, rx: float, rz: float, mat: int) -> void:
	var ri := ceili(maxf(rx, rz))
	for dx in range(-ri, ri + 1):
		for dz in range(-ri, ri + 1):
			var q := float(dx * dx) / (rx * rx) + float(dz * dz) / (rz * rz)
			if q <= 1.0:
				var c := Vector3i(cx + dx, cy, cz + dz)
				if not voxel.has_cell_fine(c):
					voxel.set_cell_fine(c, mat)


func _add_leaf_blob(cx: int, cy: int, cz: int, radius: float, seed: int, min_y: int = 1) -> void:
	# Выпуклый эллипсоид из мелких вокселей: без случайных «островков»,
	# чтобы после обрушения не появлялись сотни одиночных кубиков.
	var leaves: int = VoxelMaterials.Mat.LEAVES
	var rr := radius * (0.94 + 0.1 * _noise2(seed, int(radius * 10.0), 7))
	var ri := ceili(rr * 1.18)
	for dy in range(-ri, ri + 1):
		var yy := cy + dy
		if yy < min_y:
			continue
		for dx in range(-ri, ri + 1):
			for dz in range(-ri, ri + 1):
				var ddx := float(dx)
				var ddy := float(dy) * 1.12
				var ddz := float(dz)
				if ddx * ddx + ddy * ddy + ddz * ddz <= rr * rr:
					var c := Vector3i(cx + dx, yy, cz + dz)
					if not voxel.has_cell_fine(c):
						voxel.set_cell_fine(c, leaves)


func _add_tree(wx: float, wz: float, trunk_blocks: int, seed: int, canopy_r: float = 2.65) -> void:
	# Дерево из мелких вокселей: округлый ствол с корнями, ветви и несколько шапок листвы.
	var cxs := _fine_x(wx)
	var czs := _fine_z(wz)
	var scale := canopy_r / 2.65
	var trunk_h := trunk_blocks * 4 + 4
	var bark: int = VoxelMaterials.Mat.BARK
	# корни
	for y in range(0, 3):
		var rr := 3.8 - float(y) * 0.75 + (_noise2(cxs + y, czs, seed + 41) - 0.5) * 0.5
		_fill_disc(cxs, y, czs, rr, rr * 0.86, bark)
	# ствол с лёгким сужением
	for y in range(0, trunk_h + 1):
		var t := float(y) / float(trunk_h)
		var rr2 := lerpf(2.5, 1.45, t) + (_noise2(cxs + y * 3, czs - y, seed + 5) - 0.5) * 0.35
		_fill_disc(cxs, y, czs, rr2, rr2, bark)
	# ветви
	for b in 4:
		var ang := float(seed) * 0.9 + float(b) * TAU / 4.0 + _noise2(seed, b, 3) * 0.5
		var start_y := int(float(trunk_h) * (0.52 + 0.3 * _noise2(seed + b, 5, 9)))
		var dxb := cos(ang)
		var dzb := sin(ang)
		var length := 7 + int(_noise2(seed + b, 7, 2) * 3.0)
		for s in range(0, length + 1):
			var fy := start_y + int(float(s) * 0.62)
			var fx := cxs + int(round(dxb * float(s) * 0.85))
			var fz := czs + int(round(dzb * float(s) * 0.85))
			_fill_disc(fx, fy, fz, 1.05, 1.05, bark)
	# листва: центральная шапка + боковые + верхняя
	var r_canopy := 7.3 * scale
	_add_leaf_blob(cxs, trunk_h + 4, czs, r_canopy, seed)
	for b in 4:
		var ang2 := float(seed) * 0.7 + float(b) * TAU / 4.0 + _noise2(b, seed, 5) * 0.6
		var off := r_canopy * (0.66 + 0.12 * _noise2(seed, b, 8))
		var bx := cxs + int(round(cos(ang2) * off))
		var bz := czs + int(round(sin(ang2) * off))
		var by := trunk_h + 2 + b + int(_noise2(seed + b, b, 11) * 2.0)
		_add_leaf_blob(bx, by, bz, r_canopy * (0.72 + 0.1 * _noise2(b, seed + 1, 6)), seed + b + 1)
	_add_leaf_blob(cxs + int(round((_noise2(seed, 1, 2) - 0.5) * 2.0)), trunk_h + 8, czs + int(round((_noise2(seed, 2, 2) - 0.5) * 2.0)), r_canopy * 0.7, seed + 9)


func _add_bush(wx: float, wz: float, seed: int, br: float = 1.3) -> void:
	var cxs := _fine_x(wx)
	var czs := _fine_z(wz)
	var scale := br / 1.25
	var r := 4.7 * scale
	_add_leaf_blob(cxs, int(r * 0.82), czs, r, seed, 0)
	_add_leaf_blob(cxs - int(r * 0.72), int(r * 0.62), czs + int(r * 0.25), r * 0.72, seed + 1, 0)
	_add_leaf_blob(cxs + int(r * 0.68), int(r * 0.7), czs - int(r * 0.22), r * 0.78, seed + 2, 0)
	_add_leaf_blob(cxs + int(r * 0.1), int(r * 0.8), czs + int(r * 0.68), r * 0.66, seed + 3, 0)


func _rect_contains(r: Rect2, x: float, z: float) -> bool:
	return x >= r.position.x and x <= r.end.x and z >= r.position.y and z <= r.end.y


## Заявка на траву и цветы: сама расстановка выполняется после постройки рельефа, чтобы кустики
## и цветы стояли на поверхности воксельной земли (с учётом неровностей).
func _add_grass_and_flowers(seed: int, xmin: float, xmax: float, zmin: float, zmax: float, forbidden: Array) -> void:
	_grass_requests.append([seed, xmin, xmax, zmin, zmax, forbidden])


func _spawn_grass_and_flowers(seed: int, xmin: float, xmax: float, zmin: float, zmax: float, forbidden: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed

	# Трава: тонкие сужающиеся травинки (конусы), а не кубики.
	var grass_mat := StandardMaterial3D.new()
	grass_mat.albedo_color = Color.WHITE
	grass_mat.vertex_color_use_as_albedo = true
	grass_mat.vertex_color_is_srgb = true
	grass_mat.roughness = 0.8
	grass_mat.metallic_specular = 0.2
	grass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0016
	blade.bottom_radius = 0.012
	blade.height = 1.0
	blade.radial_segments = 5
	blade.rings = 0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade
	var want := 720
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var tries := 0
	while transforms.size() < want and tries < want * 14:
		tries += 1
		var x := rng.randf_range(xmin + 0.4, xmax - 0.4)
		var z := rng.randf_range(zmin + 0.4, zmax - 0.4)
		var bad := false
		for r in forbidden:
			if _rect_contains(r, x, z):
				bad = true
				break
		if bad:
			continue
		var h := rng.randf_range(0.07, 0.22)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3)))
		basis = basis.scaled(Vector3(rng.randf_range(0.8, 1.25), h, rng.randf_range(0.8, 1.25)))
		transforms.append(Transform3D(basis, Vector3(x, _terrain_surface_y(x, z) + h * 0.5, z)))
		var g := rng.randf_range(0.0, 1.0)
		var col := Color(0.2, 0.3, 0.24).lerp(Color(0.33, 0.43, 0.31), g)
		if rng.randf() < 0.12:
			col = col.lerp(Color(0.4, 0.39, 0.3), 0.45)
		colors.append(col)
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassTufts"
	mmi.multimesh = mm
	mmi.material_override = grass_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

	# Цветы: тонкий стебель + округлое соцветие (сфера).
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color.WHITE
	fmat.vertex_color_use_as_albedo = true
	fmat.vertex_color_is_srgb = true
	fmat.roughness = 0.78
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.0045
	stem_mesh.bottom_radius = 0.007
	stem_mesh.height = 1.0
	stem_mesh.radial_segments = 5
	stem_mesh.rings = 0
	var bloom_mesh := SphereMesh.new()
	bloom_mesh.radius = 0.045
	bloom_mesh.height = 0.09
	bloom_mesh.radial_segments = 8
	bloom_mesh.rings = 4
	var stem_mm := MultiMesh.new()
	stem_mm.transform_format = MultiMesh.TRANSFORM_3D
	stem_mm.use_colors = true
	stem_mm.mesh = stem_mesh
	var bloom_mm := MultiMesh.new()
	bloom_mm.transform_format = MultiMesh.TRANSFORM_3D
	bloom_mm.use_colors = true
	bloom_mm.mesh = bloom_mesh
	var fcols := [Color(0.72, 0.43, 0.5), Color(0.78, 0.72, 0.52), Color(0.8, 0.81, 0.79), Color(0.58, 0.5, 0.72), Color(0.76, 0.52, 0.38)]
	var stem_t: Array[Transform3D] = []
	var stem_c: Array[Color] = []
	var bloom_t: Array[Transform3D] = []
	var bloom_c: Array[Color] = []
	tries = 0
	var clusters := 0
	while clusters < 34 and tries < 1400:
		tries += 1
		var x := rng.randf_range(xmin + 0.6, xmax - 0.6)
		var z := rng.randf_range(zmin + 0.6, zmax - 0.6)
		var bad := false
		for r in forbidden:
			if _rect_contains(r, x, z):
				bad = true
				break
		if bad:
			continue
		clusters += 1
		var col: Color = fcols[rng.randi() % fcols.size()]
		for j in rng.randi_range(2, 4):
			var ox := rng.randf_range(-0.14, 0.14)
			var oz := rng.randf_range(-0.14, 0.14)
			var h := rng.randf_range(0.2, 0.4)
			var tilt := Vector3(rng.randf_range(-0.18, 0.18), 0.0, rng.randf_range(-0.18, 0.18))
			var sb := Basis.from_euler(tilt).scaled(Vector3(1.0, h, 1.0))
			var gy := _terrain_surface_y(x + ox, z + oz)
			stem_t.append(Transform3D(sb, Vector3(x + ox, gy + h * 0.5, z + oz)))
			stem_c.append(Color(0.15, 0.25, 0.19).lerp(Color(0.24, 0.34, 0.25), rng.randf()))
			var bs := rng.randf_range(0.8, 1.3)
			var bb := Basis.from_euler(tilt).scaled(Vector3(bs, bs * 0.62, bs))
			bloom_t.append(Transform3D(bb, Vector3(x + ox + tilt.z * h, gy + h + 0.01, z + oz - tilt.x * h)))
			bloom_c.append(col.lightened(rng.randf_range(-0.08, 0.08)))
	stem_mm.instance_count = stem_t.size()
	bloom_mm.instance_count = bloom_t.size()
	for i in stem_t.size():
		stem_mm.set_instance_transform(i, stem_t[i])
		stem_mm.set_instance_color(i, stem_c[i])
		bloom_mm.set_instance_transform(i, bloom_t[i])
		bloom_mm.set_instance_color(i, bloom_c[i])
	var smi := MultiMeshInstance3D.new()
	smi.name = "FlowerStems"
	smi.multimesh = stem_mm
	smi.material_override = fmat
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smi)
	var bmi := MultiMeshInstance3D.new()
	bmi.name = "Flowers"
	bmi.multimesh = bloom_mm
	bmi.material_override = fmat
	bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bmi)


# ====================================================================== КАРТА 1: ДВА ЭТАЖА

# ====================================================================== КАРТА ОБУЧЕНИЯ (СЮЖЕТ)

func _marker_bar(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Светящаяся рамка-маркер для шага обучения + подпись над целью.
func _tutorial_marker(id: String, center: Vector3, size: Vector3, text: String, color: Color, axis: String = "z", label_h: float = 0.26) -> void:
	var root := Node3D.new()
	root.name = "Marker_" + id
	add_child(root)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.9)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var th := 0.036
	if axis == "z":
		var z := center.z + size.z * 0.5 + 0.035
		_marker_bar(root, Vector3(size.x + th, th, th), Vector3(center.x, center.y + size.y * 0.5, z), mat)
		_marker_bar(root, Vector3(size.x + th, th, th), Vector3(center.x, center.y - size.y * 0.5, z), mat)
		_marker_bar(root, Vector3(th, size.y + th, th), Vector3(center.x - size.x * 0.5, center.y, z), mat)
		_marker_bar(root, Vector3(th, size.y + th, th), Vector3(center.x + size.x * 0.5, center.y, z), mat)
	elif axis == "x":
		var x := center.x + size.x * 0.5 + 0.035
		_marker_bar(root, Vector3(th, th, size.z + th), Vector3(x, center.y + size.y * 0.5, center.z), mat)
		_marker_bar(root, Vector3(th, th, size.z + th), Vector3(x, center.y - size.y * 0.5, center.z), mat)
		_marker_bar(root, Vector3(th, size.y + th, th), Vector3(x, center.y, center.z - size.z * 0.5), mat)
		_marker_bar(root, Vector3(th, size.y + th, th), Vector3(x, center.y, center.z + size.z * 0.5), mat)
	else:
		var y := center.y
		_marker_bar(root, Vector3(size.x + th, th, th), Vector3(center.x, y, center.z - size.z * 0.5), mat)
		_marker_bar(root, Vector3(size.x + th, th, th), Vector3(center.x, y, center.z + size.z * 0.5), mat)
		_marker_bar(root, Vector3(th, th, size.z + th), Vector3(center.x - size.x * 0.5, y, center.z), mat)
		_marker_bar(root, Vector3(th, th, size.z + th), Vector3(center.x + size.x * 0.5, y, center.z), mat)
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font = load("res://assets/fonts/PressStart2P.ttf")
	lbl.font_size = 20
	lbl.pixel_size = 0.0027
	lbl.outline_size = 11
	lbl.outline_modulate = Color(0.03, 0.03, 0.06, 0.96)
	lbl.modulate = color.lightened(0.3)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = Vector3(center.x, center.y + size.y * 0.5 + label_h, center.z)
	root.add_child(lbl)
	root.visible = false
	tutorial_markers[id] = root


## Маленький одноэтажный домик с тремя комнатами для обучения (без стрима).
## Комнаты: слева — тренировочная (стена для кувалды + балка для дрели),
## по центру — гостиная (вход, стол), справа — кухня (тумба, холодильник, стеллаж).
func _build_map_tutorial() -> void:
	house_w = 16
	house_d = 10
	grid_pos = Vector3(-4.0, 0.0, -2.5)
	voxel.position = grid_pos
	floor_tops = [0.5]
	porch_depth = 2
	spawn_point = Vector3(0.5, 0.06, 7.4)
	spawn_yaw = 0.0
	var W := 16
	var D := 10
	var roof_base := 6
	var wood: int = VoxelMaterials.Mat.WOOD
	var accent: int = VoxelMaterials.Mat.WOOD_DARK
	var concrete: int = VoxelMaterials.Mat.CONCRETE
	voxel.counting_house = true

	_build_shell(W, D, roof_base, VoxelMaterials.Mat.BRICK, VoxelMaterials.Mat.WOOD_DARK, [0], [wood])
	_add_plinth(W, D, VoxelMaterials.Mat.STONE)
	# плитка в центральной комнате и на кухне
	voxel.fill_box(Vector3i(6, 0, 2), Vector3i(9, 0, 8), VoxelMaterials.Mat.TILE)
	voxel.fill_box(Vector3i(11, 0, 6), Vector3i(14, 0, 8), VoxelMaterials.Mat.TILE)

	# перегородки на x=5 (мир -1.5..-1.0) и x=10 (мир 1.0..1.5) с проёмами 1.5 м
	for px in [5, 10]:
		voxel.fill_box(Vector3i(px, 1, 1), Vector3i(px, 5, 8), VoxelMaterials.Mat.PLASTER)
		voxel.carve_box(Vector3i(px, 1, 4), Vector3i(px, 4, 6), 0)

	_add_door(W, D, 8, accent)
	# крыльцо 2×1 блока (1.0×0.5 м) перед входом
	voxel.fill_box(Vector3i(7, 0, D), Vector3i(10, 0, D + porch_depth - 1), concrete)
	_add_raised_step(0.5, 4.15, 2.0, 0.8, 0.23, concrete, Color(0.86, 0.88, 0.92))

	# окна: передняя стена (комнаты A и C), задняя (кухня), боковые
	_window_row_z(D - 1, [2, 12], 2)
	_sill_row_z(D, [2, 12], 1, accent)
	_window_row_z(0, [2, 12], 2)
	_sill_row_z(-1, [2, 12], 1, accent)
	_window_row_x(0, [4], 2)
	_sill_row_x(-1, [4], 1, accent)
	_window_row_x(W - 1, [4], 2)
	_sill_row_x(W, [4], 1, accent)

	_build_gable_roof(W, D, roof_base, VoxelMaterials.Mat.ROOF, VoxelMaterials.Mat.BRICK, 12, 3)

	# --- Цель 1: стена для кувалды (комната слева, у задней стены) ---
	for gx in [1, 2, 3]:
		for gy in [1, 2]:
			var mat: int = VoxelMaterials.Mat.PLASTER if gx == 2 else VoxelMaterials.Mat.BRICK
			voxel.set_cell(Vector3i(gx, gy, 1), mat)
	# --- Цель 2: деревянная балка для дрели (слева у стены) ---
	for gy in [1, 2]:
		voxel.set_cell(Vector3i(1, gy, 6), VoxelMaterials.Mat.WOOD)
	voxel.counting_house = false

	# мебель: гостиная (стол — цель 3), кухня, пара предметов в тренировочной
	_place_prop(DestructibleProp.make_table(1.15, 0.55, DestructibleProp.C_WOOD, DestructibleProp.C_TEAL), 0.0, 0.5, -0.85, 0.0)
	_place_prop(DestructibleProp.make_crate(0.55, 7), -1.95, 0.5, 1.5, 0.2)
	_place_prop(DestructibleProp.make_lamp(), -0.62, 0.5, -1.6, 0.0)
	_place_prop(DestructibleProp.make_counter("counter", DestructibleProp.C_TEAL), 2.5, 0.5, -1.67, 0.0)
	_place_prop(DestructibleProp.make_fridge(), 3.07, 0.5, 0.95, PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(77), 1.72, 0.5, 1.15, -PI * 0.5)

	# свет в комнатах
	_add_room_light(-2.5, 2.72, 0.0, 0.95, 5.6)
	_add_room_light(0.0, 2.72, 0.0, 0.95, 5.6)
	_add_room_light(2.5, 2.72, 0.0, 0.95, 5.6)

	# двор: дорожка, деревья, кусты, трава
	_build_fence_small(-9.5, 9.5, -5.5, 9.0)
	_add_path(5.4, 8.2, 5)
	_add_tree(-6.6, 5.2, 4, 21, 2.1)
	_add_tree(6.8, 4.4, 4, 22, 2.1)
	_add_tree(-6.2, -3.6, 4, 23, 2.0)
	_add_bush(-3.4, 4.3, 21, 1.0)
	_add_bush(4.1, 4.5, 22, 1.0)
	var forbidden: Array = [
		Rect2(-11.0, -6.0, 22.0, 14.0),
		Rect2(-4.6, -3.1, 9.2, 7.4),
	]
	_add_grass_and_flowers(505, -9.2, 9.2, -5.2, 8.7, forbidden)

	# маркеры шагов обучения
	_tutorial_marker("hammer", Vector3(-2.75, 1.0, -1.75), Vector3(1.55, 1.05, 0.5), "1 · КУВАЛДА: БЕЙ СТЕНУ [ЛКМ]", Color(1.0, 0.83, 0.28), "z", 0.3)
	_tutorial_marker("drill", Vector3(-3.25, 1.0, 0.75), Vector3(0.5, 1.05, 0.5), "2 · ДРЕЛЬ: ЗАЖМИ ЛКМ", Color(0.35, 0.9, 1.0), "x", 0.3)
	_tutorial_marker("table", Vector3(0.0, 0.53, -0.85), Vector3(1.55, 0.02, 0.95), "3 · РАЗБЕЙ СТОЛ КУВАЛДОЙ", Color(1.0, 0.45, 0.72), "floor", 1.2)

	# робот-помощник К.У.Б. ждёт у крыльца
	kub = KubRobot.new()
	kub.name = "KubRobot"
	add_child(kub)
	kub.position = Vector3(1.75, 1.55, 5.6)
	kub.set_look_target(Vector3(0.5, 1.3, 7.4))
	kub.set_mood("happy")


func _build_fence_small(x_min_w: float, x_max_w: float, z_min_w: float, z_max_w: float) -> void:
	# Простой штакетник без ворот (для обучающего дворика).
	var x0 := _fine_x(x_min_w)
	var x1 := _fine_x(x_max_w)
	var z0 := _fine_z(z_min_w)
	var z1 := _fine_z(z_max_w)
	_fence_line_x(x0, x1, z0)
	_fence_line_z(z0, z1, x0)
	_fence_line_z(z0, z1, x1)
	# передний забор с проёмом под дорожку (|x| < 1.2)
	_fence_line_x(x0, _fine_x(-1.2), z1)
	_fence_line_x(_fine_x(1.2), x1, z1)


func _build_map_house2() -> void:
	house_w = 24
	house_d = 20
	grid_pos = Vector3(-6.0, 0.0, -5.0)
	voxel.position = grid_pos
	floor_tops = [0.5, 3.5]
	porch_depth = 4
	spawn_point = Vector3(0.0, 0.06, 15.4)
	spawn_yaw = 0.0
	var W := 24
	var D := 20
	var roof_base := 12
	var wood: int = VoxelMaterials.Mat.WOOD
	var accent: int = VoxelMaterials.Mat.WOOD_DARK
	voxel.counting_house = true

	_build_shell(W, D, roof_base, VoxelMaterials.Mat.BRICK, VoxelMaterials.Mat.BRICK_DARK, [0, 6], [wood, wood])
	_add_plinth(W, D, VoxelMaterials.Mat.STONE)
	# плитка в прихожей и на кухне
	voxel.fill_box(Vector3i(9, 0, 16), Vector3i(14, 0, 18), VoxelMaterials.Mat.TILE)
	voxel.fill_box(Vector3i(1, 0, 1), Vector3i(11, 0, 9), VoxelMaterials.Mat.TILE)

	# перегородка первого этажа с двумя проходами
	voxel.fill_box(Vector3i(1, 1, 10), Vector3i(22, 5, 10), VoxelMaterials.Mat.WALLPAPER)
	voxel.carve_box(Vector3i(4, 1, 10), Vector3i(5, 4, 10), 0)
	voxel.carve_box(Vector3i(18, 1, 10), Vector3i(19, 4, 10), 0)

	# Лестница на второй этаж: вдоль правой стены кладовой (блоки x=21..22, z=4..9; подъём к перегородке),
	# с площадкой-подходом у задней стены (z=2..3). Проём в перекрытии 2-го этажа — x=20..22, z=3..8
	# (стену x=23 не трогаем). Середина кладовой и проход из столовой свободны.
	_stairs_fill(21, 22, 4, 1, wood)
	voxel.carve_box(Vector3i(20, 6, 3), Vector3i(22, 6, 8), 0)

	# перегородка второго этажа с дверным проёмом
	voxel.fill_box(Vector3i(12, 7, 1), Vector3i(12, 11, 18), VoxelMaterials.Mat.PLASTER)
	voxel.carve_box(Vector3i(12, 7, 14), Vector3i(12, 10, 15), 0)

	_add_door(W, D, 11, accent)
	# крыльцо
	voxel.fill_box(Vector3i(9, 0, D), Vector3i(14, 0, D + porch_depth - 1), VoxelMaterials.Mat.CONCRETE)

	# окна первого этажа
	var xs := [4, 8, 14, 18]
	var zs := [4, 14]
	_window_row_z(D - 1, xs, 2)
	_sill_row_z(D, xs, 1, accent)
	_window_row_z(0, xs, 2)
	_sill_row_z(-1, xs, 1, accent)
	_window_row_x(0, zs, 2)
	_sill_row_x(-1, zs, 1, accent)
	_window_row_x(W - 1, zs, 2)
	_sill_row_x(W, zs, 1, accent)
	# окна второго этажа
	_window_row_z(D - 1, xs, 8)
	_sill_row_z(D, xs, 7, accent)
	_window_row_z(0, xs, 8)
	_sill_row_z(-1, xs, 7, accent)
	_window_row_x(0, zs, 8)
	_sill_row_x(-1, zs, 7, accent)
	_window_row_x(W - 1, zs, 8)
	_sill_row_x(W, zs, 7, accent)

	_build_gable_roof(W, D, roof_base, VoxelMaterials.Mat.ROOF, VoxelMaterials.Mat.BRICK, 5, 12)
	voxel.counting_house = false

	# --- двор ---
	_build_fence(-15.5, 15.5, -10.0, 18.0)
	_add_path(7.8, 17.9, 3)
	_add_ground_slab(10.6, 12.2, 6.4, 9.4, VoxelMaterials.Mat.CONCRETE, Color(0.82, 0.84, 0.9), 0.035)
	_add_raised_step(0.0, 7.3, 2.4, 0.62, 0.23, VoxelMaterials.Mat.CONCRETE, Color(0.86, 0.88, 0.92))

	_add_tree(-12.2, 13.2, 5, 1)
	_add_tree(12.6, 12.7, 4, 2, 2.45)
	_add_tree(-12.3, -6.2, 5, 3)
	_add_tree(12.0, -6.6, 6, 4)
	_add_tree(-10.6, 2.1, 4, 5, 2.5)
	_add_bush(-3.3, 8.25, 1, 1.2)
	_add_bush(3.3, 8.25, 2, 1.2)
	_add_bush(-8.6, -8.4, 3, 1.35)
	_add_bush(7.8, -8.2, 4, 1.25)

	var forbidden: Array = [
		Rect2(-7.2, -6.2, 14.4, 14.0),          # дом + крыльцо
		Rect2(-0.85, 7.0, 1.7, 11.2),           # дорожка
		Rect2(7.2, 7.4, 6.8, 9.6),              # парковка/подъездная площадка
		Rect2(1.0, 8.9, 2.8, 2.8),              # лужа
		Rect2(-9.6, 10.0, 3.6, 4.0),            # батут
		Rect2(8.2, 10.1, 2.5, 2.5),             # спринт-плита
		Rect2(5.1, 14.1, 3.0, 3.0),             # лёд
		# бусты по периметру дома (слева, справа, сзади)
		Rect2(-11.8, 5.2, 3.6, 3.6),            # лужа слева
		Rect2(-11.1, -0.7, 2.0, 2.0),           # плита слева
		Rect2(-14.3, -4.4, 2.8, 3.0),           # батут слева
		Rect2(8.6, 1.9, 2.6, 2.6),              # лёд справа
		Rect2(9.8, 7.7, 2.0, 2.0),              # плита справа
		Rect2(9.0, -4.9, 2.8, 3.0),             # батут справа
		Rect2(-1.8, -9.4, 3.6, 3.6),            # лужа сзади
		Rect2(-5.2, -8.4, 2.0, 2.0),            # плита сзади
		Rect2(2.7, -9.0, 3.0, 3.0),             # лёд сзади
		Rect2(10.0, -9.9, 2.8, 3.0),            # батут сзади
	]
	_add_grass_and_flowers(101, -15.0, 15.0, -9.5, 17.5, forbidden)
	_place_boost_layout(HOUSE2_BOOSTS)

	# уличный реквизит
	_place_prop(DestructibleProp.make_bench(), -5.7, 0.0, 8.95, PI * 0.5)
	_place_prop(DestructibleProp.make_mailbox(), 2.35, 0.0, 17.1, 0.0)
	_place_prop(DestructibleProp.make_bin(), 7.95, 0.0, 6.05, 0.15)
	_place_prop(DestructibleProp.make_bin(Color(0.3, 0.36, 0.44)), 8.7, 0.0, 6.1, -0.1)
	_place_prop(DestructibleProp.make_crate(0.72, 0), 3.05, 0.0, 8.75, 0.2)
	_place_prop(DestructibleProp.make_crate(0.62, 1), 3.82, 0.0, 9.08, -0.25)
	_place_prop(DestructibleProp.make_barrel(), 6.65, 0.0, 10.2, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 6.75, 0.0, 11.05, 0.0)
	_place_prop(DestructibleProp.make_barrel(), -8.4, 0.0, -7.6, 0.0)

	_furnish_house2()


func _furnish_house2() -> void:
	var f1 := 0.5
	var f2 := 3.5
	# гостиная
	_place_prop(DestructibleProp.make_sofa(DestructibleProp.C_TEAL, DestructibleProp.C_YELLOW), -3.2, f1, 1.35, 0.0)
	_place_prop(DestructibleProp.make_tv(), -3.2, f1, 3.88, PI)
	_place_prop(DestructibleProp.make_table(1.15, 0.55, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), -3.2, f1, 2.65, 0.0)
	_place_prop(DestructibleProp.make_shelf(3), -5.12, f1, 2.9, PI * 0.5)
	_place_prop(DestructibleProp.make_lamp(), -5.05, f1, 1.15, 0.0)
	# обеденная зона
	_place_prop(DestructibleProp.make_table(1.5, 0.9, DestructibleProp.C_WOOD, DestructibleProp.C_TEAL), 2.9, f1, 2.2, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), 2.45, f1, 1.45, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), 3.35, f1, 1.45, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), 2.45, f1, 2.95, PI)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), 3.35, f1, 2.95, PI)
	# кухня
	_place_prop(DestructibleProp.make_fridge(), -5.02, f1, -3.95, 0.0)
	_place_prop(DestructibleProp.make_counter("sink", DestructibleProp.C_TEAL), -3.25, f1, -4.1, 0.0)
	_place_prop(DestructibleProp.make_counter("stove", DestructibleProp.C_TEAL), -1.05, f1, -4.1, 0.0)
	# хозяйственная комната
	_place_prop(DestructibleProp.make_washer(), 1.25, f1, -4.0, 0.0)
	_place_prop(DestructibleProp.make_shelf(5), 1.2, f1, -2.65, 0.0)
	_place_prop(DestructibleProp.make_crate(0.72, 0), 1.75, f1, -1.35, 0.3)
	_place_prop(DestructibleProp.make_crate(0.6, 1), 1.0, f1, -1.2, -0.2)
	# спальня слева (второй этаж)
	_place_prop(DestructibleProp.make_bed(DestructibleProp.C_BLUE, DestructibleProp.C_WOOD_DARK), -3.2, f2, 3.25, PI)
	_place_prop(DestructibleProp.make_table(0.55, 0.45, DestructibleProp.C_WOOD, DestructibleProp.C_YELLOW), -4.75, f2, 3.85, 0.0)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_WOOD_DARK, DestructibleProp.C_WOOD), -5.05, f2, 1.35, PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(8), -0.25, f2, 1.0, -PI * 0.5)
	_place_prop(DestructibleProp.make_lamp(), -4.95, f2, -0.25, 0.0)
	_place_prop(DestructibleProp.make_crate(0.65, 2), -1.3, f2, 1.2, 0.25)
	# спальня справа (второй этаж)
	_place_prop(DestructibleProp.make_bed(DestructibleProp.C_PINK, DestructibleProp.C_WOOD_DARK), 2.55, f2, 3.2, PI)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_WOOD_DARK, DestructibleProp.C_WOOD), 5.03, f2, 2.95, -PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(11), 0.75, f2, 0.95, PI * 0.5)
	_place_prop(DestructibleProp.make_lamp(), 0.95, f2, 3.95, 0.0)
	# ящик убран с выхода с лестницы (раньше стоял в проёме у x≈4.95, z≈0.3)
	_place_prop(DestructibleProp.make_crate(0.7, 3), 5.08, f2, 1.25, 0.2)
	# тёплый домашний свет в комнатах (без теней, чтобы не грузить физику/рендер)
	_add_room_light(0.4, 2.8, 2.4, 0.85, 7.0)
	_add_room_light(-2.6, 2.8, -2.4, 0.85, 6.5)
	_add_room_light(-2.6, 5.7, 2.2, 0.75, 6.5)
	_add_room_light(2.7, 5.7, 2.2, 0.75, 6.5)
	_add_room_light(4.0, 5.6, -1.2, 0.55, 5.0)


# ====================================================================== КАРТА 2: ТРИ ЭТАЖА

func _stairs_fill_rev(x0: int, x1: int, z_bottom: int, base_cell_y: int, mat: int) -> void:
	# Лестничный марш, поднимающийся в сторону УМЕНЬШЕНИЯ z: нижняя ступень у z_bottom, верхняя — у z_bottom-5.
	for i in 6:
		for x in range(x0, x1 + 1):
			for y in range(base_cell_y, base_cell_y + i + 1):
				voxel.set_cell(Vector3i(x, y, z_bottom - i), mat)


func _carve_stair_hole_rev(x0: int, x1: int, z_bottom: int, floor_y: int, xmin: int = -999, xmax: int = 999) -> void:
	# Проём в перекрытии над маршем _stairs_fill_rev (в пределах xmin..xmax, чтобы не резать стены).
	voxel.carve_box(Vector3i(maxi(x0 - 1, xmin), floor_y, z_bottom - 4), Vector3i(mini(x1 + 1, xmax), floor_y, z_bottom + 1), 0)


# ====================================================================== КАРТА 2: ХРУЩЁВКА (ПЯТИЭТАЖКА)

func _build_map_house3() -> void:
	# ПЯТИЭТАЖНАЯ ПАНЕЛЬНАЯ ХРУЩЁВКА (заказ №2): узкая (13 м) и высокая (15 м стен, ~20 м с крышей).
	# На каждом этаже: бетонное ядро со встроенным в стену старым лифтом (дверь — в стене ядра, x=9..10, z=8),
	# подъезд с лестничным маршем, две квартиры (слева и справа) с прихожей-кухней и комнатой.
	# Марши чередуются по половинам подъезда: с нечётных этажей (1→2, 3→4) — лестница x=13..14 (мир 0.0..1.0),
	# с чётных (2→3, 4→5) — лестница x=17..18 (мир 2.0..3.0). Поэтому марш никогда не перекрывает вход
	# в лифт (мир x -2.0..-1.0), двери квартир и площадку перед следующим маршем.
	house_w = 26
	house_d = 20
	grid_pos = Vector3(-6.5, 0.0, -5.0)
	voxel.position = grid_pos
	floor_tops = [0.5, 3.5, 6.5, 9.5, 12.5]
	porch_depth = 3
	spawn_point = Vector3(0.0, 0.06, 9.4)
	spawn_yaw = 0.0
	var W := 26
	var D := 20
	var roof_base := 30
	var floor_cells := [0, 6, 12, 18, 24]
	var wood: int = VoxelMaterials.Mat.WOOD
	var accent: int = VoxelMaterials.Mat.WOOD_DARK
	var concrete: int = VoxelMaterials.Mat.CONCRETE
	var paper: int = VoxelMaterials.Mat.WALLPAPER
	voxel.counting_house = true

	_build_shell(W, D, roof_base, concrete, VoxelMaterials.Mat.BRICK_DARK, floor_cells, [wood, wood, wood, wood, wood])
	_add_plinth(W, D, VoxelMaterials.Mat.STONE)

	# --- Лестничные марши, перегородки квартир и проёмы по этажам ---
	for fi in floor_cells.size():
		var fy: int = int(floor_cells[fi])
		# перегородки квартир: стены x=6 (мир -3.5..-3.0) и x=19 (мир 3.0..3.5) от задней стены до передней
		for wx in [6, 19]:
			voxel.fill_box(Vector3i(int(wx), fy + 1, 1), Vector3i(int(wx), fy + 5, 18), paper)
		# двери квартир из подъезда (высота 2 м): слева — z=13..14 (мир 1.5..2.5),
		# справа — z=17..18 (мир 3.5..4.5, у лестничной площадки)
		voxel.carve_box(Vector3i(6, fy + 1, 13), Vector3i(6, fy + 4, 14), 0)
		voxel.carve_box(Vector3i(19, fy + 1, 17), Vector3i(19, fy + 4, 18), 0)
		# внутренние перегородки квартир z=8 (мир -1.0..-0.5) с проходами:
		# слева x=2..3 (мир -5.5..-4.5), справа x=21..22 (мир 4.0..5.0)
		voxel.fill_box(Vector3i(1, fy + 1, 8), Vector3i(5, fy + 5, 8), paper)
		voxel.carve_box(Vector3i(2, fy + 1, 8), Vector3i(3, fy + 4, 8), 0)
		voxel.fill_box(Vector3i(20, fy + 1, 8), Vector3i(24, fy + 5, 8), paper)
		voxel.carve_box(Vector3i(21, fy + 1, 8), Vector3i(22, fy + 4, 8), 0)
		# лестничные марши: подъём к передней стене (z=11..16, мир 0.5..3.5), на нечётных этажах — левее,
		# на чётных — правее; проём в перекрытии над маршем (z=10..15, мир 0.0..3.0).
		if fi % 2 == 0:
			_stairs_fill(13, 14, 11, fy + 1, wood)
			voxel.carve_box(Vector3i(12, fy + 6, 10), Vector3i(15, fy + 6, 15), 0)
		else:
			_stairs_fill(17, 18, 11, fy + 1, wood)
			# стену x=19 не задеваем: проём только до x=18
			voxel.carve_box(Vector3i(16, fy + 6, 10), Vector3i(18, fy + 6, 15), 0)

	# Входная дверь подъезда (x=12..13, мир -0.5..0.5) с бетонным крыльцом, козырьком и ступенями.
	_add_door(W, D, 12, accent, 2)
	voxel.fill_box(Vector3i(10, 0, D), Vector3i(15, 0, D + porch_depth - 1), concrete)
	for cx in [10, 15]:
		for y in range(1, 6):
			voxel.set_cell(Vector3i(int(cx), y, D + porch_depth - 1), concrete)
	voxel.fill_box(Vector3i(10, 6, D), Vector3i(15, 6, D + porch_depth - 1), concrete)

	# окна: 5 этажей
	var front_x := [2, 12, 21]
	var back_x := [2, 15, 21]
	var side_z := [4, 13]
	for fc in floor_cells:
		var wy: int = int(fc) + 2
		var sy: int = int(fc) + 1
		var fx: Array = [2, 21] if int(fc) == 0 else front_x
		_window_row_z(D - 1, fx, wy)
		_sill_row_z(D, fx, sy, accent)
		_window_row_z(0, back_x, wy)
		_sill_row_z(-1, back_x, sy, accent)
		_window_row_x(0, side_z, wy)
		_sill_row_x(-1, side_z, sy, accent)
		_window_row_x(W - 1, side_z, wy)
		_sill_row_x(W, side_z, sy, accent)

	# Встроенный в бетонное ядро старый лифт (5 остановок): ядро x=7..12, z=1..8 (мир x -3.0..0.0, z -4.5..-0.5),
	# шахта x=8..11, z=4..7 (мир x -2.5..-0.5, z -3.0..-1.0), дверь в стене z=8 на x=9..10 (мир x -2.0..-1.0).
	add_lift_old()

	_build_gable_roof(W, D, roof_base, VoxelMaterials.Mat.ROOF, concrete, 5, 6)
	voxel.counting_house = false

	# --- Двор (компактный участок вокруг узкой пятиэтажки) ---
	_build_fence(-10.5, 10.5, -7.5, 11.5)
	_add_path(7.1, 11.4, 7)
	_add_ground_slab(0.0, 8.0, 4.4, 3.2, concrete, Color(0.8, 0.82, 0.88), 0.035)
	_add_raised_step(0.0, 6.76, 3.0, 0.48, 0.34, concrete, Color(0.86, 0.88, 0.92))
	_add_raised_step(0.0, 7.22, 3.2, 0.44, 0.17, concrete, Color(0.9, 0.9, 0.94))
	_add_ground_slab(0.0, -8.8, 19.0, 2.2, VoxelMaterials.Mat.TILE, Color(0.2, 0.38, 0.56), 0.02)

	_add_tree(-8.8, 9.4, 4, 11)
	_add_tree(8.8, 9.8, 4, 12, 2.45)
	_add_tree(-9.0, -6.2, 5, 13)
	_add_tree(9.1, -6.3, 5, 14)
	_add_bush(-3.4, 7.3, 11, 1.1)
	_add_bush(3.4, 7.3, 12, 1.1)
	_add_bush(-8.4, -6.7, 13, 1.2)
	_add_bush(8.5, -6.7, 14, 1.2)

	var forbidden: Array = [
		Rect2(-7.1, -5.6, 14.2, 12.1),      # дом, крыльцо, отмостка
		Rect2(-2.6, 6.3, 5.2, 3.6),         # ступени и дорожка к подъезду
		Rect2(-5.4, 4.6, 2.4, 2.2),         # ящики слева у стены
		Rect2(3.6, 3.6, 2.6, 2.8),          # баки и бочки справа у стены
		Rect2(-5.2, 6.7, 2.8, 1.4),         # скамейка слева
		Rect2(2.4, 6.7, 2.8, 1.4),          # скамейка справа
		Rect2(-10.0, 8.2, 2.4, 2.4),        # дерево слева спереди
		Rect2(7.6, 8.6, 2.4, 2.4),          # дерево справа спереди
		Rect2(-10.2, -7.4, 2.4, 2.4),       # дерево слева сзади
		Rect2(7.9, -7.4, 2.4, 2.4),         # дерево справа сзади
	]
	_add_grass_and_flowers(303, -10.0, 10.0, -7.0, 11.0, forbidden)
	_place_boost_layout(HOUSE3_BOOSTS)
	_place_prop(DestructibleProp.make_bench(), -3.6, 0.0, 7.35, 0.0)
	_place_prop(DestructibleProp.make_bench(), 3.6, 0.0, 7.35, 0.0)
	_place_prop(DestructibleProp.make_mailbox(), 2.74, 0.0, 9.2, 0.0)
	_place_prop(DestructibleProp.make_bin(), 4.4, 0.0, 6.0, 0.15)
	_place_prop(DestructibleProp.make_bin(Color(0.3, 0.36, 0.44)), 4.9, 0.0, 5.9, -0.1)
	_place_prop(DestructibleProp.make_crate(0.72, 4), -4.6, 0.0, 5.8, 0.2)
	_place_prop(DestructibleProp.make_crate(0.62, 5), -4.2, 0.0, 5.15, -0.25)
	_place_prop(DestructibleProp.make_barrel(), 5.2, 0.0, 4.9, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 5.6, 0.0, 4.1, 0.0)

	_furnish_house3()


func _furnish_house3() -> void:
	# Квартиры на всех пяти этажах. Слева (x -6.0..-3.5): кухня-прихожая (z -0.5..4.5, дверь из холла z 1.5..2.5)
	# и комната (z -4.5..-1.0, проход z=-1.0..-0.5, x -5.5..-4.5). Справа (x 3.5..6.0): спальня (z -0.5..4.5,
	# дверь из холла z 3.5..4.5) и комната (z -4.5..-1.0, проход z=-1.0..-0.5, x 4.0..5.0).
	var tops := [0.5, 3.5, 6.5, 9.5, 12.5]
	for fi in tops.size():
		var fy: float = float(tops[fi])
		# светильник в углу холла у лифта (не мешает входу в кабину)
		_place_prop(DestructibleProp.make_lamp(), -2.72, fy, -0.16, 0.0)
		var sofa_c1: Color = DestructibleProp.C_TEAL if fi % 2 == 0 else DestructibleProp.C_BLUE
		var sofa_c2: Color = DestructibleProp.C_RED if fi % 2 == 0 else DestructibleProp.C_TEAL
		var bed_c: Color = DestructibleProp.C_PINK if fi % 2 == 0 else DestructibleProp.C_BLUE
		var acc_c: Color = DestructibleProp.C_BLUE if fi % 2 == 0 else DestructibleProp.C_TEAL
		if fi == 0:
			# первый этаж: ниша справа за ядром лифта (x 0..3, z -4.5..-0.5) — лавочка и ящик
			_place_prop(DestructibleProp.make_bench(), 2.55, fy, -3.55, -PI * 0.5)
			_place_prop(DestructibleProp.make_crate(0.66, 90), 0.55, fy, -3.9, 0.2)
		# ---- левая квартира: кухня-прихожая ----
		_place_prop(DestructibleProp.make_counter("sink", DestructibleProp.C_TEAL), -5.65, fy, 0.62, PI * 0.5)
		_place_prop(DestructibleProp.make_counter("stove", DestructibleProp.C_TEAL), -5.65, fy, 2.66, PI * 0.5)
		_place_prop(DestructibleProp.make_table(0.9, 0.6, DestructibleProp.C_WOOD, DestructibleProp.C_YELLOW), -4.82, fy, 0.12, 0.0)
		_place_prop(DestructibleProp.make_chair(acc_c), -4.82, fy, 0.80, 0.0)
		_place_prop(DestructibleProp.make_fridge(), -3.92, fy, 3.77, 0.0)
		_place_prop(DestructibleProp.make_crate(0.6, 91 + fi), -5.68, fy, 4.12, 0.2)
		# ---- левая квартира: комната ----
		_place_prop(DestructibleProp.make_sofa(sofa_c1, DestructibleProp.C_YELLOW), -5.46, fy, -3.25, PI * 0.5)
		_place_prop(DestructibleProp.make_tv(), -3.77, fy, -3.3, -PI * 0.5)
		_place_prop(DestructibleProp.make_table(0.6, 0.45, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), -3.8, fy, -2.12, 0.0)
		_place_prop(DestructibleProp.make_lamp(), -3.78, fy, -1.32, 0.0)
		# ---- правая квартира: спальня ----
		_place_prop(DestructibleProp.make_bed(bed_c, DestructibleProp.C_WOOD_DARK), 5.16, fy, 1.92, 0.0)
		_place_prop(DestructibleProp.make_shelf(31 + fi), 5.79, fy, 0.12, PI * 0.5)
		_place_prop(DestructibleProp.make_chair(acc_c), 4.55, fy, 4.18, PI)
		# ---- правая квартира: комната ----
		_place_prop(DestructibleProp.make_sofa(sofa_c2, DestructibleProp.C_YELLOW), 5.52, fy, -3.25, -PI * 0.5)
		_place_prop(DestructibleProp.make_tv(), 3.73, fy, -3.25, PI * 0.5)
		_place_prop(DestructibleProp.make_lamp(), 3.80, fy, -4.24, 0.0)
		_place_prop(DestructibleProp.make_crate(0.6, 95 + fi), 5.68, fy, -1.32, 0.15)

	# Освещение: подъезд, ниша за ядром и квартиры на каждом этаже.
	for fi2 in range(0, 5):
		var ly := 3.0 * float(fi2) + 2.25
		_add_room_light(0.0, ly, 1.8, 0.85, 7.0, Color(1.0, 0.74, 0.46))
		_add_room_light(1.5, ly, -2.4, 0.6, 5.5, Color(1.0, 0.68, 0.4))
		_add_room_light(-4.75, ly, 2.0, 0.6, 5.5)
		_add_room_light(-4.75, ly, -2.4, 0.55, 5.5)
		_add_room_light(4.75, ly, 2.0, 0.6, 5.5)
		_add_room_light(4.75, ly, -2.4, 0.55, 5.5)


# ====================================================================== КАРТА 3: ОТЕЛЬ «ГРАНД» (ШИРОКИЙ, 3 ЭТАЖА)

func _build_map_manor() -> void:
	# ТРЁХЭТАЖНЫЙ ШИРОКИЙ ОТЕЛЬ «ГРАНД» (заказ №3): 26 м в ширину, 10 м в глубину, 9 м стен + крыша (~14 м).
	# На каждом этаже — длинный коридор, по 6 номеров с двух сторон (всего 18 номеров), в центре —
	# просторный лобби-холл с ресепшеном, парадной лестницей и большим лифтом, встроенным в стену ядра.
	house_w = 52
	house_d = 20
	grid_pos = Vector3(-13.0, 0.0, -5.0)
	voxel.position = grid_pos
	floor_tops = [0.5, 3.5, 6.5]
	porch_depth = 3
	spawn_point = Vector3(0.0, 0.06, 10.3)
	spawn_yaw = 0.0
	var W := 52
	var D := 20
	var roof_base := 18
	var floor_cells := [0, 6, 12]
	var wood: int = VoxelMaterials.Mat.WOOD
	var wood_dark: int = VoxelMaterials.Mat.WOOD_DARK
	var plaster: int = VoxelMaterials.Mat.PLASTER
	var stone: int = VoxelMaterials.Mat.STONE
	var roof_m: int = VoxelMaterials.Mat.ROOF
	var brick_dark: int = VoxelMaterials.Mat.BRICK_DARK
	var paper: int = VoxelMaterials.Mat.WALLPAPER
	var tile: int = VoxelMaterials.Mat.TILE
	voxel.counting_house = true

	_build_shell(W, D, roof_base, plaster, wood_dark, floor_cells, [wood_dark, wood, wood])
	_add_plinth(W, D, stone)

	# --- Этажи: коридор (z=9..11, мир -0.5..1.0), задние номера (z=1..7, мир -4.5..-1.0),
	#     передние номера (z=13..18, мир 1.5..4.5), лобби в центре (x=21..30, мир -2.5..2.5) ---
	var room_doors := [[3, 4], [9, 10], [16, 17], [34, 35], [40, 41], [47, 48]]
	for fc in floor_cells:
		var fy: int = int(fc)
		# пол коридора и лобби — плитка
		voxel.fill_box(Vector3i(1, fy, 9), Vector3i(50, fy, 11), tile)
		voxel.fill_box(Vector3i(21, fy, 13), Vector3i(30, fy, 18), tile)
		# стены коридора для левого (x 1..19) и правого (x 32..50) крыльев
		for wing in [[1, 19], [32, 50]]:
			voxel.fill_box(Vector3i(int(wing[0]), fy + 1, 8), Vector3i(int(wing[1]), fy + 5, 8), paper)
			voxel.fill_box(Vector3i(int(wing[0]), fy + 1, 12), Vector3i(int(wing[1]), fy + 5, 12), paper)
		# перегородки между номерами (задние — z 1..7, передние — z 13..18)
		for wx in [7, 13, 38, 44]:
			voxel.fill_box(Vector3i(int(wx), fy + 1, 1), Vector3i(int(wx), fy + 5, 7), paper)
			voxel.fill_box(Vector3i(int(wx), fy + 1, 13), Vector3i(int(wx), fy + 5, 18), paper)
		# боковые стены лобби x=20 и x=31 (передняя часть z 13..18; заднюю часть закрывает ядро лифта)
		for lw in [20, 31]:
			voxel.fill_box(Vector3i(int(lw), fy + 1, 13), Vector3i(int(lw), fy + 5, 18), paper)
			voxel.fill_box(Vector3i(int(lw), fy + 1, 1), Vector3i(int(lw), fy + 5, 7), paper)
		# двери номеров из коридора (1 м шириной, 2 м высотой)
		for dx in room_doors:
			voxel.carve_box(Vector3i(int(dx[0]), fy + 1, 8), Vector3i(int(dx[1]), fy + 4, 8), 0)
			voxel.carve_box(Vector3i(int(dx[0]), fy + 1, 12), Vector3i(int(dx[1]), fy + 4, 12), 0)

	# --- Парадные лестницы в лобби ---
	# 1→2 этаж: вдоль правой стены лобби (x 28..30, мир 1.0..2.5), низ у z=16 (мир 3.0..3.5), подъём к коридору (верх у z=11)
	_stairs_fill_rev(28, 30, 16, 1, wood)
	_carve_stair_hole_rev(28, 30, 16, 6, 21, 30)
	# 2→3 этаж: вдоль левой стены лобби (x 21..23, мир -2.5..-1.0), низ у z=16, подъём к коридору (верх у z=11)
	_stairs_fill_rev(21, 23, 16, 7, wood)
	_carve_stair_hole_rev(21, 23, 16, 12, 21, 30)

	# --- Подъезд: широкий вход (2 м) с портиком, колоннами и парадной лестницей из трёх ступеней ---
	_add_door(W, D, 24, wood_dark, 4)
	voxel.fill_box(Vector3i(21, 0, D), Vector3i(30, 0, D + porch_depth - 1), stone)
	# колонны портика (по краям крыльца и вплотную к дверному проёму)
	for cx in [21, 23, 28, 30]:
		for y in range(0, 9):
			voxel.set_cell(Vector3i(int(cx), y, D + porch_depth - 1), stone if y < 2 or y > 6 else wood_dark)
	# антаблемент-навес портика
	voxel.fill_box(Vector3i(20, 9, D), Vector3i(31, 9, D + porch_depth - 1), wood_dark)
	voxel.fill_box(Vector3i(20, 10, D), Vector3i(31, 10, D + porch_depth - 1), roof_m)
	# фронтон-вывеска над входом
	voxel.fill_box(Vector3i(23, 10, D + porch_depth - 3), Vector3i(28, 11, D + porch_depth - 3), plaster)

	# окна: три этажа (в лобби на верхних этажах — окна над портиком)
	var front_x := [3, 9, 16, 34, 40, 47]
	var back_x := [3, 9, 16, 34, 40, 47]
	var side_z := [4, 15]
	for fc in floor_cells:
		var wy: int = int(fc) + 2
		var sy: int = int(fc) + 1
		var fx: Array = front_x.duplicate()
		if int(fc) > 0:
			fx.append(25)
		_window_row_z(D - 1, fx, wy)
		_sill_row_z(D, fx, sy, wood_dark)
		_window_row_z(0, back_x, wy)
		_sill_row_z(-1, back_x, sy, wood_dark)
		_window_row_x(0, side_z, wy)
		_sill_row_x(-1, side_z, sy, wood_dark)
		_window_row_x(W - 1, side_z, wy)
		_sill_row_x(W, side_z, sy, wood_dark)

	_build_gable_roof(W, D, roof_base, roof_m, plaster, 6, 5)
	# вторая труба
	var cap_y := roof_base + D / 2 + 2
	for y in range(roof_base, cap_y + 1):
		for dx in range(0, 2):
			for dz in range(0, 2):
				voxel.set_cell(Vector3i(44 + dx, y, 12 + dz), brick_dark)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			voxel.set_cell(Vector3i(44 + dx, cap_y, 12 + dz), brick_dark)

	# Большой роскошный лифт, встроенный в стену ядра в глубине лобби (3 остановки).
	add_lift_lux()
	voxel.counting_house = false

	# --- Двор (широкий, парадный) ---
	_build_fence(-19.5, 19.5, -9.0, 11.0)
	_add_path(6.6, 11.2, 13)
	_add_ground_slab(0.0, 7.6, 6.4, 5.0, VoxelMaterials.Mat.CONCRETE, Color(0.84, 0.82, 0.78), 0.035)
	_add_raised_step(0.0, 6.76, 5.0, 0.5, 0.375, stone, Color(0.88, 0.86, 0.82))
	_add_raised_step(0.0, 7.25, 5.4, 0.5, 0.25, stone, Color(0.9, 0.88, 0.84))
	_add_raised_step(0.0, 7.73, 5.8, 0.48, 0.125, stone, Color(0.92, 0.9, 0.86))
	_add_ground_slab(0.0, -7.6, 26.0, 2.6, VoxelMaterials.Mat.TILE, Color(0.2, 0.38, 0.56), 0.02)

	_add_tree(-16.4, 8.4, 5, 21)
	_add_tree(16.2, 8.7, 4, 22, 2.45)
	_add_tree(-16.6, -6.0, 5, 23)
	_add_tree(16.8, -6.2, 6, 24)
	_add_tree(-13.8, 8.9, 4, 25, 2.5)
	_add_tree(13.8, 9.0, 5, 26)
	_add_bush(-6.2, 8.2, 21, 1.2)
	_add_bush(6.2, 8.2, 22, 1.2)
	_add_bush(-15.4, -7.6, 23, 1.35)
	_add_bush(15.6, -7.6, 24, 1.3)

	var forbidden: Array = [
		Rect2(-13.6, -5.6, 27.2, 10.9),
		Rect2(-3.3, 4.4, 6.6, 4.0),
		Rect2(-1.2, 8.2, 2.4, 3.2),
		Rect2(-9.2, 6.8, 3.6, 3.2),
		Rect2(5.6, 6.8, 3.6, 3.2),
		Rect2(10.6, 8.2, 3.2, 2.8),
		Rect2(-14.4, 7.2, 3.0, 2.8),
		Rect2(-18.4, 2.6, 2.6, 2.6),
		Rect2(-18.2, -5.8, 3.2, 3.0),
		Rect2(16.2, 1.6, 2.8, 2.8),
		Rect2(16.4, -3.2, 2.8, 2.8),
		Rect2(-2.2, -8.6, 3.2, 2.6),
		Rect2(2.6, -8.6, 3.2, 2.6),
		Rect2(9.6, -8.6, 3.2, 2.6),
		Rect2(-8.6, -8.6, 2.6, 2.6),
	]
	_add_grass_and_flowers(505, -19.0, 19.0, -8.5, 10.5, forbidden)
	_place_boost_layout(MANOR_BOOSTS)

	# уличный реквизит
	_place_prop(DestructibleProp.make_bench(), -4.2, 0.0, 8.0, 0.0)
	_place_prop(DestructibleProp.make_bench(), 4.2, 0.0, 8.0, 0.0)
	_place_prop(DestructibleProp.make_mailbox(), 3.1, 0.0, 10.2, 0.0)
	_place_prop(DestructibleProp.make_bin(), 12.6, 0.0, 6.4, 0.15)
	_place_prop(DestructibleProp.make_bin(Color(0.3, 0.36, 0.44)), 12.65, 0.0, 5.7, -0.1)
	_place_prop(DestructibleProp.make_crate(0.72, 0), 12.2, 0.0, 4.9, 0.2)
	_place_prop(DestructibleProp.make_crate(0.62, 1), 12.25, 0.0, 4.15, -0.25)
	_place_prop(DestructibleProp.make_barrel(), 12.4, 0.0, -5.6, 0.0)
	_place_prop(DestructibleProp.make_barrel(), -12.4, 0.0, 4.9, 0.0)
	_place_prop(DestructibleProp.make_barrel(), -12.2, 0.0, -5.8, 0.0)
	_place_prop(DestructibleProp.make_barrel(), -12.2, 0.0, -6.6, 0.0)
	_place_prop(DestructibleProp.make_crate(0.7, 2), -12.3, 0.0, 4.1, 0.25)
	_place_prop(DestructibleProp.make_crate(0.66, 3), 12.15, 0.0, -6.4, -0.2)

	_furnish_manor()


## Меблировка одного гостиничного номера. rect — внутренние границы номера в мировых координатах;
## door_wx — центр двери; door_at_min_z — дверь в стене z=rz0 (передние номера), иначе в z=rz1 (задние).
func _furnish_hotel_room(rx0: float, rx1: float, rz0: float, rz1: float, fy: float, door_wx: float, door_at_min_z: bool, seed_i: int) -> void:
	var cx := (rx0 + rx1) * 0.5
	if door_at_min_z:
		# Передний номер (глубина 3.0 м): кровать поперёк у окна, у входа — стеллаж, торшер и чемодан-ящик.
		_place_prop(DestructibleProp.make_bed([DestructibleProp.C_BLUE, DestructibleProp.C_TEAL, DestructibleProp.C_PINK][seed_i % 3], DestructibleProp.C_WOOD_DARK), cx, fy, rz1 - 0.86, PI * 0.5)
		var side_left: bool = door_wx > cx
		var sx: float = rx0 + 0.2 if side_left else rx1 - 0.2
		var ox: float = rx1 - 0.32 if side_left else rx0 + 0.32
		_place_prop(DestructibleProp.make_shelf(41 + seed_i), sx, fy, rz0 + 0.62, PI * 0.5)
		_place_prop(DestructibleProp.make_lamp(), ox, fy, rz0 + 0.42, 0.0)
		_place_prop(DestructibleProp.make_crate(0.55, 21 + seed_i), ox, fy, rz0 + 1.08, 0.25 if side_left else -0.25)
	else:
		# Задний номер (глубина 3.5 м): кровать изголовьем к задней стене, тумбочка и торшер рядом, у входа — стеллаж и ящик.
		var bed_left: bool = door_wx > cx
		var bx: float = rx0 + 0.85 if bed_left else rx1 - 0.85
		_place_prop(DestructibleProp.make_bed([DestructibleProp.C_TEAL, DestructibleProp.C_BLUE, DestructibleProp.C_PINK][seed_i % 3], DestructibleProp.C_WOOD_DARK), bx, fy, rz0 + 1.14, 0.0)
		var nx: float = rx0 + 1.95 if bed_left else rx1 - 1.95
		_place_prop(DestructibleProp.make_table(0.55, 0.45, DestructibleProp.C_WOOD, DestructibleProp.C_YELLOW), nx, fy, rz0 + 0.3, 0.0)
		_place_prop(DestructibleProp.make_lamp(), nx, fy, rz0 + 0.86, 0.0)
		var sx2: float = rx1 - 0.2 if bed_left else rx0 + 0.2
		_place_prop(DestructibleProp.make_shelf(41 + seed_i), sx2, fy, rz0 + 1.35, PI * 0.5)
		var cx2: float = rx1 - 0.35 if bed_left else rx0 + 0.35
		_place_prop(DestructibleProp.make_crate(0.55, 21 + seed_i), cx2, fy, rz1 - 0.42, 0.25 if bed_left else -0.25)


func _furnish_manor() -> void:
	var tops := [0.5, 3.5, 6.5]
	# Номера: слева A(-12.5..-9.5), B(-9.0..-6.5), C(-6.0..-3.0); справа D(3.0..6.0), E(6.5..9.0), F(9.5..12.5)
	var rooms := [
		[-12.5, -9.5, -11.0], [-9.0, -6.5, -8.0], [-6.0, -3.0, -4.5],
		[3.0, 6.0, 4.5], [6.5, 9.0, 7.5], [9.5, 12.5, 11.0],
	]
	var k_seed := 0
	for fi in tops.size():
		var fy: float = float(tops[fi])
		for r in rooms:
			var rx0: float = float(r[0])
			var rx1: float = float(r[1])
			var dwx: float = float(r[2])
			# задний номер: z -4.5..-1.0, дверь в стене z=-1.0
			_furnish_hotel_room(rx0, rx1, -4.5, -1.0, fy, dwx, false, k_seed)
			# передний номер: z 1.5..4.5, дверь в стене z=1.5
			_furnish_hotel_room(rx0, rx1, 1.5, 4.5, fy, dwx, true, k_seed + 3)
			k_seed += 1

	# ---- Лобби ----
	# 1 этаж: стойка ресепшена слева, кресло администратора, торшер, стеллаж у правой стены.
	_place_prop(DestructibleProp.make_counter("counter", DestructibleProp.C_WOOD), -1.58, 0.5, 2.95, PI * 0.5)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), -2.2, 0.5, 2.9, PI * 0.5)
	_place_prop(DestructibleProp.make_lamp(), -2.1, 0.5, 0.9, 0.0)
	_place_prop(DestructibleProp.make_shelf(51), 2.25, 0.5, 3.78, PI * 0.5)
	# 2 этаж: торшер в левом переднем углу лобби.
	_place_prop(DestructibleProp.make_lamp(), -2.15, 3.5, 4.2, 0.0)
	# 3 этаж: верхняя площадка лобби — стеллаж у правой стены, ящик, торшер.
	_place_prop(DestructibleProp.make_lamp(), -2.15, 6.5, 4.2, 0.0)
	_place_prop(DestructibleProp.make_shelf(52), 2.25, 6.5, 2.2, PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.62, 52), 0.55, 6.5, 2.6, 0.2)

	# ---- Освещение: коридоры и лобби ----
	for fy_l in [2.75, 5.75, 8.75]:
		var ly: float = float(fy_l)
		_add_room_light(-9.5, ly, 0.25, 0.8, 8.5, Color(1.0, 0.86, 0.66))
		_add_room_light(-4.0, ly, 0.25, 0.8, 8.5, Color(1.0, 0.86, 0.66))
		_add_room_light(4.0, ly, 0.25, 0.8, 8.5, Color(1.0, 0.86, 0.66))
		_add_room_light(9.5, ly, 0.25, 0.8, 8.5, Color(1.0, 0.86, 0.66))
		_add_room_light(0.0, ly, 2.6, 0.95, 8.0, Color(1.0, 0.88, 0.7))
		_add_room_light(-8.0, ly, -2.6, 0.6, 7.0, Color(1.0, 0.84, 0.68))
		_add_room_light(-5.2, ly, 3.0, 0.6, 7.0, Color(1.0, 0.84, 0.68))
		_add_room_light(7.8, ly, -2.6, 0.6, 7.0, Color(1.0, 0.84, 0.68))
		_add_room_light(5.2, ly, 3.0, 0.6, 7.0, Color(1.0, 0.84, 0.68))


# ====================================================================== КАРТА 4: ОФИС VIBESTREAM (ЗАКАЗ №4)

func _build_map_office() -> void:
	house_w = 30
	house_d = 22
	grid_pos = Vector3(-7.5, 0.0, -5.5)
	voxel.position = grid_pos
	floor_tops = [0.5, 3.5]
	porch_depth = 4
	spawn_point = Vector3(0.0, 0.06, 15.8)
	spawn_yaw = 0.0
	var W := 30
	var D := 22
	var roof_base := 12
	var conc: int = VoxelMaterials.Mat.CONCRETE
	var tile: int = VoxelMaterials.Mat.TILE
	var glass: int = VoxelMaterials.Mat.GLASS
	var roof_m: int = VoxelMaterials.Mat.ROOF
	var dark: int = VoxelMaterials.Mat.BRICK_DARK
	var wood: int = VoxelMaterials.Mat.WOOD
	voxel.counting_house = true

	# Стеклянный офис: бетонный каркас, ленты стекла на обоих этажах, плитка в лобби и бетон наверху.
	_build_shell(W, D, roof_base, conc, 0, [0, 6], [tile, conc])
	_add_plinth(W, D, dark)
	for fy in [0, 6]:
		for k in 3:
			var y: int = int(fy) + 2 + k
			for x in range(2, W - 2):
				if x % 4 != 1:
					voxel.set_cell(Vector3i(x, y, D - 1), glass)
					voxel.set_cell(Vector3i(x, y, 0), glass)
			for z in range(2, D - 2):
				if z % 4 != 1:
					voxel.set_cell(Vector3i(0, y, z), glass)
					voxel.set_cell(Vector3i(W - 1, y, z), glass)

	# --- Первый этаж: стеклянная стена z=11 с тремя проходами и серверная x=15 ---
	voxel.fill_box(Vector3i(1, 1, 11), Vector3i(28, 5, 11), glass)
	for op in [[5, 6], [13, 14], [21, 22]]:
		voxel.carve_box(Vector3i(int(op[0]), 1, 11), Vector3i(int(op[1]), 4, 11), 0)
	voxel.fill_box(Vector3i(15, 1, 1), Vector3i(15, 5, 10), glass)
	voxel.carve_box(Vector3i(15, 1, 4), Vector3i(15, 4, 5), 0)

	# лестница из лобби на второй этаж: x=24..25, z=13..18
	_stairs_fill(24, 25, 13, 1, wood)
	_carve_stair_hole(24, 25, 13, 6)

	# --- Второй этаж: такие же стеклянные перегородки ---
	voxel.fill_box(Vector3i(1, 7, 11), Vector3i(28, 11, 11), glass)
	for op in [[5, 6], [13, 14], [21, 22]]:
		voxel.carve_box(Vector3i(int(op[0]), 7, 11), Vector3i(int(op[1]), 10, 11), 0)
	voxel.fill_box(Vector3i(15, 7, 1), Vector3i(15, 11, 10), glass)
	voxel.carve_box(Vector3i(15, 7, 4), Vector3i(15, 10, 5), 0)

	# Входная группа: широкий проём с тёмной рамой, крыльцо и навес на колоннах.
	_add_door(W, D, 13, wood, 4)
	voxel.fill_box(Vector3i(11, 0, D), Vector3i(18, 0, D + porch_depth - 1), conc)
	voxel.fill_box(Vector3i(11, 6, D), Vector3i(18, 6, D + porch_depth - 1), roof_m)
	voxel.fill_box(Vector3i(11, 6, D + porch_depth - 1), Vector3i(18, 6, D + porch_depth - 1), dark)
	for cx in [11, 18]:
		for y in range(0, 6):
			voxel.set_cell(Vector3i(cx, y, D + porch_depth - 2), dark)

	# Плоская крыша с парапетом, вентиляция и огромная неоновая вывеска VIBE STREAM.
	voxel.fill_box(Vector3i(0, roof_base, 0), Vector3i(W - 1, roof_base, D - 1), roof_m)
	for x in range(0, W):
		for y in [13, 14]:
			voxel.set_cell(Vector3i(x, y, 0), conc)
			voxel.set_cell(Vector3i(x, y, D - 1), conc)
	for z in range(0, D):
		for y in [13, 14]:
			voxel.set_cell(Vector3i(0, y, z), conc)
			voxel.set_cell(Vector3i(W - 1, y, z), conc)
	for y in [13, 14]:
		for xx in [0, W - 1]:
			for zz in [0, D - 1]:
				voxel.set_cell(Vector3i(xx, y, zz), dark)
	# вентиляционные блоки на крыше
	for u in [[6, 5], [12, 8], [20, 6], [8, 15]]:
		voxel.fill_box(Vector3i(int(u[0]), 13, int(u[1])), Vector3i(int(u[0]) + 2, 14, int(u[1]) + 1), conc)
	_build_office_sign(D - 1)
	voxel.counting_house = false

	# --- Двор ---
	_build_fence(-17.5, 17.5, -10.0, 18.0)
	_add_path(8.3, 17.4, 17)
	_add_ground_slab(-10.2, 12.2, 7.4, 6.0, VoxelMaterials.Mat.CONCRETE, Color(0.8, 0.82, 0.88), 0.035)
	_add_ground_slab(10.4, 12.0, 6.0, 5.0, VoxelMaterials.Mat.STONE, Color(0.82, 0.84, 0.9), 0.03)
	_add_raised_step(0.0, 7.82, 4.2, 0.62, 0.23, VoxelMaterials.Mat.CONCRETE, Color(0.86, 0.88, 0.94))

	_add_tree(-15.2, 16.4, 5, 31)
	_add_tree(15.2, 16.4, 4, 32, 2.45)
	_add_tree(-15.8, -7.8, 5, 33)
	_add_tree(15.8, -7.8, 6, 34)
	_add_tree(-15.6, 2.8, 4, 35, 2.4)
	_add_tree(15.6, 2.6, 5, 36, 2.4)
	_add_bush(-4.0, 6.5, 31, 1.2)
	_add_bush(4.0, 6.5, 32, 1.2)
	_add_bush(-13.6, -9.0, 33, 1.35)
	_add_bush(13.2, -9.0, 34, 1.3)

	var forbidden: Array = [
		Rect2(-8.0, -6.0, 16.0, 13.9),          # офис + крыльцо
		Rect2(-1.0, 7.5, 2.0, 10.4),            # ступень и дорожка
		Rect2(-13.9, 9.0, 7.6, 6.4),            # парковка слева
		Rect2(7.2, 9.3, 6.4, 5.4),              # площадка справа
		Rect2(0.9, 8.5, 3.8, 3.8),              # лужа впереди
		Rect2(-5.9, 9.9, 3.0, 3.0),             # батут впереди
		Rect2(3.7, 13.5, 3.8, 3.8),             # лёд справа впереди
		Rect2(12.5, 11.7, 3.8, 3.8),            # лёд у забора справа
		# бусты по периметру
		Rect2(-11.4, 3.6, 1.8, 1.8),            # плита слева
		Rect2(-13.3, -4.5, 3.8, 3.8),           # лужа слева
		Rect2(9.5, 0.3, 3.8, 3.8),              # лёд справа
		Rect2(11.6, 5.6, 2.4, 2.4),             # батут справа
		Rect2(-1.9, -9.9, 3.8, 3.8),            # лужа сзади
		Rect2(-5.2, -8.8, 1.8, 1.8),            # плита сзади
		Rect2(2.5, -9.9, 3.8, 3.8),             # лёд сзади
		Rect2(-13.2, -9.2, 2.4, 2.4),           # батут сзади-слева
		Rect2(11.0, -9.2, 2.4, 2.4),            # батут сзади-справа
	]
	_add_grass_and_flowers(707, -17.0, 17.0, -9.5, 17.5, forbidden)
	_place_boost_layout(OFFICE_BOOSTS)

	# уличный реквизит
	_place_prop(DestructibleProp.make_bench(), 4.6, 0.0, 5.95, 0.0)
	_place_prop(DestructibleProp.make_bench(), -4.6, 0.0, 5.95, 0.0)
	_place_prop(DestructibleProp.make_mailbox(), 2.2, 0.0, 17.45, 0.0)
	_place_prop(DestructibleProp.make_bin(), 8.05, 0.0, 5.0, 0.15)
	_place_prop(DestructibleProp.make_bin(Color(0.3, 0.36, 0.44)), 8.75, 0.0, 5.05, -0.1)
	_place_prop(DestructibleProp.make_crate(0.72, 13), -8.2, 0.0, 4.6, 0.2)
	_place_prop(DestructibleProp.make_crate(0.62, 14), -8.25, 0.0, 3.85, -0.25)
	_place_prop(DestructibleProp.make_crate(0.7, 15), 8.1, 0.0, 6.6, 0.15)
	_place_prop(DestructibleProp.make_crate(0.6, 16), 8.15, 0.0, 7.3, -0.2)
	_place_prop(DestructibleProp.make_barrel(), 8.2, 0.0, -4.9, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 8.25, 0.0, -4.05, 0.0)
	_place_prop(DestructibleProp.make_barrel(), -8.3, 0.0, -5.0, 0.0)

	_furnish_office()


## Вывеска на крыше офиса: каркас + два слова из проектных блоков (VIBE — светлое, STREAM — кирпичное).
## Стоит в плоскости переднего парапета (z = D - 1), чтобы её было видно с земли целиком.
func _build_office_sign(z: int = 0) -> void:
	var frame: int = VoxelMaterials.Mat.ROOF
	var light: int = VoxelMaterials.Mat.TILE
	var warm: int = VoxelMaterials.Mat.BRICK
	# стойки и перекладины каркаса
	for px in [2, 26]:
		for y in range(13, 30):
			voxel.set_cell(Vector3i(px, y, z), frame)
	for y in [15, 21, 29]:
		for x in range(2, 27):
			voxel.set_cell(Vector3i(x, y, z), frame)
	# VIBE (5×7) — верхняя строка, y 22..28
	var vibe := {
		"V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
		"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
		"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
		"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	}
	var stream := {
		"S": ["111", "100", "111", "001", "111"],
		"T": ["111", "010", "010", "010", "010"],
		"R": ["110", "101", "110", "101", "101"],
		"E": ["111", "100", "111", "100", "111"],
		"A": ["010", "101", "111", "101", "101"],
		"M": ["101", "111", "111", "101", "101"],
	}
	_voxel_sign_word("VIBE", vibe, 3, 28, z, light)
	_voxel_sign_word("STREAM", stream, 3, 20, z, warm)


func _voxel_sign_word(word: String, glyphs: Dictionary, x0: int, y_top: int, z: int, mat: int) -> void:
	var cx := x0
	for i in word.length():
		var ch := word[i]
		var rows: Array = glyphs.get(ch, [])
		var w := 0
		for r in rows.size():
			var row := str(rows[r])
			w = row.length()
			for c in w:
				if row[c] == "1":
					voxel.set_cell(Vector3i(cx + c, y_top - r, z), mat)
		cx += w + 1


func _furnish_office() -> void:
	var f1 := 0.5
	var f2 := 3.5
	# ================= ПЕРВЫЙ ЭТАЖ =================
	# Лобби: стойка ресепшена, зона ожидания с диваном и ТВ, стеллажи, ящики
	_place_prop(DestructibleProp.make_counter("counter", DestructibleProp.C_PINK), -5.2, f1, 2.1, 0.0)
	_place_prop(DestructibleProp.make_shelf(81), -6.75, f1, 2.1, PI * 0.5)
	_place_prop(DestructibleProp.make_sofa(DestructibleProp.C_BLUE, DestructibleProp.C_YELLOW), 2.4, f1, 2.1, 0.0)
	_place_prop(DestructibleProp.make_table(1.1, 0.55, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), 2.4, f1, 3.0, 0.0)
	_place_prop(DestructibleProp.make_tv(), 2.4, f1, 4.22, PI)
	_place_prop(DestructibleProp.make_shelf(82), 6.75, f1, 1.6, -PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.65, 17), 6.5, f1, 4.6, 0.25)
	_place_prop(DestructibleProp.make_crate(0.65, 18), -6.5, f1, 0.95, 0.2)
	_place_prop(DestructibleProp.make_crate(0.6, 19), -5.85, f1, 0.92, -0.2)
	_place_prop(DestructibleProp.make_lamp(), -6.55, f1, 4.3, 0.0)
	_place_prop(DestructibleProp.make_lamp(), 0.85, f1, 4.55, 0.0)
	# Опенспейс (слева сзади): рабочие столы у стены, стулья, большой экран-дашборд, кулер, стеллаж
	_place_prop(DestructibleProp.make_table(1.5, 0.6, DestructibleProp.C_WOOD, DestructibleProp.C_TEAL), -6.7, f1, -3.7, PI * 0.5)
	_place_prop(DestructibleProp.make_table(1.5, 0.6, DestructibleProp.C_WOOD, DestructibleProp.C_TEAL), -6.7, f1, -1.8, PI * 0.5)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), -5.95, f1, -3.7, -PI * 0.5)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), -5.95, f1, -1.8, -PI * 0.5)
	_place_prop(DestructibleProp.make_tv(), -2.6, f1, -4.72, 0.0)
	_place_prop(DestructibleProp.make_shelf(83), -0.25, f1, -4.2, -PI * 0.5)
	_place_prop(DestructibleProp.make_fridge(), -0.42, f1, -0.8, -PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.65, 20), -4.9, f1, -4.3, 0.2)
	_place_prop(DestructibleProp.make_lamp(), -6.5, f1, -0.7, 0.0)
	# Серверная (справа сзади): стойки-шкафы, стеллаж, ящики
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_DARK, DestructibleProp.C_METAL_DARK), 1.6, f1, -4.64, 0.0)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_DARK, DestructibleProp.C_METAL_DARK), 3.0, f1, -4.64, 0.0)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_DARK, DestructibleProp.C_METAL_DARK), 4.4, f1, -4.64, 0.0)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_DARK, DestructibleProp.C_METAL_DARK), 5.8, f1, -4.64, 0.0)
	_place_prop(DestructibleProp.make_shelf(84), 6.75, f1, -2.6, -PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.62, 21), 1.4, f1, -1.0, 0.2)
	_place_prop(DestructibleProp.make_crate(0.55, 22), 1.35, f1, -0.3, -0.25)
	_place_prop(DestructibleProp.make_lamp(), 6.6, f1, -0.6, 0.0)

	# ================= ВТОРОЙ ЭТАЖ =================
	# Переговорная (слева сзади): стол на 6 персон, ТВ, стеллаж, лампа
	_place_prop(DestructibleProp.make_table(2.2, 1.0, DestructibleProp.C_WOOD, DestructibleProp.C_BLUE), -3.4, f2, -2.5, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), -4.1, f2, -3.25, PI)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), -2.7, f2, -3.25, PI)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), -4.1, f2, -1.75, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), -2.7, f2, -1.75, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_PINK), -4.95, f2, -2.5, PI * 0.5)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_PINK), -1.85, f2, -2.5, -PI * 0.5)
	_place_prop(DestructibleProp.make_tv(), -3.4, f2, -4.73, 0.0)
	_place_prop(DestructibleProp.make_shelf(86), -6.75, f2, -1.0, PI * 0.5)
	_place_prop(DestructibleProp.make_lamp(), -6.55, f2, -4.4, 0.0)
	# Склад-серверная (справа сзади)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_METAL_DARK, DestructibleProp.C_METAL), 1.6, f2, -4.64, 0.0)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_METAL_DARK, DestructibleProp.C_METAL), 3.0, f2, -4.64, 0.0)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_METAL_DARK, DestructibleProp.C_METAL), 4.4, f2, -4.64, 0.0)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_METAL_DARK, DestructibleProp.C_METAL), 5.8, f2, -4.64, 0.0)
	_place_prop(DestructibleProp.make_shelf(87), 6.75, f2, -1.6, -PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.62, 23), 1.3, f2, -1.2, 0.2)
	_place_prop(DestructibleProp.make_crate(0.55, 24), 2.0, f2, -0.75, -0.25)
	# Лаунж (слева спереди): диван, ТВ, столик, стеллаж, холодильник
	_place_prop(DestructibleProp.make_sofa(DestructibleProp.C_TEAL, DestructibleProp.C_YELLOW), -5.0, f2, 1.55, 0.0)
	_place_prop(DestructibleProp.make_table(1.2, 0.55, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), -5.0, f2, 2.9, 0.0)
	_place_prop(DestructibleProp.make_tv(), -5.0, f2, 4.72, PI)
	_place_prop(DestructibleProp.make_shelf(88), -6.75, f2, 2.6, PI * 0.5)
	_place_prop(DestructibleProp.make_fridge(), -6.58, f2, 4.58, 0.0)
	_place_prop(DestructibleProp.make_lamp(), -6.65, f2, 1.2, 0.0)
	# Рабочие места в центре и ящики у лестницы
	_place_prop(DestructibleProp.make_table(1.5, 0.6, DestructibleProp.C_WOOD, DestructibleProp.C_YELLOW), -2.7, f2, 1.45, 0.0)
	_place_prop(DestructibleProp.make_table(1.5, 0.6, DestructibleProp.C_WOOD, DestructibleProp.C_YELLOW), -2.7, f2, 3.85, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), -2.7, f2, 2.2, PI)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), -2.7, f2, 3.1, 0.0)
	_place_prop(DestructibleProp.make_crate(0.62, 25), -1.1, f2, 4.55, 0.2)
	_place_prop(DestructibleProp.make_crate(0.62, 26), 3.2, f2, 1.0, 0.2)

	# свет: холодный офисный + синеватый в серверных + неон вывески
	_add_room_light(-4.0, 2.9, 2.6, 0.85, 7.5, Color(0.92, 0.95, 1.0))
	_add_room_light(2.4, 2.9, 3.0, 0.8, 7.0, Color(0.92, 0.95, 1.0))
	_add_room_light(-3.2, 2.9, -2.6, 0.9, 8.0, Color(0.9, 0.95, 1.0))
	_add_room_light(3.8, 2.9, -2.6, 0.9, 7.0, Color(0.45, 0.68, 1.0))
	_add_room_light(-3.4, 5.7, -2.5, 0.85, 7.5, Color(0.9, 0.95, 1.0))
	_add_room_light(3.6, 5.7, -2.6, 0.85, 7.0, Color(0.45, 0.68, 1.0))
	_add_room_light(-4.8, 5.7, 2.6, 0.85, 7.5, Color(1.0, 0.86, 0.72))
	_add_room_light(1.2, 5.75, 3.3, 0.85, 6.5, Color(0.85, 0.9, 1.0))
	_add_room_light(4.8, 5.75, 4.3, 0.7, 5.0, Color(0.85, 0.9, 1.0))
	_add_room_light(0.0, 11.4, 3.2, 2.0, 13.0, Color(0.4, 0.85, 1.0))
	_add_room_light(-2.2, 9.0, 3.0, 1.1, 9.0, Color(1.0, 0.42, 0.72))
	_add_room_light(2.2, 9.0, 3.0, 1.1, 9.0, Color(1.0, 0.42, 0.72))


# ====================================================================== КАРТА 5: СКЛАД НА СВАЯХ (ЗАКАЗ №5)
# Строится в конец файла, чтобы не трогать существующие карты.

func _build_map_warehouse() -> void:
	house_w = 30
	house_d = 22
	grid_pos = Vector3(-7.5, 0.0, -5.5)
	voxel.position = grid_pos
	floor_tops = [0.5, 3.5]
	porch_depth = 4
	spawn_point = Vector3(0.0, 0.06, 16.2)
	spawn_yaw = 0.0
	var W := 30
	var D := 22
	var roof_base := 12
	var deck: int = VoxelMaterials.Mat.DECK
	var wood: int = VoxelMaterials.Mat.WOOD
	var wood_dark: int = VoxelMaterials.Mat.WOOD_DARK
	var concrete: int = VoxelMaterials.Mat.CONCRETE
	voxel.counting_house = true

	_build_shell(W, D, roof_base, wood_dark, deck, [0, 6], [deck, deck])
	_add_plinth(W, D, concrete)
	# Вертикальные рёбра-пилоны по фасаду и бокам — ангар из дерева и балок.
	for px in [4, 5, 10, 15, 16, 20, 21, 26]:
		for y in range(0, roof_base):
			voxel.set_cell(Vector3i(int(px), y, D - 1), deck)
			voxel.set_cell(Vector3i(int(px), y, 0), deck)
	for pz in [3, 4, 10, 11, 16, 17]:
		for y in range(0, roof_base):
			voxel.set_cell(Vector3i(0, y, int(pz)), deck)
			voxel.set_cell(Vector3i(W - 1, y, int(pz)), deck)
	# Пояс-балка под перекрытием антресоли.
	for x in range(0, W):
		voxel.set_cell(Vector3i(x, 5, 0), deck)
		voxel.set_cell(Vector3i(x, 5, D - 1), deck)
	for z in range(0, D):
		voxel.set_cell(Vector3i(0, 5, z), deck)
		voxel.set_cell(Vector3i(W - 1, 5, z), deck)

	# Перегородка первого этажа с двумя широкими проёмами (2.5 м каждый).
	voxel.fill_box(Vector3i(1, 1, 11), Vector3i(W - 2, 5, 11), wood)
	voxel.carve_box(Vector3i(4, 1, 11), Vector3i(8, 4, 11), 0)
	voxel.carve_box(Vector3i(19, 1, 11), Vector3i(23, 4, 11), 0)

	# Лестница на антресоль (x=13..14, z=3..8).
	_stairs_fill(13, 14, 3, 1, deck)
	_carve_stair_hole(13, 14, 3, 6)

	# Широкие ворота (2 м) с рамой и погрузочной площадкой-крыльцом.
	_add_door(W, D, 12, deck, 4)
	voxel.fill_box(Vector3i(10, 0, D), Vector3i(17, 0, D + porch_depth - 1), concrete)
	# Столбы навеса над погрузочной площадкой.
	for cx in [10, 17]:
		for y in range(1, 6):
			voxel.set_cell(Vector3i(int(cx), y, D + porch_depth - 1), deck)
	voxel.fill_box(Vector3i(10, 6, D), Vector3i(17, 6, D + porch_depth - 1), VoxelMaterials.Mat.ROOF)

	# Световые окна-ленты на двух уровнях.
	var front_lo: Array = [2, 7, 18, 23]
	var front_hi: Array = [2, 7, 12, 18, 23]
	var side_starts: Array = [6, 13, 18]
	for base_y in [0, 6]:
		var wy: int = int(base_y) + 2
		var sy: int = int(base_y) + 1
		var fx: Array = front_lo if int(base_y) == 0 else front_hi
		_window_row_z(D - 1, fx, wy)
		_sill_row_z(D, fx, sy, deck)
		_window_row_z(0, fx, wy)
		_sill_row_z(-1, fx, sy, deck)
		_window_row_x(0, side_starts, wy)
		_sill_row_x(-1, side_starts, sy, deck)
		_window_row_x(W - 1, side_starts, wy)
		_sill_row_x(W, side_starts, sy, deck)

	_build_gable_roof(W, D, roof_base, VoxelMaterials.Mat.ROOF, deck, 8, 10)

	# Сваи: сзади склад стоит на сваях у воды, спереди — декоративные подпорки у стен.
	for cx in [1, 5, 9, 14, 19, 23, 28]:
		for y in range(0, 4):
			voxel.set_cell(Vector3i(int(cx), y, -1), wood_dark)
	for cx in [1, 5, 9, 14, 19, 23, 28]:
		for y in range(0, 1):
			voxel.set_cell(Vector3i(int(cx), y, D), wood_dark)
	voxel.counting_house = false

	# --- Двор и вода за складом ---
	_build_fence(-18.0, 18.0, -9.0, 19.0)
	_add_path(8.3, 19.2, 9)
	_add_ground_slab(7.6, 12.9, 7.2, 5.6, concrete, Color(0.78, 0.76, 0.7), 0.035)
	_add_raised_step(0.0, 8.2, 3.8, 0.62, 0.23, concrete, Color(0.84, 0.84, 0.88))
	# Тёмная «вода» за задним двором.
	_add_ground_slab(0.0, -13.2, 36.0, 8.0, VoxelMaterials.Mat.TILE, Color(0.2, 0.38, 0.56), 0.02)

	_add_tree(-15.6, 15.8, 5, 31)
	_add_tree(15.2, 16.4, 4, 32, 2.45)
	_add_tree(-15.4, -7.6, 5, 33)
	_add_tree(15.6, -7.2, 6, 34)
	_add_tree(-11.4, 4.4, 4, 35, 2.5)
	_add_tree(11.2, 4.2, 5, 36)
	_add_bush(-5.0, 8.8, 31, 1.2)
	_add_bush(5.0, 8.8, 32, 1.2)
	_add_bush(-14.6, -8.8, 33, 1.35)
	_add_bush(14.4, -9.0, 34, 1.3)

	var forbidden: Array = [
		Rect2(-8.6, -6.2, 17.2, 14.2),
		Rect2(-1.0, 7.8, 2.0, 12.0),
		Rect2(4.0, 10.0, 7.2, 6.2),
		Rect2(1.1, 9.3, 3.8, 3.8),
		Rect2(-8.3, 10.2, 3.8, 3.8),
		Rect2(4.5, 14.1, 3.8, 3.8),
		Rect2(-12.2, 3.4, 1.8, 1.8),
		Rect2(-13.5, -4.4, 3.8, 3.8),
		Rect2(-14.3, 6.4, 3.8, 3.8),
		Rect2(9.6, 1.6, 3.8, 3.8),
		Rect2(11.4, 5.6, 1.8, 1.8),
		Rect2(11.2, -4.8, 3.8, 3.8),
		Rect2(-1.6, -9.8, 3.8, 3.8),
		Rect2(2.9, -9.6, 3.8, 3.8),
	]
	_add_grass_and_flowers(707, -17.5, 17.5, -8.5, 18.5, forbidden)
	_place_boost_layout(WAREHOUSE_BOOSTS)

	# Уличный реквизит: штабеля ящиков и бочки во дворе.
	_place_prop(DestructibleProp.make_crate(0.78, 1), 4.4, 0.0, 9.3, 0.15)
	_place_prop(DestructibleProp.make_crate(0.62, 2), 5.15, 0.0, 9.55, -0.3)
	_place_prop(DestructibleProp.make_crate(0.66, 3), 4.7, 0.0, 10.15, 0.35)
	_place_prop(DestructibleProp.make_barrel(), 6.5, 0.0, 9.7, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 6.65, 0.0, 10.5, 0.0)
	_place_prop(DestructibleProp.make_barrel(), -9.6, 0.0, 9.0, 0.0)
	_place_prop(DestructibleProp.make_crate(0.72, 4), -10.3, 0.0, 8.2, 0.25)
	_place_prop(DestructibleProp.make_bench(), 2.1, 0.0, 8.7, 0.0)
	_place_prop(DestructibleProp.make_mailbox(), 2.2, 0.0, 18.2, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 10.6, 0.0, -8.2, 0.0)
	_place_prop(DestructibleProp.make_barrel(), -10.4, 0.0, -8.0, 0.0)

	_furnish_warehouse()


func _furnish_warehouse() -> void:
	var f1 := 0.5
	var f2 := 3.5
	# ================= ПЕРВЫЙ ЭТАЖ =================
	# Передняя половина (z 0.5..5.0): проход от ворот к обоим проёмам перегородки свободен.
	_place_prop(DestructibleProp.make_shelf(101), 6.6, f1, 4.6, -PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(102), 6.6, f1, 3.0, -PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.78, 11), 5.4, f1, 4.35, 0.15)
	_place_prop(DestructibleProp.make_crate(0.66, 12), 4.65, f1, 4.5, -0.2)
	_place_prop(DestructibleProp.make_crate(0.7, 13), 5.15, f1, 3.55, 0.4)
	_place_prop(DestructibleProp.make_barrel(), -6.55, f1, 4.55, 0.0)
	_place_prop(DestructibleProp.make_barrel(), -6.6, f1, 3.75, 0.0)
	_place_prop(DestructibleProp.make_barrel(), -5.8, f1, 4.75, 0.0)
	_place_prop(DestructibleProp.make_crate(0.72, 14), -5.7, f1, 3.4, 0.3)
	_place_prop(DestructibleProp.make_crate(0.62, 15), -6.3, f1, 2.7, -0.15)
	_place_prop(DestructibleProp.make_lamp(), 1.14, f1, 4.35, 0.0)
	# Задняя половина (z -5.0..0.0): стол-конторка, стеллажи и ящики; зона лестницы (x -1.6..1.1, z -4.4..0.6) свободна.
	_place_prop(DestructibleProp.make_table(1.8, 0.8, DestructibleProp.C_WOOD, DestructibleProp.C_YELLOW), 3.4, f1, -2.2, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), 2.95, f1, -1.45, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), 3.85, f1, -1.45, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), 3.4, f1, -3.05, PI)
	_place_prop(DestructibleProp.make_shelf(103), 6.6, f1, -1.4, -PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(104), 6.6, f1, -3.7, -PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.72, 16), 5.6, f1, -4.5, 0.2)
	_place_prop(DestructibleProp.make_crate(0.62, 17), 4.85, f1, -4.55, -0.25)
	_place_prop(DestructibleProp.make_barrel(), 5.5, f1, -3.0, 0.0)
	_place_prop(DestructibleProp.make_shelf(105), -6.6, f1, -1.2, PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(106), -6.6, f1, -3.6, PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.78, 18), -5.4, f1, -4.4, 0.3)
	_place_prop(DestructibleProp.make_crate(0.66, 19), -4.6, f1, -4.45, -0.15)
	_place_prop(DestructibleProp.make_barrel(), -3.3, f1, -4.1, 0.0)
	_place_prop(DestructibleProp.make_washer(), 1.95, f1, -4.62, 0.0)
	_place_prop(DestructibleProp.make_crate(0.7, 20), 1.95, f1, -3.6, 0.25)

	# ================= АНТРЕСОЛЬ (2 ЭТАЖ) =================
	# Зона выхода с лестницы: x -1.5..1.0, z -1.2..0.6 — свободна.
	_place_prop(DestructibleProp.make_shelf(107), -6.6, f2, -3.4, PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(108), -6.6, f2, 4.6, PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(109), 6.6, f2, 4.6, -PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.78, 21), -5.2, f2, -3.5, 0.2)
	_place_prop(DestructibleProp.make_crate(0.66, 22), -4.4, f2, -3.7, -0.3)
	_place_prop(DestructibleProp.make_crate(0.7, 23), -5.5, f2, 2.1, 0.3)
	_place_prop(DestructibleProp.make_table(1.8, 0.8, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), 3.9, f2, 2.6, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_PINK), 3.4, f2, 1.85, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), 4.4, f2, 1.85, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 5.7, f2, 4.25, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 5.75, f2, 3.45, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 5.0, f2, 4.55, 0.0)
	_place_prop(DestructibleProp.make_sofa(DestructibleProp.C_RED, DestructibleProp.C_YELLOW), 2.6, f2, -3.4, PI)
	_place_prop(DestructibleProp.make_table(1.2, 0.55, DestructibleProp.C_WOOD, DestructibleProp.C_TEAL), 2.6, f2, -4.4, 0.0)
	_place_prop(DestructibleProp.make_crate(0.72, 24), 4.9, f2, -4.4, 0.25)
	_place_prop(DestructibleProp.make_lamp(), -3.0, f2, 4.45, 0.0)
	_place_prop(DestructibleProp.make_lamp(), 1.25, f2, -3.7, 0.0)

	# Свет: тёплые лампы под перекрытием и на антресоли.
	_add_room_light(3.6, 2.75, 2.4, 0.85, 8.0, Color(1.0, 0.82, 0.62))
	_add_room_light(-3.4, 2.75, 2.4, 0.8, 8.0, Color(1.0, 0.82, 0.62))
	_add_room_light(3.6, 2.75, -2.4, 0.8, 8.0, Color(0.95, 0.8, 0.62))
	_add_room_light(-3.4, 2.75, -2.4, 0.85, 8.0, Color(1.0, 0.82, 0.62))
	_add_room_light(3.6, 5.75, 2.4, 0.85, 8.0, Color(1.0, 0.84, 0.66))
	_add_room_light(-3.4, 5.75, 2.4, 0.8, 8.0, Color(1.0, 0.84, 0.66))
	_add_room_light(3.4, 5.75, -2.6, 0.8, 8.0, Color(1.0, 0.8, 0.6))
	_add_room_light(-3.4, 5.75, -2.6, 0.8, 8.0, Color(1.0, 0.8, 0.6))


# ====================================================================== КАРТА 6: ЗАВОД «ГУДРОН» (ЗАКАЗ №6)

func _build_map_factory() -> void:
	# ПРОМЫШЛЕННЫЙ ЦЕХ 17×12 м: два этажа, большой зал с эстакадой-перегородкой, две лестницы,
	# диспетчерская со стеклянной стеной и склад-кладовка на втором этаже, цистерны и труба на крыше.
	house_w = 34
	house_d = 24
	grid_pos = Vector3(-8.5, 0.0, -6.0)
	voxel.position = grid_pos
	floor_tops = [0.5, 3.5]
	porch_depth = 4
	spawn_point = Vector3(0.0, 0.06, 15.6)
	spawn_yaw = 0.0
	var W := 34
	var D := 24
	var roof_base := 12
	var floor_cells := [0, 6]
	var brick_dark: int = VoxelMaterials.Mat.BRICK_DARK
	var concrete: int = VoxelMaterials.Mat.CONCRETE
	var glass: int = VoxelMaterials.Mat.GLASS
	var tile: int = VoxelMaterials.Mat.TILE
	var roof_m: int = VoxelMaterials.Mat.ROOF
	var deck: int = VoxelMaterials.Mat.DECK
	var wood_dark: int = VoxelMaterials.Mat.WOOD_DARK
	var plaster: int = VoxelMaterials.Mat.PLASTER
	var stone: int = VoxelMaterials.Mat.STONE
	voxel.counting_house = true

	_build_shell(W, D, roof_base, brick_dark, concrete, floor_cells, [concrete, concrete])
	_add_plinth(W, D, stone)

	# Ленты остекления по периметру: кирпичные простенки через каждые 4 блока.
	for fc_any in floor_cells:
		var fc: int = int(fc_any)
		for k in 3:
			var wy: int = fc + 2 + k
			for x in range(2, W - 2):
				if x % 4 != 1:
					voxel.set_cell(Vector3i(x, wy, D - 1), glass)
					voxel.set_cell(Vector3i(x, wy, 0), glass)
			for z in range(2, D - 2):
				if z % 4 != 1:
					voxel.set_cell(Vector3i(0, wy, z), glass)
					voxel.set_cell(Vector3i(W - 1, wy, z), glass)
		# плиточный пол в передней конторе и проходе
		voxel.fill_box(Vector3i(1, fc, 12), Vector3i(W - 2, fc, D - 2), tile)

	# --- Первый этаж: поперечная стена z=12 (мир z 0.0..0.5) с тремя широкими проёмами ---
	voxel.fill_box(Vector3i(1, 1, 12), Vector3i(W - 2, 5, 12), plaster)
	for op in [[5, 8], [14, 19], [25, 28]]:
		voxel.carve_box(Vector3i(int(op[0]), 1, 12), Vector3i(int(op[1]), 4, 12), 0)

	# --- Две лестницы на второй этаж: задняя левая (x 3..4, z 3..8) и передняя правая (x 29..30, z 14..19) ---
	_stairs_fill(3, 4, 3, 1, deck)
	voxel.carve_box(Vector3i(2, 6, 2), Vector3i(5, 6, 7), 0)
	_stairs_fill(29, 30, 14, 1, deck)
	voxel.carve_box(Vector3i(28, 6, 13), Vector3i(31, 6, 18), 0)

	# --- Второй этаж: диспетчерская со стеклянной стеной (слева спереди) и склад-кладовка (справа сзади) ---
	# стеклянная стена x=15 (мир x -1.0..-0.5) с дверным проёмом z=16..17 (мир z 2.0..3.0)
	voxel.fill_box(Vector3i(15, 7, 12), Vector3i(15, 11, 15), glass)
	voxel.fill_box(Vector3i(15, 7, 18), Vector3i(15, 11, 22), glass)
	voxel.carve_box(Vector3i(15, 7, 16), Vector3i(15, 10, 17), 0)
	# низкий бортик со стороны цеха (z=12), чтобы диспетчерская просматривалась насквозь
	voxel.fill_box(Vector3i(1, 7, 12), Vector3i(14, 7, 12), plaster)
	# кладовка: стены z=9 (мир z -1.5..-1.0) и x=20 (мир x 1.5..2.0), дверь в стене x=20 на z=4..5
	voxel.fill_box(Vector3i(20, 7, 9), Vector3i(32, 11, 9), plaster)
	voxel.fill_box(Vector3i(20, 7, 1), Vector3i(20, 11, 9), plaster)
	voxel.carve_box(Vector3i(20, 7, 4), Vector3i(20, 10, 5), 0)

	# --- Вход: широкие ворота-дверь (2 м), бетонное крыльцо и стальной навес на колоннах ---
	_add_door(W, D, 15, roof_m, 4)
	voxel.fill_box(Vector3i(12, 0, D), Vector3i(21, 0, D + porch_depth - 1), concrete)
	for cx in [12, 21]:
		for y in range(1, 6):
			voxel.set_cell(Vector3i(int(cx), y, D + porch_depth - 1), roof_m)
	voxel.fill_box(Vector3i(12, 6, D), Vector3i(21, 6, D + porch_depth - 1), roof_m)
	# вентиляционная решётка над воротами
	for vx in range(14, 20, 2):
		for y in [7, 8]:
			voxel.set_cell(Vector3i(vx, y, D - 1), deck)

	# --- Крыша: плоская, с парапетом, стеклянными фонарями, цистернами и трубой ---
	voxel.fill_box(Vector3i(0, roof_base, 0), Vector3i(W - 1, roof_base, D - 1), roof_m)
	for x in range(0, W):
		for y in [roof_base + 1, roof_base + 2]:
			voxel.set_cell(Vector3i(x, int(y), 0), brick_dark)
			voxel.set_cell(Vector3i(x, int(y), D - 1), brick_dark)
	for z in range(0, D):
		for y in [roof_base + 1, roof_base + 2]:
			voxel.set_cell(Vector3i(0, int(y), z), brick_dark)
			voxel.set_cell(Vector3i(W - 1, int(y), z), brick_dark)
	for xx in [0, W - 1]:
		for zz in [0, D - 1]:
			for y2 in [roof_base + 1, roof_base + 2]:
				voxel.set_cell(Vector3i(xx, int(y2), zz), concrete)
	# стеклянные фонари (световые проёмы) в кровле
	voxel.fill_box(Vector3i(6, roof_base, 7), Vector3i(9, roof_base, 16), glass)
	voxel.fill_box(Vector3i(22, roof_base, 6), Vector3i(25, roof_base, 15), glass)
	# цистерна №1 (слева сзади)
	voxel.fill_box(Vector3i(4, 13, 3), Vector3i(8, 16, 7), concrete)
	voxel.fill_box(Vector3i(4, 15, 3), Vector3i(8, 15, 7), deck)
	voxel.fill_box(Vector3i(5, 17, 4), Vector3i(7, 17, 6), deck)
	for cy in range(13, 17):
		for cc in [Vector2i(4, 3), Vector2i(8, 3), Vector2i(4, 7), Vector2i(8, 7)]:
			voxel.carve_box(Vector3i(cc.x, cy, cc.y), Vector3i(cc.x, cy, cc.y), 0)
	# цистерна №2 (поменьше, рядом)
	voxel.fill_box(Vector3i(10, 13, 4), Vector3i(13, 16, 7), deck)
	voxel.fill_box(Vector3i(10, 15, 4), Vector3i(13, 15, 7), concrete)
	voxel.fill_box(Vector3i(11, 17, 5), Vector3i(12, 17, 6), concrete)
	for cy in range(13, 18):
		for cc in [Vector2i(10, 4), Vector2i(13, 4), Vector2i(10, 7), Vector2i(13, 7)]:
			voxel.carve_box(Vector3i(cc.x, cy, cc.y), Vector3i(cc.x, cy, cc.y), 0)
	# труба (справа сзади): кирпичный ствол с бандажами и бетонным оголовком
	voxel.fill_box(Vector3i(29, 12, 2), Vector3i(31, 26, 4), brick_dark)
	voxel.fill_box(Vector3i(29, 19, 2), Vector3i(31, 20, 4), deck)
	voxel.fill_box(Vector3i(29, 24, 2), Vector3i(31, 24, 4), concrete)
	voxel.fill_box(Vector3i(28, 27, 1), Vector3i(32, 27, 5), concrete)
	voxel.carve_box(Vector3i(30, 27, 3), Vector3i(30, 27, 3), 0)
	# вентиляционные короба и трубы на кровле
	for u in [[18, 4], [18, 13], [26, 16]]:
		voxel.fill_box(Vector3i(int(u[0]), 13, int(u[1])), Vector3i(int(u[0]) + 2, 14, int(u[1]) + 2), concrete)
		voxel.fill_box(Vector3i(int(u[0]), 15, int(u[1]) + 1), Vector3i(int(u[0]) + 2, 15, int(u[1]) + 1), deck)
	voxel.fill_box(Vector3i(14, 13, 19), Vector3i(23, 13, 19), deck)
	for px in [14, 18, 23]:
		voxel.fill_box(Vector3i(px, 13, 19), Vector3i(px, 14, 19), concrete)
	voxel.fill_box(Vector3i(19, 13, 19), Vector3i(20, 14, 21), deck)
	voxel.counting_house = false

	# --- Двор промзоны ---
	_build_fence(-19.5, 19.5, -9.5, 18.5)
	_add_path(8.7, 15.6, 17)
	_add_ground_slab(0.0, 10.4, 8.0, 5.0, concrete, Color(0.8, 0.82, 0.86), 0.035)
	_add_raised_step(0.0, 8.32, 5.2, 0.62, 0.23, concrete, Color(0.86, 0.88, 0.92))

	_add_tree(-16.4, 14.8, 5, 31)
	_add_tree(16.4, 15.2, 4, 32, 2.45)
	_add_tree(-16.6, -6.4, 5, 33)
	_add_tree(16.8, -6.2, 6, 34)
	_add_tree(-12.2, 6.4, 4, 35, 2.4)
	_add_tree(12.2, 6.2, 5, 36, 2.4)
	_add_bush(-4.8, 8.9, 31, 1.2)
	_add_bush(4.8, 8.9, 32, 1.2)
	_add_bush(-15.4, -8.0, 33, 1.35)
	_add_bush(15.6, -8.0, 34, 1.3)

	var forbidden: Array = [
		Rect2(-9.0, -6.4, 18.0, 14.9),          # цех + крыльцо
		Rect2(-1.0, 8.2, 2.0, 8.2),              # ступень и дорожка
		Rect2(-4.2, 8.8, 8.4, 6.0),              # бетонная площадка
		Rect2(1.9, 8.7, 3.8, 3.8),               # лужа впереди
		Rect2(-7.2, 10.3, 3.8, 3.8),             # батут впереди
		Rect2(3.4, 13.7, 3.8, 3.8),              # лёд впереди
		Rect2(-15.0, 2.6, 3.2, 2.6),             # плита слева
		Rect2(-15.4, -4.0, 3.8, 3.8),            # лужа слева
		Rect2(-16.4, 6.0, 3.8, 3.8),             # батут слева
		Rect2(12.8, 1.2, 3.8, 3.8),              # лёд справа
		Rect2(13.2, 5.4, 2.4, 2.4),              # плита справа
		Rect2(13.2, -4.6, 3.8, 3.8),             # батут справа
		Rect2(-1.6, -10.2, 3.8, 3.8),            # лужа сзади
		Rect2(-5.6, -9.2, 1.8, 1.8),             # плита сзади
		Rect2(2.9, -10.1, 3.8, 3.8),             # лёд сзади
		Rect2(9.8, -9.6, 2.6, 2.6),              # батут сзади-справа
		Rect2(-18.4, 13.6, 3.8, 3.8),            # дерево слева спереди
		Rect2(14.4, 14.0, 3.4, 3.4),             # дерево справа спереди
		Rect2(-18.6, -7.6, 3.6, 3.6),            # дерево слева сзади
		Rect2(14.8, -7.4, 3.6, 3.6),             # дерево справа сзади
		Rect2(-14.2, 5.2, 3.4, 2.8),             # дерево слева у цеха
		Rect2(10.2, 5.0, 3.4, 2.8),              # дерево справа у цеха
	]
	_add_grass_and_flowers(606, -19.0, 19.0, -9.0, 18.0, forbidden)
	_place_boost_layout(FACTORY_BOOSTS)

	# Уличный реквизит: бочки, ящики, лавки, урны.
	_place_prop(DestructibleProp.make_barrel(), 11.2, 0.0, 8.4, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 11.85, 0.0, 9.15, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 11.1, 0.0, 9.3, 0.0)
	_place_prop(DestructibleProp.make_crate(0.76, 1), 12.4, 0.0, 7.6, 0.2)
	_place_prop(DestructibleProp.make_crate(0.64, 2), -11.5, 0.0, 7.8, 0.1)
	_place_prop(DestructibleProp.make_crate(0.66, 3), -11.6, 0.0, 8.55, -0.25)
	_place_prop(DestructibleProp.make_barrel(), -12.4, 0.0, 9.0, 0.0)
	_place_prop(DestructibleProp.make_bench(), -8.2, 0.0, 9.4, 0.0)
	_place_prop(DestructibleProp.make_bench(), 9.2, 0.0, 10.7, 0.0)
	_place_prop(DestructibleProp.make_mailbox(), 2.2, 0.0, 15.4, 0.0)
	_place_prop(DestructibleProp.make_bin(), 9.2, 0.0, 6.7, 0.15)
	_place_prop(DestructibleProp.make_bin(Color(0.3, 0.36, 0.44)), 9.85, 0.0, 6.8, -0.1)
	_place_prop(DestructibleProp.make_barrel(), -6.2, 0.0, -8.0, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 6.4, 0.0, -8.0, 0.0)
	_place_prop(DestructibleProp.make_crate(0.7, 4), -12.0, 0.0, -7.8, 0.25)

	_furnish_factory()


func _furnish_factory() -> void:
	var f1 := 0.5
	var f2 := 3.5
	# ================= ПЕРВЫЙ ЭТАЖ: БОЛЬШОЙ ЦЕХ =================
	# Передняя половина (мир z 0.5..5.5): проход к воротам (x -2..2) свободен.
	_place_prop(DestructibleProp.make_shelf(201), -7.62, f1, 2.3, PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(202), -7.62, f1, 3.9, PI * 0.5)
	_place_prop(DestructibleProp.make_table(1.5, 0.8, DestructibleProp.C_WOOD, DestructibleProp.C_ORANGE), -5.0, f1, 3.3, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), -5.45, f1, 2.55, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), -4.55, f1, 2.55, 0.0)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_METAL_DARK, DestructibleProp.C_METAL), -7.4, f1, 4.95, 0.0)
	_place_prop(DestructibleProp.make_crate(0.68, 11), -3.1, f1, 4.7, 0.2)
	_place_prop(DestructibleProp.make_crate(0.6, 12), -2.5, f1, 4.85, -0.2)
	_place_prop(DestructibleProp.make_lamp(), -2.5, f1, 1.2, 0.0)
	# Правая часть передней половины (x 1.8..5.2): станки-«стиралки» и тара; зона лестницы B (x 5.5..7.5) свободна.
	_place_prop(DestructibleProp.make_washer(), 2.2, f1, 4.9, 0.0)
	_place_prop(DestructibleProp.make_washer(), 3.0, f1, 4.9, 0.0)
	_place_prop(DestructibleProp.make_crate(0.72, 13), 4.4, f1, 4.5, 0.15)
	_place_prop(DestructibleProp.make_crate(0.62, 14), 4.45, f1, 3.7, -0.25)
	_place_prop(DestructibleProp.make_barrel(), 2.5, f1, 2.7, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 3.15, f1, 2.15, 0.0)
	_place_prop(DestructibleProp.make_crate(0.66, 15), 4.9, f1, 1.7, 0.3)
	_place_prop(DestructibleProp.make_lamp(), 4.9, f1, 5.1, 0.0)
	# Задняя половина (мир z -5.5..0.0): зона лестницы A (x -7.5..-5.5, z -4.5..0) свободна.
	_place_prop(DestructibleProp.make_shelf(203), -7.62, f1, -0.9, PI * 0.5)
	_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_METAL_DARK, DestructibleProp.C_METAL), -4.85, f1, -5.12, 0.0)
	_place_prop(DestructibleProp.make_table(1.5, 0.8, DestructibleProp.C_WOOD, DestructibleProp.C_BLUE), -3.0, f1, -2.6, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), -3.5, f1, -3.3, PI)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), -2.5, f1, -3.3, PI)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_YELLOW), -3.0, f1, -1.85, 0.0)
	_place_prop(DestructibleProp.make_crate(0.72, 16), -2.2, f1, -4.7, 0.25)
	_place_prop(DestructibleProp.make_crate(0.62, 17), -2.9, f1, -4.8, -0.2)
	_place_prop(DestructibleProp.make_crate(0.6, 18), -1.5, f1, -4.5, 0.3)
	_place_prop(DestructibleProp.make_washer(), 4.1, f1, -4.75, 0.0)
	_place_prop(DestructibleProp.make_washer(), 5.0, f1, -4.75, 0.0)
	_place_prop(DestructibleProp.make_washer(), 5.9, f1, -4.75, 0.0)
	_place_prop(DestructibleProp.make_washer(), 6.8, f1, -4.75, 0.0)
	_place_prop(DestructibleProp.make_shelf(204), 7.62, f1, -2.2, -PI * 0.5)
	_place_prop(DestructibleProp.make_table(1.4, 0.7, DestructibleProp.C_WOOD, DestructibleProp.C_YELLOW), 4.4, f1, -2.3, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), 3.9, f1, -1.55, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), 4.9, f1, -1.55, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 3.0, f1, -3.6, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 3.2, f1, -2.8, 0.0)
	_place_prop(DestructibleProp.make_crate(0.66, 19), 6.0, f1, -1.8, 0.2)
	_place_prop(DestructibleProp.make_lamp(), 2.4, f1, -4.95, 0.0)

	# ================= ВТОРОЙ ЭТАЖ =================
	# Выход с лестницы A: (x -7.5..-5.5, z -2.0..0.0) и проход в проёме x -6..-4 свободны.
	_place_prop(DestructibleProp.make_shelf(205), -2.5, f2, 0.88, 0.0)
	_place_prop(DestructibleProp.make_crate(0.7, 21), -4.7, f2, -4.7, 0.2)
	_place_prop(DestructibleProp.make_crate(0.62, 22), -4.0, f2, -4.8, -0.2)
	_place_prop(DestructibleProp.make_crate(0.66, 23), -3.2, f2, -4.6, 0.3)
	_place_prop(DestructibleProp.make_barrel(), -1.5, f2, -4.2, 0.0)
	_place_prop(DestructibleProp.make_table(1.2, 0.7, DestructibleProp.C_WOOD, DestructibleProp.C_ORANGE), -1.6, f2, -2.2, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), -1.6, f2, -1.5, 0.0)
	# Диспетчерская (x -8..-1.0, z 0.5..5.5): столы с мониторами, стеллаж, холодильник, лампа.
	_place_prop(DestructibleProp.make_table(1.8, 0.8, DestructibleProp.C_WOOD, DestructibleProp.C_BLUE), -5.1, f2, 4.55, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), -5.8, f2, 3.8, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), -4.4, f2, 3.8, 0.0)
	_place_prop(DestructibleProp.make_tv(), -5.1, f2, 5.24, PI)
	_place_prop(DestructibleProp.make_table(1.4, 0.7, DestructibleProp.C_WOOD, DestructibleProp.C_TEAL), -5.1, f2, 1.7, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_YELLOW), -5.1, f2, 2.38, PI)
	_place_prop(DestructibleProp.make_shelf(206), -7.62, f2, 2.0, PI * 0.5)
	_place_prop(DestructibleProp.make_fridge(), -7.55, f2, 4.7, 0.0)
	_place_prop(DestructibleProp.make_crate(0.6, 24), -7.2, f2, 0.95, 0.2)
	_place_prop(DestructibleProp.make_lamp(), -1.9, f2, 4.95, 0.0)
	# Кладовая (x 2.0..8.0, z -5.5..-1.5): проход от двери (z -4..-3) свободен.
	_place_prop(DestructibleProp.make_shelf(207), 3.7, f2, -5.12, 0.0)
	_place_prop(DestructibleProp.make_shelf(208), 5.1, f2, -5.12, 0.0)
	_place_prop(DestructibleProp.make_shelf(209), 6.5, f2, -5.12, 0.0)
	_place_prop(DestructibleProp.make_shelf(210), 7.62, f2, -3.65, -PI * 0.5)
	_place_prop(DestructibleProp.make_crate(0.72, 25), 4.2, f2, -4.1, 0.2)
	_place_prop(DestructibleProp.make_crate(0.62, 26), 5.0, f2, -4.15, -0.2)
	_place_prop(DestructibleProp.make_crate(0.7, 27), 6.2, f2, -4.25, 0.25)
	_place_prop(DestructibleProp.make_barrel(), 6.6, f2, -2.45, 0.0)
	_place_prop(DestructibleProp.make_barrel(), 7.1, f2, -2.0, 0.0)
	# Центральный холл второго этажа (x -0.5..5.5, z 0.5..5.5): дверь диспетчерской и выход с лестницы B свободны.
	_place_prop(DestructibleProp.make_table(1.3, 0.7, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), 2.5, f2, 4.5, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_PINK), 2.0, f2, 3.85, 0.0)
	_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), 3.0, f2, 3.85, 0.0)
	_place_prop(DestructibleProp.make_crate(0.66, 28), 4.6, f2, 5.0, 0.2)
	_place_prop(DestructibleProp.make_crate(0.58, 29), 4.9, f2, 4.2, -0.25)
	_place_prop(DestructibleProp.make_barrel(), 1.3, f2, 1.0, 0.0)
	_place_prop(DestructibleProp.make_lamp(), 0.3, f2, 5.0, 0.0)

	# Свет: тёплые цеховые лампы внизу и наверху, холодный свет в диспетчерской, маяк на трубе.
	_add_room_light(-4.6, 2.8, 3.0, 0.78, 8.2, Color(1.0, 0.8, 0.58))
	_add_room_light(4.0, 2.8, 3.0, 0.72, 8.2, Color(1.0, 0.8, 0.58))
	_add_room_light(-4.2, 2.8, -2.8, 0.72, 8.0, Color(1.0, 0.76, 0.52))
	_add_room_light(4.2, 2.8, -2.8, 0.74, 8.0, Color(1.0, 0.76, 0.52))
	_add_room_light(-4.8, 5.75, 2.8, 0.72, 7.2, Color(0.86, 0.93, 1.0))
	_add_room_light(-4.4, 5.75, -2.8, 0.66, 7.0, Color(1.0, 0.8, 0.6))
	_add_room_light(4.0, 5.75, -3.0, 0.66, 7.0, Color(0.86, 0.93, 1.0))
	_add_room_light(2.6, 5.75, 3.2, 0.66, 6.8, Color(1.0, 0.82, 0.62))
	_add_room_light(0.0, 8.4, 0.6, 1.3, 12.0, Color(0.42, 0.8, 1.0))
	_add_room_light(7.5, 14.4, -3.5, 1.1, 9.0, Color(1.0, 0.32, 0.22))


# ====================================================================== КАРТА 7: БАШНЯ VIBESTREAM (ЗАКАЗ №7, ФИНАЛ)

func _build_map_tower() -> void:
	# VIBESTREAM TOWER: 10 этажей, 13×10 м, 30 м стен, плоская крыша с парапетом, короной,
	# неоновой вывеской VIBE TOWER и антенной (всего ~36 м). В ядре — лифт на 10 остановок.
	# На каждом этаже: две комнаты-студии сзади и лаунж спереди, лестница справа.
	house_w = 26
	house_d = 20
	grid_pos = Vector3(-6.5, 0.0, -5.0)
	voxel.position = grid_pos
	var floor_cells := [0, 6, 12, 18, 24, 30, 36, 42, 48, 54]
	floor_tops = [0.5, 3.5, 6.5, 9.5, 12.5, 15.5, 18.5, 21.5, 24.5, 27.5]
	porch_depth = 4
	spawn_point = Vector3(0.0, 0.06, 14.2)
	spawn_yaw = 0.0
	var W := 26
	var D := 20
	var roof_base := 60
	var conc: int = VoxelMaterials.Mat.CONCRETE
	var dark: int = VoxelMaterials.Mat.BRICK_DARK
	var glass: int = VoxelMaterials.Mat.GLASS
	var tile: int = VoxelMaterials.Mat.TILE
	var roof_m: int = VoxelMaterials.Mat.ROOF
	var wood: int = VoxelMaterials.Mat.WOOD
	var wood_dark: int = VoxelMaterials.Mat.WOOD_DARK
	var plaster: int = VoxelMaterials.Mat.PLASTER
	var stone: int = VoxelMaterials.Mat.STONE
	var deck: int = VoxelMaterials.Mat.DECK
	voxel.counting_house = true

	var floor_mats: Array = []
	for i in floor_cells.size():
		floor_mats.append(tile if i == 0 else conc)
	_build_shell(W, D, roof_base, dark, conc, floor_cells, floor_mats)
	_add_plinth(W, D, stone)

	# Стеклянные ленты фасада на всех 10 этажах (простенки через каждые 4 блока).
	for fc_any in floor_cells:
		var fc: int = int(fc_any)
		for k in 3:
			var wy: int = fc + 2 + k
			for x in range(2, W - 2):
				if x % 4 != 1:
					voxel.set_cell(Vector3i(x, wy, D - 1), glass)
					voxel.set_cell(Vector3i(x, wy, 0), glass)
			for z in range(2, D - 2):
				if z % 4 != 1:
					voxel.set_cell(Vector3i(0, wy, z), glass)
					voxel.set_cell(Vector3i(W - 1, wy, z), glass)

	# --- Этажи: перегородки задних комнат, полы коридоров, лестница и проёмы ---
	for fi in floor_cells.size():
		var fy: int = int(floor_cells[fi])
		# плиточный пол коридора (z=9..10) на верхних этажах; на первом — всё лобби
		if fi == 0:
			voxel.fill_box(Vector3i(1, fy, 9), Vector3i(24, fy, 18), tile)
		else:
			voxel.fill_box(Vector3i(1, fy, 9), Vector3i(24, fy, 10), tile)
		# задние комнаты слева (x 1..9) и справа (x 16..24); ядро лифта занимает x 10..15
		voxel.fill_box(Vector3i(1, fy + 1, 8), Vector3i(9, fy + 5, 8), plaster)
		voxel.fill_box(Vector3i(16, fy + 1, 8), Vector3i(24, fy + 5, 8), plaster)
		voxel.carve_box(Vector3i(4, fy + 1, 8), Vector3i(5, fy + 4, 8), 0)
		voxel.carve_box(Vector3i(18, fy + 1, 8), Vector3i(19, fy + 4, 8), 0)
		# лестница справа (z=12..17) — на всех этажах, кроме последнего; марши чередуются по двум секциям,
		# чтобы верхний марш не нависал над нижним и не перекрывал подъём (высота этажа 3 м).
		if fi < floor_cells.size() - 1:
			if fi % 2 == 0:
				_stairs_fill(20, 21, 12, fy + 1, wood)
				voxel.carve_box(Vector3i(19, fy + 6, 11), Vector3i(22, fy + 6, 16), 0)
			else:
				_stairs_fill(23, 24, 12, fy + 1, wood)
				voxel.carve_box(Vector3i(22, fy + 6, 11), Vector3i(24, fy + 6, 16), 0)

	# Входная группа: широкая дверь (2 м), плиточное крыльцо с навесом на колоннах.
	_add_door(W, D, 12, deck, 2)
	voxel.fill_box(Vector3i(10, 0, D), Vector3i(15, 0, D + porch_depth - 1), tile)
	for cx in [10, 15]:
		for y in range(1, 6):
			voxel.set_cell(Vector3i(int(cx), y, D + porch_depth - 1), dark)
	voxel.fill_box(Vector3i(10, 6, D), Vector3i(15, 6, D + porch_depth - 1), roof_m)

	# Плоская крыша, парапет, корона и шпиль-антенна.
	voxel.fill_box(Vector3i(0, roof_base, 0), Vector3i(W - 1, roof_base, D - 1), roof_m)
	for x in range(0, W):
		for y in [roof_base + 1, roof_base + 2]:
			voxel.set_cell(Vector3i(x, int(y), 0), conc)
			voxel.set_cell(Vector3i(x, int(y), D - 1), conc)
	for z in range(0, D):
		for y in [roof_base + 1, roof_base + 2]:
			voxel.set_cell(Vector3i(0, int(y), z), conc)
			voxel.set_cell(Vector3i(W - 1, int(y), z), conc)
	for xx in [0, W - 1]:
		for zz in [0, D - 1]:
			for y2 in [roof_base + 1, roof_base + 2]:
				voxel.set_cell(Vector3i(xx, int(y2), zz), dark)
	# корона башни: ступенчатое основание и антенна (верх ~36.5 м)
	voxel.fill_box(Vector3i(10, 61, 1), Vector3i(15, 63, 6), deck)
	voxel.fill_box(Vector3i(11, 64, 2), Vector3i(14, 64, 5), dark)
	voxel.fill_box(Vector3i(12, 62, 3), Vector3i(13, 71, 4), conc)
	voxel.fill_box(Vector3i(12, 65, 3), Vector3i(13, 65, 4), deck)
	voxel.fill_box(Vector3i(12, 68, 3), Vector3i(13, 68, 4), deck)
	voxel.fill_box(Vector3i(12, 72, 3), Vector3i(13, 72, 4), glass)
	_build_tower_sign(D - 1)
	# небольшие вентиляционные будки на кровле по углам
	voxel.fill_box(Vector3i(3, 61, 3), Vector3i(5, 62, 5), conc)
	voxel.fill_box(Vector3i(20, 61, 3), Vector3i(22, 62, 5), conc)
	# лифт на 10 остановок в бетонном ядре x=10..15, z=1..8; шахта x=11..14, z=3..6; дверь в z=8, x=12..13
	add_lift_tower()
	# тёмная рама дверного проёма лифта на каждом этаже
	for fc_any in floor_cells:
		var fc2: int = int(fc_any)
		for fy2 in [fc2 + 1, fc2 + 2, fc2 + 3, fc2 + 4, fc2 + 5]:
			voxel.set_cell(Vector3i(11, int(fy2), 8), deck)
			voxel.set_cell(Vector3i(14, int(fy2), 8), deck)
		for fx in range(11, 15):
			voxel.set_cell(Vector3i(fx, fc2 + 5, 8), deck)
	voxel.counting_house = false

	# --- Площадь перед башней ---
	_build_fence(-13.5, 13.5, -8.0, 17.0)
	_add_path(6.9, 14.0, 27)
	_add_ground_slab(0.0, 8.6, 7.6, 4.4, tile, Color(0.8, 0.84, 0.9), 0.035)
	_add_raised_step(0.0, 6.82, 4.2, 0.62, 0.23, stone, Color(0.86, 0.88, 0.92))
	_add_ground_slab(0.0, 11.8, 5.2, 3.6, conc, Color(0.62, 0.66, 0.78), 0.028)

	_add_tree(-11.4, 12.6, 4, 41, 2.4)
	_add_tree(11.4, 12.8, 4, 42, 2.4)
	_add_tree(-11.6, -6.2, 5, 43, 2.45)
	_add_tree(11.6, -6.2, 5, 44, 2.45)
	_add_bush(-3.6, 6.4, 41, 1.1)
	_add_bush(3.6, 6.4, 42, 1.1)
	_add_bush(-11.0, -7.0, 43, 1.25)
	_add_bush(11.0, -7.0, 44, 1.25)

	var forbidden: Array = [
		Rect2(-6.9, -5.4, 13.8, 11.9),          # башня + крыльцо
		Rect2(-1.0, 6.2, 2.0, 8.2),             # ступень и дорожка
		Rect2(-4.0, 6.6, 8.0, 5.6),             # плиты площади
		Rect2(0.8, 7.5, 3.4, 3.2),              # лужа
		Rect2(-6.6, 8.6, 3.8, 3.8),             # батут
		Rect2(4.4, 8.6, 2.8, 2.8),              # плита
		Rect2(-5.0, 12.2, 3.8, 3.8),            # лёд
		Rect2(-10.8, 3.2, 2.2, 2.2),            # плита слева
		Rect2(-11.8, -3.4, 3.8, 3.8),           # лужа слева
		Rect2(-11.4, 6.0, 3.4, 3.4),            # батут слева
		Rect2(9.2, 1.4, 2.4, 2.4),              # лёд справа
		Rect2(9.6, 5.8, 2.4, 2.4),              # плита справа
		Rect2(9.2, -4.4, 3.4, 3.4),             # батут справа
		Rect2(-1.8, -8.4, 3.6, 3.6),            # лужа сзади
		Rect2(-6.4, -7.8, 2.4, 2.4),            # плита сзади-слева
		Rect2(2.6, -8.2, 3.4, 3.4),             # лёд сзади-справа
		Rect2(-13.6, 10.6, 3.8, 3.8),           # дерево слева
		Rect2(9.8, 10.8, 3.8, 3.8),             # дерево справа
		Rect2(-13.8, -8.0, 3.8, 3.8),           # дерево сзади-слева
		Rect2(9.8, -8.0, 3.8, 3.8),             # дерево сзади-справа
	]
	_add_grass_and_flowers(707, -13.0, 13.0, -7.5, 16.5, forbidden)
	_place_boost_layout(TOWER_BOOSTS)

	# Уличный реквизит площади.
	_place_prop(DestructibleProp.make_bench(), -5.6, 0.0, 7.3, 0.0)
	_place_prop(DestructibleProp.make_bench(), 5.6, 0.0, 7.3, 0.0)
	_place_prop(DestructibleProp.make_mailbox(), 2.2, 0.0, 14.0, 0.0)
	_place_prop(DestructibleProp.make_bin(), 6.6, 0.0, 6.5, 0.15)
	_place_prop(DestructibleProp.make_bin(Color(0.3, 0.36, 0.44)), 7.15, 0.0, 6.6, -0.1)
	_place_prop(DestructibleProp.make_crate(0.66, 5), -7.2, 0.0, 6.0, 0.2)
	_place_prop(DestructibleProp.make_crate(0.58, 6), -7.3, 0.0, 5.3, -0.25)
	_place_prop(DestructibleProp.make_barrel(), 7.4, 0.0, 4.8, 0.0)

	_furnish_tower()


## Вывеска на крыше башни: каркас и два слова «VIBE» / «TOWER» из проектных блоков.
## Стоит в плоскости переднего парапета (z = D - 1), чтобы читаться с земли и из хаба.
func _build_tower_sign(z: int = 0) -> void:
	var frame: int = VoxelMaterials.Mat.ROOF
	var light: int = VoxelMaterials.Mat.TILE
	var warm: int = VoxelMaterials.Mat.BRICK
	# стойки и перекладины каркаса
	for px in [3, 22]:
		for y in range(61, 73):
			voxel.set_cell(Vector3i(px, y, z), frame)
	for y in [61, 66, 72]:
		for x in range(3, 23):
			voxel.set_cell(Vector3i(x, y, z), frame)
	var glyphs := {
		"V": ["101", "101", "101", "101", "010"],
		"I": ["111", "010", "010", "010", "111"],
		"B": ["110", "101", "110", "101", "110"],
		"E": ["111", "100", "110", "100", "111"],
		"T": ["111", "010", "010", "010", "010"],
		"O": ["111", "101", "101", "101", "111"],
		"W": ["101", "101", "101", "111", "101"],
		"R": ["110", "101", "110", "101", "101"],
	}
	_voxel_sign_word("VIBE", glyphs, 5, 70, z, light)
	_voxel_sign_word("TOWER", glyphs, 4, 65, z, warm)


func _furnish_tower() -> void:
	# ================= ЛОББИ (1 ЭТАЖ) =================
	_place_prop(DestructibleProp.make_sofa(DestructibleProp.C_BLUE, DestructibleProp.C_YELLOW), -4.5, 0.5, 3.85, 0.0)
	_place_prop(DestructibleProp.make_table(1.15, 0.55, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), -4.5, 0.5, 2.75, 0.0)
	_place_prop(DestructibleProp.make_shelf(301), -5.7, 0.5, 1.15, PI * 0.5)
	_place_prop(DestructibleProp.make_lamp(), -5.55, 0.5, 4.1, 0.0)
	_place_prop(DestructibleProp.make_crate(0.66, 31), -3.0, 0.5, 4.1, 0.2)
	_place_prop(DestructibleProp.make_counter("counter", DestructibleProp.C_PINK), 2.05, 0.5, 2.15, -PI * 0.5)
	_place_prop(DestructibleProp.make_shelf(302), 2.05, 0.5, 4.15, 0.0)
	_place_prop(DestructibleProp.make_crate(0.58, 32), 1.05, 0.5, 3.6, -0.2)
	_place_prop(DestructibleProp.make_lamp(), 1.25, 0.5, 1.15, 0.0)

	# ================= ЭТАЖИ 2–10: ДВЕ СТУДИИ СЗАДИ + ЛАУНЖ СПЕРЕДИ =================
	for fi in range(1, 10):
		var fy: float = 0.5 + 3.0 * float(fi)
		var seed_base: int = 310 + fi * 10
		# ---- левая комната (x -6.0..-1.5, z -4.5..-1.0), дверь z=-1.0, x -4.5..-3.5 ----
		if fi % 3 == 0:
			_place_prop(DestructibleProp.make_table(1.0, 0.55, DestructibleProp.C_WOOD, DestructibleProp.C_TEAL), -4.45, fy, -3.25, 0.0)
			_place_prop(DestructibleProp.make_chair(DestructibleProp.C_BLUE), -4.45, fy, -2.58, 0.0)
			_place_prop(DestructibleProp.make_shelf(seed_base), -5.68, fy, -1.9, PI * 0.5)
			_place_prop(DestructibleProp.make_lamp(), -2.1, fy, -4.05, 0.0)
		elif fi % 3 == 1:
			_place_prop(DestructibleProp.make_sofa(DestructibleProp.C_TEAL, DestructibleProp.C_YELLOW), -4.1, fy, -3.95, 0.0)
			_place_prop(DestructibleProp.make_table(1.0, 0.5, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), -4.1, fy, -2.72, 0.0)
			_place_prop(DestructibleProp.make_crate(0.6, seed_base + 1), -5.55, fy, -1.6, 0.2)
			_place_prop(DestructibleProp.make_lamp(), -2.05, fy, -2.0, 0.0)
		else:
			_place_prop(DestructibleProp.make_shelf(seed_base), -5.68, fy, -3.1, PI * 0.5)
			_place_prop(DestructibleProp.make_shelf(seed_base + 1), -5.68, fy, -1.7, PI * 0.5)
			_place_prop(DestructibleProp.make_crate(0.66, seed_base + 2), -2.5, fy, -3.85, 0.25)
			_place_prop(DestructibleProp.make_crate(0.58, seed_base + 3), -3.15, fy, -4.05, -0.2)
			_place_prop(DestructibleProp.make_lamp(), -2.0, fy, -2.05, 0.0)
		# ---- правая комната (x 1.5..6.0, z -4.5..-1.0), дверь z=-1.0, x 2.5..3.5 ----
		if fi % 3 == 0:
			_place_prop(DestructibleProp.make_shelf(seed_base + 4), 5.68, fy, -3.0, -PI * 0.5)
			_place_prop(DestructibleProp.make_crate(0.68, seed_base + 5), 4.5, fy, -3.95, 0.2)
			_place_prop(DestructibleProp.make_crate(0.6, seed_base + 6), 4.75, fy, -3.2, -0.25)
			_place_prop(DestructibleProp.make_lamp(), 2.05, fy, -4.05, 0.0)
		elif fi % 3 == 1:
			_place_prop(DestructibleProp.make_table(1.2, 0.6, DestructibleProp.C_WOOD, DestructibleProp.C_YELLOW), 4.6, fy, -2.85, 0.0)
			_place_prop(DestructibleProp.make_chair(DestructibleProp.C_PINK), 4.6, fy, -2.2, PI)
			_place_prop(DestructibleProp.make_fridge(), 5.6, fy, -4.15, 0.0)
			_place_prop(DestructibleProp.make_shelf(seed_base + 4), 5.68, fy, -1.7, -PI * 0.5)
			_place_prop(DestructibleProp.make_lamp(), 2.05, fy, -2.0, 0.0)
		else:
			_place_prop(DestructibleProp.make_wardrobe(DestructibleProp.C_DARK, DestructibleProp.C_METAL_DARK), 2.35, fy, -4.1, 0.0)
			_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), 4.95, fy, -3.4, -PI * 0.5)
			_place_prop(DestructibleProp.make_table(0.9, 0.5, DestructibleProp.C_WOOD, DestructibleProp.C_TEAL), 4.85, fy, -2.55, 0.0)
			_place_prop(DestructibleProp.make_lamp(), 5.5, fy, -1.65, 0.0)
		# ---- лаунж (x -6.0..3.0, z 1.0..4.5), проходы у лифта и лестницы свободны ----
		if fi % 2 == 0:
			_place_prop(DestructibleProp.make_sofa(DestructibleProp.C_PINK if fi % 4 == 0 else DestructibleProp.C_BLUE, DestructibleProp.C_YELLOW), -4.45, fy, 3.85, 0.0)
			_place_prop(DestructibleProp.make_table(1.15, 0.55, DestructibleProp.C_WOOD, DestructibleProp.C_TEAL), -4.45, fy, 2.75, 0.0)
			_place_prop(DestructibleProp.make_crate(0.62, seed_base + 7), -2.5, fy, 3.95, 0.2)
		else:
			_place_prop(DestructibleProp.make_table(1.4, 0.7, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), -4.5, fy, 3.4, 0.0)
			_place_prop(DestructibleProp.make_chair(DestructibleProp.C_TEAL), -5.1, fy, 4.2, -PI * 0.5)
			_place_prop(DestructibleProp.make_chair(DestructibleProp.C_YELLOW), -3.9, fy, 4.2, PI * 0.5)
			_place_prop(DestructibleProp.make_shelf(seed_base + 8), -5.68, fy, 1.9, PI * 0.5)
		_place_prop(DestructibleProp.make_lamp(), -2.15, fy, 1.35, 0.0)
		if fi == 9:
			# пентхаус: диван у панорамного окна, столик и лампа в правом углу лаунжа
			_place_prop(DestructibleProp.make_sofa(DestructibleProp.C_RED, DestructibleProp.C_YELLOW), 1.7, fy, 3.85, 0.0)
			_place_prop(DestructibleProp.make_table(0.9, 0.5, DestructibleProp.C_WOOD, DestructibleProp.C_PINK), 1.7, fy, 2.75, 0.0)
			_place_prop(DestructibleProp.make_lamp(), 2.4, fy, 1.35, 0.0)
		else:
			_place_prop(DestructibleProp.make_lamp(), 2.3, fy, 3.9, 0.0)

	# Свет: тёплое лобби, студии и лаунжи с холодными акцентами, неон короны.
	_add_room_light(-3.4, 2.75, 2.6, 0.82, 8.2, Color(1.0, 0.8, 0.56))
	_add_room_light(2.2, 2.75, 2.8, 0.76, 7.6, Color(0.86, 0.93, 1.0))
	for fi2 in range(1, 10):
		var ly: float = 0.5 + 3.0 * float(fi2) + 2.2
		var cool := fi2 % 2 == 0
		_add_room_light(-3.9, ly, -2.7, 0.68, 6.6, Color(1.0, 0.8, 0.58) if cool else Color(1.0, 0.84, 0.66))
		_add_room_light(3.9, ly, -2.7, 0.62, 6.4, Color(0.86, 0.93, 1.0) if cool else Color(1.0, 0.82, 0.62))
		_add_room_light(-3.3, ly, 2.6, 0.68, 7.2, Color(0.86, 0.93, 1.0) if cool else Color(1.0, 0.82, 0.62))
	# Неоновая подсветка короны и вывески (вверху башни).
	_add_room_light(0.0, 34.0, 5.2, 2.2, 16.0, Color(0.42, 0.84, 1.0))
	_add_room_light(-4.0, 33.2, 5.4, 1.5, 12.0, Color(1.0, 0.42, 0.72))
	_add_room_light(4.0, 33.2, 5.4, 1.5, 12.0, Color(1.0, 0.42, 0.72))


# ====================================================================== КАРТА 8: «ЛАЙНЕР VIBE-747» (САМОЛЁТ, ВЗЛЁТ И РАЗГЕРМЕТИЗАЦИЯ)

func _plane_section(z: float) -> Vector3:
	# Сечение фюзеляжа в q-клетках 0.25 м. Возвращает Vector3(hw, hv, cy):
	# клетка (qx,qy) внутри, если ((qx+0.5)/hw)^2 + ((qy+0.5-cy)/hv)^2 <= 1.
	# Полная секция — hw=15 (7.5 м — на 1 м шире прежнего), hv=10 (5.0 м), cy=13.5; нос qz=-80, хвост qz=+80.
	var hw := 15.0
	var hv := 10.0
	var cy := 13.5
	if z < -54.0:
		var f := clampf((z + 80.0) / 26.0, 0.0, 1.0)
		var s := sin(f * PI * 0.5)
		hw = 2.0 + 13.0 * s
		hv = 2.0 + 8.0 * s
		cy = 10.0 + 3.5 * s
	elif z > 54.0:
		var f2 := clampf((80.0 - z) / 26.0, 0.0, 1.0)
		var s2 := sin(f2 * PI * 0.5)
		hw = 2.0 + 13.0 * s2
		hv = 2.0 + 8.0 * s2
		cy = 16.0 - 2.5 * s2
	return Vector3(hw, hv, cy)


func _plane_inside(x: float, y: float, sec: Vector3) -> bool:
	var dx := (x + 0.5) / maxf(0.2, sec.x)
	var dy := ((y + 0.5) - sec.z) / maxf(0.2, sec.y)
	return dx * dx + dy * dy <= 1.0


func _plane_inside_inset(x: float, y: float, sec: Vector3) -> bool:
	# Внутренний объём за двумя слоями обшивки (0.5 м).
	var hw := sec.x - 2.0
	var hv := sec.y - 2.0
	if hw <= 0.5 or hv <= 0.5:
		return false
	var dx := (x + 0.5) / hw
	var dy := ((y + 0.5) - sec.z) / hv
	return dx * dx + dy * dy <= 1.0


func _plane_shell_mat(y: int, z: int) -> int:
	if y <= 8:
		return VoxelMaterials.Mat.CONCRETE
	if y >= 21:
		return VoxelMaterials.Mat.TILE
	if y == 12 or y == 13:
		# Тёмно-синяя ливрейная полоса вдоль иллюминаторов.
		return VoxelMaterials.Mat.WALLPAPER
	if y == 14:
		return VoxelMaterials.Mat.DECK
	if posmod(z, 12) == 0:
		# Шпангоуты-пояса каждые 3 м.
		return VoxelMaterials.Mat.TILE
	return VoxelMaterials.Mat.PLASTER


func _plane_inner_mat(y: int, z: int) -> int:
	if y <= 9:
		return VoxelMaterials.Mat.CONCRETE
	# Потолок и стены салона — светлые панели; каждые 4 м — шпангоут-пояс.
	if posmod(z, 16) == 0:
		return VoxelMaterials.Mat.TILE
	return VoxelMaterials.Mat.PLASTER


# ------------------------------------------------------------------ q-клетки 0.25 м (2×2×2 мелких вокселя)

func _pq_set(pv: VoxelWorld, x: int, y: int, z: int, mat: int) -> void:
	var s := PLANE_PQ
	pv.fill_fine_box(Vector3i(x * s, y * s, z * s), Vector3i(x * s + s - 1, y * s + s - 1, z * s + s - 1), mat)


func _pq_box(pv: VoxelWorld, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, mat: int) -> void:
	var s := PLANE_PQ
	pv.fill_fine_box(Vector3i(mini(x0, x1) * s, mini(y0, y1) * s, mini(z0, z1) * s), Vector3i(maxi(x0, x1) * s + s - 1, maxi(y0, y1) * s + s - 1, maxi(z0, z1) * s + s - 1), mat)


func _pq_clear_box(pv: VoxelWorld, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	var s := PLANE_PQ
	pv.clear_fine_box(Vector3i(mini(x0, x1) * s, mini(y0, y1) * s, mini(z0, z1) * s), Vector3i(maxi(x0, x1) * s + s - 1, maxi(y0, y1) * s + s - 1, maxi(z0, z1) * s + s - 1))


func _pq_has(pv: VoxelWorld, x: int, y: int, z: int) -> bool:
	var s := PLANE_PQ
	return pv.cells.has(Vector3i(x * s, y * s, z * s))


func _pq_breach(x: int, y: int, z: int) -> Vector3i:
	return Vector3i(floori(float(x) * 0.5), floori(float(y) * 0.5), floori(float(z) * 0.5))


func _pq_mark_breach(x: int, y: int, z: int) -> void:
	_plane_breach_blocks[_pq_breach(x, y, z)] = true


## Заполняет пустые клетки внутри сечения (перегородки, мебель), не задевая обшивку и стёкла.
func _pq_set_free(pv: VoxelWorld, x: int, y: int, z: int, mat: int) -> bool:
	if _pq_has(pv, x, y, z):
		return false
	if not _plane_inside(float(x), float(y), _plane_section(float(z))):
		return false
	_pq_set(pv, x, y, z, mat)
	return true


func _pq_fill_interior(pv: VoxelWorld, z: int, y0: int, y1: int, mat: int) -> void:
	for x in range(-13, 13):
		for y in range(y0, y1 + 1):
			_pq_set_free(pv, x, y, z, mat)


func _plane_wing_span_params(ax: int) -> Vector2:
	# [z_le, chord] крыла в q-клетках для расстояния ax от оси (ax=11..76).
	var t: float = clampf(float(ax - 11) / 65.0, 0.0, 1.0)
	var z_le: int = int(round(-10.0 + 24.0 * t))
	var chord: int = int(round(34.0 - 15.0 * t))
	return Vector2(float(z_le), float(chord))


func _plane_build_wing(pv: VoxelWorld, side: int) -> void:
	var M := VoxelMaterials.Mat
	for ax in range(11, 77):
		var qx := ax if side > 0 else -ax - 1
		var t: float = float(ax - 11) / 65.0
		var zp := _plane_wing_span_params(ax)
		var z_le := int(zp.x)
		var chord := int(zp.y)
		var th_max: int = maxi(1, int(round(4.0 - 2.7 * t)))
		for cz in range(z_le, z_le + chord):
			var f: float = (float(cz - z_le) + 0.5) / float(chord)
			var prof: float = pow(maxf(0.0, sin(PI * clampf(f, 0.03, 0.97))), 0.55)
			var th: int = clampi(int(round(float(th_max) * prof)), 1, th_max)
			var y_lo: int = 10 - int(floor(float(th) * 0.5))
			var y_hi: int = y_lo + th - 1
			for qy in range(y_lo, y_hi + 1):
				var mat := M.TILE
				if qy < y_hi and qy <= 10:
					mat = M.CONCRETE
				if f < 0.1:
					mat = M.TILE
				elif f > 0.8:
					# Закрылки, элероны и спойлеры: чередующиеся панели по размаху.
					mat = M.BRICK_DARK if (ax / 9) % 2 == 0 else M.DECK
				elif posmod(ax + cz, 17) == 0:
					mat = M.CONCRETE
				_pq_set(pv, qx, qy, cz, mat)
		# Законцовка-винглет: поднимается вверх на последних 4 q-секциях размаха.
		if ax >= 73:
			var wzp := _plane_wing_span_params(76)
			var zt0 := int(wzp.x + wzp.y) - 8
			for qy2 in range(11, 17):
				for cz2 in range(zt0, zt0 + 5):
					var mw := M.BRICK_DARK if qy2 < 15 else (M.DECK if qy2 == 16 else M.TILE)
					_pq_set(pv, qx, qy2, cz2, mw)


func _plane_build_stabilizer(pv: VoxelWorld, side: int) -> void:
	var M := VoxelMaterials.Mat
	for ax in range(4, 35):
		var qx := ax if side > 0 else -ax - 1
		var t: float = float(ax - 4) / 30.0
		var z_le: int = int(round(63.0 + 7.0 * t))
		var chord: int = int(round(16.0 - 6.0 * t))
		var th_max: int = maxi(1, int(round(2.8 - 1.7 * t)))
		for cz in range(z_le, z_le + chord):
			var f: float = (float(cz - z_le) + 0.5) / float(chord)
			var prof: float = pow(maxf(0.0, sin(PI * clampf(f, 0.04, 0.96))), 0.55)
			var th: int = clampi(int(round(float(th_max) * prof)), 1, th_max)
			var y_lo: int = 16 - int(floor(float(th) * 0.5))
			for qy in range(y_lo, y_lo + th):
				var mat := M.PLASTER if qy >= 16 else M.CONCRETE
				if f > 0.82:
					mat = M.BRICK_DARK
				elif f < 0.1 or qy >= 17:
					mat = M.TILE
				_pq_set(pv, qx, qy, cz, mat)


func _plane_build_fin(pv: VoxelWorld) -> void:
	var M := VoxelMaterials.Mat
	var z_te := 79
	for qy in range(23, 60):
		var f: float = float(qy - 23) / 36.0
		var z_le: int = int(round(55.0 + 19.0 * f))
		var half_th: int = 2 if f < 0.58 else 1
		for qx in range(-half_th, half_th):
			for qz in range(z_le, z_te + 1):
				var mat := M.PLASTER
				if f < 0.18:
					mat = M.WALLPAPER
				elif (qy >= 32 and qy <= 34) or (qy >= 46 and qy <= 47):
					mat = M.DECK
				elif qy >= 57:
					mat = M.TILE
				elif qz >= z_te - 4:
					mat = M.BRICK_DARK
				elif qz == z_le or qz == z_le + 1:
					mat = M.TILE
				elif posmod(qy + qz, 13) == 0:
					mat = M.TILE
				_pq_set(pv, qx, qy, qz, mat)
	# Золотая диагональная молния-эмблема на обоих бортах киля (декор снаружи, не гермообшивка).
	for i in 8:
		for qx2 in [-3, 2]:
			var yq := 35 + i
			var zq := 64 + i
			if zq >= int(round(55.0 + 19.0 * float(yq - 23) / 36.0)) and zq <= z_te:
				_pq_set(pv, qx2, yq, zq, M.DECK if i < 6 else M.TILE)


func _plane_build_engines(pv: VoxelWorld) -> void:
	var M := VoxelMaterials.Mat
	for side in [-1, 1]:
		for spec in [[30, 18, 3.6, 6.0], [46, 16, 3.0, 6.6]]:
			var ax: int = int(spec[0])
			var elen: int = int(spec[1])
			var er: float = float(spec[2])
			var cy_e: float = float(spec[3])
			var cx := (float(ax) + 0.5) if side > 0 else -(float(ax) + 0.5)
			var zp := _plane_wing_span_params(ax)
			var z0: int = int(zp.x) - 6
			var z1: int = z0 + elen - 1
			for qz in range(z0, z1 + 1):
				var kz: float = float(qz - z0) / float(maxi(1, elen - 1))
				var r_out: float = er * (1.0 - 0.16 * smoothstep(0.72, 1.0, kz))
				var r_in: float = maxf(1.4, r_out - 0.78)
				for qx in range(int(floor(cx - r_out - 0.6)), int(ceil(cx + r_out + 0.4)) + 1):
					for qy in range(int(floor(cy_e - r_out - 0.6)), int(ceil(cy_e + r_out + 0.4)) + 1):
						var dx: float = (float(qx) + 0.5) - cx
						var dy: float = (float(qy) + 0.5) - cy_e
						var d := sqrt(dx * dx + dy * dy)
						if d > r_out:
							continue
						if d > r_in:
							# Гондола: передняя кромка-обечайка, панели, теплозащита сзади.
							var mat := M.TILE
							if kz < 0.08:
								mat = M.DECK
							elif kz > 0.82:
								mat = M.BRICK_DARK
							elif absf(kz - 0.36) < 0.06 or absf(kz - 0.64) < 0.05:
								mat = M.WALLPAPER
							elif posmod(int(round(atan2(dy, dx) * 16.0)), 3) == 0:
								mat = M.PLASTER
							_pq_set(pv, qx, qy, qz, mat)
						elif kz <= 0.14:
							# Вентилятор: кок и лопатки.
							var mat2 := M.TILE
							if d <= 0.75:
								mat2 = M.DECK
							else:
								var ang := atan2(dy, dx) + PI
								var blade := int(floor(ang / (TAU / 14.0)))
								mat2 = M.BRICK_DARK if blade % 2 == 0 else M.TILE
							_pq_set(pv, qx, qy, qz, mat2)
						elif kz >= 0.88:
							# Выхлопной конус.
							if d <= r_in * 0.92:
								_pq_set(pv, qx, qy, qz, M.ROOF if d > 0.7 else M.BRICK_DARK)
			# Пилон над гондолой к нижней поверхности крыла.
			var pylon_x0: int = int(round(cx)) - 1
			var pylon_x1: int = int(round(cx)) + 1
			for qz2 in range(maxi(z0 + 2, int(zp.x) - 2), mini(z1 - 2, int(zp.x + zp.y) - 2)):
				for qx2 in range(pylon_x0, pylon_x1 + 1):
					for qy2 in range(8, 12):
						if not _pq_has(pv, qx2, qy2, qz2):
							_pq_set(pv, qx2, qy2, qz2, M.CONCRETE)


func _plane_build_gear_wheel(pv: VoxelWorld, cols: Array, zc: float, cy: float, radius: float) -> void:
	var M := VoxelMaterials.Mat
	for qx in cols:
		for qz in range(int(floor(zc - radius - 1.0)), int(ceil(zc + radius + 0.5))):
			for qy in range(0, int(ceil(cy + radius + 0.5))):
				var dz: float = (float(qz) + 0.5) - zc
				var dy: float = (float(qy) + 0.5) - cy
				var d := sqrt(dz * dz + dy * dy)
				if d > radius:
					continue
				var mat := M.ROOF
				if d <= radius * 0.48:
					mat = M.TILE if d <= radius * 0.24 else M.DECK
				_pq_set(pv, int(qx), qy, qz, mat)


func _plane_build_gear(pv: VoxelWorld) -> void:
	var M := VoxelMaterials.Mat
	# Носовая стойка: две пары колёс и стойка к низу фюзеляжа.
	_plane_build_gear_wheel(pv, [-3, -2], -48.0, 2.3, 2.25)
	_plane_build_gear_wheel(pv, [1, 2], -48.0, 2.3, 2.25)
	_pq_box(pv, -1, 4, -50, 0, 8, -49, M.DECK)
	_pq_box(pv, -3, 2, -50, 2, 4, -49, M.TILE)
	_pq_box(pv, -1, 3, -51, 0, 4, -48, M.TILE)
	# Основные стойки: по две двухколёсные тележки (4 колеса на борт), ниши и подкосы.
	for side in [-1, 1]:
		var cols_in: Array = [17, 18] if side > 0 else [-19, -18]
		var cols_w1: Array = [16, 17] if side > 0 else [-18, -17]
		var cols_w2: Array = [20, 21] if side > 0 else [-22, -21]
		for wzc in [8.0, 15.0]:
			_plane_build_gear_wheel(pv, cols_w1, wzc, 2.3, 2.25)
			_plane_build_gear_wheel(pv, cols_w2, wzc, 2.3, 2.25)
			_pq_box(pv, int(cols_in[0]), 2, int(wzc) - 4, int(cols_in[1]), 3, int(wzc) + 3, M.TILE)
		# Балка тележки и силовой подкос к крылу.
		_pq_box(pv, int(cols_in[0]), 3, 6, int(cols_in[1]), 4, 19, M.CONCRETE)
		_pq_box(pv, int(cols_in[0]), 5, 10, int(cols_in[1]), 8, 12, M.TILE)
		# Боковые подкосы-тяги (примыкают к балке тележки).
		for cx2 in [int(cols_in[0]) - 1, int(cols_in[1]) + 1]:
			_pq_box(pv, int(cx2), 4, 8, int(cx2), 4, 16, M.DECK)


## Ряды кресел по классам (q-колонка спинки). Бизнес 2+2 — шаг 2.0 м, кресла 0.75 м с оттоманами и
## консолями; комфорт 3+3 — шаг 1.5 м, бирюзовая ткань; эконом 3+3 — шаг 1.25 м, синяя ткань.
const PLANE_BIZ_ROWS := [-36, -28, -20]
const PLANE_COMFORT_ROWS := [-11, -5, 1, 7, 13]
const PLANE_ECON_ROWS := [19, 24, 29, 44, 49, 54]
const PLANE_SEAT_COLS_33 := [-12, -9, -6, 4, 7, 10]
const PLANE_DOOR_CLOSE_TIME := 2.2


## Центры иллюминаторов (q-колонка): ровно над подушкой своего ряда (rz-2), перед спинкой — кресла
## никогда не перекрывают окна, и у каждого ряда пассажиров своё окно.
func _plane_window_zs() -> Array:
	var out: Array = []
	for rz in PLANE_BIZ_ROWS:
		out.append(int(rz) - 2)
	for rz in PLANE_COMFORT_ROWS:
		out.append(int(rz) - 2)
	for rz in PLANE_ECON_ROWS:
		out.append(int(rz) - 2)
	return out


## Мелкая клетка 0.125 м (детализация кресел и кабины). overwrite=false — только в пустую клетку;
## overwrite=true — можно заменить ранее поставленную деталь, но не исходные стены/обшивку/пол (_cabin_keep).
func _pf_put(pv: VoxelWorld, fx: int, fy: int, fz: int, mat: int, overwrite: bool = false) -> bool:
	var c := Vector3i(fx, fy, fz)
	if pv.cells.has(c):
		if not overwrite or _cabin_keep.has(c):
			return false
	pv.cells[c] = mat
	return true


## Реалистичное пассажирское кресло из вокселей. x0 — левая q-колонка кресла, rz — q-колонка спинки
## (передняя сторона). Подушка — qy13 (0.5 м над полом), спинка — qy14..17, задняя оболочка — qz rz+1
## (столик, карман для журналов, экран), подлокотники — по бокам. Классы: economy (синяя ткань),
## comfort (бирюзовая ткань, «крылья» подголовника, экран), business (кожа, оттоман, консоль),
## cockpit (тёмно-синее кресло пилота с ремнями).
func _plane_build_seat(pv: VoxelWorld, x0: int, rz: int, cls: String = "economy") -> void:
	var M := VoxelMaterials.Mat
	var w: int = 3 if cls == "business" else 2
	var cdepth: int = 3 if cls == "business" else 2
	var zf: int = rz - cdepth
	var fab: int = M.FABRIC_BLUE
	var fab_hi: int = M.FABRIC_CREAM
	var shell: int = M.WALLPAPER
	var frame: int = M.ROOF
	var arm: int = M.TILE
	var pocket: int = M.DECK
	match cls:
		"comfort":
			fab = M.FABRIC_TEAL
			fab_hi = M.FABRIC_CREAM
			shell = M.TILE
			frame = M.ROOF
			arm = M.ROOF
			pocket = M.DECK
		"business":
			fab = M.LEATHER_TAN
			fab_hi = M.FABRIC_CREAM
			shell = M.WALLPAPER
			frame = M.ROOF
			arm = M.DECK
			pocket = M.DECK
		"cockpit":
			fab = M.FABRIC_BLUE
			fab_hi = M.FABRIC_CREAM
			shell = M.ROOF
			frame = M.DECK
			arm = M.ROOF
			pocket = M.ROOF
	# --- Силовой каркас, подушка и спинка ---
	for x in range(x0, x0 + w):
		for z in range(zf, rz + 1):
			_pq_set_free(pv, x, 12, z, frame)          # основание/ножки от пола
		for z in range(zf, rz):
			_pq_set_free(pv, x, 13, z, fab)            # мягкая подушка сиденья
		for y in range(14, 17):
			_pq_set_free(pv, x, y, rz, fab)            # спинка
		_pq_set_free(pv, x, 17, rz, fab_hi)            # подголовник в светлом чехле
		for y in range(12, 18):
			_pq_set_free(pv, x, y, rz + 1, shell)      # задняя оболочка (панель)
	# --- Бизнес: оттоман-продолжение сиденья впереди подушки ---
	if cls == "business":
		for x in range(x0, x0 + w):
			for z in [rz - 5, rz - 4]:
				_pq_set_free(pv, x, 12, z, frame)
				_pq_set_free(pv, x, 13, z, fab)
	# --- Подлокотники по бокам кресла (общие для соседних кресел) ---
	# У пилотских кресел оставляем только внешний подлокотник (со стороны борта): внутренний сужал бы
	# проход между центральным пультом и креслом так, что игрок не смог бы пройти в кабину.
	var arm_xs: Array = [x0 - 1, x0 + w]
	if cls == "cockpit":
		arm_xs = [x0 - 1] if (float(x0) + float(w) * 0.5) < 0.0 else [x0 + w]
	for ax in arm_xs:
		_pq_set_free(pv, ax, 14, zf, arm)
		_pq_set_free(pv, ax, 14, zf + 1, arm)
		_pq_set_free(pv, ax, 13, zf + 1, frame)
	# ================= МЕЛКАЯ ДЕТАЛИЗАЦИЯ 0.125 м =================
	var fx0: int = x0 * 2
	var fx1: int = (x0 + w) * 2 - 1
	var fzf: int = zf * 2
	var frz: int = rz * 2
	var frear: int = (rz + 1) * 2 + 1
	var mid_fx: int = fx0 + w - 1
	# Кант-окантовка подушки (светлая полоса по переднему краю сверху)
	for fx in range(fx0, fx1 + 1):
		_pf_put(pv, fx, 27, fzf, fab_hi, true)
	# Шов по центру подушки (у широких кресел бизнеса — двойной)
	if w >= 3:
		for fz in range(fzf + 1, frz - 1):
			_pf_put(pv, fx0 + 2, 27, fz, pocket, true)
			_pf_put(pv, fx0 + 3, 27, fz, pocket, true)
		for fx in range(fx0, fx1 + 1):
			_pf_put(pv, fx, 27, (rz - 5) * 2, fab_hi, true)
	else:
		for fz in range(fzf + 1, frz - 1):
			_pf_put(pv, mid_fx, 27, fz, pocket, true)
	# Спинка: вертикальный шов по центру
	for fy in range(29, 33):
		_pf_put(pv, mid_fx, fy, frz, pocket, true)
	# «Крылья» подголовника (комфорт, бизнес). У пилотских кресел их нет: они на 0.125 м выступают
	# в проход между пультом и креслом и мешали бы игроку пройти в кабину.
	if cls == "comfort" or cls == "business":
		for fy in range(32, 36):
			for fz in [frz, frz + 1]:
				_pf_put(pv, fx0 - 1, fy, fz, fab, false)
				_pf_put(pv, fx1 + 1, fy, fz, fab, false)
	# Пилотские ремни безопасности (тёмные лямки с пряжкой)
	if cls == "cockpit":
		for fy in range(29, 34):
			var off: int = (fy - 29) / 2
			_pf_put(pv, fx0 + 1 + off, fy, frz, M.ROOF, true)
			_pf_put(pv, fx1 - 1 - off, fy, frz, M.ROOF, true)
		_pf_put(pv, fx0 + 1, 29, frz, M.TILE, true)
		_pf_put(pv, fx1 - 1, 29, frz, M.TILE, true)
	# Задняя оболочка пассажирского кресла: откидной столик, замок, карман для журналов, экран
	if cls != "cockpit":
		for fx in range(fx0, fx1 + 1):
			_pf_put(pv, fx, 29, frear, M.TILE, true)
			_pf_put(pv, fx, 30, frear, M.TILE, true)
			_pf_put(pv, fx, 31, frear, M.TILE, true)
			_pf_put(pv, fx, 25, frear, pocket, true)
			_pf_put(pv, fx, 26, frear, pocket, true)
		_pf_put(pv, mid_fx, 31, frear, M.ROOF, true)
		_pf_put(pv, mid_fx + 1, 31, frear, M.ROOF, true)
		_pf_put(pv, mid_fx, 26, frear, M.FABRIC_CREAM, true)
		if cls == "comfort" or cls == "business":
			for fx in [mid_fx, mid_fx + 1]:
				_pf_put(pv, fx, 33, frear, M.GLASS, true)
				_pf_put(pv, fx, 34, frear, M.GLASS, true)
				_pf_put(pv, fx, 32, frear, M.ROOF, true)
		elif cls == "economy":
			_pf_put(pv, mid_fx, 33, frear, M.ROOF, true)
			_pf_put(pv, mid_fx + 1, 34, frear, M.FABRIC_CREAM, true)
	# Мягкие накладки на подлокотники и кнопка-подстаканник в передней части
	if cls != "cockpit":
		for ax in [x0 - 1, x0 + w]:
			for fz in range(zf * 2, zf * 2 + 4):
				_pf_put(pv, ax * 2, 29, fz, pocket, true)
				_pf_put(pv, ax * 2 + 1, 29, fz, pocket, true)
			_pf_put(pv, ax * 2, 29, zf * 2, M.ROOF, true)
			_pf_put(pv, ax * 2 + 1, 29, zf * 2, M.ROOF, true)


## Консоль между парными креслами бизнес-класса: деревянная тумба, мягкая крышка, подстаканники.
func _plane_build_business_console(pv: VoxelWorld, cx0: int, rz: int) -> void:
	var M := VoxelMaterials.Mat
	var zf: int = rz - 3
	for cz in range(zf, rz + 2):
		for cx in [cx0, cx0 + 1]:
			_pq_set_free(pv, cx, 12, cz, M.DECK)
			_pq_set_free(pv, cx, 13, cz, M.ROOF)
			if cz >= zf + 2:
				_pq_set_free(pv, cx, 14, cz, M.LEATHER_TAN)
	for cx2 in [cx0, cx0 + 1]:
		for fz in range((zf + 2) * 2, (rz + 2) * 2):
			for fx in range(cx2 * 2, cx2 * 2 + 2):
				_pf_put(pv, fx, 29, fz, M.LEATHER_TAN, true)
	for fx in [cx0 * 2, cx0 * 2 + 1, cx0 * 2 + 2, cx0 * 2 + 3]:
		_pf_put(pv, fx, 29, (rz - 1) * 2, M.ROOF, true)
	_pf_put(pv, cx0 * 2, 29, (rz - 3) * 2 + 1, M.TILE, true)
	_pf_put(pv, cx0 * 2 + 1, 29, (rz - 3) * 2 + 1, M.TILE, true)


## Перегородки, багажные полки, потолочные панели, задняя стена с буфетом и дверями туалетов.
func _plane_build_cabin_shell(pv: VoxelWorld) -> void:
	var M := VoxelMaterials.Mat
	# --- Передняя перегородка кабины пилотов (z=-54..-53) с проходом x=-3..2 ---
	for bz in [-54, -53]:
		_pq_fill_interior(pv, bz, 12, 21, M.PLASTER)
	_pq_clear_box(pv, -3, 12, -54, 2, 19, -53)
	_pq_box(pv, -4, 12, -54, -4, 19, -53, M.TILE)
	_pq_box(pv, 3, 12, -54, 3, 19, -53, M.TILE)
	_pq_box(pv, -3, 20, -54, 2, 20, -53, M.TILE)
	# --- Перегородки между классами (z=-17 и z=15): простенки с проходом по центру и полосой-акцентом ---
	for spec in [[-17, M.WALLPAPER], [15, M.PLASTER]]:
		var dz: int = int(spec[0])
		_pq_fill_interior(pv, dz, 12, 21, int(spec[1]))
		_pq_clear_box(pv, -3, 12, dz, 2, 19, dz)
		_pq_box(pv, -4, 12, dz, -4, 19, dz, M.TILE)
		_pq_box(pv, 3, 12, dz, 3, 19, dz, M.TILE)
		_pq_box(pv, -3, 20, dz, 2, 20, dz, M.TILE)
		_pq_box(pv, -11, 15, dz, -4, 15, dz, M.TILE)
		_pq_box(pv, 3, 15, dz, 10, 15, dz, M.TILE)
		_pq_box(pv, -11, 12, dz, -4, 12, dz, M.DECK)
		_pq_box(pv, 3, 12, dz, 10, 12, dz, M.DECK)
	# --- Багажные полки вдоль обоих бортов ---
	for z in range(-42, 56):
		if (z >= -19 and z <= -15) or (z >= 14 and z <= 16):
			continue
		for side in [-1, 1]:
			var xs: Array = [-10, -9, -8] if side < 0 else [7, 8, 9]
			for x in xs:
				var xi: int = int(x)
				var lip: bool = (xi == -8 if side < 0 else xi == 7)
				_pq_set_free(pv, xi, 19, z, M.WALLPAPER if lip else M.PLASTER)
				_pq_set_free(pv, xi, 20, z, M.PLASTER)
			if posmod(z + 42, 6) == 2 and _pq_has(pv, -8 if side < 0 else 7, 19, z):
				var lx: int = (-8 if side < 0 else 7) * 2
				if side < 0:
					_pf_put(pv, lx + 1, 38, z * 2, M.TILE, true)
					_pf_put(pv, lx + 1, 38, z * 2 + 1, M.TILE, true)
				else:
					_pf_put(pv, lx, 38, z * 2, M.TILE, true)
					_pf_put(pv, lx, 38, z * 2 + 1, M.TILE, true)
	# --- Потолочные световые панели по центру ---
	for z in range(-42, 55):
		if (z >= -19 and z <= -15) or (z >= 14 and z <= 16):
			continue
		if posmod(z + 42, 8) < 4:
			_pq_set_free(pv, -1, 21, z, M.TILE)
			_pq_set_free(pv, 0, 21, z, M.TILE)
	# --- Задняя перегородка (z=57..58) и её фасад (z=56): двери туалетов и буфет ---
	for bz2 in [57, 58]:
		_pq_fill_interior(pv, bz2, 12, 21, M.PLASTER)
	for dx2 in range(-13, 13):
		for yy in range(12, 19):
			if _plane_inside(float(dx2), float(yy), _plane_section(56.0)):
				_pq_set_free(pv, dx2, yy, 56, M.WALLPAPER)
	# Двери туалетов слева (x -12..-10) и справа (x 9..11): тёмный пластик с ручкой
	for dspec in [[-12, -10], [9, 11]]:
		var xa: int = int(dspec[0])
		var xb: int = int(dspec[1])
		for dx3 in range(xa, xb + 1):
			for yy2 in range(12, 18):
				_pq_set_free(pv, dx3, yy2, 56, M.DECK if (dx3 > xa and dx3 < xb and yy2 > 12 and yy2 < 17) else M.TILE)
		var hx: int = xb if xa < 0 else xa
		_pf_put(pv, hx * 2 + (0 if xa < 0 else 1), 29, 56 * 2 + 1, M.TILE, true)
		_pf_put(pv, hx * 2 + (0 if xa < 0 else 1), 30, 56 * 2 + 1, M.TILE, true)
	# Буфет посередине: столешница, ящики, кофемашина
	for dx4 in range(-8, 8):
		_pq_set_free(pv, dx4, 14, 56, M.TILE)
		_pq_set_free(pv, dx4, 15, 56, M.WALLPAPER)
		_pq_set_free(pv, dx4, 16, 56, M.TILE)
		_pq_set_free(pv, dx4, 17, 56, M.WALLPAPER)
		if posmod(dx4 + 8, 4) == 1:
			for yy3 in [12, 13]:
				_pq_set_free(pv, dx4, yy3, 56, M.DECK)
	_pq_set_free(pv, -5, 15, 56, M.ROOF)
	_pq_set_free(pv, -4, 15, 56, M.ROOF)
	_pq_set_free(pv, 4, 15, 56, M.ROOF)
	_pq_set_free(pv, 5, 15, 56, M.ROOF)
	# --- Проход в хвостовой тамбур (за задней стенкой): дверной проём по центру, как в перегородках классов.
	# Раньше фасад (z=56) и перегородка (z=57..58) были сплошными, и задняя часть фюзеляжа была недоступна.
	_pq_clear_box(pv, -3, 12, 56, 2, 19, 58)
	_pq_box(pv, -4, 12, 56, -4, 19, 58, M.TILE)
	_pq_box(pv, 3, 12, 56, 3, 19, 58, M.TILE)
	_pq_box(pv, -4, 20, 56, 3, 20, 58, M.TILE)


## Кабина пилотов: приборная панель с дисплеями, козырёк, штурвалы, центральный пульт с РУДами,
## верхний пульт, педали и ковровое покрытие.
func _plane_build_cockpit(pv: VoxelWorld) -> void:
	var M := VoxelMaterials.Mat
	# Кресла пилотов с ремнями (чуть дальше от панели, чтобы был простор для ног и штурвала).
	# Сдвинуты на 1 q-клетку к бортам (x -9..-8 и 7..8): между центральным пультом (x ±0.75 м) и креслом
	# остаётся проход шириной 1 м, по которому игрок проходит в кабину с любой стороны.
	_plane_build_seat(pv, -9, -60, "cockpit")
	_plane_build_seat(pv, 7, -60, "cockpit")
	# Тёмно-синее ковровое покрытие пола кабины (поверх плитки, только на открытых участках)
	for qx in range(-11, 12):
		for qz in range(-67, -54):
			if not _pq_has(pv, qx, 11, qz) or _pq_has(pv, qx, 12, qz):
				continue
			for fx in range(qx * 2, qx * 2 + 2):
				for fz in range(qz * 2, qz * 2 + 2):
					pv.cells[Vector3i(fx, 23, fz)] = M.WALLPAPER
	# --- Приборная панель (z=-68..-67): тёмный корпус ---
	for qz in [-68, -67]:
		for qy in range(12, 20):
			for qx in range(-13, 13):
				_pq_set_free(pv, qx, qy, qz, M.ROOF)
	# Козырёк над панелью (выступает к пилотам) с мягкой накладкой
	for qx in range(-13, 13):
		_pq_set_free(pv, qx, 18, -66, M.ROOF)
		_pq_set_free(pv, qx, 19, -66, M.DECK)
		_pq_set_free(pv, qx, 19, -67, M.ROOF)
	# Дисплеи на лицевой стороне панели: у каждого пилота PFD+ND, в центре два EICAS (2×3 q-клетки).
	for scr in [[-11, -10, 15, 17], [-8, -7, 15, 17], [5, 6, 15, 17], [8, 9, 15, 17], [-2, -1, 15, 17], [0, 1, 15, 17]]:
		for qx in range(int(scr[0]), int(scr[1]) + 1):
			for qy in range(int(scr[2]), int(scr[3]) + 1):
				if _pq_has(pv, qx, qy, -67):
					_pq_set(pv, qx, qy, -67, M.GLASS)
	# Ряды кнопок и тумблеров под дисплеями (редкие светлые индикаторы на тёмной панели)
	for fx in range(-22, 22, 4):
		if _pq_has(pv, fx >> 1, 14, -67):
			_pf_put(pv, fx, 29, -67 * 2 + 1, M.TILE, true)
			_pf_put(pv, fx + 2, 28, -67 * 2 + 1, M.DECK, true)
	# --- Центральный пульт между пилотами (x=-2..1, z=-65..-57): ширина 1 м, чтобы по обе стороны
	# от него оставался свободный проход к креслам пилотов (раньше был 1.5 м и запирал кабину).
	for qx in range(-2, 2):
		for qz in range(-65, -57):
			_pq_set_free(pv, qx, 12, qz, M.ROOF)
			_pq_set_free(pv, qx, 13, qz, M.DECK)
			_pq_set_free(pv, qx, 14, qz, M.DECK)
	# Дисплеи FMS (стекло) на верхней грани пульта
	for fdz in range(0, 4):
		for fdx in [-4, -3, 2, 3]:
			_pf_put(pv, fdx, 29, (-63) * 2 + fdz, M.GLASS, true)
	# Клавиатуры FMS (ровные ряды светлых клавиш на тёмной панели)
	for fdz in range(4, 8):
		for fdx in range(-4, 4):
			if posmod(fdz, 2) == 0 and posmod(fdx, 2) == 0:
				_pf_put(pv, fdx, 29, (-63) * 2 + fdz, M.TILE, true)
			else:
				_pf_put(pv, fdx, 29, (-63) * 2 + fdz, M.ROOF, true)
	# Боковые пульты пилотов вдоль бортов (x -11..-10 и 9..10): тёмный пластик, тумблеры и экранчики
	for sx in [[-11, -10], [9, 10]]:
		for qz in range(-64, -58):
			_pq_set_free(pv, int(sx[0]), 12, qz, M.ROOF)
			_pq_set_free(pv, int(sx[1]), 12, qz, M.ROOF)
			_pq_set_free(pv, int(sx[0]), 13, qz, M.ROOF)
			_pq_set_free(pv, int(sx[1]), 13, qz, M.ROOF)
		for fz2 in range(-63 * 2, -59 * 2):
			for fx2 in range(int(sx[0]) * 2, int(sx[1]) * 2 + 2):
				if posmod(fz2, 3) == 0:
					_pf_put(pv, fx2, 27, fz2, M.TILE, true)
			if posmod(fz2, 5) < 2:
				_pf_put(pv, int(sx[0]) * 2, 27, fz2, M.GLASS, true)
	# РУДы (4 рычага тяги) и рычаги закрылков/спойлеров
	for lev in [[-4, 0], [-2, 1], [1, 0], [2, 1]]:
		var lfx: int = int(lev[0])
		var lfz: int = -60 * 2 - int(lev[1])
		for fy in range(29, 32):
			_pf_put(pv, lfx, fy, lfz, M.ROOF, true)
		_pf_put(pv, lfx, 32, lfz, M.TILE, true)
		_pf_put(pv, lfx + 1, 32, lfz, M.TILE, true)
	for lev2 in [[-4, -119, M.FABRIC_CREAM], [3, -123, M.TILE]]:
		var lfx2: int = int(lev2[0])
		var lfz2: int = int(lev2[1])
		for fy in range(29, 32):
			_pf_put(pv, lfx2, fy, lfz2, M.ROOF, true)
		_pf_put(pv, lfx2, 32, lfz2, int(lev2[2]), true)
		_pf_put(pv, lfx2 + 1, 32, lfz2, int(lev2[2]), true)
	# --- Штурвалы и колонки управления ---
	for side in [-1, 1]:
		var col_x: int = -9 if side < 0 else 8
		for qy in range(13, 16):
			_pq_set_free(pv, col_x, qy, -65, M.ROOF)
		var yx0: int = -10 if side < 0 else 6
		var yx1: int = -7 if side < 0 else 9
		for qx in range(yx0, yx1 + 1):
			_pq_set_free(pv, qx, 16, -65, M.ROOF)
		for gx in [yx0, yx1]:
			_pq_set_free(pv, int(gx), 16, -65, M.DECK)
			_pq_set_free(pv, int(gx), 17, -65, M.DECK)
		_pq_set_free(pv, col_x, 16, -65, M.TILE)
		_pq_set_free(pv, col_x, 16, -66, M.ROOF)
	# --- Педали ножного управления (под новыми местами пилотов) ---
	for px2 in [-10, -9, -8, -7, 6, 7, 8, 9]:
		_pq_set_free(pv, px2, 12, -66, M.DECK)
		_pq_set_free(pv, px2, 13, -66, M.DECK)
	# --- Верхний пульт (overhead) на потолке кабины: светлые панели с рядами тумблеров ---
	for qx in range(-2, 2):
		for qz in range(-64, -59):
			_pq_set_free(pv, qx, 20, qz, M.PLASTER)
	for qz2 in range(-63, -60):
		for qx2 in range(-2, 2):
			if _pq_has(pv, qx2, 20, qz2):
				_pf_put(pv, qx2 * 2, 40, qz2 * 2, M.TILE, true)
				_pf_put(pv, qx2 * 2 + 1, 40, qz2 * 2 + 1, M.ROOF, true)
				_pf_put(pv, qx2 * 2, 40, qz2 * 2 + 1, M.DECK, true)
				_pf_put(pv, qx2 * 2 + 1, 40, qz2 * 2, M.TILE, true)


## Основной салон: бизнес (2+2), комфорт (3+3) и эконом (3+3) с разными креслами, плюс кабина пилотов.
func _plane_build_cabin(pv: VoxelWorld) -> void:
	var M := VoxelMaterials.Mat
	# Снимок исходных стен/обшивки/пола: мелкая детализация мебели не имеет права их перекрашивать.
	_cabin_keep = pv.cells.duplicate()
	_plane_build_cabin_shell(pv)
	# --- Бизнес-класс: 2+2, широкие кресла из медной кожи с оттоманами и консолями, шаг 2.0 м ---
	for rz in PLANE_BIZ_ROWS:
		var r: int = int(rz)
		_plane_build_seat(pv, -12, r, "business")
		_plane_build_seat(pv, -7, r, "business")
		_plane_build_business_console(pv, -9, r)
		_plane_build_seat(pv, 4, r, "business")
		_plane_build_seat(pv, 9, r, "business")
		_plane_build_business_console(pv, 7, r)
	# --- Комфорт-класс: 3+3, бирюзовая ткань, «крылья» подголовника, экраны, шаг 1.5 м ---
	for rz in PLANE_COMFORT_ROWS:
		for sx in PLANE_SEAT_COLS_33:
			_plane_build_seat(pv, int(sx), int(rz), "comfort")
	# --- Эконом-класс: 3+3, синяя ткань, шаг 1.25 м ---
	for rz in PLANE_ECON_ROWS:
		for sx in PLANE_SEAT_COLS_33:
			_plane_build_seat(pv, int(sx), int(rz), "economy")
	# --- Кабина пилотов ---
	_plane_build_cockpit(pv)
	# --- Ковровая дорожка в проходе: тёмно-синяя с кантом по краям (поверх плитки пола) ---
	for qz in range(-50, 56):
		for fx in [-6, 5]:
			for fz in range(qz * 2, qz * 2 + 2):
				if _cabin_keep.has(Vector3i(fx, 22, fz)):
					pv.cells[Vector3i(fx, 23, fz)] = M.DECK
	_cabin_keep.clear()


func _plane_build_cabin_windows(pv: VoxelWorld) -> void:
	var M := VoxelMaterials.Mat
	var win_zs: Array = _plane_window_zs()
	# Маска скруглённого иллюминатора 3×4 q-клетки (dz, dy) относительно (wz, qy=15).
	var mask := [[0, 0], [-1, 1], [0, 1], [1, 1], [-1, 2], [0, 2], [1, 2], [0, 3]]
	for wz in win_zs:
		for side in [-1, 1]:
			# Отверстие: вырезаем оба слоя стены в каждой клетке маски и ставим стекло в наружный слой.
			for cell in mask:
				var dz: int = int(cell[0])
				var dy: int = int(cell[1])
				var zc: int = int(wz) + dz
				var yc: int = 15 + dy
				var sec := _plane_section(float(zc))
				var hw_y: float = sec.x * sqrt(maxf(0.0, 1.0 - pow(((float(yc) + 0.5) - sec.z) / maxf(0.2, sec.y), 2.0)))
				if side > 0:
					var x_out_r: int = int(floor(hw_y - 0.5))
					var x_in_r: int = x_out_r - 1
					_pq_clear_box(pv, x_in_r, yc, zc, x_out_r, yc, zc)
					_pq_set(pv, x_out_r, yc, zc, M.GLASS)
					_pq_mark_breach(x_out_r, yc, zc)
					_pq_mark_breach(x_in_r, yc, zc)
				else:
					var x_out_l: int = int(ceil(-hw_y - 0.5))
					var x_in_l: int = x_out_l + 1
					_pq_clear_box(pv, x_out_l, yc, zc, x_in_l, yc, zc)
					_pq_set(pv, x_out_l, yc, zc, M.GLASS)
					_pq_mark_breach(x_out_l, yc, zc)
					_pq_mark_breach(x_in_l, yc, zc)
			# Тёмная рамка вокруг отверстия на внутреннем слое обшивки.
			for dyf in range(-1, 5):
				for dzf in range(-2, 3):
					var is_ap := false
					for cell2 in mask:
						if int(cell2[0]) == dzf and int(cell2[1]) == dyf:
							is_ap = true
							break
					if is_ap:
						continue
					var yf: int = 15 + dyf
					var zf: int = int(wz) + dzf
					var secf := _plane_section(float(zf))
					var hwf: float = secf.x * sqrt(maxf(0.0, 1.0 - pow(((float(yf) + 0.5) - secf.z) / maxf(0.2, secf.y), 2.0)))
					# Тёмная рамка и снаружи, и изнутри: иллюминатор читается как настоящее окно в фюзеляже.
					var xo: int
					var xi: int
					if side > 0:
						xo = int(floor(hwf - 0.5))
						xi = xo - 1
					else:
						xo = int(ceil(-hwf - 0.5))
						xi = xo + 1
					for xf in [xo, xi]:
						if _pq_has(pv, int(xf), yf, zf):
							_pq_set(pv, int(xf), yf, zf, M.BRICK_DARK)
							_pq_mark_breach(int(xf), yf, zf)


func _plane_build_cockpit_glazing(pv: VoxelWorld) -> void:
	var M := VoxelMaterials.Mat
	for qz in range(-76, -59):
		var sec := _plane_section(float(qz))
		var iw: float = maxf(1.0, sec.x - 2.0)
		for qy in range(15, 22):
			for qx in range(-17, 17):
				if not _pq_has(pv, qx, qy, qz):
					continue
				if _plane_inside_inset(float(qx), float(qy), sec):
					continue
				var cx: float = absf(float(qx) + 0.5)
				var glass := false
				if qz >= -76 and qz <= -70 and qy >= 15 and qy <= 19:
					# Лобовые стёкла с центральной стойкой.
					glass = cx <= iw * 0.62 and cx > 0.75
				elif qz >= -69 and qz <= -60 and qy >= 16 and qy <= 19:
					# Боковые стёкла кабины.
					glass = cx >= iw * 0.55
				if glass:
					_pq_set(pv, qx, qy, qz, M.GLASS)
					_pq_mark_breach(qx, qy, qz)


func _plane_build_side_doors(pv: VoxelWorld) -> void:
	var M := VoxelMaterials.Mat
	# Правая передняя служебная дверь и две задние двери — плоские панели с иллюминатором и рамкой.
	var doors := [
		{"side": 1, "z0": -51, "z1": -46},
		{"side": -1, "z0": 33, "z1": 38},
		{"side": 1, "z0": 33, "z1": 38},
	]
	for d in doors:
		var side: int = int(d["side"])
		var z0: int = int(d["z0"])
		var z1: int = int(d["z1"])
		var x_outer: int = 14 if side > 0 else -14
		var x_inner: int = 13 if side > 0 else -13
		var x_a: int = mini(x_outer, x_inner)
		var x_b: int = maxi(x_outer, x_inner)
		# Плоская панель вокруг проёма (выступает за изгиб обшивки на верхних рядах).
		_pq_box(pv, x_a, 12, z0 - 2, x_b, 20, z1 + 2, M.PLASTER)
		for zz in [z0 - 2, z0 - 1, z1 + 1, z1 + 2]:
			_pq_box(pv, x_a, 12, zz, x_b, 20, zz, M.BRICK_DARK)
		_pq_box(pv, x_a, 20, z0 - 2, x_b, 20, z1 + 2, M.BRICK_DARK)
		var mid: int = int(floor(float(z0 + z1) * 0.5))
		for zz2 in range(z0, z1 + 1):
			for yy in range(12, 20):
				for xx in [x_outer, x_inner]:
					var m := M.PLASTER
					if yy == 12 or yy == 13:
						m = M.WALLPAPER
					elif yy == 14:
						m = M.DECK
					elif yy >= 15 and yy <= 17 and (zz2 == mid or zz2 == mid + 1):
						m = M.GLASS
					elif yy == 19:
						m = M.TILE
					if xx == x_inner and yy == 15 and zz2 == z1:
						m = M.BRICK_DARK
					_pq_set(pv, xx, yy, zz2, m)
					_pq_mark_breach(xx, yy, zz2)
		for zz3 in range(z0 - 2, z1 + 3):
			for yy2 in range(12, 21):
				_pq_mark_breach(x_a, yy2, zz3)
				_pq_mark_breach(x_b, yy2, zz3)


func _build_plane_voxels(pv: VoxelWorld) -> void:
	# Детализированный лайнер на сетке 0.25 м (q-клетка = 2×2×2 мелких вокселя 0.125 м):
	# фюзеляж шириной 7.5 м (на 1 м шире прежнего), двойная обшивка 0.5 м, шпангоуты, скруглённые
	# иллюминаторы с рамами и прозрачным стеклом, остекление кабины, плоские двери с порталами,
	# салон трёх классов (бизнес 2+2, комфорт 3+3, эконом 3+3) с реалистичными креслами, полками,
	# перегородками и буфетом, детальная кабина пилотов, 4 двигателя с вентиляторами, крылья
	# с закрылками и винглетами, киль с эмблемой, шасси с колёсами-дисками и нишами.
	pv.counting_house = true
	pv.glass_override = VoxelMaterials.plane_glass_material()
	_plane_breach_blocks = {}
	var M := VoxelMaterials.Mat
	# 1. Оболочка: два слоя (наружный и внутренний) по шпангоутам qz=-80..80.
	for qz in range(-80, 81):
		var sec := _plane_section(float(qz))
		var ins := {}
		for qx in range(-17, 17):
			for qy in range(1, 34):
				if _plane_inside(float(qx), float(qy), sec):
					ins[Vector2i(qx, qy)] = true
		if qz == -80 or qz == 80:
			for key0 in ins.keys():
				var k0: Vector2i = key0
				_pq_set(pv, k0.x, k0.y, qz, _plane_shell_mat(k0.y, qz))
			continue
		var outer := {}
		for key in ins.keys():
			var kx: int = key.x
			var ky: int = key.y
			var bnd := not (ins.has(Vector2i(kx + 1, ky)) and ins.has(Vector2i(kx - 1, ky)) and ins.has(Vector2i(kx, ky + 1)) and ins.has(Vector2i(kx, ky - 1)))
			if bnd:
				outer[key] = true
		var inner := {}
		for key2 in ins.keys():
			if outer.has(key2):
				continue
			var kx2: int = key2.x
			var ky2: int = key2.y
			if outer.has(Vector2i(kx2 + 1, ky2)) or outer.has(Vector2i(kx2 - 1, ky2)) or outer.has(Vector2i(kx2, ky2 + 1)) or outer.has(Vector2i(kx2, ky2 - 1)):
				inner[key2] = true
		for key3 in outer.keys():
			var ox: int = key3.x
			var oy: int = key3.y
			_pq_set(pv, ox, oy, qz, _plane_shell_mat(oy, qz))
			if qz >= -78 and qz <= 58:
				_pq_mark_breach(ox, oy, qz)
		for key4 in inner.keys():
			var ix: int = key4.x
			var iy: int = key4.y
			_pq_set(pv, ix, iy, qz, _plane_inner_mat(iy, qz))
			if qz >= -78 and qz <= 58:
				_pq_mark_breach(ix, iy, qz)
	# 2. Выпуклые наружные углы ступенчатой оболочки (2 прохода): соединяем слои гранями.
	for _pass in 2:
		var adds: Array = []
		for qz2 in range(-80, 81):
			var sec2 := _plane_section(float(qz2))
			for qx2 in range(-19, 19):
				for qy2 in range(1, 36):
					if _pq_has(pv, qx2, qy2, qz2):
						continue
					if _plane_inside(float(qx2), float(qy2), sec2):
						continue
					var hh: bool = _pq_has(pv, qx2 - 1, qy2, qz2) or _pq_has(pv, qx2 + 1, qy2, qz2)
					var vv: bool = _pq_has(pv, qx2, qy2 - 1, qz2) or _pq_has(pv, qx2, qy2 + 1, qz2)
					if hh and vv:
						adds.append(Vector3i(qx2, qy2, qz2))
		for add in adds:
			var ac: Vector3i = add
			_pq_set(pv, ac.x, ac.y, ac.z, _plane_shell_mat(ac.y, ac.z))
			if ac.z >= -78 and ac.z <= 58:
				_pq_mark_breach(ac.x, ac.y, ac.z)
	# 3. Пол: нижний слой CONCRETE, верхний TILE/ковровая дорожка в проходе; от кабины до хвостового тамбура.
	for qz3 in range(-77, 73):
		var secf := _plane_section(float(qz3))
		for qy3 in [10, 11]:
			for qx3 in range(-16, 16):
				if not _plane_inside(float(qx3), float(qy3), secf):
					continue
				if _pq_has(pv, qx3, qy3, qz3):
					continue
				var mf := M.CONCRETE
				if qy3 == 11:
					if qz3 >= -50 and qz3 <= 72 and qx3 >= -3 and qx3 <= 2:
						mf = M.WALLPAPER
					else:
						mf = M.TILE
				_pq_set(pv, qx3, qy3, qz3, mf)
	# Порог и пол ниши входной двери (слева, z=-50..-45) на одном уровне с полом салона.
	_pq_box(pv, -15, 10, -50, -9, 11, -45, M.TILE)
	# 4. Плоский дверной портал слева: панель x=-14..-13, qy=12..20, qz=-52..-43; проём 2.0×1.5 м.
	_pq_box(pv, -14, 12, -52, -13, 20, -43, M.PLASTER)
	for zz4 in [-52, -51, -44, -43]:
		_pq_box(pv, -14, 12, zz4, -13, 20, zz4, M.BRICK_DARK)
	_pq_box(pv, -14, 20, -50, -13, 20, -45, M.BRICK_DARK)
	for yy4 in range(12, 21):
		for zz5 in range(-52, -42):
			_pq_mark_breach(-14, yy4, zz5)
			_pq_mark_breach(-13, yy4, zz5)
	# 5. Проём открытой входной двери: вырезаем панель, обшивку и нишу до салона (тамбур 1 м).
	_pq_clear_box(pv, -15, 12, -50, -10, 19, -45)
	# 6. Иллюминаторы салона, остекление кабины, служебные двери.
	_plane_build_cabin_windows(pv)
	_plane_build_cockpit_glazing(pv)
	_plane_build_side_doors(pv)
	# 7. Крылья, хвостовое оперение, киль, двигатели, шасси.
	_plane_build_wing(pv, 1)
	_plane_build_wing(pv, -1)
	_plane_build_stabilizer(pv, 1)
	_plane_build_stabilizer(pv, -1)
	_plane_build_fin(pv)
	_plane_build_engines(pv)
	_plane_build_gear(pv)
	# Антенны на своде фюзеляжа и хвостовой обтекатель ВСУ (декор, не гермообшивка).
	for az in [-38, -4, 30]:
		var seca := _plane_section(float(az))
		var top_y: int = 0
		for qy4 in range(1, 35):
			if _plane_inside(-1.0, float(qy4), seca):
				top_y = qy4
		if top_y > 0:
			for dy2 in range(1, 4):
				_pq_set(pv, -1, top_y + dy2, az, M.ROOF if dy2 < 3 else M.BRICK_DARK)
				_pq_set(pv, 0, top_y + dy2, az, M.ROOF if dy2 < 3 else M.BRICK_DARK)
	for ax3 in [-1, 0]:
		for ay3 in [14, 15]:
			for az3 in [80, 81]:
				_pq_set(pv, ax3, ay3, az3, M.ROOF)
	# 8. Салон трёх классов и кабина пилотов.
	_plane_build_cabin(pv)
	# 9. Скрытые опоры фюзеляжа: пока самолёт на земле, его силовая часть (низ фюзеляжа в районе
	#    центроплана и шасси) считается стоящей на шасси. Крылья, хвост и оторванные куски сюда не
	#    входят: отрезанные части по-прежнему отрываются и падают, а небольшие пробоины не роняют
	#    весь лайнер. Ключи — узлы связности 0.25 м (q-клетки), как в block_counts.
	pv.extra_anchors = {}
	for aqx in range(-13, 13):
		for aqy in range(3, 10):
			for aqz in range(-57, 51):
				var al := Vector3i(aqx, aqy, aqz)
				if pv.block_counts.has(al):
					pv.extra_anchors[al] = true


func _plane_collider_is_plane(collider: Object) -> bool:
	if plane_voxel == null or collider == null or not is_instance_valid(collider):
		return false
	if collider.has_meta("voxel_world"):
		return collider.get_meta("voxel_world") == plane_voxel
	return collider is Node and plane_voxel.is_ancestor_of(collider as Node)


## Точка мира внутри габаритов самолёта (салон, крыло, кабина, ниши шасси).
func _plane_point_aboard(world_pos: Vector3) -> bool:
	if plane_root == null or plane_voxel == null:
		return false
	var lp := plane_root.global_transform.affine_inverse() * world_pos
	return lp.x > -21.5 and lp.x < 21.5 and lp.y > -1.5 and lp.y < 17.0 and lp.z > -22.0 and lp.z < 23.0


## Поступательная скорость самолёта в мировых координатах (м/с).
func _plane_world_velocity() -> Vector3:
	if plane_root == null:
		return Vector3.ZERO
	match plane_state:
		"roll":
			return Vector3(0.0, 0.0, -plane_speed)
		"climb", "cruise", "falling":
			return Vector3(0.0, plane_vy, -plane_speed)
		_:
			return Vector3.ZERO


func _plane_debris_velocity(_world_pos: Vector3) -> Vector3:
	return _plane_world_velocity()


## Стоит ли игрок на вокселях самолёта (крыло, фюзеляж снаружи): луч вниз попадает в чанк plane_voxel.
func _player_standing_on_plane(player: CharacterBody3D) -> bool:
	if plane_voxel == null or not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return false
	var from: Vector3 = player.global_position + Vector3(0.0, 0.35, 0.0)
	var to: Vector3 = player.global_position - Vector3(0.0, 0.75, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [player.get_rid()]
	q.collide_with_areas = false
	var res := space.intersect_ray(q)
	if res.is_empty():
		return false
	var col = res.get("collider")
	if col == null or not is_instance_valid(col):
		return false
	if col.has_meta("voxel_world"):
		return col.get_meta("voxel_world") == plane_voxel
	return col is Node and plane_voxel.is_ancestor_of(col as Node)


## Проверка настоящей пробоины: есть ли сквозной путь воздуха из салона наружу через блок обшивки.
## Возвращает {"local": Vector3, "normal": Vector3} в координатах plane_voxel или {} если пробоины нет.
func _plane_hole_check(block: Vector3i) -> Dictionary:
	if plane_voxel == null:
		return {}
	var R := 11
	var c0 := block * 4 + Vector3i(2, 2, 2)
	var n := R * 2 + 1
	var n2 := n * n
	var n3 := n * n * n
	var kind := PackedByteArray()
	kind.resize(n3)
	kind.fill(0)
	var cells: Dictionary = plane_voxel.cells
	var has_in := false
	var has_out := false
	for dz in range(-R, R + 1):
		var cz := c0.z + dz
		var qz := cz >> 1
		var sec := _plane_section(float(qz))
		for dy in range(-R, R + 1):
			var cy := c0.y + dy
			var qy := cy >> 1
			var row := (dy + R) * n + (dz + R) * n2
			for dx in range(-R, R + 1):
				var cx := c0.x + dx
				if cells.has(Vector3i(cx, cy, cz)):
					continue
				var qx := cx >> 1
				var li := (dx + R) + row
				if _plane_inside_inset(float(qx), float(qy), sec):
					kind[li] = 1
					has_in = true
				elif not _plane_inside(float(qx), float(qy), sec):
					kind[li] = 2
					has_out = true
				else:
					kind[li] = 4
	if not has_in or not has_out:
		return {}
	# BFS от всего воздуха салона в локальной коробке; успех — достигли наружного воздуха.
	var queue := PackedInt32Array()
	queue.resize(0)
	var visited := PackedByteArray()
	visited.resize(n3)
	for i in n3:
		if kind[i] == 1:
			visited[i] = 1
			queue.append(i)
	var qh := 0
	var found := -1
	while qh < queue.size():
		var cur: int = queue[qh]
		qh += 1
		var cx2 := cur % n
		var cy2 := (cur / n) % n
		var cz2 := cur / n2
		for k in 6:
			var nb := cur
			if k == 0:
				if cx2 == n - 1:
					continue
				nb += 1
			elif k == 1:
				if cx2 == 0:
					continue
				nb -= 1
			elif k == 2:
				if cy2 == n - 1:
					continue
				nb += n
			elif k == 3:
				if cy2 == 0:
					continue
				nb -= n
			elif k == 4:
				if cz2 == n - 1:
					continue
				nb += n2
			else:
				if cz2 == 0:
					continue
				nb -= n2
			if visited[nb] != 0 or kind[nb] == 0:
				continue
			if kind[nb] == 2:
				found = nb
				break
			visited[nb] = 1
			queue.append(nb)
		if found >= 0:
			break
	if found < 0:
		return {}
	# Пробоина подтверждена (сквозной путь есть) — точка дыры = центр повреждённого блока обшивки 0.5 м.
	var lp := (Vector3(block) + Vector3(0.5, 0.5, 0.5)) * 0.5
	var nrm := Vector3(lp.x, lp.y - 3.375, 0.0)
	if nrm.length() < 0.25:
		nrm = Vector3(lp.x, lp.y - 3.375, 0.0)
		if absf(nrm.x) + absf(nrm.y) < 0.05:
			nrm = Vector3(1.0 if lp.x >= 0.0 else -1.0, 0.0, 0.0)
	nrm = nrm.normalized()
	return {"local": lp, "normal": nrm}


func _plane_begin_decompression(hole: Dictionary) -> void:
	_plane_breach_local = hole.get("local", Vector3(0.0, 4.0, 0.0))
	_plane_breach_normal_local = hole.get("normal", Vector3(1.0, 0.0, 0.0))
	var wp: Vector3 = plane_root.global_transform * _plane_breach_local
	_decomp_breach_world = wp
	_start_decompression(wp)
	_build_decomp_candidates()


func _build_plane_cabin_lights() -> void:
	# Тёплый свет в салоне и кабине пилотов: лампы висят на plane_root и летят вместе с самолётом,
	# поэтому салон читается и в полёте, и снаружи через прозрачные иллюминаторы.
	if plane_root == null:
		return
	var spots := [
		Vector3(0.0, 5.12, -11.5), Vector3(0.0, 5.12, -6.5), Vector3(0.0, 5.12, -1.5),
		Vector3(0.0, 5.12, 3.5), Vector3(0.0, 5.12, 8.5), Vector3(0.0, 5.12, 13.0),
		Vector3(0.0, 4.86, -15.7),
	]
	for i in spots.size():
		var l := OmniLight3D.new()
		l.name = "CabinLight%d" % i
		l.position = spots[i]
		l.light_color = Color(1.0, 0.92, 0.8)
		l.light_energy = 1.15 if i < 6 else 0.85
		l.omni_range = 6.2 if i < 6 else 4.6
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		plane_root.add_child(l)


func _build_boarding_bridge() -> void:
	# Отдельный статичный воксельный трап-эстакада: ступени с земли (x=-18..-13) и площадка (x=-12..-7) на высоте 3.0 м.
	# Стоит отдельным VoxelWorld, чтобы при закрытии двери он мог отъехать в сторону и не мешать взлёту.
	bridge_voxel = VoxelWorld.new()
	bridge_voxel.name = "BoardingBridge"
	bridge_voxel.position = Vector3.ZERO
	add_child(bridge_voxel)
	bridge_voxel.counting_house = false
	var tile: int = VoxelMaterials.Mat.TILE
	var deck: int = VoxelMaterials.Mat.DECK
	var conc: int = VoxelMaterials.Mat.CONCRETE
	var glass: int = VoxelMaterials.Mat.GLASS
	# Ступени: 6 подъёмов по 0.5 м; верх ступени — block y=i, верх = (i+1)*0.5.
	for i in 6:
		var bx: int = -18 + i
		for y in range(0, i + 1):
			for z in range(-25, -22):
				bridge_voxel.set_cell(Vector3i(bx, y, z), deck if y == i else tile)
	# Площадка на высоте 3.0 м (блок y=5).
	for x2 in range(-12, -6):
		for z2 in range(-27, -20):
			bridge_voxel.set_cell(Vector3i(x2, 5, z2), deck if z2 == -27 or z2 == -21 else tile)
	# Балки под площадкой и опорные колонны до земли (опоры для устойчивости).
	for z3 in [-27, -21]:
		for x3 in range(-12, -6):
			bridge_voxel.set_cell(Vector3i(x3, 4, z3), deck)
		for cx in [-12, -10, -8, -7]:
			for cy in range(0, 4):
				bridge_voxel.set_cell(Vector3i(cx, cy, z3), conc)
		# Стеклянные ограждения и стойки-поручни.
		for x4 in range(-12, -6):
			for ry in [6, 7]:
				bridge_voxel.set_cell(Vector3i(x4, ry, z3), glass)
		for px4 in [-12, -10, -8, -7]:
			for ry2 in [6, 8]:
				bridge_voxel.set_cell(Vector3i(px4, ry2, z3), deck)
	bridge_voxel.finalize_initial_build()


func _add_static_box(wx: float, wy: float, wz: float, sx: float, sy: float, sz: float, color: Color, emission: Color = Color.BLACK, energy: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sx, sy, sz)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.78
	if emission != Color.BLACK:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = energy
	mi.material_override = mat
	mi.position = Vector3(wx, wy, wz)
	add_child(mi)
	return mi


func _build_map_boeing() -> void:
	# Аэродром на закате: взлётная полоса вдоль оси Z, огромный лайнер VIBE-747 на перроне, трап, терминал и ангары.
	grid_pos = Vector3.ZERO
	voxel.position = Vector3.ZERO
	house_w = 80
	house_d = 120
	floor_tops = [0.0]
	spawn_point = Vector3(-11.5, 0.06, -12.0)
	spawn_yaw = -PI * 0.5
	# --- Взлётное поле ---
	_add_ground_slab(0.0, -40.0, 74.0, 340.0, VoxelMaterials.Mat.CONCRETE, Color(0.3, 0.32, 0.36), 0.022)   # обочины
	_add_ground_slab(0.0, -40.0, 62.0, 330.0, VoxelMaterials.Mat.CONCRETE, Color(0.11, 0.13, 0.17), 0.03)    # асфальт ВПП
	_add_ground_slab(-13.0, -8.0, 24.0, 32.0, VoxelMaterials.Mat.TILE, Color(0.56, 0.58, 0.62), 0.032)        # перрон у трапа
	_add_ground_slab(40.0, 4.0, 28.0, 70.0, VoxelMaterials.Mat.CONCRETE, Color(0.42, 0.44, 0.48), 0.03)       # перрон у терминала
	# Разметка ВПП: осевая прерывистая, боковые линии, порогные полосы.
	for lz in range(-196, 112, 12):
		_add_ground_slab(0.0, float(lz), 0.6, 5.4, VoxelMaterials.Mat.CONCRETE, Color(0.88, 0.88, 0.8), 0.044)
	for lx in [-29.3, 29.3]:
		_add_ground_slab(lx, -40.0, 0.35, 328.0, VoxelMaterials.Mat.CONCRETE, Color(0.84, 0.85, 0.82), 0.043)
	for tz in [-196.0, 108.0]:
		for k in 8:
			_add_ground_slab(-21.0 + float(k) * 6.0, tz, 3.2, 1.4, VoxelMaterials.Mat.CONCRETE, Color(0.9, 0.9, 0.84), 0.045)
		_add_ground_slab(0.0, tz + (5.0 if tz < 0.0 else -5.0), 58.0, 0.35, VoxelMaterials.Mat.CONCRETE, Color(0.72, 0.74, 0.74), 0.043)
	# Жёлтая направляющая от перрона к полосе.
	_add_ground_slab(-11.8, -25.0, 0.28, 24.0, VoxelMaterials.Mat.CONCRETE, Color(0.82, 0.68, 0.24), 0.044)
	# Огни ВПП (эмиссивные кубики, без коллизий).
	for i in 31:
		var lzz: float = -190.0 + float(i) * 10.0
		_add_static_box(-30.6, 0.11, lzz, 0.26, 0.2, 0.26, Color(1.0, 0.86, 0.56), Color(1.0, 0.72, 0.36), 2.2)
		_add_static_box(30.6, 0.11, lzz, 0.26, 0.2, 0.26, Color(1.0, 0.86, 0.56), Color(1.0, 0.72, 0.36), 2.2)
	for k2 in 11:
		var lxx: float = -25.0 + float(k2) * 5.0
		_add_static_box(lxx, 0.11, 108.6, 0.24, 0.2, 0.24, Color(0.45, 1.0, 0.58), Color(0.25, 0.95, 0.45), 2.2)
		_add_static_box(lxx, 0.11, -196.6, 0.24, 0.2, 0.24, Color(1.0, 0.4, 0.35), Color(1.0, 0.25, 0.2), 2.2)
	# --- Аэровокзал, ангар и диспетчерская вышка (декоративные статичные боксы) ---
	_add_static_box(44.0, 3.6, 18.0, 26.0, 7.2, 20.0, Color(0.26, 0.3, 0.38))
	_add_static_box(44.0, 7.45, 18.0, 28.0, 0.5, 22.0, Color(0.14, 0.17, 0.24))
	_add_static_box(30.85, 3.5, 18.0, 0.12, 2.2, 16.0, Color(1.0, 0.8, 0.5), Color(1.0, 0.66, 0.36), 1.5)
	_add_static_box(44.0, 8.15, 18.0, 12.0, 1.2, 5.0, Color(0.5, 0.16, 0.18), Color(1.0, 0.34, 0.3), 1.0)
	_add_static_box(-48.0, 4.5, 14.0, 26.0, 9.0, 22.0, Color(0.32, 0.35, 0.4))
	_add_static_box(-48.0, 10.2, 14.0, 27.0, 2.2, 23.0, Color(0.17, 0.2, 0.27))
	_add_static_box(-34.85, 4.0, 14.0, 0.14, 6.0, 14.0, Color(0.11, 0.12, 0.16))
	_add_static_box(-34.78, 1.2, 14.0, 0.08, 0.35, 14.0, Color(1.0, 0.8, 0.45), Color(1.0, 0.68, 0.35), 1.4)
	_add_static_box(52.0, 11.0, -42.0, 4.0, 22.0, 4.0, Color(0.46, 0.48, 0.54))
	_add_static_box(52.0, 23.2, -42.0, 7.4, 3.2, 7.4, Color(0.2, 0.26, 0.38))
	_add_static_box(48.3, 23.4, -42.0, 0.1, 1.4, 6.0, Color(1.0, 0.85, 0.6), Color(1.0, 0.72, 0.4), 1.8)
	_add_static_box(52.0, 25.0, -42.0, 8.0, 0.4, 8.0, Color(0.12, 0.14, 0.2))
	_add_static_box(52.0, 28.2, -42.0, 0.25, 6.0, 0.25, Color(0.7, 0.72, 0.78))
	_add_static_box(52.0, 31.2, -42.0, 0.45, 0.45, 0.45, Color(1.0, 0.32, 0.28), Color(1.0, 0.22, 0.18), 2.6)
	# Прожекторы перрона.
	_add_static_box(-18.0, 7.2, -22.0, 0.22, 14.4, 0.22, Color(0.5, 0.52, 0.58))
	_add_static_box(-18.0, 14.3, -22.0, 1.5, 0.35, 0.8, Color(0.2, 0.22, 0.27))
	_add_static_box(-18.0, 14.05, -22.0, 1.1, 0.12, 0.5, Color(1.0, 0.9, 0.7), Color(1.0, 0.82, 0.56), 2.6)
	_add_room_light(-12.0, 9.0, -11.5, 1.0, 24.0, Color(1.0, 0.82, 0.58))
	_add_room_light(-18.0, 13.6, -22.0, 1.3, 24.0, Color(1.0, 0.86, 0.64))

	# --- Бусты на перроне ---
	_place_boost_layout(BOEING_BOOSTS)

	# --- Трап (отдельный воксельный мир, умеет отъезжать) ---
	_build_boarding_bridge()

	# --- Самолёт: отдельный воксельный мир под движущимся корнем plane_root ---
	plane_root = Node3D.new()
	plane_root.name = "PlaneRoot"
	plane_root.position = Vector3.ZERO
	add_child(plane_root)
	plane_voxel = VoxelWorld.new()
	plane_voxel.name = "PlaneVoxels"
	plane_voxel.position = Vector3.ZERO
	plane_root.add_child(plane_voxel)
	_build_plane_voxels(plane_voxel)
	# Гермообшивка: словарь проектных блоков 0.5 м, разрушение которых вызывает разгерметизацию.
	plane_voxel.breach_blocks = _plane_breach_blocks
	plane_voxel.finalize_initial_build()
	plane_voxel.counting_house = true
	# Обломки самолёта — в мировых координатах и со скоростью носителя (ведут себя как в реальном полёте).
	plane_voxel.debris_world_root = self
	plane_voxel.debris_velocity_provider = Callable(self, "_plane_debris_velocity")
	plane_wreck_parts = []
	_plane_loose.clear()
	plane_tumble = Vector3.ZERO
	plane_fall_side = 1.0
	_plane_pressure_checked = false
	_plane_breach_local = Vector3.ZERO
	if not Events.voxels_destroyed.is_connected(_on_boeing_vox_destroyed):
		Events.voxels_destroyed.connect(_on_boeing_vox_destroyed)
	_build_plane_cabin_lights()
	_build_plane_door_leaf()
	plane_state = "ground"
	plane_door_closed = false
	plane_time = 0.0
	plane_speed = 0.0
	plane_vy = 0.0
	plane_pitch = 0.0
	plane_roll = 0.0
	_plane_prev_xf = plane_root.global_transform
	_plane_has_prev_xf = true
	_bridge_retract = 0.0
	decompression_active = false
	decompression_time = 0.0
	_plane_shake_acc = 0.0
	_decomp_shake_acc = 0.0
	# Частицы разгерметизации: струя морозного тумана из пробоины.
	_decomp_particles = CPUParticles3D.new()
	_decomp_particles.name = "DecompressionJet"
	_decomp_particles.emitting = false
	_decomp_particles.amount = 90
	_decomp_particles.lifetime = 1.3
	_decomp_particles.one_shot = false
	_decomp_particles.explosiveness = 0.25
	_decomp_particles.randomness = 0.65
	_decomp_particles.local_coords = false
	_decomp_particles.direction = Vector3.LEFT
	_decomp_particles.spread = 30.0
	_decomp_particles.initial_velocity_min = 4.5
	_decomp_particles.initial_velocity_max = 11.0
	_decomp_particles.gravity = Vector3(0, -1.2, 0)
	_decomp_particles.scale_amount_min = 0.5
	_decomp_particles.scale_amount_max = 1.8
	var dm := SphereMesh.new()
	dm.radius = 0.055
	dm.height = 0.11
	dm.radial_segments = 6
	dm.rings = 3
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.86, 0.93, 1.0)
	dmat.emission_enabled = true
	dmat.emission = Color(0.7, 0.84, 1.0)
	dmat.emission_energy_multiplier = 0.9
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color.a = 0.72
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.vertex_color_use_as_albedo = true
	dm.material = dmat
	_decomp_particles.mesh = dm
	add_child(_decomp_particles)
	_decomp_glow = OmniLight3D.new()
	_decomp_glow.light_color = Color(0.62, 0.82, 1.0)
	_decomp_glow.light_energy = 0.0
	_decomp_glow.omni_range = 9.0
	_decomp_glow.shadow_enabled = false
	add_child(_decomp_glow)
	# Базовые параметры тумана нужны после применения графического пресета.
	_base_fog_density = _env_node.environment.fog_density if _env_node != null and _env_node.environment != null else 0.0052


# ---------------------------------------------------------------- Состояние самолёта

func target_voxel() -> VoxelWorld:
	# Для «VIBE-747а» целью контракта и прогрессом считается отдельный воксельный мир самолёта.
	if map_id == "boeing" and plane_voxel != null:
		return plane_voxel
	return voxel


func heat_at(world_pos: Vector3, radius: float = 1.15) -> bool:
	if voxel != null and voxel.heat_at(world_pos, radius):
		return true
	if plane_voxel != null and plane_voxel.heat_at(world_pos, radius):
		return true
	return false


func is_decompression_active() -> bool:
	return decompression_active


func plane_integrity() -> float:
	if plane_voxel == null:
		return 1.0
	return clampf(1.0 - plane_voxel.get_raw_damage_ratio(), 0.0, 1.0)


func _plane_speed_kmh() -> int:
	return int(round(plane_speed * 3.6))


func plane_status_text() -> String:
	if map_id != "boeing":
		return ""
	var integ := int(round(plane_integrity() * 100.0))
	var head := ""
	match plane_state:
		"ground":
			head = "САМОЛЁТ НА ПОЛОСЕ · ВОЙДИТЕ В САЛОН ЧЕРЕЗ ТРАП"
		"closing":
			head = "ПОСАДКА · ДВЕРЬ ЗАКРЫВАЕТСЯ, ТРАП ОТЪЕЗЖАЕТ"
		"roll":
			head = "РАЗБЕГ ПО ВПП · %d КМ/Ч" % _plane_speed_kmh()
		"climb":
			head = "ВЗЛЁТ · ВЫСОТА %d М · %d КМ/Ч" % [int(round(plane_root.position.y if plane_root != null else 0.0)), _plane_speed_kmh()]
		"cruise":
			head = "КРУИЗ · ВЫСОТА %d М · %d КМ/Ч" % [int(round(plane_root.position.y if plane_root != null else 0.0)), _plane_speed_kmh()]
		"falling":
			head = "КРИТИЧЕСКИЕ ПОВРЕЖДЕНИЯ · САМОЛЁТ ПАДАЕТ!"
		"crashed":
			head = "КРУШЕНИЕ · ОБЛОМКИ НА ЗЕМЛЕ"
	var tail := "  ·  ПРОЧНОСТЬ %d%%" % integ
	if decompression_active and plane_state != "crashed":
		tail += "  ·  РАЗГЕРМЕТИЗАЦИЯ!"
	return "РЕЙС VIBE-747  ·  " + head + tail


func _player_in_cabin(player: Node3D) -> bool:
	if plane_root == null or player == null:
		return false
	var lp := plane_root.global_transform.affine_inverse() * player.global_position
	# Весь салон вместе с кабиной пилотов (z до -19.4) и хвостовым тамбуром за задней стенкой (z до 18.5).
	# Входная дверь-пробка занимает x от -3.5 до -3.0 у z≈-12: считаем игрока вошедшим только когда он
	# отошёл от двери (x > -2.55), иначе створка закрывалась бы прямо в игроке и защемляла его.
	return lp.x > -2.55 and lp.x < 3.4 and lp.z > -19.4 and lp.z < 18.5 and lp.y > 2.65 and lp.y < 5.9


## Воксельная модель входной двери (створка-пробка 0.5×2.0×1.5 м, 0.125 м клетки): светлая панель
## с ливрейной полосой, тёмной рамкой, иллюминатором-портором и ручкой изнутри. Ключи — локальные
## мелкие клетки (0..3, 0..15, 0..11); при закрытии створка «встаёт» в проём как часть plane_voxel.
func _make_plane_door_cells() -> Dictionary:
	var M := VoxelMaterials.Mat
	var cells := {}
	for lx in 4:
		for ly in 16:
			for lz in 12:
				var qy: int = 12 + (ly >> 1)
				var mat: int = M.PLASTER
				if qy <= 13:
					mat = M.WALLPAPER
				elif qy == 14:
					mat = M.DECK
				elif qy >= 19:
					mat = M.TILE
				if ly == 0 or ly == 15 or lz == 0 or lz == 11:
					mat = M.TILE if (lx == 3 or lx == 0) else M.BRICK_DARK
				cells[Vector3i(lx, ly, lz)] = mat
	# Иллюминатор-портор: скруглённая тёмная рамка и стекло на всю толщину створки.
	for lx in 4:
		for ly in range(4, 12):
			for lz in range(3, 9):
				if (ly == 4 or ly == 11) and (lz == 3 or lz == 8):
					continue
				if ly >= 5 and ly <= 10 and lz >= 4 and lz <= 7:
					cells[Vector3i(lx, ly, lz)] = M.GLASS
				else:
					cells[Vector3i(lx, ly, lz)] = M.BRICK_DARK
	# Ручка-скоба и табличка на внутренней стороне
	for ly in [8, 9]:
		for lz in [1, 2]:
			cells[Vector3i(3, ly, lz)] = M.TILE
	for ly in [5, 6]:
		for lz in [1, 2]:
			cells[Vector3i(3, ly, lz)] = M.FABRIC_CREAM
	return cells


## Создаёт анимированную створку входной двери (отдельное тело на plane_root): она плавно
## подъезжает и встаёт в проём, после чего её воксели переносятся в plane_voxel.
func _build_plane_door_leaf() -> void:
	if plane_root == null:
		return
	_plane_door_cells = _make_plane_door_cells()
	plane_door_leaf = StaticBody3D.new()
	plane_door_leaf.name = "EntryDoorLeaf"
	# Коллизия створки отключена: пока дверь выдвигается из стены, она не должна запирать проход;
	# после закрытия воксели двери становятся частью plane_voxel и получают обычную коллизию.
	plane_door_leaf.collision_layer = 0
	plane_door_leaf.collision_mask = 0
	plane_root.add_child(plane_door_leaf)
	var res: Dictionary = VoxelMesher.build(_plane_door_cells, _plane_door_cells, Vector3.ZERO)
	var center_off := Vector3(-0.25, -1.0, -0.75)
	var om = res.get("opaque")
	if om != null:
		var mi := MeshInstance3D.new()
		mi.name = "Opaque"
		mi.mesh = om
		mi.material_override = VoxelMaterials.structure_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.position = center_off
		plane_door_leaf.add_child(mi)
	var gm = res.get("glass")
	if gm != null:
		var gi := MeshInstance3D.new()
		gi.name = "Glass"
		gi.mesh = gm
		gi.material_override = VoxelMaterials.plane_glass_material()
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.position = center_off
		plane_door_leaf.add_child(gi)
	var faces: PackedVector3Array = res.get("faces", PackedVector3Array())
	if not faces.is_empty():
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		cs.shape = shape
		cs.position = center_off
		plane_door_leaf.add_child(cs)
	_plane_door_anim_t = 0.0
	_update_entry_door()


func _update_entry_door() -> void:
	if plane_door_leaf == null or not is_instance_valid(plane_door_leaf):
		return
	if plane_door_closed or plane_state == "crashed":
		plane_door_leaf.visible = false
		return
	var u: float = clampf(_plane_door_anim_t / PLANE_DOOR_CLOSE_TIME, 0.0, 1.0)
	# До начала закрытия дверь полностью убрана в стену (в проём/тамбур) и не видна снаружи.
	if u <= 0.02:
		plane_door_leaf.visible = false
		plane_door_leaf.position = Vector3(-3.5 + 0.62, 4.0, -11.75)
		plane_door_leaf.rotation = Vector3.ZERO
		return
	plane_door_leaf.visible = true
	# Дверь-пробка плавно выдвигается из стены (из глубины проёма наружу) и садится в проём:
	# 0..0.8 — плавный выход из стены, 0.78..1 — мягкая посадка вплотную к обшивке.
	var k1: float = smoothstep(0.0, 0.8, u)
	var k2: float = smoothstep(0.78, 1.0, u)
	var xoff: float = 0.62 * (1.0 - k1) + 0.06 * (1.0 - k2)
	plane_door_leaf.position = Vector3(-3.5 + xoff, 4.0, -11.75)
	plane_door_leaf.rotation = Vector3.ZERO


func _plane_close_door() -> void:
	if plane_voxel == null or plane_door_closed:
		return
	plane_voxel.counting_house = true
	var before := plane_voxel.cells.size()
	if _plane_door_cells.is_empty():
		_plane_door_cells = _make_plane_door_cells()
	var blocks_hit := {}
	for ck in _plane_door_cells.keys():
		var c: Vector3i = ck
		var fc := Vector3i(c.x - 30, 24 + c.y, -100 + c.z)
		plane_voxel.set_cell_fine(fc, int(_plane_door_cells[ck]))
		plane_voxel._mark_cell_dirty(fc)
		blocks_hit[Vector3i(floori(fc.x / 4.0), floori(fc.y / 4.0), floori(fc.z / 4.0))] = true
	for bk in blocks_hit.keys():
		_plane_breach_blocks[bk] = true
	plane_voxel._rebuild_dirty()
	plane_voxel.total_house += plane_voxel.cells.size() - before
	plane_door_closed = true
	_plane_door_anim_t = PLANE_DOOR_CLOSE_TIME
	if plane_door_leaf != null and is_instance_valid(plane_door_leaf):
		plane_door_leaf.visible = false


func _start_decompression(pos: Vector3) -> void:
	if decompression_active:
		return
	decompression_active = true
	decompression_time = 0.0
	_decomp_breach_world = pos
	_decomp_erode_acc = 0.0
	_decomp_erode_total = 0
	_decomp_erode_cubes = 0
	_decomp_rng.seed = 4242
	_decomp_candidates = []
	_decomp_near = []
	_decomp_near_step = 0
	if _plane_breach_local == Vector3.ZERO and plane_root != null:
		_plane_breach_local = plane_root.global_transform.affine_inverse() * pos
	_decomp_shake_acc = 0.0
	Events.decompression_started.emit(pos)
	Events.camera_shake.emit(0.75)
	Sfx.play("glass", -2.0, 0.75, 0.06, 0.1)
	Sfx.play("creak", -4.0, 0.6, 0.05, 0.1)


func _plane_start_falling() -> void:
	if plane_state == "falling" or plane_state == "crashed":
		return
	plane_state = "falling"
	plane_time = 0.0
	plane_fall_side = 1.0 if (int(Time.get_ticks_msec() / 97) % 2 == 0) else -1.0
	# Кубическое падение: задаём угловую скорость сразу по трём осям (тангаж вниз + рыскание + крен),
	# чтобы корпус кувыркался как свободно брошенный ящик, а не уходил плавным «рулетом» в один крен.
	plane_tumble = Vector3(-0.62, 0.5 * plane_fall_side, 1.05 * plane_fall_side)
	plane_vy = minf(plane_vy, 0.0) - 2.0
	Events.plane_state_changed.emit("falling")
	Events.camera_shake.emit(0.55)
	Sfx.play("creak", -1.0, 0.55, 0.05, 0.1)
	Sfx.play("collapse", -3.0, 0.7, 0.05, 0.1)


## Глушилка на борту VIBE-747: лайнер теряет управление и падает (в полёте или на земле — вплоть до крушения).
func trigger_jammer_fall() -> bool:
	if map_id != "boeing" or plane_root == null:
		return false
	if plane_state == "crashed" or plane_state == "falling":
		return plane_state == "falling"
	_plane_start_falling()
	return true


func _plane_lowest_y() -> float:
	if plane_root == null:
		return 0.0
	var xf := plane_root.global_transform
	var lowest := 1.0e9
	for p in PLANE_HULL_POINTS:
		var w: Vector3 = xf * p
		lowest = minf(lowest, w.y)
	return lowest


func _plane_crash() -> void:
	if plane_state == "crashed":
		return
	plane_state = "crashed"
	plane_time = 0.0
	var crash_vel := Vector3(0.0, clampf(plane_vy, -24.0, 0.0), -plane_speed * 0.35)
	var impact_speed := clampf(-plane_vy * 0.55 + plane_speed * 0.25, 5.0, 26.0)
	# Предметы, летевшие на борту в системе самолёта, при крушении получают его скорость и становятся
	# обычными мировыми телами (дальше падают и разлетаются вместе с обломками).
	_release_plane_loose_bodies(Vector3(0.0, clampf(plane_vy, -24.0, 0.0), -plane_speed))
	plane_speed = 0.0
	plane_vy = 0.0
	# Аккуратно опускаем/приподнимаем корпус, чтобы самая низкая точка легла на землю.
	var low := _plane_lowest_y()
	if plane_root != null:
		plane_root.position.y -= (low - 0.12)
	var xf := plane_root.global_transform
	var cpos := xf * Vector3(0.0, 1.8, -8.0)
	var nose_hit := xf * Vector3(0.0, 0.0, -10.5)
	nose_hit.y = 0.0
	_plane_crash_world = xf * Vector3(0.0, 1.5, 0.0)
	_crash_focus = Vector2(nose_hit.x, nose_hit.z + 5.0)
	_ground_focus_last = _crash_focus
	# Если игрок летел в салоне, при крушении с кувырканием искореженный салон может оказаться высоко
	# над землёй. Чтобы игрока не убило падением из перевёрнутого корпуса, выбрасываем его на землю
	# у места удара (в момент взрыва и разлёта обломков это выглядит как выброс из салона).
	var pl_crash := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if pl_crash != null and is_instance_valid(pl_crash) and not pl_crash.dead and _player_aboard_carry:
		var gpos := pl_crash.global_position
		var gy := 0.12
		if _ground_terrain != null and _ground_terrain.has_chunk_at(gpos.x, gpos.z):
			gy = maxf(gy, _ground_terrain.height_at(gpos.x, gpos.z) + 0.06)
		if gpos.y > gy + 0.4:
			pl_crash.global_position = Vector3(gpos.x, gy, gpos.z)
			pl_crash.velocity = Vector3.ZERO
			pl_crash.set("_was_on_floor", true)
			pl_crash.set("_land_vel", 0.0)
	# 1. Земля в месте удара ломается на кубики: воронки от носа, фюзеляжа и мотогондол + разбросанный грунт.
	var ground_cells := 0
	if _ground_terrain != null:
		_ground_terrain.update_focus(nose_hit.x, nose_hit.z + 2.0, false, false)
		_ground_terrain.ensure_around(nose_hit, 14.5)
		var touched_all: Array = []
		var hit_pts := [
			[xf * Vector3(0.0, 0.0, -10.5), 6.6, 5],
			[xf * Vector3(0.0, 0.0, 1.0), 5.5, 4],
			[xf * Vector3(-7.0, 0.0, 3.0), 4.3, 3],
			[xf * Vector3(7.0, 0.0, 3.0), 4.3, 3],
		]
		for hi in hit_pts.size():
			var hp: Array = hit_pts[hi]
			var gw: Vector3 = hp[0]
			gw.y = 0.0
			var res: Dictionary = _ground_terrain.shatter_world(gw, float(hp[1]), int(hp[2]), 17 + hi * 5, false, false)
			ground_cells += int(res.get("cells", 0))
			for tk in res.get("touched", []):
				touched_all.append(tk)
			_spawn_ground_cubes(gw, res.get("samples", []), hi)
		_ground_terrain.rebuild_chunks(touched_all)
	# 2. Падение с высоты: край, которым лайнер бьётся о землю, рассыпается кубиками (около четверти
	#    вокселей), остаток разламывается на воксельные осколки; часть сегментов ломается дополнительно.
	var brk: Dictionary = _plane_break_apart(xf, crash_vel, impact_speed)
	_plane_crash_ground_cells = ground_cells
	_plane_crash_parts = int(brk.get("parts", 0))
	# 3. Эффекты крушения.
	Events.plane_state_changed.emit("crashed")
	Events.camera_shake.emit(1.0)
	Events.explosion_visual.emit(cpos, 9.0)
	# Второй очаг — только визуал/дым без повторного урона игроку.
	var cpos2 := xf * Vector3(0.0, 0.6, 2.5)
	_fire_particles(cpos2, 5.5)
	if _dfx != null:
		_dfx.explosion(cpos2, 5.0)
	Sfx.play("explosion", -3.0, 0.55, 0.07, 0.12)
	Sfx.play("collapse", -1.0, 0.78, 0.05, 0.1)
	Events.debris_burst.emit(cpos, [Color(0.72, 0.72, 0.7), Color(0.22, 0.24, 0.28), Color(1.0, 0.5, 0.2)], 24, 5.2)
	Events.debris_burst.emit(nose_hit + Vector3(0.0, 0.6, 0.0), [Color(0.23, 0.28, 0.21), Color(0.26, 0.22, 0.17), Color(0.33, 0.31, 0.24)], 20, 6.2)
	if _dfx != null:
		_dfx.explosion(nose_hit + Vector3(0.0, 1.0, 0.0), 6.5)
	if not decompression_active:
		_start_decompression(cpos)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		var d := player.global_position.distance_to(cpos)
		if d < 12.0:
			Events.damage_player.emit(55.0 * clampf(1.0 - d / 14.0, 0.35, 1.0), "explosion", cpos)


## Номер куска самолёта по локальным координатам (м): 0 — нос, 1/2 — салон, 3 — хвост,
## 4/5 — левое крыло (корень/консоль), 6/7 — правое крыло.
func _plane_piece_bucket(x: float, z: float) -> int:
	if absf(x) >= 4.1 and z < 14.2:
		if x < 0.0:
			return 5 if x < -11.0 else 4
		return 7 if x > 11.0 else 6
	if z >= 5.4:
		return 3
	if z < -6.8:
		return 0
	if z < -0.8:
		return 1
	return 2


## Имена сегментов лайнера (индексы 0..16) для осколков-кусков.
const PLANE_PIECE_NAMES := ["Nose", "Cockpit", "CabinF", "CabinM1", "CabinM2", "CabinM3", "CabinR", "Tail", "Fin", "WingL1", "WingL2", "WingL3", "WingL4", "WingR1", "WingR2", "WingR3", "WingR4"]
## Сегменты, которые при ударе ломаются дополнительно: теряют ещё кубики и раскалываются на два осколка.
const PLANE_EXTRA_BREAK_BUCKETS := [3, 5, 10, 12, 15]
## Параметры разлёта осколков: [side, up, fwd, vel_frac, spin_x, spin_y, spin_z].
const PLANE_PIECE_MOTION := [
	[0.0, 0.7, 0.4, 0.45, -1.3, 0.5, 0.4],
	[0.2, 1.0, 0.4, 0.42, 0.7, 0.8, 0.6],
	[0.4, 1.3, 0.3, 0.36, -0.5, 0.7, 0.5],
	[-0.3, 1.5, 0.2, 0.34, 0.5, -0.6, 0.6],
	[0.3, 1.6, 0.1, 0.32, -0.6, 0.5, -0.5],
	[-0.3, 1.4, 0.1, 0.34, 0.4, -0.5, 0.5],
	[0.2, 1.3, 0.2, 0.34, -0.4, 0.6, -0.5],
	[-0.9, 2.6, 0.3, 0.34, -1.1, 0.9, 0.8],
	[0.7, 3.4, 0.3, 0.30, -1.2, 1.0, 0.9],
	[-1.6, 1.6, 0.3, 0.42, 0.5, 0.4, -1.4],
	[-2.4, 2.1, 0.25, 0.40, 0.7, 0.6, -1.9],
	[-3.6, 2.8, 0.2, 0.38, 0.9, 1.0, -2.3],
	[-4.6, 3.3, 0.15, 0.36, 1.0, 1.3, -2.6],
	[1.6, 1.6, 0.3, 0.42, 0.5, -0.4, 1.4],
	[2.4, 2.1, 0.25, 0.40, 0.7, -0.6, 1.9],
	[3.6, 2.8, 0.2, 0.38, 0.9, -1.0, 2.3],
	[4.6, 3.3, 0.15, 0.36, 1.0, -1.3, 2.6],
]


func _plane_cell_hash(c: Vector3i) -> float:
	var n := ((c.x * 73856093) ^ (c.y * 19349663) ^ (c.z * 83492791)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


## Сегмент осколка по локальным координатам точки (м): крылья за фюзеляжем (|x| >= 4.1) — 4 сегмента
## по размаху на каждое крыло (9..12 левое, 13..16 правое); фюзеляж — зоны по z (нос, кабина, салон,
## хвост) и высоте (киль).
func _plane_piece_bucket_at(x: float, y: float, z: float) -> int:
	if absf(x) >= 4.1 and z < 14.2:
		var seg: int = clampi(int((absf(x) - 4.1) / 3.9), 0, 3)
		return (9 + seg) if x < 0.0 else (13 + seg)
	if z < -14.6:
		return 0
	if z < -10.2:
		return 1
	if z < -5.6:
		return 2
	if z < -1.4:
		return 3
	if z < 3.0:
		return 4
	if z < 7.4:
		return 5
	if z < 11.8:
		return 6
	if y >= 6.9:
		return 8
	return 7


## Разламывает статический самолёт при ударе о землю. Сначала «край удара» (брюхо, нос и борт, которыми
## лайнер пришёл в землю, — по направлению падения в локальных осях) рассыпается кубиками: доля растёт
## с силой удара и на круизном падении составляет около четверти самолёта. Остаток делится на
## воксельные осколки VoxelPiece (их можно бить и расстреливать). Несколько сегментов (середина салона,
## консоли крыльев) ломаются дополнительно: теряют ещё кубики и раскалываются на два осколка.
## Возвращает сводку {"parts", "shatter_cells", "shatter_ratio", "cubes", "extra_parts"}.
func _plane_break_apart(xf: Transform3D, crash_vel: Vector3, impact_speed: float) -> Dictionary:
	var out := {"parts": 0, "shatter_cells": 0, "shatter_ratio": 0.0, "cubes": 0, "extra_parts": 0}
	if plane_voxel == null or plane_voxel.cells.is_empty():
		return out
	var pv := plane_voxel
	var total_cells: int = pv.cells.size()
	var basis: Basis = xf.basis
	var down_l: Vector3 = (basis.inverse() * Vector3.DOWN).normalized()
	# Доля разрушения от удара: небольшая высота — почти незаметно, круизное падение — четверть самолёта.
	var frac: float = 0.25 * smoothstep(1.5, 11.0, impact_speed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 29001
	# --- 1. Порог по «низости» в направлении удара (гистограмма, без полной сортировки) ---
	var nbins := 1024
	var hist := PackedInt32Array()
	hist.resize(nbins)
	hist.fill(0)
	var mn := 1.0e9
	var mx := -1.0e9
	var scores := PackedFloat32Array()
	scores.resize(total_cells)
	var ci := 0
	for ck in pv.cells.keys():
		var c: Vector3i = ck
		var pm := (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * VoxelWorld.CELL
		var s: float = pm.dot(down_l) + (_plane_cell_hash(c) - 0.5) * 0.42
		scores[ci] = s
		ci += 1
		mn = minf(mn, s)
		mx = maxf(mx, s)
	var inv_span: float = float(nbins - 1) / maxf(0.001, mx - mn)
	for s2 in scores:
		hist[clampi(int((s2 - mn) * inv_span), 0, nbins - 1)] += 1
	var want: int = int(round(float(total_cells) * frac))
	var acc := 0
	var cut_bin := nbins - 1
	for b in range(nbins - 1, -1, -1):
		acc += hist[b]
		if acc >= want:
			cut_bin = b
			break
	var threshold: float = mn + (float(cut_bin) - 0.5) / inv_span
	# --- 2. Раскладываем воксели: разрушенные — в облако кубиков, остальные — по сегментам ---
	var buckets: Dictionary = {}          # id -> {глобальная клетка: материал}
	var chunk_bucket: Dictionary = {}     # глобальный чанк -> id (или -999, если чанк смешанный)
	var chunk_removed: Dictionary = {}    # глобальный чанк -> true (в чанке что-то выбито)
	var samples: Array = []               # [Vector3 (локальные метры), mat] для кубиков
	var sample_cap := 900
	var shatter_n := 0
	ci = 0
	for ck2 in pv.cells.keys():
		var c2: Vector3i = ck2
		var mat: int = int(pv.cells[ck2])
		var cc := Vector3i(c2.x >> 4, c2.y >> 4, c2.z >> 4)
		var pm2 := (Vector3(c2) + Vector3(0.5, 0.5, 0.5)) * VoxelWorld.CELL
		if scores[ci] >= threshold:
			shatter_n += 1
			ci += 1
			chunk_removed[cc] = true
			if samples.size() < sample_cap:
				samples.append([pm2, mat])
			elif rng.randf() < float(sample_cap) / float(shatter_n):
				samples[rng.randi() % sample_cap] = [pm2, mat]
			continue
		ci += 1
		var bid: int = _plane_piece_bucket_at(pm2.x, pm2.y, pm2.z)
		if not buckets.has(bid):
			buckets[bid] = {}
		(buckets[bid] as Dictionary)[c2] = mat
		if chunk_bucket.has(cc):
			if int(chunk_bucket[cc]) != bid:
				chunk_bucket[cc] = -999
		else:
			chunk_bucket[cc] = bid
	# --- 3. Дополнительное разрушение отдельных сегментов: ещё кубики и раскол на два осколка ---
	var split_entries: Array = []         # {"cells": {}, "name": String, "base": int}
	var extra_removed := 0
	var extra_cubes: Array = []           # [Vector3 локальные метры, mat]
	for bid0 in PLANE_EXTRA_BREAK_BUCKETS:
		var bid1: int = int(bid0)
		if not buckets.has(bid1):
			continue
		var bmap: Dictionary = buckets[bid1]
		var extra_want: int = int(round(float(bmap.size()) * 0.12))
		if extra_want < 8:
			continue
		var scored2: Array = []
		for bck in bmap.keys():
			var bc: Vector3i = bck
			var bpm := (Vector3(bc) + Vector3(0.5, 0.5, 0.5)) * VoxelWorld.CELL
			scored2.append([bpm.dot(down_l) + (_plane_cell_hash(bc) - 0.5) * 0.5, bc])
		scored2.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
		for i in mini(extra_want, scored2.size()):
			var rc: Vector3i = scored2[i][1]
			if bmap.has(rc):
				var rm: int = int(bmap[rc])
				bmap.erase(rc)
				extra_removed += 1
				var rcc := Vector3i(rc.x >> 4, rc.y >> 4, rc.z >> 4)
				chunk_removed[rcc] = true
				extra_cubes.append([(Vector3(rc) + Vector3(0.5, 0.5, 0.5)) * VoxelWorld.CELL, rm])
		# Раскол сегмента на две части: крылья — по размаху, фюзеляж — по z.
		var axis: int = 0 if (bid1 >= 9 and bid1 <= 16) else 2
		var lo_v := 1.0e9
		var hi_v := -1.0e9
		for bck2 in bmap.keys():
			var bc2: Vector3i = bck2
			var v: float = (float(bc2.x) if axis == 0 else float(bc2.z)) * VoxelWorld.CELL
			lo_v = minf(lo_v, v)
			hi_v = maxf(hi_v, v)
		var mid: float = (lo_v + hi_v) * 0.5
		var sub_a := {}
		var sub_b := {}
		for bck3 in bmap.keys():
			var bc3: Vector3i = bck3
			var v2: float = (float(bc3.x) if axis == 0 else float(bc3.z)) * VoxelWorld.CELL
			if v2 < mid:
				sub_a[bck3] = bmap[bck3]
			else:
				sub_b[bck3] = bmap[bck3]
		split_entries.append({"cells": sub_a, "name": PLANE_PIECE_NAMES[bid1] + "_a", "base": bid1})
		split_entries.append({"cells": sub_b, "name": PLANE_PIECE_NAMES[bid1] + "_b", "base": bid1})
		# Чанки расколотого сегмента строим заново (граница раскола может проходить внутри чанка).
		for bck4 in bmap.keys():
			var bc4: Vector3i = bck4
			chunk_bucket.erase(Vector3i(bc4.x >> 4, bc4.y >> 4, bc4.z >> 4))
		buckets.erase(bid1)
	# --- 4. Кубики от удара: облако из разрушенного края ---
	var cube_frac: float = clampf(float(shatter_n + extra_removed) / float(maxi(1, total_cells)), 0.0, 0.6)
	var cube_target: int = mini(170, maxi(80, int(cube_frac * 640.0)))
	var cube_count := 0
	if not samples.is_empty():
		for i in cube_target:
			var sp: Array = samples[(i * 7 + rng.randi()) % samples.size()]
			var wp: Vector3 = xf * (sp[0] as Vector3)
			var col: Color = VoxelMaterials.dust_color(int(sp[1]))
			var shade: float = rng.randf_range(-0.12, 0.14)
			col = Color(clampf(col.r + shade, 0.0, 1.0), clampf(col.g + shade, 0.0, 1.0), clampf(col.b + shade, 0.0, 1.0))
			var sz: float = 0.15 + rng.randf() * rng.randf() * 0.46
			var lv := Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(1.4, 6.2), rng.randf_range(-4.5, 3.0))
			var vel: Vector3 = crash_vel * 0.38 + basis * lv
			if vel.length() > 19.0:
				vel = vel.normalized() * 19.0
			_spawn_loose_cube(wp + basis * Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2)), col, sz, vel, rng)
			cube_count += 1
	var extra_n := mini(24, extra_cubes.size())
	var extra_step: float = float(extra_cubes.size()) / float(maxi(1, extra_n))
	for ei in extra_n:
		var ec: Array = extra_cubes[int(float(ei) * extra_step + float((ei * 37) % maxi(1, int(extra_step) + 1))) % extra_cubes.size()]
		var ep: Vector3 = xf * (ec[0] as Vector3)
		var ecol: Color = VoxelMaterials.dust_color(int(ec[1]))
		var esz: float = 0.15 + rng.randf() * 0.32
		var evel: Vector3 = crash_vel * 0.4 + basis * Vector3(rng.randf_range(-3.5, 3.5), rng.randf_range(1.5, 5.5), rng.randf_range(-4.0, 3.0))
		if evel.length() > 19.0:
			evel = evel.normalized() * 19.0
		_spawn_loose_cube(ep, ecol, esz, evel, rng)
		cube_count += 1
	# --- 5. Создаём воксельные осколки (сначала крупные — им разрешаем дополнительно ломаться при падении) ---
	var piece_entries: Array = []   # [name, base_bucket, cells]
	for bid2 in buckets.keys():
		var bcell: Dictionary = buckets[bid2]
		if bcell.size() < 12:
			continue
		piece_entries.append([PLANE_PIECE_NAMES[int(bid2)], int(bid2), bcell])
	var extra_parts := 0
	for se in split_entries:
		var sd: Dictionary = se
		var scells: Dictionary = sd["cells"]
		if scells.size() < 12:
			continue
		piece_entries.append([str(sd["name"]), int(sd["base"]), scells])
		extra_parts += 1
	piece_entries.sort_custom(func(a: Array, b: Array) -> bool: return (a[2] as Dictionary).size() > (b[2] as Dictionary).size())
	var made := 0
	var fall_budget := 6
	for pe in piece_entries:
		var cells_g: Dictionary = pe[2]
		if cells_g.size() < 12:
			continue
		var pc := _make_voxel_wreck_piece(str(pe[0]), int(pe[1]), cells_g, chunk_bucket, chunk_removed, xf, basis, crash_vel, impact_speed)
		if pc != null:
			made += 1
			if fall_budget > 0 and cells_g.size() >= 2200:
				pc.allow_fall_break = true
				fall_budget -= 1
	# Статический самолёт исчезает: все его воксели теперь в физических осколках и кубиках.
	pv.cells.clear()
	pv.block_counts.clear()
	pv.link_i.clear()
	pv.fires.clear()
	pv.dirty_chunks.clear()
	pv.dirty_collision_chunks.clear()
	pv.chunk_base_cols.clear()
	pv.roof_dirty.clear()
	pv.roof_full_dirty = true
	pv.breach_hit_blocks.clear()
	pv.breach_pending.clear()
	pv.destroyed_house = maxi(pv.total_house, pv.destroyed_house)
	for ch in pv.chunk_nodes.values():
		if is_instance_valid(ch):
			ch.queue_free()
	pv.chunk_nodes.clear()
	for rec in pv.dynamic_records:
		var old_rb = rec.get("rb")
		if is_instance_valid(old_rb):
			old_rb.queue_free()
	pv.dynamic_records.clear()
	out["parts"] = made
	out["shatter_cells"] = shatter_n + extra_removed
	out["shatter_ratio"] = float(shatter_n + extra_removed) / float(maxi(1, total_cells))
	out["cubes"] = cube_count
	out["extra_parts"] = extra_parts
	_plane_crash_extra_parts = extra_parts
	_plane_crash_shatter_cells = shatter_n + extra_removed
	_plane_crash_shatter_ratio = float(shatter_n + extra_removed) / float(maxi(1, total_cells))
	_plane_crash_cubes = cube_count
	return out


## Создаёт воксельный осколок VoxelPiece из группы глобальных вокселей самолёта: меши чанков (готовые
## переиспользуются для нетронутых чанков), выпуклые коллайдеры, скорость и кувыркание по сегменту.
func _make_voxel_wreck_piece(piece_label: String, base_id: int, cells_g: Dictionary, chunk_bucket: Dictionary, chunk_removed: Dictionary, xf: Transform3D, basis: Basis, crash_vel: Vector3, impact_speed: float) -> VoxelPiece:
	if cells_g.is_empty():
		return null
	var mn := Vector3i(1 << 29, 1 << 29, 1 << 29)
	var mx := Vector3i(-(1 << 29), -(1 << 29), -(1 << 29))
	for ck in cells_g.keys():
		var c: Vector3i = ck
		mn.x = mini(mn.x, c.x)
		mn.y = mini(mn.y, c.y)
		mn.z = mini(mn.z, c.z)
		mx.x = maxi(mx.x, c.x)
		mx.y = maxi(mx.y, c.y)
		mx.z = maxi(mx.z, c.z)
	var base_cc := Vector3i(floori(mn.x / 16.0), floori(mn.y / 16.0), floori(mn.z / 16.0))
	var origin_c := base_cc * 16
	var local := {}
	var chunks := {}
	for ck2 in cells_g.keys():
		var c2: Vector3i = ck2
		local[c2 - origin_c] = int(cells_g[ck2])
		chunks[Vector3i((c2.x >> 4) - base_cc.x, (c2.y >> 4) - base_cc.y, (c2.z >> 4) - base_cc.z)] = true
	# Готовые меши исходных чанков для нетронутых и неразделённых чанков.
	var reuse := {}
	var src_chunks: Dictionary = plane_voxel.chunk_nodes
	for lcc_key in chunks.keys():
		var lcc: Vector3i = lcc_key
		var cc: Vector3i = lcc + base_cc
		if int(chunk_bucket.get(cc, -999)) == base_id and not chunk_removed.has(cc) and src_chunks.has(cc):
			var body = src_chunks[cc]
			if body != null and is_instance_valid(body):
				var mi := body.get_node_or_null("Opaque") as MeshInstance3D
				var gi := body.get_node_or_null("Glass") as MeshInstance3D
				reuse[lcc] = {"opaque": mi.mesh if mi != null else null, "glass": gi.mesh if gi != null else null}
	var piece := VoxelPiece.new()
	piece.name = "VoxelPiece_" + piece_label
	piece.piece_name = piece_label
	piece.mass = clampf(float(local.size()) * 0.02, 14.0, 2800.0)
	piece.collision_layer = 2
	piece.collision_mask = 11
	piece.continuous_cd = false
	piece.linear_damp = 0.06
	piece.angular_damp = 0.4
	piece.can_sleep = true
	piece.add_to_group("plane_wreck")
	piece.set_meta("plane_piece", piece_label)
	piece.glass_override = plane_voxel.glass_override if plane_voxel != null and plane_voxel.glass_override != null else VoxelMaterials.glass_material()
	piece.fx_cb = Callable(self, "_spawn_piece_cube")
	piece.on_created = Callable(self, "_register_wreck_piece")
	piece.on_destroyed = Callable(self, "_unregister_wreck_piece")
	piece.setup(local, origin_c)
	piece.finish_setup(reuse)
	add_child(piece)
	var body_local: Vector3 = Vector3(origin_c.x, origin_c.y, origin_c.z) * VoxelWorld.CELL + piece.center_m
	piece.global_transform = Transform3D(basis, xf * body_local)
	var mo: Array = PLANE_PIECE_MOTION[clampi(base_id, 0, PLANE_PIECE_MOTION.size() - 1)]
	var fwd_v: float = -impact_speed * float(mo[3])
	var v_local := Vector3(float(mo[0]), float(mo[1]), fwd_v * 0.4)
	var v_world: Vector3 = basis * v_local + Vector3(crash_vel.x, crash_vel.y * 0.35, crash_vel.z * 0.35) + Vector3(0.0, 0.0, fwd_v * 0.45)
	if v_world.length() > 20.0:
		v_world = v_world.normalized() * 20.0
	piece.linear_velocity = v_world
	piece.angular_velocity = basis * Vector3(float(mo[4]), float(mo[5]), float(mo[6])) * 0.7
	plane_wreck_parts.append(piece)
	return piece


## Регистрирует отделившийся от осколка кусок в списке обломков самолёта.
func _register_wreck_piece(pc: VoxelPiece) -> void:
	if pc != null and is_instance_valid(pc) and not plane_wreck_parts.has(pc):
		plane_wreck_parts.append(pc)


## Убирает уничтоженный осколок из списка обломков.
func _unregister_wreck_piece(pc: VoxelPiece) -> void:
	plane_wreck_parts.erase(pc)
	_plane_crash_parts = plane_wreck_parts.size()


## Колбэк VoxelPiece: физический кубик-обломок от удара по осколку.
func _spawn_piece_cube(pos: Vector3, color: Color, size: float, vel: Vector3) -> void:
	_spawn_loose_cube(pos, color, size, vel, null)





func _greedy_blocks(blocks: Dictionary, max_boxes: int) -> Array:
	var remaining := blocks.duplicate()
	var out: Array = []
	for key in blocks.keys():
		var b: Vector3i = key
		if not remaining.has(b):
			continue
		var x0 := b.x
		var y0 := b.y
		var z0 := b.z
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
		out.append([x0, x1, y0, y1, z0, z1])
		if out.size() > max_boxes:
			return []
	return out


## Выпуклые боксы куска: блоки 1 м (из q-блоков 0.25 м) → жадное слияние; при переполнении — сетка 2 м;
## в крайнем случае — один общий AABB. Результат — в координатах мелких клеток 0.125 м.
func _plane_piece_boxes(blocks_q: Dictionary) -> Array:
	if blocks_q.is_empty():
		return []
	var g1 := _greedy_blocks(blocks_q, 44)
	if not g1.is_empty():
		return _qboxes_to_fine(g1, 8)
	var blocks2 := {}
	for bk in blocks_q.keys():
		var b: Vector3i = bk
		blocks2[Vector3i(b.x >> 1, b.y >> 1, b.z >> 1)] = true
	var g2 := _greedy_blocks(blocks2, 64)
	if not g2.is_empty():
		return _qboxes_to_fine(g2, 16)
	var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var mx := Vector3i(-(1 << 20), -(1 << 20), -(1 << 20))
	for bk2 in blocks_q.keys():
		var b2: Vector3i = bk2
		mn.x = mini(mn.x, b2.x)
		mn.y = mini(mn.y, b2.y)
		mn.z = mini(mn.z, b2.z)
		mx.x = maxi(mx.x, b2.x)
		mx.y = maxi(mx.y, b2.y)
		mx.z = maxi(mx.z, b2.z)
	return [[mn.x * 8, mx.x * 8 + 7, mn.y * 8, mx.y * 8 + 7, mn.z * 8, mx.z * 8 + 7]]


func _qboxes_to_fine(boxes: Array, factor: int) -> Array:
	var out: Array = []
	for bx in boxes:
		var a: Array = bx
		out.append([int(a[0]) * factor, int(a[1]) * factor + factor - 1, int(a[2]) * factor, int(a[3]) * factor + factor - 1, int(a[4]) * factor, int(a[5]) * factor + factor - 1])
	return out


## Кубики грунта из воронки: разлетаются вверх и в стороны от точки удара.
func _spawn_ground_cubes(center: Vector3, samples: Array, seed_i: int) -> void:
	if _fx_root == null or samples.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 9200 + seed_i * 37
	var cols: Array = [Color(0.17, 0.23, 0.16), Color(0.23, 0.29, 0.19), Color(0.3, 0.34, 0.24), Color(0.24, 0.2, 0.155), Color(0.32, 0.27, 0.2), Color(0.19, 0.16, 0.13)]
	var want := mini(12, samples.size())
	var step := maxf(1.0, float(samples.size()) / float(maxi(1, want)))
	var fi := 0.0
	var made := 0
	while made < want and int(fi) < samples.size():
		var s: Dictionary = samples[int(fi)]
		fi += step
		made += 1
		var p: Vector3 = s["pos"]
		var dep: int = int(s.get("depth", 2))
		var col: Color = cols[rng.randi() % cols.size()]
		var sz := rng.randf_range(0.14, 0.3)
		var dir := p - center
		dir.y = 0.0
		if dir.length() < 0.05:
			dir = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
		dir = dir.normalized()
		var spd := 2.2 + float(dep) * 0.8 + rng.randf() * 2.2
		var vel := dir * spd + Vector3(0.0, 2.4 + float(dep) * 0.55 + rng.randf() * 2.4, 0.0)
		_spawn_loose_cube(p + Vector3(0.0, 0.15, 0.0), col, sz, vel, rng)


## Одиночный физический кубик (грунт, обломки салона): живёт в _fx_root, учитывается в _debris.
func _spawn_loose_cube(pos: Vector3, color: Color, size: float, vel: Vector3, rng: RandomNumberGenerator = null) -> RigidBody3D:
	if _fx_root == null:
		return null
	while _debris.size() >= MAX_DEBRIS_BODIES:
		var old0: Dictionary = _debris.pop_front()
		var orb0 = old0.get("rb")
		if is_instance_valid(orb0):
			orb0.queue_free()
	var rb := RigidBody3D.new()
	rb.mass = clampf(size * size * size * 650.0, 0.18, 2.2)
	rb.collision_layer = 8
	rb.collision_mask = 11
	rb.physics_material_override = _debris_phys
	rb.angular_damp = 0.25
	rb.continuous_cd = true
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var r1 := 0.76 + (rng.randf() if rng != null else randf()) * 0.46
	var r2 := 0.76 + (rng.randf() if rng != null else randf()) * 0.46
	bm.size = Vector3(size, size * r1, size * r2)
	mi.mesh = bm
	mi.material_override = PropKit.mat(color, "noise")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bm.size
	cs.shape = shape
	rb.add_child(cs)
	_fx_root.add_child(rb)
	rb.global_position = pos
	rb.rotation = Vector3(
		(rng.randf() if rng != null else randf()) * TAU,
		(rng.randf() if rng != null else randf()) * TAU,
		(rng.randf() if rng != null else randf()) * TAU)
	rb.linear_velocity = vel
	rb.angular_velocity = Vector3(
		(rng.randf() if rng != null else randf()) - 0.5,
		(rng.randf() if rng != null else randf()) - 0.5,
		(rng.randf() if rng != null else randf()) - 0.5) * 10.0
	_debris.append({"rb": rb, "life": 9.0 + (rng.randf() if rng != null else randf()) * 3.0})
	return rb


## При разгерметизации выбитые в салоне кубики превращаются в лёгкие тела, которые сразу летят к дыре.
func _on_boeing_vox_destroyed(count: int, _tool: String, world_pos: Vector3, mats: Dictionary) -> void:
	if map_id != "boeing" or not decompression_active or plane_root == null or not is_inside_tree():
		return
	if plane_state == "crashed" or plane_state == "ground":
		return
	var xf := plane_root.global_transform
	var lp := xf.affine_inverse() * world_pos
	if lp.x < -4.8 or lp.x > 4.8 or lp.y < 2.0 or lp.y > 7.2 or lp.z < -21.0 or lp.z > 17.0:
		return
	var n := clampi(count / 9, 1, 4)
	var pvel := _plane_world_velocity()
	var cols: Array = []
	for mk in mats.keys():
		cols.append(VoxelMaterials.dust_color(int(mk)))
	if cols.is_empty():
		cols = [Color(0.45, 0.47, 0.5), Color(0.5, 0.48, 0.44)]
	for i in n:
		var col: Color = cols[i % cols.size()]
		var sz := randf_range(0.11, 0.2)
		var off := Vector3(randf_range(-0.25, 0.25), randf_range(-0.2, 0.2), randf_range(-0.25, 0.25))
		var vel := pvel + Vector3(randf_range(-1.0, 1.0), randf_range(-0.4, 1.0), randf_range(-1.0, 1.0))
		_spawn_loose_cube(world_pos + off, col, sz, vel)


## Летит ли лайнер (в эти фазы он переносит игрока и предметы в своей системе отсчёта).
func is_plane_flying() -> bool:
	return plane_state == "roll" or plane_state == "climb" or plane_state == "cruise" or plane_state == "falling"


## Оставить предмет (RigidBody3D) на борту летящего самолёта: мир каждый физический тик переносит его
## вместе с лайнером, а скорость тела считается относительной салона. Так уроненный физ-пушкой предмет
## сохраняет скорость самолёта, не тормозясь об пол/стены и не «улетая назад».
func plane_carry_body(body: RigidBody3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	if not _plane_loose.has(body):
		_plane_loose.append(body)


## Снять предмет с переноса самолётом (например, его снова взяла физ-пушка или он покинул борт).
func plane_release_body(body: RigidBody3D) -> void:
	_plane_loose.erase(body)


func plane_body_is_loose(body: RigidBody3D) -> bool:
	return _plane_loose.has(body)


## Снять с переноса все «свободные» предметы на борту, добавив им скорость самолёта в мировых координатах
## (при крушении или выгрузке мира). После этого тела снова живут в мировой системе отсчёта.
func _release_plane_loose_bodies(world_add: Vector3) -> void:
	for b in _plane_loose:
		if b != null and is_instance_valid(b) and b is RigidBody3D:
			(b as RigidBody3D).linear_velocity += world_add
	_plane_loose.clear()


func _update_plane_loose_bodies(new_xf: Transform3D, prev_xf: Transform3D) -> void:
	if _plane_loose.is_empty():
		return
	var flying := is_plane_flying()
	var moved := new_xf * prev_xf.affine_inverse()
	var inv := new_xf.affine_inverse()
	var carrier := _plane_world_velocity()
	for i in range(_plane_loose.size() - 1, -1, -1):
		var obj = _plane_loose[i]
		if obj == null or not is_instance_valid(obj) or not (obj is RigidBody3D):
			_plane_loose.remove_at(i)
			continue
		var rb := obj as RigidBody3D
		var lp := inv * rb.global_position
		var inside: bool = lp.x > -22.0 and lp.x < 22.0 and lp.y > -2.5 and lp.y < 18.5 and lp.z > -23.0 and lp.z < 24.5
		if not flying or not inside:
			_plane_loose.remove_at(i)
			# Предмет вылетел за борт / самолёт перестал лететь — возвращаем ему скорость носителя,
			# чтобы в мире он продолжал движение по инерции вместе с лайнером.
			if flying:
				rb.linear_velocity += carrier
			continue
		# Перенос в системе самолёта (поступательно и с поворотом при кувыркании).
		rb.global_transform = moved * rb.global_transform


func _update_plane(delta: float) -> void:
	if plane_root == null or plane_voxel == null:
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	var prev_xf := _plane_prev_xf
	if not _plane_has_prev_xf:
		prev_xf = plane_root.global_transform
	# Разгерметизация: только когда в гермообшивке есть НАСТОЯЩАЯ пробоина — сквозной путь воздуха
	# из салона наружу. Просто выбитый блок обшивки/мебель/царапина без отверстия ничего не запускают.
	var pressure_cabin: bool = plane_door_closed and plane_state != "crashed"
	if pressure_cabin:
		if decompression_active:
			# Уже разгерметизировано: цель эффектов следует за дырой вместе с самолётом.
			if _plane_breach_local != Vector3.ZERO:
				_decomp_breach_world = plane_root.global_transform * _plane_breach_local
			plane_voxel.breach_pending.clear()
		else:
			# При закрытии двери один раз проверяем все ранее повреждённые блоки обшивки.
			if not _plane_pressure_checked:
				_plane_pressure_checked = true
				for bk_key in plane_voxel.breach_hit_blocks.keys():
					var hole0 := _plane_hole_check(bk_key)
					if not hole0.is_empty():
						_plane_begin_decompression(hole0)
						break
				plane_voxel.breach_pending.clear()
			elif not plane_voxel.breach_pending.is_empty():
				var pkeys := plane_voxel.breach_pending.keys()
				plane_voxel.breach_pending.clear()
				for pk in pkeys:
					var hole1 := _plane_hole_check(pk)
					if not hole1.is_empty():
						_plane_begin_decompression(hole1)
						break
	else:
		_plane_pressure_checked = false
		plane_voxel.breach_pending.clear()
	# Сброс устаревших «зависших» записей об игроке при крушении.
	if plane_state == "crashed":
		plane_voxel.breach_pending.clear()
	# ------ Логика этапов рейса ------
	match plane_state:
		"ground":
			# Трап возвращается на место, если посадка была отменена; створка двери плавно открывается обратно.
			if bridge_voxel != null and bridge_voxel.position.x < -0.01:
				bridge_voxel.position.x = move_toward(bridge_voxel.position.x, 0.0, delta * 12.0)
			if _plane_door_anim_t > 0.0:
				_plane_door_anim_t = maxf(0.0, _plane_door_anim_t - delta * 1.6)
			if player != null and player.visible and _player_in_cabin(player):
				plane_state = "closing"
				plane_time = 0.0
				_bridge_retract = 0.0
				Events.plane_state_changed.emit("closing")
				Sfx.play("ui_click", -4.0, 0.8, 0.02, 0.02)
		"closing":
			plane_time += delta
			# Дверь плавно закрывается (2.2 с): створка подъезжает снаружи и встаёт в проём,
			# а трап синхронно, так же плавно, отъезжает влево на 17.5 м, освобождая крыло.
			_plane_door_anim_t = minf(PLANE_DOOR_CLOSE_TIME, _plane_door_anim_t + delta)
			var du: float = clampf(_plane_door_anim_t / PLANE_DOOR_CLOSE_TIME, 0.0, 1.0)
			var bt := smoothstep(0.12, 0.86, du)
			_bridge_retract = bt
			if bridge_voxel != null:
				bridge_voxel.position.x = -17.5 * bt
			var still_in := player != null and _player_in_cabin(player)
			if not still_in and plane_time > 0.2 and _plane_door_anim_t < PLANE_DOOR_CLOSE_TIME * 0.45:
				# Игрок передумал и вышел, пока дверь ещё не закрылась — она плавно откроется обратно.
				plane_state = "ground"
				plane_time = 0.0
				Events.plane_state_changed.emit("ground")
			elif _plane_door_anim_t >= PLANE_DOOR_CLOSE_TIME:
				if still_in:
					_plane_close_door()
					Sfx.play("land", -4.0, 0.72, 0.03, 0.05)
					plane_state = "roll"
					plane_time = 0.0
					plane_speed = 0.0
					_plane_shake_acc = 0.0
					Events.plane_state_changed.emit("roll")
				else:
					plane_state = "ground"
					plane_time = 0.0
					Events.plane_state_changed.emit("ground")
		"roll":
			plane_time += delta
			plane_speed = 48.0 * smoothstep(0.0, 6.5, minf(plane_time, 6.5))
			var yaw_basis := Basis(Vector3.UP, plane_root.rotation.y)
			plane_root.position += yaw_basis * Vector3(0.0, 0.0, -plane_speed * delta)
			_plane_shake_acc += delta
			if _plane_shake_acc >= 0.28:
				_plane_shake_acc = 0.0
				Events.camera_shake.emit(0.045 + 0.05 * clampf(plane_time / 6.5, 0.0, 1.0))
			if plane_time >= 6.5:
				plane_state = "climb"
				plane_time = 0.0
				Events.plane_state_changed.emit("climb")
		"climb":
			plane_time += delta
			plane_speed = move_toward(plane_speed, 64.0, 2.2 * delta)
			var target_vy := 10.5 * smoothstep(0.0, 1.8, plane_time)
			if plane_root.position.y >= BOEING_CRUISE_ALT - 7.0:
				target_vy = 0.0
			plane_vy = move_toward(plane_vy, target_vy, (13.0 if target_vy > plane_vy else 2.2) * delta)
			plane_root.position.y += plane_vy * delta
			plane_root.position.z -= plane_speed * delta
			var target_pitch := 0.145 * smoothstep(0.0, 2.2, plane_time)
			if plane_root.position.y >= BOEING_CRUISE_ALT - 10.0:
				target_pitch = 0.025
			plane_pitch = lerpf(plane_pitch, target_pitch, clampf(delta * 1.5, 0.0, 1.0))
			plane_root.rotation.x = plane_pitch
			if plane_time > 2.5 and plane_root.position.y >= BOEING_CRUISE_ALT - 0.6 and absf(plane_vy) < 0.35:
				plane_state = "cruise"
				plane_time = 0.0
				Events.plane_state_changed.emit("cruise")
		"cruise":
			plane_time += delta
			plane_speed = move_toward(plane_speed, 64.0, 2.0 * delta)
			plane_root.position.z -= plane_speed * delta
			var hold_vy := clampf((BOEING_CRUISE_ALT - plane_root.position.y) * 0.9, -2.6, 2.6)
			plane_vy = move_toward(plane_vy, hold_vy, 2.2 * delta)
			plane_root.position.y += plane_vy * delta
			plane_pitch = lerpf(plane_pitch, 0.018, clampf(delta * 1.2, 0.0, 1.0))
			plane_roll = sin(plane_time * 0.23) * 0.016
			plane_root.rotation = Vector3(plane_pitch, 0.0, plane_roll)
		"falling":
			plane_time += delta
			plane_speed = move_toward(plane_speed, 38.0, 4.5 * delta)
			plane_vy -= 14.5 * delta
			# Свободное «кубическое» падение: корпус кувыркается как брошенный ящик — одновременно вокруг
			# трёх осей (тангаж + рыскание + крен) и вокруг центра масс, а не вокруг шасси.
			var xf0 := plane_root.global_transform
			var pivot_w: Vector3 = xf0 * PLANE_TUMBLE_PIVOT
			var dq: Basis = Basis(Vector3.RIGHT, plane_tumble.x * delta) * Basis(Vector3.UP, plane_tumble.y * delta) * Basis(Vector3.BACK, plane_tumble.z * delta)
			var nb: Basis = (xf0.basis * dq).orthonormalized()
			var no: Vector3 = pivot_w - nb * PLANE_TUMBLE_PIVOT + Vector3(0.0, plane_vy * delta, -plane_speed * delta)
			plane_root.global_transform = Transform3D(nb, no)
			plane_pitch = plane_root.rotation.x
			plane_roll = plane_root.rotation.z
			_plane_shake_acc += delta
			if _plane_shake_acc >= 0.16:
				_plane_shake_acc = 0.0
				Events.camera_shake.emit(0.2)
			if _plane_lowest_y() <= 0.16:
				_plane_crash()
		"crashed":
			plane_time += delta
	# Критическое повреждение обшивки в полёте (разбег/взлёт/круиз) — самолёт теряет управление и падает.
	if plane_state == "roll" or plane_state == "climb" or plane_state == "cruise":
		if plane_voxel.get_raw_damage_ratio() >= PLANE_FALL_RAW:
			_plane_start_falling()
	# ------ Перенос игрока вместе с самолётом (внутри фюзеляжа или стоя на крыле/фюзеляже снаружи) ------
	var new_xf := plane_root.global_transform
	if player != null and is_instance_valid(player) and not player.dead and plane_state != "crashed":
		var local_p := new_xf.affine_inverse() * player.global_position
		var carry: bool = local_p.x > -4.15 and local_p.x < 4.15 and local_p.y > 0.8 and local_p.y < 6.25 and local_p.z > -20.5 and local_p.z < 18.7
		if not carry and local_p.x > -21.0 and local_p.x < 21.0 and local_p.y > -1.5 and local_p.y < 17.0 and local_p.z > -23.0 and local_p.z < 24.0:
			# Вне салона, но в габаритах самолёта: переносим, только если игрок реально стоит на обшивке/крыле.
			# Выброшенного разгерметизацией наружу игрока самолёт с собой не уносит.
			carry = _player_standing_on_plane(player)
		if carry:
			var moved := new_xf * prev_xf.affine_inverse()
			player.global_position = moved * player.global_position
			if plane_state == "falling":
				# В кувыркающемся лайнере не даём гравитации/инерции утаскивать игрока из салона:
				# он остаётся на своём месте в системе самолёта (поток из пробоины тянет отдельно).
				player.velocity = Vector3.ZERO
		_player_aboard_carry = carry
	else:
		_player_aboard_carry = false
	# Предметы, уроненные/брошенные на борту (физ-пушка и т.п.): переносим их вместе с самолётом в его
	# системе отсчёта, чтобы они сохраняли скорость лайнера и не отставали от салона.
	_update_plane_loose_bodies(new_xf, prev_xf)
	# Страховка от провала под землю: если игрок оказался ниже поверхности (например, приземлился на
	# страховочную плиту до постройки чанков), после постройки чанка возвращаем его на рельеф.
	if map_id == "boeing" and player != null and is_instance_valid(player) and not player.dead and _ground_terrain != null:
		if player.global_position.y < -0.7 and _ground_terrain.has_chunk_at(player.global_position.x, player.global_position.z):
			var h_ground: float = _ground_terrain.height_at(player.global_position.x, player.global_position.z)
			if player.global_position.y < h_ground - 0.3:
				player.global_position.y = h_ground + 0.08
				player.velocity.y = 0.0
	_plane_prev_xf = new_xf
	# ------ Звук двигателя ------
	var eng := 0.0
	match plane_state:
		"closing":
			eng = 0.18 + 0.12 * smoothstep(0.0, 1.15, plane_time)
		"roll":
			eng = 0.35 + 0.5 * clampf(plane_time / 6.5, 0.0, 1.0)
		"climb":
			eng = 0.9
		"cruise":
			eng = 0.62
		"falling":
			eng = 0.5
		_:
			eng = 0.0
	Sfx.set_plane_engine(eng if plane_root.position.y < 400.0 else 0.0)
	_update_entry_door()
	_update_decompression(delta)


func _update_decompression(delta: float) -> void:
	if decompression_active:
		decompression_time += delta
	var flying: bool = plane_state == "roll" or plane_state == "climb" or plane_state == "cruise" or plane_state == "falling"
	if decompression_active and flying:
		Sfx.set_wind(1.0)
		_decomp_shake_acc += delta
		if _decomp_shake_acc >= 0.55:
			_decomp_shake_acc = 0.0
			Events.camera_shake.emit(0.16)
	else:
		Sfx.set_wind(0.0)
	var xf := plane_root.global_transform if plane_root != null else Transform3D.IDENTITY
	var n_world := (xf.basis * _plane_breach_normal_local).normalized() if plane_root != null else Vector3.UP
	# Визуал: струя тумана наружу из пробоины + холодная подсветка + плотный туман в кабине.
	if _decomp_particles != null:
		_decomp_particles.emitting = decompression_active and flying
		if decompression_active and plane_voxel != null:
			_decomp_particles.position = _decomp_breach_world + n_world * 0.12
			_decomp_particles.direction = n_world
	if _decomp_glow != null:
		if decompression_active and flying:
			_decomp_glow.position = _decomp_breach_world
			_decomp_glow.light_energy = 1.4 + 0.7 * sin(decompression_time * 9.0)
		else:
			_decomp_glow.light_energy = 0.0
	if _env_node != null and _env_node.environment != null:
		var env := _env_node.environment
		if decompression_active and flying:
			var pulse := 0.78 + 0.22 * sin(decompression_time * 6.0)
			env.fog_density = lerpf(env.fog_density, _base_fog_density + 0.02 * pulse, clampf(delta * 3.0, 0.0, 1.0))
			env.fog_light_color = env.fog_light_color.lerp(Color(0.8, 0.86, 0.94), clampf(delta * 2.0, 0.0, 1.0))
		else:
			env.fog_density = lerpf(env.fog_density, _base_fog_density, clampf(delta * 2.5, 0.0, 1.0))
	# ------ Поток воздуха: игрока и кубики резко тянет к дыре и выбрасывает наружу ------
	var pl := get_tree().get_first_node_in_group("player") as CharacterBody3D
	var pull_strength := 0.0
	if decompression_active and flying and plane_root != null:
		if _plane_breach_local != Vector3.ZERO:
			_decomp_breach_world = xf * _plane_breach_local
		pull_strength = 2.4 + minf(decompression_time * 2.8, 9.6)      # 2.4 → 12 м/с
	var player_pulled := false
	if pull_strength > 0.0 and pl != null and is_instance_valid(pl) and not pl.dead:
		var lp := xf.affine_inverse() * pl.global_position
		# Внутри фюзеляжа (салон, кабина, тамбур): тянет к дыре. Снаружи — не трогаем.
		if lp.x > -4.1 and lp.x < 4.1 and lp.y > 2.55 and lp.y < 6.3 and lp.z > -20.5 and lp.z < 16.0:
			var chest := pl.global_position + Vector3(0.0, 0.9, 0.0)
			var to_hole := _decomp_breach_world - chest
			var dist := to_hole.length()
			if dist > 0.04:
				var dirw := to_hole / dist
				var sp := pull_strength * (1.0 + clampf(1.0 - dist / 13.0, 0.0, 1.0) * 0.65)
				player_pulled = true
				if pl.has_method("set_external_pull"):
					pl.set_external_pull(dirw * sp)
				if dist < 1.7:
					# Срыв в пробоину: затягивает точно в отверстие и выбрасывает наружу вдоль нормали.
					if pl.has_method("set_suck_through"):
						pl.set_suck_through(true)
					var target_w := _decomp_breach_world + n_world * 1.85 - Vector3(0.0, 0.9, 0.0)
					pl.global_position = pl.global_position.move_toward(target_w, (6.5 + pull_strength * 0.45) * delta)
			elif pl.has_method("set_suck_through"):
				pl.set_suck_through(false)
	if not player_pulled and pl != null and is_instance_valid(pl):
		if pl.has_method("set_external_pull"):
			pl.set_external_pull(Vector3.ZERO)
		if pl.has_method("set_suck_through"):
			pl.set_suck_through(false)
	if pull_strength > 0.0:
		_pull_debris_to_breach(xf, pull_strength, delta)
		# Предметы салона (кресла, полки, перегородки, буфет) постепенно рассыпаются кубиками,
		# которые поток воздуха сразу уносит в дыру и наружу.
		_decomp_erode_acc += delta
		if _decomp_erode_acc >= 0.10:
			_decomp_erode_acc = 0.0
			_decomp_erode_step(xf)


## Список вокселей салона/кабины (предметы интерьера, без обшивки и стёкол), которые может «съесть»
## поток воздуха при разгерметизации.
func _build_decomp_candidates() -> void:
	_decomp_candidates.clear()
	if plane_voxel == null:
		return
	var C := VoxelWorld.CELL
	for ck in plane_voxel.cells.keys():
		var c: Vector3i = ck
		var xm: float = (float(c.x) + 0.5) * C
		var ym: float = (float(c.y) + 0.5) * C
		var zm: float = (float(c.z) + 0.5) * C
		if absf(xm) > 2.72 or ym < 3.05 or ym > 5.25 or zm < -16.2 or zm > 13.85:
			continue
		if int(plane_voxel.cells[ck]) == VoxelMaterials.Mat.GLASS:
			continue
		_decomp_candidates.append(c)


func _is_cabin_item_cell(c: Vector3i) -> bool:
	var C := VoxelWorld.CELL
	var xm := (float(c.x) + 0.5) * C
	var ym := (float(c.y) + 0.5) * C
	var zm := (float(c.z) + 0.5) * C
	return absf(xm) <= 2.72 and ym >= 3.05 and ym <= 5.25 and zm >= -16.2 and zm <= 13.85


## Шаг эрозии салона: у дыры отламываются комочки предметов (2–5 вокселей), каждый превращается
## в маленький физический кубик, летящий к дыре (его подхватывает _pull_debris_to_breach).
func _decomp_erode_step(xf: Transform3D) -> void:
	if plane_voxel == null or _decomp_candidates.is_empty():
		return
	var breach: Vector3 = _plane_breach_local
	var radius: float = clampf(2.6 + decompression_time * 1.15, 2.6, 11.5)
	# Ближняя зона вокруг дыры пересобирается по мере роста радиуса (и когда всё в ней разрушено).
	if _decomp_near.is_empty() or _decomp_near_step <= 0:
		_decomp_near = []
		_decomp_near_step = 10
		for ck in _decomp_candidates:
			var c: Vector3i = ck
			if not plane_voxel.cells.has(c):
				continue
			var cm := (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * VoxelWorld.CELL
			if cm.distance_to(breach) <= radius:
				_decomp_near.append(c)
	_decomp_near_step -= 1
	if _decomp_near.is_empty():
		return
	var want: int = mini(8, 2 + int(decompression_time * 1.15))
	var removed_list: Array = []
	var cube_spots: Array = []
	for i in want:
		# Выбираем воксель из ближней зоны: чем ближе к дыре, тем вероятнее.
		var found := Vector3i(999999, 999999, 999999)
		var best_d := 1.0e9
		for tries in 7:
			var ck2: Vector3i = _decomp_near[_decomp_rng.randi() % _decomp_near.size()]
			if not plane_voxel.cells.has(ck2) or removed_list.has(ck2):
				continue
			var cm2 := (Vector3(ck2) + Vector3(0.5, 0.5, 0.5)) * VoxelWorld.CELL
			var d2: float = cm2.distance_to(breach)
			if d2 > radius:
				continue
			var score: float = d2 / radius - _decomp_rng.randf() * 0.55
			if score < best_d:
				best_d = score
				found = ck2
		if found.x == 999999:
			continue
		# Комочек предмета: сам воксель, соседи по 6-соседству и часть второго слоя — кусок предмета
		# отламывается целиком и рассыпается несколькими кубиками.
		var cluster: Array = [found]
		var six: Array = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
		for off in six:
			if _decomp_rng.randf() < 0.62:
				var nb: Vector3i = found + off
				if plane_voxel.cells.has(nb) and _is_cabin_item_cell(nb) and not cluster.has(nb) and not removed_list.has(nb):
					cluster.append(nb)
		var base_n: int = cluster.size()
		for ci2 in base_n:
			var c0: Vector3i = cluster[ci2]
			for off2 in six:
				if _decomp_rng.randf() < 0.2 and cluster.size() < 12:
					var nb2: Vector3i = c0 + off2
					if plane_voxel.cells.has(nb2) and _is_cabin_item_cell(nb2) and not cluster.has(nb2) and not removed_list.has(nb2):
						cluster.append(nb2)
		for cc in cluster:
			if not removed_list.has(cc):
				removed_list.append(cc)
		var bmat: int = int(plane_voxel.cells.get(found, VoxelMaterials.Mat.PLASTER))
		cube_spots.append([(Vector3(found) + Vector3(0.5, 0.5, 0.5)) * VoxelWorld.CELL, bmat, cluster])
	if removed_list.is_empty():
		_decomp_near_step = 0
		return
	var removed: int = plane_voxel.erode_cells(removed_list)
	if removed <= 0:
		return
	_decomp_erode_total += removed
	var pvel: Vector3 = _plane_world_velocity()
	for cs in cube_spots:
		var mat: int = int(cs[1])
		var cluster_c: Array = cs[2]
		var cube_n: int = 1 + (1 if (cluster_c.size() >= 4 and _decomp_rng.randf() < 0.5) else 0)
		for ci3 in cube_n:
			var src_c: Vector3i = cluster_c[_decomp_rng.randi() % cluster_c.size()]
			var lm: Vector3 = (Vector3(src_c) + Vector3(_decomp_rng.randf_range(0.3, 0.7), _decomp_rng.randf_range(0.3, 0.7), _decomp_rng.randf_range(0.3, 0.7))) * VoxelWorld.CELL
			var wpos: Vector3 = xf * lm
			var to_hole: Vector3 = _decomp_breach_world - wpos
			var dirw: Vector3 = to_hole.normalized() if to_hole.length() > 0.05 else (xf.basis * _plane_breach_normal_local).normalized()
			var sz: float = _decomp_rng.randf_range(0.12, 0.23)
			var col: Color = VoxelMaterials.dust_color(mat).lightened(_decomp_rng.randf_range(0.0, 0.16))
			var vel: Vector3 = pvel + dirw * _decomp_rng.randf_range(3.0, 6.5) + Vector3(_decomp_rng.randf_range(-0.8, 0.8), _decomp_rng.randf_range(-0.3, 0.9), _decomp_rng.randf_range(-0.8, 0.8))
			_spawn_loose_cube(wpos + dirw * 0.06, col, sz, vel, _decomp_rng)
			_decomp_erode_cubes += 1


func _pull_debris_to_breach(xf: Transform3D, pull_strength: float, delta: float) -> void:
	var pvel := _plane_world_velocity()
	var inv := xf.affine_inverse()
	var n_world := (xf.basis * _plane_breach_normal_local).normalized()
	var accel := 70.0 + decompression_time * 26.0
	# Кубики, отколотые от самолёта (plane_voxel.dynamic_records — мировые тела).
	var recs: Array = plane_voxel.dynamic_records if plane_voxel != null else []
	for i in range(recs.size() - 1, -1, -1):
		var rb = recs[i].get("rb")
		if not is_instance_valid(rb) or rb.is_queued_for_deletion():
			continue
		var lp: Vector3 = inv * rb.global_position
		if lp.x < -4.8 or lp.x > 4.8 or lp.y < 2.0 or lp.y > 7.2 or lp.z < -21.0 or lp.z > 17.0:
			continue
		_accelerate_body_to_hole(rb, pvel, n_world, pull_strength, accel, delta)
	# Мелкие кубики в _fx_root поблизости (щепки, обломки отделки, грунт у места удара).
	for j in range(_debris.size() - 1, -1, -1):
		var rec2: Dictionary = _debris[j]
		var rb2 = rec2.get("rb")
		if not is_instance_valid(rb2):
			continue
		var lp2: Vector3 = inv * rb2.global_position
		if lp2.x < -4.8 or lp2.x > 4.8 or lp2.y < 2.0 or lp2.y > 7.2 or lp2.z < -21.0 or lp2.z > 17.0:
			continue
		_accelerate_body_to_hole(rb2, pvel, n_world, pull_strength, accel, delta)


func _accelerate_body_to_hole(rb, pvel: Vector3, n_world: Vector3, pull_strength: float, accel: float, delta: float) -> void:
	var wpos: Vector3 = rb.global_position
	var to_hole: Vector3 = _decomp_breach_world - wpos
	var dist := to_hole.length()
	var dirw := to_hole / maxf(dist, 0.001)
	var sp := pull_strength * 1.7
	if dist < 1.3:
		dirw = (dirw * 0.35 + n_world).normalized()
		sp = pull_strength * 2.5
	var target: Vector3 = pvel + dirw * sp
	var cur: Vector3 = rb.linear_velocity
	rb.linear_velocity = cur.move_toward(target, accel * delta)


# ====================================================================== ЛИФТЫ

func _lift_mat(color: Color, metallic: float = 0.2, roughness: float = 0.62, emission: Color = Color.BLACK, energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.metallic = metallic
	m.roughness = roughness
	m.metallic_specular = 0.6
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _lift_col(parent: Node3D, local_pos: Vector3, size: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = local_pos
	parent.add_child(cs)
	return cs


## Неподвижный декоративный/коллизионный бокс в мировых координатах (без учёта родителя-карты).
func _lift_world_box(world_pos: Vector3, size: Vector3, mat: Material, collide: bool) -> void:
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		sb.position = world_pos
		add_child(sb)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = world_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


class VoxBuf:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


## Мини-вокселизатор объёмных деталей (кабина лифта): кубики 0.125 м по слотам материалов, затем один
## ArrayMesh на материал — с вершинными цветами, лёгким шумом по кубику и AO в углах, как у воксельного мира.
## На физику и коллизии не влияет: это только визуал.
class VoxModel:
	const C := 0.125
	const AO := [0.34, 0.58, 0.8, 1.0]
	const FN := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	const FO := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)]
	const FU := [Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
	const FV := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 1, 0)]
	var solid: Dictionary = {}
	var mats: Array = []

	func add_mat(color: Color, rough: float = 0.82, metal: float = 0.0, spec: float = 0.35, emission: Color = Color.BLACK, energy: float = 0.0) -> int:
		mats.append({"color": color, "rough": rough, "metal": metal, "spec": spec, "emission": emission, "energy": energy})
		return mats.size() - 1

	func put(ix: int, iy: int, iz: int, m: int) -> void:
		solid[Vector3i(ix, iy, iz)] = m

	## Заливка включительного параллелепипеда клеток.
	func fill(ix0: int, ix1: int, iy0: int, iy1: int, iz0: int, iz1: int, m: int) -> void:
		for ix in range(ix0, ix1 + 1):
			for iy in range(iy0, iy1 + 1):
				for iz in range(iz0, iz1 + 1):
					solid[Vector3i(ix, iy, iz)] = m

	func _h(x: int, y: int, z: int, s: int) -> float:
		var n := ((x * 374761393) ^ (y * 668265263) ^ (z * 2147483647) ^ (s * 144665)) & 0x7fffffff
		n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
		return float(n & 0xffff) / 65535.0

	func cell_center(c: Vector3i) -> Vector3:
		return (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * C

	## Собирает меши (по одному MeshInstance3D на материал) и добавляет их в parent.
	func build(parent: Node3D, node_name: String = "Vox") -> int:
		var bufs := {}
		for key in solid.keys():
			var cell: Vector3i = key
			var mid: int = int(solid[cell])
			var base: Color = mats[mid]["color"]
			var tint := 0.9 + _h(cell.x, cell.y, cell.z, mid + 1) * 0.18
			for fi in 6:
				var n: Vector3i = FN[fi]
				if solid.has(cell + n):
					continue
				if not bufs.has(mid):
					bufs[mid] = VoxBuf.new()
				var b: VoxBuf = bufs[mid]
				var o: Vector3 = FO[fi]
				var fu: Vector3 = FU[fi]
				var fv: Vector3 = FV[fi]
				var p0 := (Vector3(cell) + o) * C
				var p1 := (Vector3(cell) + o + fu) * C
				var p2 := (Vector3(cell) + o + fu + fv) * C
				var p3 := (Vector3(cell) + o + fv) * C
				# AO по трём соседям в плоскости грани — та же формула, что в VoxelMesher.
				var fui := Vector3i(fu)
				var fvi := Vector3i(fv)
				var q := cell + n
				var a0 := 1.0
				var a1 := 1.0
				var a2 := 1.0
				var a3 := 1.0
				for k in 4:
					var du: Vector3i = fui * (-1 if (k == 0 or k == 3) else 1)
					var dv: Vector3i = fvi * (-1 if (k < 2) else 1)
					var s1: bool = solid.has(q + du)
					var s2: bool = solid.has(q + dv)
					var lvl := 0 if (s1 and s2) else 3 - int(s1) - int(s2) - int(solid.has(q + du + dv))
					var av: float = float(AO[lvl])
					if k == 0:
						a0 = av
					elif k == 1:
						a1 = av
					elif k == 2:
						a2 = av
					else:
						a3 = av
				var idx0 := b.verts.size()
				var nv := Vector3(n)
				b.verts.append(p0)
				b.verts.append(p1)
				b.verts.append(p2)
				b.verts.append(p3)
				b.normals.append(nv)
				b.normals.append(nv)
				b.normals.append(nv)
				b.normals.append(nv)
				b.colors.append(Color(base.r * tint * a0, base.g * tint * a0, base.b * tint * a0, 1.0))
				b.colors.append(Color(base.r * tint * a1, base.g * tint * a1, base.b * tint * a1, 1.0))
				b.colors.append(Color(base.r * tint * a2, base.g * tint * a2, base.b * tint * a2, 1.0))
				b.colors.append(Color(base.r * tint * a3, base.g * tint * a3, base.b * tint * a3, 1.0))
				# Godot: лицевые треугольники — по часовой стрелке.
				b.indices.append(idx0)
				b.indices.append(idx0 + 2)
				b.indices.append(idx0 + 1)
				b.indices.append(idx0)
				b.indices.append(idx0 + 3)
				b.indices.append(idx0 + 2)
		for mid_any in bufs.keys():
			var mid2: int = int(mid_any)
			var b2: VoxBuf = bufs[mid2]
			if b2.verts.is_empty():
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = b2.verts
			arrays[Mesh.ARRAY_NORMAL] = b2.normals
			arrays[Mesh.ARRAY_COLOR] = b2.colors
			arrays[Mesh.ARRAY_INDEX] = b2.indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var md: Dictionary = mats[mid2]
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color.WHITE
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.roughness = float(md["rough"])
			mat.metallic = float(md["metal"])
			mat.metallic_specular = float(md["spec"])
			var em: Color = md["emission"]
			if em != Color.BLACK:
				mat.emission_enabled = true
				mat.emission = em
				mat.emission_energy_multiplier = float(md["energy"])
			var mi := MeshInstance3D.new()
			mi.name = "%s_%d" % [node_name, mid2]
			mi.mesh = mesh
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
		return bufs.size()


## Воксельная кабина лифта: стены, пол, потолок, обрамление двери и детали собраны из кубиков 0.125 м
## (как воксели мира). Локальные оси: X — глубина салона (дверь в +X), Y — вверх, Z — поперёк.
## Только визуал: коллизии кабины задаются отдельно (_lift_col) и от этой функции не зависят.
func _lift_build_vox(old: bool, w: float, d: float, h: float, parent: Node3D) -> VoxModel:
	var C := 0.125
	var nx := int(ceil(w * 0.5 / C - 0.001))    # полуглубина салона в клетках (старый 5, отель 8)
	var nz := int(floor(d * 0.5 / C + 0.001))   # полуширина салона в клетках (старый 4, отель 7)
	var ny := int(round(h / C))                 # высота салона в клетках (старый 18, отель 19)
	var vm := VoxModel.new()
	if old:
		# --- Старый тесный лифт: крашеная жесть с зеленцой, линолеум в клетку, ржавчина, жестянка-табличка.
		var m_wall := vm.add_mat(Color(0.31, 0.38, 0.32), 0.58, 0.25, 0.45)
		var m_low := vm.add_mat(Color(0.24, 0.3, 0.27), 0.62, 0.2, 0.4)
		var m_trim := vm.add_mat(Color(0.17, 0.19, 0.19), 0.5, 0.55, 0.5)
		var m_rust := vm.add_mat(Color(0.42, 0.27, 0.19), 0.8, 0.1, 0.3)
		var m_ceil := vm.add_mat(Color(0.35, 0.39, 0.35), 0.7, 0.1, 0.35)
		var m_floor_a := vm.add_mat(Color(0.36, 0.32, 0.27), 0.72, 0.05, 0.35)
		var m_floor_b := vm.add_mat(Color(0.27, 0.25, 0.23), 0.72, 0.05, 0.35)
		var m_sign := vm.add_mat(Color(0.7, 0.67, 0.54), 0.65, 0.15, 0.35)
		var m_ink := vm.add_mat(Color(0.14, 0.14, 0.14), 0.7, 0.1, 0.3)
		var m_bulb := vm.add_mat(Color(1.0, 0.86, 0.56), 0.4, 0.0, 0.3, Color(1.0, 0.8, 0.44), 2.8)
		var m_led := vm.add_mat(Color(1.0, 0.62, 0.3), 0.4, 0.0, 0.3, Color(1.0, 0.56, 0.24), 2.4)
		# Пол: клетчатый линолеум 2×2 клетки, стальной порог у двери.
		for ix in range(-nx - 1, nx + 1):
			for iz in range(-nz - 1, nz + 1):
				var mm := m_floor_a if posmod(floori((ix + nx) / 2.0) + floori((iz + nz) / 2.0), 2) == 0 else m_floor_b
				if ix == nx:
					mm = m_trim
				vm.put(ix, -1, iz, mm)
		# Потолок.
		vm.fill(-nx - 1, nx, ny, ny, -nz - 1, nz, m_ceil)
		# Стены (1 клетка толщиной): до 1 м — тёмная панель, на 1 м — стальной поясок, выше — крашеная жесть.
		for iy in range(0, ny):
			var wm := m_wall
			if iy < 8:
				wm = m_low
			elif iy == 8:
				wm = m_trim
			for iz in range(-nz - 1, nz + 1):
				vm.put(-nx - 1, iy, iz, wm)
			for ix in range(-nx - 1, nx + 1):
				vm.put(ix, iy, -nz - 1, wm)
				vm.put(ix, iy, nz, wm)
		# Ржавые пятна и затёртости на стенах (детерминированно, по клетке).
		for key in vm.solid.keys():
			var cc: Vector3i = key
			if cc.y < 1 or cc.y >= ny - 1:
				continue
			var md: int = int(vm.solid[cc])
			if md != m_wall and md != m_low:
				continue
			if vm._h(cc.x, cc.y, cc.z, 17) > 0.9:
				vm.solid[cc] = m_rust
		# Обрамление двери: стойки и притолока из тёмного металла.
		for iy in range(-1, ny):
			vm.put(nx, iy, nz, m_trim)
			vm.put(nx, iy, -nz - 1, m_trim)
		for iz in range(-nz, nz):
			vm.put(nx, ny - 1, iz, m_trim)
		# Потолочный плафон: светящийся квадрат 2×2 под потолком.
		for ix in range(-1, 1):
			for iz in range(-1, 1):
				vm.put(ix, ny - 1, iz, m_bulb)
		# Поручень вдоль задней стены (выступ на клетку внутрь).
		for iz in range(-nz + 1, nz - 1):
			vm.put(-nx, 8, iz, m_trim)
		# Старая жестяная табличка на задней стене с парой «строк».
		for iz in range(-2, 2):
			for iy in [12, 13]:
				vm.put(-nx, iy, iz, m_sign)
		for pair in [[-2, 12], [-1, 13], [0, 12], [1, 13]]:
			vm.put(-nx, int(pair[1]), int(pair[0]), m_ink)
		# Кнопочная панель у входа: тёмный блок и тёплый светодиод.
		vm.put(nx - 1, 10, nz - 1, m_trim)
		vm.put(nx - 1, 11, nz - 1, m_trim)
		vm.put(nx - 1, 12, nz - 1, m_led)
	else:
		# --- Отель «Гранд»: тёмное дерево с филёнками, золото, зеркала, красная дорожка и люстра.
		var m_wood := vm.add_mat(Color(0.28, 0.19, 0.12), 0.5, 0.05, 0.4)
		var m_wood_d := vm.add_mat(Color(0.19, 0.13, 0.085), 0.55, 0.05, 0.35)
		var m_gold := vm.add_mat(Color(0.87, 0.69, 0.29), 0.24, 0.9, 0.6)
		var m_gold_d := vm.add_mat(Color(0.64, 0.48, 0.19), 0.34, 0.8, 0.5)
		var m_mirror := vm.add_mat(Color(0.6, 0.7, 0.8), 0.07, 0.95, 0.8)
		var m_ceil := vm.add_mat(Color(0.78, 0.73, 0.6), 0.7, 0.05, 0.35)
		var m_carpet := vm.add_mat(Color(0.5, 0.07, 0.09), 0.95, 0.0, 0.2)
		var m_carpet2 := vm.add_mat(Color(0.56, 0.1, 0.11), 0.95, 0.0, 0.2)
		var m_crystal := vm.add_mat(Color(1.0, 0.9, 0.64), 0.3, 0.0, 0.4, Color(1.0, 0.82, 0.5), 3.4)
		var m_sconce := vm.add_mat(Color(1.0, 0.82, 0.5), 0.4, 0.0, 0.3, Color(1.0, 0.68, 0.36), 2.6)
		# Пол: красная ковровая дорожка с золотым бордюром и золочёный порог.
		for ix in range(-nx - 1, nx + 1):
			for iz in range(-nz - 1, nz + 1):
				var mm := m_carpet
				if ix == nx:
					mm = m_gold
				elif ix < -nx or ix >= nx or iz < -nz or iz >= nz:
					mm = m_gold_d
				elif ix == -nx or ix == nx - 1 or iz == -nz or iz == nz - 1:
					mm = m_gold_d
				elif posmod(ix + iz, 2) == 0:
					mm = m_carpet2
				vm.put(ix, -1, iz, mm)
		# Потолок.
		vm.fill(-nx - 1, nx, ny, ny, -nz - 1, nz, m_ceil)
		# Задняя стена: филёнки тёмного дерева, зеркало в центре, золотые плинтус, поясок и карниз.
		for iy in range(0, ny):
			for iz in range(-nz - 1, nz + 1):
				var wm := m_wood_d if posmod(iz, 4) == 0 else m_wood
				if iy == 0:
					wm = m_gold_d
				elif iy == 10:
					wm = m_gold
				elif iy == ny - 1:
					wm = m_gold_d
				elif iy >= 11 and iy <= ny - 3 and iz >= -3 and iz <= 2:
					wm = m_mirror
				vm.put(-nx - 1, iy, iz, wm)
		# Боковые стены: то же дерево, зеркальные панно в верхней части.
		for iy in range(0, ny):
			for ix in range(-nx - 1, nx + 1):
				var wm2 := m_wood_d if posmod(ix, 4) == 0 else m_wood
				if iy == 0:
					wm2 = m_gold_d
				elif iy == 10:
					wm2 = m_gold
				elif iy == ny - 1:
					wm2 = m_gold_d
				elif iy >= 11 and iy <= ny - 3 and ix >= -nx + 2 and ix <= nx - 3:
					wm2 = m_mirror
				vm.put(ix, iy, -nz - 1, wm2)
				vm.put(ix, iy, nz, wm2)
		# Обрамление входа: золочёные стойки и притолока.
		for iy in range(-1, ny):
			vm.put(nx, iy, nz, m_gold)
			vm.put(nx, iy, -nz - 1, m_gold)
		for iz in range(-nz, nz):
			vm.put(nx, ny - 1, iz, m_gold)
		# Золотой поручень на задней стене.
		for iz in range(-nz + 2, nz - 2):
			vm.put(-nx, 9, iz, m_gold)
		# Бра на задней стене: тёплые светящиеся кубики в золотой оправе.
		for sz in [-5, 4]:
			vm.put(-nx, 12, int(sz), m_gold)
			vm.put(-nx, 13, int(sz), m_sconce)
			vm.put(-nx, 14, int(sz), m_gold)
		# Люстра: золотое кольцо 6×6 под потолком, светящийся квадрат 4×4 и нижний ярус 2×2.
		for ix in range(-3, 3):
			for iz in range(-3, 3):
				if ix == -3 or ix == 2 or iz == -3 or iz == 2:
					vm.put(ix, ny - 1, iz, m_gold)
		for ix in range(-2, 2):
			for iz in range(-2, 2):
				vm.put(ix, ny - 1, iz, m_crystal)
		for ix in range(-1, 1):
			for iz in range(-1, 1):
				vm.put(ix, ny - 2, iz, m_crystal)
	# Меши живут в отдельном узле-хосте: при ударах и разрушении его содержимое пересобирается
	# (игрок выбивает кубики кабины, как и обычные воксели), сам VoxModel хранит оставшиеся кубики.
	var host := Node3D.new()
	host.name = "VoxHost"
	parent.add_child(host)
	vm.build(host, "LiftVox")
	return vm


## Пересобирает меши воксельной кабины после того, как часть кубиков выбита.
func _rebuild_lift_vox(e: Dictionary) -> void:
	var host = e.get("vox_host")
	var vm = e.get("vox")
	if host == null or vm == null or not is_instance_valid(host):
		return
	for ch in host.get_children():
		host.remove_child(ch)
		ch.queue_free()
	(vm as VoxModel).build(host, "LiftVox")


## Откалывает от воксельной кабины кубики в зоне удара (визуал + физические обломки).
## Возвращает число выбитых кубиков. Сама прочность (hp) и логика лифта считаются в damage_elevator.
func _lift_chip(e: Dictionary, point: Vector3, dir: Vector3, dmg: float) -> int:
	var vm = e.get("vox")
	var rig = e.get("rig")
	if vm == null or rig == null or not is_instance_valid(rig):
		return 0
	var vmodel: VoxModel = vm
	var rign: Node3D = rig
	# Точка удара в локальных координатах воксельной модели (пространство Rig).
	var inv := rign.global_transform.affine_inverse()
	var lp: Vector3 = inv * point
	var radius := clampf(0.13 + dmg * 0.0038, 0.15, 0.66)
	var removed: Array = []
	for key in vmodel.solid.keys():
		var c: Vector3i = key
		if vmodel.cell_center(c).distance_to(lp) <= radius:
			removed.append([c, int(vmodel.solid[c])])
	if removed.is_empty():
		return 0
	for rec in removed:
		vmodel.solid.erase(rec[0])
	_rebuild_lift_vox(e)
	# Часть выбитых кубиков разлетается физическими обломками (остальные — в пыль и щепки от impact_fx).
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(point.x) * 977.0) ^ int(absf(point.y) * 613.0) ^ int(absf(point.z) * 457.0) ^ int(dmg * 13.0) ^ removed.size()
	var max_bodies := clampi(int(round(3.0 + dmg * 0.15)), 3, 12)
	var step := maxf(1.0, float(removed.size()) / float(max_bodies))
	var fi := 0.0
	while int(fi) < removed.size() and max_bodies > 0:
		var rec2: Array = removed[int(fi)]
		var cell: Vector3i = rec2[0]
		var mat_id: int = rec2[1]
		var wp: Vector3 = rign.global_transform * vmodel.cell_center(cell)
		var outward: Vector3 = wp - point
		if outward.length() < 0.05:
			outward = dir
		outward = outward.normalized()
		var vel := dir * rng.randf_range(1.2, 3.0) + outward * rng.randf_range(1.4, 3.2) + Vector3.UP * rng.randf_range(0.9, 2.2) + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.3, 0.4), rng.randf_range(-0.7, 0.7))
		_spawn_cube_debris(wp, vel, rng.randf_range(0.095, 0.12), vmodel.mats[mat_id]["color"], rng.randf_range(9.0, 14.0))
		fi += step
		max_bodies -= 1
	return removed.size()


## Физический кубик-обломок (кабина лифта и т.п.): летит, сталкивается с миром и через время исчезает.
func _spawn_cube_debris(pos: Vector3, vel: Vector3, size: float, color: Color, life: float = 12.0) -> RigidBody3D:
	if _fx_root == null:
		return null
	while _debris.size() + 1 > MAX_DEBRIS_BODIES and not _debris.is_empty():
		var old: Dictionary = _debris.pop_front()
		var orb = old["rb"]
		if is_instance_valid(orb):
			orb.queue_free()
	var rb := RigidBody3D.new()
	rb.mass = 0.12 + size * 2.0
	rb.collision_layer = 8
	rb.collision_mask = 11
	rb.add_to_group("debris")
	rb.physics_material_override = _debris_phys
	rb.angular_damp = 0.3
	rb.linear_damp = 0.05
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size, size, size)
	mi.mesh = bm
	mi.material_override = PropKit.mat(color, "noise")
	rb.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bm.size
	cs.shape = shape
	rb.add_child(cs)
	_fx_root.add_child(rb)
	rb.global_position = pos
	rb.rotation = Vector3(randf_range(0, TAU), randf_range(0, TAU), randf_range(0, TAU))
	rb.linear_velocity = vel
	rb.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	_debris.append({"rb": rb, "life": life})
	return rb


## Разрушение кабины: оставшиеся кубики воксельной модели рассыпаются физическими обломками,
## меши и коллизии кабины отключаются (как будто предмет разбит в щепки), лифт перестаёт работать.
func _lift_shatter(e: Dictionary) -> void:
	var vm = e.get("vox")
	var rig = e.get("rig")
	var car: AnimatableBody3D = e["car"]
	if vm != null and rig != null and is_instance_valid(rig):
		var vmodel: VoxModel = vm
		var rign: Node3D = rig
		var cells: Array = vmodel.solid.keys()
		var n := cells.size()
		var max_n := 96
		var take := mini(n, max_n)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242 + n * 31
		var center_w: Vector3 = rign.global_transform * Vector3(0.0, float(e["car_h"]) * 0.5, 0.0)
		var car_vel := Vector3(0.0, -maxf(0.5, float(e.get("fall_v", 0.5))), 0.0)
		for i in take:
			var idx := int(floor(float(i) * float(n) / float(maxi(1, take))))
			var c: Vector3i = cells[idx]
			var mat_id: int = int(vmodel.solid[c])
			var wp: Vector3 = rign.global_transform * vmodel.cell_center(c)
			var outward: Vector3 = (wp - center_w)
			outward = outward.normalized() if outward.length() > 0.05 else Vector3.UP
			var vel := outward * rng.randf_range(1.0, 3.4) + Vector3.UP * rng.randf_range(0.4, 1.6) + car_vel * 0.5 + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.2, 0.6), rng.randf_range(-0.9, 0.9))
			_spawn_cube_debris(wp, vel, rng.randf_range(0.1, 0.125), vmodel.mats[mat_id]["color"], rng.randf_range(11.0, 16.0))
		vmodel.solid.clear()
		_rebuild_lift_vox(e)
	# Коллизии кабины выключаем: невидимый разбитый лифт больше не держит игрока.
	for ch in car.get_children():
		if ch is CollisionShape3D:
			(ch as CollisionShape3D).set_deferred("disabled", true)


## Корпус кабины лифта: коллизия (пол, стены, потолок), воксельная отделка, свет.
## Локальная система координат: дверь кабины смотрит в +X; yaw поворачивает кабину (например, -PI/2 — дверь в +Z).
func _lift_make_car(style: String, cx: float, cz: float, yaw: float, w: float, d: float, h: float, floor_ys: Array, speed: float, dwell: float, hp: float) -> Dictionary:
	var old: bool = style == "old"
	var car := AnimatableBody3D.new()
	car.name = "LiftCar_" + style
	car.collision_layer = 1
	car.collision_mask = 0
	car.sync_to_physics = true
	add_child(car)
	var y0: float = float(floor_ys[0])
	# Сама кабина (AnimatableBody3D с sync_to_physics) остаётся не повёрнутой; всё её содержимое
	# лежит во внутреннем узле Rig, который и поворачивается на yaw (дверь смотрит в нужную сторону).
	var outer_w := w + 0.14
	var outer_d := d + 0.14
	# Коллизии кабины (невидимые боксы; физика и урон не меняются): пол, потолок, задняя стена, боковины.
	_lift_col(car, Vector3(0, -0.08, 0), Vector3(outer_w, 0.16, outer_d))
	_lift_col(car, Vector3(0, h + 0.035, 0), Vector3(outer_w, 0.07, outer_d))
	_lift_col(car, Vector3(-(w * 0.5 + 0.035), h * 0.5, 0), Vector3(0.07, h, outer_d))
	for sgn in [-1.0, 1.0]:
		_lift_col(car, Vector3(0, h * 0.5, sgn * (d * 0.5 + 0.035)), Vector3(outer_w, h, 0.07))

	# Визуал: воксельная кабина из кубиков 0.125 м (как воксели мира) — стены, пол, потолок, обрамление
	# входа, поручни, табличка/бра, плафон/люстра. Кубики выбиваются по одному и рассыпаются обломками.
	var vox_vm: VoxModel = _lift_build_vox(old, w, d, h, car)
	var vox_host: Node3D = car.get_node("VoxHost")

	# Источник света кабины: тусклая мигающая лампочка (старый) или люстра (отель).
	var light := OmniLight3D.new()
	light.position = Vector3(0, h - 0.42, 0)
	light.light_color = Color(1.0, 0.84, 0.5) if old else Color(1.0, 0.9, 0.68)
	light.light_energy = 0.85 if old else 1.2
	light.omni_range = 3.4 if old else 5.4
	light.omni_attenuation = 1.3
	light.shadow_enabled = false
	car.add_child(light)

	# Визуал переносим в повёрнутый узел Rig, а коллизии оставляем ПРЯМЫМИ детьми тела
	# (CollisionObject3D видит только прямых детей) и просто поворачиваем их локальные позиции на yaw.
	var rig := Node3D.new()
	rig.name = "Rig"
	rig.rotation.y = yaw
	car.add_child(rig)
	for ch in car.get_children():
		if ch == rig:
			continue
		if ch is CollisionShape3D:
			var cs := ch as CollisionShape3D
			cs.position = cs.position.rotated(Vector3.UP, yaw)
			cs.rotation.y = yaw
		else:
			ch.reparent(rig, false)
	car.position = Vector3(cx, y0, cz)

	return {
		"car": car, "x": cx, "z": cz, "yaw": yaw, "facing": Vector3(cos(yaw), 0.0, -sin(yaw)),
		"floor_ys": floor_ys.duplicate(), "index": 0, "next_index": 0, "dir": 1,
		"state": "wait", "dest": "idle", "timer": float(dwell), "cur_y": y0,
		"speed": speed, "dwell": dwell, "style": style,
		"light": light, "light_base": light.light_energy, "t": 0.0,
		"car_w": w, "car_d": d, "car_h": h,
		"hp": hp, "max_hp": hp, "broken": false, "fall_v": 0.0,
		"vox": vox_vm, "vox_host": vox_host, "rig": rig,
	}


## ВСТРОЕННЫЙ В СТЕНУ ЛИФТ. Ядро core_rect (клетки воксельной сетки) заливается сплошным материалом core_mat
## на каждом этаже; внутри вырезается шахта cavity_rect и дверной проём в стене ядра (door_side) шириной
## door_cells клеток; в перекрытиях прорезается дыра под кабиной; внизу — страховочная плита.
## Получается настоящая шахта внутри стены/ядра: снаружи видна только стена с дверью.
func _lift_install(style: String, core_rect: Rect2i, cavity_rect: Rect2i, door_side: String, door_axis_start: int, door_cells: int, floor_ys: Array, floor_cells: Array, core_mat: int, w: float, d: float, h: float, speed: float, dwell: float, hp: float) -> Dictionary:
	var cr := core_rect
	var cv := cavity_rect
	# Rect2i хранит размер, а не последнюю клетку: считаем включающие границы явно.
	var crx0 := cr.position.x
	var crx1 := cr.position.x + cr.size.x - 1
	var crz0 := cr.position.y
	var crz1 := cr.position.y + cr.size.y - 1
	var cvx0 := cv.position.x
	var cvx1 := cv.position.x + cv.size.x - 1
	var cvz0 := cv.position.y
	var cvz1 := cv.position.y + cv.size.y - 1
	var yaw := -PI * 0.5
	if door_side == "+x":
		yaw = 0.0
	elif door_side == "-z":
		yaw = PI * 0.5
	elif door_side == "-x":
		yaw = PI
	for fc_any in floor_cells:
		var fc: int = int(fc_any)
		# сплошное ядро этажа
		voxel.fill_box(Vector3i(crx0, fc + 1, crz0), Vector3i(crx1, fc + 5, crz1), core_mat)
		# шахта (воздух)
		voxel.carve_box(Vector3i(cvx0, fc + 1, cvz0), Vector3i(cvx1, fc + 5, cvz1), 0)
		# дверной проём в стене ядра
		var d0 := door_axis_start
		var d1 := door_axis_start + door_cells - 1
		match door_side:
			"+z":
				voxel.carve_box(Vector3i(d0, fc + 1, cvz1 + 1), Vector3i(d1, fc + 5, crz1), 0)
			"-z":
				voxel.carve_box(Vector3i(d0, fc + 1, crz0), Vector3i(d1, fc + 5, cvz0 - 1), 0)
			"+x":
				voxel.carve_box(Vector3i(cvx1 + 1, fc + 1, d0), Vector3i(crx1, fc + 5, d1), 0)
			"-x":
				voxel.carve_box(Vector3i(crx0, fc + 1, d0), Vector3i(cvx0 - 1, fc + 5, d1), 0)
		# дыра в перекрытии под кабиной (и в полу первого этажа — под пит)
		voxel.carve_box(Vector3i(cvx0, fc, cvz0), Vector3i(cvx1, fc, cvz1), 0)

	var x0w := grid_pos.x + float(cvx0) * 0.5
	var x1w := grid_pos.x + float(cvx1 + 1) * 0.5
	var z0w := grid_pos.z + float(cvz0) * 0.5
	var z1w := grid_pos.z + float(cvz1 + 1) * 0.5
	# дно шахты
	var pit_mat := _lift_mat(Color(0.16, 0.17, 0.16), 0.3, 0.92) if style == "old" else _lift_mat(Color(0.24, 0.2, 0.17), 0.3, 0.65)
	_lift_world_box(Vector3((x0w + x1w) * 0.5, 0.03, (z0w + z1w) * 0.5), Vector3(x1w - x0w, 0.06, z1w - z0w), pit_mat, true)
	# положение кабины: вплотную к внутренней грани стены с дверью
	var cx := (x0w + x1w) * 0.5
	var cz := (z0w + z1w) * 0.5
	match door_side:
		"+z":
			cz = z1w - (w * 0.5 + 0.10)
		"-z":
			cz = z0w + (w * 0.5 + 0.10)
		"+x":
			cx = x1w - (w * 0.5 + 0.10)
		"-x":
			cx = x0w + (w * 0.5 + 0.10)
	var e := _lift_make_car(style, cx, cz, yaw, w, d, h, floor_ys, speed, dwell, hp)
	e["door_axis_start"] = door_axis_start
	e["door_cells"] = door_cells
	e["door_side"] = door_side
	e["call_r"] = 1.55 if style == "old" else 2.1
	e["car"].set_meta("lift_ref", true)
	elevators.append(e)
	return e


## ХРУЩЁВКА: старый тесный лифт, встроенный в бетонное ядро (ядро x=7..12, z=1..8, мир x -3.0..0.0, z -4.5..-0.5;
## шахта x=8..11, z=4..7, мир x -2.5..-0.5, z -3.0..-1.0; дверь в стене z=8, мир z -1.0..-0.5, на x=9..10, мир x -2.0..-1.0), 5 остановок.
func add_lift_old() -> void:
	_lift_install("old", Rect2i(7, 1, 6, 8), Rect2i(8, 4, 4, 4), "+z", 9, 2, [0.5, 3.5, 6.5, 9.5, 12.5], [0, 6, 12, 18, 24], VoxelMaterials.Mat.CONCRETE, 1.2, 1.05, 2.25, 1.35, 4.0, 420.0)


## ОТЕЛЬ «ГРАНД»: большой роскошный лифт, встроенный в стену лобби (ядро x=21..30, z=1..8; дверь в стене z=8, x=24..27), 3 остановки.
func add_lift_lux() -> void:
	_lift_install("lux", Rect2i(21, 1, 10, 8), Rect2i(23, 3, 6, 5), "+z", 24, 4, [0.5, 3.5, 6.5], [0, 6, 12], VoxelMaterials.Mat.WOOD_DARK, 2.0, 1.8, 2.4, 2.2, 4.5, 900.0)


## БАШНЯ VIBESTREAM: скоростной панорамный лифт в бетонном ядре x=10..15, z=1..8 (мир x -1.5..1.5, z -4.5..-0.5);
## шахта x=11..14, z=3..6; дверь в стене z=8, x=12..13 (мир x -0.5..0.5); 10 остановок — по одной на каждый этаж.
func add_lift_tower() -> void:
	_lift_install("lux", Rect2i(10, 1, 6, 8), Rect2i(11, 3, 4, 4), "+z", 12, 2, [0.5, 3.5, 6.5, 9.5, 12.5, 15.5, 18.5, 21.5, 24.5, 27.5], [0, 6, 12, 18, 24, 30, 36, 42, 48, 54], VoxelMaterials.Mat.CONCRETE, 1.55, 1.45, 2.4, 2.6, 4.0, 900.0)


## Игрок внутри кабины (стоит на полу кабины или запрыгнул в неё).
func _lift_inside(e: Dictionary, p: Vector3) -> bool:
	var cy := float(e["cur_y"])
	if p.y < cy - 0.45 or p.y > cy + 1.55:
		return false
	var dx := p.x - float(e["x"])
	var dz := p.z - float(e["z"])
	var yaw := float(e["yaw"])
	var cs := cos(yaw)
	var sn := sin(yaw)
	var lx := dx * cs - dz * sn
	var lz := dx * sn + dz * cs
	return absf(lx) <= float(e["car_w"]) * 0.5 + 0.3 and absf(lz) <= float(e["car_d"]) * 0.5 + 0.3


## Этаж, у входа на который стоит игрок (для вызова лифта), или -1.
func _lift_call_floor(e: Dictionary, p: Vector3) -> int:
	var f: Vector3 = e["facing"]
	var r := float(e.get("call_r", 1.6))
	var ex := float(e["x"]) + f.x * (float(e["car_w"]) * 0.5 + 0.55)
	var ez := float(e["z"]) + f.z * (float(e["car_w"]) * 0.5 + 0.55)
	var fys: Array = e["floor_ys"]
	for i in fys.size():
		var fy := float(fys[i])
		if absf(p.y - fy) > 1.15:
			continue
		var ddx := p.x - ex
		var ddz := p.z - ez
		if ddx * ddx + ddz * ddz <= r * r:
			return i
	return -1


## Урон по кабине лифта от инструмента. Возвращает {"hit": bool, "destroyed": bool}.
func damage_elevator(car_node: Node, _tool: String, point: Vector3, dir: Vector3, dmg: float) -> Dictionary:
	for e in elevators:
		if e["car"] != car_node:
			continue
		if bool(e["broken"]):
			return {"hit": true, "destroyed": false}
		var d2 := maxf(0.0, dmg)
		# Сначала от кабины откалываются кубики в месте удара (как у обычных предметов и вокселей).
		var chipped: int = _lift_chip(e, point, dir, d2)
		e["hp"] = float(e["hp"]) - d2
		Events.camera_shake.emit(clampf(dmg / 300.0, 0.03, 0.22))
		if float(e["hp"]) <= 0.0:
			_break_elevator(e)
			return {"hit": true, "destroyed": true, "chipped": chipped}
		return {"hit": true, "destroyed": false, "chipped": chipped}
	return {"hit": false, "destroyed": false}


## Ломает лифт: кабина рассыпается на кубики-обломки, гаснет свет, лифт больше не работает.
## Тень (невидимое тело) кабины при этом продолжает срыв в шахту для эффекта обрушения.
func _break_elevator(e: Dictionary) -> void:
	e["broken"] = true
	e["state"] = "falling"
	e["fall_v"] = 0.5
	e["hp"] = 0.0
	e["dest"] = "broken"
	var car: AnimatableBody3D = e["car"]
	_lift_shatter(e)
	Sfx.play("collapse", -3.0, 0.72, 0.14, 0.22)
	Events.camera_shake.emit(0.5)
	Events.debris_burst.emit(Vector3(float(e["x"]), float(e["cur_y"]) + 1.0, float(e["z"])), [Color(0.32, 0.33, 0.32), Color(0.6, 0.58, 0.52), Color(0.85, 0.68, 0.3)], 14, 4.2)


## Логика лифтов: вызов к игроку, поездка с пассажиром, падение сломанной кабины.
func _update_elevators(delta: float) -> void:
	if elevators.is_empty():
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	for e in elevators:
		var car: AnimatableBody3D = e["car"]
		if not is_instance_valid(car):
			continue
		var fys: Array = e["floor_ys"]
		e["t"] = float(e["t"]) + delta
		var t: float = float(e["t"])
		var old: bool = str(e["style"]) == "old"
		# --- свет ---
		var light: OmniLight3D = e["light"]
		if light != null and is_instance_valid(light):
			if bool(e["broken"]):
				light.light_energy = 0.0
			elif old:
				var flick := 0.8 + 0.15 * sin(t * 19.0) + 0.1 * sin(t * 31.0 + 1.3)
				if fmod(t, 3.7) < 0.09:
					flick *= 0.35
				light.light_energy = float(e["light_base"]) * flick
			else:
				light.light_energy = float(e["light_base"]) * (0.96 + 0.04 * sin(t * 2.2))
		# --- сломанный лифт падает в шахту и замирает ---
		if bool(e["broken"]):
			if str(e["state"]) == "falling":
				e["fall_v"] = float(e.get("fall_v", 0.0)) + 22.0 * delta
				var cyf := maxf(0.12, float(e["cur_y"]) - float(e["fall_v"]) * delta)
				e["cur_y"] = cyf
				car.position.y = cyf
				if cyf <= 0.1201:
					e["state"] = "broken"
					e["cur_y"] = 0.12
					car.position.y = 0.12
					car.rotation = Vector3(0.05, 0.06, 0.08)
					Events.camera_shake.emit(0.6)
					Sfx.play("collapse", -2.0, 0.65, 0.12, 0.25)
					Events.debris_burst.emit(Vector3(float(e["x"]), 0.5, float(e["z"])), [Color(0.3, 0.31, 0.3), Color(0.55, 0.54, 0.5), Color(0.8, 0.65, 0.3)], 18, 5.0)
					Events.structure_collapsed.emit(700, car.global_position)
			continue
		# --- штатная работа ---
		var inside := player != null and _lift_inside(e, player.global_position)
		var cf := _lift_call_floor(e, player.global_position) if (player != null and not inside) else -1
		if str(e["state"]) == "wait":
			if inside:
				# пассажир в кабине: короткая задержка перед отправлением (1.2 с), затем едем дальше
				if float(e["timer"]) > 1.2:
					e["timer"] = 1.2
				e["timer"] = float(e["timer"]) - delta
				if float(e["timer"]) <= 0.0:
					var nxt := int(e["index"]) + int(e["dir"])
					if nxt < 0 or nxt >= fys.size():
						e["dir"] = -int(e["dir"])
						nxt = int(e["index"]) + int(e["dir"])
					if nxt != int(e["index"]):
						e["next_index"] = nxt
						e["state"] = "move"
						e["dest"] = "ride"
						Sfx.play("ui_click", -13.0, 0.6 if old else 1.1, 0.05, 0.08)
			else:
				e["timer"] = float(e["dwell"])
				if cf >= 0 and cf != int(e["index"]):
					# игрок встал у входа в лифт на другом этаже — кабина сразу едет к нему
					e["next_index"] = cf
					e["state"] = "move"
					e["dest"] = "call"
					Sfx.play("ui_click", -11.0, 0.65 if old else 1.15, 0.05, 0.08)
		elif str(e["state"]) == "move":
			# ехали по вызову, а игрок перешёл к входу на другом этаже (или уже зашёл в кабину) — уточняем цель
			if str(e.get("dest", "")) == "call" and cf >= 0 and cf != int(e["next_index"]) and not inside:
				e["next_index"] = cf
			var target := float(fys[int(e["next_index"])])
			var cy := move_toward(float(e["cur_y"]), target, float(e["speed"]) * delta)
			e["cur_y"] = cy
			car.position.y = cy
			if absf(cy - target) < 0.001:
				e["cur_y"] = target
				car.position.y = target
				e["index"] = int(e["next_index"])
				e["state"] = "wait"
				e["timer"] = float(e["dwell"])
				e["dest"] = "idle"
				if player != null and player.global_position.distance_to(Vector3(float(e["x"]), target, float(e["z"]))) < 4.5:
					Sfx.play("ui_click", -11.0, 0.65 if old else 1.15, 0.05, 0.08)

