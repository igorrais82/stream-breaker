extends Node
## Stream Breaker — точка входа: состояния (меню / игра / пауза / реклама / итоги),
## загрузка карт, камера меню и весь UI-каркас.

enum State { MENU, PLAYING, PAUSED, AD, END, DEAD, PROLOGUE, TUTORIAL }

## Слайды пролога: живые воксельные диорамы (PrologueStage) + тексты истории.
const PROLOGUE_SLIDES := [
	{"tag": "ГЛАВА 1 · VIBESTREAM", "title": "ОБЫЧНЫЙ ПАРЕНЬ",
	 "text": "Знакомьтесь: обычный парень. Он стримит на VibeStream — платформе для стримеров — прямо из съёмной однушки. Никаких спонсоров, только старый ноутбук и надежда."},
	{"tag": "ГЛАВА 2 · ДВА ЗРИТЕЛЯ", "title": "КОНЦЫ С КОНЦАМИ",
	 "text": "Онлайн — два зрителя. Один из них — мама. Со стримов не наскрести даже на лапшу: в кошельке пара монет, а выплата за месяц — ноль. Но он продолжает выходить в эфир."},
	{"tag": "ГЛАВА 3 · СЛУЧАЙНОСТЬ", "title": "ВМЯТИНА В СТЕНЕ",
	 "text": "Однажды на стриме он случайно задел стену... и оставил в ней вмятину. Веб-камера всё записала: штукатурка, пыль, красная лампочка REC."},
	{"tag": "ГЛАВА 4 · ВИРУСНЫЙ КЛИП", "title": "НАРЕЗКИ РАЗЛЕТЕЛИСЬ",
	 "text": "Момент тут же нарезали на клипы. Нарезки разлетелись по сети, а онлайн вырос в несколько раз! Сердечки, лайки и просмотры посыпались со всех сторон."},
	{"tag": "ГЛАВА 5 · РОСТ", "title": "ОНЛАЙН ×8",
	 "text": "Чат взорвался, донаты посыпались один за другим, график онлайна рванул вверх. Впервые за долгое время он поверил в себя."},
	{"tag": "ГЛАВА 6 · РЕШЕНИЕ", "title": "КАНАЛ = РАЗРУШЕНИЕ",
	 "text": "Стример решает: отныне весь его канал посвящён разрушению. VibeStream ещё такого не видел — пора ломать стены по-настоящему!"},
	{"tag": "ГЛАВА 7 · ПОМОЩНИК", "title": "ЗНАКОМЬСЯ: К.У.Б.",
	 "text": "Перед первым большим стримом — тренировка в маленьком домике из трёх комнат. К.У.Б. — Кибернетический Учебный Бот — покажет, как орудовать кувалдой и дрелью."},
	{"tag": "ГЛАВА 8 · ВПЕРЁД", "title": "ПОРА В ЭФИР",
	 "text": "Домик К.У.Б. ждёт за дверью, а впереди — большие дома, магазин инструментов, новые стримеры и тысячи зрителей. Начнём обучение!"},
]

const ShopIconButtonScript = preload("res://scripts/shop_icon_button.gd")
const ShopPreviewScript = preload("res://scripts/shop_preview.gd")
const GradientButtonScript = preload("res://scripts/gradient_button.gd")
const GearButtonScript = preload("res://scripts/gear_button.gd")
const MenuDemoScript = preload("res://scripts/menu_demo.gd")
const LOGO_PATH := "res://assets/logos/logo_v1.png"

## Пиктограммы для шапки хаба: пачка денег (баланс) и столбики-зрители (пик онлайна).
class StatIcon extends Control:
	var kind := "money"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(42, 42)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		if kind == "money":
			# Пачка денег: стопка зелёных купюр с перевязкой.
			draw_rect(Rect2(4, 15, 34, 21), Color(0.07, 0.3, 0.16), true)
			draw_rect(Rect2(4, 11, 34, 19), Color(0.14, 0.56, 0.29), true)
			draw_rect(Rect2(4, 7, 34, 19), Color(0.24, 0.82, 0.45), true)
			draw_rect(Rect2(4, 7, 34, 3), Color(0.58, 0.97, 0.7), true)
			draw_rect(Rect2(4, 22, 34, 3), Color(0.09, 0.4, 0.2), true)
			draw_rect(Rect2(17, 7, 8, 19), Color(0.97, 0.92, 0.58), true)
			draw_rect(Rect2(19, 11, 4, 4), Color(0.24, 0.82, 0.45), true)
			draw_rect(Rect2(19, 18, 4, 4), Color(0.24, 0.82, 0.45), true)
			draw_rect(Rect2(9, 12, 4, 4), Color(0.2, 0.7, 0.38), true)
			draw_rect(Rect2(29, 12, 4, 4), Color(0.2, 0.7, 0.38), true)
		else:
			# Пик онлайна: красные столбики-зрители с «глазом» на пике.
			draw_rect(Rect2(5, 18, 6, 12), Color(0.72, 0.16, 0.18), true)
			draw_rect(Rect2(11, 14, 6, 16), Color(0.86, 0.22, 0.24), true)
			draw_rect(Rect2(17, 16, 6, 14), Color(0.86, 0.22, 0.24), true)
			draw_rect(Rect2(23, 9, 6, 21), Color(1.0, 0.32, 0.34), true)
			draw_rect(Rect2(29, 14, 6, 16), Color(0.86, 0.22, 0.24), true)
			draw_rect(Rect2(24, 13, 4, 4), Color(1.0, 0.92, 0.92), true)
			draw_rect(Rect2(16, 5, 20, 3), Color(1.0, 0.5, 0.5), true)


var state: int = State.MENU
var selected_map := "house2"
var profile: ProfileData
const ContractRun = preload("res://scripts/contract_run.gd")

var _autotest_mode := ""
var _autotest_lock_real_input := false
var _banked_amount := 0
var _contract_run: ContractRun
var _stream_finalized := false
var _contract_map_id := ""
var _last_contract_result: Dictionary = {}
var _round_active := false
var _ads_this_stream := 0
var _round_mode := "contract"
var _sandbox_mode := false
# --- Песочница (SandBox): интерфейс, запись/просмотр моментов, уничтоженная мебель
const SANDBOX_MOMENT_DIR := "user://sandbox_moments"
var sandbox_ui: SandboxUi
var _pause_end_button: Button
var _pause_back_button: Button
var _sandbox_props_gone: Array = []
var _moment_view := false
var _moment_live: Dictionary = {}
var _last_moment_base := ""
var _daily_mode := false
var _daily_active := false
var _daily_title := ""
var upgrades_root: Control
var _upgrades_box: GridContainer
var _upgrades_money_label: Label
var _upgrade_cards: Dictionary = {}
var _leaderboard_root: Control
var _leaderboard_list: VBoxContainer
var _leaderboard_note: Label
var _leaderboard_tab := "records"
var _leaderboard_tabs: Dictionary = {}
# --- Сюжетные сцены, особые условия и достижения
var _story_overlay: StoryOverlay
var _pad_rich_hints: Array = []
var _story_after: Callable = Callable()
var _save_error := false
var _special_value := 0.0
var _save_error_label: Label
# --- Расширенные настройки: вкладки, переназначение клавиш, доступность, язык
var _settings_tab := "graphics"
var _settings_tab_buttons: Dictionary = {}
var _settings_tab_panels: Dictionary = {}
var _bind_buttons: Dictionary = {}
var _capture_action := ""
var _capture_refresh_cb: Callable = Callable()
var _cb_layer: CanvasLayer
var _cb_rect: ColorRect
var _cb_mat: ShaderMaterial
var _window_mode_buttons: Array = []
var _res_option: OptionButton
var _vsync_check: CheckButton
var _shake_check: CheckButton
var _bob_check: CheckButton
var _xl_style_buttons: Array = []
var _xl_color_buttons: Array = []
var _xl_preview: Control
var _cb_buttons: Array = []
var _lang_buttons: Array = []
var _mute_check: CheckButton
var _gamepad_slider_key := "gamepad_sensitivity"
var _settings_note_label: Label
var _help_controls_label: Label
var _last_master_setting := -1.0
# --- Диагностика, отчёт о системе и предупреждение о низком FPS
var _prev_crash_info := ""
var _crash_notice_label: Label
var _report_button: Button
var _report_label: Label
var _low_fps_time := 0.0
var _hub_upgrades_button: Button
var _hub_records_button: Button
var _hub_sandbox_button: Button
var _hub_daily_button: Button
var _pending_daily := false
var _menu_streamer: MenuStreamer
var _pro_stage: PrologueStage

# --- Главный экран (выбор режима) и живая 3D-витрина с ботом
const DEMO_MAPS := ["house2", "house3", "manor", "office", "warehouse", "factory", "tower", "boeing"]
const DEMO_INTERVAL := 10.0
var start_root: Control
var _start_story_btn
var _start_sandbox_btn
var _start_settings_btn
var _hub_sandbox_settings_btn: Button
var _hub_chips_row: HBoxContainer
var _menu_demo
var _landing_timer := 0.0
var _landing_map := "house2"
var _landing_map_label: Label
var _landing_status_label: Label
var _landing_count_label: Label
var _landing_bar: GameHud.HudBar
var _landing_kicker: Label
var _hub_mode := "story"            # landing / story / sandbox
var _sandbox_map := "house2"
var _world_is_demo := false
var _hub_back_button: Button
var _hub_stats_box: HBoxContainer
var _hub_streamer_card: PanelContainer

# --- Пролог
var prologue_root: Control
var _pro_caption: PanelContainer
var _pro_tag: Label
var _pro_title_l: Label
var _pro_text: Label
var _pro_counter: Label
var _pro_dots: Array = []
var _pro_next_btn: Button
var _pro_prev_btn: Button
var _pro_slide := 0

# --- Хаб-меню
var _hub_money_label: Label
var _hub_peak_label: Label
var _hub_map_panel: PanelContainer
var _hub_map_title: Label
var _hub_map_desc: Label
var _hub_map_hint: Label
var _hub_orders_button: Button
var _orders_hint: Label
var _orders_title: Label
var _orders_sub: Label
var _orders_daily_btn: Button
var _hub_streamer_name: Label
var _hub_streamer_sub: Label
var _hub_streamer_traits: Label
var _hub_streamer_desc: Label
var _hub_loadout_label: Label
var _hub_stream_button: Button
var _hub_shop_button: Button
var _hub_help_button: Button
var _hub_reset_button: Button
var reset_root: Control
var _reset_yes_button: Button
var _reset_cancel_button: Button
var map_select_root: Control
var shop_root: Control
var _shop_tab := "tools"
var _shop_sel_tool := "hammer"
var _shop_sel_streamer := "hero"
var _shop_preview_key := ""
var _shop_tab_tools_btn: Button
var _shop_tab_streamers_btn: Button
var _shop_tools_page: VBoxContainer
var _shop_streamers_page: VBoxContainer
var _shop_tools_box: GridContainer
var _shop_streamers_box: GridContainer
var _shop_money_label: Label
var _shop_peak_label: Label
var _shop_slots_label: Label
var _shop_preview
var _shop_name_label: Label
var _shop_tag_label: Label
var _shop_status_label: Label
var _shop_desc_label: Label
var _shop_perk_label: Label
var _shop_btn_buy: Button
var _shop_btn_upgrade: Button
var _shop_btn_inventory: Button
var _shop_btn_streamer: Button
# Вкладка «СКИНЫ»: карточки скинов выбранного инструмента, поле секретного кода, кнопка действия.
var _shop_tab_skins_btn: Button
var _shop_skins_page: VBoxContainer
var _shop_skin_tool_label: Label
var _shop_skin_cards: Array = []
var _shop_skin_card_nodes: Array = []
var _shop_code_edit: LineEdit
var _shop_code_btn: Button
var _shop_skin_prev_btn: Button
var _shop_skin_next_btn: Button
var _skin_focus_ready := false
var _shop_keys_root: Control
var _shop_key_display: Label
var _shop_key_buttons: Array = []
var _shop_code_buffer := ""
var _shop_skin_msg: Label
var _shop_btn_skin_main: Button
var _shop_sel_skin := ""
var _skin_msg_text := ""
var _skin_msg_color := UITheme.YELLOW
var _ad_skin_pending := ""
var _ad_reward_label: Label
var _hub_cam_pos := Vector3.ZERO
var _hub_look := Vector3.ZERO

# --- Обучение
var tutorial_hud: TutorialHud
var _tut_step := 0
var _tut_hammer := 0
var _tut_drill := 0
var _tut_table_done := false
const TUT_HAMMER_TARGET := 170
const TUT_DRILL_TARGET := 40
const TUT_STEPS := 5
var world_holder: Node3D
var world: GameWorld
var player: PlayerController
var stream: StreamManager
var menu_cam: Camera3D

var ui_layer: CanvasLayer
var ui_root: Control
var hud: GameHud
# Оверлей самолёта VIBE-747: статус рейса и эффект разгерметизации.
var _plane_overlay_root: Control
var _showcase_active := false
var _plane_panel: PanelContainer
var _plane_status_label: Label
var _decomp_label: Label
var _decomp_rect: ColorRect
var _decomp_mat: ShaderMaterial
var menu_root: Control
var help_root: Control
var pause_root: Control
var end_root: Control
var ad_root: Control
var dead_root: Control
var _death_dim: ColorRect
var _death_title: Label
var _death_title_holder: Control
var _death_sub: Label
var _death_stats: Label
var _death_btns: HBoxContainer
var _death_buttons: Array[Button] = []
var _death_t := 0.0
var _death_active := false
var _menu_cards: Dictionary = {}
var _start_button: Button
var _menu_title_hint: Label

var _pause_info: Label
var _end_title: Label
var _end_stars: Label
var _end_info: Label
var _end_continue: Button
var _end_restart_btn: Button

# --- Контракт в хабе, брифинг, настройки, финал истории
var _hub_contract_label: Label
var _hub_briefing_button: Button
var _hub_settings_button: Button
var briefing_root: Control
var _briefing_title: Label
var _briefing_body: Label
var _briefing_goals: Label
var _briefing_pay: Label
var _briefing_start_btn: Button
var settings_root: Control
var _settings_open_from_pause := false
var _settings_labels: Dictionary = {}
var _settings_sliders: Dictionary = {}
# Пресеты графики в окне настроек: кнопки-переключатели, описание, живой счётчик FPS.
var _settings_gfx_buttons: Array = []
var _settings_gfx_desc: Label
var _settings_gfx_fps: Label
var _settings_gfx_note: Label
var _fps_smooth := 0.0
var finale_root: Control
var _finale_title: Label
var _finale_text: Label

var _ad_bar: GameHud.HudBar
var _ad_time_label: Label
var _ad_time_left := 0.0
var _ad_total := 3.5

var _menu_time := 0.0
var _cam_pos := Vector3(10, 8, 14)
var _cam_look := Vector3.ZERO
var _cam_snap := true
var _victory_shown := false
var _load_ms_last := 0
var _loading_root: Control
var _loading_map_label: Label
var _loading_tip_label: Label
var _sys_toast: Label
var _sys_toast_t := 0.0
var _mute_restore_master := 0.8
const LOADING_TIPS := [
	"СОВЕТ: M — ОБЩИЙ MUTE ЗВУКА (ШИНА MASTER), ПОВТОРНОЕ НАЖАТИЕ ВОЗВРАЩАЕТ ЗВУК.",
	"СОВЕТ: КУВАЛДА ВЫБИВАЕТ КИРПИЧ ЛЕГЧЕ, ЧЕМ БЕТОН, А СТЕКЛО — ВДРЕБЕЗГИ.",
	"СОВЕТ: R — РЕКЛАМА +$150 (НЕ БОЛЕЕ 3 РАЗ ЗА СТРИМ), ESC — ПАУЗА, CTRL/C — ПРИСЕД.",
	"СОВЕТ: ПОДПИЛИ ОПОРУ — ПЕРЕВЕСНАЯ КОНСТРУКЦИЯ РУХНЕТ И РАССЫПЛЕТСЯ.",
	"СОВЕТ: ДЖЕТПАК: ЗАЖМИ SPACE — ВЗЛЁТ, ОТПУСТИ — ПЛАВНЫЙ СПУСК. В РУКАХ НИЧЕГО НЕТ.",
	"СОВЕТ: C-4 СТАЛА АККУРАТНОЙ: ЗАРЯД ВЫБИВАЕТ ЛОКАЛЬНУЮ ВМЯТИНУ И ПОДЖИГАЕТ ГОРЮЧЕЕ.",
	"СОВЕТ: ЧЕМ ВЫШЕ ПИКОВЫЙ ОНЛАЙН — ТЕМ БОЛЬШЕ ИНСТРУМЕНТОВ И СТРИМЕРОВ В МАГАЗИНЕ.",
	"СОВЕТ: НОВЫЕ ИНСТРУМЕНТЫ: МОЛОТОК, ПИСТОЛЕТ, РПГ И ЛАЗЕР — КОПИ НА НИХ В МАГАЗИНЕ.",
	"СОВЕТ: МЕБЕЛЬ РАССЫПАЕТСЯ НА МАЛЕНЬКИЕ КУБИКИ — БЕЙ КУВАЛДОЙ ИЛИ МОЛОТКОМ.",
	"СОВЕТ: НОВЫЕ ЗАКАЗЫ ОТКРЫВАЮТСЯ ПО РОСТУ ПИКА ОНЛАЙНА (ХРУЩЁВКА — 300, ОТЕЛЬ — 700, ОФИС — 1 200, СКЛАД — 1 800) ИЛИ ЗА ЗАКРЫТЫЙ ПРЕДЫДУЩИЙ КОНТРАКТ.",
	"СОВЕТ: В ХРУЩЁВКЕ И ОТЕЛЕ ЕСТЬ ЛИФТЫ: СТАРЫЙ ТЕСНЫЙ В ХРУЩЁВКЕ И БОЛЬШОЙ РОСКОШНЫЙ В ОТЕЛЕ.",
	"СОВЕТ: Z / X — ГОЛОС В ОПРОСЕ ЧАТА. ПОБЕДИВШИЙ ВАРИАНТ ДАЁТ ДЕНЬГИ К ВЫПЛАТЕ, ЗРИТЕЛЕЙ ИЛИ КЛИП.",
	"СОВЕТ: «ПРОКАЧКА КАНАЛА» В ХАБЕ — ЭТО ПОСТОЯННЫЕ БОНУСЫ К ДОНАТАМ, СТАРТОВЫМ ЗРИТЕЛЯМ, КЛИПАМ, РЕКЛАМЕ И СТРАХОВКА.",
]


func _ready() -> void:
	add_to_group("sb_main")
	# Журнал сессий: если остался .lock от прошлого запуска — та сессия завершилась аварийно.
	_prev_crash_info = Diagnostics.begin_session()
	if not RenderingServer.frame_post_draw.is_connected(_on_frame_post_draw):
		RenderingServer.frame_post_draw.connect(_on_frame_post_draw)
	process_mode = Node.PROCESS_MODE_ALWAYS
	DisplayServer.window_set_title("Stream Breaker — воксельный стрим-разрушитель")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Действия InputMap создаём до сборки UI: подсказки HUD сразу берут текущие клавиши.
	InputSetup.apply_bindings({})

	stream = StreamManager.new()
	stream.name = "StreamManager"
	add_child(stream)

	menu_cam = Camera3D.new()
	menu_cam.name = "MenuCamera"
	menu_cam.fov = 58.0
	menu_cam.near = 0.05
	menu_cam.far = 400.0
	add_child(menu_cam)

	# Язык интерфейса нужен до сборки UI: подписи переводятся в момент создания (Loc.t).
	_autotest_mode = OS.get_environment("SB_AUTOTEST")
	var boot_lang := "ru"
	var boot_bindings: Dictionary = {}
	if _autotest_mode == "":
		var peek := ProfileData.new()
		if peek.load_from_disk():
			boot_lang = str(peek.settings.get("language", "ru"))
			boot_bindings = peek.get_bindings()
	elif OS.get_environment("SB_LANG") == "en":
		# Отладочный запуск автотестов с английским интерфейсом: SB_LANG=en.
		boot_lang = "en"
	Loc.apply(boot_lang)
	# Действия InputMap — из сохранённых биндов (или дефолтов) до сборки UI.
	InputSetup.apply_bindings(boot_bindings)

	_build_ui()
	if not Pad.device_changed.is_connected(_on_pad_device_changed):
		Pad.device_changed.connect(_on_pad_device_changed)
	if not Pad.family_changed.is_connected(_on_pad_family_changed):
		Pad.family_changed.connect(_on_pad_family_changed)
	Events.player_died.connect(_on_player_died)
	Events.voxels_destroyed.connect(_on_any_voxels_destroyed)
	Events.prop_destroyed.connect(_on_any_prop_destroyed)
	Events.plane_state_changed.connect(_on_plane_state_changed)
	Events.decompression_started.connect(_on_decompression_started)
	Events.structure_collapsed.connect(_on_any_structure_collapsed)
	Events.fire_started.connect(_on_any_fire_started)
	Events.jammer_activated.connect(_on_jammer_activated)

	_autotest_mode = OS.get_environment("SB_AUTOTEST")
	profile = ProfileData.new()
	if _autotest_mode != "":
		_setup_autotest_profile(_autotest_mode)
	else:
		var had_save := FileAccess.file_exists(ProfileData.SAVE_PATH)
		var loaded_ok := profile.load_from_disk()
		if had_save and not loaded_ok:
			_save_error = true
		if not had_save:
			# Первый запуск: пресет графики подбирается автоматически под железо.
			var auto_lvl := _pick_auto_graphics()
			profile.settings["graphics"] = auto_lvl
			profile.save_to_disk()
			Diagnostics.log_event("AUTO_GRAPHICS adapter='%s' preset=%d" % [str(RenderingServer.get_video_adapter_name()), auto_lvl])
	InputSetup.apply_bindings(profile.get_bindings())
	if _autotest_mode != "" and OS.get_environment("SB_LANG") == "en":
		profile.settings["language"] = "en"
	Loc.apply(str(profile.settings.get("language", "ru")), self)
	selected_map = profile.selected_map
	_apply_settings()
	_refresh_bind_hints()
	if _save_error_label != null:
		_save_error_label.visible = _save_error
	if _crash_notice_label != null:
		_crash_notice_label.visible = _prev_crash_info != ""
		if _prev_crash_info != "":
			_crash_notice_label.text = Loc.t("ПРЕДЫДУЩИЙ ЗАПУСК ЗАВЕРШИЛСЯ АВАРИЙНО (%s). ОТЧЁТ О СИСТЕМЕ — В НАСТРОЙКАХ.") % _prev_crash_info
	Diagnostics.log_event("BOOT v%s lang=%s gfx=%d window_mode=%d resolution=%s vsync=%s save_error=%s prev_crash=%s" % [
		Diagnostics.APP_VERSION, str(profile.settings.get("language", "ru")), int(profile.settings.get("graphics", 1)),
		int(profile.settings.get("window_mode", 0)), str(profile.settings.get("resolution", "1280x720")),
		str(profile.settings.get("vsync", true)), str(_save_error), str(_prev_crash_info != "")])

	# На обычном запуске первым показываем главный экран выбора режима (Сюжет / Песочница);
	# автотесты стартуют сразу с хаба (или с пролога/обучения в соответствующих режимах).
	if _autotest_mode == "":
		_show_landing()
		call_deferred("_check_daily_login")
	else:
		_load_world(profile.selected_map)
		var story_flow := _autotest_mode == "story" or _autotest_mode == "prologue" or _autotest_mode == "tutorial" or _autotest_mode == "tutorial2"
		if story_flow and not profile.prologue_seen:
			_show_prologue()
		elif story_flow and not profile.tutorial_done:
			_start_tutorial()
		else:
			_show_menu()

	if _autotest_mode != "":
		call_deferred("_run_autotest", _autotest_mode)


func _setup_autotest_profile(mode: String) -> void:
	# Сюжетные тесты стартуют с «чистого» профиля, остальные — с готовым тестовым.
	if mode == "story" or mode == "prologue":
		profile = ProfileData.fresh_story()
	elif mode == "tutorial" or mode == "tutorial2":
		profile = ProfileData.story_start_profile_only_prologue_seen()
	elif mode == "shop" or mode == "hub" or mode == "tokha" or mode == "tools" or mode == "balance" or mode == "orders":
		profile = ProfileData.test_profile()
		profile.money = 1000
		profile.peak_online = 500
		profile.owned_tools = ["hammer", "drill"]
		profile.loadout = ["hammer", "drill"]
		profile.owned_streamers = ["hero"]
		profile.selected_streamer = "hero"
		profile.selected_map = "house2"
		profile.prologue_seen = true
		profile.tutorial_done = true
	elif mode == "stage1":
		profile = ProfileData.test_profile()
		profile.money = 1000
		profile.briefing_seen = false
		profile.upgrade_levels = {"clip_editor": 1, "insurance": 1, "ad_boost": 1, "donation_boost": 1, "promotion": 1}
	else:
		profile = ProfileData.test_profile()


func _save_profile() -> void:
	if _autotest_mode == "" and profile != null:
		profile.save_to_disk()


func _bank_stream_earnings() -> void:
	# Сырые донаты больше не попадают в кошелёк напрямую: выплата начисляется только
	# при финализации контракта (_finalize_stream). Здесь лишь фиксируем пик онлайна.
	if _sandbox_mode or stream == null or profile == null:
		return
	profile.record_peak(int(round(stream.peak_viewers)))
	_save_profile()


## Проверяет условия получения скинов (заказы, достижения, сюжет, 0% карты, пик онлайна, время)
## и выдаёт новые. announce — показать всплывающее сообщение о новом скине.
func _grant_skin_unlocks(announce: bool) -> Array:
	if profile == null:
		return []
	var gained: Array = profile.check_skin_unlocks()
	if gained.is_empty():
		return []
	if announce and _autotest_mode == "":
		var nm := ""
		for g in gained:
			var gs: Dictionary = ToolSkins.skin(str(g))
			nm += ("  " if nm != "" else "") + "«%s» (%s)" % [str(gs.get("name", "")), str(ToolSkins.rarity(int(gs.get("rarity", 0)))["name"])]
		_show_system_toast("НОВЫЙ СКИН: " + nm, UITheme.CYAN)
	for g2 in gained:
		Diagnostics.log_event("SKIN_UNLOCK id=%s" % str(g2))
	if shop_root != null and shop_root.visible:
		_refresh_shop()
	return gained


## Ежедневный вход (один раз в день, при обычном запуске): случайный обычный скин или $150, если все собраны.
func _check_daily_login() -> void:
	if profile == null:
		return
	var res: Dictionary = profile.claim_daily_login()
	if res.is_empty():
		return
	if str(res.get("type", "")) == "skin":
		var sd: Dictionary = ToolSkins.skin(str(res["skin"]))
		_show_system_toast("ЕЖЕДНЕВНЫЙ ВХОД: СКИН «%s» ДЛЯ «%s»" % [str(sd.get("name", "")), ProfileData.tool_name(str(sd.get("tool", "")))], UITheme.CYAN)
		Diagnostics.log_event("DAILY_LOGIN skin=%s" % str(res["skin"]))
	else:
		_show_system_toast("ЕЖЕДНЕВНЫЙ ВХОД: +$%d" % int(res.get("amount", 150)), UITheme.YELLOW)
		Diagnostics.log_event("DAILY_LOGIN money=%d" % int(res.get("amount", 150)))
	_grant_skin_unlocks(false)
	_save_profile()
	_refresh_hub()


func _current_progress_pct() -> float:
	if world == null or world.target_voxel() == null:
		return 0.0
	return clampf(world.target_voxel().get_progress() * 100.0, 0.0, 100.0)


## Финализирует контракт ровно один раз за стрим: считает звёзды, начисляет выплату,
## записывает результат и сохраняет профиль. reason: destroyed / ended / death / aborted.
func _finalize_stream(reason: String) -> Dictionary:
	if _stream_finalized or stream == null or profile == null or _contract_run == null or not _contract_run.started or world == null:
		return _last_contract_result
	_stream_finalized = true
	var prog := _current_progress_pct()
	var peak := int(round(stream.peak_viewers))
	var res: Dictionary
	var clip_editor_mult := profile.clip_editor_mult()
	if reason == "aborted" or _sandbox_mode:
		res = _contract_run.finalize_aborted(prog, peak, stream.completed_tasks, stream.elapsed)
		res["aborted"] = reason == "aborted"
		res["sandbox"] = _sandbox_mode
		res["fail_reason"] = "aborted" if reason == "aborted" else "sandbox"
		res["clip_base"] = 0
		res["clip_editor_mult"] = clip_editor_mult
		res["ad_bonus"] = 0
		res["vote_bonus"] = 0
		res["contract_payout"] = 0
		res["insurance_payout"] = 0
		res["total_payout"] = 0
		res["special_bonus"] = 0
		res["special_done"] = false
	else:
		var is_dead := reason == "death"
		res = _contract_run.evaluate(prog, peak, stream.completed_tasks, stream.elapsed, is_dead, stream.failed_tasks, stream.clips, _special_value if not _daily_mode else -1.0)
		if _daily_mode:
			# В ежедневном контракте особые условия заказов не действуют.
			res["special_done"] = false
		var base_clip := int(res.get("clip_bonus", 0))
		var clip_final := int(round(float(base_clip) * clip_editor_mult))
		var contract_pay := int(res.get("base_payout", 0))
		var won := int(res.get("stars", 0)) > 0
		var ad_bonus := stream.ad_money if won else 0
		var vote_bonus := stream.vote_bonus_money if won else 0
		var special_bonus := int(round(float(contract_pay) * 0.15)) if won and bool(res.get("special_done", false)) else 0
		res["clip_base"] = base_clip
		res["clip_editor_mult"] = clip_editor_mult
		res["clip_bonus"] = clip_final
		res["contract_payout"] = contract_pay
		res["special_bonus"] = special_bonus
		res["ad_bonus"] = ad_bonus
		res["vote_bonus"] = vote_bonus
		res["payout"] = contract_pay + clip_final + special_bonus + ad_bonus + vote_bonus
		var ins := 0
		if is_dead and profile.insurance_rate() > 0.0:
			ins = int(round(float(ProfileData.contract_cfg(world.map_id).get("payout", 0)) * profile.insurance_rate()))
		res["insurance_payout"] = ins
		res["total_payout"] = int(res["payout"]) + ins
		res["mode"] = _round_mode
	var total_pay := int(res.get("total_payout", 0))
	var unlocked_before := profile.unlocked_order_count()
	if not _sandbox_mode and reason != "aborted":
		if total_pay > 0:
			profile.money += total_pay
		if int(res.get("stars", 0)) > 0:
			profile.record_contract_result(world.map_id, int(res.get("stars", 0)), total_pay)
			if world.map_id == "tower":
				profile.story_finished = true
		profile.update_record(world.map_id, int(res.get("stars", 0)), total_pay, peak, stream.elapsed)
		if _daily_mode and _daily_active:
			profile.daily_record_today(int(res.get("stars", 0)), total_pay)
		if total_pay > 0 or int(res.get("stars", 0)) > 0:
			profile.record_leaderboard({
				"map_id": world.map_id,
				"mode": "daily" if _daily_mode else ("sandbox" if _sandbox_mode else "contract"),
				"stars": int(res.get("stars", 0)), "payout": total_pay,
				"peak": peak, "time": stream.elapsed, "date": ProfileData.today_string(),
			})
	if not _sandbox_mode:
		profile.record_peak(peak)
		if reason != "aborted":
			res["new_achievements"] = Achievements.check(profile)
			# Статистика для условий скинов: донаты за эфир, лучшее время контракта, полное разрушение карты.
			profile.add_skin_stat("donations_total", int(round(stream.total_donated)))
			if int(res.get("stars", 0)) > 0:
				profile.record_fast_time(world.map_id, stream.elapsed)
			if prog >= 99.5 or (world.target_voxel() != null and world.target_voxel().is_fully_destroyed()):
				profile.mark_full_destroy()
			var gain_sk: Array = profile.check_skin_unlocks()
			res["new_skins"] = gain_sk
			if not gain_sk.is_empty():
				var nm := ""
				for g in gain_sk:
					var gs: Dictionary = ToolSkins.skin(str(g))
					nm += ("  " if nm != "" else "") + "«%s» (%s)" % [str(gs.get("name", "")), str(ToolSkins.rarity(int(gs.get("rarity", 0)))["name"])]
				_show_system_toast("НОВЫЙ СКИН ЗА ДОСТИЖЕНИЕ: " + nm, UITheme.CYAN)
				if not _sandbox_mode:
					for g2 in gain_sk:
						Diagnostics.log_event("SKIN_UNLOCK id=%s reason=contract" % str(g2))
	# Первый успех на «Первом эфире» и в офисе VibeStream открывает сюжетную радиосцену.
	res["pending_scene"] = ""
	if not _sandbox_mode and reason != "aborted" and int(res.get("stars", 0)) > 0 and not _daily_mode:
		var sid := ""
		if world.map_id == "house2":
			sid = "radio_first"
		elif world.map_id == "office":
			sid = "radio_office"
		if sid != "" and not profile.has_scene(sid):
			res["pending_scene"] = sid
	var unlocked_after := profile.unlocked_order_count()
	res["unlocked_new"] = maxi(0, unlocked_after - unlocked_before)
	res["money_after"] = profile.money
	_last_contract_result = res
	_save_profile()
	Diagnostics.log_event("FINALIZE map=%s mode=%s reason=%s stars=%d payout=%d special=%s ach=%s elapsed=%.1f" % [
		world.map_id, _round_mode, reason, int(res.get("stars", 0)), total_pay, str(res.get("special_done", false)),
		str(res.get("new_achievements", [])), stream.elapsed if stream != null else 0.0])
	return res


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and profile != null:
		_bank_stream_earnings()
		_save_profile()
		Diagnostics.end_session()


func _exit_tree() -> void:
	# Чистый выход (в т. ч. get_tree().quit() в автотестах) снимает флаг сессии.
	Diagnostics.end_session()


# ====================================================================== ЗАГРУЗКА МИРА

func _load_world(map_id: String) -> void:
	_world_is_demo = false
	var t0 := Time.get_ticks_msec()
	if _loading_root != null:
		_loading_map_label.text = "ДОМ · " + str(GameWorld.map_data(map_id).get("name", ""))
		if _loading_tip_label != null:
			_loading_tip_label.text = str(LOADING_TIPS[randi() % LOADING_TIPS.size()])
		_loading_root.visible = true
		_loading_root.move_to_front()
		# Принудительно рисуем оверлей загрузки перед синхронной генерацией мира.
		RenderingServer.force_draw(true)
	if hud != null:
		hud.unbind()
	if sandbox_ui != null:
		sandbox_ui.force_close()
		sandbox_ui.unbind()
	if world_holder != null and is_instance_valid(world_holder):
		remove_child(world_holder)
		world_holder.queue_free()
	world_holder = Node3D.new()
	world_holder.name = "WorldHolder"
	world_holder.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world_holder)
	world = GameWorld.new()
	world.name = "GameWorld"
	world_holder.add_child(world)
	world.build(map_id)
	player = PlayerController.new()
	player.name = "Player"
	world_holder.add_child(player)
	player.setup_spawn(world.spawn_point, world.spawn_yaw)
	player.set_controls(false)
	world.set_camera(player.camera)
	if hud != null:
		hud.bind(player, world)
	_cam_snap = true
	_apply_settings_to_player()
	if _autotest_lock_real_input and player != null:
		# _load_world создаёт новый PlayerController: возвращаем ему изоляцию ввода автотеста,
		# иначе после загрузки карты снова начинают действовать реальные клавиши/мышь/геймпад.
		player.lock_real_input = true
		player.poll_gamepad = false
	_load_ms_last = Time.get_ticks_msec() - t0
	if _loading_root != null:
		_loading_root.visible = false
	var ltv: VoxelWorld = world.target_voxel()
	if ltv == null:
		ltv = world.voxel
	Diagnostics.log_event("LOAD_WORLD map=%s ms=%d cells=%d chunks=%d gfx=%d" % [map_id, _load_ms_last, ltv.cells.size(), ltv.chunk_nodes.size(), Gfx.quality])
	if OS.get_environment("SB_AUTOTEST") != "":
		print("LOADWORLD map=%s ms=%d cells=%d house=%d chunks=%d" % [map_id, _load_ms_last, ltv.cells.size(), ltv.total_house, ltv.chunk_nodes.size()])


# ====================================================================== ГЛАВНЫЙ ЭКРАН (ВЫБОР РЕЖИМА) И ЖИВАЯ ВИТРИНА

func _build_start_screen() -> void:
	start_root = Control.new()
	start_root.name = "Start"
	start_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, start_root)
	start_root.visible = false

	# Затемнение слева под кнопками; справа 3D-сцена остаётся открытой.
	_make_gradient_rect(start_root, [0.0, 0.3, 0.52, 0.82, 1.0], [Color(0.02, 0.03, 0.065, 0.95), Color(0.02, 0.03, 0.065, 0.88), Color(0.02, 0.03, 0.065, 0.5), Color(0.02, 0.03, 0.065, 0.0), Color(0.02, 0.03, 0.065, 0.0)], false)
	var bottom_grad := _make_gradient_rect(start_root, [0.0, 0.55, 1.0], [Color(0.02, 0.03, 0.065, 0.0), Color(0.02, 0.03, 0.065, 0.25), Color(0.02, 0.03, 0.065, 0.82)], true)
	bottom_grad.anchor_top = 0.72
	bottom_grad.offset_top = 0.0

	# Логотип игры (пиксель-арт эмблема + словесный знак).
	_add_game_logo(start_root, Vector2(46, 38), Vector2(390, 126))

	# Две большие квадратные кнопки с тёмным вертикальным градиентом.
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_root.add_child(box)
	box.anchor_left = 0.0
	box.anchor_right = 0.0
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = 46.0
	box.offset_right = 610.0
	box.offset_top = -42.0
	box.offset_bottom = 196.0

	_start_story_btn = GradientButtonScript.new()
	_start_story_btn.name = "StartStoryButton"
	_start_story_btn.title = "СЮЖЕТ"
	_start_story_btn.subtitle = "Пролог и кампания"
	_start_story_btn.icon_kind = "story"
	_start_story_btn.colors = [Color(0.13, 0.44, 0.25), Color(0.04, 0.2, 0.11)]
	_start_story_btn.ink = Color(0.93, 0.98, 0.92)
	_start_story_btn.custom_minimum_size = Vector2(564, 112)
	_start_story_btn.pressed.connect(_on_story_pressed)
	box.add_child(_start_story_btn)

	_start_sandbox_btn = GradientButtonScript.new()
	_start_sandbox_btn.name = "StartSandboxButton"
	_start_sandbox_btn.title = "ПЕСОЧНИЦА"
	_start_sandbox_btn.subtitle = "Все карты и инструменты"
	_start_sandbox_btn.icon_kind = "sandbox"
	_start_sandbox_btn.colors = [Color(0.52, 0.35, 0.08), Color(0.24, 0.14, 0.035)]
	_start_sandbox_btn.ink = Color(1.0, 0.94, 0.78)
	_start_sandbox_btn.custom_minimum_size = Vector2(564, 112)
	_start_sandbox_btn.pressed.connect(_on_sandbox_pressed)
	box.add_child(_start_sandbox_btn)

	# Справа внизу никаких подписей и карточек нет — только живая 3D-сцена.

	# Кнопка настроек главного экрана: серая градиентная, без надписи, только шестерёнка.
	_start_settings_btn = GearButtonScript.new()
	_start_settings_btn.name = "StartSettingsButton"
	start_root.add_child(_start_settings_btn)
	_start_settings_btn.anchor_left = 1.0
	_start_settings_btn.anchor_right = 1.0
	_start_settings_btn.anchor_top = 0.0
	_start_settings_btn.anchor_bottom = 0.0
	_start_settings_btn.offset_left = -82.0
	_start_settings_btn.offset_right = -24.0
	_start_settings_btn.offset_top = 24.0
	_start_settings_btn.offset_bottom = 82.0
	_start_settings_btn.pressed.connect(func() -> void: _open_settings(false))

	# Предупреждение, если файл сохранения и резервная копия не читаются.
	_save_error_label = UITheme.label("СОХРАНЕНИЕ ПОВРЕЖДЕНО — ПРОГРЕСС НЕ ЗАГРУЖЕН, СОЗДАН НОВЫЙ ПРОФИЛЬ. РЕЗЕРВНАЯ КОПИЯ .BAK ТОЖЕ НЕ ЧИТАЕТСЯ.", 8, UITheme.RED, 3)
	_save_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_save_error_label.custom_minimum_size = Vector2(560, 0)
	_save_error_label.visible = false
	start_root.add_child(_save_error_label)
	_save_error_label.anchor_left = 0.0
	_save_error_label.anchor_right = 0.0
	_save_error_label.anchor_top = 1.0
	_save_error_label.anchor_bottom = 1.0
	_save_error_label.offset_left = 46.0
	_save_error_label.offset_right = 610.0
	_save_error_label.offset_top = -110.0
	_save_error_label.offset_bottom = -20.0

	# Предупреждение об аварийном завершении прошлого запуска (по флагу session.lock).
	_crash_notice_label = UITheme.label("", 8, UITheme.YELLOW, 3)
	_crash_notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_crash_notice_label.custom_minimum_size = Vector2(560, 0)
	_crash_notice_label.visible = false
	start_root.add_child(_crash_notice_label)
	_crash_notice_label.anchor_left = 0.0
	_crash_notice_label.anchor_right = 0.0
	_crash_notice_label.anchor_top = 1.0
	_crash_notice_label.anchor_bottom = 1.0
	_crash_notice_label.offset_left = 46.0
	_crash_notice_label.offset_right = 610.0
	_crash_notice_label.offset_top = -160.0
	_crash_notice_label.offset_bottom = -116.0


## Показ главного экрана: слева выбор режима, справа — случайная локация, которую бот ломает.
func _show_landing() -> void:
	if profile == null:
		return
	state = State.MENU
	_hub_mode = "landing"
	_sandbox_mode = false
	_moment_view = false
	_moment_live = {}
	Engine.time_scale = 1.0
	if sandbox_ui != null:
		sandbox_ui.force_close()
		sandbox_ui.set_view_mode(false)
		sandbox_ui.unbind()
		sandbox_ui.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	stream.stop()
	Sfx.set_paused(false)
	Sfx.stop_loops()
	Sfx.set_drill(false)
	Sfx.set_music_track("menu")
	_hide_prologue()
	_hide_tutorial()
	_hide_dead_overlay()
	if player != null:
		player.set_controls(false)
		player.camera.current = false
	if _menu_streamer != null:
		_menu_streamer.visible = false
	menu_cam.current = true
	menu_root.visible = false
	if start_root != null:
		start_root.visible = false
	help_root.visible = false
	hud.visible = false
	pause_root.visible = false
	end_root.visible = false
	ad_root.visible = false
	_close_all_overlays()
	if briefing_root != null:
		briefing_root.visible = false
	if settings_root != null:
		settings_root.visible = false
	_round_active = false
	_hide_prologue()
	if _menu_demo != null:
		_menu_demo.clear()
	# Случайная локация (не та же, что была в прошлый раз, если возможно).
	var map_id := str(DEMO_MAPS[randi() % DEMO_MAPS.size()])
	# Отладочный фиксатор для проверки конкретной витрины: SB_DEMO_MAP=boeing.
	var forced := OS.get_environment("SB_DEMO_MAP")
	if forced != "" and DEMO_MAPS.has(forced):
		map_id = forced
	_landing_map = map_id
	_landing_timer = 0.0
	if world == null or world.map_id != map_id:
		_load_world(map_id)
	_world_is_demo = true
	if world_holder != null:
		world_holder.visible = true
		world_holder.process_mode = Node.PROCESS_MODE_PAUSABLE
	_setup_landing_demo()
	start_root.visible = true
	_update_menu_camera(0.0, true)
	_update_landing_ui()


## Логотип игры (пиксель-арт PNG) с чётким масштабированием.
func _add_game_logo(parent: Control, pos: Vector2, sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.name = "GameLogo"
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(LOGO_PATH):
		tr.texture = load(LOGO_PATH)
	tr.position = pos
	tr.size = sz
	parent.add_child(tr)
	return tr


func _close_all_overlays() -> void:
	for r in [map_select_root, shop_root, reset_root, finale_root, upgrades_root, _leaderboard_root]:
		if r != null:
			(r as Control).visible = false
	if _story_overlay != null:
		_story_overlay.visible = false
		_story_after = Callable()


func _setup_landing_demo() -> void:
	if _menu_demo == null:
		_menu_demo = MenuDemoScript.new()
		_menu_demo.name = "MenuDemo"
		add_child(_menu_demo)
	_menu_demo.setup(world)
	_cam_snap = true
	# В демо-режиме камера — обзорная (player.setup_spawn() в _load_world делает текущей камеру игрока).
	menu_cam.current = true
	if player != null:
		player.camera.current = false
		player.set_controls(false)
		player.velocity = Vector3.ZERO


func _landing_next_map() -> void:
	if state != State.MENU or _hub_mode != "landing":
		return
	var choices: Array = []
	for m in DEMO_MAPS:
		if str(m) != _landing_map:
			choices.append(str(m))
	if choices.is_empty():
		choices = DEMO_MAPS.duplicate()
	_landing_map = str(choices[randi() % choices.size()])
	_landing_timer = 0.0
	if _menu_demo != null:
		_menu_demo.clear()
	_load_world(_landing_map)
	_world_is_demo = true
	_setup_landing_demo()
	_update_landing_ui()


func _update_landing_ui() -> void:
	if start_root == null:
		return
	# Перезапускаем привязку: start_root мог быть перекрыт другими окнами.
	if state == State.MENU and _hub_mode == "landing" and menu_root != null and not menu_root.visible:
		start_root.visible = true
	var d := GameWorld.map_data(_landing_map)
	if _landing_kicker != null:
		_landing_kicker.text = Loc.t("СЕЙЧАС В ЭФИРЕ · ") + Loc.t(str(d.get("subtitle", "")))
	if _landing_map_label != null:
		_landing_map_label.text = Loc.t(str(d.get("name", "")))
	var tool_txt := Loc.t("КУВАЛДА")
	if _menu_demo != null:
		tool_txt = Loc.t(_menu_demo.tool_label())
	if _landing_status_label != null:
		_landing_status_label.text = Loc.t("БОТ · ") + tool_txt
	if _landing_bar != null:
		_landing_bar.set_value(0.0)


func _process_landing(delta: float) -> void:
	if _menu_demo == null or not _menu_demo.active:
		return
	_landing_timer += delta
	var prog: int = int(_menu_demo.progress_pct())
	if _landing_bar != null:
		_landing_bar.set_value(float(prog) / 100.0)
	if _landing_status_label != null:
		_landing_status_label.text = Loc.t("БОТ · %s · %d%%") % [Loc.t(_menu_demo.tool_label()), prog]
	if _landing_timer >= DEMO_INTERVAL:
		_landing_next_map()


func _on_story_pressed() -> void:
	if state != State.MENU or _hub_mode != "landing":
		return
	Sfx.play("ui_click")
	if profile == null:
		return
	if not profile.prologue_seen:
		_show_prologue()
	elif not profile.tutorial_done:
		_start_tutorial()
	else:
		_show_menu("story")


func _on_sandbox_pressed() -> void:
	if state != State.MENU or _hub_mode != "landing":
		return
	Sfx.play("ui_click")
	_show_menu("sandbox")


## Главная кнопка хаба: в сюжете — «СТРИМ», в песочнице — «ПЕСОЧНИЦА».
func _hub_main_action() -> void:
	if state != State.MENU:
		return
	if _hub_mode == "sandbox":
		_start_sandbox_from_hub()
	else:
		_request_start_round()


func _active_hub_map() -> String:
	if _hub_mode == "sandbox":
		return _sandbox_map
	return profile.selected_map if profile != null else "house2"


func _show_menu(mode: String = "") -> void:
	var target := mode
	if target != "sandbox" and target != "story":
		target = "story"
	_hub_mode = target
	state = State.MENU
	_sandbox_mode = false
	_moment_view = false
	_moment_live = {}
	Engine.time_scale = 1.0
	if sandbox_ui != null:
		sandbox_ui.force_close()
		sandbox_ui.set_view_mode(false)
		sandbox_ui.unbind()
		sandbox_ui.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	stream.stop()
	Sfx.set_paused(false)
	Sfx.stop_loops()
	Sfx.set_drill(false)
	Sfx.set_music_track("sandbox" if target == "sandbox" else "menu")
	_hide_prologue()
	_hide_tutorial()
	_hide_dead_overlay()
	if _menu_demo != null:
		_menu_demo.clear()
	if world_holder != null:
		world_holder.process_mode = Node.PROCESS_MODE_PAUSABLE
		world_holder.visible = true
	# Мир после демо-витрины повреждён — для хаба всегда загружаем чистую выбранную локацию.
	var map_id := _active_hub_map()
	if _world_is_demo or world == null or world.map_id != map_id or world.map_id == "tutorial":
		_load_world(map_id)
	_world_is_demo = false
	if player != null:
		player.set_controls(false)
		player.camera.current = false
	menu_cam.current = true
	menu_cam.h_offset = 0.0
	menu_root.visible = true
	if start_root != null:
		start_root.visible = false
	help_root.visible = false
	hud.visible = false
	pause_root.visible = false
	end_root.visible = false
	ad_root.visible = false
	_close_all_overlays()
	if briefing_root != null:
		briefing_root.visible = false
	if settings_root != null:
		settings_root.visible = false
	_round_active = false
	if _pro_stage != null:
		_pro_stage.hide_stage()
	_apply_hub_mode()
	_refresh_menu_cards()
	_refresh_hub()
	_update_menu_camera(0.0, true)
	_grant_skin_unlocks(true)


## Видимость и подписи элементов хаба в зависимости от режима (сюжет / песочница).
func _apply_hub_mode() -> void:
	var sb := _hub_mode == "sandbox"
	if _hub_stats_box != null:
		_hub_stats_box.visible = not sb
	if _hub_shop_button != null:
		_hub_shop_button.visible = not sb
	if _hub_sandbox_settings_btn != null:
		_hub_sandbox_settings_btn.visible = sb
	if _hub_chips_row != null:
		_hub_chips_row.visible = not sb
	if _hub_upgrades_button != null:
		_hub_upgrades_button.visible = not sb
	if _hub_records_button != null:
		_hub_records_button.visible = not sb
	if _hub_reset_button != null:
		_hub_reset_button.visible = not sb
	if _hub_stream_button != null:
		_hub_stream_button.visible = true
	if _hub_map_panel != null:
		_hub_map_panel.visible = true
	# В песочнице «Локации» занимают всю правую сторону панели, в сюжете — компактная кнопка над чипами.
	if _hub_orders_button != null:
		_hub_orders_button.size_flags_vertical = Control.SIZE_EXPAND_FILL if sb else Control.SIZE_SHRINK_CENTER
		_hub_orders_button.custom_minimum_size = Vector2(250, 0) if sb else Vector2(270, 40)


func _refresh_menu_cards() -> void:
	var sb := _hub_mode == "sandbox"
	var active_map := _active_hub_map()
	for id in _menu_cards.keys():
		var card: MapCard = _menu_cards[id]
		card.selected = str(id) == active_map
		# В песочнице доступны все карты сразу; в сюжете — по пику/пройденному контракту.
		card.locked = (not sb) and (not profile.is_order_unlocked(str(id)))
		card.player_peak = profile.peak_online
		card.show_stream_info = not sb
		card.queue_redraw()


func _refresh_hub() -> void:
	if profile == null:
		return
	var sb := _hub_mode == "sandbox"
	if _menu_streamer != null:
		_menu_streamer.visible = state == State.MENU and _hub_mode != "landing"
		_menu_streamer.set_streamer("builder" if sb else profile.selected_streamer)
		if _hub_mode != "landing":
			_update_menu_camera(0.0, false)
	if _hub_money_label != null:
		_hub_money_label.text = "$" + UITheme.format_money(profile.money) if not sb else ""
	if _hub_peak_label != null:
		_hub_peak_label.text = UITheme.format_money(profile.peak_online) if not sb else ""
	var active_map := _active_hub_map()
	var d := GameWorld.map_data(active_map)
	if _hub_map_title != null:
		var mname := Loc.t(str(d.get("name", "ДВУХЭТАЖНЫЙ ДОМ")))
		if sb:
			_hub_map_title.text = mname
		else:
			_hub_map_title.text = Loc.t("ЗАКАЗ №%d · %s") % [int(d.get("order", 1)), mname]
	if _hub_map_desc != null:
		_hub_map_desc.text = Loc.t("Этажей: %d · комнат: %d") % [int(d.get("floors", 1)), int(d.get("rooms", 1))]
	if _hub_orders_button != null:
		if sb:
			_hub_orders_button.text = Loc.t("ЛОКАЦИИ")
		else:
			_hub_orders_button.text = Loc.t("ЗАКАЗЫ %d/%d") % [profile.unlocked_order_count(), ProfileData.ORDER_IDS.size()]
	if _hub_contract_label != null:
		_hub_contract_label.visible = not sb
		if not sb:
			var cc := ProfileData.contract_cfg(active_map)
			var best := profile.contract_best_stars(active_map)
			_hub_contract_label.text = Loc.t("Цель %d%%  ·  пик %d  ·  $%s  ·  %s") % [
				int(round(float(cc.get("goal_progress", 0.0)))), int(cc.get("goal_viewers", 0)),
				UITheme.format_money(int(cc.get("payout", 0))), ContractRun.stars_text(best)]
	var scfg: Dictionary = ProfileData.BUILDER_CFG if sb else profile.owned_streamer_cfg()
	if _hub_streamer_name != null:
		_hub_streamer_name.text = Loc.t(str(scfg.get("name", "ГЕРОЙ")))
		_hub_streamer_sub.text = Loc.t(str(scfg.get("subtitle", "")))
		_hub_streamer_sub.visible = not sb
		if sb:
			_hub_streamer_traits.text = Loc.t("Все карты и инструменты")
		else:
			var tr_arr: Array = []
			for trt in scfg.get("traits", []):
				tr_arr.append(Loc.t(str(trt)))
			_hub_streamer_traits.text = "  ·  ".join(tr_arr)
		_hub_streamer_desc.text = ""
		_hub_streamer_desc.visible = false
	var names: Array = []
	for tid in profile.loadout:
		names.append(Loc.t(ProfileData.tool_name(str(tid))))
	if _hub_loadout_label != null:
		_hub_loadout_label.visible = not sb
		if not sb:
			_hub_loadout_label.text = Loc.t("Слоты %d · %s") % [profile.slots(), ", ".join(names)]
	if _hub_shop_button != null:
		_hub_shop_button.text = Loc.t("МАГАЗИН")
	if _hub_stream_button != null:
		if sb:
			_hub_stream_button.text = Loc.t("ПЕСОЧНИЦА")
			_style_gradient_button(_hub_stream_button, [Color(0.52, 0.35, 0.08), Color(0.25, 0.145, 0.035)], Color(1.0, 0.94, 0.78), Vector2i(224, 112), 2)
		else:
			_hub_stream_button.text = Loc.t("СТРИМ ▶")
			_style_gradient_button(_hub_stream_button, [Color(0.6, 0.16, 0.33), Color(0.3, 0.06, 0.16)], Color(0.98, 0.94, 0.96), Vector2i(224, 112), 2)
	if _hub_upgrades_button != null:
		_hub_upgrades_button.text = Loc.t("ПРОКАЧКА")
	if _hub_daily_button != null:
		var today := ProfileData.today_string()
		if profile.daily_date == today and profile.daily_stars > 0:
			_hub_daily_button.text = Loc.t("ЕЖЕДН. %s") % ContractRun.stars_text(profile.daily_stars)
		else:
			_hub_daily_button.text = Loc.t("ЕЖЕДНЕВНЫЙ")


## Запуск ежедневного контракта из списка заказов (только сюжетный режим).
func _start_daily_from_hub() -> void:
	if state != State.MENU or profile == null or _hub_mode == "sandbox":
		return
	if world == null or world.map_id != profile.selected_map or _world_is_demo:
		_load_world(profile.selected_map)
		_world_is_demo = false
	_start_round("daily")


func _start_sandbox_from_hub() -> void:
	if state != State.MENU or profile == null:
		return
	# Песочница стартует на выбранной в её хабе локации; профиль (деньги, карта, стример) не меняется.
	var map_id := _active_hub_map()
	if world == null or world.map_id != map_id or _world_is_demo:
		_load_world(map_id)
		_world_is_demo = false
	_start_round("sandbox")


## Нажатие «СТРИМ» в сюжетном хабе: перед первым стримом показываем брифинг контракта.
func _request_start_round() -> void:
	if state != State.MENU or profile == null:
		return
	# Перед первым запуском финальной башни — радиосцена совета директоров.
	if _hub_mode == "story" and profile.selected_map == "tower" and not profile.has_scene("radio_tower"):
		_show_story("radio_tower", Callable(self, "_request_start_round"))
		return
	if not profile.briefing_seen:
		_open_briefing()
		return
	_start_round()


## Модификатор ежедневного контракта (меняется каждый день).
func _daily_modifier() -> Dictionary:
	var mods := [
		{"id": "double_donations", "title": "ДВОЙНЫЕ ДОНАТЫ", "text": "Донаты идут ×2, но ставка контракта ниже на 15%."},
		{"id": "hype_wave", "title": "ВОЛНА ХАЙПА", "text": "Стартовый онлайн +25%, но планка пика зрителей выше на 15%."},
		{"id": "fragile", "title": "ХРУПКИЕ СТЕНЫ", "text": "Цель по разрушению ниже на 8 п.п., а ставка контракта ниже на 20%."},
		{"id": "big_bank", "title": "БОЛЬШОЙ КУШ", "text": "Ставка контракта выше на 40%, но заданий нужно на одно больше."},
	]
	return mods[ProfileData.daily_index() % mods.size()]


func _start_round(mode: String = "contract") -> void:
	if player == null or world == null or world.map_id == "tutorial":
		return
	get_tree().paused = false
	_victory_shown = false
	_banked_amount = 0
	_stream_finalized = false
	_last_contract_result = {}
	_round_active = true
	_ads_this_stream = 0
	_special_value = 0.0
	_round_mode = mode
	_sandbox_mode = mode == "sandbox"
	_daily_mode = mode == "daily"
	_daily_active = _daily_mode
	_daily_title = ""
	_contract_run = ContractRun.new()
	var ccfg: Dictionary = ProfileData.contract_cfg(world.map_id).duplicate(true)
	var base_v := int(round(float(world.data.get("viewers", 180)) * profile.promotion_mult()))
	var dm := profile.donation_mult() * profile.donation_boost_mult()
	if _daily_mode:
		var mod := _daily_modifier()
		_daily_title = str(mod.get("title", ""))
		match str(mod.get("id", "")):
			"double_donations":
				dm *= 2.0
				ccfg["payout"] = int(round(float(ccfg.get("payout", 0)) * 0.85))
			"hype_wave":
				base_v = int(round(float(base_v) * 1.25))
				ccfg["goal_viewers"] = int(round(float(ccfg.get("goal_viewers", 0)) * 1.15))
			"fragile":
				ccfg["goal_progress"] = maxf(10.0, float(ccfg.get("goal_progress", 35.0)) - 8.0)
				ccfg["payout"] = int(round(float(ccfg.get("payout", 0)) * 0.8))
			"big_bank":
				ccfg["payout"] = int(round(float(ccfg.get("payout", 0)) * 1.4))
				ccfg["goal_tasks"] = int(ccfg.get("goal_tasks", 2)) + 1
		ccfg["title"] = "%s · %s" % [str(ccfg.get("title", "")), _daily_title]
	if _sandbox_mode:
		ccfg["title"] = "ПЕСОЧНИЦА · СВОБОДНАЯ ИГРА"
	_contract_run.start(world.map_id, ccfg)
	_contract_map_id = world.map_id
	menu_root.visible = false
	if start_root != null:
		start_root.visible = false
	help_root.visible = false
	pause_root.visible = false
	end_root.visible = false
	ad_root.visible = false
	if briefing_root != null:
		briefing_root.visible = false
	if settings_root != null:
		settings_root.visible = false
	if finale_root != null:
		finale_root.visible = false
	if map_select_root != null:
		map_select_root.visible = false
	if shop_root != null:
		shop_root.visible = false
	if reset_root != null:
		reset_root.visible = false
	if upgrades_root != null:
		upgrades_root.visible = false
	if _leaderboard_root != null:
		_leaderboard_root.visible = false
	_hide_dead_overlay()
	_hide_prologue()
	_hide_tutorial()
	if _pro_stage != null:
		_pro_stage.hide_stage()
	if _menu_streamer != null:
		_menu_streamer.visible = false
	world_holder.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.camera.current = true
	menu_cam.current = false
	player.setup_spawn(world.spawn_point, world.spawn_yaw)
	if _sandbox_mode:
		# Песочница: Строитель, все 11 инструментов прокачаны до 3/3 и без лимита слотов.
		# Стрим не запускается: ни чата, ни донатов, ни голосований, ни клипов; HUD стрима скрыт.
		_sandbox_props_gone.clear()
		stream.stop()
		var all_ids: Array = Array(ProfileData.all_tool_ids())
		var sandbox_levels: Dictionary = {}
		for tid in all_ids:
			sandbox_levels[str(tid)] = 3
		player.apply_loadout(all_ids, ProfileData.BUILDER_CFG, sandbox_levels)
		player.apply_skins(profile.active_skins())
		hud.unbind()
		hud.visible = false
		if sandbox_ui != null:
			sandbox_ui.force_close()
			sandbox_ui.set_view_mode(false)
			sandbox_ui.bind(player, world, all_ids)
			sandbox_ui.apply_stats(true)
			sandbox_ui.visible = true
			sandbox_ui.set_active(true)
		Engine.time_scale = sandbox_ui.get_time_scale() if sandbox_ui != null else 1.0
		player.set_controls(true)
		player.tool_view.select_slot(0)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		if sandbox_ui != null:
			sandbox_ui.force_close()
			sandbox_ui.set_view_mode(false)
			sandbox_ui.set_active(false)
			sandbox_ui.unbind()
			sandbox_ui.visible = false
		Engine.time_scale = 1.0
		profile.ensure_loadout_valid()
		var loadout: Array = Array(profile.loadout)
		var scfg := profile.owned_streamer_cfg()
		player.apply_loadout(loadout, scfg, profile.tool_levels)
		player.apply_skins(profile.active_skins())
		hud.set_loadout(loadout)
		player.set_controls(true)
		player.tool_view.select_slot(0)
		hud.bind(player, world)
		hud.visible = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		stream.start(world.map_id, str(world.data.get("name", "")), base_v, profile.selected_streamer, dm, loadout, world.get_boost_kinds())
	state = State.PLAYING
	Sfx.set_paused(false)
	Sfx.stop_loops()
	Sfx.set_drill(false)
	if _sandbox_mode:
		Sfx.set_music_track("sandbox", 0.6)
	else:
		Sfx.set_music_track("game", 0.35)
		Sfx.play_stinger("start", -5.0)
	Sfx.play("ui_click")
	if _daily_mode and stream != null:
		stream.toast_requested.emit("ЕЖЕДНЕВНЫЙ КОНТРАКТ: %s" % _daily_title, Color("#ffd447"))
	elif world != null and world.map_id == "boeing" and hud != null:
		hud.show_toast("РЕЙС VIBE-747 · ПОДНИМИСЬ ПО ТРАПУ И ВОЙДИ В САЛОН", Color("#8fd8ff"))
	if not _sandbox_mode and not _daily_mode and world != null:
		var spx := ProfileData.contract_special(world.map_id)
		if not spx.is_empty():
			if world.map_id != "boeing":
				hud.show_toast("ОСОБОЕ УСЛОВИЕ: %s · +15%% К СТАВКЕ" % str(spx.get("title", "")), Color("#4de8ff"))


func _restart_round() -> void:
	get_tree().paused = false
	var was_sandbox := _sandbox_mode
	if _moment_view:
		was_sandbox = true
		_moment_view = false
		_moment_live = {}
	if _round_active and not _stream_finalized:
		_finalize_stream("aborted")
	_round_active = false
	var id := profile.selected_map
	if world != null and world.map_id != "tutorial":
		id = world.map_id
	_load_world(id)
	_start_round("sandbox" if was_sandbox else "contract")


# ====================================================================== ПЕСОЧНИЦА: ЗАПИСЬ И ПРОСМОТР МОМЕНТОВ

## Запись момента: снимок мира (воксели, огонь, обломки, мебель, позиция игрока) в файл .sbm + мета .json.
func _on_sandbox_record_moment() -> void:
	if not _sandbox_mode or world == null or player == null:
		return
	var snap := _capture_sandbox_state()
	if snap.is_empty():
		return
	var base := _save_moment_file(snap)
	if base == "":
		if sandbox_ui != null:
			sandbox_ui.show_toast("НЕ УДАЛОСЬ ЗАПИСАТЬ МОМЕНТ", UITheme.RED)
		return
	if sandbox_ui != null:
		sandbox_ui.moment_count += 1
		sandbox_ui.refresh_moments()
		sandbox_ui.show_toast("МОМЕНТ ЗАПИСАН: %s · ОТКРОЙ ЕГО В «МОМЕНТАХ» И ЛЕТАЙ В NOCLIP" % base, UITheme.GREEN)
	print("SANDBOX moment_saved=%s cells=%d dir=%s" % [base, int(snap.get("cells_n", 0)), SANDBOX_MOMENT_DIR])
	if DisplayServer.get_name() != "headless":
		call_deferred("_save_moment_preview", base)


func _capture_sandbox_state() -> Dictionary:
	var tv: VoxelWorld = world.target_voxel() if world != null else null
	if tv == null or player == null:
		return {}
	var s: Dictionary = tv.capture_snapshot()
	s["map_id"] = world.map_id
	s["world_name"] = str(world.data.get("name", ""))
	s["props_gone"] = _sandbox_props_gone.duplicate()
	s["player_pos"] = player.global_position
	s["yaw"] = player.yaw
	s["pitch"] = player.pitch
	s["noclip"] = player.noclip
	s["c4_radius_mult"] = world.c4_radius_mult
	s["c4_power_mult"] = world.c4_power_mult
	s["progress"] = int(round(tv.get_progress() * 100.0))
	s["timestamp"] = Time.get_datetime_string_from_system(false, true)
	return s


func _save_moment_file(snap: Dictionary) -> String:
	var dir_path := ProjectSettings.globalize_path(SANDBOX_MOMENT_DIR)
	DirAccess.make_dir_recursive_absolute(dir_path)
	var dt := Time.get_datetime_dict_from_system()
	var base := "moment_%04d%02d%02d_%02d%02d%02d_%03d" % [int(dt.year), int(dt.month), int(dt.day), int(dt.hour), int(dt.minute), int(dt.second), Time.get_ticks_msec() % 1000]
	var f := FileAccess.open_compressed(dir_path.path_join(base + ".sbm"), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return ""
	f.store_var(snap)
	f.close()
	var meta := {
		"file": base + ".sbm",
		"title": "МОМЕНТ %02d:%02d:%02d" % [int(dt.hour), int(dt.minute), int(dt.second)],
		"map_id": str(snap.get("map_id", "")),
		"map_name": str(snap.get("world_name", "")),
		"progress": int(snap.get("progress", 0)),
		"date": Time.get_unix_time_from_system(),
	}
	var mf := FileAccess.open(dir_path.path_join(base + ".json"), FileAccess.WRITE)
	if mf != null:
		mf.store_string(JSON.stringify(meta))
		mf.close()
	_last_moment_base = base
	return base


## Превью-кадр записанного момента (только в оконном режиме).
func _save_moment_preview(base: String) -> void:
	if DisplayServer.get_name() == "headless" or base == "" or sandbox_ui == null:
		return
	var menu_was_open: bool = sandbox_ui.is_menu_open()
	if menu_was_open:
		sandbox_ui.force_close()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		var dir_path := ProjectSettings.globalize_path(SANDBOX_MOMENT_DIR)
		img.save_png(dir_path.path_join(base + ".png"))
	if menu_was_open and _sandbox_mode and sandbox_ui != null:
		sandbox_ui.open_menu()


func _on_sandbox_moment_open(file_name: String) -> void:
	if not _sandbox_mode or world == null:
		return
	var dir_path := ProjectSettings.globalize_path(SANDBOX_MOMENT_DIR)
	var f := FileAccess.open_compressed(dir_path.path_join(file_name), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		if sandbox_ui != null:
			sandbox_ui.show_toast("ФАЙЛ МОМЕНТА НЕ НАЙДЕН: %s" % file_name, UITheme.RED)
		return
	var data = f.get_var()
	f.close()
	if not (data is Dictionary):
		if sandbox_ui != null:
			sandbox_ui.show_toast("ПОВРЕЖДЁННЫЙ ФАЙЛ МОМЕНТА", UITheme.RED)
		return
	_enter_moment_view(data as Dictionary)


## Открыть записанный момент: текущее живое состояние запоминается, мир заменяется снимком и замораживается;
## игрок оказывается в noclip в сохранённой точке и может летать сквозь стены (только камера, без инструментов).
func _enter_moment_view(snap: Dictionary) -> void:
	if not _sandbox_mode or world == null or player == null:
		return
	_moment_live = _capture_sandbox_state()
	_moment_view = true
	_apply_sandbox_state(snap, true)
	if sandbox_ui != null:
		sandbox_ui.set_view_mode(true)
		sandbox_ui.show_toast("ЗАПИСАННЫЙ МОМЕНТ · ЛЕТАЙ В NOCLIP · ESC — ВЫХОД", UITheme.CYAN)
	Sfx.play("ui_click")


func _exit_moment_view() -> void:
	if not _moment_view:
		return
	_moment_view = false
	var live := _moment_live
	_moment_live = {}
	if live.is_empty():
		_return_to_menu()
		return
	_apply_sandbox_state(live, false)
	if sandbox_ui != null:
		sandbox_ui.set_view_mode(false)
		sandbox_ui.show_toast("ВОЗВРАТ В ПЕСОЧНИЦУ", UITheme.YELLOW)
	Sfx.play("ui_click")


## Загружает свежую карту и накатывает на неё снимок состояния (момент или живое состояние).
## as_view = true — мир замораживается, игрок летает в noclip в режиме «только камера».
func _apply_sandbox_state(snap: Dictionary, as_view: bool) -> void:
	var map_id := str(snap.get("map_id", "house2"))
	_load_world(map_id)
	var tv: VoxelWorld = world.target_voxel() if world != null else null
	if tv == null:
		return
	tv.apply_snapshot(snap)
	var gone: Array = []
	for gp in snap.get("props_gone", []):
		gone.append(gp)
	_remove_props_at(gone)
	_start_round("sandbox")
	if player == null or world == null:
		return
	_sandbox_props_gone = gone.duplicate()
	world.c4_radius_mult = float(snap.get("c4_radius_mult", world.c4_radius_mult))
	world.c4_power_mult = float(snap.get("c4_power_mult", world.c4_power_mult))
	player.global_position = snap.get("player_pos", world.spawn_point)
	player.velocity = Vector3.ZERO
	player.yaw = float(snap.get("yaw", 0.0))
	player.pitch = clampf(float(snap.get("pitch", 0.14)), -1.42, 1.42)
	player.rotation.y = player.yaw
	if as_view:
		world.process_mode = Node.PROCESS_MODE_DISABLED
		player.set_noclip(true)
		player.camera_only = true
		if player.tool_view != null:
			player.tool_view.hide_tool()
		if sandbox_ui != null:
			sandbox_ui.set_view_mode(true)
	else:
		player.camera_only = false
		player.set_noclip(bool(snap.get("noclip", false)))
		if sandbox_ui != null:
			sandbox_ui.set_view_mode(false)


func _collect_props(node: Node, out: Array) -> void:
	for ch in node.get_children():
		if ch is DestructibleProp:
			out.append(ch)
		_collect_props(ch, out)


func _remove_props_at(positions: Array) -> void:
	if positions.is_empty() or world == null:
		return
	var all: Array = []
	_collect_props(world, all)
	for p in all:
		var prop := p as DestructibleProp
		if prop == null or not is_instance_valid(prop):
			continue
		var wp := prop.global_position
		for gp in positions:
			var g: Vector3 = gp
			if wp.distance_to(g) < 1.0:
				prop.queue_free()
				break


func _on_card_chosen(id: String) -> void:
	# Заказ (локация) можно выбрать, только если пиковый онлайн достиг его порога.
	if not ProfileData.ORDER_IDS.has(id):
		return
	if state != State.MENU or _hub_mode == "landing":
		return
	Sfx.play("ui_click")
	if _hub_mode == "sandbox":
		# В песочнице открыты все локации сразу; выбор не трогает сюжетный профиль.
		var sb_changed := id != _sandbox_map or world == null or world.map_id != id
		_sandbox_map = id
		if sb_changed:
			_load_world(id)
			_world_is_demo = false
			menu_cam.current = true
			menu_cam.h_offset = 0.0
			if player != null:
				player.camera.current = false
		_refresh_menu_cards()
		_refresh_hub()
		_close_map_select()
		return
	# Сюжет: заказ можно выбрать, только если пиковый онлайн достиг его порога (или пройден предыдущий).
	if not profile.is_order_unlocked(id):
		_on_order_locked(id)
		return
	var changed := id != profile.selected_map or world == null or world.map_id != id or _world_is_demo
	profile.selected_map = id
	_save_profile()
	if changed:
		_load_world(id)
		_world_is_demo = false
		menu_cam.current = true
		menu_cam.h_offset = 0.0
		if player != null:
			player.camera.current = false
	_refresh_menu_cards()
	_refresh_hub()
	_close_map_select()


func _open_map_select() -> void:
	if state != State.MENU or map_select_root == null or _hub_mode == "landing":
		return
	_refresh_menu_cards()
	var sb := _hub_mode == "sandbox"
	if _orders_title != null:
		_orders_title.text = "ЛОКАЦИИ" if sb else "ЗАКАЗЫ"
	if _orders_sub != null:
		if sb:
			_orders_sub.text = "Все локации открыты"
		else:
			_orders_sub.text = "Новые заказы — по пику онлайна или за закрытый предыдущий"
	if _orders_daily_btn != null:
		_orders_daily_btn.visible = not sb
	if _orders_hint != null:
		_orders_hint.visible = not sb
		if sb:
			_orders_hint.text = ""
		else:
			_orders_hint.text = "Порог: пик онлайна или закрытый предыдущий заказ"
		_orders_hint.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	map_select_root.visible = true
	map_select_root.move_to_front()
	Sfx.play("ui_click")


func _close_map_select() -> void:
	if map_select_root != null:
		map_select_root.visible = false


# ====================================================================== ПАУЗА / ФИНАЛ / РЕКЛАМА

func _pause_info_text() -> String:
	if world == null or stream == null:
		return ""
	if _sandbox_mode:
		return Loc.t("ПЕСОЧНИЦА · СТРОИТЕЛЬ\nСВОБОДНАЯ ИГРА: БЕЗ СТРИМА, ЧАТА, ДОНАТОВ, ГОЛОСОВАНИЙ И КЛИПОВ\nВСЕ 18 ИНСТРУМЕНТОВ ПРОКАЧАНЫ ДО 3/3 · ХАРАКТЕРИСТИКИ — ПОЛЗУНКАМИ В МЕНЮ [I]\nNOCLIP [N] · ЗАПИСЬ МОМЕНТА [F2] · РАЗРУШЕНО: %d%%") % int(round(_current_progress_pct()))
	var cc := ProfileData.contract_cfg(world.map_id)
	var sp := ProfileData.contract_special(world.map_id)
	var sp_line := ""
	if not sp.is_empty() and not _daily_mode:
		var sp_done := ContractRun.special_satisfied(sp, _special_value)
		sp_line = Loc.t("\nОСОБОЕ УСЛОВИЕ · %s") % _special_status_text(world.map_id, sp_done)
	return Loc.t("ДОМ · %s\nКОНТРАКТ «%s»\nЦЕЛЬ: РАЗРУШИТЬ %d%% (СЕЙЧАС %d%%) · ПИК ЗРИТЕЛЕЙ %d / %d · ЗАДАНИЯ %d / %d\nДОНАТЫ В ЭФИРЕ: $%s   ЗРИТЕЛИ: %s   КЛИПЫ: %d\nВЫПЛАТА: $%s / $%s / $%s ЗА 1 / 2 / 3 ЗВЕЗДЫ%s") % [
		Loc.t(str(world.data.get("name", ""))),
		Loc.t(str(cc.get("title", ""))),
		int(round(float(cc.get("goal_progress", 0.0)))), int(round(_current_progress_pct())),
		int(stream.peak_viewers), int(cc.get("goal_viewers", 0)),
		stream.completed_tasks, int(cc.get("goal_tasks", 0)),
		UITheme.format_money(stream.money),
		UITheme.format_money(int(round(stream.viewers))),
		stream.clips,
		UITheme.format_money(int(cc.get("payout", 0))),
		UITheme.format_money(_contract_run.star_payout(2) if _contract_run != null else 0),
		UITheme.format_money(_contract_run.star_payout(3) if _contract_run != null else 0),
		sp_line,
	]


func _pause_game() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player != null:
		player.set_controls(false)
	hud.visible = false
	if sandbox_ui != null and _sandbox_mode:
		sandbox_ui.force_close()
		sandbox_ui.set_active(false)
		sandbox_ui.visible = false
	_pause_info.text = _pause_info_text()
	if _pause_end_button != null:
		_pause_end_button.visible = not _sandbox_mode
	if _pause_back_button != null:
		_pause_back_button.text = "В ХАБ" if _sandbox_mode else "ВЫБРАТЬ КАРТУ"
	pause_root.visible = true
	Sfx.set_paused(true)
	Sfx.stop_loops()


func _resume_game() -> void:
	if state != State.PAUSED:
		return
	get_tree().paused = false
	pause_root.visible = false
	hud.visible = not _sandbox_mode
	if sandbox_ui != null:
		sandbox_ui.visible = _sandbox_mode
		sandbox_ui.set_active(_sandbox_mode)
	state = State.PLAYING
	player.set_controls(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.set_paused(false)
	Sfx.play("ui_click")


func _show_end_screen(by_destruction: bool) -> void:
	if state == State.END:
		return
	if OS.get_environment("SB_DEBUG_ROCKET") == "1":
		print("END_SCREEN t=%d by_destruction=%s map=%s" % [Time.get_ticks_msec(), str(by_destruction), world.map_id if world != null else "none"])
	# Итоги стрима = финализация контракта: звёзды, выплата, запись рекорда.
	var res := _finalize_stream("destroyed" if by_destruction else "ended")
	get_tree().paused = true
	if player != null:
		player.set_controls(false)
	state = State.END
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = false
	if sandbox_ui != null:
		sandbox_ui.force_close()
		sandbox_ui.set_active(false)
		sandbox_ui.visible = false
	pause_root.visible = false
	menu_root.visible = false
	if start_root != null:
		start_root.visible = false
	help_root.visible = false
	ad_root.visible = false
	end_root.visible = true
	Sfx.set_paused(true)
	Sfx.stop_loops()
	var stars := int(res.get("stars", 0))
	var success := bool(res.get("success", false))
	var end_tv: VoxelWorld = world.target_voxel()
	if end_tv == null:
		end_tv = world.voxel
	var prog: int = mini(100, int(round(end_tv.get_progress() * 100.0)))
	if prog == 0 and end_tv.destroyed_house > 0:
		prog = 1
	var fail_reason := str(res.get("fail_reason", ""))
	var is_sandbox := bool(res.get("sandbox", false))
	if is_sandbox or success:
		Sfx.play_stinger("victory", -1.5)
	else:
		Sfx.play_stinger("fail", -1.0)
	var loc_map_name := Loc.t(str(world.data.get("name", "ДОМ")))
	if is_sandbox:
		_end_title.text = Loc.t("ПЕСОЧНИЦА ЗАВЕРШЕНА!")
		_end_title.add_theme_color_override("font_color", UITheme.CYAN)
	elif success:
		_end_title.text = (Loc.t("%s РАЗРУШЕН!") % loc_map_name) if by_destruction else Loc.t("КОНТРАКТ ВЫПОЛНЕН!")
		_end_title.add_theme_color_override("font_color", UITheme.YELLOW if by_destruction else UITheme.GREEN)
	else:
		_end_title.text = Loc.t("КОНТРАКТ ПРОВАЛЕН")
		_end_title.add_theme_color_override("font_color", UITheme.RED)
	if _end_stars != null:
		_end_stars.text = Loc.t("СВОБОДНЫЙ РЕЖИМ") if is_sandbox else ContractRun.stars_text(stars)
		_end_stars.add_theme_color_override("font_color", UITheme.CYAN if is_sandbox else (UITheme.YELLOW if stars >= 2 else (UITheme.GREEN if stars == 1 else Color(0.6, 0.45, 0.48))))
	var why := ""
	if fail_reason == "progress":
		why = Loc.t("\nПРИЧИНА: НЕДОСТАТОЧНЫЙ ПРОГРЕСС РАЗРУШЕНИЯ (НУЖНО %d%%, СНЕСЕНО %d%%)") % [int(res.get("goal_progress", 0.0)), prog]
	elif fail_reason == "death":
		why = Loc.t("\nПРИЧИНА: СТРИМЕР ПОГИБ В ЭФИРЕ — СТАВКА КОНТРАКТА СГОРЕЛА")
	elif fail_reason == "aborted":
		why = Loc.t("\nСТРИМ ПРЕРВАН ДОСРОЧНО — ВЫПЛАТА НЕ НАЧИСЛЕНА")
	var unlock_note := ""
	if int(res.get("unlocked_new", 0)) > 0:
		unlock_note = Loc.t("\nОТКРЫТ НОВЫЙ ЗАКАЗ! ПРОВЕРЬ «ЗАКАЗЫ» В ХАБЕ.")
	var best := profile.contract_best_stars(world.map_id)
	var pay_line := ""
	if is_sandbox:
		pay_line = Loc.t("ВЫПЛАТА: $0 · ПЕСОЧНИЦА — СВОБОДНАЯ ИГРА БЕЗ КОНТРАКТА И НАЧИСЛЕНИЙ")
	elif bool(res.get("aborted", false)):
		pay_line = Loc.t("ВЫПЛАТА: $0 · СТРИМ ПРЕРВАН")
	elif success:
		pay_line = Loc.t("ВЫПЛАТА ЗА КОНТРАКТ: $%s = СТАВКА $%s + КЛИПЫ $%s (%d × $%s × ×%.2f) + РЕКЛАМА $%s + ГОЛОСОВАНИЯ $%s") % [
			UITheme.format_money(int(res.get("total_payout", 0))),
			UITheme.format_money(int(res.get("contract_payout", 0))),
			UITheme.format_money(int(res.get("clip_bonus", 0))),
			int(res.get("clips", 0)), UITheme.format_money(int(res.get("clip_base", 0)) / maxi(1, int(res.get("clips", 0)))),
			float(res.get("clip_editor_mult", 1.0)), UITheme.format_money(int(res.get("ad_bonus", 0))),
			UITheme.format_money(int(res.get("vote_bonus", 0)))]
	else:
		var ins_pay := int(res.get("insurance_payout", 0))
		if ins_pay > 0:
			pay_line = Loc.t("ВЫПЛАТА: $%s · СТРАХОВКА СТРИМЕРА ВЫПЛАТИЛА %d%% БАЗОВОЙ СТАВКИ") % [UITheme.format_money(ins_pay), int(round(profile.insurance_rate() * 100.0))]
		else:
			pay_line = Loc.t("ВЫПЛАТА: $0 · КОНТРАКТ НЕ ВЫПОЛНЕН")
	var mode_line := ""
	if _daily_mode:
		mode_line = Loc.t("\nРЕЖИМ: ЕЖЕДНЕВНЫЙ КОНТРАКТ · %s") % _daily_title
	elif is_sandbox:
		mode_line = Loc.t("\nРЕЖИМ: ПЕСОЧНИЦА · %s") % Loc.t(str(res.get("title", "")))
	# Особое условие заказа: статус, бонус к ставке.
	var special_line := ""
	if not is_sandbox and not _daily_mode and not bool(res.get("aborted", false)):
		var spx := ProfileData.contract_special(world.map_id)
		if not spx.is_empty():
			var sp_done := bool(res.get("special_done", false)) and success
			var sp_txt := _special_status_text(world.map_id, sp_done)
			if sp_done:
				special_line = Loc.t("\nОСОБОЕ УСЛОВИЕ · %s · БОНУС +$%s (15%% СТАВКИ)") % [sp_txt, UITheme.format_money(int(res.get("special_bonus", 0)))]
			else:
				special_line = Loc.t("\nОСОБОЕ УСЛОВИЕ · %s") % sp_txt
	# Новые достижения, открытые этим эфиром.
	var ach_ids = res.get("new_achievements", [])
	var ach_line := ""
	if ach_ids is Array:
		for aid in ach_ids:
			ach_line += Loc.t("\n★ НОВОЕ ДОСТИЖЕНИЕ: %s — %s") % [Loc.t(Achievements.title(str(aid))), Loc.t(Achievements.desc(str(aid)))]
		if not (ach_ids as Array).is_empty():
			Sfx.play("story_pop", -3.0)
	_end_info.text = Loc.t("КАРТА: %s · КОНТРАКТ «%s»%s%s\n\nЦЕЛЬ ПО РАЗРУШЕНИЮ: %d%% / %d%%   ·   ПИК ЗРИТЕЛЕЙ: %d / %d\nЗАДАНИЙ ВЫПОЛНЕНО: %d / %d (ПРОВАЛЕНО: %d)   ·   КЛИПЫ: %d   ·   ВРЕМЯ: %s (НОРМА %s)\nДОНАТЫ В ЭФИРЕ: $%s   ·   РЕКЛАМА: $%s\n%s\nЗВЁЗДЫ ЗА СТРИМ: %d / 3   ·   ЛУЧШИЙ РЕЗУЛЬТАТ: %s\nБАЛАНС ПОСЛЕ ВЫПЛАТЫ: $%s%s%s%s%s") % [
		loc_map_name, Loc.t(str(res.get("title", ""))), mode_line, why,
		prog, int(round(float(res.get("goal_progress", 0.0)))),
		int(res.get("peak_viewers", 0)), int(res.get("goal_viewers", 0)),
		int(res.get("tasks", 0)), int(res.get("goal_tasks", 0)), int(res.get("failed_tasks", 0)),
		int(res.get("clips", 0)), stream.format_time(stream.elapsed), stream.format_time(float(res.get("par_time", 0.0))),
		UITheme.format_money(stream.money), UITheme.format_money(stream.ad_money),
		pay_line,
		stars, ContractRun.stars_text(best),
		UITheme.format_money(profile.money), unlock_note, "" if (success or is_sandbox or bool(res.get("aborted", false))) else Loc.t("\nПРОДОЛЖИ СТРИМ, ЧТОБЫ ДОБИТЬ ЦЕЛЬ И ПОЛУЧИТЬ ВЫПЛАТУ ПРИ СЛЕДУЮЩЕЙ ПОПЫТКЕ."),
		special_line, ach_line,
	]
	var pending := str(res.get("pending_scene", ""))
	if success and world.map_id == "tower" and not _daily_mode and not is_sandbox:
		_end_continue.text = Loc.t("ФИНАЛ ИСТОРИИ ▶")
	elif pending != "":
		_end_continue.text = Loc.t("ДАЛЕЕ ▶")
	else:
		_end_continue.text = Loc.t("ПРОДОЛЖИТЬ СТРИМ")


func _continue_after_end() -> void:
	if state != State.END:
		return
	if bool(_last_contract_result.get("success", false)) and world != null and world.map_id == "tower" and not _daily_mode and not _sandbox_mode:
		_show_finale()
		return
	var pending := str(_last_contract_result.get("pending_scene", ""))
	if pending != "" and not _sandbox_mode and not _daily_mode:
		# Сначала радиосцена, затем — сюжетный хаб.
		_round_active = false
		end_root.visible = false
		_show_story(pending, Callable(self, "_return_to_story_hub_after_scene"))
		return
	get_tree().paused = false
	end_root.visible = false
	finale_root.visible = false
	hud.visible = not _sandbox_mode
	if sandbox_ui != null:
		sandbox_ui.visible = _sandbox_mode
		sandbox_ui.set_active(_sandbox_mode)
	state = State.PLAYING
	player.set_controls(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.set_paused(false)
	Sfx.play("ui_click")


## Финал истории: сначала сюжетные слайды-титры (StoryOverlay), затем — итоговая панель кампании.
func _show_finale() -> void:
	end_root.visible = false
	_show_story("finale", Callable(self, "_show_finale_panel"))


func _show_finale_panel() -> void:
	if finale_root == null:
		return
	end_root.visible = false
	finale_root.visible = true
	finale_root.move_to_front()
	get_tree().paused = true
	if _finale_title != null:
		_finale_title.text = Loc.t("ФИНАЛ ИСТОРИИ")
	if _finale_text != null:
		var total_stars := profile.total_contract_stars()
		var ach := Achievements.unlocked_count(profile)
		_finale_text.text = Loc.t("Башня VibeStream Tower разобрана по кубикам в прямом эфире, на глазах у тысяч зрителей. Тот самый парень из съёмной однушки, который начинал с двух зрителей, стал главной звездой платформы.\n\nИТОГИ КАМПАНИИ\n★ Звёзды заказов: %d / 24\n★ Достижения: %d / %d\n★ Пиковый онлайн: %s зрителей\n★ Баланс канала: $%s\n★ Закрыто заказов: %d / 8\n\nНо самое интересное: впереди новые заказы, новые инструменты и новые способы устроить ПЕРЕПОЛОХ В ЭФИРЕ.\n\nСПАСИБО ЗА ИГРУ В STREAM BREAKER!") % [
			total_stars, ach, Achievements.LIST.size(), UITheme.format_money(profile.peak_online), UITheme.format_money(profile.money), ProfileData.ORDER_IDS.size()]
	Sfx.play("task_complete", -2.0, 1.0, 0.02, 0.1)


# ====================================================================== СЮЖЕТНЫЕ СЦЕНЫ И АРХИВ «РАДИО»

func _build_story_overlay() -> void:
	_story_overlay = StoryOverlay.new()
	ui_root.add_child(_story_overlay)
	_story_overlay.finished.connect(_on_story_finished)


func _show_story(id: String, after: Callable = Callable(), archive: bool = false) -> void:
	if _story_overlay == null or not StoryData.has_scene(id):
		if after.is_valid():
			after.call()
		return
	_story_after = after
	if not archive and profile != null:
		profile.mark_scene_seen(id)
		_save_profile()
	_story_overlay.show_scene(id, archive)


func _on_story_finished(_id: String) -> void:
	var cb := _story_after
	_story_after = Callable()
	if cb.is_valid():
		cb.call()


func _return_to_story_hub_after_scene() -> void:
	_show_menu("story")


func _reopen_leaderboard_radio() -> void:
	if _leaderboard_root != null:
		_leaderboard_root.visible = true
		_leaderboard_root.move_to_front()
		_leaderboard_tab = "radio"
		_refresh_leaderboard()


func _open_archive_scene(id: String) -> void:
	if not StoryData.has_scene(id):
		return
	Sfx.play("ui_click")
	if _leaderboard_root != null:
		_leaderboard_root.visible = false
	_show_story(id, Callable(self, "_reopen_leaderboard_radio"), true)


func _return_to_menu() -> void:
	get_tree().paused = false
	Sfx.play("ui_click")
	# Песочница возвращает в свой хаб (без магазина и денег), сюжет — в сюжетный.
	var target := "sandbox" if (_sandbox_mode or _round_mode == "sandbox" or _hub_mode == "sandbox") else "story"
	# Незавершённый стрим при выходе в меню считается прерванным: без выплаты.
	if _round_active and not _stream_finalized:
		_finalize_stream("aborted")
	_round_active = false
	_bank_stream_earnings()
	_show_menu(target)


func _begin_ad() -> void:
	if state != State.PLAYING or _sandbox_mode or not Monetization.can_watch_ad():
		return
	if _ads_this_stream >= Monetization.REWARD_AD_MAX_PER_STREAM:
		if stream != null:
			stream.toast_requested.emit("ЛИМИТ РЕКЛАМЫ НА СТРИМ ИСЧЕРПАН (%d)" % Monetization.REWARD_AD_MAX_PER_STREAM, Color("#ff8a8a"))
		return
	state = State.AD
	_ad_skin_pending = ""
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player != null:
		player.set_controls(false)
	hud.visible = false
	if _ad_reward_label != null:
		_ad_reward_label.text = "НАГРАДА: +$%d К ВЫПЛАТЕ КОНТРАКТА (ДО %d РАЗ ЗА СТРИМ)" % [Monetization.REWARD_AD_BONUS, Monetization.REWARD_AD_MAX_PER_STREAM]
	ad_root.visible = true
	_ad_total = Monetization.REWARD_AD_DURATION
	_ad_time_left = _ad_total
	_ad_bar.set_value(0.0)
	_ad_time_label.text = "ОСТАЛОСЬ %.1fс" % _ad_time_left
	Sfx.set_paused(true)
	Sfx.stop_loops()
	Monetization.begin_rewarded_ad()


func _process_ad(delta: float) -> void:
	_ad_time_left -= delta
	var k := clampf(1.0 - _ad_time_left / _ad_total, 0.0, 1.0)
	_ad_bar.set_value(k)
	_ad_time_label.text = "ОСТАЛОСЬ %.1fс" % maxf(0.0, _ad_time_left)
	if _ad_time_left <= 0.0:
		_finish_ad()


func _finish_ad() -> void:
	Monetization.finish_rewarded_ad()
	ad_root.visible = false
	if _ad_skin_pending != "":
		# Реклама из магазина скинов: выдаём обычный «праздничный» скин и надеваем его.
		var sid := _ad_skin_pending
		_ad_skin_pending = ""
		get_tree().paused = false
		state = State.MENU
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var sd: Dictionary = ToolSkins.skin(sid)
		if not sd.is_empty() and profile.grant_ad_skin(sid):
			profile.equip_skin(sid)
			_grant_skin_unlocks(false)
			_save_profile()
			_shop_sel_tool = str(sd.get("tool", _shop_sel_tool))
			_shop_sel_skin = sid
			_skin_msg("РЕКЛАМА ПРОСМОТРЕНА: СКИН «%s» ПОЛУЧЕН И НАДЕТ!" % str(sd["name"]), UITheme.CYAN)
			_show_system_toast("РЕКЛАМА ПРОСМОТРЕНА: СКИН «%s» ПОЛУЧЕН!" % str(sd["name"]), UITheme.CYAN)
			Sfx.play("coin", -3.0, 1.0, 0.05, 0.05)
		_refresh_shop()
		_refresh_hub()
		return
	_ads_this_stream += 1
	get_tree().paused = false
	state = State.PLAYING
	hud.visible = true
	player.set_controls(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.set_paused(false)
	stream.add_ad_reward(int(round(float(Monetization.REWARD_AD_BONUS) * profile.ad_boost_mult())))


# ====================================================================== ЦИКЛ

func _ensure_sys_toast() -> void:
	if _sys_toast != null and is_instance_valid(_sys_toast):
		return
	_sys_toast = Label.new()
	_sys_toast.name = "SystemToast"
	_sys_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sys_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sys_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sys_toast.add_theme_font_size_override("font_size", 22)
	_sys_toast.add_theme_color_override("font_outline_color", Color(0.0, 0.02, 0.05, 0.92))
	_sys_toast.add_theme_constant_override("outline_size", 8)
	_sys_toast.position = Vector2(140, 16)
	_sys_toast.size = Vector2(1000, 44)
	_sys_toast.z_index = 200
	_sys_toast.visible = false
	ui_root.add_child(_sys_toast)


func _show_system_toast(text: String, color: Color = UITheme.YELLOW) -> void:
	_ensure_sys_toast()
	_sys_toast.text = text
	_sys_toast.add_theme_color_override("font_color", color)
	_sys_toast.modulate.a = 1.0
	_sys_toast.visible = true
	_sys_toast_t = 2.0


func _update_system_toast(delta: float) -> void:
	if _sys_toast == null or not is_instance_valid(_sys_toast) or not _sys_toast.visible:
		return
	_sys_toast_t -= delta
	if _sys_toast_t <= 0.0:
		_sys_toast.visible = false
	else:
		_sys_toast.modulate.a = clampf(_sys_toast_t / 0.45, 0.0, 1.0)


func _toggle_audio_mute() -> void:
	if not Sfx.has_method("toggle_master_mute"):
		return
	var muted: bool = Sfx.toggle_master_mute()
	if profile != null:
		if muted:
			if float(profile.settings.get("master", 1.0)) > 0.001:
				_mute_restore_master = float(profile.settings.get("master", 1.0))
			profile.settings["master"] = 0.0
		else:
			profile.settings["master"] = _mute_restore_master if _mute_restore_master > 0.001 else 0.8
		_save_profile()
	if profile != null and AudioServer.get_bus_index("Master") >= 0:
		var mv := float(profile.settings.get("master", 1.0))
		AudioServer.set_bus_volume_db(0, linear_to_db(mv) if mv > 0.001 else -80.0)
	if _mute_check != null:
		_mute_check.set_pressed_no_signal(muted)
	_show_system_toast("ЗВУК ВЫКЛЮЧЕН · M — ВКЛЮЧИТЬ" if muted else "ЗВУК ВКЛЮЧЁН · M — ВЫКЛЮЧИТЬ", UITheme.YELLOW if muted else UITheme.GREEN)


func _process(delta: float) -> void:
	_update_system_toast(delta)
	_update_plane_overlay(delta)
	if state == State.MENU:
		if _hub_mode == "landing":
			_process_landing(delta)
			_update_menu_camera(delta)
		else:
			_update_menu_camera(delta)
			if _hub_stream_button != null:
				_hub_stream_button.modulate = Color(1.0, 1.0, 1.0, 1.0).lerp(Color(1.0, 0.9, 0.97, 1.0), 0.5 + 0.5 * sin(_menu_time * 2.6))
	elif state == State.AD:
		_process_ad(delta)
	elif state == State.PLAYING:
		if not _sandbox_mode:
			if stream != null and profile != null:
				profile.record_peak(int(round(stream.peak_viewers)))
			var vtv: VoxelWorld = world.target_voxel() if world != null else null
			if not _victory_shown and vtv != null and vtv.is_fully_destroyed():
				# VIBE-747 в падении и первые секунды после крушения не обрываем сцену экраном победы:
				# сначала падение и разлёт обломков, потом итоги.
				var hold_crash: bool = world != null and world.map_id == "boeing" and (world.plane_state == "falling" or (world.plane_state == "crashed" and world.plane_time < 2.8))
				if not hold_crash:
					_victory_shown = true
					_show_end_screen(true)
	elif state == State.DEAD:
		_process_death_overlay(delta)
	elif state == State.TUTORIAL:
		_tutorial_process(delta)
	elif state == State.PROLOGUE:
		if _pro_caption != null and _pro_caption.modulate.a < 1.0:
			_pro_caption.modulate.a = minf(1.0, _pro_caption.modulate.a + delta * 4.5)
	_update_fps_label(delta)


## Камера хаба: в центре — 3D-моделька стримера, позади — выбранный дом; лёгкое покачивание.
func _update_menu_camera(delta: float, snap: bool = false) -> void:
	_menu_time += delta * 0.32
	if world == null:
		return
	if _hub_mode == "landing":
		if _menu_demo == null or not _menu_demo.active:
			return
		if start_root != null:
			start_root.visible = true
		var d_target: Vector3 = _menu_demo.cam_base + Vector3(sin(_menu_time * 0.55) * 1.0, sin(_menu_time * 0.8 + 0.3) * 0.2, cos(_menu_time * 0.5) * 0.55)
		var d_look: Vector3 = _menu_demo.cam_look
		if snap or _cam_snap:
			_cam_snap = false
			_hub_cam_pos = d_target
			_hub_look = d_look
		else:
			var dk := 1.0 - exp(-delta * 2.4)
			_hub_cam_pos = _hub_cam_pos.lerp(d_target, dk)
			_hub_look = _hub_look.lerp(d_look, dk)
		menu_cam.fov = _menu_demo.cam_fov
		menu_cam.h_offset = _menu_demo.cam_h_offset
		var sh: float = _menu_demo.shake * 0.16
		var t_ms := float(Time.get_ticks_msec())
		menu_cam.global_position = _hub_cam_pos + Vector3(sin(t_ms * 0.061) * sh, cos(t_ms * 0.083) * sh, 0.0)
		if _hub_cam_pos.distance_to(_hub_look) > 0.2:
			menu_cam.look_at(_hub_look, Vector3.UP)
		if _menu_streamer != null:
			_menu_streamer.visible = false
		return
	menu_cam.h_offset = 0.0
	var st: Dictionary = GameWorld.HUB_SETTINGS.get(world.map_id, GameWorld.HUB_SETTINGS["house2"])
	var streamer_pos: Vector3 = st["streamer_pos"]
	var cam_base: Vector3 = st["cam_pos"]
	var look: Vector3 = st["look"]
	# У карт с высокими зданиями (финальная башня) — свой угол обзора камеры хаба.
	menu_cam.fov = float(st.get("fov", 58.0))
	if _menu_streamer != null:
		_menu_streamer.position = streamer_pos
		_menu_streamer.visible = state == State.MENU and _hub_mode != "landing"
	var target_pos := cam_base + Vector3(sin(_menu_time * 0.75) * 0.55, sin(_menu_time * 1.1 + 0.4) * 0.07, cos(_menu_time * 0.6) * 0.18)
	if snap or _cam_snap:
		_cam_snap = false
		_hub_cam_pos = target_pos
		_hub_look = look
	else:
		var k := 1.0 - exp(-delta * 3.0)
		_hub_cam_pos = _hub_cam_pos.lerp(target_pos, k)
		_hub_look = _hub_look.lerp(look, k)
	menu_cam.global_position = _hub_cam_pos
	if _hub_cam_pos.distance_to(_hub_look) > 0.2:
		menu_cam.look_at(_hub_look, Vector3.UP)


func _on_pad_device_changed(_using_pad: bool) -> void:
	_refresh_pad_hints()


func _on_pad_family_changed(_fam: String) -> void:
	_refresh_pad_hints()


## Регистрирует RichTextLabel-подсказку с двумя вариантами: клавиатура / иконки геймпада.
func _pad_hint_text(rtl: RichTextLabel, kb: String, pad: String) -> void:
	PadHint.apply(rtl, kb, pad)
	_pad_rich_hints.append({"rtl": rtl, "kb": kb, "pad": pad})


func _refresh_pad_hints() -> void:
	var alive: Array = []
	for it in _pad_rich_hints:
		var rtl: RichTextLabel = it.get("rtl", null) as RichTextLabel
		if rtl == null or not is_instance_valid(rtl):
			continue
		PadHint.apply(rtl, str(it.get("kb", "")), str(it.get("pad", "")))
		alive.append(it)
	_pad_rich_hints = alive


## Можно ли сейчас управлять интерфейсом с геймпада (фокус по кнопкам, легенда внизу).
func pad_ui_mode() -> bool:
	if _capture_action != "":
		return false
	if _story_overlay != null and _story_overlay.is_open():
		return true
	if settings_root != null and settings_root.visible:
		return true
	if state == State.PLAYING:
		if _moment_view:
			# Осмотр момента: летаем в noclip (A/B — вверх/вниз), легенда меню не нужна.
			return false
		if sandbox_ui != null and sandbox_ui.is_menu_open():
			return true
		return false
	if state == State.TUTORIAL or state == State.AD:
		return false
	return true


## Переключение вкладок с геймпада: R1/RB (dir=+1) и L1/LB (dir=-1), а также R2/L2.
## Возвращает true, если вкладка действительно переключена.
func pad_tab_step(dir: int) -> bool:
	if _capture_action != "":
		return false
	if settings_root != null and settings_root.visible:
		var order := ["graphics", "audio", "controls", "interface", "language"]
		var idx := order.find(_settings_tab)
		if idx < 0:
			idx = 0
		else:
			idx = posmod(idx + dir, order.size())
		_settings_set_tab(order[idx])
		return true
	if shop_root != null and shop_root.visible:
		if _shop_keys_root != null and _shop_keys_root.visible:
			return false
		var sorder := ["tools", "streamers", "skins"]
		var sidx := sorder.find(_shop_tab)
		if sidx < 0:
			sidx = 0
		_shop_set_tab(str(sorder[posmod(sidx + dir, sorder.size())]))
		return true
	if _leaderboard_root != null and _leaderboard_root.visible:
		var lorder := ["records", "achievements", "radio"]
		var lidx := lorder.find(_leaderboard_tab)
		if lidx < 0:
			lidx = 0
		else:
			lidx = posmod(lidx + dir, lorder.size())
		_leaderboard_set_tab(lorder[lidx])
		return true
	return false


## Сенсорная кнопка «Пауза/Меню»: в игре — пауза (или выход из осмотра/меню), в обучении/прологе — как Esc.
func touch_pause() -> void:
	if state == State.PLAYING:
		if _moment_view:
			_exit_moment_view()
		elif sandbox_ui != null and sandbox_ui.is_menu_open():
			sandbox_ui.close_menu()
		else:
			_pause_game()
	elif state == State.TUTORIAL or state == State.PROLOGUE:
		_cancel_step()


## Закрыть верхний экран / вернуться назад (Esc, B на геймпаде, Back/View).
func _cancel_step() -> void:
	if state == State.PLAYING:
		if _moment_view:
			_exit_moment_view()
		elif sandbox_ui != null and sandbox_ui.is_menu_open():
			sandbox_ui.close_menu()
		else:
			_pause_game()
	elif state == State.PAUSED:
		if settings_root != null and settings_root.visible:
			_close_settings()
		else:
			_resume_game()
	elif state == State.DEAD and _death_t > 0.8:
		_return_to_menu()
	elif state == State.PROLOGUE:
		_finish_prologue()
	elif state == State.TUTORIAL:
		_finish_tutorial()
	elif state == State.MENU:
		if _shop_keys_root != null and _shop_keys_root.visible:
			_close_shop_keyboard()
		elif briefing_root != null and briefing_root.visible:
			_close_briefing()
		elif upgrades_root != null and upgrades_root.visible:
			_close_upgrades()
		elif _leaderboard_root != null and _leaderboard_root.visible:
			_close_leaderboard()
		elif settings_root != null and settings_root.visible:
			_close_settings()
		elif reset_root != null and reset_root.visible:
			_close_reset_confirm()
		elif shop_root != null and shop_root.visible:
			_close_shop()
		elif map_select_root != null and map_select_root.visible:
			_close_map_select()
		elif help_root.visible:
			help_root.visible = false
			Sfx.play("ui_click")
		elif _hub_mode != "landing":
			# Esc в хабе возвращает на главный экран выбора режима.
			_show_landing()


func _unhandled_input(event: InputEvent) -> void:
	if _autotest_lock_real_input:
		return
	# 1) Захват клавиши/кнопки мыши для переназначения (вкладка «УПРАВЛЕНИЕ»).
	if _capture_action != "":
		if event is InputEventKey:
			var ck := event as InputEventKey
			if ck.pressed and not ck.echo:
				if ck.keycode == KEY_ESCAPE:
					_cancel_capture()
				else:
					_try_bind_event(_capture_action, event)
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton:
			var cmb := event as InputEventMouseButton
			if cmb.pressed:
				_try_bind_event(_capture_action, event)
				get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton:
			var cjb := event as InputEventJoypadButton
			if cjb.pressed and (cjb.button_index == JOY_BUTTON_B or cjb.button_index == JOY_BUTTON_BACK):
				_cancel_capture()
				get_viewport().set_input_as_handled()
		return
	# 2) Сюжетная сцена поверх всего: клавиатура и геймпад.
	if _story_overlay != null and _story_overlay.is_open():
		if event is InputEventKey:
			var sk := event as InputEventKey
			if sk.pressed and not sk.echo:
				if sk.keycode == KEY_ESCAPE:
					_story_overlay.close()
					get_viewport().set_input_as_handled()
				elif sk.keycode == KEY_LEFT or sk.keycode == KEY_BACKSPACE:
					_story_overlay.prev()
					get_viewport().set_input_as_handled()
				elif sk.keycode == KEY_SPACE or sk.keycode == KEY_ENTER or sk.keycode == KEY_KP_ENTER or sk.keycode == KEY_RIGHT:
					_story_overlay.next()
					get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton:
			var sjb := event as InputEventJoypadButton
			if sjb.pressed:
				if sjb.button_index == JOY_BUTTON_B:
					_story_overlay.close()
					get_viewport().set_input_as_handled()
				else:
					# Если фокус на кнопке оверлея, A уже нажал её (не дублируем листание).
					var sfo := get_viewport().gui_get_focus_owner()
					var on_btn: bool = sfo != null and _story_overlay.is_ancestor_of(sfo) and sfo is BaseButton
					if not on_btn:
						if sjb.button_index == JOY_BUTTON_A or sjb.button_index == JOY_BUTTON_DPAD_RIGHT:
							_story_overlay.next()
							get_viewport().set_input_as_handled()
						elif sjb.button_index == JOY_BUTTON_DPAD_LEFT or sjb.button_index == JOY_BUTTON_BACK:
							_story_overlay.prev()
							get_viewport().set_input_as_handled()
		return
	# 3) Системные клавиши: Esc, F11, пролог.
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo:
			if key.keycode == KEY_ESCAPE:
				_cancel_step()
				get_viewport().set_input_as_handled()
				return
			elif key.keycode == KEY_F11:
				_toggle_fullscreen()
				get_viewport().set_input_as_handled()
				return
			elif key.keycode == KEY_M:
				# Быстрый общий mute (шина Master): сохраняется в профиле и показывает подсказку.
				_toggle_audio_mute()
				get_viewport().set_input_as_handled()
				return
			elif state == State.PROLOGUE and (key.keycode == KEY_SPACE or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_RIGHT):
				_prologue_next()
				get_viewport().set_input_as_handled()
				return
			elif state == State.PROLOGUE and (key.keycode == KEY_LEFT or key.keycode == KEY_BACKSPACE):
				_prologue_prev()
				get_viewport().set_input_as_handled()
				return
	# 3b) Геймпад: навигация по экранам (кнопки в меню работают через фокус: D-pad/стик + A + B).
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed:
			var pb := jb.button_index
			if state == State.PROLOGUE:
				var pfo := get_viewport().gui_get_focus_owner()
				var on_pro_btn: bool = pfo != null and prologue_root.is_ancestor_of(pfo) and pfo is BaseButton
				if pb == JOY_BUTTON_A or pb == JOY_BUTTON_DPAD_RIGHT:
					# Фокус на кнопке — A уже нажал её; D-pad двигает фокус, а не листает слайды.
					if not on_pro_btn:
						_prologue_next()
						get_viewport().set_input_as_handled()
					return
				elif pb == JOY_BUTTON_DPAD_LEFT:
					if not on_pro_btn:
						_prologue_prev()
						get_viewport().set_input_as_handled()
					return
				elif pb == JOY_BUTTON_B or pb == JOY_BUTTON_BACK or pb == JOY_BUTTON_START:
					_finish_prologue()
					get_viewport().set_input_as_handled()
					return
			elif state == State.TUTORIAL:
				if pb == JOY_BUTTON_START or pb == JOY_BUTTON_BACK:
					_finish_tutorial()
					get_viewport().set_input_as_handled()
					return
			elif pb == JOY_BUTTON_START:
				if state == State.PLAYING:
					if _moment_view:
						_exit_moment_view()
					elif sandbox_ui != null and sandbox_ui.is_menu_open():
						sandbox_ui.close_menu()
					else:
						_pause_game()
					get_viewport().set_input_as_handled()
					return
				elif state == State.PAUSED:
					_cancel_step()
					get_viewport().set_input_as_handled()
					return
				elif state == State.DEAD and _death_t > 0.8:
					_return_to_menu()
					get_viewport().set_input_as_handled()
					return
			if (pb == JOY_BUTTON_B or pb == JOY_BUTTON_BACK) and state != State.PLAYING and state != State.TUTORIAL:
				if state == State.PAUSED or state == State.MENU:
					_cancel_step()
					get_viewport().set_input_as_handled()
					return
				elif state == State.DEAD and _death_t > 0.8:
					_return_to_menu()
					get_viewport().set_input_as_handled()
					return
				elif state == State.END:
					_return_to_menu()
					get_viewport().set_input_as_handled()
					return
	# 4) Переназначаемые действия (InputMap): голосование, чат, подсказки, реклама.
	# На геймпаде: D-PAD ←/→ — голос, D-PAD ↑ — чат, D-PAD ↓ — реклама, BACK/VIEW — подсказки.
	if state == State.PLAYING and stream != null and not _sandbox_mode:
		if event.is_action_pressed("vote_1"):
			stream.cast_vote(0)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("vote_2"):
			stream.cast_vote(1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("chat") and hud != null and hud.visible:
			hud.toggle_chat()
			get_viewport().set_input_as_handled()
			return
	if state == State.PLAYING and event.is_action_pressed("hints") and hud != null and hud.visible:
		hud.toggle_hints()
		get_viewport().set_input_as_handled()
		return
	if state == State.PLAYING and event.is_action_pressed("ad"):
		_begin_ad()
		get_viewport().set_input_as_handled()
		return


# ====================================================================== UI

func _add_full_rect(parent: Node, node: Control) -> void:
	parent.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _scrim(alpha: float = 0.78, mouse_block: bool = true) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.015, 0.025, 0.05, alpha)
	c.mouse_filter = Control.MOUSE_FILTER_STOP if mouse_block else Control.MOUSE_FILTER_IGNORE
	return c


func _build_post_fx() -> void:
	# Легкая виньетка поверх 3D-сцены, но ПОД интерфейсом (UI живёт на слое 10).
	# Затемняет углы и края кадра холодным сине-чёрным тоном; центр остаётся чистым.
	var layer := CanvasLayer.new()
	layer.name = "PostFX"
	layer.layer = 5
	add_child(layer)
	var rect := ColorRect.new()
	rect.name = "Vignette"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	_add_full_rect(layer, rect)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nrender_mode unshaded;\nuniform float strength : hint_range(0.0, 1.0) = 0.34;\nuniform float inner : hint_range(0.0, 1.5) = 0.58;\nuniform float outer : hint_range(0.5, 2.0) = 1.42;\nuniform vec3 tint : source_color = vec3(0.015, 0.025, 0.05);\nvoid fragment() {\n\tvec2 p = UV * 2.0 - 1.0;\n\tp.x *= 0.94;\n\tfloat r = length(p);\n\tfloat v = smoothstep(inner, outer, r);\n\tv = v * v * (3.0 - 2.0 * v);\n\tCOLOR = vec4(tint, clamp(v * strength, 0.0, 0.85));\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat


func _build_plane_overlay() -> void:
	# Полноэкранный слой под HUD: морозный туман при разгерметизации и строка статуса рейса VIBE-747.
	_plane_overlay_root = Control.new()
	_plane_overlay_root.name = "PlaneOverlay"
	_plane_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, _plane_overlay_root)
	_plane_overlay_root.visible = false
	_decomp_rect = ColorRect.new()
	_decomp_rect.name = "DecompressionFog"
	_decomp_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decomp_rect.color = Color.WHITE
	_add_full_rect(_plane_overlay_root, _decomp_rect)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nrender_mode unshaded;\nuniform float intensity : hint_range(0.0, 1.0) = 0.0;\nuniform vec3 tint : source_color = vec3(0.82, 0.9, 1.0);\nvoid fragment() {\n\tvec2 p = UV * 2.0 - 1.0;\n\tp.x *= 0.9;\n\tfloat r = length(p);\n\tfloat edge = smoothstep(0.25, 1.35, r);\n\tfloat streak = 0.5 + 0.5 * sin((UV.x * 7.0 + UV.y * 3.0) * 6.2831 + TIME * 7.5 + sin(UV.y * 21.0 + TIME * 1.7) * 2.0);\n\tfloat veil = 0.07 + edge * edge * 0.68 + streak * 0.08 * edge;\n\tCOLOR = vec4(tint, clamp(veil * intensity, 0.0, 0.86));\n}\n"
	_decomp_mat = ShaderMaterial.new()
	_decomp_mat.shader = sh
	_decomp_rect.material = _decomp_mat
	_decomp_rect.visible = false
	_plane_panel = PanelContainer.new()
	_plane_panel.name = "PlanePanel"
	_plane_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plane_panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.035, 0.055, 0.1, 0.93), Color(0.42, 0.74, 1.0, 0.85), 2))
	_plane_overlay_root.add_child(_plane_panel)
	_plane_panel.anchor_left = 0.5
	_plane_panel.anchor_right = 0.5
	_plane_panel.anchor_top = 0.0
	_plane_panel.anchor_bottom = 0.0
	_plane_panel.offset_left = -330.0
	_plane_panel.offset_right = 330.0
	_plane_panel.offset_top = 92.0
	_plane_panel.offset_bottom = 146.0
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plane_panel.add_child(pv)
	_plane_status_label = UITheme.label("", 8, Color(0.8, 0.9, 1.0), 2)
	_plane_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plane_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	pv.add_child(_plane_status_label)
	_decomp_label = UITheme.label("", 10, UITheme.RED, 3)
	_decomp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_decomp_label.text = "!!! РАЗГЕРМЕТИЗАЦИЯ КАБИНЫ · ДАВЛЕНИЕ ПАДАЕТ !!!"
	_decomp_label.visible = false
	pv.add_child(_decomp_label)


func _update_plane_overlay(_delta: float) -> void:
	if _plane_overlay_root == null:
		return
	var show := world != null and world.map_id == "boeing" and state == State.PLAYING and not _sandbox_mode and not _showcase_active
	_plane_overlay_root.visible = show
	if not show:
		return
	_plane_status_label.text = world.plane_status_text()
	var active_decomp: bool = world.is_decompression_active()
	_decomp_rect.visible = active_decomp
	_decomp_label.visible = active_decomp
	if active_decomp:
		var dt: float = world.decompression_time
		var inten := 0.72 * exp(-dt * 1.35) + 0.26 + 0.07 * sin(Time.get_ticks_msec() * 0.007)
		if world.plane_state == "crashed":
			inten *= 0.3
		_decomp_mat.set_shader_parameter("intensity", clampf(inten, 0.0, 1.0))
		_decomp_label.modulate.a = 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.012)
	else:
		_decomp_mat.set_shader_parameter("intensity", 0.0)


func _build_ui() -> void:
	_build_post_fx()
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)
	ui_root = Control.new()
	ui_root.name = "UIRoot"
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_layer, ui_root)

	# 3D-сцена пролога (живые воксельные диорамы) и 3D-моделька стримера для хаба.
	_pro_stage = PrologueStage.new()
	_pro_stage.name = "PrologueStage"
	add_child(_pro_stage)
	_menu_streamer = MenuStreamer.new()
	_menu_streamer.name = "MenuStreamer"
	# В обоих хабах (сюжет и песочница) персонаж стоит прямо на земле — без подиума.
	_menu_streamer.set_platform_visible(false)
	add_child(_menu_streamer)
	_menu_streamer.visible = false

	_build_menu()
	_build_start_screen()
	_build_map_select()
	_build_shop()
	_build_plane_overlay()
	hud = GameHud.new()
	hud.name = "HUD"
	# Кнопки HUD (реклама/чат) не должны получать фокус геймпада: A — прыжок, а не клик по ним.
	hud.set_meta("pad_no_focus", true)
	_add_full_rect(ui_root, hud)
	hud.visible = false
	hud.set_stream(stream)
	hud.ad_requested.connect(_begin_ad)
	tutorial_hud = TutorialHud.new()
	tutorial_hud.name = "TutorialHud"
	_add_full_rect(ui_root, tutorial_hud)
	tutorial_hud.visible = false
	tutorial_hud.skip_requested.connect(_finish_tutorial)
	tutorial_hud.continue_requested.connect(_finish_tutorial)
	sandbox_ui = SandboxUi.new()
	sandbox_ui.name = "SandboxUi"
	_add_full_rect(ui_root, sandbox_ui)
	sandbox_ui.visible = false
	sandbox_ui.moment_record_requested.connect(_on_sandbox_record_moment)
	sandbox_ui.moment_open_requested.connect(_on_sandbox_moment_open)
	sandbox_ui.moment_exit_requested.connect(_exit_moment_view)
	_build_pause()
	_build_end()
	_build_dead()
	_build_ad()
	_build_help()
	_build_reset()
	_build_briefing()
	_build_settings()
	_build_upgrades()
	_build_leaderboard()
	_build_finale()
	_build_prologue()
	_build_loading()
	_build_story_overlay()
	_build_colorblind_layer()


# ====================================================================== ПРОКАЧКА КАНАЛА (ПОСТОЯННЫЕ УЛУЧШЕНИЯ)

func _build_upgrades() -> void:
	upgrades_root = Control.new()
	upgrades_root.name = "Upgrades"
	upgrades_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, upgrades_root)
	upgrades_root.visible = false
	_add_full_rect(upgrades_root, _scrim(0.84, true))
	var center := CenterContainer.new()
	_add_full_rect(upgrades_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.06, 0.105, 0.98), UITheme.CYAN, 3))
	panel.custom_minimum_size = Vector2(1040, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	head.add_child(UITheme.label("ПРОКАЧКА КАНАЛА", 22, UITheme.CYAN, 4))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_upgrades_money_label = UITheme.label("БАЛАНС: $0", 11, Color(0.36, 0.95, 0.55), 3)
	_upgrades_money_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_upgrades_money_label)
	var sub := UITheme.label("УЛУЧШЕНИЯ ДЕЙСТВУЮТ НА ВСЕ СТРИМЫ И СОХРАНЯЮТСЯ МЕЖДУ ЗАКАЗАМИ.", 8, UITheme.MUTED, 3)
	v.add_child(sub)
	_upgrades_box = GridContainer.new()
	_upgrades_box.columns = 2
	_upgrades_box.add_theme_constant_override("h_separation", 12)
	_upgrades_box.add_theme_constant_override("v_separation", 12)
	v.add_child(_upgrades_box)
	_upgrade_cards.clear()
	for u in ProfileData.UPGRADES:
		var uid := str(u["id"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.style(Color(0.06, 0.075, 0.135, 0.96), Color(1, 1, 1, 0.14), 2, 0, 0, 14, 10, 14, 10))
		card.custom_minimum_size = Vector2(496, 0)
		_upgrades_box.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		cv.add_child(top)
		top.add_child(UITheme.label(str(u["name"]), 13, UITheme.YELLOW, 3))
		var tag := UITheme.label(str(u["tag"]), 7, UITheme.PINK, 2)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(tag)
		var lvl := UITheme.label("", 9, UITheme.CYAN, 2)
		lvl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lvl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(lvl)
		var desc := UITheme.label(str(u["desc"]), 8, Color(0.84, 0.88, 0.95), 0)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(460, 0)
		cv.add_child(desc)
		var perk := UITheme.label(str(u["perk"]), 8, Color(0.64, 0.93, 0.72), 2)
		perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		perk.custom_minimum_size = Vector2(460, 0)
		cv.add_child(perk)
		var btn := UITheme.make_button("КУПИТЬ", 9, UITheme.CYAN, 14, 8)
		btn.custom_minimum_size = Vector2(0, 38)
		btn.pressed.connect(_buy_upgrade.bind(uid))
		cv.add_child(btn)
		_upgrade_cards[uid] = {"level": lvl, "btn": btn, "perk": perk}
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", 14)
	v.add_child(foot)
	var close := UITheme.make_button("ЗАКРЫТЬ", 11, UITheme.PINK, 24, 12)
	close.custom_minimum_size = Vector2(240, 46)
	close.pressed.connect(_close_upgrades)
	foot.add_child(close)


func _open_upgrades() -> void:
	if state != State.MENU or upgrades_root == null:
		return
	_refresh_upgrades()
	upgrades_root.visible = true
	upgrades_root.move_to_front()
	Sfx.play("ui_click")


func _close_upgrades() -> void:
	if upgrades_root != null:
		upgrades_root.visible = false
	_save_profile()
	_refresh_hub()
	Sfx.play("ui_click")


func _refresh_upgrades() -> void:
	if upgrades_root == null or profile == null:
		return
	_upgrades_money_label.text = "БАЛАНС: $%s" % UITheme.format_money(profile.money)
	for u in ProfileData.UPGRADES:
		var uid := str(u["id"])
		if not _upgrade_cards.has(uid):
			continue
		var card: Dictionary = _upgrade_cards[uid]
		var lvl := profile.upgrade_level(uid)
		var maxlvl := int(u.get("max_level", 3))
		(card["level"] as Label).text = "УРОВЕНЬ %d / %d" % [lvl, maxlvl]
		var btn: Button = card["btn"]
		var cost := profile.next_channel_upgrade_cost(uid)
		if cost < 0:
			_set_shop_btn(btn, "МАКС. УРОВЕНЬ", false, Color(0.62, 0.92, 0.72, 0.9))
		elif profile.money < cost:
			_set_shop_btn(btn, "КУПИТЬ  $%s" % UITheme.format_money(cost), false, Color(1.0, 0.66, 0.5, 0.85))
		else:
			_set_shop_btn(btn, "КУПИТЬ  $%s" % UITheme.format_money(cost), true)


func _buy_upgrade(uid: String) -> void:
	if profile == null or not profile.buy_channel_upgrade(uid):
		Sfx.play("task_fail", -10.0, 1.2, 0.0, 0.08)
		return
	Sfx.play("coin", -3.0, 0.95, 0.05, 0.05)
	_save_profile()
	_refresh_upgrades()
	_refresh_hub()


# ====================================================================== РЕКОРДЫ И ЛОКАЛЬНЫЙ ЛИДЕРБОРД

const LEADERBOARD_TABS := [
	["records", "РЕКОРДЫ", Color("#4de8ff")],
	["achievements", "ДОСТИЖЕНИЯ", Color("#62f58f")],
	["radio", "РАДИО", Color("#ff4d8d")],
]


func _build_leaderboard() -> void:
	_leaderboard_root = Control.new()
	_leaderboard_root.name = "Leaderboard"
	_leaderboard_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, _leaderboard_root)
	_leaderboard_root.visible = false
	_add_full_rect(_leaderboard_root, _scrim(0.84, true))
	var center := CenterContainer.new()
	_add_full_rect(_leaderboard_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.055, 0.1, 0.98), UITheme.YELLOW, 3))
	panel.custom_minimum_size = Vector2(960, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := UITheme.label("РЕКОРДЫ, ДОСТИЖЕНИЯ И РАДИО", 22, UITheme.YELLOW, 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var tabs_row := HBoxContainer.new()
	tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs_row.add_theme_constant_override("separation", 10)
	v.add_child(tabs_row)
	_leaderboard_tabs.clear()
	for tab in LEADERBOARD_TABS:
		var tb := UITheme.make_button(str(tab[1]), 9, tab[2], 18, 9)
		tb.custom_minimum_size = Vector2(270, 40)
		tb.pressed.connect(_leaderboard_set_tab.bind(str(tab[0])))
		tabs_row.add_child(tb)
		_leaderboard_tabs[str(tab[0])] = tb
	_leaderboard_note = UITheme.label("", 8, Color(0.72, 0.9, 0.95), 2)
	_leaderboard_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_leaderboard_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_leaderboard_note.custom_minimum_size = Vector2(890, 0)
	v.add_child(_leaderboard_note)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(900, 390)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	v.add_child(scroll)
	_leaderboard_list = VBoxContainer.new()
	_leaderboard_list.add_theme_constant_override("separation", 4)
	_leaderboard_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_leaderboard_list)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(foot)
	var close := UITheme.make_button("ЗАКРЫТЬ", 11, UITheme.PINK, 24, 12)
	close.custom_minimum_size = Vector2(220, 46)
	close.pressed.connect(_close_leaderboard)
	foot.add_child(close)


func _leaderboard_set_tab(tab: String) -> void:
	_leaderboard_tab = tab
	Sfx.play("ui_click")
	_refresh_leaderboard()


func _open_leaderboard() -> void:
	if state != State.MENU or _leaderboard_root == null:
		return
	_refresh_leaderboard()
	_leaderboard_root.visible = true
	_leaderboard_root.move_to_front()
	Sfx.play("ui_click")


func _close_leaderboard() -> void:
	if _leaderboard_root != null:
		_leaderboard_root.visible = false
	Sfx.play("ui_click")


func _leaderboard_reason() -> String:
	var today := ProfileData.today_string()
	if profile.daily_date == today and profile.daily_stars > 0:
		return Loc.t("Сегодняшний ежедневный контракт уже закрыт: %s (лучшая выплата $%s).") % [ContractRun.stars_text(profile.daily_stars), UITheme.format_money(profile.daily_best_payout)]
	return Loc.t("Сегодняшний ежедневный контракт ещё не закрыт — загляни в «ЕЖЕДНЕВНЫЙ».")


func _refresh_leaderboard() -> void:
	if _leaderboard_list == null or profile == null:
		return
	for ch in _leaderboard_list.get_children():
		_leaderboard_list.remove_child(ch)
		ch.queue_free()
	# Стиль вкладок: активная — залитая, остальные — призрачные.
	for tab in LEADERBOARD_TABS:
		var tid := str(tab[0])
		var tb: Button = _leaderboard_tabs.get(tid, null) as Button
		if tb == null:
			continue
		if tid == _leaderboard_tab:
			UITheme.style_button(tb, 9, tab[2], 18, 9)
		else:
			UITheme.style_ghost_button(tb, 9, Color(0.82, 0.86, 0.94), 18, 9)
	match _leaderboard_tab:
		"achievements":
			_refresh_leaderboard_achievements()
		"radio":
			_refresh_leaderboard_radio()
		_:
			_refresh_leaderboard_records()


func _lb_add_label(text: String, size: int = 8, color: Color = Color(0.86, 0.9, 0.96)) -> Label:
	var l := UITheme.label(text, size, color, 1)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(870, 0)
	_leaderboard_list.add_child(l)
	return l


func _refresh_leaderboard_records() -> void:
	_leaderboard_note.text = Loc.t("%s\nЛучшие результаты по заказам:") % _leaderboard_reason()
	for id in ProfileData.ORDER_IDS:
		var oid := str(id)
		var rec := profile.map_record(oid)
		var d := GameWorld.map_data(oid)
		var line := Loc.t("%s — ★ %d/3 · лучшая выплата $%s · пик %s") % [
			Loc.t(str(d.get("name", oid))), int(rec.get("stars", 0)),
			UITheme.format_money(int(rec.get("payout", 0))), UITheme.format_money(int(rec.get("peak", 0)))]
		if float(rec.get("time", 0.0)) > 0.0:
			line += Loc.t(" · лучшее время %s") % _stream_format_time_static(float(rec.get("time", 0.0)))
		_lb_add_label(line, 9, Color(0.9, 0.93, 0.98))
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.custom_minimum_size = Vector2(0, 2)
	_leaderboard_list.add_child(sep)
	_lb_add_label(Loc.t("ЛУЧШИЕ ЭФИРЫ (ЛОКАЛЬНАЯ ЛЕНТА)"), 8, UITheme.YELLOW)
	if profile.leaderboard.is_empty():
		_lb_add_label(Loc.t("Пока пусто: закрой любой контракт, и он появится здесь."), 8, UITheme.MUTED)
	else:
		var n := 0
		for e in profile.leaderboard:
			if n >= 8:
				break
			var mode_name := Loc.t("КОНТРАКТ")
			if str(e.get("mode", "")) == "daily":
				mode_name = Loc.t("ЕЖЕДНЕВНЫЙ")
			elif str(e.get("mode", "")) == "sandbox":
				mode_name = Loc.t("ПЕСОЧНИЦА")
			var line2 := Loc.t("%d. %s · %s · %s · $%s · пик %s · %s") % [
				n + 1, Loc.t(str(GameWorld.map_data(str(e.get("map_id", "house2"))).get("name", ""))), mode_name,
				ContractRun.stars_text(int(e.get("stars", 0))), UITheme.format_money(int(e.get("payout", 0))),
				UITheme.format_money(int(e.get("peak", 0))), str(e.get("date", ""))]
			_lb_add_label(line2, 8, Color(0.86, 0.9, 0.96))
			n += 1


func _refresh_leaderboard_achievements() -> void:
	var got := Achievements.unlocked_count(profile)
	_leaderboard_note.text = Loc.t("ОТКРЫТО %d ИЗ %d · ДОСТИЖЕНИЯ ОТКРЫВАЮТСЯ ЗА 3★ НА КАЖДОМ ЗАКАЗЕ, 24 ЗВЕЗДЫ, ВСЕ ЗАКАЗЫ И ПИК 10 000 ЗРИТЕЛЕЙ.") % [got, Achievements.LIST.size()]
	for a in Achievements.LIST:
		var aid := str(a["id"])
		var have: bool = (profile.achievements as Dictionary).has(aid)
		var mark := "★" if have else "☆"
		var col := UITheme.YELLOW if have else Color(0.55, 0.6, 0.7)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_leaderboard_list.add_child(row)
		var left := UITheme.label("%s  %s" % [mark, Loc.t(str(a["title"]))], 9, col, 1)
		left.custom_minimum_size = Vector2(300, 0)
		row.add_child(left)
		var desc := UITheme.label(Loc.t(str(a["desc"])), 8, UITheme.WHITE if have else UITheme.MUTED, 1)
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(desc)
		if have:
			var dt := UITheme.label(str(profile.achievements.get(aid, "")), 7, Color(0.62, 0.92, 0.72), 1)
			dt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(dt)


func _refresh_leaderboard_radio() -> void:
	var seen_n := 0
	for sid in StoryData.SCENES.keys():
		if profile.has_scene(str(sid)):
			seen_n += 1
	_leaderboard_note.text = Loc.t("АРХИВ СЮЖЕТНЫХ СЦЕН · ПРОСЛУШАНО %d ИЗ %d · НОВЫЕ СЦЕНЫ ОТКРЫВАЮТСЯ ПО МЕРЕ ПРОХОЖДЕНИЯ КАМПАНИИ.") % [seen_n, StoryData.SCENES.size()]
	for sid2 in StoryData.SCENES.keys():
		var id := str(sid2)
		var sc := StoryData.scene(id)
		var have: bool = profile.has_scene(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_leaderboard_list.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)
		var tl := UITheme.label(Loc.t(str(sc.get("title", id))), 10, UITheme.YELLOW if have else UITheme.MUTED, 2)
		info.add_child(tl)
		var sl := UITheme.label(Loc.t(str(sc.get("kicker", ""))) + ("" if have else Loc.t(" · ЗАКРЫТО ДО ПРОХОЖДЕНИЯ СЮЖЕТА")), 7, UITheme.MUTED, 1)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(sl)
		if have:
			var btn := UITheme.make_button("ПРОСЛУШАТЬ ▶", 8, UITheme.PINK, 16, 8)
			btn.custom_minimum_size = Vector2(190, 38)
			btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			btn.pressed.connect(_open_archive_scene.bind(id))
			row.add_child(btn)


func _build_loading() -> void:
	_loading_root = Control.new()
	_loading_root.name = "Loading"
	_loading_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, _loading_root)
	_loading_root.visible = false
	_add_full_rect(_loading_root, _scrim(0.94, true))
	var center := CenterContainer.new()
	_add_full_rect(_loading_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.06, 0.1, 0.98), UITheme.CYAN, 3))
	panel.custom_minimum_size = Vector2(700, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var title := UITheme.label("ЗАГРУЗКА...", 26, UITheme.CYAN, 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_loading_map_label = UITheme.label("ДОМ", 11, UITheme.WHITE, 3)
	_loading_map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_loading_map_label)
	var bar := GameHud.HudBar.new()
	bar.custom_minimum_size = Vector2(600, 14)
	bar.fill_color = UITheme.CYAN
	bar.value = 0.72
	v.add_child(bar)
	var gen := UITheme.label("ГЕНЕРАЦИЯ МИКРОВОКСЕЛЕЙ 0.125 М · ЧАНКИ 16×16×16 · ФИЗИКА", 8, UITheme.MUTED, 3)
	gen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(gen)
	_loading_tip_label = UITheme.label("", 9, UITheme.YELLOW, 3)
	_loading_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_loading_tip_label.custom_minimum_size = Vector2(640, 0)
	v.add_child(_loading_tip_label)


func _make_gradient_rect(parent: Control, offsets: Array, colors: Array, vertical: bool) -> TextureRect:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array(offsets)
	var cols := PackedColorArray()
	for c in colors:
		cols.append(c)
	grad.colors = cols
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 4 if vertical else 256
	gt.height = 256 if vertical else 4
	gt.fill = GradientTexture2D.FILL_LINEAR
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1) if vertical else Vector2(1, 0)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(parent, tr)
	return tr


# ====================================================================== ХАБ-МЕНЮ (ЦЕНТР — СТРИМЕР, СНИЗУ — КАРТА, СПРАВА — СТРИМ, МАГАЗИН, БАЛАНС И ПИК ОНЛАЙНА)

func _build_menu() -> void:
	menu_root = Control.new()
	menu_root.name = "Menu"
	menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, menu_root)

	# Мягкое затемнение слева и снизу, чтобы панели читались поверх 3D-сцены.
	_make_gradient_rect(menu_root, [0.0, 0.3, 0.56, 1.0], [Color(0.02, 0.03, 0.065, 0.94), Color(0.02, 0.03, 0.065, 0.78), Color(0.02, 0.03, 0.065, 0.12), Color(0.02, 0.03, 0.065, 0.0)], false)
	var bottom_grad := _make_gradient_rect(menu_root, [0.0, 0.45, 1.0], [Color(0.02, 0.03, 0.065, 0.0), Color(0.02, 0.03, 0.065, 0.5), Color(0.02, 0.03, 0.065, 0.94)], true)
	bottom_grad.anchor_top = 0.62
	bottom_grad.offset_top = 0.0

	# Логотип игры.
	_add_game_logo(menu_root, Vector2(24, 12), Vector2(292, 94))

	# Компактная кнопка «назад» на главный экран.
	_hub_back_button = UITheme.make_button("←", 10, Color(0.42, 0.48, 0.6), 10, 6)
	UITheme.style_ghost_button(_hub_back_button, 10, UITheme.WHITE, 10, 6)
	menu_root.add_child(_hub_back_button)
	_hub_back_button.position = Vector2(24, 110)
	_hub_back_button.custom_minimum_size = Vector2(42, 34)
	_hub_back_button.size = Vector2(42, 34)
	_hub_back_button.pressed.connect(_show_landing)

	# Карточка стримера: только имя, ключевые черты и лоадаут.
	var card := PanelContainer.new()
	_hub_streamer_card = card
	card.add_theme_stylebox_override("panel", UITheme.style(Color(0.03, 0.045, 0.08, 0.88), Color(0.3, 0.9, 1.0, 0.28), 1, 0, 0, 14, 12, 14, 12, 2))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(card)
	card.position = Vector2(24, 158)
	card.custom_minimum_size = Vector2(346, 0)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 5)
	card.add_child(cv)
	_hub_streamer_name = UITheme.label("ГЕРОЙ", 22, UITheme.CYAN, 0)
	cv.add_child(_hub_streamer_name)
	_hub_streamer_sub = UITheme.label("Обычный парень с VibeStream", 9, Color(0.88, 0.92, 1.0, 0.85), 0)
	_hub_streamer_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub_streamer_sub.custom_minimum_size = Vector2(314, 0)
	cv.add_child(_hub_streamer_sub)
	_hub_streamer_traits = UITheme.label("", 8, Color(1.0, 0.85, 0.35), 0)
	_hub_streamer_traits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub_streamer_traits.custom_minimum_size = Vector2(314, 0)
	cv.add_child(_hub_streamer_traits)
	_hub_streamer_desc = UITheme.label("", 8, Color(0.82, 0.87, 0.95), 0)
	_hub_streamer_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub_streamer_desc.custom_minimum_size = Vector2(314, 0)
	_hub_streamer_desc.visible = false
	cv.add_child(_hub_streamer_desc)
	var sep2 := ColorRect.new()
	sep2.color = Color(1, 1, 1, 0.1)
	sep2.custom_minimum_size = Vector2(0, 1)
	cv.add_child(sep2)
	_hub_loadout_label = UITheme.label("", 8, Color(0.78, 0.84, 0.94), 0)
	_hub_loadout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub_loadout_label.custom_minimum_size = Vector2(314, 0)
	cv.add_child(_hub_loadout_label)
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 6)
	cv.add_child(sub_row)
	_hub_help_button = UITheme.make_button("?", 9, Color(0.75, 0.8, 0.9), 8, 5)
	UITheme.style_ghost_button(_hub_help_button, 9, UITheme.CYAN, 8, 5)
	_hub_help_button.custom_minimum_size = Vector2(38, 30)
	_hub_help_button.pressed.connect(_open_help)
	sub_row.add_child(_hub_help_button)
	_hub_reset_button = UITheme.make_button("СБРОС", 8, Color(0.95, 0.36, 0.4), 8, 5)
	UITheme.style_ghost_button(_hub_reset_button, 8, Color(1.0, 0.55, 0.58), 8, 5)
	_hub_reset_button.custom_minimum_size = Vector2(0, 30)
	_hub_reset_button.pressed.connect(_open_reset_confirm)
	sub_row.add_child(_hub_reset_button)

	# Справа сверху — только две цифры: баланс и пик онлайна (без подписей).
	_hub_stats_box = HBoxContainer.new()
	_hub_stats_box.add_theme_constant_override("separation", 8)
	_hub_stats_box.alignment = BoxContainer.ALIGNMENT_END
	_hub_stats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(_hub_stats_box)
	_hub_stats_box.anchor_left = 1.0
	_hub_stats_box.anchor_right = 1.0
	_hub_stats_box.offset_left = -420.0
	_hub_stats_box.offset_right = -24.0
	_hub_stats_box.offset_top = 18.0
	_hub_stats_box.offset_bottom = 74.0

	var money_panel := PanelContainer.new()
	money_panel.add_theme_stylebox_override("panel", UITheme.style(Color(0.035, 0.085, 0.065, 0.9), Color(0.32, 0.9, 0.52, 0.45), 1, 0, 0, 10, 6, 12, 6, 2))
	money_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	money_panel.custom_minimum_size = Vector2(190, 0)
	_hub_stats_box.add_child(money_panel)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	money_panel.add_child(mrow)
	var micon := StatIcon.new()
	micon.kind = "money"
	micon.custom_minimum_size = Vector2(38, 38)
	mrow.add_child(micon)
	_hub_money_label = UITheme.label("$0", 18, Color(0.45, 0.97, 0.6), 0)
	_hub_money_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mrow.add_child(_hub_money_label)

	var peak_panel := PanelContainer.new()
	peak_panel.add_theme_stylebox_override("panel", UITheme.style(Color(0.11, 0.04, 0.055, 0.9), Color(1.0, 0.4, 0.44, 0.45), 1, 0, 0, 10, 6, 12, 6, 2))
	peak_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peak_panel.custom_minimum_size = Vector2(170, 0)
	_hub_stats_box.add_child(peak_panel)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	peak_panel.add_child(prow)
	var picon := StatIcon.new()
	picon.kind = "peak"
	picon.custom_minimum_size = Vector2(38, 38)
	prow.add_child(picon)
	_hub_peak_label = UITheme.label("0", 18, Color(1.0, 0.45, 0.47), 0)
	_hub_peak_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(_hub_peak_label)

	# Нижняя панель: [ПРОКАЧКА / МАГАЗИН] [локация + заказы + 2 кнопки] [СТРИМ / ПЕСОЧНИЦА].
	# Панель стала выше на высоту ещё одной большой кнопки: слева «ПРОКАЧКА» стоит над «МАГАЗИНОМ»,
	# остальные элементы прижаты к низу и сохраняют прежнюю высоту 112.
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(bottom)
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 24.0
	bottom.offset_right = -24.0
	bottom.offset_top = -256.0
	bottom.offset_bottom = -22.0

	# В песочнице на левом свободном месте — большая серая градиентная кнопка настроек.
	_hub_sandbox_settings_btn = UITheme.make_button("НАСТРОЙКИ", 15, Color(0.5, 0.53, 0.6), 12, 12)
	_hub_sandbox_settings_btn.custom_minimum_size = Vector2(196, 112)
	_hub_sandbox_settings_btn.size_flags_vertical = Control.SIZE_SHRINK_END
	_hub_sandbox_settings_btn.visible = false
	_hub_sandbox_settings_btn.pressed.connect(func() -> void: _open_settings(false))
	bottom.add_child(_hub_sandbox_settings_btn)
	_style_gradient_button(_hub_sandbox_settings_btn, [Color(0.34, 0.36, 0.42), Color(0.12, 0.13, 0.17)], Color(0.93, 0.95, 0.98), Vector2i(196, 112), 2)

	# Левая колонка сюжетного хаба: ПРОКАЧКА сверху, МАГАЗИН снизу — две одинаковые большие градиентные кнопки.
	var hub_left_col := VBoxContainer.new()
	hub_left_col.name = "HubLeftButtons"
	hub_left_col.add_theme_constant_override("separation", 10)
	hub_left_col.size_flags_vertical = Control.SIZE_SHRINK_END
	hub_left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(hub_left_col)

	_hub_upgrades_button = UITheme.make_button("ПРОКАЧКА", 15, UITheme.CYAN, 12, 12)
	_hub_upgrades_button.custom_minimum_size = Vector2(196, 112)
	_hub_upgrades_button.pressed.connect(_open_upgrades)
	hub_left_col.add_child(_hub_upgrades_button)

	_hub_shop_button = UITheme.make_button("МАГАЗИН", 15, UITheme.YELLOW, 12, 12)
	_hub_shop_button.custom_minimum_size = Vector2(196, 112)
	_hub_shop_button.pressed.connect(_open_shop)
	hub_left_col.add_child(_hub_shop_button)

	_hub_map_panel = PanelContainer.new()
	_hub_map_panel.add_theme_stylebox_override("panel", UITheme.style(Color(0.03, 0.045, 0.08, 0.9), Color(0.35, 0.9, 1.0, 0.28), 1, 0, 0, 14, 10, 12, 10, 2))
	_hub_map_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub_map_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_map_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_hub_map_panel.custom_minimum_size = Vector2(0, 112)
	bottom.add_child(_hub_map_panel)
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 12)
	mh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hub_map_panel.add_child(mh)
	var ml := VBoxContainer.new()
	ml.add_theme_constant_override("separation", 3)
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ml.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mh.add_child(ml)
	_hub_map_title = UITheme.label("ЗАКАЗ №1 · ДВУХЭТАЖНЫЙ ДОМ", 15, Color.WHITE, 0)
	ml.add_child(_hub_map_title)
	_hub_map_desc = UITheme.label("", 8, Color(0.75, 0.8, 0.9), 0)
	_hub_map_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub_map_desc.custom_minimum_size = Vector2(300, 0)
	ml.add_child(_hub_map_desc)
	_hub_contract_label = UITheme.label("", 8, Color(1.0, 0.86, 0.42), 0)
	_hub_contract_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub_contract_label.custom_minimum_size = Vector2(300, 0)
	ml.add_child(_hub_contract_label)
	var mr := VBoxContainer.new()
	mr.alignment = BoxContainer.ALIGNMENT_CENTER
	mr.add_theme_constant_override("separation", 6)
	mr.custom_minimum_size = Vector2(270, 0)
	mr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mh.add_child(mr)
	_hub_orders_button = UITheme.make_button("ЗАКАЗЫ 1/8", 10, UITheme.CYAN, 14, 8)
	_hub_orders_button.custom_minimum_size = Vector2(270, 40)
	_hub_orders_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hub_orders_button.pressed.connect(_open_map_select)
	mr.add_child(_hub_orders_button)
	var mrg := HBoxContainer.new()
	mrg.alignment = BoxContainer.ALIGNMENT_CENTER
	mrg.add_theme_constant_override("separation", 5)
	mr.add_child(mrg)
	_hub_chips_row = mrg
	_hub_records_button = UITheme.make_button("РЕКОРДЫ", 8, UITheme.YELLOW, 6, 5)
	UITheme.style_ghost_button(_hub_records_button, 8, UITheme.YELLOW, 6, 5)
	_hub_records_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_records_button.pressed.connect(_open_leaderboard)
	mrg.add_child(_hub_records_button)
	_hub_settings_button = UITheme.make_button("НАСТРОЙКИ", 8, Color(0.82, 0.86, 0.95), 6, 5)
	UITheme.style_ghost_button(_hub_settings_button, 8, Color(0.82, 0.86, 0.95), 6, 5)
	_hub_settings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hub_settings_button.pressed.connect(func() -> void: _open_settings(false))
	mrg.add_child(_hub_settings_button)

	_hub_stream_button = UITheme.make_button("СТРИМ ▶", 16, UITheme.PINK, 14, 12)
	_hub_stream_button.custom_minimum_size = Vector2(224, 112)
	_hub_stream_button.size_flags_vertical = Control.SIZE_SHRINK_END
	_hub_stream_button.pressed.connect(_hub_main_action)
	bottom.add_child(_hub_stream_button)

	# Тёмные вертикальные градиенты (сверху светлее, снизу почти чёрный).
	_style_gradient_button(_hub_upgrades_button, [Color(0.08, 0.34, 0.24), Color(0.03, 0.15, 0.1)], Color(0.92, 0.99, 0.94), Vector2i(196, 112), 2)
	_style_gradient_button(_hub_shop_button, [Color(0.52, 0.35, 0.08), Color(0.25, 0.145, 0.035)], Color(1.0, 0.94, 0.78), Vector2i(196, 112), 2)
	_style_gradient_button(_hub_stream_button, [Color(0.6, 0.16, 0.33), Color(0.3, 0.06, 0.16)], Color(0.98, 0.94, 0.96), Vector2i(224, 112), 2)
	# «ЗАКАЗЫ / ЛОКАЦИИ» — тот же вертикальный градиент; в сюжете кнопка компактная (40 px), в песочнице — высокая.
	_style_gradient_button(_hub_orders_button, [Color(0.07, 0.3, 0.42), Color(0.03, 0.13, 0.2)], Color(0.9, 0.98, 1.0), Vector2i(270, 40), 2, 11)


## Большая градиентная кнопка хаба: строго вертикальный тёмный градиент, квадратные углы.
## font_px > 0 — явный размер шрифта (для компактных кнопок вроде «ЗАКАЗЫ»), иначе авто по ширине.
func _style_gradient_button(b: Button, colors: Array, ink: Color, box_size: Vector2i, _radius: int = 2, font_px: int = 0) -> void:
	var light: Array = []
	var dark: Array = []
	for c in colors:
		var cc: Color = c
		light.append(cc.lightened(0.12))
		dark.append(cc.darkened(0.12))
	b.add_theme_font_override("font", UITheme.body_font())
	b.add_theme_font_size_override("font_size", UITheme.fs(font_px if font_px > 0 else (15 if box_size.x > 210 else 14)))
	b.add_theme_stylebox_override("normal", UITheme.gradient_style(colors, box_size, 2, true))
	b.add_theme_stylebox_override("hover", UITheme.gradient_style(light, box_size, 2, true))
	b.add_theme_stylebox_override("pressed", UITheme.gradient_style(dark, box_size, 2, true))
	# Фокус геймпада: яркая рамка поверх градиента.
	b.add_theme_stylebox_override("focus", UITheme.style(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.95), 4, 0, 0, 0, 0, 0, 0, 2))
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", ink)
	b.add_theme_color_override("font_pressed_color", ink)
	b.add_theme_color_override("font_focus_color", ink)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


# ====================================================================== ЗАКАЗЫ (ПОПАП ИЗ ХАБА: 4 ЗАКАЗА-ЛОКАЦИИ)

func _build_map_select() -> void:
	map_select_root = Control.new()
	map_select_root.name = "Orders"
	map_select_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, map_select_root)
	map_select_root.visible = false
	_add_full_rect(map_select_root, _scrim(0.8, true))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(map_select_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.style(Color(0.04, 0.055, 0.1, 0.98), UITheme.CYAN, 3, 0, 0, 16, 10, 16, 10))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	_orders_title = UITheme.label("ЗАКАЗЫ", 20, UITheme.CYAN, 0)
	_orders_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_orders_title)
	_orders_sub = UITheme.label("Новые заказы — по пику онлайна или за закрытый предыдущий", 8, UITheme.MUTED, 0)
	_orders_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_orders_sub)
	var grid := GridContainer.new()
	grid.name = "OrdersGrid"
	# 7 заказов-локаций: сетка 3×3 (шесть в двух полных рядах и седьмой — финальная башня — по центру снизу).
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(grid)
	for id in ProfileData.ORDER_IDS:
		var oid := str(id)
		var card := MapCard.new()
		card.map_id = oid
		card.custom_minimum_size = MapCard.CARD_SIZE
		card.chosen.connect(_on_card_chosen)
		card.locked_clicked.connect(_on_order_locked)
		grid.add_child(card)
		_menu_cards[oid] = card
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	v.add_child(foot)
	_orders_hint = UITheme.label("", 7, Color(0.72, 0.78, 0.88), 3)
	_orders_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_orders_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_orders_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_orders_hint.custom_minimum_size = Vector2(520, 0)
	foot.add_child(_orders_hint)
	# Ежедневный контракт живёт здесь, чтобы не загромождать главный хаб.
	_orders_daily_btn = UITheme.make_button("ЕЖЕДНЕВНЫЙ", 9, Color(0.35, 0.82, 0.55), 14, 10)
	_orders_daily_btn.pressed.connect(func() -> void:
		_close_map_select()
		_start_daily_from_hub())
	foot.add_child(_orders_daily_btn)
	var close := UITheme.make_button("ЗАКРЫТЬ", 9, Color(0.82, 0.86, 0.94), 16, 10)
	close.pressed.connect(func() -> void:
		_close_map_select()
		Sfx.play("ui_click"))
	foot.add_child(close)


func _order_thresholds_text() -> String:
	if _hub_mode == "sandbox":
		return "ВСЕ ЛОКАЦИИ ОТКРЫТЫ"
	var parts: Array = []
	for id in ProfileData.ORDER_IDS:
		var oid := str(id)
		var d := GameWorld.map_data(oid)
		if profile.is_order_unlocked(oid):
			parts.append("%s — ОТКРЫТ" % str(d.get("name", oid)))
		else:
			parts.append("%s — ПИК %s" % [str(d.get("name", oid)), UITheme.format_money(profile.order_peak(oid))])
	return "  ·  ".join(parts)


func _on_order_locked(id: String) -> void:
	Sfx.play("task_fail", -12.0, 1.3, 0.0, 0.1)
	if _orders_hint != null:
		var idx := ProfileData.ORDER_IDS.find(id)
		var prev_note := ""
		if idx > 0:
			var prev := str(ProfileData.ORDER_IDS[idx - 1])
			prev_note = " ИЛИ ЗАКРОЙ КОНТРАКТ «%s» НА ★" % str(GameWorld.map_data(prev).get("name", ""))
		_orders_hint.text = "ЗАКАЗ «%s» ЗАКРЫТ · НУЖЕН ПИК ОНЛАЙНА %s (У ТЕБЯ %s)%s" % [
			str(GameWorld.map_data(id).get("name", "")), UITheme.format_money(profile.order_peak(id)), UITheme.format_money(profile.peak_online), prev_note]
		_orders_hint.add_theme_color_override("font_color", Color(1.0, 0.56, 0.58))


# ====================================================================== МАГАЗИН (ВКЛАДКИ «ИНСТРУМЕНТЫ» / «СТРИМЕРЫ», 3D-ВИТРИНА)

func _build_shop() -> void:
	shop_root = Control.new()
	shop_root.name = "Shop"
	shop_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, shop_root)
	shop_root.visible = false
	_add_full_rect(shop_root, _scrim(0.82, true))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(shop_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.style(Color(0.04, 0.05, 0.095, 0.985), UITheme.YELLOW, 3, 0, 0, 18, 12, 18, 12))
	panel.custom_minimum_size = Vector2(1236, 686)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)

	# --- Шапка: заголовок, баланс, пик онлайна, «ЗАКРЫТЬ»
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	head.add_child(UITheme.label("МАГАЗИН", 22, UITheme.YELLOW, 4))
	_shop_money_label = UITheme.label("БАЛАНС: $0", 11, Color(0.36, 0.95, 0.55), 3)
	_shop_money_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_shop_money_label)
	_shop_peak_label = UITheme.label("ПИК ОНЛАЙНА: 0", 11, Color(1.0, 0.36, 0.38), 3)
	_shop_peak_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_shop_peak_label)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := UITheme.make_button("ЗАКРЫТЬ ✕", 9, Color(0.85, 0.88, 0.95), 16, 9)
	close.pressed.connect(_close_shop)
	head.add_child(close)

	# --- Две вкладки: «ИНСТРУМЕНТЫ» и «СТРИМЕРЫ»
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	_shop_tab_tools_btn = UITheme.make_button("ИНСТРУМЕНТЫ", 11, UITheme.YELLOW, 20, 9)
	_shop_tab_tools_btn.pressed.connect(func() -> void: _shop_set_tab("tools"))
	tabs.add_child(_shop_tab_tools_btn)
	_shop_tab_streamers_btn = UITheme.make_button("СТРИМЕРЫ", 11, UITheme.PINK, 20, 9)
	_shop_tab_streamers_btn.pressed.connect(func() -> void: _shop_set_tab("streamers"))
	tabs.add_child(_shop_tab_streamers_btn)
	_shop_tab_skins_btn = UITheme.make_button("СКИНЫ", 11, UITheme.CYAN, 20, 9)
	_shop_tab_skins_btn.pressed.connect(func() -> void: _shop_set_tab("skins"))
	tabs.add_child(_shop_tab_skins_btn)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(sp2)
	_shop_slots_label = UITheme.label("", 8, Color(1.0, 0.86, 0.34), 2)
	_shop_slots_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tabs.add_child(_shop_slots_label)

	# --- Тело: слева сетка иконок, справа 3D-витрина и карточка товара
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(384, 0)
	left.add_theme_constant_override("separation", 6)
	body.add_child(left)

	_shop_tools_page = VBoxContainer.new()
	_shop_tools_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shop_tools_page.add_theme_constant_override("separation", 8)
	left.add_child(_shop_tools_page)
	_shop_tools_box = GridContainer.new()
	_shop_tools_box.name = "ShopToolsGrid"
	_shop_tools_box.columns = 3
	_shop_tools_box.add_theme_constant_override("h_separation", 6)
	_shop_tools_box.add_theme_constant_override("v_separation", 6)
	_shop_tools_page.add_child(_shop_tools_box)
	for t in ProfileData.TOOLS:
		var tid := str(t["id"])
		var b: Control = ShopIconButtonScript.new()
		b.kind = "tool"
		b.item_id = tid
		b.title = str(t["name"])
		b.set_compact(true)
		b.pressed.connect(_shop_pick_tool)
		_shop_tools_box.add_child(b)
	var note_t := UITheme.label("ВСЕ 18 ИНСТРУМЕНТОВ В ОДНОЙ СЕТКЕ. КЛИКНИ ПО ИКОНКЕ — ИНСТРУМЕНТ ПОКАЖЕТСЯ НА ВИТРИНЕ И БУДЕТ ВРАЩАТЬСЯ НА 360°. КУПЛЕННЫЙ ИНСТРУМЕНТ АВТОМАТИЧЕСКИ ВСТАЁТ В СЛОТ.", 7, Color(0.66, 0.73, 0.86), 2)
	note_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_t.custom_minimum_size = Vector2(380, 0)
	_shop_tools_page.add_child(note_t)

	_shop_streamers_page = VBoxContainer.new()
	_shop_streamers_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shop_streamers_page.add_theme_constant_override("separation", 10)
	_shop_streamers_page.visible = false
	left.add_child(_shop_streamers_page)
	_shop_streamers_box = GridContainer.new()
	_shop_streamers_box.name = "ShopStreamersGrid"
	_shop_streamers_box.columns = 2
	_shop_streamers_box.add_theme_constant_override("h_separation", 8)
	_shop_streamers_box.add_theme_constant_override("v_separation", 8)
	_shop_streamers_page.add_child(_shop_streamers_box)
	for s in ProfileData.STREAMERS:
		var sid := str(s["id"])
		var sb: Control = ShopIconButtonScript.new()
		sb.kind = "streamer"
		sb.item_id = sid
		sb.title = str(s["name"])
		sb.pressed.connect(_shop_pick_streamer)
		_shop_streamers_box.add_child(sb)
	var note_s := UITheme.label("КЛИКНИ ПО ИКОНКЕ — СТРИМЕР ПОЯВИТСЯ НА ВИТРИНЕ И ПОКАЖЕТ СВОЮ ФИРМЕННУЮ АНИМАЦИЮ.", 7, Color(0.66, 0.73, 0.86), 2)
	note_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_s.custom_minimum_size = Vector2(380, 0)
	_shop_streamers_page.add_child(note_s)
	var note_s2 := UITheme.label("СТРИМЕР ЗАДАЁТ ХАРАКТЕРИСТИКИ, СЛОТЫ И ОСОБУЮ МЕХАНИКУ: ГЕРОЙ — 4 СЛОТА, ГРОМ — 6, ИНЖЕНЕР И КЛИПМЕЙКЕР — ПО 5. КУПЛЕННЫЕ ИНСТРУМЕНТЫ САМИ ЗАНИМАЮТ СВОБОДНЫЕ СЛОТЫ.", 7, Color(1.0, 0.62, 0.82), 2)
	note_s2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_s2.custom_minimum_size = Vector2(380, 0)
	_shop_streamers_page.add_child(note_s2)

	# --- Страница «СКИНЫ»: выбор инструмента стрелками, 5 карточек скинов, поле секретного кода
	_shop_skins_page = VBoxContainer.new()
	_shop_skins_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shop_skins_page.add_theme_constant_override("separation", 6)
	_shop_skins_page.visible = false
	left.add_child(_shop_skins_page)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 6)
	_shop_skins_page.add_child(trow)
	var prev_t := UITheme.make_button("◀", 10, Color(0.45, 0.58, 0.8), 10, 6)
	prev_t.name = "SkinToolPrev"
	prev_t.custom_minimum_size = Vector2(44, 38)
	prev_t.pressed.connect(func() -> void: _skin_step_tool(-1, prev_t))
	trow.add_child(prev_t)
	_shop_skin_prev_btn = prev_t
	_shop_skin_tool_label = UITheme.label("КУВАЛДА", 10, UITheme.WHITE, 2)
	_shop_skin_tool_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_skin_tool_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shop_skin_tool_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_skin_tool_label.clip_text = true
	trow.add_child(_shop_skin_tool_label)
	var next_t := UITheme.make_button("▶", 10, Color(0.45, 0.58, 0.8), 10, 6)
	next_t.name = "SkinToolNext"
	next_t.custom_minimum_size = Vector2(44, 38)
	next_t.pressed.connect(func() -> void: _skin_step_tool(1, next_t))
	trow.add_child(next_t)
	_shop_skin_next_btn = next_t
	_shop_skin_cards.clear()
	_shop_skin_card_nodes.clear()
	for i in 5:
		var idx := i
		var cb := Button.new()
		cb.name = "SkinCard%d" % i
		cb.custom_minimum_size = Vector2(384, 50)
		cb.focus_mode = Control.FOCUS_ALL
		cb.pressed.connect(func() -> void: _shop_pick_skin_index(idx))
		_shop_skins_page.add_child(cb)
		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 12.0
		hb.offset_right = -10.0
		hb.offset_top = 4.0
		hb.offset_bottom = -4.0
		hb.add_theme_constant_override("separation", 9)
		cb.add_child(hb)
		var stripe := ColorRect.new()
		stripe.custom_minimum_size = Vector2(6, 0)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(stripe)
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", -2)
		hb.add_child(vb)
		var n1 := UITheme.label("", 9, UITheme.WHITE, 0)
		n1.name = "SkinName"
		n1.clip_text = true
		vb.add_child(n1)
		var n2 := UITheme.label("", 7, UITheme.MUTED, 0)
		n2.name = "SkinSub"
		n2.clip_text = true
		vb.add_child(n2)
		_shop_skin_cards.append(cb)
		_shop_skin_card_nodes.append({"btn": cb, "stripe": stripe, "name": n1, "sub": n2})
	_shop_skin_msg = UITheme.label("", 8, UITheme.YELLOW, 0)
	_shop_skin_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shop_skin_msg.custom_minimum_size = Vector2(380, 0)
	_shop_skins_page.add_child(_shop_skin_msg)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 6)
	_shop_skins_page.add_child(crow)
	_shop_code_edit = LineEdit.new()
	_shop_code_edit.name = "SkinCodeEdit"
	_shop_code_edit.placeholder_text = "СЕКРЕТНЫЙ КОД"
	_shop_code_edit.max_length = 24
	_shop_code_edit.custom_minimum_size = Vector2(240, 38)
	_shop_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_code_edit.add_theme_font_override("font", UITheme.body_font())
	_shop_code_edit.add_theme_font_size_override("font_size", UITheme.fs(9))
	_shop_code_edit.add_theme_color_override("font_color", UITheme.WHITE)
	_shop_code_edit.add_theme_color_override("font_placeholder_color", Color(0.55, 0.62, 0.76))
	_shop_code_edit.add_theme_color_override("caret_color", UITheme.CYAN)
	_shop_code_edit.add_theme_stylebox_override("normal", UITheme.style(Color(0.03, 0.04, 0.08, 0.96), Color(0.55, 0.72, 1.0, 0.4), 2, 0, 0, 10, 6, 10, 6, 3))
	_shop_code_edit.add_theme_stylebox_override("focus", UITheme.style(Color(0.035, 0.05, 0.1, 0.98), UITheme.CYAN, 2, 0, 0, 10, 6, 10, 6, 3))
	_shop_code_edit.focus_mode = Control.FOCUS_ALL
	_shop_code_edit.set_meta("pad_accept_method", "_open_shop_keyboard")
	_shop_code_edit.tooltip_text = "Введи код с клавиатуры или нажми A на геймпаде — откроется экранная клавиатура"
	_shop_code_edit.text_submitted.connect(func(_t: String) -> void: _shop_redeem_code())
	_shop_code_edit.gui_input.connect(_on_code_edit_gui_input)
	crow.add_child(_shop_code_edit)
	_shop_code_btn = UITheme.make_button("ВВЕСТИ КОД", 9, UITheme.YELLOW, 10, 6)
	_shop_code_btn.name = "SkinCodeButton"
	_shop_code_btn.custom_minimum_size = Vector2(130, 38)
	_shop_code_btn.pressed.connect(_on_code_btn_pressed)
	crow.add_child(_shop_code_btn)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	var pv_wrap := PanelContainer.new()
	pv_wrap.add_theme_stylebox_override("panel", UITheme.style(Color(0.03, 0.035, 0.075, 1.0), Color(0.35, 0.9, 1.0, 0.55), 2, 0, 0, 2, 2, 2, 2))
	pv_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv_wrap.clip_contents = true
	right.add_child(pv_wrap)
	_shop_preview = ShopPreviewScript.new()
	_shop_preview.name = "ShopPreview"
	_shop_preview.custom_minimum_size = Vector2(780, 280)
	pv_wrap.add_child(_shop_preview)

	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", UITheme.style(Color(0.06, 0.075, 0.135, 0.96), Color(1, 1, 1, 0.14), 2, 0, 0, 14, 9, 14, 9))
	right.add_child(info)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	info.add_child(iv)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	iv.add_child(name_row)
	_shop_name_label = UITheme.label("", 22, UITheme.WHITE, 4)
	name_row.add_child(_shop_name_label)
	_shop_tag_label = UITheme.label("", 8, UITheme.MUTED, 2)
	_shop_tag_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_shop_tag_label)
	var sp3 := Control.new()
	sp3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(sp3)
	_shop_status_label = UITheme.label("", 9, UITheme.CYAN, 3)
	_shop_status_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_shop_status_label)
	_shop_desc_label = UITheme.label("", 9, Color(0.86, 0.9, 0.96), 0)
	_shop_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shop_desc_label.custom_minimum_size = Vector2(760, 0)
	iv.add_child(_shop_desc_label)
	_shop_perk_label = UITheme.label("", 8, Color(0.64, 0.93, 0.72), 2)
	_shop_perk_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shop_perk_label.custom_minimum_size = Vector2(760, 0)
	iv.add_child(_shop_perk_label)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 12)
	iv.add_child(btns)
	_shop_btn_buy = UITheme.make_button("КУПИТЬ", 10, Color(0.32, 0.9, 0.52), 10, 12)
	_shop_btn_buy.custom_minimum_size = Vector2(250, 46)
	_shop_btn_buy.pressed.connect(_shop_on_buy_pressed)
	btns.add_child(_shop_btn_buy)
	_shop_btn_upgrade = UITheme.make_button("ПРОКАЧАТЬ", 10, Color(0.95, 0.8, 0.3), 10, 12)
	_shop_btn_upgrade.custom_minimum_size = Vector2(250, 46)
	_shop_btn_upgrade.pressed.connect(_shop_on_upgrade_pressed)
	btns.add_child(_shop_btn_upgrade)
	_shop_btn_inventory = UITheme.make_button("ДОБАВИТЬ В ИНВЕНТАРЬ", 10, UITheme.CYAN, 10, 12)
	_shop_btn_inventory.custom_minimum_size = Vector2(250, 46)
	_shop_btn_inventory.pressed.connect(_shop_on_inventory_pressed)
	btns.add_child(_shop_btn_inventory)
	_shop_btn_streamer = UITheme.make_button("КУПИТЬ", 12, Color(0.32, 0.9, 0.52), 22, 12)
	_shop_btn_streamer.custom_minimum_size = Vector2(380, 46)
	_shop_btn_streamer.pressed.connect(_shop_on_streamer_pressed)
	btns.add_child(_shop_btn_streamer)
	_shop_btn_skin_main = UITheme.make_button("ВЫБРАТЬ", 10, Color(0.32, 0.9, 0.52), 10, 12)
	_shop_btn_skin_main.custom_minimum_size = Vector2(420, 46)
	_shop_btn_skin_main.pressed.connect(_shop_on_skin_main_pressed)
	_shop_btn_skin_main.visible = false
	btns.add_child(_shop_btn_skin_main)
	_build_shop_keyboard()


## Экранная клавиатура для секретного кода скина (геймпад и сенсорный экран): A–Z, 0–9,
## «СТЕРЕТЬ», «ОЧИСТИТЬ», «ОК · ВВЕСТИ», «ОТМЕНА». Открывается по A на поле кода или кнопке «ВВЕСТИ КОД».
func _build_shop_keyboard() -> void:
	_shop_keys_root = Control.new()
	_shop_keys_root.name = "SkinCodeKeyboard"
	_shop_keys_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, _shop_keys_root)
	_shop_keys_root.visible = false
	_add_full_rect(_shop_keys_root, _scrim(0.72, true))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(_shop_keys_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.055, 0.1, 0.985), UITheme.CYAN, 3))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := UITheme.label("СЕКРЕТНЫЙ КОД · ЭКРАННАЯ КЛАВИАТУРА", 11, UITheme.CYAN, 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_shop_key_display = UITheme.label("_ _ _", 18, Color(0.55, 0.62, 0.74), 3)
	_shop_key_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_key_display.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shop_key_display.custom_minimum_size = Vector2(660, 42)
	v.add_child(_shop_key_display)
	var grid := GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	_shop_key_buttons.clear()
	var chars := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	for i in chars.length():
		var ch := chars[i]
		var kb := UITheme.make_button(ch, 10, Color(0.42, 0.56, 0.8), 10, 10)
		kb.name = "Key" + ch
		kb.custom_minimum_size = Vector2(68, 46)
		kb.pressed.connect(func() -> void: _shop_key_press(ch))
		grid.add_child(kb)
		_shop_key_buttons.append(kb)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var del_btn := UITheme.make_button("СТЕРЕТЬ", 9, Color(0.95, 0.72, 0.38), 12, 9)
	del_btn.name = "KeyBackspace"
	del_btn.custom_minimum_size = Vector2(150, 42)
	del_btn.pressed.connect(_shop_key_backspace)
	row.add_child(del_btn)
	var clr_btn := UITheme.make_button("ОЧИСТИТЬ", 9, Color(0.95, 0.55, 0.45), 12, 9)
	clr_btn.name = "KeyClear"
	clr_btn.custom_minimum_size = Vector2(150, 42)
	clr_btn.pressed.connect(_shop_key_clear)
	row.add_child(clr_btn)
	var ok_btn := UITheme.make_button("ОК · ВВЕСТИ", 9, Color(0.32, 0.9, 0.52), 12, 9)
	ok_btn.name = "KeyOk"
	ok_btn.custom_minimum_size = Vector2(190, 42)
	ok_btn.pressed.connect(_shop_key_submit)
	row.add_child(ok_btn)
	var cancel_btn := UITheme.make_button("ОТМЕНА", 9, Color(0.6, 0.65, 0.75), 12, 9)
	cancel_btn.name = "KeyCancel"
	cancel_btn.custom_minimum_size = Vector2(140, 42)
	cancel_btn.pressed.connect(_close_shop_keyboard)
	row.add_child(cancel_btn)
	var hint := UITheme.label("D-PAD / СТИК — ВЫБОР БУКВЫ · A — НАЖАТЬ · B — ЗАКРЫТЬ. С КЛАВИАТУРЫ КОД МОЖНО ВВЕСТИ ПРЯМО В ПОЛЕ «СЕКРЕТНЫЙ КОД» (РУССКАЯ РАСКЛАДКА ПЕРЕВОДИТСЯ АВТОМАТИЧЕСКИ).", 7, Color(0.66, 0.73, 0.86), 0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(660, 0)
	v.add_child(hint)


func _shop_set_tab(tab: String) -> void:
	_shop_tab = tab
	if tab == "streamers":
		_shop_sel_streamer = profile.selected_streamer
	elif tab == "skins":
		_shop_sel_skin = profile.equipped_skin(_shop_sel_tool)
		_skin_msg_text = ""
		_shop_preview_key = ""
	Sfx.play("ui_click")
	_refresh_shop()
	_shop_focus_default_tile()


func _shop_pick_tool(id: String) -> void:
	if _shop_tool_cfg(id).is_empty():
		return
	_shop_sel_tool = id
	Sfx.play("ui_click")
	_refresh_shop()
	_shop_focus_action()


func _shop_pick_streamer(id: String) -> void:
	if _shop_streamer_cfg(id).is_empty():
		return
	_shop_sel_streamer = id
	Sfx.play("ui_click")
	_refresh_shop()
	_shop_focus_action()


## Плитка выбранного товара в текущей вкладке магазина (цель автофокуса геймпада).
func _shop_default_tile() -> Control:
	if _shop_tools_box == null or _shop_streamers_box == null:
		return null
	if _shop_tab == "skins":
		var list := ToolSkins.skins_for_tool(_shop_sel_tool)
		for i in mini(list.size(), _shop_skin_cards.size()):
			if str((list[i] as Dictionary).get("id", "")) == _shop_sel_skin:
				return _shop_skin_cards[i] as Control
		return _shop_skin_cards[0] as Control if not _shop_skin_cards.is_empty() else null
	if _shop_tab == "tools":
		for i in _shop_tools_box.get_child_count():
			var b: Control = _shop_tools_box.get_child(i)
			if str(b.get("item_id")) == _shop_sel_tool:
				return b
		return _shop_tools_box.get_child(0) as Control if _shop_tools_box.get_child_count() > 0 else null
	for i in _shop_streamers_box.get_child_count():
		var sb: Control = _shop_streamers_box.get_child(i)
		if str(sb.get("item_id")) == _shop_sel_streamer:
			return sb
	return _shop_streamers_box.get_child(0) as Control if _shop_streamers_box.get_child_count() > 0 else null


func _shop_update_pad_defaults() -> void:
	var def := _shop_default_tile()
	for box in [_shop_tools_box, _shop_streamers_box]:
		if box == null:
			continue
		for ch in (box as Node).get_children():
			if ch is Control:
				(ch as Control).set_meta("pad_default_focus", ch == def)
	for c in _shop_skin_cards:
		if c is Control:
			(c as Control).set_meta("pad_default_focus", c == def)


## На геймпаде при открытии/смене вкладки магазина фокус сразу на выбранном товаре.
func _shop_focus_default_tile() -> void:
	if not Pad.using_gamepad:
		return
	var def := _shop_default_tile()
	if def != null and is_instance_valid(def) and def.is_visible_in_tree():
		def.grab_focus()


## После выбора товара по A фокус переходит на первое доступное действие (купить/прокачать/в инвентарь).
func _shop_focus_action() -> void:
	if not Pad.using_gamepad:
		return
	var list: Array = [_shop_btn_streamer] if _shop_tab == "streamers" else ([_shop_btn_skin_main] if _shop_tab == "skins" else [_shop_btn_buy, _shop_btn_upgrade, _shop_btn_inventory])
	for b in list:
		var btn := b as Button
		if btn != null and btn.visible and not btn.disabled:
			btn.grab_focus()
			return


func _shop_tool_cfg(id: String) -> Dictionary:
	for t in ProfileData.TOOLS:
		if str(t["id"]) == id:
			return t
	return {}


func _shop_streamer_cfg(id: String) -> Dictionary:
	for s in ProfileData.STREAMERS:
		if str(s["id"]) == id:
			return s
	return {}


func _open_shop() -> void:
	if state != State.MENU or shop_root == null:
		return
	shop_root.visible = true
	shop_root.move_to_front()
	if _shop_keys_root != null:
		_shop_keys_root.visible = false
	_shop_sel_streamer = profile.selected_streamer
	_shop_preview_key = ""
	if _shop_tab == "skins":
		_shop_sel_skin = profile.equipped_skin(_shop_sel_tool)
		_skin_msg_text = ""
	_refresh_shop()
	_shop_focus_default_tile()
	Sfx.play("ui_click")


func _close_shop() -> void:
	if _shop_keys_root != null:
		_shop_keys_root.visible = false
	if shop_root != null:
		shop_root.visible = false
	_refresh_hub()
	Sfx.play("ui_click")


func _shop_icon_set(b: Control, state: String, status: String, status_color: Color, selected: bool) -> void:
	b.set("state", state)
	b.set("status", status)
	b.set("status_color", status_color)
	b.set("selected", selected)
	b.queue_redraw()


func _shop_style_tab(tab: String) -> void:
	for pair in [[_shop_tab_tools_btn, "tools", UITheme.YELLOW], [_shop_tab_streamers_btn, "streamers", UITheme.PINK], [_shop_tab_skins_btn, "skins", UITheme.CYAN]]:
		var b: Button = pair[0]
		if b == null:
			continue
		var active: bool = str(pair[1]) == tab
		var accent: Color = pair[2]
		UITheme.style_button(b, 11, accent, 20, 9)
		if active:
			b.add_theme_stylebox_override("normal", UITheme.style(accent, accent, 2, 0, 0, 20, 9, 20, 9))
			b.add_theme_color_override("font_color", UITheme.BG)
			b.add_theme_color_override("font_hover_color", UITheme.BG)
			b.add_theme_color_override("font_pressed_color", UITheme.BG)
		else:
			b.add_theme_stylebox_override("normal", UITheme.style(Color(0.05, 0.065, 0.12, 0.9), Color(1, 1, 1, 0.3), 2, 0, 0, 20, 9, 20, 9))
			b.add_theme_color_override("font_color", Color(0.72, 0.78, 0.9))


## --- Вкладка «СКИНЫ»: выбор инструмента, карточек скинов, покупка/выбор/реклама/секретный код ---

func _skin_step_tool(dir: int, keep_focus: Button = null) -> void:
	var ids: Array = ProfileData.all_tool_ids()
	var idx := ids.find(_shop_sel_tool)
	if idx < 0:
		idx = 0
	idx = posmod(idx + dir, ids.size())
	_shop_sel_tool = str(ids[idx])
	_shop_sel_skin = profile.equipped_skin(_shop_sel_tool)
	_skin_msg_text = ""
	_shop_preview_key = ""
	Sfx.play("ui_click")
	_refresh_shop()
	var fo: Control = keep_focus if (Pad.using_gamepad and keep_focus != null) else null
	if fo != null and fo.is_visible_in_tree():
		fo.grab_focus()
	else:
		_shop_focus_default_tile()


## --- Экранная клавиатура секретного кода (геймпад / сенсорный экран) ---

func _open_shop_keyboard() -> void:
	if _shop_keys_root == null or state != State.MENU:
		return
	_shop_code_buffer = ""
	if _shop_code_edit != null and _shop_code_edit.text.strip_edges() != "":
		_shop_code_buffer = _shop_code_edit.text.strip_edges().to_upper().substr(0, 20)
	_shop_keys_root.visible = true
	_shop_keys_root.move_to_front()
	_update_shop_key_display()
	if not _shop_key_buttons.is_empty():
		(_shop_key_buttons[0] as Button).grab_focus()
	Sfx.play("ui_click")


func _close_shop_keyboard() -> void:
	if _shop_keys_root == null or not _shop_keys_root.visible:
		return
	_shop_keys_root.visible = false
	Sfx.play("ui_click")
	if Pad.using_gamepad and _shop_code_btn != null and is_instance_valid(_shop_code_btn) and _shop_code_btn.is_visible_in_tree():
		_shop_code_btn.grab_focus()


func _update_shop_key_display() -> void:
	if _shop_key_display == null:
		return
	if _shop_code_buffer == "":
		_shop_key_display.text = "_ _ _"
		_shop_key_display.add_theme_color_override("font_color", Color(0.55, 0.62, 0.74))
	else:
		_shop_key_display.text = _shop_code_buffer + "_"
		_shop_key_display.add_theme_color_override("font_color", UITheme.YELLOW)


func _shop_key_press(ch: String) -> void:
	if _shop_code_buffer.length() >= 20:
		return
	_shop_code_buffer += ch
	_update_shop_key_display()
	Sfx.play("ui_click", -6.0, 1.0 + 0.03 * float(_shop_code_buffer.length()), 0.03, 0.02)


func _shop_key_backspace() -> void:
	if _shop_code_buffer != "":
		_shop_code_buffer = _shop_code_buffer.substr(0, _shop_code_buffer.length() - 1)
	_update_shop_key_display()
	Sfx.play("ui_click")


func _shop_key_clear() -> void:
	_shop_code_buffer = ""
	_update_shop_key_display()
	Sfx.play("ui_click")


func _shop_key_submit() -> void:
	var txt := _shop_code_buffer
	_close_shop_keyboard()
	if _shop_code_edit != null:
		_shop_code_edit.text = txt
	_shop_redeem_code()


func _on_code_btn_pressed() -> void:
	# С клавиатуры/мыши: если в поле уже что-то набрано — проверяем код; если пусто — открываем экранную клавиатуру.
	if _shop_code_edit != null and _shop_code_edit.text.strip_edges() != "":
		_shop_redeem_code()
		return
	_open_shop_keyboard()


func _on_code_edit_gui_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if jb.pressed and jb.button_index == JOY_BUTTON_A:
			if _shop_code_edit != null:
				_shop_code_edit.accept_event()
			_open_shop_keyboard()
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER):
			if _shop_code_edit != null:
				_shop_code_edit.accept_event()
			_shop_redeem_code()


func _shop_pick_skin_index(i: int) -> void:
	var list := ToolSkins.skins_for_tool(_shop_sel_tool)
	if i < 0 or i >= list.size():
		return
	_shop_sel_skin = str((list[i] as Dictionary).get("id", ""))
	Sfx.play("ui_click")
	_refresh_shop()
	_shop_focus_action()


func _skin_msg(text: String, color: Color) -> void:
	_skin_msg_text = text
	_skin_msg_color = color
	if _shop_skin_msg != null:
		_shop_skin_msg.text = text
		_shop_skin_msg.add_theme_color_override("font_color", color)


func _shop_on_skin_main_pressed() -> void:
	if profile == null:
		return
	var sid := _shop_sel_skin
	var sd := ToolSkins.skin(sid)
	if sd.is_empty():
		return
	var tool_id := str(sd.get("tool", ""))
	var info: Dictionary = ToolSkins.unlock_info(profile, sd)
	match str(info.get("action", "")):
		"equip":
			if profile.equip_skin(sid):
				Sfx.play("equip", -4.0, 1.05, 0.05, 0.05)
				_skin_msg("СКИН «%s» НАДЕТ НА «%s»" % [str(sd["name"]), ProfileData.tool_name(tool_id)], Color(0.62, 0.95, 0.72))
				_after_shop_change()
		"buy":
			if profile.buy_skin(sid):
				profile.equip_skin(sid)
				Sfx.play("coin", -3.0, 1.0, 0.05, 0.05)
				_skin_msg("КУПЛЕНО И НАДЕТО: «%s» · −$%s" % [str(sd["name"]), ToolSkins.fmt_money(int(info.get("price", 0)))], Color(0.62, 0.95, 0.72))
				_after_shop_change()
		"ad":
			_begin_skin_ad(sid)


## Секретный код легендарного скина (поле ввода в магазине скинов).
func _shop_redeem_code() -> void:
	if profile == null or _shop_code_edit == null:
		return
	var typed := _shop_code_edit.text.strip_edges().to_upper()
	_shop_code_edit.text = ""
	if typed == "":
		return
	# Код можно набрать в русской раскладке (ЕРЩК → THOR): normalize_code переводит буквы ЙЦУКЕН в QWERTY.
	var code := ToolSkins.normalize_code(typed)
	if not ToolSkins.CODES.has(code):
		_skin_msg("КОД «%s» НЕ НАЙДЕН" % typed, Color(1.0, 0.55, 0.55))
		Sfx.play("task_fail", -8.0, 1.2, 0.03, 0.1)
		return
	var sid := str(ToolSkins.CODES[code])
	if profile.owns_skin(sid):
		_skin_msg("КОД «%s» УЖЕ АКТИВИРОВАН — СКИН В КОЛЛЕКЦИИ" % code, UITheme.YELLOW)
		return
	var got: String = profile.redeem_skin_code(code)
	if got == "":
		return
	profile.equip_skin(got)
	_grant_skin_unlocks(false)
	_save_profile()
	_shop_sel_tool = str(ToolSkins.skin(got).get("tool", _shop_sel_tool))
	_shop_sel_skin = got
	_shop_preview_key = ""
	_skin_msg("КОД ПРИНЯТ: ЛЕГЕНДАРНЫЙ СКИН «%s» ПОЛУЧЕН И НАДЕТ!" % str(ToolSkins.skin(got).get("name", "")), UITheme.YELLOW)
	_show_system_toast("СЕКРЕТНЫЙ КОД: ЛЕГЕНДАРНЫЙ СКИН «%s»!" % str(ToolSkins.skin(got).get("name", "")), UITheme.YELLOW)
	Sfx.play("coin", -2.0, 0.8, 0.06, 0.06)
	_refresh_shop()
	_refresh_hub()


## Реклама за обычный скин: запускается из магазина скинов (в меню), награда выдаётся в _finish_ad().
func _begin_skin_ad(skin_id: String) -> void:
	if state != State.MENU or profile == null or ad_root == null:
		return
	var sd := ToolSkins.skin(skin_id)
	if sd.is_empty() or str(sd.get("unlock", {}).get("kind", "")) != "ad" or profile.owns_skin(skin_id):
		return
	_ad_skin_pending = skin_id
	state = State.AD
	if _ad_reward_label != null:
		_ad_reward_label.text = "НАГРАДА: ОБЫЧНЫЙ СКИН «%s» ДЛЯ «%s»" % [str(sd["name"]), ProfileData.tool_name(str(sd.get("tool", "")))]
	ad_root.visible = true
	ad_root.move_to_front()
	_ad_total = Monetization.REWARD_AD_DURATION
	_ad_time_left = _ad_total
	_ad_bar.set_value(0.0)
	_ad_time_label.text = "ОСТАЛОСЬ %.1fс" % _ad_time_left
	Monetization.begin_rewarded_ad()
	Sfx.play("ui_click")


func _set_shop_btn(b: Button, text: String, enabled: bool, disabled_font: Color = Color(0.6, 0.65, 0.73, 0.7)) -> void:
	b.text = text
	b.disabled = not enabled
	b.add_theme_color_override("font_disabled_color", disabled_font)


func _shop_buy_tool(id: String) -> void:
	if profile.buy_tool(id):
		Sfx.play("coin", -3.0, 1.0, 0.05, 0.05)
		_after_shop_change()


func _shop_upgrade_tool(id: String) -> void:
	if profile.upgrade_tool(id):
		Sfx.play("coin", -3.0, 0.9, 0.05, 0.05)
		_after_shop_change()


func _shop_on_buy_pressed() -> void:
	_shop_buy_tool(_shop_sel_tool)


func _shop_on_upgrade_pressed() -> void:
	_shop_upgrade_tool(_shop_sel_tool)


func _shop_on_inventory_pressed() -> void:
	_shop_toggle_equip(_shop_sel_tool)


## Кнопка «ДОБАВИТЬ В ИНВЕНТАРЬ / УБРАТЬ ИЗ ИНВЕНТАРЯ»: кладёт купленный инструмент в свободный слот
## или убирает его из инвентаря (если слоты заняты или это последний инструмент — profile.toggle_equip вернёт "").
func _shop_toggle_equip(id: String) -> void:
	var res: String = profile.toggle_equip(id)
	if res == "":
		return
	if res == "equipped":
		Sfx.play("equip", -4.0, 1.05, 0.05, 0.05)
	else:
		Sfx.play("equip", -6.0, 0.85, 0.05, 0.05)
	_after_shop_change()


func _shop_buy_streamer(id: String) -> void:
	if profile.buy_streamer(id):
		Sfx.play("coin", -3.0, 0.85, 0.05, 0.05)
		_after_shop_change()


func _shop_select_streamer(id: String) -> void:
	if profile.select_streamer(id):
		Sfx.play("equip", -4.0, 0.9, 0.05, 0.05)
		_after_shop_change()


func _shop_on_streamer_pressed() -> void:
	# Одна кнопка «Купить/Выбрать»: покупаем и сразу выбираем стримера, либо просто выбираем купленного.
	var id := _shop_sel_streamer
	if profile.is_streamer_owned(id):
		_shop_select_streamer(id)
		return
	if profile.buy_streamer(id):
		profile.select_streamer(id)
		Sfx.play("coin", -3.0, 0.85, 0.05, 0.05)
		_after_shop_change()


func _after_shop_change() -> void:
	_save_profile()
	_refresh_shop()
	_refresh_hub()


func _shop_show_preview(key: String, cb: Callable) -> void:
	if _shop_preview_key == key:
		return
	_shop_preview_key = key
	if _shop_preview != null:
		cb.call()


func _refresh_shop() -> void:
	if _shop_tools_box == null or profile == null:
		return
	_shop_money_label.text = "БАЛАНС: $%s" % UITheme.format_money(profile.money)
	_shop_peak_label.text = "ПИК ОНЛАЙНА: %s" % UITheme.format_money(profile.peak_online)
	_shop_slots_label.text = "СЛОТОВ: %d  ·  В ЛОАДАУТЕ: %d  ·  СТРИМЕР: %s" % [profile.slots(), profile.loadout.size(), str(profile.owned_streamer_cfg().get("name", "ГЕРОЙ"))]
	_shop_style_tab(_shop_tab)
	_shop_tools_page.visible = _shop_tab == "tools"
	_shop_streamers_page.visible = _shop_tab == "streamers"
	_shop_skins_page.visible = _shop_tab == "skins"
	if _shop_tab == "skins":
		_refresh_shop_skin_cards()
	# ---- иконки инструментов
	for i in _shop_tools_box.get_child_count():
		var b: Control = _shop_tools_box.get_child(i)
		var t := ProfileData.tool_cfg(str(b.get("item_id")))
		var id := str(t["id"])
		var owned: bool = profile.is_tool_owned(id)
		var unlocked: bool = profile.is_tool_unlocked(id)
		var price := int(t["price"])
		var st := "locked"
		var status := ""
		var col := Color(1.0, 0.5, 0.54)
		if owned:
			if profile.is_equipped(id):
				st = "equipped"
				status = "В ИНВЕНТАРЕ"
				col = Color(1.0, 0.85, 0.36)
			else:
				st = "owned"
				status = "КУПЛЕНО"
				col = Color(0.55, 0.93, 0.68)
		elif not unlocked:
			st = "locked"
			status = "ПИК %s" % UITheme.format_money(int(t["peak"]))
			col = Color(1.0, 0.5, 0.54)
		elif profile.money < price:
			st = "available"
			status = "$%s · МАЛО" % UITheme.format_money(price)
			col = Color(1.0, 0.62, 0.5)
		else:
			st = "available"
			status = "$%s" % UITheme.format_money(price)
			col = Color(0.55, 0.93, 1.0)
		_shop_icon_set(b, st, status, col, _shop_tab == "tools" and _shop_sel_tool == id)
	# ---- иконки стримеров
	for i in _shop_streamers_box.get_child_count():
		var sb: Control = _shop_streamers_box.get_child(i)
		var s := ProfileData.streamer_cfg(str(sb.get("item_id")))
		var sid := str(s["id"])
		var s_owned: bool = profile.is_streamer_owned(sid)
		var s_unlocked: bool = profile.is_streamer_unlocked(sid)
		var s_price := int(s["price"])
		var s_selected: bool = profile.selected_streamer == sid
		var sst := "locked"
		var sstatus := ""
		var scol := Color(1.0, 0.5, 0.54)
		if s_selected:
			sst = "selected"
			sstatus = "ВЫБРАН"
			scol = Color(1.0, 0.85, 0.36)
		elif s_owned:
			sst = "owned"
			sstatus = "КУПЛЕН"
			scol = Color(0.55, 0.93, 0.68)
		elif not s_unlocked:
			sst = "locked"
			sstatus = "ПИК %s" % UITheme.format_money(int(s["peak"]))
			scol = Color(1.0, 0.5, 0.54)
		elif profile.money < s_price:
			sst = "available"
			sstatus = "$%s · МАЛО" % UITheme.format_money(s_price)
			scol = Color(1.0, 0.62, 0.5)
		else:
			sst = "available"
			sstatus = "$%s" % UITheme.format_money(s_price)
			scol = Color(0.55, 0.93, 1.0)
		_shop_icon_set(sb, sst, sstatus, scol, _shop_tab == "streamers" and _shop_sel_streamer == sid)
	_shop_update_detail()
	_shop_update_pad_defaults()


## Явные соседи фокуса для вкладки «СКИНЫ» (навигация с геймпада по D-pad):
## стрелки инструмента ↔ карточки скинов ↔ поле кода и кнопка «ВВЕСТИ КОД» ↔ кнопка действия.
func _ensure_shop_skin_focus() -> void:
	if _skin_focus_ready or _shop_code_edit == null or _shop_code_btn == null or _shop_btn_skin_main == null:
		return
	if _shop_skin_prev_btn == null or _shop_skin_next_btn == null or _shop_skin_cards.size() < 3:
		return
	if not _shop_code_edit.is_inside_tree() or not _shop_btn_skin_main.is_inside_tree() or not _shop_skin_prev_btn.is_inside_tree():
		return
	_skin_focus_ready = true
	var last_i := _shop_skin_cards.size() - 1
	_link_focus(_shop_skin_prev_btn, "right", _shop_skin_next_btn)
	_link_focus(_shop_skin_prev_btn, "bottom", _shop_skin_cards[0])
	_link_focus(_shop_skin_next_btn, "left", _shop_skin_prev_btn)
	_link_focus(_shop_skin_next_btn, "bottom", _shop_skin_cards[0])
	for i in _shop_skin_cards.size():
		var card: Control = _shop_skin_cards[i]
		_link_focus(card, "top", _shop_skin_next_btn if i == 0 else _shop_skin_cards[i - 1])
		_link_focus(card, "bottom", _shop_skin_cards[i + 1] if i < last_i else _shop_code_edit)
	_link_focus(_shop_code_edit, "top", _shop_skin_cards[last_i])
	_link_focus(_shop_code_edit, "right", _shop_code_btn)
	_link_focus(_shop_code_edit, "bottom", _shop_btn_skin_main)
	_link_focus(_shop_code_btn, "left", _shop_code_edit)
	_link_focus(_shop_code_btn, "top", _shop_skin_cards[last_i - 1])
	_link_focus(_shop_code_btn, "bottom", _shop_btn_skin_main)
	_link_focus(_shop_btn_skin_main, "top", _shop_code_btn)
	_link_focus(_shop_btn_skin_main, "left", _shop_skin_cards[last_i])


func _link_focus(from: Control, side: String, to: Control) -> void:
	if from == null or to == null:
		return
	var sd := SIDE_TOP
	match side:
		"right": sd = SIDE_RIGHT
		"bottom": sd = SIDE_BOTTOM
		"left": sd = SIDE_LEFT
	from.set_focus_neighbor(sd, from.get_path_to(to))


## Карточки скинов выбранного инструмента (вкладка «СКИНЫ»): название, редкость и статус получения.
func _refresh_shop_skin_cards() -> void:
	if profile == null or _shop_skin_tool_label == null:
		return
	_ensure_shop_skin_focus()
	var ids: Array = ProfileData.all_tool_ids()
	if not ids.has(_shop_sel_tool):
		_shop_sel_tool = str(ids[0])
	_shop_skin_tool_label.text = "%s  (%d/%d)" % [ProfileData.tool_name(_shop_sel_tool), ids.find(_shop_sel_tool) + 1, ids.size()]
	var list := ToolSkins.skins_for_tool(_shop_sel_tool)
	var owned_tool: bool = profile.is_tool_owned(_shop_sel_tool)
	for i in _shop_skin_card_nodes.size():
		var nd: Dictionary = _shop_skin_card_nodes[i]
		var btn: Button = nd["btn"]
		var stripe: ColorRect = nd["stripe"]
		var nl: Label = nd["name"]
		var sl: Label = nd["sub"]
		if i >= list.size():
			btn.visible = false
			continue
		btn.visible = true
		var sd: Dictionary = list[i]
		var info: Dictionary = ToolSkins.unlock_info(profile, sd)
		var rcol: Color = info.get("color", ToolSkins.rarity(int(sd["rarity"]))["color"])
		var rbase: Color = ToolSkins.rarity(int(sd["rarity"]))["color"]
		var selected: bool = str(sd["id"]) == _shop_sel_skin
		var owned: bool = bool(info.get("owned", false))
		nl.text = str(sd["name"])
		var sub := str(ToolSkins.rarity(int(sd["rarity"]))["name"])
		var u: Dictionary = sd.get("unlock", {})
		if not owned:
			match str(u.get("kind", "")):
				"ad":
					sub += " · РЕКЛАМА / ЕЖЕДНЕВНЫЙ ВХОД"
				"money":
					sub += " · $" + ToolSkins.fmt_money(int(u.get("price", 0)))
					if not owned_tool:
						sub += " · НУЖЕН ИНСТРУМЕНТ"
				"code":
					sub += " · СЕКРЕТНЫЙ КОД"
				_:
					sub += " · " + ToolSkins.cond_text(str(u.get("cond", "")))
		else:
			sub += " · " + str(info.get("text", ""))
		sl.text = sub
		sl.add_theme_color_override("font_color", rcol if (selected or owned) else Color(0.6, 0.67, 0.8))
		stripe.color = rcol
		nl.add_theme_color_override("font_color", Color.WHITE if (selected or owned) else Color(0.76, 0.81, 0.92))
		if selected:
			var bg_s := Color(rbase.r * 0.22, rbase.g * 0.22, rbase.b * 0.22, 0.98)
			btn.add_theme_stylebox_override("normal", UITheme.style(bg_s, rcol, 2, 0, 0, 8, 4, 8, 4, 3))
			btn.add_theme_stylebox_override("hover", UITheme.style(bg_s.lightened(0.06), rcol.lightened(0.2), 2, 0, 0, 8, 4, 8, 4, 3))
			btn.add_theme_stylebox_override("pressed", UITheme.style(bg_s, rcol, 2, 0, 0, 8, 4, 8, 4, 3))
		else:
			var bcol := Color(rbase.r, rbase.g, rbase.b, 0.62 if owned else 0.24)
			var bg := Color(0.06, 0.075, 0.135, 0.96) if owned else Color(0.04, 0.05, 0.095, 0.92)
			btn.add_theme_stylebox_override("normal", UITheme.style(bg, bcol, 2 if owned else 1, 0, 0, 8, 4, 8, 4, 3))
			btn.add_theme_stylebox_override("hover", UITheme.style(bg.lightened(0.06), rcol, 2, 0, 0, 8, 4, 8, 4, 3))
			btn.add_theme_stylebox_override("pressed", UITheme.style(bg, rcol, 2, 0, 0, 8, 4, 8, 4, 3))
		# Видимая рамка фокуса для навигации с геймпада.
		btn.add_theme_stylebox_override("focus", UITheme.style(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.92), 2, 0, 0, 8, 4, 8, 4, 3))
	if _shop_skin_msg != null:
		_shop_skin_msg.text = _skin_msg_text
		_shop_skin_msg.add_theme_color_override("font_color", _skin_msg_color)


func _shop_update_detail() -> void:
	if _shop_tab == "tools":
		var t := ProfileData.tool_cfg(_shop_sel_tool)
		var id := str(t["id"])
		_shop_sel_tool = id
		var owned: bool = profile.is_tool_owned(id)
		var unlocked: bool = profile.is_tool_unlocked(id)
		var lvl: int = profile.tool_level(id)
		var maxlvl := int(t.get("max_level", 3))
		var price := int(t["price"])
		var equipped: bool = profile.is_equipped(id)
		var tname := str(t["name"])
		_shop_name_label.text = tname
		# Длинные названия («АВТОМАТ КАЛАШНИКОВА», «ГИДРАВЛИЧЕСКИЙ ДОМКРАТ») — меньшим кеглем, чтобы влезали в строку.
		_shop_name_label.add_theme_font_size_override("font_size", UITheme.fs(22 if tname.length() <= 12 else (18 if tname.length() <= 16 else 14)))
		_shop_name_label.add_theme_color_override("font_color", UITheme.WHITE if (owned or unlocked) else Color(0.62, 0.64, 0.7))
		_shop_tag_label.text = str(t["tag"])
		_shop_desc_label.text = str(t["desc"])
		_shop_perk_label.add_theme_color_override("font_color", Color(0.64, 0.93, 0.72))
		_shop_perk_label.text = "БОНУС: %s  ·  УРОВЕНЬ %d/%d" % [str(t["perk"]), lvl, maxlvl]
		if not owned:
			if unlocked:
				if profile.money >= price:
					_shop_status_label.text = "ЦЕНА: $%s" % UITheme.format_money(price)
					_shop_status_label.add_theme_color_override("font_color", UITheme.CYAN)
				else:
					_shop_status_label.text = "НЕ ХВАТАЕТ $%s" % UITheme.format_money(price - profile.money)
					_shop_status_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.5))
			else:
				_shop_status_label.text = "ЗАКРЫТО · НУЖЕН ПИК ОНЛАЙНА: %s" % UITheme.format_money(int(t["peak"]))
				_shop_status_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.54))
		else:
			var slots_full: bool = profile.loadout.size() >= profile.slots()
			if equipped:
				_shop_status_label.text = "В ИНВЕНТАРЕ · УР. %d/%d" % [lvl, maxlvl]
				_shop_status_label.add_theme_color_override("font_color", UITheme.YELLOW)
			elif slots_full:
				_shop_status_label.text = "КУПЛЕНО · НЕ В ИНВЕНТАРЕ · СЛОТЫ %d/%d" % [profile.loadout.size(), profile.slots()]
				_shop_status_label.add_theme_color_override("font_color", Color(1.0, 0.66, 0.5))
			else:
				_shop_status_label.text = "КУПЛЕНО · НЕ В ИНВЕНТАРЕ"
				_shop_status_label.add_theme_color_override("font_color", Color(0.6, 0.95, 0.72))
		# Кнопки: «КУПИТЬ», «ПРОКАЧАТЬ» (только для купленного) и «ДОБАВИТЬ В ИНВЕНТАРЬ / УБРАТЬ ИЗ ИНВЕНТАРЯ».
		_shop_btn_streamer.visible = false
		_shop_btn_buy.visible = true
		_shop_btn_upgrade.visible = true
		_shop_btn_inventory.visible = true
		if owned:
			_set_shop_btn(_shop_btn_buy, "КУПЛЕНО", false, Color(0.62, 0.92, 0.72, 0.9))
		elif not unlocked:
			_set_shop_btn(_shop_btn_buy, "КУПИТЬ · ПИК %s" % UITheme.format_money(int(t["peak"])), false, Color(1.0, 0.52, 0.56, 0.75))
		elif profile.money < price:
			_set_shop_btn(_shop_btn_buy, "КУПИТЬ  $%s" % UITheme.format_money(price), false, Color(1.0, 0.66, 0.5, 0.8))
		else:
			_set_shop_btn(_shop_btn_buy, "КУПИТЬ  $%s" % UITheme.format_money(price), true)
		var cost: int = profile.next_upgrade_cost(id)
		if not owned:
			_set_shop_btn(_shop_btn_upgrade, "ПРОКАЧАТЬ", false, Color(0.6, 0.65, 0.73, 0.55))
		elif cost < 0:
			_set_shop_btn(_shop_btn_upgrade, "МАКС. УРОВЕНЬ", false, Color(0.62, 0.92, 0.72, 0.9))
		elif profile.money < cost:
			_set_shop_btn(_shop_btn_upgrade, "ПРОКАЧАТЬ  $%s" % UITheme.format_money(cost), false, Color(1.0, 0.75, 0.45, 0.8))
		else:
			_set_shop_btn(_shop_btn_upgrade, "ПРОКАЧАТЬ  $%s" % UITheme.format_money(cost), true)
		if not owned:
			_set_shop_btn(_shop_btn_inventory, "ДОБАВИТЬ В ИНВЕНТАРЬ", false, Color(0.6, 0.65, 0.73, 0.55))
		elif equipped:
			if profile.loadout.size() <= 1:
				# Последний инструмент в инвентаре убрать нельзя.
				_set_shop_btn(_shop_btn_inventory, "УБРАТЬ ИЗ ИНВЕНТАРЯ", false, Color(1.0, 0.75, 0.45, 0.8))
			else:
				_set_shop_btn(_shop_btn_inventory, "УБРАТЬ ИЗ ИНВЕНТАРЯ", true)
		elif profile.loadout.size() >= profile.slots():
			# Все слоты заняты — сначала нужно убрать другой инструмент.
			_set_shop_btn(_shop_btn_inventory, "ДОБАВИТЬ В ИНВЕНТАРЬ", false, Color(1.0, 0.75, 0.45, 0.8))
		else:
			_set_shop_btn(_shop_btn_inventory, "ДОБАВИТЬ В ИНВЕНТАРЬ", true)
		_shop_show_preview("tool:" + id, func() -> void: _shop_preview.show_tool(id))
	elif _shop_tab == "skins":
		var tid_sk := _shop_sel_tool
		if not ProfileData.all_tool_ids().has(tid_sk):
			tid_sk = "hammer"
			_shop_sel_tool = tid_sk
		var slist := ToolSkins.skins_for_tool(tid_sk)
		var sd: Dictionary = ToolSkins.skin(_shop_sel_skin)
		if sd.is_empty() or str(sd.get("tool", "")) != tid_sk:
			var pick_i := 0
			for k in slist.size():
				if str((slist[k] as Dictionary).get("id", "")) == profile.equipped_skin(tid_sk):
					pick_i = k
			_shop_sel_skin = str((slist[pick_i] as Dictionary).get("id", ""))
			sd = ToolSkins.skin(_shop_sel_skin)
		var sinfo: Dictionary = ToolSkins.unlock_info(profile, sd)
		var rar_i := int(sd.get("rarity", 0))
		var rar_name := str(ToolSkins.rarity(rar_i)["name"])
		var rcol: Color = ToolSkins.rarity(rar_i)["color"]
		var sname := str(sd["name"])
		_shop_name_label.text = sname
		_shop_name_label.add_theme_font_size_override("font_size", UITheme.fs(20 if sname.length() <= 14 else (16 if sname.length() <= 20 else 13)))
		_shop_name_label.add_theme_color_override("font_color", rcol.lightened(0.28))
		_shop_tag_label.text = "%s  ·  %s" % [rar_name, ProfileData.tool_name(tid_sk)]
		_shop_tag_label.add_theme_color_override("font_color", rcol)
		var desc_txt := ToolSkins.desc(sd)
		var detail_txt := str(sinfo.get("detail", ""))
		var prog_txt := str(sinfo.get("progress", ""))
		var all_txt := desc_txt
		if detail_txt != "":
			all_txt += "  " + detail_txt
		if prog_txt != "":
			all_txt += "  " + prog_txt
		_shop_desc_label.text = all_txt
		_shop_status_label.text = str(sinfo.get("text", ""))
		_shop_status_label.add_theme_color_override("font_color", sinfo.get("color", rcol))
		var mech: Dictionary = sd.get("mech", {})
		if not mech.is_empty() and str(mech.get("text", "")) != "":
			_shop_perk_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
			_shop_perk_label.text = "ЛЕГЕНДАРНАЯ МЕХАНИКА · " + str(mech["text"])
		elif rar_i == 2:
			_shop_perk_label.add_theme_color_override("font_color", Color(0.86, 0.68, 1.0))
			_shop_perk_label.text = "ЭПИЧЕСКИЙ СКИН: НОВАЯ РАСКРАСКА + ИЗМЕНЕНИЕ МОДЕЛИ + СВЕЧЕНИЕ И ПАРЯЩИЕ ИСКРЫ"
		elif rar_i == 1:
			_shop_perk_label.add_theme_color_override("font_color", Color(0.56, 0.82, 1.0))
			_shop_perk_label.text = "РЕДКИЙ СКИН: НОВАЯ РАСКРАСКА + АКЦЕНТНЫЕ НАКЛАДКИ НА МОДЕЛЬ"
		elif str(sd.get("kind", "")) == "festive":
			_shop_perk_label.add_theme_color_override("font_color", Color(0.72, 0.8, 0.92))
			_shop_perk_label.text = "ОБЫЧНЫЙ СКИН: ТОЛЬКО РАСКРАСКА КОРПУСА. ВЫБИРАЕТСЯ И НАДЕВАЕТСЯ НА ИНСТРУМЕНТ."
		else:
			_shop_perk_label.add_theme_color_override("font_color", Color(0.72, 0.8, 0.92))
			_shop_perk_label.text = "СТАРТОВЫЙ СКИН: ЗАВОДСКАЯ РАСКРАСКА, ДОСТУПЕН С НАЧАЛА"
		_shop_btn_streamer.visible = false
		_shop_btn_skin_main.visible = true
		_shop_btn_buy.visible = false
		_shop_btn_upgrade.visible = false
		_shop_btn_inventory.visible = false
		match str(sinfo.get("action", "")):
			"equip":
				if bool(sinfo.get("equipped", false)):
					_set_shop_btn(_shop_btn_skin_main, "ВЫБРАН", false, Color(0.85, 0.95, 0.75, 0.95))
				else:
					_set_shop_btn(_shop_btn_skin_main, "ВЫБРАТЬ", true)
			"buy":
				var need_tool: bool = not profile.is_tool_owned(tid_sk)
				if need_tool:
					_set_shop_btn(_shop_btn_skin_main, "КУПИТЬ  $%s" % ToolSkins.fmt_money(int(sinfo.get("price", 0))), false, Color(1.0, 0.72, 0.55, 0.85))
				elif bool(sinfo.get("can_act", false)):
					_set_shop_btn(_shop_btn_skin_main, "КУПИТЬ  $%s" % ToolSkins.fmt_money(int(sinfo.get("price", 0))), true)
				else:
					_set_shop_btn(_shop_btn_skin_main, "КУПИТЬ  $%s" % ToolSkins.fmt_money(int(sinfo.get("price", 0))), false, Color(1.0, 0.66, 0.5, 0.85))
			"ad":
				_set_shop_btn(_shop_btn_skin_main, "ПОЛУЧИТЬ ЗА РЕКЛАМУ", true)
			_:
				_set_shop_btn(_shop_btn_skin_main, "НЕДОСТУПНО", false)
		_shop_show_preview("skin:" + tid_sk + ":" + _shop_sel_skin, func() -> void: _shop_preview.show_tool(tid_sk, _shop_sel_skin))
	else:
		_shop_btn_skin_main.visible = false
		var s := ProfileData.streamer_cfg(_shop_sel_streamer)
		var sid := str(s["id"])
		_shop_sel_streamer = sid
		var s_owned: bool = profile.is_streamer_owned(sid)
		var s_unlocked: bool = profile.is_streamer_unlocked(sid)
		var s_price := int(s["price"])
		var s_selected: bool = profile.selected_streamer == sid
		_shop_name_label.text = str(s["name"])
		_shop_name_label.add_theme_color_override("font_color", UITheme.WHITE if (s_owned or s_unlocked) else Color(0.62, 0.64, 0.7))
		_shop_tag_label.text = str(s["subtitle"]).to_upper()
		_shop_desc_label.text = str(s["desc"])
		_shop_perk_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.32))
		_shop_perk_label.text = "  ·  ".join(s.get("traits", []))
		if s_selected:
			_shop_status_label.text = "ВЫБРАН"
			_shop_status_label.add_theme_color_override("font_color", UITheme.YELLOW)
		elif s_owned:
			_shop_status_label.text = "КУПЛЕН · МОЖНО ВЫБРАТЬ"
			_shop_status_label.add_theme_color_override("font_color", Color(0.6, 0.95, 0.72))
		elif not s_unlocked:
			_shop_status_label.text = "ЗАКРЫТО · НУЖЕН ПИК ОНЛАЙНА: %s" % UITheme.format_money(int(s["peak"]))
			_shop_status_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.54))
		elif profile.money < s_price:
			_shop_status_label.text = "НЕ ХВАТАЕТ $%s" % UITheme.format_money(s_price - profile.money)
			_shop_status_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.5))
		else:
			_shop_status_label.text = "ЦЕНА: $%s" % UITheme.format_money(s_price)
			_shop_status_label.add_theme_color_override("font_color", UITheme.CYAN)
		_shop_btn_buy.visible = false
		_shop_btn_upgrade.visible = false
		_shop_btn_inventory.visible = false
		_shop_btn_streamer.visible = true
		if s_selected:
			_set_shop_btn(_shop_btn_streamer, "ВЫБРАН", false, Color(1.0, 0.85, 0.36, 0.95))
		elif s_owned:
			_set_shop_btn(_shop_btn_streamer, "ВЫБРАТЬ", true)
		elif not s_unlocked:
			_set_shop_btn(_shop_btn_streamer, "КУПИТЬ · НУЖЕН ПИК %s" % UITheme.format_money(int(s["peak"])), false, Color(1.0, 0.52, 0.56, 0.75))
		elif profile.money < s_price:
			_set_shop_btn(_shop_btn_streamer, "КУПИТЬ  $%s" % UITheme.format_money(s_price), false, Color(1.0, 0.66, 0.5, 0.8))
		else:
			_set_shop_btn(_shop_btn_streamer, "КУПИТЬ  $%s" % UITheme.format_money(s_price), true)
		_shop_show_preview("streamer:" + sid, func() -> void: _shop_preview.show_streamer(sid))


# ====================================================================== ПРОЛОГ (ВОКСЕЛЬНЫЕ СЦЕНЫ + ТЕКСТ)

func _build_prologue() -> void:
	prologue_root = Control.new()
	prologue_root.name = "Prologue"
	prologue_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, prologue_root)
	prologue_root.visible = false

	# Верхний и нижний градиенты для читаемости текста поверх 3D-сцены.
	var top_grad := _make_gradient_rect(prologue_root, [0.0, 1.0], [Color(0.02, 0.02, 0.05, 0.86), Color(0.02, 0.02, 0.05, 0.0)], true)
	top_grad.anchor_bottom = 0.2
	top_grad.offset_bottom = 0.0
	var bot_grad := _make_gradient_rect(prologue_root, [0.0, 1.0], [Color(0.02, 0.02, 0.05, 0.0), Color(0.02, 0.02, 0.05, 0.9)], true)
	bot_grad.anchor_top = 0.55
	bot_grad.offset_top = 0.0

	# Тонкая пиксельная рамка-«слайд».
	var frame_col := Color(1.0, 0.84, 0.3, 0.85)
	for r in [[Vector2(10, 10), Vector2(1260, 4)], [Vector2(10, 706), Vector2(1260, 4)], [Vector2(10, 10), Vector2(4, 700)], [Vector2(1266, 10), Vector2(4, 700)]]:
		var strip := ColorRect.new()
		strip.color = frame_col
		strip.position = r[0]
		strip.size = r[1]
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prologue_root.add_child(strip)

	# Верхняя панель: VIBESTREAM · ИСТОРИЯ ГЕРОЯ · счётчик · ПРОПУСТИТЬ
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	top.position = Vector2(26, 22)
	top.size = Vector2(1228, 44)
	prologue_root.add_child(top)
	var vchip := PanelContainer.new()
	vchip.add_theme_stylebox_override("panel", UITheme.style(UITheme.PINK, Color(0, 0, 0, 0), 0, 0, 0, 10, 5, 10, 5))
	vchip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vchip.add_child(UITheme.label("VIBESTREAM", 9, Color.WHITE, 0))
	top.add_child(vchip)
	var hist := UITheme.label("ИСТОРИЯ ГЕРОЯ · ВОКСЕЛЬНЫЙ ПРОЛОГ", 9, Color(1.0, 0.9, 0.95), 3)
	hist.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(hist)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	_pro_counter = UITheme.label("1 / 8", 10, Color(0.5, 0.95, 1.0), 3)
	_pro_counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_pro_counter)
	var skip_btn := UITheme.make_button("ПРОПУСТИТЬ ▸", 8, Color(0.86, 0.88, 0.95), 12, 8)
	skip_btn.pressed.connect(_finish_prologue)
	# По умолчанию фокус геймпада — на «ДАЛЕЕ ▶», а не на «ПРОПУСТИТЬ».
	skip_btn.set_meta("pad_no_autofocus", true)
	top.add_child(skip_btn)

	# Нижняя карточка с текстом истории, точками-слайдами и кнопками
	_pro_caption = PanelContainer.new()
	_pro_caption.add_theme_stylebox_override("panel", UITheme.style(Color(0.035, 0.035, 0.085, 0.93), Color(1.0, 0.38, 0.78, 0.95), 3, 18, 16, 24, 14))
	prologue_root.add_child(_pro_caption)
	_pro_caption.anchor_left = 0.5
	_pro_caption.anchor_right = 0.5
	_pro_caption.anchor_top = 1.0
	_pro_caption.anchor_bottom = 1.0
	_pro_caption.offset_left = -470.0
	_pro_caption.offset_right = 470.0
	_pro_caption.offset_top = -228.0
	_pro_caption.offset_bottom = -24.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_pro_caption.add_child(v)
	_pro_tag = UITheme.label("ГЛАВА 1 · VIBESTREAM", 8, Color(0.5, 0.95, 1.0), 3)
	v.add_child(_pro_tag)
	_pro_title_l = UITheme.label("ОБЫЧНЫЙ ПАРЕНЬ", 18, Color(1.0, 0.86, 0.32), 4)
	v.add_child(_pro_title_l)
	_pro_text = UITheme.label("", 10, Color(0.96, 0.96, 0.98), 0)
	_pro_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pro_text.custom_minimum_size = Vector2(880, 52)
	_pro_text.add_theme_constant_override("line_spacing", 6)
	v.add_child(_pro_text)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	v.add_child(nav)
	_pro_dots.clear()
	var dots_holder := HBoxContainer.new()
	dots_holder.add_theme_constant_override("separation", 6)
	dots_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nav.add_child(dots_holder)
	for i in PROLOGUE_SLIDES.size():
		var dot := PanelContainer.new()
		dot.add_theme_stylebox_override("panel", UITheme.style(Color(1, 1, 1, 0.22), Color(0, 0, 0, 0), 0, 3, 3, 2, 2))
		dot.custom_minimum_size = Vector2(26, 8)
		dots_holder.add_child(dot)
		_pro_dots.append(dot)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(sp2)
	_pro_prev_btn = UITheme.make_button("◀ НАЗАД", 9, Color(0.85, 0.88, 0.95), 16, 10)
	_pro_prev_btn.pressed.connect(_prologue_prev)
	nav.add_child(_pro_prev_btn)
	_pro_next_btn = UITheme.make_button("ДАЛЕЕ ▶", 10, UITheme.PINK, 20, 10)
	_pro_next_btn.custom_minimum_size = Vector2(210, 40)
	_pro_next_btn.pressed.connect(_prologue_next)
	nav.add_child(_pro_next_btn)


func _show_prologue() -> void:
	state = State.PROLOGUE
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	stream.stop()
	Sfx.stop_loops()
	Sfx.set_music_track("menu")
	_hide_tutorial()
	_hide_dead_overlay()
	if world_holder != null:
		world_holder.visible = false
	if player != null:
		player.set_controls(false)
		player.camera.current = false
	menu_cam.current = false
	if _menu_streamer != null:
		_menu_streamer.visible = false
	menu_root.visible = false
	if start_root != null:
		start_root.visible = false
	hud.visible = false
	pause_root.visible = false
	end_root.visible = false
	ad_root.visible = false
	if shop_root != null:
		shop_root.visible = false
	if map_select_root != null:
		map_select_root.visible = false
	if reset_root != null:
		reset_root.visible = false
	prologue_root.visible = true
	_pro_stage.visible = true
	_pro_stage.cam.current = true
	_set_prologue_slide(0)


func _hide_prologue() -> void:
	if prologue_root != null:
		prologue_root.visible = false
	if _pro_stage != null:
		_pro_stage.hide_stage()


func _set_prologue_slide(idx: int) -> void:
	_pro_slide = clampi(idx, 0, PROLOGUE_SLIDES.size() - 1)
	var s: Dictionary = PROLOGUE_SLIDES[_pro_slide]
	_pro_tag.text = str(s["tag"])
	_pro_title_l.text = str(s["title"])
	_pro_text.text = str(s["text"])
	_pro_counter.text = "%d / %d" % [_pro_slide + 1, PROLOGUE_SLIDES.size()]
	_pro_prev_btn.disabled = _pro_slide == 0
	if _pro_slide == PROLOGUE_SLIDES.size() - 1:
		_pro_next_btn.text = "К ОБУЧЕНИЮ ▶"
	elif _pro_slide == 0:
		_pro_next_btn.text = "НАЧАТЬ ИСТОРИЮ ▶"
	else:
		_pro_next_btn.text = "ДАЛЕЕ ▶"
	for i in _pro_dots.size():
		var dot: PanelContainer = _pro_dots[i]
		var active: bool = i == _pro_slide
		dot.add_theme_stylebox_override("panel", UITheme.style(Color(1.0, 0.42, 0.78, 1.0) if active else Color(1, 1, 1, 0.22), Color(0, 0, 0, 0), 0, 3, 3, 2, 2))
		dot.custom_minimum_size = Vector2(40 if active else 16, 8)
	_pro_caption.modulate.a = 0.0
	_pro_stage.show_slide(_pro_slide)
	Sfx.play("story_pop", -6.0, 1.0, 0.04, 0.03)


func _prologue_next() -> void:
	if state != State.PROLOGUE:
		return
	if _pro_slide >= PROLOGUE_SLIDES.size() - 1:
		_finish_prologue()
	else:
		_set_prologue_slide(_pro_slide + 1)


func _prologue_prev() -> void:
	if state != State.PROLOGUE or _pro_slide <= 0:
		return
	_set_prologue_slide(_pro_slide - 1)


func _finish_prologue() -> void:
	if state != State.PROLOGUE:
		return
	profile.prologue_seen = true
	_save_profile()
	_hide_prologue()
	Sfx.play("ui_click")
	if not profile.tutorial_done:
		_start_tutorial()
	else:
		if world_holder != null:
			world_holder.visible = true
		_world_is_demo = false
		_load_world(profile.selected_map)
		_show_menu("story")


# ====================================================================== ОБУЧЕНИЕ (ДОМИК С 3 КОМНАТАМИ И РОБОТ К.У.Б., БЕЗ СТРИМА)

func _start_tutorial() -> void:
	state = State.TUTORIAL
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	stream.stop()
	_hide_prologue()
	_hide_dead_overlay()
	menu_root.visible = false
	if start_root != null:
		start_root.visible = false
	help_root.visible = false
	pause_root.visible = false
	end_root.visible = false
	ad_root.visible = false
	hud.visible = false
	if shop_root != null:
		shop_root.visible = false
	if map_select_root != null:
		map_select_root.visible = false
	if reset_root != null:
		reset_root.visible = false
	if _menu_streamer != null:
		_menu_streamer.visible = false
	if world_holder != null:
		world_holder.visible = true
	_load_world("tutorial")
	if player == null or world == null or world.map_id != "tutorial":
		return
	world_holder.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.camera.current = true
	menu_cam.current = false
	var tut_loadout: Array = ["hammer", "drill"]
	player.apply_loadout(tut_loadout, ProfileData.streamer_cfg("hero"), {})
	player.apply_skins(profile.active_skins())
	player.setup_spawn(world.spawn_point, world.spawn_yaw)
	player.set_controls(true)
	player.tool_view.select_slot(0)
	_tut_hammer = 0
	_tut_drill = 0
	_tut_table_done = false
	_set_tutorial_step(0)
	Sfx.set_paused(false)
	Sfx.stop_loops()
	Sfx.set_music_track("menu")
	Sfx.play("kub_beep", -5.0, 1.0, 0.03, 0.05)


func _hide_tutorial() -> void:
	if tutorial_hud != null:
		tutorial_hud.close()


func _tutorial_config(step: int) -> Dictionary:
	match step:
		0:
			return {
				"title": "ЗНАКОМСТВО",
				"text": "Привет! Я К.У.Б. — Кибернетический Учебный Бот. Заходи в дом: WASD — идти, мышь — смотреть, SHIFT — бег, SPACE — прыжок. Жми «ПРОПУСТИТЬ ОБУЧЕНИЕ», если хочешь сразу к делу.",
				"text_pad": "Привет! Я К.У.Б. — Кибернетический Учебный Бот. Заходи в дом: {ls} — идти, {rs} — смотреть, {l3} — бег, {a} — прыжок. Жми «ПРОПУСТИТЬ ОБУЧЕНИЕ» (или {start}), если хочешь сразу к делу.",
				"kub": Vector3(1.75, 1.55, 5.6), "marker": "", "mood": "happy",
			}
		1:
			return {
				"title": "КУВАЛДА",
				"text": "Возьми кувалду — клавиша 1. Подойди к помеченной стене в левой комнате и бей ЛКМ! Кирпич и штукатурка крошатся по-разному: бетон и камень куда прочнее.",
				"text_pad": "Кувалда уже в руках. Подойди к помеченной стене в левой комнате и бей {rt}! Кирпич и штукатурка крошатся по-разному: бетон и камень куда прочнее.",
				"kub": Vector3(-2.35, 1.9, -0.35), "marker": "hammer", "mood": "idle",
			}
		2:
			return {
				"title": "ДРЕЛЬ",
				"text": "Отлично! Теперь дрель — клавиша 2. Наведись на деревянную балку слева и зажми ЛКМ: дрель высверлит точное отверстие, а прочные материалы поддаются медленнее.",
				"text_pad": "Отлично! Переключи инструмент на дрель — {x}. Наведись на деревянную балку слева и зажми {rt}: дрель высверлит точное отверстие, а прочные материалы поддаются медленнее.",
				"kub": Vector3(-1.9, 1.82, 1.45), "marker": "drill", "mood": "happy",
			}
		3:
			return {
				"title": "МЕБЕЛЬ В КУБИКИ",
				"text": "А теперь — кувалда (клавиша 1) и стол в центральной комнате! Мебель не просто исчезает: от ударов летят щепки, а сама она рассыпается на маленькие кубики.",
				"text_pad": "А теперь переключись обратно на кувалду — {x} — и разбей стол в центральной комнате! Мебель не просто исчезает: от ударов летят щепки, а сама она рассыпается на маленькие кубики.",
				"kub": Vector3(0.62, 1.9, 0.55), "marker": "table", "mood": "happy",
			}
		_:
			return {
				"title": "ГОТОВ!",
				"text": "Ты готов! Кувалда, дрель и немного отваги — всё, что нужно. Стрим-режим разблокирован: тебя ждут VibeStream, магазин инструментов и большие дома. Нажми «ПРОДОЛЖИТЬ»!",
				"text_pad": "Ты готов! Кувалда, дрель и немного отваги — всё, что нужно. Стрим-режим разблокирован: тебя ждут VibeStream, магазин инструментов и большие дома. Нажми {start} («ПРОДОЛЖИТЬ»)!",
				"kub": Vector3(0.5, 1.86, 0.75), "marker": "", "mood": "happy",
			}


func _set_tutorial_step(step: int) -> void:
	_tut_step = step
	if world == null or tutorial_hud == null:
		return
	var cfg := _tutorial_config(step)
	if world.kub != null and is_instance_valid(world.kub):
		world.kub.fly_to(cfg["kub"])
		world.kub.set_mood(str(cfg["mood"]))
	var mk := str(cfg["marker"])
	for key in world.tutorial_markers.keys():
		var node: Node3D = world.tutorial_markers[key]
		if is_instance_valid(node):
			node.visible = (mk != "" and str(key) == mk)
	var progress_text := "ЦЕЛЬ: ВОЙТИ В ДОМ"
	var ratio := 0.0
	match step:
		0:
			progress_text = "ЦЕЛЬ: ВОЙТИ В ДОМ"
			ratio = 0.0
		1:
			progress_text = Loc.t("ВЫБИТО КУБИКОВ: %d / %d") % [mini(_tut_hammer, TUT_HAMMER_TARGET), TUT_HAMMER_TARGET]
			ratio = float(_tut_hammer) / float(TUT_HAMMER_TARGET)
		2:
			progress_text = Loc.t("ПРОСВЕРЛЕНО: %d / %d") % [mini(_tut_drill, TUT_DRILL_TARGET), TUT_DRILL_TARGET]
			ratio = float(_tut_drill) / float(TUT_DRILL_TARGET)
		3:
			progress_text = "СТОЛ: ЦЕЛ" if not _tut_table_done else "СТОЛ: РАЗБИТ"
			ratio = 0.0
		_:
			progress_text = "ОБУЧЕНИЕ ЗАВЕРШЕНО"
			ratio = 0.0
	tutorial_hud.show_step(step, TUT_STEPS, str(cfg["title"]), str(cfg["text"]), progress_text, clampf(ratio, 0.0, 1.0), step == TUT_STEPS - 1, str(cfg["mood"]), str(cfg.get("text_pad", "")))
	if step == 0:
		tutorial_hud._bar.visible = false
	else:
		tutorial_hud._bar.visible = true
	Sfx.play("kub_beep", -8.0, 1.0 + 0.05 * float(step), 0.04, 0.08)


func _on_any_voxels_destroyed(count: int, tool: String, _world_pos: Vector3, _mats: Dictionary) -> void:
	# Общий счётчик сломанных вокселей для условий скинов (эпические «сломай N вокселей»).
	if profile != null and count > 0 and state == State.PLAYING and not _sandbox_mode:
		profile.add_skin_stat("voxels_destroyed", count)
	if state != State.TUTORIAL or count <= 0:
		return
	if tool == "hammer" and _tut_step >= 1 and _tut_step <= 2:
		_tut_hammer += count
	if tool == "drill" and _tut_step >= 1 and _tut_step <= 3:
		_tut_drill += count
	_tutorial_check_advance()


func _on_any_prop_destroyed(_kind: String, _tool: String, _world_pos: Vector3) -> void:
	# В песочнице запоминаем, какая мебель уже разбита, чтобы вернуть это при загрузке момента.
	if _sandbox_mode and state == State.PLAYING and not _moment_view:
		_sandbox_props_gone.append(_world_pos)
	# Особое условие «Склада»: взорванные топливные баки.
	if _kind == "barrel":
		_special_add("barrels", 1.0)
	if state != State.TUTORIAL:
		return
	if _tut_step == 3:
		_tut_table_done = true
		_tutorial_check_advance()


## Глушилка: чат молчит 10 секунд, активное задание доната сбрасывается (деньги остаются),
## а лайнер VIBE-747 теряет управление и падает.
func _on_jammer_activated() -> void:
	if world == null or stream == null:
		return
	# Легендарный скин «Конец эфира» глушит чат 20 секунд вместо 10.
	var jam_s := int(round(player.jammer_duration())) if player != null else 10
	var jammed_task := false
	if not _sandbox_mode and stream.active:
		jammed_task = stream.apply_jammer(float(jam_s))
	var plane_fall := false
	if world.map_id == "boeing":
		plane_fall = world.trigger_jammer_fall()
	if _sandbox_mode:
		if sandbox_ui != null:
			sandbox_ui.show_toast("ГЛУШИЛКА: ЛАЙНЕР ТЕРЯЕТ УПРАВЛЕНИЕ!" if plane_fall else "ГЛУШИЛКА: РАДИОЭФИР ПОДАВЛЕН НА %d СЕКУНД" % jam_s, UITheme.RED if plane_fall else UITheme.YELLOW)
	elif hud != null:
		if plane_fall and jammed_task:
			hud.show_toast("ГЛУШИЛКА: ЧАТ МОЛЧИТ %d С · ЗАДАНИЕ СБРОШЕНО · ЛАЙНЕР ПАДАЕТ!" % jam_s, UITheme.RED)
		elif plane_fall:
			hud.show_toast("ГЛУШИЛКА: СВЯЗЬ ПОДАВЛЕНА · ЛАЙНЕР ТЕРЯЕТ УПРАВЛЕНИЕ!", UITheme.RED)
		elif jammed_task:
			hud.show_toast("ГЛУШИЛКА: ЧАТ МОЛЧИТ %d С · ЗАДАНИЕ СБРОШЕНО, ДОНАТ ОСТАЛСЯ" % jam_s, UITheme.YELLOW)
		else:
			hud.show_toast("ГЛУШИЛКА: ЧАТ МОЛЧИТ %d СЕКУНД" % jam_s, UITheme.YELLOW)
	Diagnostics.log_event("JAMMER world=%s plane_fall=%s task_reset=%s" % [world.map_id, str(plane_fall), str(jammed_task)])


## --- Особые условия заказов -------------------------------------------------

func _special_track_enabled() -> bool:
	return state == State.PLAYING and _round_active and not _stream_finalized and not _sandbox_mode and not _daily_mode and _contract_run != null and world != null


func _on_any_structure_collapsed(count: int, _world_pos: Vector3) -> void:
	if count > 0:
		_special_add("collapses", 1.0)


func _on_any_fire_started(_world_pos: Vector3) -> void:
	_special_add("nofire", 1.0)


func _special_add(kind: String, amount: float) -> void:
	if not _special_track_enabled():
		return
	var sp: Dictionary = _contract_run.special
	if sp.is_empty() or str(sp.get("type", "")) != kind:
		return
	var title := Loc.t(str(sp.get("title", "")))
	if kind == "nofire":
		if _special_value <= 0.0:
			_special_value = 1.0
			if hud != null:
				hud.show_toast(Loc.t("ОСОБОЕ УСЛОВИЕ ПРОВАЛЕНО: %s") % title, UITheme.RED)
		return
	var target := float(sp.get("target", 1.0))
	if _special_value + 0.0001 >= target:
		return
	_special_value = minf(target, _special_value + amount)
	if _special_value + 0.0001 >= target:
		if hud != null:
			if kind == "decomp":
				hud.show_toast(Loc.t("РАЗГЕРМЕТИЗАЦИЯ ПЕРЕЖИТА · ЗАКРОЙ КОНТРАКТ ДЛЯ БОНУСА"), UITheme.GREEN)
			else:
				hud.show_toast(Loc.t("ОСОБОЕ УСЛОВИЕ ВЫПОЛНЕНО: %s · +15%% К СТАВКЕ") % title, UITheme.GREEN)
		Sfx.play("task_complete", -4.0)


## Строка статуса особого условия для паузы и итогов.
func _special_status_text(map_id: String, done: bool) -> String:
	var sp := ProfileData.contract_special(map_id)
	if sp.is_empty():
		return ""
	var title := Loc.t(str(sp.get("title", "")))
	var kind := str(sp.get("type", ""))
	if kind == "nofire":
		if _special_value > 0.0:
			return Loc.t("%s: ПРОВАЛЕНО (БЫЛО ВОЗГОРАНИЕ)") % title
		return Loc.t("%s: ВОЗГОРАНИЙ 0 / 0%s") % [title, Loc.t(" · ВЫПОЛНЕНО") if done else Loc.t(" · НУЖНО ЗАКРЫТЬ КОНТРАКТ")]
	var target := int(round(float(sp.get("target", 1.0))))
	var cur := int(round(minf(float(target), _special_value)))
	return "%s: %d / %d%s" % [title, cur, target, Loc.t(" · ВЫПОЛНЕНО") if done else ""]


func _tutorial_check_advance() -> void:
	var guard := 0
	while guard < 4:
		guard += 1
		if _tut_step == 1 and _tut_hammer >= TUT_HAMMER_TARGET:
			Sfx.play("task_complete", -4.0, 1.0, 0.02, 0.05)
			_set_tutorial_step(2)
		elif _tut_step == 2 and _tut_drill >= TUT_DRILL_TARGET:
			Sfx.play("task_complete", -4.0, 1.0, 0.02, 0.05)
			_set_tutorial_step(3)
		elif _tut_step == 3 and _tut_table_done:
			Sfx.play("task_complete", -4.0, 1.0, 0.02, 0.05)
			_set_tutorial_step(4)
		else:
			break
	# обновляем прогресс текущего шага
	if tutorial_hud != null and _tut_step == 1:
		tutorial_hud.set_progress("ВЫБИТО КУБИКОВ: %d / %d" % [mini(_tut_hammer, TUT_HAMMER_TARGET), TUT_HAMMER_TARGET], float(_tut_hammer) / float(TUT_HAMMER_TARGET))
	elif tutorial_hud != null and _tut_step == 2:
		tutorial_hud.set_progress("ПРОСВЕРЛЕНО: %d / %d" % [mini(_tut_drill, TUT_DRILL_TARGET), TUT_DRILL_TARGET], float(_tut_drill) / float(TUT_DRILL_TARGET))


func _tutorial_process(_delta: float) -> void:
	if player == null or world == null or world.map_id != "tutorial":
		return
	# Прицел обучения следует за выбранным инструментом (кувалда/дрель/молоток).
	if tutorial_hud != null and tutorial_hud._crosshair != null and player.tool_view != null:
		var ct: String = str(player.tool_view.current_tool)
		if ct != "" and ct != tutorial_hud._crosshair.tool:
			tutorial_hud._crosshair.tool = ct
			tutorial_hud._crosshair.queue_redraw()
	if world.kub != null and is_instance_valid(world.kub):
		world.kub.set_look_target(player.global_position + Vector3(0, 1.25, 0))
	if _tut_step == 0:
		var p := player.global_position
		if p.z < 1.45 and p.z > -1.6 and absf(p.x) < 3.2 and p.y > 0.35 and p.y < 1.3:
			_set_tutorial_step(1)
	elif _tut_step == 1 and _tut_hammer >= TUT_HAMMER_TARGET:
		_tutorial_check_advance()


func _finish_tutorial() -> void:
	if state != State.TUTORIAL:
		return
	profile.tutorial_done = true
	profile.money += 100
	_save_profile()
	_hide_tutorial()
	if world_holder != null:
		world_holder.visible = true
	Sfx.play("task_complete", -2.0, 1.0, 0.02, 0.05)
	Sfx.play_stinger("victory", -4.0)
	_world_is_demo = false
	_load_world(profile.selected_map)
	_show_menu("story")


func _logo(parent: Node, text: String, pos: Vector2, size_px: int, main_col: Color, shadow_col: Color, offset: Vector2) -> void:
	var sh := UITheme.pixel_label(text, size_px, shadow_col)
	sh.position = pos + offset
	parent.add_child(sh)
	var sh2 := UITheme.pixel_label(text, size_px, Color(0.02, 0.03, 0.07, 0.9))
	sh2.position = pos + Vector2(offset.x * 0.45, offset.y * 0.45)
	parent.add_child(sh2)
	var main := UITheme.pixel_label(text, size_px, main_col)
	main.position = pos
	parent.add_child(main)


func _build_help() -> void:
	help_root = Control.new()
	help_root.name = "Help"
	help_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, help_root)
	help_root.visible = false
	_add_full_rect(help_root, _scrim(0.78, true))
	var center := CenterContainer.new()
	_add_full_rect(help_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.06, 0.105, 0.97), UITheme.CYAN, 3))
	panel.custom_minimum_size = Vector2(860, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(UITheme.label("КАК ИГРАТЬ", 22, UITheme.CYAN, 4))
	v.add_child(UITheme.label("STREAM BREAKER · КРАТКОЕ РУКОВОДСТВО", 8, UITheme.MUTED, 3))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(840, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	# Геймпад: D-pad ↑/↓ и LB/RB прокручивают текст справки (см. Pad._handle_pad_scroll).
	scroll.set_meta("pad_scroll", true)
	v.add_child(scroll)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	v = content
	_help_section(v, "ГЛАВНЫЙ ЭКРАН, СЮЖЕТ И ПЕСОЧНИЦА", "При запуске открывается главный экран: слева две большие кнопки — «СЮЖЕТ» (зелёная, с иконкой здания) и «ПЕСОЧНИЦА» (жёлтая, с иконкой песка и молотка), а справа на фоне случайная локация, которую бот ломает разными инструментами; каждые 10 секунд карта меняется.\n«СЮЖЕТ» запускает пролог (если вы его ещё не видели), затем обучение у К.У.Б. в домике из трёх комнат — и открывает сюжетный хаб. В нём есть «СТРИМ», «ЗАКАЗЫ» (8 локаций), «МАГАЗИН», «ПРОКАЧКА», «РЕКОРДЫ» и «НАСТРОЙКИ»; ежедневный контракт — внутри списка заказов. Сверху справа — баланс и пиковый онлайн.\n«ПЕСОЧНИЦА» открывает отдельный хаб: без магазина, денег и онлайна, все 18 инструментов прокачаны до 3/3, все 8 карт доступны сразу. Вместо «СТРИМ» — кнопка «ПЕСОЧНИЦА». Кнопка «СБРОСИТЬ ПРОГРЕСС» (с подтверждением) удаляет сюжетное сохранение и запускает пролог заново.", UITheme.YELLOW)
	_help_controls_label = _help_section(v, "УПРАВЛЕНИЕ", _controls_help_text(), UITheme.CYAN)
	# Геймпад: та же памятка, но с картинками кнопок (показывается, когда активен геймпад).
	var pad_help := PadHint.make_rich(9, UITheme.WHITE, 0, "left")
	pad_help.custom_minimum_size = Vector2(800, 0)
	v.add_child(pad_help)
	_pad_hint_text(pad_help, "",
		"ГЕЙМПАД: {ls} — ходьба · {rs} — обзор · {rt} — удар / бурение / выстрел / луч / закладка C-4 (удерживай — серия ударов) · {lt} — взорвать все C-4 · {a} — прыжок (джетпак) · {b} — присед (нажатие-переключатель) · {l3} — бег (нажатие-переключатель) · {lb} / {rb} / {x} — инструменты · {dpad_left} / {dpad_right} — голос в опросе · {dpad_up} — чат · {dpad_down} — реклама · {y} — сесть в машину / выйти · {back} — подсказки · {start} — пауза.\nПЕСОЧНИЦА: {dpad_up} — мастерская Строителя · {dpad_down} — noclip · {r3} — записать момент · {a} / {b} / {ls} — полёт в noclip.\nМЕНЮ: {dpad} / {ls} — выбор · {a} — подтвердить · {b} — назад · R1 / L1 или RT / LT — вкладки настроек, магазина и рекордов · D-pad ←/→ на ползунке или списке — изменить значение.\nМАШИНА «ВЕКТОР S4»: {y} — сесть / выйти · {rt} — газ · {lt} — тормоз / назад · {ls} — руль · {a} — ручник · {b} / {l3} — передача вниз / вверх · {x} — фары · {rs} — обзор.")
	_help_section(v, "МУЗЫКА И ЗВУК", "У каждой части игры своя тема: спокойный лаунж «VIBESTREAM Tonight» в меню, сюжетном хабе, прологе и обучении; бодрый «Builder's Playground» в хабе песочницы и свободной игре; большая тема «On Air Anthem» на стримах-контрактах. Победа, провал, выход в эфир и вирусный момент озвучены короткими стингерами.\nГул толпы и реакции зала (восторг, «у-у-у», разочарованное «а-а-а») следуют за числом зрителей и хайпом. Удары, стекло, взрывы, обломки и шаги собраны из нескольких вариаций. Громкость музыки, звуков и общая громкость настраиваются в «НАСТРОЙКАХ» → «ЗВУК»; клавиша M мгновенно включает и выключает весь звук (шина Master).", UITheme.PINK)
	_help_section(v, "ИНВЕНТАРЬ И ИНСТРУМЕНТЫ", "У героя 4 слота, у Грома — 6, у Инженера и Клипмейкера — по 5. Набор в слотах задаётся в магазине. Всего 18 инструментов.\nКУВАЛДА — тяжёлый удар по площади; МОЛОТОК — быстрые, но слабее удары; ДРЕЛЬ — точечное бурение (зажми ЛКМ); ПИСТОЛЕТ — точные выстрелы; РПГ — ракета с взрывом; ЛАЗЕР — непрерывный луч (зажми ЛКМ); БЕНЗОПИЛА — зажми ЛКМ: быстро пилит дерево, плохо берёт бетон; ГИДРАВЛИЧЕСКИЙ ДОМКРАТ — силовой удар, выбивает стену и подбрасывает обломки; ТЕРМОРЕЗ — зажми ЛКМ: прожигает бетон и поджигает всё вокруг; ДЖЕТПАК — зажми SPACE — взлёт, отпусти — плавный спуск; C-4 — ЛКМ заложить, ПКМ взорвать все; ЛОМ — быстрые точные удары; АК-47 — очередь (зажми ЛКМ); ГРАНАТА — бросок с взрывом; КОКТЕЙЛЬ МОЛОТОВА — поджог при ударе; ФИЗ-ПУШКА — ЛКМ захватить/отпустить предмет, машину или вырвать кусок стены, ПКМ заморозить (на борту летящего самолёта удерживаемые, уроненные и брошенные предметы сохраняют скорость лайнера); ПОРТАЛЬНАЯ ПУШКА — ЛКМ синий портал, ПКМ оранжевый; ГЛУШИЛКА — 10 секунд тишины в чате, сброс задания доната (деньги остаются), падение VIBE-747, кулдаун 180 секунд.", UITheme.PINK)
	_help_section(v, "ВОКСЕЛЬНАЯ МЕБЕЛЬ", "Вся мебель и реквизит собраны из маленьких кубиков 0,05 м: столы, стулья, диваны, кровати, шкафы, стеллажи с книгами и глобусом, телевизор с трансляцией на экране, холодильник с магнитиками, кухонные тумбы с раковиной и плитой, стиральная машина, деревянные ящики, взрывные и мусорные баки, торшер, садовая скамейка и почтовый ящик.\nЛомается мебель ровно так же, как стены, — те же радиусы воронок и каналов, смещения от поверхности, сила, бюджеты энергии, селективность по твёрдости и рваный край; на один джоуль выбивается тот же объём материала (кубик 0,05 м в 15,6 раза меньше вокселя стены 0,125 м). Кувалда, молоток и домкрат выбивают воронки, дрель, пистолет, лазер, бензопила и терморез прожигают каналы; удар не толкает и не подбрасывает предмет, как не отлетают и стены. Выбитые кубики разлетаются физическими обломками, отсоединившиеся части падают сами, а предмет исчезает, только когда воксели кончились (или остаток — пара кубиков), без мгновенного рассыпания от доли урона. Взрывы C-4, РПГ и баков выбивают в мебели ту же воронку, что и в стенах (радиус × 0,7). Если предмет упал с высоты (столкнули, подбросило взрывом, сбросили с этажа), его край, которым он ударился, рассыпается кубиками: с 0,5 м — почти незаметно, с 2 м — несколько процентов, с 8+ м — примерно четверть; предмет при этом остаётся целым. Взрывные баки детонируют, когда выбито ≥10% их вокселей, от падения с высоты или от взрыва рядом.", UITheme.CYAN)
	_help_section(v, "ТРАНСПОРТ: «ВЕКТОР S4»", "У двухэтажного дома на парковке во дворе стоит полностью воксельная машина «ВЕКТОР S4» (кубики 0,05 м, как мебель и окружение): десять тусклых выцветших «старых» оттенков краски (случайный выбор), пыльные пятна и рыжие подтёки; салон наполнен — сиденья, торпедо с деревом и приборами, руль, центральная консоль с рычагом КПП и дверные карты — и виден сквозь полупрозрачные стёкла. Колёса крутятся при движении и передние поворачиваются при рулении; вымышленный логотип-ромб на капоте и «V» на багажнике, двойная решётка, L-образные ходовые огни, панорамная крыша, 5-спицевые диски. Подойди и нажми E — игрок садится, прицел-перекрестие пропадает, а вид переключается с первого лица на третье (камера за кормой; мышь или правый стик вращают обзор); после выхода прицел возвращается. Управление: W/S — газ и тормоз (после остановки S автоматически включает задний ход, W — снова первую), A/D — руль, SHIFT/CTRL — передачи R/N/1–5 (ограничивают максимальную скорость и тягу), SPACE — ручник, F — фары (светятся линзы и два прожектора), E — выйти (игрок появляется у двери). Машина ломается инструментами и взрывами, как остальные предметы: кувалда, молоток, домкрат и взрывы выбивают воксельные воронки, дрель, пистолет, лазер, бензопила, терморез, автомат и лом прожигают каналы/царапают кузов, салон и колёса; выбитые кубики разлетаются физическими обломками, а когда кубиков почти не остаётся — машина разваливается целиком. Столкновения: в непрочный материал (штукатурка, обои, дерево, забор, стекло, листва, ткань) машина проламывает проём и проезжает дальше, почти не теряя кубиков; в прочный (бетон, камень, кирпич, тёмный металл ROOF, черепица, кора) оставляет воронку и сама мнётся: на медленной скорости — немного кубиков, на средней — больше, на быстрой — много (около 24 / 171 / 703 кубиков). При очень сильном прямом ударе колесом (скорость от ~10 м/с) о прочный материал колесо может отвалиться и улететь обломком — машина теряет часть тяги, а без передних колёс почти не рулится; при 0 кубиков кузова машина разваливается полностью. Двигатель не ломается — машина продолжает ехать, пока есть кузов. HUD машины показывает скорость, передачу, фары и состояние кузова в процентах.", UITheme.CYAN)
	_help_section(v, "МАГАЗИН, ПРОКАЧКА И СТРИМЕРЫ", "В магазине две вкладки: «ИНСТРУМЕНТЫ» и «СТРИМЕРЫ». Клик по иконке показывает товар на 3D-витрине. У инструмента три кнопки — «КУПИТЬ», «ПРОКАЧАТЬ» (до 3 уровня) и «ДОБАВИТЬ В ИНВЕНТАРЬ» / «УБРАТЬ ИЗ ИНВЕНТАРЯ». У стримера одна кнопка — «КУПИТЬ/ВЫБРАТЬ».\nЧем выше пиковый онлайн, тем больше инструментов и стримеров открыто. Деньги приносит только выплата за закрытый контракт (ставка за звёзды + бонус за клипы + реклама и голосования), а также страховка при гибели стримера.\n«ПРОКАЧКА КАНАЛА» в хабе — постоянные улучшения: ДОНАТ-СТРИМ (+10% к донатам за ур.), ПРОДВИЖЕНИЕ (+8% стартовых зрителей), КЛИП-МЕЙКЕР (+25% к бонусу за клипы), СТРАХОВКА СТРИМЕРА (25% базовой выплаты при смерти), РЕКЛАМНЫЙ МЕНЕДЖЕР (+20% к награде за рекламу).\nГЕРОЙ: 4 слота, зато +15% к хайпу и зрителям за обвалы и удары по стенам.\nГРОМ: скорость −35%, прыжок −20%, донаты ×2, 6 слотов и разрушаемость +35%.\nИНЖЕНЕР: обвалы и перевес дают +60% хайпа и зрителей, но взрывчатка (C-4 и РПГ) слабее на 25%, а обычное долбление стен ценит меньше.\nКЛИПМЕЙКЕР: каждый клип считается и платит ×2, шкала клипов копится на 35% быстрее, а первый разгром каждого нового типа мебели за эфир сразу даёт клип; прямой урон −15%, донаты −20%.", UITheme.GREEN)
	_help_section(v, "ЗАКАЗЫ, ЛИФТЫ И ЛОКАЦИИ", "Восемь заказов-локаций: ДВУХЭТАЖНЫЙ ДОМ (открыт сразу), ХРУЩЁВКА (пик 300 или закрытый первый заказ), ОТЕЛЬ «ГРАНД» (пик 700), ОФИС VIBESTREAM (пик 1200), СКЛАД НА СВАЯХ (пик 1800), ЗАВОД «ГУДРОН» (пик 2600), финальная БАШНЯ VIBESTREAM (пик 3600) и авиалайнер ЛАЙНЕР VIBE-747 (пик 4200). Новый заказ открывается по порогу пика или после закрытия предыдущего хотя бы на одну звезду.\nХрущёвка — узкая высокая пятиэтажка (13×10 м, 5 этажей): в подъезде чередуются лестничные марши и квартиры по сторонам, а в бетонном ядре встроен старый тесный лифт (5 остановок). Отель «Гранд» — широкий трёхэтажный (26×10 м): 18 номеров, две парадные лестницы и большой золочёный лифт (3 остановки). Завод «Гудрон» — двухэтажный цех 17×12 м с двумя лестницами, диспетчерской со стеклянной стеной, кладовкой, цистернами и трубой на крыше. Башня VibeStream Tower — финал истории: 10 этажей, 30 м стен, лифт на 10 остановок, панорамные окна, студии и лаунжи на каждом этаже, корона с неоновой вывеской и антенной (~36 м).\nВсе три лифта собраны из воксельных кубиков и ломаются по кубикам: кувалда выбивает дыры в стенах кабины, а когда прочность кончается — кабина рассыпается на обломки и лифт перестаёт работать. Лифты ездят сами: встань у входа на этаже — кабина приедет к тебе; зайди внутрь — повезёт на следующий этаж. Если сорвёшься в шахту — упадёшь на дно, оттуда можно выбраться.\nЗемля на всех локациях — воксельная: кубики 0,25 м, пологие неровности до +0,6 м и новая детальная текстура травы с грунтом; вокруг построек, дорожек, бустов и точки старта она ровная.", UITheme.YELLOW)
	_help_section(v, "САМОЛЁТ «ЛАЙНЕР VIBE-747»", "Рейс VIBE-747 стоит на перроне у трапа: поднимись по ступеням и войди в салон через левую переднюю дверь. Двери снаружи не видно — когда ты заходишь, она плавно выдвигается из стены проёма, садится в проём (2,2 с), трап синхронно отъезжает, и лайнер разгоняется, взлетает и набирает высоту 115 м.\nФюзеляж стал шире (7,5 м): три класса обслуживания. БИЗНЕС-КЛАСС (2+2) — широкие кресла из медной кожи с оттоманами, консолями и подстаканниками; КОМФОРТ-КЛАСС (3+3, шаг 1,5 м) — бирюзовая ткань, «крылья» подголовника и экраны; ЭКОНОМ-КЛАСС (3+3, шаг 1,25 м) — синяя ткань. Кресла собраны из вокселей: мягкие подушки с кантом, спинки с карманами для журналов, откидными столиками и экранами, подлокотники. У каждого ряда своё окно прямо над подушкой, поэтому кресла не закрывают иллюминаторы. Кабина пилотов детализирована: приборная панель с шестью дисплеями, штурвалы, центральный пульт с РУДами и FMS, верхний пульт, педали и кресла с ремнями.\nОкна — настоящие прозрачные иллюминаторы в тёмных рамах. Разгерметизация начинается только от настоящей сквозной пробоины в обшивке, окне или двери (царапина или выбитая отделка её не вызывают): из дыры бьёт поток воздуха — он затягивает игрока и выбрасывает наружу, а предметы салона (кресла, полки, перегородки, буфет) постепенно рассыпаются на маленькие кубики, которые уносит в дыру. C-4 и ракеты, выпущенные в салоне, летят вместе с самолётом.\nПадение с высоты: край, которым лайнер бьётся о землю, рассыпается кубиками примерно на четверть (27–28% вокселей), остальное разламывается на 22 воксельных осколка (нос, кабина, салон, хвост, киль, 4 сегмента каждого крыла), часть сегментов дополнительно теряет кубики и раскалывается пополам. По осколкам можно бить инструментами и стрелять — они крошатся воронками и кубиками. Земля в месте удара разлетается кубиками.\nОбщее правило для воксельных предметов: если предмет падает с высоты, его край, которым он ударился, ломается на кубики — при небольшой высоте почти незаметно, при падении с 8+ м — примерно четверть.", UITheme.ORANGE)

	# Бусты временно отключены (см. GameWorld.BOOSTS_DEFAULT_ENABLED) — раздел помощи скрыт.
	_help_section(v, "ЗДОРОВЬЕ, ОГОНЬ И СМЕРТЬ", "HP уменьшается от падений, взрывов и огня. При 0 HP камера отъезжает в третье лицо, выбранный стример (герой, Гром, Инженер или Клипмейкер) падает ragdoll, появляется красная надпись «ПОТРАЧЕНО» и экран затемняется. Смерть на стриме проваливает контракт: ставка сгорает (если не куплена страховка).\nДерево, обои, забор, листва и мебель горят и обугливаются; огонь перекидывается на соседние горючие воксели.", UITheme.RED)
	_help_section(v, "СТРИМ, ДОНАТЫ, ГОЛОСОВАНИЯ И КЛИПЫ", "Донат приходит яркой карточкой: пиксельная картинка, сумма, сообщение донатера и задание с таймером. Успей выполнить — получишь бонус и рост зрителей.\nВо время эфира чат запускает опросы (два варианта, Z — первый, X — второй; голос игрока весит ×3): победивший вариант даёт хайп, зрителей, деньги к выплате или клип. Таймерные события — наплыв зрителей, рейд с соседнего канала, вирусный момент, донат-шторм. Клипы записываются за зрелищные разрушения и обрушения и увеличивают бонус к выплате.\nРеклама в ПК-прототипе — демо-вставка с наградой $150 (не более 3 раз за стрим, идёт в зачёт выплаты).", UITheme.ORANGE)
	_help_section(v, "РЕЖИМЫ: КОНТРАКТ, ЕЖЕДНЕВНЫЙ, ПЕСОЧНИЦА", "КОНТРАКТ — основной режим: 1★ за цель по разрушению без смерти, 2★ — ещё пик зрителей и задания, 3★ — ещё уложиться в норму времени, допустив не больше одного провала задания; в конце начисляется выплата.\nДонат-задания подбираются только под твой текущий инвентарь и бусты карты: без C-4 не придёт задание с C-4, без дрели — задание с дрелью.\nЕЖЕДНЕВНЫЙ КОНТРАКТ (кнопка в списке заказов) — каждый день новый модификатор (двойные донаты, волна хайпа, хрупкие стены, большой куш) на выбранной локации; результат отмечается звёздами дня.\nПЕСОЧНИЦА — свободная игра без контракта, денег, онлайна и выплат: все карты и инструменты сразу. Внизу — прямоугольник текущего инструмента, I — мастерская Строителя, N — noclip, F2 — запись момента. «РЕКОРДЫ» показывают лучшие результаты по заказам, ежедневный контракт и ленту лучших эфиров.", UITheme.CYAN)
	var outer_v := panel.get_child(0) as VBoxContainer
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	outer_v.add_child(row)
	var ok := UITheme.make_button("ПОНЯТНО", 12, UITheme.PINK, 26, 12)
	ok.custom_minimum_size = Vector2(220, 48)
	ok.pressed.connect(func() -> void:
		help_root.visible = false
		Sfx.play("ui_click"))
	row.add_child(ok)


func _open_help() -> void:
	help_root.visible = true
	Sfx.play("ui_click")


func _help_section(parent: VBoxContainer, title: String, body: String, accent: Color) -> Label:
	parent.add_child(UITheme.label(title, 10, accent, 3))
	var l := UITheme.label(body, 9, UITheme.WHITE, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(800, 0)
	parent.add_child(l)
	return l


# ====================================================================== СБРОС ПРОГРЕССА (КНОПКА В ХАБЕ + ПОДТВЕРЖДЕНИЕ)

func _build_reset() -> void:
	reset_root = Control.new()
	reset_root.name = "ResetConfirm"
	reset_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, reset_root)
	reset_root.visible = false
	_add_full_rect(reset_root, _scrim(0.8, true))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(reset_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.style(Color(0.06, 0.035, 0.05, 0.98), UITheme.RED, 3, 0, 0, 22, 18, 22, 18))
	panel.custom_minimum_size = Vector2(700, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var title := UITheme.label("СБРОСИТЬ ПРОГРЕСС?", 20, UITheme.RED, 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var txt := UITheme.label("Будут удалены: деньги, пиковый онлайн, купленные инструменты и стримеры, их прокачка, выбранный заказ, а также пройденные пролог и обучение.\n\nИгра начнётся заново — с пролога и обучения у К.У.Б. Отменить это действие нельзя.", 9, Color(0.93, 0.9, 0.95), 0)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.custom_minimum_size = Vector2(650, 0)
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(txt)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	_reset_yes_button = UITheme.make_button("СБРОСИТЬ ВСЁ", 11, UITheme.RED, 22, 13)
	_reset_yes_button.custom_minimum_size = Vector2(280, 48)
	_reset_yes_button.pressed.connect(_confirm_reset_progress)
	row.add_child(_reset_yes_button)
	_reset_cancel_button = UITheme.make_button("ОТМЕНА", 11, Color(0.82, 0.86, 0.94), 22, 13)
	_reset_cancel_button.custom_minimum_size = Vector2(280, 48)
	_reset_cancel_button.pressed.connect(_close_reset_confirm)
	row.add_child(_reset_cancel_button)


func _open_reset_confirm() -> void:
	if state != State.MENU or reset_root == null:
		return
	reset_root.visible = true
	reset_root.move_to_front()
	Sfx.play("ui_click")


func _close_reset_confirm() -> void:
	if reset_root != null:
		reset_root.visible = false
	Sfx.play("ui_click")


## Полный сброс: профиль становится как при первом запуске (деньги 150, пик 0, только кувалда и дрель,
## герой, двухэтажный дом, пролог и обучение не пройдены), сохранение перезаписывается, запускается пролог.
func _confirm_reset_progress() -> void:
	if reset_root != null:
		reset_root.visible = false
	_banked_amount = 0
	# Настройки (включая переназначение клавиш, язык и доступность) переживают сброс прогресса.
	var kept_settings: Dictionary = profile.settings.duplicate(true)
	profile = ProfileData.fresh_story()
	profile.settings = kept_settings
	_save_profile()
	selected_map = profile.selected_map
	if stream != null:
		stream.stop()
	_load_world(profile.selected_map)
	_show_prologue()
	Sfx.play("task_fail", -8.0, 0.8)


func _build_pause() -> void:
	pause_root = Control.new()
	pause_root.name = "Pause"
	pause_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, pause_root)
	pause_root.visible = false
	_add_full_rect(pause_root, _scrim(0.78, true))
	var center := CenterContainer.new()
	_add_full_rect(pause_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.06, 0.105, 0.97), UITheme.YELLOW, 3))
	panel.custom_minimum_size = Vector2(500, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var title := UITheme.label("ПАУЗА", 28, UITheme.YELLOW, 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	_pause_info = UITheme.label("", 9, UITheme.WHITE, 3)
	_pause_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_pause_info)
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)
	_pause_button(v, "ПРОДОЛЖИТЬ", UITheme.PINK, _resume_game)
	_pause_button(v, "НАСТРОЙКИ", Color(0.82, 0.86, 0.95), func() -> void: _open_settings(true))
	_pause_button(v, "ЗАНОВО", UITheme.CYAN, _restart_round)
	_pause_end_button = _pause_button(v, "ЗАВЕРШИТЬ СТРИМ", UITheme.YELLOW, func() -> void: _show_end_screen(false))
	_pause_back_button = _pause_button(v, "ВЫБРАТЬ КАРТУ", UITheme.WHITE, _return_to_menu)


func _pause_button(parent: VBoxContainer, text: String, accent: Color, cb: Callable) -> Button:
	var b := UITheme.make_button(text, 12, accent, 18, 14)
	b.custom_minimum_size = Vector2(440, 50)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build_end() -> void:
	end_root = Control.new()
	end_root.name = "End"
	end_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, end_root)
	end_root.visible = false
	_add_full_rect(end_root, _scrim(0.82, true))
	var center := CenterContainer.new()
	_add_full_rect(end_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.06, 0.105, 0.97), UITheme.PINK, 3))
	panel.custom_minimum_size = Vector2(900, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	_end_title = UITheme.label("СТРИМ ЗАВЕРШЁН", 24, UITheme.YELLOW, 4)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_end_title)
	_end_stars = UITheme.label("", 30, UITheme.YELLOW, 4)
	_end_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_end_stars)
	_end_info = UITheme.label("", 9, UITheme.WHITE, 2)
	_end_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_end_info)
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)
	_end_continue = _pause_button(v, "ПРОДОЛЖИТЬ СТРИМ", UITheme.PINK, _continue_after_end)
	_end_restart_btn = _pause_button(v, "ЗАНОВО", UITheme.CYAN, _restart_round)
	_pause_button(v, "ВЫБРАТЬ КАРТУ", UITheme.WHITE, _return_to_menu)


# ====================================================================== СМЕРТЬ («ПОТРАЧЕНО»)

func _build_dead() -> void:
	dead_root = Control.new()
	dead_root.name = "Dead"
	dead_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, dead_root)
	dead_root.visible = false
	_death_dim = ColorRect.new()
	_death_dim.color = Color(0.02, 0.008, 0.012, 0.0)
	_death_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_add_full_rect(dead_root, _death_dim)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(dead_root, center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(v)

	# Красная надпись «ПОТРАЧЕНО» с резким появлением и увеличением.
	_death_title_holder = Control.new()
	_death_title_holder.custom_minimum_size = Vector2(980, 140)
	_death_title_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_death_title_holder)
	_death_title = Label.new()
	_death_title.text = "ПОТРАЧЕНО"
	_death_title.add_theme_font_override("font", UITheme.font())
	_death_title.add_theme_font_size_override("font_size", 86)
	_death_title.add_theme_color_override("font_color", Color(1.0, 0.17, 0.2))
	_death_title.add_theme_color_override("font_shadow_color", Color(0.22, 0.0, 0.02, 0.95))
	_death_title.add_theme_constant_override("shadow_offset_x", 7)
	_death_title.add_theme_constant_override("shadow_offset_y", 7)
	_death_title.add_theme_constant_override("outline_size", 12)
	_death_title.add_theme_color_override("font_outline_color", Color(0.05, 0.0, 0.01, 0.96))
	_death_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_death_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_title_holder.add_child(_death_title)
	_death_title.position = Vector2.ZERO
	_death_title.size = Vector2(980, 140)
	_death_title.pivot_offset = Vector2(490, 70)

	_death_sub = UITheme.label("", 11, Color(1.0, 0.86, 0.86), 4)
	_death_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_death_sub.custom_minimum_size = Vector2(900, 0)
	v.add_child(_death_sub)
	_death_stats = UITheme.label("", 9, Color(0.86, 0.8, 0.82, 0.9), 3)
	_death_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_death_stats.custom_minimum_size = Vector2(900, 0)
	v.add_child(_death_stats)

	_death_btns = HBoxContainer.new()
	_death_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	_death_btns.add_theme_constant_override("separation", 22)
	_death_btns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_death_btns)
	var again := UITheme.make_button("ЗАНОВО ▶", 14, UITheme.CYAN, 26, 15)
	again.custom_minimum_size = Vector2(290, 58)
	again.pressed.connect(_restart_round)
	_death_btns.add_child(again)
	_death_buttons.append(again)
	var menu_btn := UITheme.make_button("В МЕНЮ", 14, UITheme.WHITE, 26, 15)
	menu_btn.custom_minimum_size = Vector2(290, 58)
	menu_btn.pressed.connect(_return_to_menu)
	_death_btns.add_child(menu_btn)
	_death_buttons.append(menu_btn)


func _hide_dead_overlay() -> void:
	_death_active = false
	_death_t = 0.0
	if dead_root != null:
		dead_root.visible = false
	if _death_dim != null:
		_death_dim.color = Color(0.02, 0.008, 0.012, 0.0)
	if _death_title != null:
		_death_title.visible = false
		_death_title.modulate.a = 0.0
		_death_title.scale = Vector2.ONE
	if _death_sub != null:
		_death_sub.visible = false
	if _death_stats != null:
		_death_stats.visible = false
	if _death_btns != null:
		_death_btns.visible = false
	for b in _death_buttons:
		if is_instance_valid(b):
			b.disabled = true


func _reason_text(kind: String) -> String:
	match kind:
		"fall":
			return "ПАДЕНИЕ С ВЫСОТЫ"
		"explosion":
			return "ВЗРЫВ C-4 / БАКА"
		"fire":
			return "ОГОНЬ"
		"barrel":
			return "ВЗРЫВ БАКА"
	return "НЕСЧАСТНЫЙ СЛУЧАЙ"


## Смерть в песочнице: без стрима и штрафов; показываем ragdoll Строителя и кнопки «ЗАНОВО» / «В МЕНЮ».
func _sandbox_on_player_died(kind: String) -> void:
	state = State.DEAD
	_death_active = true
	_death_t = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	hud.visible = false
	if sandbox_ui != null:
		sandbox_ui.force_close()
		sandbox_ui.set_view_mode(false)
		sandbox_ui.set_active(false)
		sandbox_ui.visible = false
	pause_root.visible = false
	end_root.visible = false
	ad_root.visible = false
	dead_root.visible = true
	_death_title.visible = false
	_death_title.modulate.a = 0.0
	_death_title.scale = Vector2(2.7, 2.7)
	_death_title.text = "СТРОИТЕЛЬ УПАЛ"
	_death_title.add_theme_font_size_override("font_size", 58)
	_death_title.add_theme_color_override("font_color", Color(1.0, 0.62, 0.22))
	_death_title.add_theme_color_override("font_shadow_color", Color(0.22, 0.08, 0.0, 0.95))
	_death_sub.visible = false
	_death_sub.modulate.a = 0.0
	_death_sub.text = "ПЕСОЧНИЦА · БЕЗ СТРИМА, ШТРАФОВ И ВЫПЛАТ"
	_death_stats.visible = false
	_death_stats.modulate.a = 0.0
	_death_stats.text = "ПРИЧИНА: %s\nНАЖМИ «ЗАНОВО», ЧТОБЫ ПРОДОЛЖИТЬ В ПЕСОЧНИЦЕ (ПОЛЗУНКИ И ВРЕМЯ СОХРАНЯЮТСЯ)" % _reason_text(kind)
	_death_btns.visible = false
	_death_btns.modulate.a = 0.0
	for b in _death_buttons:
		b.disabled = true
	_death_dim.color = Color(0.02, 0.008, 0.012, 0.0)
	Sfx.set_paused(false)
	Sfx.stop_loops()
	Sfx.set_drill(false)
	Sfx.set_jetpack(false)
	Sfx.play("task_fail", -4.0, 0.8, 0.05, 0.05)
	Sfx.play_stinger("fail", -3.0)


func _on_plane_state_changed(pstate: String) -> void:
	if state != State.PLAYING or world == null or world.map_id != "boeing" or hud == null:
		return
	match pstate:
		"roll":
			hud.show_toast("ДВЕРЬ ЗАКРЫТА · ТРАП ОТЪЕХАЛ · НАЧИНАЕМ РАЗБЕГ!", UITheme.YELLOW)
		"climb":
			hud.show_toast("ОТРЫВ ОТ ЗЕМЛИ! САМОЛЁТ ВЗЛЕТАЕТ!", UITheme.GREEN)
		"cruise":
			hud.show_toast("КРУИЗ НА ВЫСОТЕ 115 М · МОЖНО ВСЁ ЛОМАТЬ!", UITheme.CYAN)
		"falling":
			hud.show_toast("КРИТИЧЕСКИЕ ПОВРЕЖДЕНИЯ! САМОЛЁТ ПАДАЕТ!", UITheme.RED)
		"crashed":
			hud.show_toast("КРУШЕНИЕ!", UITheme.RED)
		"ground":
			hud.show_toast("ПОСАДКА ОТМЕНЕНА · ТРАП ВОЗВРАЩАЕТСЯ", UITheme.YELLOW)


func _on_decompression_started(_pos: Vector3) -> void:
	if world == null or world.map_id != "boeing":
		return
	if state == State.PLAYING and hud != null:
		hud.show_toast("РАЗГЕРМЕТИЗАЦИЯ КАБИНЫ! ДАВЛЕНИЕ ПАДАЕТ!", UITheme.RED)
		_special_add("decomp", 1.0)
	Sfx.play("task_fail", -4.0, 1.35, 0.02, 0.1)


func _on_player_died(kind: String) -> void:
	if state != State.PLAYING:
		return
	if _sandbox_mode:
		_sandbox_on_player_died(kind)
		return
	state = State.DEAD
	_death_active = true
	_death_t = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	hud.visible = false
	pause_root.visible = false
	end_root.visible = false
	ad_root.visible = false
	dead_root.visible = true
	_death_title.visible = false
	_death_title.modulate.a = 0.0
	_death_title.scale = Vector2(2.7, 2.7)
	_death_title.text = "ПОТРАЧЕНО"
	_death_title.add_theme_font_size_override("font_size", 86)
	_death_title.add_theme_color_override("font_color", Color(1.0, 0.17, 0.2))
	_death_title.add_theme_color_override("font_shadow_color", Color(0.22, 0.0, 0.02, 0.95))
	_death_sub.visible = false
	_death_sub.modulate.a = 0.0
	_death_stats.visible = false
	_death_stats.modulate.a = 0.0
	_death_btns.visible = false
	_death_btns.modulate.a = 0.0
	for b in _death_buttons:
		b.disabled = true
	_death_dim.color = Color(0.02, 0.008, 0.012, 0.0)
	var reason := _reason_text(kind)
	if stream != null:
		var r := stream.notify_player_died(kind)
		if r != "":
			reason = r
	# Смерть на стриме = провал контракта: ставка сгорает (если нет страховки), рекорд попытки не засчитывается.
	var death_res := _finalize_stream("death")
	var ins_pay := int(death_res.get("insurance_payout", 0))
	if ins_pay > 0:
		_death_sub.text = "ПРИЧИНА: %s\nКОНТРАКТ ПРОВАЛЕН · СТРАХОВКА СТРИМЕРА ВЫПЛАТИЛА $%s · КАМЕРА ПЕРЕШЛА В ВИД ОТ ТРЕТЬЕГО ЛИЦА (RAGDOLL)" % [reason, UITheme.format_money(ins_pay)]
	else:
		_death_sub.text = "ПРИЧИНА: %s\nКОНТРАКТ ПРОВАЛЕН · ВЫПЛАТА $0 · КАМЕРА ПЕРЕШЛА В ВИД ОТ ТРЕТЬЕГО ЛИЦА (RAGDOLL)" % reason
	var prog := 0
	var dead_tv: VoxelWorld = world.target_voxel() if world != null else null
	if dead_tv != null:
		prog = mini(100, int(round(dead_tv.get_progress() * 100.0)))
	var stats := ""
	if stream != null:
		var bal_note := ("СТРАХОВКА: +$%s   ·   БАЛАНС: $%s" % [UITheme.format_money(ins_pay), UITheme.format_money(profile.money)]) if ins_pay > 0 else ("БАЛАНС НЕ ИЗМЕНИЛСЯ: $%s" % UITheme.format_money(profile.money))
		stats = "ДОНАТЫ В ЭФИРЕ СГОРЕЛИ: $%s   ·   ПИК ЗРИТЕЛЕЙ: %s   ·   РАЗРУШЕНО: %d%% / %d%%   ·   В ЭФИРЕ: %s\nЗВЁЗДЫ: %s   ·   %s" % [
			UITheme.format_money(stream.money),
			UITheme.format_money(stream.peak_viewers),
			prog, int(round(float(death_res.get("goal_progress", 0.0)))),
			stream.format_time(stream.elapsed),
			ContractRun.stars_text(int(death_res.get("stars", 0))),
			bal_note,
		]
	_death_stats.text = stats
	Sfx.set_paused(false)
	Sfx.stop_loops()
	Sfx.set_drill(false)
	Sfx.set_jetpack(false)
	Sfx.play("task_fail", -4.0, 0.8, 0.05, 0.05)
	Sfx.play_stinger("fail", -2.0)
	Sfx.play_crowd_reaction("aww", -4.0)


func _process_death_overlay(delta: float) -> void:
	if not _death_active or dead_root == null:
		return
	_death_t += delta
	# Экран постепенно затемняется.
	_death_dim.color = Color(0.02, 0.008, 0.012, lerpf(0.0, 0.86, clampf((_death_t - 0.15) / 2.8, 0.0, 1.0)))
	# Надпись «ПОТРАЧЕНО» появляется резко (рывком) с увеличением и лёгкой тряской.
	var t_title := _death_t - 0.38
	if t_title >= 0.0:
		_death_title.visible = true
		var k := clampf(t_title / 0.2, 0.0, 1.0)
		var s := lerpf(2.7, 1.0, 1.0 - pow(1.0 - k, 3.0))
		if k >= 1.0:
			var aft := t_title - 0.2
			s += sin(aft * 42.0) * 0.045 * exp(-aft * 6.5)
		_death_title.scale = Vector2(s, s)
		_death_title.modulate.a = clampf(t_title / 0.08, 0.0, 1.0)
	if _death_t >= 0.72:
		_death_sub.visible = true
		_death_sub.modulate.a = clampf((_death_t - 0.72) / 0.4, 0.0, 1.0)
	if _death_t >= 1.05:
		_death_stats.visible = true
		_death_stats.modulate.a = clampf((_death_t - 1.05) / 0.4, 0.0, 1.0)
	if _death_t >= 1.55:
		_death_btns.visible = true
		_death_btns.modulate.a = clampf((_death_t - 1.55) / 0.35, 0.0, 1.0)
		for b in _death_buttons:
			if is_instance_valid(b) and b.disabled:
				b.disabled = false


func _build_ad() -> void:
	ad_root = Control.new()
	ad_root.name = "Ad"
	ad_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, ad_root)
	ad_root.visible = false
	_add_full_rect(ad_root, _scrim(0.9, true))
	var center := CenterContainer.new()
	_add_full_rect(ad_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.045, 0.055, 0.1, 0.98), UITheme.YELLOW, 3))
	panel.custom_minimum_size = Vector2(700, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	var top := UITheme.label("РЕКЛАМА · ДЕМО-ВСТАВКА ДЛЯ ПК-ПРОТОТИПА", 9, UITheme.MUTED, 3)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(top)
	var big1 := UITheme.label("ЗДЕСЬ МОЖЕТ БЫТЬ", 20, UITheme.WHITE, 4)
	big1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big1)
	var big2 := UITheme.label("ВАША РЕКЛАМА", 28, UITheme.PINK, 4)
	big2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(big2)
	var mid := UITheme.label("RUSTORE ADS · ВОЗНАГРАЖДАЕМАЯ ВСТАВКА", 9, UITheme.CYAN, 3)
	mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(mid)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	v.add_child(spacer)
	_ad_bar = GameHud.HudBar.new()
	_ad_bar.custom_minimum_size = Vector2(620, 16)
	_ad_bar.fill_color = UITheme.CYAN
	v.add_child(_ad_bar)
	_ad_time_label = UITheme.label("ОСТАЛОСЬ 3.5с", 10, UITheme.WHITE, 3)
	_ad_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_ad_time_label)
	var reward := UITheme.label("НАГРАДА: +$%d К ВЫПЛАТЕ КОНТРАКТА (ДО %d РАЗ ЗА СТРИМ)" % [Monetization.REWARD_AD_BONUS, Monetization.REWARD_AD_MAX_PER_STREAM], 11, UITheme.YELLOW, 3)
	reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(reward)
	_ad_reward_label = reward
	var note := UITheme.label("В RuStore-сборке вместо этой вставки подключается RuStore Ads SDK.", 8, UITheme.DIM, 3)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)


# ====================================================================== БРИФИНГ КОНТРАКТА

func _build_briefing() -> void:
	briefing_root = Control.new()
	briefing_root.name = "Briefing"
	briefing_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, briefing_root)
	briefing_root.visible = false
	_add_full_rect(briefing_root, _scrim(0.84, true))
	var center := CenterContainer.new()
	_add_full_rect(briefing_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.06, 0.105, 0.98), UITheme.YELLOW, 3))
	panel.custom_minimum_size = Vector2(900, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var kicker := UITheme.label("БРИФИНГ КОНТРАКТА · ПЕРЕД ЭФИРОМ", 8, UITheme.YELLOW, 3)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(kicker)
	_briefing_title = UITheme.label("", 22, UITheme.WHITE, 4)
	_briefing_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_briefing_title)
	_briefing_body = UITheme.label("", 9, Color(0.86, 0.9, 0.97), 0)
	_briefing_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_briefing_body.custom_minimum_size = Vector2(840, 0)
	v.add_child(_briefing_body)
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)
	_briefing_goals = UITheme.label("", 9, Color(1.0, 0.92, 0.72), 2)
	_briefing_goals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_briefing_goals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_briefing_goals.custom_minimum_size = Vector2(840, 0)
	v.add_child(_briefing_goals)
	_briefing_pay = UITheme.label("", 10, UITheme.GREEN, 3)
	_briefing_pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_briefing_pay)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	_briefing_start_btn = UITheme.make_button("НАЧАТЬ СТРИМ ▶", 13, UITheme.PINK, 26, 14)
	_briefing_start_btn.custom_minimum_size = Vector2(320, 52)
	_briefing_start_btn.pressed.connect(_confirm_briefing)
	row.add_child(_briefing_start_btn)
	var cancel := UITheme.make_button("ОТМЕНА", 11, Color(0.82, 0.86, 0.94), 22, 14)
	cancel.custom_minimum_size = Vector2(220, 52)
	cancel.pressed.connect(_close_briefing)
	row.add_child(cancel)
	var note := UITheme.label("Важно: сырые донаты не попадают в кошелёк напрямую — в конце стрима начисляется выплата за контракт по звёздам. Смерть на стриме проваливает контракт.", 8, UITheme.MUTED, 0)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.custom_minimum_size = Vector2(840, 0)
	v.add_child(note)


func _briefing_text_for(map_id: String) -> Dictionary:
	var cc := ProfileData.contract_cfg(map_id)
	var d := GameWorld.map_data(map_id)
	var quote := str(cc.get("quote", ""))
	var client_line := Loc.t(str(cc.get("client", "")))
	if quote != "":
		client_line += "\n«%s»" % Loc.t(quote)
	var sp := ProfileData.contract_special(map_id)
	var sp_line := ""
	if not sp.is_empty():
		sp_line = Loc.t("\nОСОБОЕ УСЛОВИЕ: %s — %s Бонус: +15%% к ставке за выполнение вместе с контрактом.") % [Loc.t(str(sp.get("title", ""))), Loc.t(str(sp.get("desc", "")))]
	return {
		"title": Loc.t("ЗАКАЗ №%d · %s — «%s»") % [int(d.get("order", 1)), Loc.t(str(d.get("name", ""))), Loc.t(str(cc.get("title", "")))],
		"body": Loc.t("%s\n%s\n\nСтартовый онлайн: %d · этажей: %d · комнат: %d · окон: %d") % [
			client_line, Loc.t(str(cc.get("brief", ""))), int(d.get("viewers", 0)),
			int(d.get("floors", 1)), int(d.get("rooms", 1)), int(d.get("windows", 0))],
		"goals": Loc.t("★ 1 — разрушить здание минимум на %d%% и не умереть\n★★ 2 — ещё и пик зрителей %d+ и выполнено заданий: %d+\n★★★ 3 — ещё и уложиться в %s с не более чем одним провалом задания\nОГРАНИЧЕНИЕ: смерть на стриме = провал контракта и выплата $0%s") % [
			int(round(float(cc.get("goal_progress", 0.0)))), int(cc.get("goal_viewers", 0)), int(cc.get("goal_tasks", 0)),
			_stream_format_time_static(float(cc.get("par_time", 240.0))), sp_line],
		"pay": Loc.t("ВЫПЛАТА: $%d за ★ · $%d за ★★ · $%d за ★★★  (+ бонус за клипы; реклама идёт в зачёт выплаты)") % [
			int(cc.get("payout", 0)), _contract_payout_preview(map_id, 2), _contract_payout_preview(map_id, 3)],
	}


func _stream_format_time_static(sec: float) -> String:
	var s := int(maxf(0.0, sec))
	return "%d:%02d" % [s / 60, s % 60]


func _contract_payout_preview(map_id: String, stars: int) -> int:
	var cc := ProfileData.contract_cfg(map_id)
	var base := int(cc.get("payout", 0))
	var step := float(cc.get("star_step", 0.35))
	if stars <= 1:
		return base
	if stars == 2:
		return base + int(round(float(base) * step))
	return base + int(round(float(base) * step * 2.0))


func _open_briefing() -> void:
	if briefing_root == null or profile == null:
		return
	var t := _briefing_text_for(profile.selected_map)
	_briefing_title.text = str(t["title"])
	_briefing_body.text = str(t["body"])
	_briefing_goals.text = str(t["goals"])
	_briefing_pay.text = str(t["pay"])
	_briefing_start_btn.text = "НАЧАТЬ СТРИМ ▶"
	briefing_root.visible = true
	briefing_root.move_to_front()
	Sfx.play("ui_click")


func _close_briefing() -> void:
	if briefing_root != null:
		briefing_root.visible = false
	Sfx.play("ui_click")


func _confirm_briefing() -> void:
	if profile != null:
		profile.briefing_seen = true
		_save_profile()
	if briefing_root != null:
		briefing_root.visible = false
	Sfx.play("ui_click")
	_start_round()


# ====================================================================== НАСТРОЙКИ

func _build_settings() -> void:
	settings_root = Control.new()
	settings_root.name = "Settings"
	settings_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, settings_root)
	settings_root.visible = false
	_add_full_rect(settings_root, _scrim(0.84, true))
	var center := CenterContainer.new()
	_add_full_rect(settings_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.06, 0.105, 0.98), UITheme.CYAN, 3))
	panel.custom_minimum_size = Vector2(980, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := UITheme.label("НАСТРОЙКИ", 22, UITheme.CYAN, 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := UITheme.label("ГРАФИКА, ЗВУК, УПРАВЛЕНИЕ, ДОСТУПНОСТЬ И ЯЗЫК", 8, UITheme.MUTED, 3)
	sub.text += "  ·  " + Loc.t("ВЕРСИЯ") + " " + Diagnostics.APP_VERSION
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	# Вкладки окна настроек.
	var tabs_row := HBoxContainer.new()
	tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs_row.add_theme_constant_override("separation", 8)
	v.add_child(tabs_row)
	_settings_tab_buttons.clear()
	for td in [["graphics", "ГРАФИКА", UITheme.YELLOW], ["audio", "ЗВУК", UITheme.GREEN], ["controls", "УПРАВЛЕНИЕ", UITheme.CYAN], ["interface", "ИНТЕРФЕЙС", UITheme.PINK], ["language", "ЯЗЫК", UITheme.ORANGE]]:
		var tb := UITheme.make_button(str(td[1]), 9, td[2], 14, 9)
		tb.custom_minimum_size = Vector2(172, 40)
		tb.pressed.connect(_settings_set_tab.bind(str(td[0])))
		tabs_row.add_child(tb)
		_settings_tab_buttons[str(td[0])] = tb
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(920, 500)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(holder)
	_settings_tab_panels.clear()
	for tid in ["graphics", "audio", "controls", "interface", "language"]:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 8)
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.anchor_left = 0.0
		page.anchor_right = 1.0
		page.anchor_top = 0.0
		page.anchor_bottom = 1.0
		page.offset_left = 10.0
		page.offset_right = -10.0
		page.offset_top = 2.0
		page.offset_bottom = -2.0
		page.visible = false
		holder.add_child(page)
		_settings_tab_panels[tid] = page
	# ---------------- ГРАФИКА ----------------
	var gp: VBoxContainer = _settings_tab_panels["graphics"]
	var gfx_title := UITheme.label("ПРЕСЕТ КАЧЕСТВА (ПЕРЕКЛЮЧАЕТСЯ НА ЛЕТУ, БЕЗ ПЕРЕЗАПУСКА)", 9, UITheme.YELLOW, 3)
	gfx_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gp.add_child(gfx_title)
	var gfx_row := HBoxContainer.new()
	gfx_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gfx_row.add_theme_constant_override("separation", 8)
	gp.add_child(gfx_row)
	_settings_gfx_buttons.clear()
	for i in Gfx.PRESETS.size():
		var gpres: Dictionary = Gfx.PRESETS[i]
		var gb := UITheme.make_button(str(gpres["name"]), 9, Color(gpres["accent"]) if gpres.has("accent") else UITheme.CYAN, 10, 11)
		gb.custom_minimum_size = Vector2(200 if i == 3 else 160, 42)
		gb.pressed.connect(func() -> void: _set_graphics_level(i))
		gfx_row.add_child(gb)
		_settings_gfx_buttons.append(gb)
	_settings_gfx_desc = UITheme.label("", 8, Color(0.86, 0.9, 0.97), 0)
	_settings_gfx_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_gfx_desc.custom_minimum_size = Vector2(860, 0)
	_settings_gfx_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gp.add_child(_settings_gfx_desc)
	_settings_gfx_fps = UITheme.label("FPS: —", 9, UITheme.GREEN, 2)
	_settings_gfx_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gp.add_child(_settings_gfx_fps)
	_settings_gfx_note = UITheme.label("", 7, UITheme.MUTED, 2)
	_settings_gfx_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_gfx_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_gfx_note.custom_minimum_size = Vector2(860, 0)
	gp.add_child(_settings_gfx_note)
	gp.add_child(_settings_sep())
	var wm_title := UITheme.label("ОКНО И ЧАСТОТА КАДРОВ", 9, UITheme.YELLOW, 3)
	wm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gp.add_child(wm_title)
	var wm_row := HBoxContainer.new()
	wm_row.alignment = BoxContainer.ALIGNMENT_CENTER
	wm_row.add_theme_constant_override("separation", 8)
	gp.add_child(wm_row)
	_window_mode_buttons.clear()
	for wi in 3:
		var wb := UITheme.make_button(["ОКНО", "ПОЛНЫЙ ЭКРАН", "БЕЗ РАМКИ"][wi], 9, UITheme.CYAN, 16, 9)
		wb.custom_minimum_size = Vector2(240, 40)
		wb.pressed.connect(_set_window_mode.bind(wi))
		wm_row.add_child(wb)
		_window_mode_buttons.append(wb)
	var res_row := HBoxContainer.new()
	res_row.alignment = BoxContainer.ALIGNMENT_CENTER
	res_row.add_theme_constant_override("separation", 12)
	gp.add_child(res_row)
	var res_l := UITheme.label("РАЗРЕШЕНИЕ ОКНА", 9, UITheme.WHITE, 2)
	res_l.custom_minimum_size = Vector2(250, 0)
	res_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	res_row.add_child(res_l)
	_res_option = OptionButton.new()
	_res_option.name = "ResolutionOption"
	_res_option.custom_minimum_size = Vector2(300, 38)
	UITheme.style_focus_control(_res_option, UITheme.CYAN)
	_res_option.add_theme_font_override("font", UITheme.body_font())
	_res_option.add_theme_font_size_override("font_size", UITheme.fs(9))
	_res_option.add_theme_color_override("font_color", UITheme.WHITE)
	_res_option.add_theme_color_override("font_hover_color", UITheme.WHITE)
	_res_option.add_theme_color_override("font_pressed_color", UITheme.WHITE)
	_res_option.add_theme_stylebox_override("normal", UITheme.style(Color(0.05, 0.065, 0.12, 0.95), Color(0.3, 0.9, 1.0, 0.5), 1, 0, 0, 12, 8, 12, 8, 2))
	_res_option.add_theme_stylebox_override("hover", UITheme.style(Color(0.08, 0.1, 0.17, 0.98), UITheme.CYAN, 1, 0, 0, 12, 8, 12, 8, 2))
	_res_option.add_theme_stylebox_override("pressed", UITheme.style(Color(0.06, 0.08, 0.14, 0.98), UITheme.CYAN, 1, 0, 0, 12, 8, 12, 8, 2))
	UITheme.style_focus_control(_res_option, Color(1, 1, 1, 0.95))
	for r in ProfileData.RESOLUTIONS:
		_res_option.add_item(str(r).replace("x", " × "))
	_res_option.item_selected.connect(_on_resolution_selected)
	res_row.add_child(_res_option)
	_vsync_check = _settings_check("ВЕРТИКАЛЬНАЯ СИНХРОНИЗАЦИЯ (VSYNC)", func(on: bool) -> void:
		profile.settings["vsync"] = on
		_apply_settings())
	gp.add_child(_vsync_check)
	var wm_note := UITheme.label("F11 — БЫСТРОЕ ПЕРЕКЛЮЧЕНИЕ ПОЛНОГО ЭКРАНА; ВЫБОР СОХРАНЯЕТСЯ МЕЖДУ ЗАПУСКАМИ.", 7, UITheme.MUTED, 2)
	wm_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gp.add_child(wm_note)
	# ---------------- ЗВУК ----------------
	var ap: VBoxContainer = _settings_tab_panels["audio"]
	var audio_title := UITheme.label("ГРОМКОСТЬ", 9, UITheme.GREEN, 3)
	audio_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ap.add_child(audio_title)
	_settings_slider(ap, "master", "ОБЩАЯ ГРОМКОСТЬ", 0.0, 1.0, 0.05, "%d%%", true)
	_settings_slider(ap, "music", "МУЗЫКА", 0.0, 1.0, 0.05, "%d%%", true)
	_settings_slider(ap, "sfx", "ЗВУКИ И ЭФФЕКТЫ", 0.0, 1.0, 0.05, "%d%%", true)
	_mute_check = _settings_check("ОТКЛЮЧИТЬ ВЕСЬ ЗВУК", func(on: bool) -> void:
		if on:
			profile.settings["master"] = 0.0
		elif float(profile.settings.get("master", 0.0)) <= 0.001:
			profile.settings["master"] = 0.8
		_apply_settings()
		_refresh_settings_ui())
	ap.add_child(_mute_check)
	var audio_note := UITheme.label("МУЗЫКА УСКОРЯЕТСЯ И ЗАМЕДЛЯЕТСЯ ВМЕСТЕ С «СКОРОСТЬЮ ВРЕМЕНИ» В ПЕСОЧНИЦЕ. ГРОМКОСТЬ СОХРАНЯЕТСЯ В ПРОФИЛЕ.", 7, UITheme.MUTED, 2)
	audio_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	audio_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	audio_note.custom_minimum_size = Vector2(820, 0)
	ap.add_child(audio_note)
	# ---------------- УПРАВЛЕНИЕ ----------------
	var cp: VBoxContainer = _settings_tab_panels["controls"]
	var ctitle := UITheme.label("МЫШЬ И КЛАВИАТУРА · КЛИК ПО СТРОКЕ, ЗАТЕМ НАЖМИ НОВУЮ КЛАВИШУ ИЛИ КНОПКУ МЫШИ · ESC — ОТМЕНА", 8, UITheme.CYAN, 3)
	ctitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctitle.custom_minimum_size = Vector2(860, 0)
	cp.add_child(ctitle)
	var bscroll := ScrollContainer.new()
	bscroll.custom_minimum_size = Vector2(900, 236)
	bscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bscroll.follow_focus = true
	cp.add_child(bscroll)
	var blist := VBoxContainer.new()
	blist.add_theme_constant_override("separation", 3)
	blist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bscroll.add_child(blist)
	_bind_buttons.clear()
	var last_group := ""
	for a in InputSetup.ACTIONS:
		var aid := str(a["id"])
		var grp := str(a.get("group", ""))
		if grp != last_group:
			last_group = grp
			var gh := UITheme.label(grp, 8, UITheme.YELLOW, 2)
			blist.add_child(gh)
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 10)
		blist.add_child(brow)
		var nl := UITheme.label(str(a.get("label", aid)), 8, UITheme.WHITE, 1)
		nl.custom_minimum_size = Vector2(520, 0)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		brow.add_child(nl)
		var bb := UITheme.make_button("", 8, UITheme.CYAN, 12, 6)
		bb.custom_minimum_size = Vector2(220, 32)
		bb.pressed.connect(_begin_capture.bind(aid))
		brow.add_child(bb)
		_bind_buttons[aid] = bb
	var brow2 := HBoxContainer.new()
	brow2.alignment = BoxContainer.ALIGNMENT_CENTER
	brow2.add_theme_constant_override("separation", 12)
	cp.add_child(brow2)
	var breset := UITheme.make_button("СБРОСИТЬ КЛАВИШИ", 8, Color(0.95, 0.72, 0.38), 16, 8)
	breset.custom_minimum_size = Vector2(240, 36)
	breset.pressed.connect(_reset_bindings)
	brow2.add_child(breset)
	# Подсказка геймпада: на геймпаде — с иконками кнопок Xbox / PlayStation.
	var gpad_note := PadHint.make_rich(7, Color(0.72, 0.9, 0.95), 2, "center")
	gpad_note.custom_minimum_size = Vector2(880, 0)
	cp.add_child(gpad_note)
	_pad_hint_text(gpad_note, Loc.t(InputSetup.GAMEPAD_HINT),
		"ГЕЙМПАД: {ls} — движение · {rs} — обзор · {rt} — основное действие (удерживай — серия ударов) · {lt} — взорвать C-4 · {a} — прыжок · {b} — присед · {l3} — бег · {lb} / {rb} / {x} — слоты инструментов · {dpad_left} / {dpad_right} — голос в опросе · {dpad_up} — чат · {dpad_down} — реклама · {y} — сесть в машину / выйти · {back} — подсказки · {start} — пауза.\nПЕСОЧНИЦА: {dpad_up} — мастерская · {dpad_down} — noclip · {r3} — запись момента. МЕНЮ: {dpad} / {ls} — выбор · {a} — подтвердить · {b} — назад.\nМАШИНА: {rt} — газ · {lt} — тормоз/назад · {ls} — руль · {a} — ручник · {b} / {l3} — передачи · {x} — фары · {y} — сесть/выйти.")
	var mouse_row := HBoxContainer.new()
	mouse_row.add_theme_constant_override("separation", 14)
	cp.add_child(mouse_row)
	var ml := UITheme.label("ЧУВСТВИТЕЛЬНОСТЬ МЫШИ", 9, UITheme.WHITE, 2)
	ml.custom_minimum_size = Vector2(250, 0)
	ml.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_row.add_child(ml)
	var ms := HSlider.new()
	ms.min_value = 0.2
	ms.max_value = 3.0
	ms.step = 0.05
	ms.custom_minimum_size = Vector2(360, 28)
	ms.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ms.name = "Slider_sensitivity"
	UITheme.style_focus_control(ms, UITheme.CYAN)
	mouse_row.add_child(ms)
	var mval := UITheme.label("", 10, UITheme.CYAN, 2)
	mval.custom_minimum_size = Vector2(84, 0)
	mval.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mval.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_row.add_child(mval)
	_settings_sliders["sensitivity"] = ms
	_settings_labels["sensitivity"] = mval
	settings_root.set_meta("fmt_sensitivity", "×%.2f")
	settings_root.set_meta("pct_sensitivity", false)
	ms.value_changed.connect(func(value: float) -> void:
		if profile == null:
			return
		profile.settings["sensitivity"] = value
		_update_settings_label("sensitivity", value)
		_apply_settings())
	_settings_slider(cp, "gamepad_sensitivity", "ЧУВСТВИТЕЛЬНОСТЬ ГЕЙМПАДА", 0.2, 3.0, 0.05, "×%.2f")
	var inv := _settings_check("ИНВЕРТИРОВАТЬ ОСЬ Y (МЫШЬ И ГЕЙМПАД)", func(on: bool) -> void:
		profile.settings["invert_y"] = on
		_apply_settings())
	inv.name = "InvertY"
	settings_root.set_meta("invert_check", inv)
	cp.add_child(inv)
	# ---------------- ИНТЕРФЕЙС И ДОСТУПНОСТЬ ----------------
	var ip: VBoxContainer = _settings_tab_panels["interface"]
	var ititle := UITheme.label("ИНТЕРФЕЙС И ДОСТУПНОСТЬ", 9, UITheme.PINK, 3)
	ititle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.add_child(ititle)
	_settings_slider(ip, "ui_scale", "МАСШТАБ ИНТЕРФЕЙСА", 0.8, 1.3, 0.05, "%d%%", true)
	_shake_check = _settings_check("ТРЯСКА КАМЕРЫ ПРИ ВЗРЫВАХ И УДАРАХ", func(on: bool) -> void:
		profile.settings["camera_shake"] = on
		_apply_settings())
	ip.add_child(_shake_check)
	_bob_check = _settings_check("ПОКАЧИВАНИЕ ГОЛОВЫ ПРИ ХОДЬБЕ", func(on: bool) -> void:
		profile.settings["head_bob"] = on
		_apply_settings())
	ip.add_child(_bob_check)
	# Прицел: форма, цвет, размер + превью.
	var xl_row := HBoxContainer.new()
	xl_row.alignment = BoxContainer.ALIGNMENT_CENTER
	xl_row.add_theme_constant_override("separation", 8)
	ip.add_child(xl_row)
	xl_row.add_child(_settings_row_label("ПРИЦЕЛ:"))
	_xl_style_buttons.clear()
	for si in 3:
		var sbx := UITheme.make_button(["КЛАССИКА", "УГОЛКИ", "ТОЧКА"][si], 8, UITheme.CYAN, 12, 7)
		sbx.custom_minimum_size = Vector2(140, 34)
		sbx.pressed.connect(_set_crosshair_style.bind(si))
		xl_row.add_child(sbx)
		_xl_style_buttons.append(sbx)
	_xl_color_buttons.clear()
	for ci in 5:
		var cbx := Button.new()
		cbx.custom_minimum_size = Vector2(38, 34)
		cbx.focus_mode = Control.FOCUS_ALL
		cbx.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cbx.pressed.connect(_set_crosshair_color.bind(ci))
		xl_row.add_child(cbx)
		_xl_color_buttons.append(cbx)
	_xl_preview = Control.new()
	_xl_preview.custom_minimum_size = Vector2(96, 74)
	_xl_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xl_preview.draw.connect(_draw_crosshair_preview)
	ip.add_child(_xl_preview)
	_settings_slider(ip, "crosshair_size", "РАЗМЕР ПРИЦЕЛА", 0.6, 1.6, 0.05, "×%.2f")
	var cb_title := UITheme.label("РЕЖИМ ДЛЯ ДАЛЬТОНИКОВ (ЦВЕТОКОРРЕКЦИЯ ВСЕГО ЭКРАНА)", 9, UITheme.YELLOW, 3)
	cb_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ip.add_child(cb_title)
	var cb_row := HBoxContainer.new()
	cb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cb_row.add_theme_constant_override("separation", 8)
	ip.add_child(cb_row)
	_cb_buttons.clear()
	for cbi in 4:
		var cbb := UITheme.make_button(["ВЫКЛ", "ПРОТАНОПИЯ", "ДЕЙТЕРАНОПИЯ", "ТРИТАНОПИЯ"][cbi], 8, UITheme.GREEN, 12, 8)
		cbb.custom_minimum_size = Vector2(190, 36)
		cbb.pressed.connect(_set_colorblind.bind(cbi))
		cb_row.add_child(cbb)
		_cb_buttons.append(cbb)
	# ---------------- ЯЗЫК ----------------
	var lp: VBoxContainer = _settings_tab_panels["language"]
	var ltitle := UITheme.label("ЯЗЫК ИНТЕРФЕЙСА", 9, UITheme.ORANGE, 3)
	ltitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lp.add_child(ltitle)
	var lrow := HBoxContainer.new()
	lrow.alignment = BoxContainer.ALIGNMENT_CENTER
	lrow.add_theme_constant_override("separation", 12)
	lp.add_child(lrow)
	_lang_buttons.clear()
	for lang in Loc.LANGS:
		var lb := UITheme.make_button(str(Loc.LANG_NAMES.get(lang, lang)), 10, UITheme.ORANGE, 22, 12)
		lb.custom_minimum_size = Vector2(260, 48)
		lb.pressed.connect(_set_language.bind(str(lang)))
		lrow.add_child(lb)
		_lang_buttons.append(lb)
	var lnote := UITheme.label("ЯЗЫК ПРИМЕНЯЕТСЯ СРАЗУ, БЕЗ ПЕРЕЗАПУСКА ИГРЫ: ИНТЕРФЕЙС ПЕРЕСОБИРАЕТСЯ, ОТКРЫВАЕТСЯ ГЛАВНЫЙ ЭКРАН. МЕНЮ, НАСТРОЙКИ, СЮЖЕТНЫЕ СЦЕНЫ, ДОСТИЖЕНИЯ И БРИФИНГИ ПЕРЕВОДЯТСЯ; ЧАТ СТРИМА И ЧАСТЬ ДЛИННЫХ ТЕКСТОВ СПРАВКИ ОСТАЮТСЯ НА РУССКОМ.", 8, Color(0.82, 0.86, 0.94), 2)
	lnote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lnote.custom_minimum_size = Vector2(780, 0)
	lp.add_child(lnote)
	# ---------------- НИЖНЯЯ ПАНЕЛЬ ----------------
	var sep := _settings_sep()
	v.add_child(sep)
	# Строка статуса отчёта о системе (появляется после нажатия «ОТЧЁТ»).
	_report_label = UITheme.label("", 8, UITheme.GREEN, 2)
	_report_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_label.custom_minimum_size = Vector2(880, 0)
	_report_label.visible = false
	v.add_child(_report_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var reset_btn := UITheme.make_button("СБРОСИТЬ НАСТРОЙКИ", 9, Color(0.95, 0.72, 0.38), 14, 12)
	reset_btn.custom_minimum_size = Vector2(268, 46)
	reset_btn.pressed.connect(_reset_settings)
	row.add_child(reset_btn)
	# Отчёт о системе: ОС, железо, настройки и хвост журнала сессий (для сообщений о проблемах).
	_report_button = UITheme.make_button("ОТЧЁТ О СИСТЕМЕ", 9, Color(0.45, 0.78, 0.95), 12, 12)
	_report_button.custom_minimum_size = Vector2(268, 46)
	_report_button.pressed.connect(_save_diagnostics_report)
	row.add_child(_report_button)
	var close := UITheme.make_button("ЗАКРЫТЬ", 11, UITheme.PINK, 24, 12)
	close.custom_minimum_size = Vector2(268, 46)
	close.pressed.connect(_close_settings)
	row.add_child(close)
	_settings_set_tab(_settings_tab)


func _settings_sep() -> ColorRect:
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.custom_minimum_size = Vector2(0, 2)
	return sep


func _settings_row_label(text: String) -> Label:
	var l := UITheme.label(text, 9, UITheme.WHITE, 2)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## Чекбокс в стиле окна настроек; on_toggled вызывается при переключении.
func _settings_check(text: String, on_toggled: Callable) -> CheckButton:
	var ch := CheckButton.new()
	ch.text = Loc.t(text)
	ch.add_theme_font_override("font", UITheme.body_font())
	ch.add_theme_font_size_override("font_size", UITheme.fs(9))
	ch.add_theme_color_override("font_color", UITheme.WHITE)
	ch.add_theme_color_override("font_pressed_color", UITheme.WHITE)
	ch.add_theme_color_override("font_hover_color", UITheme.WHITE)
	ch.add_theme_color_override("font_hover_pressed_color", UITheme.WHITE)
	UITheme.style_focus_control(ch, UITheme.CYAN)
	ch.toggled.connect(on_toggled)
	return ch


func _settings_set_tab(tab: String) -> void:
	if not _settings_tab_panels.has(tab):
		tab = "graphics"
	_settings_tab = tab
	for tid in _settings_tab_panels.keys():
		(_settings_tab_panels[tid] as Control).visible = str(tid) == tab
	for td in [["graphics", UITheme.YELLOW], ["audio", UITheme.GREEN], ["controls", UITheme.CYAN], ["interface", UITheme.PINK], ["language", UITheme.ORANGE]]:
		var b: Button = _settings_tab_buttons.get(str(td[0]), null) as Button
		if b == null:
			continue
		if str(td[0]) == tab:
			UITheme.style_button(b, 9, td[1], 14, 9)
			b.modulate = Color(1, 1, 1, 1)
		else:
			UITheme.style_ghost_button(b, 9, Color(0.82, 0.86, 0.94), 14, 9)
	Sfx.play("ui_click")


func _set_window_mode(mode: int) -> void:
	if profile == null:
		return
	profile.settings["window_mode"] = clampi(mode, 0, 2)
	_apply_settings()
	_refresh_settings_ui()
	_save_profile()
	Diagnostics.log_event("WINDOW_MODE mode=%d" % int(profile.settings["window_mode"]))
	Sfx.play("ui_click")


func _on_resolution_selected(idx: int) -> void:
	if profile == null or idx < 0 or idx >= ProfileData.RESOLUTIONS.size():
		return
	profile.settings["resolution"] = ProfileData.RESOLUTIONS[idx]
	_apply_settings()
	_save_profile()
	Diagnostics.log_event("RESOLUTION %s" % str(profile.settings["resolution"]))
	Sfx.play("ui_click")


func _set_crosshair_style(style: int) -> void:
	if profile == null:
		return
	profile.settings["crosshair_style"] = clampi(style, 0, 2)
	_apply_settings()
	_refresh_settings_ui()
	_save_profile()
	Sfx.play("ui_click")


func _set_crosshair_color(idx: int) -> void:
	if profile == null:
		return
	profile.settings["crosshair_color"] = clampi(idx, 0, 4)
	_apply_settings()
	_refresh_settings_ui()
	_save_profile()
	Sfx.play("ui_click")


func _set_colorblind(mode: int) -> void:
	if profile == null:
		return
	profile.settings["colorblind"] = clampi(mode, 0, 3)
	_apply_settings()
	_refresh_settings_ui()
	_save_profile()
	Sfx.play("ui_click")


func _set_language(lang: String) -> void:
	if profile == null or not Loc.LANGS.has(lang):
		return
	if str(profile.settings.get("language", "ru")) == lang:
		return
	profile.settings["language"] = lang
	Loc.apply(lang)
	_save_profile()
	Diagnostics.log_event("LANGUAGE lang=%s" % lang)
	Sfx.play("ui_click")
	# В обычной игре пересобираем интерфейс на новом языке (возврат на главный экран, без перезапуска).
	if _autotest_mode == "" and DisplayServer.get_name() != "headless":
		get_tree().paused = false
		Engine.time_scale = 1.0
		_capture_action = ""
		get_tree().reload_current_scene()
		return
	# В headless-автотестах сцену не перезагружаем — обновляем созданные строки вручную.
	_apply_language_refresh()
	_refresh_settings_ui()


## После смены языка обновляем строки, собранные в коде по шаблону.
func _apply_language_refresh() -> void:
	if state == State.MENU:
		if _hub_mode == "landing":
			_update_landing_ui()
		else:
			_refresh_hub()
			_refresh_menu_cards()
	if _leaderboard_root != null and _leaderboard_root.visible:
		_refresh_leaderboard()
	_refresh_bind_hints()


func _refresh_bind_buttons() -> void:
	for a in InputSetup.ACTIONS:
		var aid := str(a["id"])
		var b: Button = _bind_buttons.get(aid, null) as Button
		if b == null:
			continue
		if _capture_action == aid:
			b.text = Loc.t("НАЖМИ КЛАВИШУ...")
			UITheme.style_button(b, 8, UITheme.YELLOW, 12, 6)
		else:
			b.text = InputSetup.label_for(aid, profile.get_bindings() if profile != null else {})
			UITheme.style_button(b, 8, UITheme.CYAN, 12, 6)


func _begin_capture(action: String) -> void:
	if profile == null or InputSetup.action_cfg(action).is_empty():
		return
	_capture_action = action
	# Снимаем фокус с кнопки, иначе A/Enter геймпада снова нажмёт её вместо захвата клавиши.
	var vp := get_viewport()
	if vp != null:
		vp.gui_release_focus()
	_refresh_bind_buttons()
	Sfx.play("ui_click")


func _cancel_capture() -> void:
	if _capture_action == "":
		return
	_capture_action = ""
	_refresh_bind_buttons()


func _try_bind_event(action: String, event: InputEvent) -> void:
	var binding := InputSetup.binding_from_event(event)
	if binding.is_empty() or profile == null:
		_cancel_capture()
		return
	var all := profile.get_bindings()
	# Конфликт: если бинд уже занят другим действием — меняем их местами.
	var other := InputSetup.find_conflict(all, action, binding)
	if other != "":
		all[other] = all.get(action, InputSetup.default_binding(InputSetup.action_cfg(action)))
	all[action] = binding
	# В профиль пишем только отличия от дефолтов, чтобы не раздувать сохранение.
	var store: Dictionary = {}
	var defaults := InputSetup.default_bindings()
	for aid in all.keys():
		if not InputSetup.same_binding(all[aid], defaults.get(aid, {})):
			store[aid] = all[aid]
	profile.settings["bindings"] = store
	InputSetup.apply_bindings(profile.get_bindings())
	_capture_action = ""
	_refresh_bind_buttons()
	_refresh_bind_hints()
	_refresh_settings_ui()
	_save_profile()
	Sfx.play("equip", -4.0)


func _reset_bindings() -> void:
	if profile == null:
		return
	profile.settings["bindings"] = {}
	InputSetup.apply_bindings(profile.get_bindings())
	_capture_action = ""
	_refresh_bind_buttons()
	_refresh_bind_hints()
	_refresh_settings_ui()
	_save_profile()
	Sfx.play("ui_click")


## Обновляет подписи клавиш в HUD, песочнице, помощи и кнопке рекламы.
func _refresh_bind_hints() -> void:
	var bnd: Dictionary = profile.get_bindings() if profile != null else {}
	if hud != null:
		hud.refresh_bind_hints(bnd)
	if sandbox_ui != null and sandbox_ui.has_method("refresh_key_hints"):
		sandbox_ui.refresh_key_hints(bnd)
	if _help_controls_label != null:
		_help_controls_label.text = _controls_help_text(bnd)


func _controls_help_text(bnd: Dictionary = {}) -> String:
	var k := func(action: String) -> String:
		return InputSetup.label_for(action, bnd)
	return "%s / %s / %s / %s — ходьба (стрелки тоже работают) · %s — бег · %s / C — присед · %s — прыжок (в режиме джетпака — взлёт) · МЫШЬ — обзор\n%s — удар / бурение / выстрел / луч / закладка C-4 · %s — взорвать все заряды C-4 · 1–6, колесо мыши или %s — инструмент · %s / %s — голос в опросе чата\n%s — свернуть/закрепить чат · %s — подсказки · %s — реклама · %s — пауза\nПЕСОЧНИЦА: %s — мастерская Строителя · %s — noclip · %s — записать момент\n%s" % [
		k.call("move_forward"), k.call("move_left"), k.call("move_back"), k.call("move_right"),
		k.call("sprint"), k.call("crouch"), k.call("jump"),
		k.call("primary"), k.call("secondary"), k.call("slot_next"), k.call("vote_1"), k.call("vote_2"),
		k.call("chat"), k.call("hints"), k.call("ad"), "ESC",
		k.call("sandbox_menu"), k.call("noclip"), k.call("moment"), Loc.t(InputSetup.GAMEPAD_HINT)] + "\nM — звук вкл/выкл (общий mute шины Master)" + "\nМАШИНА «ВЕКТОР S4» (у двухэтажного дома): E — сесть / выйти · W/S — газ и тормоз/назад · A/D — руль · SHIFT / CTRL — передача вверх / вниз · SPACE — ручник · F — фары. Геймпад: Y — сесть / выйти · RT / R2 — газ · LT / L2 — тормоз / задний ход · левый стик — руль · A — ручник · B / L3 — передача вниз / вверх · X — фары · правый стик — обзор."


func _draw_crosshair_preview() -> void:
	if _xl_preview == null or profile == null:
		return
	var c := _xl_preview.size * 0.5
	var style := int(profile.settings.get("crosshair_style", 0))
	var ci := clampi(int(profile.settings.get("crosshair_color", 0)), 0, 4)
	var col: Color = GameHud.HudCrosshair.PALETTE[ci] if ci < GameHud.HudCrosshair.PALETTE.size() else Color.WHITE
	var sz := clampf(float(profile.settings.get("crosshair_size", 1.0)), 0.6, 1.6)
	_xl_preview.draw_rect(Rect2(Vector2.ZERO, _xl_preview.size), Color(0.03, 0.045, 0.08, 0.9), true)
	GameHud.HudCrosshair.draw_preview(_xl_preview, c, style, col, sz)


func _refresh_xl_ui() -> void:
	if profile == null:
		return
	var style := clampi(int(profile.settings.get("crosshair_style", 0)), 0, 2)
	for i in _xl_style_buttons.size():
		var b: Button = _xl_style_buttons[i]
		if i == style:
			UITheme.style_button(b, 8, UITheme.CYAN, 12, 7)
		else:
			UITheme.style_ghost_button(b, 8, Color(0.82, 0.86, 0.94), 12, 7)
	var ci := clampi(int(profile.settings.get("crosshair_color", 0)), 0, 4)
	for j in _xl_color_buttons.size():
		var cb: Button = _xl_color_buttons[j]
		var col: Color = GameHud.HudCrosshair.PALETTE[j] if j < GameHud.HudCrosshair.PALETTE.size() else Color.WHITE
		var bw := 3 if j == ci else 1
		var border := UITheme.YELLOW if j == ci else Color(1, 1, 1, 0.25)
		cb.add_theme_stylebox_override("normal", UITheme.style(col.darkened(0.15), border, bw, 0, 0, 4, 4, 4, 4, 2))
		cb.add_theme_stylebox_override("hover", UITheme.style(col, UITheme.YELLOW, 2, 0, 0, 4, 4, 4, 4, 2))
		cb.add_theme_stylebox_override("pressed", UITheme.style(col.darkened(0.25), UITheme.YELLOW, 2, 0, 0, 4, 4, 4, 4, 2))
		cb.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if _xl_preview != null:
		_xl_preview.queue_redraw()


func _build_colorblind_layer() -> void:
	_cb_layer = CanvasLayer.new()
	_cb_layer.name = "ColorblindLayer"
	_cb_layer.layer = 11
	add_child(_cb_layer)
	_cb_rect = ColorRect.new()
	_cb_rect.name = "ColorblindFilter"
	_cb_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cb_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cb_layer.add_child(_cb_rect)
	_cb_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform int mode = 0;
vec3 cblind(vec3 c, mat3 sim, mat3 shift) {
	vec3 s = sim * c;
	vec3 e = c - s;
	return clamp(c + shift * e, 0.0, 1.0);
}
void fragment() {
	vec3 col = texture(screen_texture, SCREEN_UV).rgb;
	if (mode == 1) {
		mat3 sim = mat3(vec3(0.567, 0.433, 0.0), vec3(0.558, 0.442, 0.0), vec3(0.0, 0.242, 0.758));
		mat3 shift = mat3(vec3(0.0, 0.0, 0.0), vec3(0.7, 1.0, 0.0), vec3(0.7, 0.0, 1.0));
		col = cblind(col, sim, shift);
	} else if (mode == 2) {
		mat3 sim2 = mat3(vec3(0.625, 0.375, 0.0), vec3(0.7, 0.3, 0.0), vec3(0.0, 0.3, 0.7));
		mat3 shift2 = mat3(vec3(0.7, 1.0, 0.0), vec3(0.7, 1.0, 0.0), vec3(0.7, 0.0, 1.0));
		col = cblind(col, sim2, shift2);
	} else if (mode == 3) {
		mat3 sim3 = mat3(vec3(0.95, 0.05, 0.0), vec3(0.0, 0.433, 0.567), vec3(0.0, 0.475, 0.525));
		mat3 shift3 = mat3(vec3(1.0, 0.0, 0.7), vec3(0.0, 1.0, 0.7), vec3(0.0, 0.0, 1.0));
		col = cblind(col, sim3, shift3);
	}
	COLOR = vec4(col, 1.0);
}
"""
	_cb_mat = ShaderMaterial.new()
	_cb_mat.shader = sh
	_cb_mat.set_shader_parameter("mode", 0)
	_cb_rect.material = _cb_mat
	_cb_rect.visible = false


func _apply_colorblind(mode: int) -> void:
	if _cb_rect == null or _cb_mat == null:
		return
	_cb_mat.set_shader_parameter("mode", clampi(mode, 0, 3))
	_cb_rect.visible = clampi(mode, 0, 3) != 0


func _settings_slider(parent: VBoxContainer, key: String, title: String, minv: float, maxv: float, step: float, fmt: String, percent: bool = false) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var l := UITheme.label(title, 9, UITheme.WHITE, 2)
	l.custom_minimum_size = Vector2(250, 0)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = minv
	s.max_value = maxv
	s.step = step
	s.custom_minimum_size = Vector2(360, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.name = "Slider_" + key
	UITheme.style_focus_control(s, UITheme.CYAN)
	row.add_child(s)
	var val := UITheme.label("", 10, UITheme.CYAN, 2)
	val.custom_minimum_size = Vector2(84, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(val)
	_settings_sliders[key] = s
	_settings_labels[key] = val
	settings_root.set_meta("fmt_" + key, fmt)
	settings_root.set_meta("pct_" + key, percent)
	s.value_changed.connect(func(value: float) -> void:
		if profile == null:
			return
		profile.settings[key] = value
		_update_settings_label(key, value)
		_apply_settings())


func _update_settings_label(key: String, value: float) -> void:
	if not _settings_labels.has(key):
		return
	var fmt := str(settings_root.get_meta("fmt_" + key, "%.2f"))
	var percent := bool(settings_root.get_meta("pct_" + key, false))
	var shown := value * 100.0 if percent else value
	(_settings_labels[key] as Label).text = fmt % shown


func _refresh_settings_ui() -> void:
	if settings_root == null or profile == null:
		return
	for key in _settings_sliders.keys():
		var s: HSlider = _settings_sliders[key]
		s.set_value_no_signal(float(profile.settings.get(key, 0.0)))
		_update_settings_label(key, float(profile.settings.get(key, 0.0)))
	var inv: CheckButton = settings_root.get_meta("invert_check") as CheckButton
	if inv != null:
		inv.set_pressed_no_signal(bool(profile.settings.get("invert_y", false)))
	# Окно, разрешение, VSync.
	var wm := clampi(int(profile.settings.get("window_mode", 0)), 0, 2)
	for i in _window_mode_buttons.size():
		var wb: Button = _window_mode_buttons[i]
		if i == wm:
			UITheme.style_button(wb, 9, UITheme.CYAN, 16, 9)
		else:
			UITheme.style_ghost_button(wb, 9, Color(0.82, 0.86, 0.94), 16, 9)
	if _res_option != null:
		var ridx := ProfileData.RESOLUTIONS.find(str(profile.settings.get("resolution", "1280x720")))
		if ridx >= 0:
			_res_option.select(ridx)
	if _vsync_check != null:
		_vsync_check.set_pressed_no_signal(bool(profile.settings.get("vsync", true)))
	if _mute_check != null:
		_mute_check.set_pressed_no_signal(float(profile.settings.get("master", 1.0)) <= 0.001)
	if _shake_check != null:
		_shake_check.set_pressed_no_signal(bool(profile.settings.get("camera_shake", true)))
	if _bob_check != null:
		_bob_check.set_pressed_no_signal(bool(profile.settings.get("head_bob", true)))
	_refresh_xl_ui()
	var cbm := clampi(int(profile.settings.get("colorblind", 0)), 0, 3)
	for i in _cb_buttons.size():
		var cbb: Button = _cb_buttons[i]
		if i == cbm:
			UITheme.style_button(cbb, 8, UITheme.GREEN, 12, 8)
		else:
			UITheme.style_ghost_button(cbb, 8, Color(0.82, 0.86, 0.94), 12, 8)
	var lang := str(profile.settings.get("language", "ru"))
	for i in _lang_buttons.size():
		var lb: Button = _lang_buttons[i]
		if i < Loc.LANGS.size() and str(Loc.LANGS[i]) == lang:
			UITheme.style_button(lb, 10, UITheme.ORANGE, 22, 12)
		else:
			UITheme.style_ghost_button(lb, 10, Color(0.82, 0.86, 0.94), 22, 12)
	_refresh_bind_buttons()
	_refresh_gfx_ui()


## Переключатель пресета графики: применяется сразу (без перезапуска) и сохраняется в профиле.
func _set_graphics_level(level: int) -> void:
	if profile == null:
		return
	profile.settings["graphics"] = clampi(level, 0, Gfx.PRESETS.size() - 1)
	_apply_settings()
	_refresh_settings_ui()
	_fps_smooth = 0.0
	_low_fps_time = 0.0
	_save_profile()
	Diagnostics.log_event("GFX_PRESET level=%d adapter='%s'" % [int(profile.settings["graphics"]), str(RenderingServer.get_video_adapter_name())])
	Sfx.play("ui_click")


func _refresh_gfx_ui() -> void:
	if settings_root == null or profile == null:
		return
	var lvl := clampi(int(profile.settings.get("graphics", 1)), 0, Gfx.PRESETS.size() - 1)
	var gp: Dictionary = Gfx.preset(lvl)
	for i in _settings_gfx_buttons.size():
		var b: Button = _settings_gfx_buttons[i]
		var p: Dictionary = Gfx.PRESETS[i]
		var accent: Color = p.get("accent", UITheme.CYAN)
		var active: bool = i == lvl
		UITheme.style_button(b, 9, accent, 10, 11)
		if active:
			b.add_theme_stylebox_override("normal", UITheme.style(accent, accent.lightened(0.3), 2, 0, 0, 10, 11, 10, 11))
			b.add_theme_color_override("font_color", UITheme.BG)
			b.add_theme_color_override("font_hover_color", UITheme.BG)
			b.add_theme_color_override("font_pressed_color", UITheme.BG)
		else:
			b.add_theme_stylebox_override("normal", UITheme.style(Color(0.05, 0.065, 0.12, 0.9), Color(accent.r, accent.g, accent.b, 0.45), 2, 0, 0, 10, 11, 10, 11))
			b.add_theme_color_override("font_color", Color(0.8, 0.85, 0.94))
	if _settings_gfx_desc != null:
		_settings_gfx_desc.text = "%s: %s" % [Loc.t(str(gp["name"])), Loc.t(str(gp["short"]))]
	if _settings_gfx_note != null:
		if Gfx.supports_advanced:
			_settings_gfx_note.text = Loc.t("РЕНДЕРЕР: FORWARD+ (VULKAN) · SSAO, SSR, SSIL, ТУМАН И ОТРАЖЕНИЯ В ЛУЖАХ ДОСТУПНЫ")
			_settings_gfx_note.add_theme_color_override("font_color", Color(0.56, 0.8, 0.68))
		else:
			_settings_gfx_note.text = Loc.t("РЕНДЕРЕР %s: ДОСТУПНЫ ТОЛЬКО ТЕНИ, BLOOM, ТУМАН И ЧАСТИЦЫ; SSAO / SSR / SSIL / ОТРАЖЕНИЯ НЕДОСТУПНЫ") % Gfx.renderer_name.to_upper()
			_settings_gfx_note.add_theme_color_override("font_color", Color(0.95, 0.62, 0.5))


## Применяет выбранный пресет графики ко всем активным сценам (мир, пролог, витрина магазина).
func _apply_graphics() -> void:
	if profile == null:
		return
	var lvl := clampi(int(profile.settings.get("graphics", 1)), 0, Gfx.PRESETS.size() - 1)
	Gfx.set_quality(lvl)
	if world != null and is_instance_valid(world):
		world.apply_graphics(lvl)
	if _pro_stage != null and is_instance_valid(_pro_stage):
		_pro_stage.apply_graphics(lvl)
	if _shop_preview != null and is_instance_valid(_shop_preview) and _shop_preview.has_method("apply_graphics"):
		_shop_preview.apply_graphics(lvl)


## Живой счётчик FPS в окне настроек (обновляется, пока окно открыто).
func _update_fps_label(delta: float) -> void:
	if _settings_gfx_fps == null or settings_root == null or not settings_root.visible:
		return
	# Мгновенный FPS по времени кадра (сглаженный), чтобы счётчик сразу реагировал на смену пресета.
	var fps_now := 1.0 / maxf(delta, 0.0001)
	if _fps_smooth <= 1.0:
		_fps_smooth = fps_now
	else:
		_fps_smooth = lerpf(_fps_smooth, fps_now, clampf(delta * 4.0, 0.0, 1.0))
	var extra := "" if Gfx.supports_advanced else Loc.t("  ·  БЕЗ SSAO/SSR")
	_settings_gfx_fps.text = Loc.t("FPS: %d  ·  КАДР: %.1f МС  ·  ПРЕСЕТ: %s%s") % [int(round(_fps_smooth)), 1000.0 / maxf(1.0, _fps_smooth), Loc.t(Gfx.level_name()), extra]
	# Предупреждение о тяжёлом пресете: если FPS стабильно ниже 24 на пресете выше НИЗКОГО.
	var lvl := clampi(int(profile.settings.get("graphics", 1)), 0, Gfx.PRESETS.size() - 1)
	if delta < 0.5 and _fps_smooth < 24.0 and lvl > 0:
		_low_fps_time += delta
	elif _fps_smooth >= 24.0:
		_low_fps_time = 0.0
	if _low_fps_time >= 3.0 and lvl > 0:
		_settings_gfx_fps.text += Loc.t("  ·  НИЗКИЙ FPS — ПОПРОБУЙТЕ ПРЕСЕТ НИЖЕ")
		_settings_gfx_fps.add_theme_color_override("font_color", UITheme.RED)
	else:
		_settings_gfx_fps.add_theme_color_override("font_color", UITheme.GREEN)


## Автоподбор пресета графики для первого запуска (можно переопределить переменной SB_GRAPHICS=0..3).
func _pick_auto_graphics() -> int:
	var forced := OS.get_environment("SB_GRAPHICS")
	if forced != "":
		return clampi(int(forced), 0, Gfx.PRESETS.size() - 1)
	var adapter := ""
	if DisplayServer.get_name() != "headless":
		adapter = str(RenderingServer.get_video_adapter_name()).to_lower()
	if adapter == "" or adapter.contains("llvmpipe") or adapter.contains("swiftshader") or adapter.contains("basic render"):
		return 0
	if adapter.contains("rtx 40") or adapter.contains("rtx 50"):
		return 3
	if adapter.contains("intel"):
		if adapter.contains("uhd") or adapter.contains("hd graphics"):
			return 0
		if adapter.contains("iris"):
			return 1
		if adapter.contains("arc"):
			return 2
		return 1
	if adapter.contains("radeon(tm) graphics") or adapter.contains("radeon graphics") or adapter.contains("vega 8") or adapter.contains("vega 11"):
		return 1
	# Дискретная видеокарта (NVIDIA GeForce GTX/RTX, AMD Radeon RX) — ВЫСОКИЕ.
	return 2


## Сохраняет отчёт о системе в user://logs и показывает путь в окне настроек.
func _save_diagnostics_report() -> void:
	if profile == null:
		return
	var win_size := ""
	var w := get_window()
	if w != null:
		win_size = "%dx%d" % [w.size.x, w.size.y]
	var extra := {
		"world": world.map_id if world != null and is_instance_valid(world) else "",
		"window": win_size,
		"renderer_chosen": str(RenderingServer.get_video_adapter_name()),
		"settings": profile.settings.duplicate(true),
		"profile_money": profile.money,
		"profile_peak": profile.peak_online,
		"achievements": profile.achievements.duplicate(true),
		"seen_scenes": profile.seen_scenes.duplicate(),
	}
	var path := Diagnostics.write_report(extra)
	if _report_label != null:
		_report_label.visible = true
		_report_label.text = Loc.t("ОТЧЁТ СОХРАНЁН: %s") % path
		_report_label.add_theme_color_override("font_color", UITheme.GREEN)
	Sfx.play("ui_click")


func _open_settings(from_pause: bool) -> void:
	if settings_root == null or profile == null:
		return
	_settings_open_from_pause = from_pause
	_capture_action = ""
	_low_fps_time = 0.0
	if _report_label != null:
		_report_label.visible = false
	_refresh_settings_ui()
	_fps_smooth = 0.0
	settings_root.visible = true
	settings_root.move_to_front()
	Sfx.play("ui_click")


func _close_settings() -> void:
	if _capture_action != "":
		_cancel_capture()
	if settings_root != null:
		settings_root.visible = false
	_settings_open_from_pause = false
	_save_profile()
	Sfx.play("ui_click")
	_refresh_hub()


func _reset_settings() -> void:
	if profile == null:
		return
	# Сброс настроек не трогает язык и переназначение клавиш (у них свои кнопки сброса).
	var kept_lang := str(profile.settings.get("language", "ru"))
	var kept_bind := (profile.settings.get("bindings", {}) as Dictionary).duplicate(true) if profile.settings.get("bindings", {}) is Dictionary else {}
	profile.settings = ProfileData.DEFAULT_SETTINGS.duplicate(true)
	profile.settings["language"] = kept_lang
	profile.settings["bindings"] = kept_bind
	InputSetup.apply_bindings(profile.get_bindings())
	_capture_action = ""
	_refresh_settings_ui()
	_apply_settings()
	_refresh_bind_hints()
	Sfx.play("ui_click")


func _apply_settings_to_player() -> void:
	if player == null or profile == null or not is_instance_valid(player):
		return
	var st: Dictionary = profile.settings
	player.apply_settings(float(st.get("sensitivity", 1.0)), float(st.get("fov", 78.0)), bool(st.get("invert_y", false)), bool(st.get("camera_shake", true)), bool(st.get("head_bob", true)), float(st.get("gamepad_sensitivity", 1.0)))


## Применяет режим окна, разрешение и VSync из профиля (в headless-автотестах пропускается).
func _apply_window_settings(st: Dictionary) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var w := get_window()
	if w == null:
		return
	var mode := clampi(int(st.get("window_mode", 0)), 0, 2)
	var res_s := str(st.get("resolution", "1280x720"))
	var parts := res_s.split("x")
	var target := Vector2i(1280, 720)
	if parts.size() == 2:
		target = Vector2i(maxi(640, int(parts[0])), maxi(360, int(parts[1])))
	if mode == 1:
		if w.mode != Window.MODE_FULLSCREEN:
			w.mode = Window.MODE_FULLSCREEN
	else:
		if w.mode != Window.MODE_WINDOWED:
			w.mode = Window.MODE_WINDOWED
		w.borderless = mode == 2
		if w.size != target:
			w.size = target
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(st.get("vsync", true)) else DisplayServer.VSYNC_DISABLED)


## F11: переключить полный экран / окно и сохранить выбор в профиле.
func _toggle_fullscreen() -> void:
	if profile == null:
		return
	var cur := int(profile.settings.get("window_mode", 0))
	profile.settings["window_mode"] = 0 if cur == 1 else 1
	_apply_window_settings(profile.settings)
	if settings_root != null and settings_root.visible:
		_refresh_settings_ui()
	_save_profile()
	Sfx.play("ui_click")


func _apply_settings() -> void:
	if profile == null:
		return
	var st: Dictionary = profile.settings
	# Общая громкость: шина Master. Нулевое значение = полный mute.
	var master := clampf(float(st.get("master", 1.0)), 0.0, 1.0)
	if AudioServer.get_bus_index("Master") >= 0:
		AudioServer.set_bus_volume_db(0, linear_to_db(master) if master > 0.001 else -80.0)
	if not is_equal_approx(master, _last_master_setting):
		_last_master_setting = master
		if Sfx.has_method("set_master_muted"):
			Sfx.set_master_muted(master <= 0.001)
	Sfx.set_volumes(float(st.get("music", 0.8)), float(st.get("sfx", 0.9)))
	var w := get_window()
	if w != null and DisplayServer.get_name() != "headless":
		var ui_scale := clampf(float(st.get("ui_scale", 1.0)), 0.8, 1.3)
		if w.content_scale_factor != ui_scale:
			w.content_scale_factor = ui_scale
	_apply_window_settings(st)
	_apply_colorblind(int(st.get("colorblind", 0)))
	_apply_settings_to_player()
	_apply_graphics()
	if hud != null:
		hud.apply_crosshair_settings(int(st.get("crosshair_style", 0)), int(st.get("crosshair_color", 0)), float(st.get("crosshair_size", 1.0)))


# ====================================================================== ФИНАЛ ИСТОРИИ

func _build_finale() -> void:
	finale_root = Control.new()
	finale_root.name = "Finale"
	finale_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add_full_rect(ui_root, finale_root)
	finale_root.visible = false
	_add_full_rect(finale_root, _scrim(0.9, true))
	var center := CenterContainer.new()
	_add_full_rect(finale_root, center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.style(Color(0.055, 0.04, 0.09, 0.985), UITheme.PINK, 4, 0, 0, 26, 22, 26, 22))
	panel.custom_minimum_size = Vector2(860, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	var kicker := UITheme.label("VIBESTREAM TOWER РАЗОБРАНА ПО КУБИКАМ", 8, UITheme.PINK, 3)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(kicker)
	_finale_title = UITheme.label("ФИНАЛ ИСТОРИИ", 30, UITheme.YELLOW, 5)
	_finale_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_finale_title)
	_finale_text = UITheme.label("", 10, Color(0.93, 0.94, 0.98), 1)
	_finale_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_finale_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_finale_text.custom_minimum_size = Vector2(800, 0)
	v.add_child(_finale_text)
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.14)
	sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var cont := UITheme.make_button("СВОБОДНАЯ ИГРА ▶", 12, UITheme.CYAN, 24, 14)
	cont.custom_minimum_size = Vector2(300, 52)
	cont.pressed.connect(_continue_free_play)
	row.add_child(cont)
	var menu_btn := UITheme.make_button("В МЕНЮ", 12, UITheme.PINK, 24, 14)
	menu_btn.custom_minimum_size = Vector2(260, 52)
	menu_btn.pressed.connect(_return_to_menu)
	row.add_child(menu_btn)
	var note := UITheme.label("Сюжетная кампания пройдена. Заказы можно переигрывать ради трёх звёзд и рекордов.", 8, UITheme.MUTED, 0)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)


func _continue_free_play() -> void:
	get_tree().paused = false
	end_root.visible = false
	finale_root.visible = false
	hud.visible = true
	state = State.PLAYING
	if player != null:
		player.set_controls(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.set_paused(false)
	Sfx.play("ui_click")


# ====================================================================== АВТОТЕСТ (только при SB_AUTOTEST)

func _run_autotest(mode: String) -> void:
	var out_dir := OS.get_environment("SB_AUTOTEST_OUT")
	if out_dir == "":
		out_dir = OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().process_frame
	await get_tree().process_frame
	if mode == "landing":
		await _autotest_landing(out_dir)
		get_tree().quit()
	elif mode == "rules":
		_autotest_rules()
		get_tree().quit()
	elif mode == "features":
		await _autotest_features()
		get_tree().quit()
	elif mode == "physgun":
		await _autotest_physgun()
		get_tree().quit()
	elif mode == "newtools":
		await _autotest_newtools(out_dir)
		get_tree().quit()
	elif mode == "planewalk":
		await _autotest_planewalk()
		get_tree().quit()
	elif mode == "planephys":
		await _autotest_planephys()
		get_tree().quit()
	elif mode == "carphys":
		await _autotest_carphys()
		get_tree().quit()
	elif mode == "ui_news":
		await _autotest_ui_news(out_dir)
		get_tree().quit()
	elif mode == "stats":
		var m2: Dictionary = await _world_stats("house2")
		_on_card_chosen("house3")
		for i in 12:
			await get_tree().process_frame
		var m3: Dictionary = await _world_stats("house3")
		print("STATS house2=", m2)
		print("STATS house3=", m3)
		get_tree().quit()
	elif mode == "ground":
		await _autotest_ground(out_dir)
	elif mode == "menu" or mode == "menu3":
		if mode == "menu3":
			_on_card_chosen("house3")
		for i in 45:
			await get_tree().process_frame
		await _capture(out_dir + ("/menu3.png" if mode == "menu3" else "/menu.png"))
		get_tree().quit()
	elif mode == "menus":
		# Быстрый осмотр хабов новых локаций (factory, tower) со стримером на переднем плане.
		for mid in ["factory", "tower", "boeing"]:
			_on_card_chosen(mid)
			await get_tree().create_timer(1.3).timeout
			print("MENUS map=%s world=%s cam=%s fov=%.1f streamer_screen=%s" % [mid, world.map_id, str(menu_cam.global_position.snapped(Vector3(0.01, 0.01, 0.01))), menu_cam.fov, str(menu_cam.unproject_position(_menu_streamer.position + Vector3(0, 1.0, 0)).snapped(Vector2(1, 1)))])
			await _capture(out_dir + "/menu_" + mid + ".png")
		get_tree().quit()
	elif mode == "end":
		_start_round()
		for i in 20:
			await get_tree().process_frame
		_show_end_screen(false)
		for i in 6:
			await get_tree().process_frame
		await _capture(out_dir + "/end.png")
		get_tree().quit()
	elif mode == "mechanics":
		await _autotest_mechanics(out_dir)
		get_tree().quit()
	elif mode == "furniture":
		await _autotest_furniture(out_dir)
		get_tree().quit()
	elif mode == "car":
		await _autotest_car(out_dir)
		get_tree().quit()
	elif mode == "sky":
		await _autotest_sky(out_dir)
		get_tree().quit()
	elif mode == "fall":
		await _autotest_fall(out_dir)
		get_tree().quit()
	elif mode == "prop":
		await _autotest_prop(out_dir)
		get_tree().quit()
	elif mode == "adflow":
		_start_round()
		await get_tree().create_timer(0.5).timeout
		_begin_ad()
		await get_tree().create_timer(4.2).timeout
		print("ADFLOW state=%s money=%d ad_money=%d paused=%s" % [str(state), stream.money, stream.ad_money, str(get_tree().paused)])
		await _capture(out_dir + "/adflow_after.png")
		get_tree().quit()
	elif mode == "crouch":
		await _autotest_crouch(out_dir)
		get_tree().quit()
	elif mode == "jetpack":
		await _autotest_jetpack(out_dir)
		get_tree().quit()
	elif mode == "c4":
		await _autotest_c4(out_dir)
		get_tree().quit()
	elif mode == "death":
		await _autotest_death(out_dir)
		get_tree().quit()
	elif mode == "overhang":
		await _autotest_overhang(out_dir)
		get_tree().quit()
	elif mode == "boostmap":
		await _autotest_boostmap(out_dir)
		get_tree().quit()
	elif mode == "story" or mode == "prologue":
		await _autotest_prologue(out_dir)
		get_tree().quit()
	elif mode == "tutorial" or mode == "tutorial2":
		await _autotest_tutorial(out_dir)
		get_tree().quit()
	elif mode == "hub":
		await _autotest_hub(out_dir)
		get_tree().quit()
	elif mode == "orders":
		await _autotest_orders(out_dir)
		get_tree().quit()
	elif mode == "stage1":
		await _autotest_stage1(out_dir)
		get_tree().quit()
	elif mode == "stage2":
		await _autotest_stage2(out_dir)
		get_tree().quit()
	elif mode == "lift" or mode == "lift_lux":
		await _autotest_lift(out_dir, mode)
		get_tree().quit()
	elif mode == "khruspass":
		await _autotest_khrus_pass(out_dir)
		get_tree().quit()
	elif mode == "look":
		await _autotest_look(out_dir)
		get_tree().quit()
	elif mode == "toolshow":
		await _autotest_toolshow(out_dir)
		get_tree().quit()
	elif mode == "warehouse":
		await _autotest_warehouse(out_dir)
		get_tree().quit()
	elif mode == "tools_new":
		await _autotest_tools_new(out_dir)
		get_tree().quit()
	elif mode == "upgrades":
		await _autotest_upgrades(out_dir)
		get_tree().quit()
	elif mode == "manor" or mode == "office" or mode == "factory" or mode == "tower":
		await _autotest_visit_order(out_dir, mode)
		get_tree().quit()
	elif mode == "scale":
		await _autotest_scale(out_dir)
		get_tree().quit()
	elif mode == "streamers":
		await _autotest_streamers(out_dir)
		get_tree().quit()
	elif mode == "boeing":
		await _autotest_boeing(out_dir)
		get_tree().quit()
	elif mode == "manorpass":
		await _autotest_manor_pass(out_dir)
		get_tree().quit()
	elif mode == "anim":
		await _autotest_anim(out_dir)
		get_tree().quit()
	elif mode == "reset":
		await _autotest_reset(out_dir)
		get_tree().quit()
	elif mode == "gfx":
		await _autotest_gfx(out_dir)
		get_tree().quit()
	elif mode == "skins":
		await _autotest_skins(out_dir)
		get_tree().quit()
	elif mode == "tour4" or mode == "tour5":
		await _autotest_tour_order(out_dir, mode)
		get_tree().quit()
	elif mode == "shop":
		await _autotest_shop(out_dir)
		get_tree().quit()
	elif mode == "tokha":
		await _autotest_tokha(out_dir)
		get_tree().quit()
	elif mode == "tools":
		await _autotest_tools(out_dir)
		get_tree().quit()
	elif mode == "balance":
		await _autotest_balance(out_dir)
		get_tree().quit()
	elif mode == "floaters":
		await _autotest_floaters(out_dir)
		get_tree().quit()
	elif mode == "carve":
		await _autotest_carve(out_dir)
		get_tree().quit()
	elif mode == "contact":
		await _autotest_contact(out_dir)
		get_tree().quit()
	elif mode == "fx":
		await _autotest_fx(out_dir)
		get_tree().quit()
	elif mode == "cross":
		await _autotest_cross(out_dir)
		get_tree().quit()
	elif mode == "sandbox":
		await _autotest_sandbox(out_dir)
		get_tree().quit()
	elif mode == "materials":
		await _autotest_materials(out_dir)
		get_tree().quit()
	elif mode == "pad":
		await _autotest_pad(out_dir)
		get_tree().quit()
	elif mode == "touch":
		await _autotest_touch(out_dir)
		get_tree().quit()
	elif mode == "perf":
		await _autotest_perf(out_dir)
		get_tree().quit()
	elif mode == "padui":
		await _autotest_padui(out_dir)
		get_tree().quit()
	elif mode == "env":
		await _autotest_env(out_dir)
		get_tree().quit()
	elif mode == "enter":
		_start_round()
		await get_tree().create_timer(0.7).timeout
		_key_event(KEY_W, true)
		await get_tree().create_timer(3.2).timeout
		_key_event(KEY_W, false)
		await get_tree().create_timer(0.3).timeout
		print("ENTER house2 pos=%s" % str(player.global_position))
		await _capture(out_dir + "/enter_house2.png")
		# переключаемся на второй дом и повторяем
		get_tree().paused = false
		_return_to_menu()
		await get_tree().create_timer(0.4).timeout
		_on_card_chosen("house3")
		await get_tree().create_timer(0.6).timeout
		_start_round()
		await get_tree().create_timer(0.7).timeout
		_key_event(KEY_W, true)
		await get_tree().create_timer(3.8).timeout
		_key_event(KEY_W, false)
		await get_tree().create_timer(0.3).timeout
		print("ENTER house3 pos=%s" % str(player.global_position))
		await _capture(out_dir + "/enter_house3.png")
		get_tree().quit()
	elif mode == "clickflow":
		await get_tree().create_timer(0.5).timeout
		# 1) Клик по кнопке «ЗАКАЗЫ» внизу хаба → открывается попап заказов.
		_mouse_click(_hub_orders_button.get_global_rect().get_center())
		await get_tree().create_timer(0.45).timeout
		print("CLICK orders_popup state=%d visible=%s cards=%d" % [state, str(map_select_root.visible), _menu_cards.size()])
		await _capture(out_dir + "/click_map_popup.png")
		# 2) Клик по карточке заказа «Трёхэтажный дом».
		_mouse_click((_menu_cards["house3"] as MapCard).get_global_rect().get_center())
		await get_tree().create_timer(1.3).timeout
		print("CLICK after_card selected=%s world=%s state=%d popup=%s" % [profile.selected_map, world.map_id, state, str(map_select_root.visible)])
		await _capture(out_dir + "/click_card3.png")
		# 3) Клик по кнопке «СТРИМ» справа.
		_mouse_click(_hub_stream_button.get_global_rect().get_center())
		await get_tree().create_timer(1.1).timeout
		print("CLICK after_start state=%d controls=%s tool_slot=%d mouse=%d loadout=%d streamer=%s" % [state, str(player.controls_enabled), player.tool_view.get_target_slot(), Input.mouse_mode, player.tool_view.tools.size(), profile.selected_streamer])
		_key_event(KEY_ESCAPE, true)
		await get_tree().create_timer(0.15).timeout
		_key_event(KEY_ESCAPE, false)
		await get_tree().create_timer(0.2).timeout
		print("CLICK after_esc state=%d paused=%s pause_visible=%s" % [state, str(get_tree().paused), str(pause_root.visible)])
		await _capture(out_dir + "/click_pause.png")
		_key_event(KEY_ESCAPE, true)
		await get_tree().create_timer(0.15).timeout
		_key_event(KEY_ESCAPE, false)
		await get_tree().create_timer(0.25).timeout
		print("CLICK after_resume state=%d paused=%s controls=%s" % [state, str(get_tree().paused), str(player.controls_enabled)])
		_key_event(KEY_2, true)
		await get_tree().create_timer(0.08).timeout
		_key_event(KEY_2, false)
		await get_tree().create_timer(0.9).timeout
		print("CLICK after_key2 tool_slot=%d tool=%s" % [player.tool_view.get_target_slot(), player.tool_view.current_tool])
		await _capture(out_dir + "/click_drill.png")
		_key_event(KEY_R, true)
		await get_tree().create_timer(0.1).timeout
		_key_event(KEY_R, false)
		await get_tree().create_timer(0.3).timeout
		print("CLICK after_R state=%s paused=%s ad_visible=%s" % [str(state), str(get_tree().paused), str(ad_root.visible)])
		await get_tree().create_timer(3.8).timeout
		print("CLICK after_ad state=%s money=%d ad_money=%d paused=%s" % [str(state), stream.money, stream.ad_money, str(get_tree().paused)])
		get_tree().quit()
	elif mode == "dyn":
		_start_round()
		stream._donation_timer = 999.0
		await get_tree().create_timer(0.8).timeout
		# Сносим основание дерева слева от дорожки — верхушка должна стать физическим куском.
		world.voxel.break_sphere(Vector3(-12.19, 0.75, 13.19), 0.62, "hammer", 0.15, true, false)
		await get_tree().create_timer(2.1).timeout
		var big := _largest_cluster()
		print("DYN after_fell count=%d largest=%d sizes=%s" % [world.voxel.get_dynamic_count(), big, str(_all_cluster_sizes())])
		_aim_at(Vector3(-8.8, 0.1, 9.8), Vector3(-12.3, 1.0, 13.3))
		await get_tree().create_timer(0.35).timeout
		await _capture(out_dir + "/dyn_tree_fell.png")
		var rb0 := _largest_cluster_rb()
		if rb0 != null:
			world.voxel.hit_dynamic_cluster(rb0, rb0.global_position + Vector3(0, 0.15, 0), Vector3.UP, Vector3(1, 0.2, 0).normalized(), "hammer")
		await get_tree().create_timer(0.6).timeout
		print("DYN after_hammer count=%d largest=%d sizes=%s" % [world.voxel.get_dynamic_count(), _largest_cluster(), str(_all_cluster_sizes())])
		await _capture(out_dir + "/dyn_after_hammer.png")
		var rb1 := _largest_cluster_rb()
		if rb1 != null:
			for k in 8:
				if not is_instance_valid(rb1) or not rb1.has_meta("cluster_cells"):
					break
				var cl: Dictionary = rb1.get_meta("cluster_cells")
				if cl.is_empty():
					break
				var ck = cl.keys()[0]
				world.voxel.hit_dynamic_cluster(rb1, world.voxel.cell_world_center(ck), Vector3.UP, Vector3(0, 0, 1), "drill")
		await get_tree().create_timer(0.5).timeout
		print("DYN after_drill count=%d largest=%d sizes=%s" % [world.voxel.get_dynamic_count(), _largest_cluster(), str(_all_cluster_sizes())])
		await _capture(out_dir + "/dyn_after_drill.png")
		get_tree().quit()
	elif mode == "stairs3":
		_on_card_chosen("house3")
		for i in 12:
			await get_tree().process_frame
		_start_round()
		stream._donation_timer = 999.0
		await get_tree().create_timer(0.8).timeout
		player.global_position = Vector3(5.0, 0.56, -4.2)
		player.velocity = Vector3.ZERO
		player.yaw = PI
		player.pitch = 0.0
		player.rotation.y = PI
		await get_tree().create_timer(0.25).timeout
		_key_event(KEY_W, true)
		await get_tree().create_timer(1.5).timeout
		_key_event(KEY_W, false)
		await get_tree().create_timer(0.25).timeout
		print("STAIRS3 first y=%.2f pos=%s destroyed=%d" % [player.global_position.y, str(player.global_position), world.voxel.destroyed_house])
		player.global_position = Vector3(-5.0, 3.56, -4.2)
		player.velocity = Vector3.ZERO
		player.yaw = PI
		player.pitch = 0.0
		player.rotation.y = PI
		await get_tree().create_timer(0.25).timeout
		await _capture(out_dir + "/stairs3_before2.png")
		print("STAIRS3 before2 pos=%s destroyed=%d dyn=%d" % [str(player.global_position), world.voxel.destroyed_house, world.voxel.get_dynamic_count()])
		_key_event(KEY_W, true)
		await get_tree().create_timer(1.5).timeout
		_key_event(KEY_W, false)
		await get_tree().create_timer(0.25).timeout
		print("STAIRS3 second y=%.2f pos=%s destroyed=%d dyn=%d" % [player.global_position.y, str(player.global_position), world.voxel.destroyed_house, world.voxel.get_dynamic_count()])
		await _capture(out_dir + "/stairs3_top.png")
		get_tree().quit()
		get_tree().quit()
	elif mode == "tour2" or mode == "tour3":
		if mode == "tour3":
			_on_card_chosen("house3")
			for i in 10:
				await get_tree().process_frame
		_start_round()
		stream._donation_timer = 999.0
		player.tool_view.hide_tool()
		await get_tree().create_timer(0.6).timeout
		if mode == "tour2":
			await _tour_shot(out_dir, "tour2_living", Vector3(0.9, 0.6, 4.0), Vector3(-3.0, 1.3, 2.6))
			await _tour_shot(out_dir, "tour2_kitchen", Vector3(0.0, 0.6, 0.4), Vector3(-3.0, 1.1, -4.0))
			await _tour_shot(out_dir, "tour2_upstairs", Vector3(3.0, 3.62, 0.0), Vector3(-2.5, 4.2, 3.2))
			await _tour_shot(out_dir, "tour2_bedroom2", Vector3(0.4, 3.62, 0.6), Vector3(3.2, 4.1, 3.4))
		else:
			await _tour_shot(out_dir, "tour3_living", Vector3(-0.2, 0.6, 4.7), Vector3(2.8, 1.2, 2.3))
			await _tour_shot(out_dir, "tour3_kitchen", Vector3(-2.6, 0.6, -0.7), Vector3(-4.6, 1.0, -4.5))
			await _tour_shot(out_dir, "tour3_upper", Vector3(4.0, 3.62, -0.5), Vector3(2.7, 4.2, 3.2))
			await _tour_shot(out_dir, "tour3_floor3", Vector3(2.7, 6.62, 0.8), Vector3(-1.0, 7.3, -4.2))
		get_tree().quit()
	elif mode == "help":
		_open_help()
		for i in 8:
			await get_tree().process_frame
		await _capture(out_dir + "/help.png")
		get_tree().quit()
	elif mode == "play" or mode == "play3":
		if mode == "play3":
			_on_card_chosen("house3")
			for i in 20:
				await get_tree().process_frame
		_start_round()
		for i in 40:
			await get_tree().process_frame
		await _capture(out_dir + "/play_start.png")
		if mode == "play":
			player.tool_view.select_slot(1)
			await get_tree().create_timer(0.9).timeout
			await _capture(out_dir + "/play_drill_idle.png")
			player.tool_view.select_slot(0)
			await get_tree().create_timer(0.7).timeout
		await get_tree().create_timer(4.3).timeout
		await _capture(out_dir + "/play_donate.png")
		get_tree().quit()
	elif mode == "smash" or mode == "smash3":
		if mode == "smash3":
			_on_card_chosen("house3")
			for i in 20:
				await get_tree().process_frame
		_start_round()
		for i in 10:
			await get_tree().process_frame
		await _autotest_smash(out_dir, mode == "smash3")
		get_tree().quit()
	elif mode == "pause":
		_start_round()
		for i in 20:
			await get_tree().process_frame
		_pause_game()
		for i in 6:
			await get_tree().process_frame
		await _capture(out_dir + "/pause.png")
		get_tree().quit()
	elif mode == "ad":
		_start_round()
		for i in 20:
			await get_tree().process_frame
		_begin_ad()
		for i in 30:
			await get_tree().process_frame
		await _capture(out_dir + "/ad.png")
		get_tree().quit()


func _autotest_crouch(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	var eye0 := player.head.position.y
	var h0 := player._shape.height
	_key_event(KEY_CTRL, true)
	await get_tree().create_timer(0.6).timeout
	var eye1 := player.head.position.y
	var h1 := player._shape.height
	await _capture(out_dir + "/crouch.png")
	_key_event(KEY_CTRL, false)
	await get_tree().create_timer(0.6).timeout
	var eye2 := player.head.position.y
	var h2 := player._shape.height
	print("CROUCH eye=%.2f->%.2f->%.2f height=%.2f->%.2f->%.2f" % [eye0, eye1, eye2, h0, h1, h2])
	# Присед под низким потолком: встать нельзя, пока есть препятствие.
	player.global_position = Vector3(0.0, 0.56, 2.0)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.3).timeout
	_key_event(KEY_CTRL, true)
	await get_tree().create_timer(0.5).timeout
	var blocked: bool = not player._can_stand_up()
	_key_event(KEY_CTRL, false)
	await get_tree().create_timer(0.2).timeout
	print("CROUCH can_stand_in_open=%s" % str(not blocked))


func _autotest_jetpack(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	player.tool_view.select_slot(2)
	await get_tree().create_timer(0.85).timeout
	# В руках у джетпака ничего нет: ни кнопок, ни моделей других инструментов.
	var any_visible := false
	for rid in player.tool_view._roots.keys():
		if (player.tool_view._roots[rid] as Node3D).visible:
			any_visible = true
	player.global_position = Vector3(-4.0, 0.2, 15.2)
	player.velocity = Vector3.ZERO
	player.pitch = 0.05
	player.yaw = 0.0
	player.rotation.y = 0.0
	await get_tree().create_timer(0.45).timeout
	var y0 := player.global_position.y
	_key_event(KEY_SPACE, true)
	await get_tree().create_timer(0.75).timeout
	await _capture(out_dir + "/jetpack.png")
	await get_tree().create_timer(0.55).timeout
	var y1 := player.global_position.y
	var vy1 := player.velocity.y
	_key_event(KEY_SPACE, false)
	await get_tree().create_timer(0.9).timeout
	var y2 := player.global_position.y
	var vy2 := player.velocity.y
	await _capture(out_dir + "/jetpack_down.png")
	print("JET tool=%s state=%s hands_empty=%s y=%.2f->%.2f->%.2f vy=%.2f->%.2f" % [
		player.tool_view.current_tool, player.tool_view.get_state(), str(not any_visible), y0, y1, y2, vy1, vy2])


func _autotest_c4(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	player.tool_view.select_slot(3)
	await get_tree().create_timer(0.8).timeout
	print("C4 hand_tool=%s state=%s" % [player.tool_view.current_tool, player.tool_view.get_state()])
	# Закладываем два заряда на деревянный забор (по обе стороны от ворот).
	var ok1 := world.place_c4(Vector3(-4.0, 0.9, 17.8), Vector3(0, 0, -1), null)
	var ok2 := world.place_c4(Vector3(4.0, 0.9, 17.8), Vector3(0, 0, -1), null)
	await get_tree().create_timer(0.35).timeout
	print("C4 placed=%s,%s count=%d radius=%.2f power=%.1f" % [str(ok1), str(ok2), world.get_c4_count(), GameWorld.C4_RADIUS, GameWorld.C4_POWER])
	_aim_at(Vector3(-2.3, 0.1, 16.3), Vector3(-3.6, 1.0, 18.0))
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/c4_placed.png")
	player._detonate_all_c4()
	await get_tree().create_timer(0.22).timeout
	await _capture(out_dir + "/c4_boom.png")
	print("C4 boom fires=%d dyn=%d count=%d hp=%.0f" % [world.voxel.fires.size(), world.voxel.get_dynamic_count(), world.get_c4_count(), player.health])
	await get_tree().create_timer(0.7).timeout
	var fsum := Vector3.ZERO
	var fn := 0
	for fk in world.voxel.fires.keys():
		if world.voxel.cells.has(fk):
			fsum += world.voxel.cell_world_center(fk)
			fn += 1
	if fn > 0:
		var fc := fsum / float(fn)
		print("C4 fire_center=%s fires=%d" % [str(fc), fn])
		_aim_at(Vector3(clampf(fc.x * 0.45, -4.0, 4.0), 0.1, 13.8), Vector3(fc.x, maxf(0.8, fc.y), 18.0))
		await get_tree().create_timer(0.35).timeout
	await _capture(out_dir + "/c4_fire.png")
	print("C4 after fires=%d dyn=%d destroyed=%d hp=%.0f dead=%s" % [world.voxel.fires.size(), world.voxel.get_dynamic_count(), world.voxel.destroyed_cells_total, player.health, str(player.dead)])


func _autotest_death(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	player.global_position = Vector3(-6.5, 14.0, 11.2)
	player.velocity = Vector3.ZERO
	var frames := 0
	for i in 190:
		await get_tree().physics_frame
		frames += 1
		if player.dead:
			break
	print("DEATH fell dead=%s hp=%.1f frames=%d pos=%s" % [str(player.dead), player.health, frames, str(player.global_position)])
	await get_tree().create_timer(1.35).timeout
	await _capture(out_dir + "/death.png")
	var parts: int = player._ragdoll._parts.size() if player._ragdoll != null else 0
	var variant: String = player._ragdoll.get_variant() if player._ragdoll != null else "none"
	print("DEATH state=%d overlay=%s ragdoll=%s variant=%s parts=%d controls=%s cam_current=%s" % [
		state, str(dead_root.visible), str(is_instance_valid(player._ragdoll)), variant, parts, str(player.controls_enabled),
		str(player._death_cam.current if player._death_cam != null else false)])
	await get_tree().create_timer(1.3).timeout
	await _capture(out_dir + "/death_late.png")
	print("DEATH dim=%.2f buttons=%s disabled=%s title_visible=%s chat_tail='%s'" % [_death_dim.color.a, str(_death_btns.visible), str(_death_buttons[0].disabled), str(_death_title.visible), str(stream.chat_messages[stream.chat_messages.size() - 1].get("text", "")) if not stream.chat_messages.is_empty() else ""])
	# Перезапуск после смерти: оверлей скрывается, игрок снова жив и управляем.
	_restart_round()
	await get_tree().create_timer(0.9).timeout
	await _capture(out_dir + "/death_restart.png")
	print("DEATH restart state=%d overlay=%s dead=%s hp=%.0f controls=%s camera_third_person=%s" % [
		state, str(dead_root.visible), str(player.dead), player.health, str(player.controls_enabled), str(not player.camera.current)])


func _autotest_overhang(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.9).timeout
	var bx := 100
	var bz := 100
	# 1) Устойчивая конструкция: колонна и симметричная плита над ней — стоять должна.
	for y in 6:
		world.voxel.set_cell(Vector3i(bx, y, bz), VoxelMaterials.Mat.CONCRETE)
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			world.voxel.set_cell(Vector3i(bx + dx, 6, bz + dz), VoxelMaterials.Mat.CONCRETE)
	world.voxel.queue_support_check()
	await get_tree().create_timer(0.8).timeout
	var dyn_balanced := world.voxel.get_dynamic_count()
	var collapses_balanced: int = stream.completed_tasks
	print("OVERHANG balanced dyn=%d events_ok=%s" % [dyn_balanced, str(dyn_balanced == 0)])
	# 2) Перевес: тонкая колонна и длинная плита в сторону (+x) — должна упасть и рассыпаться.
	for y in 6:
		world.voxel.set_cell(Vector3i(bx + 12, y, bz), VoxelMaterials.Mat.CONCRETE)
	for dx in range(0, 8):
		for dz in range(0, 2):
			world.voxel.set_cell(Vector3i(bx + 12 + dx, 6, bz + dz), VoxelMaterials.Mat.CONCRETE)
	world.voxel.queue_support_check()
	await get_tree().create_timer(1.4).timeout
	var dyn_over: int = world.voxel.get_dynamic_count()
	await get_tree().create_timer(1.2).timeout
	print("OVERHANG overweight dyn=%d spawned=%d destroyed=%d chat_tail='%s'" % [
		world.voxel.get_dynamic_count(), dyn_over - dyn_balanced, world.voxel.destroyed_cells_total,
		str(stream.chat_messages[stream.chat_messages.size() - 1].get("text", "")) if not stream.chat_messages.is_empty() else ""])


func _autotest_boostmap(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	var inside := 0
	var front := 0
	var back := 0
	var left := 0
	var right := 0
	var kinds := {}
	for ch in world.get_children():
		if not (ch is BoostZone):
			continue
		var bz := ch as BoostZone
		var p := bz.global_position
		kinds[bz.kind] = int(kinds.get(bz.kind, 0)) + 1
		if p.y > 0.4:
			inside += 1
		elif p.z < -5.6:
			back += 1
		elif p.z > 7.5:
			front += 1
		elif p.x < 0.0:
			left += 1
		else:
			right += 1
	print("BOOSTMAP total=%d inside=%d front=%d back=%d left=%d right=%d kinds=%s" % [world.get_boost_count(), inside, front, back, left, right, str(kinds)])
	var spots := [
		["in_kitchen_puddle", Vector3(-2.7, 0.56, -2.0)],
		["in_bedroom_ice", Vector3(-2.9, 3.56, 0.1)],
		["left_puddle", Vector3(-10.0, 0.06, 6.8)],
		["back_puddle", Vector3(0.0, 0.06, -7.6)],
		["right_ice", Vector3(9.8, 0.06, 3.2)],
		["left_back_trampoline", Vector3(-12.9, 0.1, -3.0)],
	]
	for s in spots:
		player.global_position = s[1]
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.42).timeout
		await get_tree().physics_frame
		print("BOOST %s status='%s'" % [s[0], player.get_boost_status()])
	# Внутри дома на 2 этаже: кадр со спринт-плитой в спальне.
	_aim_at(Vector3(0.8, 3.62, 2.6), Vector3(2.6, 3.75, 1.0))
	await get_tree().create_timer(0.5).timeout
	await _capture(out_dir + "/boost_inside_bedroom.png")
	# Кадр с бустами по периметру: вид сзади-слева сверху на задний двор и левую сторону дома.
	_aim_at(Vector3(-13.2, 4.4, -8.8), Vector3(-0.5, 0.35, 2.8))
	await get_tree().create_timer(0.32).timeout
	await _capture(out_dir + "/boost_perimeter.png")


# ====================================================================== АВТОТЕСТЫ СЮЖЕТА, МАГАЗИНА, НОВЫХ ИНСТРУМЕНТОВ

func _autotest_prologue(out_dir: String) -> void:
	await get_tree().create_timer(0.5).timeout
	print("STORY start state=%d slide=%d profile(prologue_seen=%s, tutorial_done=%s, money=%d)" % [state, _pro_slide, str(profile.prologue_seen), str(profile.tutorial_done), profile.money])
	await _capture(out_dir + "/story_01.png")
	for i in range(1, PROLOGUE_SLIDES.size()):
		_prologue_next()
		await get_tree().create_timer(0.55).timeout
		if i in [2, 3, 4, 5, 6, 7]:
			await _capture(out_dir + "/story_%02d.png" % (i + 1))
	print("STORY last slide=%d counter='%s' next_btn='%s'" % [_pro_slide, _pro_counter.text, _pro_next_btn.text])
	_prologue_next()
	await get_tree().create_timer(0.7).timeout
	await _capture(out_dir + "/story_tutorial_start.png")
	print("STORY after_prologue state=%d map=%s kub=%s hud=%s prologue_seen=%s tutorial_done=%s" % [state, world.map_id, str(world.kub != null and is_instance_valid(world.kub)), str(tutorial_hud.visible), str(profile.prologue_seen), str(profile.tutorial_done)])


func _tutorial_hammer_until_done(max_hits: int = 14) -> int:
	var hits := 0
	for i in max_hits:
		if _tut_step != 1:
			break
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.3).timeout
		await get_tree().create_timer(0.4).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.12).timeout
		hits += 1
	return hits


func _autotest_tutorial(out_dir: String) -> void:
	await get_tree().create_timer(0.5).timeout
	print("TUTORIAL start state=%d map=%s kub=%s hud=%s step=%d tools=%s" % [state, world.map_id if world != null else "null", str(world != null and world.kub != null), str(tutorial_hud.visible), _tut_step, str(player.tool_view.tools)])
	await _capture(out_dir + "/tutorial_01_intro.png")
	# Шаг 0: войти в дом (телепорт к порогу + шаг вперёд).
	player.global_position = Vector3(0.5, 0.56, 0.75)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.pitch = 0.08
	player.rotation.y = 0.0
	await get_tree().create_timer(0.45).timeout
	print("TUTORIAL step_after_enter=%d hud_step='%s'" % [_tut_step, tutorial_hud._step_label.text])
	await _capture(out_dir + "/tutorial_02_inside.png")
	# Шаг 1: кувалда по помеченной стене.
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.7).timeout
	_aim_at(Vector3(-2.7, 0.56, -0.62), Vector3(-2.75, 1.0, -1.6))
	await get_tree().create_timer(0.4).timeout
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.3).timeout
	await _capture(out_dir + "/tutorial_03_hammer.png")
	await get_tree().create_timer(0.42).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.14).timeout
	var more_hits := await _tutorial_hammer_until_done(14)
	print("TUTORIAL hammer hits=%d vox=%d step=%d" % [1 + more_hits, _tut_hammer, _tut_step])
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/tutorial_04_after_hammer.png")
	# Шаг 2: дрель по деревянной балке.
	if _tut_step == 2:
		player.tool_view.select_slot(1)
		await get_tree().create_timer(0.7).timeout
		_aim_at(Vector3(-2.2, 0.56, 0.75), Vector3(-3.25, 1.0, 0.75))
		await get_tree().create_timer(0.4).timeout
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.4).timeout
		await _capture(out_dir + "/tutorial_05_drill.png")
		await get_tree().create_timer(1.6).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.35).timeout
	print("TUTORIAL drill vox=%d step=%d" % [_tut_drill, _tut_step])
	# Шаг 3: разбить стол кувалдой.
	if _tut_step == 3:
		player.tool_view.select_slot(0)
		await get_tree().create_timer(0.7).timeout
		_aim_at(Vector3(0.0, 0.56, 0.38), Vector3(0.0, 0.95, -0.85))
		await get_tree().create_timer(0.4).timeout
		for i in 5:
			if _tut_step != 3:
				break
			player.tool_view.trigger_down()
			await get_tree().create_timer(0.66).timeout
			player.tool_view.trigger_up()
			await get_tree().create_timer(0.14).timeout
		await get_tree().create_timer(0.7).timeout
	await _capture(out_dir + "/tutorial_06_done.png")
	print("TUTORIAL end step=%d table_done=%s step_label='%s' continue_visible=%s skip_visible=%s" % [_tut_step, str(_tut_table_done), tutorial_hud._step_label.text, str(tutorial_hud._continue_button.visible), str(tutorial_hud._skip_button.visible)])
	var money_before := profile.money
	_finish_tutorial()
	await get_tree().create_timer(0.8).timeout
	await _capture(out_dir + "/tutorial_07_hub_after.png")
	print("TUTORIAL finish state=%d tutorial_done=%s money_gain=%d menu_visible=%s world=%s hub_money='%s'" % [state, str(profile.tutorial_done), profile.money - money_before, str(menu_root.visible), world.map_id, _hub_money_label.text])


## Проверка правил: фильтр заданий донатеров, 3★ с одним провалом, пассивка Героя.
func _autotest_rules() -> void:
	# 0) Скорость музыки следует за Engine.time_scale (тем же путём, что и в _process у Sfx).
	Engine.time_scale = 0.5
	Sfx.set_music_speed(Engine.time_scale)
	var p_slow: float = Sfx._music.pitch_scale if Sfx._music != null else -1.0
	Engine.time_scale = 2.5
	Sfx.set_music_speed(Engine.time_scale)
	var p_fast: float = Sfx._music.pitch_scale if Sfx._music != null else -1.0
	Engine.time_scale = 1.0
	Sfx.set_music_speed(1.0)
	print("RULES music slow=%.2f fast=%.2f reset=%.2f" % [p_slow, p_fast, Sfx.get_music_speed()])
	# 1) Без C-4 и батута не должно выпадать заданий с C-4 и батутом; дрель в лоадауте — можно.
	stream.start("house2", "TEST", 184.0, "hero", 1.0, ["hammer", "drill"], ["puddle", "ice"])
	var seen := {}
	var bad := 0
	for i in 600:
		var t: Dictionary = stream._pick_task()
		seen[str(t["track"])] = true
		if str(t["track"]) == "c4" or str(t["track"]) == "trampoline":
			bad += 1
	print("RULES filter bad=%d tracks=%s" % [bad, str(seen.keys())])
	# 1b) Бусты отключены: пустой список бустов при явном лоадауте не даёт заданий с бустами/батутом.
	stream.start("house2", "TEST", 184.0, "hero", 1.0, ["hammer", "drill"], [])
	var seen2 := {}
	var bad2 := 0
	for i in 600:
		var t2: Dictionary = stream._pick_task()
		seen2[str(t2["track"])] = true
		if str(t2["track"]) in ["c4", "trampoline", "boost"]:
			bad2 += 1
	print("RULES no_boosts bad=%d tracks=%s" % [bad2, str(seen2.keys())])
	# 2) Три звезды: один провал задания допустим, два — уже нет.
	var cr := ContractRun.new()
	cr.start("house2", ProfileData.contract_cfg("house2"))
	var r1: Dictionary = cr.compute(35.0, 300, 3, 120.0, false, 1, 2)
	var r2: Dictionary = cr.compute(35.0, 300, 3, 120.0, false, 2, 2)
	var r0: Dictionary = cr.compute(35.0, 300, 3, 120.0, false, 0, 2)
	print("RULES stars fail0=%d fail1=%d fail2=%d" % [int(r0["stars"]), int(r1["stars"]), int(r2["stars"])])
	# 3) Пассивка Героя и цели контрактов.
	var hero: Dictionary = ProfileData.streamer_cfg("hero")
	var mins := {}
	for id in ProfileData.ORDER_IDS:
		var c: Dictionary = ProfileData.contract_cfg(str(id))
		mins[str(id)] = "%.0f%%/%.0fs" % [float(c["goal_progress"]), float(c["par_time"])]
	print("RULES hero voxel_hype=%.2f collapse=%.2f contracts=%s" % [float(hero.get("voxel_hype_mult", 0.0)), float(hero.get("collapse_mult", 0.0)), str(mins)])
	stream.stop()


## Визуальный осмотр (без --headless): лом в руке, воксельные C-4 / граната / молотов в мире,
## воксельные порталы и вид из парного портала.
func _autotest_newtools(out_dir: String) -> void:
	profile = ProfileData.test_profile()
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.briefing_seen = true
	profile.money = 1000
	_sandbox_map = "house2"
	_start_sandbox_from_hub()
	for i in 10:
		await get_tree().process_frame
	var tv: ToolView = player.tool_view
	# 1) Лом в руке (вертикально, чуть в сторону).
	tv.select_slot(tv.tools.find("crowbar"))
	await get_tree().create_timer(0.8).timeout
	await _capture(out_dir + "/new_crowbar_idle.png")
	# 2) Воксельный заряд C-4 на стене дома.
	_aim_at(Vector3(0.0, 0.06, 11.6), Vector3(0.6, 1.5, 5.0))
	await get_tree().create_timer(0.25).timeout
	var hit := player._raycast(8.0)
	if not hit.is_empty() and hit.get("collider") != null:
		world.place_c4(hit.get("position", Vector3.ZERO), hit.get("normal", Vector3.UP), hit.get("collider"))
	await get_tree().create_timer(0.4).timeout
	await _capture(out_dir + "/new_c4_world.png")
	# 3) Брошенные воксельные граната и коктейль Молотова (замирают в воздухе для кадра).
	var eye := player.global_position + Vector3(0, PlayerController.EYE_HEIGHT, 0)
	var gpos := eye + Vector3(1.1, 0.1, -2.3)
	world.throw_grenade(gpos, Vector3.ZERO, 30.0)
	await get_tree().create_timer(0.12).timeout
	if not world._thrown.is_empty():
		var gn = world._thrown[world._thrown.size() - 1]["node"]
		_aim_at(player.global_position, (gn as Node3D).global_position)
		await get_tree().create_timer(0.25).timeout
	await _capture(out_dir + "/new_grenade_world.png")
	world.clear_thrown()
	_aim_at(Vector3(0.0, 0.06, 11.6), Vector3(0.6, 1.5, 5.0))
	var mpos := eye + Vector3(-1.0, 0.2, -2.2)
	world.throw_molotov(mpos, Vector3.ZERO)
	if not world._thrown.is_empty():
		world._thrown[world._thrown.size() - 1]["age"] = -1.0
	await get_tree().create_timer(0.12).timeout
	await _capture(out_dir + "/new_molotov_world.png")
	world.clear_thrown()
	# 4) Порталы: одиночный (вихрь-заглушка), затем парный (вид из парного портала).
	tv.select_slot(tv.tools.find("portal"))
	await get_tree().create_timer(0.8).timeout
	_aim_at(Vector3(-0.6, 0.06, 8.9), Vector3(-0.6, 1.45, 5.5))
	await get_tree().create_timer(0.2).timeout
	tv.trigger_down()
	await get_tree().create_timer(0.5).timeout
	tv.trigger_up()
	await get_tree().create_timer(0.2).timeout
	await _capture(out_dir + "/new_portal_single.png")
	# Оранжевый портал — на пол перед игроком.
	var stand: Vector3 = player.global_position
	var pdown := stand + Vector3(1.2, 0.0, -1.5)
	_aim_at(stand, pdown)
	await get_tree().create_timer(0.15).timeout
	player._on_portal_shot(1)
	await get_tree().create_timer(0.3).timeout
	_aim_at(stand, Vector3(-0.6, 1.45, 5.5))
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/new_portal_pair_view.png")
	# Вид на оранжевый портал в полу.
	_aim_at(stand, pdown)
	await get_tree().create_timer(0.4).timeout
	await _capture(out_dir + "/new_portal_floor.png")
	print("NEWTOOLS done thrown=%d portals=%s view=%s" % [world._thrown.size(), str(player._portal_ok), str(player._portal_nodes[0] != null and (player._portal_nodes[0] as PortalVox)._view_active)])


## Диагностика проходимости салона VIBE-747: ищет препятствия в проходе к кабине пилотов и в хвост.
func _autotest_planewalk() -> void:
	profile = ProfileData.test_profile()
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.briefing_seen = true
	_sandbox_map = "boeing"
	_show_menu("sandbox")
	_start_sandbox_from_hub()
	for i in 30:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	print("PLANEWALK map=%s plane_root=%s state=%s player=%s" % [world.map_id, str(world.plane_root != null), world.plane_state, str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01)))])
	var pr: Node3D = world.plane_root
	var space := player.get_world_3d().direct_space_state
	# Капсула игрока: PlayerController — radius 0.33, height 1.75, центр на 0.875 м над полом.
	var shape := CapsuleShape3D.new()
	shape.radius = 0.33
	shape.height = 1.75
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1 | 2
	q.collide_with_bodies = true
	q.collide_with_areas = false
	var inv := pr.global_transform.affine_inverse()
	# 1) Проход по центру салона вдоль z: где капсула упирается в блоки.
	var blocked_z: Array = []
	var z := -20.0
	while z <= 16.0:
		var wp: Vector3 = pr.global_transform * Vector3(0.0, 3.0 + 0.875, z)
		q.transform = Transform3D(Basis.IDENTITY, wp)
		if not space.intersect_shape(q, 1).is_empty():
			blocked_z.append(snappedf(z, 0.05))
		z += 0.125
	print("PLANEWALK aisle_blocked_z x=0: %s" % str(blocked_z))
	# 1b) Боковые проходы в кабине пилотов мимо центрального пульта (x = ±1.25).
	for lx in [-1.25, 1.25]:
		var blocked_side: Array = []
		var zs := -16.2
		while zs <= -13.0:
			var wp4: Vector3 = pr.global_transform * Vector3(lx, 3.0 + 0.875, zs)
			q.transform = Transform3D(Basis.IDENTITY, wp4)
			if not space.intersect_shape(q, 1).is_empty():
				blocked_side.append(snappedf(zs, 0.05))
			zs += 0.125
		print("PLANEWALK cockpit_side x=%.2f blocked_z=%s" % [lx, str(blocked_side)])
	# 2) Задняя перегородка и то, что за ней: проходимость по x на разных z.
	for zz in [13.9, 14.2, 14.4, 14.6, 14.9, 15.3, 15.8, 16.5, 17.5, 18.5]:
		var open_x: Array = []
		var bx := -3.5
		var run_start := 999.0
		while bx <= 3.5:
			var wp2: Vector3 = pr.global_transform * Vector3(bx, 3.0 + 0.875, zz)
			q.transform = Transform3D(Basis.IDENTITY, wp2)
			var free: bool = space.intersect_shape(q, 1).is_empty()
			if free and run_start > 900.0:
				run_start = bx
			elif not free and run_start <= 900.0:
				open_x.append("%.2f..%.2f" % [run_start, bx - 0.125])
				run_start = 999.0
			bx += 0.125
		if run_start <= 900.0:
			open_x.append("%.2f..%.2f" % [run_start, bx - 0.125])
		print("PLANEWALK rear z=%.2f open_x=%s" % [zz, str(open_x)])
	# 3) Передняя перегородка кабины: проходимость по x на z около -13.4.
	for zz2 in [-12.8, -13.1, -13.4, -13.7, -14.2, -15.0, -17.0, -18.5]:
		var open_x2: Array = []
		var bx2 := -3.5
		var run_start2 := 999.0
		while bx2 <= 3.5:
			var wp3: Vector3 = pr.global_transform * Vector3(bx2, 3.0 + 0.875, zz2)
			q.transform = Transform3D(Basis.IDENTITY, wp3)
			var free2: bool = space.intersect_shape(q, 1).is_empty()
			if free2 and run_start2 > 900.0:
				run_start2 = bx2
			elif not free2 and run_start2 <= 900.0:
				open_x2.append("%.2f..%.2f" % [run_start2, bx2 - 0.125])
				run_start2 = 999.0
			bx2 += 0.125
		if run_start2 <= 900.0:
			open_x2.append("%.2f..%.2f" % [run_start2, bx2 - 0.125])
		print("PLANEWALK cockpit z=%.2f open_x=%s" % [zz2, str(open_x2)])
	# 4) Материалы/клетки перегородок: что реально стоит в проёме кабины и в хвостовой стенке.
	var pv: VoxelWorld = world.plane_voxel
	var pass_cockpit := 0
	for fx in range(-6, 6):
		for fy in range(24, 40):
			for fz in range(-108, -106):
				if pv.cells.has(Vector3i(fx, fy, fz)):
					pass_cockpit += 1
	var pass_rear := 0
	for fx in range(-6, 6):
		for fy in range(24, 40):
			for fz in range(114, 116):
				if pv.cells.has(Vector3i(fx, fy, fz)):
					pass_rear += 1
	print("PLANEWALK cells cockpitbox=%d rearwallbox=%d cabin_carry_local=%s" % [pass_cockpit, pass_rear, str(inv * player.global_position)])
	# 5) Точная карта занятых fine-слоёв по z в проходе (x -2..2, высота капсулы y 26..36).
	var ranges: Array = []
	var run := -999
	var prev_block := false
	for fz in range(-160, 161):
		var has_any := false
		for fx in range(-2, 3):
			for fy in range(26, 37):
				if pv.cells.has(Vector3i(fx, fy, fz)):
					has_any = true
					break
			if has_any:
				break
		if has_any and not prev_block:
			run = fz
		elif not has_any and prev_block:
			ranges.append("%.2f..%.2f" % [run * 0.125, fz * 0.125])
		prev_block = has_any
	if prev_block:
		ranges.append("%.2f..%.2f" % [run * 0.125, 160 * 0.125])
	print("PLANEWALK solid_z_ranges x[-0.25..0.25] y[3.25..4.6]: %s" % str(ranges))
	# 6) Задняя стена: клетки и физика в полосе x 1.0..2.6 на каждом fine-слое z.
	for fz3 in range(111, 119):
		var cnt3 := 0
		for fx3 in range(8, 22):
			for fy3 in range(24, 40):
				if pv.cells.has(Vector3i(fx3, fy3, fz3)):
					cnt3 += 1
		var wp5: Vector3 = pr.global_transform * Vector3(2.0, 3.0 + 0.875, (float(fz3) + 0.5) * 0.125)
		q.transform = Transform3D(Basis.IDENTITY, wp5)
		print("PLANEWALK rearwall fz=%d cells_x1..2.6=%d hit=%s" % [fz3, cnt3, str(not space.intersect_shape(q, 1).is_empty())])
	# 6a) Лучи вдоль z через заднюю стену на разной высоте и x: где реально стоит коллизия.
	for ry in [3.3, 3.8, 4.3, 4.7]:
		var row: Array = []
		for rx in [0.0, 0.6, 0.9, 1.1, 1.5, 2.0, 2.8]:
			var rq := PhysicsRayQueryParameters3D.create(pr.global_transform * Vector3(rx, ry, 13.0), pr.global_transform * Vector3(rx, ry, 16.2), 1 | 2)
			var rh := space.intersect_ray(rq)
			if rh.is_empty():
				row.append("%.1f:-" % rx)
			else:
				var lp_hit: Vector3 = inv * (rh.get("position", Vector3.ZERO) as Vector3)
				row.append("%.1f:%.2f" % [rx, lp_hit.z])
		print("PLANEWALK rear_ray y=%.1f %s" % [ry, str(row)])
	# 6a2) Лучи изнутри задней стены (старт z=14.04) и клетки в fine x=16 (2.0 м).
	for rx3 in [0.0, 0.9, 1.5, 2.0, 2.8]:
		var rq3 := PhysicsRayQueryParameters3D.create(pr.global_transform * Vector3(rx3, 3.8, 14.04), pr.global_transform * Vector3(rx3, 3.8, 15.6), 1 | 2)
		var rh3 := space.intersect_ray(rq3)
		var zstr := "-"
		if not rh3.is_empty():
			zstr = "%.3f" % (inv * (rh3.get("position", Vector3.ZERO) as Vector3)).z
		print("PLANEWALK wall_ray x=%.1f hit_z=%s" % [rx3, zstr])
	for fz4 in range(111, 119):
		var col: Array = []
		for fy4 in range(26, 38):
			col.append("1" if pv.cells.has(Vector3i(16, fy4, fz4)) else ".")
		print("PLANEWALK wall_cells fz=%d x=16 %s" % [fz4, "".join(col)])
	for ztest in [14.30, 14.35, 14.375, 14.40, 14.41, 14.42, 14.43, 14.4375, 14.44, 14.45, 14.50]:
		var wpt: Vector3 = pr.global_transform * Vector3(2.0, 3.875, ztest)
		q.transform = Transform3D(Basis.IDENTITY, wpt)
		var hits_t := space.intersect_shape(q, 4)
		var hnames: Array = []
		for h in hits_t:
			var c = h.get("collider")
			hnames.append(str(c.name) if c != null else "?")
		print("PLANEWALK ztest z=%.4f hits=%d %s" % [ztest, hits_t.size(), str(hnames)])
	var sph := SphereShape3D.new()
	sph.radius = 0.25
	var q2 := PhysicsShapeQueryParameters3D.new()
	q2.shape = sph
	q2.collision_mask = 1 | 2
	q2.collide_with_bodies = true
	q2.collide_with_areas = false
	for ztest2 in [14.30, 14.36, 14.40, 14.44, 14.50]:
		for yy2 in [3.4, 3.8, 4.2, 4.6]:
			var wpt2: Vector3 = pr.global_transform * Vector3(2.0, yy2, ztest2)
			q2.transform = Transform3D(Basis.IDENTITY, wpt2)
			var hs := space.intersect_shape(q2, 4)
			print("PLANEWALK sphere z=%.2f y=%.1f hits=%d" % [ztest2, yy2, hs.size()])
	# 6b) Боковые проходы кабины после правок: свободные коридоры по x на z=-14.3..-15.4.
	for zz3 in [-14.3, -14.6, -15.0, -15.4]:
		var open_x3: Array = []
		var bx3 := -2.4
		var rs3 := 999.0
		while bx3 <= 2.4:
			var wp6: Vector3 = pr.global_transform * Vector3(bx3, 3.0 + 0.875, zz3)
			q.transform = Transform3D(Basis.IDENTITY, wp6)
			var free3: bool = space.intersect_shape(q, 1).is_empty()
			if free3 and rs3 > 900.0:
				rs3 = bx3
			elif not free3 and rs3 <= 900.0:
				open_x3.append("%.2f..%.2f" % [rs3, bx3 - 0.125])
				rs3 = 999.0
			bx3 += 0.125
		if rs3 <= 900.0:
			open_x3.append("%.2f..%.2f" % [rs3, bx3 - 0.125])
		print("PLANEWALK cockpit2 z=%.2f open_x=%s" % [zz3, str(open_x3)])
	# 6c) Задняя стена: что стоит на z 13.5..15.5 по x (fine -14..14, y 26..36).
	for fz2 in range(108, 126):
		var xe: Array = []
		var rx := -14
		var rstart := 999
		for fx2 in range(-14, 15):
			var solid := false
			for fy2 in range(26, 37):
				if pv.cells.has(Vector3i(fx2, fy2, fz2)):
					solid = true
					break
			if solid and rstart > 900:
				rstart = fx2
			elif not solid and rstart <= 900:
				xe.append("%.2f..%.2f" % [rstart * 0.125, fx2 * 0.125])
				rstart = 999
		if rstart <= 900:
			xe.append("%.2f..%.2f" % [rstart * 0.125, 15 * 0.125])
		print("PLANEWALK rear fz=%d z=%.3f solid_x=%s" % [fz2, fz2 * 0.125, str(xe)])


## Физ-пушка на борту летящего VIBE-747: удерживаемый предмет и вырванный кусок обшивки должны лететь
## вместе с самолётом (не отставать назад), а после броска — сохранять скорость носителя.
func _autotest_planephys() -> void:
	_autotest_lock_input()
	profile = ProfileData.test_profile()
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["physicsgun"]
	profile.briefing_seen = true
	profile.money = 1000
	_sandbox_map = "boeing"
	_show_menu("sandbox")
	_start_sandbox_from_hub()
	for i in 20:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	var pr: Node3D = world.plane_root
	player.global_position = pr.global_transform * Vector3(0.0, 3.02, 0.0)
	player.velocity = Vector3.ZERO
	# Сначала самолёт «висит» в крейсере на нулевой скорости: спокойно спавним ящик и берём его лучом.
	pr.position = Vector3(0.0, world.BOEING_CRUISE_ALT, 0.0)
	world._plane_prev_xf = pr.global_transform
	player.global_position = pr.global_transform * Vector3(0.0, 3.02, 0.0)
	world.plane_state = "cruise"
	world.plane_time = 0.0
	world.plane_speed = 0.0
	world.plane_vy = 0.0
	world.plane_door_closed = true
	await _wait_phys(20)
	var tv: ToolView = player.tool_view
	tv.set_tools(["physicsgun"], true)
	tv.select_slot(0)
	await get_tree().create_timer(0.7).timeout
	var floor_top: float = (pr.global_transform * Vector3(0.0, 3.0, -2.6)).y
	var spawn_w: Vector3 = pr.global_transform * Vector3(0.0, 3.0, -2.6)
	var crate := world.spawn_sandbox_prop("crate", spawn_w.x, floor_top, spawn_w.z, 0.0)
	await _wait_phys(8)
	_aim_at(player.global_position, crate.global_position)
	await _wait_phys(3)
	tv.trigger_down()
	await _wait_phys(12)
	var grabbed := player._phys_body == crate
	var inv0 := pr.global_transform.affine_inverse()
	var crate_rel0: Vector3 = inv0 * crate.global_position
	var cam_rel0: Vector3 = inv0 * player.camera.global_position
	# Самолёт разгоняется до крейсерских 64 м/с, а ящик остаётся на луче.
	world.plane_speed = 64.0
	world.plane_vy = 0.0
	world.plane_time = 0.0
	for k in 50:
		await _wait_phys(2)
	var held_crate := player._phys_body == crate
	var inv := pr.global_transform.affine_inverse()
	var crate_rel: Vector3 = inv * crate.global_position
	var cam_rel: Vector3 = inv * player.camera.global_position
	var drift_rel: Vector3 = (crate_rel - cam_rel) - (crate_rel0 - cam_rel0)
	var held_ok := grabbed and held_crate and drift_rel.length() < 1.2
	print("PLANEPHYS hold_crate grabbed=%s held=%s ok=%s drift=%s cam_rel=%s crate_rel=%s cvel=%s carrier=%s" % [str(grabbed), str(held_crate), str(held_ok), str(drift_rel.snapped(Vector3(0.01, 0.01, 0.01))), str(cam_rel.snapped(Vector3(0.01, 0.01, 0.01))), str(crate_rel.snapped(Vector3(0.01, 0.01, 0.01))), str(crate.linear_velocity.snapped(Vector3(0.1, 0.1, 0.1))), str(player._phys_carrier_velocity().snapped(Vector3(0.1, 0.1, 0.1)))])
	# Наводим луч вперёд по салону (ящик повисает в воздухе в проходе) и отпускаем.
	_aim_at(player.global_position, pr.global_transform * Vector3(0.0, 4.6, -10.0))
	for k in 24:
		await _wait_phys(2)
	tv.trigger_up()
	await _wait_phys(1)
	# После отпускания предмет остаётся в системе отсчёта салона: его скорость относительна самолёту,
	# а мировую скорость считаем как относительная + скорость носителя.
	var crate_loose: bool = world.plane_body_is_loose(crate)
	var carrier0: Vector3 = world._plane_world_velocity()
	var crate_rel_v: Vector3 = crate.linear_velocity if crate_loose else crate.linear_velocity - carrier0
	var crate_world_v: Vector3 = crate.linear_velocity + (carrier0 if crate_loose else Vector3.ZERO)
	print("PLANEPHYS release loose=%s rel_vel=%s world_vel=%s carrier=%s ok=%s" % [str(crate_loose), str(crate_rel_v.snapped(Vector3(0.1, 0.1, 0.1))), str(crate_world_v.snapped(Vector3(0.1, 0.1, 0.1))), str(carrier0.snapped(Vector3(0.1, 0.1, 0.1))), str(crate_loose and crate_rel_v.z < -1.5 and crate_world_v.z < -50.0)])
	# Уроненный ящик должен остаться в самолёте: он падает на пол салона, но не отстаёт от лайнера.
	var inv_drop0 := pr.global_transform.affine_inverse()
	var crate_drop0: Vector3 = inv_drop0 * crate.global_position
	await _wait_phys(90)
	var inv_drop1 := pr.global_transform.affine_inverse()
	var crate_drop1: Vector3 = inv_drop1 * crate.global_position
	var drop_drift: Vector3 = crate_drop1 - crate_drop0
	var drop_carrier: Vector3 = world._plane_world_velocity()
	var crate_drop_world_v: Vector3 = crate.linear_velocity + (drop_carrier if world.plane_body_is_loose(crate) else Vector3.ZERO)
	var drop_ok: bool = world.plane_body_is_loose(crate) and absf(drop_drift.x) < 0.8 and absf(drop_drift.z) < 2.5 and drop_drift.y < 0.4 and drop_drift.y > -2.6 and crate_drop_world_v.z < -50.0
	print("PLANEPHYS drop_keep loose=%s drift=%s local=%s world_vel=%s ok=%s" % [str(world.plane_body_is_loose(crate)), str(drop_drift.snapped(Vector3(0.01, 0.01, 0.01))), str(crate_drop1.snapped(Vector3(0.01, 0.01, 0.01))), str(crate_drop_world_v.snapped(Vector3(0.1, 0.1, 0.1))), str(drop_ok)])
	if is_instance_valid(crate):
		crate.queue_free()
	# 2) Вырывание куска задней перегородки салона на лету: ЛКМ — луч сам находит стену и тянет обломок.
	await _wait_phys(10)
	_aim_at(player.global_position, pr.global_transform * Vector3(0.0, 5.45, 3.0))
	await _wait_phys(3)
	var before_n: int = world.plane_voxel.cells.size()
	tv.trigger_down()
	await _wait_phys(6)
	var rip := player._phys_body
	var rip_held := rip != null and is_instance_valid(rip) and world.plane_voxel.cells.size() < before_n
	for k in 44:
		await _wait_phys(2)
	var inv2 := pr.global_transform.affine_inverse()
	var rip_rel: Vector3 = inv2 * (rip.global_position if rip != null and is_instance_valid(rip) else Vector3.ZERO)
	var cam_rel2: Vector3 = inv2 * player.camera.global_position
	var rip_dist := (rip_rel - cam_rel2).length()
	var rip_world_v: Vector3 = (rip as RigidBody3D).linear_velocity if rip != null and is_instance_valid(rip) else Vector3.ZERO
	var rip_ok := rip_held and player._phys_body == rip and absf(rip_dist - player._phys_dist) < 1.5
	print("PLANEPHYS rip ok=%s cells=%d->%d held=%s dist=%.2f want=%.2f chunk_rel=%s cam_rel=%s chunk_vel=%s carrier=%s" % [str(rip_ok), before_n, world.plane_voxel.cells.size(), str(rip_held), rip_dist, player._phys_dist, str(rip_rel.snapped(Vector3(0.01, 0.01, 0.01))), str(cam_rel2.snapped(Vector3(0.01, 0.01, 0.01))), str(rip_world_v.snapped(Vector3(0.1, 0.1, 0.1))), str(player._phys_carrier_velocity().snapped(Vector3(0.1, 0.1, 0.1)))])
	# 3) Бросок вырванного обломка вперёд по салону: полная скорость самолёта + бросок относительно салона.
	_aim_at(player.global_position, pr.global_transform * Vector3(0.0, 4.6, -10.0))
	for k in 20:
		await _wait_phys(2)
	tv.trigger_up()
	await _wait_phys(1)
	var rip_loose: bool = rip != null and is_instance_valid(rip) and world.plane_body_is_loose(rip)
	var rip_after_v: Vector3 = (rip as RigidBody3D).linear_velocity if rip != null and is_instance_valid(rip) else Vector3.ZERO
	var carrier1: Vector3 = world._plane_world_velocity()
	var rip_rel_after: Vector3 = rip_after_v if rip_loose else rip_after_v - carrier1
	var rip_world_after: Vector3 = rip_after_v + (carrier1 if rip_loose else Vector3.ZERO)
	print("PLANEPHYS rip_release loose=%s rel_vel=%s world_vel=%s carrier=%s ok=%s" % [str(rip_loose), str(rip_rel_after.snapped(Vector3(0.1, 0.1, 0.1))), str(rip_world_after.snapped(Vector3(0.1, 0.1, 0.1))), str(carrier1.snapped(Vector3(0.1, 0.1, 0.1))), str(rip_loose and rip_world_after.z < -50.0)])
	# Даже если обломок упёрся в стену салона и не может лететь вперёд относительно кабины, он обязан
	# оставаться на борту и лететь со скоростью самолёта, а не отставать/тормозить в мировых координатах.
	if rip_loose:
		var inv_r0 := pr.global_transform.affine_inverse()
		var rip_l0: Vector3 = inv_r0 * (rip as RigidBody3D).global_position
		await _wait_phys(45)
		var inv_r1 := pr.global_transform.affine_inverse()
		var rip_l1: Vector3 = inv_r1 * (rip as RigidBody3D).global_position
		var rip_drift: Vector3 = rip_l1 - rip_l0
		var r_world_v: Vector3 = (rip as RigidBody3D).linear_velocity + world._plane_world_velocity()
		var rip_keep_ok: bool = world.plane_body_is_loose(rip) and r_world_v.z < -50.0 and rip_l1.x > -22.0 and rip_l1.x < 22.0 and rip_l1.y > -2.5 and rip_l1.y < 18.5 and rip_l1.z > -23.0 and rip_l1.z < 24.5
		print("PLANEPHYS rip_keep loose=%s drift=%s rel=%s world_vel=%s ok=%s" % [str(world.plane_body_is_loose(rip)), str(rip_drift.snapped(Vector3(0.01, 0.01, 0.01))), str(rip_l1.snapped(Vector3(0.01, 0.01, 0.01))), str(r_world_v.snapped(Vector3(0.1, 0.1, 0.1))), str(rip_keep_ok)])


## Физ-пушка и машина: захват CarVehicle лучом, подъём, заморозка (ПКМ), удержание на луче и отпускание.
func _autotest_carphys() -> void:
	_autotest_lock_input()
	profile.peak_online = 5000
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["physicsgun"]
	profile.owned_streamers = ["hero"]
	profile.selected_streamer = "hero"
	profile.selected_map = "house2"
	profile.ensure_loadout_valid()
	_load_world("house2")
	await get_tree().create_timer(0.8).timeout
	_start_round()
	stream._donation_timer = 9999.0
	stream._vote_timer = 9999.0
	stream._event_timer = 9999.0
	await get_tree().create_timer(0.6).timeout
	var car: CarVehicle = world.vehicle
	if car == null or not is_instance_valid(car):
		print("CARPHYS no_car")
		return
	var tv: ToolView = player.tool_view
	tv.set_tools(["physicsgun"], true)
	tv.select_slot(0)
	await get_tree().create_timer(0.6).timeout
	# Переставляем машину на открытое место (у дома над ней крона дерева — она честно мешает подъёму).
	car.speed = 0.0
	car.global_position = Vector3(24.0, world._terrain_surface_y(24.0, 24.0), 24.0)
	car.rotation = Vector3.ZERO
	await _wait_phys(8)
	var car0 := car.global_position
	# Встаём в 4.3 м сбоку от машины и целимся в кузов.
	player.global_position = car0 + Vector3(-4.3, 0.15, 0.3)
	player.velocity = Vector3.ZERO
	await _wait_phys(12)
	_aim_at(player.global_position, car.global_position + Vector3(0.0, 0.85, 0.0))
	await _wait_phys(4)
	_aim_at(player.global_position, car.global_position + Vector3(0.0, 0.85, 0.0))
	await _wait_phys(2)
	var ray := player._raycast(14.0)
	print("CARPHYS aim collider=%s is_car=%s player=%s car=%s" % [str(ray.get("collider", null)), str(ray.get("collider") == car), str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01))), str(car.global_position.snapped(Vector3(0.01, 0.01, 0.01)))])
	tv.trigger_down()
	await _wait_phys(14)
	var grabbed := player._phys_car == car and car.phys_held
	var blocked_enter := not car.can_enter(player)
	print("CARPHYS grab grabbed=%s held=%s cannot_enter=%s dist=%.2f y=%.2f frozen=%s" % [str(grabbed), str(car.phys_held), str(blocked_enter), car.global_position.distance_to(player.global_position), car.global_position.y, str(car.phys_frozen)])
	# Поднимаем машину: наводим луч выше — она должна оторваться от земли и висеть на луче.
	var y_before := car.global_position.y
	_aim_at(player.global_position, car.global_position + Vector3(0.0, 4.2, 0.0))
	for k in 60:
		await _wait_phys(2)
	var y_lift := car.global_position.y - y_before
	var cam_fwd := -player.camera.global_transform.basis.z.normalized()
	var expected: Vector3 = player.camera.global_position + cam_fwd * player._phys_dist
	var follow_err := (car.global_position - expected).length()
	print("CARPHYS lift lift=%.2f follow_err=%.2f held=%s y=%.2f dist=%.2f" % [y_lift, follow_err, str(player._phys_car == car), car.global_position.y, car.global_position.distance_to(player.global_position)])
	# Заморозка ПКМ: машина замирает на весу, повторное нажатие возвращает управление лучом.
	player._toggle_phys_freeze()
	var p0 := car.global_position
	await _wait_phys(30)
	var frozen_drift := p0.distance_to(car.global_position)
	var frozen_ok := car.phys_frozen and frozen_drift < 0.15
	player._toggle_phys_freeze()
	var unfrozen := not car.phys_frozen
	print("CARPHYS freeze frozen=%s drift=%.3f unfrozen=%s" % [str(frozen_ok), frozen_drift, str(unfrozen)])
	# Отпускаем: машина падает обратно на землю и снова доступна для посадки.
	tv.trigger_up()
	await _wait_phys(6)
	var released := player._phys_car == null and not car.phys_held
	for k in 70:
		await _wait_phys(2)
	var landed_dy := absf(car.global_position.y - car0.y)
	var can_enter_again := car.can_enter(player)
	var ok := grabbed and blocked_enter and y_lift > 1.0 and follow_err < 2.0 and frozen_ok and unfrozen and released and landed_dy < 0.6 and can_enter_again
	print("CARPHYS release released=%s landed_dy=%.2f can_enter=%s speed=%.2f tilt=(%.2f,%.2f) ok=%s" % [str(released), landed_dy, str(can_enter_again), car.speed, car.rotation.x, car.rotation.z, str(ok)])


## Проверка физ-пушки в реальном геймплее: захват ящика лучом, перенос за прицелом, отпускание.
func _autotest_physgun() -> void:
	profile = ProfileData.test_profile()
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["physicsgun", "portal", "crowbar", "ak"]
	profile.briefing_seen = true
	profile.money = 1000
	_hub_mode = "story"
	_show_menu("story")
	_start_round("contract")
	await get_tree().create_timer(0.9).timeout
	var tv: ToolView = player.tool_view
	var idx := tv.tools.find("physicsgun")
	tv.select_slot(idx)
	await get_tree().create_timer(0.8).timeout
	var fwd0 := -player.camera.global_transform.basis.z
	fwd0.y = 0.0
	fwd0 = fwd0.normalized()
	var base: Vector3 = player.global_position
	var tx := base.x + fwd0.x * 3.0
	var tz := base.z + fwd0.z * 3.0
	var crate := world.spawn_sandbox_prop("crate", tx, base.y, tz, 0.0)
	await _wait_phys(8)
	var cpos0 := crate.global_position
	_aim_at(base, cpos0)
	await _wait_phys(4)
	var ray := player._raycast(14.0)
	print("PHYSGUN aim tool=%s state=%s crate=%s ray_hit=%s collider=%s" % [tv.current_tool, tv.get_state(), str(cpos0.snapped(Vector3(0.01, 0.01, 0.01))), str(not ray.is_empty()), str(ray.get("collider", null))])
	tv.trigger_down()
	await get_tree().create_timer(0.25).timeout
	print("PHYSGUN down state=%s held=%s dist=%.2f crate=%s grav=%.2f freeze=%s" % [tv.get_state(), str(player._phys_body == crate), player._phys_dist, str(crate.global_position.snapped(Vector3(0.01, 0.01, 0.01))), crate.gravity_scale, str(crate.freeze)])
	player.pitch += 0.35
	player.yaw += 0.3
	player.rotation.y = player.yaw
	await get_tree().create_timer(0.7).timeout
	var cpos1 := crate.global_position
	print("PHYSGUN move moved=%.2f crate=%s held=%s" % [cpos1.distance_to(cpos0), str(cpos1.snapped(Vector3(0.01, 0.01, 0.01))), str(player._phys_body == crate)])
	tv.trigger_up()
	await _wait_phys(10)
	print("PHYSGUN up held=%s grav=%.2f state=%s" % [str(player._phys_body != null), crate.gravity_scale, tv.get_state()])
	# Физ-пушка: вырывание области стены в динамический обломок (ЛКМ), заморозка (ПКМ) и бросок (отпустить).
	var vw: VoxelWorld = world.voxel
	var before_n := vw.cells.size() if vw != null else 0
	var best_c := Vector3i.ZERO
	var best_d := 1.0e20
	var ppos := player.global_position
	if vw != null:
		for ck in vw.cells.keys():
			var c2: Vector3i = ck
			var d2 := vw.to_global(vw.cell_center_local(c2)).distance_squared_to(ppos)
			if d2 < best_d:
				best_d = d2
				best_c = c2
	var wall_pt: Vector3 = vw.to_global(vw.cell_center_local(best_c)) if vw != null else Vector3.ZERO
	tv.trigger_down()
	player._phys_grab_cd = 0.6
	await _wait_phys(1)
	player._rip_phys_wall(vw, {"position": wall_pt})
	await _wait_phys(5)
	var rip_body := player._phys_body
	var rip_cells := 0
	if rip_body != null and rip_body.has_meta("cluster_cells"):
		rip_cells = (rip_body.get_meta("cluster_cells") as Dictionary).size()
	print("PHYSGUN rip ok=%s cells=%d->%d cluster=%d held=%s grav=%.2f dist=%.2f" % [str(rip_body != null and rip_cells > 0 and vw.cells.size() < before_n), before_n, vw.cells.size() if vw != null else 0, rip_cells, str(player._phys_body != null), rip_body.gravity_scale if rip_body != null else -1.0, player._phys_dist])
	var frozen_ok := false
	if player._phys_body != null:
		player._toggle_phys_freeze()
		frozen_ok = player._phys_body.freeze
		await _wait_phys(3)
		tv.trigger_up()
		await _wait_phys(6)
	var rel_ok := false
	var rel_vel := 0.0
	if is_instance_valid(rip_body):
		rel_vel = (rip_body as RigidBody3D).linear_velocity.length()
		rel_ok = not (rip_body as RigidBody3D).freeze and (rip_body as RigidBody3D).gravity_scale > 0.5 and rel_vel > 1.0
	print("PHYSGUN rip_freeze frozen=%s released_ok=%s vel=%.2f held_after=%s" % [str(frozen_ok), str(rel_ok), rel_vel, str(player._phys_body != null)])
	# Портальная пушка: ставим синий и оранжевый порталы вперёд-вниз/вверх и смотрим, включаются ли виды.
	tv.select_slot(tv.tools.find("portal"))
	await get_tree().create_timer(0.8).timeout
	_aim_at(base, base + Vector3(0.0, 0.6, -6.0))
	await _wait_phys(3)
	tv.trigger_down()
	await get_tree().create_timer(0.5).timeout
	player._on_portal_shot(1)
	await get_tree().create_timer(0.2).timeout
	var p0 := player._portal_nodes[0] as PortalVox
	var p1 := player._portal_nodes[1] as PortalVox
	print("PORTALS ok=%s p0=%s p1=%s view0=%s view1=%s" % [str(player._portal_ok), str(p0 != null), str(p1 != null), str(p0 != null and p0._view_active), str(p1 != null and p1._view_active)])


## Визуальный осмотр новых экранов (запускать без --headless): скриншоты вкладок настроек,
## вкладок «ДОСТИЖЕНИЯ» и «РАДИО», сюжетного оверлея и экрана итогов.
func _autotest_ui_news(out_dir: String) -> void:
	profile = ProfileData.test_profile()
	profile.briefing_seen = true
	profile.peak_online = 5000
	profile.money = 12345
	profile.settings["language"] = Loc.current()
	profile.contract_results = {"house2": {"stars": 3, "clears": 2, "best_payout": 800}}
	profile.achievements = {"first_stream": "2026-12-29", "star_house2": "2026-12-29"}
	profile.seen_scenes = ["radio_first"]
	selected_map = profile.selected_map
	_hub_mode = "story"
	state = State.MENU
	_show_menu("story")
	for i in 12:
		await get_tree().process_frame
	await _capture(out_dir + "/news_hub_story.png")
	_show_menu("sandbox")
	for i in 8:
		await get_tree().process_frame
	await _capture(out_dir + "/news_hub_sandbox.png")
	# Мастерская Строителя в песочнице: мир/погода, спавн предметов, папка моментов.
	_start_sandbox_from_hub()
	for i in 10:
		await get_tree().process_frame
	sandbox_ui.open_menu()
	for i in 8:
		await get_tree().process_frame
	await _capture(out_dir + "/news_sandbox_workshop.png")
	sandbox_ui.close_menu(false)
	_return_to_menu()
	for i in 4:
		await get_tree().process_frame
	_show_menu("story")
	for i in 8:
		await get_tree().process_frame
	_open_settings(false)
	for i in 4:
		await get_tree().process_frame
	await _capture(out_dir + "/news_settings_graphics.png")
	for tab in ["audio", "controls", "interface", "language"]:
		_settings_set_tab(tab)
		for i in 3:
			await get_tree().process_frame
		await _capture(out_dir + "/news_settings_" + tab + ".png")
	_close_settings()
	_open_leaderboard()
	_leaderboard_set_tab("achievements")
	for i in 3:
		await get_tree().process_frame
	await _capture(out_dir + "/news_leaderboard_achievements.png")
	_leaderboard_set_tab("radio")
	for i in 3:
		await get_tree().process_frame
	await _capture(out_dir + "/news_leaderboard_radio.png")
	_close_leaderboard()
	_show_story("radio_office")
	for i in 4:
		await get_tree().process_frame
	await _capture(out_dir + "/news_story_slide1.png")
	_story_overlay.next()
	for i in 3:
		await get_tree().process_frame
	await _capture(out_dir + "/news_story_slide2.png")
	_story_overlay.close()
	# Экран итогов с особым условием и достижением.
	profile.selected_map = "warehouse"
	_load_world("warehouse")
	_start_round("contract")
	for i in 6:
		await get_tree().process_frame
	_special_value = 3.0
	profile.contract_results["warehouse"] = {"stars": 3, "clears": 1, "best_payout": 2500}
	_contract_run.cfg["goal_progress"] = 0.0
	_contract_run.cfg["goal_viewers"] = 0
	_contract_run.cfg["goal_tasks"] = 0
	_show_end_screen(false)
	for i in 5:
		await get_tree().process_frame
	await _capture(out_dir + "/news_end_special.png")
	print("UI_NEWS done")


## Автотест пунктов 1 и 3: сохранение/бэкап, сцены, особые условия, достижения,
## переназначение клавиш, вкладки настроек, доступность, язык и вкладки рекордов.
func _autotest_features() -> void:
	var fails := 0
	# --- Профиль: атомарное сохранение с .bak и восстановление из резервной копии.
	var tpath := "user://feature_test_profile.json"
	for fp in [tpath, tpath + ".bak", tpath + ".tmp"]:
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(fp)
	var p1 := ProfileData.fresh_story()
	p1.money = 4321
	p1.settings["language"] = "en"
	p1.settings["camera_shake"] = false
	p1.settings["colorblind"] = 2
	p1.settings["bindings"] = {"ad": {"t": "key", "k": KEY_T}}
	p1.seen_scenes = ["radio_first"]
	p1.achievements = {"first_stream": "2026-12-29"}
	var ok_save := p1.save_to_disk(tpath)
	p1.money = 5555
	p1.save_to_disk(tpath)
	var bak_exists := FileAccess.file_exists(tpath + ".bak")
	var p2 := ProfileData.new()
	var ok_load := p2.load_from_disk(tpath)
	var roundtrip := p2.money == 5555 and str(p2.settings.get("language", "")) == "en" and bool(p2.settings.get("camera_shake", true)) == false and int(p2.settings.get("colorblind", 0)) == 2 and p2.has_scene("radio_first") and (p2.achievements as Dictionary).has("first_stream") and InputSetup.label_for("ad", p2.get_bindings()) == "T"
	if not (ok_save and bak_exists and ok_load and roundtrip):
		fails += 1
	# Портим основной файл — загрузка должна подняться из .bak и восстановить основной.
	var bf := FileAccess.open(tpath, FileAccess.WRITE)
	bf.store_string("{ broken json")
	bf.close()
	var p3 := ProfileData.new()
	var ok_recover := p3.load_from_disk(tpath)
	var main_restored := false
	var rf := FileAccess.open(tpath, FileAccess.READ)
	if rf != null:
		main_restored = typeof(JSON.parse_string(rf.get_as_text())) == TYPE_DICTIONARY
		rf.close()
	if not (ok_recover and p3.money == 4321 and main_restored):
		fails += 1
	print("FEATURES profile save=%s load=%s bak=%s roundtrip=%s recover=%s restored=%s" % [str(ok_save), str(ok_load), str(bak_exists), str(roundtrip), str(ok_recover), str(main_restored)])
	for fp2 in [tpath + ".bak", tpath + ".tmp"]:
		if FileAccess.file_exists(fp2):
			DirAccess.remove_absolute(fp2)
	# --- Переназначение клавиш и разрешение конфликтов.
	profile = ProfileData.test_profile()
	profile.briefing_seen = true
	_autotest_restore_sandbox()
	var ev_t := InputEventKey.new()
	ev_t.keycode = KEY_T
	ev_t.physical_keycode = KEY_T
	ev_t.pressed = true
	_try_bind_event("ad", ev_t)
	var rebound_ok := InputSetup.label_for("ad", profile.get_bindings()) == "T" and InputMap.action_get_events("ad").size() > 0
	var ev_space := InputEventKey.new()
	ev_space.keycode = KEY_SPACE
	ev_space.pressed = true
	var conflict_id := InputSetup.find_conflict(profile.get_bindings(), "ad", InputSetup.binding_from_event(ev_space))
	_try_bind_event("ad", ev_space)
	var swap_ok := conflict_id == "jump" and InputSetup.label_for("ad", profile.get_bindings()) == "ПРОБЕЛ" and InputSetup.label_for("jump", profile.get_bindings()) == "T"
	_reset_bindings()
	var reset_ok := InputSetup.label_for("ad", profile.get_bindings()) == "R" and InputSetup.label_for("jump", profile.get_bindings()) == "ПРОБЕЛ"
	if not (rebound_ok and swap_ok and reset_ok):
		fails += 1
	print("FEATURES bindings rebound=%s swap=%s reset=%s conflict=%s" % [str(rebound_ok), str(swap_ok), str(reset_ok), conflict_id])
	# --- Особые условия заказов.
	var sp_barrels := ProfileData.contract_special("warehouse")
	var sp_nofire := ProfileData.contract_special("office")
	var sp_collapses := ProfileData.contract_special("factory")
	var sp_decomp := ProfileData.contract_special("boeing")
	var sp_house2 := ProfileData.contract_special("house2")
	var specials_ok := str(sp_barrels.get("type", "")) == "barrels" and str(sp_nofire.get("type", "")) == "nofire" and str(sp_collapses.get("type", "")) == "collapses" and str(sp_decomp.get("type", "")) == "decomp" and sp_house2.is_empty() and str(ProfileData.contract_cfg("warehouse").get("quote", "")) != ""
	var sp_eval_ok := ContractRun.special_satisfied(sp_barrels, 3.0) and not ContractRun.special_satisfied(sp_barrels, 2.0) and ContractRun.special_satisfied(sp_nofire, 0.0) and not ContractRun.special_satisfied(sp_nofire, 1.0) and not ContractRun.special_satisfied(sp_house2, 5.0)
	if not (specials_ok and sp_eval_ok):
		fails += 1
	print("FEATURES specials data=%s eval=%s" % [str(specials_ok), str(sp_eval_ok)])
	# --- Достижения.
	var pa := ProfileData.fresh_story()
	pa.record_contract_result("house2", 3, 350)
	var u1 := Achievements.check(pa)
	for oid in ProfileData.ORDER_IDS:
		pa.record_contract_result(str(oid), 3, 100)
	var u2 := Achievements.check(pa)
	pa.record_peak(10000)
	var u3 := Achievements.check(pa)
	var ach_ok := u1.has("first_stream") and u1.has("star_house2") and u2.has("all_orders") and u2.has("stars_24") and u3.has("peak_10000") and Achievements.check(pa).is_empty() and Achievements.unlocked_count(pa) == Achievements.LIST.size()
	if not ach_ok:
		fails += 1
	print("FEATURES achievements u1=%s u2=%s u3=%s total=%d/%d" % [str(u1), str(u2), str(u3), Achievements.unlocked_count(pa), Achievements.LIST.size()])
	# --- Сюжетные сцены: оверлей, листание, отметка о просмотре, сцена перед башней.
	profile = ProfileData.test_profile()
	profile.briefing_seen = true
	profile.selected_map = "tower"
	profile.peak_online = 5000
	profile.money = 100
	_hub_mode = "story"
	state = State.MENU
	_autotest_restore_sandbox()
	var scene_cb_called := 0
	_show_story("radio_first", Callable(self, "_autotest_scene_cb"))
	_autotest_scene_cb_count = 0
	var scene_visible := _story_overlay != null and _story_overlay.visible and _story_overlay._slides.size() == 4
	for i in 4:
		_story_overlay.next()
	var scene_closed := _story_overlay != null and not _story_overlay.visible
	scene_cb_called = _autotest_scene_cb_count
	var seen_marked := profile.has_scene("radio_first")
	# Перед башней: _request_start_round сначала показывает radio_tower, затем (после закрытия) запускает раунд.
	_hub_mode = "story"
	state = State.MENU
	_request_start_round()
	var tower_scene := _story_overlay.visible and _story_overlay.scene_id == "radio_tower"
	for i in 4:
		_story_overlay.next()
	await get_tree().process_frame
	var tower_started := state == State.PLAYING and profile.has_scene("radio_tower")
	if state == State.PLAYING:
		_return_to_menu()
	await get_tree().process_frame
	var scenes_ok := scene_visible and scene_closed and scene_cb_called == 1 and seen_marked and tower_scene and tower_started
	if not scenes_ok:
		fails += 1
	print("FEATURES scenes visible=%s closed=%s cb=%d seen=%s tower_scene=%s tower_started=%s state=%d" % [str(scene_visible), str(scene_closed), scene_cb_called, str(seen_marked), str(tower_scene), str(tower_started), state])
	# --- Финализация с особым условием и отложенной сценой.
	profile = ProfileData.test_profile()
	profile.briefing_seen = true
	profile.contract_results = {}
	profile.achievements = {}
	profile.seen_scenes = []
	profile.money = 1000
	_hub_mode = "story"
	state = State.MENU
	_sandbox_mode = false
	_daily_mode = false
	# Мир «house2» нужен, чтобы проверить отложенную радиосцену после первого успеха.
	if world == null or world.map_id != "house2":
		_load_world("house2")
	_round_active = true
	_stream_finalized = false
	_special_value = 3.0
	var test_cfg := {"title": "ТЕСТ", "goal_progress": 0.0, "goal_viewers": 0, "goal_tasks": 0, "par_time": 9999.0, "payout": 1000, "star_step": 0.35, "clip_bonus": 0, "special": sp_barrels}
	_contract_run = ContractRun.new()
	_contract_run.start(world.map_id, test_cfg)
	stream.start(world.map_id, "TEST", 10.0, "hero", 1.0, ["hammer", "drill"], [])
	var res: Dictionary = _finalize_stream("ended")
	var sp_bonus := int(res.get("special_bonus", 0))
	var sp_done := bool(res.get("special_done", false))
	var expected_bonus := int(round(float(res.get("base_payout", 0)) * 0.15))
	var money_ok := int(res.get("money_after", 0)) >= 1000 + expected_bonus
	var pend_ok := true
	if world.map_id == "house2":
		pend_ok = str(res.get("pending_scene", "")) == "radio_first"
	var new_ach: Array = res.get("new_achievements", [])
	var finalize_ok := sp_done and sp_bonus == expected_bonus and expected_bonus > 0 and money_ok and pend_ok and new_ach.has("first_stream") and not (new_ach as Array).is_empty()
	if world.map_id == "house2":
		finalize_ok = finalize_ok and profile.has_scene("radio_first") == false
	if not finalize_ok:
		fails += 1
	print("FEATURES finalize special_done=%s bonus=%d/%d money=%s pending=%s new_ach=%s" % [str(sp_done), sp_bonus, expected_bonus, str(money_ok), str(res.get("pending_scene", "")), str(new_ach)])
	# Особое условие nofire: пожар (1) обнуляет бонус.
	_stream_finalized = false
	_round_active = true
	_special_value = 1.0
	_contract_run = ContractRun.new()
	_contract_run.start(world.map_id, {"title": "ТЕСТ2", "goal_progress": 0.0, "goal_viewers": 0, "goal_tasks": 0, "par_time": 9999.0, "payout": 1000, "star_step": 0.35, "clip_bonus": 0, "special": sp_nofire})
	_stream_finalized = false
	_round_active = true
	stream.stop()
	stream.start(world.map_id, "TEST2", 10.0, "hero", 1.0, ["hammer", "drill"], [])
	var res2: Dictionary = _finalize_stream("ended")
	var nofire_fail_ok := not bool(res2.get("special_done", true)) and int(res2.get("special_bonus", -1)) == 0
	if not nofire_fail_ok:
		fails += 1
	print("FEATURES nofire fire=1 done=%s bonus=%d" % [str(res2.get("special_done", false)), int(res2.get("special_bonus", 0))])
	stream.stop()
	_round_active = false
	# --- Настройки: вкладки, окно/звук/доступность, язык, вкладки рекордов.
	profile = ProfileData.test_profile()
	profile.briefing_seen = true
	state = State.MENU
	_hub_mode = "story"
	_show_menu("story")
	_open_settings(false)
	var tabs_ok := _settings_tab_panels.size() == 5 and _settings_tab_buttons.size() == 5 and _bind_buttons.size() == InputSetup.ACTIONS.size()
	for tab in ["graphics", "audio", "controls", "interface", "language"]:
		_settings_set_tab(tab)
	_refresh_settings_ui()
	# Применяем расширенные настройки в headless: значения должны дойти до игрока и фильтра.
	profile.settings["master"] = 0.5
	profile.settings["music"] = 0.3
	profile.settings["sfx"] = 0.4
	profile.settings["camera_shake"] = false
	profile.settings["head_bob"] = false
	profile.settings["crosshair_style"] = 2
	profile.settings["crosshair_color"] = 3
	profile.settings["crosshair_size"] = 1.3
	profile.settings["gamepad_sensitivity"] = 1.7
	profile.settings["window_mode"] = 1
	profile.settings["resolution"] = "1600x900"
	profile.settings["vsync"] = false
	_apply_settings()
	_refresh_settings_ui()
	var psettings_ok := is_equal_approx(player.gamepad_sens, 1.7) and player.shake_enabled == false and player.head_bob_enabled == false and hud._crosshair.cross_style == 2 and hud._crosshair.cross_color == 3 and is_equal_approx(Sfx.get_music_gain(), 0.3) and is_equal_approx(Sfx.get_sfx_gain(), 0.4) and is_equal_approx(float(AudioServer.get_bus_volume_db(0)), linear_to_db(0.5)) and _res_option != null and _cb_buttons.size() == 4 and _window_mode_buttons.size() == 3
	for sld in ["master", "music", "sfx", "gamepad_sensitivity", "ui_scale", "crosshair_size"]:
		if not _settings_sliders.has(sld):
			psettings_ok = false
	_set_colorblind(2)
	var cb_ok := _cb_rect != null and _cb_rect.visible and int(_cb_mat.get_shader_parameter("mode")) == 2
	_set_colorblind(0)
	var cb_off_ok := _cb_rect != null and not _cb_rect.visible
	if not (tabs_ok and psettings_ok and cb_ok and cb_off_ok):
		fails += 1
	print("FEATURES settings tabs=%s applied=%s colorblind=%s off=%s" % [str(tabs_ok), str(psettings_ok), str(cb_ok), str(cb_off_ok)])
	# Язык: переключение на EN переводит статические подписи и сюжетные сцены.
	_set_language("en")
	var en_ok := Loc.t("НАСТРОЙКИ") == "SETTINGS" and Loc.t("СЮЖЕТ") == "STORY" and Loc.t("РЕКОРДЫ") == "RECORDS" and LocEn.D.size() > 50
	if not en_ok:
		fails += 1
	print("FEATURES language en=%s settings='%s' dict=%d" % [str(en_ok), Loc.t("НАСТРОЙКИ"), LocEn.D.size()])
	_set_language("ru")
	var ru_ok := Loc.t("НАСТРОЙКИ") == "НАСТРОЙКИ"
	if not ru_ok:
		fails += 1
	_close_settings()
	# Сброс прогресса сохраняет настройки.
	profile.settings["master"] = 0.25
	profile.settings["language"] = "ru"
	_confirm_reset_progress()
	await get_tree().process_frame
	var reset_keeps_ok := is_equal_approx(float(profile.settings.get("master", 1.0)), 0.25) and profile.money == ProfileData.START_MONEY
	if not reset_keeps_ok:
		fails += 1
	print("FEATURES reset_keeps_settings=%s money=%d" % [str(reset_keeps_ok), profile.money])
	# Вкладки «РЕКОРДЫ / ДОСТИЖЕНИЯ / РАДИО».
	profile = ProfileData.test_profile()
	profile.contract_results = {"house2": {"stars": 3, "clears": 1, "best_payout": 500}}
	profile.achievements = {"first_stream": "2026-12-29"}
	profile.seen_scenes = ["radio_first"]
	_show_menu("story")
	_open_leaderboard()
	_leaderboard_set_tab("achievements")
	var ach_rows := _leaderboard_list.get_child_count()
	_leaderboard_set_tab("radio")
	var radio_rows := _leaderboard_list.get_child_count()
	_leaderboard_set_tab("records")
	var rec_rows := _leaderboard_list.get_child_count()
	_close_leaderboard()
	var lb_ok := ach_rows == Achievements.LIST.size() and radio_rows >= StoryData.SCENES.size() and rec_rows >= 9
	if not lb_ok:
		fails += 1
	print("FEATURES leaderboard records=%d achievements=%d radio=%d" % [rec_rows, ach_rows, radio_rows])
	# --- Песочница: время суток, дождь, туман, спавн предметов.
	var env_ok := false
	var spawn_ok := false
	if world != null and is_instance_valid(world) and world.map_id != "tutorial":
		world.set_sandbox_time(12.0)
		var day_energy: float = world._sun.light_energy
		var day_ok: bool = world._sandbox_env_custom and day_energy > 1.3
		world.set_sandbox_rain(false)
		var rain_off_ok: bool = not world.get_sandbox_rain()
		world.set_sandbox_rain(true)
		world.set_sandbox_fog(2.0)
		var fog_ok: bool = world._sandbox_weather_custom
		world.reset_sandbox_env()
		var reset_env_ok: bool = not world._sandbox_env_custom and not world._sandbox_weather_custom
		env_ok = day_ok and rain_off_ok and fog_ok and reset_env_ok
		var sp: Vector3 = world.spawn_point
		var prop: DestructibleProp = world.spawn_sandbox_prop("crate", sp.x + 1.5, 0.05, sp.z - 1.0, 0.0)
		spawn_ok = prop != null and is_instance_valid(prop) and prop.kind == "crate" and prop.get_parent() == world
		if prop != null:
			prop.queue_free()
		world.reset_sandbox_env()
	var sbui_ok := sandbox_ui != null and sandbox_ui._day_slider != null and sandbox_ui._fog_slider != null and sandbox_ui._rain_button != null and sandbox_ui._folder_button != null and sandbox_ui._settings_panel != null
	if not (env_ok and spawn_ok and sbui_ok):
		fails += 1
	print("FEATURES sandbox env=%s spawn=%s ui=%s" % [str(env_ok), str(spawn_ok), str(sbui_ok)])
	# --- Новые инструменты: 18 в каталоге, модели, таблицы урона, физ-пушка, порталы, броски, глушилка.
	var new_ids := ["physicsgun", "portal", "crowbar", "ak", "grenade", "molotov", "jammer"]
	var tools_data_ok := ProfileData.all_tool_ids().size() == ToolView.TOOL_IDS.size() and ToolView.TOOL_IDS.size() == 18
	var models_ok := true
	for tid in new_ids:
		if ProfileData.tool_cfg(tid).is_empty() or str(ProfileData.tool_cfg(tid).get("name", "")) == "":
			tools_data_ok = false
		if player == null or player.tool_view == null or not player.tool_view._roots.has(tid):
			models_ok = false
		if not InputSetup.action_cfg("slot_%d" % (ProfileData.all_tool_ids().find(tid) + 1)).get("id", "") == "slot_%d" % (ProfileData.all_tool_ids().find(tid) + 1):
			tools_data_ok = false
	var tables_ok := VoxelWorld.TOOL_ENERGY.has("crowbar") and VoxelWorld.BORE_ENERGY.has("ak") and VoxelWorld.TOOL_POWER.has("crowbar") and VoxelWorld.TOOL_POWER.has("ak")
	# Физ-пушка: захват отключает гравитацию, ПКМ замораживает, отпускание возвращает гравитацию.
	var phys_ok := false
	if player != null and world != null and is_instance_valid(player) and is_instance_valid(world):
		var sp2: Vector3 = world.spawn_point
		var crate: DestructibleProp = world.spawn_sandbox_prop("crate", sp2.x + 1.2, 0.05, sp2.z - 1.2, 0.0)
		if crate != null:
			player._grab_phys_body(crate, {"position": crate.global_position})
			var grab_ok: bool = player._phys_body == crate and is_zero_approx(crate.gravity_scale)
			player._toggle_phys_freeze()
			var freeze_ok: bool = crate.freeze and player._phys_frozen
			player._release_phys_body(false)
			var release_ok: bool = player._phys_body == null and is_equal_approx(crate.gravity_scale, 1.0)
			phys_ok = grab_ok and freeze_ok and release_ok
			crate.queue_free()
	# Портальная пушка: базис портала ортонормирован, узлы создаются и чистятся.
	var portal_ok := false
	if player != null and is_instance_valid(player):
		var pb: Basis = player._portal_basis(Vector3(1, 0, 0))
		var n0: Node3D = player._ensure_portal_node(0)
		var n1: Node3D = player._ensure_portal_node(1)
		portal_ok = is_equal_approx(pb.z.dot(Vector3(1, 0, 0)), 1.0) and n0 != null and n1 != null
		player._clear_portals()
		portal_ok = portal_ok and player._portal_nodes[0] == null and not player._portal_ok[0]
	# Броски: граната взрывается по таймеру, коктейль Молотова разбивается и очищается.
	var throw_ok := false
	if world != null and is_instance_valid(world):
		world.throw_grenade(Vector3(40.0, 6.0, 40.0), Vector3.ZERO, 0.05)
		world._update_thrown(0.12)
		var after_grenade: bool = world._thrown.is_empty()
		world.throw_molotov(Vector3(40.0, 6.0, 40.0), Vector3.ZERO)
		if not world._thrown.is_empty():
			world._thrown[world._thrown.size() - 1]["age"] = 4.5
		world._update_thrown(0.12)
		throw_ok = after_grenade and world._thrown.is_empty()
	# Глушилка: кулдаун, тишина в чате 10 с, сброс задания доната с сохранением денег.
	var jammer_ok := false
	if player != null and stream != null and is_instance_valid(player):
		player._jammer_cd = 0.0
		player.set_controls(true)
		player._on_jammer_use()
		player.set_controls(false)
		var cd1: float = player.jammer_cooldown_left()
		stream.stop()
		stream.start("house2", "TEST", 300.0, "hero", 1.0, ["hammer", "drill", "jammer"], [])
		stream._donation_timer = 999.0
		stream._vote_timer = 999.0
		stream._event_timer = 999.0
		stream._spawn_donation()
		var had_donation: bool = not stream.active_donation.is_empty()
		var money_before: int = stream.money
		var chat_before: int = stream.chat_messages.size()
		var reset_done: bool = stream.apply_jammer()
		var money_kept: bool = stream.money == money_before and money_before > 0
		stream.add_chat_line("tester", "jammer test", Color.WHITE)
		var chat_blocked: bool = stream.chat_messages.size() == chat_before
		stream._process(10.5)
		stream.add_chat_line("tester", "back online", Color.WHITE)
		var chat_resumed: bool = stream.chat_messages.size() > chat_before
		stream.stop()
		jammer_ok = cd1 > 100.0 and had_donation and reset_done and money_kept and chat_blocked and chat_resumed and stream.active_donation.is_empty()
		player._jammer_cd = 0.0
	if not (tools_data_ok and models_ok and tables_ok and phys_ok and portal_ok and throw_ok and jammer_ok):
		fails += 1
	print("FEATURES tools data=%s models=%s tables=%s physgun=%s portal=%s throws=%s jammer=%s" % [str(tools_data_ok), str(models_ok), str(tables_ok), str(phys_ok), str(portal_ok), str(throw_ok), str(jammer_ok)])
	# --- Диагностика: журнал, отчёт о системе, автоподбор пресета.
	var lock_ok := FileAccess.file_exists(Diagnostics.LOCK_PATH)
	Diagnostics.log_event("FEATURES diagnostics self-test")
	var report_path := Diagnostics.write_report({"test": true})
	var report_ok := report_path != "" and FileAccess.file_exists(report_path) and FileAccess.get_file_as_string(report_path).contains("STREAM BREAKER")
	if report_ok:
		DirAccess.remove_absolute(report_path)
	var auto_lvl := _pick_auto_graphics()
	var diag_ok := lock_ok and report_ok and auto_lvl >= 0 and auto_lvl <= 3 and Diagnostics.APP_VERSION != "" and _report_button != null
	if not diag_ok:
		fails += 1
	print("FEATURES diagnostics lock=%s report=%s auto_gfx=%d version=%s" % [str(lock_ok), str(report_ok), auto_lvl, Diagnostics.APP_VERSION])
	print("FEATURES RESULT fails=%d" % fails)


var _autotest_scene_cb_count := 0


func _autotest_scene_cb() -> void:
	_autotest_scene_cb_count += 1


func _autotest_restore_sandbox() -> void:
	_sandbox_mode = false
	_daily_mode = false
	_round_active = false


## Главный экран: две кнопки, живая витрина с ботом, смена локации через 10 с, хаб песочницы.
func _autotest_landing(out_dir: String) -> void:
	profile.prologue_seen = true
	profile.tutorial_done = true
	_show_landing()
	await get_tree().create_timer(2.2).timeout
	print("LANDING mode=%s map=%s active=%s tool=%s actions=%d progress=%d start_visible=%s menu_visible=%s" % [_hub_mode, _landing_map, str(_menu_demo != null and _menu_demo.active), _menu_demo.tool_label() if _menu_demo != null else "none", _menu_demo.actions_done if _menu_demo != null else -1, _menu_demo.progress_pct() if _menu_demo != null else -1, str(start_root.visible), str(menu_root.visible)])
	await _capture(out_dir + "/landing_1.png")
	await get_tree().create_timer(2.6).timeout
	await _capture(out_dir + "/landing_2.png")
	print("LANDING later tool=%s actions=%d progress=%d destroyed=%d" % [_menu_demo.tool_label() if _menu_demo != null else "none", _menu_demo.actions_done if _menu_demo != null else -1, _menu_demo.progress_pct() if _menu_demo != null else -1, world.voxel.destroyed_cells_total])
	# Принудительно подходим к смене локации.
	_landing_timer = DEMO_INTERVAL - 0.05
	var old_map := _landing_map
	await get_tree().create_timer(2.2).timeout
	await get_tree().create_timer(1.2).timeout
	print("LANDING rotate old=%s new=%s changed=%s active=%s destroyed=%d cam=%s base=%s look=%s hoff=%.1f fov=%.1f current=%s menu_current=%s" % [old_map, _landing_map, str(old_map != _landing_map), str(_menu_demo != null and _menu_demo.active), world.voxel.destroyed_cells_total, str(menu_cam.global_position.snapped(Vector3(0.1, 0.1, 0.1))), str(_menu_demo.cam_base) if _menu_demo != null else "none", str(_hub_look.snapped(Vector3(0.1, 0.1, 0.1))), menu_cam.h_offset, menu_cam.fov, str(menu_cam.current), str(player.camera.current)])
	await _capture(out_dir + "/landing_3.png")
	# Песочница: хаб без магазина, денег и онлайна; все карты открыты.
	_on_sandbox_pressed()
	await get_tree().create_timer(0.8).timeout
	var unlocked_all := true
	for id in ProfileData.ORDER_IDS:
		var card: MapCard = _menu_cards[str(id)]
		if card.locked:
			unlocked_all = false
	print("SANDBOX_HUB mode=%s visible=%s stats_visible=%s shop_visible=%s stream_btn='%s' orders='%s' all_cards_unlocked=%s title='%s' profile_map=%s" % [_hub_mode, str(menu_root.visible), str(_hub_stats_box.visible), str(_hub_shop_button.visible), _hub_stream_button.text, _hub_orders_button.text, str(unlocked_all), _hub_map_title.text, profile.selected_map])
	await _capture(out_dir + "/hub_sandbox.png")
	_open_map_select()
	await get_tree().create_timer(0.4).timeout
	await _capture(out_dir + "/hub_sandbox_orders.png")
	print("SANDBOX_ORDERS title='%s' hint='%s' daily_visible=%s" % [_orders_title.text, _orders_hint.text, str(_orders_daily_btn.visible)])
	_on_card_chosen("tower")
	await get_tree().create_timer(0.8).timeout
	print("SANDBOX_PICK map=%s world=%s sandbox_map=%s profile_map=%s title='%s' stream_btn='%s'" % [profile.selected_map, world.map_id, _sandbox_map, profile.selected_map, _hub_map_title.text, _hub_stream_button.text])
	await _capture(out_dir + "/hub_sandbox_tower.png")
	_hub_main_action()
	await get_tree().create_timer(0.9).timeout
	print("SANDBOX_PLAY state=%d sandbox=%s streamer=%s tools=%d hud=%s sandbox_ui=%s map=%s stream_active=%s" % [state, str(_sandbox_mode), player.streamer_id, player.tool_view.tools.size(), str(hud.visible), str(sandbox_ui.visible), world.map_id, str(stream.active)])
	await _capture(out_dir + "/sandbox_tower_play.png")
	_return_to_menu()
	await get_tree().create_timer(0.8).timeout
	print("SANDBOX_RETURN mode=%s world=%s menu=%s stream_btn='%s' world_demo=%s" % [_hub_mode, world.map_id, str(menu_root.visible), _hub_stream_button.text, str(_world_is_demo)])
	# Сюжетный хаб снова показывает деньги, онлайн, магазин и кнопку СТРИМ.
	_show_menu("story")
	await get_tree().create_timer(0.8).timeout
	print("STORY_HUB mode=%s world=%s shop_visible=%s stats_visible=%s stream_btn='%s' orders='%s' money='%s' peak='%s'" % [_hub_mode, world.map_id, str(_hub_shop_button.visible), str(_hub_stats_box.visible), _hub_stream_button.text, _hub_orders_button.text, _hub_money_label.text, _hub_peak_label.text])
	await _capture(out_dir + "/hub_story_new.png")
	# Сценарий «Сюжет» на чистом профиле: кнопка ведёт в пролог → обучение → сюжетный хаб.
	profile.prologue_seen = false
	profile.tutorial_done = false
	_show_landing()
	await get_tree().create_timer(0.9).timeout
	_on_story_pressed()
	await get_tree().create_timer(0.7).timeout
	print("LANDING story_fresh state=%d(6=PROLOGUE) start_visible=%s prologue_visible=%s" % [state, str(start_root.visible), str(prologue_root.visible)])
	_finish_prologue()
	await get_tree().create_timer(0.7).timeout
	print("LANDING story_after_prologue state=%d(7=TUTORIAL) map=%s profile_seen=%s" % [state, world.map_id, str(profile.prologue_seen)])
	_finish_tutorial()
	await get_tree().create_timer(0.7).timeout
	print("LANDING story_after_tutorial state=%d(0=MENU) mode=%s map=%s menu=%s shop_visible=%s stream_btn='%s'" % [state, _hub_mode, world.map_id, str(menu_root.visible), str(_hub_shop_button.visible), _hub_stream_button.text])


func _autotest_hub(out_dir: String) -> void:
	await get_tree().create_timer(0.5).timeout
	print("HUB state=%d money='%s' peak='%s' map='%s' streamer='%s' streamer_model=%s" % [state, _hub_money_label.text, _hub_peak_label.text, _hub_map_title.text, _hub_streamer_name.text, str(_menu_streamer.visible and _menu_streamer._variant == "hero")])
	await _capture(out_dir + "/hub.png")
	_open_map_select()
	await get_tree().create_timer(0.35).timeout
	print("HUB map_popup visible=%s cards=%d" % [str(map_select_root.visible), _menu_cards.size()])
	await _capture(out_dir + "/hub_map_select.png")
	_close_map_select()
	_on_card_chosen("house3")
	await get_tree().create_timer(0.8).timeout
	await _capture(out_dir + "/hub_house3.png")
	print("HUB house3 selected=%s world=%s title='%s' popup=%s" % [profile.selected_map, world.map_id, _hub_map_title.text, str(map_select_root.visible)])
	_on_card_chosen("house2")
	await get_tree().create_timer(0.6).timeout
	_open_shop()
	await get_tree().create_timer(0.4).timeout
	await _capture(out_dir + "/shop_initial.png")
	print("HUB shop_visible=%s tools_cards=%d streamer_cards=%d preview=%s key='%s' slots_label='%s'" % [str(shop_root.visible), _shop_tools_box.get_child_count(), _shop_streamers_box.get_child_count(), str(_shop_preview._mode), _shop_preview_key, _shop_slots_label.text])
	_shop_set_tab("streamers")
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/shop_initial_streamers.png")
	print("HUB shop_streamers tab=%s preview=%s key='%s' icon=%s" % [_shop_tab, str(_shop_preview._mode), _shop_preview_key, str(_shop_preview._streamer.get_variant())])
	_close_shop()


func _autotest_orders(out_dir: String) -> void:
	# 1) Логика порогов: первый заказ открыт сразу, остальные — по пиковому онлайну.
	var p := ProfileData.fresh_story()
	var counts: Array = []
	for pk in [0, 299, 300, 699, 700, 1199, 1200]:
		p.peak_online = pk
		counts.append(p.unlocked_order_count())
	p.peak_online = 0
	print("ORDERS thresholds peaks=%s counts_0_299_300_699_700_1199_1200=%s house3_at_peak0=%s thresholds house3=%d manor=%d office=%d" % [str(ProfileData.ORDER_PEAKS), str(counts), str(p.is_order_unlocked("house3")), int(ProfileData.ORDER_PEAKS["house3"]), int(ProfileData.ORDER_PEAKS["manor"]), int(ProfileData.ORDER_PEAKS["office"])])
	# 2) UI хаба: у тестового профиля пик 500 — открыты только два первых заказа.
	await get_tree().create_timer(0.45).timeout
	print("ORDERS hub button='%s' title='%s' peak='%s'" % [_hub_orders_button.text, _hub_map_title.text, _hub_peak_label.text])
	_open_map_select()
	await get_tree().create_timer(0.4).timeout
	var locked_ids: Array = []
	var unlocked_ids: Array = []
	for id in ProfileData.ORDER_IDS:
		var c: MapCard = _menu_cards[str(id)]
		if c.locked:
			locked_ids.append(str(id))
		else:
			unlocked_ids.append(str(id))
	print("ORDERS popup visible=%s cards=%d unlocked=%s locked=%s hint='%s'" % [str(map_select_root.visible), _menu_cards.size(), str(unlocked_ids), str(locked_ids), _orders_hint.text])
	await _capture(out_dir + "/orders_popup.png")
	# 3) Клик по закрытому заказу не меняет локацию и показывает, какой пик нужен.
	_mouse_click((_menu_cards["manor"] as MapCard).get_global_rect().get_center())
	await get_tree().create_timer(0.3).timeout
	_on_card_chosen("manor")
	await get_tree().create_timer(0.25).timeout
	print("ORDERS locked_click selected=%s world=%s popup=%s hint='%s'" % [profile.selected_map, world.map_id, str(map_select_root.visible), _orders_hint.text])
	await _capture(out_dir + "/orders_locked.png")
	# 4) Пик вырос до 1300 — открылись все четыре заказа.
	profile.peak_online = 1300
	_refresh_menu_cards()
	_refresh_hub()
	await get_tree().create_timer(0.2).timeout
	print("ORDERS peak1300 unlocked=%d button='%s' hint='%s'" % [profile.unlocked_order_count(), _hub_orders_button.text, _order_thresholds_text()])
	await _capture(out_dir + "/orders_popup_all.png")
	# 5) Усадьба.
	_on_card_chosen("manor")
	await get_tree().create_timer(0.7).timeout
	print("ORDERS chosen_manor selected=%s world=%s popup=%s title='%s' desc='%s'" % [profile.selected_map, world.map_id, str(map_select_root.visible), _hub_map_title.text, _hub_map_desc.text])
	await _capture(out_dir + "/orders_manor_hub.png")
	var m_st := await _world_stats("manor")
	# 6) Офис VibeStream.
	_on_card_chosen("office")
	await get_tree().create_timer(0.7).timeout
	print("ORDERS chosen_office selected=%s world=%s title='%s' desc='%s'" % [profile.selected_map, world.map_id, _hub_map_title.text, _hub_map_desc.text])
	await _capture(out_dir + "/orders_office_hub.png")
	var o_st := await _world_stats("office")
	print("ORDERS stats manor=%s office=%s" % [str(m_st), str(o_st)])
	# 7) Старт заказа «Офис VibeStream»: стрим идёт на локации офиса.
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	print("ORDERS start_office state=%d map=%s stream_map=%s stream_name='%s' viewers=%.0f controls=%s" % [state, world.map_id, stream.map_id, stream.map_name, stream.base_viewers, str(player.controls_enabled)])
	await _capture(out_dir + "/orders_office_play.png")
	_return_to_menu()
	await get_tree().create_timer(0.4).timeout


func _autotest_visit_order(out_dir: String, id: String) -> void:
	_on_card_chosen(id)
	await get_tree().create_timer(0.7).timeout
	print("VISIT %s hub selected=%s world=%s title='%s' desc='%s'" % [id, profile.selected_map, world.map_id, _hub_map_title.text, _hub_map_desc.text])
	await _capture(out_dir + "/" + id + "_hub.png")
	var st := await _world_stats(id)
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	print("VISIT %s start state=%d spawn=%s stream_map=%s viewers=%.0f tools=%d boosts=%d" % [id, state, str(player.global_position), stream.map_id, stream.base_viewers, player.tool_view.tools.size(), world.get_boost_count()])
	await _capture(out_dir + "/" + id + "_start.png")
	_key_event(KEY_W, true)
	await get_tree().create_timer(3.0).timeout
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.35).timeout
	# удар кувалдой перед собой: мебель/стена должны разрушаться
	var props_before := _count_props()
	var d0: int = world.voxel.destroyed_cells_total
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.35).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.7).timeout
	print("VISIT %s inside pos=%s props=%d->%d voxels_destroyed=%d progress=%.1f%% stats=%s" % [id, str(player.global_position), props_before, _count_props(), world.voxel.destroyed_cells_total - d0, 100.0 * world.voxel.get_progress(), str(st)])
	await _capture(out_dir + "/" + id + "_inside.png")


## Проверка проходимости усадьбы: заливка по сетке 0.25 м капсулой игрока (r=0.31, h=1.7)
## на обоих этажах от холла/площадки до контрольных точек в каждой комнате + реальный подъём по лестнице.
func _autotest_manor_pass(out_dir: String) -> void:
	# Проходимость широкого отеля: заливка капсулой игрока по всем трём этажам + реальный подъём по обеим лестницам.
	profile.peak_online = 5000
	profile.selected_map = "manor"
	_on_card_chosen("manor")
	await get_tree().create_timer(0.7).timeout
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.6).timeout
	var space := player.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.31
	shape.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var floors: Array = [
		{"name": "1F", "y": 0.5, "start": Vector2(0.0, 4.0),
		 "checks": {"лобби": Vector2(-2.1, 4.1), "коридор_лево": Vector2(-12.0, 0.25), "коридор_право": Vector2(12.0, 0.25), "номер_A": Vector2(-11.0, -1.8), "номер_C": Vector2(-4.5, -1.8), "номер_D": Vector2(4.5, -1.8), "номер_F": Vector2(11.0, 2.05), "у_лифта": Vector2(0.0, 0.35)}},
		{"name": "2F", "y": 3.5, "start": Vector2(1.8, 0.25),
		 "checks": {"холл_2": Vector2(0.0, 0.25), "коридор_лево": Vector2(-12.0, 0.25), "коридор_право": Vector2(12.0, 0.25), "номер_B": Vector2(-8.0, -1.8), "номер_E": Vector2(7.5, 2.05), "лестница_на_3": Vector2(-1.7, 3.75), "у_лифта": Vector2(0.0, 0.35)}},
		{"name": "3F", "y": 6.5, "start": Vector2(-1.7, 0.25),
		 "checks": {"холл_3": Vector2(0.0, 0.25), "коридор_лево": Vector2(-12.0, 0.25), "коридор_право": Vector2(12.0, 0.25), "номер_A": Vector2(-11.0, 2.05), "номер_C": Vector2(-4.5, -1.8), "номер_F": Vector2(11.0, -1.8), "у_лифта": Vector2(0.0, 0.35)}},
	]
	for fl in floors:
		var fy: float = float(fl["y"])
		var step := 0.25
		var nx := 112
		var nz := 48
		var x0 := -13.75 + step * 0.5
		var z0 := -5.75 + step * 0.5
		var free := {}
		for ix in nx:
			for iz in nz:
				var px := x0 + ix * step
				var pz := z0 + iz * step
				var rq := PhysicsRayQueryParameters3D.create(Vector3(px, fy + 0.5, pz), Vector3(px, fy - 0.28, pz), 1, [player.get_rid()])
				if space.intersect_ray(rq).is_empty():
					continue
				q.transform = Transform3D(Basis.IDENTITY, Vector3(px, fy + 0.06 + shape.height * 0.5, pz))
				if space.intersect_shape(q, 1).is_empty():
					free[Vector2i(ix, iz)] = true
		var st: Vector2 = fl["start"]
		var s_cell := Vector2i(int(round((st.x - x0) / step)), int(round((st.y - z0) / step)))
		var seen := {}
		if free.has(s_cell):
			var queue: Array = [s_cell]
			seen[s_cell] = true
			var qi := 0
			while qi < queue.size():
				var cur: Vector2i = queue[qi]
				qi += 1
				for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nb: Vector2i = cur + dv
					if free.has(nb) and not seen.has(nb):
						seen[nb] = true
						queue.append(nb)
		var res: Array = []
		var all_ok := true
		for cname in (fl["checks"] as Dictionary).keys():
			var pt: Vector2 = fl["checks"][cname]
			var ccell := Vector2i(int(round((pt.x - x0) / step)), int(round((pt.y - z0) / step)))
			var okk: bool = seen.has(ccell)
			if not okk:
				all_ok = false
			res.append("%s=%s" % [str(cname), "OK" if okk else "FAIL"])
		print("MANORPASS %s all_ok=%s free=%d reachable=%d start_free=%s | %s" % [str(fl["name"]), str(all_ok), free.size(), seen.size(), str(free.has(s_cell)), " ".join(res)])
	# Реальный подъём по парадной лестнице с 1 на 2 этаж (низ у (1.75, 3.25), идём вперёд на -z).
	_aim_at(Vector3(1.75, 0.56, 3.95), Vector3(1.75, 1.6, 0.4))
	player.yaw = 0.0
	player.pitch = 0.0
	player.rotation.y = 0.0
	await get_tree().create_timer(0.3).timeout
	var y_start := player.global_position.y
	_key_event(KEY_W, true)
	await get_tree().create_timer(2.2).timeout
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.35).timeout
	print("MANORPASS stairs y_start=%.2f y_end=%.2f pos=%s" % [y_start, player.global_position.y, str(player.global_position)])
	await _capture(out_dir + "/manorpass_stairs.png")
	# И со 2 на 3 этаж по второй лестнице (слева в лобби).
	_aim_at(Vector3(-1.75, 3.56, 3.95), Vector3(-1.75, 4.6, 0.4))
	player.yaw = 0.0
	player.pitch = 0.0
	player.rotation.y = 0.0
	await get_tree().create_timer(0.3).timeout
	var y2 := player.global_position.y
	_key_event(KEY_W, true)
	await get_tree().create_timer(2.2).timeout
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.35).timeout
	print("MANORPASS stairs2 y_start=%.2f y_end=%.2f pos=%s" % [y2, player.global_position.y, str(player.global_position)])


func _autotest_tour_order(out_dir: String, mode: String) -> void:
	if mode == "tour4":
		_on_card_chosen("manor")
		await get_tree().create_timer(0.6).timeout
		_start_round()
		stream._donation_timer = 999.0
		player.tool_view.hide_tool()
		await get_tree().create_timer(0.7).timeout
		await _tour_shot(out_dir, "tour4_front", Vector3(1.2, 0.12, 14.2), Vector3(0.0, 3.2, 4.5))
		await _tour_shot(out_dir, "tour4_hall", Vector3(0.7, 0.6, 5.0), Vector3(-1.2, 1.45, 1.4))
		await _tour_shot(out_dir, "tour4_dining", Vector3(3.0, 0.6, 2.0), Vector3(5.5, 1.0, 3.6))
		await _tour_shot(out_dir, "tour4_kitchen", Vector3(-0.9, 0.6, -0.4), Vector3(-4.6, 1.0, -4.2))
		await _tour_shot(out_dir, "tour4_living", Vector3(1.4, 0.6, 0.0), Vector3(4.2, 1.1, -4.7))
		await _tour_shot(out_dir, "tour4_bedroom", Vector3(-4.0, 3.6, 2.1), Vector3(-5.4, 4.15, 4.3))
		await _tour_shot(out_dir, "tour4_bedroom2", Vector3(-1.4, 3.6, -1.5), Vector3(-5.0, 4.1, -4.0))
		await _tour_shot(out_dir, "tour4_library", Vector3(1.3, 3.6, -0.6), Vector3(4.6, 4.0, -4.2))
	else:
		_on_card_chosen("office")
		await get_tree().create_timer(0.6).timeout
		_start_round()
		stream._donation_timer = 999.0
		player.tool_view.hide_tool()
		await get_tree().create_timer(0.7).timeout
		await _tour_shot(out_dir, "tour5_front", Vector3(-2.8, 0.12, 17.0), Vector3(0.4, 8.0, 2.0))
		await _tour_shot(out_dir, "tour5_lobby", Vector3(0.4, 0.6, 4.4), Vector3(-3.0, 1.2, 1.6))
		await _tour_shot(out_dir, "tour5_open", Vector3(-1.6, 0.6, -0.5), Vector3(-4.8, 1.0, -4.3))
		await _tour_shot(out_dir, "tour5_server", Vector3(3.5, 0.6, -0.6), Vector3(3.5, 1.0, -4.8))
		await _tour_shot(out_dir, "tour5_meeting", Vector3(-4.5, 3.6, -0.5), Vector3(-3.4, 4.4, -4.6))
		await _tour_shot(out_dir, "tour5_lounge", Vector3(-1.2, 3.6, 2.3), Vector3(-5.8, 4.2, 3.3))
		await _tour_shot(out_dir, "tour5_hall2", Vector3(0.2, 3.6, 4.4), Vector3(5.0, 4.5, 1.2))


## Проверка скинов инструментов: каталог (у каждого инструмента 5 скинов: 2 обычных, редкий, эпический,
## легендарный), получение (старт, покупка, достижения, реклама, ежедневный вход, секретный код, заказы 3★,
## сюжет, 0% карты, пик 10 000, время), сохранение, магазин «СКИНЫ», накладки/эффекты в ToolView и легендарная
## механика (ударная волна кувалды, сила дрели, радиус и поджог C-4, длительность глушилки и т.д.).
func _autotest_skins(out_dir: String) -> void:
	# ---------- 1. Каталог
	var all := ToolSkins.all_skins()
	var ids := ProfileData.all_tool_ids()
	var min_cnt := 99
	var bad := 0
	var rar_ok := 0
	for tid in ids:
		var list := ToolSkins.skins_for_tool(tid)
		min_cnt = mini(min_cnt, list.size())
		var seen := {}
		for sd in list:
			seen[int(sd["rarity"])] = true
			if str(sd.get("name", "")) == "":
				bad += 1
		if seen.has(0) and seen.has(1) and seen.has(2) and seen.has(3) and list.size() >= 4:
			rar_ok += 1
		if tid != "jetpack":
			if int(ToolSkins.skin(tid + "_rare").get("addon_level", 0)) != 1:
				bad += 1
			if int(ToolSkins.skin(tid + "_epic").get("addon_level", 0)) != 2:
				bad += 1
			if int(ToolSkins.skin(tid + "_legend").get("addon_level", 0)) != 3:
				bad += 1
		var lm: Dictionary = ToolSkins.skin(tid + "_legend").get("mech", {})
		if str(lm.get("id", "")) == "" or str(lm.get("text", "")) == "":
			bad += 1
	print("SKINS catalog tools=%d total=%d min_per_tool=%d distinct_rarities_tools=%d/%d bad=%d" % [ids.size(), all.size(), min_cnt, rar_ok, ids.size(), bad])

	# ---------- 2. Профиль: старт, покупка, достижение, реклама, ежедневный вход, код, сохранение
	var p := ProfileData.test_profile()
	p.money = 5000
	var st_owned := 0
	for sd in all:
		if p.owns_skin(str(sd["id"])):
			st_owned += 1
	print("SKINS fresh owned=%d starters_expected=%d hammer_equipped=%s" % [st_owned, ids.size(), p.equipped_skin("hammer")])
	var price_h: int = int(ToolSkins.skin("hammer_rare").get("unlock", {}).get("price", 0))
	var ok_buy: bool = p.buy_skin("hammer_rare")
	p.equip_skin("hammer_rare")
	p.add_skin_stat("voxels_destroyed", 1000)
	var g1: Array = p.check_skin_unlocks()
	var ok_ad: bool = p.grant_ad_skin("hammer_festive")
	var ok_ad2: bool = p.grant_ad_skin("hammer_festive")
	var daily1: Dictionary = p.claim_daily_login()
	var daily2: Dictionary = p.claim_daily_login()
	var code_got: String = p.redeem_skin_code("thor")
	if p.owns_skin("hammer_legend"):
		p.equip_skin("hammer_legend")
	var code_again: String = p.redeem_skin_code("THOR")
	var code_bad: String = p.redeem_skin_code("НЕСУЩЕСТВУЕТ")
	for sd in all:
		if str(sd.get("kind", "")) == "festive":
			p.grant_skin(str(sd["id"]))
	p.daily_login_date = "2000-01-01"
	var m_before := p.money
	var daily3: Dictionary = p.claim_daily_login()
	print("SKINS buy=%s money=%d(price=%d) equip=%s ad=%s ad_again=%s daily_type=%s daily_again_empty=%s code=%s again='%s' bad='%s' daily_all_owned=%s(+$%d)" % [
		str(ok_buy), p.money, price_h, p.equipped_skin("hammer"), str(ok_ad), str(ok_ad2), str(daily1.get("type", "")), str(daily2.is_empty()),
		code_got, code_again, code_bad, str(daily3.get("type", "")), p.money - m_before])
	print("SKINS unlock_by_achievement=%s owns_drill_rare=%s" % [str(g1), str(p.owns_skin("drill_rare"))])
	var p2 := ProfileData.new()
	p2.from_dict(p.to_dict())
	var same := p2.equipped_skin("hammer") == "hammer_legend" and p2.owns_skin("hammer_rare") and p2.owns_skin("drill_rare") and int(p2.skin_stat("voxels_destroyed")) == 1000 and p2.daily_login_date == p.daily_login_date
	print("SKINS save_roundtrip=%s equipped=%s owned=%d codes=%s" % [str(same), p2.equipped_skin("hammer"), p2.owned_skins.size(), str(p2.secret_codes_used)])

	# ---------- 3. Условия: заказы 3★, сюжет, 0% карты, пик 10 000, время < 2 минут, донаты
	var q := ProfileData.test_profile()
	for oid in ["house2", "house3", "manor", "office", "warehouse", "factory", "tower", "boeing"]:
		q.record_contract_result(oid, 3, 1000)
	q.story_finished = true
	q.peak_online = 10000
	q.add_skin_stat("voxels_destroyed", 10000)
	q.add_skin_stat("donations_total", 3000)
	q.mark_full_destroy()
	q.record_fast_time("tower", 95.0)
	q.record_fast_time("warehouse", 110.0)
	q.record_fast_time("office", 118.0)
	var gained: Array = q.check_skin_unlocks()
	var expect := ["hammer_epic", "mallet_epic", "drill_rare", "drill_legend", "laser_epic", "laser_legend", "jack_epic", "jack_legend", "jetpack_epic",
		"thermite_epic", "chainsaw_epic", "c4_epic", "c4_rare", "grenade_epic", "molotov_epic", "jammer_epic", "crowbar_epic",
		"ak_epic", "pistol_epic", "pistol_rare", "rpg_epic", "physicsgun_epic", "portal_epic"]
	var missing := ""
	for e in expect:
		if not q.owns_skin(e):
			missing += e + " "
	print("SKINS conditions gained=%d expected_missing='%s' full_destroy=%s fast_tower=%s peak_inf=%s" % [gained.size(), missing, str(ToolSkins.cond_met(q, "full_destroy")), str(ToolSkins.cond_met(q, "fast_tower")), str(ToolSkins.cond_met(q, "peak_infinity"))])

	# ---------- 4. Магазин «СКИНЫ» (окно): карточки, витрина, клики мышью, реклама, секретный код
	_show_menu()
	await get_tree().create_timer(0.45).timeout
	profile.money = 5000
	profile.owned_tools = Array(ProfileData.all_tool_ids())
	profile.loadout = ["hammer", "drill", "jetpack", "c4"]
	profile.peak_online = 5000
	profile.owned_skins = []
	for sid in ["hammer_legend", "drill_legend", "jetpack_legend", "c4_legend"]:
		profile.grant_skin(sid)
	profile.equipped_skins = {"hammer": "hammer_legend", "drill": "drill_legend", "jetpack": "jetpack_legend", "c4": "c4_legend"}
	_shop_sel_tool = "hammer"
	_open_shop()
	await get_tree().create_timer(0.35).timeout
	_shop_set_tab("skins")
	await get_tree().create_timer(0.45).timeout
	_shop_pick_skin_index(1)
	await get_tree().create_timer(0.35).timeout
	await _capture(out_dir + "/skins_shop_festive.png")
	_shop_pick_skin_index(2)
	await get_tree().create_timer(0.35).timeout
	await _capture(out_dir + "/skins_shop_rare.png")
	_shop_pick_skin_index(3)
	await get_tree().create_timer(0.35).timeout
	await _capture(out_dir + "/skins_shop_epic.png")
	_shop_pick_skin_index(4)
	await get_tree().create_timer(0.35).timeout
	await _capture(out_dir + "/skins_shop_legend.png")
	# клик мышью «ВЫБРАТЬ» на эпическом скине кувалды (куплен? нет — сначала наденем легендарный: он уже надет; выберем классику и наденем обратно)
	_shop_pick_skin_index(0)
	await get_tree().create_timer(0.3).timeout
	_mouse_click(_shop_btn_skin_main.get_global_rect().get_center())
	await get_tree().create_timer(0.35).timeout
	var eq_after_classic := profile.equipped_skin("hammer")
	_shop_pick_skin_index(4)
	await get_tree().create_timer(0.3).timeout
	_mouse_click(_shop_btn_skin_main.get_global_rect().get_center())
	await get_tree().create_timer(0.35).timeout
	print("SKINS click equip: classic -> %s, legend -> %s (msg='%s')" % [eq_after_classic, profile.equipped_skin("hammer"), _skin_msg_text])
	# покупка редкого скина кувалды мышью
	_shop_pick_skin_index(2)
	await get_tree().create_timer(0.3).timeout
	var m0 := profile.money
	_mouse_click(_shop_btn_skin_main.get_global_rect().get_center())
	await get_tree().create_timer(0.35).timeout
	print("SKINS click buy rare: money %d -> %d owned=%s equipped=%s" % [m0, profile.money, str(profile.owns_skin("hammer_rare")), profile.equipped_skin("hammer")])
	# реклама за обычный «праздничный» скин
	_shop_pick_skin_index(1)
	await get_tree().create_timer(0.3).timeout
	_mouse_click(_shop_btn_skin_main.get_global_rect().get_center())
	await get_tree().create_timer(0.4).timeout
	var ad_ok := state == State.AD and _ad_skin_pending == "hammer_festive"
	if state == State.AD:
		_finish_ad()
	await get_tree().create_timer(0.35).timeout
	print("SKINS ad flow: ad_state=%s pending_after='%s' owns_festive=%s equipped=%s msg='%s'" % [str(ad_ok), _ad_skin_pending, str(profile.owns_skin("hammer_festive")), profile.equipped_skin("hammer"), _skin_msg_text])
	# секретный код через поле ввода (магазин скинов)
	_shop_code_edit.text = "mjolnir"
	_shop_redeem_code()
	await get_tree().create_timer(0.35).timeout
	print("SKINS code: owns_mallet_legend=%s equipped_mallet=%s sel_tool=%s sel_skin=%s msg='%s'" % [str(profile.owns_skin("mallet_legend")), profile.equipped_skin("mallet"), _shop_sel_tool, _shop_sel_skin, _skin_msg_text])
	await _capture(out_dir + "/skins_shop_code.png")
	# другой инструмент на витрине: бензопила с эпическим скином
	_shop_sel_tool = "chainsaw"
	_shop_sel_skin = "chainsaw_epic"
	_shop_preview_key = ""
	_refresh_shop()
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/skins_shop_chainsaw_epic.png")
	# джетпак (в руках модели нет — скин виден на витрине магазина)
	_shop_sel_tool = "jetpack"
	_shop_sel_skin = "jetpack_epic"
	_shop_preview_key = ""
	_refresh_shop()
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/skins_shop_jetpack_epic.png")
	# неверный код
	_shop_code_edit.text = "НЕВЕРНЫЙ"
	_shop_redeem_code()
	await get_tree().create_timer(0.2).timeout
	print("SKINS bad code msg='%s'" % _skin_msg_text)
	# Клавиатурный ввод в поле кода (как в реальной игре): фокус на поле, синтетические нажатия клавиш g-r-e-e-k.
	# Раньше Pad снимал фокус с поля на первом же символе — теперь фокус остаётся, текст набирается.
	_shop_sel_tool = "molotov"
	_shop_sel_skin = "molotov_classic"
	_shop_preview_key = ""
	_refresh_shop()
	await get_tree().create_timer(0.2).timeout
	_shop_code_edit.text = ""
	_shop_code_edit.grab_focus()
	await get_tree().create_timer(0.15).timeout
	for ch2 in ["g", "r", "e", "e", "k"]:
		var kc := OS.find_keycode_from_string(ch2.to_upper())
		var ke := InputEventKey.new()
		ke.pressed = true
		ke.keycode = kc
		ke.physical_keycode = kc
		ke.unicode = ch2.to_upper().unicode_at(0)
		Input.parse_input_event(ke)
		await get_tree().process_frame
		var ku := InputEventKey.new()
		ku.pressed = false
		ku.keycode = kc
		ku.physical_keycode = kc
		Input.parse_input_event(ku)
		await get_tree().process_frame
	var typed_text: String = _shop_code_edit.text
	var focus_kept: bool = get_viewport().gui_get_focus_owner() == _shop_code_edit
	_shop_redeem_code()
	await get_tree().create_timer(0.25).timeout
	print("SKINS typing: text='%s' focus_kept=%s owns_molotov_legend=%s msg='%s'" % [typed_text, str(focus_kept), str(profile.owns_skin("molotov_legend")), _skin_msg_text])
	# Русская раскладка: «ФТЕШЬФЕЕУК» (те же клавиши, что ANTIMATTER) — код переводится в QWERTY и срабатывает.
	profile.owned_skins.erase("c4_legend")
	_shop_code_edit.text = "ФТЕШЬФЕЕУК"
	_shop_redeem_code()
	await get_tree().create_timer(0.25).timeout
	print("SKINS ru_layout: owns_c4_legend=%s msg='%s'" % [str(profile.owns_skin("c4_legend")), _skin_msg_text])
	# Геймпад: A на поле кода открывает экранную клавиатуру, набираем HOLY кнопками и жмём «ОК».
	profile.owned_skins.erase("grenade_legend")
	Pad.set_using_gamepad(true)
	_shop_sel_tool = "c4"
	_shop_sel_skin = "c4_classic"
	_shop_preview_key = ""
	_refresh_shop()
	await get_tree().create_timer(0.2).timeout
	_shop_code_edit.text = ""
	_shop_code_edit.grab_focus()
	await get_tree().process_frame
	await get_tree().process_frame
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().create_timer(0.3).timeout
	var kb_vis: bool = _shop_keys_root != null and _shop_keys_root.visible
	for ch3 in ["H", "O", "L", "Y"]:
		for kb_any3 in _shop_key_buttons:
			var kb3 := kb_any3 as Button
			if kb3 != null and kb3.name == "Key" + ch3:
				kb3.grab_focus()
				await get_tree().process_frame
				await _pad_tap(JOY_BUTTON_A)
				break
	var kb_buf: String = _shop_code_buffer
	await _capture(out_dir + "/skins_shop_keyboard.png")
	var ok_btn3 := _shop_keys_root.find_child("KeyOk", true, false) as Button
	if ok_btn3 != null:
		ok_btn3.grab_focus()
		await get_tree().process_frame
		await _pad_tap(JOY_BUTTON_A)
	await get_tree().create_timer(0.35).timeout
	print("SKINS gamepad keyboard: opened=%s buf='%s' closed=%s owns_grenade_legend=%s sel_tool=%s sel_skin=%s" % [str(kb_vis), kb_buf, str(not _shop_keys_root.visible), str(profile.owns_skin("grenade_legend")), _shop_sel_tool, _shop_sel_skin])
	Pad.set_using_gamepad(false)
	await get_tree().create_timer(0.2).timeout
	_close_shop()

	# ---------- 5. Раунд: скины в ToolView (накладки, эффекты, перекраска) и легендарные механики
	profile.equipped_skins = {"hammer": "hammer_legend", "drill": "drill_legend", "jetpack": "jetpack_legend", "c4": "c4_legend"}
	_start_round()
	stream._donation_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(1.0).timeout
	# Надеваем легендарные скины на все инструменты (проверяем механики, даже если инструмент не в лоадауте).
	player.apply_skins({"hammer": "hammer_legend", "drill": "drill_legend", "jetpack": "jetpack_legend", "c4": "c4_legend",
		"jammer": "jammer_legend", "rpg": "rpg_legend", "grenade": "grenade_legend", "molotov": "molotov_legend", "portal": "portal_legend"})
	var tv: ToolView = player.tool_view
	var addons := 0
	var fx_nodes := 0
	for tid in ["hammer", "drill", "c4", "jammer", "rpg"]:
		if tv._skin_nodes.has(tid):
			for n in (tv._skin_nodes[tid] as Array):
				if is_instance_valid(n):
					if str((n as Node).name).begins_with("SkinAddon"):
						addons += 1
					if str((n as Node).name) == "SkinFx":
						fx_nodes += 1
	var hmats: Dictionary = tv._mats.get("hammer", {})
	var hmat0: StandardMaterial3D = null
	var hmat_key := -1
	for hk in hmats.keys():
		hmat_key = int(hk)
		break
	if hmat_key >= 0:
		hmat0 = hmats[hmat_key] as StandardMaterial3D
	var hbase: Color = ToolVox.MAT_DEF[hmat_key][0] if hmat_key >= 0 else Color.WHITE
	var drill_base: float = (1.0 + 0.15 * float(player.tool_level("drill") - 1)) * player.destruction_mult
	print("SKINS toolview: active hammer=%s drill=%s c4=%s jammer=%s addons=%d fx=%d hammer_mat[%d]_tint=%s (factory %s)" % [tv.active_skin("hammer"), tv.active_skin("drill"), tv.active_skin("c4"), tv.active_skin("jammer"), addons, fx_nodes, hmat_key, str(hmat0.albedo_color) if hmat0 != null else "n/a", str(hbase)])
	print("SKINS mechanics: hammer=%s drill_power_x=%.2f c4_mult=%.2f c4_fire=%s rpg_fire=%s grenade_mult=%.2f molotov_mult=%.2f jammer_dur=%.0f jammer_cd=%.0f jet_x=%.2f" % [
		player.legend_mech("hammer"), player.tool_power("drill", 0.15) / maxf(0.001, drill_base), world.legend_c4_mult, str(world.legend_c4_fire), str(world.legend_rpg_fire),
		world.legend_grenade_mult, world.legend_molotov_mult,
		player.jammer_duration(), player.jammer_cooldown(), player.jet_speed_mult() / (1.0 + 0.1 * float(player.tool_level("jetpack") - 1))])
	# Удар кувалдой по стене дома: классика vs легендарный скин (ударная волна 0.62 м против 0.42 м).
	# Луч направлен явно вдоль -Z (не зависит от поворота камеры мышью), меняется только позиция игрока.
	var hit_dir := Vector3(0.0, -0.04, -1.0).normalized()
	var hit_ok := false
	var found_hit: Dictionary = {}
	# Фасад дома 2 — на z = 5.0; встаём в 2.0–2.9 м от стены (достаёт кувалда, дистанция 3.1 м).
	for zz in [7.4, 7.2, 7.0, 7.6, 6.9, 7.9, 8.0]:
		for xx in [2.2, -2.2, 3.2, -3.2, 1.2, -1.2, 4.2, -4.2]:
			player.global_position = Vector3(xx, 0.06, zz)
			player.velocity = Vector3.ZERO
			await get_tree().create_timer(0.14).timeout
			if player.global_position.z > 7.9:
				continue
			var hh: Dictionary = player._raycast_dir(hit_dir, 3.1)
			var hc = hh.get("collider")
			if hc != null and hc.has_meta("voxel_world"):
				hit_ok = true
				found_hit = hh
				break
		if hit_ok:
			break
	var base_pos := player.global_position
	player.apply_skins({"hammer": "hammer_classic"})
	await get_tree().create_timer(0.2).timeout
	var c0: int = world.voxel.destroyed_house
	player._apply_hit("hammer", found_hit)
	await get_tree().create_timer(0.3).timeout
	var d_classic: int = world.voxel.destroyed_house - c0
	# Второй удар — по свежему участку стены (отходим в сторону), уже с легендарным скином.
	player.apply_skins({"hammer": "hammer_legend"})
	var base2 := base_pos
	var found_hit2: Dictionary = {}
	for dx in [1.7, -1.7, 2.6, -2.6, 3.5, -3.5]:
		# Соседний участок стены в той же плоскости фасада (z = base_pos.z), чтобы не попасть в старую выбоину.
		player.global_position = Vector3(base_pos.x + dx, 0.06, base_pos.z)
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.16).timeout
		var hh2: Dictionary = player._raycast_dir(hit_dir, 3.1)
		var hc2 = hh2.get("collider")
		if hc2 != null and hc2.has_meta("voxel_world"):
			base2 = player.global_position
			found_hit2 = hh2
			break
	var c1: int = world.voxel.destroyed_house
	if not found_hit2.is_empty():
		player._apply_hit("hammer", found_hit2)
	await get_tree().create_timer(0.3).timeout
	var d_legend: int = world.voxel.destroyed_house - c1
	print("SKINS hammer hit: wall_found=%s classic=%d legendary=%d base=%s second=%s" % [str(hit_ok), d_classic, d_legend, str(base_pos), str(base2)])
	await _capture(out_dir + "/skins_game_legend_hammer.png")
	# витрина: пистолет с легендарным скином (разрывные пули) и его попадание по стене
	profile.grant_skin("pistol_legend")
	profile.equip_skin("pistol_legend")
	profile.loadout = ["pistol", "hammer"]
	player.apply_loadout(["pistol", "hammer"], profile.owned_streamer_cfg(), profile.tool_levels)
	player.apply_skins(profile.active_skins())
	await get_tree().create_timer(0.3).timeout
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.7).timeout
	print("SKINS secondary: pistol_mech=%s shot_blast_radius=%.2f active=%s" % [player.legend_mech("pistol"), player.legend_param("pistol", "radius", 0.0), tv.active_skin("pistol")])
	await _capture(out_dir + "/skins_game_legend_pistol.png")
	print("SKINS done")


## Проверка настроек графики: окно настроек с переключателями, применение каждого пресета на лету
## (без перезапуска), замер среднего FPS и скриншоты всех четырёх уровней.
func _autotest_gfx(out_dir: String) -> void:
	_show_menu()
	await get_tree().create_timer(0.5).timeout
	_open_settings(false)
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/gfx_settings.png")
	print("GFX settings buttons=%d active_label='%s' note='%s'" % [_settings_gfx_buttons.size(), _settings_gfx_fps.text, _settings_gfx_note.text])
	_close_settings()
	# Переключатель в окне настроек: клик мышью по кнопке «УЛЬТРА (RTX)» применяет пресет сразу.
	_open_settings(false)
	await get_tree().create_timer(0.3).timeout
	# Клик мышью по кнопке-переключателю «УЛЬТРА (RTX)»: пресет применяется сразу, без перезапуска.
	for attempt in 3:
		_mouse_click((_settings_gfx_buttons[3] as Button).get_global_rect().get_center())
		await get_tree().create_timer(0.35).timeout
		if int(profile.settings["graphics"]) == 3:
			break
	print("GFX click 'УЛЬТРА (RTX)': profile=%d Gfx.quality=%d world=%s world_level=%d desc='%s'" % [int(profile.settings["graphics"]), Gfx.quality, str(world != null), int(world._gfx_level) if world != null else -1, _settings_gfx_desc.text])
	await _capture(out_dir + "/gfx_settings_ultra.png")
	for attempt in 3:
		_mouse_click((_settings_gfx_buttons[0] as Button).get_global_rect().get_center())
		await get_tree().create_timer(0.35).timeout
		if int(profile.settings["graphics"]) == 0:
			break
	print("GFX click 'НИЗКИЕ': profile=%d Gfx.quality=%d world_level=%d" % [int(profile.settings["graphics"]), Gfx.quality, int(world._gfx_level) if world != null else -1])
	# Клавиатурный/программный выбор тоже работает (на случай окна без фокуса мыши).
	if int(profile.settings["graphics"]) != 0:
		_set_graphics_level(0)
		await get_tree().create_timer(0.2).timeout
	_close_settings()
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	# FPS в хабе на каждом пресете (меню, витрина магазина, дом на фоне).
	for lvl in Gfx.PRESETS.size():
		_set_graphics_level(lvl)
		var m: Dictionary = await _measure_fps(1.6)
		print("GFX hub level=%d %s fps=%.1f frame_ms=%.2f" % [lvl, Gfx.level_name(lvl), m["fps"], m["frame_ms"]])
	# Стрим на двухэтажном доме: в кадре дом, лужа-зеркало, дождь и тени.
	_set_graphics_level(1)
	_on_card_chosen("house2")
	await get_tree().create_timer(0.5).timeout
	_start_round()
	stream._donation_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	player.global_position = Vector3(3.6, 0.06, 14.2)
	player.velocity = Vector3.ZERO
	player.yaw = 0.24
	player.pitch = -0.1
	player.rotation.y = player.yaw
	await get_tree().create_timer(0.4).timeout
	for lvl in Gfx.PRESETS.size():
		_set_graphics_level(lvl)
		var m: Dictionary = await _measure_fps(2.0)
		print("GFX level=%d %s fps=%.1f frame_ms=%.2f | %s" % [lvl, Gfx.level_name(lvl), m["fps"], m["frame_ms"], Gfx.summary(lvl)])
		await _capture(out_dir + "/gfx_%d_%s.png" % [lvl, str(Gfx.preset(lvl)["id"])])
		var zone_puddle = _find_world_puddle()
		if zone_puddle != null:
			var refl_on: bool = zone_puddle.has_planar_reflection()
			var refl_visible: bool = world._water_refl != null and bool(world._water_refl.get("enabled"))
			print("GFX level=%d puddle_mirror=%s mirror_pass=%s layers=%d" % [lvl, str(refl_on), str(refl_visible), int(zone_puddle._puddle_discs[0].layers) if zone_puddle._puddle_discs.size() > 0 else -1])

	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	_set_graphics_level(1)
	await get_tree().create_timer(0.4).timeout
	print("GFX done active=%d(%s) profile_graphics=%d" % [Gfx.quality, Gfx.level_name(), int(profile.settings.get("graphics", -1))])


## Первая лужа текущего (активного) мира — для проверки отражений в автотесте графики.
func _find_world_puddle() -> BoostZone:
	if world == null or not is_instance_valid(world):
		return null
	for ch in world.get_children():
		if ch is BoostZone and (ch as BoostZone).kind == "puddle":
			return ch as BoostZone
	return null


## Замер среднего FPS: прогрев после переключения пресета + подсчёт кадров за seconds.
func _measure_fps(seconds: float) -> Dictionary:
	await get_tree().create_timer(0.8).timeout
	for i in 16:
		await get_tree().process_frame
	var frames := 0
	var t_start := Time.get_ticks_usec()
	var elapsed := 0.0
	while elapsed < seconds and frames < 4000:
		await get_tree().process_frame
		frames += 1
		elapsed = float(Time.get_ticks_usec() - t_start) / 1000000.0
	return {"fps": float(frames) / maxf(0.001, elapsed), "frame_ms": elapsed * 1000.0 / float(maxi(1, frames))}


func _autotest_reset(out_dir: String) -> void:
	# Профиль «как у наигранного игрока» (в тестовом режиме на диск ничего не пишется).
	profile.money = 1200
	profile.peak_online = 650
	profile.owned_tools = ["hammer", "drill", "mallet", "c4"]
	profile.tool_levels = {"mallet": 2, "drill": 3}
	profile.loadout = ["hammer", "drill", "mallet", "c4"]
	profile.owned_streamers = ["hero", "tokha"]
	profile.selected_streamer = "tokha"
	profile.selected_map = "house2"
	profile.prologue_seen = true
	profile.tutorial_done = true
	_show_menu()
	await get_tree().create_timer(0.55).timeout
	print("RESET before money=%d peak=%d tools=%s levels=%s streamers=%s streamer=%s map=%s prologue=%s tutorial=%s button='%s' hub_streamer='%s'" % [profile.money, profile.peak_online, str(profile.owned_tools), str(profile.tool_levels), str(profile.owned_streamers), profile.selected_streamer, profile.selected_map, str(profile.prologue_seen), str(profile.tutorial_done), _hub_reset_button.text, _hub_streamer_name.text])
	# 1) Клик по кнопке «СБРОСИТЬ ПРОГРЕСС» в хабе → появляется окно подтверждения.
	_mouse_click(_hub_reset_button.get_global_rect().get_center())
	await get_tree().create_timer(0.35).timeout
	if not reset_root.visible:
		_open_reset_confirm()
		await get_tree().create_timer(0.25).timeout
	print("RESET confirm visible=%s scrim_blocks_mouse=%s yes='%s' no='%s' money=%d" % [str(reset_root.visible), str((reset_root.get_child(0) as Control).mouse_filter == Control.MOUSE_FILTER_STOP), _reset_yes_button.text, _reset_cancel_button.text, profile.money])
	await _capture(out_dir + "/reset_confirm.png")
	# 2) «ОТМЕНА» — прогресс не меняется.
	_mouse_click(_reset_cancel_button.get_global_rect().get_center())
	await get_tree().create_timer(0.3).timeout
	if reset_root.visible:
		_close_reset_confirm()
		await get_tree().create_timer(0.15).timeout
	print("RESET cancel visible=%s state=%d money=%d peak=%d tools=%d streamers=%d selected=%s streamer=%s prologue=%s tutorial=%s" % [str(reset_root.visible), state, profile.money, profile.peak_online, profile.owned_tools.size(), profile.owned_streamers.size(), profile.selected_map, profile.selected_streamer, str(profile.prologue_seen), str(profile.tutorial_done)])
	# 3) Подтверждение «СБРОСИТЬ ВСЁ» → чистый профиль и запуск пролога.
	_open_reset_confirm()
	await get_tree().create_timer(0.25).timeout
	_mouse_click(_reset_yes_button.get_global_rect().get_center())
	await get_tree().create_timer(0.35).timeout
	if reset_root.visible:
		_confirm_reset_progress()
	await get_tree().create_timer(0.6).timeout
	var ok := profile.money == 150 and profile.peak_online == 0 and profile.owned_tools == ["hammer", "drill"] and profile.owned_streamers == ["hero"] and profile.selected_streamer == "hero" and profile.selected_map == "house2" and not profile.prologue_seen and not profile.tutorial_done and profile.loadout == ["hammer", "drill"] and profile.tool_levels.is_empty()
	print("RESET done ok=%s confirm_hidden=%s state=%d(6=PROLOGUE) slide=%d world=%s profile: money=%d peak=%d tools=%s streamers=%s map=%s streamer=%s prologue=%s tutorial=%s loadout=%s levels=%s" % [str(ok), str(not reset_root.visible), state, _pro_slide, world.map_id, profile.money, profile.peak_online, str(profile.owned_tools), str(profile.owned_streamers), profile.selected_map, profile.selected_streamer, str(profile.prologue_seen), str(profile.tutorial_done), str(profile.loadout), str(profile.tool_levels)])
	await _capture(out_dir + "/reset_after.png")
	# 4) После сброса пролог снова проходится до обучения.
	_finish_prologue()
	await get_tree().create_timer(0.6).timeout
	print("RESET after_prologue state=%d(7=TUTORIAL) map=%s prologue_seen=%s tutorial_done=%s" % [state, world.map_id, str(profile.prologue_seen), str(profile.tutorial_done)])


func _autotest_anim(out_dir: String) -> void:
	profile.money = 5000
	profile.peak_online = 2000
	profile.owned_streamers = ["hero", "tokha"]
	_show_menu()
	await get_tree().create_timer(0.3).timeout
	_open_shop()
	await get_tree().create_timer(0.3).timeout
	_shop_set_tab("streamers")
	await get_tree().create_timer(0.3).timeout
	for i in 8:
		await get_tree().create_timer(0.55).timeout
		await _capture(out_dir + "/hero_%d.png" % i)
	_shop_pick_streamer("tokha")
	await get_tree().create_timer(0.25).timeout
	for i in 10:
		await get_tree().create_timer(0.45).timeout
		await _capture(out_dir + "/tokha_%d.png" % i)
	_close_shop()


func _autotest_shop(out_dir: String) -> void:
	# 1) Чистый профиль: инструменты закрыты по пиковому онлайну.
	var p := ProfileData.fresh_story()
	p.money = 100000
	var locked_all := true
	for t in ProfileData.TOOLS:
		if int(t["peak"]) > 0 and p.is_tool_unlocked(str(t["id"])):
			locked_all = false
	var buy_locked := p.buy_tool("mallet")
	print("SHOP fresh peak=%d all_locked=%s buy_locked=%s" % [p.peak_online, str(locked_all), str(buy_locked)])
	p.record_peak(160)
	print("SHOP peak160 mallet=%s jetpack=%s pistol=%s tokha=%s" % [str(p.is_tool_unlocked("mallet")), str(p.is_tool_unlocked("jetpack")), str(p.is_tool_unlocked("pistol")), str(p.is_streamer_unlocked("tokha"))])
	var ok_m := p.buy_tool("mallet")
	var money1 := p.money
	var auto_eq := p.is_equipped("mallet")
	var up1 := p.upgrade_tool("mallet")
	print("SHOP buy_mallet=%s money=%d auto_equip=%s upgrade=%s lvl=%d next_cost=%d loadout=%s" % [str(ok_m), money1, str(auto_eq), str(up1), p.tool_level("mallet"), p.next_upgrade_cost("mallet"), str(p.loadout)])
	# 2) Слоты героя: 4 максимум. Купленный инструмент сам встаёт в свободный слот.
	p.record_peak(500)
	p.buy_tool("jetpack")
	p.money += 2000
	p.buy_tool("c4")
	var load_full := p.loadout.size()
	var eq_full := p.toggle_equip("c4")
	var un_drill := p.toggle_equip("drill")
	var eq_c4 := p.toggle_equip("c4")
	print("SHOP hero_slots=%d loadout_full=%d c4_auto_equipped=%s equip_when_full='%s' unequip_drill='%s' equip_c4='%s' final=%s" % [p.slots(), load_full, str(p.is_equipped("c4")), eq_full, un_drill, eq_c4, str(p.loadout)])
	# 3) Тоха: пик 800 + цена 2500, 6 слотов, при возврате к герою лоадаут урезается до 4.
	p.money = 20000
	p.record_peak(900)
	var unlocked_t := p.is_streamer_unlocked("tokha")
	var bought_t := p.buy_streamer("tokha")
	var selected_t := p.select_streamer("tokha")
	var slots_t := p.slots()
	p.buy_tool("pistol")
	p.buy_tool("rpg")
	var load_t := p.loadout.size()
	var eq_6 := p.is_equipped("rpg")
	var back_h := p.select_streamer("hero")
	var load_h := p.loadout.size()
	print("SHOP tokha unlocked=%s bought=%s selected=%s slots=%d auto_equip_rpg=%s loadout_with_6=%d %s; back_to_hero=%s loadout=%d %s" % [str(unlocked_t), str(bought_t), str(selected_t), slots_t, str(eq_6), load_t, str(p.loadout), str(back_h), load_h, str(p.loadout)])
	# 4) Сохранение/загрузка профиля.
	var test_path := "user://sb_test_profile.json"
	var saved := p.save_to_disk(test_path)
	var q := ProfileData.new()
	var loaded := q.load_from_disk(test_path)
	var same := loaded and q.money == p.money and q.peak_online == p.peak_online and q.owned_tools == p.owned_tools and q.selected_streamer == p.selected_streamer and q.tool_level("mallet") == p.tool_level("mallet") and q.loadout == p.loadout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	print("SHOP save=%s load=%s identical=%s money=%d peak=%d" % [str(saved), str(loaded), str(same), q.money, q.peak_online])
	# 5) UI магазина: две вкладки, сетка иконок, 3D-витрина, кнопки «КУПИТЬ»/«ПРОКАЧАТЬ» и «КУПИТЬ/ВЫБРАТЬ».
	profile.money = 1000
	profile.peak_online = 500
	profile.owned_tools = ["hammer", "drill"]
	profile.tool_levels = {}
	profile.loadout = ["hammer", "drill"]
	profile.owned_streamers = ["hero"]
	profile.selected_streamer = "hero"
	profile.ensure_loadout_valid()
	_open_shop()
	await get_tree().create_timer(0.45).timeout
	print("SHOP ui open tab=%s sel=%s name='%s' buy='%s' buy_disabled=%s upgrade='%s' upgrade_disabled=%s inv='%s' inv_disabled=%s preview=%s key='%s' tools=%d streamers=%d" % [
		_shop_tab, _shop_sel_tool, _shop_name_label.text, _shop_btn_buy.text, str(_shop_btn_buy.disabled), _shop_btn_upgrade.text, str(_shop_btn_upgrade.disabled),
		_shop_btn_inventory.text, str(_shop_btn_inventory.disabled), str(_shop_preview._mode), _shop_preview_key, _shop_tools_box.get_child_count(), _shop_streamers_box.get_child_count()])
	await _capture(out_dir + "/shop_tool_hammer.png")
	# Сетка из 11 инструментов в 3 колонки: все плитки внутри панели, не перекрываются, последняя кликабельна.
	var vp_rect := get_viewport().get_visible_rect()
	var shop_panel := shop_root.get_child(1).get_child(0) as Control
	var shop_rect: Rect2 = shop_panel.get_global_rect()
	var tiles_ok := true
	var prev_rect := Rect2()
	var tile_info: Array = []
	for i in _shop_tools_box.get_child_count():
		var tc: Control = _shop_tools_box.get_child(i)
		var tr := tc.get_global_rect()
		if not vp_rect.encloses(tr) or not shop_rect.grow(2.0).encloses(tr) or tr.size.x < 100.0 or tr.size.y < 70.0:
			tiles_ok = false
		if i % 3 != 0 and (tr.position.x < prev_rect.end.x - 0.5 or absf(tr.position.y - prev_rect.position.y) > 0.5):
			tiles_ok = false
		if i >= 3 and tr.position.y < prev_rect.position.y + 0.5 and i % 3 == 0:
			tiles_ok = false
		prev_rect = tr
		tile_info.append("%s:%d,%d %dx%d" % [str(tc.get("item_id")), int(tr.position.x), int(tr.position.y), int(tr.size.x), int(tr.size.y)])
	var last_tile: Control = _shop_tools_box.get_child(_shop_tools_box.get_child_count() - 1)
	print("SHOP ui grid cols=%d tiles=%d all_inside=%s visible=%s rows=%d first=%s last=%s" % [_shop_tools_box.columns, _shop_tools_box.get_child_count(), str(tiles_ok), str(_shop_tools_box.is_visible_in_tree()), int(ceil(_shop_tools_box.get_child_count() / 3.0)), str(tile_info[0]), str(tile_info[tile_info.size() - 1])])
	_mouse_click(last_tile.get_global_rect().get_center())
	await get_tree().create_timer(0.3).timeout
	var last_tool_id := str(ProfileData.TOOLS[ProfileData.TOOLS.size() - 1]["id"])
	var last_clicked: bool = _shop_sel_tool == last_tool_id
	if not last_clicked:
		_shop_pick_tool(last_tool_id)
		await get_tree().create_timer(0.3).timeout
	print("SHOP ui last_tool clicked=%s sel=%s name='%s' status='%s' preview_key='%s'" % [str(last_clicked), _shop_sel_tool, _shop_name_label.text, _shop_status_label.text, _shop_preview_key])
	# клик по иконке молотка (в оконном режиме — настоящий клик мышью, в headless — прямой вызов)
	_mouse_click((_shop_tools_box.get_child(2) as Control).get_global_rect().get_center())
	await get_tree().create_timer(0.25).timeout
	var click_selected_mallet := _shop_sel_tool == "mallet"
	if not click_selected_mallet:
		_shop_pick_tool("mallet")
	await get_tree().create_timer(0.55).timeout
	print("SHOP ui mallet clicked=%s sel=%s name='%s' status='%s' buy='%s' buy_disabled=%s upgrade='%s' upgrade_disabled=%s inv='%s' inv_disabled=%s preview=%s key='%s'" % [
		str(click_selected_mallet), _shop_sel_tool, _shop_name_label.text, _shop_status_label.text, _shop_btn_buy.text, str(_shop_btn_buy.disabled), _shop_btn_upgrade.text, str(_shop_btn_upgrade.disabled), _shop_btn_inventory.text, str(_shop_btn_inventory.disabled), str(_shop_preview._mode), _shop_preview_key])
	await _capture(out_dir + "/shop_tool_mallet.png")
	# 3D-витрина вращает инструмент на 360°: угол растёт со временем
	var a0: float = _shop_preview._angle
	await get_tree().create_timer(0.5).timeout
	var a1: float = _shop_preview._angle
	print("SHOP ui spin delta_deg=%.1f" % rad_to_deg(a1 - a0))
	# покупка через кнопку «КУПИТЬ»
	_shop_on_buy_pressed()
	await get_tree().create_timer(0.3).timeout
	print("SHOP ui after_buy owned=%s equipped=%s money=%d buy='%s' buy_disabled=%s upgrade='%s' upgrade_disabled=%s inv='%s' inv_disabled=%s icon_status='%s' status='%s'" % [
		str(profile.is_tool_owned("mallet")), str(profile.is_equipped("mallet")), profile.money, _shop_btn_buy.text, str(_shop_btn_buy.disabled), _shop_btn_upgrade.text, str(_shop_btn_upgrade.disabled), _shop_btn_inventory.text, str(_shop_btn_inventory.disabled), str((_shop_tools_box.get_child(2) as Control).get("status")), _shop_status_label.text])
	await _capture(out_dir + "/shop_tool_bought.png")
	# кнопка «УБРАТЬ ИЗ ИНВЕНТАРЯ»: молоток уходит из лоадаута, кнопка меняется на «ДОБАВИТЬ В ИНВЕНТАРЬ»
	_shop_on_inventory_pressed()
	await get_tree().create_timer(0.3).timeout
	print("SHOP ui after_remove equipped=%s loadout=%s status='%s' inv='%s' inv_disabled=%s icon='%s' upgrade_disabled=%s" % [
		str(profile.is_equipped("mallet")), str(profile.loadout), _shop_status_label.text, _shop_btn_inventory.text, str(_shop_btn_inventory.disabled), str((_shop_tools_box.get_child(2) as Control).get("status")), str(_shop_btn_upgrade.disabled)])
	await _capture(out_dir + "/shop_tool_removed.png")
	# и обратно в инвентарь
	_shop_on_inventory_pressed()
	await get_tree().create_timer(0.25).timeout
	print("SHOP ui after_add equipped=%s loadout=%s status='%s' inv='%s' inv_disabled=%s icon='%s'" % [
		str(profile.is_equipped("mallet")), str(profile.loadout), _shop_status_label.text, _shop_btn_inventory.text, str(_shop_btn_inventory.disabled), str((_shop_tools_box.get_child(2) as Control).get("status"))])
	# прокачка через кнопку «ПРОКАЧАТЬ»
	_shop_on_upgrade_pressed()
	await get_tree().create_timer(0.25).timeout
	print("SHOP ui after_upgrade lvl=%d money=%d upgrade='%s' upgrade_disabled=%s status='%s'" % [profile.tool_level("mallet"), profile.money, _shop_btn_upgrade.text, str(_shop_btn_upgrade.disabled), _shop_status_label.text])
	await _capture(out_dir + "/shop_tool_upgraded.png")
	# некупленный джетпак: «КУПИТЬ» доступна, «ПРОКАЧАТЬ» — нет
	_shop_pick_tool("jetpack")
	await get_tree().create_timer(0.45).timeout
	print("SHOP ui jetpack owned=%s buy='%s' buy_disabled=%s upgrade_disabled=%s inv='%s' inv_disabled=%s status='%s' preview_key='%s'" % [str(profile.is_tool_owned("jetpack")), _shop_btn_buy.text, str(_shop_btn_buy.disabled), str(_shop_btn_upgrade.disabled), _shop_btn_inventory.text, str(_shop_btn_inventory.disabled), _shop_status_label.text, _shop_preview_key])
	await _capture(out_dir + "/shop_tool_jetpack.png")
	# закрытый по пику инструмент (РПГ — пик 900)
	_shop_pick_tool("rpg")
	await get_tree().create_timer(0.3).timeout
	print("SHOP ui rpg locked buy='%s' buy_disabled=%s upgrade_disabled=%s inv_disabled=%s status='%s' icon_state='%s'" % [_shop_btn_buy.text, str(_shop_btn_buy.disabled), str(_shop_btn_upgrade.disabled), str(_shop_btn_inventory.disabled), _shop_status_label.text, str((_shop_tools_box.get_child(6) as Control).get("state"))])
	await _capture(out_dir + "/shop_tool_rpg_locked.png")
	# вкладка «СТРИМЕРЫ»
	_shop_set_tab("streamers")
	await get_tree().create_timer(0.45).timeout
	print("SHOP ui streamers tab=%s sel=%s name='%s' status='%s' btn='%s' btn_disabled=%s buy_visible=%s upgrade_visible=%s inv_visible=%s preview=%s key='%s' anim=%s" % [
		_shop_tab, _shop_sel_streamer, _shop_name_label.text, _shop_status_label.text, _shop_btn_streamer.text, str(_shop_btn_streamer.disabled), str(_shop_btn_buy.visible), str(_shop_btn_upgrade.visible), str(_shop_btn_inventory.visible), str(_shop_preview._mode), _shop_preview_key, str(_shop_preview._streamer.get_variant())])
	await _capture(out_dir + "/shop_streamers_hero.png")
	_shop_pick_streamer("tokha")
	await get_tree().create_timer(0.55).timeout
	print("SHOP ui tokha tab=%s name='%s' status='%s' btn='%s' btn_disabled=%s preview_key='%s'" % [_shop_tab, _shop_name_label.text, _shop_status_label.text, _shop_btn_streamer.text, str(_shop_btn_streamer.disabled), _shop_preview_key])
	await _capture(out_dir + "/shop_streamers_tokha_locked.png")
	# анимация стримера на витрине идёт (время модели меняется)
	var tt0: float = _shop_preview._streamer._t
	await get_tree().create_timer(0.3).timeout
	var tt1: float = _shop_preview._streamer._t
	print("SHOP ui streamer_anim ticks=%.2f head_y=%.3f" % [tt1 - tt0, _shop_preview._streamer._head.position.y])
	# пик вырос до 900 и денег хватает: кнопка «КУПИТЬ» активна
	profile.peak_online = 900
	profile.money = 3000
	_refresh_shop()
	await get_tree().create_timer(0.3).timeout
	print("SHOP ui tokha available status='%s' btn='%s' btn_disabled=%s" % [_shop_status_label.text, _shop_btn_streamer.text, str(_shop_btn_streamer.disabled)])
	await _capture(out_dir + "/shop_streamers_tokha.png")
	# покупка одним нажатием: покупаем и сразу выбираем
	_shop_on_streamer_pressed()
	await get_tree().create_timer(0.5).timeout
	print("SHOP ui after_buy_tokha owned=%s selected=%s money=%d slots=%d loadout=%s btn='%s' btn_disabled=%s hub_streamer='%s' model=%s" % [
		str(profile.is_streamer_owned("tokha")), profile.selected_streamer, profile.money, profile.slots(), str(profile.loadout), _shop_btn_streamer.text, str(_shop_btn_streamer.disabled), _hub_streamer_name.text, str(_menu_streamer._variant)])
	await _capture(out_dir + "/shop_streamers_tokha_selected.png")
	# обратно на героя — одна кнопка «ВЫБРАТЬ»
	_shop_pick_streamer("hero")
	await get_tree().create_timer(0.4).timeout
	var hero_btn_ok := _shop_btn_streamer.text == "ВЫБРАТЬ" and not _shop_btn_streamer.disabled
	_shop_on_streamer_pressed()
	await get_tree().create_timer(0.3).timeout
	print("SHOP ui back_to_hero btn_was_select=%s selected=%s slots=%d loadout=%d" % [str(hero_btn_ok), profile.selected_streamer, profile.slots(), profile.loadout.size()])
	# 6) Полный инвентарь: купленный, но не надетый инструмент нельзя добавить, пока все слоты заняты.
	_shop_set_tab("tools")
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.owned_streamers = ["hero", "tokha"]
	profile.peak_online = 2000
	profile.money = 5000
	profile.select_streamer("hero")
	profile.ensure_loadout_valid()
	_shop_pick_tool("c4")
	await get_tree().create_timer(0.4).timeout
	print("SHOP ui full_loadout slots=%d/%d c4_owned=%s c4_equipped=%s inv='%s' inv_disabled=%s status='%s' icon='%s'" % [profile.loadout.size(), profile.slots(), str(profile.is_tool_owned("c4")), str(profile.is_equipped("c4")), _shop_btn_inventory.text, str(_shop_btn_inventory.disabled), _shop_status_label.text, str((_shop_tools_box.get_child(4) as Control).get("status"))])
	await _capture(out_dir + "/shop_tool_full_loadout.png")
	# убираем дрель из инвентаря — слот освобождается, и C-4 можно добавить
	_shop_pick_tool("drill")
	await get_tree().create_timer(0.2).timeout
	var drill_remove_ready := _shop_btn_inventory.text == "УБРАТЬ ИЗ ИНВЕНТАРЯ" and not _shop_btn_inventory.disabled
	_shop_on_inventory_pressed()
	await get_tree().create_timer(0.25).timeout
	var freed := profile.loadout.size()
	_shop_pick_tool("c4")
	await get_tree().create_timer(0.35).timeout
	var c4_add_ready := _shop_btn_inventory.text == "ДОБАВИТЬ В ИНВЕНТАРЬ" and not _shop_btn_inventory.disabled
	_shop_on_inventory_pressed()
	await get_tree().create_timer(0.25).timeout
	print("SHOP ui freed_slot drill_remove_ready=%s loadout_after_remove=%d c4_add_ready=%s after_add c4_equipped=%s loadout=%s inv='%s' inv_disabled=%s status='%s'" % [str(drill_remove_ready), freed, str(c4_add_ready), str(profile.is_equipped("c4")), str(profile.loadout), _shop_btn_inventory.text, str(_shop_btn_inventory.disabled), _shop_status_label.text])
	await _capture(out_dir + "/shop_tool_full_loadout_added.png")
	_close_shop()

func _autotest_tokha(out_dir: String) -> void:
	profile.money = 20000
	profile.peak_online = 1000
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	var bought := profile.buy_streamer("tokha")
	var selected := profile.select_streamer("tokha")
	profile.loadout = ["hammer", "drill", "jetpack", "c4", "mallet", "pistol"]
	profile.ensure_loadout_valid()
	_show_menu()
	await get_tree().create_timer(0.55).timeout
	await _capture(out_dir + "/hub_tokha.png")
	print("TOKHA hub bought=%s selected=%s model=%s slots=%d traits='%s'" % [str(bought), str(selected), _menu_streamer._variant, profile.slots(), _hub_streamer_traits.text])
	_start_round()
	stream._donation_timer = 999.0
	stream._ambient_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	print("TOKHA stream start streamer=%s streamer_id=%s slots=%d tools=%s speed_mult=%.2f jump_mult=%.2f destr=%.2f donation_mult=%.2f stream.mult=%.1f" % [profile.selected_streamer, player.streamer_id, player.tool_view.tools.size(), str(player.tool_view.tools), player.speed_mult, player.jump_mult, player.destruction_mult, profile.donation_mult(), stream.donation_mult])
	# Скорость на открытой дороге (должна быть 0.65 от 4.9 ≈ 3.19).
	player.global_position = Vector3(-10.0, 0.08, 25.0)
	player.velocity = Vector3.ZERO
	player.yaw = -PI * 0.5
	player.rotation.y = player.yaw
	await get_tree().create_timer(0.3).timeout
	_key_event(KEY_W, true)
	await get_tree().create_timer(1.7).timeout
	var v_tokha := _hspeed()
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.4).timeout
	# Прыжок (должен быть 0.8 от 6.2 ≈ 4.96).
	_key_event(KEY_SPACE, true)
	var jump_vy := 0.0
	for i in 7:
		await get_tree().physics_frame
		jump_vy = maxf(jump_vy, player.velocity.y)
	_key_event(KEY_SPACE, false)
	await get_tree().create_timer(0.5).timeout
	# Разрушаемость: один удар кувалдой по стене.
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.75).timeout
	_aim_at(Vector3(-2.0, 0.1, 6.9), Vector3(-2.0, 1.3, 5.0))
	await get_tree().create_timer(0.35).timeout
	var before_d := world.voxel.destroyed_cells_total
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.42).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.3).timeout
	var tokha_hit := world.voxel.destroyed_cells_total - before_d
	# Донат ×2 и сообщения Тохи в чате.
	stream._spawn_donation()
	await get_tree().create_timer(0.35).timeout
	var d: Dictionary = stream.active_donation
	for i in 16:
		stream._context_line(["проверка"])
	var tokha_lines := 0
	for m in stream.chat_messages:
		if StreamManager.TOKHA_LINES.has(str(m.get("text", ""))):
			tokha_lines += 1
	await get_tree().create_timer(0.35).timeout
	await _capture(out_dir + "/tokha_game.png")
	print("TOKHA speed=%.2f jump_vy=%.2f hammer_hit_voxels=%d donation_amount=%d (mult %.1f) msg='%s' pic='%s' tokha_chat_lines=%d" % [v_tokha, jump_vy, tokha_hit, int(d.get("amount", 0)), stream.donation_mult, str(d.get("message", "")), str(d.get("pic_name", "")), tokha_lines])
	player.tool_view.select_slot(5)
	await get_tree().create_timer(0.85).timeout
	await _capture(out_dir + "/tokha_pistol.png")
	print("TOKHA slot5 tool=%s state=%s slots_visible=%d" % [player.tool_view.current_tool, player.tool_view.get_state(), _visible_slot_count()])
	# Смерть за Тоху: при виде от третьего лица появляется именно моделька Тохи.
	player.take_damage(999.0, "fall", player.global_position)
	await get_tree().create_timer(1.45).timeout
	await _capture(out_dir + "/tokha_death.png")
	var rg := player._ragdoll
	print("TOKHA death dead=%s state=%d ragdoll=%s variant=%s parts=%d cam3p=%s" % [str(player.dead), state, str(rg != null and is_instance_valid(rg)), rg.get_variant() if rg != null else "none", rg._parts.size() if rg != null else 0, str(player._death_cam != null and player._death_cam.current)])


func _visible_slot_count() -> int:
	var n := 0
	for s in hud._slots:
		if s.visible:
			n += 1
	return n


func _autotest_tools(out_dir: String) -> void:
	profile.money = 20000
	profile.peak_online = 5000
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["mallet", "pistol", "rpg", "laser", "hammer", "drill"]
	profile.ensure_loadout_valid()
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	print("TOOLS loadout=%s slots=%d" % [str(player.tool_view.tools), player.tool_view.tools.size()])
	# --- ПИСТОЛЕТ ПО МЕБЕЛИ (обеденный стол в гостиной, пока цел) ---
	player.tool_view.select_slot(1)
	await get_tree().create_timer(0.8).timeout
	_aim_at(Vector3(-0.3, 0.56, 2.2), Vector3(2.9, 0.7, 2.2))
	await get_tree().create_timer(0.35).timeout
	var dbg_hit := player._raycast(32.0)
	var props_before := _count_props()
	for i in 3:
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.3).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/tool_pistol_prop.png")
	print("TOOLS pistol_prop hit=%s props_before=%d props_after=%d destroyed=%d" % [str(dbg_hit.get("collider", null)), props_before, _count_props(), props_before - _count_props()])
	# --- МОЛОТОК ---
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.75).timeout
	_aim_at(Vector3(-2.0, 0.1, 6.9), Vector3(-2.0, 1.3, 5.0))
	await get_tree().create_timer(0.35).timeout
	var d0 := world.voxel.destroyed_cells_total
	for i in 3:
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.2).timeout
		if i == 0:
			await _capture(out_dir + "/tool_mallet.png")
		await get_tree().create_timer(0.26).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.12).timeout
	await get_tree().create_timer(0.3).timeout
	var d1 := world.voxel.destroyed_cells_total
	print("TOOLS mallet hits=3 voxels=%d" % (d1 - d0))
	# --- ПИСТОЛЕТ ПО СТЕНЕ ---
	player.tool_view.select_slot(1)
	await get_tree().create_timer(0.8).timeout
	_aim_at(Vector3(1.4, 0.1, 6.9), Vector3(1.4, 1.3, 5.0))
	await get_tree().create_timer(0.35).timeout
	var d2 := world.voxel.destroyed_cells_total
	for i in 3:
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.11).timeout
		if i == 0:
			await _capture(out_dir + "/tool_pistol.png")
		await get_tree().create_timer(0.24).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.14).timeout
	await get_tree().create_timer(0.25).timeout
	var d3 := world.voxel.destroyed_cells_total
	print("TOOLS pistol shots=3 voxels=%d" % (d3 - d2))
	# --- РПГ ---
	player.tool_view.select_slot(2)
	await get_tree().create_timer(1.0).timeout
	_aim_at(Vector3(-3.6, 0.1, 9.8), Vector3(-3.6, 1.4, 5.0))
	await get_tree().create_timer(0.35).timeout
	var d4 := world.voxel.destroyed_cells_total
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.25).timeout
	await _capture(out_dir + "/tool_rpg_fire.png")
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/tool_rpg_boom.png")
	await get_tree().create_timer(1.0).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.3).timeout
	var d5 := world.voxel.destroyed_cells_total
	print("TOOLS rpg rockets_air=%d voxels=%d dyn=%d hp=%.0f" % [world._rockets.size(), d5 - d4, world.voxel.get_dynamic_count(), player.health])
	# --- ЛАЗЕР ---
	player.tool_view.select_slot(3)
	await get_tree().create_timer(0.9).timeout
	_aim_at(Vector3(2.6, 0.1, 6.9), Vector3(2.6, 1.25, 5.0))
	await get_tree().create_timer(0.35).timeout
	var d6 := world.voxel.destroyed_cells_total
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.5).timeout
	await _capture(out_dir + "/tool_laser.png")
	await get_tree().create_timer(0.8).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.3).timeout
	var d7 := world.voxel.destroyed_cells_total
	print("TOOLS laser hold=1.3s voxels=%d beam_visible_after=%s" % [d7 - d6, str(player.tool_view._laser_beam.visible)])


func _autotest_balance(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	player.global_position = Vector3(8.0, 0.1, 14.5)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.3).timeout
	var house_before := world.voxel.destroyed_house
	var cells_before := world.voxel.destroyed_cells_total
	var ok1 := world.place_c4(Vector3(-2.5, 1.1, 4.985), Vector3(0, 0, 1), null)
	var n1 := world.detonate_all_c4()
	await get_tree().create_timer(1.3).timeout
	var dh1 := world.voxel.destroyed_house - house_before
	var dc1 := world.voxel.destroyed_cells_total - cells_before
	house_before = world.voxel.destroyed_house
	cells_before = world.voxel.destroyed_cells_total
	var ok2 := world.place_c4(Vector3(2.5, 1.1, 4.985), Vector3(0, 0, 1), null)
	var n2 := world.detonate_all_c4()
	await get_tree().create_timer(1.3).timeout
	var dh2 := world.voxel.destroyed_house - house_before
	var dc2 := world.voxel.destroyed_cells_total - cells_before
	var total_house: int = world.voxel.total_house
	print("BALANCE c4_radius=%.2f power=%.1f placed=%s/%s detonated=%d/%d per_charge_house_voxels=%d,%d (%.2f%%, %.2f%% of house) total_house=%d two_charges=%.2f%% raw_progress=%.2f%% progress_bar=%.1f%% destroyed_cells=%d+%d hp=%.0f fires=%d" % [
		GameWorld.C4_RADIUS, GameWorld.C4_POWER, str(ok1), str(ok2), n1, n2,
		dh1, dh2, 100.0 * float(dh1) / float(total_house), 100.0 * float(dh2) / float(total_house), total_house,
		100.0 * float(dh1 + dh2) / float(total_house), 100.0 * world.voxel.get_raw_damage_ratio(), 100.0 * world.voxel.get_progress(),
		dc1, dc2, player.health, world.voxel.fires.size()])
	player.global_position = Vector3(0.0, 0.1, 11.0)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.3).timeout
	_aim_at(Vector3(0.0, 0.1, 11.2), Vector3(-2.5, 1.2, 5.0))
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/balance_c4_holes.png")


## Считает статические воксели в областях [lo, hi], которые не примыкают гранями ни к земле,
## ни к вокселям за пределами области (то есть «висят в воздухе»). Должно быть 0.
func _count_floating_static(vw: VoxelWorld, lo: Vector3i, hi: Vector3i) -> int:
	var box: Dictionary = {}
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				var c := Vector3i(x, y, z)
				if vw.cells.has(c):
					box[c] = true
	var seen: Dictionary = {}
	var floating := 0
	for start_key in box.keys():
		var start: Vector3i = start_key
		if seen.has(start):
			continue
		seen[start] = true
		var comp: Array = [start]
		var anchored := false
		var qh := 0
		while qh < comp.size():
			var cur: Vector3i = comp[qh]
			qh += 1
			if cur.y <= 0:
				anchored = true
			for dd in VoxelWorld.DIRS:
				var n: Vector3i = cur + dd
				if box.has(n):
					if not seen.has(n):
						seen[n] = true
						comp.append(n)
				elif vw.cells.has(n):
					anchored = true
		if not anchored:
			floating += comp.size()
	return floating


func _autotest_floaters(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.6).timeout
	var vw: VoxelWorld = world.voxel
	# 1) Одиночный воксель в воздухе: локальная проверка отрывает его и роняет.
	var p1 := Vector3i(420, 30, 420)
	vw.set_cell_fine(p1, VoxelMaterials.Mat.BRICK)
	var dyn0 := vw.get_dynamic_count()
	var n1 := vw._sweep_region(p1, p1, 5)
	vw._rebuild_dirty()
	var rb1_ok := false
	for rec in vw.dynamic_records:
		var rb = rec["rb"]
		if is_instance_valid(rb) and bool(rb.get_meta("floater", false)):
			rb1_ok = true
	print("FLOAT isolated detached=%d still_static=%s dynamic_delta=%d floater_body=%s" % [n1, str(vw.cells.has(p1)), vw.get_dynamic_count() - dyn0, str(rb1_ok)])
	# 2) Столбик, прикреплённый гранями к земле, не отрывается.
	var g := Vector3i(430, 0, 430)
	vw.set_cell_fine(g, VoxelMaterials.Mat.BRICK)
	vw.set_cell_fine(g + Vector3i(0, 1, 0), VoxelMaterials.Mat.BRICK)
	var n2 := vw._sweep_region(g, g + Vector3i(0, 2, 0), 5)
	print("FLOAT grounded detached=%d kept=%s" % [n2, str(vw.cells.has(g) and vw.cells.has(g + Vector3i(0, 1, 0)))])
	# 3) Кубик, касающийся земли только ребром/углом (не гранью), не прикреплён — падает.
	var d0 := Vector3i(440, 0, 440)
	vw.set_cell_fine(d0, VoxelMaterials.Mat.BRICK)
	vw.set_cell_fine(d0 + Vector3i(1, 1, 0), VoxelMaterials.Mat.BRICK)
	var n3 := vw._sweep_region(d0 + Vector3i(1, 1, 0), d0 + Vector3i(1, 1, 0), 5)
	vw._rebuild_dirty()
	print("FLOAT diagonal detached=%d lower_kept=%s upper_static=%s" % [n3, str(vw.cells.has(d0)), str(vw.cells.has(d0 + Vector3i(1, 1, 0)))])
	# 4) Реальная кирпичная стенка 1×1×0.5 м (2×3×1 блока) на земле вдали от карты:
	#    бьём кувалдой несколько раз и проверяем, что в воздухе не осталось ни одного статического вокселя.
	var base := Vector3i(470, 0, 470)
	for gx in 2:
		for gy in 3:
			vw.set_cell(Vector3i(base.x + gx, base.y + gy, base.z), VoxelMaterials.Mat.BRICK)
	vw.queue_support_check()
	await get_tree().create_timer(0.35).timeout
	var dyn_before := vw.get_dynamic_count()
	var floater_edges: Array[Vector3i] = [
		Vector3i(base.x * 4 + 4, 8, base.z * 4 + 2),
		Vector3i(base.x * 4 + 1, 11, base.z * 4 + 2),
		Vector3i(base.x * 4 + 7, 10, base.z * 4 + 2),
		Vector3i(base.x * 4 + 3, 6, base.z * 4 + 2),
		Vector3i(base.x * 4 + 6, 5, base.z * 4 + 2),
	]
	var removed_hits := 0
	for cell_hit in floater_edges:
		var wpos: Vector3 = vw.to_global(vw.cell_center_local(cell_hit))
		removed_hits += vw.break_sphere(wpos + Vector3(0, 0, -0.35), 0.42, "hammer", 0.28, false, false)
		await get_tree().physics_frame
	await get_tree().create_timer(0.9).timeout
	var lo := Vector3i(base.x * 4 - 10, 0, base.z * 4 - 10)
	var hi := Vector3i(base.x * 4 + 8 + 10, 12 + 10, base.z * 4 + 4 + 10)
	var floating_left := _count_floating_static(vw, lo, hi)
	var floater_bodies := 0
	for rec in vw.dynamic_records:
		var rb2 = rec["rb"]
		if is_instance_valid(rb2) and bool(rb2.get_meta("floater", false)):
			floater_bodies += 1
	print("FLOAT wall hits_removed=%d floating_left=%d floater_bodies=%d dyn_total=%d" % [removed_hits, floating_left, floater_bodies, vw.get_dynamic_count() - dyn_before])


## Резка объёмом (carve_impact / carve_bore): избирательность по твёрдости и проникновение.
## На синтетических стенах 2×2×1 м вдали от карты: одинаковый удар кувалдой и выстрел пистолета.
func _autotest_carve(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	var vw: VoxelWorld = world.voxel
	var mats := {
		"plaster": VoxelMaterials.Mat.PLASTER,
		"wood": VoxelMaterials.Mat.WOOD,
		"brick": VoxelMaterials.Mat.BRICK,
		"concrete": VoxelMaterials.Mat.CONCRETE,
		"stone": VoxelMaterials.Mat.STONE,
	}
	var idx := 0
	var fronts := {}
	for key in mats.keys():
		var bx := 200 + idx * 8
		var bz := 200
		for x in range(bx, bx + 4):
			for y in range(0, 4):
				for z in range(bz, bz + 2):
					vw.set_cell(Vector3i(x, y, z), int(mats[key]))
					vw._mark_block_dirty_chunks(Vector3i(x, y, z))
		# Центр передней грани стены (локальные координаты: z = bz*0.5 — наружная плоскость).
		fronts[key] = Vector3(bx * 0.5 + 1.0, 1.0, bz * 0.5)
		idx += 1
	vw._rebuild_dirty()
	await get_tree().create_timer(0.25).timeout
	# 1) Кувалда: сфера радиуса 0.42 м, сила 2.6, бюджет 330 Дж.
	var line_impact := "CARVE impact hammer(330J):"
	for key in mats.keys():
		var fp: Vector3 = fronts[key]
		var c0 := vw.destroyed_cells_total
		var center := vw.to_global(fp + Vector3(0, 0, 0.16))
		vw.carve_impact(center, 0.42, "hammer", 0.28, 2.6, 330.0, 1.35, false, true)
		line_impact += " %s=%d" % [key, vw.destroyed_cells_total - c0]
	print(line_impact)
	# 2) Пистолетный выстрел: луч с проникновением (энергия и радиус из профиля инструмента), стена толщиной 1 м.
	var fwd_g := (vw.global_transform.basis * Vector3(0, 0, 1)).normalized()
	var line_bore := "CARVE bore pistol:"
	for key in mats.keys():
		var fp2: Vector3 = fronts[key] + Vector3(0.55, -0.35, 0)
		var c0 := vw.destroyed_cells_total
		vw.carve_tool_bore(vw.to_global(fp2 + Vector3(0, 0, -0.03)), fwd_g, 2.0, 0.16, "pistol", 1.0, 1.0, false, true)
		line_bore += " %s=%d(depth=%.2f)" % [key, vw.destroyed_cells_total - c0, float(vw.last_carve.get("depth", 0.0))]
	print(line_bore)
	# 3) Лазер: 10 тиков подряд тем же лучом (каждый тик углубляет канал).
	var line_laser := "CARVE laser 10 ticks:"
	for key in mats.keys():
		var fp3: Vector3 = fronts[key] + Vector3(-0.55, 0.3, 0.35)
		var c0 := vw.destroyed_cells_total
		var max_depth := 0.0
		for i in 10:
			vw.carve_tool_bore(vw.to_global(fp3 + Vector3(0, 0, -0.02)), fwd_g, 2.0, 0.18, "laser", 1.0, 1.0, false, true)
			max_depth = maxf(max_depth, float(vw.last_carve.get("depth", 0.0)))
		line_laser += " %s=%d(depth=%.2f)" % [key, vw.destroyed_cells_total - c0, max_depth]
	print(line_laser)
	print("CARVE cells_left=%d" % vw.cells.size())


## Контактное разрушение: тяжёлый бетонный куб 1×1×1 м падает с 3 м на кирпичный постамент 1×1×2 м.
## Обломок должен раскрошить верх статики, расколоться сам и запустить каскад обломков.
func _autotest_contact(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	var vw: VoxelWorld = world.voxel
	# 1) Кирпичный постамент: блоки 100..101 по X и Z (локально 50..51 м), высота 4 блока (2 м).
	var px := 100
	var pz := 100
	for bx in range(px, px + 2):
		for bz in range(pz, pz + 2):
			for by in 4:
				vw.set_cell(Vector3i(bx, by, bz), VoxelMaterials.Mat.BRICK)
				vw._mark_block_dirty_chunks(Vector3i(bx, by, bz))
	vw._rebuild_dirty()
	await get_tree().create_timer(0.3).timeout
	var before_cells := vw.cells.size()
	var before_events := vw.contact_events
	var before_carved := vw.contact_static_cells
	var pillar_before := _count_cells_xz(vw, 400, 408, 0, 16)
	# 2) Куб 1×1×1 м из бетона (512 вокселей, 104 кг) с нижней гранью на высоте 5 м.
	var cube := {}
	for cx in range(400, 408):
		for cy in range(40, 48):
			for cz in range(400, 408):
				cube[Vector3i(cx, cy, cz)] = VoxelMaterials.Mat.CONCRETE
	# Камера игрока — на постамент (локальные 50.5, 2.5, 50.5 → глобальные координаты).
	var look_center := vw.to_global(Vector3(50.5, 2.5, 50.5))
	_aim_at(look_center + Vector3(0.0, -1.6, -7.2), look_center + Vector3(0.0, 0.1, 0.0))
	await get_tree().create_timer(0.3).timeout
	var rb := vw._spawn_dynamic(cube, Vector3.ZERO, Vector3.ZERO, false)
	print("CONTACT spawn ok=%s cube=%d pillar_before=%d mass=%.1f view=%s" % [str(rb != null), cube.size(), pillar_before, rb.mass if rb != null else 0.0, str(look_center)])
	for step_i in 30:
		await get_tree().create_timer(0.1).timeout
		if step_i == 5:
			await _capture(out_dir + "/contact_impact.png")
		elif step_i == 7:
			await _capture(out_dir + "/contact_crack.png")
	await _capture(out_dir + "/contact_after.png")
	var pillar_after := _count_cells_xz(vw, 400, 408, 0, 16)
	var sizes: Array = []
	var centers: Array = []
	for rec in vw.dynamic_records:
		var b = rec["rb"]
		if is_instance_valid(b) and b.has_meta("cluster_cells"):
			sizes.append((b.get_meta("cluster_cells") as Dictionary).size())
			centers.append(str(b.global_position.snapped(Vector3(0.1, 0.1, 0.1))))
	print("CONTACT centers=%s" % str(centers))
	print("CONTACT events=%d carved_static=%d pillar=%d->%d cells_delta=%d dyn=%d sizes=%s last_dv=%.1f last_pt=%s" % [
		vw.contact_events - before_events, vw.contact_static_cells - before_carved, pillar_before, pillar_after,
		before_cells - vw.cells.size(), vw.get_dynamic_count(), str(sizes),
		float(vw.last_contact.get("dv", 0.0)), str(vw.last_contact.get("point", Vector3.ZERO)),
	])
	print("CONTACT contact_last_other=%s total_dyn_cells=%d" % [str(vw.last_contact.get("other", "?")), _sum_cluster_sizes(vw)])


## Визуальные эффекты разрушения: дым, пыль, сыпь из пролома, огонь, взрыв и контактные удары.
## Проверяет, что события доходят до DestructionFx, пулы наполняются и через несколько секунд гаснут.
func _autotest_fx(_out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	var vw: VoxelWorld = world.voxel
	var fx: DestructionFx = world._dfx
	var ok := fx != null
	if fx == null:
		print("FX ok=false reason=no_fx_node")
		return
	print("FX start caps=%d/%d/%d quality=%d mult=%.2f" % [fx._puff_limit(), fx._bit_limit(), fx._glow_limit(), Gfx.quality, Gfx.particle_mult()])
	# 1) Штукатурная стена 2×4×1 м: удар кувалдой → облако пыли и осыпание из-под потолка пролома.
	for bx in range(100, 104):
		for by in range(0, 8):
			for bz in range(100, 102):
				vw.set_cell(Vector3i(bx, by, bz), VoxelMaterials.Mat.PLASTER)
				vw._mark_block_dirty_chunks(Vector3i(bx, by, bz))
	vw._rebuild_dirty()
	await get_tree().create_timer(0.2).timeout
	fx.reset_stats()
	var hit_w := vw.to_global(Vector3(101.0 * 0.5 + 0.16, 2.0, 50.0))
	_aim_at(vw.to_global(Vector3(50.5, 0.05, 46.8)), hit_w)
	await get_tree().create_timer(0.2).timeout
	var hit_n := vw.carve_tool_impact(hit_w, 0.42, "hammer", 0.28, 1.0, 1.0, true, true)
	await get_tree().create_timer(0.12).timeout
	await _capture(_out_dir + "/fx_carve_dust.png")
	var c1 := fx.active_counts()
	print("FX carve: removed=%d puffs=%d bits=%d trickles=%d streams=%d" % [hit_n, fx.stat_puffs_spawned, fx.stat_bits_spawned, fx.stat_trickles, int(c1["streams"])])
	var carve_ok: bool = hit_n > 0 and fx.stat_puffs_spawned > 0 and fx.stat_trickles > 0 and int(c1["streams"]) > 0
	# 2) Деревянная стена и взрыв рядом: вспышка, дым, обломки, поджог → дым и угольки над огнём.
	for bx in range(110, 114):
		for by in range(0, 6):
			for bz in range(100, 102):
				vw.set_cell(Vector3i(bx, by, bz), VoxelMaterials.Mat.WOOD)
				vw._mark_block_dirty_chunks(Vector3i(bx, by, bz))
	vw._rebuild_dirty()
	await get_tree().create_timer(0.45).timeout
	await _capture(_out_dir + "/fx_carve_trickle.png")
	var p2 := fx.stat_puffs_spawned
	var g2 := fx.stat_glows_spawned
	var blast_w := vw.to_global(Vector3(54.75, 2.2, 50.6))
	_aim_at(vw.to_global(Vector3(52.7, 0.05, 47.6)), blast_w + Vector3(0.0, 0.2, 0.0))
	await get_tree().create_timer(0.2).timeout
	vw.explode(blast_w, 1.0, 3.0, "rpg")
	await get_tree().create_timer(0.18).timeout
	await _capture(_out_dir + "/fx_explosion.png")
	await get_tree().create_timer(0.82).timeout
	await _capture(_out_dir + "/fx_fire.png")
	var c3 := fx.active_counts()
	var fires_n: int = vw.fires.size()
	print("FX blast+fire: explosions=%d puffs_delta=%d glows_delta=%d fires=%d live_puffs=%d live_glows=%d streams=%d smolders=%d" % [fx.stat_explosions, fx.stat_puffs_spawned - p2, fx.stat_glows_spawned - g2, fires_n, int(c3["puffs"]), int(c3["glows"]), int(c3["streams"]), int(c3["smolders"])])
	var blast_ok: bool = fx.stat_explosions > 0 and (fx.stat_puffs_spawned - p2) > 0 and fires_n > 0 and int(c3["glows"]) > 0
	# 3) Контактные события: трещина и удар о землю → пыль и крошка.
	var p3 := fx.stat_puffs_spawned
	var b3 := fx.stat_bits_spawned
	var cp := vw.to_global(Vector3(56.0, 0.1, 54.0))
	Events.contact_fx.emit(cp, Vector3.UP, {VoxelMaterials.Mat.CONCRETE: 8}, 60.0, "ground", [])
	Events.contact_fx.emit(cp + Vector3(0.0, 0.6, 0.0), Vector3.RIGHT, {VoxelMaterials.Mat.CONCRETE: 8}, 60.0, "crack", [cp, cp + Vector3(0.2, 0.1, 0.0), cp + Vector3(0.4, 0.05, 0.1)])
	await get_tree().create_timer(0.1).timeout
	print("FX contact: puffs_delta=%d bits_delta=%d" % [fx.stat_puffs_spawned - p3, fx.stat_bits_spawned - b3])
	var contact_ok: bool = fx.stat_puffs_spawned - p3 > 0 and fx.stat_bits_spawned - b3 > 0
	# 4) Гасим огонь и ждём: пулы должны опустеть (эффекты не копятся бесконечно).
	# Ждём по реальному времени до 14 с: в оконном режиме кадры реже, а симуляция идёт по delta кадра.
	vw.fires.clear()
	var waited := 0.0
	while waited < 14.0:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
		var cur := fx.active_counts()
		if int(cur["puffs"]) == 0 and int(cur["bits"]) == 0 and int(cur["glows"]) == 0 and int(cur["streams"]) == 0 and int(cur["smolders"]) == 0:
			break
	var fin := fx.active_counts()
	var idle_ok: bool = int(fin["puffs"]) == 0 and int(fin["bits"]) == 0 and int(fin["glows"]) == 0 and int(fin["streams"]) == 0 and int(fin["smolders"]) == 0
	print("FX after: live=%s" % str(fin))
	var total_ok := ok and carve_ok and blast_ok and contact_ok and idle_ok
	print("FX ok=%s carve=%s blast_fire=%s contact=%s idle=%s totals puffs=%d bits=%d glows=%d events=%d" % [str(total_ok), str(carve_ok), str(blast_ok), str(contact_ok), str(idle_ok), fx.stat_puffs_spawned, fx.stat_bits_spawned, fx.stat_glows_spawned, fx.stat_events])


## Пиксельные прицелы: у каждого инструмента свой рисунок. Проверяет, что HUD переключает прицел
## вместе с выбранным слотом (и анимацию у дрели/пилы/термореза/C-4/лазера); в оконном режиме
## сохраняет по скриншоту cross_<id>.png (в центре кадра — сам прицел).
func _autotest_cross(_out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	var tv: ToolView = player.tool_view
	tv.set_tools(["hammer", "mallet", "drill", "pistol", "rpg", "laser", "chainsaw", "jack", "thermite", "c4"], true)
	player.global_position = Vector3(-1.2, 0.06, 11.6)
	player.velocity = Vector3.ZERO
	player.yaw = 0.1
	player.pitch = 0.02
	player.rotation.y = 0.1
	# Даём стартовому тосту «клип в копилку» погаснуть, чтобы он не перекрывал центр кадра.
	await get_tree().create_timer(3.4).timeout
	var ok := true
	var line := "CROSS"
	for i in tv.tools.size():
		var id: String = str(tv.tools[i])
		tv.select_slot(i)
		await get_tree().create_timer(0.62).timeout
		var ch: GameHud.HudCrosshair = hud._crosshair
		var tool_ok: bool = ch.tool == id
		var anim_ok: bool = ch.is_animated() == (id == "drill" or id == "chainsaw" or id == "thermite" or id == "c4" or id == "laser")
		ok = ok and tool_ok and anim_ok
		line += " %s=%s" % [id, "ok" if (tool_ok and anim_ok) else ("tool=" + str(ch.tool))]
		await _capture(_out_dir + "/cross_" + id + ".png")
	print(line)
	print("CROSS ok=%s tools=%d visible=%s" % [str(ok), tv.tools.size(), str(hud.visible)])


## Песочница SandBox: Строитель, все 11 инструментов 3/3 без лимита слотов, без стрима/чата/донатов/клипов;
## прямоугольник инвентаря (~2.5 слота) с меню всех инструментов; меню на I; ползунки характеристик;
## скорость времени; noclip; запись момента (снимок мира) и полёт в noclip внутри записанного момента.
func _autotest_sandbox(_out_dir: String) -> void:
	_start_round("sandbox")
	var chat_before := stream.chat_messages.size()
	stream._donation_timer = 0.1
	stream._vote_timer = 0.1
	stream._event_timer = 0.1
	await get_tree().create_timer(1.6).timeout
	var vw: VoxelWorld = world.voxel
	# Профиль не должен меняться от песочницы.
	var prof_before: Array = [profile.money, profile.peak_online, profile.selected_streamer, Array(profile.loadout), Array(profile.owned_tools), profile.tool_levels.duplicate(true)]
	var all_lvl3 := true
	for tid in player.tool_view.tools:
		if player.tool_level(str(tid)) != 3:
			all_lvl3 = false
	var no_stream: bool = not stream.active and stream.chat_messages.size() == chat_before and stream.money == 0 and stream.active_donation.is_empty() and stream.clips == 0 and not stream.vote_active
	var start_ok: bool = _sandbox_mode and state == State.PLAYING and player.streamer_id == "builder" and player.tool_view.tools.size() == ProfileData.all_tool_ids().size() and all_lvl3 and no_stream and not hud.visible and sandbox_ui.visible
	print("SANDBOX start mode=%s streamer=%s tools=%d all_lvl3=%s no_stream=%s chat_delta=%d hud=%s sandbox_ui=%s ok=%s" % [str(_sandbox_mode), player.streamer_id, player.tool_view.tools.size(), str(all_lvl3), str(no_stream), stream.chat_messages.size() - chat_before, str(hud.visible), str(sandbox_ui.visible), str(start_ok)])
	await _capture(_out_dir + "/sandbox_play.png")

	# Инвентарь: прямоугольник ~2.5 слота (72 px слот → ~180 px) с текущим прокачанным инструментом.
	var rect_sz: Vector2 = sandbox_ui._inventory_btn.size
	var rect_ok: bool = sandbox_ui._inventory_btn.visible and rect_sz.x >= 170.0 and rect_sz.x <= 200.0 and sandbox_ui._inv_name.text == "КУВАЛДА" and sandbox_ui._inv_sub.text.find("3/3") >= 0
	print("SANDBOX inventory rect=%s name='%s' sub='%s' ok=%s" % [str(rect_sz.snapped(Vector2(0.1, 0.1))), sandbox_ui._inv_name.text, sandbox_ui._inv_sub.text, str(rect_ok)])

	# Клавиша I открывает меню (курсор виден, управление игроком снято), справа — все 11 инструментов.
	_key_event(KEY_I, true)
	_key_event(KEY_I, false)
	await get_tree().create_timer(0.2).timeout
	var i_ok: bool = sandbox_ui.is_menu_open() and sandbox_ui._menu_root.visible and sandbox_ui._tools_panel.visible and not player.controls_enabled and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and sandbox_ui._tool_entries.size() == ProfileData.all_tool_ids().size()
	print("SANDBOX key_I menu=%s tools_open=%s controls=%s mouse_visible=%s tool_entries=%d ok=%s" % [str(sandbox_ui.is_menu_open()), str(sandbox_ui._tools_panel.visible), str(player.controls_enabled), str(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE), sandbox_ui._tool_entries.size(), str(i_ok)])
	await _capture(_out_dir + "/sandbox_menu.png")

	# Клик по прямоугольнику инвентаря открывает/закрывает меню инструментов справа.
	sandbox_ui._inventory_btn.pressed.emit()
	await get_tree().process_frame
	var flyout_closed: bool = not sandbox_ui._tools_panel.visible
	sandbox_ui._inventory_btn.pressed.emit()
	await get_tree().process_frame
	var flyout_open: bool = sandbox_ui._tools_panel.visible
	print("SANDBOX inventory_click closed=%s reopened=%s ok=%s" % [str(flyout_closed), str(flyout_open), str(flyout_closed and flyout_open)])

	# Выбор инструмента из меню: лазер (слот 7) — экипируется, меню закрывается, возвращается управление.
	sandbox_ui._pick_tool(7)
	await get_tree().create_timer(0.7).timeout
	var tool_after := str(player.tool_view.current_tool)
	var captured_ok: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"
	var pick_ok: bool = tool_after == "laser" and sandbox_ui._inv_name.text == "ЛАЗЕР" and not sandbox_ui.is_menu_open() and player.controls_enabled and captured_ok
	print("SANDBOX pick_tool slot7 current=%s inv='%s' menu_open=%s controls=%s ok=%s" % [tool_after, sandbox_ui._inv_name.text, str(sandbox_ui.is_menu_open()), str(player.controls_enabled), str(pick_ok)])

	# Ползунки характеристик.
	_key_event(KEY_I, true)
	_key_event(KEY_I, false)
	await get_tree().create_timer(0.2).timeout
	var s_speed: HSlider = sandbox_ui._sliders["speed_mult"]
	var s_jump: HSlider = sandbox_ui._sliders["jump_mult"]
	var s_destr: HSlider = sandbox_ui._sliders["destruction_mult"]
	var s_expl: HSlider = sandbox_ui._sliders["explosive_mult"]
	var s_hp: HSlider = sandbox_ui._sliders["max_health"]
	s_speed.value = 1.5
	s_jump.value = 1.4
	s_destr.value = 2.0
	s_expl.value = 0.5
	s_hp.value = 300.0
	await get_tree().process_frame
	await get_tree().process_frame
	var stats_ok: bool = is_equal_approx(player.speed_mult, 1.5) and is_equal_approx(player.jump_mult, 1.4) and is_equal_approx(player.destruction_mult, 2.0) and is_equal_approx(player.explosive_mult, 0.5) and int(player.max_health) == 300 and is_equal_approx(player.health, 300.0)
	var hammer_power: float = player.tool_power("hammer")
	var c4_ok: bool = is_equal_approx(world.c4_radius_mult, player.tool_power("c4", 0.12) * 0.5) and is_equal_approx(world.c4_power_mult, (1.0 + 0.1 * 2.0) * 0.5)
	print("SANDBOX sliders speed=%.2f jump=%.2f destr=%.2f expl=%.2f hp=%d/%.0f hammer_power=%.2f c4_r=%.2f c4_ok=%s ok=%s" % [player.speed_mult, player.jump_mult, player.destruction_mult, player.explosive_mult, int(player.health), player.max_health, hammer_power, world.c4_radius_mult, str(c4_ok), str(stats_ok and c4_ok)])

	# Скорость времени.
	var ts: HSlider = sandbox_ui._time_slider
	ts.value = 0.5
	await get_tree().process_frame
	var time_ok: bool = is_equal_approx(Engine.time_scale, 0.5) and sandbox_ui._time_label.text == "×0.50"
	ts.value = 1.0
	await get_tree().process_frame
	print("SANDBOX time_scale=%.2f label='%s' ok=%s" % [Engine.time_scale, sandbox_ui._time_label.text, str(time_ok)])
	sandbox_ui.close_menu()
	await get_tree().create_timer(0.15).timeout

	# Noclip: полёт сквозь стены (коллизия выключена, Space поднимает, гравитация не тянет).
	_key_event(KEY_N, true)
	_key_event(KEY_N, false)
	await get_tree().process_frame
	var y0 := player.global_position.y
	_key_event(KEY_SPACE, true)
	await get_tree().create_timer(0.35).timeout
	_key_event(KEY_SPACE, false)
	await get_tree().process_frame
	var y1 := player.global_position.y
	var noclip_ok: bool = player.noclip and player._col.disabled and (y1 - y0) > 1.0
	_key_event(KEY_N, true)
	_key_event(KEY_N, false)
	await get_tree().process_frame
	var noclip_off_ok: bool = not player.noclip and not player._col.disabled
	print("SANDBOX noclip rise=%.2f on_ok=%s off_ok=%s" % [y1 - y0, str(noclip_ok), str(noclip_off_ok)])

	# Готовим отличимый от свежей карты мир: тестовая штукатурная стена + удар кувалдой.
	for bx in range(200, 202):
		for by in range(0, 4):
			for bz in range(200, 202):
				vw.set_cell(Vector3i(bx, by, bz), VoxelMaterials.Mat.PLASTER)
				vw._mark_block_dirty_chunks(Vector3i(bx, by, bz))
	vw._rebuild_dirty()
	var wall_w := vw.to_global(Vector3(100.25, 1.0, 100.0))
	vw.carve_tool_impact(wall_w, 0.42, "hammer", 0.28, 1.0, 1.0, false, true)
	await get_tree().process_frame
	var carved_cells := vw.cells.size()
	var carved_destroyed := vw.destroyed_cells_total

	# Запись момента по F2 (снимок мира на диск) + карточка в списке моментов.
	_key_event(KEY_F2, true)
	_key_event(KEY_F2, false)
	await get_tree().create_timer(0.3).timeout
	var base := _last_moment_base
	var dir_path := ProjectSettings.globalize_path(SANDBOX_MOMENT_DIR)
	var files_ok: bool = base != "" and FileAccess.file_exists(dir_path.path_join(base + ".sbm")) and FileAccess.file_exists(dir_path.path_join(base + ".json"))
	var size_kb := 0
	if files_ok:
		size_kb = int(FileAccess.get_file_as_bytes(dir_path.path_join(base + ".sbm")).size() / 1024)
	print("SANDBOX moment_record base=%s files=%s size_kb=%d carved_cells=%d carved_destroyed=%d" % [base, str(files_ok), size_kb, carved_cells, carved_destroyed])
	await _capture(_out_dir + "/sandbox_after_record.png")

	# Открываем момент из списка в меню (свежая запись — первая карточка).
	_key_event(KEY_I, true)
	_key_event(KEY_I, false)
	await get_tree().create_timer(0.2).timeout
	sandbox_ui.refresh_moments()
	await get_tree().process_frame
	var cards := sandbox_ui._moments_list.get_children()
	var card_ok: bool = cards.size() > 0 and str((cards[0] as Control).get_meta("file", "")) == base + ".sbm"
	if card_ok:
		(cards[0] as Button).pressed.emit()
	await get_tree().create_timer(0.5).timeout
	var vw2: VoxelWorld = world.voxel
	var view_ok: bool = card_ok and _moment_view and sandbox_ui.is_view_mode() and player.noclip and player.camera_only and world.process_mode == Node.PROCESS_MODE_DISABLED and vw2.cells.size() == carved_cells and vw2.destroyed_cells_total == carved_destroyed and player._col.disabled
	print("SANDBOX moment_view card=%s view=%s noclip=%s camera_only=%s frozen=%s cells=%d/%d destroyed=%d/%d ok=%s" % [str(card_ok), str(_moment_view), str(player.noclip), str(player.camera_only), str(world.process_mode == Node.PROCESS_MODE_DISABLED), vw2.cells.size(), carved_cells, vw2.destroyed_cells_total, carved_destroyed, str(view_ok)])
	# В записанном моменте летаем в noclip (Space поднимает сквозь перекрытия).
	var my0 := player.global_position.y
	_key_event(KEY_SPACE, true)
	await get_tree().create_timer(0.3).timeout
	_key_event(KEY_SPACE, false)
	await get_tree().process_frame
	var flew := player.global_position.y - my0
	print("SANDBOX moment_fly rise=%.2f ok=%s" % [flew, str(flew > 0.8)])
	await _capture(_out_dir + "/sandbox_moment_noclip.png")

	# Выход из момента по ESC — возвращаемся в живое состояние песочницы (со сломанной стеной и ползунками).
	_key_event(KEY_ESCAPE, true)
	_key_event(KEY_ESCAPE, false)
	await get_tree().create_timer(0.5).timeout
	var back_ok: bool = _sandbox_mode and not _moment_view and not sandbox_ui.is_view_mode() and player != null and not player.noclip and not player.camera_only and world.process_mode != Node.PROCESS_MODE_DISABLED and world.voxel.cells.size() == carved_cells and int(player.max_health) == 300 and is_equal_approx(player.speed_mult, 1.5)
	if not back_ok:
		print("SANDBOX back_dbg mode=%s mview=%s uiview=%s noclip=%s camonly=%s wpm=%d cells=%d/%d hp=%d speed=%.2f" % [str(_sandbox_mode), str(_moment_view), str(sandbox_ui.is_view_mode()), str(player.noclip if player != null else true), str(player.camera_only if player != null else true), world.process_mode, world.voxel.cells.size(), carved_cells, int(player.max_health) if player != null else -1, player.speed_mult if player != null else -1.0])
	print("SANDBOX moment_exit back=%s ok=%s" % [str(back_ok), str(back_ok)])

	# Пауза в песочнице: без строк про донаты/контракт, без кнопки «ЗАВЕРШИТЬ СТРИМ».
	_pause_game()
	await get_tree().process_frame
	await get_tree().process_frame
	var pause_ok: bool = state == State.PAUSED and _pause_end_button != null and not _pause_end_button.visible and _pause_back_button != null and _pause_back_button.text == "В ХАБ" and _pause_info.text.find("ПЕСОЧНИЦА") >= 0 and _pause_info.text.find("ДОНАТЫ В ЭФИРЕ") < 0 and not sandbox_ui.visible
	await _capture(_out_dir + "/sandbox_pause.png")
	_resume_game()
	await get_tree().process_frame
	var resume_ok: bool = state == State.PLAYING and sandbox_ui.visible and not hud.visible
	print("SANDBOX pause ok=%s resume_ok=%s" % [str(pause_ok), str(resume_ok)])

	# Смерть Строителя: ragdoll «builder» (белая фигура в каске), без стрима/штрафов; «ЗАНОВО» возвращает песочницу с ползунками.
	player.take_damage(99999.0, "fall")
	await get_tree().create_timer(0.4).timeout
	var rag_var := "нет"
	var rag_ok := false
	if player != null and player._ragdoll != null and is_instance_valid(player._ragdoll):
		rag_var = str(player._ragdoll.get_variant())
	rag_ok = state == State.DEAD and dead_root.visible and rag_var == "builder" and _death_title.text == "СТРОИТЕЛЬ УПАЛ" and not sandbox_ui.visible and not stream.active
	print("SANDBOX death title='%s' ragdoll=%s ok=%s" % [_death_title.text, rag_var, str(rag_ok)])
	_restart_round()
	await get_tree().create_timer(0.45).timeout
	var restart_ok: bool = _sandbox_mode and state == State.PLAYING and player != null and player.streamer_id == "builder" and player.tool_view.tools.size() == ProfileData.all_tool_ids().size() and int(player.max_health) == 300 and is_equal_approx(player.speed_mult, 1.5) and sandbox_ui.visible and not sandbox_ui.is_view_mode() and not hud.visible and not stream.active
	print("SANDBOX restart_after_death ok=%s streamer=%s tools=%d max_hp=%d speed=%.2f" % [str(restart_ok), player.streamer_id, player.tool_view.tools.size(), int(player.max_health), player.speed_mult])

	# Выход в хаб: профиль не тронут, таймскейл сброшен, стрим-интерфейс так и не включался.
	_return_to_menu()
	await get_tree().create_timer(0.35).timeout
	var prof_after: Array = [profile.money, profile.peak_online, profile.selected_streamer, Array(profile.loadout), Array(profile.owned_tools), profile.tool_levels.duplicate(true)]
	var profile_ok: bool = str(prof_before) == str(prof_after)
	var exit_ok: bool = state == State.MENU and not _sandbox_mode and not sandbox_ui.visible and not hud.visible and not stream.active and is_equal_approx(Engine.time_scale, 1.0)
	print("SANDBOX exit profile_same=%s menu_ok=%s money=%d peak=%d streamer=%s time_scale=%.2f" % [str(profile_ok), str(exit_ok), profile.money, profile.peak_online, profile.selected_streamer, Engine.time_scale])

	# Убираем тестовую запись, чтобы не копить моменты в профиле пользователя.
	for ext in [".sbm", ".json", ".png"]:
		var fp := dir_path.path_join(base + ext)
		if base != "" and FileAccess.file_exists(fp):
			DirAccess.remove_absolute(fp)

	var ok: bool = start_ok and rect_ok and i_ok and flyout_closed and flyout_open and pick_ok and stats_ok and c4_ok and time_ok and noclip_ok and noclip_off_ok and files_ok and card_ok and view_ok and flew > 0.8 and back_ok and pause_ok and resume_ok and rag_ok and restart_ok and profile_ok and exit_ok
	print("SANDBOX ok=%s" % str(ok))


## Этапы 1, 3, 4: полная таблица свойств материалов (трение/упругость/трещина),
## связность 0.25 м (узлы 2×2×2 вокселя) и составные коллайдеры обломков (жадные боксы).
func _autotest_materials(_out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.6).timeout
	var vw: VoxelWorld = world.voxel

	# --- Этап 1: полная таблица свойств материала ---
	var mat_ids: Array = [
		VoxelMaterials.Mat.BRICK, VoxelMaterials.Mat.PLASTER, VoxelMaterials.Mat.WOOD, VoxelMaterials.Mat.ROOF,
		VoxelMaterials.Mat.CONCRETE, VoxelMaterials.Mat.WOOD_DARK, VoxelMaterials.Mat.LEAVES, VoxelMaterials.Mat.BARK,
		VoxelMaterials.Mat.FENCE, VoxelMaterials.Mat.WALLPAPER, VoxelMaterials.Mat.STONE, VoxelMaterials.Mat.GLASS,
		VoxelMaterials.Mat.BRICK_DARK, VoxelMaterials.Mat.DECK, VoxelMaterials.Mat.TILE, VoxelMaterials.Mat.CHAR,
		VoxelMaterials.Mat.FABRIC_BLUE, VoxelMaterials.Mat.FABRIC_CREAM, VoxelMaterials.Mat.FABRIC_TEAL, VoxelMaterials.Mat.LEATHER_TAN,
	]
	var req := ["id", "name", "mass", "break_factor", "hardness", "toughness", "crack", "friction", "bounce", "flammable", "burn", "base", "dust"]
	var table_ok := true
	for m in mat_ids:
		var pp: Dictionary = VoxelMaterials.props(int(m))
		for k in req:
			if not pp.has(k):
				table_ok = false
		var fr := float(pp.get("friction", -1.0))
		var bo := float(pp.get("bounce", -1.0))
		var cr := float(pp.get("crack", -1.0))
		if fr < 0.3 or fr > 0.95 or bo < 0.0 or bo > 0.3 or cr <= 0.0:
			table_ok = false
		if not is_equal_approx(VoxelMaterials.crack_cost(int(m)), VoxelMaterials.toughness(int(m)) * VoxelMaterials.crack_resist(int(m))):
			table_ok = false
		if str(pp.get("name", "")) == "":
			table_ok = false
	var pb: Dictionary = VoxelMaterials.props(VoxelMaterials.Mat.BRICK)
	var pg: Dictionary = VoxelMaterials.props(VoxelMaterials.Mat.GLASS)
	print("MAT table count=%d ok=%s brick(mass=%.1f hard=%.2f tough=%.1f crack=%.2f fr=%.2f bo=%.2f fire=%.2f) glass(hard=%.2f tough=%.1f crack=%.2f fr=%.2f bo=%.2f)" % [
		mat_ids.size(), str(table_ok), float(pb["mass"]), float(pb["hardness"]), float(pb["toughness"]), float(pb["crack"]), float(pb["friction"]), float(pb["bounce"]), float(pb["flammable"]),
		float(pg["hardness"]), float(pg["toughness"]), float(pg["crack"]), float(pg["friction"]), float(pg["bounce"])])

	# Трещина с одинаковым бюджетом 60 Дж в кубе 6×6×6: стекло и дерево трескаются легче бетона.
	var crack_counts := {}
	for m in [VoxelMaterials.Mat.GLASS, VoxelMaterials.Mat.WOOD, VoxelMaterials.Mat.BRICK, VoxelMaterials.Mat.CONCRETE]:
		var cube := {}
		for x in 6:
			for y in 6:
				for z in 6:
					cube[Vector3i(x, y, z)] = int(m)
		# Точка плоскости — в локальных метрах (как cell_center_local): центр куба 6×6×6 клеток.
		var cut: Dictionary = vw._crack_plane_cut(cube, Vector3(3.0, 4.0, 3.0) * VoxelWorld.CELL, Vector3(0.0, 0.0, 1.0), 60.0)
		crack_counts[int(m)] = (cut["cells"] as Array).size()
	var crack_ok: bool = int(crack_counts[VoxelMaterials.Mat.GLASS]) > int(crack_counts[VoxelMaterials.Mat.WOOD]) and int(crack_counts[VoxelMaterials.Mat.WOOD]) >= int(crack_counts[VoxelMaterials.Mat.BRICK]) and int(crack_counts[VoxelMaterials.Mat.BRICK]) > int(crack_counts[VoxelMaterials.Mat.CONCRETE]) and int(crack_counts[VoxelMaterials.Mat.CONCRETE]) > 0
	print("MAT crack60 glass=%d wood=%d brick=%d concrete=%d ok=%s" % [
		int(crack_counts[VoxelMaterials.Mat.GLASS]), int(crack_counts[VoxelMaterials.Mat.WOOD]),
		int(crack_counts[VoxelMaterials.Mat.BRICK]), int(crack_counts[VoxelMaterials.Mat.CONCRETE]), str(crack_ok)])

	# Полная проверка опоры дома 2 на узлах 0.25 м: не должна ничего отрывать (и замеряем время).
	var sup_t0 := Time.get_ticks_msec()
	var sup_cells := vw.cells.size()
	await vw._check_support()
	var sup_ms := Time.get_ticks_msec() - sup_t0
	var sup_t1 := Time.get_ticks_msec()
	await vw._check_support()
	var sup_ms2 := Time.get_ticks_msec() - sup_t1
	var sup_ok: bool = vw.cells.size() == sup_cells and vw.get_dynamic_count() == 0
	print("MAT support_check house2 nodes=%d ms=%d warm_ms=%d stable=%s" % [vw.block_counts.size(), sup_ms, sup_ms2, str(sup_ok)])

	# --- Отдельные тестовые миры (далеко от карты), чтобы не мешать дому ---
	var tvw := VoxelWorld.new()
	tvw.name = "MatTestVoxel"
	tvw.position = Vector3(1500.0, 60.0, 1500.0)
	add_child(tvw)
	await get_tree().process_frame
	# Физический материал обломков: стекло vs бетон vs смесь (средневзвешенное по массе вокселей).
	var glass_cluster := {}
	for x in 2:
		for y in 2:
			for z in 2:
				glass_cluster[Vector3i(x, y, z)] = VoxelMaterials.Mat.GLASS
	var rb_g := tvw._spawn_dynamic(glass_cluster, Vector3.ZERO, Vector3.ZERO, false)
	rb_g.freeze = true
	var pmg: PhysicsMaterial = rb_g.physics_material_override
	var pm_ok: bool = pmg != null and is_equal_approx(pmg.friction, VoxelMaterials.friction(VoxelMaterials.Mat.GLASS)) and is_equal_approx(pmg.bounce, VoxelMaterials.bounce(VoxelMaterials.Mat.GLASS))
	var mix_cluster := {}
	for x in 2:
		for y in 2:
			for z in 2:
				mix_cluster[Vector3i(x, y, z + 4)] = VoxelMaterials.Mat.GLASS if x == 0 else VoxelMaterials.Mat.CONCRETE
	var rb_m := tvw._spawn_dynamic(mix_cluster, Vector3.ZERO, Vector3.ZERO, false)
	rb_m.freeze = true
	var pmm: PhysicsMaterial = rb_m.physics_material_override
	# Смесь 4 клетки стекла + 4 клетки бетона: средневзвешенное по массе (бетон намного тяжелее).
	var m_glass := VoxelMaterials.fine_mass(VoxelMaterials.Mat.GLASS)
	var m_conc := VoxelMaterials.fine_mass(VoxelMaterials.Mat.CONCRETE)
	var wg := 4.0 * m_glass / (4.0 * (m_glass + m_conc))
	var wc := 4.0 * m_conc / (4.0 * (m_glass + m_conc))
	var exp_fr := wg * VoxelMaterials.friction(VoxelMaterials.Mat.GLASS) + wc * VoxelMaterials.friction(VoxelMaterials.Mat.CONCRETE)
	var exp_bo := wg * VoxelMaterials.bounce(VoxelMaterials.Mat.GLASS) + wc * VoxelMaterials.bounce(VoxelMaterials.Mat.CONCRETE)
	var mix_ok: bool = pmm != null and is_equal_approx(pmm.friction, exp_fr) and is_equal_approx(pmm.bounce, exp_bo)
	print("MAT physics debris glass(fr=%.2f bo=%.2f) mix(fr=%.2f bo=%.2f exp=%.2f/%.2f) ok=%s" % [
		pmg.friction if pmg != null else -1.0, pmg.bounce if pmg != null else -1.0,
		pmm.friction if pmm != null else -1.0, pmm.bounce if pmm != null else -1.0, exp_fr, exp_bo, str(pm_ok and mix_ok)])

	# --- Этап 4: составные коллайдеры ---
	# L-образный кусок из 3 клеток в одном блоке 0.5 м: новый коллайдер — 2 бокса ровно на 3 клетки (объём 3·CELL³).
	var lcells := {Vector3i(10, 10, 10): VoxelMaterials.Mat.CONCRETE, Vector3i(11, 10, 10): VoxelMaterials.Mat.CONCRETE, Vector3i(10, 10, 11): VoxelMaterials.Mat.CONCRETE}
	var lboxes: Array = tvw._cluster_collider_boxes(lcells)
	var lvol := 0
	var lcovered := {}
	for b in lboxes:
		var la: Array = b
		lvol += (int(la[1]) - int(la[0]) + 1) * (int(la[3]) - int(la[2]) + 1) * (int(la[5]) - int(la[4]) + 1)
		for x in range(int(la[0]), int(la[1]) + 1):
			for y in range(int(la[2]), int(la[3]) + 1):
				for z in range(int(la[4]), int(la[5]) + 1):
					lcovered[Vector3i(x, y, z)] = true
	var l_ok: bool = lboxes.size() == 2 and lvol == 3 and lcovered.size() == 3 and lcovered.has(Vector3i(10, 10, 10)) and lcovered.has(Vector3i(11, 10, 10)) and lcovered.has(Vector3i(10, 10, 11))
	var rb_l := tvw._spawn_dynamic(lcells.duplicate(), Vector3.ZERO, Vector3.ZERO, false)
	rb_l.freeze = true
	var l_shapes: Array = []
	for ch in rb_l.get_children():
		if ch is CollisionShape3D:
			l_shapes.append(ch)
	var l_vol_world := 0.0
	var l_shapes_ok: bool = l_shapes.size() == 2
	for s in l_shapes:
		var bs := (s as CollisionShape3D).shape as BoxShape3D
		if bs == null:
			l_shapes_ok = false
		else:
			l_vol_world += bs.size.x * bs.size.y * bs.size.z
	l_shapes_ok = l_shapes_ok and is_equal_approx(l_vol_world, 3.0 * pow(VoxelWorld.CELL, 3.0))
	# Полный блок 4×4×4 → один бокс; шахматка 4×4×4 (32 отдельных вокселя) → 32 бокса; большая шахматка 8×8×8 (256) → запасной вариант ≤ 48 боксов, покрывающих все клетки.
	var full_blk := {}
	for x in 4:
		for y in 4:
			for z in 4:
				full_blk[Vector3i(20 + x, 10 + y, 10 + z)] = VoxelMaterials.Mat.CONCRETE
	var full_boxes: Array = tvw._cluster_collider_boxes(full_blk)
	var chk4 := {}
	for x in 4:
		for y in 4:
			for z in 4:
				if (x + y + z) % 2 == 0:
					chk4[Vector3i(30 + x, 10 + y, 10 + z)] = VoxelMaterials.Mat.CONCRETE
	var chk4_boxes: Array = tvw._cluster_collider_boxes(chk4)
	var chk8 := {}
	for x in 8:
		for y in 8:
			for z in 8:
				if (x + y + z) % 2 == 0:
					chk8[Vector3i(40 + x, 10 + y, 10 + z)] = VoxelMaterials.Mat.CONCRETE
	var chk8_boxes: Array = tvw._cluster_collider_boxes(chk8)
	var chk8_cov := {}
	for b in chk8_boxes:
		var ca: Array = b
		for x in range(int(ca[0]), int(ca[1]) + 1):
			for y in range(int(ca[2]), int(ca[3]) + 1):
				for z in range(int(ca[4]), int(ca[5]) + 1):
					chk8_cov[Vector3i(x, y, z)] = true
	var chk8_all := true
	for ck in chk8.keys():
		if not chk8_cov.has(ck):
			chk8_all = false
	var boxes_ok: bool = full_boxes.size() == 1 and chk4_boxes.size() == 32 and chk8_boxes.size() <= VoxelWorld.MAX_CLUSTER_BOXES and chk8_all
	print("MAT compound_collider l3=%d boxes(lvol=%d) shapes=%d vol=%.4f full=%d chk4=%d chk8=%d(covered=%s) ok=%s" % [
		lboxes.size(), lvol, l_shapes.size(), l_vol_world, full_boxes.size(), chk4_boxes.size(), chk8_boxes.size(), str(chk8_all), str(l_ok and l_shapes_ok and boxes_ok)])

	# --- Этап 3: связность 0.25 м ---
	var gvw := VoxelWorld.new()
	gvw.name = "LinkTestVoxel"
	gvw.position = Vector3(1800.0, 60.0, 1800.0)
	add_child(gvw)
	await get_tree().process_frame
	# Восемь клеток 2×2×2 в одном блоке 0.5 м — один узел 0.25 м; ещё восемь в соседней половине того же блока — второй узел.
	for x in range(0, 2):
		for y in range(0, 2):
			for z in range(0, 2):
				gvw.set_cell_fine(Vector3i(x, y, z), VoxelMaterials.Mat.PLASTER)
	var n1 := gvw.block_counts.size()
	var c1 := int(gvw.block_counts.get(Vector3i(0, 0, 0), 0))
	for x in range(2, 4):
		for y in range(0, 2):
			for z in range(0, 2):
				gvw.set_cell_fine(Vector3i(x, y, z), VoxelMaterials.Mat.PLASTER)
	var n2 := gvw.block_counts.size()
	var c2a := int(gvw.block_counts.get(Vector3i(0, 0, 0), 0))
	var c2b := int(gvw.block_counts.get(Vector3i(1, 0, 0), 0))
	var node_ok: bool = VoxelWorld.LINK_SUB == 2 and n1 == 1 and c1 == 8 and n2 == 2 and c2a == 8 and c2b == 8
	print("MAT link_nodes sub=%d before=%d(%d cells) after=%d(%d,%d cells) ok=%s" % [VoxelWorld.LINK_SUB, n1, c1, n2, c2a, c2b, str(node_ok)])

	# Устойчивый выступ: колонна 0.5 м и балка 2 м (выступ 1.5 м) — стоит.
	gvw.cells.clear()
	gvw.clear_support_graph()
	for y in range(0, 6):
		gvw.set_cell(Vector3i(0, y, 0), VoxelMaterials.Mat.CONCRETE)
	for dx in range(0, 4):
		gvw.set_cell(Vector3i(dx, 6, 0), VoxelMaterials.Mat.CONCRETE)
	await gvw._check_support()
	var bal_ok: bool = gvw.cells.size() == (6 + 4) * 64 and gvw.get_dynamic_count() == 0
	var bal_count := gvw.cells.size()
	var bal_dyn := gvw.get_dynamic_count()

	# Тонкий выступ 0.25 м: колонна 2×2 клетки (0.25 м) высотой 1 м, балка 1.25 м (выступ 1.0 м).
	# Узлы 0.25 м дают перевес (ЦМ 1.11 узла от опоры > запас 1.0) — балка опрокидывается и падает;
	# старая сетка 0.5 м (ЦМ 0.44 блока ≤ запас 0.5) считала бы такой выступ устойчивым.
	gvw.cells.clear()
	gvw.clear_support_graph()
	for y in range(0, 8):
		for x in range(0, 2):
			for z in range(0, 2):
				gvw.set_cell_fine(Vector3i(x, y, z), VoxelMaterials.Mat.CONCRETE)
	for x in range(0, 10):
		for y in range(8, 10):
			for z in range(0, 2):
				gvw.set_cell_fine(Vector3i(x, y, z), VoxelMaterials.Mat.CONCRETE)
	var thin_nodes := gvw.block_counts.size()
	await gvw._check_support()
	var thin_ok: bool = thin_nodes == 9 and gvw.cells.is_empty() and gvw.get_dynamic_count() >= 1
	print("MAT connectivity balanced cells=%d dyn=%d ok=%s | thin_overhang nodes=%d cells_left=%d dyn=%d ok=%s" % [bal_count, bal_dyn, str(bal_ok), thin_nodes, gvw.cells.size(), gvw.get_dynamic_count(), str(thin_ok)])

	# Немедленный отрыв: колонна 0.5 м (блоки y 0..5) + шапка 1.5×1.5 м (блоки y 6); вырезаем блок y 2 —
	# верхушка должна упасть прямо в вызове _immediate_detach_after_cut, без ожидания кадров и _check_support.
	gvw.cells.clear()
	gvw.clear_support_graph()
	for y in range(0, 6):
		gvw.set_cell(Vector3i(0, y, 0), VoxelMaterials.Mat.CONCRETE)
	for dx in range(0, 3):
		for dz in range(0, 3):
			gvw.set_cell(Vector3i(dx, 6, dz), VoxelMaterials.Mat.CONCRETE)
	var cut_cells: Array = []
	for x in range(0, 4):
		for y in range(8, 12):
			for z in range(0, 4):
				var cc0 := Vector3i(x, y, z)
				if gvw.cells.has(cc0):
					gvw.cells.erase(cc0)
					gvw._dec_link(cc0)
					cut_cells.append(cc0)
	var dyn_before := gvw.get_dynamic_count()
	var det := gvw._immediate_detach_after_cut(cut_cells)
	var dyn_after := gvw.get_dynamic_count()
	var upper_left := 0
	for bx in range(0, 3):
		for by in range(3, 7):
			for bz in range(0, 3):
				if gvw.cells.has(Vector3i(bx * 4, by * 4, bz * 4)):
					upper_left += 1
	var probe_ok: bool = det == 768 and dyn_after > dyn_before and upper_left == 0
	print("MAT immediate_detach detached=%d dyn=%d->%d upper_left=%d ok=%s" % [det, dyn_before, dyn_after, upper_left, str(probe_ok)])

	tvw.queue_free()
	gvw.queue_free()
	var all_ok: bool = table_ok and crack_ok and pm_ok and mix_ok and l_ok and l_shapes_ok and boxes_ok and node_ok and bal_ok and thin_ok and sup_ok and probe_ok
	print("MAT ok=%s table=%s crack=%s debris_physics=%s colliders=%s link_nodes=%s connectivity=%s house_stable=%s immediate_detach=%s" % [
		str(all_ok), str(table_ok), str(crack_ok), str(pm_ok and mix_ok), str(l_ok and l_shapes_ok and boxes_ok), str(node_ok), str(bal_ok and thin_ok), str(sup_ok), str(probe_ok)])


func _count_cells_xz(vw: VoxelWorld, x0: int, x1: int, y0: int, y1: int) -> int:
	var n := 0
	for x in range(x0, x1):
		for y in range(y0, y1):
			for z in range(x0, x1):
				if vw.cells.has(Vector3i(x, y, z)):
					n += 1
	return n


func _sum_cluster_sizes(vw: VoxelWorld) -> int:
	var n := 0
	for rec in vw.dynamic_records:
		var b = rec["rb"]
		if is_instance_valid(b) and b.has_meta("cluster_cells"):
			n += (b.get_meta("cluster_cells") as Dictionary).size()
	return n


func _world_stats(label: String) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	await get_tree().process_frame
	await get_tree().process_frame
	var t1 := Time.get_ticks_msec()
	var vw: VoxelWorld = world.target_voxel()
	if vw == null:
		vw = world.voxel
	var props := _count_props()
	var cs := 0
	var dcs := 0
	for ch in get_tree().root.find_children("*", "CollisionShape3D", true, false):
		if ch is CollisionShape3D and (ch as CollisionShape3D).shape is ConcavePolygonShape3D:
			var sh := (ch as CollisionShape3D).shape as ConcavePolygonShape3D
			cs += sh.get_faces().size()
	print("STATS[%s] cells=%d house=%d chunks=%d props=%d faces=%d frame_ms=%d destroyed=%d dyn=%d boosts=%d" % [label, vw.cells.size(), vw.total_house, vw.chunk_nodes.size(), props, cs, t1 - t0, vw.destroyed_house, vw.get_dynamic_count(), world.get_boost_count()])
	return {"cells": vw.cells.size(), "house": vw.total_house, "chunks": vw.chunk_nodes.size(), "props": props, "faces": cs, "destroyed": vw.destroyed_house, "dyn": vw.get_dynamic_count(), "boosts": world.get_boost_count()}


var _post_draw_count := 0


func _on_frame_post_draw() -> void:
	_post_draw_count += 1


## Ждёт указанное число физических тактов (не зависит от реального времени и загрузки ПК).
func _wait_phys(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


## Визуальный автотест окружения: время суток, небо/луна/облака, воксельная земля, фоновые кварталы.
func _autotest_env(out_dir: String) -> void:
	var wanted := OS.get_environment("SB_ENV_MAPS")
	var maps: Array = ["house2", "house3", "factory", "tower", "office", "warehouse", "manor", "boeing", "tutorial"] if wanted == "" else Array(wanted.split(",", false))
	var views := {
		"house2": [Vector3(17.0, 8.5, 27.0), Vector3(0.0, 3.0, 2.0), 64.0],
		"house3": [Vector3(23.0, 31.0, 36.0), Vector3(0.0, 6.0, 0.0), 64.0],
		"factory": [Vector3(22.0, 11.0, 29.0), Vector3(0.0, 4.0, 1.0), 64.0],
		"tower": [Vector3(27.0, 15.0, 39.0), Vector3(0.0, 12.0, 0.0), 68.0],
		"office": [Vector3(22.0, 10.0, 29.0), Vector3(0.0, 4.0, 2.0), 64.0],
		"warehouse": [Vector3(21.0, 9.0, 27.0), Vector3(0.0, 3.0, 2.0), 64.0],
		"manor": [Vector3(22.0, 10.0, 29.0), Vector3(0.0, 4.0, 1.0), 64.0],
		"boeing": [Vector3(-28.0, 10.0, 38.0), Vector3(2.0, 3.0, -4.0), 64.0],
		"tutorial": [Vector3(11.0, 6.0, 17.0), Vector3(0.0, 2.0, 0.0), 62.0],
	}
	for mid in maps:
		var map_name := str(mid)
		_load_world(map_name)
		await get_tree().process_frame
		await get_tree().process_frame
		if map_name == "house2":
			for spec in [[7.2, "morning"], [13.0, "day"], [18.0, "evening"], [23.0, "night"]]:
				world.set_sandbox_time(float(spec[0]))
				await get_tree().process_frame
				await get_tree().process_frame
				var v: Array = views["house2"]
				await _boeing_showcase_shot(out_dir + "/env_house2_%s.png" % str(spec[1]), v[0], v[1], float(v[2]))
		else:
			world.set_sandbox_time(world.default_day_hour())
			await get_tree().process_frame
			await get_tree().process_frame
			var v2: Array = views.get(map_name, views["house2"])
			await _boeing_showcase_shot(out_dir + "/env_%s.png" % map_name, v2[0], v2[1], float(v2[2]))
		print("ENV shot map=%s hour=%.1f clouds=%d surroundings=%s glow=%s" % [map_name, world._sandbox_time_hour, world._clouds.size(), str(world.get_node_or_null("Surroundings") != null), str(world.get_node_or_null("SurroundingsGlow") != null)])


func _focus_desc(fo: Control) -> String:
	if fo == null:
		return "none"
	var s := str(fo.get_class())
	var iid = fo.get("item_id")
	if iid != null and str(iid) != "":
		s += "(" + str(iid) + ")"
	if fo is Button:
		var bt := str((fo as Button).text)
		if bt != "":
			s += "[" + bt.substr(0, 18) + "]"
	elif fo is HSlider:
		s += "(" + str(fo.name) + "=" + str((fo as HSlider).value) + ")"
	elif fo is CheckButton:
		s += "(" + str(fo.name) + ")"
	return s


func _autotest_padui(_out_dir: String) -> void:
	profile.prologue_seen = true
	profile.tutorial_done = true
	Pad.set_using_gamepad(true)
	_show_menu("story")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var vp := get_viewport()
	# --- Магазин: цепочка фокуса по D-pad.
	_open_shop()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var line := "PADUI shop start=" + _focus_desc(vp.gui_get_focus_owner())
	print(line)
	for i in 10:
		await _pad_tap(JOY_BUTTON_DPAD_DOWN)
		print("PADUI shop down%d=%s" % [i + 1, _focus_desc(vp.gui_get_focus_owner())])
	_close_shop()
	await get_tree().process_frame
	# --- Песочница: меню и цепочка фокуса.
	_show_menu("sandbox")
	await get_tree().process_frame
	_start_sandbox_from_hub()
	for i in 8:
		await get_tree().process_frame
	await get_tree().physics_frame
	await _pad_tap(JOY_BUTTON_DPAD_UP)
	await get_tree().process_frame
	await get_tree().process_frame
	print("PADUI sandbox start=%s" % _focus_desc(vp.gui_get_focus_owner()))
	for i in 26:
		var before := vp.gui_get_focus_owner()
		await _pad_tap(JOY_BUTTON_DPAD_DOWN)
		var after := vp.gui_get_focus_owner()
		print("PADUI sandbox down%d=%s" % [i + 1, _focus_desc(after)])
		if after != null and after is HSlider and after == before:
			var oldv: float = (after as HSlider).value
			await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
			print("   slider right %.3f -> %.3f" % [oldv, (after as HSlider).value])
	var sb_fo := vp.gui_get_focus_owner()
	if sb_fo is HSlider:
		var oldv2: float = (sb_fo as HSlider).value
		await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
		print("   last slider right %.3f -> %.3f" % [oldv2, (sb_fo as HSlider).value])
	# Попытка дойти до правых панелей (инструменты/моменты) с клавиатуры фокуса.
	for i in 6:
		await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
		print("PADUI sandbox right%d=%s" % [i + 1, _focus_desc(vp.gui_get_focus_owner())])
	print("PADUI done")


func _pad_event(btn: int, pressed: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = btn
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _pad_axis(axis: int, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	Input.parse_input_event(ev)


func _pad_tap(btn: int) -> void:
	_pad_event(btn, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_pad_event(btn, false)
	await get_tree().process_frame
	await get_tree().process_frame


## Нажатие кнопки геймпада с удержанием на несколько физических тактов — для игровых переключателей
## (бег L3, присед B), которые опрашиваются в _physics_process.
func _pad_hold_tap(btn: int) -> void:
	# Ждём сигнал физического такта и шлём нажатие прямо в нём (до _physics_process игрока):
	# в оконном режиме ОС каждый кадр сбрасывает состояние кнопок реального геймпада, и нажатие,
	# отправленное в фазе простоя, может не дожить до ближайшего физического такта.
	await get_tree().physics_frame
	_pad_event(btn, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_pad_event(btn, false)
	await get_tree().physics_frame


## Автотест геймпада: раскладки Xbox/PlayStation, иконки, автофокус и навигация в меню,
## песочница с геймпада, переключение подсказок и серия ударов при удержании кнопки.
func _perf_stat(obj: Object, prop: String) -> int:
	var v = obj.get(prop)
	return int(v) if v != null else 0


## Профилировка оптимизаций (headless): пересборка чанков/коллизий после серии ударов, взрыв,
## опора, коллайдеры кластеров, сборка чанка земли. Запуск: SB_AUTOTEST=perf.
func _autotest_perf(_out_dir: String) -> void:
	profile.prologue_seen = true
	profile.tutorial_done = true
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.9).timeout
	var vw: VoxelWorld = world.voxel
	# 0) Проверка опоры целого дома (граф 0.25 м): build/loop/hull из SUPPORTDBG и общее время.
	vw._checking_support = false
	vw._support_pending = false
	vw.support_debug = true
	var tc0 := Time.get_ticks_msec()
	await vw._check_support()
	print("PERF support_clean_ms=%d nodes=%d" % [Time.get_ticks_msec() - tc0, vw.link_i.size()])
	vw.support_debug = false
	# Подавляем отложенную проверку опоры, чтобы она не попадала в замеры.
	vw._checking_support = true
	vw._support_pending = false
	# 1) Серия ударов кувалдой по стене снаружи.
	var times: Array = []
	var tot_ms := 0.0
	var tot_chunks := 0
	var tot_cols := 0
	var tot_faces := 0
	var tot_removed := 0
	for i in 8:
		var t0 := Time.get_ticks_usec()
		var n: int = vw.carve_tool_impact(Vector3(-1.6 + 0.55 * float(i % 4), 1.15 + 0.5 * float(i / 4), 5.62), 0.36, "hammer", 0.28, 1.0, 1.0, true, true)
		var dt := float(Time.get_ticks_usec() - t0) / 1000.0
		times.append("%.1f" % dt)
		tot_ms += dt
		tot_removed += n
		tot_chunks += _perf_stat(vw, "last_rebuild_chunks")
		tot_cols += _perf_stat(vw, "last_rebuild_collisions")
		tot_faces += _perf_stat(vw, "last_rebuild_faces")
		await get_tree().process_frame
	print("PERF hits=8 removed=%d avg_ms=%.2f chunks_total=%d collisions_total=%d faces_total=%d times=%s" % [tot_removed, tot_ms / 8.0, tot_chunks, tot_cols, tot_faces, str(times)])
	# 2) Взрыв C4 (сфера воксельной воронки r=2.35*0.7).
	var t1 := Time.get_ticks_usec()
	var n2: int = vw.break_sphere(Vector3(2.4, 1.0, 5.62), 2.35 * 0.7, "c4", 0.35, true, false)
	var dt2 := float(Time.get_ticks_usec() - t1) / 1000.0
	print("PERF c4_sphere removed=%d carve_ms=%.1f rebuild_chunks=%d rebuild_collisions=%d rebuild_faces=%d rebuild_ms=%.1f" % [n2, dt2, _perf_stat(vw, "last_rebuild_chunks"), _perf_stat(vw, "last_rebuild_collisions"), _perf_stat(vw, "last_rebuild_faces"), float(vw.get("last_rebuild_ms")) if vw.get("last_rebuild_ms") != null else 0.0])
	# 3) Коллайдеры кластеров: дерево 6×10×6 и рваный завал 12³ (каждый 3-й воксель).
	var tree_cells := {}
	for cx in 6:
		for cy in 10:
			for cz in 6:
				tree_cells[Vector3i(300 + cx, cy, 300 + cz)] = VoxelMaterials.Mat.LEAVES
	var tb: Array = vw._cluster_collider_boxes(tree_cells)
	var rubble := {}
	for cx in 12:
		for cy in 12:
			for cz in 12:
				if (cx + cy + cz) % 3 != 0:
					rubble[Vector3i(320 + cx, cy, 320 + cz)] = VoxelMaterials.Mat.BRICK
	var rb_boxes: Array = vw._cluster_collider_boxes(rubble)
	# Огромный рваный завал 80×24×24 (каждый 3-й воксель выбит): жадные боксы переполняются,
	# включается упрощение коллизий — укрупнённые боксы 4 м (не сотни мелких форм).
	var mega := {}
	for cx in 80:
		for cy in 24:
			for cz in 24:
				if (cx + cy + cz) % 3 != 0:
					mega[Vector3i(400 + cx, cy, 400 + cz)] = VoxelMaterials.Mat.BRICK
	var tm0 := Time.get_ticks_usec()
	var mb: Array = vw._cluster_collider_boxes(mega)
	var tmb := float(Time.get_ticks_usec() - tm0) / 1000.0
	print("PERF colliders tree_cells=%d boxes=%d | rubble_cells=%d boxes=%d | mega_cells=%d boxes=%d ms=%.1f" % [tree_cells.size(), tb.size(), rubble.size(), rb_boxes.size(), mega.size(), mb.size(), tmb])
	# 4) Сборка чанка земли.
	var gt: GroundTerrain = world._ground_terrain
	if gt != null:
		var tg0 := Time.get_ticks_usec()
		gt._rebuild_chunk(Vector2i(7, 7))
		var gdt := float(Time.get_ticks_usec() - tg0) / 1000.0
		var sw0 := Time.get_ticks_usec()
		var sw_res: Dictionary = gt.shatter_world(Vector3(-15.0, 0.2, -15.0), 2.5, 4, 7, false, true)
		var sw_ms := float(Time.get_ticks_usec() - sw0) / 1000.0
		print("PERF ground_chunk_ms=%.1f ground_shatter_cells=%d ground_shatter_ms=%.1f" % [gdt, int(sw_res.get("cells", 0)), sw_ms])
	# 5) Грубая карта укрытий от дождя: пробиваем крышу в самой высокой колонке и проверяем,
	# что высота укрытия в этой колонке опустилась, а инкрементальное обновление уложилось в бюджет.
	var hv = world.get("_roof_heights")
	if hv != null and world.has_method("_update_roof_map"):
		var heights: PackedFloat32Array = hv
		var best_i := -1
		var best_h := 0.0
		for i in heights.size():
			if heights[i] > best_h:
				best_h = heights[i]
				best_i = i
		if best_i >= 0 and best_h > 1.0:
			var rn: int = int(GameWorld.ROOF_N)
			var ix := best_i % rn
			var iz := int(best_i / rn)
			var cw: float = GameWorld.ROOF_SIZE / float(rn)
			var wx: float = GameWorld.ROOF_ORIGIN.x + (float(ix) + 0.5) * cw
			var wz: float = GameWorld.ROOF_ORIGIN.y + (float(iz) + 0.5) * cw
			var nb: int = vw.break_sphere(Vector3(wx, best_h + 0.15, wz), 1.3, "c4", 0.25, false, true)
			var tu0 := Time.get_ticks_usec()
			var calls := 0
			while vw.get("roof_dirty") != null and not (vw.roof_dirty as Dictionary).is_empty() and calls < 4000:
				world._update_roof_map()
				calls += 1
			var tu_ms := float(Time.get_ticks_usec() - tu0) / 1000.0
			var after_h: float = world._roof_heights[best_i]
			print("PERF roof col=(%d,%d) before=%.2f after=%.2f removed=%d update_calls=%d update_ms=%.1f" % [ix, iz, best_h, after_h, nb, calls, tu_ms])
			# Обратный тест: ставим блок сверху в ту же колонку — карта должна поднять укрытие.
			var blk := Vector3i(int(floor((wx - vw.position.x) / 0.5)), int(floor((best_h + 0.2 - vw.position.y) / 0.5)), int(floor((wz - vw.position.z) / 0.5)))
			vw.set_cell(blk, VoxelMaterials.Mat.CONCRETE)
			vw._mark_block_dirty_chunks(blk)
			vw._rebuild_dirty()
			var calls2 := 0
			while not (vw.roof_dirty as Dictionary).is_empty() and calls2 < 4000:
				world._update_roof_map()
				calls2 += 1
			var restored_h: float = world._roof_heights[best_i]
			vw._clear_block_fine(blk)
			vw._mark_block_dirty_chunks(blk)
			vw._rebuild_dirty()
			var calls3 := 0
			while not (vw.roof_dirty as Dictionary).is_empty() and calls3 < 4000:
				world._update_roof_map()
				calls3 += 1
			var cleared_h: float = world._roof_heights[best_i]
			print("PERF roof_place block=%s after=%.2f restored=%.2f cleared=%.2f calls=%d/%d" % [str(blk), after_h, restored_h, cleared_h, calls2, calls3])
	# 5б) Микробенчмарк сборки чанка 16³ (шахматка 2048 вокселей, все 6 граней видны):
	# лучший из 4 прогонов; базовые цвета вокселей считаются один раз и далее берутся из кеша.
	var bm_mat := PackedByteArray()
	bm_mat.resize(4096)
	var bm_occ := PackedByteArray()
	bm_occ.resize(VoxelMesher.OCC * VoxelMesher.OCC * VoxelMesher.OCC)
	for bmy in 16:
		for bmz in 16:
			for bmx in 16:
				if (bmx + bmy + bmz) % 2 == 0:
					bm_mat[bmx + 16 * bmz + 256 * bmy] = VoxelMaterials.Mat.BRICK
					bm_occ[(bmx + 1) + VoxelMesher.OCC * ((bmz + 1) + VoxelMesher.OCC * (bmy + 1))] = 1
	var bm_cache := PackedColorArray()
	var bm_best := 1.0e9
	var bm_res: Dictionary = {}
	for bm_i in 4:
		var bm_t0 := Time.get_ticks_usec()
		bm_res = VoxelMesher.build_chunk(bm_mat, bm_occ, Vector3.ZERO, bm_cache)
		var bm_dt := float(Time.get_ticks_usec() - bm_t0) / 1000.0
		bm_cache = bm_res["base_cols"]
		bm_best = minf(bm_best, bm_dt)
	print("PERF mesher_chunk voxels=2048 quads=%d best_ms=%.2f" % [int((bm_res["faces"] as PackedVector3Array).size() / 6), bm_best])
	# 6) Полная проверка опоры (граф 0.25 м): время от старта до конца вместе с перестройкой мира.
	vw._checking_support = false
	vw._support_pending = false
	var ts0 := Time.get_ticks_msec()
	await vw._check_support()
	var ts_ms := Time.get_ticks_msec() - ts0
	print("PERF support_ms=%d nodes=%d dyn=%d unstable_collapsed_cells=%d" % [ts_ms, vw.link_i.size(), vw.dynamic_records.size(), int(vw.get("destroyed_cells_total"))])


func _touch_wpos(pos: Vector2) -> Vector2:
	# Синтетические события подаются как оконные (физические) координаты, а Viewport сам переводит их
	# в логические координаты канваса (важно для headless с мини-окном и для растяжения на Android).
	return get_viewport().get_final_transform() * pos


func _touch_wrel(rel: Vector2) -> Vector2:
	return get_viewport().get_final_transform().basis_xform(rel)


func _touch_down(idx: int, pos: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = _touch_wpos(pos)
	ev.pressed = true
	Input.parse_input_event(ev)


func _touch_up(idx: int, pos: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = _touch_wpos(pos)
	ev.pressed = false
	Input.parse_input_event(ev)


func _touch_drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = _touch_wpos(pos)
	ev.relative = _touch_wrel(rel)
	Input.parse_input_event(ev)


func _touch_tap_idx(idx: int, pos: Vector2) -> void:
	# Паузы по таймеру (а не по кадрам): синтетические события ввода обрабатываются в начале следующего кадра,
	# и повторный тап тем же пальцем должен идти уже после обработки отпускания.
	_touch_down(idx, pos)
	await get_tree().create_timer(0.045).timeout
	_touch_up(idx, pos)
	await get_tree().create_timer(0.075).timeout


## Автотест сенсорного управления (запускать с SB_TOUCH_UI=1): раскладка, джойстик, обзор, атака,
## контекстное действие (C4/портал), прыжок, переключатели приседа/бега, слоты HUD, песочночный
## прямоугольник (края — переключение инструментов, центр — мастерская), noclip, пауза и раскладка машины.
func _autotest_touch(out_dir: String) -> void:
	profile.prologue_seen = true
	profile.tutorial_done = true
	Pad.set_using_gamepad(false)
	var ok_all := true
	var en: bool = Touch.enabled and Touch.using_touch
	print("TOUCH enabled=%s ok=%s" % [str(Touch.enabled), str(en)])
	ok_all = ok_all and en
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.9).timeout
	for i in 12:
		await get_tree().process_frame
	var tv: ToolView = player.tool_view
	var vp := get_viewport()
	var vs: Vector2 = vp.get_visible_rect().size
	var flags_ok: bool = Touch.active and Touch.scene == "walk"
	var r_atk: Rect2 = Touch.button_rect("attack")
	var r_act: Rect2 = Touch.button_rect("action")
	var r_jmp: Rect2 = Touch.button_rect("jump")
	var r_cr: Rect2 = Touch.button_rect("crouch")
	var r_sp: Rect2 = Touch.button_rect("sprint")
	var atk_biggest: bool = r_atk.size.x > r_jmp.size.x and r_atk.size.x > r_cr.size.x and r_atk.size.x > r_sp.size.x and r_atk.size.x > r_act.size.x
	var act_smaller: bool = r_act.size.x < r_atk.size.x and r_act.size.x > r_jmp.size.x
	var act_pos_ok: bool = r_act.get_center().y < r_atk.get_center().y and r_act.get_center().x > r_atk.get_center().x and r_act.position.y > 0.0
	var same_jc: bool = is_equal_approx(r_jmp.size.x, r_cr.size.x) and is_equal_approx(r_jmp.size.x, r_sp.size.x) and is_equal_approx(r_cr.size.x, r_sp.size.x) and is_equal_approx(r_jmp.size.y, r_cr.size.y) and is_equal_approx(r_jmp.size.y, r_sp.size.y)
	# Бег, прыжок и присед — в одном ряду под кнопкой атаки; атака сдвинута левее — ровно над «Прыжком».
	var under_atk: bool = r_sp.position.y >= r_atk.end.y - 1.0 and r_jmp.position.y >= r_atk.end.y - 1.0 and r_cr.position.y >= r_atk.end.y - 1.0 and is_equal_approx(r_sp.position.y, r_jmp.position.y) and is_equal_approx(r_jmp.position.y, r_cr.position.y) and r_sp.end.x < r_jmp.position.x and r_jmp.end.x < r_cr.position.x and r_atk.position.x <= r_jmp.position.x and r_jmp.end.x <= r_atk.end.x
	var atk_over_jump: bool = absf(r_atk.get_center().x - r_jmp.get_center().x) <= 12.0 and r_atk.end.y <= r_jmp.position.y
	var overlap_hud := false
	for s in hud._slots:
		if s != null and (s as Control).is_visible_in_tree():
			var sr: Rect2 = (s as Control).get_global_rect()
			for rc in [r_jmp, r_cr, r_sp, r_atk]:
				if sr.intersects((rc as Rect2).grow(4.0)):
					overlap_hud = true
	var overlap_btn := false
	var rects: Array = [r_atk, r_act, r_jmp, r_cr, r_sp]
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if (rects[i] as Rect2).intersects(rects[j] as Rect2):
				overlap_btn = true
	var joy: Vector2 = Touch.joy_center()
	for rc in rects:
		if (rc as Rect2).grow(8.0).has_point(joy):
			overlap_btn = true
	var icon_ok: bool = Touch.button_tool("attack") == str(tv.current_tool) and Touch.button_visible("attack") and Touch.button_visible("jump") and Touch.button_visible("crouch") and Touch.button_visible("sprint") and not Touch.button_visible("action")
	# Слоты инвентаря на сенсоре крупнее (1.2×), подложка чата полупрозрачная.
	var slot_big_ok: bool = hud._slots.size() > 0 and (hud._slots[0] as Control).size.x >= 84.0
	var chat_alpha_ok: bool = hud._chat_style != null and hud._chat_style.bg_color.a <= 0.7
	var slot_w: float = (hud._slots[0] as Control).size.x if hud._slots.size() > 0 else 0.0
	var chat_a: float = hud._chat_style.bg_color.a if hud._chat_style != null else 1.0
	var layout_ok: bool = flags_ok and atk_biggest and act_smaller and act_pos_ok and same_jc and under_atk and atk_over_jump and not overlap_hud and not overlap_btn and r_atk.end.x <= vs.x and r_atk.end.y <= vs.y and r_act.end.x <= vs.x and joy.x - 100.0 >= 0.0 and icon_ok and slot_big_ok and chat_alpha_ok
	await _capture(out_dir + "/touch_walk.png")
	print("TOUCH layout active=%s scene=%s atk=%s act=%s sprint=%s jump=%s crouch=%s joy=%s biggest=%s act_above_right=%s same_small=%s under_attack=%s over_jump=%s hud_overlap=%s btn_overlap=%s tool_icon=%s action_hidden=%s slot=%.1f chat_alpha=%.2f ok=%s" % [str(Touch.active), Touch.scene, str(r_atk), str(r_act), str(r_sp), str(r_jmp), str(r_cr), str(joy), str(atk_biggest), str(act_pos_ok), str(same_jc), str(under_atk), str(atk_over_jump), str(overlap_hud), str(overlap_btn), str(icon_ok), str(not Touch.button_visible("action")), slot_w, chat_a, str(layout_ok)])
	ok_all = ok_all and layout_ok

	# --- Джойстик: тянем вверх — игрок идёт вперёд; отпустили — вектор обнуляется.
	player.global_position = Vector3(0.0, world._terrain_surface_y(0.0, 22.0) + 0.1, 22.0)
	player.velocity = Vector3.ZERO
	player.yaw = PI
	player.pitch = 0.0
	player.rotation.y = PI
	await _wait_phys(12)
	var z0: float = player.global_position.z
	_touch_down(1, joy)
	await get_tree().process_frame
	_touch_drag(1, joy + Vector2(0.0, -58.0), Vector2(0.0, -58.0))
	await get_tree().process_frame
	var mv: Vector2 = Touch.move_vec
	await _wait_phys(45)
	var z1: float = player.global_position.z
	_touch_up(1, joy + Vector2(0.0, -58.0))
	await _wait_phys(8)
	var joy_ok: bool = mv.y < -0.8 and absf(mv.x) < 0.2 and (z1 - z0) > 0.8 and Touch.move_vec.length() < 0.01
	print("TOUCH joystick move=%s dz=%.2f after=%s ok=%s" % [str(mv), z1 - z0, str(Touch.move_vec), str(joy_ok)])
	ok_all = ok_all and joy_ok

	# --- Обзор свайпом по свободной части экрана (не по кнопке).
	var yaw0: float = player.yaw
	_touch_down(2, Vector2(vs.x * 0.45, vs.y * 0.4))
	await get_tree().process_frame
	_touch_drag(2, Vector2(vs.x * 0.45 + 120.0, vs.y * 0.4), Vector2(120.0, 0.0))
	await get_tree().process_frame
	_touch_up(2, Vector2(vs.x * 0.45 + 120.0, vs.y * 0.4))
	await get_tree().process_frame
	var look_ok: bool = absf(wrapf(player.yaw - yaw0, -PI, PI)) > 0.15
	print("TOUCH look dyaw=%.3f ok=%s" % [wrapf(player.yaw - yaw0, -PI, PI), str(look_ok)])
	ok_all = ok_all and look_ok

	# --- Присед: нажатие включает, повторное нажатие выключает (не удержание).
	player.yaw = PI
	player.rotation.y = PI
	await _touch_tap_idx(3, Touch.button_rect("crouch").get_center())
	await _wait_phys(14)
	var cr_on: bool = Touch.crouch_on and player._crouch_t > 0.4
	await _touch_tap_idx(3, Touch.button_rect("crouch").get_center())
	await _wait_phys(20)
	var cr_off: bool = (not Touch.crouch_on) and player._crouch_t < 0.3
	var crouch_ok: bool = cr_on and cr_off
	print("TOUCH crouch on=%s off=%s ok=%s" % [str(cr_on), str(cr_off), str(crouch_ok)])
	ok_all = ok_all and crouch_ok

	# --- Бег: нажатие включает переключатель, скорость с джойстиком выше обычной; повторное — выключает.
	player.global_position = Vector3(0.0, world._terrain_surface_y(0.0, 22.0) + 0.1, 22.0)
	player.velocity = Vector3.ZERO
	await _wait_phys(10)
	await _touch_tap_idx(4, Touch.button_rect("sprint").get_center())
	await _wait_phys(2)
	var sp_on: bool = Touch.sprint_on
	_touch_down(1, joy)
	await get_tree().process_frame
	_touch_drag(1, joy + Vector2(0.0, -58.0), Vector2(0.0, -58.0))
	await _wait_phys(55)
	var run_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	_touch_up(1, joy + Vector2(0.0, -58.0))
	await _wait_phys(6)
	await _touch_tap_idx(4, Touch.button_rect("sprint").get_center())
	await _wait_phys(2)
	var sprint_ok: bool = sp_on and (not Touch.sprint_on) and run_speed > 5.6
	print("TOUCH sprint on=%s off=%s speed=%.2f ok=%s" % [str(sp_on), str(not Touch.sprint_on), run_speed, str(sprint_ok)])
	ok_all = ok_all and sprint_ok

	# --- Прыжок: кнопка зажата — прыжок вверх (как Пробел).
	player.global_position = Vector3(0.0, world._terrain_surface_y(0.0, 22.0) + 0.05, 22.0)
	player.velocity = Vector3.ZERO
	await _wait_phys(14)
	var y_base: float = player.global_position.y
	var jc: Vector2 = Touch.button_rect("jump").get_center()
	_touch_down(5, jc)
	await _wait_phys(10)
	var y_air: float = player.global_position.y
	var vy_air: float = player.velocity.y
	_touch_up(5, jc)
	await _wait_phys(40)
	var jump_ok: bool = (y_air - y_base) > 0.2 or vy_air > 1.0
	print("TOUCH jump dy=%.2f vy=%.2f ok=%s" % [y_air - y_base, vy_air, str(jump_ok)])
	ok_all = ok_all and jump_ok

	# --- Атака: нажатие запускает удар, удержание — серия, после отпускания инструмент возвращается в покой.
	player.global_position = Vector3(0.5, 0.06, 7.4)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.pitch = 0.0
	player.rotation.y = 0.0
	await _wait_phys(8)
	var hits := [0]
	var cb := func(tool_name: String) -> void:
		if tool_name == "hammer":
			hits[0] = int(hits[0]) + 1
	tv.action_triggered.connect(cb)
	_touch_down(6, r_atk.get_center())
	await get_tree().create_timer(1.7).timeout
	var st_mid: String = tv.get_state()
	_touch_up(6, r_atk.get_center())
	await get_tree().create_timer(0.95).timeout
	tv.action_triggered.disconnect(cb)
	var attack_ok: bool = int(hits[0]) >= 2 and st_mid != "idle" and tv.get_state() == "idle"
	print("TOUCH attack hits=%d mid=%s after=%s ok=%s" % [int(hits[0]), st_mid, tv.get_state(), str(attack_ok)])
	ok_all = ok_all and attack_ok

	# --- Действие (ПКМ): C-4 — кнопка с иконкой взрыва только при выбранном C-4 и наличии зарядов; портал — своя иконка.
	tv.select_slot(3)
	await get_tree().create_timer(0.85).timeout
	var act_hidden_empty: bool = not Touch.button_visible("action")
	world.place_c4(Vector3(-5.0, 0.9, 17.8), Vector3(0, 0, -1), null)
	await get_tree().create_timer(0.1).timeout
	var c4_vis: bool = Touch.button_visible("action") and Touch.button_icon("action") == "explosion" and world.get_c4_count() == 1
	await _capture(out_dir + "/touch_c4_action.png")
	var r_act2: Rect2 = Touch.button_rect("action")
	await _touch_tap_idx(7, r_act2.get_center())
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	var c4_det: bool = world.get_c4_count() == 0
	tv.select_slot(0)
	await get_tree().create_timer(0.85).timeout
	var act_hidden_hammer: bool = not Touch.button_visible("action")
	tv.set_tools(["hammer", "drill", "portal", "physicsgun"], true)
	await get_tree().create_timer(0.9).timeout
	tv.select_slot(2)
	await get_tree().create_timer(0.85).timeout
	var portal_vis: bool = Touch.button_visible("action") and Touch.button_icon("action") == "portal"
	tv.select_slot(3)
	await get_tree().create_timer(0.85).timeout
	var phys_hidden: bool = not Touch.button_visible("action")
	tv.set_tools(["hammer", "drill", "jetpack", "c4"], true)
	await get_tree().create_timer(0.9).timeout
	tv.select_slot(0)
	await get_tree().create_timer(0.85).timeout
	var action_ok: bool = act_hidden_empty and c4_vis and c4_det and act_hidden_hammer and portal_vis and phys_hidden
	print("TOUCH action c4_hidden_empty=%s c4_visible=%s detonated=%s hammer_hidden=%s portal=%s physgun_no_hold_hidden=%s ok=%s" % [str(act_hidden_empty), str(c4_vis), str(c4_det), str(act_hidden_hammer), str(portal_vis), str(phys_hidden), str(action_ok)])
	ok_all = ok_all and action_ok

	# --- Слоты HUD тапом (как в Minecraft PE): второй слот выбирает дрель.
	await _wait_phys(4)
	await get_tree().process_frame
	var slot_ok := false
	if hud._slots.size() > 1 and (hud._slots[1] as Control).is_visible_in_tree():
		var slot_rect: Rect2 = (hud._slots[1] as Control).get_global_rect()
		await _touch_tap_idx(8, slot_rect.get_center())
		await get_tree().process_frame
		slot_ok = tv.get_target_slot() == 1
	print("TOUCH slots tap_slot2=%s ok=%s" % [str(tv.get_target_slot() == 1), str(slot_ok)])
	ok_all = ok_all and slot_ok

	# --- Голосование чата: компактная панель (масштаб 0.7), голос отдаётся касанием строки варианта.
	stream.vote_active = true
	stream.vote_options = [{"label": "ВАРИАНТ А"}, {"label": "ВАРИАНТ Б"}]
	stream.vote_counts = [0, 0]
	stream.vote_player_choice = -1
	stream.vote_time_left = 12.0
	stream.vote_serial = int(stream.vote_serial) + 10
	await get_tree().create_timer(0.15).timeout
	var vp_scale: Vector2 = hud._vote_panel.scale
	await _capture(out_dir + "/touch_vote.png")
	var row0 = hud._vote_opt_rows[0]
	var vxf: Transform2D = (row0 as Control).get_global_transform()
	var vrect: Rect2 = vxf * Rect2(Vector2.ZERO, (row0 as Control).size)
	await _touch_tap_idx(21, vrect.get_center())
	await get_tree().create_timer(0.1).timeout
	var vote_ok: bool = is_equal_approx(vp_scale.x, 0.7) and int(stream.vote_player_choice) == 0
	print("TOUCH vote panel_scale=%.2f choice=%d ok=%s" % [vp_scale.x, int(stream.vote_player_choice), str(vote_ok)])
	ok_all = ok_all and vote_ok
	stream.vote_active = false
	await get_tree().create_timer(0.1).timeout

	# --- Донат-карточка на сенсоре компактнее (масштаб 0.68) и не перекрывает блок кнопок и чат.
	stream.active_donation = {"id": 990001, "donor": "ТЕСТ", "amount": 500, "message": "Проверка компактной карточки доната", "pic_id": 1, "pic_name": "RUKA-LIMO", "target": 10, "progress": 3, "time_left": 8.0, "title": "Снести 10 блоков", "hint": ""}
	await get_tree().create_timer(0.55).timeout
	var d_scale: Vector2 = hud._donation_panel.scale
	var d_rect: Rect2 = hud._donation_panel.get_global_transform() * Rect2(Vector2.ZERO, hud._donation_panel.size)
	await _capture(out_dir + "/touch_donation.png")
	var d_ok: bool = is_equal_approx(d_scale.x, 0.68) and d_rect.end.x <= 890.0
	print("TOUCH donation scale=%.2f rect=%s ok=%s" % [d_scale.x, str(d_rect), str(d_ok)])
	ok_all = ok_all and d_ok
	stream.active_donation = {}
	await get_tree().create_timer(0.1).timeout

	# --- Машина: кнопка «сесть», отдельная раскладка, газ/руль/ручник/передачи/фары/обзор/выход.
	player.global_position = Vector3(0.5, 0.06, 7.4)
	player.velocity = Vector3.ZERO
	await _wait_phys(4)
	var car: CarVehicle = world.vehicle if world != null else null
	var car_ok := false
	if car != null and is_instance_valid(car):
		var cp := car.global_position
		player.global_position = cp + Vector3(-1.75, 0.1, 0.25)
		player.velocity = Vector3.ZERO
		await _wait_phys(8)
		await get_tree().process_frame
		await get_tree().process_frame
		var interact_vis: bool = Touch.button_visible("interact")
		await _touch_tap_idx(9, Touch.button_rect("interact").get_center())
		await _wait_phys(5)
		await get_tree().process_frame
		await get_tree().process_frame
		var in_car: bool = player.vehicle == car and Touch.scene == "car" and Touch.active
		var walk_hidden: bool = not Touch.button_visible("attack") and not Touch.button_visible("jump") and not Touch.button_visible("action") and not Touch.button_visible("sprint") and not Touch.button_visible("crouch") and not Touch.button_visible("interact")
		var car_btns: bool = Touch.button_visible("gas") and Touch.button_visible("brake") and Touch.button_visible("handbrake") and Touch.button_visible("gear_up") and Touch.button_visible("gear_down") and Touch.button_visible("lights") and Touch.button_visible("exit_car") and Touch.button_visible("pause")
		var jc2: Vector2 = Touch.joy_center()
		_touch_down(1, jc2)
		await get_tree().process_frame
		_touch_drag(1, jc2 + Vector2(58.0, 0.0), Vector2(58.0, 0.0))
		await get_tree().process_frame
		var steer_touch: float = Touch.car_steer
		car.global_position = Vector3(10.75, world._terrain_surface_y(10.75, 11.5), 11.5)
		car.rotation.y = 0.0
		car.speed = 0.0
		car.steer = 0.0
		car.gear_idx = 2
		car.snap_camera()
		player.global_position = car.global_position
		await _wait_phys(4)
		var cz0: float = car.global_position.z
		var gc: Vector2 = Touch.button_rect("gas").get_center()
		_touch_down(10, gc)
		await _wait_phys(50)
		var gas_speed: float = car.speed
		var gas_dz: float = car.global_position.z - cz0
		var pressed_gas: bool = Touch.car_fwd > 0.5
		await _capture(out_dir + "/touch_car.png")
		_touch_up(10, gc)
		await _wait_phys(2)
		var steer_applied: bool = steer_touch > 0.8 and car.steer > 0.05
		print("TOUCH dbg car steer_touch=%.2f car_steer=%.2f steer=%.2f grounded=%s driver=%s controls=%s" % [steer_touch, Touch.car_steer, car.steer, str(car._grounded), str(car.driver != null), str(player.controls_enabled)])
		_touch_up(1, jc2 + Vector2(58.0, 0.0))
		await get_tree().process_frame
		_touch_down(11, Touch.button_rect("handbrake").get_center())
		await _wait_phys(8)
		var hb_on: bool = Touch.car_handbrake
		_touch_up(11, Touch.button_rect("handbrake").get_center())
		await _wait_phys(8)
		car.gear_idx = 2
		await _touch_tap_idx(12, Touch.button_rect("gear_up").get_center())
		var g_up: int = car.gear_idx
		await _touch_tap_idx(12, Touch.button_rect("gear_down").get_center())
		var g_dn: int = car.gear_idx
		var l0: bool = car.lights_on
		await _touch_tap_idx(13, Touch.button_rect("lights").get_center())
		var lights_ok: bool = car.lights_on != l0
		var cy0: float = car._cam_yaw
		_touch_down(14, Vector2(vs.x * 0.5, vs.y * 0.4))
		await get_tree().process_frame
		_touch_drag(14, Vector2(vs.x * 0.5 + 90.0, vs.y * 0.4), Vector2(90.0, 0.0))
		await get_tree().process_frame
		_touch_up(14, Vector2(vs.x * 0.5 + 90.0, vs.y * 0.4))
		await get_tree().process_frame
		var car_look_ok: bool = absf(wrapf(car._cam_yaw - cy0, -PI, PI)) > 0.05
		await _touch_tap_idx(15, Touch.button_rect("exit_car").get_center())
		await _wait_phys(6)
		await get_tree().process_frame
		await get_tree().process_frame
		var out_car: bool = player.vehicle == null and Touch.scene == "walk" and Touch.active
		car_ok = interact_vis and in_car and walk_hidden and car_btns and steer_applied and gas_speed > 1.0 and gas_dz < -0.5 and pressed_gas and hb_on and g_up == 3 and g_dn == 2 and lights_ok and car_look_ok and out_car
		print("TOUCH car interact=%s in=%s walk_hidden=%s btns=%s steer=%.2f(%s) gas=%.2f dz=%.2f hb=%s gears=%d/%d lights=%s look=%s out=%s ok=%s" % [str(interact_vis), str(in_car), str(walk_hidden), str(car_btns), steer_touch, str(steer_applied), gas_speed, gas_dz, str(hb_on), g_up, g_dn, str(lights_ok), str(car_look_ok), str(out_car), str(car_ok)])
	else:
		print("TOUCH car vehicle missing")
	ok_all = ok_all and car_ok

	# --- Песочница: края прямоугольника — предыдущий/следующий инструмент, центр — мастерская; noclip; пауза.
	_show_menu("sandbox")
	await get_tree().process_frame
	_start_sandbox_from_hub()
	for i in 10:
		await get_tree().process_frame
	await get_tree().physics_frame
	for i in 6:
		await get_tree().process_frame
	var sb_ok := false
	var sb_active: bool = _sandbox_mode and Touch.active and Touch.scene == "walk"
	if _sandbox_mode and sandbox_ui != null:
		var r_pause_sb: Rect2 = Touch.button_rect("pause")
		var pause_corner_ok: bool = Touch.button_visible("pause") and r_pause_sb.position.x <= 24.0 and r_pause_sb.position.y <= 18.0
		var sb_utils: bool = Touch.button_visible("workshop") and Touch.button_visible("noclip") and Touch.button_visible("moment") and pause_corner_ok and not Touch.button_visible("chat") and not Touch.button_visible("ad")
		await _capture(out_dir + "/touch_sandbox.png")
		var inv_rect: Rect2 = (sandbox_ui._inventory_btn as Control).get_global_rect()
		var n_tools: int = player.tool_view.tools.size()
		var s0: int = player.tool_view.get_target_slot()
		await _touch_tap_idx(16, Vector2(inv_rect.end.x - 16.0, inv_rect.get_center().y))
		await get_tree().process_frame
		var s1: int = player.tool_view.get_target_slot()
		await _touch_tap_idx(16, Vector2(inv_rect.position.x + 16.0, inv_rect.get_center().y))
		await get_tree().process_frame
		var s2: int = player.tool_view.get_target_slot()
		var edges_ok: bool = n_tools > 1 and s1 == (s0 + 1) % n_tools and s2 == s0
		await _touch_tap_idx(17, inv_rect.get_center())
		await get_tree().process_frame
		await get_tree().process_frame
		var menu_open: bool = sandbox_ui.is_menu_open() and not Touch.active
		# Кнопка «Продолжить» в открытой мастерской нажимается касанием (эмуляция мыши из тача).
		var close_rect: Rect2 = (sandbox_ui._close_button as Control).get_global_rect()
		await _touch_tap_idx(20, close_rect.get_center())
		await get_tree().process_frame
		await get_tree().process_frame
		var closed_by_touch: bool = not sandbox_ui.is_menu_open()
		if not closed_by_touch:
			sandbox_ui.close_menu()
		for i in 4:
			await get_tree().process_frame
		var back_active: bool = Touch.active and not sandbox_ui.is_menu_open()
		print("TOUCH sandbox_menu_touch_close=%s" % str(closed_by_touch))
		await _touch_tap_idx(18, Touch.button_rect("noclip").get_center())
		await _wait_phys(6)
		await get_tree().process_frame
		var nc_on: bool = player.noclip
		await _touch_tap_idx(18, Touch.button_rect("noclip").get_center())
		await _wait_phys(6)
		await get_tree().process_frame
		var nc_off: bool = not player.noclip
		await _touch_tap_idx(19, Touch.button_rect("pause").get_center())
		await get_tree().process_frame
		await get_tree().process_frame
		var paused_ok: bool = state == State.PAUSED and not Touch.active
		_resume_game()
		for i in 5:
			await get_tree().process_frame
		var resumed_ok: bool = Touch.active and state == State.PLAYING
		sb_ok = sb_active and sb_utils and edges_ok and menu_open and back_active and nc_on and nc_off and paused_ok and resumed_ok
		print("TOUCH sandbox active=%s utils=%s pause_corner=%s(%s) edges=%d->%d->%d center_menu=%s back=%s noclip=%s/%s pause=%s resume=%s ok=%s" % [str(sb_active), str(sb_utils), str(pause_corner_ok), str(r_pause_sb), s0, s1, s2, str(menu_open), str(back_active), str(nc_on), str(nc_off), str(paused_ok), str(resumed_ok), str(sb_ok)])
	else:
		print("TOUCH sandbox not started")
	ok_all = ok_all and sb_ok

	print("TOUCH ok=%s" % str(ok_all))


func _autotest_pad(_out_dir: String) -> void:
	profile.prologue_seen = true
	profile.tutorial_done = true
	Pad.set_using_gamepad(false)
	var ok_all := true

	# 1) Раскладка по имени устройства.
	var fam_samples := [
		["Xbox Wireless Controller", "xbox"], ["Xbox 360 Controller for Windows", "xbox"], ["XInput Controller #1", "xbox"],
		["DualSense Wireless Controller", "ps"], ["DualShock 4", "ps"], ["Wireless Controller", "ps"],
		["PS5 Controller", "ps"], ["Sony Interactive Entertainment DualSense", "ps"],
	]
	var fam_bad: Array = []
	for s in fam_samples:
		if Pad.detect_family(str(s[0])) != str(s[1]):
			fam_bad.append(str(s[0]))
	var fam_ok: bool = fam_bad.is_empty()
	print("PAD family_detect ok=%s bad=%s" % [str(fam_ok), str(fam_bad)])
	ok_all = ok_all and fam_ok

	# 2) Иконки обеих раскладок и BBCode-подстановка.
	var glyph_missing: Array = []
	for fam in ["xbox", "ps"]:
		Pad.set_family(str(fam))
		for b in Pad.BUTTONS:
			if not Pad.has_glyph(str(b), str(fam)) or Pad.glyph_tex(str(b)) == null:
				glyph_missing.append(str(fam) + ":" + str(b))
	var glyph_ok: bool = glyph_missing.is_empty()
	var bb_x := PadHint.pad_bbcode("A {a} RT {rt} D {dpad_left}", 20, "xbox")
	var bb_p := PadHint.pad_bbcode("A {a} RT {rt} D {dpad_left}", 20, "ps")
	var bb_ok: bool = bb_x.find("[img=20x20]res://assets/ui/pad/xbox_a.png[/img]") >= 0 and bb_x.find("xbox_rt.png") >= 0 and bb_p.find("ps_a.png") >= 0 and bb_p.find("ps_dpad_left.png") >= 0 and bb_p.find("{a}") < 0
	print("PAD glyphs per_layout=%d missing=%s bbcode_xbox=%s bbcode_ps=%s ok=%s" % [Pad.BUTTONS.size(), str(glyph_missing), str(bb_x.find("xbox_a.png") >= 0), str(bb_p.find("ps_a.png") >= 0), str(glyph_ok and bb_ok)])
	ok_all = ok_all and glyph_ok and bb_ok
	Pad.set_family("xbox")

	# 3) Определение активного устройства ввода.
	_key_event(KEY_F12, true)
	await get_tree().process_frame
	_key_event(KEY_F12, false)
	await get_tree().process_frame
	var is_headless_test: bool = DisplayServer.get_name() == "headless"
	var kbm_detected: bool = not Pad.using_gamepad
	_pad_event(JOY_BUTTON_Y, true)
	await get_tree().process_frame
	_pad_event(JOY_BUTTON_Y, false)
	await get_tree().process_frame
	await get_tree().process_frame
	var pad_detected: bool = Pad.using_gamepad
	var pad_cursor: bool = is_headless_test or Input.mouse_mode == Input.MOUSE_MODE_HIDDEN
	var mm_pad := Input.mouse_mode
	# Клавиатура возвращает курсор, геймпад снова его прячет.
	_key_event(KEY_F12, true)
	await get_tree().process_frame
	_key_event(KEY_F12, false)
	await get_tree().process_frame
	await get_tree().process_frame
	var cursor_restore: bool = is_headless_test or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
	var mm_kbm := Input.mouse_mode
	_pad_event(JOY_BUTTON_Y, true)
	await get_tree().process_frame
	_pad_event(JOY_BUTTON_Y, false)
	await get_tree().process_frame
	await get_tree().process_frame
	var dev_ok: bool = kbm_detected and pad_detected and pad_cursor and cursor_restore and Pad.using_gamepad
	print("PAD device_switch keyboard=%s gamepad=%s cursor_pad_hidden=%s cursor_kbm_visible=%s mm=%d/%d ok=%s" % [str(kbm_detected), str(pad_detected), str(pad_cursor), str(cursor_restore), mm_pad, mm_kbm, str(dev_ok)])
	ok_all = ok_all and dev_ok

	# 4) Хаб: автофокус, D-pad, A на кнопке «НАСТРОЙКИ».
	_show_menu("story")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var vp := get_viewport()
	var menu_cursor_ok: bool = is_headless_test or Input.mouse_mode == Input.MOUSE_MODE_HIDDEN
	var f0 := vp.gui_get_focus_owner()
	var focus_ok: bool = f0 != null and f0.is_visible_in_tree() and menu_root.is_ancestor_of(f0)
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var f1 := vp.gui_get_focus_owner()
	var nav_ok: bool = f1 != null and f1.is_visible_in_tree() and f1 != f0 and menu_root.is_ancestor_of(f1)
	await _capture(_out_dir + "/pad_hub.png")
	_hub_settings_button.grab_focus()
	await get_tree().process_frame
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().process_frame
	var open_ok: bool = settings_root.visible
	await get_tree().process_frame
	var fs := vp.gui_get_focus_owner()
	var sf_ok: bool = fs != null and settings_root.is_ancestor_of(fs)
	print("PAD hub focus=%s->%s nav=%s settings_open=%s settings_focus=%s cursor_hidden=%s ok=%s" % [str(f0.name) if f0 != null else "none", str(f1.name) if f1 != null else "none", str(nav_ok), str(open_ok), str(fs.name) if fs != null else "none", str(menu_cursor_ok), str(focus_ok and nav_ok and open_ok and sf_ok and menu_cursor_ok)])
	ok_all = ok_all and focus_ok and nav_ok and open_ok and sf_ok and menu_cursor_ok

	# 5) Настройки: ползунок (D-pad вправо), чекбокс (A), закрытие (B).
	_settings_set_tab("audio")
	await get_tree().process_frame
	var sl: HSlider = _settings_sliders["music"]
	var v_before: float = sl.value
	sl.grab_focus()
	await get_tree().process_frame
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	var v_after: float = sl.value
	var slider_ok: bool = v_after > v_before + 0.001
	_settings_set_tab("interface")
	await get_tree().process_frame
	var chk: CheckButton = _bob_check
	var c_before: bool = chk.button_pressed
	chk.grab_focus()
	await get_tree().process_frame
	await _pad_tap(JOY_BUTTON_A)
	var chk_ok: bool = chk.button_pressed != c_before
	_settings_set_tab("graphics")
	await get_tree().process_frame
	var res_idx_before: int = _res_option.selected
	_res_option.grab_focus()
	await get_tree().process_frame
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	var res_sel_ok: bool = _res_option.selected != res_idx_before and not _res_option.get_popup().visible
	# A на списке открывает PopupMenu, B — закрывает (чтобы геймпад не «застревал» в списке).
	_res_option.grab_focus()
	await get_tree().process_frame
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().process_frame
	var pop_open: bool = _res_option.get_popup().visible
	await _pad_tap(JOY_BUTTON_B)
	await get_tree().process_frame
	var pop_closed: bool = not _res_option.get_popup().visible
	var popup_ok: bool = pop_open and pop_closed
	print("PAD option_popup open=%s closed_B=%s ok=%s" % [str(pop_open), str(pop_closed), str(popup_ok)])
	ok_all = ok_all and popup_ok
	# Вкладки настроек с геймпада: R1/RB и RT — вперёд, L1/LB и LT — назад.
	_settings_set_tab("audio")
	await get_tree().process_frame
	var tab_a: String = _settings_tab
	await _pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	var tab_b: String = _settings_tab
	_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await get_tree().process_frame
	var tab_c: String = _settings_tab
	await _pad_tap(JOY_BUTTON_LEFT_SHOULDER)
	var tab_d: String = _settings_tab
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await get_tree().process_frame
	var tab_e: String = _settings_tab
	var tabs_ok: bool = tab_a == "audio" and tab_b == "controls" and tab_c == "interface" and tab_d == "controls" and tab_e == "audio"
	print("PAD settings_tabs R1=%s RT=%s L1=%s LT=%s ok=%s" % [tab_b, tab_c, tab_d, tab_e, str(tabs_ok)])
	ok_all = ok_all and tabs_ok
	_settings_set_tab("controls")
	await get_tree().process_frame
	await _capture(_out_dir + "/pad_settings_controls.png")
	await _pad_tap(JOY_BUTTON_B)
	await get_tree().process_frame
	var close_ok: bool = not settings_root.visible
	print("PAD settings slider=%.2f->%.2f(%s) checkbox=%s->%s(%s) option=%d->%d(%s) close_B=%s ok=%s" % [v_before, v_after, str(slider_ok), str(c_before), str(chk.button_pressed), str(chk_ok), res_idx_before, _res_option.selected, str(res_sel_ok), str(close_ok), str(slider_ok and chk_ok and res_sel_ok and close_ok)])
	ok_all = ok_all and slider_ok and chk_ok and res_sel_ok and close_ok

	# 6) Заказы: автофокус на карточке MapCard, A выбирает.
	_open_map_select()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var mf := vp.gui_get_focus_owner()
	var map_focus_ok: bool = mf != null and mf is MapCard and map_select_root.is_ancestor_of(mf)
	var card: MapCard = _menu_cards.get("house2", null) as MapCard
	var map_pick_ok := false
	if card != null:
		card.grab_focus()
		await get_tree().process_frame
		await _pad_tap(JOY_BUTTON_A)
		await get_tree().process_frame
		map_pick_ok = not map_select_root.visible and str(profile.selected_map) == "house2"
	print("PAD map_select focus=%s is_card=%s pick_house2=%s selected=%s ok=%s" % [str(mf.name) if mf != null else "none", str(map_focus_ok), str(map_pick_ok), str(profile.selected_map), str(map_focus_ok and map_pick_ok)])
	ok_all = ok_all and map_focus_ok and map_pick_ok

	# 6b) Сюжетная сцена: фокус на кнопке, A листает слайды, B закрывает.
	_show_story("radio_first", Callable(), true)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var stf := vp.gui_get_focus_owner()
	var story_focus_ok: bool = stf != null and _story_overlay.is_ancestor_of(stf)
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().process_frame
	var story_next_ok: bool = int(_story_overlay._index) == 1
	await _pad_tap(JOY_BUTTON_B)
	await get_tree().process_frame
	var story_close_ok: bool = not _story_overlay.is_open()
	var story_ok: bool = story_focus_ok and story_next_ok and story_close_ok
	print("PAD story focus=%s idx=%d close_B=%s ok=%s" % [str(story_focus_ok), int(_story_overlay._index), str(story_close_ok), str(story_ok)])
	ok_all = ok_all and story_ok

	# 6c) Магазин: фокус сразу на плитке выбранного товара, D-pad ходит по плиткам, A выбирает товар
	#     и переводит фокус на кнопку действия; R1/L1 и RT/LT переключают вкладки инструментов/стримеров.
	Pad.set_using_gamepad(true)
	await get_tree().process_frame
	_show_menu("story")
	await get_tree().process_frame
	_open_shop()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var sf_tile := vp.gui_get_focus_owner()
	var shop_tile_ok: bool = shop_root.visible and _shop_tab == "tools" and sf_tile != null and shop_root.is_ancestor_of(sf_tile) and sf_tile == _shop_default_tile()
	var sel_before: String = _shop_sel_tool
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var sf_down := vp.gui_get_focus_owner()
	var shop_move_ok: bool = sf_down != null and sf_down != sf_tile and shop_root.is_ancestor_of(sf_down)
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().process_frame
	await get_tree().process_frame
	var sf_act := vp.gui_get_focus_owner()
	var shop_pick_ok: bool = shop_move_ok and _shop_sel_tool != sel_before and sf_act != null and (sf_act == _shop_btn_buy or sf_act == _shop_btn_upgrade or sf_act == _shop_btn_inventory) and (sf_act is Button) and not (sf_act as Button).disabled
	# R1 -> вкладка стримеров, фокус на плитке выбранного стримера.
	await _pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	await get_tree().process_frame
	var sf_str := vp.gui_get_focus_owner()
	var shop_r1_ok: bool = _shop_tab == "streamers" and sf_str != null and sf_str == _shop_default_tile() and shop_root.is_ancestor_of(sf_str)
	# R1 ещё раз -> вкладка скинов, фокус на карточке надетого скина.
	await _pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	await get_tree().process_frame
	await get_tree().process_frame
	var sf_skin := vp.gui_get_focus_owner()
	var shop_r1b_ok: bool = _shop_tab == "skins" and sf_skin != null and sf_skin == _shop_default_tile() and _shop_skin_cards.has(sf_skin)
	# D-pad вниз — следующая карточка скина; A — выбрать её, фокус уходит на кнопку действия.
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var sf_skin2 := vp.gui_get_focus_owner()
	var skin_move_ok: bool = sf_skin2 != null and sf_skin2 != sf_skin and _shop_skin_cards.has(sf_skin2)
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().process_frame
	await get_tree().process_frame
	var sf_skin_act := vp.gui_get_focus_owner()
	var skin_pick_ok: bool = skin_move_ok and _shop_sel_skin != "" and sf_skin_act == _shop_btn_skin_main and _shop_btn_skin_main.visible
	# Экранная клавиатура кода: с кнопки действия D-pad влево — на последнюю карточку скина, вниз — на поле кода,
	# A на поле — открыть экранную клавиатуру, буквы кнопками, «ОК» — ввод кода.
	await _pad_tap(JOY_BUTTON_DPAD_LEFT)
	await get_tree().process_frame
	var f_card4 := vp.gui_get_focus_owner()
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	await get_tree().process_frame
	var f_code := vp.gui_get_focus_owner()
	var nav_code_ok: bool = f_card4 == _shop_skin_cards[4] and f_code == _shop_code_edit
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().process_frame
	await get_tree().process_frame
	var kb_open: bool = _shop_keys_root != null and _shop_keys_root.visible
	var kb_focus_ok: bool = kb_open and _shop_key_buttons.has(vp.gui_get_focus_owner())
	# Кнопками экранной клавиатуры набираем GREEK (код коктейля Молотова) и жмём «ОК».
	var word := "GREEK"
	for i in word.length():
		var ch := word[i]
		for kb_any in _shop_key_buttons:
			var kb := kb_any as Button
			if kb != null and kb.name == "Key" + ch:
				kb.grab_focus()
				await get_tree().process_frame
				await _pad_tap(JOY_BUTTON_A)
				break
	await get_tree().process_frame
	var buf_ok: bool = _shop_code_buffer == word
	await _capture(_out_dir + "/pad_skins_code_keyboard.png")
	var ok_btn := _shop_keys_root.find_child("KeyOk", true, false) as Button
	if ok_btn != null:
		ok_btn.grab_focus()
		await get_tree().process_frame
		await _pad_tap(JOY_BUTTON_A)
		await get_tree().process_frame
	await get_tree().process_frame
	var kb_closed: bool = _shop_keys_root != null and not _shop_keys_root.visible
	var pad_code_ok: bool = nav_code_ok and kb_open and kb_focus_ok and buf_ok and kb_closed and profile.owns_skin("molotov_legend") and _shop_sel_skin == "molotov_legend"
	# RT -> обратно на инструменты (вкладки по кругу: инструменты → стримеры → скины → инструменты).
	_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await get_tree().process_frame
	var shop_rt_ok: bool = _shop_tab == "tools" and vp.gui_get_focus_owner() == _shop_default_tile()
	# L1 -> скины, LT -> стримеры (обратный ход по кругу).
	await _pad_tap(JOY_BUTTON_LEFT_SHOULDER)
	await get_tree().process_frame
	var l1_tab: String = _shop_tab
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await get_tree().process_frame
	var shop_l_ok: bool = l1_tab == "skins" and _shop_tab == "streamers"
	await _pad_tap(JOY_BUTTON_B)
	await get_tree().process_frame
	var shop_close_ok: bool = not shop_root.visible
	var shop_ok: bool = shop_tile_ok and shop_move_ok and shop_pick_ok and shop_r1_ok and shop_r1b_ok and skin_move_ok and skin_pick_ok and pad_code_ok and shop_rt_ok and shop_l_ok and shop_close_ok
	print("PAD shop tile=%s move=%s pick=%s->%s action_focus=%s R1=%s R1_skins=%s skin_move=%s skin_pick=%s/%s nav_code=%s pad_code(kb=%s,focus=%s,buf=%s,closed=%s,owned=%s) RT=%s L1/LT=%s close_B=%s ok=%s" % [str(shop_tile_ok), str(shop_move_ok), sel_before, _shop_sel_tool, str(sf_act.name) if sf_act != null else "none", str(shop_r1_ok), str(shop_r1b_ok), str(skin_move_ok), str(skin_pick_ok), _shop_sel_skin, str(nav_code_ok), str(kb_open), str(kb_focus_ok), _shop_code_buffer, str(kb_closed), str(profile.owns_skin("molotov_legend")), str(shop_rt_ok), str(shop_l_ok), str(shop_close_ok), str(shop_ok)])
	ok_all = ok_all and shop_ok

	# 7) Песочница: D-pad ↑ — мастерская, фокус в меню, ползунок и кнопки работают с геймпада.
	_show_menu("sandbox")
	await get_tree().process_frame
	_start_sandbox_from_hub()
	for i in 8:
		await get_tree().process_frame
	await get_tree().physics_frame
	var started: bool = _sandbox_mode and state == State.PLAYING and sandbox_ui.visible
	await _pad_tap(JOY_BUTTON_DPAD_UP)
	await get_tree().process_frame
	await get_tree().process_frame
	var menu_ok: bool = sandbox_ui.is_menu_open() and sandbox_ui._menu_root.visible
	var sf2 := vp.gui_get_focus_owner()
	var menu_focus_ok: bool = sf2 != null and sandbox_ui._menu_root.is_ancestor_of(sf2)
	var icon_ok: bool = sandbox_ui._close_button.icon != null and sandbox_ui._hints_label.text.find("[img=") >= 0
	await _capture(_out_dir + "/pad_sandbox_menu.png")
	var speed_sl: HSlider = sandbox_ui._sliders["speed_mult"]
	var sp_before: float = speed_sl.value
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	await get_tree().process_frame
	var sp_after: float = speed_sl.value
	var sb_slider_ok: bool = sp_after > sp_before + 0.001
	# Цепочка фокуса вниз: 5 стат-ползунков → скорость времени → время суток → дождь → туман →
	# спавн → NOCLIP → запись → закрыть → (по кругу) снова первый ползунок.
	for k in 4:
		await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var chain_stats_ok: bool = vp.gui_get_focus_owner() == sandbox_ui._sliders["max_health"]
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var chain_time_focus_ok: bool = vp.gui_get_focus_owner() == sandbox_ui._time_slider
	var ts_before: float = sandbox_ui._time_slider.value
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	var chain_time_ok: bool = chain_time_focus_ok and sandbox_ui._time_slider.value > ts_before + 0.001
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var chain_day_focus_ok: bool = vp.gui_get_focus_owner() == sandbox_ui._day_slider
	var hr_before: float = sandbox_ui._day_slider.value
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	var chain_day_ok: bool = chain_day_focus_ok and sandbox_ui._day_slider.value > hr_before + 0.001
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var chain_rain_focus_ok: bool = vp.gui_get_focus_owner() == sandbox_ui._rain_button
	var rain_before: bool = world.get_sandbox_rain()
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().process_frame
	var chain_rain_ok: bool = chain_rain_focus_ok and world.get_sandbox_rain() != rain_before
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().process_frame
	var chain_rain_back_ok: bool = world.get_sandbox_rain() == rain_before
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var chain_fog_focus_ok: bool = vp.gui_get_focus_owner() == sandbox_ui._fog_slider
	var fg_before: float = sandbox_ui._fog_slider.value
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	var chain_fog_ok: bool = chain_fog_focus_ok and sandbox_ui._fog_slider.value > fg_before + 0.001
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var chain_spawn_ok: bool = sandbox_ui._spawn_buttons.size() > 0 and vp.gui_get_focus_owner() == sandbox_ui._spawn_buttons[0]
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var chain_noclip_ok: bool = vp.gui_get_focus_owner() == sandbox_ui._noclip_button
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var chain_record_ok: bool = vp.gui_get_focus_owner() == sandbox_ui._record_button
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	var chain_close_ok: bool = vp.gui_get_focus_owner() == sandbox_ui._close_button
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	var chain_wrap_ok: bool = vp.gui_get_focus_owner() == sandbox_ui._sliders["speed_mult"]
	var chain_ok: bool = chain_stats_ok and chain_time_ok and chain_day_ok and chain_rain_ok and chain_rain_back_ok and chain_fog_ok and chain_spawn_ok and chain_noclip_ok and chain_record_ok and chain_close_ok and chain_wrap_ok
	print("PAD sandbox_chain stats=%s time=%s(%.2f->%.2f) day=%s(%.1f->%.1f) rain=%s/%s fog=%s(%.1f->%.1f) spawn=%s noclip=%s record=%s close=%s wrap=%s ok=%s" % [str(chain_stats_ok), str(chain_time_focus_ok), ts_before, sandbox_ui._time_slider.value, str(chain_day_focus_ok), hr_before, sandbox_ui._day_slider.value, str(chain_rain_ok), str(chain_rain_back_ok), str(chain_fog_focus_ok), fg_before, sandbox_ui._fog_slider.value, str(chain_spawn_ok), str(chain_noclip_ok), str(chain_record_ok), str(chain_close_ok), str(chain_wrap_ok), str(chain_ok)])
	ok_all = ok_all and chain_ok
	var tool_btn: Button = sandbox_ui._tool_entries[3] as Button
	tool_btn.grab_focus()
	await get_tree().process_frame
	await _pad_tap(JOY_BUTTON_A)
	await get_tree().process_frame
	var picked_ok: bool = not sandbox_ui.is_menu_open() and player.tool_view.get_target_slot() == 3
	await _pad_tap(JOY_BUTTON_DPAD_UP)
	await get_tree().process_frame
	var menu2_ok: bool = sandbox_ui.is_menu_open()
	await _pad_tap(JOY_BUTTON_B)
	await get_tree().process_frame
	var close_b_ok: bool = not sandbox_ui.is_menu_open()
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	await get_tree().physics_frame
	var noclip_on: bool = player.noclip
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	await get_tree().physics_frame
	var noclip_off: bool = not player.noclip
	var sb_ok: bool = started and menu_ok and menu_focus_ok and icon_ok and sb_slider_ok and picked_ok and menu2_ok and close_b_ok and noclip_on and noclip_off
	print("PAD sandbox started=%s menu=%s focus=%s icons=%s slider=%.2f->%.2f(%s) pick_slot3=%s reopen=%s close_B=%s noclip=%s/%s ok=%s" % [str(started), str(menu_ok), str(menu_focus_ok), str(icon_ok), sp_before, sp_after, str(sb_slider_ok), str(picked_ok), str(menu2_ok), str(close_b_ok), str(noclip_on), str(noclip_off), str(sb_ok)])
	ok_all = ok_all and sb_ok

	# 7b) Подсказки: иконки Xbox / PlayStation на геймпаде, клавиши на клавиатуре.
	Pad.set_family("xbox")
	Pad.set_using_gamepad(true)
	await get_tree().process_frame
	sandbox_ui._refresh_pad_hints()
	hud._refresh_pad_hints()
	var hint_pad: bool = sandbox_ui._hints_label.text.find("[img=") >= 0 and sandbox_ui._hints_label.text.find("xbox_dpad_up.png") >= 0
	var hud_pad: bool = hud._hints_label.text.find("[img=") >= 0 and hud._hints_label.text.find("xbox_rt.png") >= 0 and hud._hints_label.text.find("xbox_a.png") >= 0
	Pad.set_family("ps")
	await get_tree().process_frame
	sandbox_ui._refresh_pad_hints()
	hud._refresh_pad_hints()
	var hint_ps: bool = sandbox_ui._hints_label.text.find("ps_dpad_up.png") >= 0 and hud._hints_label.text.find("ps_a.png") >= 0 and hud._hints_label.text.find("ps_rt.png") >= 0
	Pad.set_family("xbox")
	Pad.set_using_gamepad(false)
	await get_tree().process_frame
	sandbox_ui._refresh_pad_hints()
	hud._refresh_pad_hints()
	var hint_kb: bool = sandbox_ui._hints_label.text.find("[img=") < 0 and sandbox_ui._hints_label.text.find("— меню") >= 0 and hud._hints_label.text.find("[img=") < 0 and hud._hints_label.text.find("— действие") >= 0
	var hints_ok: bool = hint_pad and hud_pad and hint_ps and hint_kb
	print("PAD hints sandbox_xbox=%s hud_xbox=%s ps=%s keyboard=%s ok=%s" % [str(hint_pad), str(hud_pad), str(hint_ps), str(hint_kb), str(hints_ok)])
	ok_all = ok_all and hints_ok

	# 8) Удержание кнопки действия: кувалда бьёт подряд, после отпускания — останавливается.
	Pad.set_using_gamepad(true)
	await get_tree().process_frame
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.75).timeout
	await get_tree().physics_frame
	var tv := player.tool_view
	var tn: String = str(tv.current_tool)
	var hits := [0]
	var cb := func(tool_name: String) -> void:
		if tool_name == tn:
			hits[0] = int(hits[0]) + 1
	tv.action_triggered.connect(cb)
	tv.trigger_down()
	await get_tree().create_timer(2.9).timeout
	tv.trigger_up()
	await get_tree().create_timer(0.95).timeout
	var held_hits := int(hits[0])
	await get_tree().create_timer(1.1).timeout
	var stopped_hits := int(hits[0])
	tv.action_triggered.disconnect(cb)
	var repeat_ok: bool = tn == "hammer" and held_hits >= 3 and stopped_hits == held_hits
	print("PAD hold_repeat tool=%s hits_held=%d hits_after_release=%d ok=%s" % [tn, held_hits, stopped_hits, str(repeat_ok)])
	ok_all = ok_all and repeat_ok

	# 8b) Бег — нажатие L3 (переключатель, не удержание), присед — нажатие B/○ (переключатель).
	await _wait_phys(4)
	var sp0: bool = player._pad_sprint_on
	await _pad_hold_tap(JOY_BUTTON_LEFT_STICK)
	var sp1: bool = player._pad_sprint_on
	await _pad_hold_tap(JOY_BUTTON_LEFT_STICK)
	var sp2: bool = player._pad_sprint_on
	await _pad_hold_tap(JOY_BUTTON_B)
	await _wait_phys(10)
	var cr1: bool = player._pad_crouch_on
	var cr1_actual: bool = player._crouch_t > 0.35
	await _pad_hold_tap(JOY_BUTTON_B)
	await _wait_phys(16)
	var cr2: bool = player._pad_crouch_on
	var cr2_actual: bool = player._crouch_t < 0.35
	var toggles_ok: bool = (not sp0) and sp1 and (not sp2) and cr1 and cr1_actual and (not cr2) and cr2_actual
	print("PAD toggles sprint=%s->%s->%s crouch=%s->%s crouch_t=%s->%s ok=%s" % [str(sp0), str(sp1), str(sp2), str(cr1), str(cr2), str(cr1_actual), str(cr2_actual), str(toggles_ok)])
	ok_all = ok_all and toggles_ok

	# 9) Машина: Y — сесть/выйти, R2/RT — газ, L2/LT — тормоз/назад, левый стик — руль.
	var car: CarVehicle = world.vehicle if world != null else null
	var car_ok := false
	if car != null and is_instance_valid(car):
		var cp := car.global_position
		player.global_position = cp + Vector3(-1.75, 0.1, 0.25)
		player.velocity = Vector3.ZERO
		await _wait_phys(6)
		await get_tree().process_frame
		await _pad_tap(JOY_BUTTON_Y)
		await _wait_phys(4)
		await get_tree().process_frame
		var in_car: bool = player.vehicle == car
		var cross_car_off: bool = not sandbox_ui._crosshair.visible
		car.speed = 0.0
		car.steer = 0.0
		car.gear_idx = 2
		car.global_position = Vector3(10.75, world._terrain_surface_y(10.75, 11.5), 11.5)
		car.rotation.y = 0.0
		car.snap_camera()
		player.global_position = car.global_position
		await _wait_phys(4)
		var z0: float = car.global_position.z
		_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _wait_phys(50)
		var fwd_speed: float = car.speed
		var dz: float = car.global_position.z - z0
		# В headless ось левого стика задаётся событием геймпада; в оконном режиме ОС опрашивает
		# реальное устройство и перекрывает синтетическую ось, поэтому руль там проверяем клавишей D.
		if is_headless_test:
			_pad_axis(JOY_AXIS_LEFT_X, 0.8)
		else:
			Input.action_press("move_right")
		await _wait_phys(25)
		var steer_v: float = car.steer
		var pivot_v: float = (car.wheel_pivots[0] as Node3D).rotation.y
		if is_headless_test:
			_pad_axis(JOY_AXIS_LEFT_X, 0.0)
		else:
			Input.action_release("move_right")
		_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		_pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
		await _wait_phys(140)
		var rev_speed: float = car.speed
		_pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
		var hint_ok: bool = car._hud_hint.text.find("xbox_rt.png") >= 0 and car._hud_hint.text.find("xbox_lt.png") >= 0
		await get_tree().process_frame
		await _pad_tap(JOY_BUTTON_Y)
		await _wait_phys(4)
		await get_tree().process_frame
		var out_car: bool = player.vehicle == null
		var cross_back_on: bool = sandbox_ui._crosshair.visible
		car_ok = in_car and cross_car_off and cross_back_on and fwd_speed > 1.0 and dz < -1.0 and (absf(steer_v) > 0.05 or absf(pivot_v) > 0.05) and rev_speed < -0.1 and hint_ok and out_car
		print("PAD car in=%s cross_hidden=%s cross_back=%s fwd=%.2f dz=%.2f steer=%.2f pivot=%.2f rev=%.2f hint=%s out=%s ok=%s" % [str(in_car), str(cross_car_off), str(cross_back_on), fwd_speed, dz, steer_v, pivot_v, rev_speed, str(hint_ok), str(out_car), str(car_ok)])
	else:
		print("PAD car vehicle missing")
	ok_all = ok_all and car_ok

	print("PAD ok=%s" % str(ok_all))


func _capture(path: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Ждём новый отрисованный кадр, но не бесконечно: если окно перестало рисоваться
	# (свёрнуто/полностью перекрыто), просто пропускаем кадр, а не зависаем.
	var before := _post_draw_count
	var t0 := Time.get_ticks_msec()
	while _post_draw_count == before and Time.get_ticks_msec() - t0 < 2200:
		await get_tree().process_frame
	if _post_draw_count == before:
		return
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("CAPTURE ", path)


## Обзорный кадр самолёта с произвольной камеры (для автотеста и скриншотов документации).
func _boeing_showcase_shot(path: String, cam_pos: Vector3, look_pos: Vector3, fov: float = 56.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var prev: Camera3D = get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.name = "ShowcaseCam"
	cam.fov = fov
	cam.near = 0.05
	cam.far = 700.0
	add_child(cam)
	cam.look_at_from_position(cam_pos, look_pos, Vector3.UP)
	cam.current = true
	var menu_was: bool = menu_root != null and menu_root.visible
	var hud_was: bool = hud != null and hud.visible
	if menu_was:
		menu_root.visible = false
	if start_root != null:
		start_root.visible = false
	if hud != null:
		hud.visible = false
	_showcase_active = true
	await get_tree().process_frame
	await get_tree().process_frame
	await _capture(path)
	_showcase_active = false
	if menu_was and menu_root != null and state == State.MENU:
		menu_root.visible = true
	if hud_was and hud != null:
		hud.visible = true
	cam.queue_free()
	if prev != null and is_instance_valid(prev):
		prev.current = true


func _mouse_click(pos: Vector2) -> void:
	# UI-координаты (логический вьюпорт) переводим в пиксели окна: в headless окно
	# может быть 64×64 при логическом вьюпорте 1280×1280, и клик мимо окна теряется.
	var vp_rect := get_viewport().get_visible_rect().size
	var win_size := Vector2(get_window().size)
	var wpos := Vector2(pos.x * win_size.x / maxf(1.0, vp_rect.x), pos.y * win_size.y / maxf(1.0, vp_rect.y))
	var mm := InputEventMouseMotion.new()
	mm.position = wpos
	mm.global_position = wpos
	Input.parse_input_event(mm)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = wpos
	ev.global_position = wpos
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var ev2 := InputEventMouseButton.new()
	ev2.button_index = MOUSE_BUTTON_LEFT
	ev2.pressed = false
	ev2.position = wpos
	ev2.global_position = wpos
	Input.parse_input_event(ev2)


func _key_event(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _release_move_keys() -> void:
	for c in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_SPACE]:
		_key_event(c, false)


func _hspeed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func _all_cluster_sizes() -> Array:
	var out: Array = []
	for rec in world.voxel.dynamic_records:
		var rb = rec["rb"]
		if is_instance_valid(rb) and rb.has_meta("cluster_cells"):
			out.append((rb.get_meta("cluster_cells") as Dictionary).size())
	return out


func _largest_cluster() -> int:
	var best := 0
	for rec in world.voxel.dynamic_records:
		var rb = rec["rb"]
		if is_instance_valid(rb) and rb.has_meta("cluster_cells"):
			best = maxi(best, (rb.get_meta("cluster_cells") as Dictionary).size())
	return best


func _largest_cluster_rb() -> RigidBody3D:
	var best: RigidBody3D = null
	var best_n := 0
	for rec in world.voxel.dynamic_records:
		var rb = rec["rb"]
		if is_instance_valid(rb) and rb.has_meta("cluster_cells"):
			var n: int = (rb.get_meta("cluster_cells") as Dictionary).size()
			if n > best_n:
				best_n = n
				best = rb
	return best


func _count_props() -> int:
	var n := 0
	for ch in world.get_children():
		if ch is DestructibleProp:
			n += 1
	return n


func _aim_at(pos: Vector3, target: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	var eye := pos + Vector3(0, PlayerController.EYE_HEIGHT, 0)
	var d := target - eye
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.rotation.y = player.yaw


func _find_prop(p_kind: String, index: int = 0) -> DestructibleProp:
	var i := 0
	for ch in world.get_children():
		if ch is DestructibleProp and (ch as DestructibleProp).kind == p_kind:
			if i == index:
				return ch
			i += 1
	return null


## Наводит игрока на ближайший к его глазам оставшийся воксель предмета (для ударов по мебели в тестах).
func _aim_prop(from: Vector3, prop: DestructibleProp) -> void:
	if prop == null or not is_instance_valid(prop) or prop.cells.is_empty():
		return
	var eye := from + Vector3(0.0, PlayerController.EYE_HEIGHT, 0.0)
	var best := Vector3.ZERO
	var bd := 1.0e18
	for ck in prop.cells.keys():
		var wp: Vector3 = prop.to_global(prop.cell_local(ck))
		var d: float = wp.distance_squared_to(eye)
		if d < bd:
			bd = d
			best = wp
	_aim_at(from, best)


func _autotest_furniture(out_dir: String) -> void:
	# Воксельная мебель: обзор новых моделей в комнатах и во дворе + разрушение инструментами и взрывом.
	profile.peak_online = 5000
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["hammer", "drill", "rpg", "c4"]
	profile.owned_streamers = ["hero"]
	profile.selected_streamer = "hero"
	profile.selected_map = "house2"
	profile.ensure_loadout_valid()
	_load_world("house2")
	await get_tree().create_timer(0.9).timeout
	var shots := [
		["living", Vector3(-0.85, 1.7, 4.25), Vector3(-3.45, 0.95, 1.55), 70.0],
		["dining", Vector3(0.7, 1.72, 0.35), Vector3(2.9, 1.02, 2.2), 66.0],
		["kitchen", Vector3(-1.0, 1.82, -2.1), Vector3(-3.4, 1.0, -4.05), 70.0],
		["utility", Vector3(3.75, 1.72, -0.75), Vector3(0.95, 0.8, -3.35), 68.0],
		["bedroom_left", Vector3(-1.4, 4.72, 0.35), Vector3(-3.4, 4.1, 3.2), 68.0],
		["bedroom_right", Vector3(1.1, 4.72, 0.3), Vector3(2.6, 4.1, 3.2), 68.0],
		["yard_barrels", Vector3(3.3, 1.55, 13.4), Vector3(6.75, 0.55, 10.6), 58.0],
		["yard_bench", Vector3(-2.0, 1.35, 12.2), Vector3(-5.6, 0.7, 8.95), 58.0],
		["yard_mailbox", Vector3(0.9, 1.35, 15.25), Vector3(2.35, 0.85, 17.1), 50.0],
	]
	for sh in shots:
		await _boeing_showcase_shot(out_dir + "/furniture_%s.png" % str(sh[0]), sh[1], sh[2], float(sh[3]))
	# Итоги сборки моделей: число вокселей у ключевой мебели.
	var counts := []
	for pk in ["sofa", "tv", "table", "chair", "shelf", "fridge", "counter", "washer", "bed", "wardrobe", "crate", "barrel", "lamp", "bench", "mailbox", "bin"]:
		var pr := _find_prop(pk)
		if pr != null:
			counts.append("%s=%d" % [pk, pr._total_cells])
	print("FURNITURE models %s" % " ".join(counts))
	# --- Разрушение ровно как у стен: воронка/канал по твёрдости и вязкости, без отлёта предмета ---
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	var before := _count_props()
	var tv := _find_prop("tv")
	var tv_cells0: int = tv._total_cells if tv != null else 0
	var tv_pos0: Vector3 = tv.global_position if tv != null else Vector3.ZERO
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.4).timeout
	# Первый удар кувалдой: воронка как у стены, ТВ остаётся на месте (без отлёта) и крошится дальше.
	_aim_prop(Vector3(-1.7, 0.56, 2.15), tv)
	await get_tree().create_timer(0.3).timeout
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.42).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.45).timeout
	var tv_cells1: int = tv.cells.size() if (tv != null and is_instance_valid(tv)) else -1
	var tv_shift1: float = tv.global_position.distance_to(tv_pos0) if (tv != null and is_instance_valid(tv)) else -1.0
	await _capture(out_dir + "/furniture_tv_crater.png")
	print("FURNITURE hammer_tv_1hit props=%d tv_cells=%d->%d broken=%s moved=%.3f debris=%d" % [_count_props(), tv_cells0, tv_cells1, str(tv == null or not is_instance_valid(tv) or tv.broken), tv_shift1, world._debris.size()])
	# Добиваем ТВ кувалдой: каждый следующий удар выбивает новую воронку в оставшихся вокселях.
	var swings := 1
	while swings < 8 and tv != null and is_instance_valid(tv) and not tv.broken and not tv.cells.is_empty():
		swings += 1
		_aim_prop(Vector3(-1.7, 0.56, 2.15), tv)
		await get_tree().create_timer(0.25).timeout
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.42).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.45).timeout
	print("FURNITURE hammer_tv swings=%d props=%d->%d tv_cells0=%d tv_left=%d tv_exists=%s debris=%d" % [swings, before, _count_props(), tv_cells0, tv.cells.size() if (tv != null and is_instance_valid(tv)) else 0, str(tv != null and is_instance_valid(tv) and not tv.broken), world._debris.size()])
	await _capture(out_dir + "/furniture_after_tv.png")
	# Кувалда по дивану: вырывает воксельную воронку, диван остаётся стоять на месте.
	var sofa := _find_prop("sofa")
	var sofa0: int = sofa._total_cells if sofa != null else 0
	var sofa_pos0: Vector3 = sofa.global_position if sofa != null else Vector3.ZERO
	_aim_prop(Vector3(-0.7, 0.56, 1.7), sofa)
	await get_tree().create_timer(0.3).timeout
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.45).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.45).timeout
	var sofa_shift: float = sofa.global_position.distance_to(sofa_pos0) if (sofa != null and is_instance_valid(sofa)) else -1.0
	print("FURNITURE hammer_sofa cells=%d->%d broken=%s moved=%.3f debris=%d" % [sofa0, sofa.cells.size() if (sofa != null and is_instance_valid(sofa)) else -1, str(sofa == null or not is_instance_valid(sofa) or sofa.broken), sofa_shift, world._debris.size()])
	await _capture(out_dir + "/furniture_after_sofa.png")
	# Дрель по обеденному столу (слот 2): канал вдоль взгляда, как в стене.
	var tbl := _find_prop("table", 1)
	if tbl == null:
		tbl = _find_prop("table")
	var tbl0: int = tbl._total_cells if tbl != null else 0
	player.tool_view.select_slot(1)
	await get_tree().create_timer(0.7).timeout
	_aim_prop(Vector3(1.35, 0.56, 2.2), tbl)
	await get_tree().create_timer(0.3).timeout
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.5).timeout
	await _capture(out_dir + "/furniture_drill_table.png")
	await get_tree().create_timer(0.9).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.35).timeout
	print("FURNITURE drill_table cells=%d->%d broken=%s debris=%d" % [tbl0, tbl.cells.size() if (tbl != null and is_instance_valid(tbl)) else -1, str(tbl == null or not is_instance_valid(tbl) or tbl.broken), world._debris.size()])
	# Взрыв C-4 у взрывных баков во дворе: баки детонируют, мебель рядом разлетается кубиками.
	var barrels_before := 0
	for ch in world.get_children():
		if ch is DestructibleProp and (ch as DestructibleProp).kind == "barrel":
			barrels_before += 1
	# Смотрим на баки со стороны двора: игрок у дорожки, камера направлена на площадку с баками.
	_aim_at(Vector3(2.9, 0.56, 14.15), Vector3(6.75, 0.75, 10.6))
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.6).timeout
	world._explode_at(Vector3(6.7, 0.7, 10.6), 2.35, 6.0, "c4")
	await get_tree().create_timer(0.22).timeout
	await _capture(out_dir + "/furniture_explosion.png")
	await get_tree().create_timer(1.0).timeout
	var barrels_after := 0
	for ch in world.get_children():
		if ch is DestructibleProp and (ch as DestructibleProp).kind == "barrel":
			barrels_after += 1
	print("FURNITURE explosion barrels=%d->%d props_now=%d debris=%d dyn_voxels=%d" % [barrels_before, barrels_after, _count_props(), world._debris.size(), world.voxel.get_dynamic_count()])
	await _capture(out_dir + "/furniture_after_explosion.png")
	# --- Падение воксельных предметов с высоты: край, которым предмет упал, рассыпается кубиками ---
	_restart_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	var crate := _find_prop("crate")
	var crate0: int = crate._total_cells if crate != null else 0
	if crate != null:
		crate.global_position = Vector3(4.1, 1.25, 13.0)
		crate.linear_velocity = Vector3.ZERO
		crate.angular_velocity = Vector3.ZERO
		crate.sleeping = false
	await get_tree().create_timer(1.0).timeout
	var crate1: int = crate.cells.size() if (crate != null and is_instance_valid(crate)) else -1
	print("FURNITURE fall_small crate cells=%d->%d frac=%.4f broken=%s" % [crate0, crate1, float(crate0 - crate1) / float(maxi(1, crate0)) if crate1 >= 0 else -1.0, str(crate == null or not is_instance_valid(crate) or crate.broken)])
	var chair := _find_prop("chair")
	var chair0: int = chair._total_cells if chair != null else 0
	var debris_fall0: int = world._debris.size()
	if chair != null:
		chair.global_position = Vector3(2.25, 7.4, 12.1)
		chair.linear_velocity = Vector3.ZERO
		chair.angular_velocity = Vector3.ZERO
		chair.sleeping = false
	await get_tree().create_timer(0.55).timeout
	await _capture(out_dir + "/furniture_fall_midair.png")
	await get_tree().create_timer(1.5).timeout
	var chair1: int = chair.cells.size() if (chair != null and is_instance_valid(chair)) else -1
	print("FURNITURE fall_high chair cells=%d->%d frac=%.3f broken=%s debris=%d->%d" % [chair0, chair1, float(chair0 - chair1) / float(maxi(1, chair0)) if chair1 >= 0 else -1.0, str(chair == null or not is_instance_valid(chair) or chair.broken), debris_fall0, world._debris.size()])
	await _capture(out_dir + "/furniture_fall_landed.png")


func _car_test_key(key: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = true
	ev.set_meta("sb_test", true)
	return ev


func _car_test_block(vw: VoxelWorld, wx: float, wz: float) -> Vector2i:
	var l: Vector3 = vw.to_local(Vector3(wx, 0.0, wz))
	return Vector2i(floori(l.x / 0.5), floori(l.z / 0.5))


## Тестовая стена 2,5 × 2,0 × 0,5 м из блоков 0,5 м в открытой части двора (левый двор).
func _car_test_build(cx: float, wz: float, mat: int) -> Dictionary:
	var vw: VoxelWorld = world.voxel
	var gy: float = world._terrain_surface_y(cx, wz)
	var b := _car_test_block(vw, cx, wz)
	var by0: int = floori((gy - 0.25) / 0.5)
	vw.fill_box(Vector3i(b.x - 2, by0, b.y), Vector3i(b.x + 2, by0 + 3, b.y), mat)
	# set_cell после финальной сборки карты сам не помечает чанки грязными — помечаем вручную.
	var sub: int = VoxelWorld.SUB
	for fx in range((b.x - 2) * sub, (b.x + 3) * sub):
		for fy in range(by0 * sub, (by0 + 4) * sub):
			for fz in range(b.y * sub, b.y * sub + sub):
				vw._mark_cell_dirty(Vector3i(fx, fy, fz))
	vw._rebuild_dirty()
	var face_z: float = vw.position.z + float(b.y + 1) * 0.5
	var cx_world: float = vw.position.x + (float(b.x) + 0.5) * 0.5
	await get_tree().physics_frame
	return {"face_z": face_z, "center_x": cx_world, "gy": gy, "bx": b.x, "bz": b.y, "by0": by0}


func _car_test_place(car: CarVehicle, cx: float, face_z: float, v: float) -> void:
	var z: float = face_z + 2.15 + 0.45
	car.global_position = Vector3(cx, world._terrain_surface_y(cx, z), z)
	car.rotation = Vector3(0.0, 0.0, 0.0)
	car.speed = v
	car.steer = 0.0
	car.gear_idx = 2
	car._impact_cd = 0.0
	car._dyn_cd.clear()
	car._cam_yaw = 0.0
	car._cam_pitch = 0.28
	if car.driver != null:
		player.global_position = car.global_position
	car.snap_camera()


func _car_wait_impact(car: CarVehicle, frames: int = 150) -> bool:
	var c0: int = car.impact_count
	for i in frames:
		await get_tree().physics_frame
		if car.impact_count > c0:
			return true
	if car.impact_count <= c0:
		print("CAR wait_timeout pos=%s speed=%.2f cd=%.2f impacts=%d" % [str(car.global_position.snapped(Vector3(0.01, 0.01, 0.01))), car.speed, car._impact_cd, car.impact_count])
	return car.impact_count > c0


func _autotest_car(out_dir: String) -> void:
	_autotest_lock_input()
	# Воксельная машина у двухэтажного дома: внешний вид, посадка/третье лицо, вождение,
	# передачи, фары, столкновения на разных скоростях, двигатель/дым и выход.
	profile.peak_online = 5000
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["hammer", "drill", "rpg", "c4"]
	profile.owned_streamers = ["hero"]
	profile.selected_streamer = "hero"
	profile.selected_map = "house2"
	profile.ensure_loadout_valid()
	_load_world("house2")
	await get_tree().create_timer(0.8).timeout
	_start_round()
	stream._donation_timer = 9999.0
	stream._vote_timer = 9999.0
	stream._event_timer = 9999.0
	stream.cfg_clip_meter_mult = 0.0
	await get_tree().create_timer(0.6).timeout
	var car: CarVehicle = world.vehicle
	if car == null or not is_instance_valid(car):
		print("CAR FAIL нет машины у дома")
		return
	var cp: Vector3 = car.global_position
	print("CAR spawn pos=%s paint=%d/%s cells=%d in_paints=%s dist_house=%.1f" % [str(cp.snapped(Vector3(0.01, 0.01, 0.01))), car.paint_index, car.paint_name, car._total_cells, str(car.paint_index >= 0 and car.paint_index < CarVehicle.PAINTS.size()), Vector2(cp.x, cp.z).length()])

	# Обзорные кадры машины до повреждений.
	await _boeing_showcase_shot(out_dir + "/vehicle_front34.png", cp + Vector3(-4.2, 1.72, -4.4), cp + Vector3(0.0, 0.66, 0.0), 44.0)
	await _boeing_showcase_shot(out_dir + "/vehicle_side.png", cp + Vector3(-5.9, 2.55, 0.7), cp + Vector3(0.0, 0.58, 0.0), 46.0)
	await _boeing_showcase_shot(out_dir + "/vehicle_rear34.png", cp + Vector3(-4.8, 1.78, 4.2), cp + Vector3(0.0, 0.68, -0.2), 44.0)
	await _boeing_showcase_shot(out_dir + "/vehicle_interior.png", cp + Vector3(0.55, 1.58, -3.15), cp + Vector3(-0.05, 0.93, 0.25), 42.0)

	# --- Посадка по E: вид переключается на третье лицо ---
	player.global_position = cp + Vector3(-1.75, 0.1, 0.25)
	player.velocity = Vector3.ZERO
	await _wait_phys(6)
	await get_tree().process_frame
	await get_tree().process_frame
	var prompt_before: bool = car._prompt.visible
	player._unhandled_input(_car_test_key(KEY_E))
	await _wait_phys(4)
	await get_tree().process_frame
	await get_tree().process_frame
	var cam_dist: float = car.cam.global_position.distance_to(car.global_position)
	var cross_off: bool = hud != null and hud._crosshair != null and not hud._crosshair.visible
	print("CAR enter prompt=%s in_car=%s driver_ok=%s cam_current=%s player_cam_off=%s third_person=%s cam_dist=%.2f player_hidden=%s hud=%s crosshair_off=%s gear=%s" % [str(prompt_before), str(player.vehicle == car), str(car.driver == player), str(car.cam.current), str(not player.camera.current), str(cam_dist > 3.5), cam_dist, str(not player.visible), str(car._hud_layer.visible), str(cross_off), car.gear_name()])
	await _capture(out_dir + "/vehicle_third_person.png")

	# --- Фары по F ---
	car._unhandled_input(_car_test_key(KEY_F))
	await get_tree().process_frame
	await get_tree().process_frame
	var lights_on_ok: bool = car.lights_on and car._mi_head.visible and bool(car._head_spots[0].visible)
	await _capture(out_dir + "/vehicle_lights_on.png")
	car._unhandled_input(_car_test_key(KEY_F))
	await get_tree().process_frame
	var lights_off_ok: bool = (not car.lights_on) and (not car._mi_head.visible) and not bool(car._head_spots[0].visible)
	print("CAR lights on_ok=%s off_ok=%s" % [str(lights_on_ok), str(lights_off_ok)])

	# --- Вождение: вперёд, руль, передачи, задний ход ---
	car.speed = 0.0
	car.steer = 0.0
	car.gear_idx = 2
	car.global_position = Vector3(10.75, world._terrain_surface_y(10.75, 11.5), 11.5)
	car.rotation.y = 0.0
	car.snap_camera()
	player.global_position = car.global_position
	await _wait_phys(4)
	var z0: float = car.global_position.z
	var spin0: float = car._wheel_spin
	Input.action_press("move_forward")
	await _wait_phys(75)
	var spin_moving: float = car._wheel_spin
	var mesh_rot_moving: float = (car.wheel_meshes[0] as Node3D).rotation.x
	Input.action_release("move_forward")
	var drive_speed: float = car.speed
	var drive_dz: float = car.global_position.z - z0
	var wheel_spin_ok: bool = absf(spin_moving - spin0) > 3.0 and absf(mesh_rot_moving - spin_moving) < 0.08
	await _capture(out_dir + "/vehicle_driving.png")
	# Руль: отдельный прогон с места, чтобы пауза на скриншот не влияла на скорость.
	car.speed = 0.0
	car.steer = 0.0
	car.gear_idx = 2
	car.global_position = Vector3(10.75, world._terrain_surface_y(10.75, 11.5), 11.5)
	car.rotation.y = 0.0
	car.snap_camera()
	await _wait_phys(4)
	var yaw0: float = car.rotation.y
	Input.action_press("move_forward")
	Input.action_press("move_right")
	await _wait_phys(48)
	var front_pivot_turn: float = (car.wheel_pivots[0] as Node3D).rotation.y
	var rear_pivot_turn: float = (car.wheel_pivots[2] as Node3D).rotation.y
	Input.action_release("move_right")
	Input.action_release("move_forward")
	var steer_yaw: float = car.rotation.y - yaw0
	await _wait_phys(4)
	var pivot_ok: bool = front_pivot_turn < -0.08 and absf(rear_pivot_turn) < 0.001
	print("CAR drive speed=%.2f dz=%.2f moved_forward=%s steer_dyaw=%.3f steered=%s wheel_spin_delta=%.2f mesh_rot=%.2f wheels_spin_ok=%s front_pivot=%.3f rear_pivot=%.3f wheels_pivot_ok=%s" % [drive_speed, drive_dz, str(drive_dz < -2.0), steer_yaw, str(absf(steer_yaw) > 0.08), spin_moving - spin0, mesh_rot_moving, str(wheel_spin_ok), front_pivot_turn, rear_pivot_turn, str(pivot_ok)])

	# Передачи: 1 -> 2, вниз до R, вверх обратно до 1; задний ход.
	car.speed = 0.0
	car.rotation.y = 0.0
	car.global_position = Vector3(10.75, world._terrain_surface_y(10.75, 8.5), 8.5)
	car.snap_camera()
	await _wait_phys(4)
	car.shift_up()
	var g_after_up: String = car.gear_name()
	car.shift_down()
	car.shift_down()
	car.shift_down()
	var g_after_down: String = car.gear_name()
	var zr0: float = car.global_position.z
	Input.action_press("move_back")
	await _wait_phys(42)
	Input.action_release("move_back")
	var rev_speed: float = car.speed
	var rev_dz: float = car.global_position.z - zr0
	car.shift_up()
	car.shift_up()
	var g_back: String = car.gear_name()
	await _wait_phys(6)
	print("CAR gears up=%s down=%s back=%s rev_speed=%.2f rev_dz=%.2f reversed=%s" % [g_after_up, g_after_down, g_back, rev_speed, rev_dz, str(rev_speed < -1.0 and rev_dz > 0.4)])

	# --- Столкновения: прочная стена (бетон) на медленной, средней и быстрой скорости ---
	car.speed = 0.0
	car.steer = 0.0
	car.gear_idx = 2
	await _wait_phys(4)
	var w_slow: Dictionary = await _car_test_build(-9.2, 11.0, VoxelMaterials.Mat.CONCRETE)
	_car_test_place(car, float(w_slow["center_x"]), float(w_slow["face_z"]), 2.0)
	var hit1: bool = await _car_wait_impact(car)
	await _wait_phys(6)
	await get_tree().process_frame
	var slow_car: int = car.last_impact_removed_car
	var slow_tgt: int = car.last_impact_removed_target
	var slow_strong: bool = car.last_impact_strong
	print("CAR crash_slow hit=%s strong=%s speed=%.1f target=%d car=%d" % [str(hit1), str(slow_strong), car.last_impact_speed, slow_tgt, slow_car])
	car._cam_yaw = 1.18
	car._cam_pitch = 0.30
	car.snap_camera()
	await get_tree().process_frame
	await _capture(out_dir + "/vehicle_crash_slow.png")

	var w_med: Dictionary = await _car_test_build(-6.4, 11.0, VoxelMaterials.Mat.CONCRETE)
	_car_test_place(car, float(w_med["center_x"]), float(w_med["face_z"]), 8.0)
	var hit2: bool = await _car_wait_impact(car)
	await _wait_phys(6)
	await get_tree().process_frame
	var med_car: int = car.last_impact_removed_car
	var med_tgt: int = car.last_impact_removed_target
	print("CAR crash_medium hit=%s strong=%s speed=%.1f target=%d car=%d" % [str(hit2), str(car.last_impact_strong), car.last_impact_speed, med_tgt, med_car])
	car._cam_yaw = 1.18
	car._cam_pitch = 0.30
	car.snap_camera()
	await get_tree().process_frame
	await _capture(out_dir + "/vehicle_crash_medium.png")

	# --- Непрочный материал (дерево): машина проламывает проём и проезжает ---
	var w_wood: Dictionary = await _car_test_build(-3.6, 11.0, VoxelMaterials.Mat.WOOD)
	_car_test_place(car, float(w_wood["center_x"]), float(w_wood["face_z"]), 6.0)
	Input.action_press("move_forward")
	await _wait_phys(38)
	Input.action_release("move_forward")
	await _wait_phys(4)
	var wood_strong: bool = car.last_impact_strong
	var wood_car: int = car.last_impact_removed_car
	var wood_tgt: int = car.last_impact_removed_target
	var wood_passed: bool = car.global_position.z < float(w_wood["face_z"]) - 0.6
	var vwd: VoxelWorld = world.voxel
	var wleft := 0
	for fx in range((int(w_wood["bx"]) - 2) * 4, (int(w_wood["bx"]) + 3) * 4):
		for fy in range(int(w_wood["by0"]) * 4, (int(w_wood["by0"]) + 4) * 4):
			for fz in range(int(w_wood["bz"]) * 4, int(w_wood["bz"]) * 4 + 4):
				if vwd.cells.has(Vector3i(fx, fy, fz)):
					wleft += 1
	print("CAR crash_fragile strong=%s target=%d car=%d passed=%s z=%.2f wall_z=%.2f speed=%.2f wall_left=%d" % [str(wood_strong), wood_tgt, wood_car, str(wood_passed), car.global_position.z, float(w_wood["face_z"]), car.speed, wleft])
	await get_tree().process_frame
	await _boeing_showcase_shot(out_dir + "/vehicle_crash_fragile.png", Vector3(float(w_wood["center_x"]) + 3.0, float(w_wood["gy"]) + 2.1, float(w_wood["face_z"]) + 4.6), Vector3(float(w_wood["center_x"]), float(w_wood["gy"]) + 0.75, float(w_wood["face_z"]) - 0.6), 46.0)

	# --- Быстрый удар в бетон: много кубиков (прошлая живучесть), двигатель не ломается ---
	var w_fast: Dictionary = await _car_test_build(-0.8, 11.0, VoxelMaterials.Mat.CONCRETE)
	_car_test_place(car, float(w_fast["center_x"]), float(w_fast["face_z"]), 18.0)
	var hit4: bool = await _car_wait_impact(car)
	await _wait_phys(5)
	await get_tree().process_frame
	var fast_car: int = car.last_impact_removed_car
	var fast_tgt: int = car.last_impact_removed_target
	print("CAR crash_fast hit=%s strong=%s speed=%.1f target=%d car=%d" % [str(hit4), str(car.last_impact_strong), car.last_impact_speed, fast_tgt, fast_car])
	car._cam_yaw = 1.18
	car._cam_pitch = 0.30
	car.snap_camera()
	await get_tree().process_frame
	await _capture(out_dir + "/vehicle_crash_fast.png")
	var scale_ok: bool = med_car > slow_car and fast_car > med_car and med_tgt > slow_tgt and fast_tgt > med_tgt and (not slow_strong) == false and not wood_strong and wood_passed
	var prev_durability_ok: bool = slow_car >= 18 and slow_car <= 34 and med_car >= 140 and med_car <= 210 and fast_car >= 620 and fast_car <= 800
	print("CAR scaling ok=%s slow(car=%d,tgt=%d) medium(car=%d,tgt=%d) fast(car=%d,tgt=%d) fragile(tgt=%d,passed=%s) prev_durability_ok=%s (slow 18..34, medium 140..210, fast 620..800)" % [str(scale_ok), slow_car, slow_tgt, med_car, med_tgt, fast_car, fast_tgt, wood_tgt, str(wood_passed), str(prev_durability_ok)])

	# Механики поломки двигателя больше нет: после самого сильного удара машина по-прежнему едет.
	car.speed = 0.0
	car.steer = 0.0
	car.gear_idx = 2
	car.global_position = Vector3(10.75, world._terrain_surface_y(10.75, 11.5), 11.5)
	car.rotation.y = 0.0
	car._cam_yaw = 0.0
	car._cam_pitch = 0.28
	car._impact_cd = 0.0
	car._dyn_cd.clear()
	car.snap_camera()
	player.global_position = car.global_position
	await _wait_phys(4)
	var spin_after0: float = car._wheel_spin
	var z_after0: float = car.global_position.z
	Input.action_press("move_forward")
	await _wait_phys(75)
	Input.action_release("move_forward")
	var after_speed: float = car.speed
	var after_dz: float = car.global_position.z - z_after0
	var after_spin: float = car._wheel_spin - spin_after0
	var still_drives: bool = after_speed > 4.0 and after_dz < -2.0 and absf(after_spin) > 3.0
	print("CAR durable no_engine_break=true speed_after_fast=%.2f dz_after_fast=%.2f wheel_spin_after=%.2f still_drives=%s" % [after_speed, after_dz, after_spin, str(still_drives)])

	# --- Очень сильный удар колесом о бетонную тумбу: колесо отваливается ---
	var vw2: VoxelWorld = world.voxel
	var pwx := -6.2
	var pwz := 12.4
	var gy2: float = world._terrain_surface_y(pwx, pwz)
	var pb := _car_test_block(vw2, pwx, pwz)
	var pby0: int = floori((gy2 - 0.25) / 0.5)
	vw2.fill_box(Vector3i(pb.x, pby0, pb.y), Vector3i(pb.x + 1, pby0 + 3, pb.y), VoxelMaterials.Mat.CONCRETE)
	for fx in range(pb.x * 4, (pb.x + 2) * 4):
		for fy in range(pby0 * 4, (pby0 + 4) * 4):
			for fz in range(pb.y * 4, pb.y * 4 + 4):
				vw2._mark_cell_dirty(Vector3i(fx, fy, fz))
	vw2._rebuild_dirty()
	await get_tree().physics_frame
	var pillar_cx: float = vw2.position.x + (float(pb.x) + 1.0) * 0.5
	var pillar_fz: float = vw2.position.z + float(pb.y + 1) * 0.5
	var detach_before: int = car.detached_wheels
	_car_test_place(car, pillar_cx + 0.85, pillar_fz, 16.0)
	var hit5: bool = await _car_wait_impact(car)
	await _wait_phys(10)
	var wheel_detached_ok: bool = car.detached_wheels > detach_before and not bool(car.wheel_attached[0])
	print("CAR wheel_detach hit=%s attached=%s detached=%d->%d left_front_gone=%s" % [str(hit5), str(car.wheel_attached), detach_before, car.detached_wheels, str(not bool(car.wheel_attached[0]))])
	await get_tree().process_frame
	await _boeing_showcase_shot(out_dir + "/vehicle_wheel_detached.png", car.global_position + Vector3(-5.4, 1.8, -2.2), car.global_position + Vector3(0.0, 0.6, -0.2), 46.0)

	# --- Выход по E: снова первое лицо, игрок у двери, HUD машины скрыт ---
	var car_pos: Vector3 = car.global_position
	player._unhandled_input(_car_test_key(KEY_E))
	await _wait_phys(4)
	await get_tree().process_frame
	var exit_dist: float = player.global_position.distance_to(car_pos)
	var cross_back: bool = hud != null and hud._crosshair != null and hud._crosshair.visible
	print("CAR exit in_car=%s driver_clear=%s player_visible=%s player_cam=%s car_cam_off=%s hud_off=%s crosshair_back=%s exit_dist=%.2f collision_restored=%s" % [str(player.vehicle != null), str(car.driver == null), str(player.visible), str(player.camera.current), str(not car.cam.current), str(not car._hud_layer.visible), str(cross_back), exit_dist, str(player.collision_layer == 4 and player.collision_mask == 3)])
	await _capture(out_dir + "/vehicle_exit.png")

	# --- Машина ломается инструментами и взрывами целиком, включая колёса ---
	var c0: int = car.remaining_cell_count()
	var hood_pt: Vector3 = car.to_global(Vector3(0.0, 0.78, -2.0))
	var hammer_ok: bool = player._apply_hit("hammer", {"collider": car, "position": hood_pt, "normal": car.global_transform.basis.z})
	var c1: int = car.remaining_cell_count()
	var hammer_body: int = c0 - c1
	var wheel_i := 2
	var wheel_before: int = (car.wheel_sets[wheel_i] as Dictionary).size()
	var wpt: Vector3 = car.to_global((car.wheel_centers[wheel_i] as Vector3) + Vector3(-0.33, 0.0, 0.0))
	var wheel_hit: int = car.take_tool_hit(wpt, car.global_transform.basis * Vector3(-1, 0, 0), car.global_transform.basis * Vector3(0, 0, -1), "hammer", 1.0, 1.0)
	var wheel_after: int = (car.wheel_sets[wheel_i] as Dictionary).size() if bool(car.wheel_attached[wheel_i]) else 0
	print("CAR breakable tool_body=%d (%d->%d) apply_hit=%s tool_wheel=%d wheel_cells=%d->%d wheel_attached=%s" % [hammer_body, c0, c1, str(hammer_ok), wheel_hit, wheel_before, wheel_after, str(car.wheel_attached[wheel_i])])
	var blasts := 0
	var blast_offsets: Array = [Vector3(0.0, 0.6, -1.6), Vector3(0.0, 0.6, 1.6), Vector3(-0.6, 0.6, 0.0), Vector3(0.6, 0.6, 0.0), Vector3(0.0, 1.0, -0.6), Vector3(0.0, 0.4, 0.6)]
	while not car.broken and blasts < 18:
		var boff: Vector3 = blast_offsets[blasts % blast_offsets.size()]
		blasts += 1
		car.explode_hit(car.to_global(boff), 2.35, 8.5, "rpg", Vector3.UP, 1.0)
		await _wait_phys(2)
	await _wait_phys(25)
	var all_wheels_gone: bool = not bool(car.wheel_attached[0]) and not bool(car.wheel_attached[1]) and not bool(car.wheel_attached[2]) and not bool(car.wheel_attached[3])
	print("CAR destroyed broken=%s blasts=%d remaining=%d collision_off=%s wheels_gone=%s breakable_ok=%s" % [str(car.broken), blasts, car.remaining_cell_count(), str(car.collision_layer == 0 and car.collision_mask == 0), str(all_wheels_gone), str(car.broken and car.remaining_cell_count() == 0 and car.collision_layer == 0 and all_wheels_gone and hammer_body > 0 and wheel_hit > 0 and wheel_detached_ok)])
	await get_tree().process_frame
	await _boeing_showcase_shot(out_dir + "/vehicle_wreck.png", car.global_position + Vector3(4.6, 2.6, 2.2), car.global_position + Vector3(0.0, 0.5, 0.0), 48.0)


## Изоляция оконного автотеста от реального ввода: пока окно теста в фокусе, посторонние нажатия
## клавиш/мыши или дрейф геймпада не должны влиять на сценарий. События InputMap отвязываются, а
## тесты управляют действиями напрямую (Input.action_press / trigger_down / _aim_at).
func _autotest_lock_input() -> void:
	_autotest_lock_real_input = true
	get_viewport().gui_disable_input = true
	if player != null:
		player.lock_real_input = true
		player.poll_gamepad = false
	if sandbox_ui != null:
		sandbox_ui.set_process_input(false)
	for act in InputMap.get_actions():
		InputMap.action_erase_events(act)
		# Сбрасываем и состояние действий: нажатая до изоляции клавиша иначе «залипнет» навсегда,
		# потому что её отпускание уже не придёт на отвязанное действие.
		Input.action_release(act)


## Падение самолёта «кубическим» кувырканием: вращение сразу по трём осям вокруг центра масс,
## касание земли любой частью корпуса, предсказание фокуса земли и крушение. В оконном режиме делает
## кадр падающего самолёта снаружи (кувыркание на фоне неба).
func _autotest_fall(out_dir: String) -> void:
	_autotest_lock_input()
	profile = ProfileData.test_profile()
	profile.briefing_seen = true
	_sandbox_map = "boeing"
	_show_menu("sandbox")
	_start_sandbox_from_hub()
	for i in 20:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	var pr: Node3D = world.plane_root
	world.plane_state = "cruise"
	world.plane_time = 0.0
	world.plane_speed = 64.0
	world.plane_vy = 0.0
	world.plane_door_closed = true
	world.plane_pitch = 0.02
	world.plane_roll = 0.0
	pr.position = Vector3(0.0, GameWorld.BOEING_CRUISE_ALT, -120.0)
	pr.rotation = Vector3(0.02, 0.0, 0.0)
	# Синхронизируем предыдущую трансформацию: иначе перенос игрока на первом тике учтёт телепорт самолёта.
	world._plane_prev_xf = pr.global_transform
	# Игрок в салоне: при кувыркании он должен оставаться на борту.
	player.global_position = pr.global_transform * Vector3(0.0, 3.06, 8.0)
	player.velocity = Vector3.ZERO
	await _wait_phys(24)
	world._plane_start_falling()
	var q0: Quaternion = pr.global_transform.basis.get_rotation_quaternion()
	var max_tilt := 0.0
	var frames := 0
	var shot_done := false
	var pred_last: Vector2 = world._ground_focus_target()
	var pred_samples: Array = []
	while frames < 900 and world.plane_state != "crashed":
		await get_tree().physics_frame
		frames += 1
		var q: Quaternion = pr.global_transform.basis.get_rotation_quaternion()
		var ang := q0.angle_to(q)
		if ang > PI:
			ang = TAU - ang
		max_tilt = maxf(max_tilt, ang)
		if pred_samples.size() < 400:
			pred_samples.append(world._ground_focus_target())
		if not shot_done and frames == 42 and DisplayServer.get_name() != "headless":
			shot_done = true
			var look: Vector3 = pr.global_position + Vector3(0.0, 3.0, 0.0)
			await _boeing_showcase_shot(out_dir + "/boeing_falling_cube.png", look + Vector3(34.0, 9.0, 30.0), look, 58.0)
	var fall_t: float = float(frames) / 60.0
	if pred_samples.size() > 0:
		pred_last = pred_samples[pred_samples.size() - 1]
	var crash_pos: Vector2 = Vector2(world._plane_crash_world.x, world._plane_crash_world.z)
	var pred_err: float = Vector2(pred_last.x - crash_pos.x, pred_last.y - crash_pos.y).length()
	var eul: Vector3 = pr.rotation
	var low_at_crash: float = world._plane_lowest_y()
	var lp: Vector3 = pr.global_transform.affine_inverse() * player.global_position
	var parts := 0
	for pp in world.plane_wreck_parts:
		if is_instance_valid(pp):
			parts += 1
	print("FALL state=%s fall_t=%.2fs frames=%d max_tilt=%.2frad euler_deg=(%.0f,%.0f,%.0f) tumble=%s crash_pos=%s pred=%s pred_err=%.1fm player_local=%s on_floor=%s player_dead=%s hp=%.0f parts=%d low=%.2f" % [world.plane_state, fall_t, frames, max_tilt, rad_to_deg(eul.x), rad_to_deg(eul.y), rad_to_deg(eul.z), str(world.plane_tumble.snapped(Vector3(0.01, 0.01, 0.01))), str(crash_pos.snapped(Vector2(0.1, 0.1))), str(pred_last.snapped(Vector2(0.1, 0.1))), pred_err, str(lp.snapped(Vector3(0.01, 0.01, 0.01))), str(player.is_on_floor()), str(player.dead), player.health, parts, low_at_crash])
	# Через 2.3 с после крушения (как в автотесте boeing): игрок должен остаться жив на земле у обломков.
	await _wait_phys(15)
	await _wait_phys(125)
	var parts2 := 0
	for pp2 in world.plane_wreck_parts:
		if is_instance_valid(pp2):
			parts2 += 1
	print("FALL settle t=2.3s player_pos=%s on_floor=%s player_dead=%s hp=%.0f parts=%d ok=%s" % [str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01))), str(player.is_on_floor()), str(player.dead), player.health, parts2, str(not player.dead and player.health > 0.0 and parts2 >= 12)])


func _autotest_sky(out_dir: String) -> void:
	_autotest_lock_input()
	# Купол неба (SkyDome, радиус 250 м) должен следовать за активной камерой, чтобы на карте с самолётом
	# за пределами аэродрома (круиз/падение) небо не становилось чёрным.
	profile.selected_map = "boeing"
	_load_world("boeing")
	await get_tree().create_timer(0.7).timeout
	var w: GameWorld = world
	var pr: Node3D = w.plane_root
	# Ставим самолёт в точку круиза (высота ~115 м, z=-280 м — далеко за пределами купола у аэродрома).
	pr.position = Vector3(0.0, GameWorld.BOEING_CRUISE_ALT, -280.0)
	pr.rotation = Vector3(0.10, 0.0, 0.0)
	await _wait_phys(2)
	var cam := Camera3D.new()
	cam.name = "SkyTestCam"
	cam.fov = 58.0
	cam.near = 0.1
	cam.far = 700.0
	add_child(cam)
	cam.look_at_from_position(pr.global_transform * Vector3(-23.0, 8.0, 21.0), pr.global_transform * Vector3(0.0, 4.0, 0.0), Vector3.UP)
	cam.current = true
	var menu_was: bool = menu_root != null and menu_root.visible
	if menu_was:
		menu_root.visible = false
	if hud != null:
		hud.visible = false
	_showcase_active = true
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var dome: MeshInstance3D = w._sky_dome
	var d_cam: float = dome.global_position.distance_to(cam.global_position) if dome != null else -1.0
	var d_plane: float = dome.global_position.distance_to(pr.global_position) if dome != null else -1.0
	var dome_under_old_bug: float = dome.global_position.distance_to(Vector3.ZERO) if dome != null else -1.0
	print("SKY follow dome=%s cam=%s dist_cam=%.2f dist_plane=%.2f old_origin_dist=%.1f plane_z=%.1f ok=%s" % [str(dome.global_position.snapped(Vector3(0.1, 0.1, 0.1))) if dome != null else "null", str(cam.global_position.snapped(Vector3(0.1, 0.1, 0.1))), d_cam, d_plane, dome_under_old_bug, pr.position.z, str(d_cam < 0.5 and d_plane < 45.0)])
	await _capture(out_dir + "/boeing_sky_far.png")
	_showcase_active = false
	cam.queue_free()
	if menu_was and menu_root != null:
		menu_root.visible = true
	if hud != null:
		hud.visible = true


func _autotest_prop(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	await get_tree().create_timer(0.9).timeout
	var before := _count_props()
	# Телевизор в гостиной (кувалда)
	var tv := _find_prop("tv")
	_aim_prop(Vector3(-1.7, 0.56, 2.15), tv)
	await get_tree().create_timer(0.35).timeout
	var swings := 0
	while swings < 50 and tv != null and is_instance_valid(tv) and not tv.broken and not tv.cells.is_empty():
		swings += 1
		if swings > 1:
			_aim_prop(Vector3(-1.7, 0.56, 2.15), tv)
			await get_tree().create_timer(0.15).timeout
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.25).timeout
		if swings == 1:
			await _capture(out_dir + "/prop_hammer_swing.png")
		await get_tree().create_timer(0.25).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.35).timeout
	var after_tv := _count_props()
	var tv_left: int = tv.cells.size() if (tv != null and is_instance_valid(tv)) else 0
	print("PROP hammer swings=%d before=%d after_tv=%d destroyed=%d tv_left=%d" % [swings, before, after_tv, before - after_tv, tv_left])
	await _capture(out_dir + "/prop_after_tv.png")
	# Обеденный стол (дрель)
	_aim_at(Vector3(1.4, 0.56, 2.2), Vector3(2.9, 0.92, 2.2))
	player.tool_view.select_slot(1)
	await get_tree().create_timer(0.8).timeout
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.5).timeout
	await _capture(out_dir + "/prop_drill.png")
	await get_tree().create_timer(1.0).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.35).timeout
	var after_table := _count_props()
	print("PROP drill after_table=%d destroyed_total=%d dynamic=%d" % [after_table, before - after_table, world.voxel.get_dynamic_count()])
	await _capture(out_dir + "/prop_after.png")


func _tour_shot(out_dir: String, file_name: String, pos: Vector3, target: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	var d := target - pos
	player.yaw = atan2(-d.x, -d.z)
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	player.rotation.y = player.yaw
	await get_tree().create_timer(0.4).timeout
	# _process перезаписывает rotation.x головы через pitch — обновим после кадра
	player.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await get_tree().create_timer(0.25).timeout
	await _capture(out_dir + "/" + file_name + ".png")


func _autotest_mechanics(out_dir: String) -> void:
	_start_round()
	await get_tree().create_timer(0.9).timeout
	# 1. Ходьба
	var p0 := player.global_position
	_key_event(KEY_W, true)
	await get_tree().create_timer(1.0).timeout
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.3).timeout
	print("MECH walk_dist=%.2f from=%s to=%s" % [Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length(), str(p0), str(player.global_position)])

	# 2. Скорости на открытой дороге
	player.global_position = Vector3(-10.0, 0.08, 25.0)
	player.velocity = Vector3.ZERO
	player.yaw = -PI * 0.5
	player.rotation.y = player.yaw
	await get_tree().create_timer(0.25).timeout
	_key_event(KEY_W, true)
	await get_tree().create_timer(1.2).timeout
	var v_walk := _hspeed()
	_key_event(KEY_SHIFT, true)
	await get_tree().create_timer(1.0).timeout
	var v_sprint := _hspeed()
	_key_event(KEY_SHIFT, false)
	player.set_zone_state("puddle", true)
	await get_tree().create_timer(1.3).timeout
	var v_puddle := _hspeed()
	var st_puddle: String = player.get_boost_status()
	player.set_zone_state("puddle", false)
	await get_tree().create_timer(0.6).timeout
	player.set_zone_state("ice", true)
	await get_tree().create_timer(0.8).timeout
	var v_ice_drive := _hspeed()
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.5).timeout
	var v_ice_slide := _hspeed()
	player.set_zone_state("ice", false)
	await get_tree().create_timer(0.9).timeout
	player.grant_timed_boost("speed", 5.0, 1.4)
	_key_event(KEY_W, true)
	await get_tree().create_timer(1.2).timeout
	var v_speed_pad := _hspeed()
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.4).timeout
	print("MECH speeds walk=%.2f sprint=%.2f puddle=%.2f ice_drive=%.2f ice_slide=%.2f boost=%.2f status='%s'" % [v_walk, v_sprint, v_puddle, v_ice_drive, v_ice_slide, v_speed_pad, st_puddle])

	# 3. Зоны бустов (реальные Area3D)
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(9.4, 0.6, 11.2)
	await get_tree().create_timer(0.45).timeout
	var pad_status: String = player.get_boost_status()
	player.tool_view.select_slot(1)
	await get_tree().create_timer(0.5).timeout
	_key_event(KEY_W, true) # no-op movement check
	_key_event(KEY_W, false)
	var tpad := player.tool_view.get_target_slot()
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.55).timeout
	player.global_position = Vector3(2.4, 0.6, 10.2)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.4).timeout
	var puddle_status: String = player.get_boost_status()
	print("MECH zones speedpad='%s' tool_slot_after_select=%d puddle='%s'" % [pad_status, tpad, puddle_status])
	player.global_position = Vector3(9.0, 0.6, 6.9) # сойти с лужи
	await get_tree().create_timer(0.4).timeout

	# 4. Батут
	player.global_position = Vector3(-7.8, 1.4, 12.0)
	player.velocity = Vector3.ZERO
	var max_y := 0.0
	for i in 70:
		await get_tree().physics_frame
		max_y = maxf(max_y, player.global_position.y)
	print("MECH trampoline max_y=%.2f rise=%.2f" % [max_y, max_y - 0.2])
	await _capture(out_dir + "/mech_trampoline.png")

	# 5. Лестница на 2 этаж (дом 2, вдоль правой стены кладовой): снизу вверх
	player.global_position = Vector3(5.0, 0.56, -3.55)
	player.velocity = Vector3.ZERO
	player.yaw = PI
	player.rotation.y = PI
	player.pitch = 0.0
	await get_tree().create_timer(0.3).timeout
	var y_start := player.global_position.y
	_key_event(KEY_W, true)
	await get_tree().create_timer(2.5).timeout
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.3).timeout
	print("MECH stairs y_start=%.2f y_end=%.2f pos=%s" % [y_start, player.global_position.y, str(player.global_position)])
	await _capture(out_dir + "/mech_stairs.png")

	# 6. Взрыв бочки
	var barrel: DestructibleProp = null
	for ch in world.get_children():
		if ch is DestructibleProp and (ch as DestructibleProp).kind == "barrel":
			barrel = ch
			break
	player.global_position = Vector3(8.6, 0.1, 15.6)
	player.yaw = atan2(8.6 - 6.7, 15.6 - 10.7)
	player.rotation.y = player.yaw
	player.pitch = 0.0
	await get_tree().create_timer(0.35).timeout
	if barrel != null:
		var bpos := barrel.global_position
		barrel.take_hit(bpos + Vector3(0, 0.4, 0), Vector3(0.2, 0.4, 0.9).normalized(), 60.0, "hammer", 30.0)
		await get_tree().create_timer(0.14).timeout
		await _capture(out_dir + "/mech_explosion.png")
		await get_tree().create_timer(1.2).timeout
		await _capture(out_dir + "/mech_explosion_after.png")
		print("MECH barrel explosion done, dynamic=%d progress=%.3f" % [world.voxel.get_dynamic_count(), world.voxel.get_progress()])

	# 7. Логика задания и рекламы
	stream._donation_timer = 999.0
	stream.active_donation = {"id": 99, "donor": "Тестер", "amount": 100, "bonus": 80, "title": "Разрушь 10 кусков стен за 10 секунд", "task_type": "wall_blocks", "track": "wall", "target": 10, "progress": 0, "duration": 10.0, "time_left": 10.0}
	var before_money := stream.money
	stream._on_voxels_destroyed(160, "hammer", Vector3.ZERO, {VoxelMaterials.Mat.BRICK: 160})
	print("MECH task completed=%d failed=%d money_delta=%d active_empty=%s" % [stream.completed_tasks, stream.failed_tasks, stream.money - before_money, str(stream.active_donation.is_empty())])
	stream.add_ad_reward(500)
	print("MECH ad money=%d ad_money=%d" % [stream.money, stream.ad_money])
	await _capture(out_dir + "/mech_task_done.png")


func _autotest_smash(out_dir: String, is3: bool) -> void:
	# Подходим к дому, бьём кувалдой, потом сверлим и ломаем мебель.
	var cam := player.camera
	player.set_physics_process(true)
	# телепорт к передней стене рядом с окном
	var front_z := 5.0 if not is3 else 5.5
	player.global_position = Vector3(-2.0, 0.15, front_z + 1.9)
	player.yaw = 0.0
	player.pitch = 0.05
	player.rotation.y = 0.0
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.7).timeout
	for i in 3:
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.18).timeout
		await _capture(out_dir + "/smash_swing_%d.png" % i)
		await get_tree().create_timer(0.45).timeout
		player.tool_view.trigger_up()
	await _capture(out_dir + "/smash_after_hammer.png")
	# дрель
	player.tool_view.select_slot(1)
	await get_tree().create_timer(0.75).timeout
	player.global_position = Vector3(0.0, 0.15, front_z + 1.8)
	player.pitch = 0.02
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.4).timeout
	await _capture(out_dir + "/smash_drill.png")
	await get_tree().create_timer(1.2).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.3).timeout
	# обрушение: выбиваем опоры в стене/углу несколькими ударами через API
	player.global_position = Vector3(-4.5, 0.15, front_z + 1.9)
	player.yaw = -0.55
	player.rotation.y = player.yaw
	player.pitch = -0.05
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.75).timeout
	for i in 5:
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.64).timeout
		player.tool_view.trigger_up()
	await get_tree().create_timer(1.8).timeout
	await _capture(out_dir + "/smash_after_collapse.png")
	if world.voxel.dynamic_records.size() > 0:
		var rec0 = world.voxel.dynamic_records[0]
		var rb0: RigidBody3D = rec0["rb"]
		if is_instance_valid(rb0):
			world.voxel.hit_dynamic_cluster(rb0, rb0.global_position, Vector3.UP, Vector3(1, 0, 0), "hammer")
		await get_tree().create_timer(0.5).timeout
		if world.voxel.dynamic_records.size() > 1:
			var rec1 = world.voxel.dynamic_records[1]
			var rb1: RigidBody3D = rec1["rb"]
			if is_instance_valid(rb1):
				var cl: Dictionary = rb1.get_meta("cluster_cells")
				for k in 4:
					if cl.is_empty() or not is_instance_valid(rb1):
						break
					var ckey = cl.keys()[0]
					world.voxel.hit_dynamic_cluster(rb1, world.voxel.cell_world_center(ckey), Vector3.UP, Vector3(0, 0, 1), "drill")
		await get_tree().create_timer(0.5).timeout
		print("SMASH dynamic_hits dynamic_count=%d progress=%.4f" % [world.voxel.get_dynamic_count(), world.voxel.get_progress()])


# ====================================================================== АВТОТЕСТЫ ЭТАПОВ 1–3 (КОНТРАКТЫ, АКТИВНЫЙ СЛОЙ, ПРОКАЧКА, ЛИФТЫ, СКЛАД, НОВЫЕ ИНСТРУМЕНТЫ)

func _autotest_scale(out_dir: String) -> void:
	# ================= 1. ЛОГИКА: ЗАКАЗЫ, КОНТРАКТЫ, СТРИМЕРЫ, СОХРАНЕНИЕ =================
	var p := ProfileData.fresh_story()
	p.peak_online = 2599
	var cnt_2599 := p.unlocked_order_count()
	p.peak_online = 2600
	var cnt_2600 := p.unlocked_order_count()
	p.peak_online = 3599
	var cnt_3599 := p.unlocked_order_count()
	p.peak_online = 3600
	var cnt_3600 := p.unlocked_order_count()
	p.peak_online = 5000
	p.money = 50000
	var buy_e := p.buy_streamer("engineer")
	var sel_e := p.select_streamer("engineer")
	var buy_c0 := p.buy_streamer("clipper")
	var sel_c := p.select_streamer("clipper")
	var eng_cfg := ProfileData.streamer_cfg("engineer")
	var clip_cfg := ProfileData.streamer_cfg("clipper")
	print("SCALE orders total=%d 2599=%d 2600=%d 3599=%d 3600=%d peaks=factory:%d,tower:%d" % [ProfileData.ORDER_IDS.size(), cnt_2599, cnt_2600, cnt_3599, cnt_3600, int(ProfileData.ORDER_PEAKS["factory"]), int(ProfileData.ORDER_PEAKS["tower"])])
	print("SCALE contracts factory='%s' goal=%.0f viewers=%d payout=%d | tower='%s' goal=%.0f viewers=%d payout=%d" % [str(ProfileData.contract_cfg("factory").get("title", "")), float(ProfileData.contract_cfg("factory").get("goal_progress", 0)), int(ProfileData.contract_cfg("factory").get("goal_viewers", 0)), int(ProfileData.contract_cfg("factory").get("payout", 0)), str(ProfileData.contract_cfg("tower").get("title", "")), float(ProfileData.contract_cfg("tower").get("goal_progress", 0)), int(ProfileData.contract_cfg("tower").get("goal_viewers", 0)), int(ProfileData.contract_cfg("tower").get("payout", 0))])
	print("SCALE streamers count=%d engineer buy=%s sel=%s slots=%d collapse=%.2f voxel_hype=%.2f explosive=%.2f | clipper buy=%s sel=%s slots=%d clip_mult=%.1f meter=%.2f unique_prop=%s" % [ProfileData.STREAMERS.size(), str(buy_e), str(sel_e), p.slots(), float(eng_cfg.get("collapse_mult", 0)), float(eng_cfg.get("voxel_hype_mult", 0)), float(eng_cfg.get("explosive_mult", 0)), str(buy_c0), str(sel_c), p.slots(), float(clip_cfg.get("clip_mult", 0)), float(clip_cfg.get("clip_meter_mult", 0)), str(bool(clip_cfg.get("unique_prop_clip", false)))])
	# сохранение/загрузка с новыми стримерами и финальной картой
	p.selected_streamer = "engineer"
	p.selected_map = "tower"
	p.owned_tools = ProfileData.all_tool_ids()
	p.ensure_loadout_valid()
	var test_path := "user://sb_scale_profile.json"
	var saved := p.save_to_disk(test_path)
	var q := ProfileData.new()
	var loaded := q.load_from_disk(test_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	var same := loaded and q.selected_streamer == "engineer" and q.selected_map == "tower" and q.is_streamer_owned("engineer") and q.is_streamer_owned("clipper") and q.slots() == 5
	print("SCALE save_load saved=%s loaded=%s identical=%s streamer=%s map=%s owned_streamers=%s" % [str(saved), str(loaded), str(same), q.selected_streamer, q.selected_map, str(q.owned_streamers)])

	# ================= 2. UI: ПОПАП ЗАКАЗОВ (7 КАРТОЧЕК 3×3) И ВЫБОР БАШНИ =================
	profile.money = 50000
	profile.peak_online = 5000
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.owned_streamers = ["hero", "tokha", "engineer", "clipper"]
	profile.selected_streamer = "hero"
	profile.selected_map = "house2"
	profile.ensure_loadout_valid()
	_refresh_menu_cards()
	_refresh_hub()
	await get_tree().create_timer(0.3).timeout
	_open_map_select()
	await get_tree().create_timer(0.4).timeout
	var vp_rect := get_viewport().get_visible_rect()
	var orders_grid := map_select_root.find_child("OrdersGrid", true, false) as GridContainer
	var orders_panel := orders_grid.get_parent().get_parent() as Control if orders_grid != null else null
	var popup_ok := orders_grid != null
	var rows_seen := {}
	var min_x := 99999.0
	var max_x := -99999.0
	var max_bottom := 0.0
	for id in ProfileData.ORDER_IDS:
		var c: MapCard = _menu_cards[str(id)]
		var r: Rect2 = c.get_global_rect()
		if r.position.x < -1.0 or r.position.y < -1.0 or r.end.x > vp_rect.size.x + 1.0 or r.end.y > vp_rect.size.y + 1.0:
			popup_ok = false
		if orders_panel != null and not orders_panel.get_global_rect().grow(2.0).encloses(r):
			popup_ok = false
		rows_seen[int(round(r.position.y))] = true
		min_x = minf(min_x, r.position.x)
		max_x = maxf(max_x, r.end.x)
		max_bottom = maxf(max_bottom, r.end.y)
	print("SCALE popup cards=%d cols=%d rows=%d all_inside=%s vp=%s bounds_x=%.0f..%.0f max_bottom=%.0f panel=%s" % [_menu_cards.size(), orders_grid.columns if orders_grid != null else -1, rows_seen.size(), str(popup_ok), str(vp_rect.size), min_x, max_x, max_bottom, str(orders_panel.get_global_rect()) if orders_panel != null else "null"])
	await _capture(out_dir + "/scale_orders_popup.png")
	# клик по карточке башни (в headless — прямой вызов, если мышью не попало)
	_mouse_click((_menu_cards["tower"] as MapCard).get_global_rect().get_center())
	await get_tree().create_timer(0.35).timeout
	var clicked_tower := profile.selected_map == "tower"
	if not clicked_tower:
		_close_map_select()
		_on_card_chosen("tower")
		await get_tree().create_timer(0.3).timeout
	# после выбора карточки попап закрыт, мир — башня; догружаем камеру хаба
	await get_tree().create_timer(1.1).timeout
	print("SCALE choose_tower clicked=%s selected=%s world=%s popup_visible=%s title='%s' orders_btn='%s' tower_card_accent=%s" % [str(clicked_tower), profile.selected_map, world.map_id, str(map_select_root.visible), _hub_map_title.text, _hub_orders_button.text, str((_menu_cards["tower"] as MapCard).order_accent())])
	await _capture(out_dir + "/scale_hub_tower.png")

	# ================= 3. БАШНЯ VIBESTREAM: КАРТА, ЛИФТ НА 10 ОСТАНОВОК, ЛЕСТНИЦА, ФИНАЛ =================
	var st_t := await _world_stats("tower")
	var el_n := world.elevators.size()
	var el_stops := 0
	if el_n > 0:
		el_stops = (world.elevators[0]["floor_ys"] as Array).size()
	print("SCALE tower world elevators=%d stops=%d boosts=%d floors=%d | stats=%s" % [el_n, el_stops, world.get_boost_count(), world.floor_tops.size(), str(st_t)])
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	print("SCALE tower start state=%d spawn=%s props=%d base=%.0f destroyed_house=%d dyn=%d" % [state, str(player.global_position), _count_props(), stream.base_viewers, world.voxel.destroyed_house, world.voxel.get_dynamic_count()])
	await _capture(out_dir + "/scale_tower_start.png")
	# Лифт: кабина стоит на 10 этаже, игрок у входа на 1 этаже -> вызов вниз (10 остановок, 27 м).
	if el_n > 0:
		var e: Dictionary = world.elevators[0]
		var car: AnimatableBody3D = e["car"]
		var fys: Array = e["floor_ys"]
		var face: Vector3 = e["facing"]
		var w_car := float(e["car_w"])
		var top_idx: int = fys.size() - 1
		e["state"] = "wait"
		e["index"] = top_idx
		e["next_index"] = top_idx
		e["dir"] = -1
		e["cur_y"] = float(fys[top_idx])
		car.position.y = float(fys[top_idx])
		e["timer"] = 99.0
		var ent0 := Vector3(float(e["x"]) + face.x * (w_car * 0.5 + 0.62), float(fys[0]) + 0.06, float(e["z"]) + face.z * (w_car * 0.5 + 0.62))
		player.global_position = ent0
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.25).timeout
		var call_started: bool = str(e["state"]) == "move" and int(e["next_index"]) == 0
		var waited := 0.0
		while waited < 16.0:
			await get_tree().create_timer(0.15).timeout
			waited += 0.15
			if int(e["index"]) == 0 and str(e["state"]) == "wait":
				break
		print("SCALE tower lift_call style=%s stops=%d top=%d call_started=%s arrived_floor=%d car_y=%.2f waited=%.1fs speed=%.1f" % [str(e["style"]), fys.size(), top_idx, str(call_started), int(e["index"]), car.position.y, waited, float(e["speed"])])
		# Кадр: холл первого этажа, открытая кабина лифта в ядре.
		_aim_at(Vector3(0.0, 0.56, 1.7), Vector3(0.0, 1.55, -1.8))
		await get_tree().create_timer(0.45).timeout
		await _capture(out_dir + "/scale_tower_lift_called.png")
		# Поездка: игрок заходит в кабину, кабина едет на 2 этаж.
		player.global_position = Vector3(float(e["x"]), float(fys[0]) + 0.12, float(e["z"]))
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.35).timeout
		e["timer"] = 0.05
		waited = 0.0
		while waited < 8.0:
			await get_tree().create_timer(0.15).timeout
			waited += 0.15
			if int(e["index"]) >= 1 and str(e["state"]) == "wait":
				break
		print("SCALE tower lift_ride from_y=%.2f to_y=%.2f target=%.2f reached_2f=%s waited=%.1fs on_floor=%s" % [float(fys[0]), player.global_position.y, float(fys[1]), str(int(e["index"]) == 1), waited, str(player.is_on_floor())])
		# Проверка вызова с 10 этажа: игрок у двери на верхнем этаже, кабина (сейчас на 2) должна получить цель top_idx.
		var ent_top := Vector3(float(e["x"]) + face.x * (w_car * 0.5 + 0.62), float(fys[top_idx]) + 0.06, float(e["z"]) + face.z * (w_car * 0.5 + 0.62))
		player.global_position = ent_top
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(0.3).timeout
		print("SCALE tower lift_top_call detected_floor=%d target_next=%d state=%s car_y=%.2f" % [world._lift_call_floor(e, player.global_position), int(e["next_index"]), str(e["state"]), car.position.y])
		# Возвращаем кабину на 1 этаж для последующих кадров не нужно; идём к лестнице.
		e["state"] = "wait"
		e["index"] = 0
		e["next_index"] = 0
		e["cur_y"] = float(fys[0])
		car.position.y = float(fys[0])
		e["timer"] = 99.0
	# Лестница 1→2: реальный подъём (старт в коридоре у (4.0, 0.56, 0.25), идём вперёд +z).
	_aim_at(Vector3(4.0, 0.56, 0.25), Vector3(4.0, 1.6, 4.4))
	player.yaw = PI
	player.pitch = 0.0
	player.rotation.y = PI
	await get_tree().create_timer(0.3).timeout
	var ty0 := player.global_position.y
	_key_event(KEY_W, true)
	await get_tree().create_timer(2.2).timeout
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.35).timeout
	print("SCALE tower stairs y_start=%.2f y_end=%.2f target=3.50 ok=%s pos=%s" % [ty0, player.global_position.y, str(absf(player.global_position.y - 3.5) < 0.15), str(player.global_position)])
	await _capture(out_dir + "/scale_tower_stairs.png")
	# Вторая лестница (2→3 этаж, правый марш x=23..24, мир x 5.0..6.0): старт в коридоре (5.5, 3.56, 0.25).
	_aim_at(Vector3(5.5, 3.56, 0.25), Vector3(5.5, 4.6, 4.4))
	player.yaw = PI
	player.pitch = 0.0
	player.rotation.y = PI
	await get_tree().create_timer(0.3).timeout
	var ty1 := player.global_position.y
	_key_event(KEY_W, true)
	await get_tree().create_timer(2.2).timeout
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.35).timeout
	print("SCALE tower stairs2 y_start=%.2f y_end=%.2f target=6.50 ok=%s pos=%s" % [ty1, player.global_position.y, str(absf(player.global_position.y - 6.5) < 0.15), str(player.global_position)])
	# Вид со 2 этажа: лаунж и комната.
	await _tour_shot(out_dir, "scale_tower_floor2", Vector3(-2.8, 3.56, 1.7), Vector3(2.6, 4.2, -2.2))
	# Финал истории: симулируем успешное закрытие контракта башни на 3★.
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	stream.clips = 2
	stream.ad_money = 0
	stream.vote_bonus_money = 0
	stream.completed_tasks = 6
	stream.failed_tasks = 0
	stream.elapsed = 180.0
	stream.peak_viewers = 2000
	world.voxel.destroyed_house = int(float(world.voxel.total_house) * 0.66)
	var money_t0 := profile.money
	_show_end_screen(true)
	await get_tree().create_timer(0.4).timeout
	var tr := _last_contract_result
	print("SCALE tower end success=%s stars=%d progress_goal=%.0f payout=%d contract=%d clips_bonus=%d money_delta=%d story_finished=%s continue_btn='%s' title='%s'" % [str(bool(tr.get("success", false))), int(tr.get("stars", 0)), float(tr.get("goal_progress", 0.0)), int(tr.get("total_payout", 0)), int(tr.get("contract_payout", 0)), int(tr.get("clip_bonus", 0)), profile.money - money_t0, str(profile.story_finished), _end_continue.text, _end_title.text])
	await _capture(out_dir + "/scale_tower_end.png")
	_continue_after_end()
	await get_tree().create_timer(0.35).timeout
	print("SCALE finale visible=%s title='%s' text_has_tower=%s state=%d" % [str(finale_root.visible), _finale_title.text, str(_finale_text.text.find("VibeStream Tower") >= 0), state])
	await _capture(out_dir + "/scale_finale.png")
	_return_to_menu()
	await get_tree().create_timer(0.45).timeout

	# ================= 4. ЗАВОД «ГУДРОН»: КАРТА, ЛЕСТНИЦА, РАЗРУШЕНИЕ =================
	_on_card_chosen("factory")
	await get_tree().create_timer(1.0).timeout
	await _capture(out_dir + "/scale_hub_factory.png")
	var st_f := await _world_stats("factory")
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	print("SCALE factory hub_title='%s' world=%s start state=%d spawn=%s props=%d boosts=%d base=%.0f destroyed_house=%d | stats=%s" % [_hub_map_title.text, world.map_id, state, str(player.global_position), _count_props(), world.get_boost_count(), stream.base_viewers, world.voxel.destroyed_house, str(st_f)])
	await _capture(out_dir + "/scale_factory_start.png")
	# Реальный подъём по задней левой лестнице (старт у (x=-6.5, z=-4.75), идём вперёд +z).
	_aim_at(Vector3(-6.5, 0.56, -4.75), Vector3(-6.5, 1.6, 0.0))
	player.yaw = PI
	player.pitch = 0.0
	player.rotation.y = PI
	await get_tree().create_timer(0.3).timeout
	var fy0 := player.global_position.y
	_key_event(KEY_W, true)
	await get_tree().create_timer(2.2).timeout
	_key_event(KEY_W, false)
	await get_tree().create_timer(0.35).timeout
	print("SCALE factory stairs y_start=%.2f y_end=%.2f target=3.50 ok=%s pos=%s" % [fy0, player.global_position.y, str(absf(player.global_position.y - 3.5) < 0.15), str(player.global_position)])
	await _capture(out_dir + "/scale_factory_stairs.png")
	# Кувалда по кирпичной перегородке первого этажа (x=2.5, z=0.0..0.5): два удара.
	_aim_at(Vector3(2.5, 0.56, 2.0), Vector3(2.5, 1.2, 0.2))
	await get_tree().create_timer(0.45).timeout
	var fd0: int = world.voxel.destroyed_cells_total
	for i in 2:
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.66).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.25).timeout
	print("SCALE factory smash voxels=%d progress=%.3f%% dyn=%d" % [world.voxel.destroyed_cells_total - fd0, 100.0 * world.voxel.get_progress(), world.voxel.get_dynamic_count()])
	await _capture(out_dir + "/scale_factory_smash.png")
	_return_to_menu()
	await get_tree().create_timer(0.45).timeout

	# ================= 5. СТРИМЕРЫ: ИНЖЕНЕР И КЛИПМЕЙКЕР =================
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["hammer", "drill", "jetpack", "c4", "rpg"]
	profile.owned_streamers = ["hero", "tokha", "engineer", "clipper"]
	profile.select_streamer("engineer")
	profile.ensure_loadout_valid()
	_on_card_chosen("house2")
	await get_tree().create_timer(0.8).timeout
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	var e_hype0 := stream.hype
	var e_bonus0 := stream.bonus_viewers
	stream._on_structure_collapsed(640, Vector3.ZERO)
	var e_dh := stream.hype - e_hype0
	var e_db := stream.bonus_viewers - e_bonus0
	stream.hype = 20.0
	stream.bonus_viewers = 0.0
	var e_units: int = stream._units_from_voxels(640)
	stream._on_voxels_destroyed(640, "hammer", Vector3.ZERO, {VoxelMaterials.Mat.BRICK: 640})
	var e_vh := stream.hype - 20.0
	var e_vb := stream.bonus_viewers
	print("SCALE engineer game slots=%d loadout=%d speed=%.2f destruction=%.2f explosive=%.2f c4_radius=%.4f c4_power=%.4f | cfg collapse=%.2f voxel=%.2f | collapse_delta hype=%.2f viewers=%.2f | hammer_delta units=%d hype=%.2f viewers=%.2f | streamer=%s" % [profile.slots(), profile.loadout.size(), player.speed_mult, player.destruction_mult, player.explosive_mult, world.c4_radius_mult, world.c4_power_mult, stream.cfg_collapse_mult, stream.cfg_voxel_hype_mult, e_dh, e_db, e_units, e_vh, e_vb, player.streamer_id])
	await _capture(out_dir + "/scale_engineer_play.png")
	_return_to_menu()
	await get_tree().create_timer(0.45).timeout

	profile.select_streamer("clipper")
	profile.ensure_loadout_valid()
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.7).timeout
	var c_clips0 := stream.clips
	stream._add_clip("проверка")
	var c_one := stream.clips - c_clips0
	stream.clips_meter = 0.0
	stream._clip_progress(12.0)
	var c_meter := stream.clips_meter
	var c_clips1 := stream.clips
	stream._clip_progress(6.0)
	var c_two := stream.clips - c_clips1
	var c_clips2 := stream.clips
	stream._seen_prop_kinds = {}
	stream._on_prop_destroyed("sofa", "hammer", Vector3.ZERO)
	var c_sofa1 := stream.clips - c_clips2
	stream._on_prop_destroyed("sofa", "hammer", Vector3.ZERO)
	var c_sofa2 := stream.clips - c_clips2 - c_sofa1
	stream._on_prop_destroyed("tv", "hammer", Vector3.ZERO)
	var c_tv := stream.clips - c_clips2 - c_sofa1 - c_sofa2
	print("SCALE clipper game slots=%d loadout=%d speed=%.2f destruction=%.2f donation=%.2f | cfg clip_mult=%.1f meter=%.2f unique=%s | clip1=+%d meter_after_12=%.1f threshold_clip=+%d prop_sofa=+%d prop_sofa_again=+%d prop_tv=+%d seen=%s | streamer=%s" % [profile.slots(), profile.loadout.size(), player.speed_mult, player.destruction_mult, profile.donation_mult(), stream.cfg_clip_mult, stream.cfg_clip_meter_mult, str(stream.cfg_unique_prop_clip), c_one, c_meter, c_two, c_sofa1, c_sofa2, c_tv, str(stream._seen_prop_kinds.keys()), player.streamer_id])
	await _capture(out_dir + "/scale_clipper_play.png")
	_return_to_menu()
	await get_tree().create_timer(0.3).timeout


func _autotest_streamers(out_dir: String) -> void:
	# Магазин и хаб с четырьмя стримерами: сетка 2×2, 3D-витрина и фирменные анимации Инженера и Клипмейкера.
	profile.money = 50000
	profile.peak_online = 5000
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["hammer", "drill", "jetpack", "c4", "rpg"]
	profile.owned_streamers = ["hero", "tokha"]
	profile.selected_streamer = "hero"
	profile.selected_map = "house2"
	profile.ensure_loadout_valid()
	_refresh_hub()
	await get_tree().create_timer(0.4).timeout
	_open_shop()
	await get_tree().create_timer(0.45).timeout
	_shop_set_tab("streamers")
	await get_tree().create_timer(0.55).timeout
	var vp_rect := get_viewport().get_visible_rect()
	var shop_panel := shop_root.get_child(1).get_child(0) as Control
	var panel_rect: Rect2 = shop_panel.get_global_rect()
	var all_inside := _shop_streamers_box.get_child_count() == 4
	var rows := {}
	var last_x := -1.0
	var row_count := 0
	for i in _shop_streamers_box.get_child_count():
		var c: Control = _shop_streamers_box.get_child(i)
		var r: Rect2 = c.get_global_rect()
		if not vp_rect.encloses(r) or not panel_rect.grow(2.0).encloses(r):
			all_inside = false
		rows[int(round(r.position.y))] = true
		if i % 2 == 0:
			row_count += 1
	print("STREAMERS shop tab=%s cards=%d cols=%d rows=%d all_inside=%s bounds_x=%.0f..%.0f" % [_shop_tab, _shop_streamers_box.get_child_count(), _shop_streamers_box.columns, rows.size(), str(all_inside), panel_rect.position.x, panel_rect.end.x])
	await _capture(out_dir + "/streamers_shop_grid.png")
	for sid in ["engineer", "clipper"]:
		_shop_pick_streamer(str(sid))
		await get_tree().create_timer(0.65).timeout
		var scfg := ProfileData.streamer_cfg(str(sid))
		print("STREAMERS shop_pick id=%s name='%s' status='%s' btn='%s' btn_disabled=%s preview=%s key='%s' variant=%s model_head_y=%.3f" % [sid, _shop_name_label.text, _shop_status_label.text, _shop_btn_streamer.text, str(_shop_btn_streamer.disabled), str(_shop_preview._mode), _shop_preview_key, str(_shop_preview._streamer.get_variant()), _shop_preview._streamer._head.position.y if _shop_preview._streamer._head != null else -1.0])
		await _capture(out_dir + "/streamers_shop_" + str(sid) + ".png")
	# Покупка и выбор Инженера одной кнопкой, затем выход в хаб и кадр с его 3D-моделью.
	_shop_pick_streamer("engineer")
	await get_tree().create_timer(0.3).timeout
	_shop_on_streamer_pressed()
	await get_tree().create_timer(0.55).timeout
	print("STREAMERS buy_engineer owned=%s selected=%s money=%d slots=%d loadout=%s btn='%s' hub_streamer='%s' model=%s" % [str(profile.is_streamer_owned("engineer")), profile.selected_streamer, profile.money, profile.slots(), str(profile.loadout), _shop_btn_streamer.text, _hub_streamer_name.text, str(_menu_streamer._variant)])
	await _capture(out_dir + "/streamers_shop_engineer_selected.png")
	_close_shop()
	await get_tree().create_timer(0.9).timeout
	await _capture(out_dir + "/streamers_hub_engineer.png")
	# Клипмейкер: покупка, выбор, кадр в хабе.
	_open_shop()
	await get_tree().create_timer(0.35).timeout
	_shop_set_tab("streamers")
	_shop_pick_streamer("clipper")
	await get_tree().create_timer(0.45).timeout
	_shop_on_streamer_pressed()
	await get_tree().create_timer(0.55).timeout
	print("STREAMERS buy_clipper owned=%s selected=%s money=%d slots=%d loadout=%s btn='%s' hub_streamer='%s' model=%s" % [str(profile.is_streamer_owned("clipper")), profile.selected_streamer, profile.money, profile.slots(), str(profile.loadout), _shop_btn_streamer.text, _hub_streamer_name.text, str(_menu_streamer._variant)])
	await _capture(out_dir + "/streamers_shop_clipper_selected.png")
	_close_shop()
	await get_tree().create_timer(0.9).timeout
	await _capture(out_dir + "/streamers_hub_clipper.png")
	# Ragdoll-модели новых стримеров: 7 частей, вариант сохраняется.
	for sid in ["engineer", "clipper"]:
		var rg := PlayerRagdoll.new()
		world_holder.add_child(rg)
		rg.build(Vector3(12.0, 0.3, 10.0), 0.0, Vector3.ZERO, Vector3.UP, 4.0, str(sid))
		await get_tree().process_frame
		print("STREAMERS ragdoll id=%s variant=%s parts=%d" % [sid, rg.get_variant(), rg._parts.size()])
		rg.queue_free()
		await get_tree().process_frame


func _autotest_ground(out_dir: String) -> void:
	# Осмотр воксельной земли (рельеф, кубики, новая текстура) на всех локациях; SB_GROUND_MAP ограничивает карту.
	profile.peak_online = 5000
	profile.owned_tools = ProfileData.all_tool_ids()
	var only := OS.get_environment("SB_GROUND_MAP")
	var ids := ["house2", "house3", "manor", "office", "warehouse", "factory", "tower", "boeing"]
	for id in ids:
		if only != "" and only != id:
			continue
		profile.selected_map = id
		_load_world(id)
		await get_tree().create_timer(1.1).timeout
		var gt: GroundTerrain = world._ground_terrain
		var sp: Vector3 = world.spawn_point
		# Пробы высот: должны быть и ровные места (0), и неровности (>0).
		var hmax := 0.0
		var hnz := 0
		for i in 400:
			var hx := -26.0 + float(i % 20) * 2.7
			var hz := -12.0 + float(i / 20) * 2.4
			var hh: float = gt.height_at(hx, hz)
			hmax = maxf(hmax, hh)
			if hh > 0.001:
				hnz += 1
		print("GROUND map=%s chunks=%d pending=%d flat_spawn=%s max_h=%.3f bumpy=%d/400 occ=%d" % [id, gt.chunks.size(), gt._pending.size(), str(gt.height_at(sp.x + 1.0, sp.z + 1.0) < 0.001), hmax, hnz, gt.occ.size()])
		var shots: Array = []
		if id == "boeing":
			shots = [
				["wide", Vector3(-17.0, 3.6, 17.0), Vector3(0.0, 0.4, 1.0), 60.0],
				["lawn", Vector3(-6.0, 1.15, 4.2), Vector3(-14.0, 0.15, 6.5), 58.0],
				["close", Vector3(-12.8, 0.55, 7.6), Vector3(-15.4, 0.12, 5.2), 52.0],
				["far", Vector3(6.0, 2.4, 22.0), Vector3(10.0, 0.2, 8.0), 62.0],
			]
		else:
			shots = [
				["wide", Vector3(sp.x - 7.5, 3.4, sp.z + 6.5), Vector3(0.0, 0.4, 2.0), 58.0],
				["lawn", Vector3(sp.x - 2.5, 1.2, sp.z + 1.0), Vector3(sp.x - 0.5, 0.1, sp.z - 3.2), 60.0],
				["close", Vector3(sp.x + 3.0, 0.5, sp.z + 1.8), Vector3(sp.x + 1.0, 0.08, sp.z - 0.8), 52.0],
				["side", Vector3(sp.x + 6.5, 1.7, sp.z + 2.5), Vector3(sp.x - 8.0, 0.2, sp.z - 1.0), 62.0],
			]
		for sh in shots:
			await _boeing_showcase_shot(out_dir + "/ground_%s_%s.png" % [id, str(sh[0])], sh[1], sh[2], float(sh[3]))
	# Возвращаем меню и выходим.
	_refresh_hub()
	get_tree().quit()


func _autotest_boeing(out_dir: String) -> void:
	_autotest_lock_input()
	# Карта VIBE-747: полоса и трап, посадка в салон, закрытие двери, разбег, взлёт, круиз,
	# разгерметизация от пробоины в стене и в двери, падение при критических повреждениях и крушение.
	profile.peak_online = 5000
	profile.money = 50000
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["hammer", "drill", "jetpack", "c4"]
	profile.owned_streamers = ["hero", "tokha", "engineer", "clipper"]
	profile.selected_streamer = "hero"
	profile.selected_map = "house2"
	profile.ensure_loadout_valid()
	_refresh_menu_cards()
	_refresh_hub()
	_on_card_chosen("boeing")
	await _wait_phys(48)
	await _capture(out_dir + "/boeing_hub.png")
	var st := await _world_stats("boeing")
	var pv: VoxelWorld = world.plane_voxel
	var bridge_cells := world.bridge_voxel.cells.size() if world.bridge_voxel != null else 0
	print("BOEING hub title='%s' world=%s target_is_plane=%s plane_cells=%d plane_house=%d chunks=%d bridge_cells=%d boosts=%d state=%s | stats=%s" % [_hub_map_title.text, world.map_id, str(world.target_voxel() == pv), pv.cells.size(), pv.total_house, pv.chunk_nodes.size(), bridge_cells, world.get_boost_count(), world.plane_state, str(st)])
	# Проверка устойчивости самолёта на земле: глобальная проверка опор не должна ничего отрывать.
	var c0 := pv.cells.size()
	var d0h := pv.destroyed_house
	var comps: Array = []
	var seen_c := {}
	for bk0 in pv.block_counts.keys():
		var b0: Vector3i = bk0
		if seen_c.has(b0):
			continue
		var comp: Array = [b0]
		seen_c[b0] = true
		var qh0 := 0
		var mn := b0
		var mx := b0
		var anchored := false
		while qh0 < comp.size():
			var cur0: Vector3i = comp[qh0]
			qh0 += 1
			if cur0.y <= 0 or pv.extra_anchors.has(cur0):
				anchored = true
			mn = Vector3i(mini(mn.x, cur0.x), mini(mn.y, cur0.y), mini(mn.z, cur0.z))
			mx = Vector3i(maxi(mx.x, cur0.x), maxi(mx.y, cur0.y), maxi(mx.z, cur0.z))
			for dd0 in VoxelWorld.DIRS:
				var nb0: Vector3i = cur0 + dd0
				if pv.block_counts.has(nb0) and not seen_c.has(nb0):
					seen_c[nb0] = true
					comp.append(nb0)
		comps.append({"n": comp.size(), "mn": mn, "mx": mx, "anchor": anchored})
	comps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["n"]) > int(b["n"]))
	for ci in mini(8, comps.size()):
		var cc0: Dictionary = comps[ci]
		print("BOEING comp%d n=%d anchor=%s bbox=%s..%s" % [ci, int(cc0["n"]), str(bool(cc0["anchor"])), str(cc0["mn"]), str(cc0["mx"])])
	pv._check_support()
	await get_tree().create_timer(0.35).timeout
	print("BOEING stability cells=%d->%d destroyed_house=%d dyn=%d state=%s" % [c0, pv.cells.size(), pv.destroyed_house, pv.get_dynamic_count(), world.plane_state])
	# Обзорные кадры детализированного лайнера (используются и как скриншоты документации).
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_side.png", Vector3(-30.0, 7.5, 1.0), Vector3(0.0, 4.6, 0.0), 58.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_front.png", Vector3(-11.0, 7.0, -25.0), Vector3(0.0, 4.6, -9.0), 58.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_top.png", Vector3(0.0, 34.0, -3.0), Vector3(0.0, 3.0, 0.0), 58.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_windows.png", Vector3(9.2, 5.05, -10.6), Vector3(3.5, 4.15, -8.2), 40.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_window_inside.png", Vector3(1.1, 4.5, -8.0), Vector3(-3.2, 4.15, -8.5), 58.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_gear.png", Vector3(-10.5, 2.2, -6.0), Vector3(-4.2, 1.3, 1.5), 52.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_cabin.png", Vector3(0.0, 4.55, 13.4), Vector3(0.0, 4.1, -10.0), 72.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_business.png", Vector3(0.55, 4.35, -4.75), Vector3(-1.9, 3.9, -9.3), 76.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_comfort.png", Vector3(0.5, 4.3, -3.85), Vector3(-1.8, 3.9, 1.6), 76.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_economy.png", Vector3(0.5, 4.3, 3.95), Vector3(-1.7, 3.9, 9.2), 76.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_cockpit.png", Vector3(0.35, 4.86, -13.75), Vector3(-0.1, 4.15, -16.85), 84.0)
	await _boeing_showcase_shot(out_dir + "/boeing_showcase_cockpit_side.png", Vector3(0.95, 4.62, -14.25), Vector3(-0.5, 4.15, -16.7), 86.0)
	if OS.get_environment("SB_BOEING_SHOTS_ONLY") == "1":
		get_tree().quit()
		return

	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await _wait_phys(30)
	print("BOEING start state=%d spawn=%s yaw=%.2f plane_state=%s door_closed=%s base=%.0f boost=%d" % [state, str(player.global_position), player.yaw, world.plane_state, str(world.plane_door_closed), stream.base_viewers, world.get_boost_count()])
	await _capture(out_dir + "/boeing_start.png")
	# --- Земля под игроком на аэродроме: далеко от самолёта (вне 60-метрового окна) он не проваливается ---
	var save_pos: Vector3 = player.global_position
	var save_yaw: float = player.yaw
	player.global_position = Vector3(76.0, 3.5, 76.0)
	player.velocity = Vector3.ZERO
	await _wait_phys(80)
	var far_y: float = player.global_position.y
	var far_chunk: bool = world._ground_terrain.has_chunk_at(player.global_position.x, player.global_position.z) if world._ground_terrain != null else false
	print("BOEING ground_safety far_pos=%s y=%.2f chunk=%s on_floor=%s" % [str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01))), far_y, str(far_chunk), str(player.is_on_floor())])
	# Возвращаемся на исходную точку у трапа.
	player.global_position = save_pos
	player.velocity = Vector3.ZERO
	player.yaw = save_yaw
	player.rotation.y = save_yaw
	await _wait_phys(30)
	var sd: Array = []
	for qx in range(-13, -8):
		for qy in range(12, 20):
			for qz in range(-50, -44):
				if pv.cells.has(Vector3i(qx * 2, qy * 2, qz * 2)):
					sd.append(Vector3i(qx, qy, qz))
	print("BOEING dbg doorway_open=", str(sd.is_empty()), " solids=", sd.size())
	# Игрок идёт от точки старта по трапу в салон (реальный проход с подъёмом по ступеням).
	Input.action_press("move_forward")
	var walk_frames := 0
	var entered := false
	while walk_frames < 360:
		await get_tree().physics_frame
		walk_frames += 1
		if world._player_in_cabin(player):
			entered = true
			break
	Input.action_release("move_forward")
	player.velocity = Vector3.ZERO
	var walk_t: float = float(walk_frames) / 60.0
	await _wait_phys(16)
	var lp0: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
	print("BOEING board walked=%.1fs entered=%s pos=%s local=%s plane_state=%s door=%s" % [walk_t, str(entered), str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01))), str(lp0.snapped(Vector3(0.01, 0.01, 0.01))), world.plane_state, str(world.plane_door_closed)])
	await _capture(out_dir + "/boeing_inside.png")
	# Ждём плавного закрытия двери (створка подъезжает снаружи) и начала разбега; пишем траекторию створки.
	var wait_roll := 0.0
	var roll_frames := 0
	var door_xs: Array = []
	var door_samp_next := 6
	var door_cap_done := 0
	while roll_frames < 300 and world.plane_state != "roll":
		await get_tree().physics_frame
		roll_frames += 1
		wait_roll = float(roll_frames) / 60.0
		if roll_frames >= door_samp_next and world.plane_door_leaf != null and is_instance_valid(world.plane_door_leaf):
			door_xs.append("%.1f:%.2f" % [wait_roll, world.plane_door_leaf.position.x])
			door_samp_next += 28
			if door_cap_done == 0 and roll_frames >= 48 and world.plane_door_leaf.visible:
				door_cap_done = 1
				# Кадр снаружи: створка в этот момент плавно выдвигается из стены в проём.
				await _boeing_showcase_shot(out_dir + "/boeing_door_closing.png", Vector3(-8.4, 4.35, -9.9), Vector3(-3.3, 4.0, -11.85), 46.0)
	print("BOEING door_close t=%.1fs leaf_samples_x=[%s] closed=%s anim=%.2f/%.1f" % [wait_roll, ", ".join(door_xs), str(world.plane_door_closed), world._plane_door_anim_t, GameWorld.PLANE_DOOR_CLOSE_TIME])
	var bridge_x: float = world.bridge_voxel.position.x if world.bridge_voxel != null else 0.0
	print("BOEING takeoff state=%s door_closed=%s bridge_x=%.1f plane_z=%.2f player_local=%s" % [world.plane_state, str(world.plane_door_closed), bridge_x, world.plane_root.position.z, str((world.plane_root.global_transform.affine_inverse() * player.global_position).snapped(Vector3(0.01, 0.01, 0.01)))])
	await _capture(out_dir + "/boeing_roll.png")
	await _wait_phys(132)
	var lp1: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
	print("BOEING roll_after state=%s speed=%.1f kmh=%d plane_z=%.1f player_local=%s on_floor=%s" % [world.plane_state, world.plane_speed, world._plane_speed_kmh(), world.plane_root.position.z, str(lp1.snapped(Vector3(0.01, 0.01, 0.01))), str(player.is_on_floor())])
	var climb_frames := 0
	while climb_frames < 480 and world.plane_state != "climb":
		await get_tree().physics_frame
		climb_frames += 1
	await _wait_phys(130)
	var lp2: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
	print("BOEING climb state=%s alt=%.1f speed=%.1f pitch=%.3f player_local=%s on_floor=%s" % [world.plane_state, world.plane_root.position.y, world.plane_speed, world.plane_pitch, str(lp2.snapped(Vector3(0.01, 0.01, 0.01))), str(player.is_on_floor())])
	await _capture(out_dir + "/boeing_climb.png")
	# Ускоряем набор высоты для теста: ставим самолёт почти на эшелон и ждём переход в круиз.
	world.plane_root.position.y = GameWorld.BOEING_CRUISE_ALT - 0.4
	world.plane_vy = 0.0
	world.plane_time = 3.0
	var cruise_frames := 0
	while cruise_frames < 240 and world.plane_state != "cruise":
		await get_tree().physics_frame
		cruise_frames += 1
	print("BOEING cruise state=%s alt=%.1f speed=%.1f pitch=%.3f decomp=%s" % [world.plane_state, world.plane_root.position.y, world.plane_speed, world.plane_pitch, str(world.is_decompression_active())])
	# --- Наследование скорости самолёта в полёте: C-4 на борту и ракета РПГ не отстают от лайнера ---
	var c4_world: Vector3 = world.plane_root.global_transform * Vector3(-2.45, 3.6, 5.0)
	var c4_ok: bool = world.place_c4(c4_world, Vector3(1.0, 0.0, 0.0), null)
	await _wait_phys(36)
	var c4_drift := 999.0
	var c4_aboard := false
	if c4_ok and not world.c4_charges.is_empty():
		var c4_node = world.c4_charges[0].get("node")
		if c4_node != null and is_instance_valid(c4_node):
			var c4_local: Vector3 = world.plane_root.global_transform.affine_inverse() * (c4_node as Node3D).global_position
			c4_drift = c4_local.distance_to(Vector3(-2.45, 3.6, 5.0))
			c4_aboard = world.plane_root.is_ancestor_of(c4_node as Node)
			(c4_node as Node).queue_free()
	world.c4_charges.clear()
	var rocket_origin: Vector3 = world.plane_root.global_transform * Vector3(0.0, 4.05, 8.0)
	var rocket_dir: Vector3 = world.plane_root.global_transform.basis * Vector3(0.0, 0.0, -1.0)
	world.fire_rocket(rocket_origin, rocket_dir, 2.4, 4.0)
	await _wait_phys(10)
	var rocket_rel_dz := 0.0
	var rocket_dz_world := 0.0
	if not world._rockets.is_empty():
		var rr: Dictionary = world._rockets[0]
		var rpos: Vector3 = rr.get("pos", rocket_origin)
		rocket_rel_dz = (world.plane_root.global_transform.affine_inverse() * rpos).z - 8.0
		rocket_dz_world = rpos.z - rocket_origin.z
	world.clear_projectiles()
	print("BOEING carrier c4_ok=%s c4_aboard=%s c4_drift=%.3f rocket_rel_dz=%.2f rocket_dz_world=%.2f" % [str(c4_ok), str(c4_aboard), c4_drift, rocket_rel_dz, rocket_dz_world])
	# Встаём в салоне и бьём кувалдой в правый борт (стену, не окно).
	player.global_position = world.plane_root.global_transform * Vector3(0.0, 3.06, -11.0)
	player.velocity = Vector3.ZERO
	player.tool_view.select_slot(0)
	await _wait_phys(32)
	var wall_w: Vector3 = world.plane_root.global_transform * Vector3(3.4, 4.02, -11.0)
	_aim_at(player.global_position, wall_w)
	await _wait_phys(18)
	# Лёгкая царапина по внутреннему слою обшивки (без сквозного отверстия) НЕ должна запускать разгерметизацию.
	var scratch_w: Vector3 = world.plane_root.global_transform * Vector3(2.95, 4.2, -11.0)
	var scr_n: int = pv.break_sphere(scratch_w, 0.17, "pistol", 0.1, true, true, 0.2)
	await _wait_phys(18)
	print("BOEING wall_scratch removed=%d breach_hits=%d decomp=%s state=%s cells=%d" % [scr_n, pv.breach_hit_blocks.size(), str(world.is_decompression_active()), world.plane_state, pv.cells.size()])
	await _capture(out_dir + "/boeing_scratch.png")
	var dv0: int = pv.destroyed_cells_total
	var bh0: int = pv.breach_hit_blocks.size()
	var cells_before_hit: int = pv.cells.size()
	var dyn_before_hit: int = pv.get_dynamic_count()
	# Поток воздуха должен потащить игрока к пробоине (замер — от начала удара до +0.5 с после пробоины).
	var lp_pull0: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
	player.tool_view.trigger_down()
	for pf_w in 50:
		await get_tree().physics_frame
	player.tool_view.trigger_up()
	for pf_w2 in 8:
		await get_tree().physics_frame
	if world.decompression_active and world._plane_breach_local != Vector3.ZERO:
		# Смотрим ровно на пробоину, чтобы кадр разгерметизации был выразительным.
		var hole_w: Vector3 = world.plane_root.global_transform * world._plane_breach_local
		_aim_at(player.global_position, hole_w)
	await _wait_phys(34)
	var lp_pull1: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
	var pull_dx: float = lp_pull1.x - lp_pull0.x
	var pull_dist: float = Vector2(lp_pull1.x - lp_pull0.x, lp_pull1.z - lp_pull0.z).length()
	var cells_dropped: int = cells_before_hit - pv.cells.size()
	var raw_after_hit: float = pv.get_raw_damage_ratio()
	print("BOEING wall_breach destroyed_delta=%d cells_dropped=%d dyn=%d->%d breach_blocks=%d->%d decomp=%s over_t=%s hp=%.0f raw=%.4f state=%s pull_dx=%.2f pull_dist=%.2f hole=%s lp=%s erode=%d erode_cubes=%d" % [pv.destroyed_cells_total - dv0, cells_dropped, dyn_before_hit, pv.get_dynamic_count(), bh0, pv.breach_hit_blocks.size(), str(world.is_decompression_active()), str(world.decompression_time > 0.0), player.health, raw_after_hit, world.plane_state, pull_dx, pull_dist, str(world._plane_breach_local.snapped(Vector3(0.01, 0.01, 0.01))), str(lp_pull1.snapped(Vector3(0.01, 0.01, 0.01))), world._decomp_erode_total, world._decomp_erode_cubes])
	await _capture(out_dir + "/boeing_decomp.png")
	# Для чистоты кадра крушения отодвигаем игрока в хвост салона (дальше от дыры, чтобы не унесло до крушения).
	player.global_position = world.plane_root.global_transform * Vector3(0.0, 3.06, 12.0)
	player.velocity = Vector3.ZERO
	# Критические повреждения (порог падения) — самолёт должен начать падать только сейчас.
	var pre_cells: int = pv.cells.size()
	pv.destroyed_house = int(float(pv.total_house) * (GameWorld.PLANE_FALL_RAW + 0.01))
	await _wait_phys(20)
	print("BOEING severe raw=%.3f integrity=%.2f fall_threshold=%.2f state=%s alt=%.1f decomp=%s cells_kept=%s" % [pv.get_raw_damage_ratio(), world.plane_integrity(), GameWorld.PLANE_FALL_RAW, world.plane_state, world.plane_root.position.y, str(world.is_decompression_active()), str(pre_cells == pv.cells.size())])
	await _capture(out_dir + "/boeing_falling.png")
	var fall_frames := 0
	while fall_frames < 1500 and world.plane_state != "crashed":
		await get_tree().physics_frame
		fall_frames += 1
		if OS.get_environment("SB_DEBUG_FALL") == "1" and fall_frames % 12 == 0:
			var lpd: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
			print("BOEING falldbg f=%d lp=%s carry=%s suck=%s dead=%s hp=%.0f prot=%s pvel=%s" % [fall_frames, str(lpd.snapped(Vector3(0.01, 0.01, 0.01))), str(world._player_aboard_carry), str(player._suck_through_active), str(player.dead), player.health, str(player.rotation_degrees.snapped(Vector3(0.1, 0.1, 0.1))), str(player.velocity.snapped(Vector3(0.01, 0.01, 0.01)))])
	var fall_t: float = float(fall_frames) / 60.0
	var crash_t0 := Time.get_ticks_msec()
	var stats_after_crash := ""
	# Ждём, пока обломки разлетятся и упадут на землю (2.2 с), затем снимаем место крушения.
	await _wait_phys(15)
	if OS.get_environment("SB_DEBUG_FALL") == "1":
		var lpc0: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
		print("BOEING crashdbg +15f %s local=%s carry=%s suck=%s dead=%s hp=%.0f" % [str(player.global_position.snapped(Vector3(0.1, 0.1, 0.1))), str(lpc0.snapped(Vector3(0.01, 0.01, 0.01))), str(world._player_aboard_carry), str(player._suck_through_active), str(player.dead), player.health])
	await _capture(out_dir + "/boeing_crash_impact.png")
	await _wait_phys(125)
	if OS.get_environment("SB_DEBUG_FALL") == "1":
		print("BOEING crashdbg +140f %s dead=%s hp=%.0f vel=%s" % [str(player.global_position.snapped(Vector3(0.1, 0.1, 0.1))), str(player.dead), player.health, str(player.velocity.snapped(Vector3(0.1, 0.1, 0.1)))])
	var parts := world.plane_wreck_parts
	var parts_active := 0
	var parts_moved := 0
	var parts_low := 0
	for pr in parts:
		if is_instance_valid(pr):
			parts_active += 1
			if (pr as RigidBody3D).linear_velocity.length() > 0.15 or (pr as RigidBody3D).angular_velocity.length() > 0.1:
				parts_moved += 1
			if (pr as RigidBody3D).global_position.y < 8.0:
				parts_low += 1
	var over_n: int = world._ground_terrain.overrides.size() if world._ground_terrain != null else -1
	var crash_cells0: int = pv.cells.size()
	# Обзорный кадр места крушения сверху-сбоку (как референс): камера над обломками.
	var crash_cam_pos: Vector3 = world._plane_crash_world + Vector3(18.0, 13.0, 22.0)
	var crash_cam_look: Vector3 = world._plane_crash_world + Vector3(0.0, 0.5, -2.0)
	var piece_cells := 0
	for pr in parts:
		if is_instance_valid(pr) and pr is VoxelPiece:
			piece_cells += (pr as VoxelPiece).cells.size()
	print("BOEING crash state=%s fall_t=%.1fs crash_ms=%d alt=%.2f player_dead=%s hp=%.0f plane_cells=%d destroyed=%d/%d dyn=%d decomp=%s parts=%d/%d active=%d moving=%d low=%d ground_cells=%d ground_overrides=%d shatter_cells=%d shatter_ratio=%.3f cubes=%d extra_parts=%d piece_cells=%d" % [world.plane_state, fall_t, Time.get_ticks_msec() - crash_t0, world.plane_root.position.y, str(player.dead), player.health, crash_cells0, pv.destroyed_house, pv.total_house, pv.get_dynamic_count(), str(world.is_decompression_active()), parts.size(), world._plane_crash_parts, parts_active, parts_moved, parts_low, world._plane_crash_ground_cells, over_n, world._plane_crash_shatter_cells, world._plane_crash_shatter_ratio, world._plane_crash_cubes, world._plane_crash_extra_parts, piece_cells])
	# Разброс кусков: длина разлёта и высоты (все должны лежать на земле, а не висеть/проваливаться).
	var pc_min := Vector3(1e9, 1e9, 1e9)
	var pc_max := Vector3(-1e9, -1e9, -1e9)
	var ys: Array = []
	for pr in parts:
		if is_instance_valid(pr):
			var pp: Vector3 = (pr as Node3D).global_position
			pc_min = Vector3(minf(pc_min.x, pp.x), minf(pc_min.y, pp.y), minf(pc_min.z, pp.z))
			pc_max = Vector3(maxf(pc_max.x, pp.x), maxf(pc_max.y, pp.y), maxf(pc_max.z, pp.z))
			ys.append(snappedf(pp.y, 0.1))
	print("BOEING crash_parts ys=%s span_xyz=%s" % [str(ys), str((pc_max - pc_min).snapped(Vector3(0.1, 0.1, 0.1)))])
	# Экран итогов мог уже появиться (через 2.8 с после крушения) — для кадров места крушения скрываем его.
	get_tree().paused = false
	_victory_shown = true
	if end_root != null:
		end_root.visible = false
	await _capture(out_dir + "/boeing_crashed.png")
	# Вид на воронку и разломанный лайнер снаружи (свободная камера, UI скрыт).
	await _boeing_showcase_shot(out_dir + "/boeing_crash_view.png", crash_cam_pos, crash_cam_look, 58.0)
	await _boeing_showcase_shot(out_dir + "/boeing_crash_close.png", world._plane_crash_world + Vector3(8.5, 3.0, 9.0), world._plane_crash_world + Vector3(0.0, 0.6, -2.0), 62.0)
	await _boeing_showcase_shot(out_dir + "/boeing_crash_crater.png", world._plane_crash_world + Vector3(-7.5, 2.2, 13.0), world._plane_crash_world + Vector3(-2.0, 0.4, -6.0), 60.0)
	# --- Осколки можно бить и расстреливать: ракета РПГ по куску и удар кувалдой игроком ---
	# В контракте экран итогов появляется через 2.8 с после крушения и ставит игру на паузу — для проверки
	# взаимодействия с обломками снимаем паузу и возвращаем управление игроку (как в песочнице).
	get_tree().paused = false
	if end_root != null:
		end_root.visible = false
	if hud != null:
		hud.visible = true
	player.set_controls(true)
	var pf_a := Engine.get_physics_frames()
	await get_tree().create_timer(0.5).timeout
	print("BOEING perf ps_per_s=%.0f fps=%.0f" % [float(Engine.get_physics_frames() - pf_a) * 2.0, Engine.get_frames_per_second()])
	var live_pieces: Array = []
	for pr2 in world.plane_wreck_parts:
		if is_instance_valid(pr2) and pr2 is VoxelPiece and not (pr2 as VoxelPiece).is_dead():
			live_pieces.append(pr2)
	live_pieces.sort_custom(func(a, b) -> bool: return (a as VoxelPiece).cells.size() > (b as VoxelPiece).cells.size())
	var cells_all0 := 0
	for lp_piece in live_pieces:
		cells_all0 += (lp_piece as VoxelPiece).cells.size()
	if not live_pieces.is_empty():
		var tgt_piece: VoxelPiece = live_pieces[0]
		var tgt_pos: Vector3 = tgt_piece.global_position
		# Ракета: ищем точку на поверхности осколка и направление, откуда луч ракеты первым попадает
		# именно в этот осколок (обломки и рельеф вокруг не должны перехватить ракету до цели).
		var aim_pt: Vector3 = tgt_piece.nearest_cell_world(tgt_pos)
		var space_r := world.get_world_3d().direct_space_state
		var r_dir: Vector3 = Vector3(0.35, 0.5, 0.8).normalized()
		var r_dist := 6.0
		var clear_shot := false
		for ci in 24:
			var ang_r: float = float(ci) * TAU / 24.0
			var cand_dir := Vector3(cos(ang_r), 0.35 + 0.2 * float(ci % 3), sin(ang_r)).normalized()
			for dd in [5.0, 3.0, 2.0]:
				var o: Vector3 = aim_pt + cand_dir * float(dd)
				var qr := PhysicsRayQueryParameters3D.create(o, aim_pt - cand_dir * 1.5, 1 | 2)
				qr.collide_with_areas = false
				var rr := space_r.intersect_ray(qr)
				if rr.is_empty():
					continue
				if (rr.get("collider") as Object) == tgt_piece:
					r_dir = cand_dir
					r_dist = float(dd)
					clear_shot = true
					break
			if clear_shot:
				break
		var r_origin: Vector3 = aim_pt + r_dir * r_dist
		if OS.get_environment("SB_DEBUG_ROCKET") == "1":
			print("TEST_FIRE_ROCKET t=%d world=%s rockets=%d origin=%s aim=%s clear=%s dist=%.1f" % [Time.get_ticks_msec(), str(world), world._rockets.size(), str(r_origin.snapped(Vector3(0.1, 0.1, 0.1))), str(aim_pt.snapped(Vector3(0.1, 0.1, 0.1))), str(clear_shot), r_dist])
		world.fire_rocket(r_origin, -r_dir, 2.4, 6.0)
		for pf_i in 40:
			await get_tree().physics_frame
		var cells_all1 := 0
		for lp_piece2 in live_pieces:
			if is_instance_valid(lp_piece2):
				cells_all1 += (lp_piece2 as VoxelPiece).cells.size()
		var debris_after_rocket: int = world._debris.size()
		# Кувалда игрока по ближайшему крупному осколку.
		var tgt2: VoxelPiece = null
		for lp_piece3 in live_pieces:
			if is_instance_valid(lp_piece3) and not (lp_piece3 as VoxelPiece).is_dead():
				tgt2 = lp_piece3 as VoxelPiece
				break
		var hammer_res := "none"
		if tgt2 != null:
			var t2: Vector3 = tgt2.global_position
			var space2 := world.get_world_3d().direct_space_state
			var stand: Vector3 = Vector3.INF
			var aim_vox: Vector3 = t2
			for ci in 12:
				var ang: float = float(ci) * TAU / 12.0
				var cand_xz := Vector3(t2.x + cos(ang) * 2.0, 0.0, t2.z + sin(ang) * 2.0)
				if space2 == null:
					break
				var gq := PhysicsRayQueryParameters3D.create(Vector3(cand_xz.x, 40.0, cand_xz.z), Vector3(cand_xz.x, -6.0, cand_xz.z), 1)
				gq.collide_with_areas = false
				var gres := space2.intersect_ray(gq)
				if gres.is_empty():
					continue
				var gy: float = (gres.get("position", Vector3.ZERO) as Vector3).y
				var eye := Vector3(cand_xz.x, gy + 1.65, cand_xz.z)
				var av: Vector3 = tgt2.nearest_cell_world(eye)
				var dir_to: Vector3 = av - eye
				if dir_to.length() < 0.5 or dir_to.length() > 4.6:
					continue
				var rq := PhysicsRayQueryParameters3D.create(eye, av + dir_to.normalized() * 0.25, 1 | 2)
				rq.collide_with_areas = false
				rq.exclude = [player.get_rid()]
				var rres := space2.intersect_ray(rq)
				if not rres.is_empty() and rres.get("collider") != null and (rres.get("collider") as Object) is VoxelPiece:
					stand = Vector3(cand_xz.x, gy + 0.06, cand_xz.z)
					aim_vox = av
					break
			if stand == Vector3.INF:
				stand = Vector3(t2.x + 2.0, 0.5, t2.z)
			_aim_at(stand, aim_vox)
			player.tool_view.select_slot(0)
			for pf_j in 24:
				await get_tree().physics_frame
			if OS.get_environment("SB_DEBUG_ROCKET") == "1":
				var dbg_ray = player._raycast(32.0)
				print("HAMMER_DEBUG player=%s stand=%s aim=%s ray=%s" % [str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01))), str(stand.snapped(Vector3(0.01, 0.01, 0.01))), str(aim_vox.snapped(Vector3(0.01, 0.01, 0.01))), str(dbg_ray.get("collider", null))])
			var tc0: int = tgt2.cells.size()
			var all_h0 := 0
			for lp_h in world.plane_wreck_parts:
				if is_instance_valid(lp_h) and lp_h is VoxelPiece and not (lp_h as VoxelPiece).is_dead():
					all_h0 += (lp_h as VoxelPiece).cells.size()
			player.tool_view.trigger_down()
			for pf_k in 30:
				await get_tree().physics_frame
			player.tool_view.trigger_up()
			for pf_l in 14:
				await get_tree().physics_frame
			var tc1: int = tgt2.cells.size() if is_instance_valid(tgt2) else 0
			var all_h1 := 0
			for lp_h2 in world.plane_wreck_parts:
				if is_instance_valid(lp_h2) and lp_h2 is VoxelPiece and not (lp_h2 as VoxelPiece).is_dead():
					all_h1 += (lp_h2 as VoxelPiece).cells.size()
			hammer_res = "%d->%d(all %d->%d)" % [tc0, tc1, all_h0, all_h1]
			await _capture(out_dir + "/boeing_crash_wreck_hit.png")
		var cells_all2 := 0
		var live_after := 0
		for lp_piece4 in world.plane_wreck_parts:
			if is_instance_valid(lp_piece4) and lp_piece4 is VoxelPiece and not (lp_piece4 as VoxelPiece).is_dead():
				live_after += 1
				cells_all2 += (lp_piece4 as VoxelPiece).cells.size()
		print("BOEING crash_hit t=%d pieces=%d->%d cells=%d->%d->%d rocket_cut=%d total_cut=%d debris_after_rocket=%d hammer=%s piece_dead=%s" % [Time.get_ticks_msec(), live_pieces.size(), live_after, cells_all0, cells_all1, cells_all2, cells_all0 - cells_all1, cells_all0 - cells_all2, debris_after_rocket, hammer_res, str(tgt2 == null or not is_instance_valid(tgt2) or tgt2.is_dead())])
	_return_to_menu()
	await get_tree().create_timer(0.5).timeout

	# --- Второй заход: свежий самолёт, пробоина именно в двери (дверь уже закрыта, идёт разбег) + всасывание игрока ---
	_restart_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await _wait_phys(30)
	var pv2: VoxelWorld = world.plane_voxel
	player.global_position = world.plane_root.global_transform * Vector3(-1.8, 3.06, -12.0)
	player.velocity = Vector3.ZERO
	var roll2_frames := 0
	while roll2_frames < 300 and world.plane_state != "roll":
		await get_tree().physics_frame
		roll2_frames += 1
	var run2_raw0: float = pv2.get_raw_damage_ratio()
	player.global_position = world.plane_root.global_transform * Vector3(-0.2, 3.06, -12.0)
	player.velocity = Vector3.ZERO
	player.tool_view.select_slot(0)
	await _wait_phys(28)
	print("BOEING run2 fresh_raw=%.4f state=%s cells=%d door_closed=%s" % [run2_raw0, world.plane_state, pv2.cells.size(), str(world.plane_door_closed)])
	var door_w: Vector3 = world.plane_root.global_transform * Vector3(-3.42, 4.2, -12.0)
	_aim_at(player.global_position, door_w)
	for pf_m in 12:
		await get_tree().physics_frame
	if OS.get_environment("SB_DEBUG_ROCKET") == "1":
		var dbg2 = player._raycast(32.0)
		var lpd: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
		var lpd_tgt: Vector3 = world.plane_root.global_transform.affine_inverse() * door_w
		var dbg_fwd: Vector3 = -player.camera.global_transform.basis.z
		print("RUN2_DEBUG t=%d state=%d pstate=%s tool=%s tstate=%s lp=%s ray=%s paused=%s ctrl=%s yaw=%.3f pitch=%.3f fwd=%s tgt_local=%s plane_rot=%s" % [Time.get_ticks_msec(), state, world.plane_state, player.tool_view.current_tool, player.tool_view._state, str(lpd.snapped(Vector3(0.01, 0.01, 0.01))), str(dbg2.get("collider", null)), str(get_tree().paused), str(player.controls_enabled), player.yaw, player.pitch, str(dbg_fwd.snapped(Vector3(0.01, 0.01, 0.01))), str(lpd_tgt.snapped(Vector3(0.01, 0.01, 0.01))), str(world.plane_root.rotation.snapped(Vector3(0.01, 0.01, 0.01)))])
	var bh_before := pv2.breach_hit_blocks.size()
	player.tool_view.trigger_down()
	for pf_n in 40:
		await get_tree().physics_frame
	player.tool_view.trigger_up()
	for pf_o in 14:
		await get_tree().physics_frame
	if OS.get_environment("SB_DEBUG_ROCKET") == "1":
		print("RUN2_DEBUG2 t=%d bh=%d tstate=%s" % [Time.get_ticks_msec(), pv2.breach_hit_blocks.size(), player.tool_view._state])
	var hit_door := false
	for dx_b in [-8, -7]:
		for dy_b in [6, 7, 8, 9]:
			if pv2.breach_hit_blocks.has(Vector3i(dx_b, dy_b, -24)):
				hit_door = true
	var lp_d0: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
	print("BOEING door_breach state=%s door_closed=%s breach_blocks=%d->%d door_block_hit=%s decomp=%s over_t=%s lp_x=%.2f hole=%s" % [world.plane_state, str(world.plane_door_closed), bh_before, pv2.breach_hit_blocks.size(), str(hit_door), str(world.is_decompression_active()), str(world.decompression_time > 0.0), lp_d0.x, str(world._plane_breach_local.snapped(Vector3(0.01, 0.01, 0.01)))])
	await _capture(out_dir + "/boeing_decomp_door.png")
	# Ждём: поток воздуха должен затянуть игрока в дверную пробоину и выбросить наружу.
	var suck_t := 0.0
	var sucked_out := false
	var suck_frames := 0
	while suck_frames < 240 and not sucked_out:
		await get_tree().physics_frame
		suck_frames += 1
		suck_t = float(suck_frames) / 60.0
		var lp_now: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
		if OS.get_environment("SB_DEBUG_ROCKET") == "1" and int(suck_t * 100.0) % 45 < 16:
			print("SUCK_DEBUG t=%.2f paused=%s dstate=%s dtime=%.2f erode=%d lp=%s ext=%s" % [suck_t, str(get_tree().paused), world.plane_state, world.decompression_time, world._decomp_erode_total, str(lp_now.snapped(Vector3(0.01, 0.01, 0.01))), str(player.get("_external_pull"))])
		if lp_now.x < -4.15 or not world._plane_point_aboard(player.global_position):
			sucked_out = true
	var lp_d1: Vector3 = world.plane_root.global_transform.affine_inverse() * player.global_position
	var dist_from_plane: float = player.global_position.distance_to(world.plane_root.global_position)
	print("BOEING door_suction t=%.1fs sucked_out=%s local=%s dist_plane=%.1f player_dead=%s hp=%.0f state=%s erode=%d erode_cubes=%d" % [suck_t, str(sucked_out), str(lp_d1.snapped(Vector3(0.01, 0.01, 0.01))), dist_from_plane, str(player.dead), player.health, world.plane_state, world._decomp_erode_total, world._decomp_erode_cubes])
	await _capture(out_dir + "/boeing_door_suction.png")
	_return_to_menu()
	await get_tree().create_timer(0.3).timeout


func _autotest_stage1(out_dir: String) -> void:
	await get_tree().create_timer(0.45).timeout
	profile.briefing_seen = false
	profile.money = 1000
	profile.peak_online = 5000
	profile.contract_results = {}
	profile.leaderboard = []
	profile.records = {}
	_refresh_hub()
	_request_start_round()
	await get_tree().create_timer(0.2).timeout
	print("STAGE1 briefing_shown=%s state=%d" % [str(briefing_root.visible), state])
	await _capture(out_dir + "/stage1_briefing.png")
	_confirm_briefing()
	await get_tree().create_timer(0.55).timeout
	print("STAGE1 started state=%d briefing_seen=%s map=%s stream_base=%.0f stream_viewers=%.0f" % [state, str(profile.briefing_seen), world.map_id, stream.base_viewers, stream.viewers])
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	# Симулируем зрелищный эфир: клипы, реклама, голосование, достаточный прогресс.
	stream.clips = 3
	stream.ad_money = 150
	stream.vote_bonus_money = 60
	world.voxel.destroyed_house = int(float(world.voxel.total_house) * 0.4)
	var money0 := profile.money
	_show_end_screen(true)
	await get_tree().create_timer(0.35).timeout
	var r := _last_contract_result
	print("STAGE1 end state=%d stars=%d clip_base=%d clip_bonus=%d contract=%d ad=%d vote=%d total=%d money_delta=%d title='%s'" % [state, int(r.get("stars", 0)), int(r.get("clip_base", 0)), int(r.get("clip_bonus", 0)), int(r.get("contract_payout", 0)), int(r.get("ad_bonus", 0)), int(r.get("vote_bonus", 0)), int(r.get("total_payout", 0)), profile.money - money0, _end_title.text])
	print("STAGE1 end_info_has_parts=%s leaderboard=%d record=%s" % [str(_end_info.text.find("СТАВКА $350") >= 0 and _end_info.text.find("КЛИПЫ $94") >= 0 and _end_info.text.find("РЕКЛАМА $150") >= 0 and _end_info.text.find("ГОЛОСОВАНИЯ $60") >= 0), profile.leaderboard.size(), str(profile.map_record("house2"))])
	await _capture(out_dir + "/stage1_end.png")
	# Продолжение, затем новый стрим (на свежем доме) и досрочное прерывание (выход в меню без выплаты).
	_continue_after_end()
	await get_tree().create_timer(0.35).timeout
	_return_to_menu()
	await get_tree().create_timer(0.35).timeout
	_load_world("house2")
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.3).timeout
	var m_abort0 := profile.money
	_return_to_menu()
	await get_tree().create_timer(0.35).timeout
	print("STAGE1 abort state=%d fail_reason=%s money_delta=%d round_active=%s" % [state, str(_last_contract_result.get("fail_reason", "")), profile.money - m_abort0, str(_round_active)])
	# Смерть со страховкой.
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.3).timeout
	var m_death0 := profile.money
	print("STAGE1 death_pre state=%d finalized=%s round_active=%s started=%s map=%s" % [state, str(_stream_finalized), str(_round_active), str(_contract_run.started), world.map_id])
	var death_r := _finalize_stream("death")
	await get_tree().create_timer(0.1).timeout
	print("STAGE1 death stars=%d insurance=%d money_delta=%d rate=%.2f fail=%s ret_stars=%d" % [int(_last_contract_result.get("stars", 0)), int(_last_contract_result.get("insurance_payout", 0)), profile.money - m_death0, profile.insurance_rate(), str(_last_contract_result.get("fail_reason", "")), int(death_r.get("stars", 0))])
	_return_to_menu()
	await get_tree().create_timer(0.35).timeout
	# Песочница: без выплат.
	_start_round("sandbox")
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.3).timeout
	stream.ad_money = 150
	stream.clips = 4
	world.voxel.destroyed_house = int(float(world.voxel.total_house) * 0.9)
	var m_sb0 := profile.money
	_show_end_screen(true)
	await get_tree().create_timer(0.35).timeout
	print("STAGE1 sandbox stars=%d total=%d money_delta=%d title='%s' sandbox=%s" % [int(_last_contract_result.get("stars", 0)), int(_last_contract_result.get("total_payout", 0)), profile.money - m_sb0, _end_title.text, str(bool(_last_contract_result.get("sandbox", false)))])
	await _capture(out_dir + "/stage1_sandbox_end.png")
	_continue_after_end()
	await get_tree().create_timer(0.2).timeout
	_return_to_menu()
	await get_tree().create_timer(0.35).timeout
	_load_world("house2")
	# Ежедневный контракт с модификатором дня.
	_start_round("daily")
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.3).timeout
	print("STAGE1 daily mode=%s title='%s' base_viewers=%.0f don_mult=%.2f goal_progress=%.0f payout=%d" % [_round_mode, str(_contract_run.cfg.get("title", "")), stream.base_viewers, stream.donation_mult, float(_contract_run.cfg.get("goal_progress", 0.0)), int(_contract_run.cfg.get("payout", 0))])
	_return_to_menu()
	await get_tree().create_timer(0.35).timeout
	# Настройки.
	_open_settings(false)
	profile.settings["fov"] = 95.0
	profile.settings["sensitivity"] = 1.5
	_apply_settings()
	await get_tree().create_timer(0.15).timeout
	print("STAGE1 settings fov=%.0f player_fov=%.0f sens=%.4f settings_visible=%s" % [float(profile.settings["fov"]), player.camera.fov, player.mouse_sens, str(settings_root.visible)])
	await _capture(out_dir + "/stage1_settings.png")
	_close_settings()
	# Прокачка канала.
	_open_upgrades()
	await get_tree().create_timer(0.35).timeout
	var m_up0 := profile.money
	var lvl_before := profile.upgrade_level("ad_boost")
	_buy_upgrade("ad_boost")
	await get_tree().create_timer(0.2).timeout
	print("STAGE1 upgrades visible=%s ad_boost %d->%d mult=%.2f money_delta=%d" % [str(upgrades_root.visible), lvl_before, profile.upgrade_level("ad_boost"), profile.ad_boost_mult(), profile.money - m_up0])
	await _capture(out_dir + "/stage1_upgrades.png")
	_close_upgrades()
	_open_leaderboard()
	await get_tree().create_timer(0.3).timeout
	print("STAGE1 records visible=%s rows=%d note='%s'" % [str(_leaderboard_root.visible), _leaderboard_list.get_child_count(), _leaderboard_note.text.substr(0, 40)])
	await _capture(out_dir + "/stage1_records.png")
	_close_leaderboard()


func _autotest_stage2(out_dir: String) -> void:
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 0.05
	stream.elapsed = 10.0
	await get_tree().create_timer(0.8).timeout
	print("STAGE2 event active=%s text='%s' viewers=%.0f banner=%s" % [str(not stream.active_event.is_empty()), str(stream.active_event.get("text", "")), stream.viewers, str(hud._event_banner != null and hud._event_banner.visible)])
	await _capture(out_dir + "/stage2_event.png")
	# Голосование чата: запуск, голос игрока Z, завершение.
	stream._event_timer = 999.0
	stream.active_event = {}
	stream._vote_timer = 0.05
	await get_tree().create_timer(0.45).timeout
	print("STAGE2 vote_started active=%s options=%d counts=%s hud_visible=%s" % [str(stream.vote_active), stream.vote_options.size(), str(stream.vote_counts), str(hud._vote_panel != null and hud._vote_panel.visible)])
	await _capture(out_dir + "/stage2_vote.png")
	_key_event(KEY_Z, true)
	await get_tree().create_timer(0.1).timeout
	_key_event(KEY_Z, false)
	await get_tree().create_timer(0.2).timeout
	print("STAGE2 vote_after_z choice=%d counts=%s vote_bonus=%d" % [stream.vote_player_choice, str(stream.vote_counts), stream.vote_bonus_money])
	var clip0 := stream.clips
	var hype0 := stream.hype
	stream.vote_time_left = 0.05
	await get_tree().create_timer(0.35).timeout
	print("STAGE2 vote_done active=%s clips_delta=%d vote_money=%d hype_delta=%.1f bonus_viewers=%.0f" % [str(stream.vote_active), stream.clips - clip0, stream.vote_bonus_money, stream.hype - hype0, stream.bonus_viewers])
	# Клипы от разрушения: прямая проверка порога и «в бою» кувалдой по стене.
	var c1 := stream.clips
	stream.clips_meter = 0.0
	stream._clip_progress(60.0)
	print("STAGE2 clips direct=+%d clips_meter=%.1f threshold=%.0f" % [stream.clips - c1, stream.clips_meter, StreamManager.CLIP_THRESHOLD])
	var c2 := stream.clips
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.7).timeout
	_aim_at(Vector3(-2.0, 0.1, 6.9), Vector3(-2.0, 1.3, 5.0))
	await get_tree().create_timer(0.35).timeout
	for i in 4:
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.65).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.15).timeout
	await get_tree().create_timer(0.4).timeout
	print("STAGE2 clips from hammer=+%d total=%d meter=%.1f progress=%.1f%%" % [stream.clips - c2, stream.clips, stream.clips_meter, _current_progress_pct()])


func _autotest_lift(out_dir: String, mode: String) -> void:
	var id := "house3" if mode != "lift_lux" else "manor"
	var want_style := "old" if id == "house3" else "lux"
	var tag := "lift_old" if id == "house3" else "lift_lux"
	profile.peak_online = 5000
	profile.selected_map = id
	_on_card_chosen(id)
	await get_tree().create_timer(1.0).timeout
	await _capture(out_dir + "/" + tag + "_hub.png")
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.6).timeout
	var n: int = world.elevators.size()
	print("LIFT map=%s elevators=%d" % [world.map_id, n])
	if n == 0:
		return
	var e: Dictionary = world.elevators[0]
	var car: AnimatableBody3D = e["car"]
	var fys: Array = e["floor_ys"]
	var w := float(e["car_w"])
	var d := float(e["car_d"])
	var face: Vector3 = e["facing"]
	print("LIFT info style=%s(want=%s) interior=%.2fx%.2fx%.2f speed=%.2f floors=%d stops=%s facing=%s hp=%.0f" % [str(e["style"]), want_style, w, d, float(e["car_h"]), float(e["speed"]), fys.size(), str(fys), str(face), float(e["hp"])])
	# 1) Лифт встроен в стену/ядро: вокруг шахты сплошные воксели, в перекрытиях прорезана шахта, пол перед дверью на месте.
	var vw: VoxelWorld = world.voxel
	var hole_open := 0
	var wall_solid := 0
	var front_floor := 0
	for fy_any in fys:
		var fy: float = float(fy_any)
		if not vw.cells.has(vw.world_to_cell(Vector3(float(e["x"]), fy - 0.25, float(e["z"])))):
			hole_open += 1
		# стена ядра рядом с дверным проёмом (у старого лифта ядро 3 м, у отельного — 5 м)
		var side_off := 1.3 if id == "house3" else 1.9
		var side_p := Vector3(float(e["x"]) + face.z * side_off, fy + 1.3, float(e["z"]) - face.x * side_off)
		if vw.cells.has(vw.world_to_cell(side_p)):
			wall_solid += 1
		var front_p := Vector3(float(e["x"]) + face.x * (w * 0.5 + 0.8), fy - 0.25, float(e["z"]) + face.z * (w * 0.5 + 0.8))
		if vw.cells.has(vw.world_to_cell(front_p)):
			front_floor += 1
	print("LIFT builtin hole_open=%d/%d wall_beside_door=%d/%d floor_at_entry=%d/%d" % [hole_open, fys.size(), wall_solid, fys.size(), front_floor, fys.size()])
	var entrance := func(fi: int) -> Vector3:
		var fy2: float = float(fys[fi])
		return Vector3(float(e["x"]) + face.x * (w * 0.5 + 0.62), fy2 + 0.06, float(e["z"]) + face.z * (w * 0.5 + 0.62))
	# 2) Вызов: кабина стоит на верхнем этаже, игрок встаёт у входа на первом — лифт сразу едет к нему.
	var top_idx: int = fys.size() - 1
	e["state"] = "wait"
	e["index"] = top_idx
	e["next_index"] = top_idx
	e["dir"] = -1
	e["cur_y"] = float(fys[top_idx])
	car.position.y = float(fys[top_idx])
	e["timer"] = 99.0
	var ent0: Vector3 = entrance.call(0)
	player.global_position = ent0
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.2).timeout
	var call_started: bool = str(e["state"]) == "move" and int(e["next_index"]) == 0
	var waited := 0.0
	while waited < 18.0:
		await get_tree().create_timer(0.15).timeout
		waited += 0.15
		if int(e["index"]) == 0 and str(e["state"]) == "wait":
			break
	print("LIFT call player_at_entrance_floor0 car_from_floor=%d call_started=%s arrived_floor=%d car_y=%.2f waited=%.1fs" % [top_idx, str(call_started), int(e["index"]), car.position.y, waited])
	# Кадр из холла: встроенная в стену дверь лифта с приехавшей кабиной.
	if id == "house3":
		_aim_at(Vector3(-1.1, 0.56, 2.2), Vector3(-1.5, 1.45, -0.65))
	else:
		_aim_at(Vector3(-0.35, 0.56, 3.75), Vector3(0.0, 1.5, -0.6))
	await get_tree().create_timer(0.5).timeout
	await _capture(out_dir + "/" + tag + "_called.png")
	# 3) Поездка: игрок заходит в кабину (встаёт на пол), затем кабина отправляется на следующий этаж.
	player.global_position = Vector3(float(e["x"]), float(fys[0]) + 0.12, float(e["z"]))
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.35).timeout
	var y_before := player.global_position.y
	e["timer"] = 0.05
	waited = 0.0
	while waited < 9.0:
		await get_tree().create_timer(0.15).timeout
		waited += 0.15
		if int(e["index"]) >= 1 and str(e["state"]) == "wait":
			break
	print("LIFT ride from_y=%.2f to_y=%.2f target=%.2f reached_next=%s waited=%.1fs car_y=%.2f on_floor=%s hp=%.0f" % [y_before, player.global_position.y, float(fys[1]), str(int(e["index"]) == 1), waited, car.position.y, str(player.is_on_floor()), player.health])
	# 4) Поездка на верхний этаж: игрок остаётся в кабине (стоянки для теста укорочены).
	e["dwell"] = 0.35
	e["timer"] = 0.05
	waited = 0.0
	while waited < 26.0:
		await get_tree().create_timer(0.15).timeout
		waited += 0.15
		if int(e["index"]) == top_idx and str(e["state"]) == "wait":
			break
	print("LIFT top floor stop_y=%.2f player_y=%.2f dir=%d car_y=%.2f top_reached=%s ride_time=%.1fs" % [float(fys[top_idx]), player.global_position.y, int(e["dir"]), car.position.y, str(int(e["index"]) == top_idx and absf(player.global_position.y - float(fys[top_idx])) < 0.2), waited])
	await _capture(out_dir + "/" + tag + "_top.png")
	# 5) Спуск по вызову: игрок выходит на верхнем этаже и переходит к входу на первом — кабина едет вниз сама.
	e["dwell"] = 4.5
	var ent_top: Vector3 = entrance.call(top_idx)
	player.global_position = ent_top + face * 0.7
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(0.35).timeout
	var stay_ok: bool = int(e["index"]) == top_idx and str(e["state"]) == "wait"
	var ent0b: Vector3 = entrance.call(0)
	player.global_position = ent0b
	player.velocity = Vector3.ZERO
	waited = 0.0
	var down_started := false
	while waited < 16.0:
		await get_tree().create_timer(0.15).timeout
		waited += 0.15
		if str(e["state"]) == "move" and int(e["next_index"]) == 0:
			down_started = true
		if int(e["index"]) == 0 and str(e["state"]) == "wait":
			break
	print("LIFT call_down stay_at_top_when_waiting=%s started=%s arrived_floor=%d car_y=%.2f waited=%.1fs" % [str(stay_ok), str(down_started), int(e["index"]), car.position.y, waited])
	# 6) Ломаемость: удар кувалдой по кабине с площадки перед входом.
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.7).timeout
	var hp0 := float(e["hp"])
	var vox_vm0 = e["vox"]
	var vox0: int = vox_vm0.solid.size()
	# стоим вплотную к дверному проёму: кувалда (3.2 м) достаёт до задней стенки кабины
	var stand_w: Vector3 = Vector3(float(e["x"]) + face.x * (w * 0.5 + 0.85), float(fys[0]) + 0.06, float(e["z"]) + face.z * (w * 0.5 + 0.85))
	_aim_at(Vector3(stand_w.x, float(fys[0]) + 0.06, stand_w.z), Vector3(float(e["x"]), float(fys[0]) + 0.9, float(e["z"])))
	await get_tree().create_timer(0.45).timeout
	var aim_hit := player._raycast(PlayerController.HAMMER_REACH)
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.66).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.25).timeout
	var vox_vm = e["vox"]
	var vox_after_hit: int = vox_vm.solid.size()
	print("LIFT hammer hit hp=%.0f->%.0f broken=%s aimed=%s tool_state=%s vox=%d->%d(-%d) debris=%d" % [hp0, float(e["hp"]), str(bool(e["broken"])), str(aim_hit.get("collider", null)), player.tool_view.get_state(), vox0, vox_after_hit, vox0 - vox_after_hit, world._debris.size()])
	await _capture(out_dir + "/" + tag + "_chipped.png")
	var hits := 0
	while not bool(e["broken"]) and hits < 40:
		world.damage_elevator(car, "hammer", car.global_position + Vector3(0, 1.0, 0), -face, 60.0)
		hits += 1
	var debris_at_break: int = world._debris.size()
	await get_tree().create_timer(2.4).timeout
	print("LIFT broken=%s hits_extra=%d state=%s car_y=%.2f hp=%.0f vox_left=%d debris=%d" % [str(bool(e["broken"])), hits, str(e["state"]), car.position.y, float(e["hp"]), vox_vm.solid.size(), debris_at_break])
	await _capture(out_dir + "/" + tag + "_broken.png")


func _autotest_warehouse(out_dir: String) -> void:
	profile.peak_online = 5000
	_on_card_chosen("warehouse")
	await get_tree().create_timer(0.8).timeout
	print("WAREHOUSE hub selected=%s world=%s title='%s' contract='%s' unlocked=%d/%d" % [profile.selected_map, world.map_id, _hub_map_title.text, str(ProfileData.contract_cfg("warehouse").get("title", "")), profile.unlocked_order_count(), ProfileData.ORDER_IDS.size()])
	await _capture(out_dir + "/warehouse_hub.png")
	var st := await _world_stats("warehouse")
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	print("WAREHOUSE start state=%d spawn=%s props=%d boosts=%d base=%.0f" % [state, str(player.global_position), _count_props(), world.get_boost_count(), stream.base_viewers])
	await _capture(out_dir + "/warehouse_start.png")
	# Внутри: удар кувалдой по перегородке первого этажа.
	player.global_position = Vector3(0.5, 0.56, 2.8)
	player.velocity = Vector3.ZERO
	_aim_at(Vector3(0.5, 0.56, 2.8), Vector3(0.5, 1.2, 0.3))
	await get_tree().create_timer(0.45).timeout
	var d0: int = world.voxel.destroyed_cells_total
	for i in 2:
		player.tool_view.trigger_down()
		await get_tree().create_timer(0.66).timeout
		player.tool_view.trigger_up()
		await get_tree().create_timer(0.15).timeout
	await get_tree().create_timer(0.4).timeout
	print("WAREHOUSE smash voxels=%d progress=%.2f%% stats=%s" % [world.voxel.destroyed_cells_total - d0, 100.0 * world.voxel.get_progress(), str(st)])
	await _capture(out_dir + "/warehouse_inside.png")


func _autotest_tools_new(out_dir: String) -> void:
	profile.money = 20000
	profile.peak_online = 5000
	profile.owned_streamers = ["hero"]
	profile.selected_streamer = "hero"
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["chainsaw", "jack", "thermite", "hammer"]
	profile.ensure_loadout_valid()
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	print("TOOLS_NEW loadout=%s tool_ids=%d models_ok=%s hud_names=%s" % [str(player.tool_view.tools), ToolView.TOOL_IDS.size(), str(player.tool_view._roots.has("chainsaw") and player.tool_view._roots.has("jack") and player.tool_view._roots.has("thermite")), str(HUD_TOOL_COUNT_CHECK())])
	# Бензопила: держим ЛКМ у деревянной стены.
	player.tool_view.select_slot(0)
	await get_tree().create_timer(0.7).timeout
	_aim_at(Vector3(-2.0, 0.1, 6.9), Vector3(-2.0, 1.3, 5.0))
	await get_tree().create_timer(0.35).timeout
	var d0 := world.voxel.destroyed_cells_total
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.45).timeout
	await _capture(out_dir + "/tool_chainsaw.png")
	await get_tree().create_timer(0.8).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.3).timeout
	var d1 := world.voxel.destroyed_cells_total
	print("TOOLS_NEW chainsaw hold=1.25s voxels=%d state=%s visible_model=%s" % [d1 - d0, player.tool_view.get_state(), str((player.tool_view._roots["chainsaw"] as Node3D).visible)])
	# Домкрат: одиночный силовой удар.
	player.tool_view.select_slot(1)
	await get_tree().create_timer(0.7).timeout
	_aim_at(Vector3(1.4, 0.1, 6.9), Vector3(1.4, 1.3, 5.0))
	await get_tree().create_timer(0.35).timeout
	var d2 := world.voxel.destroyed_cells_total
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.26).timeout
	await _capture(out_dir + "/tool_jack.png")
	await get_tree().create_timer(0.5).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.3).timeout
	var d3 := world.voxel.destroyed_cells_total
	print("TOOLS_NEW jack hit voxels=%d state=%s hp=%.0f" % [d3 - d2, player.tool_view.get_state(), player.health])
	# Терморез: прожигает и поджигает.
	player.tool_view.select_slot(2)
	await get_tree().create_timer(0.7).timeout
	_aim_at(Vector3(2.6, 0.1, 6.9), Vector3(2.6, 1.25, 5.0))
	await get_tree().create_timer(0.35).timeout
	var d4 := world.voxel.destroyed_cells_total
	player.tool_view.trigger_down()
	await get_tree().create_timer(0.5).timeout
	await _capture(out_dir + "/tool_thermite.png")
	await get_tree().create_timer(0.5).timeout
	player.tool_view.trigger_up()
	await get_tree().create_timer(0.4).timeout
	var d5 := world.voxel.destroyed_cells_total
	print("TOOLS_NEW thermite hold=1.0s voxels=%d fires=%d state=%s hp=%.0f" % [d5 - d4, world.voxel.fires.size(), player.tool_view.get_state(), player.health])


func HUD_TOOL_COUNT_CHECK() -> int:
	var n := 0
	for id in ToolView.TOOL_IDS:
		if GameHud.TOOL_NAMES_RU.has(id):
			n += 1
	return n


func _autotest_upgrades(out_dir: String) -> void:
	profile.money = 20000
	profile.peak_online = 5000
	profile.upgrade_levels = {}
	_open_upgrades()
	await get_tree().create_timer(0.35).timeout
	print("UPG open visible=%s cards=%d money='%s'" % [str(upgrades_root.visible), _upgrade_cards.size(), _upgrades_money_label.text])
	for u in ProfileData.UPGRADES:
		var uid := str(u["id"])
		var ok := profile.buy_channel_upgrade(uid)
		print("UPG buy %s ok=%s lvl=%d cost_next=%d effect=%.2f" % [uid, str(ok), profile.upgrade_level(uid), profile.next_channel_upgrade_cost(uid), profile.upgrade_effect(uid)])
	_refresh_upgrades()
	await _capture(out_dir + "/upgrades_overlay.png")
	print("UPG effects donate=%.2f promo=%.2f clip=%.2f ins=%.2f ad=%.2f money=%d" % [profile.donation_boost_mult(), profile.promotion_mult(), profile.clip_editor_mult(), profile.insurance_rate(), profile.ad_boost_mult(), profile.money])
	_close_upgrades()
	# Сохранение/загрузка (сериализация улучшений, рекордов, ленты).
	profile.record_leaderboard({"map_id": "house2", "mode": "contract", "stars": 3, "payout": 700, "peak": 320, "time": 180.0, "date": ProfileData.today_string()})
	profile.daily_record_today(2, 900)
	var saved: Dictionary = profile.to_dict()
	var p2 := ProfileData.new()
	p2.from_dict(saved)
	print("UPG roundtrip levels=%s daily_date=%s daily_stars=%d leaderboard=%d bonus_ok=%s" % [str(p2.upgrade_levels), p2.daily_date, p2.daily_stars, p2.leaderboard.size(), str(p2.ad_boost_mult() > 1.0 and p2.insurance_rate() > 0.0)])
	# Стартовые зрители с «Продвижением канала» и множитель донатов.
	var nominal: int = int(world.data.get("viewers", 180))
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.3).timeout
	print("UPG stream nominal=%d base=%.0f promo=%.2f don_mult=%.2f expected=%.0f" % [nominal, stream.base_viewers, profile.promotion_mult(), stream.donation_mult, round(float(nominal) * profile.promotion_mult())])

func _autotest_khrus_pass(out_dir: String) -> void:
	# Проходимость пятиэтажной хрущёвки: заливка капсулой игрока по всем 5 этажам (подъезд, лестница,
	# две квартиры) + реальный подъём по лестничному маршу с этажа на этаж.
	profile.peak_online = 5000
	profile.selected_map = "house3"
	_on_card_chosen("house3")
	await get_tree().create_timer(0.7).timeout
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.6).timeout
	var space := player.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = 0.31
	shape.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	var tops := [0.5, 3.5, 6.5, 9.5, 12.5]
	for fi in tops.size():
		var fy: float = float(tops[fi])
		var step := 0.25
		var nx := 48
		var nz := 48
		var x0 := -6.0 + step * 0.5
		var z0 := -6.0 + step * 0.5
		var free := {}
		for ix in nx:
			for iz in nz:
				var px := x0 + ix * step
				var pz := z0 + iz * step
				var rq := PhysicsRayQueryParameters3D.create(Vector3(px, fy + 0.5, pz), Vector3(px, fy - 0.28, pz), 1, [player.get_rid()])
				if space.intersect_ray(rq).is_empty():
					continue
				q.transform = Transform3D(Basis.IDENTITY, Vector3(px, fy + 0.06 + shape.height * 0.5, pz))
				if space.intersect_shape(q, 1).is_empty():
					free[Vector2i(ix, iz)] = true
		var st := Vector2(-1.5, -0.15)
		var s_cell := Vector2i(int(round((st.x - x0) / step)), int(round((st.y - z0) / step)))
		var seen := {}
		if free.has(s_cell):
			var queue: Array = [s_cell]
			seen[s_cell] = true
			var qi := 0
			while qi < queue.size():
				var cur: Vector2i = queue[qi]
				qi += 1
				for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nb: Vector2i = cur + dv
					if free.has(nb) and not seen.has(nb):
						seen[nb] = true
						queue.append(nb)
		var checks := {
			"холл_у_лифта": Vector2(-1.8, -0.15),
			"кв_лево_кухня": Vector2(-4.3, 2.0),
			"кв_лево_комната": Vector2(-4.5, -1.8),
			"кв_право_спальня": Vector2(4.0, 2.0),
			"кв_право_комната": Vector2(4.5, -1.9),
		}
		# Лестница своего марша (с этажа на следующий): снизу у первого шага и на верхней площадке.
		var sxc := 1.0 if fi % 2 == 0 else 2.5
		if fi < 4:
			checks["лестница_низ"] = Vector2(sxc, 0.1)
		if fi > 0:
			checks["лестница_верх"] = Vector2(sxc, 3.9)
		var res: Array = []
		var all_ok := true
		for cname in checks.keys():
			var pt: Vector2 = checks[cname]
			var ccell := Vector2i(int(round((pt.x - x0) / step)), int(round((pt.y - z0) / step)))
			var okk: bool = seen.has(ccell)
			if not okk:
				all_ok = false
			res.append("%s=%s" % [str(cname), "OK" if okk else "FAIL"])
		print("KHRUSPASS %dF all_ok=%s free=%d reachable=%d start_free=%s | %s" % [fi + 1, str(all_ok), free.size(), seen.size(), str(free.has(s_cell)), " ".join(res)])
	# Реальный подъём по лестничному маршу с 1 на 2, с 2 на 3, с 3 на 4 и с 4 на 5 этаж.
	for fl in range(0, 4):
		var fy2: float = float(tops[fl])
		var sx: float = 1.0 if fl % 2 == 0 else 2.5
		player.global_position = Vector3(sx, fy2 + 0.06, 0.15)
		player.velocity = Vector3.ZERO
		player.yaw = PI
		player.pitch = 0.0
		player.rotation.y = PI
		await get_tree().create_timer(0.3).timeout
		var y_a := player.global_position.y
		_key_event(KEY_W, true)
		await get_tree().create_timer(2.6).timeout
		_key_event(KEY_W, false)
		await get_tree().create_timer(0.35).timeout
		print("KHRUSPASS stairs %d->%d x_start=%.1f y_start=%.2f y_end=%.2f target=%.2f ok=%s pos=%s" % [fl + 1, fl + 2, sx, y_a, player.global_position.y, float(tops[fl + 1]), str(absf(player.global_position.y - float(tops[fl + 1])) < 0.15), str(player.global_position)])
		if fl == 0:
			await _capture(out_dir + "/khruspass_stairs.png")

func _autotest_look(out_dir: String) -> void:
	# Визуальный осмотр локаций (в основном для оконного режима): несколько ракурсов в каждой карте —
	# интерьеры (дождь не должен идти под крышей, видно свет, AO, виньетку) и двор (дождь снаружи).
	profile.peak_online = 5000
	var only := OS.get_environment("SB_LOOK_MAP")
	var plans: Array = [
		{"id": "house2", "shots": [
			["house2_living", Vector3(-0.6, 0.56, 3.7), Vector3(-3.4, 1.0, 1.6)],
			["house2_ice_stairs", Vector3(-1.05, 0.56, 2.3), Vector3(3.4, 1.3, 0.2)],
			["house2_pantry", Vector3(1.6, 0.56, -3.5), Vector3(4.9, 1.3, -1.4)],
			["house2_kitchen", Vector3(-0.7, 0.56, -0.8), Vector3(-3.6, 1.0, -4.0)],
			["house2_bedroom2", Vector3(0.9, 3.56, 2.1), Vector3(3.6, 4.3, -1.2)],
			["house2_yard", Vector3(-7.6, 0.56, 9.6), Vector3(0.0, 3.4, 0.0)],
		]},
		{"id": "house3", "shots": [
			["house3_apartment", Vector3(-3.9, 0.56, 2.0), Vector3(-5.0, 1.2, -0.4)],
			["house3_floor3", Vector3(-1.7, 6.56, 3.9), Vector3(1.6, 7.5, 1.0)],
			["house3_floor5", Vector3(0.6, 12.56, 3.7), Vector3(2.3, 13.2, 0.8)],
			["house3_yard", Vector3(-7.2, 0.56, 10.2), Vector3(0.0, 6.0, 0.0)],
		]},
		{"id": "warehouse", "shots": [
			["warehouse_ice_stairs", Vector3(1.9, 0.56, -1.2), Vector3(-0.6, 1.6, -2.8)],
			["warehouse_yard", Vector3(-9.5, 0.56, 10.5), Vector3(0.0, 3.0, 0.0)],
		]},
		{"id": "manor", "shots": [
			["manor_lobby", Vector3(-2.2, 0.56, 3.9), Vector3(2.0, 1.5, -2.0)],
			["manor_corridor2", Vector3(-11.0, 3.56, 0.2), Vector3(6.0, 4.0, 0.2)],
		]},
		{"id": "office", "shots": [
			["office_open", Vector3(-0.6, 0.56, 4.2), Vector3(-2.6, 1.2, -2.6)],
			["office_yard", Vector3(-5.5, 0.56, 11.6), Vector3(0.4, 4.0, 0.0)],
		]},
		{"id": "factory", "shots": [
			["factory_hall", Vector3(0.6, 0.56, 4.4), Vector3(-4.0, 1.4, -3.0)],
			["factory_hall_right", Vector3(-1.8, 0.56, -1.4), Vector3(5.0, 1.5, -2.6)],
			["factory_control", Vector3(-1.9, 3.56, 2.6), Vector3(-5.4, 4.3, 4.0)],
			["factory_upper", Vector3(0.4, 3.62, 1.0), Vector3(-4.8, 4.4, -3.2)],
			["factory_yard", Vector3(-9.8, 0.56, 11.4), Vector3(0.0, 5.0, 0.0)],
		]},
		{"id": "tower", "shots": [
			["tower_lobby", Vector3(1.6, 0.56, 4.2), Vector3(-1.6, 1.6, -1.6)],
			["tower_lounge2", Vector3(-0.4, 3.56, 1.6), Vector3(-4.6, 4.4, 3.2)],
			["tower_room5", Vector3(3.1, 12.56, -1.45), Vector3(4.9, 13.35, -3.8)],
			["tower_floor10", Vector3(-0.6, 27.56, 1.0), Vector3(2.2, 28.35, 3.6)],
			["tower_yard", Vector3(-9.2, 0.56, 12.4), Vector3(0.0, 15.0, 1.0)],
		]},
	]
	for plan in plans:
		var id: String = str(plan["id"])
		if only != "" and only != id:
			continue
		_on_card_chosen(id)
		await get_tree().create_timer(0.7).timeout
		_start_round()
		stream._donation_timer = 999.0
		stream._vote_timer = 999.0
		stream._event_timer = 999.0
		player.tool_view.hide_tool()
		await get_tree().create_timer(0.7).timeout
		for sh in plan["shots"]:
			await _tour_shot(out_dir, str(sh[0]), sh[1], sh[2])
		if id == "house2":
			# Проверка подъёма по лестнице в кладовой: старт у задней стены (x≈5.0, z≈-3.55), идём вперёд (+z).
			player.global_position = Vector3(5.0, 0.56, -3.55)
			player.velocity = Vector3.ZERO
			player.yaw = PI
			player.pitch = 0.0
			player.rotation.y = PI
			await get_tree().create_timer(0.35).timeout
			var y0c: float = player.global_position.y
			_key_event(KEY_W, true)
			await get_tree().create_timer(2.8).timeout
			_key_event(KEY_W, false)
			await get_tree().create_timer(0.35).timeout
			print("LOOK house2_stairs y_start=%.2f y_end=%.2f target=3.50 ok=%s pos=%s" % [y0c, player.global_position.y, str(absf(player.global_position.y - 3.5) < 0.15), str(player.global_position)])
			await _capture(out_dir + "/house2_stairs_up.png")
		_return_to_menu()
		await get_tree().create_timer(0.4).timeout

func _tool_screen_stats(tv: ToolView, cam: Camera3D) -> Dictionary:
	# Проецирует вершины видимых мешей текущего инструмента в экранные NDC-координаты:
	# min_ndc — насколько близко инструмент подходит к центру экрана (1.0 = край, 0.0 = центр),
	# center_hits — число вершин в центральной зоне (|x| < 0.2 и |y| < 0.22).
	var vp := get_viewport().get_visible_rect().size
	var center := vp * 0.5
	var min_ndc := 9.0
	var center_hits := 0
	var total := 0
	for id in tv._roots.keys():
		var root := tv._roots[id] as Node3D
		if not root.visible:
			continue
		for ch in root.find_children("*", "MeshInstance3D", true, false):
			var mi := ch as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var xf := mi.global_transform
				var step := 1
				var i := 0
				while i < verts.size():
					total += 1
					var wp := xf * verts[i]
					if cam.is_position_behind(wp):
						i += step
						continue
					var px := cam.unproject_position(wp)
					var nx := (px.x - center.x) / (vp.x * 0.5)
					var ny := (px.y - center.y) / (vp.y * 0.5)
					min_ndc = minf(min_ndc, maxf(absf(nx), absf(ny)))
					if absf(nx) < 0.2 and absf(ny) < 0.22:
						center_hits += 1
					i += step
	return {"min_ndc": min_ndc, "center_hits": center_hits, "samples": total}


func _autotest_toolshow(out_dir: String) -> void:
	# Визуальный осмотр всех инструментов от первого лица: покой, момент удара/работы, коллизия со стеной,
	# незанятость центра экрана. В оконном режиме делает скриншоты toolshow_<id>_idle/act.png.
	profile.money = 20000
	profile.peak_online = 5000
	profile.owned_tools = ProfileData.all_tool_ids()
	profile.tool_levels = {}
	profile.loadout = ["hammer", "drill", "mallet", "c4"]
	profile.ensure_loadout_valid()
	_start_round()
	stream._donation_timer = 999.0
	stream._vote_timer = 999.0
	stream._event_timer = 999.0
	await get_tree().create_timer(0.8).timeout
	var tv: ToolView = player.tool_view
	var cam: Camera3D = player.camera
	tv.set_tools(["hammer", "mallet", "drill", "jack", "chainsaw", "thermite", "c4", "pistol", "rpg", "laser", "crowbar", "ak", "portal", "physicsgun", "grenade", "molotov", "jammer"], true)
	player.global_position = Vector3(-1.2, 0.06, 11.6)
	player.velocity = Vector3.ZERO
	player.yaw = 0.1
	player.pitch = 0.02
	player.rotation.y = 0.1
	await get_tree().create_timer(0.4).timeout
	var acts := {"hammer": 0.36, "mallet": 0.17, "jack": 0.27, "c4": 0.13, "pistol": 0.03, "rpg": 0.23, "drill": 0.5, "laser": 0.5, "chainsaw": 0.5, "thermite": 0.5, "crowbar": 0.14, "ak": 0.22, "portal": 0.1, "physicsgun": 0.3, "grenade": 0.22, "molotov": 0.22, "jammer": 0.18}
	for i in tv.tools.size():
		var id: String = tv.tools[i]
		if id == "jetpack":
			continue
		var only := OS.get_environment("SB_TOOLSHOW_ONLY")
		if only != "" and id != only:
			continue
		player.global_position = Vector3(-1.2, 0.06, 11.6)
		player.velocity = Vector3.ZERO
		player.yaw = 0.1
		player.pitch = 0.02
		player.rotation.y = 0.1
		tv.select_slot(i)
		await get_tree().create_timer(0.74).timeout
		var st0 := _tool_screen_stats(tv, cam)
		await _capture(out_dir + "/toolshow_" + id + "_idle.png")
		var act_ok: bool = tv.get_state() == "idle"
		tv.trigger_down()
		await get_tree().create_timer(float(acts.get(id, 0.4))).timeout
		var st1 := _tool_screen_stats(tv, cam)
		await _capture(out_dir + "/toolshow_" + id + "_act.png")
		tv.trigger_up()
		await get_tree().create_timer(0.55).timeout
		print("TOOLSHOW %s idle_ok=%s idle(min_ndc=%.2f center=%d) act(min_ndc=%.2f center=%d) player=%s yaw=%.2f" % [id, str(act_ok), float(st0["min_ndc"]), int(st0["center_hits"]), float(st1["min_ndc"]), int(st1["center_hits"]), str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01))), player.yaw])
	# Коллизия: встаём вплотную к правой стене дома 2 (x=6.0) и замахиваемся кувалдой в стену.
	tv.set_tools(["hammer"], true)
	player.global_position = Vector3(7.0, 0.06, 0.0)
	player.velocity = Vector3.ZERO
	player.yaw = PI * 0.5
	player.pitch = 0.0
	player.rotation.y = PI * 0.5
	await get_tree().create_timer(0.35).timeout
	tv.select_slot(0)
	await get_tree().create_timer(0.74).timeout
	var root := tv._roots["hammer"] as Node3D
	print("COLLIDE hammer_at_wall idle root_pos=%s block=%.3f wall_x=6.00" % [str(root.position.snapped(Vector3(0.01, 0.01, 0.01))), tv._block_amt])
	tv.trigger_down()
	await get_tree().create_timer(0.34).timeout
	print("COLLIDE hammer_at_wall strike root_pos=%s block=%.3f state=%s" % [str(root.position.snapped(Vector3(0.01, 0.01, 0.01))), tv._block_amt, tv.get_state()])
	await _capture(out_dir + "/toolshow_collide_wall.png")
	tv.trigger_up()
	await get_tree().create_timer(0.6).timeout
	# Контроль: в открытом поле тот же замах уходит далеко вперёд (без упора).
	player.global_position = Vector3(-6.5, 0.06, 12.5)
	await get_tree().create_timer(0.5).timeout
	tv.trigger_down()
	await get_tree().create_timer(0.34).timeout
	print("COLLIDE hammer_open_field strike root_pos=%s block=%.3f" % [str(root.position.snapped(Vector3(0.01, 0.01, 0.01))), tv._block_amt])
	await _capture(out_dir + "/toolshow_open_field.png")
	tv.trigger_up()
	await get_tree().create_timer(0.4).timeout
