class_name ProfileData
extends RefCounted
## Профиль игрока для сюжетного режима: деньги, пиковый онлайн, купленные инструменты
## и стримеры, уровни прокачки, активный набор инструментов (лоадаут) и прогресс сюжета.
## Хранится в user://stream_breaker_profile.json.

const SAVE_PATH := "user://stream_breaker_profile.json"

# Заказы на снос (локации). Первый открыт сразу, остальные — по мере роста пикового онлайна
# или после закрытия предыдущего контракта хотя бы на одну звезду.
const ORDER_IDS := ["house2", "house3", "manor", "office", "warehouse", "factory", "tower", "boeing"]
const ORDER_PEAKS := {"house2": 0, "house3": 300, "manor": 700, "office": 1200, "warehouse": 1800, "factory": 2600, "tower": 3600, "boeing": 4200}

# Контракты на стрим (data-driven). Цель — разрушить здание на goal_progress%,
# не умерев. Звезды: 1 — цель выполнена; 2 — ещё и пик зрителей + задания;
# 3 — ещё и уложиться в par_time, допустив не больше одного провала задания.
# Цели и par_time подобраны с запасом на реальный темп (кувалда+дрель и беготня между этажами).
const CONTRACTS := {
	"house2": {
		"title": "ПЕРВЫЙ ЭФИР", "client": "Частный заказ",
		"quote": "Снесите его до основания — и чтобы без сюрпризов. Я насмотрелся на ваши стримы.",
		"brief": "Заказчик просит снести коттедж до основания, но эфир должен остаться живым: без смерти на стриме и с выполнением заданий донатеров.",
		"goal_progress": 30.0, "goal_viewers": 260, "goal_tasks": 2, "par_time": 270.0,
		"payout": 350, "star_step": 0.35, "clip_bonus": 25,
	},
	"house3": {
		"title": "ХРУЩЁВКА ИДЁТ НА СНОС", "client": "ТСЖ «БЕРЁЗКА»",
		"quote": "Лифт старый, стены старые, жильцы давно съехали. Осталась только гордость председателя.",
		"brief": "Старая пятиэтажная хрущёвка с тесным скрипучим лифтом и гнилыми перекрытиями. Пять этажей, две лестницы, много окон и зрителей. Держи темп и не рискуй здоровьем.",
		"goal_progress": 36.0, "goal_viewers": 420, "goal_tasks": 3, "par_time": 300.0,
		"payout": 600, "star_step": 0.35, "clip_bonus": 35,
	},
	"manor": {
		"title": "ОТЕЛЬ «ГРАНД» ЗАКРЫВАЕТСЯ", "client": "Управляющий отелем",
		"quote": "Гости разъехались, но колоннада должна исчезнуть красиво — это вопрос репутации.",
		"brief": "Роскошный четырёхэтажный отель с колоннадой, зеркальным лифтом и толстыми стенами. Владельцы ждут зрелищного сноса и щедро платят за три звезды.",
		"goal_progress": 42.0, "goal_viewers": 560, "goal_tasks": 4, "par_time": 330.0,
		"payout": 950, "star_step": 0.35, "clip_bonus": 50,
	},
	"office": {
		"title": "ЭФИР В ОФИСЕ VIBESTREAM", "client": "VibeStream HQ",
		"quote": "Штаб-квартира в вашем распоряжении. Постарайтесь не спалить серверную.",
		"brief": "Штаб-квартира платформы сама просит разобрать её на контент. Стеклянный офис, серверная и большой онлайн — разминка перед главной башней города.",
		"goal_progress": 48.0, "goal_viewers": 750, "goal_tasks": 5, "par_time": 360.0,
		"payout": 1400, "star_step": 0.35, "clip_bonus": 70,
		"special": {
			"type": "nofire", "title": "БЕЗ ПОЖАРА", "target": 0,
			"desc": "Закрыть контракт, не допустив ни одного возгорания.",
		},
	},
	"warehouse": {
		"title": "СКЛАД НА СВАЯХ", "client": "Оптовый рынок «Тюки-Кули»",
		"quote": "Там бочки с горючим. Много. Мы вас, конечно, предупредили...",
		"brief": "Старый склад на сваях у воды: стеллажи, ящики и бочки с горючим. Сваи подгнившие — одно неловкое движение, и всё поедет вниз. Зрелище для тысяч зрителей!",
		"goal_progress": 45.0, "goal_viewers": 950, "goal_tasks": 5, "par_time": 360.0,
		"payout": 1900, "star_step": 0.35, "clip_bonus": 85,
		"special": {
			"type": "barrels", "title": "ТРИ ВЗРЫВНЫХ БАКА", "target": 3,
			"desc": "Взорвать 3 топливных бака за эфир.",
		},
	},
	"factory": {
		"title": "ЗАВОД «ГУДРОН» НА СЛОМ", "client": "Концерн «Тяжмаш-Гудрон»",
		"quote": "Цех крепкий, советского замеса. Удивите нас — уроните что-нибудь.",
		"brief": "Старый заводской цех: два этажа, эстакады, цистерны, труба и диспетчерская со стеклянной стеной. Металл и бетон крепкие, зато обрушения этажей собирают тысячи зрителей. Снеси производство красиво!",
		"goal_progress": 50.0, "goal_viewers": 1150, "goal_tasks": 5, "par_time": 390.0,
		"payout": 2400, "star_step": 0.35, "clip_bonus": 95,
		"special": {
			"type": "collapses", "title": "ТРИ ОБРУШЕНИЯ", "target": 3,
			"desc": "Устроить 3 обрушения конструкций за эфир.",
		},
	},
	"tower": {
		"title": "БАШНЯ VIBESTREAM: ПОСЛЕДНИЙ ЭФИР", "client": "Совет директоров VibeStream",
		"quote": "Совет директоров голосует за снос единогласно. Почти единогласно.",
		"brief": "Финал истории! Десятиэтажная стеклянная башня VibeStream Tower — символ платформы. Лифт на все 10 этажей, панорамные окна, студии на каждом уровне и корона с неоновой вывеской. Разбери её по кубикам в прямом эфире и войди в историю!",
		"goal_progress": 52.0, "goal_viewers": 1450, "goal_tasks": 6, "par_time": 480.0,
		"payout": 3600, "star_step": 0.35, "clip_bonus": 120,
	},
	"boeing": {
		"title": "РЕЙС VIBE-747: ВЗЛЁТ И ПАДЕНИЕ", "client": "Авиакомпания Vibe Air",
		"quote": "Рейс оплачен. Пассажиров нет. Инструктаж проведён... в общих чертах.",
		"brief": "Спецрейс после финала! Поднимись по трапу в огромный лайнер VIBE-747 на взлётной полосе: дверь закроется сама, и самолёт плавно взлетит. Ломай всё внутри и снаружи, но помни: пробоина в двери или стене запускает разгерметизацию, а при слишком сильных повреждениях лайнер начнёт падать.",
		"goal_progress": 45.0, "goal_viewers": 1850, "goal_tasks": 6, "par_time": 480.0,
		"payout": 5000, "star_step": 0.35, "clip_bonus": 160,
		"special": {
			"type": "decomp", "title": "РАЗГЕРМЕТИЗАЦИЯ", "target": 1,
			"desc": "Пережить разгерметизацию на борту и всё равно закрыть контракт.",
		},
	},
}

