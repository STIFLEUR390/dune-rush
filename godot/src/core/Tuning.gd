class_name Tuning
extends RefCounted
## Constantes de game feel et de la spécification hors-piste (docs/wiki/Comportement-Hors-Piste.md).

# Conduite (unités monde : ~mètres, secondes)
const MAX_SPEED := 26.0
const MAX_SPEED_BOOST := 34.0
const MAX_REVERSE := 8.0
const ACCEL := 14.0
const BRAKE := 24.0
const DRAG := 4.5
const OFFROAD_DRAG := 9.0
const TURN_RATE := 1.65
const DRIFT_TURN_MULT := 1.2
const DRIFT_MIN_SPEED := 9.0
const DRIFT_TIER1 := 0.6
const DRIFT_TIER2 := 1.3
const DRIFT_TIER3 := 2.1
const MINI_TURBO_TIER1 := 0.5
const MINI_TURBO_TIER2 := 0.9
const MINI_TURBO_TIER3 := 1.4
const DRIFT_OFFROAD_MULT := 1.15

# Boost / turbo start
const BOOST_PAD_DURATION := 1.2
const BOOST_TURBO_DURATION := 1.5
const BOOST_ACCEL_MUL := 1.6
const TURBO_START_WINDOW := 0.25
const TURBO_START_BOOST := 1.0
const STALL_DURATION := 0.5

# Saut / rampe
const GRAVITY := 18.0
const JUMP_VELOCITY := 7.2

# Hors-piste et récupération (spécification Dune Rush)
const OFFROAD_SPEED_FACTOR := 0.72
const OFFROAD_ACCEL_FACTOR := 0.85
const RECOVERY_TIMER := 1.5
const RECOVERY_SPEED_FACTOR := 0.30
const RECOVERY_INVULN := 1.5
const RECOVERY_TRANSITION := 0.35
const STUCK_SPEED := 1.5
const STUCK_TIME := 2.0
const WRONG_WAY_DOT := -0.342 # cos(110°)
const WRONG_WAY_WARN := 1.0
const WRONG_WAY_RESET := 4.0
const SAFE_MIN_RUNWAY := 25.0
const SAFE_SPACING := 6.0
const AI_RECOVERY_DELAY := 1.5

# Items et projectiles
const BALL_SPEED := 30.0
const BALL_HIT_RADIUS := 1.65
const BALL_LIFE := 4.0
const BALL_MAX_BOUNCES := 3
const ROCKET_SPEED := 24.0
const ROCKET_HIT_RADIUS := 1.7
const ROCKET_LIFE := 3.2
const OIL_HIT_RADIUS := 1.5
const OIL_LIFE := 12.0
const MINE_HIT_RADIUS := 1.6
const MINE_LIFE := 15.0
const MINE_ARM_TIME := 0.35
const SPIN_BALL := 1.2
const SPIN_OIL := 1.0
const SPIN_ROCKET := 1.4
const SPIN_MINE := 1.2
const SHIELD_DURATION := 4.0
const MAGNET_RADIUS := 12.0
const MAGNET_SPEED := 14.0
const MAGNET_DURATION := 5.0
const BOLT_FACTOR := 0.7
const BOLT_DURATION := 1.5
const VAGUE_RADIUS := 18.0
const VAGUE_SPIN := 0.8
const TALA_FACTOR := 0.7
const TALA_DURATION := 2.0

# Pickups / collisions
const ITEM_BOX_RADIUS := 1.9
const ITEM_BOX_RESPAWN := 4.0
const COIN_RADIUS := 1.5
const COIN_RESPAWN := 8.0
const ITEM_COOLDOWN := 0.5
const KART_RADIUS := 1.0
const KART_COLLISION_DIST := 1.8
const HALF_WIDTH := 5.5
const CORRIDOR_MARGIN := 9.0
const SHORTCUT_MARGIN := 21.0

# Course
const COUNTDOWN_START := 3.0
const GO_BANNER_TIME := 0.8
const TOTAL_LAPS := 3
const CUP_RACE_COUNT := 4
const GHOST_SAMPLE_INTERVAL := 0.1

# Caméra
const CAMERA_DISTANCE := 6.4
const CAMERA_HEIGHT := 2.9
const CAMERA_LOOK_AHEAD := 4.5
const CAMERA_FOV := 60.0
const CAMERA_FOV_BOOST := 8.0

# IA
const AI_LOOKAHEAD_BASE := 7.0
const AI_LOOKAHEAD_FACTOR := 0.35
const RUBBER_AHEAD_MAX := 0.06
const RUBBER_BEHIND_MAX := 0.04
const AI_TURBO_START_CHANCE := {"facile": 0.25, "normal": 0.5, "difficile": 0.8}

# Pixi/Spéciale
const SPECIAL_DRIFT_RATE := 0.12
const SPECIAL_COIN_BONUS := 0.06
const SPECIAL_MINITURBO_BONUS := 0.08
const SPECIAL_MAX := 1.0

# Couleurs / libellés des événements d'items
const SPIN_DEFAULT := 1.2


static func wrap_angle(a: float) -> float:
	while a > PI:
		a -= TAU
	while a < -PI:
		a += TAU
	return a


static func wrap_s(s: float, length: float) -> float:
	var r := fposmod(s, length)
	return r


static func signed_delta_s(a: float, b: float, length: float) -> float:
	var d := fposmod(b - a, length)
	if d > length * 0.5:
		d -= length
	return d


static func mini_turbo_for_tier(tier: int) -> float:
	match tier:
		3:
			return MINI_TURBO_TIER3
		2:
			return MINI_TURBO_TIER2
		_:
			return MINI_TURBO_TIER1
