extends CanvasLayer

var vignette_rect: TextureRect
var frame_border: Panel
var spirit_cursor: TextureRect
var mode_tween: Tween
var is_doll_mode: bool = true

func _ready() -> void:
	layer = 10
	_build_visuals()
	_apply_mode(GameState.doll_mode, true)

func _build_visuals() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Radial vignette overlay
	var vig_grad := Gradient.new()
	vig_grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	vig_grad.colors = PackedColorArray([
		Color(1, 1, 1, 0.0),
		Color(1, 1, 1, 0.18),
		Color(1, 1, 1, 0.85)
	])
	var vig_tex := GradientTexture2D.new()
	vig_tex.gradient = vig_grad
	vig_tex.fill = GradientTexture2D.FILL_RADIAL
	vig_tex.fill_from = Vector2(0.5, 0.5)
	vig_tex.fill_to = Vector2(0.5, 0.0)
	vig_tex.width = 256
	vig_tex.height = 256

	vignette_rect = TextureRect.new()
	vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette_rect.texture = vig_tex
	vignette_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette_rect.stretch_mode = TextureRect.STRETCH_SCALE
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette_rect)

	# Soft glowing dollhouse frame border (visible in Human mode)
	frame_border = Panel.new()
	frame_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame_border.offset_left = 14
	frame_border.offset_top = 14
	frame_border.offset_right = -14
	frame_border.offset_bottom = -14
	frame_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border_style := StyleBoxFlat.new()
	border_style.bg_color = Color(0, 0, 0, 0)
	border_style.border_color = Color(0.68, 0.82, 1.0, 0.55)
	border_style.set_border_width_all(4)
	border_style.set_corner_radius_all(22)
	border_style.shadow_color = Color(0.55, 0.75, 1.0, 0.35)
	border_style.shadow_size = 14
	frame_border.add_theme_stylebox_override("panel", border_style)
	root.add_child(frame_border)

	# Subtle glowing spirit/hand cursor for Human mode
	var cur_grad := Gradient.new()
	cur_grad.offsets = PackedFloat32Array([0.0, 0.35, 0.65, 1.0])
	cur_grad.colors = PackedColorArray([
		Color(0.95, 0.98, 1.0, 0.55),
		Color(0.65, 0.82, 1.0, 0.35),
		Color(0.65, 0.82, 1.0, 0.12),
		Color(0.65, 0.82, 1.0, 0.0)
	])
	var cur_tex := GradientTexture2D.new()
	cur_tex.gradient = cur_grad
	cur_tex.fill = GradientTexture2D.FILL_RADIAL
	cur_tex.fill_from = Vector2(0.5, 0.5)
	cur_tex.fill_to = Vector2(1.0, 0.5)
	cur_tex.width = 64
	cur_tex.height = 64

	spirit_cursor = TextureRect.new()
	spirit_cursor.texture = cur_tex
	spirit_cursor.size = Vector2(56, 56)
	spirit_cursor.pivot_offset = Vector2(28, 28)
	spirit_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spirit_cursor.modulate.a = 0.0
	root.add_child(spirit_cursor)

func set_doll_mode(doll_mode: bool) -> void:
	_apply_mode(doll_mode, false)

func _apply_mode(doll_mode: bool, instant: bool) -> void:
	is_doll_mode = doll_mode
	var target_vig := Color(1.0, 0.72, 0.80, 0.22) if doll_mode else Color(0.38, 0.58, 0.95, 0.42)
	var target_frame_a := 0.0 if doll_mode else 1.0
	var target_cursor_a := 0.0 if doll_mode else 1.0

	if mode_tween:
		mode_tween.kill()
	if instant:
		vignette_rect.modulate = target_vig
		frame_border.modulate.a = target_frame_a
		spirit_cursor.modulate.a = target_cursor_a
		return

	mode_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	mode_tween.tween_property(vignette_rect, "modulate", target_vig, 0.45)
	mode_tween.tween_property(frame_border, "modulate:a", target_frame_a, 0.45)
	mode_tween.tween_property(spirit_cursor, "modulate:a", target_cursor_a, 0.3)

func _process(delta: float) -> void:
	if is_doll_mode or not spirit_cursor:
		return
	var target_pos := get_viewport().get_mouse_position() - (spirit_cursor.size * 0.5)
	spirit_cursor.global_position = spirit_cursor.global_position.lerp(target_pos, min(1.0, delta * 22.0))
	var pulse := 1.0 + sin(Time.get_ticks_msec() * 0.006) * 0.08
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		pulse *= 1.25
	spirit_cursor.scale = Vector2(pulse, pulse)