# Постоянные улучшения канала (покупаются в хабе за деньги, действуют на все стримы).
const UPGRADES := [
	{
		"id": "donation_boost", "name": "ДОНАТ-СТРИМ", "tag": "ДОНАТЫ",
		"desc": "Автомодерация и тёплый приём в чате: донатеры несут больше.",
		"perk": "+10% к сумме каждого доната за уровень", "per_level": 0.10,
		"costs": [500, 1100, 2000], "max_level": 3,
	},
	{
		"id": "promotion", "name": "ПРОДВИЖЕНИЕ КАНАЛА", "tag": "ОНЛАЙН",
		"desc": "Анонсы, коллаборации и реклама у соседей по платформе.",
		"perk": "+8% к стартовым зрителям за уровень", "per_level": 0.08,
		"costs": [450, 1000, 1800], "max_level": 3,
	},
	{
		"id": "clip_editor", "name": "КЛИП-МЕЙКЕР", "tag": "КЛИПЫ",
		"desc": "Личный монтажёр нарезает самые сочные моменты эфира.",
		"perk": "+25% к бонусу за клипы за уровень", "per_level": 0.25,
		"costs": [550, 1200, 2200], "max_level": 3,
	},
	{
		"id": "insurance", "name": "СТРАХОВКА СТРИМЕРА", "tag": "ЗАЩИТА",
		"desc": "Если эфир оборвётся из-за гибели стримера, часть ставки всё равно выплатят.",
		"perk": "При смерти — 25% базовой выплаты контракта за уровень", "per_level": 0.25,
		"costs": [700, 1600], "max_level": 2,
	},
	{
		"id": "ad_boost", "name": "РЕКЛАМНЫЙ МЕНЕДЖЕР", "tag": "РЕКЛАМА",
		"desc": "Договаривается о более дорогих рекламных вставках во время эфира.",
		"perk": "+20% к награде за рекламу за уровень", "per_level": 0.20,
		"costs": [400, 900, 1600], "max_level": 3,
	},
]

const DEFAULT_SETTINGS := {
	"sensitivity": 1.0, "fov": 78.0, "music": 0.8, "sfx": 0.9,
	"ui_scale": 1.0, "invert_y": false,
	# Пресет графики: 0 — низкие, 1 — средние, 2 — высокие, 3 — ультра (RTX).
	"graphics": 1,
	# Общая громкость и окно.
	"master": 1.0,
	"window_mode": 0,            # 0 — окно, 1 — полный экран, 2 — окно без рамки
	"resolution": "1280x720",
	"vsync": true,
	# Доступность и интерфейс.
	"camera_shake": true,
	"head_bob": true,
	"crosshair_style": 0,        # 0 — классика, 1 — уголки, 2 — точка
	"crosshair_color": 0,        # 0 — белый, 1 — жёлтый, 2 — голубой, 3 — розовый, 4 — зелёный
	"crosshair_size": 1.0,
	"colorblind": 0,             # 0 — выкл, 1 — протанопия, 2 — дейтеранопия, 3 — тританопия
	"language": "ru",
	"gamepad_sensitivity": 1.0,
	# Переназначенные клавиши: action -> {"t":"key","k":keycode} | {"t":"mouse","b":button}.
	"bindings": {},
}

const RESOLUTIONS := ["1280x720", "1600x900", "1920x1080", "2560x1440"]
const SAVE_VERSION := 2

