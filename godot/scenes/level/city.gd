## صحنه‌ی شهر: آسمان و حال‌وهوا، ساختمان‌ها، مردم، سکه‌ها، دود و انیمیشن‌های پایان سال
## مختصات محلی: عرض ۱۶۰۰، ارتفاع ۵۸۰؛ BY خط پایه‌ی ساختمان‌ها
extends Node2D

const W := 1600.0
const H := 580.0
const BY := 420.0

const MOODS := {
	"good": {"sky": [Color("5fb0e8"), Color("d6effb")], "hill": [Color("7fb877"), Color("9fd08f")], "grass": Color("b9dca6"), "cloud": Color("ffffff"), "clouds": 3, "sun": 1.0, "rain": 0.0, "light": 0.0, "dark": 0.0, "label": "مردم راضی‌اند"},
	"meh": {"sky": [Color("8fb9d6"), Color("e4edf2")], "hill": [Color("8bb27f"), Color("a6c997")], "grass": Color("c3d9b0"), "cloud": Color("f4f6f8"), "clouds": 5, "sun": 0.6, "rain": 0.0, "light": 0.0, "dark": 0.0, "label": "مردم کمی نگرانند"},
	"recession": {"sky": [Color("6f7c88"), Color("bfc7cf")], "hill": [Color("7f8f76"), Color("97a68c")], "grass": Color("b3bfa6"), "cloud": Color("8e98a3"), "clouds": 9, "sun": 0.0, "rain": 1.0, "light": 0.0, "dark": 0.12, "label": "بیکاری مردم را غمگین کرده"},
	"inflation": {"sky": [Color("e58a4e"), Color("fbe1bf")], "hill": [Color("b3a065"), Color("c9b97c")], "grass": Color("d8cf9c"), "cloud": Color("f3cfa8"), "clouds": 4, "sun": 0.9, "rain": 0.0, "light": 0.0, "dark": 0.0, "label": "گرانی مردم را عصبانی کرده"},
	"hyper": {"sky": [Color("4a1619"), Color("b5452f")], "hill": [Color("5e3f33"), Color("76533f")], "grass": Color("8f7a5c"), "cloud": Color("2f2125"), "clouds": 10, "sun": 0.0, "rain": 0.0, "light": 1.0, "dark": 0.18, "label": "ابرتورم! پول بی‌ارزش شده"},
}

const X_BAKERY := 170.0
const X_HOMES := [390.0, 500.0, 610.0]
const X_FACTORY := 860.0
const X_BANK := 1135.0
const X_PRESS := 1295.0
const X_CB := 1470.0

# رنگ‌های فعلی (برای انتقال نرم)
var col := {}
var mood := ""
var mood_t := 1.0
var _from := {}
var _to := {}

# وضعیت انیمیشن
var t := 0.0
var speed := 1.0       # نسبت V به سال اول
var out_ratio := 1.0   # T / Tcap
var emp := 1.0
var idle := 0
var coin_target := 12
var boxes := 4
var vault := 4
var printing := 0.0
var gear_a := 0.0
var smoke_acc := 0.0
var lightning_t := 3.0
var flash := 0.0
var queue := 0          # صف نان در ابرتورم

var clouds := []
var drops := []
var smoke := []
var walkers := []
var coins := []
var notes := []

var dyn: Node2D
var labels := {}
var info := {}
var face_mood := "good"
var cloud_tex: Texture2D
var arcs := []

const SHIRTS := ["2471a3", "c0392b", "27ae60", "8e44ad", "d35400", "16a085", "2c3e50", "e67e22", "7f8c8d", "c2185b"]


class Dyn extends Node2D:
	var city
	func _draw() -> void:
		city._draw_dyn(self)


