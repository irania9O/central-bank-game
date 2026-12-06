## تم رابط کاربری، ساخته‌شده در کد
class_name ThemeBuilder
extends RefCounted

# رنگ‌ها
const BG := Color("f4efe4")
const PANEL := Color("fffaf0")
const PANEL_DARK := Color("2b2a33")
const INK := Color("2b2a33")
const MUTED := Color("7a7466")
const LINE := Color("e2d8c3")
const ACCENT := Color("1f6f5c")
const ACCENT2 := Color("c9842b")
const BAD := Color("b8433a")
const GOOD := Color("2f8a4c")
const BLUE := Color("2471a3")
const C_PRICE := Color("c0392b")
const C_MONEY := Color("c9842b")
const C_OUTPUT := Color("1f6f5c")
const C_VEL := Color("6c5ce7")

static var font_regular: Font
static var font_bold: Font
static var font_black: Font


static func load_fonts() -> void:
	if font_regular:
		return
	font_regular = load("res://fonts/Vazirmatn-Regular.ttf")
	font_bold = load("res://fonts/Vazirmatn-Bold.ttf")
	font_black = load("res://fonts/Vazirmatn-Black.ttf")
	# Vazirmatn lacks arrows/stars/check marks; web builds have no system fonts to fall back on.
	var symbols: Font = load("res://fonts/DejaVuSans.ttf")
	for f in [font_regular, font_bold, font_black]:
		f.fallbacks = [symbols]


static func box(bg: Color, radius: int = 14, border: Color = Color.TRANSPARENT, border_w: int = 0, shadow: int = 0, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.18)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, shadow / 2.0)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.6
	sb.content_margin_bottom = pad * 0.6
	sb.anti_aliasing = true
	return sb


static func _button(t: Theme, type: String, bg: Color, fg: Color, border := Color.TRANSPARENT) -> void:
	var bw := 2 if border.a > 0 else 0
	t.set_stylebox("normal", type, box(bg, 14, border, bw, 4, 20))
	t.set_stylebox("hover", type, box(bg.lightened(0.1), 14, border, bw, 6, 20))
	t.set_stylebox("pressed", type, box(bg.darkened(0.12), 14, border, bw, 1, 20))
	t.set_stylebox("disabled", type, box(bg.lerp(Color.GRAY, 0.5), 14, border, bw, 0, 20))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(k, type, fg)
	t.set_color("font_disabled_color", type, fg.lerp(Color.GRAY, 0.5))


static func build() -> Theme:
	load_fonts()
	var t := Theme.new()
	t.default_font = font_regular
	t.default_font_size = 20

	# دکمه‌ها
	_button(t, "Button", ACCENT2, Color.WHITE)
	t.set_font("font", "Button", font_bold)
	t.set_type_variation("PrimaryButton", "Button")
	_button(t, "PrimaryButton", ACCENT2, Color.WHITE)
	t.set_font_size("font_size", "PrimaryButton", 23)
	t.set_type_variation("SecondaryButton", "Button")
	_button(t, "SecondaryButton", Color("efe7d6"), INK, LINE)
	t.set_type_variation("GhostButton", "Button")
	_button(t, "GhostButton", Color(1, 1, 1, 0.16), Color.WHITE)
	t.set_type_variation("ChoiceButton", "Button")
	_button(t, "ChoiceButton", Color.WHITE, INK, ACCENT)
	t.set_font_size("font_size", "ChoiceButton", 19)

	# برچسب‌ها
	t.set_color("font_color", "Label", INK)
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", font_black)
	t.set_font_size("font_size", "Title", 30)
	t.set_type_variation("Heading", "Label")
	t.set_font("font", "Heading", font_bold)
	t.set_font_size("font_size", "Heading", 22)
	t.set_type_variation("Muted", "Label")
	t.set_color("font_color", "Muted", MUTED)
	t.set_font_size("font_size", "Muted", 16)
	t.set_type_variation("Big", "Label")
	t.set_font("font", "Big", font_black)
	t.set_font_size("font_size", "Big", 28)

	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font("bold_font", "RichTextLabel", font_bold)
	t.set_font("normal_font", "RichTextLabel", font_regular)
	t.set_font_size("normal_font_size", "RichTextLabel", 18)
	t.set_font_size("bold_font_size", "RichTextLabel", 18)

	# پنل‌ها
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 18, LINE, 1, 8, 18))
	t.set_type_variation("DarkPanel", "PanelContainer")
	t.set_stylebox("panel", "DarkPanel", box(Color(0.12, 0.12, 0.16, 0.92), 18, Color(1, 1, 1, 0.1), 1, 10, 20))
	t.set_type_variation("CardPanel", "PanelContainer")
	t.set_stylebox("panel", "CardPanel", box(Color.WHITE, 14, LINE, 1, 0, 12))
	t.set_type_variation("TopBar", "PanelContainer")
	var top := box(ACCENT, 0, Color.TRANSPARENT, 0, 6, 16)
	t.set_stylebox("panel", "TopBar", top)

	# اسلایدر
	var track := box(LINE, 6, Color.TRANSPARENT, 0, 0, 0)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", track)
	var fill := box(ACCENT, 6, Color.TRANSPARENT, 0, 0, 0)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var grab := _circle_texture(28, ACCENT2)
	t.set_icon("grabber", "HSlider", grab)
	t.set_icon("grabber_highlight", "HSlider", _circle_texture(30, ACCENT2.lightened(0.15)))

	# نوار پیشرفت (نوارهای رضایت)
	t.set_stylebox("background", "ProgressBar", box(Color(0, 0, 0, 0.25), 8, Color.TRANSPARENT, 0, 0, 0))
	t.set_stylebox("fill", "ProgressBar", box(GOOD, 8, Color.TRANSPARENT, 0, 0, 0))
	t.set_font_size("font_size", "ProgressBar", 1)
	t.set_color("font_color", "ProgressBar", Color.TRANSPARENT)

	# اسکرول
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.05), 6, Color.TRANSPARENT, 0, 0, 2))
	t.set_stylebox("grabber", "VScrollBar", box(Color(0, 0, 0, 0.2), 6, Color.TRANSPARENT, 0, 0, 2))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(Color(0, 0, 0, 0.3), 6, Color.TRANSPARENT, 0, 0, 2))

	t.set_color("font_color", "TooltipLabel", Color.WHITE)
	t.set_stylebox("panel", "TooltipPanel", box(PANEL_DARK, 8, Color.TRANSPARENT, 0, 0, 8))
	return t


static func _circle_texture(size: int, color: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size / 2.0, size / 2.0)
	var r := size / 2.0 - 1.0
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var a := clampf(r - d + 0.5, 0.0, 1.0)
			var col := color if d < r - 3.0 else Color.WHITE
			col.a = a
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## لیبل سریع
static func label(text: String, variation: String = "", size: int = 0, color := Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	if variation != "":
		l.theme_type_variation = variation
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	if color.a > 0:
		l.add_theme_color_override("font_color", color)
	return l
