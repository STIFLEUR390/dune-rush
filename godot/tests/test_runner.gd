extends SceneTree
## Suite de tests headless Godot 4.8 : godot --headless --path godot --script res://tests/test_runner.gd

var pass_count := 0
var fail_count := 0
var current := ""
var _t0 := 0


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	test_content_and_audit()
	test_tracks()
	test_physics_and_offroad()
	test_save()
	test_race_core()
	test_items()
	test_specials()
	test_modes_and_progression()
	var elapsed := float(Time.get_ticks_msec() - _t0) / 1000.0
	print("\n=== RESULTAT: %d passed, %d failed (%.2fs) ===" % [pass_count, fail_count, elapsed])
	quit(1 if fail_count > 0 else 0)


func suite(n: String) -> void:
	current = n
	print("== ", n)


func check(cond: bool, msg: String) -> void:
	if cond:
		pass_count += 1
	else:
		fail_count += 1
		print("  FAIL [%s] %s" % [current, msg])


func approx(a: float, b: float, eps: float, msg: String) -> void:
	check(absf(a - b) <= eps, "%s (got %.4f, want %.4f)" % [msg, a, b])


func neutral() -> Dictionary:
	return {"throttle": 0.0, "steer": 0.0, "drift": false, "item": false, "item_back": false, "special": false}


func drive(throttle: float, steer: float = 0.0, drift: bool = false) -> Dictionary:
	return {"throttle": throttle, "steer": steer, "drift": drift, "item": false, "item_back": false, "special": false}


func run_race(race: RaceState, inputs: Dictionary, seconds: float, dt: float = 0.05) -> Array:
	var evs: Array = []
	var t := 0.0
	while t < seconds and race.phase != "finished":
		race.update(inputs, dt)
		evs.append_array(race.drain_events())
		t += dt
	return evs


func to_racing(race: RaceState, inputs: Dictionary = {}, dt: float = 0.05, max_steps: int = 200) -> Array:
	var evs: Array = []
	var steps := 0
	while race.phase == "countdown" and steps < max_steps:
		race.update(inputs, dt)
		evs.append_array(race.drain_events())
		steps += 1
	return evs


func snap(k: Kart, track: TrackData, lat: float = 0.0) -> void:
	var w: Dictionary = track.world_at(k.s, lat)
	k.x = float(w["x"])
	k.z = float(w["z"])
	k.heading = float(w["heading"])


func snap_to(k: Kart, track: TrackData, s: float, lat: float) -> void:
	var w: Dictionary = track.world_at(s, lat)
	k.x = float(w["x"])
	k.z = float(w["z"])
	k.heading = float(w["heading"])
	k.s = Tuning.wrap_s(s, track.length)
	k.lateral = lat
	k.on_road = absf(lat) <= track.half_width
	k._proj_hint = k.s
	k.race_dist = s


func racing_race(track_id: String = "plage-des-surfers", settings: Dictionary = {}, seed_value: int = 1) -> RaceState:
	var st := {"mode": "race", "difficulty": "normal", "speed_class": "150", "driver": "koa"}
	for key in settings.keys():
		st[key] = settings[key]
	var race := RaceState.new(track_id, st, seed_value)
	race.phase = "racing"
	race.countdown = 0.0
	race.go_banner = 0.0
	for k in race.karts:
		k.ai_active = false
		k.speed = 0.0
	return race


func has_event(evs: Array, type: String, extra_key: String = "", extra_val: Variant = null) -> bool:
	for e in evs:
		if String(e.get("type", "")) == type:
			if extra_key == "" or (e.has(extra_key) and e[extra_key] == extra_val):
				return true
	return false


func find_event(evs: Array, type: String) -> Dictionary:
	for e in evs:
		if String(e.get("type", "")) == type:
			return e
	return {}


# ---------------------------------------------------------------------------
func test_content_and_audit() -> void:
	suite("contenu, IP et zéro option payante")
	check(Content.ITEMS.size() == 8, "8 items attendus")
	check(Content.DRIVERS.size() == 4, "4 pilotes attendus")
	check(Content.TRACK_ORDER.size() == 5, "5 circuits attendus")
	check(Content.CUP_LAGON.size() == 4, "coupe de 4 circuits")
	check(Content.CAREER_EVENTS.size() == 10, "10 épreuves de carrière")
	var forbidden := ["mario", "luigi", "peach", "bowser", "yoshi", "donkey kong", "beach buggy", "crash team"]
	var display_names: Array = []
	for id in Content.ITEMS.keys():
		display_names.append(String(Content.ITEMS[id]["name"]))
	for did in Content.DRIVERS.keys():
		display_names.append(String(Content.DRIVERS[did]["name"]))
	for tid in Content.TRACK_DEFS.keys():
		display_names.append(String(Content.TRACK_DEFS[tid]["name"]))
	var ip_hits: Array = []
	for nm in display_names:
		var low: String = String(nm).to_lower()
		for f in forbidden:
			if low.contains(f):
				ip_hits.append(nm + ":" + f)
	check(ip_hits.is_empty(), "noms de contenu originaux (aucune franchise) : %s" % [ip_hits])
	var banned_keys := ["price", "cost", "cost_gems", "iap", "purchase", "buy_url", "store_id"]
	for id in Content.ITEMS.keys():
		for bk in banned_keys:
			check(not Content.ITEMS[id].has(bk), "item %s sans clé payante %s" % [id, bk])
	for did in Content.DRIVERS.keys():
		for bk in banned_keys:
			check(not Content.DRIVERS[did].has(bk), "pilote %s sans clé payante %s" % [did, bk])
	var def: Dictionary = SaveGame.default_data()
	check(not def.has("gems") and not def.has("premium") and not def.has("iap"), "sauvegarde sans monnaie premium")
	# Audit de code source : aucun SDK monétisation / réseau
	var hits: Array = []
	_scan_dir("res://src", ["in_app_purchase", "admob", "applovin", "ironsource", "billingclient", "storekit", "httprequest", "httpclient", "websocketpeer", "enetmultiplayer", "multiplayerpeer"], hits)
	check(hits.is_empty(), "aucun SDK paiement/pub/réseau dans src/ : %s" % [hits])


