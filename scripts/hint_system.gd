extends CanvasLayer

class HintVisual extends Node2D:
	var doll_ref: Node2D = null
	var target_pos: Vector2 = Vector2.ZERO
	var start_pos: Vector2 = Vector2.ZERO
	var elapsed: float = 0.0
	var travel_time: float = 2.4
	var total_time: float = 3.4

	func _ready() -> void:
		z_index = 50
		light_mask = 0
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat

	func _process(delta: float) -> void:
		elapsed += delta
		if elapsed >= total_time:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var fade: float = 1.0
		if elapsed > travel_time:
			fade = clampf(1.0 - (elapsed - travel_time) / (total_time - travel_time), 0.0, 1.0)
		elif elapsed < 0.2:
			fade = clampf(elapsed / 0.2, 0.0, 1.0)

		var origin: Vector2 = doll_ref.global_position if is_instance_valid(doll_ref) else start_pos
		var to_target: Vector2 = target_pos - start_pos
		var dist: float = to_target.length()
		var dir: Vector2 = to_target.normalized() if dist > 0.01 else Vector2.RIGHT
		var perp: Vector2 = Vector2(-dir.y, dir.x)

		# 1. Weaving golden-pink firefly orb gliding toward the target
		var t: float = clampf(elapsed / travel_time, 0.0, 1.0)
		var eased_t: float = 1.0 - pow(1.0 - t, 3.0)
		var travel_dist: float = minf(dist, 85.0)
		var wave: float = sin(elapsed * 8.0) * 5.0 * (1.0 - eased_t * 0.5)
		var orb_pos: Vector2 = start_pos + dir * (travel_dist * eased_t) + perp * wave

		var pulse: float = 1.0 + sin(elapsed * 14.0) * 0.18
		draw_circle(orb_pos, 7.5 * pulse, Color(1.0, 0.85, 0.45, 0.18 * fade))
		draw_circle(orb_pos, 4.4 * pulse, Color(1.0, 0.78, 0.82, 0.45 * fade))
		draw_circle(orb_pos, 2.2, Color(1.0, 0.97, 0.78, 0.95 * fade))

		# 2. Directional golden chevron orbiting the Doll pointing directly at target
		var cur_to_target: Vector2 = target_pos - origin
		if cur_to_target.length() > 16.0:
			var cur_dir: Vector2 = cur_to_target.normalized()
			var cur_perp: Vector2 = Vector2(-cur_dir.y, cur_dir.x)
			var chev_pos: Vector2 = origin + cur_dir * (14.0 + sin(elapsed * 10.0) * 1.5)
			var tip: Vector2 = chev_pos + cur_dir * 4.5
			var left_pt: Vector2 = chev_pos - cur_dir * 2.5 + cur_perp * 4.0
			var right_pt: Vector2 = chev_pos - cur_dir * 2.5 - cur_perp * 4.0
			var pts := PackedVector2Array([tip, left_pt, right_pt])
			draw_colored_polygon(pts, Color(1.0, 0.88, 0.35, 0.92 * fade))
			var outline := PackedVector2Array([tip, left_pt, right_pt, tip])
			draw_polyline(outline, Color(0.35, 0.20, 0.05, 0.65 * fade), 1.0, true)

var main_ref: Node = null
var hint_btn: Button = null
var badge_lbl: Label = null
var cooldown: float = 0.0

func _ready() -> void:
	layer = 25
	_build_ui()
	_update_badge()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	hint_btn = Button.new()
	hint_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint_btn.offset_left = -156
	hint_btn.offset_top = 40
	hint_btn.offset_right = -92
	hint_btn.offset_bottom = 104
	hint_btn.focus_mode = Control.FOCUS_NONE
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.18, 0.13, 0.2, 0.8)
	btn_style.border_color = Color(1.0, 0.75, 0.82, 0.75)
	btn_style.set_border_width_all(2)
	btn_style.set_corner_radius_all(16)
	hint_btn.add_theme_stylebox_override("normal", btn_style)
	hint_btn.add_theme_stylebox_override("hover", btn_style)
	hint_btn.add_theme_stylebox_override("pressed", btn_style)
	hint_btn.pressed.connect(trigger_hint)
	root.add_child(hint_btn)

	var icon_script: Script = load("res://scripts/ui_icon.gd")
	if icon_script:
		var icon_ctrl: Control = icon_script.new()
		icon_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_ctrl.set_icon("bulb", Color(1.0, 0.88, 0.45))
		hint_btn.add_child(icon_ctrl)

	badge_lbl = Label.new()
	badge_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge_lbl.offset_left = -22
	badge_lbl.offset_top = -22
	badge_lbl.offset_right = 2
	badge_lbl.offset_bottom = 2
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 15)
	badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_btn.add_child(badge_lbl)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		trigger_hint()

