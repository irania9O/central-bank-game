## یک مرحله‌ی بازی: مقدمه، حلقه‌ی سال، گفت‌وگوها و انتخاب‌ها، نوارهای رضایت، هدف و ستاره‌ها
extends Node2D

const City := preload("res://scenes/level/city3d.gd")
const Hud := preload("res://scenes/level/hud.gd")
const Dialogue := preload("res://scenes/common/dialogue.gd")
const Coach := preload("res://scenes/common/coach.gd")

signal _tut_ok
const Modal := preload("res://scenes/common/modal.gd")

const SANDBOX := {
	"id": "sandbox", "num": 0, "title": "آزمایشگاه آزاد", "place": "شهر تو", "start_year": 1900,
	"init": {}, "years": 0, "reserve": true, "minister": true,
	"events": ["cards", "hoard", "panic", "boom", "drought", "vUp", "vDown", "railway"], "event_chance": 0.3,
	"random_choices": ["budget_gap", "election"], "choice_chance": 0.15,
	"goal": {}, "goal_text": "هر آزمایشی دوست داری بکن و کارت‌های دانشنامه را جمع کن.",
	"script": {},
}

var cfg: Dictionary
var econ: Dictionary
var policy := {"money_change": 0.0, "r": 0.10}
var pending := {}          # رویداد سال پیش رو
var forced := -100.0       # حداقل چاپ پول امسال (از انتخاب‌ها)
var flags := {}
var people := 70.0
var gov := 70.0
var stats := {"max_infl": 0.0, "max_unemp": 0.0, "good_years": 0, "win_year": -1, "reform_year": -1, "phase": 0, "streak": 0}
var tips_done := {}
var busy := true
var over := false

var city: Node2D
var hud: Control
var dialogue: Control
var coach: Control
var tut_after_year := false
var modal: Control

## autoplay: گزینه‌ی برنده برای هر انتخاب هر فصل. چاپ پول را خودِ autoplay هر سال
## با پیش‌بینی Economy.step انتخاب می‌کند؛ --money و --pick این‌ها را برای همه‌ی فصل‌ها ثابت می‌کنند.
const AUTOPLAY_PLAN := {
	"ricardo": {"picks": {"war_loan": 1, "budget_gap": 1, "election": 1}},
	"fisher": {"picks": {"bank_rescue": 0, "budget_gap": 1}},
	"cambridge": {"picks": {"hyper_demand": 2, "reform": 0}},
}
const AUTOPLAY_STALL_SEC := 30.0
var _ap_watchdog: Timer


func _ready() -> void:
	var ch = GameState.params.get("chapter", null)
	if ch is int and ch >= 1 and ch <= Chapters.LIST.size():
		cfg = Chapters.LIST[ch - 1]
	elif ch is String and Chapters.by_id(ch) != {}:
		cfg = Chapters.by_id(ch)
	else:
		cfg = SANDBOX
	econ = Economy.create(cfg.init)
	policy.r = econ.r

	city = City.new()
	city.position = Vector2(0, 56)
	add_child(city)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	ui.add_child(hud)
	var top := CanvasLayer.new()
	top.layer = 10
	add_child(top)
	dialogue = Dialogue.new()
	top.add_child(dialogue)
	coach = Coach.new()
	top.add_child(coach)
	modal = Modal.new()
	top.add_child(modal)

	hud.title_label.text = (("فصل %s: " % Fa.num(cfg.num)) if cfg.num > 0 else "") + cfg.title
	hud.end_year.connect(next_year)
	hud.policy_changed.connect(func(g, r): policy.money_change = g; policy.r = r)
	hud.open_menu.connect(pause_menu)
	hud.open_cards.connect(show_cards)
	hud.set_controls(0, econ.r * 100.0, cfg.get("reserve", false))
	hud.add_meter("people", "citizen", "رضایت مردم")
	if cfg.get("minister", false):
		hud.add_meter("gov", "minister", "رضایت دولت")
	hud.set_meter("people", people)
	hud.set_meter("gov", gov)
	if GameState.debug.has("ask"):  # دیباگ: نمایش مستقیم یک انتخاب
		_do_choice.call_deferred(GameState.debug.ask)
	hud.set_goal("[b]هدف:[/b] " + cfg.get("goal_text", ""))
	hud.set_simple_equation(cfg.num >= 1 and cfg.num <= 4)
	GameState.card_unlocked.connect(_on_card)

	city.update_state(econ, true)
	hud.show_state(econ)
	_update_year_label()
	hud.add_news({"title": "%s، %s" % [cfg.place, Fa.digits(str(cfg.start_year))], "body": "قیمت هر نان %s تومان است. %s" % [Fa.big(Fa.bread_price(econ.P)), "بیکاری: " + Fa.pct(econ.unemployment, 0, false)], "lesson": cfg.get("lesson", "")})
	hud.set_busy(true)
	if GameState.debug.has("autoplay"):
		_ap_setup()
	_start.call_deferred()


