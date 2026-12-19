import './styles.css';
import { GameAudio } from './core/audio';
import { InputManager } from './core/input';
import { SAVE_KEY, defaultSave, loadSave, recordRace, writeSave } from './core/save';
import { TUNING } from './core/tuning';
import type { Difficulty, InputState, Phase, RaceEvent, SaveData, Settings } from './core/types';
import { createRace, drainEvents, finishRaceNow, updateRace, type Race } from './game/race';
import { Track } from './game/track';
import { createGameScene, type GameScene } from './render/scene';
import { createUI, type UIActions, type GameUI } from './ui';

declare global {
  interface Window {
    __duneRush?: {
      getState: () => Record<string, unknown>;
      debugFinish: () => void;
      debugGiveItem: (kind: 'turbo' | 'ball' | 'oil') => void;
      scene: GameScene;
      track: Track;
      save: SaveData;
    };
  }
}

const uiRoot = document.getElementById('ui') as HTMLElement;
const stageRoot = document.getElementById('stage') as HTMLElement;

const coarsePointer = typeof window.matchMedia === 'function' && window.matchMedia('(pointer: coarse)').matches;
const hadSave = (() => {
  try {
    return window.localStorage.getItem(SAVE_KEY) !== null;
  } catch {
    return false;
  }
})();

let save: SaveData = loadSave(window.localStorage);
if (coarsePointer && !hadSave) {
  // GDD §12 : auto-accélération par défaut sur tactile
  save.settings.autoAccel = true;
  writeSave(window.localStorage, save);
}

const track = new Track();
const input = new InputManager();
input.autoAccel = save.settings.autoAccel;
const audio = new GameAudio();
audio.applySettings(save.settings);

let phase: Phase = 'title';
let race: Race | null = null;
let scene!: GameScene;
let selectedColor = 0;
let audioUnlocked = false;
let qualityToastShown = false;

function updateMusicScene(): void {
  if (!audioUnlocked) return;
  if (phase === 'title' || phase === 'select' || phase === 'results') audio.setMusicScene('title');
  else audio.setMusicScene('race');
}

function ensureAudio(): void {
  if (audioUnlocked) return;
  void audio.unlock().then(() => {
    audioUnlocked = true;
    audio.applySettings(save.settings);
    updateMusicScene();
  });
}

function setPhase(next: Phase): void {
  phase = next;
  input.enabled = next === 'countdown' || next === 'racing';
  ui.setPhase(next);
  if (next === 'title' || next === 'select') scene.setRace(null);
  audio.setPaused(next === 'paused');
  updateMusicScene();
  if (next !== 'racing' && next !== 'countdown') audio.updateEngine(0, false);
}

function startRace(): void {
  race = createRace(track, { difficulty: save.settings.difficulty, playerColor: save.unlocks.coral ? selectedColor : 0 }, Math.random);
  scene.setRace(race);
  ui.setSelectedColor(selectedColor);
  ui.setSave(save);
  setPhase('countdown');
  audio.sfx('click');
}

function onRaceFinished(): void {
  if (!race) return;
  const p = race.player;
  const total = p.finishTime ?? race.time;
  const bestLap = p.bestLap ?? total;
  const rec = recordRace(save, track.id, total, bestLap, p.coins);
  writeSave(window.localStorage, save);
  ui.setSave(save);
  ui.showResults(race.results ?? [], { newRecord: rec.newRecord, unlockedCoral: rec.unlockedCoral });
  ui.setPhase('results');
  phase = 'results';
  input.enabled = false;
  audio.setPaused(false);
  audio.sfx('finish');
  audio.updateEngine(0, false);
  updateMusicScene();
}