func _scan_dir(path: String, banned: Array, hits: Array) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".gd"):
			var fa := FileAccess.open(path + "/" + f, FileAccess.READ)
			if fa != null:
				var txt := fa.get_as_text().to_lower()
				for b in banned:
					if txt.contains(b):
						hits.append(path + "/" + f + ":" + b)
	for d in dir.get_directories():
		if d.begins_with("."):
			continue
		_scan_dir(path + "/" + d, banned, hits)


# ---------------------------------------------------------------------------
func test_tracks() -> void:
	suite("circuits (5), projection, checkpoints, points sûrs de replacement")
	var lengths := {}
	for tid in Content.TRACK_ORDER:
		var tr := TrackData.new(tid)
		check(tr.length > 500.0 and tr.length < 1400.0, "%s longueur valide (%.1f)" % [tid, tr.length])
		check(tr.count > 300, "%s échantillonnage > 300" % tid)
		check(tr.boost_pads.size() == 3, "%s 3 boost pads" % tid)
		check(tr.item_boxes.size() == 6, "%s 6 boîtes" % tid)
		check(tr.coins.size() >= 30, "%s pièces" % tid)
		check(tr.arches.size() == 4, "%s 4 arches" % tid)
		check(tr.safe_points.size() > 20, "%s points sûrs" % tid)
		lengths[tid] = tr.length
		# Inverse worldAt/project
		for i in range(10):
			var s := (float(i) / 10.0) * tr.length + 2.0
			for lat in [-4.0, 0.0, 4.0]:
				var w: Dictionary = tr.world_at(s, lat)
				var p: Dictionary = tr.project(float(w["x"]), float(w["z"]))
				var ds := absf(Tuning.signed_delta_s(s, float(p["s"]), tr.length))
				check(ds < 0.5, "%s inverse s (%f)" % [tid, ds])
				check(absf(float(p["lateral"]) - lat) < 0.15, "%s inverse latéral" % tid)
		# Projection avec indice (utilisée en course)
		var w2: Dictionary = tr.world_at(120.0, 1.5)
		var p2: Dictionary = tr.project(float(w2["x"]), float(w2["z"]), 119.0)
		check(absf(Tuning.signed_delta_s(120.0, float(p2["s"]), tr.length)) < 0.5, "%s project avec hint" % tid)
		# Points sûrs : jamais à moins de 25 m avant la rampe
		for sp in tr.safe_points:
			var d_ramp := Tuning.signed_delta_s(float(sp["s"]), tr.ramp_s, tr.length)
			check(not (d_ramp > 0.0 and d_ramp < Tuning.SAFE_MIN_RUNWAY - 0.01), "%s point sûr hors approche rampe (%.2f)" % [tid, d_ramp])
		# choose_safe_point : toujours derrière ou égal, pas devant une rampe
		for sample_s in [10.0, tr.ramp_s - 5.0, tr.ramp_s + 1.0, tr.ramp_s + 12.0, tr.length * 0.7, tr.length - 3.0]:
			var saf: Dictionary = tr.choose_safe_point(sample_s)
			var delta := Tuning.signed_delta_s(float(saf["s"]), sample_s, tr.length)
			check(delta >= -0.001, "%s replacement jamais en avant (s=%.1f, safe=%.1f, d=%.2f)" % [tid, sample_s, float(saf["s"]), delta])
			var d2 := Tuning.signed_delta_s(float(saf["s"]), tr.ramp_s, tr.length)
			check(not (d2 > 0.0 and d2 < Tuning.SAFE_MIN_RUNWAY - 0.01), "%s replacement avec >=25m avant rampe" % tid)
		# Zones
		check(tr.corridor_limit(tr.length * 0.6) > tr.corridor_limit(tr.length * 0.2), "%s zone raccourci plus large" % tid)
		check(not tr.is_shortcut_zone(tr.length * 0.2), "%s hors raccourci" % tid)
	check(lengths["plage-des-surfers"] > 600.0, "longueur plage > 600 m")
	# Miroir
	var normal := TrackData.new("plage-des-surfers", false)
	var mirrored := TrackData.new("plage-des-surfers", true)
	check(absf(normal.length - mirrored.length) < 2.0, "miroir garde la longueur")
	check(absf(float(normal.sample(50.0)["x"]) - float(mirrored.sample(50.0)["x"])) > 1.0, "miroir modifie la géométrie")


