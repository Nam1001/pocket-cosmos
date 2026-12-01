extends Node2D

const BALL_SCENE: PackedScene = preload("res://scenes/ball.tscn")
const SAVE_PATH := "user://save.cfg"

const VIEW_CENTER_X := 270.0
const JAR_TOP := 204.0
const JAR_BOTTOM := 834.0
const DANGER_Y := 234.0
const SPAWN_Y := 152.0
const DROP_COOLDOWN := 0.40
const OVERFLOW_LIMIT := 2.0
const BUMPER_RADIUS := 16.0
const MILESTONE_MIN_TIER := 6
const EARTH_STARTING_CHARGES := 3
const EARTH_WALLET_CAP := 5
const EARTH_MAX_AD_REFILLS_ENDLESS := 1

enum PlayMode { STAGE, ENDLESS }
enum Screen { HOME, STAGES, GAMEPLAY }

var screen: int = Screen.HOME
var mode: int = PlayMode.STAGE
var current_stage_idx: int = 0
var unlocked_stage_idx: int = 0
var completed_stages: Dictionary = {}

var jar_width: float = 420.0
var jar_left: float = 60.0
var jar_right: float = 480.0
var active_bumpers: Array = []
var _active_gravity_scale: float = 1.0

var score: int = 0
var endless_best: int = 0
var _run_start_best: int = 0
var _announced_best_midrun: bool = false
var _milestones_seen: Dictionary = {}

var drops_used: int = 0
var stage_goal_progress: int = 0
var sweep_charges: int = 1
var earth_charges: int = EARTH_STARTING_CHARGES
var _earth_armed: bool = false
var _stashed_tier: int = 0
var _earth_ad_refills_this_run: int = 0
var _earth_last_daily_date: String = ""
var _pending_daily_earth_toast: bool = false
var _endless_next_milestone_tier: int = 4
var _revive_used_this_run: bool = false
var _drop_chain_count: int = 0
var _last_drop_settle_timer: float = -1.0

var current_tier: int = 0
var next_tier: int = 0
var aim_x: float = VIEW_CENTER_X
var cooldown_timer: float = 0.0
var overflow_timer: float = 0.0
var round_ended: bool = false
var paused: bool = false
var _dev_unlock_all: bool = false
var _pointer_down: bool = false
var _shake_amount: float = 0.0
var _toast_tween: Tween

var _sfx: SoundFX
var _cam: Camera2D
var _active_theme: Dictionary = StagesData.get_theme_for_stage(0)

@onready var _space_bg: SpaceBG = $SpaceBG
@onready var _world: Node2D = $World
@onready var _walls_body: StaticBody2D = $World/Walls
@onready var _left_wall: CollisionShape2D = $World/Walls/LeftWall
@onready var _right_wall: CollisionShape2D = $World/Walls/RightWall
@onready var _floor_wall: CollisionShape2D = $World/Walls/FloorWall
@onready var _bumpers_root: Node2D = $World/Bumpers
@onready var _balls_root: Node2D = $World/Balls
@onready var _fx_root: Node2D = $World/FX

# Screen 1: Home
@onready var _home_screen: Control = $HUD/HUDRoot/HomeScreen
@onready var _home_hero_box: Control = $HUD/HUDRoot/HomeScreen/HeroBox
@onready var _home_best_pill: Label = $HUD/HUDRoot/HomeScreen/TopPills/HomeBestPill
@onready var _home_play_btn: Button = $HUD/HUDRoot/HomeScreen/BottomActions/HomePlayBtn
@onready var _home_goal_hint: Label = $HUD/HUDRoot/HomeScreen/BottomActions/HomeGoalHint
@onready var _home_stages_btn: Button = $HUD/HUDRoot/HomeScreen/BottomActions/ModeRow/HomeStagesBtn
@onready var _home_endless_btn: Button = $HUD/HUDRoot/HomeScreen/BottomActions/ModeRow/HomeEndlessBtn
@onready var _home_music_btn: Button = $HUD/HUDRoot/HomeScreen/BottomActions/AudioRow/HomeMusicBtn
@onready var _home_sfx_btn: Button = $HUD/HUDRoot/HomeScreen/BottomActions/AudioRow/HomeSfxBtn
@onready var _home_guide_btn: Button = $HUD/HUDRoot/HomeScreen/BottomActions/AudioRow/HomeGuideBtn

# Screen 2: Cosmic Sectors
@onready var _stages_screen: Control = $HUD/HUDRoot/StagesScreen
@onready var _back_home_btn: Button = $HUD/HUDRoot/StagesScreen/VBox/Header/BackHomeBtn
@onready var _stars_count: Label = $HUD/HUDRoot/StagesScreen/VBox/Header/StarsCount
@onready var _sectors_list: VBoxContainer = $HUD/HUDRoot/StagesScreen/VBox/SectorsScroll/SectorsList
@onready var _stages_endless_btn: Button = $HUD/HUDRoot/StagesScreen/VBox/StagesEndlessBtn

# Screen 3: Gameplay HUD
@onready var _gameplay_hud: Control = $HUD/HUDRoot/GameplayHUD
@onready var _score_value: Label = $HUD/HUDRoot/GameplayHUD/TopBar/ScoreCard/Margin/VBox/ScoreValue
@onready var _best_value: Label = $HUD/HUDRoot/GameplayHUD/TopBar/ScoreCard/Margin/VBox/BestValue
@onready var _target_icon: Control = $HUD/HUDRoot/GameplayHUD/TopBar/GoalCard/Margin/HBox/TargetIcon
@onready var _mode_label: Label = $HUD/HUDRoot/GameplayHUD/TopBar/GoalCard/Margin/HBox/VBox/ModeLabel
@onready var _goal_text: Label = $HUD/HUDRoot/GameplayHUD/TopBar/GoalCard/Margin/HBox/VBox/GoalText
@onready var _sub_goal_text: Label = $HUD/HUDRoot/GameplayHUD/TopBar/GoalCard/Margin/HBox/VBox/SubGoalText
@onready var _next_preview: Control = $HUD/HUDRoot/GameplayHUD/TopBar/NextCard/Margin/VBox/NextPreview
@onready var _pause_btn: Button = $HUD/HUDRoot/GameplayHUD/TopBar/ButtonsBox/PauseButton
@onready var _mute_btn: Button = $HUD/HUDRoot/GameplayHUD/TopBar/ButtonsBox/MuteButton
@onready var _banner_toast: Label = $HUD/HUDRoot/GameplayHUD/BannerToast
@onready var _evo_draw: Control = $HUD/HUDRoot/GameplayHUD/EvolutionBar/EvolutionDraw
@onready var _sweep_btn: Button = $HUD/HUDRoot/GameplayHUD/SweepBtn
@onready var _earth_btn: Button = $HUD/HUDRoot/GameplayHUD/EarthBtn

# Pause Overlay
@onready var _pause_panel: Control = $HUD/PausePanel
@onready var _pause_box: Control = $HUD/PausePanel/PanelBox
@onready var _resume_btn: Button = $HUD/PausePanel/PanelBox/VBox/ResumeBtn
@onready var _restart_btn: Button = $HUD/PausePanel/PanelBox/VBox/RestartBtn
@onready var _pause_music_btn: Button = $HUD/PausePanel/PanelBox/VBox/AudioRow/PauseMusicBtn
@onready var _pause_sfx_btn: Button = $HUD/PausePanel/PanelBox/VBox/AudioRow/PauseSfxBtn
@onready var _pause_stages_btn: Button = $HUD/PausePanel/PanelBox/VBox/PauseStagesBtn
@onready var _pause_guide_btn: Button = $HUD/PausePanel/PanelBox/VBox/PauseGuideBtn
@onready var _pause_home_btn: Button = $HUD/PausePanel/PanelBox/VBox/PauseHomeBtn

