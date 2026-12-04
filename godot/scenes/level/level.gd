## یک مرحله‌ی بازی: حلقه‌ی سال، رویدادها، اتصال مدل به شهر و رابط کاربری
extends Node2D

const City := preload("res://scenes/level/city.gd")
const Hud := preload("res://scenes/level/hud.gd")

const SANDBOX := {
	"id": "sandbox", "title": "آزمایشگاه آزاد", "init": {}, "years": 0,
	"events": ["cards", "hoard", "panic", "boom", "drought", "vUp", "vDown", "railway"], "event_chance": 0.35,
	"reserve": true,
}

var cfg: Dictionary
var econ: Dictionary
var policy := {"money_change": 0.0, "r": 0.10}
var pending := ""
var city: Node2D
var hud: Control
var ui_layer: CanvasLayer
var busy := false


func _ready() -> void:
	cfg = SANDBOX
	econ = Economy.create(cfg.init)
	policy.r = econ.r

	city = City.new()
	city.position = Vector2(0, 56)
	add_child(city)

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	hud = Hud.new()
	ui_layer.add_child(hud)
	hud.title_label.text = cfg.title
	hud.end_year.connect(next_year)
	hud.policy_changed.connect(func(g, r): policy.money_change = g; policy.r = r)
	hud.set_controls(0, econ.r * 100.0, cfg.get("reserve", false))
	GameState.card_unlocked.connect(_on_card)

	city.update_state(econ, true)
	hud.show_state(econ)
	hud.add_news({"title": "سال اول ریاست تو بر بانک مرکزی", "body": "اقتصاد در اشتغال کامل است: کارخانه‌ها با تمام ظرفیت کار می‌کنند. قیمت هر نان %s تومان است." % Fa.big(Fa.bread_price(econ.P)), "lesson": ""})
	GameState.unlock_card("say")
	_roll_event()

	# دیباگ: چند سال خودکار با درصد چاپ مشخص
	if GameState.debug.has("auto"):
		var n := int(GameState.debug.auto)
		var g := float(GameState.debug.get("money", "0")) / 100.0
		for i in n:
			policy.money_change = g
			next_year()
			busy = false


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept"):
		next_year()


func next_year() -> void:
	if busy:
		return
	busy = true
	var prev := econ
	var shock: Dictionary = Events.ALL[pending] if pending != "" else {}
	econ = Economy.step(prev, policy, shock)
	for id in Narrator.unlocks(prev, econ, prev.r, policy.money_change, shock):
		GameState.unlock_card(id)
	hud.add_news(Narrator.make_news(prev, econ, policy.money_change, shock))
	city.update_state(econ)
	city.year_end(prev, econ, policy.money_change)
	hud.show_state(econ, prev)
	_roll_event()
	await get_tree().create_timer(0.6).timeout
	busy = false


func _roll_event() -> void:
	pending = ""
	var evs: Array = cfg.get("events", [])
	if not evs.is_empty() and econ.year > 0 and randf() < cfg.get("event_chance", 0.0):
		pending = evs.pick_random()
	hud.show_event(Events.ALL[pending] if pending != "" else {})


func _on_card(id: String) -> void:
	Sfx.play("unlock")
	hud.toast("[b]کارت تازه در دانشنامه:[/b] " + Cards.ALL[id].title)
