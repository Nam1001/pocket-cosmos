class_name SpaceBG
extends Node2D

## Tablet-wide drifting starfield, soft nebula glow, and floating Home Screen planets.

var _stars: Array[Dictionary] = []
var _time: float = 0.0
var _bg_base: Color = Color("#070B16")
var _nebula_a: Color = Color(0.18, 0.12, 0.42, 0.24)
var _nebula_b: Color = Color(0.04, 0.28, 0.44, 0.22)
var show_home_planets: bool = true


func set_theme(theme: Dictionary) -> void:
	_bg_base = theme["bg_base"]
	_nebula_a = theme["nebula_a"]
	_nebula_b = theme["nebula_b"]
	queue_redraw()


func _ready() -> void:
	for i in range(120):
		_stars.append({
			"pos": Vector2(randf_range(-820.0, 1360.0), randf_range(-320.0, 1280.0)),
			"radius": randf_range(0.8, 2.3),
			"speed": randf_range(4.0, 14.0),
			"phase": randf_range(0.0, TAU),
			"tint": Color("#A5B4FC") if i % 3 == 0 else (Color("#BAE6FD") if i % 3 == 1 else Color.WHITE),
		})


func _process(delta: float) -> void:
	_time += delta
	for s in _stars:
		s["pos"].y += s["speed"] * delta
		if s["pos"].y > 1290.0:
			s["pos"].y = -325.0
			s["pos"].x = randf_range(-820.0, 1360.0)
	queue_redraw()


func _draw() -> void:
	# Generous overscan covers tall phones, 3:4/16:10 tablets, and landscape multi-window under stretch/aspect=expand.
	draw_rect(Rect2(-900.0, -400.0, 2340.0, 1800.0), _bg_base, true)
	draw_circle(Vector2(100.0, 210.0), 260.0, _nebula_a)
	draw_circle(Vector2(450.0, 740.0), 280.0, _nebula_b)

	for s in _stars:
		var twinkle := 0.35 + 0.55 * (0.5 + 0.5 * sin(_time * 1.8 + s["phase"]))
		var col: Color = s["tint"]
		col.a = twinkle
		draw_circle(s["pos"], s["radius"], col)

	if show_home_planets:
		var blink := sin(_time * 1.4) > 0.94
		BallData.draw_orb(self, Vector2(92.0, 165.0 + sin(_time * 1.1) * 10.0), 4, 0.78, true, "idle", Vector2(0.3, 0.2), blink)
		BallData.draw_orb(self, Vector2(444.0, 185.0 + cos(_time * 0.9) * 12.0), 5, 0.70, true, "happy", Vector2(-0.3, 0.2), false)
		BallData.draw_orb(self, Vector2(430.0, 680.0 + sin(_time * 1.2) * 9.0), 1, 0.95, true, "idle", Vector2(-0.2, -0.3), blink)
		BallData.draw_orb(self, Vector2(104.0, 665.0 + cos(_time * 0.85) * 11.0), 6, 0.62, true, "idle", Vector2(0.2, -0.2), false)