# Instruction Guide Modal
@onready var _guide_panel: Control = $HUD/GuidePanel
@onready var _guide_box: Control = $HUD/GuidePanel/PanelBox
@onready var _guide_close_btn: Button = $HUD/GuidePanel/PanelBox/VBox/GuideCloseBtn

# Screen 4: Result Modal
@onready var _result_panel: Control = $HUD/ResultPanel
@onready var _result_box: Control = $HUD/ResultPanel/PanelBox
@onready var _result_title: Label = $HUD/ResultPanel/PanelBox/VBox/Title
@onready var _result_best_badge: Label = $HUD/ResultPanel/PanelBox/VBox/BestBadge
@onready var _result_summary: Label = $HUD/ResultPanel/PanelBox/VBox/Summary
@onready var _result_primary_btn: Button = $HUD/ResultPanel/PanelBox/VBox/PrimaryBtn
@onready var _result_secondary_btn: Button = $HUD/ResultPanel/PanelBox/VBox/SecondaryBtn
@onready var _result_home_btn: Button = $HUD/ResultPanel/PanelBox/VBox/HomeBtn
@onready var _end_fx_root: Node2D = $HUD/ResultPanel/EndFX

# AdMob Rewarded Ad Controller
var _ads: Node  # ad_controller.gd instance


func _ready() -> void:
	randomize()
	_space_bg.z_index = -10

	_cam = Camera2D.new()
	_cam.position = Vector2(VIEW_CENTER_X, 480.0)
	add_child(_cam)
	_cam.make_current()

	_sfx = SoundFX.new()
	_sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sfx)

	# Initialize AdMob Rewarded Ad Controller
	var AdController := load("res://scripts/ad_controller.gd")
	_ads = AdController.new()
	_ads.name = "AdController"
	add_child(_ads)
	_ads.rewarded_ad_earned.connect(_on_ad_reward_earned)
	_ads.rewarded_ad_ready.connect(func():
		if screen == Screen.GAMEPLAY:
			_update_hud()
	)

	_load_save()
	_apply_arcade_ux()
	_sync_audio_buttons()

	_next_preview.draw.connect(_on_next_preview_draw)
	_target_icon.draw.connect(_on_target_icon_draw)
	_evo_draw.draw.connect(_on_evolution_draw)

	# Home buttons
	_home_play_btn.pressed.connect(func(): _start_stage(unlocked_stage_idx))
	_home_stages_btn.pressed.connect(func(): _show_screen(Screen.STAGES))
	_home_endless_btn.pressed.connect(_start_endless)
	_home_music_btn.pressed.connect(_toggle_music)
	_home_sfx_btn.pressed.connect(_toggle_sfx)
	_home_guide_btn.pressed.connect(_open_guide)

	# Stages screen buttons
	_back_home_btn.pressed.connect(func(): _show_screen(Screen.HOME))
	_stages_endless_btn.pressed.connect(_start_endless)

	# Gameplay & Pause buttons
	_pause_btn.pressed.connect(func(): _set_paused(true))
	_mute_btn.pressed.connect(_toggle_sfx)
	_sweep_btn.pressed.connect(_use_sweep_powerup)
	_earth_btn.pressed.connect(_use_or_cancel_earth)
	_resume_btn.pressed.connect(func(): _set_paused(false))
	_restart_btn.pressed.connect(_restart_current_run)
	_pause_music_btn.pressed.connect(_toggle_music)
	_pause_sfx_btn.pressed.connect(_toggle_sfx)
	_pause_stages_btn.pressed.connect(func():
		_set_paused(false)
		_show_screen(Screen.STAGES)
	)
	_pause_guide_btn.pressed.connect(_open_guide)
	_pause_home_btn.pressed.connect(func():
		_set_paused(false)
		_show_screen(Screen.HOME)
	)
	_guide_close_btn.pressed.connect(func(): _guide_panel.visible = false)

	# Result modal buttons
	_result_secondary_btn.pressed.connect(func():
		_result_panel.visible = false
		_show_screen(Screen.STAGES)
	)
	_result_home_btn.pressed.connect(func():
		_result_panel.visible = false
		_show_screen(Screen.HOME)
	)

	var user_args := OS.get_cmdline_user_args()
	_dev_unlock_all = user_args.has("--unlock-all")
	var start_stage_arg := 0
	for idx in range(user_args.size() - 1):
		if user_args[idx] == "--stage":
			start_stage_arg = int(user_args[idx + 1])

	if start_stage_arg >= 1 and start_stage_arg <= StagesData.stage_count():
		_dev_unlock_all = true
		_start_stage(start_stage_arg - 1)
	else:
		_show_screen(Screen.HOME)
		_sfx.play_intro_sting()
		_sfx.update_bgm(false)


func _apply_arcade_ux() -> void:
	var tap_cb := func(): _sfx.play_ui_tap()
	UIJuice.style_button(_home_play_btn, Color("#10B981"), 16, tap_cb, 6)
	UIJuice.style_button(_home_stages_btn, Color("#2563EB"), 14, tap_cb, 5)
	UIJuice.style_button(_home_endless_btn, Color("#D97706"), 14, tap_cb, 5)
	UIJuice.style_button(_home_music_btn, Color("#263554"), 12, tap_cb, 4)
	UIJuice.style_button(_home_sfx_btn, Color("#263554"), 12, tap_cb, 4)
	UIJuice.style_button(_home_guide_btn, Color("#0284C7"), 12, tap_cb, 4)

	UIJuice.style_button(_back_home_btn, Color("#263554"), 12, tap_cb, 4)
	UIJuice.style_button(_stages_endless_btn, Color("#D97706"), 14, tap_cb, 5)

	UIJuice.style_button(_pause_btn, Color("#263554"), 10, tap_cb, 4)
	UIJuice.style_button(_mute_btn, Color("#263554"), 10, tap_cb, 4)
	UIJuice.style_button(_sweep_btn, Color("#0891B2"), 12, tap_cb, 4)
	UIJuice.style_button(_earth_btn, Color("#2563EB"), 12, tap_cb, 4)

	UIJuice.style_button(_resume_btn, Color("#10B981"), 14, tap_cb, 5)
	UIJuice.style_button(_restart_btn, Color("#2563EB"), 14, tap_cb, 5)
	UIJuice.style_button(_pause_music_btn, Color("#263554"), 12, tap_cb, 4)
	UIJuice.style_button(_pause_sfx_btn, Color("#263554"), 12, tap_cb, 4)
	UIJuice.style_button(_pause_stages_btn, Color("#263554"), 12, tap_cb, 4)
	UIJuice.style_button(_pause_guide_btn, Color("#0284C7"), 12, tap_cb, 4)
	UIJuice.style_button(_pause_home_btn, Color("#1E293B"), 12, tap_cb, 3)

	UIJuice.style_button(_guide_close_btn, Color("#10B981"), 14, tap_cb, 5)

	UIJuice.style_button(_result_primary_btn, Color("#10B981"), 14, tap_cb, 5)
	UIJuice.style_button(_result_secondary_btn, Color("#2563EB"), 14, tap_cb, 5)
	UIJuice.style_button(_result_home_btn, Color("#1E293B"), 12, tap_cb, 3)


func _open_guide() -> void:
	_guide_panel.visible = true
	UIJuice.pop_in(_guide_box, 0.88)


