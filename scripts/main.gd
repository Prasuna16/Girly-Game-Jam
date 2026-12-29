extends Node2D

@onready var cam: Camera2D = $HumanCamera
@onready var doll: CharacterBody2D = $Doll
@onready var intro_timer = $IntroTimer

@export var level_id: int = 1
@export var custom_intro_messages: Array[String] = []
@export var torch_drain_rate: float = 0.85
@export var level_lamp_energy: float = 100.0

# Camera Settings
var follow_speed = 0.05 
var human_zoom = Vector2(3.5, 3.5)
var doll_zoom = Vector2(5.5, 5.5)
var shake_strength: float = 0.0
var ambient_player: AudioStreamPlayer = null
var zoom_tween: Tween = null
var house_bounds: Rect2 = Rect2()
var has_house_bounds: bool = false

var game_started: bool = false

var intro_step: int = 0
var intro_messages: Array[String] = [
	"Oh, it's so dark... good thing I have my candle!",
	"My necklace beads are scattered everywhere—let's find them!"
]

func show_next_intro_step():
	# Stop the timer so we don't double-trigger messages
	intro_timer.stop()
	
	if intro_step < intro_messages.size():
		GameState.request_bubble.emit(intro_messages[intro_step], "Doll")
		intro_timer.start(3.8)
		intro_step += 1
	else:
		GameState.cancel_bubble.emit("Doll")

func _on_intro_timer_timeout():
	show_next_intro_step()

func begin_game():
	GameState.cancel_bubble.emit("Doll")
	game_started = true
	$Doll/DollLight2D.show()
	$EnergyBar.show()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_size"):
		toggle_mode()

func toggle_mode():
	set_doll_mode(!GameState.doll_mode)

func set_doll_mode(enabled: bool):
	if GameState.doll_mode == enabled:
		return
	GameState.doll_mode = enabled
	doll.set_physics_process(GameState.doll_mode)
	if GameState.screen_shake_enabled:
		shake_strength = 4.0
	GameState.play_sfx("res://audio/torch_on.mp3", 2.0, 1.6 if GameState.doll_mode else 0.9, 0.35)
	var light = $Doll/DollLight2D
	if light.visible:
		var tween = create_tween()
		tween.tween_property(light, "energy", 1.5, 0.04)
		tween.tween_property(light, "energy", 1.0, 0.08)
	var target_zoom = doll_zoom if GameState.doll_mode else human_zoom
	if zoom_tween:
		zoom_tween.kill()
	zoom_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	zoom_tween.tween_property(cam, "zoom", target_zoom, 0.45)
	GameState.mode_changed.emit(GameState.doll_mode)

func _ready():
	GameState.current_level = level_id
	doll.drain_speed = torch_drain_rate
	if custom_intro_messages.size() > 0:
		intro_messages = custom_intro_messages.duplicate()
	_compute_house_bounds()
	# Snap camera zoom and position immediately on frame 1 (no Human-mode flash)
	cam.zoom = doll_zoom if GameState.doll_mode else human_zoom
	cam.position = _clamp_camera_pos(doll.global_position)
	cam.reset_smoothing()

	_start_ambient_hum()
	_setup_human_hand()
	_setup_mobile_controls()
	_setup_settings_menu()
	_setup_hint_system()
	_setup_end_screen_ui()
	GameState.settings_changed.connect(_on_settings_changed)

	# Let the player move and interact immediately
	game_started = true
	$EnergyBar.show()
	$Doll/DollLight2D.show()
	flicker_torch_on()

	# Defer bead count and first intro bubble so child nodes are ready
	call_deferred("_sync_level_beads")
	call_deferred("show_next_intro_step")

func _sync_level_beads():
	var count: int = get_tree().get_nodes_in_group("beads").size()
	if count > 0:
		GameState.total_beads = count
	var counter: Label = get_node_or_null("CanvasLayer/BeadCounter")
	if counter:
		counter.text = "Beads: %d / %d" % [GameState.bead_count, GameState.total_beads]
	for lamp in get_tree().get_nodes_in_group("lamps"):
		if is_instance_valid(lamp):
			lamp.max_lamp_energy = level_lamp_energy
			lamp.available_energy = level_lamp_energy

func _physics_process(_delta):
	# Run the Camera Logic
	update_camera_logic()