func _ready() -> void:
	for k in MOODS.good:
		col[k] = MOODS.good[k]
	mood = "good"
	cloud_tex = Art.tex("cloud")
	for i in 10:
		clouds.append({"x": randf_range(-200, W), "y": randf_range(20, 170), "v": randf_range(8, 20), "s": randf_range(0.6, 1.2), "a": 0.0})
	for i in 90:
		drops.append({"x": randf_range(0, W), "y": randf_range(0, BY), "v": randf_range(380, 520)})

	# ساختمان‌ها
	add_child(Art.sprite("bakery", Vector2(X_BAKERY, BY)))
	var walls := ["#e9a17c", "#9cc5a1", "#e7c86e"]
	for i in 3:
		add_child(Art.sprite("house", Vector2(X_HOMES[i], BY), {"WALL": walls[i], "ROOF": "#b5533c"}, 1.12 if i == 1 else 1.0))
	add_child(Art.sprite("factory", Vector2(X_FACTORY, BY)))
	add_child(Art.sprite("bank", Vector2(X_BANK, BY)))
	add_child(Art.sprite("press", Vector2(X_PRESS, BY)))
	add_child(Art.sprite("central_bank", Vector2(X_CB, BY)))

	dyn = Dyn.new()
	dyn.city = self
	add_child(dyn)

	# تابلوها
	_label("بانک مرکزی", Vector2(X_CB, BY - 166), 15, Color("5c5242"), true)
	_label("بانک", Vector2(X_BANK, BY - 128), 22, Color("2471a3"), true)
	_label("کارخانه", Vector2(X_FACTORY - 2, BY - 29), 18, Color("f1ead8"), true)
	_label("نانوایی", Vector2(X_BAKERY, BY - 153), 22, Color("ffe9c4"), true)
	_label("چاپخانه‌ی پول", Vector2(X_PRESS, BY - 124), 14, Color("2b4440"), true, Color(1, 1, 1, 0.7))
	labels.price = _label("", Vector2(X_BAKERY + 120, BY - 20), 17, Color.WHITE, true)
	_label("قیمت نان", Vector2(X_BAKERY + 120, BY - 41), 11, Color("cfe3d4"))
	var road := Color("e9e4d8")
	_label("دستمزد ←", Vector2(680, BY + 33), 13, road, true)
	_label("خرید ←", Vector2(330, BY + 33), 13, road, true)
	_label("→ درآمد فروش", Vector2(500, BY + 104), 13, road, true)

	# مسیرهای هوایی پول تازه
	arcs = [
		_bez(Vector2(X_PRESS, BY - 118), Vector2(1215, BY - 330), Vector2(X_BANK, BY - 205)),
		_bez(Vector2(X_BANK, BY - 205), Vector2(1000, BY - 350), Vector2(X_FACTORY - 40, BY - 170)),
		_bez(Vector2(X_FACTORY - 40, BY - 170), Vector2(680, BY - 320), Vector2(X_HOMES[1], BY - 175)),
	]
	var sky_l := Color.WHITE
	_label("پول تازه", Vector2(1215, BY - 268), 15, sky_l, true, Color(0, 0, 0, 0.35))
	_label("وام", Vector2(1000, BY - 280), 15, sky_l, true, Color(0, 0, 0, 0.35))

	# نام و اطلاعات ساختمان‌ها (پایین صحنه)
	var names := {"shop": ["بازار", X_BAKERY], "homes": ["خانوارها", X_HOMES[1]], "factory": ["کارخانه", X_FACTORY], "bank": ["بانک تجاری", X_BANK], "cb": ["بانک مرکزی", (X_CB + X_PRESS) / 2.0]}
	for k in names:
		_label(names[k][0], Vector2(names[k][1], BY + 128), 17, ThemeBuilder.INK, true)
		info[k] = _label("", Vector2(names[k][1], BY + 150), 14, Color("4b4639"))

	for i in 10:
		walkers.append({"x": randf_range(220, 760), "dir": 1 if randf() < 0.5 else -1, "phase": randf() * 6.0, "far": i % 3 == 2, "color": Color(SHIRTS[i]), "bag": false, "y": BY + 14 + (i % 3) * 2.0})


