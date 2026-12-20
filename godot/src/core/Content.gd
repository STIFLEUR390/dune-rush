class_name Content
extends RefCounted
## Données de contenu 100 % originales de Dune Rush : items, pilotes, circuits,
## coupe, classes de vitesse et carrière. Aucun contenu Beach Buggy Racing /
## Mario Kart n'est copié (voir docs/wiki et docs/legal).

const ITEMS := {
	"turbo": {"name": "Turbo", "role": "Mobilité / défense", "desc": "Boost 1,5 s + immunité à l'huile"},
	"beach_ball": {"name": "Boule de plage", "role": "Offensif", "desc": "Projectile qui rebondit sur les bords, fait tourner 1,2 s"},
	"oil": {"name": "Huile", "role": "Piège", "desc": "Flaque au sol : fait déraper 1,0 s, ignorée par Turbo"},
	"coconut_rocket": {"name": "Coco-roquette", "role": "Offensif guidé", "desc": "Poursuit le kart devant et le fait tourner 1,4 s"},
	"bubble_shield": {"name": "Bouclier bulle", "role": "Défensif", "desc": "Bloque le prochain effet négatif pendant 4 s"},
	"beach_bolt": {"name": "Éclair de plage", "role": "Zone", "desc": "Ralentit les adversaires devant (-30 % pendant 1,5 s)"},
	"melon_mine": {"name": "Mine pastèque", "role": "Piège", "desc": "Mine posée derrière (ou devant) : spin 1,2 s au contact"},
	"shell_magnet": {"name": "Aimant à coquillages", "role": "Utilitaire", "desc": "Attire les pièces proches pendant 5 s"},
}
const ITEM_ORDER := ["turbo", "beach_ball", "oil", "coconut_rocket", "bubble_shield", "beach_bolt", "melon_mine", "shell_magnet"]

const DRIVERS := {
	"koa": {"name": "Koa", "title": "la surfeuse", "speed": 1.0, "accel": 1.0, "handling": 1.0, "defense": 1.0,
		"special": "Vague de surf", "special_desc": "Une vague projette et fait déraper 0,8 s les adversaires devant (18 m).", "unlock_stars": 0},
	"mako": {"name": "Mako", "title": "le pilote requin", "speed": 1.05, "accel": 0.95, "handling": 0.95, "defense": 1.0,
		"special": "Turbo requin", "special_desc": "Boost de 3 s + immunité à l'huile.", "unlock_stars": 3},
	"nui": {"name": "Nui", "title": "l'inventeur", "speed": 0.97, "accel": 1.05, "handling": 1.03, "defense": 1.0,
		"special": "Bouclier corail", "special_desc": "Bouclier 6 s + aimant à pièces 4 s.", "unlock_stars": 6},
	"tala": {"name": "Tala", "title": "la gardienne du récif", "speed": 0.98, "accel": 1.0, "handling": 1.06, "defense": 1.05,
		"special": "Tempête de sable", "special_desc": "Ralentit tous les adversaires devant (-30 % pendant 2 s).", "unlock_stars": 9},
}
const DRIVER_ORDER := ["koa", "mako", "nui", "tala"]

const TRACK_ORDER := ["plage-des-surfers", "jungle-perdue", "dunes-dorees", "fjord-de-glace", "base-lagon"]
const CUP_LAGON := ["plage-des-surfers", "jungle-perdue", "dunes-dorees", "fjord-de-glace"]

