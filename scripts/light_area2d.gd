extends Area2D

@export var max_lamp_energy: float = 100.0
@onready var available_energy: float = max_lamp_energy
@export var transfer_speed: float = 5.0

@onready var lamp_light = $"../LampLight2D"

var sound_cooldown: bool = false

var base_light_scale: float = 1.0
var sender_id = "lamp"
var hinted_lamp_limit: bool = false

func _ready():
	add_to_group("lamps")
	if lamp_light:
		base_light_scale = lamp_light.texture_scale

func _process(delta: float) -> void:
	var doll_is_here = false
	for body in get_overlapping_bodies():
		if body.name == "Doll":
			doll_is_here = true
			if available_energy > 0:
				# Only recharge if the Doll is below 100% (The Threshold)
				if body.torch_life < 98.0:
					play_recharge_sound()
					if not hinted_lamp_limit:
						hinted_lamp_limit = true
						GameState.request_bubble.emit("Recharging! Careful—this lamp has limited energy too.", sender_id)
					else:
						GameState.request_bubble.emit("Recharging my torch!", sender_id)
					transfer_logic(body, delta)
				else:
					GameState.request_bubble.emit("Torch already has enough energy!", sender_id)
			else:
				GameState.request_bubble.emit("The lamp has no more energy!", sender_id)

	if not doll_is_here:
		GameState.cancel_bubble.emit(sender_id)

func play_recharge_sound():
	# If the sound is already playing, don't start a new one
	if sound_cooldown:
		return
	
	# Play the sound via your GameState
	# Use a lower volume so it feels like a "hum"
	GameState.play_sfx("res://audio/charging_sound.mp3", -20.0, 1, 1)
	
	# Set the cooldown to true
	sound_cooldown = true
	
	# Wait for the length of the sound (1 second) then reset the cooldown
	await get_tree().create_timer(1.0).timeout
	sound_cooldown = false

func transfer_logic(doll, delta):
	var amount = transfer_speed * delta
	
	# Don't take more than the lamp has left
	amount = min(amount, available_energy)
	
	# 1. Fill the Doll
	doll.torch_life += amount
	doll.torch_life = min(doll.torch_life, 100.0)
	
	# 2. Drain the Lamp
	available_energy -= amount
	update_visuals()

func update_visuals():
	var energy_ratio = available_energy / max_lamp_energy
	
	# 1. Update the Light Node (already doing this)
	lamp_light.texture_scale = base_light_scale * energy_ratio
	lamp_light.energy = energy_ratio * 1.5 
	
	# 2. Smoothly fade the Sprite (The StaticBody/Lamp Stand)
	# We go from White (Full Color) to a Dim Greyish-Blue
	var dark_color = Color(0.3, 0.3, 0.4) # A "Night" tint
	var normal_color = Color(1.0, 1.0, 1.0) # Full brightness
	
	# This 'blends' the two colors based on how much energy is left
	get_parent().modulate = dark_color.lerp(normal_color, energy_ratio)
	
	# 3. Final Shutdown
	if available_energy <= 0:
		available_energy = 0
		lamp_light.enabled = false
		# Ensure it stays at the darkest color
		get_parent().modulate = dark_color
