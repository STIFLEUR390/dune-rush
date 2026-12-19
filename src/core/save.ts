import type { Difficulty, SaveData, Settings } from './types';
import { CORAL_UNLOCK_COINS } from './tuning';

export const SAVE_KEY = 'dunerush.save.v1';

export interface StorageLike {
  getItem(key: string): string | null;
  setItem(key: string, value: string): void;
}

const DIFFICULTIES: Difficulty[] = ['easy', 'normal', 'hard'];

export function defaultSettings(): Settings {
  return {
    musicVolume: 0.6,
    sfxVolume: 0.8,
    muted: false,
    autoAccel: false,
    reduceMotion: false,
    difficulty: 'normal',
  };
}

export function defaultSave(): SaveData {
  return {
    version: 1,
    coins: 0,
    bestTimes: {},
    unlocks: { coral: false },
    settings: defaultSettings(),
  };
}

const clamp01 = (v: number): number => Math.min(1, Math.max(0, v));

function num(v: unknown, fallback: number): number {
  return typeof v === 'number' && Number.isFinite(v) ? v : fallback;
}

/** Valide et normalise un JSON de sauvegarde (retourne les défauts si corrompu). */
export function parseSave(raw: string | null): SaveData {
  const out = defaultSave();
  if (!raw) return out;
  let data: unknown;
  try {
    data = JSON.parse(raw);
  } catch {
    return out;
  }
  if (typeof data !== 'object' || data === null) return out;
  const d = data as Record<string, unknown>;
  out.coins = Math.max(0, Math.floor(num(d.coins, 0)));
  const unlocks = d.unlocks as Record<string, unknown> | undefined;
  out.unlocks.coral = Boolean(unlocks?.coral) || out.coins >= CORAL_UNLOCK_COINS;
  const bestTimes = d.bestTimes;
  if (typeof bestTimes === 'object' && bestTimes !== null) {
    for (const [trackId, value] of Object.entries(bestTimes as Record<string, unknown>)) {
      if (typeof value !== 'object' || value === null) continue;
      const v = value as Record<string, unknown>;
      const total = num(v.total, NaN);
      const bestLap = num(v.bestLap, NaN);
      if (Number.isFinite(total) && total > 0 && Number.isFinite(bestLap) && bestLap > 0) {
        out.bestTimes[trackId] = { total, bestLap };
      }
    }
  }
  const s = d.settings as Record<string, unknown> | undefined;
  if (s && typeof s === 'object') {
    out.settings.musicVolume = clamp01(num(s.musicVolume, out.settings.musicVolume));
    out.settings.sfxVolume = clamp01(num(s.sfxVolume, out.settings.sfxVolume));
    out.settings.muted = Boolean(s.muted);
    out.settings.autoAccel = Boolean(s.autoAccel);
    out.settings.reduceMotion = Boolean(s.reduceMotion);
    if (DIFFICULTIES.includes(s.difficulty as Difficulty)) {
      out.settings.difficulty = s.difficulty as Difficulty;
    }
  }
  if (out.coins >= CORAL_UNLOCK_COINS) out.unlocks.coral = true;
  return out;
}

export function loadSave(storage: StorageLike): SaveData {
  try {
    return parseSave(storage.getItem(SAVE_KEY));
  } catch {
    return defaultSave();
  }
}

export function writeSave(storage: StorageLike, save: SaveData): void {
  try {
    storage.setItem(SAVE_KEY, JSON.stringify(save));
  } catch {
    // stockage indisponible (navigation privée) : la partie reste jouable en mémoire
  }
}

export interface RaceRecordResult {
  newRecord: boolean;
  unlockedCoral: boolean;
}

/** Enregistre une course : pièces, déverrouillage corail, records de temps. */
export function recordRace(
  save: SaveData,
  trackId: string,
  total: number,
  bestLap: number,
  coins: number,
): RaceRecordResult {
  const wasCoral = save.unlocks.coral;
  save.coins += Math.max(0, Math.floor(coins));
  const prev = save.bestTimes[trackId];
  const newRecord = !prev || total < prev.total;
  if (newRecord || !prev) {
    save.bestTimes[trackId] = {
      total: newRecord ? total : prev.total,
      bestLap: Math.min(bestLap, prev?.bestLap ?? bestLap),
    };
  } else if (bestLap < prev.bestLap) {
    prev.bestLap = bestLap;
  }
  if (save.coins >= CORAL_UNLOCK_COINS) save.unlocks.coral = true;
  return { newRecord, unlockedCoral: !wasCoral && save.unlocks.coral };
}
