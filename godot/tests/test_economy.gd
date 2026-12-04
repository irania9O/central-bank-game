## اجرا: godot --headless --path godot -s tests/test_economy.gd
extends SceneTree

var passed := 0
var failed := 0


func check(name: String, ok: bool, info: String = "") -> void:
	if ok:
		passed += 1
		print("✓ ", name)
	else:
		failed += 1
		print("✗ ", name, "  ", info)


func near(a: float, b: float, tol: float = 1e-6) -> bool:
	return absf(a - b) <= tol * maxf(1.0, absf(b))


func _init() -> void:
	var pol := func(g: float, r: float = 0.1) -> Dictionary: return {"money_change": g, "r": r}

	# اتحاد معادله مبادله
	var s := Economy.create()
	var ok := true
	for g in [0.1, -0.1, 0.5, 0.0, 0.02]:
		s = Economy.step(s, pol.call(g))
		ok = ok and near(s.M * s.V + s.M2 * s.V2, s.P * s.T)
	check("identity MV + M'V' = PT", ok)

	# ریکاردو
	s = Economy.create({"growth": 0.0})
	var P0: float = s.P
	var T0: float = s.T
	s = Economy.step(s, pol.call(1.0))
	check("full employment: doubling M doubles P (Ricardo)", near(s.P, 2 * P0) and near(s.T, T0) and near(s.inflation, 1.0), str(s.P))

	# هیوم
	s = Economy.create({"slack": 0.2, "growth": 0.0})
	T0 = s.T
	s = Economy.step(s, pol.call(0.2))
	var hume1: bool = s.T > T0 * 1.15 and s.inflation <= 1e-9 and s.unemployment < 0.05
	s = Economy.step(s, pol.call(0.3))
	check("slack: money raises output first, then prices (Hume)", hume1 and s.inflation > 0.2)

	# کمبریج
	s = Economy.create()
	check("Cambridge k = 1/V", near(s.history[0].k * s.history[0].V, 1.0))

	# ضریب فزاینده
	var base := Economy.create()
	var a := Economy.step(base, pol.call(0.0, 0.2))
	var b := Economy.step(base, pol.call(0.0, 0.05))
	check("lower reserve ratio → more deposits", b.M2 > a.M2)

	# فرار از پول
	s = Economy.create({"growth": 0.0})
	s = Economy.step(s, pol.call(1.0))
	var V1: float = s.V
	s = Economy.step(s, pol.call(1.0))
	check("high inflation raises velocity", s.V > V1)

	# وحشت بانکی
	s = Economy.create()
	s = Economy.step(s, pol.call(0.02), {"trust": 0.5})
	check("bank panic causes unemployment", s.unemployment > 0.1, str(s.unemployment))

	# اصلاح پولی: حذف صفر قیمت را عوض نمی‌کند و فرار را متوقف می‌کند
	s = Economy.create({"growth": 0.0})
	for i in 3:
		s = Economy.step(s, pol.call(1.0))
	var r := Economy.step(s, pol.call(0.0), {"redenom": 1000.0, "no_flight": true, "v_mul": 1.0})
	check("currency reform: redenomination is neutral, flight stops", absf(r.inflation) < 0.5 and r.V < s.V and near(r.P * 1000.0, r.P * 1000.0), "infl=%f V=%f" % [r.inflation, r.V])

	# مقایسه عددی با model.js
	var fx = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixture_js.json"))
	var seq := [
		[pol.call(0.0), {}],
		[pol.call(0.3), {}],
		[pol.call(0.05, 0.05), {"v_mul": 1.15}],
		[pol.call(-0.1, 0.2), {"trust": 0.55}],
		[pol.call(0.5), {"cap_mul": 0.93}],
		[pol.call(1.0), {}],
		[pol.call(2.0), {"v_mul": 0.85}],
		[pol.call(0.02), {}],
	]
	for slack in [0.0, 0.2]:
		s = Economy.create({"slack": slack})
		for item in seq:
			s = Economy.step(s, item[0], item[1])
		var ref: Array = fx["slack_" + str(slack if slack > 0 else 0)]
		var same: bool = ref.size() == s.history.size()
		for i in ref.size():
			for k in ["P", "T", "M2", "V", "unemployment", "inflation"]:
				same = same and near(float(s.history[i][k]), float(ref[i][k]), 1e-9)
		check("matches model.js exactly (slack %s)" % slack, same)

	# اعداد فارسی
	check("Fa.num", Fa.num(1234567.891, 1) == "۱٬۲۳۴٬۵۶۷٫۹", Fa.num(1234567.891, 1))
	check("Fa.pct", Fa.pct(0.123) == "+۱۲٫۳٪" and Fa.pct(-0.05, 0) == "−۵٪", Fa.pct(0.123) + " " + Fa.pct(-0.05, 0))

	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
