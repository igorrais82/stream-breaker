class_name Diagnostics
extends RefCounted
## Диагностика и журнал сессий (релизная обвязка ПК-версии).
## - Журнал: user://logs/stream_breaker.log (ключевые события: запуск, загрузка карт, итоги стримов).
## - Флаг сессии: user://logs/session.lock. Если он остался с прошлого запуска — та сессия
##   завершилась аварийно (краш, принудительное завершение процесса, выключение ПК).
## - Отчёт о системе: user://logs/report_YYYYMMDD_HHMMSS.txt — ОС, процессор, видеокарта,
##   рендерер, настройки профиля и последние строки журнала (кнопка «ОТЧЁТ» в настройках).

const APP_VERSION := "0.2.0"
const LOG_DIR := "user://logs"
const LOG_PATH := "user://logs/stream_breaker.log"
const LOCK_PATH := "user://logs/session.lock"

static var _started := false
static var _prev_crash := ""
static var _session_started_at := ""


static func _ensure_dir() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOG_DIR))


static func _now() -> String:
	return Time.get_datetime_string_from_system(false, true)


static func _write_lock() -> void:
	_ensure_dir()
	var f := FileAccess.open(LOCK_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("%s | v%s | engine %s" % [_now(), APP_VERSION, str(Engine.get_version_info().get("string", ""))])
		f.close()


## Начало сессии. Возвращает описание прошлого аварийного запуска или "" (если прошлый запуск был чистым).
static func begin_session() -> String:
	if _started:
		return _prev_crash
	_started = true
	_prev_crash = ""
	_ensure_dir()
	if FileAccess.file_exists(LOCK_PATH):
		var lf := FileAccess.open(LOCK_PATH, FileAccess.READ)
		if lf != null:
			var raw := lf.get_as_text().strip_edges()
			lf.close()
			if raw != "":
				_prev_crash = raw.replace("\n", " ").replace("\r", " ")
		if _prev_crash == "":
			_prev_crash = "сессия без корректного завершения"
	# Ротация разросшегося журнала: держим предыдущий файл как .old.
	if FileAccess.file_exists(LOG_PATH) and FileAccess.get_file_as_string(LOG_PATH).length() > 262144:
		var old_text := FileAccess.get_file_as_string(LOG_PATH)
		var of := FileAccess.open(LOG_PATH + ".old", FileAccess.WRITE)
		if of != null:
			of.store_string(old_text)
			of.close()
		var nf := FileAccess.open(LOG_PATH, FileAccess.WRITE)
		if nf != null:
			nf.close()
	_session_started_at = _now()
	_write_lock()
	_append("=== SESSION START v%s | %s" % [APP_VERSION, _session_started_at])
	if _prev_crash != "":
		_append("PREVIOUS SESSION CRASH: " + _prev_crash)
	return _prev_crash


static func previous_crash() -> String:
	return _prev_crash


static func _append(line: String) -> void:
	_ensure_dir()
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%s  %s" % [_now(), line])
	f.close()


## Записать событие в журнал (если сессия начата).
static func log_event(msg: String) -> void:
	if not _started:
		return
	_append(msg)


## Чистое завершение сессии: убираем флаг. Вызывается при выходе из игры.
static func end_session() -> void:
	if not _started:
		return
	_append("=== SESSION END v%s | uptime %.1fs" % [APP_VERSION, float(Time.get_ticks_msec()) / 1000.0])
	if FileAccess.file_exists(LOCK_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LOCK_PATH))
	_started = false


## Последние строки журнала (для отчёта).
static func log_tail(max_lines: int = 80) -> String:
	if not FileAccess.file_exists(LOG_PATH):
		return ""
	var lines := FileAccess.get_file_as_string(LOG_PATH).split("\n")
	var start := maxi(0, lines.size() - max_lines)
	return "\n".join(lines.slice(start, lines.size())).strip_edges()


## Системная информация для отчёта.
static func system_info(extra: Dictionary = {}) -> Dictionary:
	var info := {
		"app_version": APP_VERSION,
		"time": _now(),
		"os": OS.get_name(),
		"os_version": OS.get_version(),
		"processor": OS.get_processor_name(),
		"cpu_count": OS.get_processor_count(),
		"memory_static_mb": int(OS.get_static_memory_usage() / 1048576),
		"engine": str(Engine.get_version_info().get("string", "")),
		"renderer": str(RenderingServer.get_video_adapter_name()),
		"renderer_vendor": str(RenderingServer.get_video_adapter_vendor()),
		"renderer_api": str(RenderingServer.get_video_adapter_api_version()),
		"display_server": DisplayServer.get_name(),
		"screen": "%dx%d" % [int(DisplayServer.screen_get_size().x), int(DisplayServer.screen_get_size().y)],
		"previous_crash": _prev_crash,
		"session_started": _session_started_at,
	}
	for k in extra.keys():
		info[str(k)] = extra[k]
	return info


## Сохраняет текстовый отчёт о системе и возвращает его полный путь.
## Вызывать из узла (main.gd передаёт размер окна сам, если нужно).
static func write_report(extra: Dictionary = {}) -> String:
	_ensure_dir()
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "").replace("-", "").replace(" ", "_").replace("T", "_")
	var fname := "report_%s.txt" % stamp
	var path := "%s/%s" % [LOG_DIR, fname]
	var info := system_info(extra)
	var lines: Array[String] = []
	lines.append("STREAM BREAKER — ОТЧЁТ О СИСТЕМЕ (v%s)" % APP_VERSION)
	lines.append("=".repeat(60))
	for k in info.keys():
		var v = info[k]
		if v is Dictionary or v is Array:
			lines.append("%s: %s" % [str(k), JSON.stringify(v)])
		else:
			lines.append("%s: %s" % [str(k), str(v)])
	lines.append("")
	lines.append("ПОСЛЕДНИЕ СОБЫТИЯ ЖУРНАЛА (%s):" % LOG_PATH)
	lines.append("-".repeat(60))
	lines.append(log_tail(100))
	lines.append("")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines))
		f.close()
	var abs_path := ProjectSettings.globalize_path(path)
	_append("REPORT SAVED: " + abs_path)
	return abs_path