func _label(text: String, center: Vector2, size: int, color: Color, bold: bool = false, outline := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font = ThemeBuilder.font_bold if bold else ThemeBuilder.font_regular
	ls.font_size = size
	ls.font_color = color
	if outline.a > 0:
		ls.outline_size = 5
		ls.outline_color = outline
	l.label_settings = ls
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(320, size * 1.8)
	l.position = center - l.size / 2.0
	l.pivot_offset = l.size / 2.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _bez(p0: Vector2, c: Vector2, p1: Vector2, n: int = 30) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var u := float(i) / n
		out.append(p0.lerp(c, u).lerp(c.lerp(p1, u), u))
	return out


func _along(pts: PackedVector2Array, u: float) -> Vector2:
	u = clampf(u, 0.0, 0.9999)
	var f := u * (pts.size() - 1)
	var i := int(f)
	return pts[i].lerp(pts[i + 1], f - i)


# ---------- به‌روزرسانی با وضعیت اقتصاد ----------
static func mood_of(s: Dictionary) -> String:
	if s.inflation > 0.4:
		return "hyper"
	if s.inflation > 0.08:
		return "inflation"
	if s.unemployment > 0.06:
		return "recession"
	if s.inflation > 0.045 or s.unemployment > 0.03 or s.inflation < -0.02:
		return "meh"
	return "good"


func set_mood(m: String, instant: bool = false) -> void:
	if m == mood and not instant:
		return
	mood = m
	face_mood = m
	_from = col.duplicate()
	_to = MOODS[m]
	mood_t = 1.0 if instant else 0.0
	if instant:
		for k in _to:
			col[k] = _to[k]


func update_state(s: Dictionary, instant: bool = false) -> void:
	var f: Dictionary = s.history[0]
	set_mood("good" if s.year == 0 and s.unemployment < 0.03 else mood_of(s), instant)
	speed = minf(3.0, s.V / f.V)
	out_ratio = s.T / s.Tcap
	emp = 1.0 - s.unemployment
	idle = mini(10, roundi(s.unemployment * 10.0 + 0.2))
	var ratio: float = (s.M + s.M2) / (f.M + f.M2)
	coin_target = roundi(clampf(12.0 + 7.0 * log(ratio) / log(2.0), 4.0, 40.0))
	boxes = clampi(roundi(4.0 * s.T / f.T), 1, 10)
	vault = clampi(roundi(4.0 + 2.5 * log(maxf(0.01, s.M2 / f.M2)) / log(2.0)), 1, 10)
	queue = clampi(roundi((s.inflation - 0.3) * 10.0), 0, 8)
	while coins.size() < coin_target:
		coins.append({"t": randf(), "dep": coins.size() % 2 == 1})
	while coins.size() > coin_target:
		coins.pop_back()

	labels.price.text = Fa.big(Fa.bread_price(s.P)) + " ت"
	labels.price.label_settings.font_size = 17 if labels.price.text.length() < 9 else 14
	info.cb.text = "پول نقد M: " + Fa.big(s.M)
	info.bank.text = "سپرده M′: " + Fa.big(s.M2) + " · ذخیره " + Fa.num(s.r * 100) + "٪"
	info.factory.text = "تولید T: " + Fa.num(s.T, 1) + " از ظرفیت " + Fa.num(s.Tcap, 1)
	info.homes.text = MOODS[mood].label + " · V = " + Fa.num(s.V, 1)
	info.shop.text = "شاخص قیمت P: " + Fa.num(s.P, 1 if s.P < 1000 else 0)


# ---------- پایان سال ----------
func year_end(prev: Dictionary, s: Dictionary, g: float) -> void:
	banner("سال " + Fa.num(s.year))
	if g > 0.005:
		printing = 2.0
		var path: PackedVector2Array = arcs[0] + arcs[1] + arcs[2]
		for i in mini(28, roundi(g * 45.0) + 4):
			notes.append({"path": path, "u": -i * 0.09, "j": Vector2(randf_range(-16, 16), randf_range(-14, 14)), "spin": randf_range(-4, 4), "green": true})
		Sfx.play("press")
		floater(Vector2(X_CB - 60, BY - 300), "+" + Fa.num(g * 100) + "٪ پول", ThemeBuilder.ACCENT)
	elif g < -0.005:
		var back: PackedVector2Array = arcs[0].duplicate()
		back.reverse()
		for i in mini(16, roundi(-g * 45.0) + 3):
			notes.append({"path": back, "u": -i * 0.09, "j": Vector2(randf_range(-12, 12), randf_range(-10, 10)), "spin": randf_range(-4, 4), "green": false})
		Sfx.play("shred")
		floater(Vector2(X_CB - 60, BY - 300), "−" + Fa.num(-g * 100) + "٪ پول", Color("555555"))

	var infl_c := ThemeBuilder.C_PRICE if s.inflation > 0.05 else (ThemeBuilder.BLUE if s.inflation < -0.005 else ThemeBuilder.GOOD)
	floater(Vector2(X_BAKERY, BY - 230), "قیمت " + Fa.pct(s.inflation), infl_c, 0.5)
	floater(Vector2(X_FACTORY - 40, BY - 205), "تولید " + Fa.pct(s.dT), ThemeBuilder.BAD if s.dT < 0 else ThemeBuilder.GOOD, 0.8)
	var du: float = s.unemployment - prev.unemployment
	if absf(du) > 0.005:
		floater(Vector2(X_HOMES[1], BY - 300), "بیکاری " + Fa.pct(du), ThemeBuilder.BAD if du > 0 else ThemeBuilder.GOOD, 1.1)
	if absf(s.inflation) > 0.005:
		var tw := create_tween()
		tw.tween_interval(0.6)
		tw.tween_property(labels.price, "scale", Vector2(1.7, 1.7), 0.15).set_trans(Tween.TRANS_BACK)
		tw.tween_property(labels.price, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	var m := mood_of(s)
	var tw2 := create_tween()
	tw2.tween_interval(0.9)
	tw2.tween_callback(_mood_sound.bind(m))


func _mood_sound(m: String) -> void:
	match m:
		"hyper":
			Sfx.play("alarm")
			lightning_t = 0.2
			Transition.shake(self, 12.0, 0.6)
		"inflation":
			Sfx.play("register")
		"recession":
			Sfx.play("sad")
		_:
			Sfx.play("good")


func banner(text: String) -> void:
	var l := _label(text, Vector2(W / 2.0, 105), 64, Color.WHITE, true, Color(0, 0, 0, 0.4))
	l.label_settings.font = ThemeBuilder.font_black
	l.label_settings.outline_size = 12
	l.size.x = 700
	l.position.x = W / 2.0 - 350
	l.pivot_offset = l.size / 2.0
	l.modulate.a = 0.0
	l.scale = Vector2(0.6, 0.6)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.tween_property(l, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.7)
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(l.queue_free)


func floater(pos: Vector2, text: String, color: Color, delay: float = 0.0) -> void:
	var l := _label(text, pos, 26, color, true, Color.WHITE)
	l.label_settings.font = ThemeBuilder.font_black
	l.label_settings.outline_size = 8
	l.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(l, "position:y", l.position.y - 50, 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(0.3)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


# ---------- حلقه ----------
func _process(dt: float) -> void:
	t += dt
	if mood_t < 1.0:
		mood_t = minf(1.0, mood_t + dt / 1.6)
		var k := smoothstep(0.0, 1.0, mood_t)
		for key in _to:
			var a = _from.get(key, _to[key])
			var b = _to[key]
			if b is Array:
				col[key] = [a[0].lerp(b[0], k), a[1].lerp(b[1], k)]
			elif b is Color:
				col[key] = a.lerp(b, k)
			else:
				col[key] = lerpf(float(a), float(b), k)
	for i in clouds.size():
		var c: Dictionary = clouds[i]
		c.x += c.v * dt * (3.0 if mood == "hyper" else 1.0)
		if c.x > W + 50:
			c.x = -260.0
			c.y = randf_range(20, 170)
		c.a = move_toward(c.a, 0.92 if i < int(col.clouds) else 0.0, dt * 0.8)
	if float(col.rain) > 0.05:
		for d in drops:
			d.y += d.v * dt
			d.x -= 60 * dt
			if d.y > BY + 10:
				d.y = randf_range(-30, 0)
				d.x = randf_range(0, W + 80)
	if float(col.light) > 0.5:
		lightning_t -= dt
		if lightning_t <= 0.0:
			lightning_t = randf_range(2.5, 6.0)
			flash = 1.0
			Sfx.play("thunder")
	flash = maxf(0.0, flash - dt * 2.2)

	printing = maxf(0.0, printing - dt)
	gear_a += dt * 1.6 * out_ratio * out_ratio
	smoke_acc += dt * 6.0 * pow(out_ratio, 3.0)
	while smoke_acc > 1.0:
		smoke_acc -= 1.0
		var ch: Vector2 = [Vector2(X_FACTORY + 66, BY - 250), Vector2(X_FACTORY + 106, BY - 222)][randi() % 2]
		smoke.append({"p": ch, "a": 0.0, "drift": randf_range(12, 34)})
	for p in smoke:
		p.a += dt / 3.2
	smoke = smoke.filter(func(p): return p.a < 1.0)

	var spd := minf(2.2, speed)
	var active := maxi(2, 10 - idle)
	for i in walkers.size():
		var w: Dictionary = walkers[i]
		w.active = i < active
		if not w.active:
			continue
		var left := 230.0
		var right := 760.0 if w.far else X_HOMES[1] + 30.0
		w.x += w.dir * 38.0 * spd * dt
		if w.x < left:
			w.x = left
			w.dir = 1
			w.bag = true
		elif w.x > right:
			w.x = right
			w.dir = -1
			w.bag = false
		w.phase += dt * 10.0 * spd
	for c in coins:
		c.t = fmod(c.t + dt * 0.06 * speed, 1.0)
	for n in notes:
		n.u += dt / 2.6
	notes = notes.filter(func(n): return n.u < 1.0)
	queue_redraw()
	dyn.queue_redraw()


# ---------- پس‌زمینه ----------
func _draw() -> void:
	var sky: Array = col.sky
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, BY + 10), Vector2(0, BY + 10)]),
		PackedColorArray([sky[0], sky[0], sky[1], sky[1]]))
	# خورشید
	var sun_a := float(col.sun)
	if sun_a > 0.01:
		var sc := Vector2(110, 90)
		for i in 12:
			var ang := t * 0.15 + i * TAU / 12.0
			var d := Vector2.from_angle(ang)
			draw_line(sc + d * 46, sc + d * 64, Color(1, 0.85, 0.36, sun_a), 6.0, true)
		draw_circle(sc, 40, Color(1, 0.74, 0.0, sun_a * 0.35))
		draw_circle(sc, 34, Color(1, 0.82, 0.25, sun_a))
	# ابرها
	var cc: Color = col.cloud
	for c in clouds:
		if c.a > 0.01:
			var sz: Vector2 = cloud_tex.get_size() / Art.SCALE * c.s * 1.3
			draw_texture_rect(cloud_tex, Rect2(Vector2(c.x, c.y), sz), false, Color(cc.r, cc.g, cc.b, c.a))
	# تپه‌ها
	var hill: Array = col.hill
	draw_colored_polygon(_hill_pts(BY - 150, [[0.0, 40.0], [0.18, -20.0], [0.38, 30.0], [0.6, -10.0], [0.82, 35.0], [1.0, 5.0]]), hill[0])
	draw_colored_polygon(_hill_pts(BY - 70, [[0.0, 20.0], [0.25, -15.0], [0.5, 15.0], [0.75, -10.0], [1.0, 18.0]]), hill[1])
	# زمین و خیابان
	draw_rect(Rect2(0, BY, W, H - BY), col.grass)
	draw_rect(Rect2(0, BY, W, 22), Color("d9cfbd"))
	draw_rect(Rect2(0, BY + 20, W, 3), Color("c4b89f"))
	draw_rect(Rect2(0, BY + 26, W, 86), Color("5b5f66"))
	draw_rect(Rect2(0, BY + 26, W, 4), Color("4a4d53"))
	var x := 10.0
	while x < W:
		draw_rect(Rect2(x, BY + 67, 26, 4), Color(0.91, 0.83, 0.42, 0.85))
		x += 52.0


