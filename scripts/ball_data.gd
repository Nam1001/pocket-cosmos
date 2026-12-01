class_name BallData
extends RefCounted

## Pocket Cosmos: 10 celestial merge tiers from Moonlet (2) to Black Hole Core (1024).
const TIERS: Array[Dictionary] = [
	{"radius": 18.0, "color": Color("#8D99AE"), "accent": Color("#CBD5E1"), "points": 2,    "label": "2",    "name": "Moonlet",     "style": "crater"},
	{"radius": 24.0, "color": Color("#F4845F"), "accent": Color("#FDE2B8"), "points": 4,    "label": "4",    "name": "Ember Rock",  "style": "crater"},
	{"radius": 31.0, "color": Color("#FFBA08"), "accent": Color("#FFF3B0"), "points": 8,    "label": "8",    "name": "Sunstone",    "style": "band"},
	{"radius": 39.0, "color": Color("#38B000"), "accent": Color("#9EF01A"), "points": 16,   "label": "16",   "name": "Terra",       "style": "swirl"},
	{"radius": 48.0, "color": Color("#0096C7"), "accent": Color("#90E0EF"), "points": 32,   "label": "32",   "name": "Ice Giant",   "style": "band"},
	{"radius": 58.0, "color": Color("#7B2CBF"), "accent": Color("#E0AAFF"), "points": 64,   "label": "64",   "name": "Ringed Orb",  "style": "ring"},
	{"radius": 69.0, "color": Color("#F72585"), "accent": Color("#FF99C8"), "points": 128,  "label": "128",  "name": "Nebula",      "style": "swirl"},
	{"radius": 82.0, "color": Color("#00BBF9"), "accent": Color("#E0FBFB"), "points": 256,  "label": "256",  "name": "Blue Star",   "style": "star"},
	{"radius": 96.0, "color": Color("#FF9F1C"), "accent": Color("#FFF8D6"), "points": 512,  "label": "512",  "name": "Solar Core",  "style": "star"},
	{"radius": 112.0,"color": Color("#1A1423"), "accent": Color("#FFE66D"), "points": 1024, "label": "1024", "name": "Singularity", "style": "blackhole"},
]

const SPAWN_WEIGHTS: Array[int] = [36, 30, 22, 12] # Only spawn 2, 4, 8, 16 so 32+ must be merged.


static func get_tier(tier_index: int) -> Dictionary:
	return TIERS[clampi(tier_index, 0, TIERS.size() - 1)]


static func pick_random_spawn_tier() -> int:
	var total := 0
	for w in SPAWN_WEIGHTS:
		total += w
	var roll := randi() % total
	var acc := 0
	for i in range(SPAWN_WEIGHTS.size()):
		acc += SPAWN_WEIGHTS[i]
		if roll < acc:
			return i
	return 0


static func draw_orb(
	canvas: CanvasItem,
	center: Vector2,
	tier_index: int,
	visual_scale: float = 1.0,
	show_label: bool = true,
	mood: String = "idle",
	look_dir: Vector2 = Vector2.ZERO,
	blink: bool = false
) -> void:
	draw_orb_body(canvas, center, tier_index, visual_scale)
	draw_orb_face_and_label(canvas, center, tier_index, visual_scale, show_label, mood, look_dir, blink)