function handleEvents(events: RaceEvent[]): void {
  if (!race) return;
  const playerId = race.player.id;
  for (const ev of events) {
    const forPlayer = ev.kartId === undefined || ev.kartId === playerId;
    switch (ev.type) {
      case 'count':
        audio.sfx('count');
        break;
      case 'go':
        audio.sfx('go');
        break;
      case 'turboStart':
        if (forPlayer) {
          audio.sfx('turboStart');
          if (ev.kartId === playerId) ui.showBanner('TURBO START !', 'go', 1000);
        }
        break;
      case 'stall':
        if (ev.kartId === playerId) {
          audio.sfx('stall');
          ui.showBanner('CALAGE…', 'warn', 900);
        }
        break;
      case 'drift1':
      case 'drift2':
        if (ev.kartId === playerId) audio.sfx(ev.type);
        break;
      case 'miniturbo':
        if (ev.kartId === playerId) audio.sfx('miniturbo');
        break;
      case 'boost':
        if (ev.kartId === playerId) audio.sfx('turbo');
        break;
      case 'jump':
        if (ev.kartId === playerId) audio.sfx('jump');
        break;
      case 'land':
        if (ev.kartId === playerId) audio.sfx('land');
        break;
      case 'wall':
        if (ev.kartId === playerId) audio.sfx('wall');
        break;
      case 'coin':
        if (ev.kartId === playerId) audio.sfx('coin');
        break;
      case 'itembox':
        if (ev.kartId === playerId) {
          audio.sfx('box');
          ui.showBanner('ITEM OBTENU : ' + String(ev.value).toUpperCase(), 'info', 900);
        }
        break;
      case 'itemUse':
        if (ev.kartId === playerId && ev.value !== 'turbo') audio.sfx('item');
        break;
      case 'itemHit':
        if (ev.kartId === playerId) {
          audio.sfx('hit');
          ui.showBanner('TOUCHÉ !', 'warn', 800);
        } else if (Number(ev.value) === playerId) {
          audio.sfx('hit');
        }
        break;
      case 'oilHit':
        if (ev.kartId === playerId) {
          audio.sfx('oil');
          ui.showBanner('DÉRAPAGE !', 'warn', 800);
        } else if (Number(ev.value) === playerId) {
          audio.sfx('oil');
        }
        break;
      case 'lap': {
        if (ev.kartId !== playerId) break;
        audio.sfx('lap');
        const p = race.player;
        if (p.lap >= race.totalLaps) ui.showBanner('DERNIER TOUR !', 'go', 1200);
        else ui.showBanner(`TOUR ${p.lap}/${race.totalLaps}`, 'info', 1100);
        break;
      }
      case 'finish':
        // géré par onRaceFinished()
        break;
      case 'reset':
        if (ev.kartId === playerId) ui.showBanner('REPLACÉ SUR LA PISTE', 'warn', 900);
        break;
      default:
        break;
    }
  }
}

const actions: UIActions = {
  onPlay() {
    ensureAudio();
    audio.sfx('click');
    if (selectedColor === 1 && !save.unlocks.coral) selectedColor = 0;
    ui.setSelectedColor(selectedColor);
    ui.setSelectedDifficulty(save.settings.difficulty);
    ui.setSave(save);
    setPhase('select');
  },
  onBackToTitle() {
    ensureAudio();
    audio.sfx('click');
    race = null;
    setPhase('title');
  },
  onLaunch() {
    ensureAudio();
    startRace();
  },
  onSelectColor(index: number) {
    if (index === 1 && !save.unlocks.coral) return;
    selectedColor = index;
    ui.setSelectedColor(index);
    audio.sfx('click');
  },
  onSelectDifficulty(d: Difficulty) {
    save.settings.difficulty = d;
    writeSave(window.localStorage, save);
    ui.setSave(save);
    ui.setSelectedDifficulty(d);
    audio.sfx('click');
  },
  onResume() {
    ensureAudio();
    audio.sfx('click');
    setPhase('racing');
  },
  onRestart() {
    ensureAudio();
    startRace();
  },
  onQuitToTitle() {
    ensureAudio();
    audio.sfx('click');
    race = null;
    setPhase('title');
  },
  onOpenOptions() {
    ensureAudio();
    audio.sfx('click');
    ui.openOptions();
  },
  onCloseOptions() {
    audio.sfx('click');
    ui.closeModals();
  },
  onOpenCredits() {
    audio.sfx('click');
    ui.openCredits();
  },
  onCloseCredits() {
    audio.sfx('click');
    ui.closeModals();
  },
  onSettingsChange(settings: Settings) {
    save.settings = settings;
    input.autoAccel = settings.autoAccel;
    audio.applySettings(settings);
    writeSave(window.localStorage, save);
  },
  onResetSave() {
    save = defaultSave();
    writeSave(window.localStorage, save);
    selectedColor = 0;
    input.autoAccel = save.settings.autoAccel;
    audio.applySettings(save.settings);
    ui.setSave(save);
    ui.setSelectedColor(0);
    ui.showToast('Sauvegarde réinitialisée');
  },
  onTouchSteer(v: number) {
    input.setTouchSteer(v);
  },
  onTouchButton(btn: 'gas' | 'brake' | 'drift', down: boolean) {
    ensureAudio();
    if (btn === 'gas') input.setTouchGas(down);
    else if (btn === 'brake') input.setTouchBrake(down);
    else input.setTouchDrift(down);
  },
  onTouchItem(backwards: boolean) {
    ensureAudio();
    input.pressItem(backwards);
  },
};

const ui: GameUI = createUI(uiRoot, actions, save);
ui.setTrack(track);

function updateTouchMode(): void {
  const enabled = (typeof window.matchMedia === 'function' && window.matchMedia('(pointer: coarse)').matches) || window.innerWidth <= 820;
  ui.setTouchMode(enabled);
}

