## نقطه‌ی شروع: بر اساس آرگومان دیباگ به صفحه‌ی مناسب می‌رود
extends Node

const SCREENS := {
	"title": "res://scenes/title/title.tscn",
	"map": "res://scenes/map/map.tscn",
	"level": "res://scenes/level/level.tscn",
	"cards": "res://scenes/encyclopedia/encyclopedia.tscn",
}


func _ready() -> void:
	var d := GameState.debug
	var screen: String = d.get("screen", "title")
	var params := {}
	if d.has("chapter"):
		params.chapter = int(d.chapter)
	get_tree().change_scene_to_file.call_deferred(SCREENS.get(screen, SCREENS.title))
	GameState.params = params
