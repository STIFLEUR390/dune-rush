extends Node
## Dune Rush — scène principale Godot 4.8 : machine d'écrans, boucle de jeu,
## entrées clavier/gamepad/tactile, audio, sauvegarde, carrière, coupe, modes
## hors-ligne, écran partagé 2 joueurs. Aucune option payante, aucun réseau.

var save: SaveGame
var ui: GameUI
var world: WorldView
var audio: GameAudio
var race: RaceState = null

var screen := "title"
var paused := false
var _finish_handled := false
var _is_mobile := false
var _sel := {"track_idx": 0, "class_idx": 2, "diff_idx": 1, "driver_id": "koa", "color_idx": 0}
var _current_mode := "race"
var _current_career_event: Dictionary = {}
var _current_track_id := "plage-des-surfers"
var _cup_state: Dictionary = {}
var _options_prev := "title"
var _pad_prev: Dictionary = {}
var _pause_prev_screen := "race"


func _ready() -> void:
	save = SaveGame.load_save()
	world = WorldView.new()
	add_child(world)
	audio = GameAudio.new()
	add_child(audio)
	ui = GameUI.new()
	add_child(ui)
	ui.ui_action.connect(_on_ui_action)
	ui.save = save
	audio.apply_settings(save.data["settings"])
	_is_mobile = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	ui.set_touch_mode(_is_mobile)
	_sync_selection_from_save()
	_enter_title()


func _format_time(t: float) -> String:
	return ui.format_time(t)


func _sync_selection_from_save() -> void:
	var st: Dictionary = save.data["settings"]
	var ci: int = Content.SPEED_CLASS_ORDER.find(String(st.get("speed_class", "150")))
	_sel["class_idx"] = ci if ci >= 0 else 2
	var di: int = Content.DIFFICULTY_ORDER.find(String(st.get("difficulty", "normal")))
	_sel["diff_idx"] = di if di >= 0 else 1
	var unlocked := _unlocked_drivers()
	var drv := String(st.get("driver", "koa"))
	_sel["driver_id"] = drv if drv in unlocked else "koa"
	_sel["color_idx"] = int(st.get("color", 0)) if save.is_livery_unlocked("corail") else 0


func _unlocked_drivers() -> Array:
	var out: Array = []
	for did in Content.DRIVER_ORDER:
		if save.is_driver_unlocked(did):
			out.append(did)
	return out


func _set_screen(name: String) -> void:
	screen = name
	ui.show_screen(name)
	ui.set_touch_mode(_is_mobile)
	if name == "title" or name == "select" or name == "career" or name == "credits":
		audio.play_music("title")
	elif name == "race":
		audio.play_music("race")


func _title_info_text() -> String:
	var rec: Variant = save.data["best_times"].get("plage-des-surfers", null)
	var rec_txt := "Aucun record — lancez votre première course !"
	if rec != null:
		rec_txt = "Record Plage des Surfers : %s (meilleur tour %s)" % [_format_time(float(rec["total"])), _format_time(float(rec["best_lap"]))]
	return "%s\nPièces : %d · Étoiles : %d/30 · Pilotes : %s" % [rec_txt, int(save.data["coins"]), save.total_stars(), ", ".join(save.data["unlocks"]["drivers"])]


func _enter_title() -> void:
	race = null
	paused = false
	_finish_handled = false
	_cup_state = {}
	_current_mode = "race"
	ui.title_info.text = _title_info_text()
	world.show_attract(TrackData.new("plage-des-surfers"))
	audio.play_music("title")
	audio.update_engine(0.0, false)
	_set_screen("title")


