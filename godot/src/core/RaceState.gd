class_name RaceState
extends RefCounted
## Simulation complète d'une course ou d'un mode hors-ligne : karts, physique,
## IA, progressions, items, projectiles, dangers, fantôme local, drift attack,
## écran partagé 2 joueurs, classes de vitesse et miroir.

const NEUTRAL := {"throttle": 0.0, "steer": 0.0, "drift": false, "item": false, "item_back": false, "special": false}
const PICKUP_ORDER := ["turbo", "beach_ball", "oil", "coconut_rocket", "bubble_shield", "beach_bolt", "melon_mine", "shell_magnet"]

var track: TrackData
var track_id: String = "plage-des-surfers"
var mode: String = "race" # "race", "time_trial", "drift_attack"
var difficulty: String = "normal"
var speed_class: String = "150"
var mirror: bool = false
var total_laps: int = Tuning.TOTAL_LAPS
var players_count: int = 1
var steering_assist: bool = false
var career_event: Dictionary = {}

var karts: Array[Kart] = []
var human_karts: Array[Kart] = []
var projectiles: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var boxes: Array[Dictionary] = []
var coins: Array[Dictionary] = []

var phase: String = "countdown" # countdown, racing, finished
var countdown: float = Tuning.COUNTDOWN_START
var go_banner: float = 0.0
var time: float = 0.0
var events: Array = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var results: Array = []
var turbo_press_times: Array[float] = []
var last_count_shown: int = 4
var next_entity_id: int = 1

# Fantôme local (contre-la-montre)
var ghost_frames: Array = []
var ghost_playback: Array = []
var ghost_accum: float = 0.0

# Comptage des dépassements / classement
var _prev_positions: Dictionary = {}


func _init(p_track_id: String = "plage-des-surfers", settings: Dictionary = {}, seed_value: int = -1) -> void:
	track_id = p_track_id
	mode = String(settings.get("mode", "race"))
	if mode == "split_screen":
		mode = "race"
		settings["players"] = 2
	difficulty = String(settings.get("difficulty", "normal"))
	if not Content.DIFFICULTIES.has(difficulty):
		difficulty = "normal"
	speed_class = String(settings.get("speed_class", "150"))
	if not Content.SPEED_CLASSES.has(speed_class):
		speed_class = "150"
	mirror = bool(settings.get("mirror", false))
	players_count = clampi(int(settings.get("players", 1)), 1, 2)
	if mode != "race":
		players_count = 1
	steering_assist = bool(settings.get("steering_assist", false))
	career_event = settings.get("career_event", {})
	total_laps = int(settings.get("laps", 3 if mode == "race" else 2))
	total_laps = maxi(1, total_laps)
	track = TrackData.new(track_id, mirror)
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.seed = int(Time.get_unix_time_from_system() * 1000.0) ^ int(Time.get_ticks_usec())

	var driver1 := String(settings.get("driver", "koa"))
	if not Content.DRIVERS.has(driver1):
		driver1 = "koa"
	var driver2 := String(settings.get("driver2", "koa"))
	if not Content.DRIVERS.has(driver2):
		driver2 = "koa"
	var color := clampi(int(settings.get("color", 0)), 0, 1)
	_setup_karts(settings, driver1, driver2, color)
	ghost_playback = settings.get("ghost", [])
	if ghost_playback == null:
		ghost_playback = []
	_setup_runtime()
	update_ranking()


