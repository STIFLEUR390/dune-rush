class_name WorldView
extends Node3D
## Monde 3D Godot : circuit (ruban ArrayMesh), décor GLB Sculta, karts, items,
## dangers, fantôme local, particules, caméra poursuite et écran partagé 2 joueurs.

var env_node: WorldEnvironment
var sun: DirectionalLight3D
var camera: Camera3D
var content_root: Node3D
var split_layer: CanvasLayer
var split_root: HBoxContainer
var split_cams: Array[Camera3D] = []
var split_views: Array[SubViewportContainer] = []

var track: TrackData
var race_ref: RaceState
var attract := true
var attract_time := 0.0
var current_theme: Dictionary = {}
var shake := 0.0

var box_nodes: Array[Node3D] = []
var coin_nodes: Array[Node3D] = []
var kart_nodes: Array[Node3D] = []
var kart_particles: Array[CPUParticles3D] = []
var kart_shields: Array[MeshInstance3D] = []
var ghost_node: Node3D
var ghost_buggy: Node3D
var ball_nodes: Array[MeshInstance3D] = []
var rocket_nodes: Array[MeshInstance3D] = []
var oil_nodes: Array[MeshInstance3D] = []
var mine_nodes: Array[MeshInstance3D] = []
var _scene_cache: Dictionary = {}
var _cam_ready_map: Dictionary = {}


