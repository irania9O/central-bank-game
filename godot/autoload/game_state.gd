## وضعیت سراسری: پیشرفت بازیکن، ذخیره‌سازی، پارامترهای صحنه‌ی بعد، آرگومان‌های دیباگ
extends Node

signal card_unlocked(id: String)

const SAVE_PATH := "user://save.json"

var progress := {"stars": {}, "cards": [], "sfx_volume": 0.8, "fullscreen": false}
var params := {}   # پارامترهایی که Transition.go برای صحنه‌ی بعد می‌فرستد
var debug := {}    # از خط فرمان: godot --path godot -- --screen=level --chapter=3 --shot=/tmp/a.png
var theme: Theme


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = ThemeBuilder.build()
	get_tree().root.theme = theme
	RenderingServer.set_default_clear_color(ThemeBuilder.BG)
	_parse_args()
	if debug.has("fresh"):
		progress.stars = {}
		progress.cards = []
	else:
		load_progress()
	if progress.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if debug.has("shot"):
		_take_shot_later()


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		debug[kv[0]] = kv[1] if kv.size() > 1 else "1"


# ---------- ذخیره ----------
func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		progress.merge(data, true)


func save_progress() -> void:
	if debug.has("fresh"):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(progress, "  "))


func stars(chapter_id: String) -> int:
	return int(progress.stars.get(chapter_id, 0))


func set_stars(chapter_id: String, n: int) -> void:
	if n > stars(chapter_id):
		progress.stars[chapter_id] = n
		save_progress()


func total_stars() -> int:
	var t := 0
	for k in progress.stars:
		t += int(progress.stars[k])
	return t


func has_card(id: String) -> bool:
	return progress.cards.has(id)


func unlock_card(id: String) -> bool:
	if has_card(id):
		return false
	progress.cards.append(id)
	save_progress()
	card_unlocked.emit(id)
	return true


# ---------- عکس دیباگ ----------
func _take_shot_later() -> void:
	await get_tree().create_timer(float(debug.get("shot_delay", "3"))).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(debug.shot)
	print("SHOT saved ", debug.shot)
	get_tree().quit()
