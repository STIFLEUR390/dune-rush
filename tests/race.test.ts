import { describe, expect, it } from 'vitest';
import type { InputState } from '../src/core/types';
import { createRace, finishRaceNow, rollItem, updateProgress, updateRace } from '../src/game/race';
import { Track } from '../src/game/track';

const track = new Track();
const idle: InputState = { throttle: 0, steer: 0, drift: false, item: false, itemBack: false };
const go: InputState = { throttle: 1, steer: 0, drift: false, item: false, itemBack: false };

function seeded(seed = 1): () => number {
  let s = seed >>> 0;
  return () => {
    s = (Math.imul(s, 1664525) + 1013904223) >>> 0;
    return s / 4294967296;
  };
}

describe('course et classement', () => {
  it('crée 5 karts, joueur en dernière position, 3 tours', () => {
    const race = createRace(track, { difficulty: 'normal', playerColor: 0 }, seeded(7));
    expect(race.karts).toHaveLength(5);
    expect(race.phase).toBe('countdown');
    expect(race.totalLaps).toBe(3);
    expect(race.player.name).toBe('Vous');
    expect(race.player.isPlayer).toBe(true);
    expect(race.player.position).toBe(5);
    expect(race.karts.filter((k) => !k.isPlayer).every((k) => k.ai)).toBe(true);
    expect(race.boxes).toHaveLength(6);
    expect(race.coins.length).toBeGreaterThanOrEqual(20);
    expect(race.player.colorIndex).toBe(0);
    // le joueur commence derrière la ligne, les IA devant
    for (const ai of race.karts.filter((k) => !k.isPlayer)) {
      expect(ai.raceDist).toBe(0);
    }
  });

  it('décompte 3-2-1-GO puis lance la course', () => {
    const race = createRace(track, { difficulty: 'normal', playerColor: 0 }, seeded(1));
    let guard = 0;
    while (race.phase === 'countdown' && guard++ < 400) updateRace(race, idle, 1 / 60);
    expect(race.phase).toBe('racing');
    const types = race.events.map((e) => e.type);
    expect(types).toContain('go');
    expect(race.events.filter((e) => e.type === 'count').map((e) => e.value)).toEqual([3, 2, 1]);
    expect(race.goBanner).toBeGreaterThan(0);
    // La course avance maintenant
    const before = race.time;
    updateRace(race, go, 1 / 60);
    expect(race.time).toBeGreaterThan(before);
    expect(race.player.speed).toBeGreaterThan(0);
  });

  it('accorde le turbo start dans la fenêtre et calcule un calage sinon', () => {
    // Dans la fenêtre (dernier 0,25 s)
    const race = createRace(track, { difficulty: 'easy', playerColor: 0 }, seeded(2));
    while (race.phase === 'countdown' && race.countdown > 0.2) updateRace(race, idle, 1 / 60);
    let guard = 0;
    while (race.phase === 'countdown' && guard++ < 100) updateRace(race, go, 1 / 60);
    expect(race.phase).toBe('racing');
    expect(race.player.boostTime).toBeGreaterThan(0.5);
    expect(race.events.some((e) => e.type === 'turboStart' && e.kartId === race.player.id)).toBe(true);

    // Trop tôt : calage 0,5 s
    const race2 = createRace(track, { difficulty: 'easy', playerColor: 0 }, seeded(2));
    guard = 0;
    while (race2.phase === 'countdown' && guard++ < 400) updateRace(race2, go, 1 / 60);
    expect(race2.phase).toBe('racing');
    expect(race2.player.stallTime).toBeGreaterThan(0);
    expect(race2.player.boostTime).toBe(0);
    expect(race2.events.some((e) => e.type === 'stall' && e.kartId === race2.player.id)).toBe(true);
  });

  it('valide les tours uniquement avec les checkpoints dans l’ordre', () => {
    const race = createRace(track, { difficulty: 'normal', playerColor: 0 }, seeded(3));
    race.phase = 'racing';
    const k = race.player;
    const L = track.length;
    const cross = (prev: number, next: number, time: number): void => {
      race.time = time;
      k.s = next;
      updateProgress(k, prev, race);
    };

    // 1re ligne de départ franchie
    cross(L - 2, 1, 5);
    expect(k.started).toBe(true);
    expect(k.lap).toBe(1);
    expect(k.lapsDone).toBe(0);
    expect(k.lapStartTime).toBe(5);

    // Tour valide : cp1, cp2, cp3 puis ligne
    for (let i = 1; i <= 3; i++) {
      const cp = track.checkpointS[i]!;
      cross(cp - 1, cp + 1, 10 + i);
    }
    expect(k.visited).toEqual([true, true, true]);
    cross(L - 1, 1, 60);
    expect(k.lapsDone).toBe(1);
    expect(k.lap).toBe(2);
    expect(k.bestLap).toBeCloseTo(55, 5);
    expect(k.visited).toEqual([false, false, false]);

    // Tour invalide (checkpoints sautés) : ne compte pas
    cross(L - 1, 1, 100);
    expect(k.lapsDone).toBe(1);
    expect(k.lap).toBe(2);

    // Deux tours valides restants -> arrivée
    for (let lap = 0; lap < 2; lap++) {
      for (let i = 1; i <= 3; i++) {
        const cp = track.checkpointS[i]!;
        cross(cp - 1, cp + 1, 110 + lap * 30 + i);
      }
      cross(L - 1, 1, 130 + lap * 30);
    }
    expect(k.finished).toBe(true);
    expect(k.finishTime).toBe(160);
    expect(k.bestLap).toBeLessThan(55);
    finishRaceNow(race);
    expect(race.phase).toBe('finished');
    expect(race.results).not.toBeNull();
    expect(race.results![0]!.isPlayer).toBe(true);
    expect(race.results![0]!.time).toBe(160);
    expect(race.results).toHaveLength(5);
  });

  it('tire les items selon la position', () => {
    const rng = seeded(42);
    const counts = (pos: number) => {
      const c = { turbo: 0, ball: 0, oil: 0 };
      for (let i = 0; i < 3000; i++) c[rollItem(rng, pos)]++;
      return c;
    };
    const first = counts(1);
    const last = counts(5);
    expect(first.turbo + first.ball + first.oil).toBe(3000);
    expect(last.turbo + last.ball + last.oil).toBe(3000);
    expect(last.turbo).toBeGreaterThan(first.turbo);
    expect(first.oil).toBeGreaterThan(last.oil);
  });

  it('les 4 IA terminent 3 tours sans rester bloquées', () => {
    const race = createRace(track, { difficulty: 'normal', playerColor: 0 }, seeded(9));
    const rng = seeded(99);
    race.rng = rng;
    let steps = 0;
    // décompte
    while (race.phase === 'countdown' && steps++ < 500) updateRace(race, idle, 1 / 30);
    let elapsed = 0;
    while (elapsed < 260 && race.karts.some((k) => !k.isPlayer && !k.finished)) {
      updateRace(race, idle, 1 / 30);
      elapsed += 1 / 30;
      race.events.length = 0; // évite l'accumulation
    }
    const ais = race.karts.filter((k) => !k.isPlayer);
    for (const ai of ais) {
      expect(ai.finished).toBe(true);
      expect(ai.finishTime).not.toBeNull();
      expect(ai.bestLap).not.toBeNull();
      expect(ai.raceDist).toBeGreaterThan(track.length * 2.5);
    }
    expect(race.player.finished).toBe(false);
    expect(race.results).toBeNull();
  }, 45000);
});
