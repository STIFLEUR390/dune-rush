extends SceneTree
## Test d'intégration de la scène principale (Main + UI + WorldView + audio)
## godot --headless --path godot --script res://tests/test_scene.gd

var pass_count := 0
var fail_count := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		pass_count += 1
	else:
		fail_count += 1
		print("  FAIL [scene] ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _step(main: Node, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		main._process(0.05)
		t += 0.05


func _run() -> void:
	var ps: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	check(ps != null, "Main.tscn chargé")
	if ps == null:
		quit(1)
		return
	var main: Node = ps.instantiate()
	root.add_child(main)
	await process_frame
	check(main.debug_get_screen() == "title", "écran titre au démarrage")
	check(main.ui != null and main.world != null and main.audio != null, "UI, monde et audio créés")
	# Options / crédits
	main._on_ui_action("go_options", null)
	check(main.debug_get_screen() == "options", "écran options")
	main._on_ui_action("settings_changed", {"auto_accel": true, "reduce_motion": false, "music_volume": 0.5})
	check(bool(main.save.data["settings"]["auto_accel"]) == true, "option auto-accélération appliquée")
	main._on_ui_action("control_toggle", null)
	check(String(main.save.data["settings"]["control_preset"]) == "zqsd", "préréglage contrôles commuté")
	main._on_ui_action("control_toggle", null)
	main._on_ui_action("options_back", null)
	check(main.debug_get_screen() == "title", "retour titre depuis options")
	main._on_ui_action("go_credits", null)
	check(main.debug_get_screen() == "credits", "écran crédits")
	main._on_ui_action("credits_back", null)
	main._on_ui_action("go_select", null)
	check(main.debug_get_screen() == "select", "écran sélection")
	main._on_ui_action("track_next", null)
	main._on_ui_action("driver_next", null)
	main._on_ui_action("color_next", null)
	check(int(main._sel["track_idx"]) == 1, "cycle circuit")
	main._on_ui_action("track_prev", null)
	# Course rapide
	main._on_ui_action("start_race", null)
	check(main.debug_get_screen() == "race", "écran course")
	check(main.debug_get_race().phase == "countdown", "décompte au départ")
	_step(main, 3.6)
	check(main.debug_get_race().phase == "racing", "passage en course")
	_step(main, 2.5)
	var r: RaceState = main.debug_get_race()
	check(r.time > 1.0 and r.human_karts[0].speed > 4.0, "le joueur avance (auto-accélération)")
	# Pause / reprise
	main._on_ui_action("pause", null)
	check(main.debug_get_screen() == "paused" and main.paused, "pause")
	main._on_ui_action("resume", null)
	check(main.debug_get_screen() == "race" and not main.paused, "reprise")
	# Pause -> options -> retour pause
	main._on_ui_action("pause", null)
	main._on_ui_action("pause_options", null)
	check(main.debug_get_screen() == "options", "options depuis pause")
	main._on_ui_action("options_back", null)
	check(main.debug_get_screen() == "paused", "retour pause depuis options")
	main._on_ui_action("resume", null)
	# Fin de course -> résultats
	r.force_finish_humans()
	_step(main, 0.1)
	check(main.debug_get_screen() == "results", "écran résultats")
	check(main.save.data["best_times"].has("plage-des-surfers"), "record enregistré")
	# Contre-la-montre + fantôme
	main._on_ui_action("quit_title", null)
	check(main.debug_get_screen() == "title", "retour titre")
	main._on_ui_action("start_time_trial", null)
	check(main.debug_get_race().mode == "time_trial" and main.debug_get_race().karts.size() == 1, "mode contre-la-montre")
	_step(main, 3.6)
	_step(main, 2.0)
	check(main.debug_get_race().ghost_frames.size() >= 5, "fantôme enregistré")
	main.debug_get_race().force_finish_humans()
	_step(main, 0.1)
	check(main.debug_get_screen() == "results", "résultats contre-la-montre")
	check(main.save.ghost_for("plage-des-surfers").size() >= 5, "fantôme sauvegardé")
	# Drift Attack
	main._on_ui_action("quit_title", null)
	main._on_ui_action("start_drift_attack", null)
	check(main.debug_get_race().mode == "drift_attack", "mode drift attack")
	_step(main, 3.6)
	main.debug_get_race().force_finish_humans()
	_step(main, 0.1)
	check(main.debug_get_screen() == "results", "résultats drift attack")
	# Écran partagé
	main._on_ui_action("quit_title", null)
	main._on_ui_action("start_split", null)
	var rsp: RaceState = main.debug_get_race()
	check(rsp.players_count == 2 and rsp.human_karts.size() == 2, "écran partagé 2 joueurs")
	_step(main, 3.6)
	_step(main, 1.0)
	rsp.force_finish_humans()
	_step(main, 0.1)
	check(main.debug_get_screen() == "results", "résultats écran partagé")
	# Coupe Grand Prix (4 courses)
	main._on_ui_action("quit_title", null)
	main._on_ui_action("start_cup", null)
	for i in range(4):
		_step(main, 3.6)
		main.debug_get_race().force_finish_humans()
		_step(main, 0.1)
		check(main.debug_get_screen() == "results", "résultats coupe course %d" % (i + 1))
		main._on_ui_action("cup_next", null)
	check(main.debug_get_screen() == "cup", "écran classement final de coupe")
	check(main.save.data["trophies"].has("coupe-lagon:150:normal"), "trophée de coupe enregistré")
	# Carrière
	main._on_ui_action("quit_title", null)
	main._on_ui_action("go_career", null)
	check(main.debug_get_screen() == "career", "écran carrière")
	main._on_ui_action("career_play", "car_01")
	check(main.debug_get_screen() == "race" and main.debug_get_race().track_id == "plage-des-surfers", "épreuve de carrière lancée")
	_step(main, 3.6)
	main.debug_get_race().force_finish_humans()
	_step(main, 0.1)
	check(main.debug_get_screen() == "results", "résultats carrière")
	check(int(main.save.data["career"]["stars"].get("car_01", 0)) == 3, "3 étoiles carrière")
	check(main.save.is_driver_unlocked("mako"), "Mako débloqué via carrière")
	main._on_ui_action("back_career", null)
	check(main.debug_get_screen() == "career", "retour carrière")
	# Retour titre + monde attractif
	main._on_ui_action("back_title", null)
	check(main.debug_get_screen() == "title", "retour titre final")
	_step(main, 0.2)
	print("\n=== SCENE: %d passed, %d failed ===" % [pass_count, fail_count])
	quit(1 if fail_count > 0 else 0)