input.onPause = () => {
  if (ui.closeModals()) return;
  if (phase === 'racing' || phase === 'countdown') {
    ensureAudio();
    setPhase('paused');
    audio.sfx('click');
  } else if (phase === 'paused') {
    ensureAudio();
    setPhase('racing');
    audio.sfx('click');
  }
};

let perfAccum = 0;
let perfFrames = 0;

async function boot(): Promise<void> {
  try {
    scene = await createGameScene(stageRoot);
  } catch (err) {
    console.error('[Dune Rush] initialisation du rendu impossible', err);
    uiRoot.innerHTML = `<div class="overlay"><div class="card title-card"><h1 class="logo">DUNE <span>RUSH</span></h1><p class="tagline">Impossible d'initialiser le rendu 3D (WebGL2/WebGPU requis).</p><p class="small-note">${String(err)}</p></div></div>`;
    return;
  }

  updateTouchMode();
  window.addEventListener('resize', updateTouchMode);
  setPhase('title');

  // Boucle de jeu
  scene.app.ticker.add((ticker) => {
    const rawDt = ticker.deltaMS / 1000;
    const dt = Math.min(0.1, rawDt);

    if ((phase === 'countdown' || phase === 'racing') && race) {
      const state: InputState = input.getState();
      updateRace(race, state, dt);
      const events = drainEvents(race);
      handleEvents(events);
      scene.applyEvents(events, race, save.settings.reduceMotion);
      if (race.phase === 'racing' && phase === 'countdown') {
        phase = 'racing';
        ui.setPhase('racing');
      }
      if (race.phase === 'finished' && phase === 'racing') onRaceFinished();
    }

    const hudPhase: Phase = phase;
    ui.updateHud(phase === 'title' || phase === 'select' ? null : race, hudPhase);
    scene.update(phase === 'paused' ? 0 : dt, phase === 'title' || phase === 'select' ? null : race, save.settings, phase);

    if (race && (phase === 'racing' || phase === 'countdown')) {
      const ratio = Math.min(1, Math.abs(race.player.speed) / TUNING.maxSpeedBoost);
      audio.updateEngine(ratio, true);
    } else {
      audio.updateEngine(0, false);
    }

    // Qualité adaptative : si la moyenne dépasse ~24 ms (≈ <42 fps) sur 2,5 s, on réduit.
    perfAccum += ticker.deltaMS;
    perfFrames += 1;
    if (perfFrames >= 60 && perfAccum > 2500) {
      const avg = perfAccum / perfFrames;
      if (avg > 24 && !scene.lowQuality && (phase === 'racing' || phase === 'countdown')) {
        scene.setQuality(true);
        if (!qualityToastShown) {
          qualityToastShown = true;
          ui.showToast('Qualité réduite pour garder la fluidité');
        }
      }
      perfAccum = 0;
      perfFrames = 0;
    }
  });

  // API de diagnostic / QA (lecture + accélération de test des résultats)
  window.__duneRush = {
    getState: () => ({
      phase,
      renderer: scene.rendererName,
      fps: Math.round(scene.fps),
      lowQuality: scene.lowQuality,
      save: { coins: save.coins, coral: save.unlocks.coral, settings: save.settings },
      race: race
        ? {
            time: race.time,
            countdown: race.countdown,
            goBanner: race.goBanner,
            karts: race.karts.map((k) => ({
              id: k.id,
              name: k.name,
              isPlayer: k.isPlayer,
              x: Number(k.x.toFixed(2)),
              z: Number(k.z.toFixed(2)),
              y: Number(k.y.toFixed(2)),
              speed: Number(k.speed.toFixed(2)),
              lap: k.lap,
              lapsDone: k.lapsDone,
              position: k.position,
              items: [...k.items],
              coins: k.coins,
              drifting: k.drifting,
              boostTime: Number(k.boostTime.toFixed(2)),
              spinTime: Number(k.spinTime.toFixed(2)),
              finished: k.finished,
              raceDist: Number(k.raceDist.toFixed(1)),
            })),
            projectiles: race.projectiles.length,
            oils: race.oils.length,
            results: race.results,
          }
        : null,
    }),
    debugFinish: () => {
      if (race && phase === 'racing') {
        const p = race.player;
        p.finished = true;
        p.finishTime = Math.max(race.time, 5);
        p.lapsDone = race.totalLaps;
        p.lap = race.totalLaps;
        if (p.bestLap === null) p.bestLap = p.finishTime;
        finishRaceNow(race);
      }
    },
    debugGiveItem: (kind: 'turbo' | 'ball' | 'oil') => {
      if (race && !race.player.finished && race.player.items.length < 2) {
        race.player.items.push(kind);
      }
    },
    scene,
    track,
    save,
  };
}

void boot();
