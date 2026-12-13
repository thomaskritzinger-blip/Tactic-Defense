extends RefCounted

static var _initialized: bool = false
static var ground_grain: ImageTexture
static var soft_glow: ImageTexture
static var smoke_puff: ImageTexture
static var vignette_tex: ImageTexture


static func ensure_loaded() -> void:
	if _initialized:
		return
	_initialized = true
	ground_grain = _make_grain_texture(128, 128)
	soft_glow = _make_radial_glow(64)
	smoke_puff = _make_smoke_puff(64)
	vignette_tex = _make_vignette(256, 160)


static func _make_grain_texture(w: int, h: int) -> ImageTexture:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4219
	for y in range(h):
		for x in range(w):
			var n := rng.randf()
			# Subtle military grit & pebble grain
			var v := 0.50 + (n - 0.5) * 0.24
			if n > 0.96:
				v = 0.72
			elif n < 0.04:
				v = 0.25
			img.set_pixel(x, y, Color(v, v, v * 0.96, 0.16))
	return ImageTexture.create_from_image(img)


static func _make_radial_glow(sz: int) -> ImageTexture:
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.2)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


static func _make_smoke_puff(sz: int) -> ImageTexture:
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var wobble := sin(dx * 5.0 + dy * 3.0) * 0.08 + cos(dy * 6.0 - dx * 2.0) * 0.06
			var a := pow(clampf(1.0 - (d + wobble), 0.0, 1.0), 1.6)
			img.set_pixel(x, y, Color(0.85, 0.85, 0.82, a * 0.75))
	return ImageTexture.create_from_image(img)


static func _make_vignette(w: int, h: int) -> ImageTexture:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var hw := float(w) * 0.5
	var hh := float(h) * 0.5
	for y in range(h):
		for x in range(w):
			var dx := (float(x) + 0.5 - hw) / hw
			var dy := (float(y) + 0.5 - hh) / hh
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf((d - 0.62) * 0.55, 0.0, 0.36)
			img.set_pixel(x, y, Color(0.03, 0.04, 0.03, a))
	return ImageTexture.create_from_image(img)
