class_name KartPhysics
extends RefCounted
## Physique arcade déterministe + spécification hors-piste / récupération
## (docs/wiki/Comportement-Hors-Piste.md). Aucune dépendance au rendu.

const INPUT_NEUTRAL := {"throttle": 0.0, "steer": 0.0, "drift": false}


static func end_drift(kart: Kart, events: Array, reward: bool) -> void:
	if kart.drifting:
		var tier := kart.drift_tier
		if reward and tier > 0:
			var b := Tuning.mini_turbo_for_tier(tier)
			kart.boost_time = maxf(kart.boost_time, b)
			kart.special_charge = minf(Tuning.SPECIAL_MAX, kart.special_charge + Tuning.SPECIAL_MINITURBO_BONUS * float(tier))
			events.append({"type": "miniturbo", "kart_id": kart.id, "value": tier})
	kart.drifting = false
	kart.drift_charge = 0.0
	kart.drift_tier = 0


static func _perform_respawn(kart: Kart, track: TrackData, events: Array, reason: String) -> void:
	var old_s := kart.s
	var safe: Dictionary = track.choose_safe_point(kart.s)
	kart.last_respawn_old_s = old_s
	kart.x = float(safe["x"])
	kart.z = float(safe["z"])
	kart.heading = float(safe["heading"])
	kart.y = 0.0
	kart.vy = 0.0
	kart.s = Tuning.wrap_s(float(safe["s"]), track.length)
	kart.lateral = 0.0
	kart.on_road = true
	kart._proj_hint = kart.s
	kart.speed = Tuning.MAX_SPEED * Tuning.RECOVERY_SPEED_FACTOR
	kart.boost_time = 0.0
	kart.turbo_immune = 0.0
	kart.spin_time = 0.0
	kart.stall_time = 0.0
	kart.slow_time = 0.0
	kart.slow_factor = 1.0
	kart.drifting = false
	kart.drift_charge = 0.0
	kart.drift_tier = 0
	kart.offroad_time = 0.0
	kart.recovery_active = false
	kart.recovery_timer = 0.0
	kart.stuck_timer = 0.0
	kart.wrong_way_timer = 0.0
	kart.wrong_way_warned = false
	kart.air_time = 0.0
	kart.invuln_time = Tuning.RECOVERY_INVULN
	kart.respawn_transition = Tuning.RECOVERY_TRANSITION
	kart.respawn_count += 1
	kart.last_respawn_s = kart.s
	kart.last_respawn_speed = kart.speed
	events.append({"type": "respawn", "kart_id": kart.id, "reason": reason, "s": kart.s, "old_s": old_s, "speed": kart.speed})


