import { describe, expect, it } from 'vitest';
import type { RaceEvent } from '../src/core/types';
import { stepKart } from '../src/game/physics';
import { createKart } from '../src/game/race';
import { Track } from '../src/game/track';

const track = new Track();

function roadKart(s = 100, lateral = 0) {
  const k = createKart(0, 'Test', true, 0, track, s, lateral);
  k.heading = track.sample(s).heading;
  return k;
}

describe('physique arcade', () => {
  it('accélère moins vite et plafonne plus bas hors-piste', () => {
    const road = roadKart(100, 0);
    road.speed = 0;
    const off = roadKart(100, 7);
    off.speed = 0;
    expect(off.onRoad).toBe(false);
    const inp = { throttle: 1, steer: 0, drift: false, item: false, itemBack: false };
    for (let i = 0; i < 240; i++) {
      const rw = track.worldAt(road.s, 0);
      road.x = rw.x;
      road.z = rw.z;
      road.heading = rw.heading;
      const ow = track.worldAt(off.s, 7);
      off.x = ow.x;
      off.z = ow.z;
      off.heading = ow.heading;
      stepKart(road, inp, track, 1 / 60, []);
      stepKart(off, inp, track, 1 / 60, []);
    }
    expect(road.speed).toBeGreaterThan(24);
    expect(road.speed).toBeLessThanOrEqual(26.01);
    expect(off.speed).toBeLessThanOrEqual(19.05);
    expect(off.speed).toBeGreaterThan(17);
    expect(road.speed).toBeGreaterThan(off.speed + 4);
  });

  it('freine puis passe en marche arrière', () => {
    const k = roadKart(100, 0);
    k.speed = 10;
    for (let i = 0; i < 90; i++) stepKart(k, { throttle: -1, steer: 0, drift: false, item: false, itemBack: false }, track, 1 / 60, []);
    expect(k.speed).toBeLessThan(0);
    expect(k.speed).toBeGreaterThanOrEqual(-8.01);
  });

  it('charge le drift en 2 paliers et donne un mini-turbo à la relâche', () => {
    const k = roadKart(100, 0);
    k.speed = 15;
    const events: RaceEvent[] = [];
    let tier1At = -1;
    let tier2At = -1;
    for (let i = 0; i < 120; i++) {
      // on garde le kart au centre pour isoler la charge de drift
      const w = track.worldAt(k.s, 0);
      k.x = w.x;
      k.z = w.z;
      k.heading = w.heading;
      stepKart(k, { throttle: 1, steer: 0.2, drift: true, item: false, itemBack: false }, track, 1 / 60, events);
      if (tier1At < 0 && k.driftTier >= 1) tier1At = i;
      if (tier2At < 0 && k.driftTier >= 2) tier2At = i;
    }
    expect(k.drifting).toBe(true);
    expect(k.driftTier).toBe(2);
    expect(tier1At).toBeGreaterThan(20);
    expect(tier2At).toBeGreaterThan(tier1At + 20);
    expect(events.some((e) => e.type === 'drift1')).toBe(true);
    expect(events.some((e) => e.type === 'drift2')).toBe(true);

    // relâche du drift -> mini-turbo palier 2 (1,0 s)
    stepKart(k, { throttle: 1, steer: 0.2, drift: false, item: false, itemBack: false }, track, 1 / 60, events);
    expect(k.drifting).toBe(false);
    expect(k.boostTime).toBeGreaterThan(0.9);
    expect(events.some((e) => e.type === 'miniturbo')).toBe(true);
  });

  it('plafonne la charge de drift au palier 1 hors-piste', () => {
    const k = roadKart(100, 7);
    k.speed = 14;
    const events: RaceEvent[] = [];
    for (let i = 0; i < 150; i++) {
      const w = track.worldAt(k.s, 7);
      k.x = w.x;
      k.z = w.z;
      k.heading = w.heading;
      stepKart(k, { throttle: 1, steer: 0.2, drift: true, item: false, itemBack: false }, track, 1 / 60, events);
    }
    expect(k.drifting).toBe(true);
    expect(k.driftTier).toBe(1);
    expect(k.driftCharge).toBeLessThan(1.4);
    stepKart(k, { throttle: 1, steer: 0.2, drift: false, item: false, itemBack: false }, track, 1 / 60, events);
    expect(k.boostTime).toBeGreaterThan(0.4);
    expect(k.boostTime).toBeLessThan(0.6);
  });

  it('saute au tremplin puis atterrit', () => {
    const s0 = track.rampS - 9;
    const k = roadKart(s0, 0);
    k.speed = 20;
    const events: RaceEvent[] = [];
    let maxY = 0;
    for (let i = 0; i < 180; i++) {
      stepKart(k, { throttle: 1, steer: 0, drift: false, item: false, itemBack: false }, track, 1 / 60, events);
      maxY = Math.max(maxY, k.y);
    }
    expect(maxY).toBeGreaterThan(0.7);
    expect(events.some((e) => e.type === 'jump')).toBe(true);
    expect(events.some((e) => e.type === 'land')).toBe(true);
    expect(k.y).toBe(0);
  });

  it('déclenche un boost sur la dalle de boost', () => {
    const pad = track.boostPads[0]!;
    const k = roadKart(pad.s - 8, pad.lateral);
    k.speed = 16;
    const events: RaceEvent[] = [];
    for (let i = 0; i < 80; i++) {
      stepKart(k, { throttle: 1, steer: 0, drift: false, item: false, itemBack: false }, track, 1 / 60, events);
    }
    expect(events.some((e) => e.type === 'boost')).toBe(true);
    expect(k.boostTime).toBeGreaterThan(0);
  });

  it('clamp le kart dans le corridor et le ralentit', () => {
    const k = roadKart(10, 0);
    const limit = track.corridorLimit(10);
    const outside = track.worldAt(10, limit + 6);
    k.x = outside.x;
    k.z = outside.z;
    k.heading = outside.heading + Math.PI / 2;
    k.speed = 20;
    const events: RaceEvent[] = [];
    stepKart(k, { throttle: 1, steer: 0, drift: false, item: false, itemBack: false }, track, 1 / 60, events);
    const p = track.project(k.x, k.z);
    expect(Math.abs(p.lateral)).toBeLessThanOrEqual(limit + 0.05);
    expect(k.speed).toBeLessThan(14);
    expect(events.some((e) => e.type === 'wall')).toBe(true);
  });
});