const TRACK_DEFS := {
	"plage-des-surfers": {
		"name": "Plage des Surfers",
		"theme": {"sky": Color(0.56, 0.83, 1.0), "ground": Color(0.95, 0.82, 0.6), "road": Color(0.77, 0.6, 0.43),
			"line": Color(1.0, 0.95, 0.81), "water": Color(0.16, 0.65, 0.84), "accent": Color(0.95, 0.42, 0.18)},
		"points": [[0, 72], [55, 68], [105, 48], [128, 10], [112, -34], [72, -60], [32, -54], [8, -28],
			[-24, -22], [-58, -48], [-98, -38], [-122, 2], [-104, 46], [-58, 70]],
	},
	"jungle-perdue": {
		"name": "Jungle Perdue",
		"theme": {"sky": Color(0.62, 0.86, 0.78), "ground": Color(0.35, 0.55, 0.28), "road": Color(0.55, 0.43, 0.28),
			"line": Color(0.96, 0.9, 0.72), "water": Color(0.15, 0.5, 0.42), "accent": Color(0.95, 0.78, 0.2)},
		"points": [[0, 64], [48, 76], [92, 58], [118, 18], [104, -28], [68, -56], [24, -50], [0, -24],
			[-34, -30], [-70, -56], [-112, -44], [-132, 2], [-110, 46], [-54, 64]],
	},
	"dunes-dorees": {
		"name": "Dunes Dorées",
		"theme": {"sky": Color(0.98, 0.82, 0.58), "ground": Color(0.93, 0.72, 0.38), "road": Color(0.72, 0.5, 0.3),
			"line": Color(1.0, 0.94, 0.8), "water": Color(0.3, 0.6, 0.75), "accent": Color(0.85, 0.3, 0.2)},
		"points": [[0, 80], [60, 80], [110, 58], [140, 14], [124, -36], [84, -66], [34, -64], [-10, -44],
			[-52, -60], [-96, -54], [-132, -14], [-124, 36], [-80, 70], [-34, 86]],
	},
	"fjord-de-glace": {
		"name": "Fjord de Glace",
		"theme": {"sky": Color(0.8, 0.9, 0.98), "ground": Color(0.9, 0.95, 1.0), "road": Color(0.55, 0.68, 0.82),
			"line": Color(1.0, 1.0, 1.0), "water": Color(0.2, 0.45, 0.72), "accent": Color(0.35, 0.55, 0.9)},
		"points": [[0, 75], [55, 78], [100, 60], [120, 20], [105, -25], [65, -50], [20, -45], [-10, -20],
			[-45, -15], [-75, -40], [-115, -25], [-135, 15], [-110, 55], [-55, 72]],
	},
	"base-lagon": {
		"name": "Base du Lagon",
		"theme": {"sky": Color(0.45, 0.2, 0.55), "ground": Color(0.24, 0.3, 0.36), "road": Color(0.3, 0.42, 0.48),
			"line": Color(0.4, 0.95, 0.95), "water": Color(0.13, 0.6, 0.66), "accent": Color(0.2, 0.95, 0.9)},
		"points": [[0, 68], [45, 72], [90, 56], [114, 18], [100, -26], [64, -52], [24, -48], [4, -22],
			[-30, -18], [-65, -42], [-106, -30], [-126, 10], [-106, 52], [-55, 66]],
	},
}

const SPEED_CLASSES := {"50": 0.82, "100": 0.92, "150": 1.0, "200": 1.12}
const SPEED_CLASS_ORDER := ["50", "100", "150", "200"]
const DIFFICULTIES := {
	"facile": {"ai": 0.86, "rubber": true, "label": "Facile"},
	"normal": {"ai": 0.94, "rubber": true, "label": "Normal"},
	"difficile": {"ai": 1.02, "rubber": false, "label": "Difficile"},
}
const DIFFICULTY_ORDER := ["facile", "normal", "difficile"]
const CUP_POINTS := [10, 7, 5, 3, 2, 1]
const AI_NAMES := ["Maya", "Tiki", "Kai", "Sunny"]
const KART_COLORS := [Color(0.06, 0.5, 0.52), Color(0.95, 0.42, 0.18), Color(0.24, 0.48, 0.88),
	Color(0.56, 0.35, 0.84), Color(0.18, 0.66, 0.38), Color(0.88, 0.7, 0.15)]

