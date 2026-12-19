import type { Difficulty, InputState, Kart, RaceEvent } from '../core/types';
import { TUNING } from '../core/tuning';
import { clamp } from './physics';
import { signedDeltaS, type Track } from './track';

export interface AiContext {
  track: Track;
  player: Kart;
  karts: Kart[];
  difficulty: Difficulty;
  dt: number;
  rng: () => number;
  events: RaceEvent[];
}

export function wrapAngle(a: number): number {
  while (a > Math.PI) a -= Math.PI * 2;
  while (a < -Math.PI) a += Math.PI * 2;
  return a;
}

/** Calcule l'entrée d'un adversaire : trajectoire, freinage virages, drift et items. */
export function computeAiInput(kart: Kart, ctx: AiContext): InputState {
  const ai = kart.ai;
  if (!ai) return { throttle: 0, steer: 0, drift: false, item: false, itemBack: false };
  const { track, dt, rng, events } = ctx;

  // Vitesse max : difficulté + rubber-banding borné (désactivé en Difficile)
  const base = TUNING.aiBaseSpeed[ctx.difficulty] ?? 0.93;
  let mul = base;
  if (ctx.difficulty !== 'hard') {
    const gap = kart.raceDist - ctx.player.raceDist; // > 0 : devant le joueur
    if (gap < -6) mul += Math.min(0.06, 0.01 + -gap * 0.00025);
    else if (gap > 6) mul -= Math.min(0.04, gap * 0.0002);
  }
  kart.speedMul = mul;
  ai.speedMul = mul;

  // Suivi de trajectoire (lookahead)
  const aheadS = kart.s + 7 + Math.max(0, kart.speed) * 0.35;
  const target = track.worldAt(aheadS, ai.line);
  const dx = target.x - kart.x;
  const dz = target.z - kart.z;
  const desired = Math.atan2(dx, dz);
  const diff = wrapAngle(desired - kart.heading);
  const steer = clamp(diff * 2.4, -1, 1);

  // Courbure à venir pour adapter la vitesse et déclencher le drift
  const h1 = track.sample(kart.s + 5).heading;
  const h2 = track.sample(kart.s + 20).heading;
  const curve = Math.abs(wrapAngle(h2 - h1));
  const safeSpeed = clamp(26 * mul - curve * 15, 11, 30);
  let throttle = 1;
  if (kart.speed > safeSpeed + 1.5) throttle = -0.25;
  if (Math.abs(diff) > 1.2 && kart.speed > 10) throttle = 0.2;
  const drift = kart.onRoad && Math.abs(diff) > 0.28 && kart.speed > 13 && curve > 0.25;

  // Items
  let item = false;
  let itemBack = false;
  ai.itemTimer -= dt;
  if (kart.items.length > 0 && ai.itemTimer <= 0 && kart.spinTime <= 0) {
    const kind = kart.items[0]!;
    if (kind === 'turbo') {
      if (curve < 0.35 && kart.onRoad) {
        item = true;
        ai.itemTimer = 1.6;
      } else if (ai.itemTimer < -3) {
        item = true;
        ai.itemTimer = 1.6;
      }
    } else if (kind === 'ball') {
      let ahead = false;
      let behind = false;
      for (const other of ctx.karts) {
        if (other.id === kart.id || other.finished) continue;
        const ds = signedDeltaS(kart.s, other.s, track.length);
        if (ds > 0 && ds < 32 && Math.abs(other.lateral - kart.lateral) < 3.2) ahead = true;
        if (ds < 0 && ds > -16) behind = true;
      }
      if (ahead) {
        item = true;
        ai.itemTimer = 1.4;
      } else if (behind && rng() < 0.5) {
        item = true;
        itemBack = true;
        ai.itemTimer = 1.4;
      } else if (ai.itemTimer < -2.5) {
        item = true;
        ai.itemTimer = 1.6;
      }
    } else {
      let behind = false;
      for (const other of ctx.karts) {
        if (other.id === kart.id || other.finished) continue;
        const ds = signedDeltaS(kart.s, other.s, track.length);
        if (ds < 0 && ds > -18 && Math.abs(other.lateral - kart.lateral) < 3.5) behind = true;
      }
      if (behind) {
        item = true;
        ai.itemTimer = 1.4;
      } else if (ai.itemTimer < -2.2) {
        item = true;
        ai.itemTimer = 1.8;
      }
    }
  }

  // Déblocage : si le kart est immobile > 2 s, on le replace sur la piste
  if (kart.spinTime <= 0 && kart.speed < 1.5) {
    ai.stuckTimer += dt;
    if (ai.stuckTimer > 2.0) {
      const s = track.sample(kart.s + 2);
      kart.x = s.x;
      kart.z = s.z;
      kart.heading = s.heading;
      kart.speed = 6;
      kart.y = 0;
      kart.vy = 0;
      ai.stuckTimer = 0;
      events.push({ type: 'reset', kartId: kart.id });
    }
  } else {
    ai.stuckTimer = 0;
  }

  return { throttle, steer, drift, item, itemBack };
}