func _hill_pts(base_y: float, ctrl: Array) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(0, BY + 2)])
	for i in 81:
		var u := i / 80.0
		var y := 0.0
		for j in ctrl.size() - 1:
			var a: Array = ctrl[j]
			var b: Array = ctrl[j + 1]
			if u >= a[0] and u <= b[0]:
				var k: float = (u - a[0]) / (b[0] - a[0])
				y = lerpf(a[1], b[1], (1.0 - cos(k * PI)) / 2.0)
		pts.append(Vector2(u * W, base_y + y))
	pts.append(Vector2(W, BY + 2))
	return pts


# ---------- لایه‌ی پویا ----------
func _draw_dyn(c: Node2D) -> void:
	# پرچم بانک مرکزی
	var fp := Vector2(X_CB, BY - 236)
	c.draw_line(fp, fp + Vector2(0, -54), Color("6b6255"), 3.0, true)
	var flag := PackedVector2Array()
	for i in 9:
		flag.append(fp + Vector2(i * 5.0, -54 + sin(t * 5.0 - i * 0.7) * 2.5))
	for i in range(8, -1, -1):
		flag.append(fp + Vector2(i * 5.0, -32 + sin(t * 5.0 - i * 0.7) * 2.5))
	c.draw_colored_polygon(flag, ThemeBuilder.ACCENT)

	# چاپخانه: غلتک‌ها
	for i in 2:
		var rp := Vector2(X_PRESS - 16 + i * 32, BY - 52)
		c.draw_circle(rp, 11, Color("cfd8d6"))
		c.draw_arc(rp, 11, 0, TAU, 24, Color("2b4440"), 2.0, true)
		var a := t * (12.0 if printing > 0 else 0.4) * (1 if i == 0 else -1)
		c.draw_line(rp - Vector2.from_angle(a) * 9, rp + Vector2.from_angle(a) * 9, Color("2b4440"), 3.0, true)

	# کارخانه: پنجره‌ها و چرخ‌دنده
	var lit := roundi(out_ratio * 5.0)
	for i in 5:
		var r := Rect2(X_FACTORY - 160 + 73 + 34 * i, BY - 87, 22, 28)
		c.draw_rect(r, Color("ffe08a") if i < lit else Color("5e5a54"))
		if i < lit:
			c.draw_rect(Rect2(r.position, Vector2(r.size.x, 6)), Color("fff3c4"))
	var gp := Vector2(X_FACTORY - 120, BY - 45)
	c.draw_set_transform(gp, gear_a)
	for i in 8:
		c.draw_set_transform(gp, gear_a + i * TAU / 8.0)
		c.draw_rect(Rect2(-4.5, -25, 9, 10), Color("e0a526"))
	c.draw_set_transform(Vector2.ZERO, 0.0)
	c.draw_circle(gp, 18, Color("e0a526"))
	c.draw_arc(gp, 18, 0, TAU, 32, Color("b9770e"), 2.5, true)
	c.draw_circle(gp, 6, Color("c4beb2"))
	# جعبه‌های کالا
	var bi := 0
	for row in 4:
		var per: int = [4, 3, 2, 1][row]
		for j in per:
			if bi >= boxes:
				break
			var bx: float = X_FACTORY + 82 + j * 19 + row * 9.5
			var by: float = BY + 2 - 18 - row * 18
			c.draw_rect(Rect2(bx, by, 18, 18), Color("c89b62"))
			c.draw_rect(Rect2(bx, by, 18, 18), Color("8a6638"), false, 1.5)
			c.draw_line(Vector2(bx + 9, by), Vector2(bx + 9, by + 18), Color("8a6638"), 1.0)
			bi += 1
	# دود
	var dark := float(col.dark) > 0.05
	for p in smoke:
		var pos: Vector2 = p.p + Vector2(p.drift * p.a * 2.0, -90.0 * p.a)
		var sc := Color("6d6a6a") if dark else Color("eeeeee")
		sc.a = 0.7 * (1.0 - p.a)
		c.draw_circle(pos, 7.0 + 20.0 * p.a, sc)

	# خانه‌ها: پنجره‌های روشن
	var lit_h := roundi(emp * 6.0)
	var wi := 0
	for i in 3:
		var s := 1.12 if i == 1 else 1.0
		var org := Vector2(X_HOMES[i] - 60 * s, BY - 150 * s)
		for wx in [21.0, 69.0]:
			var r := Rect2(org + Vector2(wx + 3, 76) * s, Vector2(24, 26) * s)
			c.draw_rect(r, Color("ffe08a") if wi < lit_h else Color("4d4a46"))
			c.draw_line(r.position + Vector2(r.size.x / 2, 0), r.position + Vector2(r.size.x / 2, r.size.y), Color("fffaf0"), 2.0)
			c.draw_line(r.position + Vector2(0, r.size.y / 2), r.position + Vector2(r.size.x, r.size.y / 2), Color("fffaf0"), 2.0)
			wi += 1
	# نیمکت و بیکارها
	c.draw_rect(Rect2(X_HOMES[0] - 40, BY + 10, 300, 5), Color("8b6b4a"))
	for i in idle:
		_person(c, Vector2(X_HOMES[0] - 30 + i * 30, BY + 12), Color("9a9488"), 0.8, 1, 0.0, false, true)

	# حباب حال مردم
	var bp := Vector2(X_HOMES[1], BY - 232)
	c.draw_rect(Rect2(bp - Vector2(34, 30), Vector2(68, 56)), Color.WHITE)
	c.draw_colored_polygon(PackedVector2Array([bp + Vector2(-8, 25), bp + Vector2(8, 25), bp + Vector2(0, 38)]), Color.WHITE)
	_face(c, bp, 21.0, face_mood)

	# تخته‌سیاه قیمت نان
	var cb := Vector2(X_BAKERY + 120, BY - 32)
	c.draw_line(cb + Vector2(-40, 26), cb + Vector2(-30, -24), Color("7a4b2a"), 4.0)
	c.draw_line(cb + Vector2(40, 26), cb + Vector2(30, -24), Color("7a4b2a"), 4.0)
	c.draw_rect(Rect2(cb - Vector2(56, 24), Vector2(112, 42)), Color("2f4b3c"))
	c.draw_rect(Rect2(cb - Vector2(56, 24), Vector2(112, 42)), Color("7a4b2a"), false, 3.0)

	# گاوصندوق بانک: سکه‌های آبی = سپرده‌ها
	for i in vault:
		var vp := Vector2(X_BANK - 80, BY + 6 - i * 6)
		c.draw_set_transform(vp, 0.0, Vector2(1, 0.38))
		c.draw_circle(Vector2.ZERO, 12, Color("5dade2"))
		c.draw_arc(Vector2.ZERO, 12, 0, TAU, 20, Color("1f5f8b"), 2.0)
	c.draw_set_transform(Vector2.ZERO, 0.0)

	# صف نان (ابرتورم)
	for i in queue:
		_person(c, Vector2(X_BAKERY + 60 - i * 22, BY + 16), Color(SHIRTS[(i + 3) % 10]), 0.85, -1, 0.0, false, false)

	# عابران
	for w in walkers:
		if not w.get("active", true):
			continue
		var bob := absf(sin(w.phase)) * 2.0
		_person(c, Vector2(w.x, w.y - bob), w.color, 0.95, w.dir, w.phase, w.bag, false)

	# سکه‌های در گردش
	for coin in coins:
		var p := _loop(coin.t)
		if coin.dep:
			c.draw_circle(p, 9, Color("5dade2"))
			c.draw_arc(p, 9, 0, TAU, 20, Color("1f5f8b"), 2.0, true)
		else:
			c.draw_circle(p, 9, Color("f2c14e"))
			c.draw_circle(p + Vector2(-2, -2), 4, Color("fff2b8"))
			c.draw_arc(p, 9, 0, TAU, 20, Color("a76d0b"), 2.0, true)

	# مسیرهای هوایی (خط‌چین)
	for i in 2:
		var pts: PackedVector2Array = arcs[i]
		for j in range(0, pts.size() - 1, 2):
			c.draw_line(pts[j], pts[j + 1], Color(1, 1, 1, 0.7), 3.0, true)

	# اسکناس‌های پرنده
	for n in notes:
		if n.u < 0.0:
			continue
		var p: Vector2 = _along(n.path, n.u) + n.j * sin(n.u * 3.0)
		c.draw_set_transform(p, n.spin * n.u * 4.0)
		if n.green:
			c.draw_rect(Rect2(-14, -8, 28, 16), Color("7cc47f"))
			c.draw_rect(Rect2(-14, -8, 28, 16), Color("2e7d32"), false, 2.0)
			c.draw_circle(Vector2.ZERO, 4.5, Color("2e7d32"))
		else:
			c.draw_rect(Rect2(-14, -8, 28, 16), Color("b9b9b9"))
			c.draw_rect(Rect2(-14, -8, 28, 16), Color("666666"), false, 2.0)
	c.draw_set_transform(Vector2.ZERO, 0.0)

	# باران
	var ra := float(col.rain)
	if ra > 0.05:
		for d in drops:
			c.draw_line(Vector2(d.x, d.y), Vector2(d.x - 4, d.y + 14), Color(0.88, 0.92, 0.95, 0.6 * ra), 2.0)
	# تیرگی و رعد
	var dk := float(col.dark)
	if dk > 0.01:
		c.draw_rect(Rect2(0, 0, W, H), Color(0.1, 0.05, 0.1, dk))
	if flash > 0.0:
		var fa := 0.75 if flash > 0.85 else (0.15 if flash > 0.7 else flash * 0.6)
		c.draw_rect(Rect2(0, 0, W, BY), Color(1, 1, 1, fa))


