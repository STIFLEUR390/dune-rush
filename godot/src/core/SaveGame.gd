class_name SaveGame
extends RefCounted
## Sauvegarde locale versionnée (user://, JSON, écriture atomique).
## Aucune donnée personnelle, aucun compte, aucune monnaie premium.

const SAVE_PATH := "user://dunerush_save.json"
const VERSION := 2
const CORAL_UNLOCK_COINS := 30
const VALID_DIFFICULTIES := ["facile", "normal", "difficile"]
const VALID_CLASSES := ["50", "100", "150", "200"]

var data: Dictionary = {}


func _init(p_data: Dictionary = {}) -> void:
	if p_data.is_empty():
		data = default_data()
	else:
		data = p_data
	_normalize()


static func default_settings() -> Dictionary:
	return {
		"music_volume": 0.6, "sfx_volume": 0.8, "muted": false,
		"auto_accel": false, "reduce_motion": false, "steering_assist": false,
		"difficulty": "normal", "speed_class": "150", "driver": "koa", "color": 0,
		"control_preset": "arrows",
	}


static func default_data() -> Dictionary:
	return {
		"version": VERSION,
		"coins": 0,
		"best_times": {},
		"ghosts": {},
		"unlocks": {"drivers": ["koa"], "liveries": ["lagon"]},
		"trophies": {},
		"career": {"stars": {}, "completed": [], "total_stars": 0},
		"settings": default_settings(),
	}


static func parse_save(raw: String) -> Dictionary:
	var out: Dictionary = default_data()
	if raw.strip_edges().is_empty():
		return out
	var json := JSON.new()
	if json.parse(raw) != OK:
		return out
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = parsed
	out["coins"] = maxi(0, int(float(d.get("coins", 0)) if typeof(d.get("coins", 0)) in [TYPE_INT, TYPE_FLOAT] else 0))
	var bt: Variant = d.get("best_times", {})
	if typeof(bt) == TYPE_DICTIONARY:
		for k in bt.keys():
			var v: Variant = bt[k]
			if typeof(v) == TYPE_DICTIONARY and v.has("total") and v.has("best_lap"):
				var total := float(v["total"])
				var lap := float(v["best_lap"])
				if total > 0.0 and lap > 0.0:
					out["best_times"][String(k)] = {"total": total, "best_lap": lap}
	var gh: Variant = d.get("ghosts", {})
	if typeof(gh) == TYPE_DICTIONARY:
		for k in gh.keys():
			if typeof(gh[k]) == TYPE_ARRAY:
				out["ghosts"][String(k)] = gh[k]
	var ul: Variant = d.get("unlocks", {})
	if typeof(ul) == TYPE_DICTIONARY:
		if typeof(ul.get("drivers", null)) == TYPE_ARRAY:
			out["unlocks"]["drivers"] = ul["drivers"]
		if typeof(ul.get("liveries", null)) == TYPE_ARRAY:
			out["unlocks"]["liveries"] = ul["liveries"]
	var tr: Variant = d.get("trophies", {})
	if typeof(tr) == TYPE_DICTIONARY:
		out["trophies"] = tr
	var car: Variant = d.get("career", {})
	if typeof(car) == TYPE_DICTIONARY:
		if typeof(car.get("stars", null)) == TYPE_DICTIONARY:
			out["career"]["stars"] = car["stars"]
		if typeof(car.get("completed", null)) == TYPE_ARRAY:
			out["career"]["completed"] = car["completed"]
	var st: Variant = d.get("settings", {})
	if typeof(st) == TYPE_DICTIONARY:
		out["settings"]["music_volume"] = clampf(float(st.get("music_volume", 0.6)), 0.0, 1.0)
		out["settings"]["sfx_volume"] = clampf(float(st.get("sfx_volume", 0.8)), 0.0, 1.0)
		out["settings"]["muted"] = bool(st.get("muted", false))
		out["settings"]["auto_accel"] = bool(st.get("auto_accel", false))
		out["settings"]["reduce_motion"] = bool(st.get("reduce_motion", false))
		out["settings"]["steering_assist"] = bool(st.get("steering_assist", false))
		var diff_candidate := String(st.get("difficulty", "normal"))
		if diff_candidate in VALID_DIFFICULTIES:
			out["settings"]["difficulty"] = diff_candidate
		var class_candidate := String(st.get("speed_class", "150"))
		if class_candidate in VALID_CLASSES:
			out["settings"]["speed_class"] = class_candidate
		var drv_candidate := String(st.get("driver", "koa"))
		if Content.DRIVERS.has(drv_candidate):
			out["settings"]["driver"] = drv_candidate
		out["settings"]["color"] = clampi(int(float(st.get("color", 0))), 0, 1)
		var ctrl_candidate := String(st.get("control_preset", "arrows"))
		if ctrl_candidate in ["arrows", "zqsd"]:
			out["settings"]["control_preset"] = ctrl_candidate
	var game := SaveGame.new(out)
	game._normalize()
	return game.data


static func load_save(path: String = SAVE_PATH) -> SaveGame:
	if not FileAccess.file_exists(path):
		return SaveGame.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return SaveGame.new()
	var raw := f.get_as_text()
	f.close()
	return SaveGame.new(parse_save(raw))


func save_to(path: String = SAVE_PATH) -> bool:
	_normalize()
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	var dir := DirAccess.open(path.get_base_dir())
	if dir != null:
		if dir.file_exists(path.get_file()):
			dir.remove(path.get_file())
		dir.rename(tmp.get_file(), path.get_file())
	return true