func _refresh_select_labels() -> void:
	var tid: String = Content.TRACK_ORDER[_sel["track_idx"]]
	var tdef: Dictionary = Content.track_def(tid)
	var sc: String = Content.SPEED_CLASS_ORDER[_sel["class_idx"]]
	var diff: String = Content.DIFFICULTY_ORDER[_sel["diff_idx"]]
	var drv: Dictionary = Content.get_driver(_sel["driver_id"])
	ui.sel_track.text = "Circuit : %s (%d/%d)" % [String(tdef["name"]), int(_sel["track_idx"]) + 1, Content.TRACK_ORDER.size()]
	ui.sel_class.text = "Classe : %s cc (×%.2f)" % [sc, Content.speed_mul_for(sc)]
	ui.sel_diff.text = "Difficulté : %s" % String(Content.difficulty_def(diff)["label"])
	ui.sel_driver.text = "Pilote : %s %s" % [String(drv["name"]), String(drv["title"])]
	var livery := "Lagon" if int(_sel["color_idx"]) == 0 else "Corail"
	ui.sel_color.text = "Livrée : %s" % livery
	var next_unlock := ""
	for did in Content.DRIVER_ORDER:
		if not save.is_driver_unlocked(did):
			next_unlock = "%s (%d étoiles)" % [String(Content.DRIVERS[did]["name"]), int(Content.DRIVERS[did]["unlock_stars"])]
			break
	var hint := "Spéciale : %s — %s" % [String(drv["special"]), String(drv["special_desc"])]
	if next_unlock != "":
		hint += "\nProchain pilote à débloquer en carrière : %s." % next_unlock
	else:
		hint += "\nTous les pilotes sont débloqués (carrière)."
	if not save.is_livery_unlocked("corail"):
		hint += " Livrée Corail : 30 pièces (%d/30)." % int(save.data["coins"])
	else:
		hint += " Livrée Corail débloquée."
	ui.sel_hint.text = hint
	var rec: Variant = save.data["best_times"].get(tid, null)
	ui.sel_best.text = "Record sur ce circuit : %s · pièces : %d · aucune option payante." % [(_format_time(float(rec["total"])) if rec != null else "—"), int(save.data["coins"])]
	ui.refresh_career(save)


func _on_ui_action(action_name: String, payload: Variant) -> void:
	match action_name:
		"go_select":
			audio.play_sfx("click")
			_refresh_select_labels()
			_set_screen("select")
		"go_career":
			audio.play_sfx("click")
			ui.refresh_career(save)
			_set_screen("career")
		"go_options":
			audio.play_sfx("click")
			_options_prev = screen
			ui.sync_options(save.data["settings"])
			_set_screen("options")
		"go_credits":
			audio.play_sfx("click")
			_options_prev = screen
			_set_screen("credits")
		"credits_back":
			audio.play_sfx("click")
			_set_screen("title" if _options_prev == "title" or _options_prev == "credits" else _options_prev)
			if screen == "title":
				ui.title_info.text = _title_info_text()
		"back_title":
			audio.play_sfx("click")
			_enter_title()
		"track_prev", "track_next", "class_prev", "class_next", "diff_prev", "diff_next", "driver_prev", "driver_next", "color_prev", "color_next":
			_cycle_selection(action_name)
		"start_race":
			_start_race_mode("race")
		"start_cup":
			_start_cup()
		"start_time_trial":
			_start_race_mode("time_trial")
		"start_drift_attack":
			_start_race_mode("drift_attack")
		"start_split":
			_start_race_mode("split")
		"career_play":
			_start_career_event(String(payload))
		"pause":
			_toggle_pause()
		"resume":
			_toggle_pause()
		"restart":
			_restart_current()
		"pause_options":
			audio.play_sfx("click")
			ui.sync_options(save.data["settings"])
			_set_screen("options")
		"options_back":
			audio.play_sfx("click")
			save.save_to()
			if paused and race != null:
				_set_screen("paused")
			else:
				_set_screen(_options_prev if _options_prev in ["title", "select", "career", "credits"] else "title")
				if screen == "title":
					ui.title_info.text = _title_info_text()
				elif screen == "select":
					_refresh_select_labels()
		"settings_changed":
			_apply_settings_payload(payload)
		"control_toggle":
			var cur := String(save.data["settings"].get("control_preset", "arrows"))
			save.set_setting("control_preset", "zqsd" if cur == "arrows" else "arrows")
			save.save_to()
			ui.sync_options(save.data["settings"])
		"reset_save":
			save = SaveGame.new()
			save.save_to()
			ui.save = save
			ui.sync_options(save.data["settings"])
			_sync_selection_from_save()
			ui.title_info.text = _title_info_text()
			ui.refresh_career(save)
		"quit_title":
			audio.play_sfx("click")
			_enter_title()
		"retry":
			_restart_current()
		"back_career":
			_enter_title()
			audio.play_sfx("click")
			ui.refresh_career(save)
			_set_screen("career")
		"cup_next":
			_cup_commit_and_next()
		"replay_cup":
			_start_cup()


