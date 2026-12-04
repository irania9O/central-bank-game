## افکت‌های صوتی ساخته‌شده در کد (پورت sound.js نسخه‌ی وب) — بدون فایل صوتی
extends Node

const RATE := 22050

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build_all()
	set_volume(GameState.progress.get("sfx_volume", 0.8))


func set_volume(v: float) -> void:
	for p in _players:
		p.volume_db = linear_to_db(maxf(v, 0.0001))


func play(name: String, pitch: float = 1.0) -> void:
	if not _streams.has(name) or GameState.progress.get("sfx_volume", 0.8) <= 0.01:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.pitch_scale = pitch
	p.play()


# ---------- سنتز ----------
func _buf(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(RATE * dur))
	return b


func _tone(b: PackedFloat32Array, freq: float, dur: float, wave: String = "sine", vol: float = 0.3, at: float = 0.0, slide_to: float = 0.0) -> void:
	var start := int(at * RATE)
	var n := int(dur * RATE)
	var phase := 0.0
	for i in n:
		var idx := start + i
		if idx >= b.size():
			break
		var t := float(i) / n
		var f := freq if slide_to <= 0.0 else freq * pow(slide_to / freq, t)
		phase += f / RATE
		var ph := fmod(phase, 1.0)
		var v := 0.0
		match wave:
			"sine": v = sin(TAU * ph)
			"square": v = 1.0 if ph < 0.5 else -1.0
			"saw": v = 2.0 * ph - 1.0
			"triangle": v = 4.0 * absf(ph - 0.5) - 1.0
		var env := minf(1.0, i / (0.01 * RATE)) * pow(1.0 - t, 2.0)
		b[idx] += v * vol * env


func _noise(b: PackedFloat32Array, dur: float, vol: float, at: float = 0.0, lowpass: float = 0.5) -> void:
	var start := int(at * RATE)
	var n := int(dur * RATE)
	var last := 0.0
	for i in n:
		var idx := start + i
		if idx >= b.size():
			break
		var t := float(i) / n
		last = lerpf(last, randf_range(-1.0, 1.0), lowpass)
		b[idx] += last * vol * pow(1.0 - t, 2.0)


func _to_stream(b: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(b.size() * 2)
	for i in b.size():
		data.encode_s16(i * 2, int(clampf(b[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


func _build_all() -> void:
	var b: PackedFloat32Array

	b = _buf(0.25)
	_tone(b, 1760, 0.07, "square", 0.12)
	_tone(b, 2350, 0.14, "square", 0.12, 0.06)
	_streams.coin = _to_stream(b)

	b = _buf(0.06)
	_tone(b, 700, 0.04, "triangle", 0.25)
	_streams.click = _to_stream(b)

	b = _buf(1.1)
	for i in 5:
		_noise(b, 0.07, 0.45, i * 0.2, 0.15)
		_tone(b, 80, 0.1, "square", 0.25, i * 0.2)
	_streams.press = _to_stream(b)

	b = _buf(0.7)
	_noise(b, 0.6, 0.3, 0.0, 0.8)
	_tone(b, 120, 0.5, "saw", 0.15, 0.0, 70)
	_streams.shred = _to_stream(b)

	b = _buf(0.9)
	_noise(b, 0.05, 0.4, 0.0, 0.9)
	_noise(b, 0.05, 0.4, 0.07, 0.9)
	_tone(b, 2093, 0.6, "sine", 0.3, 0.12)
	_tone(b, 2637, 0.7, "sine", 0.25, 0.16)
	_streams.register = _to_stream(b)

	b = _buf(0.6)
	for i in 3:
		_tone(b, [523.0, 659.0, 784.0][i], 0.35, "triangle", 0.3, i * 0.09)
	_streams.good = _to_stream(b)

	b = _buf(0.9)
	_tone(b, 392, 0.4, "triangle", 0.3)
	_tone(b, 330, 0.6, "triangle", 0.3, 0.25)
	_streams.sad = _to_stream(b)

	b = _buf(1.0)
	for i in 3:
		_tone(b, 880, 0.15, "saw", 0.15, i * 0.3)
		_tone(b, 660, 0.15, "saw", 0.15, i * 0.3 + 0.15)
	_streams.alarm = _to_stream(b)

	b = _buf(1.8)
	_noise(b, 1.6, 0.6, 0.0, 0.04)
	_noise(b, 0.3, 0.25, 0.0, 0.3)
	_streams.thunder = _to_stream(b)

	b = _buf(0.6)
	for i in 4:
		_tone(b, [784.0, 988.0, 1175.0, 1568.0][i], 0.3, "sine", 0.25, i * 0.07)
	_streams.unlock = _to_stream(b)

	b = _buf(0.5)
	_tone(b, 523, 0.12, "triangle", 0.25)
	_tone(b, 784, 0.25, "triangle", 0.25, 0.1)
	_streams.open = _to_stream(b)

	b = _buf(1.4)
	for i in 4:
		_tone(b, [523.0, 659.0, 784.0, 1047.0][i], 0.5, "triangle", 0.25, i * 0.12)
	_tone(b, 1047, 0.8, "sine", 0.15, 0.5)
	_streams.win = _to_stream(b)

	b = _buf(1.4)
	for i in 4:
		_tone(b, [392.0, 370.0, 349.0, 294.0][i], 0.45, "saw", 0.12, i * 0.25)
	_streams.lose = _to_stream(b)

	b = _buf(0.3)
	_tone(b, 1200, 0.2, "sine", 0.2, 0.0, 1800)
	_streams.star = _to_stream(b)

	b = _buf(0.05)
	_tone(b, 1400, 0.03, "square", 0.06)
	_streams.type = _to_stream(b)
