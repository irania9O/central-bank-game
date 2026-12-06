## نمای کارت‌های دانشنامه (در پنجره‌ی میانی یا صفحه‌ی جدا)
extends ScrollContainer

var compact := false


func _ready() -> void:
	custom_minimum_size = Vector2(1080, 520 if compact else 640)
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)
	for id in Cards.ORDER:
		grid.add_child(_card(id))


func _card(id: String) -> Control:
	var c: Dictionary = Cards.ALL[id]
	var open := GameState.has_card(id)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(340, 0)
	var bg := Color.WHITE if open else Color("efe8da")
	p.add_theme_stylebox_override("panel", ThemeBuilder.box(bg, 16, ThemeBuilder.ACCENT if open else ThemeBuilder.LINE, 2, 0, 16))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var t := ThemeBuilder.label(c.title if open else "قفل · " + c.title, "Heading", 21, ThemeBuilder.INK if open else ThemeBuilder.MUTED)
	v.add_child(t)
	v.add_child(ThemeBuilder.label(c.era, "Muted", 14))
	var body := ThemeBuilder.label(c.text if open else c.hint, "", 15, ThemeBuilder.INK if open else ThemeBuilder.MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 300
	v.add_child(body)
	if open:
		var f := ThemeBuilder.label(c.formula, "Heading", 18, ThemeBuilder.ACCENT)
		f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(f)
	return p
