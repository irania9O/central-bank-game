## رابط کاربری مرحله: نوار بالا، تصمیم‌ها، معادله، نمودار، روزنامه، اعلان‌ها
extends Control

signal end_year
signal policy_changed(money_change: float, r: float)
signal open_cards
signal open_menu

const Chart := preload("res://scenes/level/chart.gd")
const TERM_NAMES := {"M": "پول نقد", "V": "دفعات خرج", "M2": "سپرده", "V2": "گردش سپرده", "P": "قیمت", "T": "تولید"}

var money_slider: HSlider
var money_out: Label
var reserve_slider: HSlider
var reserve_out: Label
var reserve_box: Control
var forced_note: Label
var end_btn: Button
var goal_label: RichTextLabel
var title_label: Label
var year_label: Label
var cards_btn: Button
var meters_box: HBoxContainer
var terms := {}
var stats := {}
var total_label: Label
var k_label: Label
var chart: Control
var news_list: VBoxContainer
var event_banner: PanelContainer
var event_label: RichTextLabel
var toast_panel: PanelContainer
var toast_label: RichTextLabel
var _values := {}
var _forced_min := -20.0
var meters := {}
var goal_text: RichTextLabel
# بخش‌ها برای راهنما
var panel_dec: Control
var panel_eq: Control
var eq_line: HBoxContainer
var stats_row: Control
var panel_chart: Control
var panel_news: Control
var simple_eq := false


func _ready() -> void:
	theme = GameState.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	_build_top()
	_build_bottom()
	_build_overlays()


# ---------- نوار بالا ----------
func _build_top() -> void:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "TopBar"
	bar.custom_minimum_size.y = 56
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	bar.add_child(row)
	title_label = ThemeBuilder.label("بانک مرکزی", "Heading", 0, Color.WHITE)
	row.add_child(title_label)
	year_label = ThemeBuilder.label("سال ۰", "Heading", 0, Color("ffe7b8"))
	row.add_child(year_label)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	meters_box = HBoxContainer.new()
	meters_box.add_theme_constant_override("separation", 20)
	row.add_child(meters_box)
	cards_btn = Button.new()
	cards_btn.theme_type_variation = "GhostButton"
	cards_btn.text = "دانشنامه"
	cards_btn.pressed.connect(func(): Sfx.play("click"); open_cards.emit())
	row.add_child(cards_btn)
	var menu := Button.new()
	menu.theme_type_variation = "GhostButton"
	menu.text = "منو"
	menu.pressed.connect(func(): Sfx.play("click"); open_menu.emit())
	row.add_child(menu)


