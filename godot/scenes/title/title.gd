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

	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.theme = GameState.theme
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL
	ui.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var title := ThemeBuilder.label("بانک مرکزی", "Title", 96, Color.WHITE)
	title.add_theme_color_override("font_outline_color", Color("1f4f44"))
	title.add_theme_constant_override("outline_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(1600, 140)
	title.position = Vector2(0, 40)
	root.add_child(title)
	var sub := ThemeBuilder.label("بازی نظریه‌ی مقداری پول  ·  MV = PT", "Heading", 28, Color("fffaf0"))
	sub.add_theme_color_override("font_outline_color", Color("1f4f44"))
	sub.add_theme_constant_override("outline_size", 10)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(1600, 50)
	sub.position = Vector2(0, 170)
	root.add_child(sub)

	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 12)
	menu.position = Vector2(620, 250)
	menu.custom_minimum_size.x = 360
	root.add_child(menu)
	var started := GameState.total_stars() > 0
	_btn(menu, "ادامه‌ی کمپین" if started else "شروع کمپین", "PrimaryButton", func(): Transition.go("res://scenes/map/map.tscn"))
	_btn(menu, "آزمایشگاه آزاد", "SecondaryButton", func(): Transition.go("res://scenes/level/level.tscn", {}))
	_btn(menu, "دانشنامه", "SecondaryButton", _cards)
	_btn(menu, "تنظیمات", "SecondaryButton", _settings)
	_btn(menu, "خروج", "SecondaryButton", func(): get_tree().quit())

	var credit := ThemeBuilder.label("بر اساس مقاله‌ی «نظریه مقداری پول» ویکی‌پدیای فارسی", "Muted", 15, Color(1, 1, 1, 0.8))
	credit.position = Vector2(0, 228)
	credit.size = Vector2(1600, 30)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(credit)

	var top := CanvasLayer.new()
	top.layer = 10
	add_child(top)
	modal = Modal.new()
	top.add_child(modal)

	menu.modulate.a = 0.0
	title.scale = Vector2(0.8, 0.8)
	title.pivot_offset = title.size / 2.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(title, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(menu, "modulate:a", 1.0, 0.6).set_delay(0.3)
	if GameState.debug.get("open", "") == "cards":
		_cards.call_deferred()
	elif GameState.debug.get("open", "") == "settings":
		_settings.call_deferred()


func _btn(parent: Control, text: String, variation: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size.y = 58
	b.add_theme_font_size_override("font_size", 24)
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
	await modal.open("تنظیمات", "", [["ذخیره و بستن", "PrimaryButton"]], box)
	GameState.save_progress()
