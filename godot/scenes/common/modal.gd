## پنجره‌ی میانی عمومی (نتیجه، اخراج، منوی توقف)
## استفاده: var i: int = await modal.open("عنوان", "[b]متن[/b]", [["دکمه", "PrimaryButton"], ...], extra_control, stars)
extends Control

signal _chosen(i: int)

var _dim: ColorRect
var _box: PanelContainer
var _v: VBoxContainer


func _ready() -> void:
	theme = GameState.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.04, 0.08, 0.6)
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", ThemeBuilder.box(ThemeBuilder.PANEL, 26, ThemeBuilder.ACCENT2, 4, 24, 34))
	add_child(_box)
	_v = VBoxContainer.new()
	_v.add_theme_constant_override("separation", 14)
	_box.add_child(_v)


func open(title: String, body: String, buttons: Array, extra: Control = null, stars: int = -1) -> int:
	for c in _v.get_children():
		c.queue_free()
	var t := ThemeBuilder.label(title, "Title", 36)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_v.add_child(t)
	var star_nodes := []
	if stars >= 0:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 18)
		_v.add_child(row)
		for i in 3:
			var s := Label.new()
			s.text = "★"
			s.add_theme_font_size_override("font_size", 72)
			s.add_theme_color_override("font_color", Color("d8cfbd"))
			s.pivot_offset = Vector2(30, 50)
			row.add_child(s)
			star_nodes.append(s)
	if body != "":
		var b := RichTextLabel.new()
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.text_direction = Control.TEXT_DIRECTION_RTL
		b.bbcode_enabled = true
		b.fit_content = true
		b.scroll_active = false
		b.custom_minimum_size.x = 640
		b.add_theme_font_size_override("normal_font_size", 19)
		b.add_theme_font_size_override("bold_font_size", 19)
		b.text = body
		_v.add_child(b)
	if extra:
		_v.add_child(extra)
	var br := HBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	br.add_theme_constant_override("separation", 14)
	_v.add_child(br)
	for i in buttons.size():
		var btn := Button.new()
		btn.text = buttons[i][0]
		btn.theme_type_variation = buttons[i][1] if buttons[i].size() > 1 else "SecondaryButton"
		btn.custom_minimum_size.x = 170
		btn.pressed.connect(func(): Sfx.play("click"); _chosen.emit(i))
		br.add_child(btn)

	visible = true
	await get_tree().process_frame
	_box.reset_size()
	var vp := get_viewport_rect().size
	_box.position = (vp - _box.size) / 2.0
	_box.pivot_offset = _box.size / 2.0
	_box.scale = Vector2(0.85, 0.85)
	_box.modulate.a = 0.0
	_dim.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_dim, "modulate:a", 1.0, 0.25)
	tw.tween_property(_box, "modulate:a", 1.0, 0.25)
	tw.tween_property(_box, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# ستاره‌ها یکی‌یکی
	for i in mini(stars, 3):
		var st: Label = star_nodes[i]
		var stw := create_tween()
		stw.tween_interval(0.5 + i * 0.35)
		stw.tween_callback(func(): Sfx.play("star", 1.0 + i * 0.15); st.add_theme_color_override("font_color", Color("f2b632")))
		stw.tween_property(st, "scale", Vector2(1.5, 1.5), 0.12)
		stw.tween_property(st, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	var i: int = await _chosen
	var out := create_tween().set_parallel(true)
	out.tween_property(_dim, "modulate:a", 0.0, 0.2)
	out.tween_property(_box, "modulate:a", 0.0, 0.2)
	await out.finished
	visible = false
	return i