func _loop(u: float) -> Vector2:
	var pts := [Vector2(840, BY + 48), Vector2(200, BY + 48), Vector2(200, BY + 92), Vector2(840, BY + 92), Vector2(840, BY + 48)]
	var lens := []
	var tot := 0.0
	for i in 4:
		var L: float = pts[i].distance_to(pts[i + 1])
		lens.append(L)
		tot += L
	var d := u * tot
	for i in 4:
		if d <= lens[i]:
			return pts[i].lerp(pts[i + 1], d / lens[i])
		d -= lens[i]
	return pts[0]


func _person(c: Node2D, pos: Vector2, shirt: Color, s: float, dir: int, phase: float, bag: bool, sitting: bool) -> void:
	c.draw_set_transform(pos, 0.0, Vector2(s * (-1 if dir < 0 else 1), s))
	var legc := Color("3d3d46")
	if sitting:
		c.draw_rect(Rect2(-6, -6, 12, 4), legc)
		c.draw_rect(Rect2(4, -6, 4, 10), legc)
		c.draw_rect(Rect2(-7, -22, 14, 17), shirt)
		c.draw_circle(Vector2(0, -29), 7, Color("f1c9a5"))
		c.draw_line(Vector2(-3, -27), Vector2(3, -27), Color(0, 0, 0, 0.5), 1.5)
	else:
		var sw := sin(phase) * 6.0
		c.draw_line(Vector2(-2, -12), Vector2(-2 + sw, 0), legc, 4.0, true)
		c.draw_line(Vector2(2, -12), Vector2(2 - sw, 0), legc, 4.0, true)
		c.draw_rect(Rect2(-7, -30, 14, 19), shirt)
		c.draw_line(Vector2(0, -27), Vector2(-sw * 0.8, -15), shirt.darkened(0.2), 4.0, true)
		c.draw_circle(Vector2(0, -37), 7, Color("f1c9a5"))
		c.draw_circle(Vector2(3, -38), 1.3, Color("333333"))
		if bag:
			c.draw_rect(Rect2(6, -20, 10, 11), Color("e9c48f"))
			c.draw_rect(Rect2(6, -20, 10, 11), Color("a7793d"), false, 1.5)
	c.draw_set_transform(Vector2.ZERO, 0.0)


