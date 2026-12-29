extends Area2D

@export var max_lamp_energy: float = 100.0
@onready var available_energy: float = max_lamp_energy
@export var transfer_speed: float = 55.0
@export var passive_burn_rate: float = 0.22
@export var draft_burn_multiplier: float = 4.5

class CandleVisuals extends Node2D:
	var owner_area: Node = null
	var anim_time: float = 0.0

	func _ready() -> void:
		z_index = 6
		light_mask = 0
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat

	func _process(delta: float) -> void:
		anim_time += delta
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(owner_area):
			return
		var max_e: float = maxf(float(owner_area.max_lamp_energy), 1.0)
		var avail_e: float = float(owner_area.available_energy)
		var ratio: float = clampf(avail_e / max_e, 0.0, 1.0)
		var in_draft: bool = owner_area.in_draft
		var active_doll: Node2D = owner_area.active_doll
		var is_charging: bool = owner_area.is_charging

		if avail_e <= 0.0:
			return

		# 1. Super soft warm diffuse glow puddle under the side-table (no harsh geometric rings)
		draw_circle(Vector2(0.0, 4.0), 13.0, Color(1.0, 0.78, 0.36, 0.08 * ratio))

		# 2. Live flickering flame halo above the candle wick on top of the side-table
		var wind_sway: float = sin(anim_time * 22.0) * 1.5 + 1.1 if in_draft else sin(anim_time * 7.5) * 0.4
		var flame_pos := Vector2(wind_sway * 0.5, -6.5)
		var f_scale: float = lerpf(0.45, 1.0, ratio) * (1.0 + sin(anim_time * 14.0) * 0.12)
		draw_circle(flame_pos, 4.5 * f_scale, Color(1.0, 0.66, 0.22, 0.28))
		draw_circle(flame_pos + Vector2(wind_sway * 0.25, -0.4), 2.1 * f_scale, Color(1.0, 0.78, 0.28, 0.85))
		draw_circle(flame_pos + Vector2(wind_sway * 0.12, -0.15), 1.0 * f_scale, Color(1.0, 0.98, 0.82, 0.95))

		# 4. Streaming golden fire sparks from candle flame to Doll while recharging
		if is_charging and is_instance_valid(active_doll):
			var doll_local: Vector2 = to_local(active_doll.global_position + Vector2(0.0, -1.0))
			var to_doll: Vector2 = doll_local - flame_pos
			var perp := Vector2(-to_doll.y, to_doll.x).normalized() if to_doll.length_squared() > 0.1 else Vector2.UP
			var spark_count: int = 6
			for i in range(spark_count):
				var t: float = fmod(anim_time * 2.2 + float(i) / float(spark_count), 1.0)
				var arc_lift: float = sin(t * PI) * (5.5 if i % 2 == 0 else -5.5)
				var sp: Vector2 = flame_pos.lerp(doll_local, t) + perp * arc_lift
				var sa: float = sin(t * PI)
				draw_circle(sp, 2.1, Color(1.0, 0.72, 0.25, 0.55 * sa))
				draw_circle(sp, 1.05, Color(1.0, 0.98, 0.82, 0.95 * sa))

@onready var lamp_light: PointLight2D = $"../LampLight2D"

var base_light_scale: float = 1.6
var sender_id: String = "lamp"
var hinted_lamp_limit: bool = false
var hinted_draft: bool = false
var session_full: bool = false
var active_draft_ids: Dictionary = {}
var in_draft: bool = false
var is_charging: bool = false
var active_doll: Node2D = null
var anim_time: float = 0.0
var visuals: CandleVisuals = null
var parent_sprite: Sprite2D = null

func _ready() -> void:
	add_to_group("lamps")
	if lamp_light:
		base_light_scale = lamp_light.texture_scale
		lamp_light.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lamp_light.range_item_cull_mask = 3
		lamp_light.shadow_item_cull_mask = 1
		if OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("ios") or OS.has_feature("android") or DisplayServer.is_touchscreen_available():
			lamp_light.shadow_enabled = false
	parent_sprite = get_parent().get_node_or_null("Sprite2D")
	visuals = CandleVisuals.new()
	visuals.owner_area = self
	add_child(visuals)