func _show_screen(target: int) -> void:
	screen = target
	paused = false
	get_tree().paused = false
	_pause_panel.visible = false
	_result_panel.visible = false
	_guide_panel.visible = false

	_home_screen.visible = target == Screen.HOME
	_stages_screen.visible = target == Screen.STAGES
	_gameplay_hud.visible = target == Screen.GAMEPLAY
	_world.visible = target == Screen.GAMEPLAY
	_space_bg.show_home_planets = target == Screen.HOME

	if target == Screen.HOME:
		UIJuice.fade_in_screen(_home_screen)
		UIJuice.pop_in(_home_hero_box, 0.90)
	elif target == Screen.STAGES:
		UIJuice.fade_in_screen(_stages_screen)
	elif target == Screen.GAMEPLAY:
		UIJuice.fade_in_screen(_gameplay_hud)

	if target != Screen.GAMEPLAY:
		_active_theme = StagesData.get_theme_for_stage(0)
		_space_bg.set_theme(_active_theme)
		_refresh_home_and_stages()
	_sfx.update_bgm(target == Screen.GAMEPLAY)
	queue_redraw()


func _format_stage_goal(st: Dictionary) -> String:
	var extras: Array[String] = []
	if st["max_drops"] > 0:
		extras.append("%d Drops" % st["max_drops"])
	if float(st["gravity_scale"]) < 0.9:
		extras.append("Low-G")
	elif float(st["gravity_scale"]) > 1.1:
		extras.append("Hyper-G")
	if float(st["wall_bounce"]) > 0.5:
		extras.append("Pinball Walls")
	var suffix := (" • " + ", ".join(extras)) if not extras.is_empty() else ""

	if st["goal_type"] == "score":
		return "Goal: Score %d%s" % [st["target_score"], suffix]
	if st["goal_type"] == "shatter":
		return "Goal: Shatter %d ☄️ Meteorites%s" % [st["target_count"], suffix]
	var t_data := BallData.get_tier(st["target_tier"])
	return "Goal: Make %d × %s (%s)%s" % [st["target_count"], t_data["label"], t_data["name"], suffix]


func _refresh_home_and_stages() -> void:
	var st := StagesData.get_stage(unlocked_stage_idx)
	_home_best_pill.text = "BEST %d" % endless_best
	_home_play_btn.text = "PLAY STAGE %d • %s" % [st["id"], st["title"].to_upper()]
	_home_goal_hint.text = _format_stage_goal(st)
	_home_endless_btn.text = "ENDLESS 🌍 (%d)" % endless_best if endless_best > 0 else "ENDLESS 🌍"
	_stages_endless_btn.text = "ENDLESS MODE 🌍  •  BEST %d" % endless_best
	_stars_count.text = "%d / %d ★" % [completed_stages.size(), StagesData.stage_count()]
	_rebuild_sector_grids()


func _rebuild_sector_grids() -> void:
	for child in _sectors_list.get_children():
		child.queue_free()

	var total_stages := StagesData.stage_count()
	var sector_count := StagesData.SECTOR_THEMES.size()
	for sec in range(sector_count):
		var theme: Dictionary = StagesData.SECTOR_THEMES[sec]
		var accent: Color = theme["accent"]

		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color(theme["jar_fill"].r, theme["jar_fill"].g, theme["jar_fill"].b, 0.85)
		card_sb.border_color = Color(accent.r, accent.g, accent.b, 0.45)
		card_sb.set_border_width_all(1)
		card_sb.set_corner_radius_all(14)
		card.add_theme_stylebox_override("panel", card_sb)

		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_PASS
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_bottom", 10)
		card.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_PASS
		vbox.add_theme_constant_override("separation", 8)
		margin.add_child(vbox)

		var header := HBoxContainer.new()
		header.mouse_filter = Control.MOUSE_FILTER_PASS
		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.text = "Sector %d • %s" % [sec + 1, theme["name"]]
		title_lbl.add_theme_color_override("font_color", accent)
		title_lbl.add_theme_font_size_override("font_size", 14)
		var sub_lbl := Label.new()
		sub_lbl.text = theme["sub"]
		sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.94, 0.85))
		sub_lbl.add_theme_font_size_override("font_size", 11)
		header.add_child(title_lbl)
		header.add_child(sub_lbl)
		vbox.add_child(header)

		var grid := GridContainer.new()
		grid.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		vbox.add_child(grid)

		for offset in range(5):
			var i := sec * 5 + offset
			if i >= total_stages:
				break
			var st := StagesData.get_stage(i)
			var btn := Button.new()
			btn.mouse_filter = Control.MOUSE_FILTER_PASS
			btn.custom_minimum_size = Vector2(0, 54)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var unlocked := _dev_unlock_all or i <= unlocked_stage_idx
			var done := completed_stages.has(i)
			btn.disabled = not unlocked
			var tag: String = st["tag"]
			btn.text = ("%d ★\n%s" % [st["id"], tag]) if done else ("%d\n%s" % [st["id"], tag])
			btn.add_theme_font_size_override("font_size", 11)

			var btn_col := Color("#0D9488") if done else accent.darkened(0.22)
			UIJuice.style_button(btn, btn_col, 11, func(): _sfx.play_ui_tap(), 4)
			var idx := i
			btn.pressed.connect(func(): _start_stage(idx))
			grid.add_child(btn)

		_sectors_list.add_child(card)


func _start_stage(stage_idx: int) -> void:
	mode = PlayMode.STAGE
	current_stage_idx = clampi(stage_idx, 0, StagesData.stage_count() - 1)
	_active_theme = StagesData.get_theme_for_stage(current_stage_idx)
	_space_bg.set_theme(_active_theme)
	var st := StagesData.get_stage(current_stage_idx)
	_active_gravity_scale = float(st["gravity_scale"])
	_configure_chamber(st["jar_width"], st["hurdles"], float(st["wall_bounce"]))
	_show_screen(Screen.GAMEPLAY)
	_reset_round()
	var msg := _format_stage_goal(st).to_upper()
	if _pending_daily_earth_toast:
		_pending_daily_earth_toast = false
		msg = "DAILY 3 EARTHS 🌍  •  " + msg
	var tint: Color = Color("#FFE66D") if st["goal_type"] == "score" else (Color("#FB923C") if st["goal_type"] == "shatter" else BallData.get_tier(st["target_tier"])["accent"])
	_show_banner_toast(msg, tint, 2.1)


func _start_endless() -> void:
	mode = PlayMode.ENDLESS
	_active_theme = StagesData.get_theme_for_stage(0)
	_space_bg.set_theme(_active_theme)
	_active_gravity_scale = 1.0
	_configure_chamber(420.0, [], 0.25)
	_show_screen(Screen.GAMEPLAY)
	_reset_round()
	if _pending_daily_earth_toast:
		_pending_daily_earth_toast = false
		_show_banner_toast("DAILY REFILL: 3 EARTHS! 🌍", Color("#38BDF8"), 1.8)


func _restart_current_run() -> void:
	_set_paused(false)
	if mode == PlayMode.STAGE:
		_start_stage(current_stage_idx)
	else:
		_start_endless()


func _set_paused(p_paused: bool) -> void:
	if screen != Screen.GAMEPLAY or round_ended:
		return
	paused = p_paused
	get_tree().paused = paused
	_pause_panel.visible = paused
	if paused:
		UIJuice.pop_in(_pause_box, 0.86)


func _configure_chamber(p_width: float, p_hurdles: Array, p_wall_bounce: float = 0.25) -> void:
	jar_width = p_width
	jar_left = VIEW_CENTER_X - jar_width * 0.5
	jar_right = VIEW_CENTER_X + jar_width * 0.5
	_left_wall.position = Vector2(jar_left - 20.0, 490.0)
	_right_wall.position = Vector2(jar_right + 20.0, 490.0)
	_floor_wall.position = Vector2(VIEW_CENTER_X, JAR_BOTTOM + 24.0)

	var wall_mat := PhysicsMaterial.new()
	wall_mat.friction = 0.25
	wall_mat.bounce = p_wall_bounce
	_walls_body.physics_material_override = wall_mat

	for child in _bumpers_root.get_children():
		child.queue_free()
	active_bumpers = p_hurdles.duplicate()

	for spec in active_bumpers:
		var h := Hurdle.new()
		h.setup(spec, _active_theme["rim_inner"])
		_bumpers_root.add_child(h)