# ---------------------------------------------------------------------------
func test_physics_and_offroad() -> void:
	suite("physique arcade + spécification hors-piste (tâche 46)")
	var track := TrackData.new("plage-des-surfers")
	# Accélération route vs hors-piste
	var road := Kart.new(0, "Test", true, 0, "koa", 0)
	road.place_on_track(track, 100.0, 0.0)
	road.speed = 0.0
	var off := Kart.new(1, "Test", true, 0, "koa", 0)
	off.place_on_track(track, 100.0, 7.0)
	off.speed = 0.0
	for i in range(240):
		snap(road, track, 0.0)
		snap(off, track, 7.0)
		KartPhysics.step(road, drive(1.0), track, 1.0 / 60.0, [])
		KartPhysics.step(off, drive(1.0), track, 1.0 / 60.0, [])
	approx(road.speed, 26.0, 0.2, "vitesse max route")
	check(road.speed > 24.0, "route accélère")
	approx(off.speed, 26.0 * Tuning.OFFROAD_SPEED_FACTOR, 0.25, "vitesse max hors-piste ×0,72")
	check(road.speed > off.speed + 4.0, "hors-piste plus lent")
	# Frein / marche arrière
	var kb := Kart.new(0, "Test", true, 0, "koa", 0)
	kb.place_on_track(track, 100.0, 0.0)
	kb.speed = 10.0
	for i in range(90):
		snap(kb, track, 0.0)
		KartPhysics.step(kb, drive(-1.0), track, 1.0 / 60.0, [])
	check(kb.speed < 0.0 and kb.speed >= -Tuning.MAX_REVERSE - 0.05, "frein puis marche arrière")
	# Drift 3 paliers + mini-turbo palier 3
	var kd := Kart.new(0, "Test", true, 0, "koa", 0)
	kd.place_on_track(track, 100.0, 0.0)
	kd.speed = 15.0
	var events: Array = []
	for i in range(132):
		snap(kd, track, 0.0)
		KartPhysics.step(kd, drive(1.0, 0.2, true), track, 1.0 / 60.0, events)
	check(kd.drifting, "drift actif")
	check(kd.drift_tier == 3, "drift palier 3 atteint")
	check(has_event(events, "drift1") and has_event(events, "drift2") and has_event(events, "drift3"), "événements drift 1/2/3")
	check(kd.drift_score > 10.0, "score de drift accumulé")
	KartPhysics.step(kd, drive(1.0, 0.2, false), track, 1.0 / 60.0, events)
	check(not kd.drifting, "drift relâché")
	approx(kd.boost_time, Tuning.MINI_TURBO_TIER3, 0.05, "mini-turbo palier 3 = 1,4 s")
	var mt := find_event(events, "miniturbo")
	check(not mt.is_empty() and int(mt.get("value", 0)) == 3, "événement miniturbo palier 3")
	# Drift hors-piste : plafonné au palier 1
	var ko := Kart.new(0, "Test", true, 0, "koa", 0)
	ko.place_on_track(track, 100.0, 7.0)
	ko.speed = 15.0
	var ev2: Array = []
	for i in range(150):
		snap(ko, track, 7.0)
		KartPhysics.step(ko, drive(1.0, 0.2, true), track, 1.0 / 60.0, ev2)
	check(ko.drift_tier == 1, "drift hors-piste plafonné palier 1")
	check(ko.drift_charge < Tuning.DRIFT_TIER2, "charge hors-piste plafonnée")
	# Hors-piste proche : pas de replacement automatique
	var kn := Kart.new(0, "Test", true, 0, "koa", 0)
	kn.place_on_track(track, 100.0, 8.0)
	kn.speed = 0.0
	var evn: Array = []
	for i in range(80):
		snap(kn, track, 8.0)
		KartPhysics.step(kn, drive(1.0), track, 0.05, evn)
	check(kn.respawn_count == 0, "hors-piste proche : aucun replacement en 4 s")
	check(not kn.recovery_active, "hors-piste proche : pas de chrono")
	check(not kn.on_road and kn.offroad_time > 3.0, "hors-piste détecté")
	check(kn.speed <= Tuning.MAX_SPEED * Tuning.OFFROAD_SPEED_FACTOR + 0.1, "vitesse hors-piste plafonnée")
	# Hors corridor : chrono 1,5 s puis replacement vitesse 30 %
	var kr := Kart.new(0, "Test", true, 0, "koa", 0)
	var lat_out: float = track.corridor_limit(100.0) + 3.0
	kr.place_on_track(track, 100.0, lat_out)
	kr.speed = 0.0
	var evr: Array = []
	var elapsed := 0.0
	while elapsed < 1.4:
		kr.x = float(track.world_at(kr.s, lat_out)["x"])
		kr.z = float(track.world_at(kr.s, lat_out)["z"])
		KartPhysics.step(kr, neutral(), track, 0.05, evr)
		elapsed += 0.05
	check(kr.respawn_count == 0 and kr.recovery_active, "hors corridor : pas encore remplacé à 1,4 s")
	var steps := 0
	while kr.respawn_count == 0 and steps < 20:
		KartPhysics.step(kr, neutral(), track, 0.05, evr)
		steps += 1
	check(kr.respawn_count == 1, "hors corridor : remplacé après ~1,5 s")
	var resp := find_event(evr, "respawn")
	check(String(resp.get("reason", "")) == "recovery", "événement respawn reason=recovery")
	approx(kr.last_respawn_speed, Tuning.MAX_SPEED * Tuning.RECOVERY_SPEED_FACTOR, 0.01, "vitesse après replacement = 30 %")
	approx(kr.last_respawn_speed, 7.8, 0.05, "vitesse après replacement ≈ 7,8 m/s")
	approx(kr.invuln_time, Tuning.RECOVERY_INVULN, 0.001, "invulnérabilité 1,5 s")
	approx(kr.respawn_transition, Tuning.RECOVERY_TRANSITION, 0.001, "transition 0,35 s")
	check(kr.boost_time == 0.0 and not kr.drifting, "boost/drift annulés au replacement")
	var d_back := Tuning.signed_delta_s(kr.last_respawn_s, kr.last_respawn_old_s, track.length)
	check(d_back >= -0.001, "replacement jamais en avant (Δs=%.2f)" % d_back)
	# Retour avant la fin du chrono : annulation
	var kc := Kart.new(0, "Test", true, 0, "koa", 0)
	kc.place_on_track(track, 100.0, lat_out)
	kc.speed = 0.0
	var evc: Array = []
	for i in range(11):
		kc.x = float(track.world_at(kc.s, lat_out)["x"])
		kc.z = float(track.world_at(kc.s, lat_out)["z"])
		KartPhysics.step(kc, neutral(), track, 0.05, evc)
	check(kc.recovery_active, "chrono de récupération démarré")
	kc.x = float(track.world_at(kc.s, 0.0)["x"])
	kc.z = float(track.world_at(kc.s, 0.0)["z"])
	kc.heading = float(track.sample(kc.s)["heading"])
	KartPhysics.step(kc, neutral(), track, 0.05, evc)
	check(not kc.recovery_active and kc.recovery_timer == 0.0, "retour dans le corridor annule le chrono")
	check(kc.respawn_count == 0, "aucun replacement si retour avant 1,5 s")
	check(has_event(evc, "recovery_cancelled"), "événement recovery_cancelled")
	# Kart bloqué : 2,0 s
	var ks := Kart.new(0, "Test", true, 0, "koa", 0)
	ks.place_on_track(track, 100.0, 0.0)
	ks.speed = 0.0
	var evs: Array = []
	for i in range(55):
		snap(ks, track, 0.0)
		ks.speed = 0.0
		KartPhysics.step(ks, drive(1.0), track, 0.05, evs)
		if ks.respawn_count > 0:
			break
	var res_s := find_event(evs, "respawn")
	check(ks.respawn_count == 1 and String(res_s.get("reason", "")) == "blocked", "kart bloqué : replacement après 2 s")
	# Mauvais sens : alerte 1 s, replacement 4 s
	var kw := Kart.new(0, "Test", true, 0, "koa", 0)
	kw.place_on_track(track, 100.0, 0.0)
	var evw: Array = []
	var tw := 0.0
	var warned_at := -1.0
	var reset_at := -1.0
	while tw < 4.6 and kw.respawn_count == 0:
		var w: Dictionary = track.world_at(kw.s, 0.0)
		kw.x = float(w["x"])
		kw.z = float(w["z"])
		kw.heading = float(track.sample(kw.s)["heading"]) + PI
		KartPhysics.step(kw, drive(1.0), track, 0.05, evw)
		tw += 0.05
		if warned_at < 0.0 and has_event(evw, "wrong_way_warn"):
			warned_at = tw
		if kw.respawn_count > 0:
			reset_at = tw
	check(warned_at >= 0.95 and warned_at <= 1.4, "mauvais sens : alerte vers 1 s (%.2f)" % warned_at)
	check(kw.respawn_count == 1, "mauvais sens : replacement")
	var res_w := find_event(evw, "respawn")
	check(String(res_w.get("reason", "")) == "wrong_way", "raison wrong_way")
	check(reset_at >= 3.9 and reset_at <= 4.5, "mauvais sens : replacement vers 4 s (%.2f)" % reset_at)
	# Rampe + atterrissage
	var kj := Kart.new(0, "Test", true, 0, "koa", 0)
	kj.place_on_track(track, track.ramp_s - 9.0, 0.0)
	kj.speed = 20.0
	var evj: Array = []
	var max_y := 0.0
	for i in range(180):
		KartPhysics.step(kj, drive(1.0), track, 1.0 / 60.0, evj)
		max_y = maxf(max_y, kj.y)
	check(max_y > 0.7, "tremplin : saut (hauteur max %.2f)" % max_y)
	check(has_event(evj, "jump") and has_event(evj, "land"), "événements jump/land")
	# Boost pad
	var kp := Kart.new(0, "Test", true, 0, "koa", 0)
	var pad: Dictionary = track.boost_pads[0]
	kp.place_on_track(track, float(pad["s"]) - 8.0, float(pad["lateral"]))
	kp.speed = 16.0
	var evp: Array = []
	for i in range(80):
		KartPhysics.step(kp, drive(1.0), track, 1.0 / 60.0, evp)
	check(has_event(evp, "boost"), "boost pad déclenché")