func _setup_karts(settings: Dictionary, driver1: String, driver2: String, color: int) -> void:
	var l: float = track.length
	var class_mul: float = Content.speed_mul_for(speed_class)
	var diff: Dictionary = Content.difficulty_def(difficulty)
	var slots := [[5.0, -1.8], [9.0, 1.8], [13.0, -1.8], [17.0, 1.8], [21.0, -1.8], [25.0, 1.8]]
	var next_id := 0
	var ai_count := 4 if mode == "race" else 0
	var ai_drivers := ["mako", "nui", "tala", "koa"]
	var ai_lines := [-1.4, 1.2, -0.6, 1.6]
	for i in range(ai_count):
		var k := Kart.new(next_id, String(Content.AI_NAMES[i]), false, -1, String(ai_drivers[i % ai_drivers.size()]), 2 + i % 4)
		k.ai_active = true
		k.ai_line = float(ai_lines[i % ai_lines.size()])
		k.ai_item_timer = 0.6 + rng.randf() * 1.6
		k.ai_turbo_start = rng.randf() < float(Tuning.AI_TURBO_START_CHANCE.get(difficulty, 0.5))
		k.ai_speed_mul = float(diff.get("ai", 0.94))
		k.speed_class_mul = class_mul
		var sl: Array = slots[i % slots.size()]
		k.place_on_track(track, l - float(sl[0]), float(sl[1]))
		k.position = i + 1
		karts.append(k)
		next_id += 1
	var human_slot_start := 4 if ai_count == 4 else 0
	for p in range(players_count):
		var drv := driver1 if p == 0 else driver2
		var col := color if p == 0 else 2
		var k2 := Kart.new(next_id, "Joueur 1" if p == 0 else "Joueur 2", true, p, drv, col)
		k2.speed_class_mul = class_mul
		k2.difficulty_speed_mul = 1.0
		var sl2: Array = slots[(human_slot_start + p) % slots.size()]
		var lat: float = 0.0 if (players_count == 1) else float(sl2[1])
		k2.place_on_track(track, l - float(sl2[0]), lat)
		k2.position = karts.size() + 1
		karts.append(k2)
		human_karts.append(k2)
		next_id += 1
	for p in range(players_count):
		turbo_press_times.append(-1.0)
		_prev_positions[human_karts[p].id] = human_karts[p].position
	if mode == "time_trial" and human_karts.size() > 0:
		var hk: Kart = human_karts[0]
		ghost_frames = [[0.0, hk.x, hk.z, hk.heading]]


func _setup_runtime() -> void:
	boxes.clear()
	coins.clear()
	projectiles.clear()
	hazards.clear()
	if mode == "race":
		for b in track.item_boxes:
			boxes.append({"id": int(b["id"]), "s": float(b["s"]), "x": b["x"], "z": b["z"], "active": true, "respawn": 0.0})
		for c in track.coins:
			coins.append({"id": int(c["id"]), "s": float(c["s"]), "x": c["x"], "z": c["z"], "active": true, "respawn": 0.0})


func drain_events() -> Array:
	var out: Array = events.duplicate()
	events.clear()
	return out


func get_player_kart(slot: int = 0) -> Kart:
	if slot >= 0 and slot < human_karts.size():
		return human_karts[slot]
	return human_karts[0] if human_karts.size() > 0 else karts[0]


func _ordered() -> Array:
	var arr: Array = karts.duplicate()
	arr.sort_custom(func(a: Kart, b: Kart) -> bool:
		if a.finished and b.finished:
			return a.finish_time < b.finish_time
		if a.finished:
			return true
		if b.finished:
			return false
		return a.race_dist > b.race_dist
	)
	return arr


func update_ranking() -> void:
	var ordered := _ordered()
	for idx in range(ordered.size()):
		var k: Kart = ordered[idx]
		var new_pos := idx + 1
		if k.started and not k.finished and _prev_positions.has(k.id):
			var old_pos := int(_prev_positions[k.id])
			if new_pos < old_pos:
				k.overtakes += old_pos - new_pos
				k.special_charge = minf(Tuning.SPECIAL_MAX, k.special_charge + 0.03 * float(old_pos - new_pos))
		k.position = new_pos
		_prev_positions[k.id] = new_pos


func get_leader() -> Kart:
	var ordered := _ordered()
	return ordered[0] if ordered.size() > 0 else null


func kart_ahead_of(kart: Kart) -> Variant:
	var ordered := _ordered()
	var idx := ordered.find(kart)
	if idx > 0:
		return ordered[idx - 1]
	return null


func kart_behind(kart: Kart) -> Variant:
	var ordered := _ordered()
	var idx := ordered.find(kart)
	if idx >= 0 and idx < ordered.size() - 1:
		return ordered[idx + 1]
	return null


