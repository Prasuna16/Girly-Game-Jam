extends Area2D

@export var key_id: String = "blocked"

func _ready() -> void:
	add_to_group("keys")

func _on_body_entered(body):
	if body.name == "Doll":
		GameState.add_key(key_id)
		GameState.play_sfx("res://audio/key_collect.mp3")
		queue_free()