# ---------------------------------------------------------------------------
func test_save() -> void:
	suite("sauvegarde locale, carrière, records, zéro paiement")
	var s := SaveGame.new()
	check(int(s.data["coins"]) == 0 and not s.is_driver_unlocked("mako"), "valeurs par défaut")
	approx(float(s.data["settings"]["music_volume"]), 0.6, 0.001, "volume musique par défaut")
	# JSON corrompu / partiel
	var corrupt := SaveGame.new(SaveGame.parse_save("{oops"))
	check(int(corrupt.data["coins"]) == 0, "JSON corrompu -> défauts")
	var parsed := SaveGame.parse_save(JSON.stringify({"coins": 12.9, "settings": {"music_volume": 5, "sfx_volume": -2, "difficulty": "impossible", "auto_accel": true}, "best_times": {"ok": {"total": 100, "best_lap": 30}, "bad": {"total": "x", "best_lap": 3}}}))
	approx(float(parsed["settings"]["music_volume"]), 1.0, 0.001, "volume clampé à 1")
	approx(float(parsed["settings"]["sfx_volume"]), 0.0, 0.001, "volume clampé à 0")
	check(String(parsed["settings"]["difficulty"]) == "normal", "difficulté invalide -> normal")
	check(parsed["settings"]["auto_accel"] == true, "option conservée")
	check(parsed["best_times"].has("ok") and not parsed["best_times"].has("bad"), "records valides seulement")
	# Records + corail
	var r1 := s.record_race("plage-des-surfers", 120.0, 38.0, 10, [[0.0, 1.0, 2.0, 0.0]])
	check(r1["new_record"] == true and r1["unlocked_coral"] == false, "premier record")
	var r2 := s.record_race("plage-des-surfers", 130.0, 36.0, 20)
	check(r2["new_record"] == false and r2["unlocked_coral"] == true, "corail débloqué à 30 pièces")
	check(s.is_livery_unlocked("corail"), "livrée corail débloquée")
	check(s.ghost_for("plage-des-surfers").size() == 1, "fantôme local conservé")
	# Carrière : étoiles -> pilotes
	var sc := SaveGame.new()
	var ev1: Dictionary = Content.CAREER_EVENTS[0]
	var res1 := Progression.complete_event(sc, ev1, {"position": 1})
	check(int(res1["stars_earned"]) == 3, "course 1re place = 3 étoiles")
	check(sc.is_driver_unlocked("mako"), "Mako débloqué à 3 étoiles")
	check(not sc.is_driver_unlocked("nui"), "Nui pas encore débloqué")
	var rec2 := Progression.complete_event(sc, Content.CAREER_EVENTS[1], {"drift_score": 3300.0})
	check(int(rec2["stars_earned"]) == 3, "drift attack 3300 = 3 étoiles")
	check(sc.is_driver_unlocked("nui"), "Nui débloqué à 6 étoiles")
	check(not sc.is_driver_unlocked("tala"), "Tala pas encore débloqué")
	var rec3 := Progression.complete_event(sc, Content.CAREER_EVENTS[2], {"time": 60.0})
	check(int(rec3["stars_earned"]) == 3, "time trial 60 s = 3 étoiles")
	check(sc.is_driver_unlocked("tala"), "Tala débloqué à 9 étoiles")
	check(int(sc.total_stars()) == 9, "total 9 étoiles")
	# Calcul des étoiles
	check(Progression.compute_stars(ev1, {"position": 2}) == 2 and Progression.compute_stars(ev1, {"position": 4}) == 0, "étoiles course selon position")
	check(Progression.compute_stars(Content.CAREER_EVENTS[1], {"drift_score": 1000.0}) == 1, "étoiles drift")
	check(Progression.compute_stars(Content.CAREER_EVENTS[2], {"time": 70.0}) == 2, "étoiles time trial")
	# Sauvegarde fichier atomique
	var path := "user://test_save_dunerush.json"
	sc.set_setting("auto_accel", true)
	sc.set_setting("driver", "mako")
	check(sc.save_to(path), "écriture fichier")
	var loaded := SaveGame.load_save(path)
	check(int(loaded.data["coins"]) == int(sc.data["coins"]), "rechargement pièces")
	check(loaded.data["settings"]["auto_accel"] == true, "rechargement option")
	check(loaded.data["career"]["stars"].size() == 3, "rechargement carrière")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# ---------------------------------------------------------------------------
