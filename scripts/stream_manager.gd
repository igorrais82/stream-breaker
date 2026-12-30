class_name StreamManager
extends Node
## Симуляция стрима: зрители, хайп, чат, донаты-задания, реклама,
## активный слой: голосования чата (Z/X), таймерные события и клипы за зрелищные разрушения.

signal chat_updated
signal donation_started(donation: Dictionary)
signal donation_result(success: bool, donation: Dictionary, bonus: int)
signal toast_requested(text: String, color: Color)
signal vote_started(vote: Dictionary)
signal vote_updated(vote: Dictionary)
signal vote_finished(winner: Dictionary, player_won: bool)
signal event_started(event: Dictionary)
signal event_finished(event: Dictionary)
signal clip_created(total: int, text: String)

const FAN_NICKS := [
	"xX_Destroyer_Xx", "МамаЗвонит", "Кувалда228", "КиберКузьма", "sanya_2009",
	"VoxelFan", "Люся_ТВ", "BrawlKing", "НагибаторПро", "СтримерБезРук",
	"Dima_Minecraft", "Оксана_Багиня", "kotik_ed", "МопсСтрим", "Дед_Максим",
	"Аня_смотрит", "TNT_Мастер", "Сергей_Кувалда", "zritel_777", "БетонныйГном",
	"Пельмень79", "ФизикаТоп", "Владос_228", "КрышаЕдет", "СоваОнлайн",
]
const DONOR_NICKS := [
	"Аноним", "Дед_Максим", "Кибер_Кузьма", "Оксана_Багиня", "BrawlKing",
	"Мистер_Бетон", "xX_Destroyer_Xx", "Кувалда228", "Тестировщик",
	"КрышаЕдет", "СоваОнлайн", "Пельмень79", "ФизикаТоп", "TNT_Мастер",
]
const NICK_COLORS := [
	Color("#ff5c93"), Color("#4de8ff"), Color("#ffd447"), Color("#72f59a"),
	Color("#ff9b54"), Color("#b596ff"), Color("#ff7a7a"), Color("#6ee7d8"),
]

# Сообщения донатеров (сумма + текст + картинка).
const DONATE_MESSAGES := [
	"на кувалду и на пиво!", "снеси кухню, я там живу", "за самый громкий БАБАХ!",
	"мама не знает, что я задонатил", "на новый диван коту", "пусть всё разлетается!",
	"кувалде — быть!", "жги, только не меня", "за твой скилл разрушения",
	"держи, купи себе домик поцелее", "слабо взорвать всё?", "поджигай, я разрешаю",
	"это тебе на ремонт крыши", "стрим года, продолжай!",
]
# Оригинальные пиксельные картинки-эмодзи для донатов (assets/donations/pic_01..13.png),
# нарисованы процедурно в 26×26 «пикселей» специально для игры.
const PIC_NAMES := [
	"КОТ В ШОКЕ", "СМЕЮЩИЙСЯ КОТ", "ПЁС В ОЧКАХ", "КАПИБАРА-СПОКОЙСТВИЕ",
	"ЖАБА ОДОБРЯЕТ", "РУКА-ЛИЦО", "ВЗРЫВ МОЗГА", "БАБАХ!", "ПОПКОРН",
	"КОТ У МОНИТОРА", "НЕ МОЖЕТ БЫТЬ", "КРАБ-РЕЙВ", "ТАНЦУЮЩИЙ МОНСТР",
]

# Фирменные реплики для стримера ГРОМА (оригинальный шоумен VibeStream, id "tokha" сохранён для совместимости).
const TOKHA_LINES := [
	"ГРОМ, ты ли это?!", "Гром, жги!", "база", "кринж моментами", "ауф", "имба",
	"золотые очки зашли!", "Гром, скинь на мерч", "громкий стиль", "это тебе не тихий эфир?",
	"Гром — краш стрима", "чат, он как Гром, только громче", "Гром одобряет", "стрим Грома 2.0",
	"Гром, не подведи!", "плотный контент пошёл", "вот это по-громовски", "ХАЙП ГРОМ",
	"Гром, давай как в старые добрые", "БАНДА ГРОМА в сборе", "очки с золотом — уже победа",
]

# Голосования чата: два варианта, побеждает набравший больше голосов (Z — первый, X — второй).
const VOTE_POOL := [
	{"label": "УСТРОИТЬ БОЛЬШОЙ БАБАХ", "key": "boom", "hype": 10.0, "viewers": 70.0, "money": 60, "clip": 0},
	{"label": "ЗАЖЕЧЬ ВСЁ К ЧЕРТЯМ", "key": "fire", "hype": 12.0, "viewers": 85.0, "money": 40, "clip": 0},
	{"label": "СНЕСТИ КРЫШУ", "key": "roof", "hype": 9.0, "viewers": 60.0, "money": 50, "clip": 1},
	{"label": "ПОЩАДИТЬ МЕБЕЛЬ", "key": "furniture", "hype": 4.0, "viewers": 30.0, "money": 90, "clip": 0},
	{"label": "КУВАЛДА-ЧЕЛЛЕНДЖ", "key": "hammer", "hype": 8.0, "viewers": 55.0, "money": 70, "clip": 1},
	{"label": "ЭКСТРЕМАЛЬНЫЙ ЭФИР", "key": "extreme", "hype": 14.0, "viewers": 95.0, "money": 30, "clip": 1},
]
const VOTE_LINES := ["я за первый!", "второй вариант топ", "давайте первый!", "чат, решайте!", "оба хороши, но первый зрелищнее"]
const CLIP_THRESHOLD := 24.0

