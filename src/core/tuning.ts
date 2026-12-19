/** Tuning centralisé de la conduite arcade et des items (GDD §4, §5). */
export const TUNING = {
  // Vitesses (m/s) et accélérations (m/s²)
  maxSpeed: 26,
  maxSpeedOffRoad: 19,
  maxSpeedBoost: 34,
  maxReverse: 8,
  accel: 14,
  brake: 24,
  drag: 4.5,
  offRoadDrag: 9,

  // Direction / drift
  turnRate: 1.65,
  driftTurnMultiplier: 1.2,
  driftMinSpeed: 9,
  driftTier1: 0.6,
  driftTier2: 1.4,
  miniTurbo1: 0.5,
  miniTurbo2: 1.0,

  // Boost
  boostDurationPad: 1.2,
  boostDurationTurbo: 1.5,
  boostAccelMul: 1.6,

  // Turbo start
  turboStartWindow: 0.25,
  turboStartBoost: 1.0,
  stallDuration: 0.5,

  // Saut / rampe
  gravity: 18,
  jumpVelocity: 7.2,

  // Items
  ballSpeed: 30,
  ballHitRadius: 1.65,
  ballLife: 4,
  ballMaxBounces: 3,
  oilHitRadius: 1.5,
  oilLife: 12,
  spinBall: 1.2,
  spinOil: 1.0,
  itemBoxRadius: 1.9,
  itemBoxRespawn: 4,
  coinRadius: 1.5,
  coinRespawn: 8,
  itemCooldown: 0.5,

  // Kart / collisions
  kartRadius: 1.0,
  kartCollisionDist: 1.8,

  // Course
  countdownStart: 3.0,
  goBannerTime: 0.8,
  totalLaps: 3,
  cpuKartScale: 0.8,

  // Caméra
  cameraDistance: 6.4,
  cameraHeight: 2.9,
  cameraLookAhead: 4.5,
  cameraFov: 60,
  cameraFovBoost: 8,

  // Difficulté IA (vitesse de base)
  aiBaseSpeed: { easy: 0.84, normal: 0.93, hard: 1.02 } as Record<string, number>,
  aiTurboStartChance: { easy: 0.25, normal: 0.5, hard: 0.8 } as Record<string, number>,
} as const;

export const CORAL_UNLOCK_COINS = 30;