static func step(kart: Kart, input: Dictionary, track: TrackData, dt: float, events: Array) -> void:
	var throttle_in := clampf(float(input.get("throttle", 0.0)), -1.0, 1.0)
	var steer_in := clampf(float(input.get("steer", 0.0)), -1.0, 1.0)
	var drift_in := bool(input.get("drift", false))

	kart.boost_pad_cooldown = maxf(0.0, kart.boost_pad_cooldown - dt)
	kart.ramp_cooldown = maxf(0.0, kart.ramp_cooldown - dt)
	kart.item_cooldown = maxf(0.0, kart.item_cooldown - dt)
	kart.wall_cooldown = maxf(0.0, kart.wall_cooldown - dt)
	kart.box_cooldown = maxf(0.0, kart.box_cooldown - dt)
	kart.invuln_time = maxf(0.0, kart.invuln_time - dt)
	kart.respawn_transition = maxf(0.0, kart.respawn_transition - dt)
	if kart.slow_time > 0.0:
		kart.slow_time = maxf(0.0, kart.slow_time - dt)
		if kart.slow_time <= 0.0:
			kart.slow_factor = 1.0
	if kart.shield_time > 0.0:
		kart.shield_time = maxf(0.0, kart.shield_time - dt)
	if kart.magnet_time > 0.0:
		kart.magnet_time = maxf(0.0, kart.magnet_time - dt)

	# --- Kart touché : perte de contrôle temporaire ---
	if kart.spin_time > 0.0:
		kart.spin_time = maxf(0.0, kart.spin_time - dt)
		kart.heading += 6.0 * dt * float(kart.drift_dir if kart.drift_dir != 0 else 1)
		kart.yaw_spin_visual += 8.0 * dt
		kart.speed = move_toward(kart.speed, 0.0, 16.0 * dt)
		kart.boost_time = 0.0
		kart.turbo_immune = 0.0
		end_drift(kart, events, false)
		kart.drift_visual = move_toward(kart.drift_visual, 0.0, dt * 2.4)
		kart.x += sin(kart.heading) * kart.speed * dt
		kart.z += cos(kart.heading) * kart.speed * dt
		_finish_step_position(kart, track, dt, throttle_in, events)
		return

	var boosting := kart.boost_time > 0.0
	kart.boost_time = maxf(0.0, kart.boost_time - dt)
	kart.turbo_immune = maxf(0.0, kart.turbo_immune - dt)

	if kart.stall_time > 0.0:
		kart.stall_time = maxf(0.0, kart.stall_time - dt)
		throttle_in = 0.0

	# --- Drift (3 paliers : bleu 0,6 s / orange 1,3 s / rose 2,1 s) ---
	var can_start := drift_in and absf(kart.speed) > Tuning.DRIFT_MIN_SPEED and absf(steer_in) > 0.15 and kart.y <= 0.002
	if can_start and not kart.drifting:
		kart.drifting = true
		kart.drift_dir = int(signf(steer_in)) if steer_in != 0.0 else 1
		kart.drift_charge = 0.0
		kart.drift_tier = 0
	if kart.drifting:
		if not drift_in or absf(kart.speed) < 6.5:
			end_drift(kart, events, true)
		else:
			if absf(kart.speed) > Tuning.DRIFT_MIN_SPEED and (kart.on_road or kart.drift_tier < 1):
				kart.drift_charge += dt
			var tier := 0
			if kart.drift_charge >= Tuning.DRIFT_TIER3:
				tier = 3
			elif kart.drift_charge >= Tuning.DRIFT_TIER2:
				tier = 2
			elif kart.drift_charge >= Tuning.DRIFT_TIER1:
				tier = 1
			if tier > kart.drift_tier:
				kart.drift_tier = tier
				events.append({"type": "drift%d" % tier, "kart_id": kart.id, "value": tier})
			kart.drift_score += absf(kart.speed) * dt * (1.0 + 0.35 * float(kart.drift_tier))
			kart.special_charge = minf(Tuning.SPECIAL_MAX, kart.special_charge + Tuning.SPECIAL_DRIFT_RATE * dt)

	# --- Vitesse cible ---
	var class_mul: float = kart.speed_class_mul
	var stats_mul: float = kart.stat_speed * class_mul * kart.difficulty_speed_mul
	var max_target := 0.0
	if boosting:
		max_target = Tuning.MAX_SPEED_BOOST * stats_mul
	elif kart.on_road:
		max_target = Tuning.MAX_SPEED * stats_mul
	else:
		max_target = Tuning.MAX_SPEED * stats_mul * Tuning.OFFROAD_SPEED_FACTOR
	if kart.slow_time > 0.0:
		max_target *= kart.slow_factor

	if throttle_in > 0.0:
		if kart.speed < max_target:
			var a := Tuning.ACCEL * kart.stat_accel * (Tuning.BOOST_ACCEL_MUL if boosting else 1.0) * throttle_in
			if not kart.on_road and not boosting:
				a *= Tuning.OFFROAD_ACCEL_FACTOR
			if kart.slow_time > 0.0:
				a *= 0.8
			kart.speed = minf(max_target, kart.speed + a * dt)
		elif kart.speed > max_target:
			kart.speed = maxf(max_target, kart.speed - 7.0 * dt)
	elif throttle_in < 0.0:
		if kart.speed > 0.0:
			kart.speed = maxf(0.0, kart.speed - Tuning.BRAKE * -throttle_in * dt)
		else:
			kart.speed = maxf(-Tuning.MAX_REVERSE, kart.speed - Tuning.ACCEL * 0.6 * -throttle_in * dt)
	else:
		var drag := Tuning.DRAG if kart.on_road else Tuning.OFFROAD_DRAG
		kart.speed = move_toward(kart.speed, 0.0, drag * dt)
	if not kart.on_road and not boosting and throttle_in >= 0.0 and kart.speed > max_target:
		kart.speed = maxf(max_target, kart.speed - 8.0 * dt)

	# --- Direction ---
	var speed_factor := clampf(absf(kart.speed) / 9.0, 0.0, 1.0) * (-1.0 if kart.speed < 0.0 else 1.0)
	var drift_mul := (Tuning.DRIFT_TURN_MULT if kart.on_road else Tuning.DRIFT_OFFROAD_MULT) if kart.drifting else 1.0
	var air_mul := 0.35 if kart.y > 0.002 else 1.0
	kart.heading += steer_in * speed_factor * Tuning.TURN_RATE * kart.stat_handling * drift_mul * air_mul * dt

	# --- Rampe ---
	if kart.y <= 0.001 and kart.ramp_cooldown <= 0.0 and kart.speed > 6.0:
		var ds := Tuning.signed_delta_s(kart.s, track.ramp_s, track.length)
		if absf(ds) < 2.4 and absf(kart.lateral) < 2.2:
			kart.vy = Tuning.JUMP_VELOCITY
			kart.y = 0.01
			kart.ramp_cooldown = 1.5
			end_drift(kart, events, false)
			events.append({"type": "jump", "kart_id": kart.id})

	# --- Boost pads ---
	if kart.boost_pad_cooldown <= 0.0 and kart.y < 0.6 and kart.speed > 0.0:
		for pad in track.boost_pads:
			var ds2 := Tuning.signed_delta_s(kart.s, float(pad["s"]), track.length)
			if absf(ds2) < float(pad["half_length"]) and absf(kart.lateral - float(pad["lateral"])) < float(pad["half_width"]) + 0.5:
				kart.boost_time = maxf(kart.boost_time, Tuning.BOOST_PAD_DURATION)
				kart.boost_pad_cooldown = 0.6
				events.append({"type": "boost", "kart_id": kart.id, "value": "pad"})
				break

	# --- Intégration + saut ---
	kart.x += sin(kart.heading) * kart.speed * dt
	kart.z += cos(kart.heading) * kart.speed * dt
	if kart.y > 0.0 or kart.vy > 0.0:
		kart.vy -= Tuning.GRAVITY * dt
		kart.y += kart.vy * dt
		kart.air_time += dt
		if kart.y <= 0.0:
			kart.y = 0.0
			var impact := absf(kart.vy)
			kart.vy = 0.0
			if kart.air_time > 0.2:
				events.append({"type": "land", "kart_id": kart.id, "value": impact})
			kart.air_time = 0.0
	else:
		kart.air_time = 0.0

	_finish_step_position(kart, track, dt, throttle_in, events)


