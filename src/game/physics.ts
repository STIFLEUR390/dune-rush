import type { InputState, Kart, RaceEvent } from '../core/types';
import { TUNING } from '../core/tuning';
import { signedDeltaS, type Track } from './track';

export const clamp = (v: number, lo: number, hi: number): number => Math.max(lo, Math.min(hi, v));

export const moveTowards = (value: number, target: number, maxDelta: number): number => {
  if (Math.abs(target - value) <= maxDelta) return target;
  return value + Math.sign(target - value) * maxDelta;
};

export function endDrift(kart: Kart, events: RaceEvent[], reward: boolean): void {
  if (kart.drifting) {
    const tier = kart.driftTier;
    if (reward && tier > 0) {
      const boost = tier >= 2 ? TUNING.miniTurbo2 : TUNING.miniTurbo1;
      kart.boostTime = Math.max(kart.boostTime, boost);
      events.push({ type: 'miniturbo', kartId: kart.id, value: tier });
    }
  }
  kart.drifting = false;
  kart.driftCharge = 0;
  kart.driftTier = 0;
}

/**
 * Avance un kart d'un pas de temps (conduite arcade, drift, boost, rampe,
 * murs de corridor, collisions avec le décor). Met à jour kart.s/lateral/onRoad.
 */
export function stepKart(kart: Kart, input: InputState, track: Track, dt: number, events: RaceEvent[]): void {
  const t = TUNING;

  kart.boostPadCooldown = Math.max(0, kart.boostPadCooldown - dt);
  kart.rampCooldown = Math.max(0, kart.rampCooldown - dt);
  kart.itemCooldown = Math.max(0, kart.itemCooldown - dt);
  kart.wallCooldown = Math.max(0, kart.wallCooldown - dt);
  kart.boxCooldown = Math.max(0, kart.boxCooldown - dt);

  // --- Kart touché (spin) : perte de contrôle temporaire ---
  if (kart.spinTime > 0) {
    kart.spinTime = Math.max(0, kart.spinTime - dt);
    kart.heading += 6 * dt * (kart.driftDir || 1);
    kart.speed = moveTowards(kart.speed, 0, 16 * dt);
    kart.boostTime = Math.max(0, kart.boostTime - dt);
    kart.turboImmune = Math.max(0, kart.turboImmune - dt);
    endDrift(kart, events, false);
    kart.driftVisual = moveTowards(kart.driftVisual, 0, dt * 2.4);
    kart.x += Math.sin(kart.heading) * kart.speed * dt;
    kart.z += Math.cos(kart.heading) * kart.speed * dt;
    const p = track.project(kart.x, kart.z);
    kart.s = p.s;
    kart.lateral = p.lateral;
    kart.onRoad = Math.abs(p.lateral) <= track.halfWidth;
    return;
  }

  const boosting = kart.boostTime > 0;
  kart.boostTime = Math.max(0, kart.boostTime - dt);
  kart.turboImmune = Math.max(0, kart.turboImmune - dt);

  let throttleIn = clamp(input.throttle, -1, 1);
  if (kart.stallTime > 0) {
    kart.stallTime = Math.max(0, kart.stallTime - dt);
    throttleIn = 0;
  }
  const steerIn = clamp(input.steer, -1, 1);

  // --- Drift ---
  const canStartDrift =
    input.drift && Math.abs(kart.speed) > t.driftMinSpeed && Math.abs(steerIn) > 0.15 && kart.y <= 0.002;
  if (canStartDrift && !kart.drifting) {
    kart.drifting = true;
    kart.driftDir = Math.sign(steerIn) || 1;
    kart.driftCharge = 0;
    kart.driftTier = 0;
  }
  if (kart.drifting) {
    // Le drift reste actif tant qu'on maintient la touche (le contre-braquage
    // redresse la trajectoire sans interrompre la charge).
    if (!input.drift || Math.abs(kart.speed) < 6.5) {
      endDrift(kart, events, true);
    } else {
      // En sable, la charge plafonne au palier 1 (GDD §4)
      if (Math.abs(kart.speed) > t.driftMinSpeed && (kart.onRoad || kart.driftTier < 1)) kart.driftCharge += dt;
      const tier = kart.driftCharge >= t.driftTier2 ? 2 : kart.driftCharge >= t.driftTier1 ? 1 : 0;
      if (tier > kart.driftTier) {
        kart.driftTier = tier;
        events.push({ type: tier >= 2 ? 'drift2' : 'drift1', kartId: kart.id, value: tier });
      }
    }
  }

  // --- Vitesse ---
  const mul = kart.speedMul || 1;
  let maxTarget: number;
  if (boosting) maxTarget = t.maxSpeedBoost * mul;
  else if (kart.onRoad) maxTarget = t.maxSpeed * mul;
  else maxTarget = t.maxSpeedOffRoad * mul;

  if (throttleIn > 0) {
    if (kart.speed < maxTarget) {
      const a = t.accel * (boosting ? t.boostAccelMul : 1) * throttleIn;
      kart.speed = Math.min(maxTarget, kart.speed + a * dt);
    } else if (kart.speed > maxTarget) {
      kart.speed = Math.max(maxTarget, kart.speed - 7 * dt);
    }
  } else if (throttleIn < 0) {
    if (kart.speed > 0) {
      kart.speed = Math.max(0, kart.speed - t.brake * -throttleIn * dt);
    } else {
      kart.speed = Math.max(-t.maxReverse, kart.speed - t.accel * 0.6 * -throttleIn * dt);
    }
  } else {
    const drag = kart.onRoad ? t.drag : t.offRoadDrag;
    kart.speed = moveTowards(kart.speed, 0, drag * dt);
  }
  if (!kart.onRoad && !boosting && throttleIn >= 0 && kart.speed > maxTarget) {
    kart.speed = Math.max(maxTarget, kart.speed - 8 * dt);
  }

  // --- Direction ---
  const speedFactor = clamp(Math.abs(kart.speed) / 9, 0, 1) * (kart.speed < 0 ? -1 : 1);
  const driftMul = kart.drifting ? (kart.onRoad ? t.driftTurnMultiplier : 1.15) : 1;
  const airMul = kart.y > 0.002 ? 0.35 : 1;
  kart.heading += steerIn * speedFactor * t.turnRate * driftMul * airMul * dt;

  // --- Rampe (tremplin) ---
  if (kart.y <= 0.001 && kart.rampCooldown <= 0 && kart.speed > 6) {
    const ds = signedDeltaS(kart.s, track.rampS, track.length);
    if (Math.abs(ds) < 2.4 && Math.abs(kart.lateral) < 2.2) {
      kart.vy = t.jumpVelocity;
      kart.y = 0.01;
      kart.rampCooldown = 1.5;
      endDrift(kart, events, false);
      events.push({ type: 'jump', kartId: kart.id });
    }
  }

  // --- Boost pads ---
  if (kart.boostPadCooldown <= 0 && kart.y < 0.6 && kart.speed > 0) {
    for (const pad of track.boostPads) {
      const ds = signedDeltaS(kart.s, pad.s, track.length);
      if (Math.abs(ds) < pad.halfLength && Math.abs(kart.lateral - pad.lateral) < pad.halfWidth + 0.5) {
        kart.boostTime = Math.max(kart.boostTime, t.boostDurationPad);
        kart.boostPadCooldown = 0.6;
        events.push({ type: 'boost', kartId: kart.id, value: 'pad' });
        break;
      }
    }
  }

  // --- Intégration position + saut ---
  kart.x += Math.sin(kart.heading) * kart.speed * dt;
  kart.z += Math.cos(kart.heading) * kart.speed * dt;
  if (kart.y > 0 || kart.vy > 0) {
    kart.vy -= t.gravity * dt;
    kart.y += kart.vy * dt;
    kart.airTime += dt;
    if (kart.y <= 0) {
      kart.y = 0;
      const impact = Math.abs(kart.vy);
      kart.vy = 0;
      if (kart.airTime > 0.2) events.push({ type: 'land', kartId: kart.id, value: impact });
      kart.airTime = 0;
    }
  } else {
    kart.airTime = 0;
  }

  // --- Projection & murs de corridor ---
  let proj = track.project(kart.x, kart.z);
  const limit = track.corridorLimit(proj.s);
  if (Math.abs(proj.lateral) > limit) {
    const clampedLat = Math.sign(proj.lateral) * limit;
    const world = track.worldAt(proj.s, clampedLat);
    kart.x = world.x;
    kart.z = world.z;
    kart.speed *= 0.5;
    endDrift(kart, events, false);
    if (kart.wallCooldown <= 0) {
      events.push({ type: 'wall', kartId: kart.id });
      kart.wallCooldown = 0.45;
    }
    proj = track.project(kart.x, kart.z);
  }
  kart.s = proj.s;
  kart.lateral = proj.lateral;
  kart.onRoad = Math.abs(proj.lateral) <= track.halfWidth;

  // --- Collisions avec le décor (palmiers, barils) ---
  if (kart.y < 1.0) {
    for (const ob of track.decoration.obstacles) {
      const dx = kart.x - ob.x;
      const dz = kart.z - ob.z;
      const dist = Math.hypot(dx, dz);
      const minDist = ob.radius + 0.9;
      if (dist < minDist && dist > 1e-5) {
        const push = (minDist - dist) / dist;
        kart.x += dx * push;
        kart.z += dz * push;
        kart.speed *= 0.82;
        endDrift(kart, events, false);
        if (kart.wallCooldown <= 0) {
          events.push({ type: 'wall', kartId: kart.id });
          kart.wallCooldown = 0.45;
        }
        proj = track.project(kart.x, kart.z);
        kart.s = proj.s;
        kart.lateral = proj.lateral;
        kart.onRoad = Math.abs(proj.lateral) <= track.halfWidth;
      }
    }
  }

  // --- Visuel ---
  const targetVisual = kart.drifting ? kart.driftDir * 0.28 : 0;
  kart.driftVisual = moveTowards(kart.driftVisual, targetVisual, dt * 1.8);
  kart.wheelSpin += (kart.speed * dt) / 0.4;
}