# Порядок инструментов в каталоге магазина. Стартовые (hammer, drill) уже открыты после обучения.
const TOOLS := [
	{
		"id": "hammer", "name": "КУВАЛДА",
		"desc": "Тяжёлая стальная голова на деревянной рукояти. Крушит кирпич, дерево и мебель.",
		"price": 0, "peak": 0, "upgrade": [350, 800], "max_level": 3, "starter": true,
		"perk": "Радиус удара +14% за уровень", "tag": "БЛИЖНИЙ БОЙ",
	},
	{
		"id": "drill", "name": "ДРЕЛЬ",
		"desc": "Аккумуляторная дрель с жёлтыми акцентами. Сверлит точные отверстия, бетон берёт медленнее.",
		"price": 0, "peak": 0, "upgrade": [300, 700], "max_level": 3, "starter": true,
		"perk": "Радиус бурения +15% за уровень", "tag": "ТОЧЕЧНОЕ СВЕРЛЕНИЕ",
	},
	{
		"id": "mallet", "name": "МОЛОТОК",
		"desc": "Лёгкий столярный молоток с гвоздодёром. Бьёт чаще кувалды, но выбивает меньше кубиков.",
		"price": 200, "peak": 100, "upgrade": [180, 420], "max_level": 3,
		"perk": "Радиус удара +14% за уровень", "tag": "БЫСТРЫЙ БОЙ",
	},
	{
		"id": "jetpack", "name": "ДЖЕТПАК",
		"desc": "Реактивный рюкзак за спиной (в руках ничего нет). Зажми SPACE — взлёт, отпусти — плавный спуск.",
		"price": 400, "peak": 150, "upgrade": [250, 600], "max_level": 3,
		"perk": "Скорость подъёма +10% за уровень", "tag": "ПОЛЁТ",
	},
	{
		"id": "c4", "name": "C-4",
		"desc": "Заряд со скотчем, клавиатурой и мигающим диодом. ЛКМ — заложить, ПКМ — взорвать все. Теперь аккуратный: дом за пару раз не снесёт.",
		"price": 600, "peak": 300, "upgrade": [400, 900], "max_level": 3,
		"perk": "Радиус взрыва +12% за уровень", "tag": "ВЗРЫВЧАТКА",
	},
	{
		"id": "pistol", "name": "ПИСТОЛЕТ",
		"desc": "Компактный полуавтоматический пистолет. Точечно выбивает кубики, бьёт мебель и динамические обломки.",
		"price": 900, "peak": 500, "upgrade": [450, 1000], "max_level": 3,
		"perk": "Урон и пробитие +15% за уровень", "tag": "СТРЕЛЬБА",
	},
	{
		"id": "rpg", "name": "РПГ",
		"desc": "Ручной противотанковый гранатомёт. Ракета летит по прямой и взрывает цель: хороший урон по стене, но не весь дом.",
		"price": 1800, "peak": 900, "upgrade": [800, 1600], "max_level": 3,
		"perk": "Радиус взрыва +12% за уровень", "tag": "ТЯЖЁЛОЕ ОРУЖИЕ",
	},
	{
		"id": "laser", "name": "ЛАЗЕР",
		"desc": "Энергетическая пушка с голубым лучом. Пока зажата ЛКМ — режет воксели и мебель в точке попадания.",
		"price": 3000, "peak": 1500, "upgrade": [1200, 2400], "max_level": 3,
		"perk": "Толщина луча +15% за уровень", "tag": "ЭНЕРГООРУЖИЕ",
	},
	{
		"id": "chainsaw", "name": "БЕНЗОПИЛА",
		"desc": "Двуручная бензопила. Зажми ЛКМ — быстро перепиливает дерево, доски и мебель, но бетон и камень берёт с трудом.",
		"price": 1300, "peak": 700, "upgrade": [550, 1200], "max_level": 3,
		"perk": "Скорость и радиус пиления +12% за уровень", "tag": "ДЕРЕВО И МЕБЕЛЬ",
	},
	{
		"id": "jack", "name": "ГИДРАВЛИЧЕСКИЙ ДОМКРАТ",
		"desc": "Тяжёлый домкрат-разрушитель. ЛКМ — силовой удар: выбивает кусок стены и подбрасывает обломки вверх.",
		"price": 1600, "peak": 800, "upgrade": [650, 1400], "max_level": 3,
		"perk": "Радиус удара +14% за уровень", "tag": "СИЛОВОЙ УДАР",
	},
	{
		"id": "thermite", "name": "ТЕРМОРЕЗ",
		"desc": "Реактивная горелка на длинной рукояти. ЛКМ — прожигает отверстие в бетоне и поджигает всё вокруг.",
		"price": 2600, "peak": 1200, "upgrade": [1100, 2200], "max_level": 3,
		"perk": "Радиус прожига и жар +15% за уровень", "tag": "ОГОНЬ И МЕТАЛЛ",
	},
	{
		"id": "physicsgun", "name": "ФИЗ-ПУШКА",
		"desc": "Синяя пушка-манипулятор в духе Garry's Mod. Зажми ЛКМ на предмете (мебель, обломок, ящик, бак) или на машине — он притянется и повиснет перед тобой; веди мышью, чтобы переносить его (машина висит на луче и плавно следует за прицелом). Наведёшь луч на стену, пол или крышу — вырвет кусок кладки и превратит его в тяжёлый обломок. Отпусти ЛКМ — бросить (обломок раскалывается при ударе, машина падает на землю), ПКМ — заморозить или разморозить на месте.",
		"price": 2200, "peak": 1000, "upgrade": [900, 1800], "max_level": 3,
		"perk": "Дальность захвата и скорость переноса +10% за уровень", "tag": "ПЕРЕМЕЩЕНИЕ ПРЕДМЕТОВ",
	},
	{
		"id": "portal", "name": "ПОРТАЛЬНАЯ ПУШКА",
		"desc": "ЛКМ — синий портал на стене, полу или потолке, ПКМ — оранжевый. Войди в один портал — выйдешь из другого, сохранив скорость и направление полёта. Портал живёт, пока не выстрелишь в новое место.",
		"price": 3200, "peak": 1600, "upgrade": [1200, 2400], "max_level": 3,
		"perk": "Дальность выстрела и размер портала +8% за уровень", "tag": "ПОРТАЛЫ",
	},
	{
		"id": "crowbar", "name": "ЛОМ",
		"desc": "Стальной лом с загнутым гвоздодёром. Быстрые точные удары: легко вскрывает доски, кирпич и мебель, но бетон и камень берёт хуже кувалды.",
		"price": 150, "peak": 50, "upgrade": [150, 350], "max_level": 3,
		"perk": "Урон и радиус удара +12% за уровень", "tag": "БЛИЖНИЙ БОЙ",
	},
	{
		"id": "ak", "name": "АВТОМАТ КАЛАШНИКОВА",
		"desc": "Автомат с деревянным прикладом и изогнутым магазином. Зажми ЛКМ — ведёт очередь с отдачей и разбросом: пробивает стены и мебель, но каждую следующую пулю уводит вверх.",
		"price": 2800, "peak": 1400, "upgrade": [1100, 2200], "max_level": 3,
		"perk": "Урон выстрела +12% за уровень", "tag": "АВТОМАТИЧЕСКИЙ ОГОНЬ",
	},
	{
		"id": "grenade", "name": "ГРАНАТА",
		"desc": "ЛКМ — бросок гранаты с взрывателем на 2,3 секунды. Отскакивает от стен, пола и предметов, а затем взрывается: воронка в стенах, мебели и мощный импульс обломкам.",
		"price": 1200, "peak": 600, "upgrade": [500, 1100], "max_level": 3,
		"perk": "Радиус взрыва +10% за уровень", "tag": "ВЗРЫВЧАТКА",
	},
	{
		"id": "molotov", "name": "КОКТЕЙЛЬ МОЛОТОВА",
		"desc": "ЛКМ — бросить бутылку с зажигательной смесью. При ударе о стену, пол или предмет она разбивается и поджигает всё вокруг: дерево, обои, мебель и сухую траву.",
		"price": 1000, "peak": 500, "upgrade": [450, 1000], "max_level": 3,
		"perk": "Радиус поджога +12% за уровень", "tag": "ПОДЖОГ",
	},
	{
		"id": "jammer", "name": "ГЛУШИЛКА",
		"desc": "Портативный подавитель сигнала. ЛКМ — глушит эфир на 10 секунд: чат замолкает, активное задание доната сбрасывается (деньги за донат остаются), а лайнер VIBE-747 теряет управление и падает. Кулдаун — 180 секунд (меньше с прокачкой).",
		"price": 3000, "peak": 1700, "upgrade": [1300, 2600], "max_level": 3,
		"perk": "Кулдаун −20 секунд за уровень", "tag": "РАДИОПОДАВЛЕНИЕ",
	},
]

const STREAMERS := [
	{
		"id": "hero", "name": "ГЕРОЙ", "subtitle": "Обычный парень с VibeStream",
		"desc": "Начал с двух зрителей и вмятины в стене. Универсальный стример: 4 слота, зато каждый обвал и удар по стене собирают на 15% больше хайпа и зрителей.",
		"price": 0, "peak": 0, "speed_mult": 1.0, "jump_mult": 1.0, "donation_mult": 1.0,
		"slots": 4, "destruction_mult": 1.0, "voxel_hype_mult": 1.15, "collapse_mult": 1.15,
		"traits": ["СКОРОСТЬ ×1.0", "ПРЫЖОК ×1.0", "ДОНАТЫ ×1.0", "СЛОТОВ 4", "ХАЙП +15%"],
	},
	{
		"id": "tokha", "name": "ГРОМ", "subtitle": "Шоумен и балагур VibeStream",
		"desc": "Медленнее и прыгает ниже, зато донаты идут ×2, слотов под инструменты шесть, а разрушаемость выше. В чате — его фирменные приколы.",
		"price": 2500, "peak": 800, "speed_mult": 0.65, "jump_mult": 0.80, "donation_mult": 2.0,
		"slots": 6, "destruction_mult": 1.35,
		"traits": ["СКОРОСТЬ −35%", "ПРЫЖОК −20%", "ДОНАТЫ ×2", "СЛОТОВ 6", "РАЗРУШЕНИЕ +35%"],
	},
	{
		"id": "engineer", "name": "ИНЖЕНЕР", "subtitle": "Структурщик и мастер перевеса",
		# Уникальная механика: обвалы и перевес дают +60% хайпа и зрителей, взрывчатка слабее на 25%,
		# а обычное долбление стен ценит меньше. Пять слотов под инструменты.
		"desc": "Седой прораб с планом в руках: понимает, где у конструкции слабое место. Обрушения и перевес приносят ему куда больше хайпа и зрителей, но взрывчатка работает слабее, а от простого долбления стен он зевает.",
		"price": 3200, "peak": 1500, "speed_mult": 0.92, "jump_mult": 0.95, "donation_mult": 0.9,
		"slots": 5, "destruction_mult": 1.05,
		"explosive_mult": 0.75, "collapse_mult": 1.6, "voxel_hype_mult": 0.85,
		"traits": ["СКОРОСТЬ −8%", "ДОНАТЫ −10%", "СЛОТОВ 5", "ОБВАЛЫ +60%", "ВЗРЫВЧАТКА −25%", "СТЕНЫ −15% ХАЙПА"],
	},
	{
		"id": "clipper", "name": "КЛИПМЕЙКЕР", "subtitle": "Охотник за вирусными моментами",
		# Уникальная механика: каждый клип считается ×2 (и платит ×2), шкала клипов копится быстрее на 35%,
		# а первое разрушение каждого нового типа мебели за эфир сразу даёт клип. Прямой урон −15%.
		"desc": "Энергичный монтажёр с кольцевой лампой и телефоном на селфи-палке. Живёт ради вирусных моментов: клипы за эфир считаются вдвое, а первый разгром каждого нового типа мебели сразу улетает в нарезку. Зато донаты скромнее, а урон инструментов ниже.",
		"price": 2600, "peak": 1300, "speed_mult": 1.05, "jump_mult": 1.02, "donation_mult": 0.8,
		"slots": 5, "destruction_mult": 0.85,
		"clip_mult": 2.0, "clip_meter_mult": 1.35, "unique_prop_clip": true,
		"traits": ["СКОРОСТЬ +5%", "ДОНАТЫ −20%", "СЛОТОВ 5", "РАЗРУШЕНИЕ −15%", "КЛИПЫ ×2", "ПЕРВЫЙ ПРЕДМЕТ = КЛИП"],
	},
]

