class_name ToolSkins
extends RefCounted
## Скины инструментов: 5 скинов на каждый из 18 инструментов (2 обычных, редкий, эпический, легендарный).
## Редкости: ОБЫЧНЫЙ — раскраска; РЕДКИЙ — раскраска + небольшие накладки на модель;
## ЭПИЧЕСКИЙ — раскраска, накладки, свечение и парящие искры; ЛЕГЕНДАРНЫЙ — то же плюс особая механика в player.gd.
## Скины задаются данными: палитра (3 цвета) + воксельные накладки (ADDONS) + условие получения (unlock).
## Здесь же — проверка условий, тексты статусов, коды секретных скинов и палитры для ToolVox.

const RARITY_COMMON := 0
const RARITY_RARE := 1
const RARITY_EPIC := 2
const RARITY_LEGENDARY := 3

const RARITIES := [
	{"id": "common", "name": "ОБЫЧНЫЙ", "color": Color("#b9c6dc"), "glow": Color("#d7e4ff")},
	{"id": "rare", "name": "РЕДКИЙ", "color": Color("#4aa8ff"), "glow": Color("#7fd4ff")},
	{"id": "epic", "name": "ЭПИЧЕСКИЙ", "color": Color("#b46bff"), "glow": Color("#d898ff")},
	{"id": "legendary", "name": "ЛЕГЕНДАРНЫЙ", "color": Color("#ffb31f"), "glow": Color("#ffd45a")},
]

## Порядок скинов у инструмента: классика (стартовый обычный), праздничный (обычный за рекламу/ежедневный вход),
## редкий (за деньги или достижение), эпический (сложное условие), легендарный (код / сюжет / 0% / пик).
const SEQUENCE := ["classic", "festive", "rare", "epic", "legend"]

## Секретные коды легендарных скинов (вводятся в магазине скинов, регистр не важен).
const CODES := {
	"THOR": "hammer_legend", "MJOLNIR": "mallet_legend", "HYPER": "jetpack_legend",
	"ANTIMATTER": "c4_legend", "STORM": "pistol_legend", "SUNBURN": "rpg_legend",
	"EXCALIBUR": "chainsaw_legend", "PHOENIX": "thermite_legend", "GRAVITON": "physicsgun_legend",
	"INFINITE": "portal_legend", "HERACLES": "crowbar_legend", "DRAGON": "ak_legend",
	"HOLY": "grenade_legend", "GREEK": "molotov_legend", "JAMMER": "jammer_legend",
}

## Русская раскладка ЙЦУКЕН и соответствующие ей латинские клавиши QWERTY (для ввода кодов без переключения языка).
const RU_KEYS := "ЙЦУКЕНГШЩЗХЪФЫВАПРОЛДЖЭЯЧСМИТЬБЮЁ"
const EN_KEYS := "QWERTYUIOP[]ASDFGHJKL;'ZXCVBNM,.`"


## Приводит введённый код к виду для поиска: верхний регистр, обрезка пробелов и перевод букв,
## набранных в русской раскладке (например, «ЕРЩК» → «THOR»).
static func normalize_code(raw: String) -> String:
	var s := raw.strip_edges().to_upper()
	var out := ""
	for i in s.length():
		var ch := s[i]
		var idx := RU_KEYS.find(ch)
		if idx >= 0 and idx < EN_KEYS.length():
			out += EN_KEYS[idx]
		elif ch != " " and ch != "-" and ch != "_":
			out += ch
	return out


## Инструменты в том же порядке, что и в каталоге магазина (ProfileData.TOOLS).
const TOOL_IDS := ["hammer", "drill", "mallet", "jetpack", "c4", "pistol", "rpg", "laser", "chainsaw", "jack", "thermite", "physicsgun", "portal", "crowbar", "ak", "grenade", "molotov", "jammer"]
const ORDER_IDS := ["house2", "house3", "manor", "office", "warehouse", "factory", "tower", "boeing"]