func _make_pool_mesh(mesh: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	mi.visible = false
	add_child(mi)
	return mi


func _ready() -> void:
	env_node = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.56, 0.83, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.7
	env_node.environment = e
	add_child(env_node)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = false
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = Tuning.CAMERA_FOV
	camera.far = 700.0
	camera.current = true
	add_child(camera)
	content_root = Node3D.new()
	add_child(content_root)
	_build_split_views()
	_build_pools()


func _build_split_views() -> void:
	split_layer = CanvasLayer.new()
	split_layer.layer = 2
	add_child(split_layer)
	split_root = HBoxContainer.new()
	split_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	split_root.add_theme_constant_override("separation", 2)
	split_root.visible = false
	split_layer.add_child(split_root)
	for i in range(2):
		var svc := SubViewportContainer.new()
		svc.stretch = true
		svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sv := SubViewport.new()
		sv.handle_input_locally = false
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		svc.add_child(sv)
		var cam := Camera3D.new()
		cam.fov = Tuning.CAMERA_FOV
		cam.far = 700.0
		cam.current = true
		sv.add_child(cam)
		split_cams.append(cam)
		split_views.append(svc)
		split_root.add_child(svc)


func _build_pools() -> void:
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = 0.42
	ball_mesh.height = 0.84
	var rocket_mesh := CapsuleMesh.new()
	rocket_mesh.radius = 0.28
	rocket_mesh.height = 1.3
	var oil_mesh := CylinderMesh.new()
	oil_mesh.top_radius = 1.35
	oil_mesh.bottom_radius = 1.5
	oil_mesh.height = 0.05
	var mine_mesh := SphereMesh.new()
	mine_mesh.radius = 0.42
	mine_mesh.height = 0.84
	for i in range(6):
		ball_nodes.append(_make_pool_mesh(ball_mesh, Color(1.0, 0.35, 0.28)))
		rocket_nodes.append(_make_pool_mesh(rocket_mesh, Color(0.95, 0.62, 0.2)))
		oil_nodes.append(_make_pool_mesh(oil_mesh, Color(0.08, 0.06, 0.12)))
		mine_nodes.append(_make_pool_mesh(mine_mesh, Color(0.25, 0.7, 0.2)))


func _load_scene(name: String) -> PackedScene:
	if _scene_cache.has(name):
		return _scene_cache[name]
	var path := "res://assets/models/%s.glb" % name
	var ps: PackedScene = load(path) as PackedScene
	_scene_cache[name] = ps
	return ps


func _instantiate_model(name: String) -> Node3D:
	var ps := _load_scene(name)
	if ps == null:
		return Node3D.new()
	var inst: Node = ps.instantiate()
	if inst is Node3D:
		return inst as Node3D
	var n := Node3D.new()
	n.add_child(inst)
	return n


func _clear_content() -> void:
	for c in content_root.get_children():
		c.queue_free()
	box_nodes.clear()
	coin_nodes.clear()
	kart_nodes.clear()
	kart_particles.clear()
	kart_shields.clear()
	ghost_node = null
	ghost_buggy = null


func _make_mat(color: Color, rough: float = 0.85, unshaded: bool = false, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = rough
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _ribbon_mesh(tr: TrackData, center_lat: float, width: float, y: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var n := tr.count
	for i in range(n):
		var p: Dictionary = tr.sample(float(i) * tr.step)
		var rx: float = float(p["tz"])
		var rz: float = -float(p["tx"])
		verts.append(Vector3(float(p["x"]) + rx * (center_lat - width * 0.5), y, float(p["z"]) + rz * (center_lat - width * 0.5)))
		verts.append(Vector3(float(p["x"]) + rx * (center_lat + width * 0.5), y, float(p["z"]) + rz * (center_lat + width * 0.5)))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	for i in range(n):
		var a := i * 2
		var b := a + 1
		var c := ((i + 1) % n) * 2
		var d := c + 1
		indices.append_array([a, c, b, b, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func build_for_track(tr: TrackData, race: RaceState = null) -> void:
	track = tr
	race_ref = race
	current_theme = tr.theme
	_clear_content()
	attract = race == null
	attract_time = 0.0
	_cam_ready_map.clear()
	if env_node != null and env_node.environment != null:
		env_node.environment.background_color = current_theme.get("sky", Color(0.56, 0.83, 1.0))
	# Sol, océan
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(340, 230)
	ground.mesh = pm
	ground.material_override = _make_mat(current_theme.get("ground", Color(0.95, 0.82, 0.6)), 0.95)
	ground.position = Vector3(5, 0, 5)
	content_root.add_child(ground)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(1200, 1200)
	water.mesh = wm
	water.material_override = _make_mat(current_theme.get("water", Color(0.16, 0.65, 0.84)), 0.25)
	water.position = Vector3(0, -0.08, 0)
	content_root.add_child(water)
	# Piste + bordures
	var road_mat := _make_mat(current_theme.get("road", Color(0.77, 0.6, 0.43)), 0.9)
	road_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var road := MeshInstance3D.new()
	road.mesh = _ribbon_mesh(tr, 0.0, tr.half_width * 2.0, 0.05)
	road.material_override = road_mat
	content_root.add_child(road)
	var line_mat := _make_mat(current_theme.get("line", Color(1.0, 0.95, 0.81)), 0.6)
	line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for lat in [-(tr.half_width - 0.18), tr.half_width - 0.18]:
		var edge := MeshInstance3D.new()
		edge.mesh = _ribbon_mesh(tr, lat, 0.36, 0.065)
		edge.material_override = line_mat
		content_root.add_child(edge)
	# Ligne de départ
	var sl := MeshInstance3D.new()
	var slm := BoxMesh.new()
	slm.size = Vector3(tr.half_width * 2.0, 0.04, 1.4)
	sl.mesh = slm
	sl.material_override = _make_mat(current_theme.get("line", Color(1.0, 0.95, 0.81)), 0.6)
	var sw: Dictionary = tr.world_at(0.0, 0.0)
	sl.position = Vector3(float(sw["x"]), 0.075, float(sw["z"]))
	sl.rotation.y = float(sw["heading"])
	content_root.add_child(sl)
	# Décor
	for p in tr.palms:
		var palm := _instantiate_model("palm_low")
		palm.position = Vector3(float(p["x"]), 0.0, float(p["z"]))
		palm.rotation.y = float(p["rot_y"])
		palm.scale = Vector3.ONE * float(p["scale"])
		content_root.add_child(palm)
	for b in tr.barrels:
		var barrel := _instantiate_model("barrel")
		barrel.position = Vector3(float(b["x"]), 0.0, float(b["z"]))
		barrel.rotation.y = float(b["rot_y"])
		barrel.scale = Vector3.ONE * float(b["scale"])
		content_root.add_child(barrel)
	for a in tr.arches:
		var arch := _instantiate_model("checkpoint_arch")
		arch.position = Vector3(float(a["x"]), 0.0, float(a["z"]))
		arch.rotation.y = float(a["rot_y"])
		arch.scale = Vector3.ONE * 1.45
		content_root.add_child(arch)
	var ramp := _instantiate_model("ramp")
	ramp.position = Vector3(float(tr.ramp["x"]), 0.02, float(tr.ramp["z"]))
	ramp.rotation.y = float(tr.ramp["rot_y"])
	ramp.scale = Vector3.ONE * 1.1
	content_root.add_child(ramp)
	for pad in tr.boost_pads:
		var pad_node := _instantiate_model("boost_pad")
		pad_node.position = Vector3(float(pad["x"]), 0.07, float(pad["z"]))
		pad_node.rotation.y = float(pad["rot_y"])
		pad_node.scale = Vector3(1.7, 1.0, 1.48)
		content_root.add_child(pad_node)
	# Boîtes et pièces dynamiques
	for b in tr.item_boxes:
		var node := _instantiate_model("item_box")
		node.position = Vector3(float(b["x"]), 1.55, float(b["z"]))
		node.scale = Vector3.ONE * 1.25
		node.visible = false
		content_root.add_child(node)
		box_nodes.append(node)
	for c in tr.coins:
		var cnode := _instantiate_model("coin_low")
		cnode.position = Vector3(float(c["x"]), 1.05, float(c["z"]))
		cnode.scale = Vector3.ONE * 0.95
		cnode.visible = false
		content_root.add_child(cnode)
		coin_nodes.append(cnode)
	# Karts de la course
	if race != null:
		for k in race.karts:
			_spawn_kart_node(k)
		if race.mode == "time_trial":
			_spawn_ghost_node()
	if split_players_count() < 2:
		split_root.visible = false


func split_players_count() -> int:
	if race_ref == null:
		return 0
	return race_ref.players_count if race_ref.players_count == 2 else 0


func _spawn_kart_node(k: Kart) -> void:
	var root := Node3D.new()
	content_root.add_child(root)
	var buggy := _instantiate_model("buggy")
	buggy.rotation.y = PI
	buggy.scale = Vector3.ONE * 0.8
	_tint_buggy(buggy, k.color_index)
	root.add_child(buggy)
	var shield := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.35
	sm.height = 2.7
	shield.mesh = sm
	shield.material_override = _make_mat(Color(0.4, 0.9, 1.0, 0.22), 0.2, true, 0.22)
	shield.visible = false
	root.add_child(shield)
	var parts := CPUParticles3D.new()
	parts.amount = 16
	parts.lifetime = 0.45
	parts.local_coords = false
	parts.emitting = false
	parts.direction = Vector3(0, 1, 0)
	parts.spread = 60.0
	parts.gravity = Vector3(0, -2.0, 0)
	parts.initial_velocity_min = 1.0
	parts.initial_velocity_max = 2.6
	parts.scale_amount_min = 0.16
	parts.scale_amount_max = 0.4
	parts.color = Color(0.95, 0.88, 0.72)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.95, 0.88, 0.72)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.5
	pmesh.height = 1.0
	parts.mesh = pmesh
	parts.material_override = pmat
	root.add_child(parts)
	kart_nodes.append(root)
	kart_particles.append(parts)
	kart_shields.append(shield)


func _tint_buggy(buggy: Node, color_index: int) -> void:
	var main_col: Color = Content.KART_COLORS[color_index % Content.KART_COLORS.size()]
	var accent: Color = Color(0.95, 0.42, 0.18) if color_index == 0 else Color(1.0, 0.9, 0.76)
	_apply_tint_recursive(buggy, main_col, accent)


func _apply_tint_recursive(node: Node, main_col: Color, accent: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(i)
				if mat is StandardMaterial3D:
					var sm := mat as StandardMaterial3D
					var nm := sm.resource_name.to_lower()
					if nm.contains("teal") or nm.contains("coral"):
						var dup: StandardMaterial3D = sm.duplicate()
						dup.albedo_color = main_col if nm.contains("teal") else accent
						mi.set_surface_override_material(i, dup)
	for c in node.get_children():
		_apply_tint_recursive(c, main_col, accent)


func _spawn_ghost_node() -> void:
	ghost_node = Node3D.new()
	content_root.add_child(ghost_node)
	ghost_buggy = _instantiate_model("buggy")
	ghost_buggy.rotation.y = PI
	ghost_buggy.scale = Vector3.ONE * 0.8
	_make_ghost_recursive(ghost_buggy)
	ghost_node.add_child(ghost_buggy)
	ghost_node.visible = false


func _make_ghost_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var m := _make_mat(Color(0.7, 0.9, 1.0, 0.35), 0.4, true, 0.35)
				mi.set_surface_override_material(i, m)
	for c in node.get_children():
		_make_ghost_recursive(c)


func apply_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func start_race(race: RaceState) -> void:
	build_for_track(race.track, race)
	attract = false
	shake = 0.0


func show_attract(tr: TrackData) -> void:
	build_for_track(tr, null)
	attract = true


func update_view(race: RaceState, dt: float, phase: String, reduce_motion: bool) -> void:
	if track == null:
		return
	if attract or race == null:
		attract_time += dt
		var c: Dictionary = track.world_at(0.0, 0.0)
		var ang: float = attract_time * 0.22 + 2.2
		camera.position = Vector3(float(c["x"]) + sin(ang) * 15.0, 5.4, float(c["z"]) + cos(ang) * 15.0)
		camera.look_at(Vector3(float(c["x"]), 1.4, float(c["z"])), Vector3.UP)
		camera.fov = 52.0
		return
	# Karts
	for i in range(mini(race.karts.size(), kart_nodes.size())):
		var k: Kart = race.karts[i]
		var root: Node3D = kart_nodes[i]
		root.visible = true
		root.position = Vector3(k.x, k.y, k.z)
		root.rotation.y = k.heading + k.drift_visual + k.yaw_spin_visual
		root.visible = k.respawn_transition <= 0.18 or int(k.respawn_transition * 20.0) % 2 == 0
		var shield: MeshInstance3D = kart_shields[i]
		shield.visible = k.shield_time > 0.0
		var parts: CPUParticles3D = kart_particles[i]
		var emitting := false
		if not reduce_motion and phase == "racing" and not k.finished:
			if k.boost_time > 0.0:
				emitting = true
				(parts.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.65, 0.25)
			elif k.drifting or (not k.on_road and absf(k.speed) > 8.0):
				emitting = true
				(parts.material_override as StandardMaterial3D).albedo_color = Color(0.95, 0.88, 0.72)
		parts.emitting = emitting
	# Boîtes / pièces / projectiles / dangers
	for i in range(mini(box_nodes.size(), race.boxes.size())):
		var b: Dictionary = race.boxes[i]
		var bn: Node3D = box_nodes[i]
		bn.visible = bool(b["active"])
		if bn.visible:
			bn.position = Vector3(float(b["x"]), 1.55 + sin(race.time * 2.0 + float(i)) * 0.2, float(b["z"]))
			bn.rotation.y += dt * 1.3
	for i in range(mini(coin_nodes.size(), race.coins.size())):
		var c2: Dictionary = race.coins[i]
		var cn: Node3D = coin_nodes[i]
		cn.visible = bool(c2["active"])
		if cn.visible:
			cn.position = Vector3(float(c2["x"]), 1.05 + sin(race.time * 3.0 + float(i) * 0.7) * 0.1, float(c2["z"]))
			cn.rotation.y += dt * 3.2
	for n in ball_nodes:
		n.visible = false
	for n in rocket_nodes:
		n.visible = false
	var bi := 0
	var ri := 0
	for p in race.projectiles:
		var yoff: float = sin(race.time * 12.0 + float(p["id"])) * 0.1
		if String(p["kind"]) == "beach_ball" and bi < ball_nodes.size():
			ball_nodes[bi].visible = true
			ball_nodes[bi].position = Vector3(float(p["x"]), float(p["y"]) + yoff, float(p["z"]))
			ball_nodes[bi].rotation.y += dt * 6.0
			bi += 1
		elif ri < rocket_nodes.size():
			rocket_nodes[ri].visible = true
			rocket_nodes[ri].position = Vector3(float(p["x"]), float(p["y"]) + yoff, float(p["z"]))
			rocket_nodes[ri].rotation.y = atan2(float(p["dx"]), float(p["dz"]))
			ri += 1
	for n in oil_nodes:
		n.visible = false
	for n in mine_nodes:
		n.visible = false
	var oi := 0
	var mi := 0
	for h in race.hazards:
		if String(h["kind"]) == "oil" and oi < oil_nodes.size():
			oil_nodes[oi].visible = true
			oil_nodes[oi].position = Vector3(float(h["x"]), 0.1, float(h["z"]))
			oi += 1
		elif mi < mine_nodes.size():
			mine_nodes[mi].visible = true
			mine_nodes[mi].position = Vector3(float(h["x"]), 0.45, float(h["z"]))
			mi += 1
	# Fantôme local
	if ghost_node != null:
		var gp := race.ghost_position_at(race.time)
		if gp.has("visible") and bool(gp["visible"]):
			ghost_node.visible = true
			ghost_node.position = Vector3(float(gp["x"]), 0.0, float(gp["z"]))
			ghost_node.rotation.y = float(gp["heading"])
		else:
			ghost_node.visible = false
	# Caméras
	var split_mode: bool = race.players_count == 2 and race.human_karts.size() == 2
	split_root.visible = split_mode
	if split_mode:
		for i in range(2):
			_update_follow_cam(split_cams[i], race.human_karts[i], dt, reduce_motion)
	else:
		_update_follow_cam(camera, race.get_player_kart(0), dt, reduce_motion)


func _update_follow_cam(cam: Camera3D, k: Kart, dt: float, reduce_motion: bool) -> void:
	var fx: float = sin(k.heading)
	var fz: float = cos(k.heading)
	var dist: float = Tuning.CAMERA_DISTANCE + (-0.4 if k.boost_time > 0.0 else 0.0)
	var desired := Vector3(k.x - fx * dist, Tuning.CAMERA_HEIGHT + k.y * 0.55, k.z - fz * dist)
	if not _cam_ready_map.has(cam) or cam.position.distance_to(desired) > 40.0:
		cam.position = desired
		_cam_ready_map[cam] = true
	var kk: float = 1.0 - exp(-6.5 * dt)
	cam.position = cam.position.lerp(desired, kk)
	shake = maxf(0.0, shake - dt * 2.8)
	var amp: float = 0.0 if reduce_motion else shake
	var target := Vector3(k.x + fx * Tuning.CAMERA_LOOK_AHEAD, 1.15 + k.y * 0.5, k.z + fz * Tuning.CAMERA_LOOK_AHEAD)
	if amp > 0.0:
		target += Vector3(randf_range(-amp, amp) * 0.4, randf_range(-amp, amp) * 0.3, 0.0)
	cam.look_at(target, Vector3.UP)
	var target_fov: float = Tuning.CAMERA_FOV + (Tuning.CAMERA_FOV_BOOST if k.boost_time > 0.0 else 0.0)
	cam.fov = lerpf(cam.fov, target_fov, minf(1.0, dt * 4.5))