## Carrière locale (10 épreuves). Les étoiles se gagnent en jouant uniquement.
const CAREER_EVENTS := [
	{"id": "car_01", "name": "Rivage tranquille", "type": "race", "track": "plage-des-surfers", "speed_class": "50", "difficulty": "facile", "laps": 3, "stars": [3, 2, 1]},
	{"id": "car_02", "name": "Dérapage sur le sable", "type": "drift_attack", "track": "plage-des-surfers", "speed_class": "100", "difficulty": "facile", "laps": 2, "stars": [900, 1800, 3200]},
	{"id": "car_03", "name": "Chrono du lagon", "type": "time_trial", "track": "plage-des-surfers", "speed_class": "100", "difficulty": "normal", "laps": 2, "stars": [95.0, 78.0, 66.0]},
	{"id": "car_04", "name": "Sentier de la jungle", "type": "race", "track": "jungle-perdue", "speed_class": "100", "difficulty": "normal", "laps": 3, "stars": [3, 2, 1]},
	{"id": "car_05", "name": "Racines et drift", "type": "drift_attack", "track": "jungle-perdue", "speed_class": "150", "difficulty": "normal", "laps": 2, "stars": [1100, 2200, 3800]},
	{"id": "car_06", "name": "Ligne droite des dunes", "type": "time_trial", "track": "dunes-dorees", "speed_class": "150", "difficulty": "normal", "laps": 2, "stars": [100.0, 82.0, 70.0]},
	{"id": "car_07", "name": "Course des dunes", "type": "race", "track": "dunes-dorees", "speed_class": "150", "difficulty": "normal", "laps": 3, "stars": [3, 2, 1]},
	{"id": "car_08", "name": "Tempête de glace", "type": "race", "track": "fjord-de-glace", "speed_class": "200", "difficulty": "difficile", "laps": 3, "stars": [3, 2, 1]},
	{"id": "car_09", "name": "Glissade polaire", "type": "drift_attack", "track": "base-lagon", "speed_class": "200", "difficulty": "difficile", "laps": 2, "stars": [1200, 2400, 4200]},
	{"id": "car_10", "name": "Finale du récif", "type": "race", "track": "base-lagon", "speed_class": "200", "difficulty": "difficile", "laps": 3, "stars": [3, 2, 1]},
]

static func track_def(track_id: String) -> Dictionary:
	return TRACK_DEFS.get(track_id, TRACK_DEFS["plage-des-surfers"])

static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, ITEMS["turbo"])

static func get_driver(driver_id: String) -> Dictionary:
	return DRIVERS.get(driver_id, DRIVERS["koa"])

static func speed_mul_for(speed_class: String) -> float:
	return float(SPEED_CLASSES.get(speed_class, 1.0))

static func difficulty_def(difficulty: String) -> Dictionary:
	return DIFFICULTIES.get(difficulty, DIFFICULTIES["normal"])

static func drift_score_stars(event: Dictionary, score: float) -> int:
	var thresholds: Array = event.get("stars", [1000, 2000, 3000])
	var stars := 0
	for t in thresholds:
		if score >= float(t):
			stars += 1
	return stars

static func race_stars(event: Dictionary, position: int) -> int:
	var thresholds: Array = event.get("stars", [3, 2, 1])
	# 3★ si position <= thresholds[2] (1), 2★ si <= thresholds[1], 1★ si <= thresholds[0]
	var stars := 0
	if position <= int(thresholds[2]):
		stars = 3
	elif position <= int(thresholds[1]):
		stars = 2
	elif position <= int(thresholds[0]):
		stars = 1
	return stars

static func time_trial_stars(event: Dictionary, total_time: float) -> int:
	var thresholds: Array = event.get("stars", [100.0, 80.0, 65.0])
	var stars := 0
	if total_time <= float(thresholds[2]):
		stars = 3
	elif total_time <= float(thresholds[1]):
		stars = 2
	elif total_time <= float(thresholds[0]):
		stars = 1
	return stars