func _start() -> void:
	await get_tree().create_timer(0.5).timeout
	if cfg.num > 0:
		await _title_card()
	GameState.unlock_card("say")
	var tut: bool = cfg.id == "petty" and not _tut_seen("intro")
	if tut:
		await _tutorial_intro()
		if coach.skipped:
			_tut_mark("intro")
	else:
		await _run_script(0)
		if cfg.get("reserve", false) and cfg.num > 0 and not _tut_seen("deposits"):
			await _tutorial_deposits()
	if GameState.debug.has("auto"):
		await _debug_auto()
		return
	await _year_start()
	if tut and not coach.skipped:
		await coach.step(_r(hud.end_btn), "عالی! حالا [b]«پایان سال»[/b] را بزن تا یک سال بگذرد و ببینی تصمیمت چه اثری روی شهر دارد.", 7, 10, hud.end_year)
		tut_after_year = not coach.skipped
		await coach.finish()
		if coach.skipped:
			_tut_mark("intro")


# ---------- راهنمای قدم‌به‌قدم ----------
func _tut_seen(key: String) -> bool:
	return GameState.progress.get("tutorial", {}).get(key, false)


func _tut_mark(key: String) -> void:
	var t: Dictionary = GameState.progress.get("tutorial", {})
	t[key] = true
	GameState.progress.tutorial = t
	GameState.save_progress()


func _r(c: Control) -> Rect2:
	return c.get_global_rect()


func _tutorial_intro() -> void:
	var city_r := Rect2(0, 80, 1600, 505)
	var N := 10
	await coach.step(city_r, "خوش آمدی! من [b]دکتر صدری[/b] هستم، مشاور اقتصادی تو. از امروز [b]رئیس بانک مرکزی[/b] این شهری. بیا با هم یک دور بزنیم.", 1, N, Signal(), "happy")
	await coach.step(city_r, "این شهر توست. کارخانه کالا می‌سازد، کارگرها دستمزد می‌گیرند و از نانوایی خرید می‌کنند. [b]سکه‌های روی خیابان[/b] همین چرخه‌ی پول‌اند.", 2, N)
	await coach.step(city_r, "اما سکه کم است! تاجرها پول کافی ندارند، پس کارخانه کمتر تولید کرده و [b]۱۲٪ کارگرها بیکارند[/b]؛ آن‌ها را روی نیمکت جلوی خانه‌ها می‌بینی.", 3, N, Signal(), "worried")
	await coach.step(_r(hud.eq_line), "این مهم‌ترین ابزار توست: [b]معادله‌ی مبادله[/b].\n• سمت چپ: پولِ در گردش ([b]M[/b]) ضرب در تعداد دفعاتی که هر سکه در سال خرج می‌شود ([b]V[/b])؛ یعنی کل خرج مردم.\n• سمت راست: قیمت‌ها ([b]P[/b]) ضرب در مقدار تولید ([b]T[/b])؛ یعنی ارزش هر چیزی که فروخته شد.\nاین دو طرف همیشه با هم برابرند!", 4, N)
	await coach.step(_r(hud.stats_row), "اینجا نتیجه‌ی تصمیم‌هایت را می‌بینی: [b]تورم[/b] (چقدر گران شد)، [b]بیکاری[/b]، [b]رشد تولید[/b] و قیمت یک نان. رنگ سبز یعنی خوب، قرمز یعنی بد.", 5, N)
	await coach.step(_r(hud.panel_dec), "و اینجا میز کار توست. هدف این فصل پایین همین بخش نوشته شده: [b]بیکاری را به زیر ۵٪ برسان[/b].\nپتی و لاک می‌گفتند وقتی پول کم است، پول بیشتر تجارت را زیاد می‌کند.", 6, N)
	if hud.money_slider.value < 10:
		var cb := func(v: float) -> void:
			if v >= 10:
				_tut_ok.emit()
		hud.money_slider.value_changed.connect(cb)
		await coach.step(_r(hud.panel_dec), "امتحانش کن: اسلایدر [b]«چاپ پول»[/b] را بکش تا روی [b]+۱۰٪[/b] یا بیشتر برسد.", 6, N, _tut_ok)
		hud.money_slider.value_changed.disconnect(cb)