func _face(c: Node2D, p: Vector2, r: float, m: String) -> void:
	var skin: Color = {"good": Color("ffd84d"), "meh": Color("ffd84d"), "recession": Color("f6d26b"), "inflation": Color("f28b5b"), "hyper": Color("e0504a")}[m]
	c.draw_circle(p, r, skin)
	c.draw_arc(p, r, 0, TAU, 32, Color(0, 0, 0, 0.25), 2.0, true)
	var ink := Color("3a2a1a")
	var ey := p + Vector2(0, -5)
	if m == "hyper":
		c.draw_circle(ey + Vector2(-7, 0), 4.5, Color.WHITE)
		c.draw_circle(ey + Vector2(7, 0), 4.5, Color.WHITE)
		c.draw_circle(ey + Vector2(-7, 0), 2, ink)
		c.draw_circle(ey + Vector2(7, 0), 2, ink)
		c.draw_circle(p + Vector2(0, 9), 5, ink)
		return
	c.draw_circle(ey + Vector2(-7, 0), 2.6, ink)
	c.draw_circle(ey + Vector2(7, 0), 2.6, ink)
	match m:
		"good":
			c.draw_arc(p + Vector2(0, 2), 9, 0.3, PI - 0.3, 16, ink, 2.5, true)
		"meh":
			c.draw_line(p + Vector2(-7, 8), p + Vector2(7, 8), ink, 2.5, true)
		"recession":
			c.draw_arc(p + Vector2(0, 14), 8, PI + 0.5, TAU - 0.5, 16, ink, 2.5, true)
			c.draw_line(ey + Vector2(-11, -6), ey + Vector2(-3, -8), ink, 2.0, true)
			c.draw_line(ey + Vector2(11, -6), ey + Vector2(3, -8), ink, 2.0, true)
		"inflation":
			c.draw_arc(p + Vector2(0, 14), 8, PI + 0.5, TAU - 0.5, 16, ink, 2.5, true)
			c.draw_line(ey + Vector2(-11, -8), ey + Vector2(-3, -4), ink, 2.5, true)
			c.draw_line(ey + Vector2(11, -8), ey + Vector2(3, -4), ink, 2.5, true)


