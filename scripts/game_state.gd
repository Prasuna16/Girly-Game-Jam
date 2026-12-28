extends Node

const LEVELS: Array[Dictionary] = [
	{"id": 1, "name": "Ground Floor", "subtitle": "Find the scattered beads", "scene": "res://scenes/main.tscn"},
	{"id": 2, "name": "The Attic", "subtitle": "Block the cold window drafts", "scene": "res://scenes/level_2.tscn"},
	{"id": 3, "name": "The Playroom", "subtitle": "Weigh down floor switches", "scene": "res://scenes/level_3.tscn"},
	{"id": 4, "name": "The Bedroom", "subtitle": "Outsmart the curious cat", "scene": "res://scenes/level_4.tscn"},
	{"id": 5, "name": "The Conservatory", "subtitle": "Finale: Drafts, switches & cat", "scene": "res://scenes/level_5.tscn"}
]
const PROGRESS_PATH: String = "user://progress.cfg"

var current_level: int = 1
var unlocked_level: int = 1
var level_stars: Dictionary = {}
var draft_drain_multiplier: float = 1.0
var cat_drain_multiplier: float = 1.0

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
signal furniture_noise(world_pos: Vector2, speed: float)

const SETTINGS_PATH := "user://settings.cfg"

func _ready() -> void:
	load_settings()
	load_progress()

func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_level", unlocked_level)
	for level_def in LEVELS:
		var lid: int = int(level_def["id"])
		cfg.set_value("stars", "level_%d" % lid, int(level_stars.get(lid, 0)))
	cfg.save(PROGRESS_PATH)

func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) == OK:
		unlocked_level = clampi(int(cfg.get_value("progress", "unlocked_level", 1)), 1, LEVELS.size())
		level_stars = {}
		for level_def in LEVELS:
			var lid: int = int(level_def["id"])
			var s: int = int(cfg.get_value("stars", "level_%d" % lid, 0))
			if s > 0:
				level_stars[lid] = clampi(s, 0, 3)

func complete_level(level_id: int, stars: int) -> void:
	var prev: int = int(level_stars.get(level_id, 0))
	level_stars[level_id] = maxi(prev, clampi(stars, 0, 3))
	if level_id >= unlocked_level and level_id < LEVELS.size():
		unlocked_level = level_id + 1
	save_progress()

func get_level_stars(level_id: int) -> int:
	return int(level_stars.get(level_id, 0))

func has_next_level() -> bool:
	return current_level < LEVELS.size()

func load_level(level_id: int) -> void:
	var clamped_id: int = clampi(level_id, 1, LEVELS.size())
	var target_scene: String = str(LEVELS[clamped_id - 1]["scene"])
	current_level = clamped_id
	reset_game()
	get_tree().change_scene_to_file(target_scene)

func load_next_level() -> void:
	if has_next_level():
		load_level(current_level + 1)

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
	draft_drain_multiplier = 1.0
	cat_drain_multiplier = 1.0
