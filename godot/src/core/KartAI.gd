class_name KartAI
extends RefCounted
## IA des adversaires : trajectoire, freinage selon courbure, drift, items et
## capacité spéciale. Mêmes règles et chronos hors-piste que le joueur.


static func compute_input(kart: Kart, race: RaceState, dt: float) -> Dictionary:
	var out := {"throttle": 1.0, "steer": 0.0, "drift": false, "item": false, "item_back": false, "special": false}
	if not kart.ai_active:
		return out
	var track: TrackData = race.track
	var diff: Dictionary = Content.difficulty_def(race.difficulty)
	var mul: float = float(diff.get("ai", 0.94))
	if bool(diff.get("rubber", true)):
		var ref_human: Kart = race.human_karts[0] if race.human_karts.size() > 0 else race.karts[0]
		var gap: float = kart.race_dist - ref_human.race_dist
		if gap < -6.0:
			mul += minf(Tuning.RUBBER_AHEAD_MAX, 0.01 + (-gap) * 0.00025)
		elif gap > 6.0:
			mul -= minf(Tuning.RUBBER_BEHIND_MAX, gap * 0.0002)
	kart.ai_speed_mul = mul
	kart.difficulty_speed_mul = mul

	# Suivi de trajectoire (lookahead)
	var ahead_s: float = kart.s + Tuning.AI_LOOKAHEAD_BASE + maxf(0.0, kart.speed) * Tuning.AI_LOOKAHEAD_FACTOR
	var target: Dictionary = track.world_at(ahead_s, kart.ai_line)
	var dx: float = float(target["x"]) - kart.x
	var dz: float = float(target["z"]) - kart.z
	var desired: float = atan2(dx, dz)
	var diff_angle: float = Tuning.wrap_angle(desired - kart.heading)
	var steer: float = clampf(diff_angle * 2.4, -1.0, 1.0)

	var curve: float = track.turn_curvature(kart.s, 20.0)
	var safe_speed: float = clampf(26.0 * mul - curve * 15.0, 11.0, 30.0)
	var throttle := 1.0
	if kart.speed > safe_speed + 1.5:
		throttle = -0.25
	if absf(diff_angle) > 1.2 and kart.speed > 10.0:
		throttle = 0.2
	var drift: bool = kart.on_road and absf(diff_angle) > 0.28 and kart.speed > 13.0 and curve > 0.25

	# Items
	kart.ai_item_timer -= dt
	var item := false
	var item_back := false
	if kart.items.size() > 0 and kart.ai_item_timer <= 0.0 and kart.spin_time <= 0.0:
		var kind: String = kart.items[0]
		var ahead := false
		var behind := false
		var leader = race.kart_ahead_of(kart)
		var chaser = race.kart_behind(kart)
		if leader != null:
			var ds: float = Tuning.signed_delta_s(kart.s, leader.s, track.length)
			ahead = ds > 0.0 and ds < 45.0
		if chaser != null:
			var ds2: float = Tuning.signed_delta_s(kart.s, chaser.s, track.length)
			behind = ds2 < 0.0 and ds2 > -20.0
		match kind:
			"turbo", "shell_magnet":
				if curve < 0.35 and kart.on_road:
					item = true
				elif kart.ai_item_timer < -3.0:
					item = true
			"coconut_rocket", "beach_bolt":
				if ahead:
					item = true
				elif kart.ai_item_timer < -2.5:
					item = true
			"beach_ball":
				if ahead:
					item = true
				elif behind and race.rng.randf() < 0.5:
					item = true
					item_back = true
				elif kart.ai_item_timer < -2.5:
					item = true
			"oil", "melon_mine":
				if behind:
					item = true
				elif kart.position == 1 and leader == null:
					item = true
					item_back = true
				elif kart.ai_item_timer < -2.2:
					item = true
			"bubble_shield":
				if kart.position <= 3 or behind or kart.ai_item_timer < -1.5:
					item = true
			_:
				item = true
		if item:
			kart.ai_item_timer = 1.4

	# Capacité spéciale
	var special := false
	if kart.special_charge >= Tuning.SPECIAL_MAX and kart.special_charge > 0.0 and race.kart_ahead_of(kart) != null:
		special = true
	return {"throttle": throttle, "steer": steer, "drift": drift, "item": item, "item_back": item_back, "special": special}