# Контекстные реплики чата (привязаны к материалу, инструменту и ситуации).
const START_LINES := [
	"о, новый дом под снос!", "кувалда наготове?", "погнали ломать!", "чат в сборе, начинаем!",
]
const HAMMER_LINES := ["хрусть — и нет стены!", "кувалда решает", "вот это замах!", "с одного удара!"]
const DRILL_LINES := ["дрель жужжит как надо", "сверлит потихоньку", "аккуратная работа", "дырочка готова!"]
const CHAINSAW_LINES := ["бензопила визжит!", "дрова полетели!", "вжжжж — и нет перегородки!", "лесоповал в прямом эфире!"]
const JACK_LINES := ["домкрат-разрушитель!", "гидравлика рвёт стену!", "выбил снизу — посыпалось сверху!", "вот это удар!"]
const THERMITE_LINES := ["терморез прожигает бетон!", "искры во все стороны!", "горит всё — даже то, что не должно!", "плазма пошла!"]
const BRICK_LINES := ["кирпич так и сыпется!", "кладка не выдержала", "красная пыль столбом!"]
const PLASTER_LINES := ["штукатурка крошится как сыр!", "обои в клочья!", "стена худеет на глазах"]
const WOOD_LINES := ["доски трещат!", "дерево летит щепками!", "забор не выдержал!"]
const TREE_LINES := ["дерево шатается!", "листва полетела!", "дровосек в чате одобряет"]
const GLASS_LINES := ["стёкла посыпались!", "окна в минус!", "звон стекла — топ!", "осколки во все стороны!"]
const HARD_LINES := ["бетон не берёт с наскока!", "камень держится!", "тут нужен взрыв!"]
const BIG_LINES := ["огромный кусок стены выбит!", "кратер как от метеорита!", "полстены снесло!"]
const FIRE_LINES := ["горим!", "огонь расползается!", "дом в огне!", "жарко тут у вас!"]
const C4_PLACE_LINES := ["ещё один заряд на стене!", "сколько можно клеить?!", "заряжает по новой!", "C-4 на месте!"]
const C4_BOOM_LINES := ["БАБАХ!!!", "вот это взрыв!", "уши заложило!", "C-4 имба!", "всё в щепки!"]
const C4_COLLAPSE_LINES := ["он взорвал ВСЕ заряды!", "ПКМ — и нет дома!", "синхронный бабах!"]
const OVERHANG_LINES := ["перевес! плита не удержалась!", "вот что бывает без опоры!", "физика, я тебя обожаю!", "конструкция сложилась под весом!"]
const JET_LINES := ["он летает?!", "джетпак имба!", "прямо в небо!", "реактивный человек!"]
const HURT_LINES := ["ой, больно!", "аккуратнее!", "это было жёстко"]
const LOW_HP_LINES := ["у него мало HP!", "полечился бы!", "ещё чуть-чуть и ПОТРАЧЕНО!"]
const DEATH_LINES := ["ПОТРАЧЕНО!!!", "ахахахах", "ragdoll топ!", "F", "он правда потрачен(", "перезапускайте!"]
const DONATE_THANKS := ["спасибо за донат!", "богатый зритель!", "респект за донат!", "ну всё, теперь точно снесёт!"]
const COLLAPSE_LINES := [
	"ОБРУШЕНИЕ!!!", "крыша поехала (буквально)", "вот это физика", "физика на максималках",
	"РУХНУЛО ВСЁ!", "ВОТ ЭТО ЗРЕЛИЩЕ", "чаты, ОН РУХНУЛ!", "снесли!",
]
const SMALL_COLLAPSE_LINES := ["глыба рухнула!", "кусок стены отвалился", "вот это обвал!"]
const BOOST_LINES := {
	"puddle": ["лужа = турбо!", "лужа даже в доме?", "плещет по лужам!"],
	"ice": ["осторожно, лёд!", "его понесло!", "скольжение — это весело"],
	"trampoline": ["батут топ!", "вот это прыжок!", "полетел вверх!"],
	"speed_pad": ["спринт-плита имба!", "вот это ускорение!", "буст-плита сработала!"],
	"speed": ["спринт-буст!", "быстрее ветра!"],
}
const TASK_DONE_LINES := {
	"wall_blocks": ["стены нет — задание выполнено!", "10 блоков стены как не бывало!"],
	"blocks_any": ["норматив по кубикам выполнен!", "быстрее таймера!"],
	"blocks_hammer": ["кувалда отработала на отлично!", "чисто кувалдой — красота!"],
	"blocks_drill": ["дрель успела в срок!", "просверлил как надо!"],
	"glass": ["стёкла в дребезги — задание готово!", "окна кончились раньше таймера!"],
	"props": ["мебель в кубики — задание выполнено!", "разгром засчитан!"],
	"collapse": ["обрушение в срок — зрелище!", "конструкция рухнула, бонус капнул!"],
	"trampoline": ["прыжок на батуте засчитан!", "батут сработал!"],
	"boost": ["буст активирован — задание выполнено!", "поймал ускорение!"],
	"c4": ["C-4 сработал — задание выполнено!", "бабах засчитан!"],
	"overhang": ["перевес сработал — конструкция рухнула!", "плита не удержалась, задание готово!"],
}
const TASK_FAIL_LINES := ["не судьба(", "в следующий раз получится", "почти успел!", "бывает"]
const PROP_LINES := {
	"sofa": ["диван развалился на кубики!", "диван в щепки!"],
	"table": ["стол разлетелся кубиками!", "столешница в щепки!"],
	"chair": ["стул развалился!", "стул в кубики!"],
	"tv": ["телевизор разбит!", "телик вдребезги!"],
	"fridge": ["холодильник развалился!", "из холодильника посыпались кубики!"],
	"bed": ["кровать разлетелась!", "кровать в кубики!"],
	"wardrobe": ["шкаф рассыпался на кубики!", "шкаф в щепки!"],
	"shelf": ["стеллаж рухнул, книжки в кубики!", "полка развалилась!"],
	"counter": ["кухонная тумба разбита!", "столешница в кубики!"],
	"washer": ["стиралка развалилась!", "стиралка в кубики!"],
	"crate": ["ящик разлетелся щепками!", "ящик в кубики!"],
	"barrel": ["бак рванул!", "бабах от бака!"],
	"bin": ["мусорка развалилась!", "бак в кубики!"],
	"lamp": ["торшер упал!", "свет погас!"],
	"bench": ["скамейка развалилась!", "скамейка в щепки!"],
	"mailbox": ["почтовый ящик снесён!", "письма в кубики!"],
}

const TASK_POOL := [
	{"w": 16.0, "type": "wall_blocks", "title": "Разрушь 10 кусков стен за 10 секунд", "target": 10, "duration": 10.0, "track": "wall"},
	{"w": 11.0, "type": "blocks_any", "title": "Разрушь 16 блоков за 12 секунд", "target": 16, "duration": 12.0, "track": "any"},
	{"w": 10.0, "type": "blocks_hammer", "title": "Снеси 9 блоков кувалдой за 10 секунд", "target": 9, "duration": 10.0, "track": "hammer"},
	{"w": 10.0, "type": "blocks_drill", "title": "Просверли 12 блоков дрелью за 11 секунд", "target": 12, "duration": 11.0, "track": "drill"},
	{"w": 8.0, "type": "glass", "title": "Разбей 5 стёкол за 14 секунд", "target": 5, "duration": 14.0, "track": "glass"},
	{"w": 9.0, "type": "props", "title": "Разбей 2 предмета мебели за 18 секунд", "target": 2, "duration": 18.0, "track": "prop"},
	{"w": 8.0, "type": "collapse", "title": "Вызови обрушение конструкции за 22 секунды", "target": 1, "duration": 22.0, "track": "collapse"},
	{"w": 5.0, "type": "trampoline", "title": "Прыгни на батуте за 18 секунд", "target": 1, "duration": 18.0, "track": "trampoline"},
	{"w": 6.0, "type": "boost", "title": "Активируй любой буст за 16 секунд", "target": 1, "duration": 16.0, "track": "boost"},
	{"w": 7.0, "type": "c4", "title": "Взорви заряд C-4 за 16 секунд", "target": 1, "duration": 16.0, "track": "c4"},
	{"w": 6.0, "type": "overhang", "title": "Обрушь перевесную конструкцию за 24 секунды", "target": 1, "duration": 24.0, "track": "overhang"},
]
const AMOUNTS := [100, 150, 200, 250, 300, 350, 500, 750, 1000]
const AMOUNT_WEIGHTS := [8.0, 10.0, 12.0, 12.0, 10.0, 8.0, 6.0, 3.0, 1.0]

var active := false
var map_id := ""
var map_name := ""
var streamer_id := "hero"
var donation_mult := 1.0
# Поведенческие модификаторы выбранного стримера (читаются из ProfileData.STREAMERS).
var cfg_collapse_mult := 1.0
var cfg_voxel_hype_mult := 1.0
var cfg_clip_mult := 1.0
var cfg_clip_meter_mult := 1.0
var cfg_unique_prop_clip := false
var cfg_hype_decay_mult := 1.0
var cfg_min_viewers_frac := 0.82
var _seen_prop_kinds: Dictionary = {}
# Что реально доступно игроку в этом забеге: задания с недоступным инструментом/бустом не выдаются.
var available_tools: Array = []
var available_boosts: Array = []
var base_viewers := 184.0
var viewers := 184.0
var peak_viewers := 184
var money := 0
var total_donated := 0
var ad_money := 0
var hype := 18.0
var bonus_viewers := 0.0
var active_donation: Dictionary = {}
var completed_tasks := 0
var failed_tasks := 0
var donations_count := 0
var clips := 0
var elapsed := 0.0
var chat_messages: Array = []

