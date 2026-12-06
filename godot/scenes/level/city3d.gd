## شهر سه‌بعدی (دیوراما، low-poly): ساختمان‌ها، نور و سایه، آسمان و حال‌وهوا، مردم، سکه‌ها، دود و انیمیشن‌ها
## همان رابط city.gd دوبعدی: update_state / year_end / say_mood / col
## مختصات صفحه: ۱۶۰۰×۵۸۰ (برچسب‌های دوبعدی روی تصویر سه‌بعدی)
extends Node2D

const W := 1600.0
const H := 580.0

const MOODS := {
	"good": {"sky": [Color("86afc2"), Color("eeeee4")], "sun": Color("fff1d6"), "energy": 1.35, "ambient": 0.22, "grass": Color("a9b48c"), "hill": Color("8fa27a"), "cloud": Color("fffaf0"), "clouds": 4, "fog": 0.0, "fogc": Color("eeeee4"), "rain": 0.0, "light": 0.0, "label": "مردم راضی‌اند"},
	"meh": {"sky": [Color("8fa5b1"), Color("e9e6dc")], "sun": Color("f4f4f4"), "energy": 1.05, "ambient": 0.22, "grass": Color("a2b083"), "hill": Color("8b9f78"), "cloud": Color("f2f4f6"), "clouds": 6, "fog": 0.004, "fogc": Color("e3ebef"), "rain": 0.0, "light": 0.0, "label": "مردم کمی نگرانند"},
	"recession": {"sky": [Color("55616d"), Color("a9b2ba")], "sun": Color("c6d0da"), "energy": 0.55, "ambient": 0.2, "grass": Color("8a9a7c"), "hill": Color("6f7e66"), "cloud": Color("7d8791"), "clouds": 10, "fog": 0.02, "fogc": Color("9aa3ab"), "rain": 1.0, "light": 0.0, "label": "بیکاری مردم را غمگین کرده"},
	"inflation": {"sky": [Color("d2703a"), Color("fbd6a6")], "sun": Color("ffc07a"), "energy": 1.25, "ambient": 0.2, "grass": Color("b8b06a"), "hill": Color("a39a58"), "cloud": Color("f6c99a"), "clouds": 5, "fog": 0.006, "fogc": Color("f6c99a"), "rain": 0.0, "light": 0.0, "label": "گرانی مردم را عصبانی کرده"},
	"hyper": {"sky": [Color("320d10"), Color("a13a27")], "sun": Color("ff6a48"), "energy": 0.7, "ambient": 0.15, "grass": Color("7e6a4c"), "hill": Color("5a4434"), "cloud": Color("2b1d20"), "clouds": 12, "fog": 0.018, "fogc": Color("6a2420"), "rain": 0.0, "light": 1.0, "label": "ابرتورم! پول بی‌ارزش شده"},
}

const X_BAKERY := -14.0
const X_HOMES := [-9.4, -6.5, -3.6]
const X_FACTORY := 1.6
const X_BANK := 7.7
const X_PRESS := 10.4
const X_CB := 14.0
const SHIRTS := ["2471a3", "c0392b", "27ae60", "8e44ad", "d35400", "16a085", "2c3e50", "e67e22", "7f8c8d", "c2185b"]

var col := {}
var chips := {}
var mood := ""
var face_mood := "good"
var _from := {}
var _to := {}
var mood_t := 1.0

var t := 0.0
var speed := 1.0
var out_ratio := 1.0
var emp := 1.0
var idle := 0
var queue_n := 0
var printing := 0.0
var smoke_acc := 0.0
var lightning_t := 3.0
var flash := 0.0

var vp: SubViewport
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var world: Node3D
var mats := {}
var m_grass: StandardMaterial3D
var m_hill: StandardMaterial3D
var m_cloud: StandardMaterial3D
var m_lit: StandardMaterial3D
var m_dark: StandardMaterial3D

var fac_windows: Array[MeshInstance3D] = []
var home_windows: Array[MeshInstance3D] = []
var gear: Node3D
var rollers: Array[Node3D] = []
var flag: MeshInstance3D
var boxes_root: Node3D
var vault_root: Node3D
var price_label: Label3D
var clouds: Array = []
var drops: Array = []
var smoke: Array = []
var walkers: Array = []
var idlers: Array[Node3D] = []
var queuers: Array[Node3D] = []
var coins: Array = []
var notes: Array = []
var arcs: Array = []
var overlay: Node2D
var info := {}
var labels := {}


class Overlay extends Node2D:
	var city
	func _draw() -> void:
		city._draw_overlay(self)


## قاب‌بندی دوربین برای صفحه‌هایی که بخشی از شهر را پوشانده‌اند (مثل منوی عنوان)
func set_framing(h_offset: float, fov: float) -> void:
	cam.h_offset = h_offset
	cam.fov = fov


func _ready() -> void:
	for k in MOODS.good:
		col[k] = MOODS.good[k]
	mood = "good"

	var svc := SubViewportContainer.new()
	svc.size = Vector2(W, H)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	vp = SubViewport.new()
	vp.size = Vector2i(int(W), int(H))
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.positional_shadow_atlas_size = 0
	svc.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)

	_build_env()
	_build_ground()
	_build_bakery()
	_build_homes()
	_build_factory()
	_build_bank()
	_build_press()
	_build_central_bank()
	_build_decor()
	_build_people()
	_build_arcs()

	overlay = Overlay.new()
	overlay.city = self
	add_child(overlay)
	# برچسب هر بخش: کارت کوچک کرم روی پیاده‌رو، زیر همان ساختمان
	var names := {"shop": ["بازار", X_BAKERY], "homes": ["خانوارها", X_HOMES[1]], "factory": ["کارخانه", X_FACTORY], "bank": ["بانک تجاری", X_BANK], "cb": ["بانک مرکزی", (X_CB + X_PRESS) / 2.0]}
	for k in names:
		var chip := PanelContainer.new()
		var sb := ThemeBuilder.box(Color(ThemeBuilder.PANEL, 0.93), 10, ThemeBuilder.LINE, 1, 3, 10)
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		chip.add_theme_stylebox_override("panel", sb)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.layout_direction = Control.LAYOUT_DIRECTION_RTL
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -2)
		chip.add_child(v)
		var nl := ThemeBuilder.label(names[k][0], "", 14, ThemeBuilder.ACCENT)
		nl.add_theme_font_override("font", ThemeBuilder.font_bold)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nl)
		var vl := ThemeBuilder.label("", "", 12, ThemeBuilder.INK)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vl.text_direction = Control.TEXT_DIRECTION_RTL
		v.add_child(vl)
		add_child(chip)
		info[k] = vl
		info[k + "_name"] = nl
		chips[k] = [chip, _screen(Vector3(names[k][1], 0, 0.9))]
	_place_chips.call_deferred()
	_apply_colors()