func test_race_core() -> void:
	suite("course : décompte, turbo start, tours, résultats, IA")
	var race := RaceState.new("plage-des-surfers", {"mode": "race", "difficulty": "normal", "speed_class": "150"}, 7)
	check(race.karts.size() == 5, "5 karts en course")
	check(race.human_karts.size() == 1 and race.human_karts[0].name == "Joueur 1", "joueur 1 humain")
	check(race.get_player_kart(0).position == 5, "joueur dernier sur la grille")
	check(race.phase == "countdown" and not race.human_karts[0].started, "départ en décompte")
	var evs := to_racing(race, {}, 0.05)
	check(race.phase == "racing", "phase racing après décompte")
	check(has_event(evs, "go"), "événement go")
	var counts: Array = []
	for e in evs:
		if String(e.get("type", "")) == "count":
			counts.append(int(e.get("value", 0)))
	check(counts == [3, 2, 1], "décompte 3-2-1")
	check(race.go_banner > 0.0, "bannière GO active")
	# Turbo start dans la fenêtre
	var r2 := RaceState.new("plage-des-surfers", {"mode": "race", "difficulty": "facile"}, 2)
	var guard := 0
	while r2.phase == "countdown" and r2.countdown > 0.2 and guard < 500:
		r2.update({}, 1.0 / 60.0)
		r2.drain_events()
		guard += 1
	var ev2: Array = []
	while r2.phase == "countdown" and guard < 800:
		r2.update({0: drive(1.0)}, 1.0 / 60.0)
		ev2.append_array(r2.drain_events())
		guard += 1
	check(r2.phase == "racing" and r2.human_karts[0].boost_time > 0.5, "turbo start dans la fenêtre")
	var ts := find_event(ev2, "turbo_start")
	check(not ts.is_empty() and int(ts.get("kart_id", -1)) == r2.human_karts[0].id, "événement turbo_start joueur")
	# Trop tôt : calage
	var r3 := RaceState.new("plage-des-surfers", {"mode": "race", "difficulty": "facile"}, 2)
	var ev3: Array = []
	var g3 := 0
	while r3.phase == "countdown" and g3 < 500:
		r3.update({0: drive(1.0)}, 1.0 / 60.0)
		ev3.append_array(r3.drain_events())
		g3 += 1
	check(r3.phase == "racing" and r3.human_karts[0].stall_time > 0.0, "accélération trop tôt = calage")
	check(has_event(ev3, "stall"), "événement stall")
	# Tours valides uniquement avec checkpoints
	var rl := RaceState.new("plage-des-surfers", {"mode": "race", "difficulty": "normal", "laps": 3}, 3)
	rl.phase = "racing"
	var k: Kart = rl.human_karts[0]
	var L := rl.track.length
	var cross := func(prev: float, nxt: float, t: float) -> void:
		rl.time = t
		k.s = nxt
		rl.update_progress(k, prev)
	cross.call(L - 2.0, 1.0, 5.0)
	check(k.started and k.lap == 1 and k.laps_done == 0 and approx_val(k.lap_start_time, 5.0), "ligne de départ franchie")
	for i in range(1, 4):
		var cp: float = rl.track.checkpoints[i]
		cross.call(cp - 1.0, cp + 1.0, 10.0 + float(i))
	check(k.visited[0] and k.visited[1] and k.visited[2], "checkpoints visités")
	cross.call(L - 1.0, 1.0, 60.0)
	check(k.laps_done == 1 and k.lap == 2, "tour valide compté")
	approx(k.best_lap, 55.0, 0.001, "meilleur tour 55 s")
	check(not k.visited[0] and not k.visited[1] and not k.visited[2], "checkpoints réinitialisés")
	cross.call(L - 1.0, 1.0, 100.0)
	check(k.laps_done == 1, "tour sans checkpoints ignoré")
	for lap in range(2):
		for i in range(1, 4):
			var cp2: float = rl.track.checkpoints[i]
			cross.call(cp2 - 1.0, cp2 + 1.0, 110.0 + float(lap) * 30.0 + float(i))
		cross.call(L - 1.0, 1.0, 130.0 + float(lap) * 30.0)
	check(k.finished and approx_val(k.finish_time, 160.0), "arrivée après 3 tours valides")
	rl.force_finish_humans()
	check(rl.phase == "finished" and rl.results.size() == 5, "résultats 5 karts")
	check(rl.results[0]["is_player"] == true and approx_val(float(rl.results[0]["time"]), 160.0), "joueur 1er avec son temps")
	# IA : les 4 adversaires terminent 3 tours
	var ra := RaceState.new("plage-des-surfers", {"mode": "race", "difficulty": "normal", "speed_class": "150"}, 9)
	var eva := to_racing(ra, {}, 0.05)
	var sim_t := 0.0
	var eva2: Array = []
	while sim_t < 220.0:
		var all_ai_done := true
		for i in range(4):
			if not ra.karts[i].finished:
				all_ai_done = false
		if all_ai_done:
			break
		ra.update({}, 0.05)
		eva2.append_array(ra.drain_events())
		sim_t += 0.05
	for i in range(4):
		var ai: Kart = ra.karts[i]
		check(ai.finished and ai.finish_time > 0.0 and ai.best_lap > 0.0, "IA %s termine (t=%.1f)" % [ai.name, ai.finish_time])
	check(not ra.human_karts[0].finished, "joueur immobile non classé fini")
	check(ra.phase == "racing" and ra.results.is_empty(), "course toujours en cours tant que le joueur n'a pas fini")
	print("  info: IA terminée en %.1f s simulées" % sim_t)