# Активный слой: голосования, события, клипы.
var vote_active := false
var vote_options: Array = []
var vote_counts: Array = [0, 0]
var vote_time_left := 0.0
var vote_duration := 12.0
var vote_serial := 0
var vote_player_choice := -1
var vote_bonus_money := 0
var active_event: Dictionary = {}
var clips_meter := 0.0
var _vote_timer := 22.0
var _vote_sim_timer := 0.0
var _event_timer := 14.0
var _clip_chat_cd := 0.0

var _rng := RandomNumberGenerator.new()
var _donation_timer := 4.6
var _event_chat_cd := 0.0
var _boost_chat_cd := 0.0
var _fire_chat_cd := 0.0
var _c4_chat_cd := 0.0
var _jet_chat_cd := 0.0
var _hurt_chat_cd := 0.0
var _crowd_react_cd := 0.0
var _ambient_timer := 6.5
var _chat_serial := 0
var _donation_serial := 0
var _last_task_type := ""
var _last_action_time := 0.0
var _last_tool := ""
var _player_hp := 100.0
var _player_max_hp := 100.0
var _died := false
# Глушилка: пока _jam_time > 0, чат молчит и новые донаты не приходят (10 секунд).
var _jam_time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.randomize()
	Events.voxels_destroyed.connect(_on_voxels_destroyed)
	Events.prop_destroyed.connect(_on_prop_destroyed)
	Events.structure_collapsed.connect(_on_structure_collapsed)
	Events.overhang_collapsed.connect(_on_overhang_collapsed)
	Events.boost_triggered.connect(_on_boost_triggered)
	Events.fire_started.connect(_on_fire_started)
	Events.c4_placed.connect(_on_c4_placed)
	Events.c4_detonated.connect(_on_c4_detonated)
	Events.jetpack_state.connect(_on_jetpack_state)
	Events.player_hurt.connect(_on_player_hurt)
	Events.player_health.connect(_on_player_health)
	Events.player_died.connect(_on_player_died)
	Events.plane_state_changed.connect(_on_plane_state_changed)
	Events.decompression_started.connect(_on_decompression_started)


func start(p_map_id: String, p_map_name: String, p_base_viewers: int, p_streamer_id: String = "hero", p_donation_mult: float = 1.0, p_tools: Array = [], p_boosts: Array = []) -> void:
	active = true
	_died = false
	map_id = p_map_id
	map_name = p_map_name
	streamer_id = p_streamer_id
	var explicit_loadout := not p_tools.is_empty()
	available_tools = p_tools.duplicate()
	if available_tools.is_empty():
		available_tools = Array(ProfileData.all_tool_ids())
	available_boosts = p_boosts.duplicate()
	# Если лоадаут передан явно, пустой список бустов означает «бустов на карте нет»
	# (а не «по умолчанию все»): задания с бустами и батутом тогда не выдаются.
	if available_boosts.is_empty() and not explicit_loadout:
		available_boosts = ["puddle", "ice", "trampoline", "speed_pad", "speed"]
	var scfg: Dictionary = ProfileData.streamer_cfg(streamer_id)
	cfg_collapse_mult = float(scfg.get("collapse_mult", 1.0))
	cfg_voxel_hype_mult = float(scfg.get("voxel_hype_mult", 1.0))
	cfg_clip_mult = float(scfg.get("clip_mult", 1.0))
	cfg_clip_meter_mult = float(scfg.get("clip_meter_mult", 1.0))
	cfg_unique_prop_clip = bool(scfg.get("unique_prop_clip", false))
	cfg_hype_decay_mult = float(scfg.get("hype_decay_mult", 1.0))
	cfg_min_viewers_frac = float(scfg.get("min_viewers_frac", 0.82))
	_seen_prop_kinds = {}
	donation_mult = maxf(0.1, p_donation_mult)
	base_viewers = float(p_base_viewers)
	viewers = base_viewers
	peak_viewers = int(base_viewers)
	money = 0
	total_donated = 0
	ad_money = 0
	hype = 18.0
	bonus_viewers = 0.0
	active_donation = {}
	completed_tasks = 0
	failed_tasks = 0
	donations_count = 0
	clips = 0
	elapsed = 0.0
	vote_active = false
	vote_options = []
	vote_counts = [0, 0]
	vote_time_left = 0.0
	vote_player_choice = -1
	vote_bonus_money = 0
	active_event = {}
	clips_meter = 0.0
	_vote_timer = 22.0
	_vote_sim_timer = 0.0
	_event_timer = 14.0
	_clip_chat_cd = 0.0
	chat_messages.clear()
	_donation_timer = 4.6
	_event_chat_cd = 0.0
	_boost_chat_cd = 0.0
	_fire_chat_cd = 0.0
	_c4_chat_cd = 0.0
	_jet_chat_cd = 0.0
	_hurt_chat_cd = 0.0
	_crowd_react_cd = 0.0
	_ambient_timer = 6.5
	_last_task_type = ""
	_last_action_time = 0.0
	_last_tool = ""
	_player_hp = 100.0
	_player_max_hp = 100.0
	_chat_serial = 0
	_donation_serial = 0
	_jam_time = 0.0
	if streamer_id == "tokha":
		_add_chat_system("СТРИМ НАЧАЛСЯ · ГРОМ В ЭФИРЕ · %d ЗРИТЕЛЕЙ" % int(base_viewers))
	elif streamer_id == "engineer":
		_add_chat_system("СТРИМ НАЧАЛСЯ · ИНЖЕНЕР В ЭФИРЕ · %d ЗРИТЕЛЕЙ" % int(base_viewers))
		_add_chat_system("ИНЖЕНЕР: «Сначала несущие, потом всё остальное»")
	elif streamer_id == "clipper":
		_add_chat_system("СТРИМ НАЧАЛСЯ · КЛИПМЕЙКЕР В ЭФИРЕ · %d ЗРИТЕЛЕЙ" % int(base_viewers))
		_add_chat_system("КЛИПМЕЙКЕР: «Камера пишет — жгите на клипы!»")
	else:
		_add_chat_system("СТРИМ НАЧАЛСЯ · %d ЗРИТЕЛЕЙ" % int(base_viewers))
	for i in 2:
		_context_line(START_LINES)
	_add_chat_system("Z / X — ГОЛОСОВАТЬ В ОПРОСАХ ЧАТА")
	chat_updated.emit()


func stop() -> void:
	active = false
	active_donation = {}
	vote_active = false
	vote_options = []
	active_event = {}
	_crowd_react_cd = 0.0
	_jam_time = 0.0
	Sfx.set_crowd(0.0)


## Глушилка: эфир замолкает на 10 секунд, активное задание доната сбрасывается (деньги за донат
## уже зачислены при его приходе и остаются игроку), новые донаты в это время не приходят.
## Возвращает true, если было сброшено активное задание.
func apply_jammer(duration: float = 10.0) -> bool:
	if not active:
		return false
	_jam_time = maxf(1.0, duration)
	var had_task := not active_donation.is_empty()
	if had_task:
		var d := active_donation.duplicate(true)
		active_donation = {}
		failed_tasks += 1
		donation_result.emit(false, d, 0)
		_donation_timer = _rng.randf_range(11.0, 15.0)
	return had_task


func jammer_time_left() -> float:
	return _jam_time


## Короткая реакция зала с общим кулдауном, чтобы восторги не накладывались друг на друга.
func _crowd_react(kind: String, vol_db: float = -7.0, gap: float = 2.5) -> void:
	if not active or _died or _crowd_react_cd > 0.0:
		return
	_crowd_react_cd = gap
	Sfx.play_crowd_reaction(kind, vol_db)


