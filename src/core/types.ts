export type Difficulty = 'easy' | 'normal' | 'hard';
export type ItemKind = 'turbo' | 'ball' | 'oil';
export type Phase = 'title' | 'select' | 'countdown' | 'racing' | 'paused' | 'results';

export interface Settings {
  musicVolume: number;
  sfxVolume: number;
  muted: boolean;
  autoAccel: boolean;
  reduceMotion: boolean;
  difficulty: Difficulty;
}

export interface BestTime {
  total: number;
  bestLap: number;
}

export interface SaveData {
  version: 1;
  coins: number;
  bestTimes: Record<string, BestTime>;
  unlocks: { coral: boolean };
  settings: Settings;
}

export interface InputState {
  /** -1 frein/marche arrière, 0 roue libre, 1 accélération */
  throttle: number;
  /** -1 gauche, 1 droite */
  steer: number;
  drift: boolean;
  item: boolean;
  itemBack: boolean;
}

export interface AiState {
  /** décalage latéral préféré sur la piste (m) */
  line: number;
  itemTimer: number;
  stuckTimer: number;
  /** multiplicateur de vitesse max (difficulté + rubber-band) */
  speedMul: number;
  turboStart: boolean;
}

export interface Kart {
  id: number;
  name: string;
  isPlayer: boolean;
  colorIndex: number;
  ai?: AiState;

  // Dynamique monde (Three-like : Y haut, X/Z sol)
  x: number;
  y: number;
  z: number;
  vy: number;
  heading: number;
  speed: number;

  // Piste
  s: number;
  lateral: number;
  onRoad: boolean;
  raceDist: number;

  // Conduite
  drifting: boolean;
  driftDir: number;
  driftCharge: number;
  driftTier: number;
  boostTime: number;
  turboImmune: number;
  spinTime: number;
  stallTime: number;
  speedMul: number;

  // Items & course
  items: ItemKind[];
  lap: number;
  lapsDone: number;
  started: boolean;
  visited: [boolean, boolean, boolean];
  lapStartTime: number;
  bestLap: number | null;
  finished: boolean;
  finishTime: number | null;
  coins: number;
  position: number;

  // Cooldowns / état interne
  boostPadCooldown: number;
  rampCooldown: number;
  itemCooldown: number;
  wallCooldown: number;
  boxCooldown: number;

  // Visuel
  driftVisual: number;
  wheelSpin: number;
  airTime: number;
}

export type RaceEventType =
  | 'count'
  | 'go'
  | 'turboStart'
  | 'stall'
  | 'drift1'
  | 'drift2'
  | 'miniturbo'
  | 'turbo'
  | 'boost'
  | 'jump'
  | 'land'
  | 'wall'
  | 'coin'
  | 'itembox'
  | 'itemUse'
  | 'itemHit'
  | 'oilHit'
  | 'lap'
  | 'finish'
  | 'reset'
  | 'overtake';

export interface RaceEvent {
  type: RaceEventType;
  kartId?: number;
  value?: number | string;
}
