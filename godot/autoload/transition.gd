## انتقال نرم بین صحنه‌ها
extends CanvasLayer

var _rect: ColorRect
var busy := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0.08, 0.07, 0.1, 0.0)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)


func go(path: String, params: Dictionary = {}) -> void:
	if busy:
		return
	busy = true
	GameState.params = params
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_rect, "color:a", 1.0, 0.35)
	await tw.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	tw = create_tween()
	tw.tween_property(_rect, "color:a", 0.0, 0.45)
	await tw.finished
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false


## لرزش صفحه (برای بحران‌ها) — روی هر CanvasItem که offset/position دارد
func shake(node: Node2D, strength: float = 10.0, duration: float = 0.5) -> void:
	var base := node.position
	var tw := create_tween()
	var steps := int(duration / 0.04)
	for i in steps:
		var k := 1.0 - float(i) / steps
		tw.tween_property(node, "position", base + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k, 0.04)
	tw.tween_property(node, "position", base, 0.04)