func notify_player_died(kind: String) -> String:
	var reason := "ПАДЕНИЕ"
	match kind:
		"explosion":
			reason = "ВЗРЫВ"
		"fire":
			reason = "ОГОНЬ"
		"fall":
			reason = "ПАДЕНИЕ"
		_:
			reason = "СТРИМ ПРЕРВАН"
	_add_chat_system("СТРИМ ПРЕРВАН · ПОТРАЧЕНО (%s)" % reason)
	var nick := _random_fan()
	add_chat_line(nick, str(DEATH_LINES[0]), Color("#ff5c5c"))
	for i in 3:
		_context_line(DEATH_LINES)
	active_donation = {}
	active = false
	_died = true
	return reason


func _process(delta: float) -> void:
	if not active:
		Sfx.set_crowd(0.0)
		return
	elapsed += delta
	_jam_time = maxf(0.0, _jam_time - delta)
	_crowd_react_cd = maxf(0.0, _crowd_react_cd - delta)
	_event_chat_cd = maxf(0.0, _event_chat_cd - delta)
	_boost_chat_cd = maxf(0.0, _boost_chat_cd - delta)
	_fire_chat_cd = maxf(0.0, _fire_chat_cd - delta)
	_c4_chat_cd = maxf(0.0, _c4_chat_cd - delta)
	_jet_chat_cd = maxf(0.0, _jet_chat_cd - delta)
	_hurt_chat_cd = maxf(0.0, _hurt_chat_cd - delta)
	_clip_chat_cd = maxf(0.0, _clip_chat_cd - delta)

	# Активный слой: голосования чата и таймерные события.
	_update_votes(delta)
	_update_events(delta)

	# Хайп и зрители
	var decay := (0.45 if not active_donation.is_empty() else 0.85) * cfg_hype_decay_mult
	hype = clampf(hype - delta * decay, 8.0, 100.0)
	bonus_viewers = maxf(0.0, bonus_viewers - delta * 1.4)
	var target := base_viewers + (hype - 18.0) * 10.6 + bonus_viewers
	if not active_donation.is_empty():
		target += 45.0
	target = maxf(target, base_viewers * cfg_min_viewers_frac)
	viewers = lerpf(viewers, target, clampf(delta * 1.15, 0.0, 1.0))
	peak_viewers = maxi(peak_viewers, int(round(viewers)))
	# Гул толпы растёт вместе с онлайном и хайпом; в меню/песочнице он выключен (active == false).
	Sfx.set_crowd(clampf(0.22 + viewers / 900.0 + hype / 280.0, 0.0, 1.0))

	# Чат: только ситуативные реплики (без случайного потока).
	_ambient_timer -= delta
	if _ambient_timer <= 0.0:
		_ambient_timer = _rng.randf_range(7.0, 11.0)
		_ambient_line()

	# Донаты (пока работает глушилка, эфир молчит и новые донаты не приходят).
	if _jam_time <= 0.0:
		if active_donation.is_empty():
			_donation_timer -= delta
			if _donation_timer <= 0.0:
				_spawn_donation()
		else:
			var tl := float(active_donation.get("time_left", 0.0)) - delta
			active_donation["time_left"] = maxf(0.0, tl)
			if tl <= 0.0:
				_fail_donation()


# ====================================================================== ДОНАТЫ

func _pick_weighted(weights: Array) -> int:
	var total := 0.0
	for w in weights:
		total += float(w)
	var r := _rng.randf() * total
	var acc := 0.0
	for i in weights.size():
		acc += float(weights[i])
		if r <= acc:
			return i
	return weights.size() - 1


## Доступно ли задание при текущем лоадауте и наборе бустов карты.
func _task_available(t: Dictionary) -> bool:
	var track := str(t.get("track", ""))
	match track:
		"hammer", "drill":
			return available_tools.has(track)
		"c4":
			return available_tools.has("c4")
		"trampoline":
			return available_boosts.has("trampoline")
		"boost":
			return not available_boosts.is_empty()
	return true


func _task_hint(t: Dictionary) -> String:
	match str(t.get("track", "")):
		"hammer":
			return "КУВАЛДА"
		"drill":
			return "ДРЕЛЬ"
		"c4":
			return "C-4"
		"trampoline":
			return "БАТУТ"
		"boost":
			return "БУСТ"
		"glass":
			return "СТЁКЛА"
		"prop":
			return "МЕБЕЛЬ"
		"collapse", "overhang":
			return "ОБВАЛ"
	return ""


func _pick_task() -> Dictionary:
	var pool: Array = []
	for t in TASK_POOL:
		if _task_available(t):
			pool.append(t)
	if pool.is_empty():
		pool = [TASK_POOL[1]]
	var weights: Array = []
	for t in pool:
		var w: float = float(t["w"])
		if t["type"] == _last_task_type:
			w *= 0.22
		weights.append(w)
	var idx := _pick_weighted(weights)
	_last_task_type = str(pool[idx]["type"])
	return pool[idx]


func _pick_amount() -> int:
	var weights: Array = []
	for i in AMOUNTS.size():
		var w := float(AMOUNT_WEIGHTS[i])
		if AMOUNTS[i] >= 500:
			w *= 1.0 + hype / 80.0
		weights.append(w)
	return int(AMOUNTS[_pick_weighted(weights)])


func _spawn_donation() -> void:
	_donation_serial += 1
	var task := _pick_task()
	# Множитель донатов: характеристика стримера × улучшение «ДОНАТ-СТРИМ».
	var amount := int(round(float(_pick_amount()) * donation_mult))
	var donor: String = DONOR_NICKS[_rng.randi() % DONOR_NICKS.size()]
	var message: String = DONATE_MESSAGES[_rng.randi() % DONATE_MESSAGES.size()]
	# pic_id — 1-базовый номер файла assets/donations/pic_XX.png.
	var pic_id: int = 1 + (_rng.randi() % PIC_NAMES.size())
	active_donation = {
		"id": _donation_serial,
		"donor": donor,
		"amount": amount,
		"message": message,
		"pic_id": pic_id,
		"pic_name": PIC_NAMES[pic_id - 1],
		"bonus": int(round(amount * 0.8)),
		"title": str(task["title"]),
		"task_type": str(task["type"]),
		"track": str(task["track"]),
		"hint": _task_hint(task),
		"target": int(task["target"]),
		"progress": 0,
		"duration": float(task["duration"]),
		"time_left": float(task["duration"]),
	}
	money += amount
	total_donated += amount
	donations_count += 1
	hype = minf(100.0, hype + 6.0)
	bonus_viewers += 45.0
	_add_chat_donor(donor, "задонатил $%d: «%s» ЗАДАНИЕ: %s" % [amount, message, str(task["title"]).to_upper()])
	_context_line(DONATE_THANKS)
	Sfx.play("donate", -4.0, 1.0, 0.03, 0.2)
	_crowd_react("ooh", -11.0, 2.0)
	donation_started.emit(active_donation.duplicate(true))


func _advance_task(amount: int) -> void:
	if active_donation.is_empty() or amount <= 0:
		return
	var progress := int(active_donation.get("progress", 0)) + amount
	active_donation["progress"] = progress
	if progress >= int(active_donation.get("target", 1)):
		active_donation["progress"] = int(active_donation.get("target", 1))
		_complete_donation()


