extends PointLight2D

var max_light_energy: float = 1.18
var raised_boost: float = 0.0
var round_tex: Texture2D = null
var arc_tex: ImageTexture = null

@onready var doll: Node = get_parent()

func _build_directional_candle_texture(size_px: int) -> ImageTexture:
	var img: Image = Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var half: float = float(size_px) * 0.5
	for y in range(size_px):
		for x in range(size_px):
			var nx: float = (float(x) + 0.5 - half) / half
			var ny: float = (float(y) + 0.5 - half) / half
			var r: float = sqrt(nx * nx + ny * ny)
			var cos_a: float = nx / maxf(r, 0.0001)
			var forward_factor: float = clampf((cos_a + 1.0) * 0.5, 0.0, 1.0)
			# Blend smoothly to full brightness near the Doll's center so there's no hard seam
			var center_blend: float = clampf(1.0 - (r / 0.12), 0.0, 1.0)
			var f_eff: float = lerpf(forward_factor, 1.0, center_blend)
			var max_r: float = lerpf(0.38, 1.0, pow(f_eff, 0.72))
			var t: float = clampf(1.0 - (r / max_r), 0.0, 1.0)
			var shade_blend: float = clampf(1.0 - (r / 0.14), 0.0, 1.0)
			var shade: float = lerpf(lerpf(0.58, 1.0, forward_factor), 1.0, shade_blend)
			var v: float = pow(t, 1.25) * shade
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	color = Color(1.0, 0.84, 0.58, 1.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	range_item_cull_mask = 3 # Illuminate world (layer 1) and door visuals (layer 2)
	shadow_item_cull_mask = 1 # Cast shadows on world only so doors aren't self-shadowed
	round_tex = texture
	var tex_size: int = round_tex.get_width() if round_tex else 64
	arc_tex = _build_directional_candle_texture(tex_size)
	texture = arc_tex if GameState.doll_mode else round_tex
	rotation = PI * 0.5
	# PointLight2D shadow_enabled breaks on iOS/iPadOS/mobile WebGL2 in Godot 4
	if OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("ios") or OS.has_feature("android") or DisplayServer.is_touchscreen_available():
		shadow_enabled = false

func _process(delta: float) -> void:
	# Swap between forward-biased directional arc (Doll Mode) and full 360° (Human Mode)
	var desired_tex: Texture2D = arc_tex if GameState.doll_mode else round_tex
	if desired_tex and texture != desired_tex:
		texture = desired_tex

	# Smoothly rotate toward Doll's movement or facing direction
	var target_angle: float = rotation
	if is_instance_valid(doll):
		if "velocity" in doll and (doll.velocity as Vector2).length() > 5.0:
			target_angle = (doll.velocity as Vector2).angle()
		elif "facing_row" in doll:
			match int(doll.facing_row):
				0:
					target_angle = PI * 0.5
				1:
					target_angle = -PI * 0.5
				2:
					target_angle = 0.0
				3:
					target_angle = PI
	rotation = lerp_angle(rotation, target_angle, minf(1.0, delta * 10.0))
	var target_pos: Vector2 = Vector2.from_angle(rotation) * 2.5 if GameState.doll_mode else Vector2.ZERO
	position = position.lerp(target_pos, minf(1.0, delta * 10.0))

	# Power Ratio (0.0 to 1.0)
	var power: float = clampf(float(doll.torch_life) / 100.0, 0.0, 1.0)
	raised_boost = lerpf(raised_boost, 0.0 if GameState.doll_mode else 1.0, minf(1.0, delta * 6.0))

	# Warm vintage candlelight tint that deepens to amber-orange when low
	color = Color(1.0, 0.68, 0.38, 1.0).lerp(Color(1.0, 0.84, 0.58, 1.0), clampf(power / 0.45, 0.0, 1.0))

	# Smooth Scaling
	texture_scale = lerpf(0.65, 3.85, power) * lerpf(1.0, 1.15, raised_boost)

	# Organic candlelight flicker (stronger when dying)
	if doll.torch_life < 30:
		var flicker: float = randf_range(0.85, 1.15)
		energy = power * max_light_energy * flicker * lerpf(1.0, 0.85, raised_boost)
	else:
		var gentle: float = 1.0 + sin(float(Time.get_ticks_msec()) * 0.009) * 0.03
		energy = power * max_light_energy * gentle * lerpf(1.0, 0.85, raised_boost)

	# Blackout
	if doll.torch_life <= 0:
		energy = 0