func _apply_settings_payload(payload: Variant) -> void:
	if typeof(payload) != TYPE_DICTIONARY:
		return
	var d: Dictionary = payload
	for key in ["music_volume", "sfx_volume", "muted", "auto_accel", "reduce_motion", "steering_assist"]:
		if d.has(key):
			save.data["settings"][key] = d[key]
	save.save_to()
	audio.apply_settings(save.data["settings"])


func _cycle_selection(action_name: String) -> void:
	audio.play_sfx("click")
	match action_name:
		"track_prev":
			_sel["track_idx"] = posmod(int(_sel["track_idx"]) - 1, Content.TRACK_ORDER.size())
		"track_next":
			_sel["track_idx"] = posmod(int(_sel["track_idx"]) + 1, Content.TRACK_ORDER.size())
		"class_prev":
			_sel["class_idx"] = posmod(int(_sel["class_idx"]) - 1, Content.SPEED_CLASS_ORDER.size())
		"class_next":
			_sel["class_idx"] = posmod(int(_sel["class_idx"]) + 1, Content.SPEED_CLASS_ORDER.size())
		"diff_prev":
			_sel["diff_idx"] = posmod(int(_sel["diff_idx"]) - 1, Content.DIFFICULTY_ORDER.size())
		"diff_next":
			_sel["diff_idx"] = posmod(int(_sel["diff_idx"]) + 1, Content.DIFFICULTY_ORDER.size())
		"driver_prev", "driver_next":
			var unlocked := _unlocked_drivers()
			var idx: int = maxi(0, unlocked.find(_sel["driver_id"]))
			idx = posmod(idx + (1 if action_name == "driver_next" else -1), unlocked.size())
			_sel["driver_id"] = unlocked[idx]
		"color_prev", "color_next":
			if save.is_livery_unlocked("corail"):
				_sel["color_idx"] = 1 - int(_sel["color_idx"])
			else:
				_sel["color_idx"] = 0
	# Persistance des choix (hors circuit, simple confort)
	var st: Dictionary = save.data["settings"]
	st["speed_class"] = Content.SPEED_CLASS_ORDER[_sel["class_idx"]]
	st["difficulty"] = Content.DIFFICULTY_ORDER[_sel["diff_idx"]]
	st["driver"] = _sel["driver_id"]
	st["color"] = _sel["color_idx"]
	save.save_to()
	_refresh_select_labels()


func _base_settings() -> Dictionary:
	var st: Dictionary = save.data["settings"]
	return {
		"difficulty": Content.DIFFICULTY_ORDER[_sel["diff_idx"]],
		"speed_class": Content.SPEED_CLASS_ORDER[_sel["class_idx"]],
		"driver": _sel["driver_id"],
		"color": _sel["color_idx"],
		"steering_assist": bool(st.get("steering_assist", false)),
		"mirror": false,
	}


