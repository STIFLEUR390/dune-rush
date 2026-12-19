import { describe, expect, it } from 'vitest';
import type { InputState } from '../src/core/types';
import { createRace, updateRace, useItem, type Race } from '../src/game/race';
import { Track } from '../src/game/track';

const track = new Track();
const idle: InputState = { throttle: 0, steer: 0, drift: false, item: false, itemBack: false };

function seeded(seed = 1): () => number {
  let s = seed >>> 0;
  return () => {
    s = (Math.imul(s, 1664525) + 1013904223) >>> 0;
    return s / 4294967296;
  };
}

function racingRace(seed = 1): Race {
  const race = createRace(track, { difficulty: 'normal', playerColor: 0 }, seeded(seed));
  race.phase = 'racing';
  race.countdown = 0;
  race.goBanner = 0;
  for (const k of race.karts) {
    k.started = true;
    k.lap = 1;
  }
  return race;
}

describe('pièces, boîtes et power-ups', () => {
  it('ramasse une boîte (max 2 slots) puis une pièce', () => {
    const race = racingRace(10);
    const p = race.player;
    for (const k of race.karts) {
      if (!k.isPlayer) {
        k.ai = undefined;
        k.speed = 0;
      }
    }
    const box = race.boxes[0]!;
    p.x = box.x;
    p.z = box.z;
    p.speed = 0;
    updateRace(race, idle, 1 / 60);
    expect(box.active).toBe(false);
    expect(p.items).toHaveLength(1);
    expect(race.events.some((e) => e.type === 'itembox' && e.kartId === p.id)).toBe(true);

    // La boîte réapparaît après 4 s si le joueur n'est plus dessus
    p.x = box.x + 40;
    p.z = box.z + 40;
    for (let i = 0; i < 260; i++) updateRace(race, idle, 1 / 60);
    expect(box.active).toBe(true);

    const coin = race.coins.find((c) => c.active)!;
    p.x = coin.x;
    p.z = coin.z;
    p.speed = 0;
    updateRace(race, idle, 1 / 60);
    expect(coin.active).toBe(false);
    expect(p.coins).toBe(1);
    expect(race.events.some((e) => e.type === 'coin' && e.kartId === p.id)).toBe(true);

    // Deux slots maximum
    p.items = ['turbo', 'oil'];
    const box2 = race.boxes[1]!;
    p.x = box2.x;
    p.z = box2.z;
    updateRace(race, idle, 1 / 60);
    expect(p.items).toHaveLength(2);
    expect(box2.active).toBe(true);
  });

  it('applique Turbo, Boule de plage et Huile (avant/arrière)', () => {
    const race = racingRace(11);
    const p = race.player;
    const fx = Math.sin(p.heading);
    const fz = Math.cos(p.heading);

    p.items = ['turbo'];
    useItem(p, false, race);
    expect(p.boostTime).toBeGreaterThanOrEqual(1.5);
    expect(p.turboImmune).toBeGreaterThan(0);
    expect(p.items).toHaveLength(0);

    // cooldown : l'item suivant n'est pas consommé tout de suite
    p.items = ['oil'];
    useItem(p, false, race);
    expect(p.items).toHaveLength(1);
    expect(race.oils).toHaveLength(0);

    p.itemCooldown = 0;
    useItem(p, false, race);
    expect(race.oils).toHaveLength(1);
    const oil = race.oils[0]!;
    // posée derrière
    expect((oil.x - p.x) * fx + (oil.z - p.z) * fz).toBeLessThan(-1.5);

    p.itemCooldown = 0;
    p.items = ['oil'];
    useItem(p, true, race);
    const oilBack = race.oils[1]!;
    expect((oilBack.x - p.x) * fx + (oilBack.z - p.z) * fz).toBeGreaterThan(1.5);

    p.itemCooldown = 0;
    p.items = ['ball'];
    useItem(p, false, race);
    expect(race.projectiles).toHaveLength(1);
    const ball = race.projectiles[0]!;
    expect((ball.x - p.x) * fx + (ball.z - p.z) * fz).toBeGreaterThan(1.5);
  });

  it('la Boule de plage touche un adversaire et l’immobilise', () => {
    const race = racingRace(12);
    const p = race.player;
    const target = race.karts[0]!;
    const s0 = track.length * 0.5;
    const w = track.worldAt(s0, 0);
    p.x = w.x;
    p.z = w.z;
    p.heading = w.heading;
    p.speed = 0;
    p.lateral = 0;
    p.onRoad = true;
    p.s = track.project(w.x, w.z).s;
    target.ai = undefined;
    const tw = track.worldAt(s0 + 9, 0);
    target.x = tw.x;
    target.z = tw.z;
    target.heading = tw.heading;
    target.speed = 0;
    target.spinTime = 0;
    target.ai = undefined;
    p.items = ['ball'];
    useItem(p, false, race);
    let hit = false;
    for (let i = 0; i < 90; i++) {
      updateRace(race, idle, 1 / 60);
      if (race.events.some((e) => e.type === 'itemHit')) {
        hit = true;
        break;
      }
    }
    expect(hit).toBe(true);
    expect(target.spinTime).toBeGreaterThan(0);
    expect(race.projectiles).toHaveLength(0);
  });

  it('l’Huile piège un kart, mais le Turbo immunise', () => {
    const race = racingRace(13);
    const victim = race.karts[1]!;
    victim.ai = undefined;
    victim.speed = 0;
    victim.spinTime = 0;
    victim.turboImmune = 0;
    race.oils.push({ id: 99, x: victim.x, z: victim.z, life: 10, ownerId: 0, age: 1 });
    updateRace(race, idle, 1 / 60);
    expect(victim.spinTime).toBeGreaterThan(0);
    expect(race.events.some((e) => e.type === 'oilHit' && e.kartId === victim.id)).toBe(true);

    const immune = race.karts[2]!;
    immune.ai = undefined;
    immune.speed = 0;
    immune.spinTime = 0;
    immune.turboImmune = 5;
    race.oils.push({ id: 100, x: immune.x, z: immune.z, life: 10, ownerId: 0, age: 1 });
    updateRace(race, idle, 1 / 60);
    expect(immune.spinTime).toBe(0);
    expect(race.oils.some((o) => o.id === 100)).toBe(true);
  });
});
