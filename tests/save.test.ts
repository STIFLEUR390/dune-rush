import { describe, expect, it } from 'vitest';
import { SAVE_KEY, defaultSave, loadSave, parseSave, recordRace, writeSave, type StorageLike } from '../src/core/save';

function memStorage(): StorageLike {
  const map = new Map<string, string>();
  return {
    getItem: (k) => map.get(k) ?? null,
    setItem: (k, v) => {
      map.set(k, v);
    },
  };
}

describe('sauvegarde locale', () => {
  it('retourne les valeurs par défaut sans sauvegarde', () => {
    const s = loadSave(memStorage());
    expect(s.version).toBe(1);
    expect(s.coins).toBe(0);
    expect(s.unlocks.coral).toBe(false);
    expect(s.settings.difficulty).toBe('normal');
    expect(s.settings.autoAccel).toBe(false);
    expect(s.bestTimes).toEqual({});
  });

  it('tolère un JSON corrompu ou partiel', () => {
    expect(parseSave(null)).toEqual(defaultSave());
    expect(parseSave('{oops')).toEqual(defaultSave());
    const s = parseSave(
      JSON.stringify({
        coins: 12.9,
        settings: { musicVolume: 5, sfxVolume: -2, muted: 1, autoAccel: true, reduceMotion: true, difficulty: 'impossible' },
        bestTimes: { ok: { total: 100, bestLap: 30 }, bad: { total: 'x', bestLap: 3 } },
      }),
    );
    expect(s.coins).toBe(12);
    expect(s.settings.musicVolume).toBe(1);
    expect(s.settings.sfxVolume).toBe(0);
    expect(s.settings.muted).toBe(true);
    expect(s.settings.autoAccel).toBe(true);
    expect(s.settings.reduceMotion).toBe(true);
    expect(s.settings.difficulty).toBe('normal');
    expect(s.bestTimes.ok).toEqual({ total: 100, bestLap: 30 });
    expect(s.bestTimes.bad).toBeUndefined();
  });

  it('débloque le corail à 30 pièces et enregistre les records', () => {
    const save = defaultSave();
    const first = recordRace(save, 'plage-des-surfers', 120, 38, 10);
    expect(first).toEqual({ newRecord: true, unlockedCoral: false });
    expect(save.bestTimes['plage-des-surfers']).toEqual({ total: 120, bestLap: 38 });
    expect(save.coins).toBe(10);

    const slower = recordRace(save, 'plage-des-surfers', 130, 36, 20);
    expect(slower.newRecord).toBe(false);
    expect(slower.unlockedCoral).toBe(true);
    expect(save.unlocks.coral).toBe(true);
    expect(save.bestTimes['plage-des-surfers']).toEqual({ total: 120, bestLap: 36 });
    expect(save.coins).toBe(30);

    const faster = recordRace(save, 'plage-des-surfers', 110, 35, 0);
    expect(faster.newRecord).toBe(true);
    expect(faster.unlockedCoral).toBe(false);
    expect(save.bestTimes['plage-des-surfers']).toEqual({ total: 110, bestLap: 35 });
  });

  it('fait un aller-retour via le stockage', () => {
    const storage = memStorage();
    const save = defaultSave();
    save.settings.autoAccel = true;
    recordRace(save, 'plage-des-surfers', 99.5, 31.2, 7);
    writeSave(storage, save);
    expect(storage.getItem(SAVE_KEY)).toContain('plage-des-surfers');
    const loaded = loadSave(storage);
    expect(loaded.coins).toBe(7);
    expect(loaded.settings.autoAccel).toBe(true);
    expect(loaded.bestTimes['plage-des-surfers']!.total).toBe(99.5);
  });
});
