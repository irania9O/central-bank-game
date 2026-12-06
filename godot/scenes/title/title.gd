## صفحه‌ی عنوان: شهر زنده در پس‌زمینه، نام بازی و منو
extends Node2D

const City := preload("res://scenes/level/city3d.gd")
const Modal := preload("res://scenes/common/modal.gd")
const CardsView := preload("res://scenes/encyclopedia/cards_view.gd")

var city: Node2D
var modal: Control
var t := 0.0
var demo_timer := 0.0
var econ: Dictionary


func _ready() -> void:
	city = City.new()
	city.position = Vector2(0, 320)
	add_child(city)
	econ = Economy.create()
	city.update_state(econ, true)
	city.show_info(false)
	city.set_framing(7.0, 30.0)  # بانک‌ها بیرون از کارت منو دیده شوند

	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.theme = GameState.theme
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# کارت منو سمت راست؛ شهر در سمت چپ دیده می‌شود
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ThemeBuilder.box(Color(ThemeBuilder.PANEL, 0.95), 22, ThemeBuilder.LINE, 1, 12, 36))
	card.position = Vector2(40, 90)  # RTL: از راست اندازه‌گیری می‌شود
	card.custom_minimum_size = Vector2(380, 720)
	root.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	card.add_child(col)
	var logo := TextureRect.new()
	logo.texture = load("res://art/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 220)
	col.add_child(logo)
	var sub := ThemeBuilder.label("بازی آموزشی نظریه‌ی مقداری پول", "Heading", 21, ThemeBuilder.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	col.add_child(gap)

	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	col.add_child(menu)
	var started := GameState.total_stars() > 0
	_btn(menu, "ادامه‌ی کمپین" if started else "شروع کمپین", "PrimaryButton", func(): Transition.go("res://scenes/map/map.tscn"))
	_btn(menu, "آزمایشگاه آزاد", "SecondaryButton", func(): Transition.go("res://scenes/level/level.tscn", {}))
	_btn(menu, "دانشنامه", "SecondaryButton", _cards)
	_btn(menu, "تنظیمات", "SecondaryButton", _settings)
	if OS.get_name() != "Web":
		_btn(menu, "خروج", "SecondaryButton", func(): get_tree().quit())

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(fill)
	var credit := ThemeBuilder.label("بر اساس ویکی‌پدیای فارسی", "Muted", 14)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit.custom_minimum_size.x = 300
	col.add_child(credit)
	var ver := ThemeBuilder.label("نسخه‌ی " + Fa.digits(str(ProjectSettings.get_setting("application/config/version", ""))), "Muted", 12)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.text_direction = Control.TEXT_DIRECTION_RTL
	col.add_child(ver)

	var top := CanvasLayer.new()
	top.layer = 10
	add_child(top)
	modal = Modal.new()
	top.add_child(modal)

	card.modulate.a = 0.0
	card.position.x += 40
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.5)
	tw.tween_property(card, "position:x", card.position.x - 40, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if GameState.debug.get("open", "") == "cards":
		_cards.call_deferred()
	elif GameState.debug.get("open", "") == "settings":
		_settings.call_deferred()


func _btn(parent: Control, text: String, variation: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size.y = 54
	b.add_theme_font_size_override("font_size", 21)
	b.pressed.connect(func(): Sfx.play("click"); cb.call())
	b.mouse_entered.connect(func(): Sfx.play("click", 1.5))
	parent.add_child(b)


func _process(dt: float) -> void:
	t += dt
	demo_timer += dt
	# نمایش زنده: هر چند ثانیه اقتصاد کمی تغییر می‌کند
	if demo_timer > 5.0:
		demo_timer = 0.0
		var prev := econ
		econ = Economy.step(prev, {"money_change": randf_range(-0.02, 0.08), "r": 0.1})
		city.update_state(econ)
	queue_redraw()


func _draw() -> void:
	var sky: Array = city.col.sky
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1600, 0), Vector2(1600, 330), Vector2(0, 330)]), PackedColorArray([sky[0].darkened(0.1), sky[0].darkened(0.1), sky[1].lerp(sky[0], 0.25), sky[1].lerp(sky[0], 0.25)]))


func _cards() -> void:
	var v: Control = CardsView.new()
	await modal.open("دانشنامه", "", [["بستن", "PrimaryButton"]], v)


func _settings() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size.x = 500
	var h := HBoxContainer.new()
	box.add_child(h)
	var l := ThemeBuilder.label("بلندی صدا", "", 20)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 1
	s.step = 0.05
	s.value = GameState.progress.sfx_volume
	s.custom_minimum_size = Vector2(260, 30)
	s.layout_direction = Control.LAYOUT_DIRECTION_LTR
	s.value_changed.connect(func(x): GameState.progress.sfx_volume = x; Sfx.set_volume(x); Sfx.play("coin"))
	h.add_child(s)
	var fs := CheckButton.new()
	fs.text = "تمام‌صفحه"
	fs.button_pressed = GameState.progress.fullscreen
	fs.toggled.connect(func(on): GameState.progress.fullscreen = on; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED))
	box.add_child(fs)
	var reset := Button.new()
	reset.text = "پاک کردن پیشرفت"
	reset.theme_type_variation = "SecondaryButton"
	reset.pressed.connect(func(): GameState.progress.stars = {}; GameState.progress.cards = []; reset.text = "پاک شد ✓")
	box.add_child(reset)
	var tut := Button.new()
	tut.text = "نمایش دوباره‌ی راهنما"
	tut.theme_type_variation = "SecondaryButton"
	tut.pressed.connect(func(): GameState.progress.tutorial = {}; tut.text = "راهنما دوباره نمایش داده می‌شود ✓")
	box.add_child(tut)
	await modal.open("تنظیمات", "", [["ذخیره و بستن", "PrimaryButton"]], box)
	GameState.save_progress()
