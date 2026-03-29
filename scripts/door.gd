extends StaticBody2D

@export var required_key_id: String = "need_key"
var is_open = false

var sender_id = "door"

func _on_interaction_area_body_entered(body: Node2D) -> void:
	if body.name == "Doll" and not is_open:
		if GameState.has_key(required_key_id):
			if body.torch_life > 20:
				GameState.play_sfx("res://audio/door_open.mp3")
				await get_tree().create_timer(1.2).timeout
				open_the_door()
			else:
				GameState.request_bubble.emit("I can't see the door lock..", sender_id)
		else:
			if GameState.has_any_key():
				GameState.play_sfx("res://audio/rattling-locked-door.mp3", 6, 1, 0.8, 0.2)
				GameState.request_bubble.emit("I don't have the right key for this door..", sender_id)
			else:
				#GameState.play_sfx("res://audio/rattling-locked-door.mp3", 6, 1, 0.8, 0.2)
				GameState.request_bubble.emit("Oh! Looks like the door is locked.. I need a key!", sender_id)

func open_the_door():
	is_open = true
	var tween = create_tween()
	tween.tween_property(self, "position:y", position.y - 32, 1.0).set_trans(Tween.TRANS_SINE)
	
	# Turn off the shadow and the wall so we can pass through
	$LightOccluder2D.hide()
	$CollisionShape2D.set_deferred("disabled", true)


func _on_interaction_area_body_exited(body: Node2D) -> void:
	if body.name == "Doll":
		GameState.cancel_bubble.emit(sender_id)
