## قالب‌بندی اعداد فارسی
class_name Fa
extends RefCounted

const DIGITS := ["۰", "۱", "۲", "۳", "۴", "۵", "۶", "۷", "۸", "۹"]


static func digits(s: String) -> String:
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		if c >= 48 and c <= 57:
			out += DIGITS[c - 48]
		else:
			out += ch
	return out


## عدد با جداکننده‌ی هزارگان «٬» و ممیز «٫»
static func num(x: float, d: int = 0) -> String:
	var neg := x < 0.0
	var s := ("%." + str(d) + "f") % absf(x)
	var parts := s.split(".")
	var ip: String = parts[0]
	var grouped := ""
	var cnt := 0
	for i in range(ip.length() - 1, -1, -1):
		grouped = ip[i] + grouped
		cnt += 1
		if cnt % 3 == 0 and i > 0:
			grouped = "٬" + grouped
	var out := grouped
	if parts.size() > 1:
		out += "٫" + parts[1]
	if neg and s.to_float() != 0.0:
		out = "−" + out
	return digits(out)


## درصد: 0.123 → «+۱۲٫۳٪»
static func pct(x: float, d: int = 1, with_sign: bool = true) -> String:
	var v := x * 100.0
	var s := num(absf(v), d) + "٪"
	if not with_sign or absf(v) < 0.05:
		return s
	return ("+" if v > 0 else "−") + s


## عدد بزرگ خوانا: ۱۲ هزار، ۳٫۴ میلیون، ...
static func big(n: float) -> String:
	if n >= 1e12:
		return num(n / 1e12, 1) + " هزار میلیارد"
	if n >= 1e9:
		return num(n / 1e9, 1) + " میلیارد"
	if n >= 1e6:
		return num(n / 1e6, 1) + " میلیون"
	if n >= 1e4:
		return num(n / 1e3, 0) + " هزار"
	return num(n, 0)


static func bread_price(P: float) -> float:
	return P * 50.0