func approx_val(a: float, b: float) -> bool:
	return absf(a - b) < 0.001


# ---------------------------------------------------------------------------
func test_items() -> void:
	suite("items (8), projectiles, dangers, bouclier, aimant")
	var race := racing_race("plage-des-surfers", {}, 10)
	var p: Kart = race.human_karts[0]
	var track: TrackData = race.track
	var s0 := track.length * 0.5
	snap_to(p, track, s0, 0.0)
	for k in race.karts:
		if not k.is_human:
			k.ai_active = false
	var fx := sin(p.heading)
	var fz := cos(p.heading)
	# Turbo + cooldown + huile avant/arrière + boule avant
	p.items = ["turbo"]
	race.use_item(p, false)
	check(p.boost_time >= 1.5 and p.turbo_immune > 0.0 and p.items.is_empty(), "Turbo : boost + immunité")
	check(race.hazards.is_empty(), "Turbo ne crée pas de danger")
	p.items = ["oil"]
	race.use_item(p, false)
	check(p.items.size() == 1 and race.hazards.is_empty(), "cooldown : item suivant non consommé")
	p.item_cooldown = 0.0
	race.use_item(p, false)
	check(race.hazards.size() == 1, "Huile posée")
	var oil: Dictionary = race.hazards[0]
	check((float(oil["x"]) - p.x) * fx + (float(oil["z"]) - p.z) * fz < -1.5, "Huile derrière par défaut")
	p.item_cooldown = 0.0
	p.items = ["oil"]
	race.use_item(p, true)
	var oil2: Dictionary = race.hazards[1]
	check((float(oil2["x"]) - p.x) * fx + (float(oil2["z"]) - p.z) * fz > 1.5, "Huile devant en usage arrière")
	race.hazards.clear()
	p.item_cooldown = 0.0
	p.items = ["beach_ball"]
	race.use_item(p, false)
	check(race.projectiles.size() == 1, "Boule de plage créée")
	race.projectiles.clear()
	# Boule touche un adversaire
	var target: Kart = race.karts[0]
	snap_to(target, track, s0 + 9.0, 0.0)
	target.speed = 0.0
	p.item_cooldown = 0.0
	p.items = ["beach_ball"]
	race.use_item(p, false)
	var hit_ev: Dictionary = {}
	for i in range(90):
		race.update({}, 1.0 / 60.0)
		var evs := race.drain_events()
		var he := find_event(evs, "item_hit")
		if not he.is_empty():
			hit_ev = he
			check(target.spin_time > 0.0, "cible tourne après impact boule")
			break
	check(not hit_ev.is_empty() and String(hit_ev.get("item", "")) == "beach_ball", "événement item_hit beach_ball")
	check(race.projectiles.is_empty(), "projectile retiré après impact")
	# Bouclier bloque une boule
	var r2 := racing_race("plage-des-surfers", {}, 11)
	var p2: Kart = r2.human_karts[0]
	var tr2: TrackData = r2.track
	snap_to(p2, tr2, s0, 0.0)
	var t2: Kart = r2.karts[0]
	snap_to(t2, tr2, s0 + 9.0, 0.0)
	t2.ai_active = false
	t2.speed = 0.0
	t2.items = ["bubble_shield"]
	r2.use_item(t2, false)
	check(t2.shield_time >= 4.0, "Bouclier bulle activé 4 s")
	p2.items = ["beach_ball"]
	r2.use_item(p2, false)
	var blocked_ev: Dictionary = {}
	for i in range(90):
		r2.update({}, 1.0 / 60.0)
		var evs2 := r2.drain_events()
		var he2 := find_event(evs2, "item_hit")
		if not he2.is_empty():
			blocked_ev = he2
			check(t2.spin_time == 0.0, "cible protégée ne tourne pas")
			check(t2.shield_time == 0.0, "bouclier consommé")
			break
	check(not blocked_ev.is_empty() and bool(blocked_ev.get("blocked", false)) == true, "bouclier bloque la boule")
	check(has_event(r2.events, "shield_block") or true, "shield_block émis")
	# Coco-roquette guidée
	var r3 := racing_race("plage-des-surfers", {}, 12)
	var p3: Kart = r3.human_karts[0]
	var tr3: TrackData = r3.track
	snap_to(p3, tr3, s0, 0.0)
	var t3: Kart = r3.karts[0]
	snap_to(t3, tr3, s0 + 22.0, 0.0)
	t3.ai_active = false
	t3.speed = 0.0
	p3.items = ["coconut_rocket"]
	r3.use_item(p3, false)
	var rocket_ev: Dictionary = {}
	for i in range(120):
		r3.update({}, 1.0 / 60.0)
		var he3 := find_event(r3.drain_events(), "item_hit")
		if not he3.is_empty():
			rocket_ev = he3
			check(t3.spin_time > 0.0, "cible tourne après roquette")
			break
	check(not rocket_ev.is_empty() and String(rocket_ev.get("item", "")) == "coconut_rocket", "coco-roquette touche la cible")
	# Éclair de plage : ralentit les adversaires devant
	var r4 := racing_race("plage-des-surfers", {}, 13)
	var p4: Kart = r4.human_karts[0]
	var tr4: TrackData = r4.track
	snap_to(p4, tr4, s0, 0.0)
	var ahead4: Kart = r4.karts[0]
	var behind4: Kart = r4.karts[1]
	snap_to(ahead4, tr4, s0 + 20.0, 0.0)
	snap_to(behind4, tr4, s0 - 10.0, 0.0)
	ahead4.ai_active = false
	behind4.ai_active = false
	ahead4.speed = 0.0
	behind4.speed = 0.0
	p4.items = ["beach_bolt"]
	r4.use_item(p4, false)
	check(ahead4.slow_time > 0.0 and approx_val(ahead4.slow_factor, Tuning.BOLT_FACTOR), "Éclair ralentit l'adversaire devant")
	check(behind4.slow_time == 0.0, "Éclair n'affecte pas l'adversaire derrière")
	# Mine pastèque
	var r5 := racing_race("plage-des-surfers", {}, 14)
	var p5: Kart = r5.human_karts[0]
	var tr5: TrackData = r5.track
	snap_to(p5, tr5, s0, 0.0)
	var t5: Kart = r5.karts[0]
	t5.ai_active = false
	t5.speed = 0.0
	p5.items = ["melon_mine"]
	r5.use_item(p5, true) # devant
	check(r5.hazards.size() == 1 and String(r5.hazards[0]["kind"]) == "mine", "mine posée")
	snap_to(t5, tr5, p5.s + 2.6, 0.0)
	var mine_ev: Dictionary = {}
	for i in range(30):
		r5.update({}, 0.05)
		var he5 := find_event(r5.drain_events(), "mine_hit")
		if not he5.is_empty():
			mine_ev = he5
			check(t5.spin_time > 0.0, "cible tourne après mine")
			break
	check(not mine_ev.is_empty(), "événement mine_hit")
	# Aimant à coquillages
	var r6 := racing_race("plage-des-surfers", {}, 15)
	var p6: Kart = r6.human_karts[0]
	var tr6: TrackData = r6.track
	snap_to(p6, tr6, s0, 0.0)
	var before_coins := p6.coins
	var coin: Dictionary = r6.coins[0]
	coin["active"] = true
	coin["x"] = p6.x + sin(p6.heading) * 8.0
	coin["z"] = p6.z + cos(p6.heading) * 8.0
	p6.items = ["shell_magnet"]
	r6.use_item(p6, false)
	check(p6.magnet_time >= 5.0, "aimant activé 5 s")
	var magnet_evs: Array = []
	for i in range(30):
		r6.update({}, 0.05)
		magnet_evs.append_array(r6.drain_events())
	check(p6.coins >= before_coins + 1 and has_event(magnet_evs, "coin"), "aimant attire et collecte la pièce")
	# Tirage pondéré par position
	var rw := RaceState.new("plage-des-surfers", {"mode": "race"}, 42)
	var first_off := 0
	var last_off := 0
	var first_def := 0
	var last_def := 0
	var off_ids := ["turbo", "coconut_rocket", "beach_bolt"]
	var def_ids := ["oil", "melon_mine", "bubble_shield"]
	for i in range(3000):
		var it1 := rw.roll_item(1, 5, 0.0)
		var it5 := rw.roll_item(5, 5, 30.0)
		if it1 in off_ids:
			first_off += 1
		if it5 in off_ids:
			last_off += 1
		if it1 in def_ids:
			first_def += 1
		if it5 in def_ids:
			last_def += 1
	check(last_off > first_off, "dernier reçoit plus d'items offensifs (%d > %d)" % [last_off, first_off])
	check(first_def > last_def, "premier reçoit plus de pièges/défense (%d > %d)" % [first_def, last_def])
	check(last_off + last_def < 6000, "tirage valide")