func _reset_round() -> void:
	for child in _balls_root.get_children():
		child.queue_free()
	for child in _fx_root.get_children():
		child.queue_free()
	for child in _end_fx_root.get_children():
		child.queue_free()

	score = 0
	drops_used = 0
	stage_goal_progress = 0
	sweep_charges = 1
	_earth_armed = false
	_stashed_tier = 0
	_earth_ad_refills_this_run = 0
	_endless_next_milestone_tier = 4
	_revive_used_this_run = false
	_drop_chain_count = 0
	_last_drop_settle_timer = -1.0
	_run_start_best = endless_best
	_announced_best_midrun = false
	_milestones_seen.clear()
	overflow_timer = 0.0
	cooldown_timer = 0.16
	round_ended = false
	paused = false
	_pointer_down = false
	_shake_amount = 0.0

	current_tier = BallData.pick_random_spawn_tier()
	next_tier = BallData.pick_random_spawn_tier()
	aim_x = VIEW_CENTER_X
	_clamp_aim_x()

	_result_panel.visible = false
	_pause_panel.visible = false
	_banner_toast.visible = false

	if mode == PlayMode.STAGE:
		var st := StagesData.get_stage(current_stage_idx)
		for s in st["seed"]:
			_spawn_ball(int(s["tier"]), s["pos"], false, 2, 2.5)
		for m in st["meteorites"]:
			_spawn_ball(Ball.METEORITE_TIER, m["pos"], false, int(m["hp"]), 2.5)

	_update_hud()
	queue_redraw()


func _process(delta: float) -> void:
	if _shake_amount > 0.0:
		_shake_amount = maxf(0.0, _shake_amount - delta * 18.0)
		_cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_amount
	elif _cam.offset != Vector2.ZERO:
		_cam.offset = Vector2.ZERO

	if screen != Screen.GAMEPLAY or round_ended or paused:
		return

	if cooldown_timer > 0.0:
		cooldown_timer = maxf(0.0, cooldown_timer - delta)
		queue_redraw()
	elif _earth_armed:
		queue_redraw()

	if _last_drop_settle_timer > 0.0:
		_last_drop_settle_timer -= delta
		if _last_drop_settle_timer <= 0.0 and not round_ended:
			_finish_round_loss("OUT OF DROPS!")
			return

	_check_overflow(delta)


func _unhandled_input(event: InputEvent) -> void:
	if screen != Screen.GAMEPLAY or round_ended or paused:
		return

	# Convert screen-space pointer X into world-space X so tablet/expand centering stays accurate!
	if event is InputEventMouseMotion:
		aim_x = get_global_mouse_position().x
		_clamp_aim_x()
		queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			aim_x = get_global_mouse_position().x
			_clamp_aim_x()
			queue_redraw()
			if mb.pressed:
				_pointer_down = true
			elif _pointer_down:
				_pointer_down = false
				_try_drop()


func _get_orb_radius(p_tier: int) -> float:
	if p_tier == Ball.EARTH_TIER:
		return Ball.EARTH_RADIUS
	return float(BallData.get_tier(p_tier)["radius"])


func _pick_next_queue_tier() -> int:
	return BallData.pick_random_spawn_tier()


func _clamp_aim_x() -> void:
	var r := _get_orb_radius(current_tier)
	aim_x = clampf(aim_x, jar_left + r + 4.0, jar_right - r - 4.0)


func _has_drops_remaining() -> bool:
	if mode == PlayMode.STAGE:
		var max_d: int = StagesData.get_stage(current_stage_idx)["max_drops"]
		if max_d > 0 and drops_used >= max_d:
			return false
	return true


func _can_drop() -> bool:
	if screen != Screen.GAMEPLAY or round_ended or paused or cooldown_timer > 0.0:
		return false
	return _has_drops_remaining()


func _try_drop() -> void:
	if not _can_drop():
		return

	if _earth_armed:
		_spawn_ball(Ball.EARTH_TIER, Vector2(aim_x, SPAWN_Y), false)
		_sfx.play_drop()
		earth_charges = maxi(0, earth_charges - 1)
		_earth_armed = false
		current_tier = _stashed_tier
		_drop_chain_count = 0
		cooldown_timer = DROP_COOLDOWN
		_save_save()
		_clamp_aim_x()
		_update_hud()
		queue_redraw()
		return

	_spawn_ball(current_tier, Vector2(aim_x, SPAWN_Y), false)
	_sfx.play_drop()
	drops_used += 1
	_drop_chain_count = 0
	cooldown_timer = DROP_COOLDOWN

	if mode == PlayMode.STAGE:
		var max_d: int = StagesData.get_stage(current_stage_idx)["max_drops"]
		if max_d > 0 and drops_used >= max_d:
			_last_drop_settle_timer = 1.8

	current_tier = next_tier
	next_tier = _pick_next_queue_tier()
	_clamp_aim_x()
	_update_hud()
	queue_redraw()


func _spawn_ball(p_tier: int, p_pos: Vector2, from_merge: bool, p_hp: int = 2, p_grace: float = -1.0) -> void:
	var ball := BALL_SCENE.instantiate() as Ball
	ball.global_position = p_pos
	ball.gravity_scale = _active_gravity_scale
	_balls_root.add_child(ball)
	ball.setup(p_tier, from_merge, p_hp)
	if p_grace >= 0.0:
		ball.grace_timer = p_grace
	ball.merged.connect(_on_ball_merged)
	ball.bumper_hit.connect(_on_bumper_hit)


func _on_bumper_hit(hit_pos: Vector2, bonus_points: int) -> void:
	if screen != Screen.GAMEPLAY or round_ended:
		return
	score += bonus_points
	if mode == PlayMode.ENDLESS and score > endless_best:
		endless_best = score
		_save_save()
	var fx := MergeFX.new()
	_fx_root.add_child(fx)
	fx.setup(hit_pos, Color("#FDE047"), 22.0, bonus_points)
	_sfx.play_ui_tap()
	_update_hud()
	if mode == PlayMode.STAGE:
		var st := StagesData.get_stage(current_stage_idx)
		if st["goal_type"] == "score" and score >= st["target_score"]:
			_finish_stage_win(hit_pos)