func _normalize() -> void:
	var def := default_data()
	for k in def.keys():
		if not data.has(k):
			data[k] = def[k]
	data["version"] = VERSION
	data["coins"] = maxi(0, int(float(data.get("coins", 0))))
	for k in def["settings"].keys():
		if not data["settings"].has(k):
			data["settings"][k] = def["settings"][k]
	data["settings"]["music_volume"] = clampf(float(data["settings"]["music_volume"]), 0.0, 1.0)
	data["settings"]["sfx_volume"] = clampf(float(data["settings"]["sfx_volume"]), 0.0, 1.0)
	data["settings"]["color"] = clampi(int(data["settings"]["color"]), 0, 1)
	if not data["unlocks"].has("drivers"):
		data["unlocks"]["drivers"] = ["koa"]
	if not data["unlocks"].has("liveries"):
		data["unlocks"]["liveries"] = ["lagon"]
	if int(data["coins"]) >= CORAL_UNLOCK_COINS and not ("corail" in data["unlocks"]["liveries"]):
		data["unlocks"]["liveries"].append("corail")
	# Déverrouillage des pilotes par étoiles de carrière (jamais par paiement)
	var stars := total_stars()
	for did in Content.DRIVER_ORDER:
		if stars >= int(Content.DRIVERS[did]["unlock_stars"]) and not (did in data["unlocks"]["drivers"]):
			data["unlocks"]["drivers"].append(did)
	data["settings"]["driver"] = String(data["settings"]["driver"]) if Content.DRIVERS.has(String(data["settings"]["driver"])) and is_driver_unlocked(String(data["settings"]["driver"])) else "koa"
	if data["settings"]["color"] == 1 and not ("corail" in data["unlocks"]["liveries"]):
		data["settings"]["color"] = 0


func total_stars() -> int:
	var total := 0
	var st: Dictionary = data["career"]["stars"]
	for k in st.keys():
		total += int(st[k])
	data["career"]["total_stars"] = total
	return total


func is_driver_unlocked(driver_id: String) -> bool:
	return total_stars() >= int(Content.DRIVERS.get(driver_id, {}).get("unlock_stars", 0))


func is_livery_unlocked(livery_id: String) -> bool:
	if livery_id == "corail":
		return int(data["coins"]) >= CORAL_UNLOCK_COINS or ("corail" in data["unlocks"]["liveries"])
	return livery_id == "lagon"


func set_setting(key: String, value: Variant) -> void:
	data["settings"][key] = value
	_normalize()


func record_race(track_id: String, total: float, best_lap: float, coins: int, ghost: Array = []) -> Dictionary:
	var was_coral: bool = "corail" in data["unlocks"]["liveries"]
	data["coins"] = int(data["coins"]) + maxi(0, coins)
	var prev: Variant = data["best_times"].get(track_id, null)
	var new_record := false
	if prev == null:
		new_record = true
		data["best_times"][track_id] = {"total": total, "best_lap": best_lap}
		if not ghost.is_empty():
			data["ghosts"][track_id] = ghost
	elif total < float(prev["total"]):
		new_record = true
		data["best_times"][track_id] = {"total": total, "best_lap": minf(best_lap, float(prev["best_lap"]))}
		if not ghost.is_empty():
			data["ghosts"][track_id] = ghost
	elif best_lap < float(prev["best_lap"]):
		prev["best_lap"] = best_lap
	_normalize()
	var coral_now: bool = "corail" in data["unlocks"]["liveries"]
	return {"new_record": new_record, "unlocked_coral": (not was_coral) and coral_now}


func ghost_for(track_id: String) -> Array:
	var g: Variant = data["ghosts"].get(track_id, [])
	return g if typeof(g) == TYPE_ARRAY else []


func record_career_result(event: Dictionary, stars: int, extra: Dictionary = {}) -> Dictionary:
	var event_id := String(event.get("id", ""))
	var prev := int(data["career"]["stars"].get(event_id, 0))
	var best_stars := maxi(prev, clampi(stars, 0, 3))
	data["career"]["stars"][event_id] = best_stars
	if not (event_id in data["career"]["completed"]):
		data["career"]["completed"].append(event_id)
	var before_drivers: Array = data["unlocks"]["drivers"].duplicate()
	var before_stars := total_stars()
	data["career"]["total_stars"] = before_stars
	_normalize()
	var unlocked: Array = []
	for did in data["unlocks"]["drivers"]:
		if not (did in before_drivers):
			unlocked.append(did)
	return {"event_id": event_id, "stars": best_stars, "improved": best_stars > prev,
		"unlocked_drivers": unlocked, "total_stars": total_stars(), "extra": extra}


func trophy_key(cup_id: String, speed_class: String, mirror: bool) -> String:
	return "%s:%s:%s" % [cup_id, speed_class, "miroir" if mirror else "normal"]


func record_cup(cup_id: String, speed_class: String, mirror: bool, player_points: int, total_points_possible: int) -> Dictionary:
	var key := trophy_key(cup_id, speed_class, mirror)
	var ratio := float(player_points) / maxf(1.0, float(total_points_possible))
	var trophy := ""
	if ratio >= 0.8:
		trophy = "or"
	elif ratio >= 0.55:
		trophy = "argent"
	elif ratio >= 0.3:
		trophy = "bronze"
	var order := {"": 0, "bronze": 1, "argent": 2, "or": 3}
	var prev := String(data["trophies"].get(key, ""))
	if order.get(trophy, 0) > order.get(prev, 0):
		data["trophies"][key] = trophy
	_normalize()
	return {"cup_id": cup_id, "trophy": String(data["trophies"].get(key, "")), "new_best": order.get(trophy, 0) > order.get(prev, 0), "trophy_key": key}