# ---------- حباب حرف مردم ----------
const LINES := {
	"good": ["اوضاع خوب است!", "امسال کار و نان هست.", "قیمت نان ثابت مانده؛ عالی!"],
	"meh": ["کمی نگرانم...", "اوضاع بد نیست، ولی..."],
	"recession": ["کارخانه کارگر نمی‌خواهد...", "یک سال است بیکارم.", "پول نداریم خرید کنیم."],
	"inflation": ["باز نان گران شد!", "حقوقم به آخر ماه نمی‌رسد!", "پارسال نان ارزان‌تر بود!"],
	"hyper": ["پول را با گاری به نانوایی می‌برم!", "تا عصر قیمت‌ها دو برابر می‌شود!", "این پول دیگر ارزشی ندارد!"],
}


func say_mood() -> void:
	var arr: Array = LINES[mood]
	say(arr.pick_random(), Vector2(randf_range(250, 700), BY - 90))


func say(text: String, pos: Vector2) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ThemeBuilder.box(Color.WHITE, 14, Color("cfc6b3"), 2, 4, 12))
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font = ThemeBuilder.font_bold
	ls.font_size = 17
	ls.font_color = ThemeBuilder.INK
	l.label_settings = ls
	l.text = text
	p.add_child(l)
	add_child(p)
	p.reset_size()
	p.position = pos - Vector2(p.size.x / 2.0, p.size.y)
	p.pivot_offset = Vector2(p.size.x / 2.0, p.size.y)
	p.scale = Vector2(0.3, 0.3)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)