func _on_ball_merged(new_tier: int, spawn_pos: Vector2, points_earned: int, from_earth: bool) -> void:
	if screen != Screen.GAMEPLAY or round_ended:
		return

	score += points_earned
	if mode == PlayMode.ENDLESS and score > endless_best:
		endless_best = score
		_save_save()

	if _last_drop_settle_timer > 0.0:
		_last_drop_settle_timer = 1.3

	var fx_tier := mini(new_tier, BallData.TIERS.size() - 1)
	var fx_data := BallData.get_tier(fx_tier)
	var fx := MergeFX.new()
	_fx_root.add_child(fx)
	fx.setup(spawn_pos, fx_data["color"], fx_data["radius"], points_earned)
	_sfx.play_merge(new_tier)

	if from_earth:
		# Candy-Crush-style big shockwave + confetti burst when Earth triggers
		var outer_fx := MergeFX.new()
		_fx_root.add_child(outer_fx)
		outer_fx.setup(spawn_pos, Color("#38BDF8"), fx_data["radius"] * 1.65, 0)
		_spawn_confetti(_fx_root, spawn_pos, 32, 320.0)
		_sfx.play_milestone()
		_shake_amount = maxf(_shake_amount, 4.8)
	else:
		_drop_chain_count += 1
		if _drop_chain_count >= 3:
			var combo_bonus := 50 * _drop_chain_count
			score += combo_bonus
			if mode == PlayMode.ENDLESS and score > endless_best:
				endless_best = score
				_save_save()
			_sfx.play_milestone()
			_spawn_confetti(_fx_root, spawn_pos, 18, 220.0)
			_show_banner_toast("COMBO ×%d! +%d ★" % [_drop_chain_count, combo_bonus], Color("#38BDF8"), 1.2)

	if mode == PlayMode.ENDLESS and new_tier >= _endless_next_milestone_tier:
		_endless_next_milestone_tier = mini(BallData.TIERS.size() - 1, new_tier + 1)

	if new_tier >= 5:
		_shake_amount = maxf(_shake_amount, minf(5.0, 1.4 + float(new_tier - 4) * 0.6))
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(28 if (from_earth or new_tier >= 5) else 18)

	if mode == PlayMode.STAGE:
		var st := StagesData.get_stage(current_stage_idx)
		# Nearby merge shockwaves crack and shatter Cracked Meteorites
		var shock_radius: float = float(fx_data["radius"]) + 88.0
		for child in _balls_root.get_children():
			if child is Ball:
				var m := child as Ball
				if m.is_meteorite and not m.merging and m.global_position.distance_to(spawn_pos) <= shock_radius:
					var shattered := m.take_crack_damage()
					var m_fx := MergeFX.new()
					_fx_root.add_child(m_fx)
					m_fx.setup(m.global_position, Color("#FB923C"), m.radius, 150 if shattered else 0)
					if shattered:
						score += 150
						_spawn_confetti(_fx_root, m.global_position, 24, 260.0)
						_sfx.play_milestone()
						if st["goal_type"] == "shatter":
							stage_goal_progress += 1

		if st["goal_type"] == "score":
			_update_hud()
			if score >= st["target_score"]:
				_finish_stage_win(spawn_pos)
				return
		elif st["goal_type"] == "shatter":
			_update_hud()
			if stage_goal_progress >= st["target_count"]:
				_finish_stage_win(spawn_pos)
				return
		elif new_tier == st["target_tier"]:
			stage_goal_progress += 1
			_update_hud()
			if stage_goal_progress >= st["target_count"]:
				_finish_stage_win(spawn_pos)
				return

	if mode == PlayMode.ENDLESS and _run_start_best > 0 and score > _run_start_best and not _announced_best_midrun:
		_announced_best_midrun = true
		_sfx.play_new_best()
		_spawn_confetti(_fx_root, Vector2(VIEW_CENTER_X, 126.0), 30, 260.0)
		_show_banner_toast("★ NEW HIGH SCORE! ★", Color("#FFE66D"))
	elif new_tier >= BallData.TIERS.size():
		_shake_amount = 6.5
		_sfx.play_milestone()
		_spawn_confetti(_fx_root, spawn_pos, 45, 350.0)
		_show_banner_toast("BIG BANG! +%d" % points_earned, Color("#FFE66D"))
	elif new_tier >= MILESTONE_MIN_TIER and not _milestones_seen.has(new_tier):
		_milestones_seen[new_tier] = true
		_sfx.play_milestone()
		_spawn_confetti(_fx_root, spawn_pos, 26, 260.0)
		_show_banner_toast("%s (%s)!" % [fx_data["name"].to_upper(), fx_data["label"]], fx_data["accent"])

	_update_hud()
	if new_tier < BallData.TIERS.size():
		call_deferred("_spawn_ball", new_tier, spawn_pos, true)


func _finish_stage_win(spawn_pos: Vector2) -> void:
	round_ended = true
	var was_completed := completed_stages.has(current_stage_idx)
	completed_stages[current_stage_idx] = true
	if current_stage_idx + 1 > unlocked_stage_idx and current_stage_idx + 1 < StagesData.stage_count():
		unlocked_stage_idx = current_stage_idx + 1

	var st := StagesData.get_stage(current_stage_idx)
	var earned_boss_earth := false
	if int(st["id"]) % 5 == 0 and not was_completed and earth_charges < EARTH_WALLET_CAP:
		earth_charges = mini(EARTH_WALLET_CAP, earth_charges + 1)
		earned_boss_earth = true
	_save_save()

	_sfx.play_new_best()
	_spawn_confetti(_fx_root, spawn_pos, 32, 300.0)
	var center := _result_panel.size * 0.5
	_spawn_confetti(_end_fx_root, center + Vector2(-140.0, -40.0), 34, 340.0)
	_spawn_confetti(_end_fx_root, center + Vector2(140.0, -40.0), 34, 340.0)

	_result_title.text = "STAGE %d CLEAR!" % st["id"]
	_result_best_badge.visible = true
	_result_best_badge.text = "★ %s COMPLETED ★" % st["title"].to_upper()
	_result_summary.text = "Score: %d\nDrops Used: %d%s" % [score, drops_used, "\n+1 Bonus Earth 🌍!" if earned_boss_earth else ""]

	if current_stage_idx + 1 < StagesData.stage_count():
		_result_primary_btn.text = "Next Stage (%d)" % (current_stage_idx + 2)
		_rebind_result_primary(func(): _start_stage(current_stage_idx + 1))
	else:
		_result_title.text = "ALL 50 STAGES CLEARED!"
		_result_best_badge.text = "★ GALAXY MASTERED ★"
		_result_primary_btn.text = "Play Endless Mode"
		_rebind_result_primary(_start_endless)

	_result_panel.visible = true
	UIJuice.pop_in(_result_box, 0.85)
	queue_redraw()


func _finish_round_loss(reason_title: String) -> void:
	round_ended = true
	var beat_best := mode == PlayMode.ENDLESS and score > 0 and score > _run_start_best
	_result_best_badge.visible = beat_best
	_result_best_badge.text = "★ NEW HIGH SCORE ★"
	_result_title.text = "NEW RECORD!" if beat_best else reason_title

	if mode == PlayMode.ENDLESS:
		_result_summary.text = "Score: %d\nBest: %d" % [score, endless_best]
		_rebind_result_primary(_start_endless)
	else:
		var st := StagesData.get_stage(current_stage_idx)
		if st["goal_type"] == "score":
			_result_summary.text = "Score: %d / %d" % [score, st["target_score"]]
		elif st["goal_type"] == "shatter":
			_result_summary.text = "Shattered: %d/%d ☄️\nScore: %d" % [stage_goal_progress, st["target_count"], score]
		else:
			var target_lbl: String = BallData.get_tier(st["target_tier"])["label"]
			_result_summary.text = "Goal: %d/%d × %s\nScore: %d" % [stage_goal_progress, st["target_count"], target_lbl, score]
		_rebind_result_primary(func(): _start_stage(current_stage_idx))

	_result_primary_btn.text = "Play Again"
	# Show Revive Ad button only if not already used this run and ad is ready
	if not _revive_used_this_run and _ads and _ads.is_ad_ready():
		_result_secondary_btn.text = "▶ REVIVE (AD)"
		_result_secondary_btn.visible = true
		for conn in _result_secondary_btn.pressed.get_connections():
			_result_secondary_btn.pressed.disconnect(conn["callable"])
		_result_secondary_btn.pressed.connect(func():
			_ads.show_rewarded("revive")
		)
	else:
		_result_secondary_btn.text = "Stages"
		for conn in _result_secondary_btn.pressed.get_connections():
			_result_secondary_btn.pressed.disconnect(conn["callable"])
		_result_secondary_btn.pressed.connect(func():
			_result_panel.visible = false
			_show_screen(Screen.STAGES)
		)
	_result_panel.visible = true
	UIJuice.pop_in(_result_box, 0.85)

	if beat_best:
		_sfx.play_new_best()
		var center := _result_panel.size * 0.5
		_spawn_confetti(_end_fx_root, center + Vector2(-140.0, -40.0), 34, 340.0)
		_spawn_confetti(_end_fx_root, center + Vector2(140.0, -40.0), 34, 340.0)
	else:
		_sfx.play_game_over()
	queue_redraw()


