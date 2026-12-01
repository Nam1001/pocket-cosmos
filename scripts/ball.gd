class_name Ball
extends RigidBody2D

signal merged(new_tier: int, spawn_pos: Vector2, points_earned: int, from_earth: bool)
signal bumper_hit(hit_pos: Vector2, bonus_points: int)

const DANGER_Y := 234.0
const EARTH_TIER := -1
const METEORITE_TIER := -2
const EARTH_RADIUS := 27.0
const METEORITE_RADIUS := 29.0

@export var tier: int = 0

var is_earth: bool = false
var is_meteorite: bool = false
var meteorite_hp: int = 2
var meteorite_max_hp: int = 2
var radius: float = 18.0
var merging: bool = false
var grace_timer: float = 1.25

var _visual_scale: float = 1.0
var _squash: Vector2 = Vector2.ONE
var _wince_timer: float = 0.0
var _happy_timer: float = 0.0
var _blink_timer: float = 2.5
var _is_blinking: bool = false
var _prev_vel: Vector2 = Vector2.ZERO
var _mood: String = "idle"

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D


func setup(p_tier: int, from_merge: bool = false, p_hp: int = 2) -> void:
	is_earth = (p_tier == EARTH_TIER)
	is_meteorite = (p_tier == METEORITE_TIER)
	if is_earth:
		tier = EARTH_TIER
		radius = EARTH_RADIUS
		mass = 2.4
	elif is_meteorite:
		tier = METEORITE_TIER
		radius = METEORITE_RADIUS
		mass = 4.2
		meteorite_max_hp = maxi(1, p_hp)
		meteorite_hp = meteorite_max_hp
	else:
		tier = clampi(p_tier, 0, BallData.TIERS.size() - 1)
		var data := BallData.get_tier(tier)
		radius = data["radius"]
		mass = maxf(1.0, (radius / 18.0) * (radius / 18.0))

	if _collision_shape and _collision_shape.shape is CircleShape2D:
		(_collision_shape.shape as CircleShape2D).radius = radius

	if from_merge:
		grace_timer = 0.6
		_happy_timer = 0.70
		_play_pop_tween()
	else:
		grace_timer = 1.25
		_happy_timer = 0.0
		_visual_scale = 1.0
	queue_redraw()


func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 6
	_blink_timer = randf_range(1.4, 4.2)
	# Clone the shared CircleShape2D so each tier has its own radius.
	if _collision_shape and _collision_shape.shape:
		_collision_shape.shape = _collision_shape.shape.duplicate()
	body_entered.connect(_on_body_entered)
	setup(tier, false)


func _physics_process(delta: float) -> void:
	if grace_timer > 0.0:
		grace_timer = maxf(0.0, grace_timer - delta)
	if _wince_timer > 0.0:
		_wince_timer = maxf(0.0, _wince_timer - delta)
	if _happy_timer > 0.0:
		_happy_timer = maxf(0.0, _happy_timer - delta)

	# Hard impact triggers a brief wince and soft squash-and-stretch
	var delta_v := (linear_velocity - _prev_vel).length()
	if delta_v > 270.0 and _happy_timer <= 0.0:
		_wince_timer = 0.24
		_squash = Vector2(1.12, 0.88)
	_prev_vel = linear_velocity
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 14.0))

	# Natural eye blink timer
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		if _is_blinking:
			_is_blinking = false
			_blink_timer = randf_range(2.2, 4.8)
		else:
			_is_blinking = true
			_blink_timer = 0.12

	# Determine current emotional state
	var next_mood := "idle"
	if _happy_timer > 0.0:
		next_mood = "happy"
	elif _wince_timer > 0.0:
		next_mood = "wince"
	elif grace_timer <= 0.0 and (global_position.y - radius) < (DANGER_Y + 34.0):
		next_mood = "panic"
	elif linear_velocity.y > 165.0:
		next_mood = "falling"

	_mood = next_mood
	queue_redraw()


func take_crack_damage() -> bool:
	if not is_meteorite or merging:
		return false
	meteorite_hp -= 1
	_squash = Vector2(1.16, 0.84)
	queue_redraw()
	if meteorite_hp <= 0:
		merging = true
		queue_free()
		return true
	return false


func _draw() -> void:
	# Planet surface rotates naturally with physics while face & tier number stay upright and legible.
	draw_set_transform(Vector2.ZERO, 0.0, _squash)
	if is_meteorite:
		BallData.draw_meteorite(self, Vector2.ZERO, radius, meteorite_hp, meteorite_max_hp, _visual_scale)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	elif is_earth:
		BallData.draw_earth_body(self, Vector2.ZERO, radius, _visual_scale)
	else:
		BallData.draw_orb_body(self, Vector2.ZERO, tier, _visual_scale)

	draw_set_transform(Vector2.ZERO, -rotation, _squash)
	var look_dir := (linear_velocity / 260.0) if linear_velocity.length() > 30.0 else Vector2.ZERO
	if is_earth:
		BallData.draw_earth_overlay(self, Vector2.ZERO, radius, _visual_scale, _mood, look_dir, _is_blinking)
	else:
		BallData.draw_orb_face_and_label(self, Vector2.ZERO, tier, _visual_scale, true, _mood, look_dir, _is_blinking)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _play_pop_tween() -> void:
	_visual_scale = 0.45
	var tween := create_tween()
	tween.tween_method(_set_visual_scale, 0.45, 1.14, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_visual_scale, 1.14, 1.0, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_visual_scale(val: float) -> void:
	_visual_scale = val
	queue_redraw()


func _on_body_entered(other: Node) -> void:
	if merging or not is_instance_valid(other):
		return
	if other is Hurdle:
		var h := other as Hurdle
		if h.trigger_bouncy_hit():
			bumper_hit.emit(h.global_position, 15)
		return
	if not (other is Ball):
		return
	var other_ball := other as Ball
	if other_ball.merging or is_meteorite or other_ball.is_meteorite:
		return

	# Special Earth wildcard: doubles any planet it touches (or triggers Big Bang on 1024!)
	if is_earth or other_ball.is_earth:
		if get_instance_id() > other_ball.get_instance_id():
			return
		merging = true
		other_ball.merging = true
		var target_ball := other_ball if is_earth else self
		if target_ball.is_earth:
			# Two Earths touching fuse cleanly into an Ice Giant (32)
			var mid := (global_position + other_ball.global_position) * 0.5
			merged.emit(4, mid, 32, true)
		else:
			var next_t := target_ball.tier + 1
			var pts: int = BallData.get_tier(mini(next_t, BallData.TIERS.size() - 1))["points"]
			if next_t >= BallData.TIERS.size():
				pts = 2048
			merged.emit(next_t, target_ball.global_position, pts, true)
		other_ball.queue_free()
		queue_free()
		return

	if other_ball.tier != tier:
		return
	# Canonical tie-breaker ensures only one of the two colliding balls triggers the merge.
	if get_instance_id() > other_ball.get_instance_id():
		return

	merging = true
	other_ball.merging = true

	var midpoint := (global_position + other_ball.global_position) * 0.5
	var next_tier := tier + 1
	var points: int = BallData.get_tier(mini(next_tier, BallData.TIERS.size() - 1))["points"]
	if next_tier >= BallData.TIERS.size():
		points = 2048 # Max-tier clear bonus

	merged.emit(next_tier, midpoint, points, false)
	other_ball.queue_free()
	queue_free()
