## متن روزنامه و باز شدن کارت‌ها (پورت makeNews و checkUnlocks نسخه‌ی وب)
class_name Narrator
extends RefCounted


static func make_news(prev: Dictionary, s: Dictionary, g: float, shock: Dictionary) -> Dictionary:
	var total := "حجم کل پول %s، تولید %s و قیمت‌ها %s تغییر کرد. نان: %s تومان." % [Fa.pct(s.dM), Fa.pct(s.dT), Fa.pct(s.inflation), Fa.big(Fa.bread_price(s.P))]
	var action := ""
	if g > 0.0:
		action = "بانک مرکزی %s٪ پول چاپ کرد" % Fa.num(g * 100)
	elif g < 0.0:
		action = "بانک مرکزی %s٪ پول را جمع کرد" % Fa.num(-g * 100)
	else:
		action = "بانک مرکزی حجم پول نقد را ثابت نگه داشت"
	var title := ""
	var lesson := ""
	if s.inflation > 0.5:
		title = "ابرتورم! قیمت‌ها %s بالا رفت" % Fa.pct(s.inflation, 0)
		if s.V > prev.V * 1.02:
			lesson = "مردم از پول فرار می‌کنند: چون فردا همه‌چیز گران‌تر است، پول را سریع خرج می‌کنند؛ پس V هم بالا رفت (%s ← %s) و قیمت‌ها حتی سریع‌تر از پول بالا رفتند." % [Fa.num(prev.V, 1), Fa.num(s.V, 1)]
		else:
			lesson = "تولید ثابت است و پول چند برابر شده؛ طبق MV = PT قیمت باید به همان نسبت بالا برود."
	elif prev.unemployment > 0.02 and s.unemployment < prev.unemployment - 0.02:
		title = "کارخانه‌ها دوباره استخدام می‌کنند"
		lesson = "اثر هیوم و لاک: چون ظرفیت خالی و کارگر بیکار وجود داشت، پول اضافه اول به خرید و تولید بیشتر (T) تبدیل شد، نه قیمت بالاتر."
	elif s.inflation > 0.05 and prev.unemployment < 0.02:
		title = "تورم %s؛ تولید تغییری نکرد" % Fa.pct(s.inflation, 0, false)
		lesson = "خنثایی پول (ریکاردو): کارخانه‌ها با تمام ظرفیت کار می‌کردند، پس T نمی‌توانست بالا برود و پول اضافه فقط P را بالا برد."
	elif s.unemployment > 0.05 and s.unemployment > prev.unemployment + 0.01:
		title = "رکود: بیکاری به %s رسید" % Fa.pct(s.unemployment, 0, false)
		lesson = "مخارج پولی (MV + M′V′) کمتر از ارزش تولید در قیمت‌های فعلی است. قیمت‌ها کند پایین می‌آیند، پس کارخانه‌ها تولید را کم کردند."
	elif s.unemployment > 0.03:
		title = "هنوز %s کارگران بیکارند" % Fa.pct(s.unemployment, 0, false)
		lesson = "قیمت‌ها آرام پایین می‌آیند و اقتصاد کم‌کم خودش درست می‌شود (کلاسیک‌ها)، اما پول بیشتر می‌تواند سریع‌تر کمک کند."
	elif s.inflation < -0.005:
		title = "قیمت‌ها %s ارزان شد" % Fa.pct(-s.inflation, 1, false)
		lesson = "کارخانه‌ها هر سال کمی بیشتر تولید می‌کنند (T↑). اگر پول ثابت بماند، طبق MV = PT قیمت باید پایین بیاید."
	elif s.inflation > 0.05:
		title = "تورم %s" % Fa.pct(s.inflation, 0, false)
		lesson = "رشد پول از رشد تولید بیشتر بوده؛ تفاوت آن‌ها به تورم تبدیل می‌شود."
	else:
		title = "سال آرام: تورم %s" % Fa.pct(s.inflation, 1, false)
		lesson = "رشد پول تقریباً هم‌اندازه‌ی رشد تولید بود؛ پس قیمت‌ها تقریباً ثابت ماندند."
	var body := action + ". " + total
	if not shock.is_empty():
		body = shock.title + ". " + body
	return {"title": "سال %s — %s" % [Fa.num(s.year), title], "body": body, "lesson": lesson}


static func unlocks(prev: Dictionary, s: Dictionary, prev_r: float, g: float, shock: Dictionary) -> Array:
	var out := []
	if g >= 0.15:
		out.append("cantillon")
	if prev.unemployment > 0.03 and s.unemployment < prev.unemployment - 0.03 and g > 0.0:
		out.append_array(["locke", "hume"])
	if prev.unemployment < 0.01 and g >= 0.1 and s.inflation > 0.05:
		out.append("ricardo")
	var dv: float = s.V / prev.V - 1.0
	if absf(dv) > 0.03:
		out.append("mill")
	if dv > 0.03:
		out.append("petty")
	if dv < -0.03:
		out.append("cambridge")
	if absf(s.r - prev_r) > 0.001:
		out.append("fisher")
	if shock.has("unlock"):
		out.append_array(shock.unlock)
	return out