func update(inputs: Dictionary, dt: float) -> void:
	if phase == "finished":
		return
	if phase == "countdown":
		_update_countdown(inputs, dt)
		return
	go_banner = maxf(0.0, go_banner - dt)
	time += dt
	for k in karts:
		if k.finished:
			continue
		var inp: Dictionary = NEUTRAL
		if k.is_human:
			var raw: Variant = inputs.get(k.player_slot, inputs.get(str(k.player_slot), NEUTRAL))
			inp = raw if typeof(raw) == TYPE_DICTIONARY else NEUTRAL
			if steering_assist:
				inp = _apply_steering_assist(k, inp)
		else:
			inp = KartAI.compute_input(k, self, dt)
		var prev_s: float = k.s
		KartPhysics.step(k, inp, track, dt, events)
		update_progress(k, prev_s)
		if bool(inp.get("item", false)):
			use_item(k, bool(inp.get("item_back", false)))
		if bool(inp.get("special", false)):
			use_special(k)

	_update_pickups(dt)
	_update_projectiles(dt)
	_update_hazards(dt)
	_resolve_kart_collisions()
	update_ranking()
	_update_ghost_recording(dt)

	# Fin de course : tous les humains ont terminé
	var all_humans_done := human_karts.size() > 0
	for hk in human_karts:
		if not hk.finished:
			all_humans_done = false
	if all_humans_done and phase == "racing":
		_finish_race()


func _update_countdown(inputs: Dictionary, dt: float) -> void:
	for p in range(players_count):
		var raw: Variant = inputs.get(p, inputs.get(str(p), NEUTRAL))
		var inp: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else NEUTRAL
		if float(inp.get("throttle", 0.0)) > 0.5 and turbo_press_times[p] < 0.0:
			turbo_press_times[p] = countdown
	var n: int = maxi(1, int(ceil(countdown)))
	if n < last_count_shown:
		last_count_shown = n
		events.append({"type": "count", "value": n})
	countdown -= dt
	if countdown > 0.0:
		return
	phase = "racing"
	go_banner = Tuning.GO_BANNER_TIME
	time = 0.0
	events.append({"type": "go"})
	for k in karts:
		k.lap_start_time = 0.0
		if not k.is_human and k.ai_turbo_start:
			k.boost_time = maxf(k.boost_time, Tuning.TURBO_START_BOOST)
			events.append({"type": "turbo_start", "kart_id": k.id})
	for p in range(players_count):
		var hk: Kart = human_karts[p]
		var press: float = turbo_press_times[p]
		if press >= 0.0:
			if press <= Tuning.TURBO_START_WINDOW:
				hk.boost_time = maxf(hk.boost_time, Tuning.TURBO_START_BOOST)
				events.append({"type": "turbo_start", "kart_id": hk.id})
			else:
				hk.stall_time = Tuning.STALL_DURATION
				events.append({"type": "stall", "kart_id": hk.id})


func _apply_steering_assist(kart: Kart, inp: Dictionary) -> Dictionary:
	var ahead: Dictionary = track.sample(kart.s + 8.0 + maxf(0.0, kart.speed) * 0.35)
	var desired: float = float(ahead["heading"])
	var diff: float = Tuning.wrap_angle(desired - kart.heading)
	if absf(diff) > 0.35:
		var out: Dictionary = inp.duplicate()
		out["steer"] = clampf(float(inp.get("steer", 0.0)) + signf(diff) * 0.35, -1.0, 1.0)
		return out
	return inp