# ---------- پنل‌های پایین ----------
func _build_bottom() -> void:
	var m := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	m.add_theme_constant_override("margin_top", 0)
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	m.offset_top = -296
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	m.add_child(row)

	# تصمیم‌ها
	var dec := _panel(row, 320)
	panel_dec = dec
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	dec.add_child(v)
	v.add_child(ThemeBuilder.label("تصمیم‌های بانک مرکزی", "Heading", 20))
	var mrow := _slider_row(v, "چاپ پول (تغییر M)", -20, 50, 0)
	money_slider = mrow[0]
	money_out = mrow[1]
	reserve_box = VBoxContainer.new()
	v.add_child(reserve_box)
	var rrow := _slider_row(reserve_box, "ذخیره‌ی قانونی بانک‌ها", 5, 50, 10)
	reserve_slider = rrow[0]
	reserve_out = rrow[1]
	forced_note = ThemeBuilder.label("", "", 15, ThemeBuilder.BAD)
	forced_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	forced_note.visible = false
	v.add_child(forced_note)
	goal_text = RichTextLabel.new()
	goal_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	goal_text.text_direction = Control.TEXT_DIRECTION_RTL
	goal_text.bbcode_enabled = true
	goal_text.fit_content = true
	goal_text.scroll_active = false
	goal_text.add_theme_font_size_override("normal_font_size", 14)
	goal_text.add_theme_font_size_override("bold_font_size", 14)
	goal_text.add_theme_color_override("default_color", ThemeBuilder.MUTED)
	v.add_child(goal_text)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	end_btn = Button.new()
	end_btn.theme_type_variation = "PrimaryButton"
	end_btn.text = "پایان سال  ◀"
	end_btn.pressed.connect(func(): end_year.emit())
	v.add_child(end_btn)
	money_slider.value_changed.connect(func(_x): _emit_policy())
	reserve_slider.value_changed.connect(func(_x): _emit_policy())

	# معادله
	var eq := _panel(row, 0)
	panel_eq = eq
	eq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 6)
	eq.add_child(ev)
	ev.add_child(ThemeBuilder.label("معادله‌ی مبادله (فیشر)", "Heading"))
	var line := HBoxContainer.new()
	line.layout_direction = Control.LAYOUT_DIRECTION_LTR
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 2)
	ev.add_child(line)
	eq_line = line
	var parts := [["M", "پول نقد"], "×", ["V", "سرعت گردش نقد"], "+", ["M2", "سپرده‌ها"], "×", ["V2", "سرعت گردش سپرده"], "=", ["P", "سطح قیمت"], "×", ["T", "حجم معاملات"]]
	for p in parts:
		if p is String:
			line.add_child(ThemeBuilder.label(p, "Big", 22, ThemeBuilder.MUTED))
		else:
			line.add_child(_term(p[0], p[1]))
	total_label = ThemeBuilder.label("", "Muted", 14)
	total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(total_label)
	k_label = ThemeBuilder.label("", "Muted", 14)
	k_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ev.add_child(k_label)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	ev.add_child(srow)
	stats_row = srow
	for k in [["infl", "تورم امسال"], ["unemp", "بیکاری"], ["growth", "رشد تولید"], ["bread", "قیمت یک نان"]]:
		srow.add_child(_stat(k[0], k[1]))

	# نمودار
	var cp := _panel(row, 300)
	panel_chart = cp
	var cv := VBoxContainer.new()
	cp.add_child(cv)
	cv.add_child(ThemeBuilder.label("روند (نسبت به سال اول)", "Heading", 18))
	chart = Chart.new()
	chart.custom_minimum_size = Vector2(270, 110)
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart.layout_direction = Control.LAYOUT_DIRECTION_LTR
	cv.add_child(chart)
	var legend := HBoxContainer.new()
	legend.alignment = BoxContainer.ALIGNMENT_CENTER
	legend.add_theme_constant_override("separation", 10)
	cv.add_child(legend)
	for item in [["قیمت", ThemeBuilder.C_PRICE], ["پول", ThemeBuilder.C_MONEY], ["تولید", ThemeBuilder.C_OUTPUT], ["سرعت", ThemeBuilder.C_VEL]]:
		var sw := ColorRect.new()
		sw.color = item[1]
		sw.custom_minimum_size = Vector2(14, 5)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		legend.add_child(sw)
		legend.add_child(ThemeBuilder.label(item[0], "Muted", 13))

	# روزنامه
	var np := _panel(row, 330)
	panel_news = np
	var nv := VBoxContainer.new()
	np.add_child(nv)
	nv.add_child(ThemeBuilder.label("روزنامه‌ی اقتصاد", "Heading"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x = 296
	nv.add_child(scroll)
	news_list = VBoxContainer.new()
	news_list.custom_minimum_size.x = 284
	news_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	news_list.add_theme_constant_override("separation", 8)
	scroll.add_child(news_list)


func _panel(parent: Control, w: float) -> PanelContainer:
	var p := PanelContainer.new()
	if w > 0:
		p.custom_minimum_size.x = w
	parent.add_child(p)
	return p


func _slider_row(parent: Control, text: String, lo: float, hi: float, val: float) -> Array:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := ThemeBuilder.label(text, "", 16)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var out := ThemeBuilder.label("", "Big", 20, ThemeBuilder.ACCENT)
	h.add_child(out)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 1
	s.value = val
	s.custom_minimum_size.y = 24
	s.layout_direction = Control.LAYOUT_DIRECTION_LTR
	parent.add_child(s)
	return [s, out]


func _term(key: String, tip: String) -> Control:
	var p := PanelContainer.new()
	p.theme_type_variation = "CardPanel"
	p.tooltip_text = tip
	p.custom_minimum_size.x = 72
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	p.add_child(v)
	var letter: String = {"M": "M", "V": "V", "M2": "M′", "V2": "V′", "P": "P", "T": "T"}[key]
	var l := ThemeBuilder.label(letter, "Big", 22)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var val := ThemeBuilder.label("", "Muted", 13)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	var nm := ThemeBuilder.label(TERM_NAMES[key], "", 11, ThemeBuilder.ACCENT)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	terms[key] = {"panel": p, "label": val, "name": nm}
	return p


func _stat(key: String, text: String) -> Control:
	var p := PanelContainer.new()
	p.theme_type_variation = "CardPanel"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	p.add_child(v)
	var l := ThemeBuilder.label(text, "Muted", 13)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var val := ThemeBuilder.label("", "Big", 22)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(val)
	stats[key] = val
	return p


# ---------- اعلان‌ها ----------
func _build_overlays() -> void:
	event_banner = PanelContainer.new()
	event_banner.theme_type_variation = "DarkPanel"
	event_banner.custom_minimum_size = Vector2(760, 0)
	event_banner.position = Vector2(420, 74)
	event_banner.visible = false
	add_child(event_banner)
	event_label = RichTextLabel.new()
	event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	event_label.text_direction = Control.TEXT_DIRECTION_RTL
	event_label.bbcode_enabled = true
	event_label.fit_content = true
	event_label.custom_minimum_size.x = 720
	event_label.add_theme_color_override("default_color", Color.WHITE)
	event_banner.add_child(event_label)

	toast_panel = PanelContainer.new()
	toast_panel.theme_type_variation = "DarkPanel"
	toast_panel.custom_minimum_size = Vector2(380, 0)
	toast_panel.position = Vector2(20, 76)
	toast_panel.visible = false
	add_child(toast_panel)
	toast_label = RichTextLabel.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	toast_label.text_direction = Control.TEXT_DIRECTION_RTL
	toast_label.bbcode_enabled = true
	toast_label.fit_content = true
	toast_label.custom_minimum_size.x = 340
	toast_label.add_theme_color_override("default_color", Color.WHITE)
	toast_panel.add_child(toast_label)


func show_event(ev: Dictionary) -> void:
	if ev.is_empty():
		event_banner.visible = false
		return
	event_label.text = "[b][color=#ffd38a]خبر فوری:[/color] %s[/b]%s" % [ev.get("title", ""), (" — " + ev.text) if ev.has("text") else ""]
	event_banner.visible = true
	event_banner.reset_size()
	event_banner.position.x = (get_viewport_rect().size.x - event_banner.size.x) / 2.0
	event_banner.modulate.a = 0.0
	event_banner.position.y = 50
	var tw := create_tween().set_parallel(true)
	tw.tween_property(event_banner, "modulate:a", 1.0, 0.3)
	tw.tween_property(event_banner, "position:y", 74.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func toast(bbcode: String) -> void:
	toast_label.text = bbcode
	toast_panel.visible = true
	toast_panel.reset_size()
	toast_panel.position = Vector2(20, get_viewport_rect().size.y - 270 - toast_panel.size.y - 70)
	toast_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(toast_panel, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.5)
	tw.tween_property(toast_panel, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): toast_panel.visible = false)


func add_news(n: Dictionary) -> void:
	var p := PanelContainer.new()
	p.theme_type_variation = "CardPanel"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var t := ThemeBuilder.label(n.title, "", 18)
	t.add_theme_font_override("font", ThemeBuilder.font_bold)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var b := ThemeBuilder.label(n.body, "Muted", 14)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(b)
	if n.get("lesson", "") != "":
		var l := ThemeBuilder.label(n.lesson, "", 14, ThemeBuilder.ACCENT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	news_list.add_child(p)
	news_list.move_child(p, 0)
	for i in news_list.get_child_count():
		var c: PanelContainer = news_list.get_child(i)
		c.self_modulate = Color("fff3d6") if i == 0 else Color.WHITE
		if i > 0:
			c.modulate.a = 0.55
			var tl: Label = c.get_child(0).get_child(0)
			tl.add_theme_font_size_override("font_size", 15)
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.5)
	if news_list.get_child_count() > 1:
		_headline(n.title)


## تیتر خبر تازه چند ثانیه روی شهر می‌آید و بعد به سمت روزنامه می‌رود
var _cur_headline: Control

func _headline(title: String) -> void:
	if is_instance_valid(_cur_headline):
		_cur_headline.queue_free()
	var box := PanelContainer.new()
	_cur_headline = box
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", ThemeBuilder.box(Color("fbf6ea"), 6, ThemeBuilder.INK, 3, 10, 18))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)
	var k := ThemeBuilder.label("روزنامه‌ی اقتصاد · خبر فوری", "Muted", 14)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(k)
	var sep := HSeparator.new()
	v.add_child(sep)
	var t := ThemeBuilder.label(title, "", 26)
	t.add_theme_font_override("font", ThemeBuilder.font_bold)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 560
	v.add_child(t)
	add_child(box)
	await get_tree().process_frame
	box.reset_size()
	box.pivot_offset = box.size / 2.0
	var vs := get_viewport_rect().size
	box.position = Vector2((vs.x - box.size.x) / 2.0, 110.0)
	box.scale = Vector2(0.6, 0.6)
	box.rotation = -0.06
	box.modulate.a = 0.0
	Sfx.play("click", 0.8)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "scale", Vector2.ONE, 0.45)
	tw.tween_property(box, "rotation", 0.0, 0.45)
	tw.tween_property(box, "modulate:a", 1.0, 0.25)
	await get_tree().create_timer(3.0).timeout
	if not is_instance_valid(box) or box.is_queued_for_deletion():
		return
	var target := panel_news.get_global_rect().get_center() - box.size / 2.0
	var tw2 := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw2.tween_property(box, "position", target, 0.6)
	tw2.tween_property(box, "scale", Vector2(0.3, 0.3), 0.6)
	tw2.tween_property(box, "modulate:a", 0.0, 0.6)
	await tw2.finished
	if not is_instance_valid(box):
		return
	box.queue_free()
	flash(panel_news)


func clear_news() -> void:
	for c in news_list.get_children():
		c.queue_free()


# ---------- کنترل‌ها ----------
func _emit_policy() -> void:
	if money_slider.value < _forced_min:
		money_slider.value = _forced_min
	var g := money_slider.value
	money_out.text = ("+" if g > 0 else ("−" if g < 0 else "")) + Fa.num(absf(g)) + "٪"
	reserve_out.text = Fa.num(reserve_slider.value) + "٪"
	policy_changed.emit(g / 100.0, reserve_slider.value / 100.0)


func set_controls(money_pct: float, reserve_pct: float, reserve_visible: bool) -> void:
	money_slider.set_value_no_signal(money_pct)
	reserve_slider.set_value_no_signal(reserve_pct)
	reserve_box.visible = reserve_visible
	_emit_policy()


func set_forced(min_pct: float, text: String) -> void:
	_forced_min = min_pct
	money_slider.min_value = minf(-20.0, min_pct)
	forced_note.visible = text != ""
	forced_note.text = text
	if money_slider.value < min_pct:
		money_slider.value = min_pct
	_emit_policy()


# ---------- نمایش وضعیت ----------
func show_state(s: Dictionary, prev: Dictionary = {}) -> void:
	year_label.text = "سال " + Fa.num(s.year)
	if simple_eq:
		# بدون معرفی سپرده‌ها: M = کل پول، V = میانگین دفعات خرج؛ تساوی برقرار می‌ماند
		var tm: float = s.M + s.M2
		_set_term("M", tm, func(v): return Fa.big(v), prev, (prev.M + prev.M2) if not prev.is_empty() else 0.0)
		_set_term("V", (s.P * s.T) / tm, func(v): return Fa.num(v, 2), prev, (prev.P * prev.T) / (prev.M + prev.M2) if not prev.is_empty() else 0.0)
	else:
		_set_term("M", s.M, func(v): return Fa.big(v), prev)
		_set_term("V", s.V, func(v): return Fa.num(v, 2), prev)
	_set_term("M2", s.M2, func(v): return Fa.big(v), prev)
	_set_term("V2", s.V2, func(v): return Fa.num(v, 2), prev)
	_set_term("P", s.P, func(v): return Fa.num(v, 1 if v < 1000 else 0), prev)
	_set_term("T", s.T, func(v): return Fa.num(v, 1), prev)
	total_label.text = "کل مخارج سال: %s = %s × %s" % [Fa.big(s.S), Fa.num(s.P, 1), Fa.num(s.T, 1)]
	k_label.text = "کمبریج: k = 1/V = " + Fa.num(1.0 / s.V, 3)
	_tick("infl", s.inflation, func(v): return Fa.pct(v), _sev(s.inflation > 0.05, s.inflation < -0.005))
	_tick("unemp", s.unemployment, func(v): return Fa.pct(v, 1, false), _sev(s.unemployment > 0.05, false))
	_tick("growth", s.dT if s.year > 0 else 0.0, func(v): return Fa.pct(v), _sev(s.dT < 0, false))
	_tick("bread", Fa.bread_price(s.P), func(v): return Fa.big(v) + " ت", ThemeBuilder.C_PRICE if s.inflation > 0.05 else ThemeBuilder.INK)
	chart.set_history(s.history)


func _sev(bad: bool, blue: bool) -> Color:
	if bad:
		return ThemeBuilder.BAD
	if blue:
		return ThemeBuilder.BLUE
	return ThemeBuilder.GOOD


## عدد شمارش‌کنان تغییر می‌کند
func _tick(key: String, value: float, fmt: Callable, color: Color) -> void:
	var lbl: Label = stats[key]
	var from: float = _values.get(key, value)
	_values[key] = value
	lbl.add_theme_color_override("font_color", color)
	var tw := create_tween()
	tw.tween_method(func(v): lbl.text = fmt.call(v), from, value, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_term(key: String, value: float, fmt: Callable, prev: Dictionary, prev_value := 0.0) -> void:
	var tm: Dictionary = terms[key]
	var from: float = _values.get("eq_" + key, value)
	_values["eq_" + key] = value
	var lbl: Label = tm.label
	create_tween().tween_method(func(v): lbl.text = fmt.call(v), from, value, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if prev.is_empty():
		return
	var pv: float = prev_value if prev_value != 0.0 else float(prev[key])
	var ch: float = value / pv - 1.0
	if absf(ch) > 0.005:
		var p: PanelContainer = tm.panel
		p.self_modulate = Color("ffd9b0") if ch > 0 else Color("cfe9fb")
		var tw := create_tween()
		tw.tween_property(p, "scale", Vector2(1.12, 1.12), 0.12)
		tw.tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
		tw.tween_interval(1.0)
		tw.tween_property(p, "self_modulate", Color.WHITE, 0.6)
		p.pivot_offset = p.size / 2.0


# ---------- نوارهای رضایت ----------
func add_meter(key: String, who: String, title: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	meters_box.add_child(h)
	var icon := TextureRect.new()
	icon.texture = Portraits.tex(who, "neutral")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(40, 44)
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var l := ThemeBuilder.label(title, "", 14, Color(1, 1, 1, 0.85))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	var val := ThemeBuilder.label("", "", 14, Color.WHITE)
	val.add_theme_font_override("font", ThemeBuilder.font_bold)
	top.add_child(val)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(150, 12)
	bar.max_value = 100
	bar.show_percentage = false
	bar.layout_direction = Control.LAYOUT_DIRECTION_RTL
	v.add_child(bar)
	meters[key] = {"bar": bar, "val": val, "icon": icon, "who": who, "value": -1.0}


func set_meter(key: String, value: float) -> void:
	if not meters.has(key):
		return
	var m: Dictionary = meters[key]
	var from: float = m.value if m.value >= 0 else value
	m.value = value
	var bar: ProgressBar = m.bar
	var fill := ThemeBuilder.box(ThemeBuilder.GOOD if value >= 60 else (Color("e0a526") if value >= 30 else ThemeBuilder.BAD), 8, Color.TRANSPARENT, 0, 0, 0)
	bar.add_theme_stylebox_override("fill", fill)
	var lbl: Label = m.val
	var tw := create_tween()
	tw.tween_method(func(x): bar.value = x; lbl.text = Fa.num(x), from, value, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var icon: TextureRect = m.icon
	icon.texture = Portraits.tex(m.who, "happy" if value >= 70 else ("neutral" if value >= 45 else ("worried" if value >= 25 else "angry")))
	var d := value - from
	if absf(d) >= 1.0:
		var pop := ThemeBuilder.label(("+" if d > 0 else "−") + Fa.num(absf(d)), "", 18, Color("b7f5c4") if d > 0 else Color("ffb3a8"))
		pop.add_theme_font_override("font", ThemeBuilder.font_black)
		add_child(pop)
		pop.global_position = bar.global_position + Vector2(bar.size.x / 2.0 - 10, 14)
		var pt := create_tween()
		pt.tween_property(pop, "position:y", pop.position.y + 26, 1.2).set_ease(Tween.EASE_OUT)
		pt.parallel().tween_property(pop, "modulate:a", 0.0, 1.2).set_delay(0.5)
		pt.tween_callback(pop.queue_free)


## فرمول ساده (M × V = P × T) برای فصل‌هایی که سپرده‌ها هنوز معرفی نشده‌اند
func set_simple_equation(on: bool) -> void:
	simple_eq = on
	for i in [3, 4, 5, 6]:
		eq_line.get_child(i).visible = not on
	k_label.visible = not on
	terms.M.name.text = "پول" if on else TERM_NAMES.M


## برجسته کردن کوتاه یک بخش (مثلاً خبر تازه‌ی روزنامه)
func flash(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	var tw := create_tween()
	tw.tween_property(c, "scale", Vector2(1.04, 1.04), 0.15)
	tw.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)


func set_goal(bbcode: String) -> void:
	goal_text.text = bbcode
	goal_text.visible = bbcode != ""


func set_busy(b: bool) -> void:
	end_btn.disabled = b
