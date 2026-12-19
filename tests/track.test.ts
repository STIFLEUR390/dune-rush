import { describe, expect, it } from 'vitest';
import { TRACK_POINTS, Track, signedDeltaS, wrapS } from '../src/game/track';

describe('circuit Plage des Surfers', () => {
  const track = new Track();

  it('a une longueur et un échantillonnage cohérents', () => {
    expect(track.length).toBeGreaterThan(650);
    expect(track.length).toBeLessThan(1400);
    expect(track.count).toBeGreaterThan(400);
    expect(track.step).toBeCloseTo(track.length / track.count, 6);
    const p0 = track.sample(0);
    expect(p0.x).toBeCloseTo(TRACK_POINTS[0]![0], 0);
    expect(p0.z).toBeCloseTo(TRACK_POINTS[0]![1], 0);
    const pL = track.sample(track.length);
    expect(pL.x).toBeCloseTo(p0.x, 5);
    expect(pL.z).toBeCloseTo(p0.z, 5);
  });

  it('inverse worldAt/project sur toute la piste', () => {
    for (let i = 0; i < 25; i++) {
      const s = (i / 25) * track.length + 3;
      for (const lateral of [-5, -2.5, 0, 2.5, 5]) {
        const w = track.worldAt(s, lateral);
        const p = track.project(w.x, w.z);
        const ds = Math.abs(signedDeltaS(s, p.s, track.length));
        expect(ds).toBeLessThan(0.4);
        expect(Math.abs(p.lateral - lateral)).toBeLessThan(0.12);
      }
    }
  });

  it('définit des zones et un décor complets', () => {
    expect(track.checkpointS).toEqual([0, 0.25 * track.length, 0.5 * track.length, 0.75 * track.length]);
    expect(track.boostPads).toHaveLength(3);
    expect(track.itemBoxDefs).toHaveLength(6);
    expect(track.coinDefs.length).toBeGreaterThanOrEqual(20);
    expect(track.decoration.arches).toHaveLength(4);
    expect(track.decoration.palm.length).toBeGreaterThanOrEqual(12);
    expect(track.decoration.barrels.length).toBeGreaterThanOrEqual(6);
    expect(track.decoration.obstacles.length).toBeLessThanOrEqual(track.decoration.palm.length + track.decoration.barrels.length);
    expect(track.decoration.obstacles.length).toBeGreaterThanOrEqual(track.decoration.barrels.length + 8);
    expect(track.corridorLimit(track.length * 0.6)).toBeGreaterThan(track.corridorLimit(track.length * 0.2));
    expect(track.isShortcutZone(track.length * 0.6)).toBe(true);
    expect(track.isShortcutZone(track.length * 0.2)).toBe(false);
    const ramp = track.ramp;
    const ds = Math.abs(signedDeltaS(ramp.s, track.rampS, track.length));
    expect(ds).toBeLessThan(0.01);
    const far = track.sample(track.rampS);
    expect(Math.hypot(ramp.x - far.x, ramp.z - far.z)).toBeLessThan(0.01);
  });

  it('gère les distances curvilignes bouclées', () => {
    expect(wrapS(-1, 100)).toBe(99);
    expect(wrapS(101, 100)).toBe(1);
    expect(signedDeltaS(98, 2, 100)).toBeCloseTo(4, 6);
    expect(signedDeltaS(2, 98, 100)).toBeCloseTo(-4, 6);
  });
});