func update_progress(kart: Kart, prev_s: float) -> void:
	var l: float = track.length
	var ds := Tuning.signed_delta_s(prev_s, kart.s, l)
	if absf(ds) < l * 0.5:
		kart.race_dist += ds
	if kart.finished:
		return
	# Checkpoints intermédiaires 1..3
	for i in range(1, 4):
		var cp: float = track.checkpoints[i]
		if prev_s < cp and kart.s >= cp and kart.s - prev_s < 100.0:
			kart.visited[i - 1] = true
	# Ligne de départ/arrivée (franchissement vers l'avant autour de s = 0)
	var crossed_start := prev_s > l - 6.0 and kart.s < 6.0 and (prev_s - kart.s) > l - 12.0
	if crossed_start:
		if not kart.started:
			kart.started = true
			kart.lap = 1
			kart.laps_done = 0
			kart.lap_start_time = time
			kart.visited = [false, false, false]
		elif kart.visited[0] and kart.visited[1] and kart.visited[2]:
			var lap_time: float = time - kart.lap_start_time
			if lap_time > 1.0:
				if kart.best_lap < 0.0 or lap_time < kart.best_lap:
					kart.best_lap = lap_time
			kart.laps_done += 1
			kart.lap_start_time = time
			kart.visited = [false, false, false]
			if kart.laps_done >= total_laps:
				kart.finished = true
				kart.finish_time = time
				events.append({"type": "finish", "kart_id": kart.id})
			else:
				kart.lap = kart.laps_done + 1
				events.append({"type": "lap", "kart_id": kart.id, "value": lap_time})


func force_finish_humans() -> void:
	for hk in human_karts:
		if not hk.finished:
			hk.finished = true
			hk.finish_time = maxf(time, 1.0)
			hk.laps_done = total_laps
			hk.lap = total_laps
			if hk.best_lap < 0.0:
				hk.best_lap = hk.finish_time
	if phase != "finished":
		_finish_race()


func _finish_race() -> void:
	phase = "finished"
	update_ranking()
	var ordered := _ordered()
	results.clear()
	for idx in range(ordered.size()):
		var k: Kart = ordered[idx]
		results.append({
			"position": idx + 1, "kart_id": k.id, "name": k.name,
			"is_player": k.is_human, "player_slot": k.player_slot,
			"driver_id": k.driver_id, "color_index": k.color_index,
			"finished": k.finished, "time": k.finish_time if k.finished else -1.0,
			"best_lap": k.best_lap, "coins": k.coins, "drift_score": k.drift_score,
			"overtakes": k.overtakes,
		})


# ---------------------------------------------------------------------------
# Items
# ---------------------------------------------------------------------------

func roll_item(position: int, total_karts: int, distance_behind_leader: float = 0.0) -> String:
	var pos_frac: float = clampf(float(position - 1) / float(maxi(1, total_karts - 1)), 0.0, 1.0)
	var dist_frac: float = clampf(distance_behind_leader / 60.0, 0.0, 1.0)
	var weights := {
		"turbo": 0.16 + pos_frac * 0.20 + dist_frac * 0.08,
		"beach_ball": 0.18 - pos_frac * 0.04,
		"oil": 0.20 - pos_frac * 0.12,
		"coconut_rocket": 0.08 + pos_frac * 0.08,
		"bubble_shield": 0.14 - pos_frac * 0.02,
		"beach_bolt": 0.06 + pos_frac * 0.06,
		"melon_mine": 0.14 - pos_frac * 0.10,
		"shell_magnet": 0.12 - pos_frac * 0.06,
	}
	var total_w := 0.0
	for id in PICKUP_ORDER:
		total_w += maxf(0.01, float(weights[id]))
	var r: float = rng.randf() * total_w
	var acc := 0.0
	for id in PICKUP_ORDER:
		acc += maxf(0.01, float(weights[id]))
		if r <= acc:
			return id
	return "turbo"


