extends Node
## Аудиосистема Stream Breaker.
## Шины: Master → Music / SFX / Ambience. Три темы (menu / game / sandbox) с кроссфейдом,
## банки вариаций ударов, шаги, эмбиент толпы, реакции толпы, стингеры и общий mute (M).

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENCE := "Ambience"

const SOUND_NAMES := [
	"ui_click", "equip", "hammer_swing", "debris", "collapse",
	"glass", "prop_break", "explosion", "donate", "task_complete", "task_fail",
	"trampoline", "splash", "boost", "land", "creak", "hurt", "c4_beep", "c4_place", "c4_tick",
	"pistol_shot", "rocket_launch", "laser_hit", "coin", "kub_beep", "story_pop",
	"crowd_cheer", "crowd_ooh", "crowd_aww",
]

## Банки вариаций: при Sfx.play("hammer_hit") случайно выбирается один из файлов.
const SOUND_BANKS := {
	"hammer_hit": ["hammer_hit", "hammer_hit_2", "hammer_hit_3", "hammer_hit_4", "hammer_hit_5"],
	"glass": ["glass", "glass_2", "glass_3", "glass_4"],
	"explosion": ["explosion", "explosion_2", "explosion_3", "explosion_4"],
	"debris": ["debris", "debris_2", "debris_3", "debris_4"],
	"prop_break": ["prop_break", "prop_break_2", "prop_break_3"],
	"land": ["land", "land_2", "land_3"],
	"hurt": ["hurt", "hurt_2", "hurt_3"],
	"collapse": ["collapse", "collapse_2"],
	"creak": ["creak", "creak_2", "creak_3"],
	"footstep": ["footstep_1", "footstep_2", "footstep_3", "footstep_4", "footstep_5", "footstep_6"],
}

const WAV_LOOPS := ["drill_loop", "rain_loop", "jet_loop", "fire_loop", "laser_loop", "wind_loop", "plane_loop", "crowd_loop"]
const STINGERS := ["stinger_start", "stinger_victory", "stinger_fail", "stinger_trend"]

## Музыкальные темы (все — бесшовные OGG-петли).
const MUSIC_TRACKS := {
	"game": "res://assets/audio/music_loop.ogg",
	"menu": "res://assets/audio/music_menu.ogg",
	"sandbox": "res://assets/audio/music_sandbox.ogg",
}
const MUSIC_TRIM_DB := {"game": 0.0, "menu": 1.0, "sandbox": 0.5}

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _drill: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _jet: AudioStreamPlayer
var _fire: AudioStreamPlayer
var _laser: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _plane: AudioStreamPlayer
var _crowd: AudioStreamPlayer
var _crowd_fx: AudioStreamPlayer
var _stinger: AudioStreamPlayer
var _music: AudioStreamPlayer
var _music_prev: AudioStreamPlayer
var _music_prev_speed := 55.0

var _drill_target_db := -80.0
var _drill_on := false
var _jet_target_db := -80.0
var _fire_target_db := -80.0
var _laser_target_db := -80.0
var _wind_target_db := -80.0
var _plane_target_db := -80.0
var _crowd_base_db := -80.0
var _last_played: Dictionary = {}
var _music_gain := 0.8
var _sfx_gain := 0.9
var _music_base_db := -16.0
var _music_paused_db := -23.5
var _music_paused := false
var _music_time_scale := -1.0
var _music_current_key := ""
var _master_muted := false
var _buses_ready := false


func _db(gain: float) -> float:
	if gain <= 0.001:
		return -80.0
	return linear_to_db(clampf(gain, 0.0, 1.0))


func _ensure_buses() -> void:
	if _buses_ready:
		return
	for bus_name in [BUS_MUSIC, BUS_SFX, BUS_AMBIENCE]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus_name), false)
	_buses_ready = true
	AudioServer.set_bus_mute(0, _master_muted)


func _set_master_mute(muted: bool) -> void:
	AudioServer.set_bus_mute(0, muted)


func set_master_muted(muted: bool) -> void:
	_master_muted = muted
	_set_master_mute(muted)


func toggle_master_mute() -> bool:
	_master_muted = not _master_muted
	_set_master_mute(_master_muted)
	return _master_muted


func is_master_muted() -> bool:
	return _master_muted


func set_volumes(music_gain: float, sfx_gain: float) -> void:
	_music_gain = clampf(music_gain, 0.0, 1.0)
	_sfx_gain = clampf(sfx_gain, 0.0, 1.0)
	if _music != null:
		_music.volume_db = _music_target_db()


func get_music_gain() -> float:
	return _music_gain


func get_sfx_gain() -> float:
	return _sfx_gain


