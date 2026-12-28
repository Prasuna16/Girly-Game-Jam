extends Node

var doll_mode = true
var bead_count = 0
var total_beads = 8
var collected_keys = []
var touch_move_vector: Vector2 = Vector2.ZERO
var active_drag_object: Node = null
var selected_drag_object: Node = null
var hints_remaining: int = 3

# User Settings
var control_mode: String = "auto" # "auto", "keyboard", "touch"
var sound_enabled: bool = true
var master_volume: float = 1.0
var ambient_enabled: bool = true
var screen_shake_enabled: bool = true

signal request_bubble(text: String, sender_id: String)
signal cancel_bubble(sender_id: String)
signal settings_changed()
signal mode_changed(is_doll_mode: bool)

const SETTINGS_PATH := "user://settings.cfg"

func _ready() -> void:
	load_settings()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "mode", control_mode)
	cfg.set_value("audio", "sound_enabled", sound_enabled)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "ambient_enabled", ambient_enabled)
	cfg.set_value("video", "screen_shake", screen_shake_enabled)
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		control_mode = cfg.get_value("controls", "mode", "auto")
		sound_enabled = cfg.get_value("audio", "sound_enabled", true)
		master_volume = cfg.get_value("audio", "master_volume", 1.0)
		ambient_enabled = cfg.get_value("audio", "ambient_enabled", true)
		screen_shake_enabled = cfg.get_value("video", "screen_shake", true)
	apply_audio_settings()

func apply_audio_settings() -> void:
	AudioServer.set_bus_mute(0, not sound_enabled)
	AudioServer.set_bus_volume_db(0, linear_to_db(max(master_volume, 0.001)))

func play_sfx(path: String, volume: float = -12.0, pitch: float = 1.0, length: float = 0.0, start_point: float = 0.0):
	# 1. Create a new audio node
	var sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)

	# 2. Load the sound file
	var stream = load(path)
	if not stream:
		print("Error: Sound file not found at ", path)
		return

	sfx_player.stream = stream
	
	# 3. Set the properties
	# 0.0 is full volume, -12.0 is roughly half-volume (safer for ears)
	sfx_player.volume_db = volume 
	sfx_player.pitch_scale = pitch

	# Play the sound
	sfx_player.play(start_point)

	# The "Auto-Stop" Logic
	if length > 0.0:
		await get_tree().create_timer(length).timeout
		sfx_player.stop()
		sfx_player.queue_free()
	else:
		sfx_player.finished.connect(sfx_player.queue_free)

func add_key(id):
	if not collected_keys.has(id):
		collected_keys.append(id)

func has_key(id) -> bool:
	return collected_keys.has(id)

func has_any_key() -> bool:
	return !collected_keys.is_empty()

func reset_game():
	doll_mode = true
	bead_count = 0
	collected_keys = []
	touch_move_vector = Vector2.ZERO
	active_drag_object = null
	selected_drag_object = null
	hints_remaining = 3
