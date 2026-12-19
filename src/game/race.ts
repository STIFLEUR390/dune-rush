import type { Difficulty, InputState, ItemKind, Kart, RaceEvent } from '../core/types';
import { TUNING } from '../core/tuning';
import { computeAiInput } from './ai';
import { endDrift, stepKart } from './physics';
import type { Track } from './track';

export interface RaceSettings {
  difficulty: Difficulty;
  /** 0 = teal, 1 = coral (joué par le joueur) */
  playerColor: number;
  totalLaps?: number;
}

export interface RaceResult {
  position: number;
  name: string;
  isPlayer: boolean;
  time: number | null;
  bestLap: number | null;
  coins: number;
}

export interface Projectile {
  id: number;
  x: number;
  z: number;
  y: number;
  dx: number;
  dz: number;
  speed: number;
  life: number;
  bounces: number;
  ownerId: number;
  age: number;
}

export interface OilSlick {
  id: number;
  x: number;
  z: number;
  life: number;
  ownerId: number;
  age: number;
}

export interface RuntimeBox {
  id: number;
  s: number;
  x: number;
  z: number;
  active: boolean;
  respawn: number;
}

export interface RuntimeCoin {
  id: number;
  s: number;
  x: number;
  z: number;
  active: boolean;
  respawn: number;
}

export interface Race {
  track: Track;
  karts: Kart[];
  player: Kart;
  projectiles: Projectile[];
  oils: OilSlick[];
  boxes: RuntimeBox[];
  coins: RuntimeCoin[];
  phase: 'countdown' | 'racing' | 'finished';
  countdown: number;
  goBanner: number;
  time: number;
  totalLaps: number;
  difficulty: Difficulty;
  events: RaceEvent[];
  nextId: number;
  rng: () => number;
  results: RaceResult[] | null;
  turboPressTime: number | null;
  lastCountShown: number;
}

/** Couleurs : 0 teal, 1 corail, 2..5 adversaires. */
export const KART_COLORS = [0x0f7f86, 0xf26b2e, 0x3d7be0, 0x8e5ad6, 0x2fa860, 0xe0b225];

export const PLAYER_START_BACK = 21;

export function createKart(
  id: number,
  name: string,
  isPlayer: boolean,
  colorIndex: number,
  track: Track,
  s: number,
  lateral: number,
): Kart {
  const w = track.worldAt(s, lateral);
  const proj = track.project(w.x, w.z);
  return {
    id,
    name,
    isPlayer,
    colorIndex,
    x: w.x,
    y: 0,
    z: w.z,
    vy: 0,
    heading: w.heading,
    speed: 0,
    s: proj.s,
    lateral: proj.lateral,
    onRoad: Math.abs(proj.lateral) <= track.halfWidth,
    raceDist: 0,
    drifting: false,
    driftDir: 1,
    driftCharge: 0,
    driftTier: 0,
    boostTime: 0,
    turboImmune: 0,
    spinTime: 0,
    stallTime: 0,
    speedMul: 1,
    items: [],
    lap: 0,
    lapsDone: 0,
    started: false,
    visited: [false, false, false],
    lapStartTime: 0,
    bestLap: null,
    finished: false,
    finishTime: null,
    coins: 0,
    position: id + 1,
    boostPadCooldown: 0,
    rampCooldown: 0,
    itemCooldown: 0,
    wallCooldown: 0,
    boxCooldown: 0,
    driftVisual: 0,
    wheelSpin: 0,
    airTime: 0,
  };
}

export function createRace(track: Track, settings: RaceSettings, rng: () => number = Math.random): Race {
  const totalLaps = settings.totalLaps ?? TUNING.totalLaps;
  const L = track.length;
  const aiNames = ['Maya', 'Tiki', 'Kai', 'Sunny'];
  const aiGrid: { back: number; lat: number; line: number; color: number }[] = [
    { back: 5, lat: -1.8, line: -1.4, color: 2 },
    { back: 9, lat: 1.8, line: 1.2, color: 3 },
    { back: 13, lat: -1.8, line: -0.6, color: 4 },
    { back: 17, lat: 1.8, line: 1.6, color: 5 },
  ];
  const karts: Kart[] = [];
  for (let i = 0; i < aiGrid.length; i++) {
    const g = aiGrid[i]!;
    const k = createKart(i, aiNames[i]!, false, g.color, track, L - g.back, g.lat);
    k.ai = {
      line: g.line,
      itemTimer: 0.6 + rng() * 1.6,
      stuckTimer: 0,
      speedMul: TUNING.aiBaseSpeed[settings.difficulty] ?? 0.93,
      turboStart: rng() < (TUNING.aiTurboStartChance[settings.difficulty] ?? 0.5),
    };
    karts.push(k);
  }
  const player = createKart(4, 'Vous', true, settings.playerColor, track, L - PLAYER_START_BACK, 0);
  karts.push(player);

  const race: Race = {
    track,
    karts,
    player,
    projectiles: [],
    oils: [],
    boxes: track.itemBoxDefs.map((b) => ({ id: b.id, s: b.s, x: b.x, z: b.z, active: true, respawn: 0 })),
    coins: track.coinDefs.map((c) => ({ id: c.id, s: c.s, x: c.x, z: c.z, active: true, respawn: 0 })),
    phase: 'countdown',
    countdown: TUNING.countdownStart,
    goBanner: 0,
    time: 0,
    totalLaps,
    difficulty: settings.difficulty,
    events: [],
    nextId: 1,
    rng,
    results: null,
    turboPressTime: null,
    lastCountShown: 4,
  };
  updateRanking(race);
  return race;
}

