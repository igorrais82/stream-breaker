class_name PadHint
extends RefCounted
## Подсказки с картинками кнопок геймпада.
## Текст для геймпада содержит токены вида {a}, {rt}, {lb}, {dpad_left}, {ls} —
## PadHint заменяет их на PNG-иконки текущей раскладки (Xbox / PlayStation).
## Если игрок пользуется клавиатурой/мышью, показывается обычный текст с клавишами.

const DEFAULT_ICON_RATIO := 1.35


## Превращает текст с токенами {btn} в BBCode с [img] иконками геймпада.
static func pad_bbcode(text: String, icon_px: int = 20, fam: String = "") -> String:
	var out := text
	var f := fam if fam != "" else Pad.family
	var px := maxi(12, icon_px)
	for btn in Pad.BUTTONS:
		var token := "{" + str(btn) + "}"
		if out.contains(token):
			var p := Pad.glyph_path(str(btn), f)
			out = out.replace(token, "[img=%dx%d]%s[/img]" % [px, px, p])
	return out


## Создаёт RichTextLabel, оформленный под подсказки (шрифт UITheme, обводка, перенос).
## align: "left" | "center" | "right".
static func make_rich(size: int = 8, color: Color = UITheme.WHITE, outline: int = 0, align: String = "left") -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.selection_enabled = false
	r.context_menu_enabled = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", UITheme.body_font())
	r.add_theme_font_override("bold_font", UITheme.body_font())
	r.add_theme_font_size_override("normal_font_size", UITheme.fs(size))
	r.add_theme_font_size_override("bold_font_size", UITheme.fs(size))
	r.add_theme_color_override("default_color", color)
	if outline > 0:
		r.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.92))
		r.add_theme_constant_override("outline_size", maxi(2, outline - 1))
	r.set_meta("pad_size", size)
	r.set_meta("pad_outline", outline)
	r.set_meta("pad_align", align)
	r.set_meta("pad_icon_px", maxi(16, int(round(float(UITheme.fs(size)) * DEFAULT_ICON_RATIO))))
	r.text = ""
	return r


## Заполняет RichTextLabel: kb_text — обычная подсказка с клавишами, pad_text — с токенами {btn}.
static func apply(rtl: RichTextLabel, kb_text: String, pad_text: String) -> void:
	if rtl == null:
		return
	var size := int(rtl.get_meta("pad_size", 8))
	var align := str(rtl.get_meta("pad_align", "left"))
	var px := int(rtl.get_meta("pad_icon_px", maxi(16, int(round(float(UITheme.fs(size)) * DEFAULT_ICON_RATIO)))))
	var t := ""
	if Pad.using_gamepad and pad_text != "":
		t = pad_bbcode(pad_text, px)
	else:
		t = kb_text.replace("[", "[lb]")
	if align != "left" and t != "":
		t = "[%s]%s[/%s]" % [align, t, align]
	rtl.text = t


## Текст-подсказка для геймпада без картинок (например, для консольных логов).
static func pad_plain(pad_text: String) -> String:
	var out := pad_text
	for btn in Pad.BUTTONS:
		var token := "{" + str(btn) + "}"
		if out.contains(token):
			out = out.replace(token, Pad.button_text(str(btn)))
	return out


## Маленькая иконка кнопки геймпада (TextureRect) для кнопок и легенд.
static func make_icon(btn: String, px: int = 22) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = Pad.glyph_tex(btn)
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tr