func _complete_donation() -> void:
	var d := active_donation.duplicate(true)
	if d.is_empty():
		return
	var bonus := int(d.get("bonus", 0))
	money += bonus
	completed_tasks += 1
	hype = minf(100.0, hype + 14.0)
	bonus_viewers += 130.0
	active_donation = {}
	_add_chat_system("ЗАДАНИЕ ВЫПОЛНЕНО! БОНУС +$%d ОТ %s" % [bonus, str(d.get("donor", "ЗРИТЕЛЬ"))])
	var ttype: String = str(d.get("task_type", ""))
	var pool: Array = TASK_DONE_LINES.get(ttype, ["он сделал это!", "КРАСАВА!", "вот это скорость"])
	_context_line(pool)
	Sfx.play("task_complete", -2.0, 1.0, 0.02, 0.1)
	_crowd_react("cheer", -9.0, 1.5)
	donation_result.emit(true, d, bonus)
	_donation_timer = _rng.randf_range(9.5, 14.5)


func _fail_donation() -> void:
	var d := active_donation.duplicate(true)
	if d.is_empty():
		return
	failed_tasks += 1
	active_donation = {}
	_add_chat_system("ЗАДАНИЕ ПРОВАЛЕНО: %s" % str(d.get("title", "")).to_upper())
	_context_line(TASK_FAIL_LINES)
	Sfx.play("task_fail", -5.0, 1.0, 0.02, 0.1)
	_crowd_react("aww", -8.5, 1.5)
	donation_result.emit(false, d, 0)
	_donation_timer = _rng.randf_range(13.0, 20.0)


func add_ad_reward(amount: int) -> void:
	money += amount
	ad_money += amount
	bonus_viewers += 55.0
	hype = minf(100.0, hype + 4.0)
	_add_chat_system("РЕКЛАМА ПРОСМОТРЕНА: +$%d К ВЫПЛАТЕ КОНТРАКТА" % amount)
	toast_requested.emit("РЕКЛАМА: +$%d К ВЫПЛАТЕ" % amount, Color("#ffd447"))
	Sfx.play("donate", -3.0, 1.15, 0.02, 0.1)


# ====================================================================== АКТИВНЫЙ СЛОЙ: ГОЛОСОВАНИЯ, СОБЫТИЯ, КЛИПЫ

func get_vote_state() -> Dictionary:
	var labels: Array = []
	for o in vote_options:
		labels.append({"label": str(o.get("label", "")), "key": str(o.get("key", ""))})
	return {
		"id": vote_serial,
		"active": vote_active,
		"options": labels,
		"counts": vote_counts.duplicate(),
		"time_left": vote_time_left,
		"duration": vote_duration,
		"player_choice": vote_player_choice,
	}


func _update_votes(delta: float) -> void:
	if not vote_active:
		_vote_timer = maxf(0.0, _vote_timer - delta)
		if _vote_timer <= 0.0 and elapsed > 9.0 and _died == false:
			start_vote()
		return
	vote_time_left = maxf(0.0, vote_time_left - delta)
	_vote_sim_timer -= delta
	if _vote_sim_timer <= 0.0:
		_vote_sim_timer = _rng.randf_range(0.45, 0.85)
		var add := _rng.randi_range(0, 2)
		var side := _rng.randi_range(0, 1)
		vote_counts[side] = int(vote_counts[side]) + add
		if _rng.randf() < 0.35:
			add_chat_line(_random_fan(), str(VOTE_LINES[_rng.randi() % VOTE_LINES.size()]), _random_nick_color())
		vote_updated.emit(get_vote_state())
	if vote_time_left <= 0.0:
		finish_vote()


