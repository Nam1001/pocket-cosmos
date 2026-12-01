## ad_controller.gd — Pocket Cosmos Rewarded Ad Controller
## Uses Poing Studios godot-admob-plugin v5.1.0 API.
## In debug builds we use Google's official test ad unit IDs
## so the AdMob account is never at risk of invalid-traffic bans.
extends Node

signal rewarded_ad_ready
signal rewarded_ad_earned(reward_type: String)
signal rewarded_ad_closed
signal rewarded_ad_failed(reason: String)

## ── Ad Unit IDs ──────────────────────────────────────────────────
const TEST_REWARDED_ID := "ca-app-pub-3940256099942544/5224354917"
const PROD_REWARDED_ID := "ca-app-pub-2292436643289717/2473217028"

var _use_test_ids := true
var _ad_unit_id: String = ""
var _rewarded_ad = null  # RewardedAd (untyped to avoid parse issues on non-Android)
var _rewarded_loader = null  # RewardedAdLoader
var _is_loading := false
var _sdk_initialized := false
var _pending_reward_type := ""

func _ready() -> void:
	_use_test_ids = OS.is_debug_build()
	_ad_unit_id = TEST_REWARDED_ID if _use_test_ids else PROD_REWARDED_ID
	if OS.get_name() == "Android":
		_initialize_admob()
	else:
		print("[AdMob] Skipping init — not on Android device.")

func _initialize_admob() -> void:
	var on_init := OnInitializationCompleteListener.new()
	on_init.on_initialization_complete = func(_status) -> void:
		_sdk_initialized = true
		print("[AdMob] SDK initialized. Test IDs: ", _use_test_ids)
		_load_rewarded_ad()

	var request_config := RequestConfiguration.new()
	MobileAds.set_request_configuration(request_config)
	MobileAds.initialize(on_init)

func _load_rewarded_ad() -> void:
	if _is_loading or _rewarded_ad != null:
		return
	_is_loading = true

	if _rewarded_loader == null:
		_rewarded_loader = RewardedAdLoader.new()

	var callback := RewardedAdLoadCallback.new()
	callback.on_ad_loaded = func(ad) -> void:
		_rewarded_ad = ad
		_is_loading = false
		_setup_callbacks()
		print("[AdMob] Rewarded ad loaded.")
		rewarded_ad_ready.emit()

	callback.on_ad_failed_to_load = func(error) -> void:
		_is_loading = false
		print("[AdMob] Rewarded ad failed to load: ", error.message)
		get_tree().create_timer(30.0).timeout.connect(_load_rewarded_ad)

	_rewarded_loader.load(_ad_unit_id, AdRequest.new(), callback)

func _setup_callbacks() -> void:
	if not _rewarded_ad:
		return
	var callbacks := FullScreenContentCallback.new()
	callbacks.on_ad_dismissed_full_screen_content = func() -> void:
		print("[AdMob] Rewarded ad dismissed.")
		_rewarded_ad.destroy()
		_rewarded_ad = null
		rewarded_ad_closed.emit()
		_load_rewarded_ad()

	callbacks.on_ad_failed_to_show_full_screen_content = func(error) -> void:
		print("[AdMob] Rewarded ad failed to show: ", error.message)
		_rewarded_ad.destroy()
		_rewarded_ad = null
		rewarded_ad_failed.emit(error.message)
		_load_rewarded_ad()

	_rewarded_ad.full_screen_content_callback = callbacks

func show_rewarded(reward_type: String) -> bool:
	if not is_ad_ready():
		rewarded_ad_failed.emit("Ad not ready")
		return false

	_pending_reward_type = reward_type
	var reward_listener := OnUserEarnedRewardListener.new()
	reward_listener.on_user_earned_reward = func(_item) -> void:
		print("[AdMob] Player earned reward: ", _pending_reward_type)
		rewarded_ad_earned.emit(_pending_reward_type)

	_rewarded_ad.show(reward_listener)
	return true

func is_ad_ready() -> bool:
	return _rewarded_ad != null

func is_on_device() -> bool:
	return OS.get_name() == "Android"