func _start_race_mode(mode_key: String) -> void:
	var settings := _base_settings()
	var tid: String = Content.TRACK_ORDER[_sel["track_idx"]]
	if mode_key == "split":
		settings["mode"] = "split_screen"
		settings["players"] = 2
		settings["laps"] = 3
		settings["driver2"] = "mako" if save.is_driver_unlocked("mako") else "koa"
	elif mode_key == "time_trial":
		settings["mode"] = "time_trial"
		settings["laps"] = 2
		settings["ghost"] = save.ghost_for(tid)
	elif mode_key == "drift_attack":
		settings["mode"] = "drift_attack"
		settings["laps"] = 2
	else:
		settings["mode"] = "race"
		settings["laps"] = 3
	_current_mode = mode_key
	_current_career_event = {}
	_current_track_id = tid
	race = RaceState.new(tid, settings, -1)
	_begin_race_common()


func _start_cup() -> void:
	var settings := _base_settings()
	_cup_state = {
		"standings": {}, "race_index": 0,
		"speed_class": settings["speed_class"], "difficulty": settings["difficulty"],
		"driver": settings["driver"], "color": settings["color"],
		"mirror": bool(settings["mirror"]),
	}
	_start_cup_race()


func _start_cup_race() -> void:
	var settings := _base_settings()
	settings["mode"] = "race"
	settings["laps"] = 3
	settings["speed_class"] = _cup_state["speed_class"]
	settings["difficulty"] = _cup_state["difficulty"]
	settings["mirror"] = _cup_state["mirror"]
	var tid: String = Content.CUP_LAGON[int(_cup_state["race_index"])]
	_current_mode = "cup"
	_current_career_event = {}
	_current_track_id = tid
	race = RaceState.new(tid, settings, -1)
	_begin_race_common()


func _start_career_event(event_id: String) -> void:
	var event: Dictionary = Progression.find_event(event_id)
	if event.is_empty():
		return
	race = Progression.start_event(event, save)
	_current_mode = "career"
	_current_career_event = event
	_current_track_id = String(event["track"])
	_begin_race_common()


func _begin_race_common() -> void:
	paused = false
	_finish_handled = false
	world.start_race(race)
	audio.apply_settings(save.data["settings"])
	audio.play_music("race")
	_set_screen("race")


func _restart_current() -> void:
	audio.play_sfx("click")
	paused = false
	match _current_mode:
		"race", "time_trial", "drift_attack", "split":
			_start_race_mode(_current_mode)
		"cup":
			_start_cup_race()
		"career":
			_start_career_event(String(_current_career_event.get("id", "car_01")))
		_:
			_enter_title()


func _cup_commit_and_next() -> void:
	if _current_mode != "cup" or race == null or _cup_state.is_empty():
		return
	Progression.cup_add_points(_cup_state["standings"], race)
	if int(_cup_state["race_index"]) >= Content.CUP_LAGON.size() - 1:
		var cup_info: Dictionary = Progression.finish_cup(save, "coupe-lagon", String(_cup_state["speed_class"]), bool(_cup_state["mirror"]), _cup_state["standings"])
		cup_info["speed_class"] = _cup_state["speed_class"]
		cup_info["mirror"] = _cup_state["mirror"]
		save.save_to()
		ui.show_cup_results(cup_info)
		race = null
		_finish_handled = true
		audio.play_music("title")
		audio.update_engine(0.0, false)
		world.show_attract(TrackData.new("plage-des-surfers"))
		_set_screen("cup")
	else:
		_cup_state["race_index"] = int(_cup_state["race_index"]) + 1
		_start_cup_race()


func _toggle_pause() -> void:
	if race == null:
		return
	if screen == "race" and race.phase != "finished":
		paused = true
		_pause_prev_screen = "race"
		audio.play_sfx("click")
		_set_screen("paused")
	elif screen == "paused" and paused:
		paused = false
		audio.play_sfx("click")
		_set_screen("race")


