## نقشه‌ی کمپین: شش فصل روی نقشه‌ی کاغذی قدیمی
extends Control

const Modal := preload("res://scenes/common/modal.gd")

const POS := [Vector2(1340, 640), Vector2(1080, 430), Vector2(820, 640), Vector2(560, 420), Vector2(330, 620), Vector2(170, 330)]

var modal: Control
var t := 0.0
var _hover := -1


func _ready() -> void:
	theme = GameState.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_LTR

	var title := ThemeBuilder.label("نقشه‌ی کمپین — تاریخ نظریه‌ی مقداری پول", "Title", 40, Color("4a3520"))
	title.position = Vector2(0, 40)
	title.size = Vector2(1600, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var sub := ThemeBuilder.label("ستاره‌ها: %s از %s" % [Fa.num(GameState.total_stars()), Fa.num(Chapters.LIST.size() * 3)], "Heading", 22, Color("7a5a35"))
	sub.position = Vector2(0, 100)
	sub.size = Vector2(1600, 40)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)

	for i in Chapters.LIST.size():
		var ch: Dictionary = Chapters.LIST[i]
		var unlocked := _unlocked(i)
		var b := Button.new()
		b.flat = true
		b.size = Vector2(120, 120)
		b.position = POS[i] - Vector2(60, 60)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.pressed.connect(_open.bind(i))
		b.mouse_entered.connect(func(): _hover = i; Sfx.play("click", 1.4))
		b.mouse_exited.connect(func(): _hover = -1)
		add_child(b)
		var name := ThemeBuilder.label(ch.title, "Heading", 21, Color("3b2a18") if unlocked else Color("9a8a70"))
		name.size = Vector2(260, 34)
		name.position = POS[i] + Vector2(-130, 66)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(name)
		var place := ThemeBuilder.label("%s · %s" % [ch.place, Fa.digits(str(ch.start_year))], "Muted", 15, Color("7a5a35"))
		place.size = Vector2(260, 26)
		place.position = POS[i] + Vector2(-130, 98)
		place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(place)

	var back := Button.new()
	back.text = "بازگشت"
	back.theme_type_variation = "SecondaryButton"
	back.position = Vector2(40, 820)
	back.pressed.connect(func(): Sfx.play("click"); Transition.go("res://scenes/title/title.tscn"))
	add_child(back)

	var top := CanvasLayer.new()
	top.layer = 10
	add_child(top)
	modal = Modal.new()
	top.add_child(modal)


func _unlocked(i: int) -> bool:
	return i == 0 or GameState.stars(Chapters.LIST[i - 1].id) > 0 or GameState.debug.has("unlock_all")


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func _draw() -> void:
	# کاغذ قدیمی
	draw_rect(Rect2(0, 0, 1600, 900), Color("e9dcbc"))
	draw_rect(Rect2(24, 24, 1552, 852), Color("f3e8cc"))
	draw_rect(Rect2(24, 24, 1552, 852), Color("b89a68"), false, 4.0)
	draw_rect(Rect2(36, 36, 1528, 828), Color("c9ad7c"), false, 1.5)
	# دریا و خشکی
	draw_colored_polygon(PackedVector2Array([Vector2(36, 520), Vector2(140, 470), Vector2(220, 520), Vector2(180, 720), Vector2(36, 780)]), Color(0.55, 0.75, 0.82, 0.35))
	draw_colored_polygon(PackedVector2Array([Vector2(1400, 160), Vector2(1564, 150), Vector2(1564, 420), Vector2(1450, 360)]), Color(0.55, 0.75, 0.82, 0.35))
	for k in 30:
		var p := Vector2(80 + fmod(k * 397.0, 1440.0), 180 + fmod(k * 263.0, 640.0))
		draw_arc(p, 14, PI + 0.4, TAU - 0.4, 8, Color(0.55, 0.45, 0.3, 0.25), 2.0)
	# قطب‌نما
	var cp := Vector2(1450, 790)
	draw_circle(cp, 44, Color(0.6, 0.48, 0.3, 0.2))
	draw_colored_polygon(PackedVector2Array([cp + Vector2(0, -50), cp + Vector2(9, 0), cp + Vector2(0, 50), cp + Vector2(-9, 0)]), Color("8a6a3a"))
	draw_colored_polygon(PackedVector2Array([cp + Vector2(-50, 0), cp + Vector2(0, -9), cp + Vector2(50, 0), cp + Vector2(0, 9)]), Color("b89a68"))
	# مسیر نقطه‌چین
	for i in POS.size() - 1:
		var a: Vector2 = POS[i]
		var b: Vector2 = POS[i + 1]
		var c := (a + b) / 2.0 + Vector2(0, -90 if i % 2 == 0 else 90)
		var done := _unlocked(i + 1)
		for k in 24:
			var u := k / 24.0
			var p := a.lerp(c, u).lerp(c.lerp(b, u), u)
			draw_circle(p, 4.0, Color("b8433a") if done else Color("a8946c"))
	# فصل‌ها
	for i in POS.size():
		var p: Vector2 = POS[i]
		var ch: Dictionary = Chapters.LIST[i]
		var unlocked := _unlocked(i)
		var st := GameState.stars(ch.id)
		var r := 52.0 + (4.0 * sin(t * 4.0) if _hover == i and unlocked else 0.0)
		draw_circle(p + Vector2(0, 6), r, Color(0, 0, 0, 0.15))
		draw_circle(p, r, Color("1f6f5c") if unlocked else Color("a8a090"))
		draw_arc(p, r, 0, TAU, 48, Color("f2d48a") if unlocked else Color("8a8270"), 5.0, true)
		var f := ThemeBuilder.font_black
		if unlocked:
			draw_string(f, p + Vector2(-50, 16), Fa.num(ch.num), HORIZONTAL_ALIGNMENT_CENTER, 100, 46, Color.WHITE)
		else:
			draw_rect(Rect2(p + Vector2(-14, -4), Vector2(28, 22)), Color("6f6858"))
			draw_arc(p + Vector2(0, -6), 10, PI, TAU, 12, Color("6f6858"), 5.0)
		for k in 3:
			var sp := p + Vector2(-34 + k * 34, -r - 14)
			_star(sp, 13.0, Color("f2b632") if k < st else Color(0.55, 0.48, 0.36, 0.35))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		pts.append(c + Vector2.from_angle(a) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


func _open(i: int) -> void:
	if modal.visible:
		return
	var ch: Dictionary = Chapters.LIST[i]
	if not _unlocked(i):
		Sfx.play("sad")
		await modal.open("قفل است", "اول فصل قبل را با دست‌کم یک ستاره تمام کن.", [["باشد", "PrimaryButton"]])
		return
	Sfx.play("open")
	var body := "[b]%s، %s میلادی[/b]\n\n[color=#1f6f5c][b]درس:[/b] %s[/color]\n\n[b]هدف:[/b] %s\n[b]ستاره‌ی سوم:[/b] %s" % [ch.place, Fa.digits(str(ch.start_year)), ch.lesson, ch.goal_text, ch.star3_text]
	var k: int = await modal.open("فصل %s: %s" % [Fa.num(ch.num), ch.title], body, [["شروع", "PrimaryButton"], ["بازگشت", "SecondaryButton"]], null, GameState.stars(ch.id))
	if k == 0:
		Transition.go("res://scenes/level/level.tscn", {"chapter": ch.num})
