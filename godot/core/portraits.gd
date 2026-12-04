## چهره‌ی شخصیت‌ها با حالت‌های مختلف (چشم، ابرو و دهان در قالب SVG جایگزین می‌شوند)
class_name Portraits
extends RefCounted

const PEOPLE := {
	"advisor": {"name": "دکتر مهتاب صدری", "role": "مشاور اقتصادی", "eye_y": 100.0, "mouth_y": 134.0, "color": Color("1f6f5c")},
	"minister": {"name": "وزیر دارایی", "role": "دولت", "eye_y": 98.0, "mouth_y": 138.0, "color": Color("2c3440")},
	"citizen": {"name": "خانم رضوانی", "role": "نانوا", "eye_y": 104.0, "mouth_y": 134.0, "color": Color("c9842b")},
}

const EXPRESSIONS := ["neutral", "happy", "angry", "worried", "shocked"]


static func tex(who: String, expr: String = "neutral") -> Texture2D:
	var p: Dictionary = PEOPLE[who]
	var ey: float = p.eye_y
	var my: float = p.mouth_y
	return Art.tex(who, {"EYES": _eyes(ey, expr), "BROWS": _brows(ey, expr), "MOUTH": _mouth(my, expr)})


static func _eyes(y: float, e: String) -> String:
	if e == "shocked":
		return ('<g><circle cx="92" cy="%s" r="8" fill="#fff" stroke="#2b2a33" stroke-width="2"/><circle cx="128" cy="%s" r="8" fill="#fff" stroke="#2b2a33" stroke-width="2"/>' % [y, y]
			+ '<circle cx="92" cy="%s" r="3.5" fill="#2b2a33"/><circle cx="128" cy="%s" r="3.5" fill="#2b2a33"/></g>' % [y, y])
	if e == "happy":
		return '<g fill="none" stroke="#2b2a33" stroke-width="4" stroke-linecap="round"><path d="M85,%s Q92,%s 99,%s"/><path d="M121,%s Q128,%s 135,%s"/></g>' % [y + 2, y - 6, y + 2, y + 2, y - 6, y + 2]
	return ('<g><circle cx="92" cy="%s" r="5" fill="#2b2a33"/><circle cx="128" cy="%s" r="5" fill="#2b2a33"/>' % [y, y]
		+ '<circle cx="94" cy="%s" r="1.6" fill="#fff"/><circle cx="130" cy="%s" r="1.6" fill="#fff"/></g>' % [y - 2, y - 2])


static func _brows(y: float, e: String) -> String:
	var b := y - 20.0
	var d := ""
	match e:
		"happy":
			d = "M80,%s Q92,%s 102,%s M118,%s Q128,%s 140,%s" % [b + 2, b - 6, b + 2, b + 2, b - 6, b + 2]
		"angry":
			d = "M80,%s L102,%s M140,%s L118,%s" % [b - 4, b + 6, b - 4, b + 6]
		"worried":
			d = "M80,%s L102,%s M140,%s L118,%s" % [b + 4, b - 5, b + 4, b - 5]
		"shocked":
			d = "M80,%s Q92,%s 102,%s M118,%s Q128,%s 140,%s" % [b - 4, b - 12, b - 4, b - 4, b - 12, b - 4]
		_:
			d = "M81,%s L102,%s M118,%s L139,%s" % [b, b - 1, b - 1, b]
	return '<path d="%s" fill="none" stroke="#3b2a24" stroke-width="5" stroke-linecap="round"/>' % d


static func _mouth(y: float, e: String) -> String:
	match e:
		"happy":
			return '<path d="M94,%s Q110,%s 126,%s Q110,%s 94,%s Z" fill="#a0413a" stroke="#7a2e28" stroke-width="2"/>' % [y - 4, y + 14, y - 4, y + 2, y - 4]
		"angry":
			return '<path d="M96,%s Q110,%s 124,%s" fill="none" stroke="#7a2e28" stroke-width="4" stroke-linecap="round"/>' % [y + 4, y - 6, y + 4]
		"worried":
			return '<path d="M98,%s Q104,%s 110,%s Q116,%s 122,%s" fill="none" stroke="#7a2e28" stroke-width="3.5" stroke-linecap="round"/>' % [y + 2, y - 3, y + 1, y + 4, y - 1]
		"shocked":
			return '<ellipse cx="110" cy="%s" rx="8" ry="11" fill="#7a2e28"/>' % (y + 2)
		_:
			return '<path d="M98,%s Q110,%s 122,%s" fill="none" stroke="#7a2e28" stroke-width="3.5" stroke-linecap="round"/>' % [y, y + 4, y]