func _tutorial_after_year() -> void:
	var N := 10
	await coach.step(_r(hud.eq_line), "ببین چه شد! پول ([b]M[/b]) بالا رفت و چون کارگر بیکار داشتیم، تولید ([b]T[/b]) هم بالا رفت، نه فقط قیمت. خانه‌هایی که تغییر کرده‌اند لحظه‌ای رنگی می‌شوند.", 8, N, Signal(), "happy")
	await coach.step(_r(hud.panel_news), "این [b]روزنامه‌ی اقتصاد[/b] است. هر سال یک خبر تازه بالای آن می‌آید و [color=#1f6f5c]متن سبز[/color] زیرش درسی است که از آن سال می‌گیری.", 9, N)
	await coach.step(_r(hud.panel_chart), "این نمودار روند [b]قیمت، پول، تولید و سرعت[/b] را از سال اول نشان می‌دهد. حالا خودت ادامه بده؛ هر وقت گیر کردی، [b]دانشنامه[/b] بالای صفحه کمکت می‌کند. موفق باشی!", 10, N, Signal(), "happy")
	await coach.finish()
	_tut_mark("intro")


func _tutorial_deposits() -> void:
	hud.set_simple_equation(false)
	await coach.step(_r(hud.eq_line), "از این فصل [b]بانک‌ها[/b] هم وارد بازی می‌شوند. معادله دو جزء تازه دارد: [b]M′[/b] پولی که مردم در بانک سپرده گذاشته‌اند و [b]V′[/b] دفعاتی که این سپرده‌ها (با چک و حواله) خرج می‌شوند.", 1, 2)
	await coach.step(_r(hud.panel_dec), "با اسلایدر [b]«ذخیره‌ی قانونی»[/b] تعیین می‌کنی بانک‌ها چه سهمی از سپرده‌ها را باید نگه دارند. ذخیره‌ی کمتر یعنی وام و سپرده‌ی بیشتر، یعنی [b]M′[/b] بزرگ‌تر.", 2, 2)
	await coach.finish()
	_tut_mark("deposits")


func _title_card() -> void:
	var l := Label.new()
	l.theme = GameState.theme
	l.text = "فصل %s\n%s" % [Fa.num(cfg.num), cfg.title]
	l.theme_type_variation = "Title"
	l.add_theme_font_size_override("font_size", 72)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("outline_size", 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := "%s، %s میلادی" % [cfg.place, Fa.digits(str(cfg.start_year))]
	l.text += "\n" + sub
	dialogue.get_parent().add_child(l)
	l.size = Vector2(1600, 330)
	l.position = Vector2(0, 160)
	l.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.5)
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	await tw.finished
	l.queue_free()


func _update_year_label() -> void:
	hud.year_label.text = "سال %s · %s" % [Fa.num(econ.year), Fa.digits(str(cfg.start_year + econ.year))]


