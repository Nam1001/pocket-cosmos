class_name MergeFX
extends Node2D

var _color: Color = Color.WHITE
var _max_radius: float = 40.0
var _progress: float = 0.0
var _text: String = ""


func setup(p_pos: Vector2, p_color: Color, p_radius: float, p_points: int) -> void:
	global_position = p_pos
	_color = p_color
	_max_radius = p_radius * 1.45
	_text = ("+%d" % p_points) if p_points > 0 else ""

	var tween := create_tween()
	tween.tween_method(_set_progress, 0.0, 1.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)


func _set_progress(v: float) -> void:
	_progress = v
	queue_redraw()


func _draw() -> void:
	var alpha := 1.0 - _progress
	var r := lerpf(_max_radius * 0.35, _max_radius, _progress)
	var ring_col := Color(_color.r, _color.g, _color.b, alpha * 0.85)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, ring_col, 4.0 * alpha + 1.0, true)

	var font := ThemeDB.fallback_font
	if font and _text != "":
		var pos := Vector2(-18.0, -_max_radius * 0.35 - _progress * 26.0)
		draw_string(font, pos, _text, HORIZONTAL_ALIGNMENT_CENTER, 40, 18, Color(1, 1, 1, alpha))
