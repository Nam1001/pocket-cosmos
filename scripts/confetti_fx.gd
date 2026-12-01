class_name ConfettiFX
extends Node2D

## Lightweight non-blocking confetti burst for milestone merges and high-score celebrations.

const PALETTE: Array[Color] = [
	Color("#FF595E"),
	Color("#FFCA3A"),
	Color("#8AC926"),
	Color("#1982C4"),
	Color("#FF4D8D"),
	Color("#00D2FF"),
	Color("#FFE66D"),
]

var _particles: Array[Dictionary] = []
var _elapsed: float = 0.0
var _duration: float = 1.4


func setup(origin: Vector2, count: int = 28, spread_speed: float = 280.0, duration: float = 1.4) -> void:
	global_position = origin
	_duration = duration
	for i in range(count):
		var angle := randf_range(-PI * 0.95, -PI * 0.05) if spread_speed > 200.0 else randf_range(0.0, TAU)
		var speed := randf_range(spread_speed * 0.45, spread_speed * 1.15)
		_particles.append({
			"pos": Vector2.ZERO,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"size": randf_range(4.0, 8.5),
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-9.0, 9.0),
			"color": PALETTE[randi() % PALETTE.size()],
		})


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return

	for p in _particles:
		p["vel"].y += 420.0 * delta
		p["vel"].x *= (1.0 - 0.8 * delta)
		p["pos"] += p["vel"] * delta
		p["rot"] += p["spin"] * delta
	queue_redraw()


func _draw() -> void:
	var fade := clampf(1.0 - (_elapsed / _duration) * (_elapsed / _duration), 0.0, 1.0)
	for p in _particles:
		var col: Color = p["color"]
		col.a = fade
		var s: float = p["size"]
		draw_set_transform(p["pos"], p["rot"], Vector2.ONE)
		draw_rect(Rect2(-s * 0.5, -s * 0.3, s, s * 0.6), col, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