func use_item(kart: Kart, backwards: bool = false) -> void:
	if kart.items.size() == 0 or kart.item_cooldown > 0.0 or kart.spin_time > 0.0 or kart.finished:
		return
	var item: String = kart.items.pop_front()
	kart.item_cooldown = Tuning.ITEM_COOLDOWN
	var fx: float = sin(kart.heading)
	var fz: float = cos(kart.heading)
	events.append({"type": "item_use", "kart_id": kart.id, "item": item, "backwards": backwards})
	match item:
		"turbo":
			kart.boost_time = maxf(kart.boost_time, Tuning.BOOST_TURBO_DURATION)
			kart.turbo_immune = maxf(kart.turbo_immune, Tuning.BOOST_TURBO_DURATION)
			events.append({"type": "turbo", "kart_id": kart.id, "value": "item"})
		"beach_ball":
			var dir := -1.0 if backwards else 1.0
			_spawn_projectile("beach_ball", kart.x + fx * dir * 2.4, kart.z + fz * dir * 2.4, fx * dir, fz * dir, kart.id, -1, kart.s)
		"coconut_rocket":
			var target_kart: Variant = kart_behind(kart) if backwards else kart_ahead_of(kart)
			var t_id := -1
			var pdx := fx
			var pdz := fz
			if target_kart != null:
				t_id = target_kart.id
				var ddx: float = target_kart.x - kart.x
				var ddz: float = target_kart.z - kart.z
				var dl: float = sqrt(ddx * ddx + ddz * ddz)
				if dl > 0.001:
					pdx = ddx / dl
					pdz = ddz / dl
			_spawn_projectile("coconut_rocket", kart.x + fx * 2.2, kart.z + fz * 2.2, pdx, pdz, kart.id, t_id, kart.s)
		"oil":
			var off := 2.6 if backwards else -2.6
			hazards.append({"id": next_entity_id, "kind": "oil", "x": kart.x + fx * off, "z": kart.z + fz * off,
				"life": Tuning.OIL_LIFE, "owner_id": kart.id, "age": 0.0, "arm": 0.0})
			next_entity_id += 1
		"melon_mine":
			var off2 := 2.6 if backwards else -2.6
			hazards.append({"id": next_entity_id, "kind": "mine", "x": kart.x + fx * off2, "z": kart.z + fz * off2,
				"life": Tuning.MINE_LIFE, "owner_id": kart.id, "age": 0.0, "arm": Tuning.MINE_ARM_TIME})
			next_entity_id += 1
		"bubble_shield":
			kart.shield_time = maxf(kart.shield_time, Tuning.SHIELD_DURATION)
			kart.shield_visual = kart.shield_time
		"beach_bolt":
			for other in karts:
				if other.id == kart.id or other.finished:
					continue
				var ds := Tuning.signed_delta_s(kart.s, other.s, track.length)
				if ds > 0.0 and ds < 80.0:
					var res := _hit_slow(other, Tuning.BOLT_FACTOR, Tuning.BOLT_DURATION, "beach_bolt")
					if res != "ignored":
						events.append({"type": "item_hit", "kart_id": other.id, "owner_id": kart.id, "item": "beach_bolt", "blocked": res == "blocked"})
		"shell_magnet":
			kart.magnet_time = maxf(kart.magnet_time, Tuning.MAGNET_DURATION)
			events.append({"type": "magnet", "kart_id": kart.id})


func _spawn_projectile(kind: String, x: float, z: float, dx: float, dz: float, owner_id: int, target_id: int, hint_s: float) -> void:
	var speed: float = Tuning.ROCKET_SPEED if kind == "coconut_rocket" else Tuning.BALL_SPEED
	var life: float = Tuning.ROCKET_LIFE if kind == "coconut_rocket" else Tuning.BALL_LIFE
	projectiles.append({"id": next_entity_id, "kind": kind, "x": x, "z": z, "y": 1.1, "dx": dx, "dz": dz,
		"speed": speed, "life": life, "bounces": 0, "owner_id": owner_id, "age": 0.0,
		"target_id": target_id, "hint_s": hint_s})
	next_entity_id += 1


func _hit_spin(kart: Kart, duration: float, source_kind: String) -> String:
	if kart.finished or kart.invuln_time > 0.0:
		return "ignored"
	if kart.shield_time > 0.0:
		kart.shield_time = 0.0
		kart.shield_visual = 0.0
		events.append({"type": "shield_block", "kart_id": kart.id, "source": source_kind})
		return "blocked"
	var def_factor: float = clampf(2.0 - kart.stat_defense, 0.6, 1.25)
	var dur: float = duration * def_factor
	kart.spin_time = maxf(kart.spin_time, dur)
	kart.speed *= 0.45
	kart.boost_time = 0.0
	kart.turbo_immune = 0.0
	KartPhysics.end_drift(kart, events, false)
	return "applied"


func _hit_slow(kart: Kart, factor: float, duration: float, source_kind: String) -> String:
	if kart.finished or kart.invuln_time > 0.0:
		return "ignored"
	if kart.shield_time > 0.0:
		kart.shield_time = 0.0
		kart.shield_visual = 0.0
		events.append({"type": "shield_block", "kart_id": kart.id, "source": source_kind})
		return "blocked"
	kart.slow_factor = minf(kart.slow_factor if kart.slow_time > 0.0 else 1.0, factor)
	kart.slow_time = maxf(kart.slow_time, duration)
	return "applied"


