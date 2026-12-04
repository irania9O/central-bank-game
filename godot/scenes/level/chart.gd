## نمودار روند: قیمت، کل پول، تولید و سرعت گردش (نسبت به سال اول) — سال ۰ در راست
extends Control

const SERIES := [
	["P", ThemeBuilder.C_PRICE],
	["money", ThemeBuilder.C_MONEY],
	["T", ThemeBuilder.C_OUTPUT],
	["V", ThemeBuilder.C_VEL],
]

var history: Array = []
var _anim := 1.0


func set_history(h: Array) -> void:
	history = h
	_anim = 0.0
	queue_redraw()


func _process(dt: float) -> void:
	if _anim < 1.0:
		_anim = minf(1.0, _anim + dt * 2.0)
		queue_redraw()


func _value(snap: Dictionary, key: String, first: Dictionary) -> float:
	if key == "money":
		return (snap.M + snap.M2) / (first.M + first.M2)
	return snap[key] / first[key]


func _draw() -> void:
	var W := size.x
	var Hh := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
	if history.is_empty():
		return
	var first: Dictionary = history[0]
	var lo := 0.8
	var hi := 1.3
	for snap in history:
		for s in SERIES:
			var v := _value(snap, s[0], first)
			lo = minf(lo, v)
			hi = maxf(hi, v)
	var use_log := hi / lo > 5.0
	if not use_log:
		lo = maxf(0.0, lo - 0.05)
		hi += 0.05
	var tf := func(v: float) -> float: return log(v) if use_log else v
	var pad_l := 40.0
	var pad_r := 10.0
	var pad_t := 10.0
	var pad_b := 20.0
	var n := maxi(10, history.size() - 1)
	var X := func(i: float) -> float: return W - pad_r - (i / n) * (W - pad_l - pad_r)
	var Y := func(v: float) -> float: return pad_t + (1.0 - (tf.call(v) - tf.call(lo)) / (tf.call(hi) - tf.call(lo))) * (Hh - pad_t - pad_b)
	var font := ThemeBuilder.font_regular

	# خطوط راهنما
	for tk in _ticks(lo, hi, use_log):
		var y: float = Y.call(tk)
		draw_line(Vector2(pad_l, y), Vector2(W - pad_r, y), Color("eee5d3"), 1.0)
		draw_string(font, Vector2(2, y + 5), "×" + Fa.num(tk, 1 if tk < 10 else 0), HORIZONTAL_ALIGNMENT_LEFT, pad_l - 4, 11, ThemeBuilder.MUTED)
	var step := 5 if n > 20 else 2
	for i in range(0, n + 1, step):
		draw_string(font, Vector2(X.call(i) - 10, Hh - 4), Fa.num(i), HORIZONTAL_ALIGNMENT_CENTER, 20, 11, ThemeBuilder.MUTED)
	var y1: float = Y.call(1.0)
	var x := pad_l
	while x < W - pad_r:
		draw_line(Vector2(x, y1), Vector2(minf(x + 5, W - pad_r), y1), Color("cbbfa6"), 1.0)
		x += 9.0
	if use_log:
		draw_string(font, Vector2(pad_l + 4, pad_t + 10), "مقیاس لگاریتمی", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ThemeBuilder.MUTED)

	# سری‌ها (آخرین بخش با انیمیشن رسم می‌شود)
	for s in SERIES:
		var pts := PackedVector2Array()
		for i in history.size():
			pts.append(Vector2(X.call(i), Y.call(_value(history[i], s[0], first))))
		if pts.size() >= 2 and _anim < 1.0:
			pts[pts.size() - 1] = pts[pts.size() - 2].lerp(pts[pts.size() - 1], _anim)
		if pts.size() >= 2:
			draw_polyline(pts, s[1], 3.0, true)
		draw_circle(pts[pts.size() - 1], 4.5, s[1])


func _ticks(lo: float, hi: float, use_log: bool) -> Array:
	var out := []
	if use_log:
		for e in range(floori(log(lo) / log(10.0)), ceili(log(hi) / log(10.0)) + 1):
			for m in [1.0, 3.0]:
				var tk: float = m * pow(10.0, e)
				if tk >= lo and tk <= hi:
					out.append(tk)
		return out
	var span := hi - lo
	var mag := pow(10.0, floor(log(span / 4.0) / log(10.0)))
	var stepv := mag
	for m in [1.0, 2.0, 2.5, 5.0, 10.0]:
		if span / (m * mag) <= 5.0:
			stepv = m * mag
			break
	var tk := ceilf(lo / stepv) * stepv
	while tk <= hi + 1e-9:
		out.append(tk)
		tk += stepv
	return out