static func draw_orb_body(canvas: CanvasItem, center: Vector2, tier_index: int, visual_scale: float = 1.0) -> void:
	var data := get_tier(tier_index)
	var r: float = data["radius"] * visual_scale
	var base_col: Color = data["color"]
	var accent_col: Color = data["accent"]
	var style: String = data["style"]

	# Soft atmospheric halo on larger cosmic tiers
	if tier_index >= 5:
		var glow_col := accent_col
		glow_col.a = 0.18 if tier_index < 9 else 0.30
		canvas.draw_circle(center, r * 1.14, glow_col)

	# Planet / star sphere body
	if style == "blackhole":
		canvas.draw_circle(center, r, accent_col)
		canvas.draw_circle(center, maxf(r - 3.5, 2.0), Color("#2D1E3E"))
		canvas.draw_circle(center, maxf(r * 0.72, 2.0), base_col)
		canvas.draw_arc(center, r * 0.86, -0.4, 2.4, 24, Color(accent_col.r, accent_col.g, accent_col.b, 0.75), 2.5, true)
	else:
		canvas.draw_circle(center, r, base_col.darkened(0.35))
		canvas.draw_circle(center, maxf(r - 2.5, 2.0), base_col)

	# Surface textures that rotate naturally with the physics sphere
	if style == "crater" and r >= 12.0:
		var c_col := base_col.darkened(0.22)
		canvas.draw_circle(center + Vector2(-r * 0.38, r * 0.12), r * 0.16, c_col)
		canvas.draw_circle(center + Vector2(r * 0.34, -r * 0.30), r * 0.12, c_col)
		canvas.draw_circle(center + Vector2(r * 0.24, r * 0.42), r * 0.10, c_col)
	elif style == "band" and r >= 14.0:
		var b_col := Color(accent_col.r, accent_col.g, accent_col.b, 0.28)
		canvas.draw_line(center + Vector2(-r * 0.70, -r * 0.28), center + Vector2(r * 0.70, -r * 0.28), b_col, maxf(r * 0.13, 2.0), true)
		canvas.draw_line(center + Vector2(-r * 0.65, r * 0.30), center + Vector2(r * 0.65, r * 0.30), b_col, maxf(r * 0.11, 2.0), true)
	elif style == "swirl" and r >= 14.0:
		var s_col := Color(accent_col.r, accent_col.g, accent_col.b, 0.38)
		canvas.draw_arc(center + Vector2(-r * 0.12, 0.0), r * 0.55, 0.2, 2.7, 16, s_col, maxf(r * 0.15, 2.0), true)
		canvas.draw_arc(center + Vector2(r * 0.14, -r * 0.1), r * 0.38, 3.3, 5.8, 14, s_col, maxf(r * 0.12, 2.0), true)
	elif style == "ring":
		var ring_col := Color(accent_col.r, accent_col.g, accent_col.b, 0.78)
		canvas.draw_arc(center, r * 0.80, -0.30, PI + 0.30, 24, ring_col, maxf(r * 0.08, 2.0), true)
	elif style == "star":
		var core_col := Color(accent_col.r, accent_col.g, accent_col.b, 0.38)
		canvas.draw_circle(center, r * 0.62, core_col)


static func draw_orb_face_and_label(
	canvas: CanvasItem,
	center: Vector2,
	tier_index: int,
	visual_scale: float = 1.0,
	show_label: bool = true,
	mood: String = "idle",
	look_dir: Vector2 = Vector2.ZERO,
	blink: bool = false
) -> void:
	var data := get_tier(tier_index)
	var r: float = data["radius"] * visual_scale
	var style: String = data["style"]

	# 3D sphere shading (soft terminator shadow + top-left specular highlight)
	if style != "blackhole" and r >= 12.0:
		canvas.draw_arc(center, maxf(r * 0.78, 2.0), 0.15, 1.85, 16, Color(0.0, 0.0, 0.08, 0.20), maxf(r * 0.24, 2.0), true)
		var hi_pos := center + Vector2(-r * 0.32, -r * 0.34)
		canvas.draw_circle(hi_pos, maxf(r * 0.20, 2.0), Color(1.0, 1.0, 1.0, 0.34))

	# Expressive living face (skipped on ultra-tiny mini icons)
	if r >= 15.0:
		_draw_face(canvas, center, r, mood, look_dir, blink, style == "blackhole")

	# High-contrast number tucked cleanly under the face
	if show_label:
		var font := ThemeDB.fallback_font
		if font:
			var text: String = data["label"]
			var font_size := clampi(int(r * 0.44), 10, 32)
			var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
			var text_y := r * 0.56 if r >= 15.0 else font_size * 0.35
			var text_pos := center + Vector2(-text_size.x * 0.5, text_y)
			canvas.draw_string(font, text_pos + Vector2(0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.65))
			canvas.draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


