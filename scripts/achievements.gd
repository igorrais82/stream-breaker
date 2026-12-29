class_name Achievements
extends RefCounted
## Достижения профиля: 8 за 3★ на каждом заказе + 4 общих.
## Хранятся в ProfileData.achievements (id -> дата получения, "YYYY-MM-DD").

const LIST := [
	{"id": "first_stream", "title": "ПЕРВЫЙ ЭФИР", "desc": "Закрыть любой контракт хотя бы на одну звезду."},
	{"id": "star_house2", "title": "КОТТЕДЖ В ЩЕПКИ", "desc": "Закрыть заказ «Первый эфир» на три звезды."},
	{"id": "star_house3", "title": "ХРУЩЁВКА НЕ УСТОЯЛА", "desc": "Закрыть заказ «Хрущёвка идёт на снос» на три звезды."},
	{"id": "star_manor", "title": "ОТЕЛЬ ЗАКРЫТ НАВСЕГДА", "desc": "Закрыть заказ «Отель „Гранд“ закрывается» на три звезды."},
	{"id": "star_office", "title": "УВОЛЬНЕНИЕ ПО-СТРИМЕРСКИ", "desc": "Закрыть заказ «Эфир в офисе VibeStream» на три звезды."},
	{"id": "star_warehouse", "title": "СКЛАД НА СВАЯХ", "desc": "Закрыть заказ «Склад на сваях» на три звезды."},
	{"id": "star_factory", "title": "ПЛАН ПО СЛОМУ ЗАВОДА", "desc": "Закрыть заказ «Завод „Гудрон“ на слом» на три звезды."},
	{"id": "star_tower", "title": "ПОКОРИТЕЛЬ БАШНИ", "desc": "Закрыть финальную «Башню VibeStream» на три звезды."},
	{"id": "star_boeing", "title": "ВЗЛЁТ И ПАДЕНИЕ", "desc": "Закрыть заказ «Рейс VIBE-747» на три звезды."},
	{"id": "all_orders", "title": "ГРОЗА ГОРОДА", "desc": "Закрыть все 8 заказов хотя бы на одну звезду."},
	{"id": "stars_24", "title": "ЗОЛОТОЙ ЭФИР", "desc": "Собрать 24 звезды из 24 — по три на каждом заказе."},
	{"id": "peak_10000", "title": "ДЕСЯТЬ ТЫСЯЧ", "desc": "Довести пиковый онлайн до 10 000 зрителей."},
]


static func cfg(id: String) -> Dictionary:
	for a in LIST:
		if str(a["id"]) == id:
			return a
	return {}


static func title(id: String) -> String:
	return str(cfg(id).get("title", id))


static func desc(id: String) -> String:
	return str(cfg(id).get("desc", ""))


## Проверяет условия достижений по профилю и записывает новые в profile.achievements.
## Возвращает массив id только что открытых достижений.
static func check(profile) -> Array:
	var unlocked: Array = []
	if profile == null:
		return unlocked
	var today := ProfileData.today_string()
	var have: Dictionary = profile.achievements
	if int(profile.total_contract_stars()) >= 1 and not have.has("first_stream"):
		unlocked.append("first_stream")
	for id in ProfileData.ORDER_IDS:
		var oid := str(id)
		var aid := "star_" + oid
		if profile.contract_best_stars(oid) >= 3 and not have.has(aid):
			unlocked.append(aid)
	var all_closed := true
	for id2 in ProfileData.ORDER_IDS:
		if profile.contract_best_stars(str(id2)) < 1:
			all_closed = false
			break
	if all_closed and not have.has("all_orders"):
		unlocked.append("all_orders")
	if int(profile.total_contract_stars()) >= 24 and not have.has("stars_24"):
		unlocked.append("stars_24")
	if int(profile.peak_online) >= 10000 and not have.has("peak_10000"):
		unlocked.append("peak_10000")
	for aid2 in unlocked:
		have[str(aid2)] = today
	return unlocked


static func unlocked_count(profile) -> int:
	if profile == null:
		return 0
	var n := 0
	for a in LIST:
		if (profile.achievements as Dictionary).has(str(a["id"])):
			n += 1
	return n