## Стример песочницы «Строитель»: не продаётся и не входит в STREAMERS (магазин/заказы его не видят).
## Доступен только в режиме SandBox; все характеристики задаются ползунками в песочнице.
const BUILDER_ID := "builder"
const BUILDER_CFG := {
	"id": "builder", "name": "СТРОИТЕЛЬ", "subtitle": "Режим песочницы",
	"desc": "Полностью белая фигура без лица в оранжевой каске. Носит все инструменты сразу — без ограничения слотов, все прокачаны до уровня 3/3. Характеристики настраиваются ползунками, в меню [I] можно включить noclip, изменить скорость времени и записать момент.",
	"price": 0, "peak": 0, "speed_mult": 1.0, "jump_mult": 1.0, "donation_mult": 1.0,
	"slots": 99, "destruction_mult": 1.0,
	"traits": ["ВСЕ ИНСТРУМЕНТЫ", "БЕЗ ЛИМИТА СЛОТОВ", "ПОЛЗУНКИ ХАРАКТЕРИСТИК", "NOCLIP", "ЗАПИСЬ МОМЕНТОВ"],
}

const START_MONEY := 150

var money := START_MONEY
var peak_online := 0
var owned_tools: Array[String] = ["hammer", "drill"]
var tool_levels: Dictionary = {}
var loadout: Array[String] = ["hammer", "drill"]
var owned_streamers: Array[String] = ["hero"]
var selected_streamer := "hero"
var selected_map := "house2"
var prologue_seen := false
var tutorial_done := false
var briefing_seen := false
var story_finished := false
var contract_results: Dictionary = {}
var upgrade_levels: Dictionary = {}
var leaderboard: Array = []
var records: Dictionary = {}
var daily_date := ""
var daily_stars := 0
var daily_best_payout := 0
var seen_scenes: Array = []
var achievements: Dictionary = {}
# Скины инструментов: полученные (кроме стартовых — они есть всегда), надетые (tool → skin_id) и статистика для условий.
var owned_skins: Array[String] = []
var equipped_skins: Dictionary = {}
var skin_stats: Dictionary = {"voxels_destroyed": 0, "donations_total": 0, "full_destroy": 0, "fast_time": {}}
var daily_login_date := ""
var secret_codes_used: Array = []
var settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)


static func tool_cfg(id: String) -> Dictionary:
	for t in TOOLS:
		if str(t["id"]) == id:
			return t
	return TOOLS[0]


static func streamer_cfg(id: String) -> Dictionary:
	if id == BUILDER_ID:
		return BUILDER_CFG
	for s in STREAMERS:
		if str(s["id"]) == id:
			return s
	return STREAMERS[0]


static func all_tool_ids() -> Array[String]:
	var out: Array[String] = []
	for t in TOOLS:
		out.append(str(t["id"]))
	return out


static func tool_name(id: String) -> String:
	return str(tool_cfg(id).get("name", id))


static func fresh_story() -> ProfileData:
	var p := ProfileData.new()
	p.money = START_MONEY
	p.peak_online = 0
	p.owned_tools = ["hammer", "drill"]
	p.tool_levels = {}
	p.loadout = ["hammer", "drill"]
	p.owned_streamers = ["hero"]
	p.selected_streamer = "hero"
	p.selected_map = "house2"
	p.prologue_seen = false
	p.tutorial_done = false
	p.briefing_seen = false
	p.story_finished = false
	p.contract_results = {}
	p.seen_scenes = []
	p.achievements = {}
	p.owned_skins = []
	p.equipped_skins = {}
	p.skin_stats = {"voxels_destroyed": 0, "donations_total": 0, "full_destroy": 0, "fast_time": {}}
	p.daily_login_date = ""
	p.secret_codes_used = []
	p.settings = DEFAULT_SETTINGS.duplicate(true)
	return p


## Профиль для старых dev-автотестов: всё куплено, онлайн и деньги большие,
## стартовый лоадаут совпадает с прежними слотами 1–4 (кувалда, дрель, джетпак, C-4).
static func test_profile() -> ProfileData:
	var p := ProfileData.new()
	p.money = 99999
	p.peak_online = 5000
	p.owned_tools = all_tool_ids()
	p.tool_levels = {}
	p.loadout = ["hammer", "drill", "jetpack", "c4"]
	p.owned_streamers = ["hero", "tokha"]
	p.selected_streamer = "hero"
	p.selected_map = "house2"
	p.prologue_seen = true
	p.tutorial_done = true
	p.briefing_seen = true
	p.story_finished = false
	return p


static func story_start_profile_only_prologue_seen() -> ProfileData:
	var p := fresh_story()
	p.prologue_seen = true
	return p


# ------------------------------------------------------------------ Сериализация

func to_dict() -> Dictionary:
	return {
		"money": money,
		"peak_online": peak_online,
		"owned_tools": Array(owned_tools),
		"tool_levels": tool_levels.duplicate(true),
		"loadout": Array(loadout),
		"owned_streamers": Array(owned_streamers),
		"selected_streamer": selected_streamer,
		"selected_map": selected_map,
		"prologue_seen": prologue_seen,
		"tutorial_done": tutorial_done,
		"briefing_seen": briefing_seen,
		"story_finished": story_finished,
		"contract_results": contract_results.duplicate(true),
		"upgrade_levels": upgrade_levels.duplicate(true),
		"leaderboard": leaderboard.duplicate(true),
		"records": records.duplicate(true),
		"daily_date": daily_date,
		"daily_stars": daily_stars,
		"daily_best_payout": daily_best_payout,
		"seen_scenes": seen_scenes.duplicate(),
		"achievements": achievements.duplicate(true),
		"owned_skins": Array(owned_skins),
		"equipped_skins": equipped_skins.duplicate(true),
		"skin_stats": skin_stats.duplicate(true),
		"daily_login_date": daily_login_date,
		"secret_codes_used": secret_codes_used.duplicate(),
		"settings": settings.duplicate(true),
		"save_version": SAVE_VERSION,
	}