func _rebind_result_primary(cb: Callable) -> void:
	for conn in _result_primary_btn.pressed.get_connections():
		_result_primary_btn.pressed.disconnect(conn["callable"])
	_result_primary_btn.pressed.connect(cb)


func _on_ad_reward_earned(reward_type: String) -> void:
	match reward_type:
		"sweep":
			# Grant 1 extra sweep charge from ad
			sweep_charges += 1
			_show_banner_toast("SWEEP RECHARGED! ⚡", Color("#10B981"), 1.4)
			_sfx.play_milestone()
			_update_hud()
		"earth":
			# Grant 2 Earth throws from rewarded ad
			earth_charges += 2
			if mode == PlayMode.ENDLESS:
				_earth_ad_refills_this_run += 1
			_save_save()
			_show_banner_toast("EARTHS +2! 🌍", Color("#38BDF8"), 1.5)
			_sfx.play_milestone()
			_update_hud()
		"revive":
			# Revive: clear all 2/4 orbs, reset overflow, resume play
			_revive_used_this_run = true
			round_ended = false
			overflow_timer = 0.0
			_result_panel.visible = false
			# Remove lowest-tier orbs as a mercy clear
			var cleared := 0
			for child in _balls_root.get_children():
				if child is Ball:
					var b := child as Ball
					if not b.merging and not b.is_earth and not b.is_meteorite and b.tier <= 1:
						b.merging = true
						var tween := create_tween()
						tween.tween_property(b, "scale", Vector2.ZERO, 0.18)
						tween.tween_callback(b.queue_free)
						cleared += 1
			_show_banner_toast("REVIVED! %d orbs cleared ✨" % cleared, Color("#F59E0B"), 1.6)
			_sfx.play_milestone()
			_update_hud()
			queue_redraw()


func _check_overflow(delta: float) -> void:
	var any_above := false
	for child in _balls_root.get_children():
		if not (child is Ball):
			continue
		var ball := child as Ball
		if ball.merging or ball.grace_timer > 0.0:
			continue
		if ball.global_position.y - ball.radius < DANGER_Y:
			any_above = true
			break

	if any_above:
		overflow_timer += delta
		queue_redraw()
		if overflow_timer >= OVERFLOW_LIMIT:
			_finish_round_loss("CHAMBER FULL!")
	elif overflow_timer > 0.0:
		overflow_timer = maxf(0.0, overflow_timer - delta * 2.5)
		queue_redraw()


func _update_hud() -> void:
	_score_value.text = str(score)
	_best_value.text = "BEST %d" % endless_best

	if mode == PlayMode.STAGE:
		var st := StagesData.get_stage(current_stage_idx)
		_mode_label.text = "STAGE %d/%d" % [st["id"], StagesData.stage_count()]
		if st["goal_type"] == "score":
			_goal_text.text = "%d / %d" % [score, st["target_score"]]
		elif st["goal_type"] == "shatter":
			_goal_text.text = "Shatter %d/%d" % [stage_goal_progress, st["target_count"]]
		else:
			var target_data := BallData.get_tier(st["target_tier"])
			_goal_text.text = "Make %s (%d/%d)" % [target_data["label"], stage_goal_progress, st["target_count"]]
		if st["max_drops"] > 0:
			var left: int = maxi(0, st["max_drops"] - drops_used)
			_sub_goal_text.text = "%d Drops Left" % left
			_sub_goal_text.add_theme_color_override("font_color", Color("#FF9F1C") if left <= 6 else Color(0.68, 0.76, 0.9, 1.0))
		else:
			_sub_goal_text.text = st["title"]
			_sub_goal_text.add_theme_color_override("font_color", Color(0.68, 0.76, 0.9, 1.0))
	else:
		var m_data := BallData.get_tier(_endless_next_milestone_tier)
		_mode_label.text = "ENDLESS"
		_goal_text.text = "Next: %s" % m_data["label"]
		_sub_goal_text.text = "%s • Best %d" % [m_data["name"], endless_best]
		_sub_goal_text.add_theme_color_override("font_color", Color(0.68, 0.76, 0.9, 1.0))

	_target_icon.queue_redraw()
	_next_preview.queue_redraw()
	_evo_draw.queue_redraw()
	_sweep_btn.disabled = (sweep_charges <= 0 and not (_ads and _ads.is_ad_ready())) or round_ended
	if sweep_charges > 0:
		_sweep_btn.text = "SWEEP 2·4\n(%d FREE)" % sweep_charges
	elif _ads and _ads.is_ad_ready():
		_sweep_btn.text = "SWEEP 2·4\n▶ WATCH AD"
	else:
		_sweep_btn.text = "SWEEP\n0 LEFT"
	_update_earth_button()


func _update_earth_button() -> void:
	var ad_ok: bool = _ads != null and _ads.is_ad_ready()
	var endless_capped := (mode == PlayMode.ENDLESS and _earth_ad_refills_this_run >= EARTH_MAX_AD_REFILLS_ENDLESS)
	if _earth_armed:
		_earth_btn.disabled = round_ended
		_earth_btn.text = "↩ CANCEL\nEARTH"
		UIJuice.style_button(_earth_btn, Color("#E11D48"), 12, Callable(), 4)
	elif earth_charges > 0:
		_earth_btn.disabled = round_ended or not _has_drops_remaining()
		_earth_btn.text = "🌍 EARTH\n×%d LEFT" % earth_charges
		UIJuice.style_button(_earth_btn, Color("#2563EB"), 12, Callable(), 4)
	elif not endless_capped and ad_ok:
		_earth_btn.disabled = round_ended
		_earth_btn.text = "🌍 +2\n▶ WATCH AD"
		UIJuice.style_button(_earth_btn, Color("#D97706"), 12, Callable(), 4)
	else:
		_earth_btn.disabled = true
		_earth_btn.text = "🌍 MAX\nTHIS RUN" if endless_capped else "🌍 EARTH\n0 LEFT"
		UIJuice.style_button(_earth_btn, Color("#334155"), 12, Callable(), 4)


func _use_or_cancel_earth() -> void:
	if screen != Screen.GAMEPLAY or round_ended or paused:
		return

	if _earth_armed:
		_earth_armed = false
		current_tier = _stashed_tier
		_clamp_aim_x()
		_update_hud()
		queue_redraw()
		return

	if earth_charges <= 0:
		if mode == PlayMode.ENDLESS and _earth_ad_refills_this_run >= EARTH_MAX_AD_REFILLS_ENDLESS:
			_show_banner_toast("1 EARTH AD REFILL MAX PER RUN", Color("#CBD5E1"), 1.3)
			return
		if _ads and _ads.is_ad_ready():
			_ads.show_rewarded("earth")
		else:
			_show_banner_toast("AD NOT READY YET", Color("#CBD5E1"), 1.0)
		return

	if not _has_drops_remaining():
		_show_banner_toast("NO DROPS REMAINING!", Color("#CBD5E1"), 1.0)
		return

	_stashed_tier = current_tier
	current_tier = Ball.EARTH_TIER
	_earth_armed = true
	_clamp_aim_x()
	_update_hud()
	queue_redraw()