static func draw_earth_body(canvas: CanvasItem, center: Vector2, r: float, visual_scale: float = 1.0) -> void:
	var rad := r * visual_scale
	# Atmospheric blue aura
	canvas.draw_circle(center, rad * 1.18, Color(0.22, 0.74, 0.97, 0.24))
	# Ocean sphere
	canvas.draw_circle(center, rad, Color("#1D4ED8"))
	canvas.draw_circle(center, maxf(rad - 2.5, 2.0), Color("#2563EB"))
	# Continents (rotate naturally with physics)
	canvas.draw_circle(center + Vector2(-rad * 0.36, -rad * 0.14), rad * 0.30, Color("#22C55E"))
	canvas.draw_circle(center + Vector2(rad * 0.28, rad * 0.22), rad * 0.26, Color("#16A34A"))
	canvas.draw_circle(center + Vector2(rad * 0.18, -rad * 0.42), rad * 0.18, Color("#4ADE80"))
	# Soft cloud wisp
	canvas.draw_arc(center, rad * 0.72, -0.5, 0.7, 12, Color(1, 1, 1, 0.45), maxf(rad * 0.10, 1.8), true)


static func draw_earth_overlay(
	canvas: CanvasItem,
	center: Vector2,
	r: float,
	visual_scale: float = 1.0,
	mood: String = "idle",
	look_dir: Vector2 = Vector2.ZERO,
	blink: bool = false
) -> void:
	var rad := r * visual_scale
	if rad >= 12.0:
		canvas.draw_arc(center, maxf(rad * 0.78, 2.0), 0.15, 1.85, 16, Color(0.0, 0.0, 0.12, 0.22), maxf(rad * 0.22, 2.0), true)
		canvas.draw_circle(center + Vector2(-rad * 0.30, -rad * 0.32), maxf(rad * 0.18, 2.0), Color(1, 1, 1, 0.38))
	if rad >= 15.0:
		_draw_face(canvas, center, rad, mood, look_dir, blink, true)
	var font := ThemeDB.fallback_font
	if font:
		var text := "×2"
		var font_size := clampi(int(rad * 0.46), 11, 22)
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var text_pos := center + Vector2(-text_size.x * 0.5, rad * 0.58)
		canvas.draw_string(font, text_pos + Vector2(0, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.75))
		canvas.draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#FDE047"))