func use_special(kart: Kart) -> void:
	if kart.special_charge < Tuning.SPECIAL_MAX or kart.finished:
		return
	kart.special_charge = 0.0
	var fx: float = sin(kart.heading)
	var fz: float = cos(kart.heading)
	events.append({"type": "special", "kart_id": kart.id, "driver": kart.driver_id, "name": kart.special_name})
	match kart.driver_id:
		"koa":
			for other in karts:
				if other.id == kart.id or other.finished:
					continue
				var ds := Tuning.signed_delta_s(kart.s, other.s, track.length)
				if ds > 0.0 and ds <= Tuning.VAGUE_RADIUS:
					var res := _hit_spin(other, Tuning.VAGUE_SPIN, "vague")
					if res != "ignored":
						events.append({"type": "item_hit", "kart_id": other.id, "owner_id": kart.id, "item": "vague", "blocked": res == "blocked"})
		"mako":
			kart.boost_time = maxf(kart.boost_time, 3.0)
			kart.turbo_immune = maxf(kart.turbo_immune, 3.0)
			events.append({"type": "turbo", "kart_id": kart.id, "value": "special"})
		"nui":
			kart.shield_time = maxf(kart.shield_time, 6.0)
			kart.shield_visual = kart.shield_time
			kart.magnet_time = maxf(kart.magnet_time, 4.0)
		"tala":
			for other in karts:
				if other.id == kart.id or other.finished:
					continue
				var ds2 := Tuning.signed_delta_s(kart.s, other.s, track.length)
				if ds2 > 0.0:
					var res2 := _hit_slow(other, Tuning.TALA_FACTOR, Tuning.TALA_DURATION, "tala")
					if res2 != "ignored":
						events.append({"type": "item_hit", "kart_id": other.id, "owner_id": kart.id, "item": "tala", "blocked": res2 == "blocked"})


func _update_pickups(dt: float) -> void:
	for box in boxes:
		if not bool(box["active"]):
			box["respawn"] = float(box["respawn"]) - dt
			if float(box["respawn"]) <= 0.0:
				box["active"] = true
			continue
		for k in karts:
			if k.finished or k.items.size() >= 2 or k.spin_time > 0.0 or k.box_cooldown > 0.0:
				continue
			var dx: float = k.x - float(box["x"])
			var dz: float = k.z - float(box["z"])
			if dx * dx + dz * dz < Tuning.ITEM_BOX_RADIUS * Tuning.ITEM_BOX_RADIUS:
				box["active"] = false
				box["respawn"] = Tuning.ITEM_BOX_RESPAWN
				k.box_cooldown = 0.5
				var leader := get_leader()
				var dist_behind: float = maxf(0.0, leader.race_dist - k.race_dist) if leader != null else 0.0
				var item := roll_item(k.position, karts.size(), dist_behind)
				k.items.append(item)
				events.append({"type": "item_box", "kart_id": k.id, "item": item})
				break
	for coin in coins:
		if not bool(coin["active"]):
			coin["respawn"] = float(coin["respawn"]) - dt
			if float(coin["respawn"]) <= 0.0:
				coin["active"] = true
			continue
		var moved := false
		for k in karts:
			if k.finished:
				continue
			var dxc: float = k.x - float(coin["x"])
			var dzc: float = k.z - float(coin["z"])
			var d2: float = dxc * dxc + dzc * dzc
			if d2 < Tuning.COIN_RADIUS * Tuning.COIN_RADIUS:
				coin["active"] = false
				coin["respawn"] = Tuning.COIN_RESPAWN
				k.coins += 1
				k.special_charge = minf(Tuning.SPECIAL_MAX, k.special_charge + Tuning.SPECIAL_COIN_BONUS)
				events.append({"type": "coin", "kart_id": k.id})
				break
			elif not moved and k.magnet_time > 0.0 and d2 < Tuning.MAGNET_RADIUS * Tuning.MAGNET_RADIUS:
				var d: float = sqrt(d2)
				var stepm: float = minf(d, Tuning.MAGNET_SPEED * dt)
				if d > 0.0001:
					coin["x"] = float(coin["x"]) + dxc / d * stepm
					coin["z"] = float(coin["z"]) + dzc / d * stepm
					moved = true
				if d - stepm < Tuning.COIN_RADIUS:
					coin["active"] = false
					coin["respawn"] = Tuning.COIN_RESPAWN
					k.coins += 1
					k.special_charge = minf(Tuning.SPECIAL_MAX, k.special_charge + Tuning.SPECIAL_COIN_BONUS)
					events.append({"type": "coin", "kart_id": k.id})
					break


