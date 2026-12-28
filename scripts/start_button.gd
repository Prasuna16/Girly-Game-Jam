extends Button

func _ready() -> void:
	var bar_script: Script = load("res://scripts/level_select_bar.gd")
	if bar_script and get_parent():
		var bar: Control = bar_script.new()
		bar.name = "LevelSelectBar"
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_top = -194
		bar.offset_bottom = -124
		bar.offset_left = 40
		bar.offset_right = -40
		get_parent().call_deferred("add_child", bar)

func _on_pressed() -> void:
	GameState.load_level(GameState.unlocked_level)