func _use_sweep_powerup() -> void:
	if screen != Screen.GAMEPLAY or round_ended or paused:
		return
	# If no free charges left, try rewarded ad
	if sweep_charges <= 0:
		if _ads and _ads.is_ad_ready():
			_ads.show_rewarded("sweep")
		else:
			_show_banner_toast("AD NOT READY YET", Color("#CBD5E1"), 1.0)
		return

	var targets: Array[Ball] = []
	for child in _balls_root.get_children():
		if child is Ball:
			var b := child as Ball
			if not b.merging and not b.is_earth and not b.is_meteorite and b.tier <= 1:
				targets.append(b)

	if targets.is_empty():
		_show_banner_toast("NO 2 OR 4 ORBS TO SWEEP!", Color("#CBD5E1"), 1.0)
		return

	sweep_charges -= 1
	overflow_timer = 0.0
	_shake_amount = 3.2
	_sfx.play_milestone()
	for b in targets:
		b.merging = true
		var data := BallData.get_tier(b.tier)
		var fx := MergeFX.new()
		_fx_root.add_child(fx)
		fx.setup(b.global_position, data["color"], data["radius"], 0)
		_spawn_confetti(_fx_root, b.global_position, 10, 180.0)
		b.queue_free()

	_show_banner_toast("SWEPT %d TINY ORBS!" % targets.size(), Color("#38BDF8"), 1.2)
	_update_hud()
	queue_redraw()


func _draw_any_orb(canvas: CanvasItem, center: Vector2, p_tier: int, visual_scale: float) -> void:
	if p_tier == Ball.EARTH_TIER:
		BallData.draw_earth_body(canvas, center, Ball.EARTH_RADIUS, visual_scale)
		BallData.draw_earth_overlay(canvas, center, Ball.EARTH_RADIUS, visual_scale)
	else:
		BallData.draw_orb(canvas, center, p_tier, visual_scale)