func _process(delta: float) -> void:
	if cooldown > 0.0:
		cooldown = maxf(0.0, cooldown - delta)
	var show_btn: bool = false
	if is_instance_valid(main_ref) and "game_started" in main_ref and main_ref.game_started:
		var doll: Node = main_ref.get_node_or_null("Doll")
		if doll and not doll.won and not doll.failed:
			show_btn = true
	if hint_btn:
		hint_btn.visible = show_btn
		var ready_now: bool = cooldown <= 0.0 and GameState.hints_remaining > 0
		hint_btn.modulate.a = 1.0 if ready_now else 0.5
		_update_badge()

func _update_badge() -> void:
	if badge_lbl:
		badge_lbl.text = str(GameState.hints_remaining)

func trigger_hint() -> void:
	if not is_instance_valid(main_ref) or not ("game_started" in main_ref) or not main_ref.game_started:
		return
	var doll: Node2D = main_ref.get_node_or_null("Doll")
	if not doll or doll.won or doll.failed:
		return
	if cooldown > 0.0:
		return
	if GameState.hints_remaining <= 0:
		GameState.request_bubble.emit("I'm out of hints—I'll have to look carefully!", "hint_empty")
		return

	var target: Node2D = null
	var msg: String = ""

	# 1. Urgent low torch: point to nearest lamp with energy
	if doll.torch_life < 25.0:
		var best_lamp: Node2D = null
		var best_lamp_dist: float = INF
		for lamp_area in get_tree().get_nodes_in_group("lamps"):
			if not is_instance_valid(lamp_area):
				continue
			if "available_energy" in lamp_area and lamp_area.available_energy > 5.0:
				var d: float = doll.global_position.distance_to(lamp_area.global_position)
				if d < best_lamp_dist:
					best_lamp_dist = d
					best_lamp = lamp_area
		if best_lamp:
			target = best_lamp
			msg = "My candle is low—the candle stand is that way!"

	# 2. Otherwise compare nearest bead vs nearest key (keys weighted 0.75x)
	if not target:
		var best_bead: Node2D = _find_nearest_in_group("beads", doll.global_position)
		var best_key: Node2D = _find_nearest_in_group("keys", doll.global_position)
		var bead_dist: float = doll.global_position.distance_to(best_bead.global_position) if best_bead else INF
		var key_dist: float = doll.global_position.distance_to(best_key.global_position) if best_key else INF
		if best_key and key_dist * 0.75 < bead_dist:
			target = best_key
			msg = "I sense a key over in that direction!"
		elif best_bead:
			target = best_bead
			msg = "I feel a bead shimmering that way..."
		elif best_key:
			target = best_key
			msg = "I sense a key over in that direction!"

	if not target:
		return

	GameState.hints_remaining -= 1
	_update_badge()
	cooldown = 3.5

	if ResourceLoader.exists("res://audio/thought_blips/raindrop_bell.wav"):
		GameState.play_sfx("res://audio/thought_blips/raindrop_bell.wav", -10.0, 1.0)
	else:
		GameState.play_sfx("res://audio/bead_collect.mp3", -20.0, 1.45, 0.5)

	GameState.request_bubble.emit(msg, "hint_active")

	var visual := HintVisual.new()
	visual.doll_ref = doll
	visual.start_pos = doll.global_position
	visual.target_pos = target.global_position
	main_ref.add_child(visual)

func _find_nearest_in_group(group_name: String, origin: Vector2) -> Node2D:
	var best: Node2D = null
	var best_dist: float = INF
	for node in get_tree().get_nodes_in_group(group_name):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var d: float = origin.distance_to(node.global_position)
		if d < best_dist:
			best_dist = d
			best = node
	return best