func get_music_track() -> String:
	return _music_current_key


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	# одиночные звуки
	for n in SOUND_NAMES:
		_streams[n] = _load_stream("res://assets/audio/%s.wav" % n)
	# банки вариаций
	for bank_name in SOUND_BANKS.keys():
		var arr: Array = []
		for file_name in SOUND_BANKS[bank_name]:
			var s := _load_stream("res://assets/audio/%s.wav" % str(file_name))
			if s != null:
				arr.append(s)
		_streams[bank_name] = arr
	# стингеры
	for n in STINGERS:
		_streams[n] = _load_stream("res://assets/audio/%s.wav" % n)
	# музыкальные темы
	for key in MUSIC_TRACKS.keys():
		var ms := _load_stream(str(MUSIC_TRACKS[key]))
		if ms is AudioStreamOggVorbis:
			ms.loop = true
			ms.loop_offset = 0.0
		_streams["music_" + str(key)] = ms
	# зацикленные WAV-петли
	for n in WAV_LOOPS:
		var s := _load_stream("res://assets/audio/%s.wav" % n)
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
		_streams[n] = s
	# пул одноразовых голосов
	for i in 20:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_pool.append(p)
	_drill = _make_loop_player("drill_loop", -80.0, BUS_SFX)
	_rain = _make_loop_player("rain_loop", -25.0, BUS_AMBIENCE)
	_jet = _make_loop_player("jet_loop", -80.0, BUS_SFX)
	_fire = _make_loop_player("fire_loop", -80.0, BUS_SFX)
	_laser = _make_loop_player("laser_loop", -80.0, BUS_SFX)
	_wind = _make_loop_player("wind_loop", -80.0, BUS_AMBIENCE)
	_plane = _make_loop_player("plane_loop", -80.0, BUS_AMBIENCE)
	_crowd = _make_loop_player("crowd_loop", -80.0, BUS_AMBIENCE)
	_crowd_fx = AudioStreamPlayer.new()
	_crowd_fx.bus = BUS_AMBIENCE
	add_child(_crowd_fx)
	_stinger = AudioStreamPlayer.new()
	_stinger.bus = BUS_MUSIC
	add_child(_stinger)
	# по умолчанию звучит спокойная тема меню; main переключит её по состоянию игры
	_music_prev = null
	_music = null
	set_music_track("menu", 0.05)


func _load_stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	return null