export function drainEvents(race: Race): RaceEvent[] {
  return race.events.splice(0, race.events.length);
}

/** Tirage pondéré selon la position (dernier = plus de turbo/boule). */
export function rollItem(rng: () => number, position: number): ItemKind {
  const pos = Math.max(1, Math.min(5, position));
  const wTurbo = 0.25 + pos * 0.06;
  const wBall = 0.42 - pos * 0.02;
  const wOil = 0.36 - pos * 0.03;
  const total = wTurbo + wBall + wOil;
  const r = rng() * total;
  if (r < wTurbo) return 'turbo';
  if (r < wTurbo + wBall) return 'ball';
  return 'oil';
}

export function useItem(kart: Kart, backwards: boolean, race: Race): void {
  if (kart.items.length === 0 || kart.itemCooldown > 0 || kart.spinTime > 0 || kart.finished) return;
  const kind = kart.items.shift()!;
  kart.itemCooldown = TUNING.itemCooldown;
  const fx = Math.sin(kart.heading);
  const fz = Math.cos(kart.heading);
  race.events.push({ type: 'itemUse', kartId: kart.id, value: kind });
  if (kind === 'turbo') {
    kart.boostTime = Math.max(kart.boostTime, TUNING.boostDurationTurbo);
    kart.turboImmune = Math.max(kart.turboImmune, TUNING.boostDurationTurbo);
    race.events.push({ type: 'turbo', kartId: kart.id, value: 'item' });
  } else if (kind === 'ball') {
    const dir = backwards ? -1 : 1;
    race.projectiles.push({
      id: race.nextId++,
      x: kart.x + fx * dir * 2.4,
      z: kart.z + fz * dir * 2.4,
      y: 1.1,
      dx: fx * dir,
      dz: fz * dir,
      speed: TUNING.ballSpeed,
      life: TUNING.ballLife,
      bounces: 0,
      ownerId: kart.id,
      age: 0,
    });
  } else {
    // Huile : posée derrière par défaut, devant si utilisée vers l'arrière
    const off = backwards ? 2.6 : -2.6;
    race.oils.push({
      id: race.nextId++,
      x: kart.x + fx * off,
      z: kart.z + fz * off,
      life: TUNING.oilLife,
      ownerId: kart.id,
      age: 0,
    });
  }
}

export function updateProgress(kart: Kart, prevS: number, race: Race): void {
  const track = race.track;
  const L = track.length;
  let ds = kart.s - prevS;
  if (ds > L / 2) ds -= L;
  else if (ds < -L / 2) ds += L;
  if (Math.abs(ds) < L / 2) kart.raceDist += ds;

  if (kart.finished) return;

  // Checkpoints intermédiaires (1..3) dans l'ordre
  for (let i = 1; i <= 3; i++) {
    const cp = track.checkpointS[i]!;
    if (prevS < cp && kart.s >= cp && kart.s - prevS < 100) {
      kart.visited[i - 1] = true;
    }
  }

  // Ligne de départ/arrivée (franchissement vers l'avant autour de s = 0)
  const crossedStart = prevS > L - 6 && kart.s < 6 && prevS - kart.s > L - 12;
  if (crossedStart) {
    if (!kart.started) {
      kart.started = true;
      kart.lap = 1;
      kart.lapsDone = 0;
      kart.lapStartTime = race.time;
      kart.visited = [false, false, false];
    } else if (kart.visited.every(Boolean)) {
      const lapTime = race.time - kart.lapStartTime;
      if (lapTime > 1) kart.bestLap = kart.bestLap === null ? lapTime : Math.min(kart.bestLap, lapTime);
      kart.lapsDone += 1;
      kart.lapStartTime = race.time;
      kart.visited = [false, false, false];
      if (kart.lapsDone >= race.totalLaps) {
        kart.finished = true;
        kart.finishTime = race.time;
        race.events.push({ type: 'finish', kartId: kart.id });
      } else {
        kart.lap = kart.lapsDone + 1;
        race.events.push({ type: 'lap', kartId: kart.id, value: lapTime });
      }
    }
  }
}

