extends Node2D

@onready var cam: Camera2D = $HumanCamera
@onready var doll: CharacterBody2D = $Doll
@onready var intro_timer = $IntroTimer

# Camera Settings
var follow_speed = 0.05 
var human_zoom = Vector2(2.5, 2.5)
var doll_zoom = Vector2(5.0, 5.0)
var shake_strength: float = 0.0
var ambient_player: AudioStreamPlayer = null
var zoom_tween: Tween = null
var mode_atmosphere: CanvasLayer = null

var game_started: bool = false

var intro_step: int = 0
var intro_messages: Array[String] = [
	"Oh it's so dark..good thing I have a torch!",
	"Unfortunately, it also has very limited energy.",
	"I need to collect all the beads before the light runs out!",
	"There is probably a light source inside the house to recharge...",
	"But it likely has limited energy, too. I must be quick!"
]

func show_next_intro_step():
	# Stop the timer so we don't double-trigger messages
	intro_timer.stop()
	
	if intro_step < intro_messages.size():
		GameState.request_bubble.emit(intro_messages[intro_step], "Doll")

		if intro_step == 1:
			flicker_torch_on()
		intro_timer.start(3.5)
		intro_step += 1
	else:
		begin_game()

func _on_intro_timer_timeout():
	show_next_intro_step()

func begin_game():
	if game_started: return
	GameState.cancel_bubble.emit("Doll")
	game_started = true
	$Doll/DollLight2D.show()
	$EnergyBar.show()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_size"):
		toggle_mode()
	if not game_started and (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		show_next_intro_step()

func toggle_mode():
	GameState.doll_mode = !GameState.doll_mode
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
	if mode_atmosphere:
		mode_atmosphere.set_doll_mode(GameState.doll_mode)

func _ready():
	# Starting position
	cam.position = doll.global_position
	_start_ambient_hum()
	_setup_mobile_controls()
	_setup_settings_menu()
	_setup_mode_atmosphere()
	GameState.settings_changed.connect(_on_settings_changed)

	# 1. Start in the dark
	# Make sure your UI (Torch Bar) is hidden initially
	$EnergyBar.hide()
	$Doll/DollLight2D.hide()
	# 2. Prevent the doll from moving
	game_started = false
	
	# 3. Start the story timer
	await get_tree().create_timer(1.5).timeout
	show_next_intro_step()
	
	# Optional: Sync camera zoom to the current game state immediately
	if GameState.doll_mode:
		cam.zoom = doll_zoom
	else:
		cam.zoom = human_zoom

func _physics_process(_delta):
	# Run the Camera Logic
	update_camera_logic()

func update_camera_logic():
	cam.limit_enabled = false
	cam.position = cam.position.lerp(doll.global_position, 0.1)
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

func _setup_mode_atmosphere():
	var atm_script = load("res://scripts/mode_atmosphere.gd")
	if atm_script:
		mode_atmosphere = atm_script.new()
		add_child(mode_atmosphere)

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
