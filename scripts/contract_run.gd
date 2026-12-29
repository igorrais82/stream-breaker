extends RefCounted
## Один активный контракт стрима: цель, ограничения, звёздный рейтинг и выплата.
## Данные контракта берутся из ProfileData.CONTRACTS (data-driven), а этот класс
## только считает результат в момент финализации стрима.

var map_id := ""
var cfg: Dictionary = {}
var started := false
var finalized := false
var elapsed := 0.0
var progress_pct := 0.0
var peak_viewers := 0
var completed_tasks := 0
var failed_tasks := 0
var death := false
var clips := 0
var result: Dictionary = {}
var special: Dictionary = {}


func start(p_map_id: String, p_cfg: Dictionary) -> void:
	map_id = p_map_id
	cfg = p_cfg.duplicate(true)
	started = true
	finalized = false
	elapsed = 0.0
	progress_pct = 0.0
	peak_viewers = 0
	completed_tasks = 0
	failed_tasks = 0
	death = false
	clips = 0
	result = {}
	var sp = cfg.get("special", null)
	special = (sp as Dictionary).duplicate(true) if sp is Dictionary else {}


func tutorial_contract(p_map_id: String, p_cfg: Dictionary) -> void:
	start(p_map_id, p_cfg)
	cfg["goal_progress"] = 0.0
	cfg["goal_viewers"] = 0
	cfg["goal_tasks"] = 0
	cfg["payout"] = 0


func star_payout(stars: int) -> int:
	if stars <= 0:
		return 0
	var base := int(cfg.get("payout", 0))
	var step := float(cfg.get("star_step", 0.35))
	if stars == 1:
		return base
	if stars == 2:
		return base + int(round(float(base) * step))
	return base + int(round(float(base) * step * 2.0))


## Считает звёзды и выплату по текущим метрикам. Чистая функция — можно вызывать в тестах.
## Особое условие заказа выполнено? Для nofire значение — число возгораний (нужен 0),
## для остальных — счётчик (нужно >= target).
static func special_satisfied(sp: Dictionary, value: float) -> bool:
	if sp.is_empty():
		return false
	var t := str(sp.get("type", ""))
	if t == "nofire":
		return value <= float(sp.get("target", 0)) + 0.0001
	return value + 0.0001 >= float(sp.get("target", 1))


func compute(progress: float, peak: int, tasks: int, time_s: float, dead: bool, failed: int = 0, clip_count: int = 0, special_value: float = 0.0) -> Dictionary:
	var gp := float(cfg.get("goal_progress", 100.0))
	var gv := int(cfg.get("goal_viewers", 0))
	var gt := int(cfg.get("goal_tasks", 0))
	var par := float(cfg.get("par_time", 9999.0))
	var stars := 0
	var fail_reason := ""
	if dead:
		fail_reason = "death"
	elif progress + 0.0001 < gp:
		fail_reason = "progress"
	else:
		stars = 1
		if peak >= gv and tasks >= gt:
			stars = 2
			# Один случайный провал задания не должен сжигать 3★: допускаем не больше одного.
			if time_s <= par and failed <= 1:
				stars = 3
	var payout := star_payout(stars)
	# Бонус за клипы: небольшая надбавка к выплате (не влияет на звёзды).
	var clip_bonus := int(cfg.get("clip_bonus", 0)) * maxi(0, clip_count) if stars > 0 else 0
	var sp_done := (not special.is_empty()) and special_satisfied(special, special_value)
	var total_payout := payout + clip_bonus
	return {
		"map_id": map_id,
		"stars": stars,
		"max_stars": 3,
		"payout": total_payout,
		"base_payout": payout,
		"clip_bonus": clip_bonus,
		"success": stars >= 1,
		"fail_reason": fail_reason,
		"progress": progress,
		"goal_progress": gp,
		"peak_viewers": peak,
		"goal_viewers": gv,
		"tasks": tasks,
		"goal_tasks": gt,
		"elapsed": time_s,
		"par_time": par,
		"failed_tasks": failed,
		"death": dead,
		"clips": clip_count,
		"title": str(cfg.get("title", "")),
		"payout_2": star_payout(2),
		"payout_3": star_payout(3),
		"special_done": sp_done,
		"special_value": special_value,
		"special_title": str(special.get("title", "")),
		"special_target": float(special.get("target", 0)),
	}


func evaluate(progress: float, peak: int, tasks: int, time_s: float, dead: bool, failed: int = 0, clip_count: int = 0, special_value: float = 0.0) -> Dictionary:
	result = compute(progress, peak, tasks, time_s, dead, failed, clip_count, special_value)
	result["aborted"] = false
	finalized = true
	return result


func finalize_aborted(progress: float, peak: int, tasks: int, time_s: float) -> Dictionary:
	result = compute(progress, peak, tasks, time_s, false, 0, 0)
	result["stars"] = 0
	result["payout"] = 0
	result["base_payout"] = 0
	result["clip_bonus"] = 0
	result["success"] = false
	result["fail_reason"] = "aborted"
	result["aborted"] = true
	finalized = true
	return result


static func stars_text(stars: int) -> String:
	var s := ""
	for i in 3:
		s += "★" if i < stars else "☆"
	return s
