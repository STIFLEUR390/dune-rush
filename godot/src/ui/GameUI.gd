class_name GameUI
extends CanvasLayer
## UI complète programmeée en nœuds Control : titre, sélection, carrière,
## options, crédits, HUD, pause, résultats, coupe, contrôles tactiles.
## Aucune option payante, aucun écran d'achat, aucun classement en ligne.

signal ui_action(name: String, payload: Variant)

var root: Control
var screens: Dictionary = {}
var save: SaveGame
var touch_mode := false
var _touch := {"left": false, "right": false, "gas": false, "brake": false, "drift": false, "item_edge": false, "item_back_edge": false, "special_edge": false}
var _syncing := false

# Titre
var title_info: Label
# Sélection
var sel_track: Label
var sel_class: Label
var sel_diff: Label
var sel_driver: Label
var sel_color: Label
var sel_hint: Label
var sel_best: Label
# Carrière
var career_header: Label
var career_list: VBoxContainer
# Options
var opt_music: HSlider
var opt_sfx: HSlider
var opt_muted: CheckBox
var opt_auto: CheckBox
var opt_reduce: CheckBox
var opt_assist: CheckBox
var opt_controls_btn: Button
# Crédits
var credits_text: Label
# HUD
var hud: Control
var hud_pos: Label
var hud_lap: Label
var hud_time: Label
var hud_lap_time: Label
var hud_coins: Label
var hud_item0: Label
var hud_item1: Label
var hud_special: ProgressBar
var hud_drift: ProgressBar
var hud_banner: Label
var hud_offroad: Label
var hud_recovery: Label
var hud_wrongway: Label
var hud_mode: Label
var hud_special_name: Label
var touch_panel: Control
var top_bar: HBoxContainer
var _safe_margins := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
# Résultats
var res_title: Label
var res_badges: Label
var res_grid: GridContainer
var res_record: Label
var res_next_btn: Button
var res_retry_text := "Rejouer"
# Coupe
var cup_title: Label
var cup_grid: GridContainer
# Pause
var pause_info: Label

var _banner_text := ""
var _banner_timer := 0.0
var _career_callback: Callable


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)
	_build_theme()
	_build_title()
	_build_select()
	_build_career()
	_build_options()
	_build_credits()
	_build_hud()
	_build_pause()
	_build_results()
	_build_cup()
	apply_safe_area()
	show_screen("title")


## Décale le HUD et les contrôles tactiles hors des encoches / barres système.
func apply_safe_area() -> void:
	if top_bar == null:
		return
	var win := Vector2(DisplayServer.window_get_size())
	var view := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280, 720)
	if win.x <= 0.0 or win.y <= 0.0 or view.x <= 0.0 or view.y <= 0.0:
		return
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return
	var sx := view.x / win.x
	var sy := view.y / win.y
	_safe_margins = {
		"left": float(safe.position.x) * sx,
		"top": float(safe.position.y) * sy,
		"right": float(win.x - float(safe.position.x + safe.size.x)) * sx,
		"bottom": float(win.y - float(safe.position.y + safe.size.y)) * sy,
	}
	top_bar.position = Vector2(12.0 + float(_safe_margins["left"]), 10.0 + float(_safe_margins["top"]))
	if touch_panel != null:
		touch_panel.position = Vector2(float(_safe_margins["left"]), -150.0 - float(_safe_margins["bottom"]))
		touch_panel.offset_right = -float(_safe_margins["right"])


func _build_theme() -> void:
	var th := Theme.new()
	th.default_font_size = 18
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.13, 0.18, 0.88)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	th.set_stylebox("panel", "PanelContainer", sb)
	root.theme = th


func emit(name: String, payload: Variant = null) -> void:
	ui_action.emit(name, payload)


func _label(text: String, size: int = 18, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, action_name: String, payload: Variant = null, size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(120, 44)
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func() -> void:
		emit(action_name, payload)
	)
	return b


func _center_panel(screen_name: String, min_width: float = 720.0) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.name = screen_name
	root.add_child(center)
	screens[screen_name] = center
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_width, 0)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	return vb