func from_dict(d: Dictionary) -> void:
	money = maxi(0, int(d.get("money", START_MONEY)))
	peak_online = maxi(0, int(d.get("peak_online", 0)))
	owned_tools = []
	for id in d.get("owned_tools", ["hammer", "drill"]):
		var sid := str(id)
		if _is_tool_id(sid) and not owned_tools.has(sid):
			owned_tools.append(sid)
	for st in ["hammer", "drill"]:
		if not owned_tools.has(st):
			owned_tools.append(st)
	tool_levels = {}
	var tl: Dictionary = d.get("tool_levels", {})
	for k in tl.keys():
		var sid2 := str(k)
		if owned_tools.has(sid2):
			tool_levels[sid2] = clampi(int(tl[k]), 1, int(tool_cfg(sid2)["max_level"]))
	loadout = []
	for id2 in d.get("loadout", ["hammer", "drill"]):
		var sid3 := str(id2)
		if owned_tools.has(sid3) and not loadout.has(sid3):
			loadout.append(sid3)
	owned_streamers = []
	for sid4 in d.get("owned_streamers", ["hero"]):
		var s := str(sid4)
		if _is_streamer_id(s) and not owned_streamers.has(s):
			owned_streamers.append(s)
	if not owned_streamers.has("hero"):
		owned_streamers.append("hero")
	selected_streamer = str(d.get("selected_streamer", "hero"))
	if not owned_streamers.has(selected_streamer):
		selected_streamer = "hero"
	var sm := str(d.get("selected_map", "house2"))
	selected_map = sm if ORDER_IDS.has(sm) else "house2"
	if not is_order_unlocked(selected_map):
		selected_map = "house2"
	prologue_seen = bool(d.get("prologue_seen", true))
	tutorial_done = bool(d.get("tutorial_done", true))
	# Старые сохранения не знают о брифинге — не показываем его повторно.
	briefing_seen = bool(d.get("briefing_seen", true))
	story_finished = bool(d.get("story_finished", false))
	contract_results = {}
	var cr: Dictionary = d.get("contract_results", {})
	for k in cr.keys():
		var cid := str(k)
		if CONTRACTS.has(cid) and typeof(cr[k]) == TYPE_DICTIONARY:
			var r: Dictionary = cr[k]
			contract_results[cid] = {
				"stars": clampi(int(r.get("stars", 0)), 0, 3),
				"clears": maxi(0, int(r.get("clears", 0))),
				"best_payout": maxi(0, int(r.get("best_payout", 0))),
			}
	upgrade_levels = {}
	var ul: Dictionary = d.get("upgrade_levels", {})
	for k3 in ul.keys():
		var uid := str(k3)
		if not upgrade_cfg(uid).is_empty():
			var lv := clampi(int(ul[k3]), 0, int(upgrade_cfg(uid).get("max_level", 3)))
			if lv > 0:
				upgrade_levels[uid] = lv
	leaderboard = []
	for e in d.get("leaderboard", []):
		if typeof(e) == TYPE_DICTIONARY:
			leaderboard.append({
				"map_id": str(e.get("map_id", "house2")),
				"mode": str(e.get("mode", "contract")),
				"stars": clampi(int(e.get("stars", 0)), 0, 3),
				"payout": maxi(0, int(e.get("payout", 0))),
				"peak": maxi(0, int(e.get("peak", 0))),
				"time": maxf(0.0, float(e.get("time", 0.0))),
				"date": str(e.get("date", "")),
			})
	if leaderboard.size() > 30:
		leaderboard = leaderboard.slice(leaderboard.size() - 30)
	records = {}
	var rec: Dictionary = d.get("records", {})
	for k4 in rec.keys():
		var rid := str(k4)
		if typeof(rec[k4]) == TYPE_DICTIONARY:
			var rr: Dictionary = rec[k4]
			records[rid] = {
				"peak": maxi(0, int(rr.get("peak", 0))),
				"payout": maxi(0, int(rr.get("payout", 0))),
				"stars": clampi(int(rr.get("stars", 0)), 0, 3),
				"time": maxf(0.0, float(rr.get("time", 0.0))),
			}
	daily_date = str(d.get("daily_date", ""))
	daily_stars = clampi(int(d.get("daily_stars", 0)), 0, 3)
	daily_best_payout = maxi(0, int(d.get("daily_best_payout", 0)))
	seen_scenes = []
	var ss = d.get("seen_scenes", [])
	if ss is Array:
		for sc in ss:
			var sid := str(sc)
			if StoryData.has_scene(sid) and not seen_scenes.has(sid):
				seen_scenes.append(sid)
	achievements = {}
	var ach = d.get("achievements", {})
	if ach is Dictionary:
		for aid in ach.keys():
			var ak := str(aid)
			if not Achievements.cfg(ak).is_empty():
				achievements[ak] = str(ach[aid])
	settings = DEFAULT_SETTINGS.duplicate(true)
	var st = d.get("settings", {})
	if not (st is Dictionary):
		st = {}
	for k2 in DEFAULT_SETTINGS.keys():
		if st.has(k2):
			var dv = DEFAULT_SETTINGS[k2]
			var sv = st[k2]
			if typeof(dv) == TYPE_BOOL:
				settings[k2] = bool(sv)
			elif typeof(dv) == TYPE_INT:
				settings[k2] = int(sv)
			elif typeof(dv) == TYPE_FLOAT:
				settings[k2] = float(sv)
			elif typeof(dv) == TYPE_STRING:
				settings[k2] = str(sv)
			elif typeof(dv) == TYPE_DICTIONARY:
				settings[k2] = (sv as Dictionary).duplicate(true) if sv is Dictionary else {}
	settings["sensitivity"] = clampf(float(settings["sensitivity"]), 0.2, 3.0)
	settings["fov"] = clampf(float(settings["fov"]), 60.0, 105.0)
	settings["music"] = clampf(float(settings["music"]), 0.0, 1.0)
	settings["sfx"] = clampf(float(settings["sfx"]), 0.0, 1.0)
	settings["master"] = clampf(float(settings["master"]), 0.0, 1.0)
	settings["ui_scale"] = clampf(float(settings["ui_scale"]), 0.8, 1.3)
	settings["graphics"] = clampi(int(settings["graphics"]), 0, 3)
	settings["window_mode"] = clampi(int(settings["window_mode"]), 0, 2)
	if not RESOLUTIONS.has(str(settings["resolution"])):
		settings["resolution"] = "1280x720"
	settings["vsync"] = bool(settings["vsync"])
	settings["camera_shake"] = bool(settings["camera_shake"])
	settings["head_bob"] = bool(settings["head_bob"])
	settings["crosshair_style"] = clampi(int(settings["crosshair_style"]), 0, 2)
	settings["crosshair_color"] = clampi(int(settings["crosshair_color"]), 0, 4)
	settings["crosshair_size"] = clampf(float(settings["crosshair_size"]), 0.6, 1.6)
	settings["colorblind"] = clampi(int(settings["colorblind"]), 0, 3)
	if str(settings["language"]) != "en":
		settings["language"] = "ru"
	settings["gamepad_sensitivity"] = clampf(float(settings["gamepad_sensitivity"]), 0.2, 3.0)
	# Оставляем только известные действия с корректными биндами.
	var clean_bindings: Dictionary = {}
	var raw_bindings = settings.get("bindings", {})
	if raw_bindings is Dictionary:
		for bid in raw_bindings.keys():
			var bk := str(bid)
			if InputSetup.action_cfg(bk).is_empty():
				continue
			var bv = raw_bindings[bid]
			if bv is Dictionary and InputSetup._valid_binding(bv):
				clean_bindings[bk] = {"t": str(bv.get("t", "")), "k": int(bv.get("k", 0)), "b": int(bv.get("b", 0))}
				if str(bv.get("t", "")) == "mouse":
					clean_bindings[bk].erase("k")
				else:
					clean_bindings[bk].erase("b")
	settings["bindings"] = clean_bindings
	# --- Скины: полученные, надетые, статистика условий (старые сохранения получают пустые значения).
	owned_skins = []
	var osk = d.get("owned_skins", [])
	if osk is Array:
		for sid_any in osk:
			var sk_id := str(sid_any)
			if ToolSkins.is_valid(sk_id) and not ToolSkins.is_starter(sk_id) and not owned_skins.has(sk_id):
				owned_skins.append(sk_id)
	equipped_skins = {}
	var esk = d.get("equipped_skins", {})
	if esk is Dictionary:
		for tid_any in esk.keys():
			var tid_sk := str(tid_any)
			var sk2 := str(esk[tid_any])
			if ToolSkins.is_valid(sk2) and str(ToolSkins.skin(sk2).get("tool", "")) == tid_sk and owns_skin(sk2):
				if sk2 != ToolSkins.starter_id(tid_sk):
					equipped_skins[tid_sk] = sk2
	skin_stats = {"voxels_destroyed": 0, "donations_total": 0, "full_destroy": 0, "fast_time": {}}
	var sst = d.get("skin_stats", {})
	if sst is Dictionary:
		skin_stats["voxels_destroyed"] = maxi(0, int(sst.get("voxels_destroyed", 0)))
		skin_stats["donations_total"] = maxi(0, int(sst.get("donations_total", 0)))
		skin_stats["full_destroy"] = maxi(0, int(sst.get("full_destroy", 0)))
		var ft_in = sst.get("fast_time", {})
		if ft_in is Dictionary:
			var ft_out: Dictionary = {}
			for fm in ft_in.keys():
				var fmid := str(fm)
				var fsec := float(ft_in[fm])
				if fsec > 0.0:
					ft_out[fmid] = fsec
			skin_stats["fast_time"] = ft_out
	daily_login_date = str(d.get("daily_login_date", ""))
	secret_codes_used = []
	var scu = d.get("secret_codes_used", [])
	if scu is Array:
		for code_any in scu:
			var cstr := str(code_any).to_upper()
			if ToolSkins.CODES.has(cstr) and not secret_codes_used.has(cstr):
				secret_codes_used.append(cstr)
	ensure_loadout_valid()


