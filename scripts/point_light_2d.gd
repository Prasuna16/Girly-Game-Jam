extends PointLight2D

# These are your "Soul" variables
var max_light_energy = 1.2

@onready var doll = get_parent()

func _ready() -> void:
	# PointLight2D shadow_enabled breaks on iOS/iPadOS/mobile WebGL2 in Godot 4
	if OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("ios") or OS.has_feature("android") or DisplayServer.is_touchscreen_available():
		shadow_enabled = false

func _process(delta: float) -> void:
	# 2. Calculate the 'Power Ratio' (0.0 to 1.0)
	var power = doll.torch_life / 100.0
	
	# 3. Smooth Scaling (Your lerp was perfect!)
	# This makes the Gold/Pink glow shrink as she gets tired
	texture_scale = lerp(0.5, 3.5, power)
	
	# 4. The 'Dying Battery' Flicker
	if doll.torch_life < 30: # Start flickering a bit later for more tension
		var flicker = randf_range(0.85, 1.15)
		energy = power * max_light_energy * flicker
	else:
		# Keep it steady and warm when healthy
		energy = power * max_light_energy
	
	# 5. The 'Blackout'
	if doll.torch_life <= 0:
		energy = 0
