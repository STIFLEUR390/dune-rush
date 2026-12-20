class_name TrackData
extends RefCounted
## Circuit piloté par données (spline Catmull-Rom fermée, projection s/latéral,
## checkpoints, zones, décor et points sûrs de replacement hors-piste).

var track_id: String = "plage-des-surfers"
var track_name: String = "Plage des Surfers"
var mirror: bool = false
var theme: Dictionary = {}
var half_width: float = Tuning.HALF_WIDTH
var length: float = 0.0
var count: int = 0
var step: float = 1.5

var xs := PackedFloat64Array()
var zs := PackedFloat64Array()
var txs := PackedFloat64Array()
var tzs := PackedFloat64Array()
var headings := PackedFloat64Array()

var checkpoints: Array[float] = []
var ramp_s: float = 0.0
var ramp: Dictionary = {}
var boost_pads: Array[Dictionary] = []
var item_boxes: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var obstacles: Array[Dictionary] = []
var palms: Array[Dictionary] = []
var barrels: Array[Dictionary] = []
var arches: Array[Dictionary] = []
var safe_points: Array[Dictionary] = []


func _init(p_track_id: String = "plage-des-surfers", p_mirror: bool = false) -> void:
	track_id = p_track_id
	mirror = p_mirror
	var def: Dictionary = Content.track_def(p_track_id)
	track_name = String(def.get("name", track_id))
	theme = def.get("theme", {})
	var ctrl: Array = def.get("points", [])
	_build(ctrl)
	_build_content()


func _build(ctrl: Array) -> void:
	var n_ctrl := ctrl.size()
	var pts: Array = []
	if mirror and n_ctrl > 0:
		var cx := 0.0
		for p in ctrl:
			cx += float(p[0])
		cx /= float(n_ctrl)
		for p in ctrl:
			pts.append([2.0 * cx - float(p[0]), float(p[1])])
	else:
		for p in ctrl:
			pts.append([float(p[0]), float(p[1])])

	var dense_x := PackedFloat64Array()
	var dense_z := PackedFloat64Array()
	var per_seg := 40
	for i in range(n_ctrl):
		var p0: Array = pts[(i - 1 + n_ctrl) % n_ctrl]
		var p1: Array = pts[i]
		var p2: Array = pts[(i + 1) % n_ctrl]
		var p3: Array = pts[(i + 2) % n_ctrl]
		for j in range(per_seg):
			var t := float(j) / float(per_seg)
			var t2 := t * t
			var t3 := t2 * t
			var p0x: float = float(p0[0])
			var p1x: float = float(p1[0])
			var p2x: float = float(p2[0])
			var p3x: float = float(p3[0])
			var p0z: float = float(p0[1])
			var p1z: float = float(p1[1])
			var p2z: float = float(p2[1])
			var p3z: float = float(p3[1])
			var x: float = 0.5 * (2.0 * p1x + (-p0x + p2x) * t + (2.0 * p0x - 5.0 * p1x + 4.0 * p2x - p3x) * t2 + (-p0x + 3.0 * p1x - 3.0 * p2x + p3x) * t3)
			var z: float = 0.5 * (2.0 * p1z + (-p0z + p2z) * t + (2.0 * p0z - 5.0 * p1z + 4.0 * p2z - p3z) * t2 + (-p0z + 3.0 * p1z - 3.0 * p2z + p3z) * t3)
			dense_x.append(x)
			dense_z.append(z)
	var dense_n := dense_x.size()
	var cum := PackedFloat64Array()
	cum.resize(dense_n + 1)
	cum[0] = 0.0
	for i in range(1, dense_n + 1):
		var ax := dense_x[i - 1]
		var az := dense_z[i - 1]
		var bx := dense_x[i % dense_n]
		var bz := dense_z[i % dense_n]
		cum[i] = cum[i - 1] + sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az))
	length = cum[dense_n]
	var target_step := 1.5
	count = max(64, int(round(length / target_step)))
	step = length / float(count)
	xs.resize(count)
	zs.resize(count)
	var di := 0
	for i in range(count):
		var dist := float(i) * step
		while di < dense_n - 1 and cum[di + 1] < dist:
			di += 1
		var d0 := cum[di]
		var d1 := cum[di + 1]
		var f := (dist - d0) / (d1 - d0) if d1 > d0 else 0.0
		var ax2 := dense_x[di]
		var az2 := dense_z[di]
		var bx2 := dense_x[(di + 1) % dense_n]
		var bz2 := dense_z[(di + 1) % dense_n]
		xs[i] = ax2 + (bx2 - ax2) * f
		zs[i] = az2 + (bz2 - az2) * f
	txs.resize(count)
	tzs.resize(count)
	headings.resize(count)
	for i in range(count):
		var prev := (i - 1 + count) % count
		var nxt := (i + 1) % count
		var tx := xs[nxt] - xs[prev]
		var tz := zs[nxt] - zs[prev]
		var l := sqrt(tx * tx + tz * tz)
		if l < 0.00001:
			l = 1.0
		tx /= l
		tz /= l
		txs[i] = tx
		tzs[i] = tz
		headings[i] = atan2(tx, tz)


