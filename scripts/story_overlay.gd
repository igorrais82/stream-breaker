class_name StoryOverlay
extends Control
## Оверлей сюжетных сцен (радиопереговоры, финал) и архива «РАДИО».
## Слайды листаются кнопками, Space / Enter / → / ЛКМ — вперёд, ← / Backspace — назад, Esc — закрыть.
## Клавиатуру обрабатывает main.gd (через next()/prev()/close()), мышь — кнопки самого оверлея.

signal finished(scene_id: String)

const ACCENTS := {
	"РАДИО": Color("#ffd447"),
	"В ЭФИРЕ": Color("#4de8ff"),
	"VIBESTREAM": Color("#ff4d8d"),
	"ПРЯМОЙ ЭФИР": Color("#62f58f"),
	"ЭФИР": Color("#b596ff"),
	"ЗА КАДРОМ": Color("#ff9b54"),
}

var scene_id := ""
var archive_mode := false
var _slides: Array = []
var _index := 0
var _kicker: Label
var _title: Label
var _speaker: Label
var _tag: Label
var _text: Label
var _dots: Label
var _counter: Label
var _prev_btn: Button
var _next_btn: Button
var _close_btn: Button
var _built := false


func _init() -> void:
	name = "StoryOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false


func is_open() -> bool:
	return visible


func _build() -> void:
	if _built:
		return
	_built = true
	var scrim := ColorRect.new()
	scrim.color = Color(0.015, 0.02, 0.045, 0.9)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.04, 0.06, 0.105, 0.99), UITheme.CYAN, 3))
	panel.custom_minimum_size = Vector2(920, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	_kicker = UITheme.label("", 8, UITheme.MUTED, 3)
	_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_kicker)
	_title = UITheme.label("", 24, UITheme.YELLOW, 4)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	var sep0 := ColorRect.new()
	sep0.color = Color(1, 1, 1, 0.12)
	sep0.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep0)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	_speaker = UITheme.label("", 15, UITheme.WHITE, 3)
	_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_speaker)
	_tag = UITheme.label("", 8, UITheme.CYAN, 2)
	_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_tag)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.style(Color(0.02, 0.03, 0.06, 0.92), Color(1, 1, 1, 0.1), 1, 0, 0, 22, 20, 22, 20, 2))
	box.custom_minimum_size = Vector2(860, 190)
	v.add_child(box)
	_text = UITheme.label("", 12, Color(0.93, 0.95, 0.99), 1)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(_text)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	v.add_child(foot)
	_prev_btn = UITheme.make_button("← НАЗАД", 9, UITheme.WHITE, 16, 10)
	_prev_btn.custom_minimum_size = Vector2(170, 44)
	_prev_btn.pressed.connect(prev)
	foot.add_child(_prev_btn)
	_dots = UITheme.label("", 12, UITheme.YELLOW, 2)
	_dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_dots)
	_counter = UITheme.label("", 8, UITheme.MUTED, 2)
	_counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_counter)
	_next_btn = UITheme.make_button("ДАЛЕЕ ▶", 11, UITheme.CYAN, 20, 10)
	_next_btn.custom_minimum_size = Vector2(220, 44)
	_next_btn.pressed.connect(next)
	foot.add_child(_next_btn)
	_close_btn = UITheme.make_button("ЗАКРЫТЬ", 9, UITheme.PINK, 16, 10)
	_close_btn.custom_minimum_size = Vector2(150, 44)
	_close_btn.pressed.connect(close)
	_close_btn.visible = false
	foot.add_child(_close_btn)


## Открыть сцену по id. archive_mode=true — просмотр из архива (без отметки о просмотре).
func show_scene(id: String, p_archive_mode: bool = false) -> void:
	_build()
	var data := StoryData.scene(id)
	if data.is_empty():
		return
	scene_id = id
	archive_mode = p_archive_mode
	_slides = data.get("slides", [])
	_index = 0
	_kicker.text = Loc.t(str(data.get("kicker", "")))
	_title.text = Loc.t(str(data.get("title", "")))
	_close_btn.visible = p_archive_mode
	visible = true
	move_to_front()
	_render()


func _render() -> void:
	if _slides.is_empty():
		return
	var s: Dictionary = _slides[_index]
	var speaker := str(s.get("speaker", ""))
	var tag := str(s.get("tag", ""))
	_speaker.text = Loc.t(speaker)
	_tag.text = Loc.t(tag)
	var tag_col: Color = ACCENTS.get(tag, UITheme.CYAN)
	_tag.add_theme_color_override("font_color", tag_col)
	_text.text = Loc.t(str(s.get("text", "")))
	_prev_btn.disabled = _index <= 0
	var last := _index >= _slides.size() - 1
	_next_btn.text = Loc.t(("ЗАКРЫТЬ ▶" if archive_mode else "ЗАВЕРШИТЬ ▶") if last else "ДАЛЕЕ ▶")
	var dots := ""
	for i in _slides.size():
		dots += "● " if i == _index else "○ "
	_dots.text = dots.strip_edges()
	_counter.text = "%d / %d" % [_index + 1, _slides.size()]


func next() -> void:
	if not visible:
		return
	Sfx.play("ui_click")
	if _index >= _slides.size() - 1:
		_finish()
		return
	_index += 1
	_render()


func prev() -> void:
	if not visible or _index <= 0:
		return
	Sfx.play("ui_click")
	_index -= 1
	_render()


func close() -> void:
	if not visible:
		return
	Sfx.play("ui_click")
	var id := scene_id
	visible = false
	finished.emit(id)


func _finish() -> void:
	Sfx.play("story_pop", -4.0)
	var id := scene_id
	visible = false
	finished.emit(id)