# ---------- ابزار ساخت ----------
func _mat(c: Color, rough: float = 0.85, emit := false) -> StandardMaterial3D:
	var key := c.to_html() + str(rough) + str(emit)
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emit:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.6
	mats[key] = m
	return m


func _mi(mesh: Mesh, pos: Vector3, m: Material, parent: Node3D = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent else world).add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, c, parent: Node3D = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mi(b, pos, c if c is Material else _mat(c), parent, rot)


func _cyl(r_top: float, r_bot: float, h: float, pos: Vector3, c, parent: Node3D = null, seg: int = 14, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return _mi(m, pos, c if c is Material else _mat(c), parent, rot)


func _prism(size: Vector3, pos: Vector3, c, parent: Node3D = null, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = size
	return _mi(m, pos, c if c is Material else _mat(c), parent, rot)


func _sphere(r: float, pos: Vector3, c, parent: Node3D = null, seg: int = 10) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = maxi(4, seg / 2)
	return _mi(m, pos, c if c is Material else _mat(c), parent)


func _text3d(text: String, pos: Vector3, size: int, c: Color, parent: Node3D = null, outline := Color(0, 0, 0, 0), billboard := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = ThemeBuilder.font_bold
	l.font_size = size
	l.pixel_size = 0.0085
	l.modulate = c
	l.position = pos
	l.outline_size = 10 if outline.a > 0 else 0
	l.outline_modulate = outline
	l.shaded = false
	l.double_sided = false
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	(parent if parent else world).add_child(l)
	return l


func _label(text: String, center: Vector2, size: int, color: Color, bold: bool = false, outline := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font = ThemeBuilder.font_bold if bold else ThemeBuilder.font_regular
	ls.font_size = size
	ls.font_color = color
	if outline.a > 0:
		ls.outline_size = 6
		ls.outline_color = outline
	l.label_settings = ls
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(360, size * 1.8)
	l.position = center - l.size / 2.0
	l.pivot_offset = l.size / 2.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _screen(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


# ---------- محیط ----------
func _build_env() -> void:
	cam = Camera3D.new()
	cam.fov = 27.0
	cam.position = Vector3(0, 8.2, 25.0)
	vp.add_child(cam)
	cam.look_at(Vector3(0, 2.1, -2.5))
	cam.current = true

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 60.0
	sun.rotation_degrees = Vector3(-48, -35, 0)
	world.add_child(sun)

	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.ground_bottom_color = Color("6a5a48")
	sky_mat.sky_energy_multiplier = 0.85
	sky_mat.sun_angle_max = 20.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 0.82
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.92
	env.adjustment_contrast = 1.08
	env.fog_enabled = true
	env.fog_density = 0.0
	env.glow_enabled = false
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)


func _build_ground() -> void:
	m_grass = StandardMaterial3D.new()
	m_grass.albedo_color = col.grass
	m_grass.roughness = 1.0
	m_hill = StandardMaterial3D.new()
	m_hill.albedo_color = col.hill
	m_hill.roughness = 1.0
	m_cloud = StandardMaterial3D.new()
	m_cloud.albedo_color = Color.WHITE
	m_cloud.roughness = 1.0
	m_lit = _mat(Color("ffd36a"), 0.4, true)
	m_dark = _mat(Color("4a4a52"), 0.3)

	# سکوی دیوراما
	_box(Vector3(44, 0.6, 24), Vector3(0, -0.3, -4), m_grass)
	_box(Vector3(44.2, 1.4, 24.2), Vector3(0, -1.3, -4), Color("7a5a3c"))
	_box(Vector3(44.4, 0.3, 24.4), Vector3(0, -2.1, -4), Color("5e442d"))
	# پیاده‌رو و خیابان
	_box(Vector3(44, 0.12, 1.6), Vector3(0, 0.06, -0.6), Color("d8cfbd"))
	_box(Vector3(44, 0.16, 0.2), Vector3(0, 0.08, 0.25), Color("bfb39b"))
	_box(Vector3(44, 0.06, 3.4), Vector3(0, 0.03, 2.1), Color("50545b"))
	for i in 22:
		_box(Vector3(0.9, 0.07, 0.12), Vector3(-21 + i * 2.0, 0.04, 2.1), Color("e8d36a"))
	# تپه‌ها
	var hp := [[-24, -26, 9, 4.5], [-12, -30, 12, 5.5], [2, -28, 10, 4.0], [15, -31, 13, 6.0], [27, -26, 9, 4.5], [-30, -36, 14, 7], [30, -38, 14, 7.5]]
	for h in hp:
		var s := _sphere(1.0, Vector3(h[0], -1.0, h[1]), m_hill, null, 9)
		s.scale = Vector3(h[2], h[3], h[2] * 0.6)
	# ابرها
	for i in 12:
		var g := Node3D.new()
		world.add_child(g)
		for j in 4:
			var r := randf_range(0.8, 1.4)
			_sphere(r, Vector3(j * 1.1 - 1.6, randf_range(-0.2, 0.4), randf_range(-0.4, 0.4)), m_cloud, g, 8)
		g.position = Vector3(randf_range(-30, 30), randf_range(10, 14), randf_range(-22, -12))
		g.scale = Vector3.ONE * randf_range(0.7, 1.2)
		clouds.append({"node": g, "v": randf_range(0.4, 1.0)})
	# باران
	var rain_m := _mat(Color(0.85, 0.9, 0.95), 0.2)
	for i in 120:
		var d := _box(Vector3(0.025, 0.45, 0.025), Vector3(randf_range(-22, 22), randf_range(0, 14), randf_range(-12, 6)), rain_m)
		d.visible = false
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drops.append(d)


# ---------- ساختمان‌ها ----------
func _window(pos: Vector3, size: Vector2, list: Array[MeshInstance3D], parent: Node3D = null, shutters := Color(0, 0, 0, 0)) -> void:
	_box(Vector3(size.x + 0.14, size.y + 0.14, 0.06), pos - Vector3(0, 0, 0.01), Color("fffaf0"), parent)
	var w := _box(Vector3(size.x, size.y, 0.08), pos, m_lit, parent)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	list.append(w)
	# چهارچوب صلیبی و لبه‌ی پنجره
	_box(Vector3(0.04, size.y, 0.1), pos + Vector3(0, 0, 0.01), Color("fffaf0"), parent)
	_box(Vector3(size.x, 0.04, 0.1), pos + Vector3(0, 0, 0.01), Color("fffaf0"), parent)
	_box(Vector3(size.x + 0.3, 0.07, 0.18), pos + Vector3(0, -size.y / 2.0 - 0.08, 0.05), Color("e9e0cc"), parent)
	if shutters.a > 0:
		for sx in [-1.0, 1.0]:
			_box(Vector3(0.18, size.y + 0.1, 0.05), pos + Vector3(sx * (size.x / 2.0 + 0.17), 0, 0.0), shutters, parent)


func _build_bakery() -> void:
	var x := X_BAKERY
	# پی، دیوار آجری کرم، قرنیز چوبی
	_box(Vector3(4.2, 0.22, 3.2), Vector3(x, 0.11, -3.0), Color("bdb3a1"))
	_box(Vector3(4.0, 2.5, 3.0), Vector3(x, 1.47, -3.0), Color("f1e2c6"))
	_box(Vector3(4.2, 0.14, 3.2), Vector3(x, 2.76, -3.0), Color("fffaf0"))
	_box(Vector3(4.0, 0.6, 2.8), Vector3(x, 3.1, -3.1), Color("e6d3b0"))
	_box(Vector3(4.2, 0.12, 3.0), Vector3(x, 3.46, -3.1), Color("8f4a38"))
	# تابلو با قاب
	_box(Vector3(3.1, 0.66, 0.1), Vector3(x, 3.1, -1.68), Color("fffaf0"))
	_box(Vector3(2.95, 0.54, 0.12), Vector3(x, 3.1, -1.66), Color("8f4a38"))
	_text3d("نانوایی", Vector3(x, 3.1, -1.58), 56, Color("fff1d6"))
	# سایبان راه‌راه
	for i in 8:
		var c := Color("b8433a") if i % 2 == 0 else Color("fffaf0")
		_box(Vector3(0.5, 0.06, 1.0), Vector3(x - 1.75 + i * 0.5, 2.35, -1.1), c, null, Vector3(-22, 0, 0))
	_box(Vector3(4.0, 0.1, 0.06), Vector3(x, 2.17, -0.62), Color("b8433a"))
	# ویترین با قاب و نان‌ها
	_box(Vector3(2.2, 1.3, 0.06), Vector3(x - 0.7, 1.25, -1.49), Color("fffaf0"))
	_box(Vector3(2.0, 1.1, 0.08), Vector3(x - 0.7, 1.25, -1.47), Color("bfdbe0"))
	_box(Vector3(0.04, 1.1, 0.1), Vector3(x - 0.7, 1.25, -1.45), Color("fffaf0"))
	_box(Vector3(2.3, 0.1, 0.4), Vector3(x - 0.7, 0.62, -1.35), Color("8f4a38"))
	for i in 3:
		var b := _sphere(0.22, Vector3(x - 1.3 + i * 0.6, 0.85, -1.3), Color("d99a4e"), null, 8)
		b.scale = Vector3(1.4, 0.7, 0.8)
	# در چوبی با قاب و پله
	_box(Vector3(0.95, 1.75, 0.06), Vector3(x + 1.3, 1.05, -1.49), Color("fffaf0"))
	_box(Vector3(0.8, 1.6, 0.1), Vector3(x + 1.3, 1.0, -1.47), Color("7a4b2a"))
	_box(Vector3(0.5, 0.5, 0.12), Vector3(x + 1.3, 1.35, -1.44), Color("bfdbe0"))
	_box(Vector3(1.1, 0.12, 0.4), Vector3(x + 1.3, 0.06, -1.3), Color("cfc6b4"))
	# تخته‌سیاه قیمت، روی پایه‌ی بلند تا صف مردم جلویش را نگیرد
	_box(Vector3(1.8, 1.0, 0.08), Vector3(x + 2.6, 2.05, -0.6), Color("2f4b3c"), null, Vector3(-8, 0, 0))
	_box(Vector3(1.9, 1.1, 0.06), Vector3(x + 2.6, 2.05, -0.64), Color("8f6a48"), null, Vector3(-8, 0, 0))
	_box(Vector3(0.08, 2.6, 0.08), Vector3(x + 1.75, 1.3, -0.7), Color("7a4b2a"))
	_box(Vector3(0.08, 2.6, 0.08), Vector3(x + 3.45, 1.3, -0.7), Color("7a4b2a"))
	_text3d("قیمت نان", Vector3(x + 2.6, 2.36, -0.53), 30, Color("cfe3d4"), null).rotation_degrees.x = -8
	price_label = _text3d("", Vector3(x + 2.6, 1.98, -0.5), 54, Color.WHITE, null)
	price_label.rotation_degrees.x = -8

func _build_homes() -> void:
	var walls := [Color("e6b694"), Color("b8ccae"), Color("e9d39a")]
	var roofs := [Color("a65540"), Color("5d6b70"), Color("8f4a38")]
	var shut := [Color("6f8f7a"), Color("8a5a44"), Color("4f6f86")]
	for i in 3:
		var x: float = X_HOMES[i]
		var h := 2.5 if i == 1 else 2.0
		# پی سنگی، دیوار، نوار بالای دیوار
		_box(Vector3(2.7, 0.22, 2.8), Vector3(x, 0.11, -3.0), Color("bdb3a1"))
		_box(Vector3(2.5, h, 2.6), Vector3(x, 0.22 + h / 2.0, -3.0), walls[i])
		_box(Vector3(2.62, 0.12, 2.72), Vector3(x, 0.22 + h, -3.0), Color("fffaf0"))
		# بام با لبه‌ی بیرون‌زده و دودکش
		_prism(Vector3(3.1, 1.2, 3.1), Vector3(x, 0.28 + h + 0.6, -3.0), roofs[i])
		_box(Vector3(0.36, 1.0, 0.36), Vector3(x + 0.75, 0.28 + h + 0.8, -3.35), Color("9b8b78"))
		_box(Vector3(0.46, 0.08, 0.46), Vector3(x + 0.75, 0.28 + h + 1.32, -3.35), Color("7f7264"))
		# در با قاب، سایبان و پله
		_box(Vector3(0.72, 1.18, 0.06), Vector3(x, 0.8, -1.69), Color("fffaf0"))
		_box(Vector3(0.56, 1.06, 0.08), Vector3(x, 0.76, -1.67), shut[i].darkened(0.25))
		_sphere(0.04, Vector3(x + 0.18, 0.76, -1.6), Color("e8c35a"), null, 6)
		_box(Vector3(0.95, 0.06, 0.4), Vector3(x, 1.45, -1.5), roofs[i], null, Vector3(-14, 0, 0))
		_box(Vector3(0.9, 0.12, 0.36), Vector3(x, 0.06, -1.5), Color("cfc6b4"))
		var wy := 0.22 + h * 0.6
		_window(Vector3(x - 0.78, wy, -1.66), Vector2(0.48, 0.52), home_windows, null, shut[i])
		_window(Vector3(x + 0.78, wy, -1.66), Vector2(0.48, 0.52), home_windows, null, shut[i])
		if i == 1:
			_window(Vector3(x, 0.22 + h - 0.05, -1.66), Vector2(0.4, 0.3), home_windows)
		# باغچه‌ی کوچک جلوی خانه
		for bx in [-0.95, 0.95]:
			_sphere(0.24, Vector3(x + bx, 0.2, -1.35), Color("6f8f5e"), null, 8)

	# نیمکت و بیکارها
	_box(Vector3(5.6, 0.08, 0.4), Vector3(X_HOMES[1], 0.45, -0.9), Color("8b6b4a"))
	for k in [-2.6, 0.0, 2.6]:
		_box(Vector3(0.08, 0.4, 0.35), Vector3(X_HOMES[1] + k, 0.22, -0.9), Color("6b4f35"))
	for i in 10:
		var p := _person(Color("9a9488"), true)
		p.position = Vector3(X_HOMES[1] - 2.5 + i * 0.55, 0.45, -0.9)
		p.visible = false
		idlers.append(p)


func _build_factory() -> void:
	var x := X_FACTORY
	# پی، بدنه‌ی آجری و نوار بالا
	_box(Vector3(6.8, 0.22, 3.6), Vector3(x, 0.11, -3.2), Color("bdb3a1"))
	_box(Vector3(6.6, 2.4, 3.4), Vector3(x, 1.42, -3.2), Color("d9c9ad"))
	_box(Vector3(6.7, 0.14, 3.5), Vector3(x, 2.65, -3.2), Color("fffaf0"))
	for px in [-3.25, -1.6, 0.05, 1.7, 3.25]:
		_box(Vector3(0.18, 2.3, 0.1), Vector3(x + px, 1.37, -1.48), Color("c7b597"))
	# بام دندانه‌ای با نورگیر
	for i in 4:
		_prism(Vector3(1.65, 0.9, 3.4), Vector3(x - 2.47 + i * 1.65, 3.17, -3.2), Color("6f7d82"))
		_box(Vector3(0.06, 0.55, 3.2), Vector3(x - 2.0 + i * 1.65, 3.1, -3.2), Color("cfe0e4"), null, Vector3(0, 0, 30))
	# دودکش‌ها
	_cyl(0.32, 0.38, 4.6, Vector3(x + 1.6, 2.3, -4.2), Color("9c5b4a"))
	_cyl(0.36, 0.36, 0.25, Vector3(x + 1.6, 4.65, -4.2), Color("6f3a2d"))
	_cyl(0.33, 0.33, 0.2, Vector3(x + 1.6, 3.4, -4.2), Color("e9e2d6"))
	_cyl(0.28, 0.32, 3.9, Vector3(x + 2.6, 1.95, -4.2), Color("9c5b4a"))
	_cyl(0.31, 0.31, 0.22, Vector3(x + 2.6, 3.95, -4.2), Color("6f3a2d"))
	for i in 5:
		_window(Vector3(x - 1.6 + i * 0.7, 1.85, -1.48), Vector2(0.45, 0.6), fac_windows)
	# درِ کرکره‌ای بار
	_box(Vector3(1.35, 1.55, 0.06), Vector3(x + 2.4, 0.85, -1.49), Color("fffaf0"))
	_box(Vector3(1.2, 1.4, 0.08), Vector3(x + 2.4, 0.8, -1.47), Color("7d8487"))
	for k in 6:
		_box(Vector3(1.2, 0.03, 0.1), Vector3(x + 2.4, 0.25 + k * 0.22, -1.45), Color("6a7174"))
	_box(Vector3(1.6, 0.08, 0.55), Vector3(x + 2.4, 1.7, -1.25), Color("1f6f5c"))
	# تابلو
	_box(Vector3(2.75, 0.62, 0.06), Vector3(x - 0.2, 0.75, -1.47), Color("fffaf0"))
	_box(Vector3(2.6, 0.5, 0.08), Vector3(x - 0.2, 0.75, -1.45), Color("1f6f5c"))
	_text3d("کارخانه", Vector3(x - 0.2, 0.75, -1.4), 46, Color("fffaf0"))
	gear = Node3D.new()
	gear.position = Vector3(x - 2.6, 1.0, -1.42)
	world.add_child(gear)
	_cyl(0.42, 0.42, 0.12, Vector3.ZERO, Color("c9842b"), gear, 10, Vector3(90, 0, 0))
	for i in 8:
		var a := i * TAU / 8.0
		var tooth := _box(Vector3(0.14, 0.2, 0.12), Vector3(cos(a) * 0.5, sin(a) * 0.5, 0), Color("c9842b"), gear)
		tooth.rotation.z = a - PI / 2.0
	_cyl(0.14, 0.14, 0.16, Vector3.ZERO, Color("8a8070"), gear, 8, Vector3(90, 0, 0))
	boxes_root = Node3D.new()
	world.add_child(boxes_root)

func _build_bank() -> void:
	var x := X_BANK
	# پایه و بدنه‌ی سنگی با پیلاسترها
	_box(Vector3(3.9, 0.3, 3.3), Vector3(x, 0.15, -3.0), Color("bdb3a1"))
	_box(Vector3(3.6, 3.0, 3.0), Vector3(x, 1.8, -3.0), Color("efe8da"))
	for px in [-1.65, -0.6, 0.6, 1.65]:
		_box(Vector3(0.22, 2.9, 0.12), Vector3(x + px, 1.75, -1.47), Color("e2d8c3"))
	# قرنیز و تابلوی سبز
	_box(Vector3(3.9, 0.22, 3.3), Vector3(x, 3.38, -3.0), Color("e2d8c3"))
	_box(Vector3(3.7, 0.5, 0.12), Vector3(x, 3.0, -1.45), Color("1f6f5c"))
	_text3d("بانک", Vector3(x, 3.0, -1.38), 52, Color("fffaf0"))
	_box(Vector3(3.5, 0.3, 2.8), Vector3(x, 3.64, -3.0), Color("d8cfbd"))
	# ورودی شیشه‌ای با سایبان و پله
	_box(Vector3(0.95, 1.7, 0.06), Vector3(x, 1.15, -1.48), Color("fffaf0"))
	_box(Vector3(0.8, 1.6, 0.08), Vector3(x, 1.1, -1.46), Color("7fa9b8"))
	_box(Vector3(0.03, 1.6, 0.1), Vector3(x, 1.1, -1.44), Color("fffaf0"))
	_box(Vector3(1.4, 0.08, 0.6), Vector3(x, 2.1, -1.25), Color("1f6f5c"))
	_box(Vector3(1.4, 0.12, 0.4), Vector3(x, 0.06, -1.3), Color("cfc6b4"))
	# پنجره‌های بلند دو طرف
	for wx in [-1.12, 1.12]:
		_box(Vector3(0.7, 1.5, 0.06), Vector3(x + wx, 1.55, -1.48), Color("fffaf0"))
		_box(Vector3(0.58, 1.38, 0.08), Vector3(x + wx, 1.55, -1.46), Color("9fc3cf"))
		_box(Vector3(0.58, 0.04, 0.1), Vector3(x + wx, 1.75, -1.44), Color("fffaf0"))
	# دستگاه خودپرداز کوچک
	_box(Vector3(0.4, 0.7, 0.2), Vector3(x + 1.65, 0.65, -1.3), Color("5d6b70"))
	_box(Vector3(0.26, 0.18, 0.04), Vector3(x + 1.65, 0.82, -1.19), Color("9fe0c8"), null)
	vault_root = Node3D.new()
	world.add_child(vault_root)


func _build_press() -> void:
	var x := X_PRESS
	# سکو و بدنه‌ی دستگاه با پنل کنترل
	_box(Vector3(1.6, 0.14, 1.6), Vector3(x, 0.07, -2.2), Color("bdb3a1"))
	_box(Vector3(1.3, 1.45, 1.3), Vector3(x, 0.86, -2.2), Color("2f5f55"))
	_box(Vector3(1.36, 0.1, 1.36), Vector3(x, 1.6, -2.2), Color("c9842b"))
	_box(Vector3(0.6, 0.45, 0.6), Vector3(x, 1.88, -2.2), Color("244a43"))
	_box(Vector3(0.3, 0.2, 0.04), Vector3(x + 0.35, 1.3, -1.54), Color("9fe0c8"))
	_box(Vector3(1.0, 0.1, 0.5), Vector3(x, 0.45, -1.35), Color("e9e0cc"))
	for i in 2:
		var r := Node3D.new()
		r.position = Vector3(x - 0.3 + i * 0.6, 1.0, -1.52)
		world.add_child(r)
		_cyl(0.2, 0.2, 0.12, Vector3.ZERO, Color("e9e0cc"), r, 12, Vector3(90, 0, 0))
		_box(Vector3(0.34, 0.06, 0.14), Vector3.ZERO, Color("244a43"), r)
		rollers.append(r)
	_text3d("چاپخانه‌ی پول", Vector3(x, 2.45, -2.2), 34, Color("fffaf0"), null, Color("1f4f44"), true)

func _build_central_bank() -> void:
	var x := X_CB
	# سکوی پله‌ای
	_box(Vector3(5.0, 0.2, 3.8), Vector3(x, 0.1, -3.0), Color("cfc6b4"))
	_box(Vector3(4.6, 0.2, 3.4), Vector3(x, 0.3, -3.0), Color("ddd4c2"))
	_box(Vector3(4.2, 0.2, 3.0), Vector3(x, 0.5, -3.0), Color("e9e0cc"))
	# بدنه، پنجره‌ها و در
	_box(Vector3(3.8, 2.3, 2.2), Vector3(x, 1.75, -3.4), Color("efe6d2"))
	for wx in [-1.2, 1.2]:
		_box(Vector3(0.55, 1.0, 0.06), Vector3(x + wx, 1.9, -2.29), Color("9fc3cf"))
	_box(Vector3(0.95, 1.6, 0.06), Vector3(x, 1.4, -2.3), Color("fffaf0"))
	_box(Vector3(0.8, 1.5, 0.08), Vector3(x, 1.35, -2.28), Color("6b4a35"))
	# ستون‌ها با سرستون و پایه
	for i in 5:
		var cx := x - 1.6 + i * 0.8
		_box(Vector3(0.44, 0.12, 0.44), Vector3(cx, 0.66, -2.0), Color("fffaf0"))
		_cyl(0.15, 0.17, 2.1, Vector3(cx, 1.77, -2.0), Color("fbf6ea"), null, 12)
		_box(Vector3(0.44, 0.12, 0.44), Vector3(cx, 2.88, -2.0), Color("fffaf0"))
	# سردر، کتیبه و شیروانی مثلثی
	_box(Vector3(4.4, 0.42, 2.9), Vector3(x, 3.15, -2.95), Color("ece2cc"))
	_box(Vector3(2.4, 0.3, 0.05), Vector3(x, 3.15, -1.49), Color("1f6f5c"))
	_text3d("بانک مرکزی", Vector3(x, 3.15, -1.45), 32, Color("fffaf0"))
	_box(Vector3(4.6, 0.1, 3.0), Vector3(x, 3.41, -2.95), Color("fffaf0"))
	_prism(Vector3(4.6, 1.05, 2.9), Vector3(x, 3.98, -2.95), Color("f0e6d1"))
	_cyl(0.24, 0.24, 0.08, Vector3(x, 3.85, -1.48), Color("c9842b"), null, 16, Vector3(90, 0, 0))
	_cyl(0.16, 0.16, 0.1, Vector3(x, 3.85, -1.46), Color("e0a24a"), null, 16, Vector3(90, 0, 0))
	_cyl(0.03, 0.03, 1.4, Vector3(x, 5.1, -2.95), Color("6b6255"), null, 6)
	flag = _box(Vector3(0.7, 0.42, 0.03), Vector3(x + 0.36, 5.55, -2.95), Color("1f6f5c"))

func _build_decor() -> void:
	# درخت‌ها و چراغ‌ها
	for p in [Vector3(-17.5, 0, -2.5), Vector3(-11.6, 0, -4.6), Vector3(-1.3, 0, -4.8), Vector3(5.2, 0, -4.8), Vector3(17.5, 0, -2.5), Vector3(-19, 0, 5.0), Vector3(19, 0, 5.2), Vector3(-6.6, 0, 5.4), Vector3(9, 0, 5.4)]:
		_cyl(0.1, 0.13, 0.9, p + Vector3(0, 0.45, 0), Color("6b4a32"), null, 6)
		_cyl(0.0, 0.75, 1.5, p + Vector3(0, 1.55, 0), Color("4f7a52"), null, 7)
		_cyl(0.0, 0.55, 1.1, p + Vector3(0, 2.25, 0), Color("5e8a5c"), null, 7)
	for lx in [-9.2, -0.8, 5.3, 12.2]:
		_cyl(0.04, 0.05, 2.0, Vector3(lx, 1.0, 0.1), Color("3b3b44"), null, 6)
		_sphere(0.13, Vector3(lx, 2.05, 0.1), _mat(Color("fff2c4"), 0.3, true), null, 8)


func _build_arcs() -> void:
	arcs = [
		_bez(Vector3(X_PRESS, 2.2, -2.2), Vector3(9.2, 7.0, -2.0), Vector3(X_BANK, 4.0, -2.8)),
		_bez(Vector3(X_BANK, 4.0, -2.8), Vector3(5.0, 8.0, -2.0), Vector3(X_FACTORY + 0.5, 3.6, -2.8)),
		_bez(Vector3(X_FACTORY + 0.5, 3.6, -2.8), Vector3(-2.5, 8.0, -2.0), Vector3(X_HOMES[1], 3.6, -2.6)),
	]
	var dot := _mat(Color(1, 1, 1), 0.5, true)
	for i in 2:
		var pts: Array = arcs[i]
		for j in range(0, pts.size(), 2):
			var d := _sphere(0.05, pts[j], dot, null, 6)
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_text3d("پول تازه", Vector3(9.2, 5.4, -2.0), 40, Color.WHITE, null, Color(0, 0, 0, 0.5), true)
	_text3d("وام", Vector3(5.0, 6.0, -2.0), 40, Color.WHITE, null, Color(0, 0, 0, 0.5), true)


func _bez(p0: Vector3, c: Vector3, p1: Vector3, n: int = 30) -> Array:
	var out := []
	for i in n + 1:
		var u := float(i) / n
		out.append(p0.lerp(c, u).lerp(c.lerp(p1, u), u))
	return out


# ---------- آدم‌ها و سکه‌ها ----------
func _person(shirt: Color, sitting: bool = false) -> Node3D:
	var p := Node3D.new()
	world.add_child(p)
	var body := CapsuleMesh.new()
	body.radius = 0.15
	body.height = 0.55
	body.radial_segments = 8
	body.rings = 2
	_mi(body, Vector3(0, 0.55 if not sitting else 0.25, 0), _mat(shirt), p)
	_sphere(0.14, Vector3(0, 0.95 if not sitting else 0.65, 0), Color("f1c9a5"), p, 8)
	if not sitting:
		var legs := Node3D.new()
		legs.name = "legs"
		p.add_child(legs)
		for s in [-0.07, 0.07]:
			var l := _box(Vector3(0.08, 0.32, 0.08), Vector3(s, 0.16, 0), Color("3d3d46"), legs)
			l.name = "l" + str(s)
	return p


func _build_people() -> void:
	for i in 10:
		var p := _person(Color(SHIRTS[i]))
		var bag := _box(Vector3(0.18, 0.2, 0.12), Vector3(0.2, 0.45, 0), Color("e9c48f"), p)
		bag.visible = false
		walkers.append({"node": p, "bag": bag, "x": randf_range(-12.5, -1.0), "dir": 1 if randf() < 0.5 else -1, "phase": randf() * 6.0, "far": i % 3 == 2, "z": -0.9 + (i % 3) * 0.3})
	for i in 8:
		var q := _person(Color(SHIRTS[(i + 3) % 10]))
		q.position = Vector3(X_BAKERY + 1.6 + i * 0.45, 0.12, -0.6)
		q.rotation.y = PI / 2.0
		q.visible = false
		queuers.append(q)


func _sync_coins(n: int) -> void:
	while coins.size() < n:
		var dep := coins.size() % 2 == 1
		var c := _cyl(0.2, 0.2, 0.06, Vector3.ZERO, _mat(Color("5dade2") if dep else Color("f2c14e"), 0.3), null, 14, Vector3(90, 0, 0))
		coins.append({"node": c, "t": randf()})
	while coins.size() > n:
		coins.pop_back().node.queue_free()


func _loop(u: float) -> Vector3:
	var pts := [Vector3(X_FACTORY, 0.26, 1.3), Vector3(X_BAKERY + 1, 0.26, 1.3), Vector3(X_BAKERY + 1, 0.26, 2.9), Vector3(X_FACTORY, 0.26, 2.9), Vector3(X_FACTORY, 0.26, 1.3)]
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


# ---------- وضعیت اقتصاد ----------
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
		_apply_colors()


func update_state(s: Dictionary, instant: bool = false) -> void:
	var f: Dictionary = s.history[0]
	set_mood("good" if s.year == 0 and s.unemployment < 0.03 else mood_of(s), instant)
	speed = minf(3.0, s.V / f.V)
	out_ratio = s.T / s.Tcap
	emp = 1.0 - s.unemployment
	idle = mini(10, roundi(s.unemployment * 10.0 + 0.2))
	queue_n = clampi(roundi((s.inflation - 0.3) * 10.0), 0, 8)
	var ratio: float = (s.M + s.M2) / (f.M + f.M2)
	_sync_coins(roundi(clampf(12.0 + 7.0 * log(ratio) / log(2.0), 4.0, 36.0)))

	var lit := roundi(out_ratio * 5.0)
	for i in fac_windows.size():
		fac_windows[i].material_override = m_lit if i < lit else m_dark
	var lit_h := roundi(emp * 6.0)
	for i in home_windows.size():
		home_windows[i].material_override = m_lit if i < lit_h else m_dark
	for i in idlers.size():
		idlers[i].visible = i < idle
	for i in queuers.size():
		queuers[i].visible = i < queue_n

	for c in boxes_root.get_children():
		c.queue_free()
	var nb := clampi(roundi(4.0 * s.T / f.T), 1, 10)
	var bi := 0
	for row in 4:
		for j in [4, 3, 2, 1][row]:
			if bi >= nb:
				break
			_box(Vector3(0.36, 0.36, 0.36), Vector3(X_FACTORY + 3.6 + j * 0.38 + row * 0.19, 0.18 + row * 0.36, -1.1), Color("c89b62"), boxes_root)
			bi += 1
	for c in vault_root.get_children():
		c.queue_free()
	var nv := clampi(roundi(4.0 + 2.5 * log(maxf(0.01, s.M2 / f.M2)) / log(2.0)), 1, 12)
	for i in nv:
		_cyl(0.24, 0.24, 0.08, Vector3(X_BANK - 2.15, 0.05 + i * 0.09, -1.0), _mat(Color("5dade2"), 0.3), vault_root, 12)

	price_label.text = Fa.big(Fa.bread_price(s.P)) + " ت"
	price_label.font_size = 48 if price_label.text.length() < 9 else 36
	info.cb.text = "پول نقد M: " + Fa.big(s.M)
	info.bank.text = "سپرده M′: " + Fa.big(s.M2) + " · ذخیره " + Fa.num(s.r * 100) + "٪"
	info.factory.text = "تولید T: " + Fa.num(s.T, 1) + " از ظرفیت " + Fa.num(s.Tcap, 1)
	info.homes.text = MOODS[mood].label + " · V = " + Fa.num(s.V, 1)
	info.shop.text = "شاخص قیمت P: " + Fa.num(s.P, 1 if s.P < 1000 else 0)
	_place_chips.call_deferred()


# ---------- پایان سال ----------
func year_end(prev: Dictionary, s: Dictionary, g: float) -> void:
	banner("سال " + Fa.num(s.year))
	if g > 0.005:
		printing = 2.0
		var path: Array = arcs[0] + arcs[1] + arcs[2]
		for i in mini(28, roundi(g * 45.0) + 4):
			_note(path, -i * 0.09, true)
		Sfx.play("press")
		floater(Vector3(X_CB, 6.2, -2.5), "+" + Fa.num(g * 100) + "٪ پول", ThemeBuilder.ACCENT)
	elif g < -0.005:
		var back: Array = arcs[0].duplicate()
		back.reverse()
		for i in mini(16, roundi(-g * 45.0) + 3):
			_note(back, -i * 0.09, false)
		Sfx.play("shred")
		floater(Vector3(X_CB, 6.2, -2.5), "−" + Fa.num(-g * 100) + "٪ پول", Color("555555"))
	var infl_c := ThemeBuilder.C_PRICE if s.inflation > 0.05 else (ThemeBuilder.BLUE if s.inflation < -0.005 else ThemeBuilder.GOOD)
	floater(Vector3(X_BAKERY, 4.4, -2.5), "قیمت " + Fa.pct(s.inflation), infl_c, 0.5)
	floater(Vector3(X_FACTORY - 1.0, 4.4, -2.5), "تولید " + Fa.pct(s.dT), ThemeBuilder.BAD if s.dT < 0 else ThemeBuilder.GOOD, 0.8)
	var du: float = s.unemployment - prev.unemployment
	if absf(du) > 0.005:
		floater(Vector3(X_HOMES[1], 5.6, -2.5), "بیکاری " + Fa.pct(du), ThemeBuilder.BAD if du > 0 else ThemeBuilder.GOOD, 1.1)
	if absf(s.inflation) > 0.005:
		var tw := create_tween()
		tw.tween_interval(0.6)
		tw.tween_property(price_label, "scale", Vector3(1.6, 1.6, 1.6), 0.15).set_trans(Tween.TRANS_BACK)
		tw.tween_property(price_label, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var tw2 := create_tween()
	tw2.tween_interval(0.9)
	tw2.tween_callback(_mood_sound.bind(mood_of(s)))


func _mood_sound(m: String) -> void:
	match m:
		"hyper":
			Sfx.play("alarm")
			lightning_t = 0.2
			_shake()
		"inflation":
			Sfx.play("register")
		"recession":
			Sfx.play("sad")
		_:
			Sfx.play("good")


func _shake() -> void:
	var base := cam.position
	var tw := create_tween()
	for i in 12:
		var k := 1.0 - i / 12.0
		tw.tween_property(cam, "position", base + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.25 * k, 0.04)
	tw.tween_property(cam, "position", base, 0.05)


func _note(path: Array, u0: float, green: bool) -> void:
	var n := _box(Vector3(0.5, 0.28, 0.02), Vector3(0, -10, 0), _mat(Color("7cc47f") if green else Color("b9b9b9"), 0.6))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	notes.append({"node": n, "path": path, "u": u0, "j": Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.3), randf_range(-0.4, 0.4)), "spin": Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))})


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


func floater(p3: Vector3, text: String, color: Color, delay: float = 0.0) -> void:
	var l := _label(text, _screen(p3), 26, color, true, Color.WHITE)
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
	var w: Dictionary = walkers.pick_random()
	var n: Node3D = w.node
	say(arr.pick_random(), _screen(n.position + Vector3(0, 1.3, 0)))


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


# ---------- رنگ‌ها ----------
func _apply_colors() -> void:
	var sky: Array = col.sky
	sky_mat.sky_top_color = sky[0]
	sky_mat.sky_horizon_color = sky[1]
	sky_mat.ground_horizon_color = sky[1]
	sun.light_color = col.sun
	sun.light_energy = float(col.energy) * 0.8 + flash * 3.0
	env.ambient_light_energy = float(col.ambient) + flash
	env.fog_density = float(col.fog)
	env.fog_light_color = col.fogc
	m_grass.albedo_color = col.grass
	m_hill.albedo_color = col.hill
	m_cloud.albedo_color = col.cloud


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
			elif b is String:
				col[key] = b
			else:
				col[key] = lerpf(float(a), float(b), k)
	# دوربین: حرکت آرام
	cam.rotation_degrees.y = sin(t * 0.15) * 1.2

	for i in clouds.size():
		var c: Dictionary = clouds[i]
		var node: Node3D = c.node
		node.position.x += c.v * dt * (3.0 if mood == "hyper" else 1.0)
		if node.position.x > 34.0:
			node.position.x = -34.0
		node.visible = i < int(col.clouds)
	var raining := float(col.rain) > 0.5
	for d in drops:
		var dm: MeshInstance3D = d
		dm.visible = raining
		if raining:
			dm.position.y -= 14.0 * dt
			if dm.position.y < 0.0:
				dm.position = Vector3(randf_range(-22, 22), randf_range(10, 14), randf_range(-12, 6))
	if float(col.light) > 0.5:
		lightning_t -= dt
		if lightning_t <= 0.0:
			lightning_t = randf_range(2.5, 6.0)
			flash = 1.0
			Sfx.play("thunder")
	flash = maxf(0.0, flash - dt * 2.5)
	_apply_colors()

	# پرچم و چاپخانه و چرخ‌دنده
	flag.rotation.y = sin(t * 4.0) * 0.25
	printing = maxf(0.0, printing - dt)
	for i in rollers.size():
		rollers[i].rotation.z += dt * (14.0 if printing > 0 else 0.3) * (1 if i == 0 else -1)
	gear.rotation.z -= dt * 1.6 * out_ratio * out_ratio

	# دود
	smoke_acc += dt * 7.0 * pow(out_ratio, 3.0)
	while smoke_acc > 1.0:
		smoke_acc -= 1.0
		var top: Vector3 = [Vector3(X_FACTORY + 1.6, 4.8, -4.2), Vector3(X_FACTORY + 2.6, 4.1, -4.2)][randi() % 2]
		var dark := mood == "hyper" or mood == "recession"
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("6d6a6a") if dark else Color("f2f2f2")
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.roughness = 1.0
		var s := _sphere(0.25, top, sm, null, 8)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.append({"node": s, "p": top, "a": 0.0, "drift": randf_range(0.4, 1.2)})
	for p in smoke:
		p.a += dt / 3.5
		var n: MeshInstance3D = p.node
		n.position = p.p + Vector3(p.drift * p.a * 2.0, 2.8 * p.a, 0.3 * p.a)
		n.scale = Vector3.ONE * (1.0 + 3.0 * p.a)
		var m: StandardMaterial3D = n.material_override
		m.albedo_color.a = 0.75 * (1.0 - p.a)
		if p.a >= 1.0:
			n.queue_free()
	smoke = smoke.filter(func(p): return p.a < 1.0)

	# عابران
	var spd := minf(2.2, speed)
	var active := maxi(2, 10 - idle)
	for i in walkers.size():
		var w: Dictionary = walkers[i]
		var node: Node3D = w.node
		node.visible = i < active
		if not node.visible:
			continue
		var left := X_BAKERY + 1.2
		var right: float = -0.8 if w.far else X_HOMES[2] + 0.5
		w.x += w.dir * 1.0 * spd * dt
		if w.x < left:
			w.x = left
			w.dir = 1
			w.bag.visible = true
		elif w.x > right:
			w.x = right
			w.dir = -1
			w.bag.visible = false
		w.phase += dt * 9.0 * spd
		node.position = Vector3(w.x, 0.12 + absf(sin(w.phase)) * 0.05, w.z)
		node.rotation.y = PI / 2.0 if w.dir > 0 else -PI / 2.0
		var legs: Node3D = node.get_node("legs")
		legs.get_child(0).rotation.x = sin(w.phase) * 0.6
		legs.get_child(1).rotation.x = -sin(w.phase) * 0.6

	# سکه‌های غلتان
	for c in coins:
		c.t = fmod(c.t + dt * 0.05 * speed, 1.0)
		var n: MeshInstance3D = c.node
		var p := _loop(c.t)
		n.position = p
		n.rotation = Vector3(PI / 2.0, 0, -c.t * 120.0)

	# اسکناس‌های پرنده
	for nt in notes:
		nt.u += dt / 2.6
		var n: MeshInstance3D = nt.node
		if nt.u < 0.0:
			continue
		var path: Array = nt.path
		var f: float = clampf(nt.u, 0.0, 0.9999) * (path.size() - 1)
		var i := int(f)
		n.position = path[i].lerp(path[i + 1], f - i) + nt.j * sin(nt.u * 3.0)
		n.rotation = nt.spin * nt.u
		if nt.u >= 1.0:
			n.queue_free()
	notes = notes.filter(func(nt): return nt.u < 1.0)
	overlay.queue_redraw()


# ---------- لایه‌ی دوبعدی: حباب چهره‌ی مردم ----------
func _draw_overlay(c: Node2D) -> void:
	var bp := _screen(Vector3(X_HOMES[1], 5.4, -3.0))
	c.draw_rect(Rect2(bp - Vector2(34, 30), Vector2(68, 56)), Color.WHITE)
	c.draw_colored_polygon(PackedVector2Array([bp + Vector2(-8, 25), bp + Vector2(8, 25), bp + Vector2(0, 38)]), Color.WHITE)
	_face(c, bp, 21.0, face_mood)


func _face(c: Node2D, p: Vector2, r: float, m: String) -> void:
	var skin: Color = {"good": Color("ffd84d"), "meh": Color("ffd84d"), "recession": Color("f6d26b"), "inflation": Color("f28b5b"), "hyper": Color("e0504a")}[m]
	c.draw_circle(p, r, skin)
	c.draw_arc(p, r, 0, TAU, 32, Color(0, 0, 0, 0.25), 2.0, true)
	var ink := Color("3a2a1a")
	var ey := p + Vector2(0, -5)
	if m == "hyper":
		for sx in [-7, 7]:
			c.draw_circle(ey + Vector2(sx, 0), 4.5, Color.WHITE)
			c.draw_circle(ey + Vector2(sx, 0), 2, ink)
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


func show_info(on: bool) -> void:
	for k in chips:
		chips[k][0].visible = on


## کارت‌ها وسط ساختمان قرار می‌گیرند و از لبه‌ی صفحه بیرون نمی‌زنند
func _place_chips() -> void:
	for k in chips:
		var chip: PanelContainer = chips[k][0]
		chip.reset_size()
		var c: Vector2 = chips[k][1]
		chip.position = Vector2(clampf(c.x - chip.size.x / 2.0, 8.0, W - chip.size.x - 8.0), c.y - chip.size.y / 2.0)