function dist2(ax: number, az: number, bx: number, bz: number): number {
  const dx = ax - bx;
  const dz = az - bz;
  return dx * dx + dz * dz;
}

function updatePickups(race: Race, dt: number): void {
  for (const box of race.boxes) {
    if (!box.active) {
      box.respawn -= dt;
      if (box.respawn <= 0) box.active = true;
      continue;
    }
    for (const k of race.karts) {
      if (k.finished || k.items.length >= 2 || k.spinTime > 0 || k.boxCooldown > 0) continue;
      if (dist2(k.x, k.z, box.x, box.z) < TUNING.itemBoxRadius * TUNING.itemBoxRadius) {
        box.active = false;
        box.respawn = TUNING.itemBoxRespawn;
        k.boxCooldown = 0.5;
        const item = rollItem(race.rng, k.position);
        k.items.push(item);
        race.events.push({ type: 'itembox', kartId: k.id, value: item });
        break;
      }
    }
  }
  for (const coin of race.coins) {
    if (!coin.active) {
      coin.respawn -= dt;
      if (coin.respawn <= 0) coin.active = true;
      continue;
    }
    for (const k of race.karts) {
      if (k.finished) continue;
      if (dist2(k.x, k.z, coin.x, coin.z) < TUNING.coinRadius * TUNING.coinRadius) {
        coin.active = false;
        coin.respawn = TUNING.coinRespawn;
        k.coins += 1;
        race.events.push({ type: 'coin', kartId: k.id });
        break;
      }
    }
  }
}

function updateProjectiles(race: Race, dt: number): void {
  const track = race.track;
  for (let i = race.projectiles.length - 1; i >= 0; i--) {
    const p = race.projectiles[i]!;
    p.age += dt;
    p.life -= dt;
    p.x += p.dx * p.speed * dt;
    p.z += p.dz * p.speed * dt;

    const proj = track.project(p.x, p.z);
    const limit = track.corridorLimit(proj.s) - 0.4;
    if (Math.abs(proj.lateral) > limit) {
      const sample = track.sample(proj.s);
      const rx = sample.tz;
      const rz = -sample.tx;
      const vLat = p.dx * rx + p.dz * rz;
      const sign = Math.sign(proj.lateral);
      if (Math.sign(vLat) === sign || vLat === 0) {
        const ndx = p.dx - 2 * vLat * rx;
        const ndz = p.dz - 2 * vLat * rz;
        const l = Math.hypot(ndx, ndz) || 1;
        p.dx = ndx / l;
        p.dz = ndz / l;
        p.bounces += 1;
        const inside = track.worldAt(proj.s, sign * (limit - 0.3));
        p.x = inside.x;
        p.z = inside.z;
      }
    }

    let removed = p.life <= 0 || p.bounces > TUNING.ballMaxBounces;
    if (!removed) {
      for (const k of race.karts) {
        if (k.finished || k.spinTime > 0) continue;
        if (k.id === p.ownerId && p.age < 0.5) continue;
        if (k.y < 1.8 && dist2(k.x, k.z, p.x, p.z) < TUNING.ballHitRadius * TUNING.ballHitRadius) {
          k.spinTime = TUNING.spinBall;
          k.speed *= 0.45;
          endDrift(k, race.events, false);
          race.events.push({ type: 'itemHit', kartId: k.id, value: p.ownerId });
          removed = true;
          break;
        }
      }
    }
    if (removed) race.projectiles.splice(i, 1);
  }
}

function updateOils(race: Race, dt: number): void {
  for (let i = race.oils.length - 1; i >= 0; i--) {
    const o = race.oils[i]!;
    o.age += dt;
    o.life -= dt;
    let removed = o.life <= 0;
    if (!removed) {
      for (const k of race.karts) {
        if (k.finished || k.spinTime > 0 || k.turboImmune > 0) continue;
        if (k.id === o.ownerId && o.age < 0.5) continue;
        if (k.y < 1.2 && dist2(k.x, k.z, o.x, o.z) < TUNING.oilHitRadius * TUNING.oilHitRadius) {
          k.spinTime = TUNING.spinOil;
          k.speed *= 0.5;
          endDrift(k, race.events, false);
          race.events.push({ type: 'oilHit', kartId: k.id, value: o.ownerId });
          removed = true;
          break;
        }
      }
    }
    if (removed) race.oils.splice(i, 1);
  }
}

