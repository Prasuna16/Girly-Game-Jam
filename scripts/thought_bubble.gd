extends MarginContainer

# This variable will be set by the Doll when she 'speaks'
var target_node: Node2D = null

# Offset to place the bubble above the Doll's head
@export var offset: Vector2 = Vector2(0, -70)

@onready var label: Label = $MarginContainer/Label
@onready var background = $NinePatchRect

var is_typing := false
var char_timer := 0.0
var char_interval := 0.032
var total_chars := 0
var blip_counter := 0
var hold_timer := -1.0
var blip_player: AudioStreamPlayer = null

static var blip_stream: AudioStreamWAV = null

static func _get_blip_stream() -> AudioStreamWAV:
	if blip_stream != null:
		return blip_stream
	var mix_rate := 22050
	var duration := 0.065
	var sample_count := int(mix_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(mix_rate)
		var norm := float(i) / float(sample_count - 1)
		var attack := minf(1.0, norm / 0.12)
		var decay := exp(-norm * 4.5)
		var env := attack * decay
		var wave := sin(TAU * 330.0 * t) + 0.12 * sin(TAU * 660.0 * t) * exp(-norm * 8.0)
		var sample := int(clampf(wave * env * 0.22, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	blip_stream = wav
	return blip_stream

func _ready():
	blip_player = AudioStreamPlayer.new()
	blip_player.stream = _get_blip_stream()
	blip_player.volume_db = -19.0
	add_child(blip_player)

	# Start invisible and small for the "Pop" effect
	modulate.a = 0
	scale = Vector2(0.5, 0.5)
	
	# Ensure the bubble is centered on its own anchor point
	pivot_offset = size / 2

func _process(delta):
	# This keeps the bubble pinned to the Doll even as she moves,
	# but keeps the text sharp because it's in the CanvasLayer.
	if target_node and is_instance_valid(target_node):
		var screen_pos = target_node.get_global_transform_with_canvas().origin
		# Position calculation: Doll's Screen Position + Vertical Offset - Half the Bubble's Width
		global_position = screen_pos + offset - (size / 2)
	else:
		# If the doll disappears, the bubble should too
		queue_free()
		return

	if is_typing:
		char_timer += delta
		while char_timer >= char_interval and is_typing:
			char_timer -= char_interval
			var next_idx: int = label.visible_characters
			label.visible_characters = next_idx + 1
			if next_idx < label.text.length():
				var ch: String = label.text[next_idx]
				if ch != " " and ch != "." and ch != "," and ch != "!" and ch != "?" and ch != "…" and ch != "—":
					blip_counter += 1
					if blip_counter >= 3:
						blip_counter = 0
						if blip_player:
							blip_player.pitch_scale = randf_range(0.94, 1.08)
							blip_player.play()
			if label.visible_characters >= total_chars:
				is_typing = false
				hold_timer = 2.0
	elif hold_timer > 0.0:
		hold_timer -= delta
		if hold_timer <= 0.0:
			hold_timer = -1.0
			hide_bubble()

func show_text(content: String):
	label.text = content
	label.visible_characters = 0
	
	# 1. Wait a single frame for Godot to calculate the new text size
	await get_tree().process_frame
	if not is_instance_valid(self):
		return
	
	# 2. Update pivot now that we know the new size (for a perfect center pop)
	pivot_offset = size / 2
	
	# 3. The "Gold & Pink" Pop Animation
	var tween = create_tween().set_parallel(true)
	# Fade in
	tween.tween_property(self, "modulate:a", 1.0, 0.18)
	# Pop scale (uses TRANS_BACK for a slight "bounce")
	tween.tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# 4. Begin typewriter reveal
	total_chars = label.get_total_character_count()
	char_timer = 0.0
	blip_counter = 0
	hold_timer = -1.0
	is_typing = total_chars > 0
	if not is_typing:
		hold_timer = 2.0

func hide_bubble():
	is_typing = false
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_property(self, "scale", Vector2(0.7, 0.7), 0.3)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)