func _on_target_icon_draw() -> void:
	if mode == PlayMode.STAGE:
		var st := StagesData.get_stage(current_stage_idx)
		if st["goal_type"] == "score":
			var c := _target_icon.size * 0.5
			_target_icon.draw_circle(c, 15.0, Color("#F59E0B"))
			_target_icon.draw_circle(c, 11.5, Color("#FDE047"))
			var font := ThemeDB.fallback_font
			if font:
				_target_icon.draw_string(font, c + Vector2(-5.5, 5.0), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#78350F"))
			return
		elif st["goal_type"] == "shatter":
			BallData.draw_meteorite(_target_icon, _target_icon.size * 0.5, 16.0, 1, 2, 1.0)
			return
	var target_tier: int = int(StagesData.get_stage(current_stage_idx)["target_tier"]) if mode == PlayMode.STAGE else _endless_next_milestone_tier
	var r: float = BallData.get_tier(target_tier)["radius"]
	var fit_scale := minf(0.85, 16.0 / r)
	BallData.draw_orb(_target_icon, _target_icon.size * 0.5, target_tier, fit_scale, true)


func _on_next_preview_draw() -> void:
	var center := _next_preview.size * 0.5
	var preview_r := _get_orb_radius(next_tier)
	var fit_scale := minf(0.95, 19.0 / preview_r)
	_draw_any_orb(_next_preview, center, next_tier, fit_scale)


func _on_evolution_draw() -> void:
	var w := _evo_draw.size.x
	var h := _evo_draw.size.y
	var count := BallData.TIERS.size()
	var compact := w < 340.0
	var pad_x := 17.0 if compact else 22.0
	var step := (w - pad_x * 2.0) / float(count - 1)
	var target_tier: int = int(StagesData.get_stage(current_stage_idx)["target_tier"]) if mode == PlayMode.STAGE else _endless_next_milestone_tier
	var font := ThemeDB.fallback_font

	for i in range(count):
		var cx := pad_x + float(i) * step
		var cy := h * 0.40
		var r: float = BallData.get_tier(i)["radius"]
		var target_r := (5.2 + float(i) * 0.50) if compact else (6.0 + float(i) * 0.58)
		var mini_scale := target_r / r

		if i == target_tier:
			_evo_draw.draw_circle(Vector2(cx, cy), target_r + 3.5, Color(0.35, 0.85, 1.0, 0.28))
			_evo_draw.draw_arc(Vector2(cx, cy), target_r + 3.5, 0.0, TAU, 24, Color("#38BDF8"), 1.5, true)

		BallData.draw_orb(_evo_draw, Vector2(cx, cy), i, mini_scale, false)

		if font:
			var lbl: String = BallData.get_tier(i)["label"]
			var sz := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
			var col := Color("#7DD3FC") if i == target_tier else Color(0.65, 0.73, 0.86, 0.85)
			_evo_draw.draw_string(font, Vector2(cx - sz.x * 0.5, h - 8.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


func _draw() -> void:
	if screen != Screen.GAMEPLAY:
		return

	var jar_rect := Rect2(jar_left, JAR_TOP, jar_width, JAR_BOTTOM - JAR_TOP)
	draw_rect(jar_rect, _active_theme["jar_fill"], true)

	var col_line: Color = _active_theme["guide"]
	for frac: float in [0.25, 0.5, 0.75]:
		var gx: float = jar_left + jar_width * frac
		draw_line(Vector2(gx, JAR_TOP + 8.0), Vector2(gx, JAR_BOTTOM - 8.0), col_line, 1.0)

	# Draw horizontal rail tracks behind moving hurdles so players read patrol paths instantly
	for spec in active_bumpers:
		if str(spec.get("type", "")) == "moving":
			var b_pos: Vector2 = spec["pos"]
			var amp: float = float(spec.get("amp", 0.0))
			draw_dashed_line(
				Vector2(b_pos.x - amp, b_pos.y),
				Vector2(b_pos.x + amp, b_pos.y),
				Color(0.18, 0.83, 0.75, 0.35),
				2.0,
				6.0
			)

	var warn_ratio := clampf(overflow_timer / OVERFLOW_LIMIT, 0.0, 1.0)
	var danger_col := Color(0.98, 0.32, 0.38, 0.35 + 0.65 * warn_ratio)
	var x := jar_left + 10.0
	while x < jar_right - 10.0:
		var seg_end := minf(x + 12.0, jar_right - 10.0)
		draw_line(Vector2(x, DANGER_Y), Vector2(seg_end, DANGER_Y), danger_col, 2.2)
		x += 22.0

	if warn_ratio > 0.01:
		draw_rect(Rect2(jar_left, DANGER_Y - 5.0, jar_width * warn_ratio, 3.0), Color(1.0, 0.28, 0.34, 0.95), true)

	var rim_outer: Color = _active_theme["rim_outer"]
	var rim_inner: Color = _active_theme["rim_inner"]
	draw_line(Vector2(jar_left, JAR_TOP), Vector2(jar_left, JAR_BOTTOM), rim_outer, 8.0)
	draw_line(Vector2(jar_left - 4.0, JAR_BOTTOM), Vector2(jar_right + 4.0, JAR_BOTTOM), rim_outer, 8.0)
	draw_line(Vector2(jar_right, JAR_TOP), Vector2(jar_right, JAR_BOTTOM), rim_outer, 8.0)
	draw_line(Vector2(jar_left, JAR_TOP), Vector2(jar_left, JAR_BOTTOM), rim_inner, 2.5)
	draw_line(Vector2(jar_left - 1.0, JAR_BOTTOM), Vector2(jar_right + 1.0, JAR_BOTTOM), rim_inner, 2.5)
	draw_line(Vector2(jar_right, JAR_TOP), Vector2(jar_right, JAR_BOTTOM), rim_inner, 2.5)

	if _can_drop():
		var cur_r := _get_orb_radius(current_tier)
		if current_tier == Ball.EARTH_TIER:
			var hit := _find_earth_drop_target()
			var hit_y: float = hit["hit_y"]
			draw_dashed_line(
				Vector2(aim_x, SPAWN_Y + cur_r),
				Vector2(aim_x, hit_y),
				Color(0.22, 0.88, 1.0, 0.58),
				2.6,
				8.0
			)
			draw_circle(Vector2(aim_x, hit_y), cur_r, Color(0.22, 0.88, 1.0, 0.14))
			draw_arc(Vector2(aim_x, hit_y), cur_r, 0.0, TAU, 28, Color("#38BDF8"), 2.0, true)
			_draw_earth_target_overlay(hit)
		else:
			draw_dashed_line(
				Vector2(aim_x, SPAWN_Y + cur_r),
				Vector2(aim_x, JAR_BOTTOM - 4.0),
				Color(0.65, 0.85, 1.0, 0.18),
				2.0,
				8.0
			)
		_draw_any_orb(self, Vector2(aim_x, SPAWN_Y), current_tier, 1.0)


func _find_earth_drop_target() -> Dictionary:
	var r := Ball.EARTH_RADIUS
	var best_y := JAR_BOTTOM - r
	var target_ball: Ball = null
	var target_hurdle: Hurdle = null

	for child in _bumpers_root.get_children():
		if child is Hurdle:
			var h := child as Hurdle
			var dx := absf(h.global_position.x - aim_x)
			var sum_r := r + h.radius
			if dx < sum_r and h.global_position.y > SPAWN_Y:
				var hit_y := h.global_position.y - sqrt(maxf(0.0, sum_r * sum_r - dx * dx))
				if hit_y < best_y:
					best_y = hit_y
					target_hurdle = h
					target_ball = null

	for child in _balls_root.get_children():
		if child is Ball:
			var b := child as Ball
			if b.merging:
				continue
			var dx := absf(b.global_position.x - aim_x)
			var sum_r := r + b.radius
			if dx < sum_r and b.global_position.y > SPAWN_Y:
				var hit_y := b.global_position.y - sqrt(maxf(0.0, sum_r * sum_r - dx * dx))
				if hit_y < best_y:
					best_y = hit_y
					target_ball = b
					target_hurdle = null

	return {"hit_y": best_y, "ball": target_ball, "hurdle": target_hurdle}


func _draw_earth_target_overlay(hit: Dictionary) -> void:
	var font := ThemeDB.fallback_font
	var tb := hit.get("ball") as Ball
	var th := hit.get("hurdle") as Hurdle
	if tb != null:
		var ring_col := Color("#FB923C") if tb.is_meteorite else Color("#FDE047")
		draw_arc(tb.global_position, tb.radius + 5.0, 0.0, TAU, 32, ring_col, 3.0, true)
		if font:
			var tag := "NO EFFECT" if tb.is_meteorite else ("→ 32!" if tb.is_earth else ("BIG BANG!" if tb.tier + 1 >= BallData.TIERS.size() else "%s → %s!" % [BallData.get_tier(tb.tier)["label"], BallData.get_tier(tb.tier + 1)["label"]]))
			_draw_target_pill(tb.global_position + Vector2(0.0, -tb.radius - 18.0), tag, ring_col)
	elif th != null:
		draw_arc(th.global_position, th.radius + 5.0, 0.0, TAU, 24, Color("#FB923C"), 2.6, true)
		if font:
			_draw_target_pill(th.global_position + Vector2(0.0, -th.radius - 16.0), "DEFLECT", Color("#FB923C"))


func _draw_target_pill(center: Vector2, text: String, accent: Color) -> void:
	var font := ThemeDB.fallback_font
	if not font:
		return
	var fs := 12
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
	var pad_x := 8.0
	var pill_w := sz.x + pad_x * 2.0
	var pill_h := 20.0
	var clamped_x := clampf(center.x, jar_left + pill_w * 0.5 + 4.0, jar_right - pill_w * 0.5 - 4.0)
	var rect := Rect2(clamped_x - pill_w * 0.5, center.y - pill_h * 0.5, pill_w, pill_h)
	draw_rect(rect, Color(0.05, 0.08, 0.16, 0.90), true)
	draw_rect(rect, accent, false, 1.5)
	draw_string(font, Vector2(rect.position.x + pad_x, rect.position.y + 14.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, accent)


func _spawn_confetti(parent_node: Node, origin: Vector2, count: int, spread: float) -> void:
	var c := ConfettiFX.new()
	parent_node.add_child(c)
	c.setup(origin, count, spread, 1.5)


func _show_banner_toast(msg: String, tint: Color, hold_sec: float = 1.1) -> void:
	if _toast_tween and _toast_tween.is_running():
		_toast_tween.kill()
	_banner_toast.text = msg
	_banner_toast.add_theme_color_override("font_color", tint)
	_banner_toast.visible = true
	_banner_toast.modulate = Color(1, 1, 1, 0)
	_banner_toast.position.y = 112.0

	_toast_tween = create_tween()
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(_banner_toast, "modulate:a", 1.0, 0.16)
	_toast_tween.tween_property(_banner_toast, "position:y", 102.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.chain().tween_interval(hold_sec)
	_toast_tween.chain().tween_property(_banner_toast, "modulate:a", 0.0, 0.3)
	_toast_tween.chain().tween_callback(func(): _banner_toast.visible = false)


func _toggle_sfx() -> void:
	_sfx.set_muted(not _sfx.muted)
	_sync_audio_buttons()
	_save_save()


func _toggle_music() -> void:
	_sfx.set_music_muted(not _sfx.music_muted, screen == Screen.GAMEPLAY)
	_sync_audio_buttons()
	_save_save()


func _sync_audio_buttons() -> void:
	var sfx_txt := "SFX: OFF" if _sfx.muted else "SFX: ON"
	var mus_txt := "MUSIC: OFF" if _sfx.music_muted else "MUSIC: ON"
	_mute_btn.text = "OFF" if _sfx.muted else "SFX"
	_home_sfx_btn.text = sfx_txt
	_pause_sfx_btn.text = sfx_txt
	_home_music_btn.text = mus_txt
	_pause_music_btn.text = mus_txt


func _load_save() -> void:
	var cfg := ConfigFile.new()
	var loaded := cfg.load(SAVE_PATH) == OK
	if loaded:
		endless_best = int(cfg.get_value("stats", "endless_best", 0))
		unlocked_stage_idx = clampi(int(cfg.get_value("stats", "unlocked_stage", 0)), 0, StagesData.stage_count() - 1)
		earth_charges = maxi(0, int(cfg.get_value("stats", "earth_charges", EARTH_STARTING_CHARGES)))
		_earth_last_daily_date = str(cfg.get_value("stats", "earth_daily_date", ""))
		var done_arr: Array = cfg.get_value("stats", "completed_stages", [])
		for s in done_arr:
			completed_stages[int(s)] = true
		_sfx.set_muted(bool(cfg.get_value("settings", "muted", false)))
		_sfx.set_music_muted(bool(cfg.get_value("settings", "music_muted", false)), false)

	var today := Time.get_date_string_from_system()
	if _earth_last_daily_date.is_empty():
		_earth_last_daily_date = today
		_save_save()
	elif _earth_last_daily_date != today:
		_earth_last_daily_date = today
		if earth_charges < EARTH_STARTING_CHARGES:
			earth_charges = EARTH_STARTING_CHARGES
			_pending_daily_earth_toast = true
		_save_save()


func _save_save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "endless_best", endless_best)
	cfg.set_value("stats", "unlocked_stage", unlocked_stage_idx)
	cfg.set_value("stats", "earth_charges", earth_charges)
	cfg.set_value("stats", "earth_daily_date", _earth_last_daily_date)
	cfg.set_value("stats", "completed_stages", completed_stages.keys())
	cfg.set_value("settings", "muted", _sfx.muted)
	cfg.set_value("settings", "music_muted", _sfx.music_muted)
	cfg.save(SAVE_PATH)