## Полная таблица биндов: дефолты, поверх них — сохранённые в профиле переназначения.
func get_bindings() -> Dictionary:
	var out: Dictionary = InputSetup.default_bindings()
	var saved = settings.get("bindings", {})
	if saved is Dictionary:
		for bid in saved.keys():
			var bk := str(bid)
			var bv = saved[bid]
			if out.has(bk) and bv is Dictionary and InputSetup._valid_binding(bv):
				out[bk] = bv
	return out


func has_scene(id: String) -> bool:
	return seen_scenes.has(id)


func mark_scene_seen(id: String) -> void:
	if StoryData.has_scene(id) and not seen_scenes.has(id):
		seen_scenes.append(id)


## Атомарная запись: пишем во временный файл, предыдущее сохранение уходит в .bak, затем rename.
func save_to_disk(path: String = SAVE_PATH) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	var da := DirAccess.open(path.get_base_dir())
	if da == null:
		return false
	if FileAccess.file_exists(path):
		if da.file_exists(path + ".bak"):
			da.remove(path + ".bak")
		da.copy(path, path + ".bak")
	var err := da.rename(tmp, path)
	if err != OK:
		# Запасной путь: прямая запись, если rename не поддерживается файловой системой.
		var f2 := FileAccess.open(path, FileAccess.WRITE)
		if f2 == null:
			return false
		f2.store_string(JSON.stringify(to_dict(), "\t"))
		f2.close()
	return true


func _read_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


## Загрузка с резервной копией: при повреждённом основном файле читаем .bak и восстанавливаем его.
func load_from_disk(path: String = SAVE_PATH) -> bool:
	var loaded := _read_dict(path)
	if loaded.is_empty() and FileAccess.file_exists(path):
		var backup := _read_dict(path + ".bak")
		if not backup.is_empty():
			from_dict(backup)
			save_to_disk(path)
			return true
	if loaded.is_empty():
		return false
	from_dict(loaded)
	return true


static func _is_tool_id(id: String) -> bool:
	for t in TOOLS:
		if str(t["id"]) == id:
			return true
	return false


static func _is_streamer_id(id: String) -> bool:
	for s in STREAMERS:
		if str(s["id"]) == id:
			return true
	return false


# ------------------------------------------------------------------ Заказы

static func contract_cfg(id: String) -> Dictionary:
	if CONTRACTS.has(id):
		return CONTRACTS[id]
	return {
		"title": "СТРИМ", "client": "Заказчик", "brief": "Разрушь здание и не потеряй бойца.",
		"goal_progress": 35.0, "goal_viewers": 200, "goal_tasks": 2, "par_time": 240.0,
		"payout": 250, "star_step": 0.35, "clip_bonus": 25,
	}


## Особое условие заказа (необязательное): {"type","title","desc","target"} или {}.
static func contract_special(id: String) -> Dictionary:
	var cc := contract_cfg(id)
	var sp = cc.get("special", null)
	if sp is Dictionary:
		return sp
	return {}


func is_order_unlocked(id: String) -> bool:
	if not ORDER_IDS.has(id):
		return false
	if peak_online >= int(ORDER_PEAKS.get(id, 0)):
		return true
	# Контракт также открывается после успешного закрытия предыдущего заказа.
	var idx := ORDER_IDS.find(id)
	if idx > 0:
		var prev := str(ORDER_IDS[idx - 1])
		if contract_best_stars(prev) >= 1:
			return true
	return false


func contract_best_stars(id: String) -> int:
	if not contract_results.has(id):
		return 0
	return int((contract_results[id] as Dictionary).get("stars", 0))


func contract_clears(id: String) -> int:
	if not contract_results.has(id):
		return 0
	return int((contract_results[id] as Dictionary).get("clears", 0))


func contract_best_payout(id: String) -> int:
	if not contract_results.has(id):
		return 0
	return int((contract_results[id] as Dictionary).get("best_payout", 0))


func record_contract_result(id: String, stars: int, payout: int) -> void:
	if not CONTRACTS.has(id) or stars <= 0:
		return
	var cur: Dictionary = contract_results.get(id, {"stars": 0, "clears": 0, "best_payout": 0})
	cur["stars"] = maxi(int(cur.get("stars", 0)), clampi(stars, 0, 3))
	cur["clears"] = int(cur.get("clears", 0)) + 1
	cur["best_payout"] = maxi(int(cur.get("best_payout", 0)), maxi(0, payout))
	contract_results[id] = cur