func _build_title() -> void:
	var vb := _center_panel("title", 680)
	vb.add_child(_label("DUNE RUSH", 64, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_label("Course kart arcade — bureau & mobile, hors-ligne, sans option payante", 17, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_label("Dérapez, boostez, semez la pagaille sur la Plage des Surfers.", 16, HORIZONTAL_ALIGNMENT_CENTER))
	title_info = _label("", 15, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(title_info)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(_button("Jouer", "go_select", null, 22))
	row.add_child(_button("Carrière", "go_career", null, 22))
	vb.add_child(row)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	row2.add_child(_button("Options", "go_options"))
	row2.add_child(_button("Crédits", "go_credits"))
	vb.add_child(row2)


func _build_select() -> void:
	var vb := _center_panel("select", 820)
	vb.add_child(_label("Préparer la course", 36, HORIZONTAL_ALIGNMENT_CENTER))
	sel_track = _label("", 22, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(sel_track)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)
	# Ligne circuit
	grid.add_child(_button("<", "track_prev"))
	sel_track = _label("", 18, HORIZONTAL_ALIGNMENT_CENTER)
	grid.add_child(sel_track)
	grid.add_child(_button(">", "track_next"))
	sel_class = _add_cycle_row(grid, "classe", "class_prev", "class_next")
	sel_diff = _add_cycle_row(grid, "difficulté", "diff_prev", "diff_next")
	sel_driver = _add_cycle_row(grid, "pilote", "driver_prev", "driver_next")
	sel_color = _add_cycle_row(grid, "livrée", "color_prev", "color_next")
	sel_hint = _label("", 14)
	vb.add_child(sel_hint)
	sel_best = _label("", 14)
	vb.add_child(sel_best)
	var modes := HBoxContainer.new()
	modes.alignment = BoxContainer.ALIGNMENT_CENTER
	modes.add_theme_constant_override("separation", 8)
	modes.add_child(_button("Course rapide", "start_race"))
	modes.add_child(_button("Grand Prix", "start_cup"))
	vb.add_child(modes)
	var modes2 := HBoxContainer.new()
	modes2.alignment = BoxContainer.ALIGNMENT_CENTER
	modes2.add_theme_constant_override("separation", 8)
	modes2.add_child(_button("Contre-la-montre", "start_time_trial"))
	modes2.add_child(_button("Drift Attack", "start_drift_attack"))
	modes2.add_child(_button("Écran partagé 2 joueurs", "start_split"))
	vb.add_child(modes2)
	var backrow := HBoxContainer.new()
	backrow.alignment = BoxContainer.ALIGNMENT_CENTER
	backrow.add_child(_button("Retour", "back_title"))
	vb.add_child(backrow)


func _add_cycle_row(grid: GridContainer, caption: String, prev_action: String, next_action: String) -> Label:
	grid.add_child(_button("<", prev_action))
	var lab := _label(caption, 17, HORIZONTAL_ALIGNMENT_CENTER)
	grid.add_child(lab)
	grid.add_child(_button(">", next_action))
	return lab


func _build_career() -> void:
	var vb := _center_panel("career", 900)
	vb.add_child(_label("Carrière — 100 % hors-ligne, déblocages en jouant", 30, HORIZONTAL_ALIGNMENT_CENTER))
	career_header = _label("", 16, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(career_header)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(840, 340)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	career_list = VBoxContainer.new()
	career_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(career_list)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_button("Retour", "back_title"))
	vb.add_child(row)


func refresh_career(sc: SaveGame) -> void:
	if career_list == null:
		return
	for c in career_list.get_children():
		c.queue_free()
	career_header.text = "Étoiles : %d / 30 — Pilotes débloqués : %s" % [sc.total_stars(), ", ".join(sc.data["unlocks"]["drivers"])]
	for ev in Content.CAREER_EVENTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var stars := int(sc.data["career"]["stars"].get(String(ev["id"]), 0))
		var type_label := "Course" if String(ev["type"]) == "race" else ("Drift Attack" if String(ev["type"]) == "drift_attack" else "Contre-la-montre")
		var lab := _label("%s — %s (%s, %s, %s cc) — %d/3 étoiles" % [String(ev["name"]), type_label, String(Content.track_def(String(ev["track"]))["name"]), String(ev["difficulty"]), String(ev["speed_class"]), stars], 15)
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lab)
		row.add_child(_button("Lancer", "career_play", String(ev["id"])))
		career_list.add_child(row)


func _build_options() -> void:
	var vb := _center_panel("options", 720)
	vb.add_child(_label("Options", 36, HORIZONTAL_ALIGNMENT_CENTER))
	opt_music = _add_slider_row(vb, "Musique")
	opt_sfx = _add_slider_row(vb, "Effets & moteur")
	opt_muted = _add_check_row(vb, "Couper tout le son")
	opt_auto = _add_check_row(vb, "Auto-accélération")
	opt_reduce = _add_check_row(vb, "Réduire les secousses et particules")
	opt_assist = _add_check_row(vb, "Aide à la trajectoire (assistance)")
	opt_controls_btn = _button("Contrôles : Flèches + Espace", "control_toggle")
	vb.add_child(opt_controls_btn)
	vb.add_child(_label("Aucune option payante : pas d'achat intégré, pas de publicité, pas d'abonnement.", 13, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(_button("Réinitialiser la sauvegarde", "reset_save"))
	row.add_child(_button("Retour", "options_back"))
	vb.add_child(row)


func _add_slider_row(parent: VBoxContainer, caption: String) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab := _label(caption, 16)
	lab.custom_minimum_size = Vector2(190, 0)
	row.add_child(lab)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.custom_minimum_size = Vector2(320, 28)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.value_changed.connect(func(_v: float) -> void: _on_option_changed())
	row.add_child(sl)
	parent.add_child(row)
	return sl


func _add_check_row(parent: VBoxContainer, caption: String) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = caption
	cb.toggled.connect(func(_p: bool) -> void: _on_option_changed())
	parent.add_child(cb)
	return cb


func _on_option_changed() -> void:
	if _syncing:
		return
	emit("settings_changed", {
		"music_volume": opt_music.value, "sfx_volume": opt_sfx.value,
		"muted": opt_muted.button_pressed, "auto_accel": opt_auto.button_pressed,
		"reduce_motion": opt_reduce.button_pressed, "steering_assist": opt_assist.button_pressed,
	})


func sync_options(st: Dictionary) -> void:
	if opt_music == null:
		return
	_syncing = true
	opt_music.value = float(st.get("music_volume", 0.6))
	opt_sfx.value = float(st.get("sfx_volume", 0.8))
	opt_muted.button_pressed = bool(st.get("muted", false))
	opt_auto.button_pressed = bool(st.get("auto_accel", false))
	opt_reduce.button_pressed = bool(st.get("reduce_motion", false))
	opt_assist.button_pressed = bool(st.get("steering_assist", false))
	opt_controls_btn.text = "Contrôles : %s" % ("Flèches + Espace" if String(st.get("control_preset", "arrows")) == "arrows" else "ZQSD + Maj")
	_syncing = false


func _build_credits() -> void:
	var vb := _center_panel("credits", 760)
	vb.add_child(_label("Crédits", 36, HORIZONTAL_ALIGNMENT_CENTER))
	credits_text = _label("Dune Rush — jeu de course kart arcade original.\n\nMoteur : Godot Engine 4.8 (licence MIT).\nModèles 3D : générés avec Sculta (assets originaux).\nAudio : synthèse procédurale intégrée (aucun asset externe).\nInspirations : mécaniques génériques de Beach Buggy Racing et Mario Kart — aucun nom, personnage, circuit, item ou asset copié.\n\nAucune option payante : pas d'achat intégré, pas de publicité, pas d'abonnement, aucune monnaie premium. Aucun mode en ligne ni en réseau, aucune collecte de données.\n\nMerci à la communauté Godot.", 15, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(credits_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_button("Retour", "credits_back"))
	vb.add_child(row)


func _build_hud() -> void:
	hud = Control.new()
	hud.name = "hud"
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	screens["hud"] = hud
	# Bandeau haut
	var top := HBoxContainer.new()
	top.position = Vector2(12, 10)
	top.add_theme_constant_override("separation", 8)
	hud.add_child(top)
	top_bar = top
	hud_pos = _label("5/5", 20)
	top.add_child(_pill(hud_pos))
	hud_lap = _label("Tour 1/3", 20)
	top.add_child(_pill(hud_lap))
	hud_time = _label("0:00.00", 20)
	top.add_child(_pill(hud_time))
	hud_lap_time = _label("0:00.00", 16)
	top.add_child(_pill(hud_lap_time))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	hud_coins = _label("Coins 0", 18)
	top.add_child(_pill(hud_coins))
	hud_item0 = _label("Item: —", 16)
	top.add_child(_pill(hud_item0))
	hud_item1 = _label("—", 16)
	top.add_child(_pill(hud_item1))
	top.add_child(_button("Pause", "pause", null, 14))
	hud_special_name = _label("Spéciale", 13)
	hud_special_name.position = Vector2(14, 54)
	hud.add_child(hud_special_name)
	hud_special = ProgressBar.new()
	hud_special.position = Vector2(14, 74)
	hud_special.custom_minimum_size = Vector2(220, 16)
	hud_special.show_percentage = false
	hud_special.max_value = 100.0
	hud.add_child(hud_special)
	hud_drift = ProgressBar.new()
	hud_drift.position = Vector2(14, 98)
	hud_drift.custom_minimum_size = Vector2(220, 12)
	hud_drift.show_percentage = false
	hud_drift.max_value = 100.0
	hud.add_child(hud_drift)
	hud_mode = _label("", 14)
	hud_mode.position = Vector2(14, 116)
	hud.add_child(hud_mode)
	# Bannière centrale
	hud_banner = _label("", 48, HORIZONTAL_ALIGNMENT_CENTER)
	hud_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud_banner.position = Vector2(-250, 130)
	hud_banner.custom_minimum_size = Vector2(500, 80)
	hud_banner.add_theme_constant_override("outline_size", 6)
	hud.add_child(hud_banner)
	# Alertes
	hud_offroad = _label("HORS-PISTE", 18, HORIZONTAL_ALIGNMENT_CENTER)
	hud_offroad.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hud_offroad.position = Vector2(-160, -140)
	hud_offroad.custom_minimum_size = Vector2(320, 30)
	hud.add_child(hud_offroad)
	hud_recovery = _label("", 22, HORIZONTAL_ALIGNMENT_CENTER)
	hud_recovery.set_anchors_preset(Control.PRESET_CENTER)
	hud_recovery.position = Vector2(-220, 40)
	hud_recovery.custom_minimum_size = Vector2(440, 40)
	hud.add_child(hud_recovery)
	hud_wrongway = _label("MAUVAIS SENS", 26, HORIZONTAL_ALIGNMENT_CENTER)
	hud_wrongway.position = Vector2(0, 0)
	hud_wrongway.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud_wrongway.custom_minimum_size = Vector2(500, 50)
	hud_wrongway.position = Vector2(-250, 200)
	hud.add_child(hud_wrongway)
	# Contrôles tactiles
	touch_panel = PanelContainer.new()
	touch_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	touch_panel.position = Vector2(0, -150)
	touch_panel.custom_minimum_size = Vector2(0, 140)
	hud.add_child(touch_panel)
	var trow := HBoxContainer.new()
	trow.alignment = BoxContainer.ALIGNMENT_CENTER
	trow.add_theme_constant_override("separation", 6)
	touch_panel.add_child(trow)
	trow.add_child(_hold_button("<", "left"))
	trow.add_child(_hold_button(">", "right"))
	trow.add_child(_hold_button("GAZ", "gas"))
	trow.add_child(_hold_button("FREIN", "brake"))
	trow.add_child(_hold_button("DRIFT", "drift"))
	trow.add_child(_edge_button("ITEM", "item_edge"))
	trow.add_child(_edge_button("ITEM<", "item_back_edge"))
	trow.add_child(_edge_button("SPECIAL", "special_edge"))
	touch_panel.visible = false


func _pill(l: Label) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.1, 0.14, 0.72)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(l)
	return p


func _hold_button(text: String, key: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(76, 64)
	b.add_theme_font_size_override("font_size", 16)
	b.button_down.connect(func() -> void: _touch[key] = true)
	b.button_up.connect(func() -> void: _touch[key] = false)
	return b


func _edge_button(text: String, key: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(76, 64)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(func() -> void: _touch[key] = true)
	return b


func set_touch_mode(enabled: bool) -> void:
	touch_mode = enabled
	if touch_panel != null:
		touch_panel.visible = enabled and screens.get("hud") != null and (screens["hud"] as Control).visible


func consume_touch() -> Dictionary:
	var out := {"left": bool(_touch["left"]), "right": bool(_touch["right"]), "gas": bool(_touch["gas"]), "brake": bool(_touch["brake"]), "drift": bool(_touch["drift"]), "item": bool(_touch["item_edge"]), "item_back": bool(_touch["item_back_edge"]), "special": bool(_touch["special_edge"])}
	_touch["item_edge"] = false
	_touch["item_back_edge"] = false
	_touch["special_edge"] = false
	return out


func _build_pause() -> void:
	var vb := _center_panel("paused", 520)
	vb.add_child(_label("Pause", 40, HORIZONTAL_ALIGNMENT_CENTER))
	pause_info = _label("", 15, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(pause_info)
	vb.add_child(_button("Reprendre", "resume"))
	vb.add_child(_button("Recommencer", "restart"))
	vb.add_child(_button("Options", "pause_options"))
	vb.add_child(_button("Quitter vers le titre", "quit_title"))


func _build_results() -> void:
	var vb := _center_panel("results", 820)
	res_title = _label("Résultats", 38, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(res_title)
	res_badges = _label("", 18, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(res_badges)
	res_grid = GridContainer.new()
	res_grid.columns = 5
	res_grid.add_theme_constant_override("h_separation", 18)
	vb.add_child(res_grid)
	res_record = _label("", 14, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(res_record)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(_button("Menu", "quit_title"))
	row.add_child(_button("Rejouer", "retry", null, 22))
	res_next_btn = _button("Course suivante", "cup_next")
	res_next_btn.visible = false
	row.add_child(res_next_btn)
	vb.add_child(row)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_child(_button("Retour carrière", "back_career"))
	vb.add_child(row2)


func _build_cup() -> void:
	var vb := _center_panel("cup", 720)
	cup_title = _label("Coupe Lagon", 36, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(cup_title)
	cup_grid = GridContainer.new()
	cup_grid.columns = 2
	cup_grid.add_theme_constant_override("h_separation", 24)
	vb.add_child(cup_grid)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.add_child(_button("Menu", "quit_title"))
	row.add_child(_button("Rejouer la coupe", "replay_cup"))
	vb.add_child(row)


func format_time(t: float) -> String:
	if t < 0.0:
		return "—"
	var m := int(t / 60.0)
	var s := t - float(m) * 60.0
	return "%d:%05.2f" % [m, s]


func show_screen(screen_name: String) -> void:
	for key in screens.keys():
		var node: Control = screens[key]
		node.visible = (key == screen_name)
	if screen_name == "paused":
		# le HUD reste visible sous la pause
		(screens["hud"] as Control).visible = true
	if touch_panel != null:
		touch_panel.visible = touch_mode and screen_name == "race"


func show_banner(text: String, duration: float = 1.2) -> void:
	_banner_text = text
	_banner_timer = duration


func update_hud(race: RaceState, screen_name: String, dt: float) -> void:
	if race == null or hud == null:
		return
	_banner_timer = maxf(0.0, _banner_timer - dt)
	var p: Kart = race.get_player_kart(0)
	hud_pos.text = "%d/%d" % [p.position, race.karts.size()]
	hud_lap.text = "Tour %d/%d" % [clampi(p.lap if p.lap > 0 else 1, 1, race.total_laps), race.total_laps]
	hud_time.text = format_time(race.time)
	var lap_t: float = maxf(0.0, race.time - p.lap_start_time) if p.started and not p.finished else 0.0
	hud_lap_time.text = format_time(lap_t)
	hud_coins.text = "Coins %d" % p.coins
	hud_item0.text = "Item: %s" % (Content.ITEMS[p.items[0]]["name"] if p.items.size() > 0 else "—")
	hud_item1.text = ("%s" % Content.ITEMS[p.items[1]]["name"]) if p.items.size() > 1 else "—"
	hud_special.value = p.special_charge * 100.0
	hud_special_name.text = "Spéciale : %s (%d%%)" % [p.special_name, int(p.special_charge * 100.0)]
	var drift_val := 0.0
	if p.boost_time > 0.0:
		drift_val = 100.0
	elif p.drifting:
		drift_val = clampf(p.drift_charge / Tuning.DRIFT_TIER3 * 100.0, 0.0, 100.0)
	hud_drift.value = drift_val
	var mode_txt := ""
	if race.mode == "time_trial":
		mode_txt = "Contre-la-montre — fantôme local"
	elif race.mode == "drift_attack":
		mode_txt = "Drift Attack — score : %d" % int(p.drift_score)
	elif race.players_count == 2:
		mode_txt = "Écran partagé 2 joueurs"
	hud_mode.text = mode_txt
	# Alertes hors-piste / récupération
	hud_offroad.visible = (not p.on_road) and not p.recovery_active and screen_name == "race"
	if p.recovery_active:
		hud_recovery.text = "RETOUR SUR LA PISTE dans %.1f s" % maxf(0.0, p.recovery_timer)
		hud_recovery.visible = true
	elif p.wrong_way_warned:
		hud_recovery.text = "MAUVAIS SENS — revenez en arrière !"
		hud_recovery.visible = true
	else:
		hud_recovery.visible = false
		hud_wrongway.visible = false
	if p.wrong_way_warned:
		hud_wrongway.visible = true
		hud_wrongway.text = "MAUVAIS SENS"
	# Bannière
	if race.phase == "countdown":
		hud_banner.text = str(maxi(1, int(ceil(race.countdown))))
	elif race.go_banner > 0.0:
		hud_banner.text = "GO !"
	elif _banner_timer > 0.0:
		hud_banner.text = _banner_text
	else:
		hud_banner.text = ""
	# Pause info
	pause_info.text = "Échap / Start pour reprendre"


func show_results(race: RaceState, info: Dictionary) -> void:
	for c in res_grid.get_children():
		c.queue_free()
	var headers := ["#", "Pilote", "Temps", "Meilleur tour", "Pièces"]
	for h in headers:
		res_grid.add_child(_label(h, 15))
	for r in race.results:
		res_grid.add_child(_label(str(int(r["position"])), 16))
		res_grid.add_child(_label(("%s (vous)" % String(r["name"])) if bool(r["is_player"]) else String(r["name"]), 16))
		res_grid.add_child(_label(format_time(float(r["time"])) if bool(r["finished"]) else "—", 16))
		res_grid.add_child(_label(format_time(float(r["best_lap"])), 16))
		res_grid.add_child(_label(str(int(r["coins"])), 16))
	var p: Kart = race.get_player_kart(0)
	var title := "Résultats"
	if race.mode == "time_trial":
		title = "Contre-la-montre — %s" % format_time(p.finish_time)
	elif race.mode == "drift_attack":
		title = "Drift Attack — score %d" % int(p.drift_score)
	else:
		title = ["", "Victoire !", "2e place", "3e place", "4e place", "5e place", "6e place"][clampi(p.position, 0, 6)]
	res_title.text = title
	var badges := []
	if bool(info.get("new_record", false)):
		badges.append("NOUVEAU RECORD")
	if bool(info.get("unlocked_coral", false)):
		badges.append("LIVRÉE CORAIL DÉBLOQUÉE")
	if info.has("stars"):
		badges.append("%d/3 étoiles" % int(info["stars"]))
	if info.has("unlocked_drivers") and (info["unlocked_drivers"] as Array).size() > 0:
		badges.append("PILOTE DÉBLOQUÉ : " + ", ".join(info["unlocked_drivers"]))
	if bool(info.get("new_trophy", false)):
		badges.append("TROPHÉE : " + String(info.get("trophy", "")).to_upper())
	res_badges.text = "  ·  ".join(badges)
	res_record.text = String(info.get("record_text", ""))
	res_next_btn.visible = bool(info.get("cup_next", false))
	res_next_btn.text = "Classement final" if bool(info.get("cup_finish", false)) else "Course suivante"
	show_screen("results")


func show_cup_results(cup_info: Dictionary) -> void:
	for c in cup_grid.get_children():
		c.queue_free()
	cup_title.text = "Coupe Lagon — %s (%s cc%s)" % [String(cup_info.get("trophy", "")).to_upper() if String(cup_info.get("trophy", "")) != "" else "terminée", String(cup_info.get("speed_class", "150")), ", miroir" if bool(cup_info.get("mirror", false)) else ""]
	cup_grid.add_child(_label("Pilote", 16))
	cup_grid.add_child(_label("Points", 16))
	for row in cup_info.get("standings", []):
		cup_grid.add_child(_label(String(row["name"]), 16))
		cup_grid.add_child(_label(str(int(row["points"])), 16))
	show_screen("cup")