# ---------- شروع هر سال: گفت‌وگوها، انتخاب‌ها، رویدادها ----------
func _year_start() -> void:
	if over:
		return
	forced = -100.0
	pending = {}
	var had_choice := false
	if econ.year > 0:
		had_choice = await _run_script(econ.year)
	if not had_choice and pending.is_empty():
		var rc: Array = cfg.get("random_choices", [])
		if not rc.is_empty() and econ.year > 0 and randf() < cfg.get("choice_chance", 0.0):
			await _do_choice(rc.pick_random())
	if pending.is_empty():
		var evs: Array = cfg.get("events", [])
		if not evs.is_empty() and econ.year > 0 and randf() < cfg.get("event_chance", 0.0):
			pending = Events.ALL[evs.pick_random()]
	hud.show_event(pending)
	if forced > -100.0:
		hud.set_forced(forced * 100.0, "تعهد امسال: دست‌کم %s٪ پول چاپ کنی." % Fa.num(forced * 100.0))
	else:
		hud.set_forced(-20.0, "")
	busy = false
	hud.set_busy(false)
	if GameState.debug.has("autoplay"):
		hud.money_slider.value = maxf(_ap_money(), forced * 100.0)
		next_year.call_deferred()


## اجرای اقدام‌های اسکریپت یک سال؛ برمی‌گرداند آیا انتخاب یا رویدادی رخ داد
func _run_script(y: int) -> bool:
	var acts: Array = cfg.get("script", {}).get(y, [])
	var any := false
	for a in acts:
		if a.has("unless") and flags.get(a.unless, false):
			continue
		if a.has("say"):
			await dialogue.say(a.say[0], a.say[1], a.say[2])
		elif a.has("choice"):
			await _do_choice(a.choice)
			any = true
		elif a.has("event"):
			pending = Events.ALL[a.event]
			any = true
	return any


func _do_choice(id: String) -> void:
	var c: Dictionary = Choices.ALL[id]
	var texts := []
	for o in c.options:
		texts.append(o.text)
	if GameState.debug.has("autoplay") and not GameState.debug.has("pick"):
		dialogue.auto_pick = int(_ap_plan().get("picks", {}).get(id, 0))
	var i: int = await dialogue.ask(c.who, c.expr, c.text, texts)
	_ap_log("choice %s -> %d: %s" % [id, i, c.options[i].text])
	var o: Dictionary = c.options[i]
	if o.has("gov"):
		gov = clampf(gov + o.gov, 0, 100)
		hud.set_meter("gov", gov)
	if o.has("people"):
		people = clampf(people + o.people, 0, 100)
		hud.set_meter("people", people)
	if o.has("force"):
		forced = maxf(forced, o.force)
		hud.money_slider.value = maxf(hud.money_slider.value, o.force * 100.0)
	if o.has("shock"):
		pending = o.shock
	if o.get("reform", false):
		flags.reformed = true
		stats.reform_year = econ.year + 1
	for u in o.get("unlock", []):
		GameState.unlock_card(u)
	if o.has("reply"):
		await dialogue.say(o.reply[0], o.reply[1], o.reply[2])


# ---------- پایان سال ----------
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		pause_menu()
	elif e.is_action_pressed("ui_accept") and not dialogue.visible and not modal.visible and not coach.visible:
		next_year()


func next_year() -> void:
	if busy or over:
		return
	busy = true
	hud.set_busy(true)
	var prev := econ
	var g: float = policy.money_change
	econ = Economy.step(prev, policy, pending)
	for id in Narrator.unlocks(prev, econ, prev.r, g, pending):
		GameState.unlock_card(id)
	hud.add_news(Narrator.make_news(prev, econ, g, pending))
	city.update_state(econ)
	city.year_end(prev, econ, g)
	hud.show_state(econ, prev)
	hud.show_event({})
	_update_year_label()
	_update_meters()
	_update_stats()
	_ap_log("year %d/%d  inflation %.1f%%  unemployment %.1f%%  money %+.1f%%  people %.0f  gov %.0f  good_years %d" % [econ.year, int(cfg.years), econ.inflation * 100, econ.unemployment * 100, g * 100, people, gov, stats.good_years])
	await get_tree().create_timer(1.6).timeout
	if tut_after_year:
		tut_after_year = false
		await _tutorial_after_year()
	city.say_mood()
	await _tips(prev)
	if await _check_end():
		return
	await _year_start()


