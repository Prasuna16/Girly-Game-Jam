extends Node2D

@onready var human_camera: Camera2D = $HumanCamera
@onready var doll: CharacterBody2D = $Doll
@onready var doll_camera: Camera2D = $Doll/Camera2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_size"):
		toggle_mode()

func toggle_mode():
	GameState.doll_mode = !GameState.doll_mode
	
	human_camera.enabled = !GameState.doll_mode
	doll_camera.enabled = GameState.doll_mode
	
	doll.set_physics_process(GameState.doll_mode)
	