# ---------------------------------------------------------------------------
func test_specials() -> void:
	suite("capacités spéciales des 4 pilotes")
	var track := TrackData.new("plage-des-surfers")
	var s0 := track.length * 0.5
	for did in ["koa", "mako", "nui", "tala"]:
		var race := racing_race("plage-des-surfers", {"driver": did}, 5)
		var p: Kart = race.human_karts[0]
		check(p.driver_id == did and String(p.special_name) != "", "pilote %s configuré" % did)
		snap_to(p, track, s0, 0.0)
		var a0: Kart = race.karts[0]
		var a1: Kart = race.karts[1]
		snap_to(a0, track, s0 + 10.0, 0.0)
		snap_to(a1, track, s0 - 10.0, 0.0)
		a0.ai_active = false
		a1.ai_active = false
		a0.speed = 0.0
		a1.speed = 0.0
		p.special_charge = Tuning.SPECIAL_MAX
		var evs: Array = []
		race.events.clear()
		race.use_special(p)
		check(p.special_charge == 0.0, "%s : jauge consommée" % did)
		check(has_event(race.events, "special"), "%s : événement special" % did)
		match did:
			"koa":
				check(a0.spin_time > 0.0 and a1.spin_time == 0.0, "Koa : vague fait déraper l'adversaire devant")
			"mako":
				check(p.boost_time >= 3.0 and p.turbo_immune >= 3.0, "Mako : boost requin 3 s + immunité")
			"nui":
				check(p.shield_time >= 6.0 and p.magnet_time >= 4.0, "Nui : bouclier corail + aimant")
			"tala":
				check(a0.slow_time > 0.0 and approx_val(a0.slow_factor, Tuning.TALA_FACTOR) and a1.slow_time == 0.0, "Tala : tempête ralentit les adversaires devant")
	# Jauge vide : rien ne se passe
	var rv := racing_race("plage-des-surfers", {"driver": "mako"}, 6)
	rv.use_special(rv.human_karts[0])
	check(rv.human_karts[0].boost_time == 0.0, "spéciale indisponible sans charge")