function resolveKartCollisions(race: Race): void {
  const karts = race.karts;
  for (let i = 0; i < karts.length; i++) {
    for (let j = i + 1; j < karts.length; j++) {
      const a = karts[i]!;
      const b = karts[j]!;
      if (a.finished || b.finished || a.y > 0.8 || b.y > 0.8) continue;
      let dx = b.x - a.x;
      let dz = b.z - a.z;
      let d = Math.hypot(dx, dz);
      if (d >= TUNING.kartCollisionDist) continue;
      if (d < 1e-4) {
        dx = 1;
        dz = 0;
        d = 1;
      }
      const overlap = (TUNING.kartCollisionDist - d) * 0.5;
      const nx = dx / d;
      const nz = dz / d;
      a.x -= nx * overlap;
      a.z -= nz * overlap;
      b.x += nx * overlap;
      b.z += nz * overlap;
      a.speed *= 0.985;
      b.speed *= 0.985;
    }
  }
}

export function updateRanking(race: Race): void {
  const ordered = [...race.karts].sort((a, b) => {
    if (a.finished && b.finished) return (a.finishTime ?? 0) - (b.finishTime ?? 0);
    if (a.finished) return -1;
    if (b.finished) return 1;
    return b.raceDist - a.raceDist;
  });
  ordered.forEach((k, idx) => {
    k.position = idx + 1;
  });
}

export function finishRaceNow(race: Race): void {
  if (race.phase === 'finished') return;
  race.phase = 'finished';
  updateRanking(race);
  const ordered = [...race.karts].sort((a, b) => a.position - b.position);
  race.results = ordered.map((k) => ({
    position: k.position,
    name: k.name,
    isPlayer: k.isPlayer,
    time: k.finished ? k.finishTime : null,
    bestLap: k.bestLap,
    coins: k.coins,
  }));
}

/** Avance la course d'un pas de temps. Le joueur fournit son entrée ; les IA calculent la leur. */
export function updateRace(race: Race, playerInput: InputState, dt: number): void {
  if (race.phase === 'finished') return;
  const events = race.events;
  const track = race.track;

  if (race.phase === 'countdown') {
    if (playerInput.throttle > 0.5 && race.turboPressTime === null) {
      race.turboPressTime = race.countdown;
    }
    const n = Math.max(1, Math.ceil(race.countdown));
    if (n < race.lastCountShown) {
      race.lastCountShown = n;
      events.push({ type: 'count', value: n });
    }
    race.countdown -= dt;
    if (race.countdown > 0) return;

    // GO !
    race.phase = 'racing';
    race.goBanner = TUNING.goBannerTime;
    race.time = 0;
    events.push({ type: 'go' });
    for (const k of race.karts) k.lapStartTime = 0;
    const tp = race.turboPressTime;
    if (tp !== null) {
      if (tp <= TUNING.turboStartWindow) {
        race.player.boostTime = Math.max(race.player.boostTime, TUNING.turboStartBoost);
        events.push({ type: 'turboStart', kartId: race.player.id });
      } else {
        race.player.stallTime = TUNING.stallDuration;
        events.push({ type: 'stall', kartId: race.player.id });
      }
    }
    for (const k of race.karts) {
      if (!k.isPlayer && k.ai?.turboStart) {
        k.boostTime = Math.max(k.boostTime, TUNING.turboStartBoost);
        events.push({ type: 'turboStart', kartId: k.id });
      }
    }
    return;
  }

  // --- Course ---
  race.goBanner = Math.max(0, race.goBanner - dt);
  race.time += dt;

  for (const k of race.karts) {
    if (k.finished) continue;
    let input: InputState;
    if (k.isPlayer) {
      input = playerInput;
    } else {
      input = computeAiInput(k, {
        track,
        player: race.player,
        karts: race.karts,
        difficulty: race.difficulty,
        dt,
        rng: race.rng,
        events,
      });
    }
    const prevS = k.s;
    stepKart(k, input, track, dt, events);
    updateProgress(k, prevS, race);
    if (input.item) useItem(k, input.itemBack, race);
  }

  updatePickups(race, dt);
  updateProjectiles(race, dt);
  updateOils(race, dt);
  resolveKartCollisions(race);
  updateRanking(race);

  if (race.player.finished && race.phase === 'racing') finishRaceNow(race);
}
