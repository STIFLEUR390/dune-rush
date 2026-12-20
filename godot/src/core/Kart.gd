class_name Kart
extends RefCounted
## État complet d'un kart (physique, course, items, IA, effets, télémétrie).

var id: int = 0
var name: String = ""
var is_human: bool = false
var player_slot: int = -1 # 0 = joueur 1, 1 = joueur 2 (écran partagé), -1 = IA
var driver_id: String = "koa"
var color_index: int = 0

# Statistiques de pilote
var stat_speed: float = 1.0
var stat_accel: float = 1.0
var stat_handling: float = 1.0
var stat_defense: float = 1.0
var special_name: String = ""
var special_charge: float = 0.0

# IA
var ai_active: bool = false
var ai_line: float = 0.0
var ai_item_timer: float = 1.0
var ai_stuck_timer: float = 0.0
var ai_speed_mul: float = 1.0
var ai_turbo_start: bool = false

# Dynamique monde (Y haut, sol XZ)
var x: float = 0.0
var y: float = 0.0
var z: float = 0.0
var vy: float = 0.0
var heading: float = 0.0
var speed: float = 0.0

# Piste
var s: float = 0.0
var lateral: float = 0.0
var on_road: bool = true
var race_dist: float = 0.0
var _proj_hint: float = -1.0

# Conduite
var drifting: bool = false
var drift_dir: int = 1
var drift_charge: float = 0.0
var drift_tier: int = 0
var boost_time: float = 0.0
var turbo_immune: float = 0.0
var spin_time: float = 0.0
var stall_time: float = 0.0
var slow_time: float = 0.0
var slow_factor: float = 1.0
var shield_time: float = 0.0
var magnet_time: float = 0.0
var invuln_time: float = 0.0
var speed_class_mul: float = 1.0
var difficulty_speed_mul: float = 1.0

# Hors-piste / récupération (spec Comportement-Hors-Piste)
var recovery_timer: float = 0.0
var recovery_active: bool = false
var stuck_timer: float = 0.0
var wrong_way_timer: float = 0.0
var wrong_way_warned: bool = false
var offroad_time: float = 0.0
var respawn_count: int = 0
var last_respawn_s: float = 0.0
var last_respawn_speed: float = 0.0
var respawn_transition: float = 0.0
var last_respawn_old_s: float = 0.0

# Course / items
var items: Array[String] = []
var lap: int = 0
var laps_done: int = 0
var started: bool = false
var visited: Array[bool] = [false, false, false]
var lap_start_time: float = 0.0
var best_lap: float = -1.0
var finished: bool = false
var finish_time: float = -1.0
var coins: int = 0
var position: int = 1
var drift_score: float = 0.0
var overtakes: int = 0

# Cooldowns
var boost_pad_cooldown: float = 0.0
var ramp_cooldown: float = 0.0
var item_cooldown: float = 0.0
var wall_cooldown: float = 0.0
var box_cooldown: float = 0.0

# Visuel
var drift_visual: float = 0.0
var wheel_spin: float = 0.0
var air_time: float = 0.0
var yaw_spin_visual: float = 0.0
var shield_visual: float = 0.0


func _init(p_id: int = 0, p_name: String = "", p_is_human: bool = false, p_player_slot: int = -1,
		p_driver_id: String = "koa", p_color_index: int = 0) -> void:
	id = p_id
	name = p_name
	is_human = p_is_human
	player_slot = p_player_slot
	driver_id = p_driver_id
	color_index = p_color_index
	var d: Dictionary = Content.get_driver(driver_id)
	stat_speed = float(d.get("speed", 1.0))
	stat_accel = float(d.get("accel", 1.0))
	stat_handling = float(d.get("handling", 1.0))
	stat_defense = float(d.get("defense", 1.0))
	special_name = String(d.get("special", ""))


func place_on_track(track: TrackData, s_start: float, lateral_start: float) -> void:
	var w: Dictionary = track.world_at(s_start, lateral_start)
	x = float(w["x"])
	z = float(w["z"])
	y = 0.0
	vy = 0.0
	heading = float(w["heading"])
	speed = 0.0
	var pr: Dictionary = track.project(x, z, s_start)
	s = float(pr["s"])
	lateral = float(pr["lateral"])
	on_road = abs(lateral) <= track.half_width
	_proj_hint = s
	race_dist = 0.0


func forward() -> Vector2:
	return Vector2(sin(heading), cos(heading))


func right_vec() -> Vector2:
	return Vector2(cos(heading), -sin(heading))
