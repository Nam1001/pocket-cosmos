class_name Hurdle
extends AnimatableBody2D

## Interactive chamber hurdle supporting static pins, high-bounce plasma bumpers, and moving orbit patrols.

var hurdle_type: String = "pin"
var radius: float = 16.0
var rim_color: Color = Color("#60A5FA")

var _base_pos: Vector2 = Vector2.ZERO
var _amp: float = 0.0
var _speed: float = 1.4
var _time: float = 0.0
var _hit_cooldown: float = 0.0
var _flash_timer: float = 0.0


func setup(spec: Dictionary, p_rim_color: Color) -> void:
	hurdle_type = str(spec.get("type", "pin"))
	_base_pos = spec.get("pos", Vector2(270, 500))
	radius = float(spec.get("radius", 16.0))
	_amp = float(spec.get("amp", 0.0))
	_speed = float(spec.get("speed", 1.4))
	_time = float(spec.get("phase", 0.0))
	rim_color = p_rim_color

	# Keep sync_to_physics=false because _physics_process drives position directly;
	# enabling sync_to_physics causes Godot 4 to reset initial transform Y to 0.
	sync_to_physics = false
	position = Vector2(_base_pos.x + sin(_time * _speed) * _amp, _base_pos.y)

	var mat := PhysicsMaterial.new()
	mat.friction = 0.12 if hurdle_type == "bouncy" else 0.25
	mat.bounce = 0.88 if hurdle_type == "bouncy" else 0.28
	physics_material_override = mat

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	if _hit_cooldown > 0.0:
		_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if hurdle_type == "moving" and _amp > 0.0:
		position = Vector2(_base_pos.x + sin(_time * _speed) * _amp, _base_pos.y)
	if hurdle_type == "bouncy":
		queue_redraw()


func trigger_bouncy_hit() -> bool:
	if hurdle_type != "bouncy" or _hit_cooldown > 0.0:
		return false
	_hit_cooldown = 0.35
	_flash_timer = 0.22
	queue_redraw()
	return true


func _draw() -> void:
	if hurdle_type == "bouncy":
		var pulse := 0.5 + 0.5 * sin(_time * 4.5)
		var hit_boost := clampf(_flash_timer / 0.22, 0.0, 1.0)
		var draw_r := radius * (1.0 + hit_boost * 0.22)
		draw_circle(Vector2.ZERO, draw_r + 4.0 + pulse * 3.0, Color(0.98, 0.35, 0.72, 0.22 + 0.14 * pulse + hit_boost * 0.35))
		draw_circle(Vector2.ZERO, draw_r, Color("#581C87"))
		draw_circle(Vector2.ZERO, draw_r * 0.65, Color("#F43F5E").lightened(hit_boost * 0.35))
		draw_arc(Vector2.ZERO, draw_r, 0.0, TAU, 24, Color("#FDE047"), 2.5 + hit_boost * 1.5, true)
		draw_circle(Vector2(-draw_r * 0.28, -draw_r * 0.28), draw_r * 0.22, Color(1, 1, 1, 0.38))
	elif hurdle_type == "moving":
		draw_circle(Vector2.ZERO, radius + 4.0, Color(0.25, 0.88, 0.75, 0.20))
		draw_circle(Vector2.ZERO, radius, Color("#1E293B"))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color("#2DD4BF"), 2.5, true)
		draw_circle(Vector2.ZERO, radius * 0.42, Color("#2DD4BF"))
		draw_circle(Vector2(-radius * 0.26, -radius * 0.26), radius * 0.2, Color(1, 1, 1, 0.30))
	else:
		draw_circle(Vector2.ZERO, radius + 4.0, Color(rim_color.r, rim_color.g, rim_color.b, 0.16))
		draw_circle(Vector2.ZERO, radius, Color("#334155"))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, rim_color, 2.2, true)
		draw_circle(Vector2(-radius * 0.25, -radius * 0.25), radius * 0.24, Color(1, 1, 1, 0.28))
