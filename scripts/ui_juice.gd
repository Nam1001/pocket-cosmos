class_name UIJuice
extends RefCounted

## Arcade game UI/UX juice: chunky 3D bevel buttons, smooth color/scale hover,
## tactile press squish, breathing CTA pulse, and smooth screen/modal transitions.

static func style_button(
	btn: Button,
	base_col: Color,
	corner_radius: int = 14,
	on_tap: Callable = Callable(),
	bevel: int = 5
) -> void:
	if btn == null:
		return

	var normal_sb := _make_3d_box(base_col, corner_radius, bevel, 0)
	var hover_sb := _make_3d_box(base_col.lightened(0.14), corner_radius, bevel, 0, base_col.lightened(0.55))
	var pressed_sb := _make_3d_box(base_col.darkened(0.08), corner_radius, maxi(1, bevel - 3), bevel - 1)
	var disabled_sb := _make_3d_box(Color(0.10, 0.13, 0.22, 0.55), corner_radius, 2, 0, Color(0.28, 0.34, 0.48, 0.25))

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	# Avoid connecting duplicate signal listeners if called multiple times on the same button.
	if btn.has_meta(&"juicy"):
		return
	btn.set_meta(&"juicy", true)
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func(): btn.pivot_offset = btn.size * 0.5)

	btn.mouse_entered.connect(func():
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		_tween_scale(btn, Vector2(1.045, 1.045), 0.12)
	)
	btn.mouse_exited.connect(func():
		btn.pivot_offset = btn.size * 0.5
		_tween_scale(btn, Vector2.ONE, 0.14)
	)
	btn.button_down.connect(func():
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		_tween_scale(btn, Vector2(0.94, 0.92), 0.06)
		if on_tap.is_valid():
			on_tap.call()
	)
	btn.button_up.connect(func():
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		var target := Vector2(1.045, 1.045) if btn.is_hovered() else Vector2.ONE
		_tween_scale(btn, target, 0.12)
	)


static func pulse_cta(btn: Button) -> void:
	if btn == null or btn.has_meta(&"pulsing"):
		return
	btn.set_meta(&"pulsing", true)
	btn.pivot_offset = btn.size * 0.5
	var loop_tween := btn.create_tween().set_loops()
	loop_tween.tween_property(btn, "scale", Vector2(1.028, 1.028), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	loop_tween.tween_property(btn, "scale", Vector2.ONE, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func pop_in(ctrl: Control, from_scale: float = 0.88) -> void:
	if ctrl == null:
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.scale = Vector2(from_scale, from_scale)
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween().set_parallel(true)
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func fade_in_screen(ctrl: Control) -> void:
	if ctrl == null:
		return
	ctrl.modulate.a = 0.0
	var tw := ctrl.create_tween()
	tw.tween_property(ctrl, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _tween_scale(ctrl: Control, target: Vector2, dur: float) -> void:
	if ctrl.has_meta(&"scale_tw"):
		var old_tw: Tween = ctrl.get_meta(&"scale_tw")
		if old_tw and old_tw.is_running():
			old_tw.kill()
	var tw := ctrl.create_tween()
	tw.tween_property(ctrl, "scale", target, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ctrl.set_meta(&"scale_tw", tw)


static func _make_3d_box(
	bg: Color,
	radius: int,
	bottom_bevel: int,
	top_push: int,
	rim_override: Color = Color(-1, -1, -1, -1)
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = bottom_bevel
	sb.border_color = rim_override if rim_override.r >= 0.0 else bg.darkened(0.40)
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 4 if bottom_bevel >= 4 else 1
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_top = 4 + top_push
	sb.content_margin_bottom = 4
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	return sb
