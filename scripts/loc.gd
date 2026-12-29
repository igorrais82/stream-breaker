class_name Loc
extends RefCounted
## Локализация RU / EN.
## Русские строки в коде — исходные ключи. Для английского языка Loc.t() берёт перевод
## из таблицы LocEn.D (русская строка -> английская). UITheme.label()/make_button()
## прогоняют текст через Loc.t() автоматически, поэтому статические подписи переводятся
## без правок в местах создания. Для строк, собираемых по шаблону, используйте
## Loc.t("шаблон") % [...] — шаблон ищется в словаре целиком.

const LANGS := ["ru", "en"]
const LANG_NAMES := {"ru": "РУССКИЙ", "en": "ENGLISH"}

static var _lang := "ru"


static func current() -> String:
	return _lang


## Устанавливает язык интерфейса ("ru" или "en").
static func apply(lang: String, _node: Node = null) -> void:
	if not LANGS.has(lang):
		lang = "ru"
	_lang = lang


## Перевод строки. Неизвестные строки возвращаются как есть.
static func t(text: String) -> String:
	if _lang == "en":
		return str(LocEn.D.get(text, text))
	return text


## Перевод с подстановкой аргументов: Loc.tf("БАЛАНС: $%s", [сумма]).
static func tf(pattern: String, args: Array) -> String:
	return t(pattern) % args
