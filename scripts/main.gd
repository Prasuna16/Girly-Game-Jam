extends Node2D

@onready var cam: Camera2D = $HumanCamera
@onready var doll: CharacterBody2D = $Doll
@onready var intro_timer = $IntroTimer

# Camera Settings
var follow_speed = 0.05 
var human_zoom = Vector2(2.5, 2.5)
var doll_zoom = Vector2(5.0, 5.0)
var shake_strength: float = 0.0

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
	if not game_started and (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed)):
		show_next_intro_step()

func toggle_mode():
	GameState.doll_mode = !GameState.doll_mode
	doll.set_physics_process(GameState.doll_mode)
	shake_strength = 4.0
	GameState.play_sfx("res://audio/torch_on.mp3", -14.0, 1.6 if GameState.doll_mode else 0.9, 0.15)
	var light = $Doll/DollLight2D
	if light.visible:
		var tween = create_tween()
		tween.tween_property(light, "energy", 1.5, 0.04)
		tween.tween_property(light, "energy", 1.0, 0.08)

func _ready():
	# Starting position
	cam.position = doll.global_position
	_start_ambient_hum()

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
	var target_zoom = doll_zoom if GameState.doll_mode else human_zoom
	cam.zoom = cam.zoom.lerp(target_zoom, 0.05)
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
	var hum = AudioStreamPlayer.new()
	hum.stream = load("res://audio/charging_sound.mp3")
	hum.volume_db = -34.0
	hum.pitch_scale = 0.55
	add_child(hum)
	hum.finished.connect(hum.play)
	hum.play()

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