static func _finish_step_position(kart: Kart, track: TrackData, dt: float, throttle_in: float, events: Array) -> void:
	var proj: Dictionary = track.project(kart.x, kart.z, kart._proj_hint)
	kart.s = float(proj["s"])
	kart.lateral = float(proj["lateral"])
	kart.on_road = absf(kart.lateral) <= track.half_width
	kart._proj_hint = kart.s

	# --- Collisions avec le décor ---
	if kart.y < 1.0:
		for ob in track.obstacles:
			var dx := kart.x - float(ob["x"])
			var dz := kart.z - float(ob["z"])
			var dist := sqrt(dx * dx + dz * dz)
			var min_dist := float(ob["radius"]) + 0.9
			if dist < min_dist and dist > 0.00001:
				var push := (min_dist - dist) / dist
				kart.x += dx * push
				kart.z += dz * push
				kart.speed *= 0.82
				end_drift(kart, events, false)
				if kart.wall_cooldown <= 0.0:
					events.append({"type": "wall", "kart_id": kart.id})
					kart.wall_cooldown = 0.45
				proj = track.project(kart.x, kart.z, kart._proj_hint)
				kart.s = float(proj["s"])
				kart.lateral = float(proj["lateral"])
				kart.on_road = absf(kart.lateral) <= track.half_width
				kart._proj_hint = kart.s

	if not kart.on_road:
		kart.offroad_time += dt
	else:
		kart.offroad_time = 0.0

	# --- Hors corridor : chrono 1,5 s puis replacement (annulé si retour) ---
	var limit: float = track.corridor_limit(kart.s)
	var outside := absf(kart.lateral) > limit
	if kart.recovery_active:
		if not outside:
			kart.recovery_active = false
			kart.recovery_timer = 0.0
			events.append({"type": "recovery_cancelled", "kart_id": kart.id})
		else:
			kart.recovery_timer -= dt
			if kart.recovery_timer <= 0.0:
				_perform_respawn(kart, track, events, "recovery")
	elif outside:
		kart.recovery_active = true
		kart.recovery_timer = Tuning.RECOVERY_TIMER
		events.append({"type": "recovery_started", "kart_id": kart.id})

	# --- Kart bloqué : 2,0 s avec accélération demandée ---
	if not kart.recovery_active and kart.spin_time <= 0.0 and kart.stall_time <= 0.0:
		if absf(kart.speed) < Tuning.STUCK_SPEED and throttle_in > 0.5:
			kart.stuck_timer += dt
			if kart.stuck_timer >= Tuning.STUCK_TIME:
				kart.stuck_timer = 0.0
				_perform_respawn(kart, track, events, "blocked")
		else:
			kart.stuck_timer = 0.0
	else:
		kart.stuck_timer = 0.0

	# --- Mauvais sens : alerte 1,0 s, replacement 4,0 s ---
	if not kart.recovery_active and not kart.recovery_timer > 0.0:
		var smp: Dictionary = track.sample(kart.s)
		var tx := float(smp["tx"])
		var tz := float(smp["tz"])
		var dot := tx * sin(kart.heading) + tz * cos(kart.heading)
		if dot < Tuning.WRONG_WAY_DOT and absf(kart.speed) > 2.0 and kart.spin_time <= 0.0:
			kart.wrong_way_timer += dt
			if kart.wrong_way_timer >= Tuning.WRONG_WAY_WARN and not kart.wrong_way_warned:
				kart.wrong_way_warned = true
				events.append({"type": "wrong_way_warn", "kart_id": kart.id})
			if kart.wrong_way_timer >= Tuning.WRONG_WAY_RESET:
				kart.wrong_way_timer = 0.0
				_perform_respawn(kart, track, events, "wrong_way")
		else:
			kart.wrong_way_timer = 0.0
			kart.wrong_way_warned = false

	# --- Visuel ---
	var target_visual := float(kart.drift_dir) * 0.28 if kart.drifting else 0.0
	kart.drift_visual = move_toward(kart.drift_visual, target_visual, dt * 1.8)
	kart.wheel_spin += (kart.speed * dt) / 0.4
	if kart.spin_time <= 0.0 and not kart.recovery_active:
		kart.yaw_spin_visual = 0.0