func _make_loop_player(stream_name: String, vol: float, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.stream = _streams.get(stream_name)
	p.volume_db = vol
	add_child(p)
	if p.stream != null:
		p.play()
	return p


# ====================================================================== MUSIC
func _music_target_db() -> float:
	if _music_gain <= 0.001:
		return -80.0
	var base := _music_paused_db if _music_paused else _music_base_db
	var trim: float = float(MUSIC_TRIM_DB.get(_music_current_key, 0.0))
	return base + trim + _db(_music_gain)


func set_music_track(key: String, fade: float = 0.6) -> void:
	if not MUSIC_TRACKS.has(key):
		key = "game"
	if key == _music_current_key and _music != null and _music.playing:
		return
	var stream: AudioStream = _streams.get("music_" + key)
	if stream == null:
		return
	# старая тема плавно уходит, новая начинается с тишины и поднимается в _process
	if _music_prev != null and is_instance_valid(_music_prev):
		_music_prev.stop()
		_music_prev.queue_free()
		_music_prev = null
	if _music != null and is_instance_valid(_music):
		if fade > 0.02 and _music.playing:
			_music_prev = _music
			_music_prev_speed = 62.0 / maxf(fade, 0.2)
		else:
			_music.stop()
			_music.queue_free()
			_music = null
	_music_current_key = key
	var target_db := _music_target_db()
	var player := AudioStreamPlayer.new()
	player.bus = BUS_MUSIC
	player.stream = stream
	player.volume_db = maxf(-60.0, target_db - 10.0)
	add_child(player)
	player.play()
	_music = player
	_music.pitch_scale = clampf(Engine.time_scale, 0.1, 3.0)


## Скорость музыки следует за скоростью времени (Engine.time_scale):
## в песочнице ползунок «СКОРОСТЬ ВРЕМЕНИ» ускоряет или замедляет трек вместе с миром.
func set_music_speed(scale_f: float) -> void:
	var s := clampf(scale_f, 0.1, 3.0)
	if _music != null and not is_equal_approx(_music_time_scale, s):
		_music_time_scale = s
		_music.pitch_scale = s
		if _music_prev != null and is_instance_valid(_music_prev):
			_music_prev.pitch_scale = s


func get_music_speed() -> float:
	return _music_time_scale if _music_time_scale > 0.0 else 1.0


func set_paused(paused: bool) -> void:
	_music_paused = paused
	_rain.volume_db = -42.0 if paused else -25.0
	if _music != null:
		_music.volume_db = _music_target_db()


func play_stinger(stinger_name: String, vol_db: float = 0.0) -> void:
	var s: AudioStream = _streams.get(stinger_name)
	if s == null:
		return
	_stinger.stream = s
	_stinger.volume_db = vol_db - 1.0 + _db(_music_gain)
	_stinger.play()


# ====================================================================== SFX
func play(sound: String, vol_db: float = 0.0, pitch: float = 1.0, pitch_rand: float = 0.0, min_interval: float = 0.0) -> void:
	var entry = _streams.get(sound)
	if entry == null:
		return
	var s: AudioStream = null
	if entry is Array:
		if entry.is_empty():
			return
		s = entry[randi() % entry.size()]
	else:
		s = entry as AudioStream
	if s == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if min_interval > 0.0 and now - float(_last_played.get(sound, -100.0)) < min_interval:
		return
	_last_played[sound] = now
	var p: AudioStreamPlayer = null
	for i in _pool.size():
		var cand := _pool[(_next + i) % _pool.size()]
		if not cand.playing:
			p = cand
			_next = (_next + i + 1) % _pool.size()
			break
	if p == null:
		p = _pool[_next]
		_next = (_next + 1) % _pool.size()
	p.stream = s
	p.bus = BUS_SFX
	p.volume_db = vol_db + _db(_sfx_gain)
	p.pitch_scale = maxf(0.05, pitch + randf_range(-pitch_rand, pitch_rand))
	p.play()


## Реакция зала: kind = "cheer" / "ooh" / "aww".
func play_crowd_reaction(kind: String, vol_db: float = -6.0) -> void:
	var s: AudioStream = _streams.get("crowd_" + kind)
	if s == null or _music_paused:
		return
	_crowd_fx.stream = s
	_crowd_fx.volume_db = vol_db + _db(_sfx_gain)
	_crowd_fx.pitch_scale = randf_range(0.97, 1.04)
	_crowd_fx.play()


## Громкость гула толпы: 0 — тишина, 1 — переполненный стадион.
func set_crowd(intensity: float) -> void:
	var v := clampf(intensity, 0.0, 1.0)
	_crowd_base_db = -80.0 if v <= 0.01 else lerpf(-30.0, -16.0, v)


func get_crowd_db() -> float:
	return _crowd_base_db


func set_drill(active: bool) -> void:
	_drill_on = active
	_drill_target_db = -9.0 if active else -80.0


func set_jetpack(active: bool) -> void:
	_jet_target_db = -8.0 if active else -80.0


func set_fire(intensity: float) -> void:
	_fire_target_db = -80.0 if intensity <= 0.01 else lerpf(-34.0, -14.0, clampf(intensity, 0.0, 1.0))


func set_laser(active: bool) -> void:
	_laser_target_db = -11.0 if active else -80.0


## Ветер/разгерметизация кабины: 0 — тишина, 1 — полный рёв.
func set_wind(intensity: float) -> void:
	_wind_target_db = -80.0 if intensity <= 0.01 else lerpf(-30.0, -5.0, clampf(intensity, 0.0, 1.0))


## Гул двигателей лайнера: 0 — тишина, 1 — взлётный режим.
func set_plane_engine(intensity: float) -> void:
	_plane_target_db = -80.0 if intensity <= 0.01 else lerpf(-28.0, -9.0, clampf(intensity, 0.0, 1.0))


func stop_loops() -> void:
	_drill_on = false
	_drill_target_db = -80.0
	_jet_target_db = -80.0
	_fire_target_db = -80.0
	_laser_target_db = -80.0
	_wind_target_db = -80.0
	_plane_target_db = -80.0
	_crowd_base_db = -80.0
	if _drill != null:
		_drill.stop()
		_drill.volume_db = -80.0
		_drill.play()
	if _jet != null:
		_jet.volume_db = -80.0
	if _wind != null:
		_wind.volume_db = -80.0
	if _plane != null:
		_plane.volume_db = -80.0
	if _crowd_fx != null:
		_crowd_fx.stop()


func _process(delta: float) -> void:
	# Музыка всегда звучит со скоростью игрового времени.
	set_music_speed(Engine.time_scale)
	if _music != null and is_instance_valid(_music):
		_music.volume_db = move_toward(_music.volume_db, _music_target_db(), delta * 48.0)
	if _music_prev != null and is_instance_valid(_music_prev):
		_music_prev.volume_db = move_toward(_music_prev.volume_db, -80.0, delta * _music_prev_speed)
		if _music_prev.volume_db <= -79.0:
			_music_prev.stop()
			_music_prev.queue_free()
			_music_prev = null
	if _crowd != null:
		var ctarget := _crowd_base_db
		if ctarget > -79.0:
			ctarget += _db(_sfx_gain) - (8.0 if _music_paused else 0.0)
		_crowd.volume_db = move_toward(_crowd.volume_db, ctarget, delta * 26.0)
	if _drill != null:
		_drill.volume_db = move_toward(_drill.volume_db, _drill_target_db, delta * 140.0)
	if _drill_on and not _drill.playing and _drill.stream != null:
		_drill.play()
	if _jet != null:
		_jet.volume_db = move_toward(_jet.volume_db, _jet_target_db, delta * 95.0)
	if _fire != null:
		_fire.volume_db = move_toward(_fire.volume_db, _fire_target_db, delta * 70.0)
	if _laser != null:
		_laser.volume_db = move_toward(_laser.volume_db, _laser_target_db, delta * 190.0)
	if _wind != null:
		_wind.volume_db = move_toward(_wind.volume_db, _wind_target_db, delta * 80.0)
	if _plane != null:
		_plane.volume_db = move_toward(_plane.volume_db, _plane_target_db, delta * 55.0)