func _update_meters() -> void:
	var s := econ
	var d := 0.0
	if s.inflation >= -0.01 and s.inflation <= 0.04 and s.unemployment < 0.04:
		d += 4.0
	d -= maxf(0.0, s.inflation - 0.04) * 110.0
	d -= maxf(0.0, s.unemployment - 0.04) * 150.0
	people = clampf(people + maxf(d, -35.0), 0, 100)
	hud.set_meter("people", people)
	if cfg.get("minister", false):
		var dg := 0.0
		if s.unemployment > 0.06:
			dg -= 4.0
		if s.inflation > 0.25:
			dg -= 3.0
		gov = clampf(gov + dg, 0, 100)
		hud.set_meter("gov", gov)


func _update_stats() -> void:
	var s := econ
	stats.max_infl = maxf(stats.max_infl, s.inflation)
	stats.max_unemp = maxf(stats.max_unemp, s.unemployment)
	var goal: Dictionary = cfg.get("goal", {})
	if goal.get("type", "") == "stable_years":
		if s.inflation >= goal.lo and s.inflation <= goal.hi and s.unemployment < goal.umax:
			stats.good_years += 1
	if goal.get("type", "") == "unemp_then_stable":
		if stats.phase == 0 and s.unemployment < goal.value:
			stats.phase = 1
		elif stats.phase == 1:
			stats.streak = stats.streak + 1 if s.inflation <= 0.05 else 0


func _tips(prev: Dictionary) -> void:
	var s := econ
	if s.inflation > 0.4 and not tips_done.has("hyper"):
		tips_done.hyper = true
		await dialogue.say("advisor", "shocked", "این [b]ابرتورم[/b] است! وقتی مردم انتظار گرانی دارند، پول را سریع خرج می‌کنند؛ V بالا می‌رود و قیمت‌ها حتی سریع‌تر از پول بالا می‌روند.")
	elif s.inflation > 0.05 and prev.unemployment < 0.02 and not tips_done.has("infl"):
		tips_done.infl = true
		await dialogue.say("advisor", "worried", "تورم آمد! کارخانه‌ها با تمام ظرفیت کار می‌کنند، پس پول اضافه نمی‌تواند تولید را بالا ببرد و فقط [b]قیمت (P)[/b] را بالا می‌برد.")
	elif s.unemployment > 0.06 and prev.unemployment <= 0.06 and econ.year > 1 and not tips_done.has("rec"):
		tips_done.rec = true
		await dialogue.say("advisor", "worried", "بیکاری زیاد شد. مخارج پولی جامعه کمتر از ارزش تولید است و قیمت‌ها کند پایین می‌آیند. وقتی ظرفیت خالی هست، کمی پول بیشتر می‌تواند کمک کند.")
	if people < 35 and not tips_done.has("people"):
		tips_done.people = true
		await dialogue.say("citizen", "angry", "مردم دیگر تحمل ندارند! اگر اوضاع بهتر نشود، استعفای رئیس بانک مرکزی را می‌خواهیم!")
	if cfg.get("minister", false) and gov < 35 and not tips_done.has("gov"):
		tips_done.gov = true
		await dialogue.say("minister", "angry", "صبر دولت دارد تمام می‌شود. اگر همین‌طور ادامه بدهی، جای دیگری دنبال کار بگرد!")


# ---------- پایان مرحله ----------
func _check_end() -> bool:
	if people <= 0.0 or (cfg.get("minister", false) and gov <= 0.0):
		await _fired()
		return true
	var goal: Dictionary = cfg.get("goal", {})
	if goal.is_empty():
		return false
	var s := econ
	var last: bool = s.year >= int(cfg.years)
	var win := false
	match goal.type:
		"unemp_below":
			win = s.unemployment < goal.value
		"unemp_then_stable":
			win = stats.phase == 1 and stats.streak >= goal.n
		"stable_years":
			win = last and stats.good_years >= goal.need
		"final_ok":
			win = last and s.unemployment < goal.umax and s.inflation < goal.imax
		"reform_stable":
			win = last and flags.get("reformed", false) and s.inflation < goal.imax
	if win:
		stats.win_year = s.year
		await _finish(true)
		return true
	if last:
		await _finish(false)
		return true
	return false