func _update_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p["age"] = float(p["age"]) + dt
		p["life"] = float(p["life"]) - dt
		var kind: String = String(p["kind"])
		var dx: float = float(p["dx"])
		var dz: float = float(p["dz"])
		# Guidage de la coco-roquette vers sa cible
		if kind == "coconut_rocket" and int(p["target_id"]) >= 0:
			for k in karts:
				if k.id == int(p["target_id"]) and not k.finished:
					var tdx: float = k.x - float(p["x"])
					var tdz: float = k.z - float(p["z"])
					if tdx * tdx + tdz * tdz > 0.01:
						var cur_ang: float = atan2(dx, dz)
						var des_ang: float = atan2(tdx, tdz)
						var diff: float = Tuning.wrap_angle(des_ang - cur_ang)
						var step_ang: float = clampf(diff, -3.5 * dt, 3.5 * dt)
						var new_ang: float = cur_ang + step_ang
						dx = sin(new_ang)
						dz = cos(new_ang)
					break
		p["dx"] = dx
		p["dz"] = dz
		p["x"] = float(p["x"]) + dx * float(p["speed"]) * dt
		p["z"] = float(p["z"]) + dz * float(p["speed"]) * dt
		var px: float = float(p["x"])
		var pz: float = float(p["z"])
		var proj: Dictionary = track.project(px, pz, float(p["hint_s"]))
		p["hint_s"] = float(proj["s"])
		var lat: float = float(proj["lateral"])
		if kind == "beach_ball":
			var limit: float = track.corridor_limit(float(proj["s"])) - 0.4
			if absf(lat) > limit:
				var smp: Dictionary = track.sample(float(proj["s"]))
				var tx: float = float(smp["tx"])
				var tz: float = float(smp["tz"])
				var rx: float = tz
				var rz: float = -tx
				var v_lat: float = dx * rx + dz * rz
				var sgn: float = signf(lat)
				if (sgn > 0.0 and v_lat > 0.0) or (sgn < 0.0 and v_lat < 0.0):
					var ndx: float = dx - 2.0 * v_lat * rx
					var ndz: float = dz - 2.0 * v_lat * rz
					var ln: float = sqrt(ndx * ndx + ndz * ndz)
					if ln > 0.0001:
						p["dx"] = ndx / ln
						p["dz"] = ndz / ln
					p["bounces"] = int(p["bounces"]) + 1
					var inside: Dictionary = track.world_at(float(proj["s"]), sgn * (limit - 0.3))
					p["x"] = float(inside["x"])
					p["z"] = float(inside["z"])
					px = float(p["x"])
					pz = float(p["z"])
		var removed := float(p["life"]) <= 0.0 or (kind == "beach_ball" and int(p["bounces"]) > Tuning.BALL_MAX_BOUNCES)
		if not removed:
			for k in karts:
				if k.finished:
					continue
				if k.id == int(p["owner_id"]) and float(p["age"]) < 0.5:
					continue
				var dxk: float = k.x - px
				var dzk: float = k.z - pz
				var rad: float = Tuning.ROCKET_HIT_RADIUS if kind == "coconut_rocket" else Tuning.BALL_HIT_RADIUS
				if k.y < 1.8 and dxk * dxk + dzk * dzk < rad * rad:
					var dur: float = Tuning.SPIN_ROCKET if kind == "coconut_rocket" else Tuning.SPIN_BALL
					var res := _hit_spin(k, dur, kind)
					if res != "ignored":
						events.append({"type": "item_hit", "kart_id": k.id, "owner_id": int(p["owner_id"]), "item": kind, "blocked": res == "blocked"})
						removed = true
						break
		if removed:
			projectiles.remove_at(i)