func set_in_draft(draft_id: int, is_inside: bool) -> void:
	if is_inside:
		active_draft_ids[draft_id] = true
	else:
		active_draft_ids.erase(draft_id)
	in_draft = not active_draft_ids.is_empty()

func _is_level_active() -> bool:
	var main_node: Node = get_tree().root.find_child("Main", true, false)
	if main_node and "game_started" in main_node and not main_node.game_started:
		return false
	var doll_node: Node = get_tree().root.find_child("Doll", true, false)
	if doll_node:
		if ("won" in doll_node and doll_node.won) or ("failed" in doll_node and doll_node.failed):
			return false
	return true

func _process(delta: float) -> void:
	anim_time += delta

	# Passive burn (accelerated when exposed to a cold window draft)
	if available_energy > 0.0 and _is_level_active():
		var mult: float = draft_burn_multiplier if in_draft else 1.0
		available_energy = maxf(0.0, available_energy - passive_burn_rate * mult * delta)
		if in_draft and not hinted_draft and available_energy > 0.0:
			hinted_draft = true
			GameState.request_bubble.emit("The cold draft is blowing out the candle stand—move it or block the window!", "lamp_draft")

	var doll_is_here: bool = false
	var charging_now: bool = false
	var doll_body: Node2D = null
	for body in get_overlapping_bodies():
		if body.name == "Doll":
			doll_is_here = true
			doll_body = body
			if available_energy > 0.0:
				if session_full:
					body.torch_charging = false
					GameState.request_bubble.emit("My candle is brightly lit!", sender_id)
				elif float(body.torch_life) >= 99.5:
					session_full = true
					body.torch_charging = false
					GameState.request_bubble.emit("My candle is brightly lit!", sender_id)
				else:
					charging_now = true
					body.torch_charging = true
					if not hinted_lamp_limit:
						hinted_lamp_limit = true
						GameState.request_bubble.emit("Relighting my candle! Watch out—the stand's fire burns down too.", sender_id)
					else:
						GameState.request_bubble.emit("Relighting my candle!", sender_id)
					transfer_logic(body, delta)
					if float(body.torch_life) >= 100.0:
						session_full = true
						body.torch_charging = false
						charging_now = false
			else:
				body.torch_charging = false
				GameState.request_bubble.emit("No energy left in this candle!", sender_id)

	if not doll_is_here and is_instance_valid(active_doll):
		active_doll.torch_charging = false
	if not doll_is_here:
		session_full = false
		GameState.cancel_bubble.emit(sender_id)

	is_charging = charging_now
	active_doll = doll_body if doll_is_here else null
	update_visuals()

func transfer_logic(doll: Node, delta: float) -> void:
	var needed: float = 100.0 - float(doll.torch_life)
	var amount: float = minf(minf(transfer_speed * delta, needed), available_energy)
	doll.torch_life = minf(float(doll.torch_life) + amount, 100.0)
	doll.torch_changed.emit(doll.torch_life)
	available_energy = maxf(0.0, available_energy - amount)

func update_visuals() -> void:
	var energy_ratio: float = clampf(available_energy / maxf(max_lamp_energy, 1.0), 0.0, 1.0)
	var flicker: float = 1.0 + sin(anim_time * (20.0 if in_draft else 8.5)) * (0.14 if in_draft else 0.06)

	if parent_sprite:
		parent_sprite.frame = 0 if available_energy > 0.0 else 1

	if lamp_light:
		if available_energy > 0.0:
			lamp_light.enabled = true
			lamp_light.texture_scale = base_light_scale * lerpf(0.30, 1.0, energy_ratio)
			lamp_light.energy = lerpf(0.30, 1.05, energy_ratio) * flicker
		else:
			lamp_light.enabled = false

	var dark_color := Color(0.45, 0.42, 0.50)
	var normal_color := Color(1.0, 1.0, 1.0)
	get_parent().modulate = dark_color.lerp(normal_color, energy_ratio if available_energy > 0.0 else 0.0)
