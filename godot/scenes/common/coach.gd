## راهنمای قدم‌به‌قدم: بقیه‌ی صفحه تاریک می‌شود، بخش هدف روشن می‌ماند و یک کارت توضیح کنارش می‌آید.
## استفاده:
##   await coach.step(rect, "متن", 2, 7)                       ← با دکمه‌ی «بعدی» جلو می‌رود
##   await coach.step(rect, "متن", 3, 7, some_signal)          ← منتظر کار بازیکن در بخش روشن می‌ماند
## اگر بازیکن «رد کردن» را بزند، skipped = true می‌شود و بقیه‌ی قدم‌ها فوراً برمی‌گردند.
extends Control

signal _next

const PAD := 10.0
const DIM := Color(0.06, 0.05, 0.09, 0.66)

var skipped := false
var _hole := Rect2()
var _shades: Array[ColorRect] = []
var _hole_block: Control
var _ring: Control
var _card: PanelContainer
var _portrait: TextureRect
var _text: RichTextLabel
var _count: Label
var _next_btn: Button
var _arrow: Control
var _arrow_up := true
var _t := 0.0


func _ready() -> void:
	theme = GameState.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	for i in 4:
		var r := ColorRect.new()
		r.color = DIM
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(r)
		_shades.append(r)
	_hole_block = Control.new()
	_hole_block.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_hole_block)

	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_arrow = Control.new()
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.size = Vector2(28, 16)
	_arrow.draw.connect(_draw_arrow)
	add_child(_arrow)

	_card = PanelContainer.new()
	_card.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_card.add_theme_stylebox_override("panel", ThemeBuilder.box(ThemeBuilder.PANEL, 18, ThemeBuilder.ACCENT2, 3, 14, 20))
	_card.custom_minimum_size.x = 470
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_card.add_child(row)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.custom_minimum_size = Vector2(76, 84)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_portrait)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var name_l := ThemeBuilder.label(Portraits.PEOPLE.advisor.name, "Heading", 17, ThemeBuilder.ACCENT)
	v.add_child(name_l)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.text_direction = Control.TEXT_DIRECTION_RTL
	_text.custom_minimum_size.x = 350
	_text.add_theme_font_size_override("normal_font_size", 18)
	_text.add_theme_font_size_override("bold_font_size", 18)
	v.add_child(_text)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	_count = ThemeBuilder.label("", "Muted", 14)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_count)
	var skip := Button.new()
	skip.text = "رد کردن راهنما"
	skip.theme_type_variation = "SecondaryButton"
	skip.add_theme_font_size_override("font_size", 15)
	skip.pressed.connect(func(): Sfx.play("click"); skipped = true; _next.emit(); finish())
	foot.add_child(skip)
	_next_btn = Button.new()
	_next_btn.text = "بعدی"
	_next_btn.theme_type_variation = "PrimaryButton"
	_next_btn.add_theme_font_size_override("font_size", 17)
	_next_btn.custom_minimum_size.x = 110
	_next_btn.pressed.connect(func(): Sfx.play("click"); _next.emit())
	foot.add_child(_next_btn)


## یک قدم راهنما. wait_for: سیگنالی که با کار بازیکن پخش می‌شود (در این حالت بخش روشن قابل کلیک است).
func step(rect: Rect2, text: String, idx: int, total: int, wait_for: Signal = Signal(), expr := "neutral") -> void:
	if skipped:
		return
	# دیباگ: --tut_to=n قدم‌های قبل از n را خودکار رد می‌کند (برای اسکرین‌شات)
	if idx < int(GameState.debug.get("tut_to", "0")) and wait_for.is_null():
		return
	_hole = rect.grow(PAD)
	_layout_shades()
	var interactive := not wait_for.is_null()
	_hole_block.visible = not interactive
	_next_btn.visible = not interactive
	_portrait.texture = Portraits.tex("advisor", expr)
	_text.text = text
	_count.text = "%s از %s" % [Fa.num(idx), Fa.num(total)]
	var first := not visible
	visible = true
	_card.reset_size()
	await get_tree().process_frame
	_card.reset_size()
	_place_card()
	if first:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	else:
		_card.modulate.a = 0.0
		create_tween().tween_property(_card, "modulate:a", 1.0, 0.2)
	Sfx.play("click", 1.3)
	if interactive:
		# هر کدام زودتر آمد: کار بازیکن یا «رد کردن»
		# wait_for باید سیگنال بدون آرگومان باشد
		var relay := func() -> void: _next.emit()
		wait_for.connect(relay, CONNECT_ONE_SHOT)
		await _next
		if wait_for.is_connected(relay):
			wait_for.disconnect(relay)
	else:
		await _next


## بستن فوری (مثلاً وقتی فصل تمام شد) تا روی پنجره‌های دیگر نماند
func abort() -> void:
	skipped = true
	_next.emit()
	visible = false
	modulate.a = 1.0


func finish() -> void:
	if not visible:
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	await tw.finished
	visible = false
	modulate.a = 1.0


func _layout_shades() -> void:
	var vs := get_viewport_rect().size
	var h := _hole
	var rects := [
		Rect2(0, 0, vs.x, h.position.y),
		Rect2(0, h.end.y, vs.x, vs.y - h.end.y),
		Rect2(0, h.position.y, h.position.x, h.size.y),
		Rect2(h.end.x, h.position.y, vs.x - h.end.x, h.size.y),
	]
	for i in 4:
		_shades[i].position = rects[i].position
		_shades[i].size = rects[i].size.max(Vector2.ZERO)
	_hole_block.position = h.position
	_hole_block.size = h.size


func _place_card() -> void:
	var vs := get_viewport_rect().size
	var cs := _card.size
	var h := _hole
	var x := clampf(h.get_center().x - cs.x / 2.0, 16.0, vs.x - cs.x - 16.0)
	var y: float
	# کارت بالای بخش روشن، و اگر جا نبود زیرش؛ اگر هیچ‌کدام نشد، داخل خود بخش
	if h.position.y - cs.y - 26.0 >= 8.0:
		y = h.position.y - cs.y - 26.0
		_arrow_up = false
		_arrow.position = Vector2(clampf(h.get_center().x, x + 30, x + cs.x - 30) - 14, y + cs.y)
	elif h.end.y + cs.y + 26.0 <= vs.y - 8.0:
		y = h.end.y + 26.0
		_arrow_up = true
		_arrow.position = Vector2(clampf(h.get_center().x, x + 30, x + cs.x - 30) - 14, y - 16)
	else:
		y = h.position.y + 24.0
		_arrow.position = Vector2(-100, -100)
	_card.position = Vector2(x, y)
	_arrow.queue_redraw()


func _process(dt: float) -> void:
	if visible:
		_t += dt
		_ring.queue_redraw()


func _draw_ring() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	var c := ThemeBuilder.ACCENT2
	c.a = 0.55 + 0.45 * pulse
	_ring.draw_rect(_hole.grow(2.0 + pulse * 3.0), c, false, 3.0)


func _draw_arrow() -> void:
	var c := ThemeBuilder.ACCENT2
	var pts := PackedVector2Array([Vector2(0, 16), Vector2(28, 16), Vector2(14, 0)]) if _arrow_up else PackedVector2Array([Vector2(0, 0), Vector2(28, 0), Vector2(14, 16)])
	_arrow.draw_colored_polygon(pts, c)