func total_contract_stars() -> int:
	var n := 0
	for id in ORDER_IDS:
		n += contract_best_stars(str(id))
	return n


func unlocked_order_count() -> int:
	var n := 0
	for id in ORDER_IDS:
		if is_order_unlocked(str(id)):
			n += 1
	return n


func order_peak(id: String) -> int:
	return int(ORDER_PEAKS.get(id, 0))


# ------------------------------------------------------------------ Улучшения канала

static func upgrade_cfg(id: String) -> Dictionary:
	for u in UPGRADES:
		if str(u["id"]) == id:
			return u
	return {}


func upgrade_level(id: String) -> int:
	return clampi(int(upgrade_levels.get(id, 0)), 0, int(upgrade_cfg(id).get("max_level", 3)))


func next_channel_upgrade_cost(id: String) -> int:
	var cfg := upgrade_cfg(id)
	if cfg.is_empty():
		return -1
	var lvl := upgrade_level(id)
	var costs: Array = cfg.get("costs", [])
	if lvl >= int(cfg.get("max_level", 3)) or lvl >= costs.size():
		return -1
	return int(costs[lvl])


func buy_channel_upgrade(id: String) -> bool:
	var cost := next_channel_upgrade_cost(id)
	if cost < 0 or money < cost:
		return false
	money -= cost
	upgrade_levels[id] = upgrade_level(id) + 1
	return true


## Суммарный бонус улучшения: per_level × уровень (например, 0.10 × 2 = 0.20).
func upgrade_effect(id: String) -> float:
	var cfg := upgrade_cfg(id)
	if cfg.is_empty():
		return 0.0
	return float(cfg.get("per_level", 0.0)) * float(upgrade_level(id))


func donation_boost_mult() -> float:
	return 1.0 + upgrade_effect("donation_boost")


func promotion_mult() -> float:
	return 1.0 + upgrade_effect("promotion")


func clip_editor_mult() -> float:
	return 1.0 + upgrade_effect("clip_editor")


func insurance_rate() -> float:
	return upgrade_effect("insurance")


func ad_boost_mult() -> float:
	return 1.0 + upgrade_effect("ad_boost")


# ------------------------------------------------------------------ Рекорды, лидерборд, ежедневный контракт

func map_record(id: String) -> Dictionary:
	if not records.has(id):
		return {"peak": 0, "payout": 0, "stars": 0, "time": 0.0}
	return records[id]


func record_leaderboard(entry: Dictionary) -> void:
	leaderboard.append({
		"map_id": str(entry.get("map_id", "house2")),
		"mode": str(entry.get("mode", "contract")),
		"stars": clampi(int(entry.get("stars", 0)), 0, 3),
		"payout": maxi(0, int(entry.get("payout", 0))),
		"peak": maxi(0, int(entry.get("peak", 0))),
		"time": maxf(0.0, float(entry.get("time", 0.0))),
		"date": str(entry.get("date", "")),
	})
	leaderboard.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("payout", 0)) != int(b.get("payout", 0)):
			return int(a.get("payout", 0)) > int(b.get("payout", 0))
		return int(a.get("stars", 0)) > int(b.get("stars", 0)))
	if leaderboard.size() > 30:
		leaderboard.resize(30)


func update_record(id: String, stars: int, payout: int, peak: int, time_s: float) -> void:
	var cur := map_record(id).duplicate()
	cur["peak"] = maxi(int(cur.get("peak", 0)), peak)
	cur["payout"] = maxi(int(cur.get("payout", 0)), payout)
	cur["stars"] = maxi(int(cur.get("stars", 0)), clampi(stars, 0, 3))
	if stars >= 1 and (float(cur.get("time", 0.0)) <= 0.0 or time_s < float(cur.get("time", 0.0))):
		cur["time"] = time_s
	records[id] = cur


static func today_string() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.get("year", 2026)), int(d.get("month", 1)), int(d.get("day", 1))]


## Индекс ежедневного заказа/модификатора (стабилен в течение дня).
static func daily_index() -> int:
	var date_s := today_string()
	var h := 0
	for i in date_s.length():
		h = (h * 31 + date_s.unicode_at(i)) & 0x7fffffff
	return h


func daily_record_today(stars: int, payout: int) -> void:
	var t := today_string()
	if daily_date != t:
		daily_date = t
		daily_stars = 0
		daily_best_payout = 0
	daily_stars = maxi(daily_stars, clampi(stars, 0, 3))
	daily_best_payout = maxi(daily_best_payout, payout)


# ------------------------------------------------------------------ Магазин и лоадаут

func owned_streamer_cfg() -> Dictionary:
	return streamer_cfg(selected_streamer)


func slots() -> int:
	return int(owned_streamer_cfg().get("slots", 4))


func donation_mult() -> float:
	return float(owned_streamer_cfg().get("donation_mult", 1.0))


func is_tool_unlocked(id: String) -> bool:
	return peak_online >= int(tool_cfg(id).get("peak", 0))


func is_tool_owned(id: String) -> bool:
	return owned_tools.has(id)


func is_streamer_unlocked(id: String) -> bool:
	return peak_online >= int(streamer_cfg(id).get("peak", 0))


func is_streamer_owned(id: String) -> bool:
	return owned_streamers.has(id)


func tool_level(id: String) -> int:
	return clampi(int(tool_levels.get(id, 1)), 1, int(tool_cfg(id).get("max_level", 3)))


func next_upgrade_cost(id: String) -> int:
	var cfg := tool_cfg(id)
	var lvl := tool_level(id)
	var costs: Array = cfg.get("upgrade", [])
	if lvl >= int(cfg.get("max_level", 3)) or lvl - 1 >= costs.size():
		return -1
	return int(costs[lvl - 1])


func buy_tool(id: String) -> bool:
	if not _is_tool_id(id) or owned_tools.has(id) or not is_tool_unlocked(id):
		return false
	var price := int(tool_cfg(id).get("price", 0))
	if money < price:
		return false
	money -= price
	owned_tools.append(id)
	tool_levels[id] = 1
	# В магазине всего две кнопки (купить/прокачать), поэтому купленный инструмент сам встаёт в слот:
	# в свободный, а если слотов нет — вытесняет самый старый из надетых.
	if not loadout.has(id):
		if loadout.size() >= slots():
			loadout.pop_front()
		loadout.append(id)
	return true


func upgrade_tool(id: String) -> bool:
	if not owned_tools.has(id):
		return false
	var cost := next_upgrade_cost(id)
	if cost < 0 or money < cost:
		return false
	money -= cost
	tool_levels[id] = tool_level(id) + 1
	return true


func buy_streamer(id: String) -> bool:
	if not _is_streamer_id(id) or owned_streamers.has(id) or not is_streamer_unlocked(id):
		return false
	var price := int(streamer_cfg(id).get("price", 0))
	if money < price:
		return false
	money -= price
	owned_streamers.append(id)
	return true


func select_streamer(id: String) -> bool:
	if not owned_streamers.has(id) or not _is_streamer_id(id):
		return false
	selected_streamer = id
	ensure_loadout_valid()
	return true


func is_equipped(id: String) -> bool:
	return loadout.has(id)