func start_vote() -> void:
	if not active or vote_active or VOTE_POOL.size() < 2:
		return
	var idxs: Array = []
	for i in VOTE_POOL.size():
		idxs.append(i)
	# Перемешиваем Фишером–Йетсом и берём два варианта.
	for i in range(idxs.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = idxs[i]
		idxs[i] = idxs[j]
		idxs[j] = tmp
	vote_options = [(VOTE_POOL[int(idxs[0])] as Dictionary).duplicate(true), (VOTE_POOL[int(idxs[1])] as Dictionary).duplicate(true)]
	vote_counts = [_rng.randi_range(2, 5), _rng.randi_range(2, 5)]
	vote_duration = 12.0
	vote_time_left = vote_duration
	vote_player_choice = -1
	vote_serial += 1
	vote_active = true
	_vote_sim_timer = 0.5
	_add_chat_system("ГОЛОСОВАНИЕ ЧАТА: %s ИЛИ %s?   Z / X — ТВОЙ ГОЛОС" % [str(vote_options[0]["label"]), str(vote_options[1]["label"])])
	toast_requested.emit("ГОЛОСОВАНИЕ ЧАТА: Z / X", Color("#6ee7d8"))
	Sfx.play("ui_click", -3.0, 1.2, 0.02, 0.03)
	vote_started.emit(get_vote_state())


## Голос игрока (клавиши Z — 0, X — 1). Один голос за опрос, вес голоса = 3.
func cast_vote(option: int) -> bool:
	if not vote_active or option < 0 or option > 1 or vote_player_choice != -1:
		return false
	vote_player_choice = option
	vote_counts[option] = int(vote_counts[option]) + 3
	var label := str(vote_options[option].get("label", ""))
	_add_chat_system("ТВОЙ ГОЛОС ЗА: %s" % label)
	toast_requested.emit("ГОЛОС ЗА: %s" % label, Color("#6ee7d8"))
	Sfx.play("ui_click", -4.0, 1.1, 0.03, 0.04)
	vote_updated.emit(get_vote_state())
	return true


func finish_vote() -> void:
	if not vote_active or vote_options.size() < 2:
		return
	var win_idx := 0 if int(vote_counts[0]) >= int(vote_counts[1]) else 1
	var win: Dictionary = vote_options[win_idx]
	var player_won := vote_player_choice == win_idx
	vote_active = false
	vote_time_left = 0.0
	hype = minf(100.0, hype + float(win.get("hype", 0.0)))
	bonus_viewers += float(win.get("viewers", 0.0))
	vote_bonus_money += int(win.get("money", 0))
	if int(win.get("clip", 0)) > 0:
		_add_clip("воля чата: %s" % str(win.get("label", "")).to_lower())
	var tail := "ТВОЙ ВЫБОР ПОБЕДИЛ!" if player_won else "ЧАТ РЕШИЛ ПО-СВОЕМУ"
	_add_chat_system("ЧАТ РЕШИЛ: %s! %s (+%d к выплате)" % [str(win.get("label", "")), tail, int(win.get("money", 0))])
	toast_requested.emit("%s · +$%d" % [str(win.get("label", "")), int(win.get("money", 0))], Color("#6ee7d8") if player_won else Color("#ffd447"))
	Sfx.play("task_complete" if player_won else "ui_click", -4.0, 1.0, 0.03, 0.06)
	if player_won:
		_crowd_react("cheer", -10.0, 1.0)
	_vote_timer = _rng.randf_range(24.0, 34.0)
	vote_finished.emit(win.duplicate(true), player_won)


func _update_events(delta: float) -> void:
	if not active_event.is_empty():
		active_event["time_left"] = maxf(0.0, float(active_event.get("time_left", 0.0)) - delta)
		if float(active_event["time_left"]) <= 0.0:
			var done := active_event.duplicate(true)
			active_event = {}
			event_finished.emit(done)
		return
	_event_timer = maxf(0.0, _event_timer - delta)
	if _event_timer <= 0.0 and elapsed > 5.0 and not _died:
		_trigger_event()


func _trigger_event() -> void:
	var kinds := ["surge", "raid", "viral", "donation_rush"]
	var kind: String = kinds[_rng.randi() % kinds.size()]
	var text := ""
	match kind:
		"surge":
			text = "НАПЛЫВ ЗРИТЕЛЕЙ! +65"
			bonus_viewers += 65.0
			hype = minf(100.0, hype + 5.0)
		"raid":
			text = "РЕЙД С СОСЕДНЕГО КАНАЛА! +95 ЗРИТЕЛЕЙ"
			bonus_viewers += 95.0
			hype = minf(100.0, hype + 7.0)
		"viral":
			text = "МОМЕНТ С ЭФИРА УЛЕТЕЛ В ТРЕНДЫ!"
			_add_clip("вирусный момент")
			bonus_viewers += 50.0
		"donation_rush":
			text = "ДОНАТ-ШТОРМ! СКОРО НОВОЕ ЗАДАНИЕ"
			_donation_timer = minf(_donation_timer, 0.6)
	active_event = {"kind": kind, "text": text, "time_left": 5.0, "total": 5.0}
	_add_chat_system(text)
	toast_requested.emit(text, Color("#ff9b54"))
	event_started.emit(active_event.duplicate(true))
	if kind == "viral":
		Sfx.play_stinger("trend", -3.0)
		Sfx.play_crowd_reaction("cheer", -5.0)
	elif kind == "raid":
		_crowd_react("cheer", -6.0, 1.2)
	elif kind == "surge":
		_crowd_react("ooh", -9.0, 1.2)
	_event_timer = _rng.randf_range(16.0, 26.0)


## Записывает клип: +1 к клипам эфира (у Клипмейкера — ×2), немного хайпа и зрителей.
func _add_clip(reason: String) -> void:
	var add := maxi(1, int(round(cfg_clip_mult)))
	var before := clips
	clips += add
	hype = minf(100.0, hype + 5.0)
	bonus_viewers += 35.0
	if add > 1:
		_add_chat_system("КЛИПЫ #%d–%d ЗАПИСАНЫ · %s" % [before + 1, clips, reason.to_upper()])
	else:
		_add_chat_system("КЛИП #%d ЗАПИСАН · %s" % [clips, reason.to_upper()])
	clip_created.emit(clips, reason)
	if add > 1:
		toast_requested.emit("+%d КЛИПА В КОПИЛКУ!" % add, Color("#ff5c93"))
	else:
		toast_requested.emit("КЛИП #%d В КОПИЛКУ!" % clips, Color("#ff5c93"))
	Sfx.play("task_complete", -7.0, 1.3, 0.02, 0.08)


func _clip_progress(amount: float) -> void:
	if not active or amount <= 0.0:
		return
	clips_meter += amount * cfg_clip_meter_mult
	# Не больше одного клипа за одно событие: даже мощный взрыв не выдаёт пачку клипов разом.
	if clips_meter >= CLIP_THRESHOLD:
		clips_meter = 0.0
		_add_clip("зрелищное разрушение")


# ====================================================================== СОБЫТИЯ МИРА

func _wall_cells(mats: Dictionary) -> int:
	var total := 0
	for m in mats.keys():
		if int(m) in VoxelMaterials.WALL_MATERIALS:
			total += int(mats[m])
	return total


## События приходят в мелких вокселях (0.125 м). Игровая единица = 16 мелких вокселей
## (кубик ~0.25×0.25×0.5 м), чтобы задания и хайп не сгорали за один удар.
func _units_from_voxels(count: int) -> int:
	if count <= 0:
		return 0
	return maxi(1, int(round(float(count) / 16.0)))


func _sum_mats(mats: Dictionary, ids: Array) -> int:
	var n := 0
	for id in ids:
		n += int(mats.get(id, 0))
	return n


func _on_voxels_destroyed(count: int, tool: String, _world_pos: Vector3, mats: Dictionary) -> void:
	if not active:
		return
	var units := _units_from_voxels(count)
	_last_action_time = elapsed
	if tool != "fire":
		_last_tool = tool
	var mult := 1.0
	if tool == "fire":
		mult = 0.8
	elif tool == "c4":
		mult = 1.4
	elif tool == "thermite" or tool == "jack":
		mult = 1.25
	elif tool == "chainsaw":
		mult = 1.1
	var react_mult := mult * cfg_voxel_hype_mult
	hype = minf(100.0, hype + minf(11.0, float(units) * 0.42) * react_mult)
	bonus_viewers += minf(35.0, float(units) * 0.28) * react_mult
	# Прогресс клипа: обычные удары и взрывы наполняют «копилку клипов» быстрее,
	# чем длительные тиковые инструменты (дрель/пила/лазер/терморез) и огонь.
	var clip_factor := 3.0
	if tool == "c4" or tool == "jack":
		clip_factor = 5.0
	elif tool == "fire":
		clip_factor = 0.2
	elif tool == "chainsaw" or tool == "drill" or tool == "laser" or tool == "thermite":
		clip_factor = 0.6
	_clip_progress(float(units) * clip_factor)
	if not active_donation.is_empty():
		var track := str(active_donation.get("track", ""))
		match track:
			"any":
				_advance_task(units)
			"wall":
				_advance_task(_units_from_voxels(_wall_cells(mats)))
			"hammer":
				if tool == "hammer":
					_advance_task(units)
			"drill":
				if tool == "drill":
					_advance_task(units)
			"glass":
				var glass_n := int(mats.get(VoxelMaterials.Mat.GLASS, 0))
				if glass_n > 0:
					_advance_task(maxi(1, int(round(float(glass_n) / 48.0))))
	if active_donation.is_empty() and tool == "hammer" and not _died:
		pass
	_react_to_destruction(tool, mats, units)


func _react_to_destruction(tool: String, mats: Dictionary, units: int) -> void:
	# Контекстные реплики: чат комментирует то, что реально произошло.
	if tool == "fire":
		if _fire_chat_cd <= 0.0:
			_fire_chat_cd = 2.6
			_event_chat_cd = 0.6
			_context_line(FIRE_LINES)
		return
	if tool == "c4":
		if _c4_chat_cd <= 0.0:
			_c4_chat_cd = 0.7
			_event_chat_cd = 0.5
			_context_line(C4_BOOM_LINES)
		return
	if _event_chat_cd > 0.0:
		return
	var glass := int(mats.get(VoxelMaterials.Mat.GLASS, 0))
	if glass >= 10:
		_event_chat_cd = 1.3
		_context_line(GLASS_LINES)
		return
	var plaster := _sum_mats(mats, [VoxelMaterials.Mat.PLASTER, VoxelMaterials.Mat.WALLPAPER])
	var wood := _sum_mats(mats, [VoxelMaterials.Mat.WOOD, VoxelMaterials.Mat.WOOD_DARK, VoxelMaterials.Mat.DECK, VoxelMaterials.Mat.FENCE])
	var tree := _sum_mats(mats, [VoxelMaterials.Mat.LEAVES, VoxelMaterials.Mat.BARK])
	var hard := _sum_mats(mats, [VoxelMaterials.Mat.CONCRETE, VoxelMaterials.Mat.STONE, VoxelMaterials.Mat.BRICK_DARK])
	var brick := int(mats.get(VoxelMaterials.Mat.BRICK, 0))
	var total := maxi(1, glass + plaster + wood + tree + hard + brick)
	if units >= 34:
		_event_chat_cd = 1.5
		_context_line(BIG_LINES)
	elif tree * 2 >= total and tree > 0:
		_event_chat_cd = 1.4
		_context_line(TREE_LINES)
	elif plaster * 2 >= total and plaster > 0:
		_event_chat_cd = 1.5
		_context_line(PLASTER_LINES)
	elif glass * 3 >= total and glass > 0:
		_event_chat_cd = 1.4
		_context_line(GLASS_LINES)
	elif wood * 2 >= total and wood > 0:
		_event_chat_cd = 1.5
		_context_line(WOOD_LINES)
	elif hard * 2 >= total and hard > 0:
		_event_chat_cd = 1.6
		_context_line(HARD_LINES)
	elif brick * 2 >= total and brick > 0:
		_event_chat_cd = 1.6
		_context_line(BRICK_LINES)
	elif tool == "drill":
		_event_chat_cd = 1.8
		_context_line(DRILL_LINES)
	elif tool == "chainsaw":
		_event_chat_cd = 1.8
		_context_line(CHAINSAW_LINES)
	elif tool == "jack":
		_event_chat_cd = 1.7
		_context_line(JACK_LINES)
	elif tool == "thermite":
		_event_chat_cd = 1.7
		_context_line(THERMITE_LINES)
	elif tool == "hammer":
		_event_chat_cd = 1.7
		_context_line(HAMMER_LINES)


func _on_prop_destroyed(kind: String, _tool: String, _world_pos: Vector3) -> void:
	if not active:
		return
	_last_action_time = elapsed
	hype = minf(100.0, hype + 3.2)
	bonus_viewers += 7.0
	# Клипмейкер: первое разрушение каждого нового типа мебели за эфир сразу становится клипом.
	if cfg_unique_prop_clip and not _seen_prop_kinds.has(kind):
		_seen_prop_kinds[kind] = true
		bonus_viewers += 25.0
		_add_clip("первый разгром: " + kind)
	if not active_donation.is_empty() and str(active_donation.get("track", "")) == "prop":
		_advance_task(1)
	if _event_chat_cd <= 0.0:
		_event_chat_cd = 1.0
		var pool: Array = PROP_LINES.get(kind, ["мебель в кубики!", "красиво разлетелось!"])
		_context_line(pool)


func _on_structure_collapsed(count: int, _world_pos: Vector3) -> void:
	if not active:
		return
	_last_action_time = elapsed
	# count — мелкие воксели; переводим в проектные блоки 0.5 м (64 вокселя).
	var blocks := maxi(1, int(round(float(count) / 64.0)))
	# Инженер усиливает награду за обрушения (collapse_mult), остальные — 1.0.
	hype = minf(100.0, hype + minf(24.0, 4.5 + float(blocks) * 0.32) * cfg_collapse_mult)
	bonus_viewers += minf(150.0, 22.0 + float(blocks) * 0.75) * cfg_collapse_mult
	if count >= 900:
		_add_chat_system("ОБРУШЕНИЕ! РУХНУЛО %d БЛОКОВ" % blocks)
		_context_line(COLLAPSE_LINES)
		_context_line(COLLAPSE_LINES)
		_add_clip("обрушение конструкции")
	elif count >= 150:
		_context_line(SMALL_COLLAPSE_LINES)
		_clip_progress(float(blocks) * 0.6)
	if count >= 900:
		_crowd_react("cheer", -6.0, 2.2)
	elif count >= 150:
		_crowd_react("ooh", -8.0, 2.6)
	if not active_donation.is_empty():
		var track := str(active_donation.get("track", ""))
		if track == "collapse" or track == "overhang":
			_advance_task(1)


func _on_overhang_collapsed(count: int, world_pos: Vector3) -> void:
	if not active:
		return
	hype = minf(100.0, hype + 9.0 * cfg_collapse_mult)
	bonus_viewers += 40.0 * cfg_collapse_mult
	_last_action_time = elapsed
	if _event_chat_cd <= 0.0:
		_event_chat_cd = 1.2
		_context_line(OVERHANG_LINES)
	_clip_progress(30.0)
	if not active_donation.is_empty() and str(active_donation.get("track", "")) == "overhang":
		_advance_task(1)
	_crowd_react("ooh", -7.5, 2.0)
	Events.camera_shake.emit(clampf(0.2 + float(count) / 6000.0, 0.2, 0.5))


func _on_fire_started(_world_pos: Vector3) -> void:
	if not active:
		return
	_last_action_time = elapsed
	hype = minf(100.0, hype + 6.5)
	bonus_viewers += 30.0
	if _fire_chat_cd <= 0.0:
		_fire_chat_cd = 2.4
		_add_chat_system("ПОЖАР! ОГОНЬ РАСПРОСТРАНЯЕТСЯ")
		_context_line(FIRE_LINES)


func _on_c4_placed(_world_pos: Vector3) -> void:
	if not active:
		return
	_last_action_time = elapsed
	hype = minf(100.0, hype + 1.0)
	if _c4_chat_cd <= 0.0:
		_c4_chat_cd = 1.2
		_context_line(C4_PLACE_LINES)


func _on_c4_detonated(count: int) -> void:
	if not active:
		return
	_last_action_time = elapsed
	_c4_chat_cd = 1.8
	_crowd_react("cheer" if count >= 2 else "ooh", -6.5 if count >= 2 else -8.5, 1.8)
	hype = minf(100.0, hype + 8.0 + minf(8.0, float(count) * 1.5))
	bonus_viewers += 50.0 + float(count) * 8.0
	if count >= 2:
		_context_line(C4_COLLAPSE_LINES)
	_context_line(C4_BOOM_LINES)
	if not active_donation.is_empty() and str(active_donation.get("track", "")) == "c4":
		_advance_task(count)


func _on_jetpack_state(active_jet: bool) -> void:
	if not active or not active_jet:
		return
	_last_action_time = elapsed
	hype = minf(100.0, hype + 1.6)
	if _jet_chat_cd <= 0.0:
		_jet_chat_cd = 2.6
		_context_line(JET_LINES)


func _on_player_health(hp: float, max_hp: float) -> void:
	_player_hp = hp
	_player_max_hp = maxf(1.0, max_hp)


func _on_player_hurt(amount: float) -> void:
	if not active or _died:
		return
	if _hurt_chat_cd > 0.0:
		return
	if _player_hp <= _player_max_hp * 0.36 and _player_hp > 0.0:
		_hurt_chat_cd = 2.6
		_context_line(LOW_HP_LINES)
	elif amount >= 22.0:
		_hurt_chat_cd = 2.0
		_context_line(HURT_LINES)


func _on_player_died(_kind: String) -> void:
	if _died:
		return
	notify_player_died(_kind)


## Реакция чата на этапы рейса VIBE-747: разбег, взлёт, круиз, падение, крушение.
func _on_plane_state_changed(state: String) -> void:
	if not active or _died:
		return
	match state:
		"closing":
			_add_chat_system("ПОСАДКА ЗАВЕРШЕНА · ДВЕРЬ ЗАКРЫВАЕТСЯ")
		"roll":
			_add_chat_system("РЕЙС VIBE-747 ВЫРУЛИВАЕТ НА РАЗБЕГ!")
			_context_line(["погнали!", "пристегните ремни!", "щас взлетим!", "пилот, газуй!"])
			hype = minf(100.0, hype + 6.0)
			bonus_viewers += 55.0
		"climb":
			_add_chat_system("ОТРЫВ ОТ ЗЕМЛИ! МЫ ВЗЛЕТАЕМ!")
			_context_line(["взлетели!!!", "ура, отпуск!", "высоты набираем!", "вид сверху — топ!"])
			hype = minf(100.0, hype + 10.0)
			bonus_viewers += 90.0
			_clip_progress(18.0)
			_crowd_react("cheer", -6.0, 2.0)
		"cruise":
			_add_chat_system("КРУИЗ НА ВЫСОТЕ 115 М · РЕМНИ МОЖНО РАССТЕГНУТЬ")
			_context_line(["можно ломать?", "а выход где?", "стюардесса, ещё донат!", "вид из окна — огонь!"])
			hype = minf(100.0, hype + 6.0)
			bonus_viewers += 60.0
		"falling":
			_add_chat_system("КРИТИЧЕСКИЕ ПОВРЕЖДЕНИЯ! САМОЛЁТ ПАДАЕТ!")
			_context_line(["МЫ ПАДАЕМ!!!", "ааааа!", "земля близко!", "это был последний рейс?"])
			hype = minf(100.0, hype + 18.0)
			bonus_viewers += 140.0
			_add_clip("падение самолёта")
			_crowd_react("ooh", -6.0, 2.0)
		"crashed":
			_add_chat_system("КРУШЕНИЕ! ОБЛОМКИ ЛАЙНЕРА НА ЗЕМЛЕ!")
			_context_line(COLLAPSE_LINES)
			hype = minf(100.0, hype + 20.0)
			bonus_viewers += 180.0
			_add_clip("крушение лайнера")
			Sfx.play_crowd_reaction("cheer", -5.0)


## Реакция чата на разгерметизацию: пробоина в двери или обшивке.
func _on_decompression_started(_pos: Vector3) -> void:
	if not active or _died:
		return
	_add_chat_system("РАЗГЕРМЕТИЗАЦИЯ! ВОЗДУХ УХОДИТ ИЗ САЛОНА!")
	_context_line(["маски, маски!", "уши заложило!", "его туда засасывает!", "скорее заделай дыру!"])
	hype = minf(100.0, hype + 12.0)
	bonus_viewers += 80.0
	_clip_progress(20.0)


func _on_boost_triggered(kind: String) -> void:
	if not active:
		return
	_last_action_time = elapsed
	hype = minf(100.0, hype + 1.2)
	if _boost_chat_cd <= 0.0:
		_boost_chat_cd = 2.8
		var pool: Array = BOOST_LINES.get(kind, BOOST_LINES["speed"])
		_context_line(pool)
	if not active_donation.is_empty():
		var track := str(active_donation.get("track", ""))
		if track == "boost" or (track == "trampoline" and kind == "trampoline"):
			_advance_task(1)


# ====================================================================== ЧАТ

func _random_fan() -> String:
	return FAN_NICKS[_rng.randi() % FAN_NICKS.size()]


func _random_nick_color() -> Color:
	return NICK_COLORS[_rng.randi() % NICK_COLORS.size()]


func _random_line(lines: Array) -> String:
	return str(lines[_rng.randi() % lines.size()])


func _context_line(lines: Array) -> void:
	if lines.is_empty():
		return
	var pool := lines
	# Если в эфире ГРОМ (id "tokha") — часть реплик чата обыгрывает его образ шоумена.
	if streamer_id == "tokha" and _rng.randf() < 0.42:
		pool = TOKHA_LINES
	var line := str(pool[_rng.randi() % pool.size()])
	for attempt in 4:
		if not _recent_has_text(line):
			break
		line = str(pool[_rng.randi() % pool.size()])
	add_chat_line(_random_fan(), line, _random_nick_color())


func _ambient_line() -> void:
	# Тихий чат: реплика зависит от текущей ситуации, а не просто случайная.
	if _player_hp <= _player_max_hp * 0.36 and _player_hp > 0.0:
		_context_line(["полечился бы, а то вырубится", "держитесь, у него мало HP!"])
		return
	if not active_donation.is_empty():
		var tl := float(active_donation.get("time_left", 10.0))
		if tl < 4.5:
			_context_line(["успей, время!", "таймер тикает!", "давай-давай, осталось чуть-чуть!"])
			return
		_context_line(["задание ждёт выполнения!", "чат болеет за тебя!", "погнали, успей до таймера!"])
		return
	if elapsed - _last_action_time > 11.0:
		_context_line(["ну что, ломать сегодня будем?", "он там уснул?", "стрим идёт, а дом пока стоит", "кувалда скучает!"])
	elif _last_tool == "drill":
		_context_line(["дрель ещё жужжит?", "насверлил уже дырок!", "аккуратнее с проводкой!"])
	elif _last_tool == "hammer":
		_context_line(["давай ещё разок кувалдой!", "кувалда — лучший аргумент", "ещё удар по стене!"])
	elif _last_tool == "c4":
		_context_line(["заряды ещё остались?", "ПКМ — и всё взлетит!", "куда он клеит следующий заряд?"])
	else:
		_context_line(["жду зрелища!", "стрим только разогревается", "чат на связи"])


func _recent_has_text(text: String) -> bool:
	for i in range(maxi(0, chat_messages.size() - 4), chat_messages.size()):
		if str((chat_messages[i] as Dictionary).get("text", "")) == text:
			return true
	return false


func _add_chat(nick: String, text: String, color: Color) -> void:
	if _jam_time > 0.0:
		return
	_chat_serial += 1
	chat_messages.append({"id": _chat_serial, "nick": nick, "text": text, "color": color, "system": false})
	if chat_messages.size() > 18:
		chat_messages.pop_front()
	chat_updated.emit()


func add_chat_line(nick: String, text: String, color: Color) -> void:
	_add_chat(nick, text, color)


func _add_chat_donor(donor: String, text: String) -> void:
	if _jam_time > 0.0:
		return
	_chat_serial += 1
	chat_messages.append({"id": _chat_serial, "nick": donor, "text": text, "color": Color("#ffd447"), "system": true, "donor": true})
	if chat_messages.size() > 18:
		chat_messages.pop_front()
	chat_updated.emit()


func _add_chat_system(text: String) -> void:
	if _jam_time > 0.0:
		return
	_chat_serial += 1
	chat_messages.append({"id": _chat_serial, "nick": "", "text": text, "color": Color("#ffd447"), "system": true})
	if chat_messages.size() > 18:
		chat_messages.pop_front()
	chat_updated.emit()


## Разметка чата для HUD: ник — своим цветом, но посветлее (лучше читается на тёмной панели),
## текст сообщения — почти белый, системные строки и донаты — ярким золотым.
## Показываются последние 9 сообщений: шрифт в чате крупный (16 px), и старые строки просто не влезают.
const CHAT_TEXT_COLOR := "#e9efff"
const CHAT_SYSTEM_COLOR := "#ffe27a"

func get_chat_bbcode() -> String:
	var out := ""
	var start := maxi(0, chat_messages.size() - 9)
	for i in range(start, chat_messages.size()):
		var m: Dictionary = chat_messages[i]
		var col: Color = m.get("color", Color.WHITE)
		var text := str(m.get("text", "")).replace("[", "(").replace("]", ")")
		var nick := str(m.get("nick", ""))
		if bool(m.get("donor", false)):
			out += "[color=#%s]» %s[/color]  [color=%s]%s[/color]\n" % [col.lightened(0.35).to_html(false), nick, CHAT_SYSTEM_COLOR, text]
		elif bool(m.get("system", false)):
			out += "[color=#%s]» %s[/color]\n" % [col.lightened(0.2).to_html(false), text]
		else:
			out += "[color=#%s]%s:[/color]  [color=%s]%s[/color]\n" % [col.lightened(0.2).to_html(false), nick, CHAT_TEXT_COLOR, text]
	return out


# ====================================================================== ФОРМАТ

func format_money(v: int) -> String:
	return format_thousands(v)


func format_thousands(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3, 3) + out
		s = s.substr(0, s.length() - 3)
	out = s + out
	return ("-" if v < 0 else "") + out


func format_time(seconds: float) -> String:
	var t := int(maxf(0.0, seconds))
	return "%02d:%02d" % [t / 60, t % 60]
