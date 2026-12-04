## بارگذاری SVGها در زمان اجرا با وضوح ۲ برابر (برای وضوح بالا در هر اندازه‌ی پنجره)
class_name Art
extends RefCounted

const SCALE := 2.0
static var _cache := {}


## replace: جایگزینی رنگ‌ها در قالب SVG، مثلاً {"WALL": "#e9a17c"}
static func tex(name: String, replace: Dictionary = {}) -> Texture2D:
	var key := name + str(replace)
	if _cache.has(key):
		return _cache[key]
	var src := FileAccess.get_file_as_string("res://art/%s.svg" % name)
	for k in replace:
		src = src.replace(k, replace[k])
	var img := Image.new()
	var err := img.load_svg_from_string(src, SCALE)
	if err != OK:
		push_error("SVG load failed: " + name)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


## اسپرایت که پایینِ وسطش روی نقطه‌ی pos قرار می‌گیرد
static func sprite(name: String, pos: Vector2, replace: Dictionary = {}, scale: float = 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(name, replace)
	s.centered = false
	s.scale = Vector2.ONE * scale / SCALE
	var size := s.texture.get_size() / SCALE * scale
	s.position = pos - Vector2(size.x / 2.0, size.y)
	return s


## اندازه‌ی واقعی (به واحد viewBox)
static func size_of(name: String) -> Vector2:
	return tex(name).get_size() / SCALE