func _stars() -> int:
	var n := 1
	if people >= 60:
		n += 1
	var s3: Dictionary = cfg.get("star3", {})
	var ok := false
	match s3.get("type", ""):
		"years_le": ok = stats.win_year <= s3.value
		"max_infl": ok = stats.max_infl <= s3.value
		"max_unemp": ok = stats.max_unemp <= s3.value
		"all_good": ok = stats.good_years >= int(cfg.years)
		"reform_by": ok = stats.reform_year > 0 and stats.reform_year <= s3.value
	if ok:
		n += 1
	return n


func _finish(win: bool) -> void:
	coach.abort()
	over = true
	await get_tree().create_timer(0.8).timeout
	var stars := _stars() if win else 0
	if win:
		Sfx.play("win")
		GameState.set_stars(cfg.id, stars)
	else:
		Sfx.play("lose")
	var body := ""
	if win:
		body = cfg.get("win_text", "")
		body += "\n\n[color=#7a7466]★ هدف اصلی  ·  ★ رضایت مردم ۶۰ یا بیشتر (%s)  ·  ★ %s[/color]" % [Fa.num(people), cfg.get("star3_text", "")]
	else:
		body = "هدف فصل به دست نیامد: " + cfg.get("goal_text", "") + "\n\nدوباره امتحان کن! روزنامه و نمودار را ببین تا بفهمی کجا اقتصاد از دست رفت."
	var has_next := Chapters.index_of(cfg.id) >= 0 and Chapters.index_of(cfg.id) < Chapters.LIST.size() - 1
	var buttons := []
	if win and has_next:
		buttons.append(["فصل بعد", "PrimaryButton"])
	buttons.append(["دوباره", "SecondaryButton"])
	buttons.append(["نقشه‌ی کمپین", "SecondaryButton"])
	if GameState.debug.has("autoplay"):
		if not win:
			_ap_fail("LOST: goal not reached (%s)" % cfg.get("goal_text", ""))
			return
		_ap_log("WON  stars %d  people %.0f" % [stars, people])
		if has_next and not GameState.debug.has("single"):
			Transition.go("res://scenes/level/level.tscn", {"chapter": cfg.num + 1})
		else:
			print("[autoplay] PASS")
			get_tree().quit(0)
		return
	var i: int = await modal.open("آفرین! فصل تمام شد" if win else "این بار نشد", body, buttons, null, stars if win else -1)
	var label: String = buttons[i][0]
	match label:
		"فصل بعد": Transition.go("res://scenes/level/level.tscn", {"chapter": cfg.num + 1})
		"دوباره": Transition.go("res://scenes/level/level.tscn", {"chapter": cfg.num if cfg.num > 0 else null})
		_: Transition.go("res://scenes/map/map.tscn")


func _fired() -> void:
	over = true
	var by_gov: bool = cfg.get("minister", false) and gov <= 0.0
	if by_gov:
		await dialogue.say("minister", "angry", "کافی است! دولت دیگر به تو اعتماد ندارد. از امروز رئیس بانک مرکزی نیستی.")
	else:
		await dialogue.say("citizen", "angry", "مردم به خیابان‌ها آمده‌اند! گرانی و بیکاری دیگر قابل تحمل نیست. دولت مجبور شد تو را برکنار کند.")
	if GameState.debug.has("autoplay"):
		_ap_fail("FIRED by %s  (people %.0f  gov %.0f)" % ["government" if by_gov else "people", people, gov])
		return
	Sfx.play("lose")
	var body := "رضایت دولت به صفر رسید. باید بین خواسته‌ی دولت و ثبات قیمت تعادل برقرار کنی." if by_gov else "رضایت مردم به صفر رسید. تورم و بیکاری بالا مردم را خشمگین می‌کند."
	var i: int = await modal.open("اخراج شدی!", body, [["دوباره", "PrimaryButton"], ["نقشه‌ی کمپین", "SecondaryButton"]])
	if i == 0:
		Transition.go("res://scenes/level/level.tscn", {"chapter": cfg.num if cfg.num > 0 else null})
	else:
		Transition.go("res://scenes/map/map.tscn")