## Возвращает "equipped" / "unequipped" / "" (нельзя: не куплен, слоты заняты или это последний инструмент).
func toggle_equip(id: String) -> String:
	if not owned_tools.has(id):
		return ""
	if loadout.has(id):
		if loadout.size() <= 1:
			return ""
		loadout.erase(id)
		return "unequipped"
	if loadout.size() >= slots():
		return ""
	loadout.append(id)
	return "equipped"


func ensure_loadout_valid() -> void:
	# Лоадаут = до `slots()` купленных инструментов: сначала уже надетые (в их порядке),
	# затем остальные купленные — чтобы при переходе на Грома (6 слотов) автоматически
	# подхватывались дополнительные инструменты, а при возврате к герою лишние убирались.
	var limit := slots()
	var clean: Array[String] = []
	for id in loadout:
		if owned_tools.has(id) and not clean.has(id) and clean.size() < limit:
			clean.append(id)
	for id in owned_tools:
		if clean.size() >= limit:
			break
		if not clean.has(id):
			clean.append(id)
	if clean.is_empty():
		for st in ["hammer", "drill"]:
			if owned_tools.has(st):
				clean.append(st)
				break
		if clean.is_empty() and not owned_tools.is_empty():
			clean.append(owned_tools[0])
	loadout = clean


func record_peak(v: int) -> void:
	if v > peak_online:
		peak_online = v


# ====================================================================== СКИНЫ ИНСТРУМЕНТОВ

## Владеет ли игрок скином (стартовая классика есть всегда, остальные — из owned_skins).
func owns_skin(skin_id: String) -> bool:
	if not ToolSkins.is_valid(skin_id):
		return false
	if ToolSkins.is_starter(skin_id):
		return true
	return owned_skins.has(skin_id)


## Выдать скин (если ещё не получен). Возвращает true, если скин новый.
func grant_skin(skin_id: String) -> bool:
	if not ToolSkins.is_valid(skin_id) or owns_skin(skin_id):
		return false
	owned_skins.append(skin_id)
	return true


## Надетый скин инструмента (недоступный или чужой заменяется классикой).
func equipped_skin(tool_id: String) -> String:
	var sid := str(equipped_skins.get(tool_id, ""))
	if sid != "" and owns_skin(sid) and str(ToolSkins.skin(sid).get("tool", "")) == tool_id:
		return sid
	return ToolSkins.starter_id(tool_id)


## Надеть полученный скин на его инструмент.
func equip_skin(skin_id: String) -> bool:
	if not owns_skin(skin_id):
		return false
	var sd := ToolSkins.skin(skin_id)
	var tool_id := str(sd.get("tool", ""))
	if tool_id == "" or not _is_tool_id(tool_id):
		return false
	if skin_id == ToolSkins.starter_id(tool_id):
		equipped_skins.erase(tool_id)
	else:
		equipped_skins[tool_id] = skin_id
	return true


## Все надетые скины: {tool_id: skin_id} (для ToolView/игрока).
func active_skins() -> Dictionary:
	var out: Dictionary = {}
	for tid in all_tool_ids():
		out[tid] = equipped_skin(tid)
	return out


## Можно ли купить редкий скин (нужен купленный инструмент и достаточно денег).
func can_buy_skin(skin_id: String) -> bool:
	if owns_skin(skin_id):
		return false
	var sd := ToolSkins.skin(skin_id)
	if sd.is_empty():
		return false
	var u: Dictionary = sd.get("unlock", {})
	if str(u.get("kind", "")) != "money":
		return false
	if not is_tool_owned(str(sd.get("tool", ""))):
		return false
	return money >= int(u.get("price", 0))


## Покупка редкого скина за игровую валюту.
func buy_skin(skin_id: String) -> bool:
	if not can_buy_skin(skin_id):
		return false
	var u: Dictionary = ToolSkins.skin(skin_id).get("unlock", {})
	money -= int(u.get("price", 0))
	owned_skins.append(skin_id)
	return true


## Обычный «праздничный» скин за просмотр рекламы (или полученный за ежедневный вход).
func grant_ad_skin(skin_id: String) -> bool:
	var sd := ToolSkins.skin(skin_id)
	if sd.is_empty() or str(sd.get("unlock", {}).get("kind", "")) != "ad":
		return false
	return grant_skin(skin_id)


## Ввод секретного кода: возвращает id выданного скина или "" (код не найден / уже использован).
func redeem_skin_code(raw: String) -> String:
	var code := ToolSkins.normalize_code(raw)
	if code == "" or not ToolSkins.CODES.has(code):
		return ""
	var sid := str(ToolSkins.CODES[code])
	if owns_skin(sid):
		return ""
	owned_skins.append(sid)
	if not secret_codes_used.has(code):
		secret_codes_used.append(code)
	return sid


## Ежедневный вход: случайный ещё не полученный обычный «праздничный» скин любого инструмента;
## если все такие скины уже собраны — $150. Пустой словарь, если сегодня награда уже получена.
func claim_daily_login() -> Dictionary:
	var today := today_string()
	if daily_login_date == today:
		return {}
	daily_login_date = today
	var pool: Array = []
	for s in ToolSkins.all_skins():
		if str(s.get("kind", "")) == "festive" and not owned_skins.has(str(s["id"])):
			pool.append(str(s["id"]))
	if not pool.is_empty():
		pool.sort()
		var pick := str(pool[posmod(hash(today), pool.size())])
		owned_skins.append(pick)
		return {"type": "skin", "skin": pick}
	money += 150
	return {"type": "money", "amount": 150}


## Проверка всех скинов, открывающихся по условиям (эпические/легендарные за заказы, достижения,
## сюжет, 0% разрушения, пик онлайна, время). Возвращает id только что полученных скинов.
func check_skin_unlocks() -> Array:
	var gained: Array = []
	for s in ToolSkins.all_skins():
		var sid := str(s["id"])
		if owns_skin(sid):
			continue
		var u: Dictionary = s.get("unlock", {})
		var kind := str(u.get("kind", ""))
		if kind == "cond" and ToolSkins.cond_met(self, str(u.get("cond", ""))):
			owned_skins.append(sid)
			gained.append(sid)
		elif kind == "money":
			var alt: Dictionary = u.get("alt", {})
			if not alt.is_empty() and str(alt.get("kind", "")) == "cond" and ToolSkins.cond_met(self, str(alt.get("cond", ""))):
				owned_skins.append(sid)
				gained.append(sid)
	return gained


# --- Статистика для условий скинов ---

func skin_stat(key: String, default_val = 0):
	return skin_stats.get(key, default_val)


func add_skin_stat(key: String, amount: int) -> void:
	skin_stats[key] = maxi(0, int(skin_stats.get(key, 0)) + amount)


## Лучшее (минимальное) время закрытия контракта на карте — для условия «быстрее 2 минут».
func record_fast_time(map_id: String, seconds: float) -> void:
	if seconds <= 0.0 or map_id == "":
		return
	var ft: Dictionary = skin_stats.get("fast_time", {})
	if not (ft is Dictionary):
		ft = {}
	var prev := float(ft.get(map_id, 0.0))
	if prev <= 0.0 or seconds < prev:
		ft[map_id] = snappedf(seconds, 0.1)
	skin_stats["fast_time"] = ft


func mark_full_destroy() -> void:
	skin_stats["full_destroy"] = maxi(1, int(skin_stats.get("full_destroy", 0)))