func _build_content() -> void:
	var l := length
	checkpoints = [0.0, 0.25 * l, 0.5 * l, 0.75 * l]
	ramp_s = 0.44 * l
	var rp := world_at(ramp_s, 0.0)
	ramp = {"s": ramp_s, "x": rp["x"], "z": rp["z"], "rot_y": float(rp["heading"]) - PI * 0.5}

	boost_pads.clear()
	for d in [[0.06, 0.0], [0.32, 1.6], [0.7, -1.6]]:
		var s := float(d[0]) * l
		var lat := float(d[1])
		var w := world_at(s, lat)
		boost_pads.append({"s": s, "lateral": lat, "x": w["x"], "z": w["z"],
			"rot_y": float(w["heading"]) + PI, "half_length": 2.6, "half_width": 1.7})

	item_boxes.clear()
	var bid := 0
	for frac in [0.12, 0.38, 0.72]:
		for lat in [-2.1, 2.1]:
			var s2 := float(frac) * l
			var w2 := world_at(s2, float(lat))
			item_boxes.append({"id": bid, "s": s2, "lateral": float(lat), "x": w2["x"], "z": w2["z"]})
			bid += 1

	coins.clear()
	var cid := 0
	var rows := [[0.045, -1.8, 5, 2.2], [0.16, 1.8, 6, 2.2], [0.24, -1.2, 4, 2.2],
		[0.405, 0.0, 4, 2.0], [0.515, 2.0, 5, 2.2], [0.62, -2.0, 6, 2.2],
		[0.78, 1.5, 6, 2.2], [0.88, -1.5, 5, 2.2], [0.955, 0.0, 5, 2.2]]
	for row in rows:
		for i in range(int(row[2])):
			var s3 := Tuning.wrap_s(float(row[0]) * l + float(i) * float(row[3]), l)
			var w3 := world_at(s3, float(row[1]))
			coins.append({"id": cid, "s": s3, "lateral": float(row[1]), "x": w3["x"], "z": w3["z"]})
			cid += 1

	obstacles.clear()
	palms.clear()
	barrels.clear()
	arches.clear()
	for i in range(12):
		var frac := (float(i) + 0.35) / 12.0
		if frac > 0.53 and frac < 0.67:
			continue
		var s4 := frac * l
		var side := 1.0 if i % 2 == 0 else -1.0
		var lat4 := side * (half_width + 4.4 + float((i * 7) % 5) * 1.15)
		var w4 := world_at(s4, lat4)
		var sc := 1.15 + float((i * 13) % 7) * 0.12
		palms.append({"x": w4["x"], "z": w4["z"], "rot_y": float(i) * 1.7, "scale": sc})
		obstacles.append({"x": w4["x"], "z": w4["z"], "radius": 0.55 * sc, "kind": "palm"})
	for d in [[-20.0, 90.0], [40.0, 96.0], [160.0, 20.0], [-150.0, -20.0]]:
		palms.append({"x": d[0], "z": d[1], "rot_y": float(d[0]) * 0.1, "scale": 1.4})
	var bdefs := [[0.555, half_width + 4.2], [0.575, -(half_width + 5.2)], [0.595, half_width + 5.6],
		[0.615, -(half_width + 4.4)], [0.635, half_width + 4.6], [0.645, -(half_width + 5.8)],
		[0.2, half_width + 3.2], [0.8, -(half_width + 3.2)]]
	for d in bdefs:
		var w5 := world_at(float(d[0]) * l, float(d[1]))
		var sc5 := 1.15
		barrels.append({"x": w5["x"], "z": w5["z"], "rot_y": float(d[0]) * 9.0, "scale": sc5})
		obstacles.append({"x": w5["x"], "z": w5["z"], "radius": 0.55 * sc5, "kind": "barrel"})
	for i in range(4):
		var s6 := checkpoints[i]
		var w6 := world_at(s6, 0.0)
		arches.append({"s": s6, "x": w6["x"], "z": w6["z"], "rot_y": w6["heading"], "start": i == 0})

	# Points sûrs : centre de voie, hors approche de rampe (>= 25 m d'élan)
	safe_points.clear()
	var s_gen := 0.0
	while s_gen < l:
		var d_ramp := Tuning.signed_delta_s(s_gen, ramp_s, l)
		var near_ramp_approach := d_ramp > 0.0 and d_ramp < Tuning.SAFE_MIN_RUNWAY
		var d_after_ramp := Tuning.signed_delta_s(ramp_s, s_gen, l)
		var too_close_ramp := d_after_ramp > 0.0 and d_after_ramp < 4.0
		if not near_ramp_approach and not too_close_ramp:
			var w7 := world_at(s_gen, 0.0)
			safe_points.append({"s": s_gen, "x": w7["x"], "z": w7["z"], "heading": w7["heading"]})
		s_gen += Tuning.SAFE_SPACING