func _vibrate(ms: int) -> void:
	if _is_mobile and Input.has_method("vibrate_handheld"):
		Input.vibrate_handheld(ms)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if race != null and screen == "race" and not paused and race.phase != "finished":
			_toggle_pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		if save != null:
			save.save_to()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ESCAPE:
			if screen == "options":
				_on_ui_action("options_back", null)
			elif screen == "credits":
				_on_ui_action("credits_back", null)
			elif screen == "select" or screen == "career":
				_enter_title()
			elif screen == "race" or screen == "paused":
				_toggle_pause()
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		var jb := event as InputEventJoypadButton
		if jb.button_index == JOY_BUTTON_START:
			if screen == "race" or screen == "paused":
				_toggle_pause()
				get_viewport().set_input_as_handled()


func _k(keycode: Key) -> bool:
	return Input.is_key_pressed(keycode)


func _edge_pad_button(pad: int, btn: int, tag: String) -> bool:
	var now := Input.is_joy_button_pressed(pad, btn)
	var key := "%d:%s" % [pad, tag]
	var was := bool(_pad_prev.get(key, false))
	_pad_prev[key] = now
	return now and not was


func _gamepad_input(pad: int) -> Dictionary:
	var inp := {"throttle": 0.0, "steer": 0.0, "drift": false, "item": false, "item_back": false, "special": false}
	if pad < 0 or pad >= Input.get_connected_joypads().size():
		return inp
	var stick := Input.get_joy_axis(pad, JOY_AXIS_LEFT_X)
	if absf(stick) > 0.18:
		inp["steer"] = clampf(stick, -1.0, 1.0)
	var rt := Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT)
	var lt := Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT)
	var accel := clampf(rt, 0.0, 1.0)
	var brake := clampf(lt, 0.0, 1.0)
	if Input.is_joy_button_pressed(pad, JOY_BUTTON_A):
		accel = maxf(accel, 1.0)
	if Input.is_joy_button_pressed(pad, JOY_BUTTON_B):
		brake = maxf(brake, 1.0)
	inp["throttle"] = accel - brake
	inp["drift"] = Input.is_joy_button_pressed(pad, JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(pad, JOY_BUTTON_RIGHT_SHOULDER)
	inp["item"] = _edge_pad_button(pad, JOY_BUTTON_X, "item")
	inp["item_back"] = _edge_pad_button(pad, JOY_BUTTON_DPAD_DOWN, "itemback")
	inp["special"] = _edge_pad_button(pad, JOY_BUTTON_Y, "special")
	return inp


func _collect_inputs() -> Dictionary:
	var auto_accel: bool = bool(save.data["settings"].get("auto_accel", false))
	var preset := String(save.data["settings"].get("control_preset", "arrows"))
	var touch := ui.consume_touch()
	var out := {}
	if race == null:
		return out
	if race.players_count == 2:
		# Écran partagé : J1 = ZQSD + Espace, J2 = Flèches + Entrée ; gamepads 0 et 1 si présents.
		var pads := Input.get_connected_joypads()
		var p1 := _gamepad_input(pads[0] if pads.size() > 0 else -1)
		var p1k := {"throttle": 0.0, "steer": 0.0, "drift": _k(KEY_SPACE), "item": _k(KEY_E), "item_back": _k(KEY_C), "special": _k(KEY_Q)}
		p1k["throttle"] = (1.0 if _k(KEY_W) else 0.0) - (1.0 if _k(KEY_S) else 0.0)
		p1k["steer"] = (1.0 if _k(KEY_D) else 0.0) - (1.0 if _k(KEY_A) else 0.0)
		if p1["throttle"] != 0.0 or p1["steer"] != 0.0:
			p1k["throttle"] = p1["throttle"]
			p1k["steer"] = p1["steer"]
		p1["drift"] = p1["drift"] or p1k["drift"]
		p1["item"] = p1["item"] or p1k["item"]
		p1["item_back"] = p1["item_back"] or p1k["item_back"]
		p1["special"] = p1["special"] or p1k["special"]
		if touch["gas"]:
			p1["throttle"] = 1.0
		if touch["brake"]:
			p1["throttle"] = -1.0
		var ts := (1.0 if touch["right"] else 0.0) - (1.0 if touch["left"] else 0.0)
		if ts != 0.0:
			p1["steer"] = ts
		p1["drift"] = p1["drift"] or bool(touch["drift"])
		p1["item"] = p1["item"] or bool(touch["item"])
		p1["item_back"] = p1["item_back"] or bool(touch["item_back"])
		p1["special"] = p1["special"] or bool(touch["special"])
		if auto_accel and p1["throttle"] == 0.0:
			p1["throttle"] = 1.0
		out[0] = p1
		var p2 := _gamepad_input(pads[1] if pads.size() > 1 else -1)
		var p2k := {"throttle": 0.0, "steer": 0.0, "drift": _k(KEY_ENTER), "item": _k(KEY_SLASH), "item_back": _k(KEY_PERIOD), "special": _k(KEY_COMMA)}
		p2k["throttle"] = (1.0 if _k(KEY_UP) else 0.0) - (1.0 if _k(KEY_DOWN) else 0.0)
		p2k["steer"] = (1.0 if _k(KEY_RIGHT) else 0.0) - (1.0 if _k(KEY_LEFT) else 0.0)
		if p2["throttle"] != 0.0 or p2["steer"] != 0.0:
			p2k["throttle"] = p2["throttle"]
			p2k["steer"] = p2["steer"]
		p2["drift"] = p2["drift"] or p2k["drift"]
		p2["item"] = p2["item"] or p2k["item"]
		p2["item_back"] = p2["item_back"] or p2k["item_back"]
		p2["special"] = p2["special"] or p2k["special"]
		if auto_accel and p2["throttle"] == 0.0:
			p2["throttle"] = 1.0
		out[1] = p2
		return out
	# Solo : clavier selon le preset + gamepad 0 + tactile
	var pad := _gamepad_input(0 if Input.get_connected_joypads().size() > 0 else -1)
	var kb := {"throttle": 0.0, "steer": 0.0, "drift": false, "item": false, "item_back": false, "special": false}
	if preset == "zqsd":
		kb["throttle"] = (1.0 if _k(KEY_Z) else 0.0) - (1.0 if _k(KEY_S) else 0.0)
		kb["steer"] = (1.0 if _k(KEY_D) else 0.0) - (1.0 if _k(KEY_Q) else 0.0)
		kb["drift"] = _k(KEY_SPACE)
		kb["item"] = _k(KEY_E)
		kb["item_back"] = _k(KEY_C)
		kb["special"] = _k(KEY_F)
	else:
		kb["throttle"] = (1.0 if _k(KEY_UP) else 0.0) - (1.0 if _k(KEY_DOWN) else 0.0)
		kb["steer"] = (1.0 if _k(KEY_RIGHT) else 0.0) - (1.0 if _k(KEY_LEFT) else 0.0)
		kb["drift"] = _k(KEY_SPACE)
		kb["item"] = _k(KEY_E)
		kb["item_back"] = _k(KEY_C)
		kb["special"] = _k(KEY_Q)
	# Le gamepad complète le clavier
	if pad["throttle"] != 0.0:
		kb["throttle"] = pad["throttle"]
	if pad["steer"] != 0.0:
		kb["steer"] = pad["steer"]
	var combined := {
		"throttle": float(kb["throttle"]), "steer": float(kb["steer"]),
		"drift": bool(kb["drift"]) or bool(pad["drift"]),
		"item": bool(kb["item"]) or bool(pad["item"]),
		"item_back": bool(kb["item_back"]) or bool(pad["item_back"]),
		"special": bool(kb["special"]) or bool(pad["special"]),
	}
	if touch["gas"]:
		combined["throttle"] = 1.0
	if touch["brake"]:
		combined["throttle"] = -1.0
	var ts2 := (1.0 if touch["right"] else 0.0) - (1.0 if touch["left"] else 0.0)
	if ts2 != 0.0:
		combined["steer"] = ts2
	if touch["drift"]:
		combined["drift"] = true
	if touch["item"]:
		combined["item"] = true
	if touch["item_back"]:
		combined["item_back"] = true
	if touch["special"]:
		combined["special"] = true
	if auto_accel and float(combined["throttle"]) == 0.0:
		combined["throttle"] = 1.0
	out[0] = combined
	return out


func _human_kart_by_id(kart_id: int) -> Kart:
	if race == null:
		return null
	for hk in race.human_karts:
		if hk.id == kart_id:
			return hk
	return null


func _handle_events(events: Array) -> void:
	if race == null:
		return
	var reduce_motion: bool = bool(save.data["settings"].get("reduce_motion", false))
	var p1: Kart = race.get_player_kart(0)
	for ev in events:
		var etype := String(ev.get("type", ""))
		var kid := int(ev.get("kart_id", -1))
		var hk := _human_kart_by_id(kid)
		# SFX (filtrés pour éviter le bruit des IA)
		match etype:
			"count", "go":
				audio.sfx_for_event(ev)
			"drift1", "drift2", "drift3", "miniturbo", "turbo_start", "stall", "jump", "land", "wall", "coin", "item_box", "special", "recovery_started", "recovery_cancelled", "respawn", "wrong_way_warn", "magnet":
				if hk != null:
					audio.sfx_for_event(ev)
			"boost", "turbo", "item_use":
				if hk != null:
					audio.sfx_for_event(ev)
			"item_hit", "oil_hit", "mine_hit", "shield_block":
				audio.sfx_for_event(ev)
			"lap", "finish":
				if hk != null:
					audio.sfx_for_event(ev)
		# Bannières / shake pour les humains
		if hk != null:
			if etype == "item_hit" or etype == "mine_hit":
				if not bool(ev.get("blocked", false)):
					_vibrate(45)
			elif etype == "finish":
				_vibrate(90)
			match etype:
				"turbo_start":
					ui.show_banner("TURBO START !", 1.0)
				"stall":
					ui.show_banner("CALAGE…", 0.9)
				"item_box":
					var it := String(ev.get("item", "turbo"))
					ui.show_banner("ITEM : %s" % String(Content.ITEMS[it]["name"]).to_upper(), 0.9)
				"lap":
					if hk.lap >= race.total_laps:
						ui.show_banner("DERNIER TOUR !", 1.2)
					else:
						ui.show_banner("TOUR %d/%d" % [hk.lap, race.total_laps], 1.1)
				"special":
					ui.show_banner("SPÉCIALE : %s" % String(ev.get("name", "")).to_upper(), 1.1)
				"wrong_way_warn":
					ui.show_banner("MAUVAIS SENS !", 1.2)
				"recovery_started":
					ui.show_banner("REVENEZ SUR LA PISTE !", 0.9)
				"respawn":
					if String(ev.get("reason", "")) == "blocked":
						ui.show_banner("DÉBLOCAGE — RETOUR SUR LA PISTE", 1.1)
					elif String(ev.get("reason", "")) == "wrong_way":
						ui.show_banner("REPLACÉ SUR LA PISTE", 1.1)
				"item_hit":
					if bool(ev.get("blocked", false)):
						ui.show_banner("BLOQUÉ PAR LE BOUCLIER !", 0.8)
					else:
						ui.show_banner("TOUCHÉ !", 0.8)
						if not reduce_motion:
							world.apply_shake(0.5)
				"oil_hit":
					ui.show_banner("DÉRAPAGE !", 0.8)
				"mine_hit":
					ui.show_banner("MINE !", 0.8)
					if not reduce_motion:
						world.apply_shake(0.5)
				"jump":
					if not reduce_motion:
						world.apply_shake(0.12)
				"land":
					if not reduce_motion:
						world.apply_shake(0.32)
				"wall":
					if not reduce_motion:
						world.apply_shake(0.2)
	if p1 == null:
		return


func _on_race_finished() -> void:
	if _finish_handled or race == null:
		return
	_finish_handled = true
	var p1: Kart = race.get_player_kart(0)
	var total: float = p1.finish_time if p1.finish_time > 0.0 else race.time
	var best: float = p1.best_lap if p1.best_lap > 0.0 else total
	var ghost: Array = race.ghost_frames if race.mode == "time_trial" else []
	var rec := save.record_race(race.track_id, total, best, p1.coins, ghost)
	var info := {"new_record": rec["new_record"], "unlocked_coral": rec["unlocked_coral"]}
	var bt: Variant = save.data["best_times"].get(race.track_id, null)
	var txt := "Pièces : %d" % int(save.data["coins"])
	if bt != null:
		txt = "Record %s : %s (meilleur tour %s) · %s" % [race.track.track_name, _format_time(float(bt["total"])), _format_time(float(bt["best_lap"])), txt]
	if _current_mode == "career":
		var summary: Dictionary = Progression.summary_for_human(race, 0)
		var car_rec: Dictionary = Progression.complete_event(save, _current_career_event, summary)
		info["stars"] = int(car_rec["stars_earned"])
		info["unlocked_drivers"] = car_rec["unlocked_drivers"]
		txt += " · Carrière : %d/3 étoiles (total %d/30)" % [int(car_rec["stars_earned"]), save.total_stars()]
	save.save_to()
	info["record_text"] = txt
	if _current_mode == "cup":
		info["cup_next"] = true
		info["cup_finish"] = int(_cup_state["race_index"]) >= Content.CUP_LAGON.size() - 1
		info["record_text"] = "Coupe Lagon — course %d/4 (%s) · %s" % [int(_cup_state["race_index"]) + 1, race.track.track_name, txt]
	paused = false
	ui.show_results(race, info)
	_set_screen("results")
	audio.update_engine(0.0, false)
	if _current_mode != "cup":
		audio.play_music("title")


func _process(delta: float) -> void:
	if ui == null or world == null or race == null:
		if world != null:
			world.update_view(null, delta, "menu", bool(save.data["settings"].get("reduce_motion", false)) if save != null else false)
		if audio != null:
			audio.update_engine(0.0, false)
		return
	var reduce_motion: bool = bool(save.data["settings"].get("reduce_motion", false))
	if screen == "race" and not paused:
		var dt: float = minf(0.05, delta)
		var inputs := _collect_inputs()
		race.update(inputs, dt)
		var events := race.drain_events()
		_handle_events(events)
		ui.update_hud(race, "race", dt)
		world.update_view(race, dt, race.phase, reduce_motion)
		var p: Kart = race.get_player_kart(0)
		var ratio: float = clampf(absf(p.speed) / Tuning.MAX_SPEED_BOOST, 0.0, 1.0)
		audio.update_engine(ratio, race.phase == "racing" or race.phase == "countdown")
		if race.phase == "finished" and not _finish_handled:
			_on_race_finished()
	elif screen == "paused" or (paused and race != null):
		ui.update_hud(race, "paused", 0.0)
		world.update_view(race, 0.0, "paused", reduce_motion)
		audio.update_engine(0.0, false)
	elif screen == "results" or screen == "cup":
		world.update_view(race, 0.0, "finished", reduce_motion)
		audio.update_engine(0.0, false)
	else:
		world.update_view(race, 0.0, race.phase, reduce_motion)
		audio.update_engine(0.0, false)


## Crochets de QA (utilisés par les tests headless de scène).
func debug_get_race() -> RaceState:
	return race


func debug_get_screen() -> String:
	return screen
