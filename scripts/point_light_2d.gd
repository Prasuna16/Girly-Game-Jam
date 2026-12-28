extends PointLight2D

# These are your "Soul" variables
var max_light_energy = 1.2
var raised_boost: float = 0.0

@onready var doll = get_parent()

func _ready() -> void:
	range_item_cull_mask = 3 # Illuminate world (layer 1) and door visuals (layer 2)
	shadow_item_cull_mask = 1 # Cast shadows on world only so doors aren't self-shadowed
	# PointLight2D shadow_enabled breaks on iOS/iPadOS/mobile WebGL2 in Godot 4
	if OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("ios") or OS.has_feature("android") or DisplayServer.is_touchscreen_available():
		shadow_enabled = false

func _process(delta: float) -> void:
	# 2. Calculate the 'Power Ratio' (0.0 to 1.0)
	var power = doll.torch_life / 100.0
	raised_boost = lerpf(raised_boost, 0.0 if GameState.doll_mode else 1.0, min(1.0, delta * 6.0))
	
	# 3. Smooth Scaling (Your lerp was perfect!)
	# This makes the Gold/Pink glow shrink as she gets tired
	texture_scale = lerp(0.5, 3.5, power) * lerpf(1.0, 1.45, raised_boost)
	
	# 4. The 'Dying Battery' Flicker
	if doll.torch_life < 30: # Start flickering a bit later for more tension
		var flicker = randf_range(0.85, 1.15)
		energy = power * max_light_energy * flicker * lerpf(1.0, 1.2, raised_boost)
	else:
		# Keep it steady and warm when healthy
		energy = power * max_light_energy * lerpf(1.0, 1.2, raised_boost)
	
	# 5. The 'Blackout'
	if doll.torch_life <= 0:
		energy = 0