func sample(s: float) -> Dictionary:
	var ss := Tuning.wrap_s(s, length)
	var f: float = ss / step
	var fi: float = floor(f)
	var i0: int = int(fi) % count
	var i1: int = (i0 + 1) % count
	var t: float = f - fi
	var tx: float = txs[i0] + (txs[i1] - txs[i0]) * t
	var tz: float = tzs[i0] + (tzs[i1] - tzs[i0]) * t
	var ln: float = sqrt(tx * tx + tz * tz)
	if ln < 0.00001:
		ln = 1.0
	tx /= ln
	tz /= ln
	return {
		"x": xs[i0] + (xs[i1] - xs[i0]) * t,
		"z": zs[i0] + (zs[i1] - zs[i0]) * t,
		"tx": tx, "tz": tz,
		"heading": atan2(tx, tz),
	}


func world_at(s: float, lateral: float = 0.0) -> Dictionary:
	var p := sample(s)
	var rx: float = p["tz"]
	var rz: float = -float(p["tx"])
	return {"x": float(p["x"]) + rx * lateral, "z": float(p["z"]) + rz * lateral, "heading": p["heading"]}


func project(x: float, z: float, hint_s: float = -1.0) -> Dictionary:
	var best_i := 0
	var best_d := INF
	if hint_s >= 0.0:
		var center := int(round(Tuning.wrap_s(hint_s, length) / step))
		for off in range(-64, 65):
			var i: int = ((center + off) % count + count) % count
			var dx := x - xs[i]
			var dz := z - zs[i]
			var d := dx * dx + dz * dz
			if d < best_d:
				best_d = d
				best_i = i
	else:
		for i in range(count):
			var dx2 := x - xs[i]
			var dz2 := z - zs[i]
			var d2 := dx2 * dx2 + dz2 * dz2
			if d2 < best_d:
				best_d = d2
				best_i = i
	var tx := txs[best_i]
	var tz := tzs[best_i]
	var dx3 := x - xs[best_i]
	var dz3 := z - zs[best_i]
	var along := dx3 * tx + dz3 * tz
	var s := Tuning.wrap_s(float(best_i) * step + along, length)
	var lateral := dx3 * tz - dz3 * tx
	return {"s": s, "lateral": lateral, "heading": atan2(tx, tz), "x": xs[best_i], "z": zs[best_i]}


func is_shortcut_zone(s: float) -> bool:
	var frac := Tuning.wrap_s(s, length) / length
	return frac > 0.54 and frac < 0.66


func corridor_limit(s: float) -> float:
	return half_width + (Tuning.SHORTCUT_MARGIN if is_shortcut_zone(s) else Tuning.CORRIDOR_MARGIN)


func choose_safe_point(s: float, back_limit: float = 90.0) -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	for sp in safe_points:
		var d := Tuning.signed_delta_s(float(sp["s"]), s, length)
		if d >= 0.0 and d <= back_limit and d < best_d:
			best_d = d
			best = sp
	if not best.is_empty():
		return best
	# repli : dernier point de contrôle sûr ou ligne de départ
	for sp in safe_points:
		var d2 := Tuning.signed_delta_s(float(sp["s"]), s, length)
		if d2 >= 0.0 and d2 < best_d:
			best_d = d2
			best = sp
	if best.is_empty():
		var w := world_at(0.0, 0.0)
		best = {"s": 0.0, "x": w["x"], "z": w["z"], "heading": w["heading"]}
	return best


func turn_curvature(s: float, ahead: float = 18.0) -> float:
	var h1 := float(sample(s + 5.0)["heading"])
	var h2 := float(sample(s + ahead)["heading"])
	return abs(Tuning.wrap_angle(h2 - h1))