func _compute_house_bounds() -> void:
	var floor_sprite: Sprite2D = get_node_or_null("FloorSprite")
	if floor_sprite and floor_sprite.region_enabled:
		var pad: float = 4.0 if level_id == 1 else 8.0
		var half_sz: Vector2 = floor_sprite.region_rect.size * 0.5 + Vector2(pad, pad)
		house_bounds = Rect2(floor_sprite.global_position - half_sz, half_sz * 2.0)
		has_house_bounds = true
		var vp: Vector2 = get_viewport().get_visible_rect().size
		if vp.x > 0.0 and vp.y > 0.0:
			var min_z: float = maxf(vp.x / house_bounds.size.x, vp.y / house_bounds.size.y)
			if human_zoom.x < min_z:
				human_zoom = Vector2(min_z, min_z)

func _clamp_camera_pos(pos: Vector2) -> Vector2:
	if not has_house_bounds:
		return pos
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var half_view := Vector2(vp.x / maxf(cam.zoom.x, 0.01), vp.y / maxf(cam.zoom.y, 0.01)) * 0.5
	var out: Vector2 = pos
	if half_view.x * 2.0 >= house_bounds.size.x:
		out.x = house_bounds.get_center().x
	else:
		out.x = clampf(pos.x, house_bounds.position.x + half_view.x, house_bounds.end.x - half_view.x)
	if half_view.y * 2.0 >= house_bounds.size.y:
		out.y = house_bounds.get_center().y
	else:
		out.y = clampf(pos.y, house_bounds.position.y + half_view.y, house_bounds.end.y - half_view.y)
	return out

func update_camera_logic():
	cam.limit_enabled = false
	var desired: Vector2 = _clamp_camera_pos(doll.global_position)
	cam.position = _clamp_camera_pos(cam.position.lerp(desired, 0.14))
	if shake_strength > 0.05:
		cam.offset = Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength, shake_strength))
		shake_strength = lerpf(shake_strength, 0.0, 0.2)
	else:
		shake_strength = 0.0
		cam.offset = Vector2.ZERO

func _start_ambient_hum():
	if not ResourceLoader.exists("res://audio/charging_sound.mp3"):
		return
	ambient_player = AudioStreamPlayer.new()
	ambient_player.stream = load("res://audio/charging_sound.mp3")
	ambient_player.volume_db = -18.0
	ambient_player.pitch_scale = 0.55
	add_child(ambient_player)
	ambient_player.finished.connect(func(): if GameState.ambient_enabled: ambient_player.play())
	if GameState.ambient_enabled:
		ambient_player.play()

func _on_settings_changed():
	if ambient_player:
		if GameState.ambient_enabled and not ambient_player.playing:
			ambient_player.play()
		elif not GameState.ambient_enabled and ambient_player.playing:
			ambient_player.stop()

func _setup_settings_menu():
	var menu_script = load("res://scripts/settings_menu.gd")
	if menu_script:
		add_child(menu_script.new())

func _setup_hint_system():
	var hint_script = load("res://scripts/hint_system.gd")
	if hint_script:
		var hints = hint_script.new()
		hints.main_ref = self
		add_child(hints)

func _setup_end_screen_ui():
	var end_script: Script = load("res://scripts/end_screen_ui.gd")
	if end_script:
		var ui: CanvasLayer = end_script.new()
		ui.name = "EndScreenUI"
		add_child(ui)

func _setup_human_hand():
	var hand_script: Script = load("res://scripts/human_hand.gd")
	if hand_script:
		add_child(hand_script.new())

func _setup_mobile_controls():
	var controls_script = load("res://scripts/mobile_controls.gd")
	if controls_script:
		var controls = controls_script.new()
		controls.main_ref = self
		add_child(controls)

func flicker_torch_on():
	var light = $Doll/DollLight2D # Adjust path to your light node
	light.show()
	var tween = create_tween()
	
	tween.tween_property(light, "energy", 0.8, 0.05)
	tween.tween_property(light, "energy", 0.1, 0.05)
	tween.tween_property(light, "energy", 1.2, 0.05) # Over-bright "spark"
	tween.tween_property(light, "energy", 0.4, 0.05)
	tween.tween_property(light, "energy", 1.0, 0.1) # Settle at full
	
	GameState.play_sfx("res://audio/torch_on.mp3", 8.0, 1.2)