static func draw_meteorite(canvas: CanvasItem, center: Vector2, r: float, hp: int, max_hp: int, visual_scale: float = 1.0) -> void:
	var rad := r * visual_scale
	var cracked := hp < max_hp or hp == 1
	var glow_col := Color(0.98, 0.45, 0.18, 0.30 if cracked else 0.16)
	canvas.draw_circle(center, rad * 1.12, glow_col)
	canvas.draw_circle(center, rad, Color("#1E293B"))
	canvas.draw_circle(center, maxf(rad - 3.0, 2.0), Color("#334155"))

	# Glowing fissure cracks across the meteorite
	var crack_col := Color("#FB923C") if hp <= 1 else Color("#64748B")
	var cw := 2.6 if hp <= 1 else 1.8
	canvas.draw_line(center + Vector2(-rad * 0.55, -rad * 0.35), center + Vector2(0.0, -rad * 0.05), crack_col, cw, true)
	canvas.draw_line(center + Vector2(0.0, -rad * 0.05), center + Vector2(rad * 0.45, rad * 0.35), crack_col, cw, true)
	if cracked:
		canvas.draw_line(center + Vector2(0.0, -rad * 0.05), center + Vector2(-rad * 0.35, rad * 0.50), Color("#FDE047"), cw, true)
		canvas.draw_line(center + Vector2(rad * 0.48, -rad * 0.42), center + Vector2(rad * 0.08, -rad * 0.08), Color("#FB923C"), cw, true)

	var font := ThemeDB.fallback_font
	if font:
		var lbl := "%d" % hp
		var fs := clampi(int(rad * 0.55), 12, 22)
		var sz := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		var pos := center + Vector2(-sz.x * 0.5, fs * 0.36)
		canvas.draw_string(font, pos + Vector2(0, 1.5), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.8))
		canvas.draw_string(font, pos, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#FDE047") if hp <= 1 else Color.WHITE)


static func _draw_face(canvas: CanvasItem, center: Vector2, r: float, mood: String, look_dir: Vector2, blink: bool, dark_bg: bool) -> void:
	var eye_spread := r * 0.28
	var eye_y := center.y - r * 0.16
	var eye_r := maxf(r * 0.11, 2.1)
	var left_eye := Vector2(center.x - eye_spread, eye_y)
	var right_eye := Vector2(center.x + eye_spread, eye_y)
	var ink := Color("#F8FAFC") if dark_bg else Color("#111827")
	var white := Color("#FFFFFF")

	# Subtle rosy cheeks on cozy/happy states
	if mood == "idle" or mood == "happy":
		var cheek_col := Color(1.0, 0.45, 0.55, 0.34)
		canvas.draw_circle(Vector2(center.x - r * 0.42, eye_y + r * 0.16), maxf(r * 0.09, 1.8), cheek_col)
		canvas.draw_circle(Vector2(center.x + r * 0.42, eye_y + r * 0.16), maxf(r * 0.09, 1.8), cheek_col)

	# Eyes by emotional state
	if mood == "wince":
		var w := maxf(r * 0.12, 2.2)
		var lw := maxf(r * 0.06, 1.5)
		canvas.draw_line(left_eye + Vector2(-w, -w * 0.6), left_eye + Vector2(w * 0.6, 0.0), ink, lw, true)
		canvas.draw_line(left_eye + Vector2(-w, w * 0.6), left_eye + Vector2(w * 0.6, 0.0), ink, lw, true)
		canvas.draw_line(right_eye + Vector2(w, -w * 0.6), right_eye + Vector2(-w * 0.6, 0.0), ink, lw, true)
		canvas.draw_line(right_eye + Vector2(w, w * 0.6), right_eye + Vector2(-w * 0.6, 0.0), ink, lw, true)
	elif mood == "happy":
		var hw := maxf(r * 0.14, 2.5)
		var lw := maxf(r * 0.06, 1.5)
		canvas.draw_arc(left_eye + Vector2(0, hw * 0.3), hw, PI + 0.3, TAU - 0.3, 10, ink, lw, true)
		canvas.draw_arc(right_eye + Vector2(0, hw * 0.3), hw, PI + 0.3, TAU - 0.3, 10, ink, lw, true)
	elif mood == "panic":
		var pr := eye_r * 1.45
		canvas.draw_circle(left_eye, pr, white)
		canvas.draw_circle(right_eye, pr, white)
		canvas.draw_circle(left_eye, pr * 0.45, Color("#111827"))
		canvas.draw_circle(right_eye, pr * 0.45, Color("#111827"))
		# Nervous sweat drop on upper right
		var drop := center + Vector2(r * 0.48, -r * 0.42)
		canvas.draw_circle(drop, maxf(r * 0.08, 1.8), Color("#38BDF8"))
	elif blink:
		var bw := maxf(r * 0.12, 2.2)
		canvas.draw_line(left_eye + Vector2(-bw, 0), left_eye + Vector2(bw, 0), ink, maxf(r * 0.06, 1.5), true)
		canvas.draw_line(right_eye + Vector2(-bw, 0), right_eye + Vector2(bw, 0), ink, maxf(r * 0.06, 1.5), true)
	else:
		# Idle or falling: glossy expressive pupils looking in motion direction
		var shift := look_dir.limit_length(1.0) * (eye_r * 0.32)
		var er := eye_r * (1.22 if mood == "falling" else 1.0)
		canvas.draw_circle(left_eye, er, ink)
		canvas.draw_circle(right_eye, er, ink)
		canvas.draw_circle(left_eye + shift + Vector2(-er * 0.25, -er * 0.28), maxf(er * 0.36, 1.0), white)
		canvas.draw_circle(right_eye + shift + Vector2(-er * 0.25, -er * 0.28), maxf(er * 0.36, 1.0), white)

	# Mouth expression
	var mouth_pos := Vector2(center.x, eye_y + r * 0.18)
	var mw := maxf(r * 0.13, 2.2)
	var mlw := maxf(r * 0.055, 1.4)
	if mood == "falling" or mood == "panic":
		canvas.draw_circle(mouth_pos + Vector2(0, r * 0.03), maxf(r * 0.08, 1.8), ink)
	elif mood == "wince":
		canvas.draw_line(mouth_pos + Vector2(-mw, 0), mouth_pos + Vector2(mw, 0), ink, mlw, true)
	else:
		canvas.draw_arc(mouth_pos, mw, 0.2, PI - 0.2, 10, ink, mlw, true)