# ---------- منو و دانشنامه ----------
func pause_menu() -> void:
	if modal.visible:
		return
	get_tree().paused = true
	var i: int = await modal.open("توقف", "", [["ادامه", "PrimaryButton"], ["شروع دوباره", "SecondaryButton"], ["نقشه‌ی کمپین", "SecondaryButton"], ["صفحه‌ی اصلی", "SecondaryButton"]])
	get_tree().paused = false
	match i:
		1: Transition.go("res://scenes/level/level.tscn", {"chapter": cfg.num if cfg.num > 0 else null})
		2: Transition.go("res://scenes/map/map.tscn")
		3: Transition.go("res://scenes/title/title.tscn")


func show_cards() -> void:
	if modal.visible:
		return
	var CardsView := load("res://scenes/encyclopedia/cards_view.gd")
	var view: Control = CardsView.new()
	view.compact = true
	get_tree().paused = true
	await modal.open("دانشنامه", "", [["بستن", "PrimaryButton"]], view)
	get_tree().paused = false


func _on_card(id: String) -> void:
	Sfx.play("unlock")
	hud.toast("[b]کارت تازه در دانشنامه:[/b] " + Cards.ALL[id].title)


# ---------- دیباگ ----------
func _debug_auto() -> void:
	busy = false
	var n := int(GameState.debug.auto)
	var g := float(GameState.debug.get("money", "0")) / 100.0
	for i in n:
		policy.money_change = g
		var prev := econ
		econ = Economy.step(prev, policy, pending)
		city.update_state(econ)
		city.year_end(prev, econ, g)
		hud.show_state(econ, prev)
		hud.add_news(Narrator.make_news(prev, econ, g, pending))
		_update_meters()
	_update_year_label()


# ---------- autoplay: پیشرفت و توقف فوری ----------
func _ap_plan() -> Dictionary:
	return AUTOPLAY_PLAN.get(cfg.id, {})


func _ap_setup() -> void:
	coach.skipped = true  # راهنما در اجرای خودکار رد می‌شود
	seed(int(GameState.debug.get("seed", "1")))  # رویدادهای تصادفی تکرارپذیر
	_ap_log("start  %s  (%d years)" % [cfg.title, int(cfg.years)])
	_ap_watchdog = Timer.new()
	_ap_watchdog.one_shot = true
	_ap_watchdog.process_mode = Node.PROCESS_MODE_ALWAYS
	_ap_watchdog.timeout.connect(func(): _ap_fail("STUCK: no year finished in %ds" % int(AUTOPLAY_STALL_SEC)))
	add_child(_ap_watchdog)
	_ap_watchdog.start(AUTOPLAY_STALL_SEC)


func _ap_log(msg: String) -> void:
	if not GameState.debug.has("autoplay"):
		return
	print("[autoplay] ch%d %s | %s" % [cfg.num, cfg.id, msg])
	if _ap_watchdog:
		_ap_watchdog.start(AUTOPLAY_STALL_SEC)


func _ap_fail(msg: String) -> void:
	_ap_log(msg)
	print("[autoplay] FAIL")
	get_tree().quit(1)


## بهترین چاپ پول امسال: همه‌ی مقدارهای اسلایدر را با Economy.step امتحان می‌کند
func _ap_money() -> float:
	if GameState.debug.has("money"):
		return float(GameState.debug.money)
	var best := 0.0
	var best_loss := INF
	var sl: Range = hud.money_slider
	var pct := sl.min_value
	while pct <= sl.max_value:
		var pol := policy.duplicate()
		pol.money_change = pct / 100.0
		var n: Dictionary = Economy.step(econ, pol, pending)
		var loss: float = absf(n.inflation - 0.02) + 2.0 * maxf(0.0, n.unemployment - 0.02)
		if loss < best_loss:
			best_loss = loss
			best = pct
		pct += 1.0
	return best