func _update_hazards(dt: float) -> void:
	for i in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		h["age"] = float(h["age"]) + dt
		h["life"] = float(h["life"]) - dt
		var kind: String = String(h["kind"])
		var removed: bool = float(h["life"]) <= 0.0
		if not removed and float(h["age"]) >= float(h["arm"]):
			for k in karts:
				if k.finished:
					continue
				if k.id == int(h["owner_id"]) and float(h["age"]) < 0.5:
					continue
				if kind == "oil" and k.turbo_immune > 0.0:
					continue
				if k.y >= 1.2:
					continue
				var dx: float = k.x - float(h["x"])
				var dz: float = k.z - float(h["z"])
				var rad: float = Tuning.OIL_HIT_RADIUS if kind == "oil" else Tuning.MINE_HIT_RADIUS
				if dx * dx + dz * dz < rad * rad:
					var dur: float = Tuning.SPIN_OIL if kind == "oil" else Tuning.SPIN_MINE
					var res := _hit_spin(k, dur, kind)
					if res != "ignored":
						events.append({"type": "oil_hit" if kind == "oil" else "mine_hit", "kart_id": k.id,
							"owner_id": int(h["owner_id"]), "blocked": res == "blocked"})
						removed = true
						break
		if removed:
			hazards.remove_at(i)


func _resolve_kart_collisions() -> void:
	for i in range(karts.size()):
		for j in range(i + 1, karts.size()):
			var a: Kart = karts[i]
			var b: Kart = karts[j]
			if a.finished or b.finished or a.y > 0.8 or b.y > 0.8:
				continue
			var dx: float = b.x - a.x
			var dz: float = b.z - a.z
			var d: float = sqrt(dx * dx + dz * dz)
			if d >= Tuning.KART_COLLISION_DIST:
				continue
			if d < 0.0001:
				dx = 1.0
				dz = 0.0
				d = 1.0
			var overlap: float = (Tuning.KART_COLLISION_DIST - d) * 0.5
			var nx: float = dx / d
			var nz: float = dz / d
			a.x -= nx * overlap
			a.z -= nz * overlap
			b.x += nx * overlap
			b.z += nz * overlap
			a.speed *= 0.985
			b.speed *= 0.985


func _update_ghost_recording(dt: float) -> void:
	if mode != "time_trial" or human_karts.size() == 0:
		return
	var hk: Kart = human_karts[0]
	if hk.finished:
		return
	ghost_accum += dt
	while ghost_accum >= Tuning.GHOST_SAMPLE_INTERVAL:
		ghost_accum -= Tuning.GHOST_SAMPLE_INTERVAL
		ghost_frames.append([time, hk.x, hk.z, hk.heading])


func ghost_position_at(t: float) -> Dictionary:
	if ghost_playback.size() == 0:
		return {}
	var first: Array = ghost_playback[0]
	if t <= float(first[0]):
		return {"x": float(first[1]), "z": float(first[2]), "heading": float(first[3]), "visible": true}
	var last_i := ghost_playback.size() - 1
	for i in range(ghost_playback.size()):
		if float(ghost_playback[i][0]) > t:
			last_i = maxi(0, i - 1)
			var a: Array = ghost_playback[last_i]
			var b: Array = ghost_playback[i]
			var dt_seg: float = maxf(0.0001, float(b[0]) - float(a[0]))
			var f: float = clampf((t - float(a[0])) / dt_seg, 0.0, 1.0)
			return {"x": lerpf(float(a[1]), float(b[1]), f), "z": lerpf(float(a[2]), float(b[2]), f),
				"heading": float(a[3]) + Tuning.wrap_angle(float(b[3]) - float(a[3])) * f, "visible": true}
	var last: Array = ghost_playback[ghost_playback.size() - 1]
	return {"x": float(last[1]), "z": float(last[2]), "heading": float(last[3]), "visible": true}
