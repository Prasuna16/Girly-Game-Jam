extends Button

func _on_pressed() -> void:
	GameState.reset_game()
	get_tree().reload_current_scene()
