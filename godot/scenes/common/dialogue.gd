## پنجره‌ی گفت‌وگو: چهره‌ی شخصیت، متن تایپ‌شونده، دکمه‌ی ادامه یا گزینه‌های انتخاب
## استفاده: await dialogue.say("advisor", "happy", "...")   /   var i: int = await dialogue.ask("minister", "angry", "...", ["الف", "ب"])
extends Control

signal _closed(choice: int)

var _dim: ColorRect
var _box: PanelContainer
var _portrait: TextureRect
var _name: Label
var _role: Label
var _text: RichTextLabel
var _choices: VBoxContainer
var _hint: Label
var _typing := false
var _tween: Tween
var _options: Array = []
var auto_pick := -1  ## autoplay: گزینه‌ی انتخاب بعدی (۱- یعنی --pick)
var _accepting := false


func _ready() -> void:
	theme = GameState.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.04, 0.08, 0.45)
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_box = PanelContainer.new()
	add_child(_box)
	_box.custom_minimum_size = Vector2(1060, 230)
	var sb := ThemeBuilder.box(Color("fffaf0"), 22, ThemeBuilder.ACCENT2, 4, 16, 26)
	sb.content_margin_right = 250
	_box.add_theme_stylebox_override("panel", sb)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_box.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	_name = ThemeBuilder.label("", "Heading", 26)
	head.add_child(_name)
	_role = ThemeBuilder.label("", "Muted", 17)
	_role.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_role)
	_text = RichTextLabel.new()
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.text_direction = Control.TEXT_DIRECTION_RTL
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(760, 70)
	_text.add_theme_font_size_override("normal_font_size", 22)
	_text.add_theme_font_size_override("bold_font_size", 22)
	v.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 8)
	v.add_child(_choices)
	_hint = ThemeBuilder.label("برای ادامه کلیک کن ◀", "Muted", 15)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(_hint)

	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.size = Vector2(250, 272)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait)


func say(who: String, expr: String, text: String) -> void:
	await _open(who, expr, text, [])


func ask(who: String, expr: String, text: String, options: Array) -> int:
	return await _open(who, expr, text, options)


func _open(who: String, expr: String, text: String, options: Array) -> int:
	var p: Dictionary = Portraits.PEOPLE[who]
	_portrait.texture = Portraits.tex(who, expr)
	_name.text = p.name
	_name.add_theme_color_override("font_color", p.color)
	_role.text = p.role
	_text.text = text
	_text.visible_ratio = 0.0
	_options = options
	for c in _choices.get_children():
		c.queue_free()
	_choices.visible = false
	_hint.visible = false

	var vp := get_viewport_rect().size
	_box.reset_size()
	_box.position = Vector2((vp.x - _box.size.x) / 2.0, vp.y - _box.size.y - 40)
	visible = true
	_dim.modulate.a = 0.0
	_box.modulate.a = 0.0
	_portrait.modulate.a = 0.0
	var target_y := _box.position.y
	_box.position.y += 40
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.25)
	tw.tween_property(_box, "modulate:a", 1.0, 0.25)
	tw.tween_property(_box, "position:y", target_y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_portrait, "modulate:a", 1.0, 0.3).set_delay(0.1)
	await tw.finished
	_portrait.position = Vector2(_box.position.x + _box.size.x - 245, _box.position.y + _box.size.y - 272 - 8)

	Sfx.play("open")
	_typing = true
	_accepting = true
	var chars := maxi(1, _text.get_total_character_count())
	_tween = create_tween()
	_tween.tween_property(_text, "visible_ratio", 1.0, chars * 0.022)
	_tween.tween_callback(_finish_typing)
	if GameState.debug.has("autoplay"):
		_auto.call_deferred()
	var choice: int = await _closed
	_accepting = false
	var out := create_tween().set_parallel(true)
	out.tween_property(_dim, "modulate:a", 0.0, 0.2)
	out.tween_property(_box, "modulate:a", 0.0, 0.2)
	out.tween_property(_portrait, "modulate:a", 0.0, 0.2)
	await out.finished
	visible = false
	return choice


func _finish_typing() -> void:
	if _tween and _tween.is_running():
		_tween.kill()
	_text.visible_ratio = 1.0
	_typing = false
	if _options.is_empty():
		_hint.visible = true
	else:
		_choices.visible = true
		for i in _options.size():
			var b := Button.new()
			b.theme_type_variation = "ChoiceButton"
			b.text = "%s) %s" % [["الف", "ب", "پ", "ت"][i], _options[i]]
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.pressed.connect(func(): Sfx.play("click"); _closed.emit(i))
			_choices.add_child(b)
	_relayout.call_deferred()
	await get_tree().process_frame
	_relayout()


## بعد از اضافه شدن گزینه‌ها اندازه‌ی کادر عوض می‌شود؛ کادر و چهره را دوباره جا بده
func _relayout() -> void:
	_box.reset_size()
	var vp := get_viewport_rect().size
	_box.position = Vector2((vp.x - _box.size.x) / 2.0, vp.y - _box.size.y - 40)
	_portrait.position = Vector2(_box.position.x + _box.size.x - 245, _box.position.y + _box.size.y - 272 - 8)


## کلیک روی هر جای صفحه (حتی روی خود کادر) گفت‌وگو را جلو می‌برد؛ دکمه‌های گزینه جدا کار می‌کنند
func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if _typing or _options.is_empty():
		get_viewport().set_input_as_handled()
		_advance()


func _unhandled_input(e: InputEvent) -> void:
	if visible and (e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_select")):
		get_viewport().set_input_as_handled()
		_advance()


func _advance() -> void:
	if not _accepting:
		return
	if _typing:
		_finish_typing()
	elif _options.is_empty():
		_closed.emit(-1)


func _auto() -> void:
	await get_tree().create_timer(0.05).timeout
	_finish_typing()
	if GameState.debug.has("hold") and not _options.is_empty():
		return
	if _options.is_empty():
		_closed.emit(-1)
		return
	var i := auto_pick if auto_pick >= 0 else int(GameState.debug.get("pick", "0"))
	auto_pick = -1
	_closed.emit(clampi(i, 0, _options.size() - 1))
