extends CanvasLayer

const FONT_BOLD_PATH: String = "res://font/Peaberry_Pixel_Font/Peaberry_Pixel_Font/Peaberry Regular Spacing/Peaberry-Bold.woff"
const FONT_MONO_PATH: String = "res://font/Peaberry_Pixel_Font/Peaberry_Pixel_Font/Peaberry Monospace/PeaberryMono.ttf"

var font_bold: Font = null
var font_mono: Font = null
var current_overlay: ColorRect = null

func _ready() -> void:
	layer = 28
	font_bold = load(FONT_BOLD_PATH)
	font_mono = load(FONT_MONO_PATH)

func _build_modal(width: float) -> VBoxContainer:
	if current_overlay and is_instance_valid(current_overlay):
		current_overlay.queue_free()

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.05, 0.03, 0.07, 0.78)
	overlay.modulate.a = 0.0
	add_child(overlay)
	current_overlay = overlay

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0.0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.15, 0.10, 0.18, 0.97)
	card_style.border_color = Color(1.0, 0.78, 0.84, 0.90)
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(20)
	card_style.set_content_margin_all(28)
	card_style.shadow_color = Color(0.04, 0.02, 0.06, 0.55)
	card_style.shadow_size = 18
	panel.add_theme_stylebox_override("panel", card_style)
	panel.scale = Vector2(0.92, 0.92)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	# Smooth fade + pop entrance
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.22)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	panel.pivot_offset = Vector2(width * 0.5, 140.0)

	return vbox

func _make_primary_button(label_text: String, min_w: float) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(min_w, 48.0)
	btn.focus_mode = Control.FOCUS_NONE
	if font_bold:
		btn.add_theme_font_override("font", font_bold)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color(0.22, 0.12, 0.18))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1.0, 0.76, 0.82)
	normal.border_color = Color(1.0, 0.90, 0.62)
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(24)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(1.0, 0.84, 0.88)
	var press: StyleBoxFlat = normal.duplicate()
	press.bg_color = Color(0.95, 0.66, 0.74)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", press)
	return btn

func _make_secondary_button(label_text: String, min_w: float) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(min_w, 48.0)
	btn.focus_mode = Control.FOCUS_NONE
	if font_mono:
		btn.add_theme_font_override("font", font_mono)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.90))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.22, 0.15, 0.26, 0.95)
	normal.border_color = Color(1.0, 0.75, 0.82, 0.72)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(24)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(0.30, 0.21, 0.35, 0.98)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	return btn

func show_win(stars: int, elapsed_time: float, torch_pct: int, lamp_pct: int) -> void:
	var vbox: VBoxContainer = _build_modal(520.0)

	var title := Label.new()
	title.text = "Congratulations!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_bold:
		title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.89))
	title.add_theme_color_override("font_shadow_color", Color(0.18, 0.09, 0.16, 0.85))
	title.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(title)

	var stars_script: Script = load("res://scripts/win_stars.gd")
	if stars_script:
		var stars_row := HBoxContainer.new()
		stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_child(stars_row)
		var stars_node: Control = stars_script.new()
		stars_node.custom_minimum_size = Vector2(260.0, 74.0)
		stars_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars_row.add_child(stars_node)
		stars_node.call_deferred("animate_stars", stars)

	var msg := Label.new()
	msg.text = "You found all the beads and rebuilt the necklace!" if GameState.has_next_level() else "You found every bead and completed the heirloom necklace!"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font_mono:
		msg.add_theme_font_override("font", font_mono)
	msg.add_theme_font_size_override("font_size", 17)
	msg.add_theme_color_override("font_color", Color(0.95, 0.86, 0.90))
	vbox.add_child(msg)

	var stats_pill := PanelContainer.new()
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color(0.22, 0.15, 0.26, 0.85)
	pill_style.border_color = Color(0.98, 0.80, 0.54, 0.45)
	pill_style.set_border_width_all(1)
	pill_style.set_corner_radius_all(12)
	pill_style.set_content_margin_all(10)
	stats_pill.add_theme_stylebox_override("panel", pill_style)
	vbox.add_child(stats_pill)

	var mins: int = int(elapsed_time) / 60
	var secs: int = int(elapsed_time) % 60
	var stats_lbl := Label.new()
	stats_lbl.text = "Time %02d:%02d   |   Candle %d%%   |   Stand %d%%" % [mins, secs, torch_pct, lamp_pct]
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_mono:
		stats_lbl.add_theme_font_override("font", font_mono)
	stats_lbl.add_theme_font_size_override("font_size", 15)
	stats_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.62))
	stats_pill.add_child(stats_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	if GameState.has_next_level():
		var next_btn: Button = _make_primary_button("Next Level", 170.0)
		next_btn.pressed.connect(GameState.load_next_level)
		btn_row.add_child(next_btn)

		var replay_btn: Button = _make_secondary_button("Replay", 125.0)
		replay_btn.pressed.connect(_on_replay)
		btn_row.add_child(replay_btn)

		var home_btn: Button = _make_secondary_button("Home", 125.0)
		home_btn.pressed.connect(_on_home)
		btn_row.add_child(home_btn)
	else:
		var again_btn: Button = _make_primary_button("Play Again", 180.0)
		again_btn.pressed.connect(_on_replay)
		btn_row.add_child(again_btn)

		var home_btn: Button = _make_secondary_button("Home", 140.0)
		home_btn.pressed.connect(_on_home)
		btn_row.add_child(home_btn)

func show_fail() -> void:
	var vbox: VBoxContainer = _build_modal(470.0)

	var title := Label.new()
	title.text = "The Light Went Out!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font_bold:
		title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.88))
	title.add_theme_color_override("font_shadow_color", Color(0.18, 0.09, 0.16, 0.85))
	title.add_theme_constant_override("shadow_offset_y", 3)
	vbox.add_child(title)

	var msg := Label.new()
	msg.text = "Your candle faded before all the beads were found. Try again?"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font_mono:
		msg.add_theme_font_override("font", font_mono)
	msg.add_theme_font_size_override("font_size", 17)
	msg.add_theme_color_override("font_color", Color(0.90, 0.82, 0.88))
	vbox.add_child(msg)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 6.0)
	vbox.add_child(spacer)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var retry_btn: Button = _make_primary_button("Retry", 165.0)
	retry_btn.pressed.connect(_on_replay)
	btn_row.add_child(retry_btn)

	var home_btn: Button = _make_secondary_button("Home", 145.0)
	home_btn.pressed.connect(_on_home)
	btn_row.add_child(home_btn)

func _on_replay() -> void:
	get_tree().paused = false
	GameState.reset_game()
	get_tree().reload_current_scene()

func _on_home() -> void:
	get_tree().paused = false
	GameState.reset_game()
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
