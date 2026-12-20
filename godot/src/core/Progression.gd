class_name Progression
extends RefCounted
## Carrière hors-ligne, coupe Grand Prix, étoiles et déblocages (100 % en jouant).


static func start_event(event: Dictionary, save: SaveGame) -> RaceState:
	var etype := String(event.get("type", "race"))
	var mode := "race"
	if etype == "drift_attack":
		mode = "drift_attack"
	elif etype == "time_trial":
		mode = "time_trial"
	var st: Dictionary = save.data["settings"]
	var settings := {
		"mode": mode, "difficulty": String(event.get("difficulty", "normal")),
		"speed_class": String(event.get("speed_class", "150")),
		"laps": int(event.get("laps", 3)),
		"driver": String(st.get("driver", "koa")), "color": int(st.get("color", 0)),
		"steering_assist": bool(st.get("steering_assist", false)),
		"career_event": event,
	}
	return RaceState.new(String(event.get("track", "plage-des-surfers")), settings)


static func summary_for_human(race: RaceState, slot: int = 0) -> Dictionary:
	var hk: Kart = race.get_player_kart(slot)
	return {
		"position": hk.position, "time": hk.finish_time, "best_lap": hk.best_lap,
		"drift_score": hk.drift_score, "coins": hk.coins, "overtakes": hk.overtakes,
	}


static func compute_stars(event: Dictionary, summary: Dictionary) -> int:
	match String(event.get("type", "race")):
		"race":
			return Content.race_stars(event, int(summary.get("position", 99)))
		"drift_attack":
			return Content.drift_score_stars(event, float(summary.get("drift_score", 0.0)))
		"time_trial":
			var t := float(summary.get("time", -1.0))
			if t <= 0.0:
				return 0
			return Content.time_trial_stars(event, t)
	return 0


static func complete_event(save: SaveGame, event: Dictionary, summary: Dictionary) -> Dictionary:
	var stars := compute_stars(event, summary)
	var rec := save.record_career_result(event, stars, summary)
	rec["stars_earned"] = stars
	return rec


static func find_event(event_id: String) -> Dictionary:
	for ev in Content.CAREER_EVENTS:
		if String(ev["id"]) == event_id:
			return ev
	return {}


## Coupe Grand Prix : 4 courses, points par place, classement cumulé par nom de pilote.
static func cup_add_points(standings: Dictionary, race: RaceState) -> void:
	for res in race.results:
		var nm := String(res["name"])
		var pos := int(res["position"])
		var pts: int = int(Content.CUP_POINTS[clampi(pos - 1, 0, Content.CUP_POINTS.size() - 1)])
		standings[nm] = int(standings.get(nm, 0)) + pts


static func cup_standings(standings: Dictionary) -> Array:
	var arr: Array = []
	for nm in standings.keys():
		arr.append({"name": nm, "points": int(standings[nm])})
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["points"]) == int(b["points"]):
			return String(a["name"]) < String(b["name"])
		return int(a["points"]) > int(b["points"])
	)
	return arr


static func cup_player_points(standings: Dictionary, player_name: String = "Joueur 1") -> int:
	return int(standings.get(player_name, 0))


static func finish_cup(save: SaveGame, cup_id: String, speed_class: String, mirror: bool, standings: Dictionary) -> Dictionary:
	var pts := cup_player_points(standings)
	var result := save.record_cup(cup_id, speed_class, mirror, pts, 4 * int(Content.CUP_POINTS[0]))
	result["standings"] = cup_standings(standings)
	result["player_points"] = pts
	return result
