## مدل اقتصادی — پورت دقیق model.js نسخه‌ی وب
## معادله فیشر:   M·V + M'·V' = P·T
## معادله کمبریج: M = k·P·T   →   k = 1/V
class_name Economy
extends RefCounted

const DEFAULTS := {
	"M": 1000.0,      # پول نقد
	"r": 0.10,        # نسبت ذخیره قانونی
	"V": 4.0,         # سرعت گردش پول نقد
	"V2": 2.0,        # سرعت گردش سپرده‌ها (V')
	"P": 100.0,       # شاخص قیمت
	"growth": 0.02,   # رشد سالانه ظرفیت تولید
	"leak": 0.15,     # بخشی از وام‌ها که نقد بیرون می‌ماند
	"lambda": 0.4,    # سرعت پایین آمدن قیمت‌ها (چسبندگی)
	"slack": 0.0,     # سهم ظرفیت بیکار در شروع
}


static func multiplier(r: float, leak: float) -> float:
	return (1.0 - r) / (r + leak)


static func _snapshot(s: Dictionary) -> Dictionary:
	return {
		"year": s.year, "M": s.M, "M2": s.M2, "r": s.r, "V": s.V, "V2": s.V2,
		"S": s.S, "P": s.P, "T": s.T, "Tcap": s.Tcap, "k": 1.0 / s.V,
		"inflation": s.inflation, "unemployment": s.unemployment,
		"dM": s.get("dM", 0.0), "dT": s.get("dT", 0.0), "regime": s.regime,
		"shock": s.get("shock", ""),
	}


static func create(opts: Dictionary = {}) -> Dictionary:
	var o := DEFAULTS.duplicate()
	o.merge(opts, true)
	var M2: float = o.M * multiplier(o.r, o.leak)
	var S: float = o.M * o.V + M2 * o.V2
	var T: float = S / o.P
	var Tcap: float = T / (1.0 - o.slack)
	var s := {
		"year": 0, "M": o.M, "r": o.r, "M2": M2, "V": o.V, "V2": o.V2,
		"Vbase": o.V, "V2base": o.V2, "trust": 1.0, "P": o.P, "T": T, "Tcap": Tcap, "S": S,
		"growth": o.growth, "leak": o.leak, "lambda": o.lambda,
		"inflation": 0.0, "unemployment": 1.0 - T / Tcap,
		"regime": "slack" if o.slack > 0 else "full", "dM": 0.0, "dT": 0.0, "shock": "",
	}
	s.history = [_snapshot(s)]
	return s


## یک سال جلو می‌رود.
## policy: { money_change: 0.1 یعنی +۱۰٪ پول نقد, r: نسبت ذخیره قانونی }
## shock:  { v_mul, trust, cap_mul, id, no_flight (اصلاح پولی: پایان فرار از پول), redenom (حذف صفر) }
static func step(prev: Dictionary, policy: Dictionary, shock: Dictionary = {}) -> Dictionary:
	var s := prev.duplicate()
	s.year = prev.year + 1
	s.shock = shock.get("id", "")

	# اصلاح پولی: حذف صفرها از پول و قیمت (فقط واحد عوض می‌شود)
	var prev_P: float = prev.P
	var prev_M: float = prev.M
	var prev_M2: float = prev.M2
	var redenom: float = shock.get("redenom", 1.0)
	if redenom != 1.0:
		prev_P /= redenom
		prev_M /= redenom
		prev_M2 /= redenom

	# ۱) بانک مرکزی
	s.M = maxf(1.0, prev_M * (1.0 + policy.money_change))
	s.r = clampf(policy.r, 0.02, 0.9)

	# ۲) بانک‌های تجاری: سپرده‌ها با ضریب فزاینده و اعتماد
	if shock.has("trust"):
		s.trust = shock.trust
	else:
		s.trust = prev.trust + (1.0 - prev.trust) * 0.5
	s.M2 = s.M * multiplier(s.r, s.leak) * s.trust

	# ۳) سرعت گردش + فرار از پول در تورم بالا
	s.Vbase = prev.Vbase * shock.get("v_mul", 1.0)
	s.V2base = prev.V2base * shock.get("v_mul", 1.0)
	var flight := 1.0
	if not shock.get("no_flight", false):
		flight = 1.0 + minf(1.5, maxf(0.0, prev.inflation - 0.10) * 0.8)
	s.V = s.Vbase * flight
	s.V2 = s.V2base * flight

	# ۴) ظرفیت تولید
	s.Tcap = prev.Tcap * (1.0 + s.growth) * shock.get("cap_mul", 1.0)

	# ۵) کل مخارج
	s.S = s.M * s.V + s.M2 * s.V2

	# ۶) قیمت: بالا رفتن آزاد، پایین آمدن کند
	var P_target: float = s.S / s.Tcap
	if P_target >= prev_P:
		s.P = P_target
		s.regime = "full"
	else:
		s.P = prev_P - s.lambda * (prev_P - P_target)
		s.regime = "slack"

	# ۷) تولید از اتحاد PT = MV + M'V'
	s.T = s.S / s.P
	s.unemployment = clampf(1.0 - s.T / s.Tcap, 0.0, 1.0)
	s.inflation = s.P / prev_P - 1.0
	s.dM = (s.M + s.M2) / (prev_M + prev_M2) - 1.0
	s.dT = s.T / prev.T - 1.0

	var h: Array = prev.history.duplicate()
	h.append(_snapshot(s))
	s.history = h
	return s