## Число с пробелами-разделителями тысяч (без зависимости от UITheme).
static func fmt_money(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out


## Названия карт для условий «3★ за заказ» и «быстрее 2 минут».
const MAP_NAMES := {
	"house2": "ДВУХЭТАЖНЫЙ ДОМ", "house3": "ХРУЩЁВКА", "manor": "ОТЕЛЬ «ГРАНД»",
	"office": "ОФИС VIBESTREAM", "warehouse": "СКЛАД НА СВАЯХ", "factory": "ЗАВОД «ГУДРОН»",
	"tower": "БАШНЯ VIBESTREAM", "boeing": "РЕЙС VIBE-747",
}

## Темы оформления: [название, основной цвет, акцент, свечение] + цена/условие/механика.
## Цвета подобраны так, чтобы каждый скин заметно отличался от заводской расцветки.
const THEMES := {
	"hammer": {
		"classic": "КЛАССИКА",
		"festive": ["НЕОН", "#19d3ff", "#ff3d9a", "#7df9ff"],
		"rare": ["АЗУРНАЯ СТАЛЬ", "#2f6fe0", "#ffd24a", "#66c7ff", 650],
		"epic": ["ГРОЗА ТИТАНОВ", "#7a3cff", "#ffd24a", "#d08bff", "star_house2"],
		"legend": ["МОЛОТ ТОРА", "#e8b23a", "#8fe7ff", "#bfe9ff", "code:THOR", "shock", {"radius": 0.62},
			"УДАРНАЯ ВОЛНА: каждый удар кувалды выбивает кладку в радиусе 0.62 м вокруг точки попадания (вместо 0.42 м) и выбивает больше обломков."],
		"legend_name": "МОЛОТ ТОРА",
	},
	"mallet": {
		"classic": "КЛАССИКА",
		"festive": ["ЦИТРУС", "#ffb31f", "#ff4d6d", "#ffe36a"],
		"rare": ["КОБАЛЬТ", "#2a5bd7", "#9ad1ff", "#6fb6ff", 540],
		"epic": ["ГРОМОВЕРЖЕЦ", "#5b3fd6", "#ffe066", "#9b8cff", "star_house3"],
		"legend": ["МЬЁЛЬНИР", "#cfd8e6", "#7fd4ff", "#e6f3ff", "code:MJOLNIR", "zap", {"radius": 0.55, "every": 3},
			"ЦЕПНАЯ МОЛНИЯ: каждый 3-й успешный удар по стене бьёт разрядом по площади 0.55 м вокруг точки попадания."],
	},
	"drill": {
		"classic": "КЛАССИКА",
		"festive": ["КИСЛОТА", "#c6ff3d", "#ff4d9a", "#d8ff7a"],
		"rare": ["ТИТАН", "#4b6a8a", "#ffb347", "#8fd0ff", 580, "voxels_1000"],
		"epic": ["ПЛАЗМА", "#ff5a1f", "#ffe066", "#ffb347", "star_manor"],
		"legend": ["ЗВЁЗДНЫЙ БУР", "#28306e", "#7df9ff", "#9fdcff", "cond:story", "power", {"mult": 1.45},
			"ГИПЕРБУР: сила и радиус бурения +45% — дыры шире, а стены поддаются быстрее."],
	},
	"jetpack": {
		"classic": "КЛАССИКА",
		"festive": ["ПУРПУР", "#b84dff", "#ffd24a", "#e0a6ff"],
		"rare": ["АКВА", "#1f8fb8", "#c6ff3d", "#7df9ff", 560],
		"epic": ["КОСМОС", "#2a2f6e", "#ff7ad9", "#8fb4ff", "all_orders"],
		"legend": ["ГИПЕРДРАЙВ", "#e8b23a", "#ff6a1f", "#ffd45a", "code:HYPER", "jet", {"mult": 1.35},
			"ФОРСАЖ: скорость подъёма и спуска на джетпаке +35%."],
	},
	"c4": {
		"classic": "КЛАССИКА",
		"festive": ["КИБЕР-ВЗРЫВ", "#19d3ff", "#ff2e63", "#7df9ff"],
		"rare": ["ТНТ-ПРО", "#c23b2a", "#ffd24a", "#ff8a5c", 600, "voxels_1000"],
		"epic": ["ТЕРМОЯД", "#ff5a1f", "#ffe066", "#ffb347", "donations_500"],
		"legend": ["АНТИМАТЕРИЯ", "#2a1b4d", "#d06bff", "#e08bff", "code:ANTIMATTER", "c4", {"radius": 1.3},
			"КЛАСТЕРНЫЙ ЗАРЯД: радиус взрыва C-4 +30%, а после детонации всё вокруг загорается."],
	},
	"pistol": {
		"classic": "КЛАССИКА",
		"festive": ["РОЗОВЫЙ ШТОРМ", "#ff4d9a", "#7df9ff", "#ff9ac6"],
		"rare": ["ХРОМ", "#9aa7b8", "#ffd24a", "#e6f0ff", 620, "voxels_5000"],
		"epic": ["ДЕЗЕРТ-ИГЛ", "#d9b25a", "#ffe9a8", "#ffe9a8", "fast:tower"],
		"legend": ["БУРЕВЕСТНИК", "#e8b23a", "#7df9ff", "#fff1b8", "code:STORM", "blast", {"radius": 0.34},
			"РАЗРЫВНЫЕ ПУЛИ: каждое попадание в стену взрывает 0.34 м кладки вокруг точки удара."],
	},
	"rpg": {
		"classic": "КЛАССИКА",
		"festive": ["ТОКСИК", "#9cff3d", "#ff4dd2", "#d8ff7a"],
		"rare": ["СТАЛЬНОЙ КУЛАК", "#55657a", "#ff7a3d", "#9fc3e6", 720],
		"epic": ["ДРАКОН", "#b3261e", "#ffb31f", "#ff8a3d", "star_boeing"],
		"legend": ["СОЛНЕЧНЫЙ УДАР", "#e8a020", "#fff1b8", "#ffd45a", "code:SUNBURN", "rocket", {"radius": 1.25},
			"ТЕРМОБАРИЧЕСКАЯ РАКЕТА: радиус взрыва +25%, после детонации всё вокруг загорается."],
	},
	"laser": {
		"classic": "КЛАССИКА",
		"festive": ["МАГЕНТА", "#ff3dcb", "#7df9ff", "#ff8fe0"],
		"rare": ["ИЗУМРУД", "#1fa56a", "#c6ff3d", "#6fffb0", 760],
		"epic": ["СИНГУЛЯРНОСТЬ", "#5b2bd6", "#ff5ad9", "#b08bff", "star_office"],
		"legend": ["ЗВЕЗДА СМЕРТИ", "#1f6b3a", "#b6ff4d", "#8dff6a", "cond:peak_infinity", "power_fire", {"mult": 1.45},
			"ЛУЧ СМЕРТИ: сила луча +45% (канал шире и глубже), луч поджигает горючее в точке попадания."],
	},
	"chainsaw": {
		"classic": "КЛАССИКА",
		"festive": ["ЯДОВИТЫЙ", "#a6ff2e", "#ff4d2e", "#d4ff6a"],
		"rare": ["ЛЕСОРУБ", "#c2762e", "#ffe066", "#ffc078", 640],
		"epic": ["АДСКАЯ ПИЛА", "#b3261e", "#ff9b1f", "#ff7a3d", "star_warehouse"],
		"legend": ["ЭКСКАЛИБУР", "#e8b23a", "#8fd4ff", "#fff1b8", "code:EXCALIBUR", "power_fire", {"mult": 1.45},
			"АДСКОЕ ПИЛЕНИЕ: скорость и радиус пиления +45%, искры поджигают дерево и мебель."],
	},
	"jack": {
		"classic": "КЛАССИКА",
		"festive": ["ЛАЗУРЬ", "#2fb7ff", "#ffd24a", "#8fe0ff"],
		"rare": ["ПРОМЕТЕЙ", "#c25a1f", "#ffd24a", "#ffa35c", 660],
		"epic": ["ТИТАНОБОРЕЦ", "#6a7385", "#ffd24a", "#b0c4e0", "star_factory"],
		"legend": ["АТЛАНТ", "#d9c27a", "#7df9ff", "#ffe9a8", "cond:full_destroy", "shock", {"radius": 0.86},
			"ГЕЙЗЕР: удар домкрата выбивает воронку 0.86 м (вместо 0.62 м) и выбрасывает больше обломков."],
	},
	"thermite": {
		"classic": "КЛАССИКА",
		"festive": ["МОРОЗ", "#5fd0ff", "#e6f6ff", "#b6ecff"],
		"rare": ["СВАРОЧНЫЙ", "#ff7a1f", "#ffe066", "#ffb347", 700],
		"epic": ["СОЛНЦЕ", "#ffb31f", "#fff1b8", "#ffd45a", "star_tower"],
		"legend": ["ФЕНИКС", "#e83a1f", "#ffd24a", "#ff8a3d", "code:PHOENIX", "power_fire", {"mult": 1.4, "fire_radius": 1.4},
			"ТЕРМОЯДЕРНЫЙ РЕЗАК: сила +40%, радиус поджога +40%."],
	},
	"physicsgun": {
		"classic": "КЛАССИКА",
		"festive": ["ТОКСИН", "#9cff3d", "#ff4dd2", "#d8ff7a"],
		"rare": ["НЕЙТРИНО", "#1fa8b8", "#e6f6ff", "#7df9ff", 720],
		"epic": ["ЧЁРНАЯ ДЫРА", "#1f1f3a", "#b06bff", "#8f7aff", "fast:warehouse"],
		"legend": ["ГРАВИТОН", "#e8b23a", "#7df9ff", "#ffe9a8", "code:GRAVITON", "grab", {"mult": 1.7},
			"ГРАВИТАЦИОННЫЙ ТАРАН: брошенные предметы и машины летят на 70% быстрее и бьют сильнее."],
	},
	"portal": {
		"classic": "КЛАССИКА",
		"festive": ["РАДУГА", "#19d3ff", "#ff8a1f", "#7df9ff"],
		"rare": ["ОРАНЖЕВЫЙ ПОТОК", "#ff7a1f", "#4da6ff", "#ffb347", 740],
		"epic": ["КВАНТОВЫЙ", "#6a3cff", "#ff8a1f", "#9f8bff", "fast:office"],
		"legend": ["БЕСКОНЕЧНЫЙ ПОРТАЛ", "#e8b23a", "#7df9ff", "#ffd45a", "code:INFINITE", "portal", {"mult": 1.4},
			"ГИПЕРПОТОК: дальность выстрела порталов +40%, перезарядка вдвое быстрее."],
	},
	"crowbar": {
		"classic": "КЛАССИКА",
		"festive": ["КИБЕР-ЛОМ", "#19d3ff", "#ff2e63", "#7df9ff"],
		"rare": ["ЗОЛОТОЙ ЛОМ", "#d9b25a", "#fff1b8", "#ffe9a8", 520],
		"epic": ["КРАСНЫЙ ДРАКОН", "#b3261e", "#ffd24a", "#ff8a5c", "voxels_5000"],
		"legend": ["ЛОМ ГЕРАКЛА", "#cfd8e6", "#7df9ff", "#e6f3ff", "code:HERACLES", "shock", {"radius": 0.4},
			"РАСКОЛ: каждый удар лома дополнительно крошит кладку в радиусе 0.4 м вокруг выбоины."],
	},
	"ak": {
		"classic": "КЛАССИКА",
		"festive": ["АРКТИКА", "#e6f3ff", "#19d3ff", "#b6ecff"],
		"rare": ["ВИШНЯ", "#b31f3a", "#ffd24a", "#ff7a9a", 820],
		"epic": ["ЗОЛОТОЙ КАЛАШ", "#d9b25a", "#fff1b8", "#ffe9a8", "voxels_10000"],
		"legend": ["ДРАКОНИЙ ЗУБ", "#1f3a2a", "#ffb31f", "#ff7a3d", "code:DRAGON", "blast", {"radius": 0.36, "every": 4},
			"ТРАССЕРЫ: каждая 4-я пуля разрывная — взрывает 0.36 м кладки вокруг попадания."],
	},
	"grenade": {
		"classic": "КЛАССИКА",
		"festive": ["КИСЛОТА", "#c6ff3d", "#ff4d9a", "#d8ff7a"],
		"rare": ["МЯТА", "#3dd6a0", "#e6fff6", "#7dffd4", 540],
		"epic": ["ОСКОЛОЧНАЯ", "#ff5a1f", "#ffe066", "#ffb347", "donations_1000"],
		"legend": ["СВЯТАЯ ГРАНАТА", "#e8b23a", "#fff1b8", "#ffd45a", "code:HOLY", "grenade", {"radius": 1.25},
			"ОСКОЛОЧНО-ЗАЖИГАТЕЛЬНАЯ: радиус взрыва +25%, после детонации всё вокруг загорается."],
	},
	"molotov": {
		"classic": "КЛАССИКА",
		"festive": ["СИНИЙ ОГОНЬ", "#4d7dff", "#e6f6ff", "#8fb4ff"],
		"rare": ["ТЕКИЛА", "#d9c25a", "#ff7a3d", "#ffe9a8", 540],
		"epic": ["НАПАЛМ", "#ff7a1f", "#ffe066", "#ffb347", "donations_2000"],
		"legend": ["ГРЕЧЕСКИЙ ОГОНЬ", "#e8b23a", "#ff5a1f", "#ffd45a", "code:GREEK", "molotov", {"radius": 1.4},
			"ГРЕЧЕСКИЙ ОГОНЬ: радиус поджога +40% — пламя достаёт выше и дальше."],
	},
	"jammer": {
		"classic": "КЛАССИКА",
		"festive": ["НЕОН", "#19d3ff", "#ff2e63", "#7df9ff"],
		"rare": ["ТЕФЛОН", "#3a3f4d", "#ffd24a", "#8fa0b8", 580],
		"epic": ["ЭМИ-ШТОРМ", "#4d2bd6", "#7df9ff", "#9f8bff", "donations_3000"],
		"legend": ["КОНЕЦ ЭФИРА", "#e8b23a", "#ff2e63", "#ffd45a", "code:JAMMER", "jammer", {},
			"КОНЕЦ ЭФИРА: глушилка глушит чат 20 секунд вместо 10, перезарядка вдвое быстрее."],
	},
}

## Воксельные накладки (изменение модели): [код материала, x0, x1, y0, y1, z0, z1] в клетках ToolVox инструмента.
## Коды: t — акцент, g — свечение, d — тёмный металл, m — светлый металл, b — латунь/золото, w — белый.
## Уровень "rare" — небольшие накладки; "epic" добавляется к rare; "legend" — к rare+epic.
const ADDONS := {
	"hammer": {
		"rare": [["t", -2, 1, -19, -18, -2, 1], ["t", -2, 1, 10, 10, -2, 1]],
		"epic": [["g", -6, -5, 19, 19, -1, 0], ["g", -1, 1, 19, 19, -1, 0], ["g", 4, 5, 19, 19, -1, 0], ["t", -5, 4, 14, 17, -4, -4], ["t", -5, 4, 14, 17, 3, 3]],
		"legend": [["b", -9, -8, 15, 18, -1, 0], ["b", 7, 8, 15, 18, -1, 0], ["g", -2, 1, 20, 20, -1, 2], ["m", -1, 0, 19, 23, 0, 1]],
	},
	"mallet": {
		"rare": [["t", -2, 1, -13, -13, -2, 1], ["t", -4, -3, 12, 12, -2, 1]],
		"epic": [["g", -1, 0, 12, 12, -1, 0], ["t", -2, 1, 7, 7, -2, 1], ["g", 6, 7, 10, 10, -2, -1], ["g", 6, 7, 10, 10, 0, 1]],
		"legend": [["b", 3, 7, 11, 11, -2, -1], ["b", 3, 7, 11, 11, 0, 1], ["g", -3, 1, 13, 13, -1, 0]],
	},
	"drill": {
		"rare": [["t", -4, 3, -16, -16, -2, 6]],
		"epic": [["g", 3, 3, -1, 1, 0, 3], ["g", -4, -4, -1, 1, 0, 3], ["t", -3, 2, -2, -2, -8, -7], ["t", -3, 2, 2, 2, -8, -7], ["b", -1, 0, 3, 3, -2, 4]],
		"legend": [["b", -3, 2, -2, 2, 7, 8], ["g", -3, 2, 3, 3, -2, 5], ["m", -2, 1, -17, -17, -1, 5]],
	},
	"jetpack": {
		"rare": [["t", -7, 6, 17, 17, -3, 2], ["t", -6, 5, 19, 19, -2, 1]],
		"epic": [["g", -9, -8, 3, 15, 2, 2], ["g", 7, 8, 3, 15, 2, 2], ["t", 0, 0, 19, 20, -1, 1]],
		"legend": [["b", -12, -10, 4, 15, -2, 1], ["b", 10, 12, 4, 15, -2, 1], ["g", -1, 0, 19, 22, 0, 0]],
	},
	"c4": {
		"rare": [["t", -9, -9, -7, 1, -2, 2], ["t", 8, 8, -7, 1, -2, 2]],
		"epic": [["g", -7, 6, 2, 2, -1, 1], ["g", -7, 6, -8, -8, -1, 1]],
		"legend": [["b", -6, 5, 5, 5, 0, 2], ["g", -4, 3, 6, 6, 0, 1], ["m", -9, -9, -8, 2, -3, 3], ["m", 8, 8, -8, 2, -3, 3]],
	},
	"pistol": {
		"rare": [["t", -2, 1, 6, 6, -10, 3], ["t", -2, 1, -10, -10, 7, 9]],
		"epic": [["g", -1, 0, 6, 6, -9, 2], ["m", -3, -3, 2, 5, -8, 2], ["m", 2, 2, 2, 5, -8, 2]],
		"legend": [["b", -1, 0, 7, 7, -8, -6], ["g", -2, 1, 6, 6, -4, -2], ["b", -2, 1, -11, -11, 7, 9], ["m", -1, 0, -13, -12, 4, 4]],
	},
	"rpg": {
		"rare": [["t", -4, 4, -4, -4, -22, -22], ["t", -4, 4, 4, 4, -22, -22], ["t", -4, -4, -4, 4, -22, -22], ["t", 4, 4, -4, 4, -22, -22]],
		"epic": [["g", -1, 0, 5, 5, -14, 8], ["t", -5, -5, 0, 0, -12, -10], ["t", 5, 5, 0, 0, -12, -10]],
		"legend": [["b", -2, 1, 6, 8, -6, -3], ["g", -1, 0, 9, 10, -5, -4], ["m", -4, 4, 5, 5, 14, 17], ["m", -4, 4, 5, 5, -20, -17]],
	},
	"laser": {
		"rare": [["t", -2, 1, 6, 6, -3, 5]],
		"epic": [["g", 3, 3, -2, 2, -6, -4], ["g", -4, -4, -2, 2, -6, -4], ["g", -2, 1, 6, 6, -1, 3]],
		"legend": [["b", -1, 0, 7, 9, -2, 2], ["g", -1, 0, 10, 11, -1, 1], ["m", -3, -3, -1, 2, -5, 7], ["m", 2, 2, -1, 2, -5, 7]],
	},
	"chainsaw": {
		"rare": [["t", -3, 2, 5, 5, -2, 3], ["t", -2, 1, 4, 4, 4, 6]],
		"epic": [["g", -3, -3, -2, 2, -6, -5], ["g", 3, 3, -2, 2, -6, -5], ["t", -2, 1, 5, 5, -1, 2]],
		"legend": [["b", -2, -2, -1, 1, -22, -8], ["b", 0, 0, -1, 1, -22, -8], ["g", -1, -1, -3, -3, -21, -6], ["b", -2, 1, 6, 7, -3, 2]],
	},
	"jack": {
		"rare": [["t", -6, 5, -8, -8, -5, 4], ["t", -5, 4, 14, 14, -4, 3]],
		"epic": [["g", -3, 2, 14, 14, -2, 1], ["t", -6, -6, -6, 3, -4, 3], ["t", 5, 5, -6, 3, -4, 3]],
		"legend": [["b", -6, 5, 15, 15, -4, 3], ["g", -2, 1, 16, 17, -1, 0], ["b", -4, 3, 13, 13, -5, -5], ["b", -4, 3, 13, 13, 4, 4]],
	},
	"thermite": {
		"rare": [["t", -3, 1, -3, 1, -27, -27], ["t", -2, 1, -2, 1, 14, 14]],
		"epic": [["g", -1, -1, 1, 1, -22, -9], ["g", -1, -1, 1, 1, -5, 4], ["t", -3, 1, -3, 1, -17, -17]],
		"legend": [["b", -1, 0, -2, 0, -30, -28], ["g", -1, 0, -3, -3, -31, -31], ["m", -3, 1, -3, 1, -22, -21], ["b", 0, 1, 4, 4, 6, 8]],
	},
	"physicsgun": {
		"rare": [["t", -3, 2, -4, -4, -3, 7], ["t", -2, 1, 5, 5, -3, 6]],
		"epic": [["g", -1, 0, 5, 5, -4, -1], ["g", -4, -4, -1, 2, -5, -2], ["g", 3, 3, -1, 2, -5, -2], ["m", -5, -5, 0, 1, -10, -7], ["m", 4, 4, 0, 1, -10, -7]],
		"legend": [["b", -2, 1, 4, 6, -16, -12], ["g", -1, 0, 7, 8, -15, -13], ["b", -6, -6, 0, 1, -22, -19], ["b", 5, 5, 0, 1, -22, -19]],
	},
	"portal": {
		"rare": [["t", -3, 2, 4, 4, -4, 8], ["t", -2, 1, -3, -3, 10, 12]],
		"epic": [["g", 3, 3, 1, 1, -2, 3], ["g", -4, -4, 1, 1, -2, 3], ["t", -4, -4, 0, 0, -11, -9], ["t", 3, 3, 0, 0, -11, -9]],
		"legend": [["b", -1, 0, 5, 6, -2, 5], ["g", -1, 0, 7, 8, -1, 4], ["b", -3, 2, 4, 4, -12, -11], ["b", -3, 2, 4, 4, -8, -7]],
	},
	"crowbar": {
		"rare": [["t", -2, 2, 4, 4, -2, 2], ["t", -2, 2, 11, 11, -2, 2]],
		"epic": [["g", 0, 0, -12, -6, 2, 2], ["t", -2, 2, 7, 8, -2, 2]],
		"legend": [["m", 2, 4, -21, -21, -1, 1], ["b", -11, -10, 9, 10, -2, 2], ["g", -1, 1, 13, 13, -2, -2]],
	},
	"ak": {
		"rare": [["t", -2, 1, 5, 5, -10, 6], ["t", -2, 1, -3, -3, 20, 22]],
		"epic": [["g", -1, 0, 5, 5, -8, -2], ["g", -1, 0, 4, 4, -30, -22], ["t", -2, 1, 3, 4, -28, -26]],
		"legend": [["b", -2, 1, 5, 6, 7, 9], ["g", -1, 0, 7, 8, 7, 8], ["b", -1, 0, 3, 4, -40, -39], ["g", -2, 1, -2, -2, 21, 22]],
	},
	"grenade": {
		"rare": [["t", -1, 1, -5, -5, -3, 3], ["t", -3, 3, -5, -5, -1, 1], ["t", -1, 1, 7, 7, -1, 1]],
		"epic": [["g", 0, 0, -6, -6, 0, 0], ["g", -4, -4, 0, 0, 0, 0], ["g", 4, 4, 0, 0, 0, 0], ["g", 0, 0, 0, 0, 4, 4], ["g", 0, 0, 0, 0, -4, -4]],
		"legend": [["b", -1, 1, 8, 8, -1, 1], ["g", 0, 0, 9, 10, 0, 0], ["b", -4, -4, 1, 2, 0, 0], ["b", 4, 4, 1, 2, 0, 0]],
	},
	"molotov": {
		"rare": [["t", -3, 3, -4, -3, -3, 3], ["t", -2, 2, -8, -8, -2, 2]],
		"epic": [["g", -3, -3, -6, -1, -1, 1], ["g", 3, 3, -6, -1, -1, 1]],
		"legend": [["b", -3, 3, -9, -9, -3, 3], ["b", -1, 1, 12, 12, -1, 1], ["g", 0, 0, 13, 15, 0, 0], ["b", -3, -3, -6, -2, 0, 0], ["b", 3, 3, -6, -2, 0, 0]],
	},
	"jammer": {
		"rare": [["t", -3, 2, 6, 6, -4, 5], ["t", -3, 2, -4, -4, -4, 5]],
		"epic": [["g", -4, -4, -2, 3, -3, 4], ["g", 3, 3, -2, 3, -3, 4], ["t", -2, 1, 6, 7, -3, 3]],
		"legend": [["b", -2, 1, 8, 9, -4, -3], ["g", 0, 0, 10, 12, 0, 2], ["b", -4, -4, -4, 4, -4, 5], ["b", 3, 3, -4, 4, -4, 5], ["b", -1, 1, 16, 16, 2, 2]],
	},
}

## Метаклетки моделей: ячейка, начало координат, seed — чтобы накладки совпадали с основной моделью.
const VOX_META := {
	"hammer": [0.03, 11, Vector3.ZERO], "mallet": [0.026, 23, Vector3.ZERO], "drill": [0.026, 37, Vector3.ZERO],
	"jetpack": [0.035, 131, Vector3.ZERO], "c4": [0.02, 53, Vector3.ZERO], "pistol": [0.016, 61, Vector3.ZERO],
	"rpg": [0.032, 71, Vector3.ZERO], "laser": [0.022, 83, Vector3.ZERO], "chainsaw": [0.026, 97, Vector3.ZERO],
	"jack": [0.03, 103, Vector3.ZERO], "thermite": [0.028, 113, Vector3(0.014, 0.014, 0.0)],
	"physicsgun": [0.024, 139, Vector3.ZERO], "portal": [0.022, 149, Vector3.ZERO], "crowbar": [0.028, 131, Vector3.ZERO],
	"ak": [0.018, 137, Vector3.ZERO], "grenade": [0.02, 151, Vector3.ZERO], "molotov": [0.022, 157, Vector3.ZERO],
	"jammer": [0.02, 163, Vector3.ZERO],
}

## Подписи особых условий (эпические и легендарные скины).
const COND_NAMES := {
	"star_house2": "3★ ЗА ЗАКАЗ «ДВУХЭТАЖНЫЙ ДОМ»", "star_house3": "3★ ЗА ЗАКАЗ «ХРУЩЁВКА»",
	"star_manor": "3★ ЗА ЗАКАЗ «ОТЕЛЬ „ГРАНД“»", "star_office": "3★ ЗА ЗАКАЗ «ОФИС VIBESTREAM»",
	"star_warehouse": "3★ ЗА ЗАКАЗ «СКЛАД НА СВАЯХ»", "star_factory": "3★ ЗА ЗАКАЗ «ЗАВОД „ГУДРОН“»",
	"star_tower": "3★ ЗА ФИНАЛЬНУЮ «БАШНЮ VIBESTREAM»", "star_boeing": "3★ ЗА ЗАКАЗ «РЕЙС VIBE-747»",
	"all_orders": "ЗАКРОЙ ВСЕ 8 ЗАКАЗОВ ХОТЯ БЫ НА 1★",
	"voxels_1000": "СЛОМАЙ 1 000 ВОКСЕЛЕЙ", "voxels_5000": "СЛОМАЙ 5 000 ВОКСЕЛЕЙ", "voxels_10000": "СЛОМАЙ 10 000 ВОКСЕЛЕЙ",
	"donations_500": "СОБЕРИ $500 ДОНАТОВ ЗА ЭФИРЫ", "donations_1000": "СОБЕРИ $1 000 ДОНАТОВ ЗА ЭФИРЫ",
	"donations_2000": "СОБЕРИ $2 000 ДОНАТОВ ЗА ЭФИРЫ", "donations_3000": "СОБЕРИ $3 000 ДОНАТОВ ЗА ЭФИРЫ",
	"fast_tower": "ЗАКРОЙ «БАШНЮ VIBESTREAM» БЫСТРЕЕ 2 МИНУТ", "fast_warehouse": "ЗАКРОЙ «СКЛАД НА СВАЯХ» БЫСТРЕЕ 2 МИНУТ",
	"fast_office": "ЗАКРОЙ «ОФИС VIBESTREAM» БЫСТРЕЕ 2 МИНУТ",
	"story": "ПРОЙДИ СЮЖЕТ ДО ФИНАЛА (БАШНЯ VIBESTREAM)",
	"full_destroy": "РАЗРУШЬ КАРТУ ДО 0% ОСТАТКА",
	"peak_infinity": "ЗНАК БЕСКОНЕЧНОСТИ: ПИК ОНЛАЙНА 10 000",
}

## Короткие подписи действий для легендарных механик (текст показывается в магазине скинов).
const MECH_TITLES := {
	"shock": "УДАРНАЯ ВОЛНА", "zap": "ЦЕПНАЯ МОЛНИЯ", "power": "ГИПЕРБУР", "power_fire": "СВЕРХНАГРЕВ",
	"blast": "РАЗРЫВНЫЕ ПУЛИ", "c4": "КЛАСТЕРНЫЙ ЗАРЯД", "rocket": "ТЕРМОБАРИЧЕСКАЯ РАКЕТА",
	"grenade": "ЗАЖИГАТЕЛЬНАЯ ГРАНАТА", "molotov": "ГРЕЧЕСКИЙ ОГОНЬ", "grab": "ГРАВИТАЦИОННЫЙ ТАРАН",
	"portal": "ГИПЕРПОТОК", "jet": "ФОРСАЖ", "jammer": "КОНЕЦ ЭФИРА",
}

static var _cache: Array = []
static var _by_id: Dictionary = {}


static func rarity(r: int) -> Dictionary:
	return RARITIES[clampi(r, 0, RARITIES.size() - 1)]


## Разбор строки условия: "star_house2" → {"cond": "star_house2"}; "code:THOR" → {"code": "THOR"};
## "cond:story" → {"cond": "story"}; "fast:tower" → {"cond": "fast_tower"}.
static func parse_unlock(raw: String) -> Dictionary:
	var s := str(raw)
	if s.begins_with("code:"):
		return {"kind": "code", "code": s.substr(5).to_upper()}
	if s.begins_with("cond:"):
		return {"kind": "cond", "cond": s.substr(5)}
	if s.begins_with("fast:"):
		return {"kind": "cond", "cond": "fast_" + s.substr(5)}
	if s.begins_with("star_"):
		return {"kind": "cond", "cond": s}
	if s in ["story", "full_destroy", "peak_infinity", "all_orders"] or s.begins_with("voxels_") or s.begins_with("donations_"):
		return {"kind": "cond", "cond": s}
	return {"kind": "cond", "cond": s}


static func _build_cache() -> void:
	if not _cache.is_empty():
		return
	for tool_id in TOOL_IDS:
		var th: Dictionary = THEMES.get(tool_id, {})
		if th.is_empty():
			continue
		# --- 1. Классика (обычный, бесплатно с самого начала)
		_add(_make(tool_id, "classic", 0, str(th.get("classic", "КЛАССИКА")), {}, {"kind": "starter"}, {}, {}))
		# --- 2. Праздничный (обычный: за рекламу или за ежедневный вход)
		var f: Array = th.get("festive", ["НЕОН", "#19d3ff", "#ff3d9a", "#7df9ff"])
		_add(_make(tool_id, "festive", 0, str(f[0]), make_pal(Color(str(f[1])), Color(str(f[2])), Color(str(f[3])), 2.1), {"kind": "ad"}, {}, {}))
		# --- 3. Редкий (за деньги; у части — ещё и за достижение)
		var r: Array = th.get("rare", ["РЕДКИЙ", "#2a5bd7", "#ffd24a", "#6fb6ff", 600])
		var rare_unlock := {"kind": "money", "price": int(r[4])}
		if r.size() > 5:
			rare_unlock["alt"] = parse_unlock(str(r[5]))
		_add(_make(tool_id, "rare", 1, str(r[0]), make_pal(Color(str(r[1])), Color(str(r[2])), Color(str(r[3])), 2.0), rare_unlock, {}, {"level": 1}))
		# --- 4. Эпический (сложное условие)
		var e: Array = th.get("epic", ["ЭПИЧЕСКИЙ", "#5b2bd6", "#ffd24a", "#9b8cff", "all_orders"])
		_add(_make(tool_id, "epic", 2, str(e[0]), make_pal(Color(str(e[1])), Color(str(e[2])), Color(str(e[3])), 2.4), parse_unlock(str(e[4])), {}, {"level": 2}))
		# --- 5. Легендарный (код / сюжет / 0% / пик) + особая механика
		var l: Array = th.get("legend", ["ЛЕГЕНДАРНЫЙ", "#e8b23a", "#7df9ff", "#ffd45a", "cond:story", "power", {}, ""])
		var legend_unlock := parse_unlock(str(l[4]))
		var mech := str(l[5]) if l.size() > 7 else ""
		var mech_params: Dictionary = l[6] if l.size() > 7 and l[6] is Dictionary else {}
		var mech_text := str(l[7]) if l.size() > 7 else ""
		_add(_make(tool_id, "legend", 3, str(l[0]), make_pal(Color(str(l[1])), Color(str(l[2])), Color(str(l[3])), 2.8), legend_unlock, {"id": mech, "params": mech_params, "text": mech_text}, {"level": 3}))


static func _make(tool_id: String, kind: String, r: int, sname: String, pal: Dictionary, unlock: Dictionary, mech: Dictionary, extra: Dictionary) -> Dictionary:
	var s := {
		"id": "%s_%s" % [tool_id, kind], "tool": tool_id, "kind": kind, "rarity": r, "name": sname,
		"pal": pal, "unlock": unlock, "mech": mech, "fx": r >= 2,
		"accent": RARITIES[r]["color"], "glow_color": pal.get("glow", RARITIES[r]["glow"]),
		"addon_level": int(extra.get("level", 0)),
	}
	return s


static func _add(s: Dictionary) -> void:
	_cache.append(s)
	_by_id[str(s["id"])] = s


static func all_skins() -> Array:
	_build_cache()
	return _cache


static func skins_for_tool(tool_id: String) -> Array:
	_build_cache()
	var out: Array = []
	for s in _cache:
		if str(s["tool"]) == tool_id:
			out.append(s)
	return out


static func skin(skin_id: String) -> Dictionary:
	_build_cache()
	return _by_id.get(skin_id, {})


static func is_valid(skin_id: String) -> bool:
	_build_cache()
	return _by_id.has(skin_id)


static func starter_id(tool_id: String) -> String:
	return "%s_classic" % tool_id


static func is_starter(skin_id: String) -> bool:
	var s := skin(skin_id)
	return not s.is_empty() and str(s.get("unlock", {}).get("kind", "")) == "starter"


static func code_for(skin_id: String) -> String:
	for c in CODES.keys():
		if str(CODES[c]) == skin_id:
			return str(c)
	return ""


# ====================================================================== ПАЛИТРЫ

## Палитра скина из трёх цветов: основной, акцент, свечение.
static func make_pal(primary: Color, accent: Color, glow: Color, energy: float = 2.0) -> Dictionary:
	return {
		"primary": primary, "accent": accent, "glow": glow, "energy": energy,
		"body": primary.darkened(0.26), "light": primary.lightened(0.42),
		"dark": primary.darkened(0.6), "deep": primary.darkened(0.8),
		"wood": Color(0.42, 0.3, 0.2).lerp(primary, 0.35).darkened(0.08),
		"metal": 0.85, "rough": 0.32,
	}


## Переопределения материалов ToolVox (индекс → [color, metallic, roughness, specular, emission, energy]).
static func palette_overrides(p: Dictionary) -> Dictionary:
	if p.is_empty():
		return {}
	var primary: Color = p["primary"]
	var accent: Color = p["accent"]
	var glow: Color = p["glow"]
	var energy: float = float(p.get("energy", 2.0))
	var body: Color = p["body"]
	var light: Color = p["light"]
	var dark: Color = p["dark"]
	var deep: Color = p["deep"]
	var wood: Color = p["wood"]
	var metal: float = float(p.get("metal", 0.85))
	var rough: float = float(p.get("rough", 0.32))
	var B := Color.BLACK
	return {
		ToolVox.STEEL_DARK: [dark, 0.78, 0.42, 0.6, B, 0.0],
		ToolVox.STEEL: [dark.lerp(light, 0.55), 0.86, rough, 0.68, B, 0.0],
		ToolVox.STEEL_POLISHED: [light, 0.94, maxf(0.12, rough * 0.45), 0.8, B, 0.0],
		ToolVox.RUST: [dark.lerp(Color(0.42, 0.26, 0.16), 0.45), 0.1, 0.85, 0.25, B, 0.0],
		ToolVox.DIRT: [deep.lerp(Color(0.22, 0.19, 0.16), 0.4), 0.0, 0.95, 0.15, B, 0.0],
		ToolVox.WOOD: [wood, 0.0, 0.7, 0.3, B, 0.0],
		ToolVox.WOOD_DARK: [wood.darkened(0.32), 0.0, 0.7, 0.3, B, 0.0],
		ToolVox.RUBBER: [deep.lerp(Color(0.14, 0.15, 0.17), 0.5), 0.0, 0.92, 0.2, B, 0.0],
		ToolVox.PLASTIC: [dark.lerp(body, 0.5), 0.06, 0.55, 0.42, B, 0.0],
		ToolVox.PAINT_OLIVE: [body, 0.25, 0.55, 0.45, B, 0.0],
		ToolVox.PAINT_OCHRE: [accent, 0.3, 0.5, 0.5, B, 0.0],
		ToolVox.PAINT_RED: [accent.darkened(0.15).lerp(primary, 0.35), 0.25, 0.55, 0.45, B, 0.0],
		ToolVox.PAINT_GREY: [body.lerp(light, 0.25), 0.3, 0.52, 0.48, B, 0.0],
		ToolVox.BRASS: [accent.lightened(0.1), 0.9, 0.3, 0.65, B, 0.0],
		ToolVox.CLOTH: [dark.lerp(wood, 0.35), 0.0, 0.94, 0.18, B, 0.0],
		ToolVox.LABEL: [light, 0.0, 0.78, 0.25, B, 0.0],
		ToolVox.GLASS_DARK: [dark.lerp(glow, 0.22), 0.45, 0.14, 0.75, B, 0.0],
		ToolVox.GLOW_AMBER: [glow.darkened(0.35), 0.0, 0.35, 0.4, glow, energy],
		ToolVox.GLOW_RED: [glow.darkened(0.42), 0.0, 0.35, 0.4, glow, energy * 1.1],
		ToolVox.GLOW_CYAN: [glow.darkened(0.35), 0.0, 0.3, 0.45, glow, energy],
		ToolVox.GLOW_HOT: [glow.lightened(0.15), 0.0, 0.35, 0.4, glow, energy * 1.2],
		ToolVox.EXPLOSIVE: [body.lerp(accent, 0.25), 0.0, 0.84, 0.22, B, 0.0],
		ToolVox.PAINT_BLUE: [primary, 0.3, 0.5, 0.47, B, 0.0],
		ToolVox.GLOW_BLUE: [glow, 0.0, 0.3, 0.45, glow, energy],
		ToolVox.PAINT_WHITE: [light.lerp(Color.WHITE, 0.35), 0.25, 0.45, 0.5, B, 0.0],
		ToolVox.GLOW_ORANGE: [glow, 0.0, 0.35, 0.4, glow, energy],
	}


## Код материала накладки → индекс материала ToolVox.
static func _addon_mat(code: String) -> int:
	match code:
		"t": return ToolVox.PAINT_OCHRE
		"g": return ToolVox.GLOW_CYAN
		"d": return ToolVox.STEEL_DARK
		"m": return ToolVox.STEEL_POLISHED
		"b": return ToolVox.BRASS
		"w": return ToolVox.PAINT_WHITE
	return ToolVox.PAINT_OCHRE


## Собирает воксельные накладки скина в отдельный узел (в локальных координатах корня инструмента).
## Для обычных скинов возвращает null. parent — корень инструмента (Node3D), transform корня не меняется.
static func build_addon_node(skin_d: Dictionary, parent: Node3D) -> Node3D:
	var lvl := int(skin_d.get("addon_level", 0))
	if lvl <= 0 or parent == null:
		return null
	var tool_id := str(skin_d.get("tool", ""))
	var spec: Dictionary = ADDONS.get(tool_id, {})
	if spec.is_empty():
		return null
	var meta: Array = VOX_META.get(tool_id, [0.03, 1, Vector3.ZERO])
	var boxes: Array = []
	for tier in [["rare", 1], ["epic", 2], ["legend", 3]]:
		if lvl >= int(tier[1]):
			boxes.append_array(spec.get(str(tier[0]), []))
	if boxes.is_empty():
		return null
	var node := Node3D.new()
	node.name = "SkinAddon"
	var v := ToolVox.new(float(meta[0]), int(meta[1]) + 500, meta[2])
	v.mat_override = palette_overrides(skin_d.get("pal", {}))
	for b in boxes:
		if (b as Array).size() < 7:
			continue
		v.box(int(b[1]), int(b[2]), int(b[3]), int(b[4]), int(b[5]), int(b[6]), _addon_mat(str(b[0])))
	v.build(node, "SkinVox")
	parent.add_child(node)
	return node


## Перекраска уже собранных материалов ToolVox (без пересборки мешей): альбедо подбирается как
## отношение целевого цвета к заводскому (в линейном пространстве), меняются металличность,
## шероховатость и свечение. Для классики возвращает заводские параметры.
static func recolor_materials(mats: Dictionary, skin_d: Dictionary) -> void:
	var overrides: Dictionary = palette_overrides(skin_d.get("pal", {}))
	for mkey in mats.keys():
		var mat := mats[mkey] as StandardMaterial3D
		if mat == null:
			continue
		var mid := int(mkey)
		if mid < 0 or mid >= ToolVox.MAT_DEF.size():
			continue
		var base: Array = ToolVox.MAT_DEF[mid]
		if overrides.has(mid):
			var od: Array = overrides[mid]
			var target_lin: Color = (od[0] as Color).srgb_to_linear()
			var base_lin: Color = (base[0] as Color).srgb_to_linear()
			mat.albedo_color = Color(
				clampf(target_lin.r / maxf(0.002, base_lin.r), 0.0, 9.0),
				clampf(target_lin.g / maxf(0.002, base_lin.g), 0.0, 9.0),
				clampf(target_lin.b / maxf(0.002, base_lin.b), 0.0, 9.0), 1.0)
			mat.metallic = float(od[1])
			mat.roughness = float(od[2])
			mat.metallic_specular = float(od[3])
			var em: Color = od[4]
			if em != Color.BLACK:
				mat.emission_enabled = true
				mat.emission = em
				mat.emission_energy_multiplier = float(od[5])
			else:
				mat.emission_enabled = false
		else:
			mat.albedo_color = Color.WHITE
			mat.metallic = float(base[1])
			mat.roughness = float(base[2])
			mat.metallic_specular = float(base[3])
			var em0: Color = base[4]
			if em0 != Color.BLACK:
				mat.emission_enabled = true
				mat.emission = em0
				mat.emission_energy_multiplier = float(base[5])
			else:
				mat.emission_enabled = false


# ====================================================================== УСЛОВИЯ ПОЛУЧЕНИЯ

static func cond_text(cond: String) -> String:
	var c := str(cond)
	if COND_NAMES.has(c):
		return str(COND_NAMES[c])
	if c.begins_with("star_"):
		var mid := c.substr(5)
		return "3★ ЗА ЗАКАЗ «%s»" % str(MAP_NAMES.get(mid, mid))
	if c.begins_with("fast_"):
		var mid2 := c.substr(5)
		return "ЗАКРОЙ ЗАКАЗ «%s» БЫСТРЕЕ 2 МИНУТ" % str(MAP_NAMES.get(mid2, mid2))
	if c.begins_with("voxels_"):
		return "СЛОМАЙ %s ВОКСЕЛЕЙ" % fmt_money(int(c.substr(7)))
	if c.begins_with("donations_"):
		return "СОБЕРИ $%s ДОНАТОВ ЗА ЭФИРЫ" % fmt_money(int(c.substr(10)))
	return c.to_upper()


## Прогресс по условию (короткая строка «СЕЙЧАС: …»), пусто если не применимо.
static func cond_progress(profile, cond: String) -> String:
	if profile == null:
		return ""
	var c := str(cond)
	if c.begins_with("voxels_"):
		return "СЛОМАНО: %s / %s" % [fmt_money(mini(int(profile.skin_stat("voxels_destroyed")), int(c.substr(7)))), fmt_money(int(c.substr(7)))]
	if c.begins_with("donations_"):
		var need := int(c.substr(10))
		return "ДОНАТОВ: $%s / $%s" % [fmt_money(mini(int(profile.skin_stat("donations_total")), need)), fmt_money(need)]
	if c.begins_with("fast_"):
		var mid := c.substr(5)
		var t := float((profile.skin_stat("fast_time") as Dictionary).get(mid, 0.0))
		if t > 0.0:
			return "ЛУЧШЕЕ ВРЕМЯ: %.0f С (НУЖНО ≤ 120 С)" % t
		return "ЛУЧШЕЕ ВРЕМЯ: — (НУЖНО ≤ 120 С)"
	if c.begins_with("star_"):
		var mid2 := c.substr(5)
		return "ЗВЁЗДЫ: %d / 3" % int(profile.contract_best_stars(mid2))
	if c == "peak_infinity":
		return "ПИК: %s / 10 000" % fmt_money(mini(int(profile.peak_online), 10000))
	if c == "all_orders":
		var n := 0
		for oid in ORDER_IDS:
			if int(profile.contract_best_stars(str(oid))) >= 1:
				n += 1
		return "ЗАКРЫТО ЗАКАЗОВ: %d / %d" % [n, ORDER_IDS.size()]
	return ""


## Выполнено ли условие профилем (для скинов с условием).
static func cond_met(profile, cond: String) -> bool:
	if profile == null:
		return false
	var c := str(cond)
	if c.begins_with("star_"):
		return int(profile.contract_best_stars(c.substr(5))) >= 3
	if c.begins_with("voxels_"):
		return int(profile.skin_stat("voxels_destroyed")) >= int(c.substr(7))
	if c.begins_with("donations_"):
		return int(profile.skin_stat("donations_total")) >= int(c.substr(10))
	if c.begins_with("fast_"):
		var mid := c.substr(5)
		var t := float((profile.skin_stat("fast_time") as Dictionary).get(mid, 0.0))
		return t > 0.0 and t <= 120.0
	if c == "story":
		return bool(profile.story_finished)
	if c == "full_destroy":
		return int(profile.skin_stat("full_destroy")) >= 1
	if c == "peak_infinity":
		return int(profile.peak_online) >= 10000
	if c == "all_orders":
		for oid in ORDER_IDS:
			if int(profile.contract_best_stars(str(oid))) < 1:
				return false
		return true
	return false


## Статус скина для магазина: владение, способ получения, можно ли сейчас получить действием.
static func unlock_info(profile, skin_d: Dictionary) -> Dictionary:
	var id := str(skin_d.get("id", ""))
	var r := int(skin_d.get("rarity", 0))
	var rcol: Color = RARITIES[clampi(r, 0, 3)]["color"]
	var owned: bool = profile != null and profile.owns_skin(id)
	var equipped: bool = profile != null and profile.equipped_skin(str(skin_d.get("tool", ""))) == id
	var u: Dictionary = skin_d.get("unlock", {})
	var kind := str(u.get("kind", "cond"))
	var out := {"owned": owned, "equipped": equipped, "action": "equip" if owned else "locked", "text": "", "detail": "", "price": 0, "color": rcol, "can_act": owned}
	if owned:
		out["text"] = "ВЫБРАН" if equipped else "ПОЛУЧЕН"
		out["color"] = UITheme.YELLOW if equipped else Color(0.6, 0.95, 0.72)
		return out
	match kind:
		"starter":
			out["text"] = "ДОСТУПЕН С НАЧАЛА"
			out["action"] = "equip"
			out["can_act"] = true
		"ad":
			out["text"] = "ЗА РЕКЛАМУ ИЛИ ЗА ЕЖЕДНЕВНЫЙ ВХОД"
			out["detail"] = "Посмотри рекламу в магазине скинов — или получи этот обычный скин случайной наградой за ежедневный вход."
			out["action"] = "ad"
			out["can_act"] = true
		"money":
			var price := int(u.get("price", 600))
			out["price"] = price
			out["action"] = "buy"
			var alt: Dictionary = u.get("alt", {})
			if not alt.is_empty() and str(alt.get("kind", "")) == "cond":
				var ac := str(alt.get("cond", ""))
				out["detail"] = "Купи за $%s — или получи бесплатно за достижение: %s." % [fmt_money(price), cond_text(ac)]
				out["alt"] = ac
			else:
				out["detail"] = "Редкий скин продаётся за игровую валюту, заработанную на стримах."
			var have: bool = profile != null and int(profile.money) >= price
			out["can_act"] = have
			out["text"] = "КУПИТЬ  $%s" % fmt_money(price)
			if not have:
				out["text"] = "ЦЕНА $%s · НЕ ХВАТАЕТ $%s" % [fmt_money(price), fmt_money(maxi(0, price - (int(profile.money) if profile != null else 0)))]
		"code":
			out["text"] = "СЕКРЕТНЫЙ КОД"
			out["detail"] = "Легендарный скин открывается секретным словом: введи его в поле «КОД» в магазине скинов."
		"cond":
			var cond := str(u.get("cond", ""))
			out["text"] = cond_text(cond)
			out["detail"] = "Условие получения: %s." % cond_text(cond)
			out["progress"] = cond_progress(profile, cond)
			out["cond"] = cond
	return out


## Описание скина (генерируется по редкости).
static func desc(skin_d: Dictionary) -> String:
	var r := int(skin_d.get("rarity", 0))
	var kind := str(skin_d.get("kind", ""))
	if kind == "classic":
		return "Заводская расцветка инструмента: честный металл, дерево и потёртости. Ничего лишнего."
	match r:
		RARITY_COMMON:
			return "Обычный скин: яркая праздничная раскраска корпуса. Модель и механика не меняются."
		RARITY_RARE:
			return "Редкий скин: новая раскраска и небольшие изменения модели — акцентные накладки, кольца и пластины."
		RARITY_EPIC:
			return "Эпический скин: новая раскраска, изменение модели (гребень, пластины, светящиеся вставки) и эффекты — свечение и парящие искры вокруг инструмента."
		RARITY_LEGENDARY:
			return "Легендарный скин: новая раскраска, изменение модели, эффекты и особая механика инструмента."
	return ""