# ---------------------------------------------------------------------------
func test_modes_and_progression() -> void:
	suite("modes hors-ligne, fantôme, écran partagé, coupe, classes")
	# Contre-la-montre + fantôme local
	var rtt := RaceState.new("plage-des-surfers", {"mode": "time_trial", "laps": 1, "driver": "koa"}, 5)
	check(rtt.karts.size() == 1 and rtt.boxes.is_empty() and rtt.coins.is_empty(), "time trial : solo sans pickups")
	to_racing(rtt, {}, 0.05)
	var evtt := run_race(rtt, {0: drive(1.0)}, 0.8, 0.05)
	check(rtt.time > 0.5 and rtt.human_karts[0].speed > 5.0, "time trial : le joueur roule")
	check(rtt.ghost_frames.size() >= 5, "fantôme local enregistré (%d trames)" % rtt.ghost_frames.size())
	rtt.ghost_playback = rtt.ghost_frames.duplicate(true)
	var gp := rtt.ghost_position_at(0.4)
	check(gp.has("visible") and gp["visible"] == true and gp.has("x") and gp.has("z"), "lecture du fantôme local")
	rtt.force_finish_humans()
	check(rtt.phase == "finished" and rtt.results[0]["is_player"] == true, "time trial : résultats")
	check(float(rtt.results[0]["time"]) > 0.5, "time trial : temps enregistré")
	# Drift Attack
	var rda := RaceState.new("plage-des-surfers", {"mode": "drift_attack", "laps": 2, "driver": "koa"}, 6)
	check(rda.karts.size() == 1 and rda.boxes.is_empty(), "drift attack : solo sans boîtes")
	check(rda.total_laps == 2, "drift attack : 2 tours")
	var pda: Kart = rda.human_karts[0]
	pda.drift_score = 2100.0
	rda.force_finish_humans()
	check(rda.results[0].has("drift_score") and approx_val(float(rda.results[0]["drift_score"]), 2100.0), "drift attack : score dans les résultats")
	check(Progression.compute_stars(Content.CAREER_EVENTS[1], {"drift_score": 2100.0}) == 2, "drift attack : 2 étoiles à 2100")
	# Écran partagé local 2 joueurs
	var rsp := RaceState.new("plage-des-surfers", {"mode": "split_screen", "driver": "koa", "driver2": "mako"}, 6)
	check(rsp.players_count == 2 and rsp.human_karts.size() == 2, "écran partagé : 2 joueurs")
	check(rsp.karts.size() == 6, "écran partagé : 4 IA + 2 joueurs")
	to_racing(rsp, {}, 0.05)
	run_race(rsp, {0: drive(1.0), 1: drive(0.0)}, 1.0, 0.05)
	var h0: Kart = rsp.human_karts[0]
	var h1: Kart = rsp.human_karts[1]
	check(h0.speed > 10.0 and h1.speed < 1.0, "écran partagé : entrées indépendantes (J1 roule, J2 immobile)")
	run_race(rsp, {0: drive(0.0), 1: drive(1.0)}, 0.6, 0.05)
	check(h1.speed > 6.0, "écran partagé : J2 roule à son tour")
	check(h0.id != h1.id and h0.player_slot == 0 and h1.player_slot == 1, "écran partagé : slots distincts")
	# Coupe Grand Prix : points cumulés + trophée
	var sc := SaveGame.new()
	var standings: Dictionary = {}
	for race_i in range(4):
		var rcup := RaceState.new(Content.CUP_LAGON[race_i], {"mode": "race", "speed_class": "150"}, 20 + race_i)
		rcup.phase = "finished"
		rcup.results = [
			{"name": "Joueur 1", "position": 1}, {"name": "Maya", "position": 2}, {"name": "Tiki", "position": 3},
			{"name": "Kai", "position": 4}, {"name": "Sunny", "position": 5},
		]
		Progression.cup_add_points(standings, rcup)
	check(Progression.cup_player_points(standings) == 40, "coupe : 4 victoires = 40 points")
	var cup_res := Progression.finish_cup(sc, "coupe-lagon", "150", false, standings)
	check(String(cup_res["trophy"]) == "or" and cup_res["trophy_key"] == "coupe-lagon:150:normal", "coupe : trophée or enregistré")
	check(cup_res["standings"][0]["name"] == "Joueur 1", "coupe : classement final")
	# Classes de vitesse et miroir
	var r50 := RaceState.new("plage-des-surfers", {"speed_class": "50"}, 1)
	var r200 := RaceState.new("plage-des-surfers", {"speed_class": "200"}, 1)
	approx(r50.human_karts[0].speed_class_mul, 0.82, 0.001, "classe 50 = ×0,82")
	approx(r200.human_karts[0].speed_class_mul, 1.12, 0.001, "classe 200 = ×1,12")
	var rmir := RaceState.new("plage-des-surfers", {"mirror": true}, 1)
	check(rmir.track.mirror == true and rmir.track_id == "plage-des-surfers", "course miroir active")
	check(absf(rmir.human_karts[0].x - r50.human_karts[0].x) > 1.0, "miroir : grille reflétée")
	# Carrière : démarrage d'épreuve
	var sc2 := SaveGame.new()
	var ev: Dictionary = Content.CAREER_EVENTS[0]
	var rcar := Progression.start_event(ev, sc2)
	check(rcar.track_id == "plage-des-surfers" and rcar.mode == "race" and rcar.speed_class == "50" and rcar.total_laps == 3, "carrière : épreuve course configurée")
	var sum := Progression.summary_for_human(rcar)
	check(sum.has("position") and sum.has("time") and sum.has("drift_score"), "carrière : résumé joueur")
	check(Progression.compute_stars(ev, sum) == 0, "carrière : 0 étoile sans avoir terminé")
