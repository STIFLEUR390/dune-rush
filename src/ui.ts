import type { Difficulty, Phase, SaveData, Settings } from './core/types';
import { KART_COLORS, type Race, type RaceResult } from './game/race';
import type { Track } from './game/track';

export interface UIActions {
  onPlay(): void;
  onBackToTitle(): void;
  onLaunch(): void;
  onSelectColor(index: number): void;
  onSelectDifficulty(d: Difficulty): void;
  onResume(): void;
  onRestart(): void;
  onQuitToTitle(): void;
  onOpenOptions(): void;
  onCloseOptions(): void;
  onOpenCredits(): void;
  onCloseCredits(): void;
  onSettingsChange(settings: Settings): void;
  onResetSave(): void;
  onTouchSteer(v: number): void;
  onTouchButton(btn: 'gas' | 'brake' | 'drift', down: boolean): void;
  onTouchItem(backwards: boolean): void;
}

export interface ResultsMeta {
  newRecord: boolean;
  unlockedCoral: boolean;
}

export function formatTime(seconds: number | null | undefined): string {
  if (seconds === null || seconds === undefined || !Number.isFinite(seconds) || seconds < 0) return '—';
  const total = seconds;
  const m = Math.floor(total / 60);
  const s = total - m * 60;
  return `${m}:${s.toFixed(2).padStart(5, '0')}`;
}

const ITEM_LABELS: Record<string, string> = {
  turbo: 'TURBO',
  ball: 'BALLE',
  oil: 'HUILE',
};

const DIFF_LABELS: Record<Difficulty, string> = {
  easy: 'Facile',
  normal: 'Normal',
  hard: 'Difficile',
};

const DIFF_HINTS: Record<Difficulty, string> = {
  easy: 'Adversaires détendus, idéal pour découvrir la piste.',
  normal: 'Course équilibrée : drifts et items font la différence.',
  hard: 'IA rapide sans rattrapage : le raccourci et les boosts comptent.',
};

export interface GameUI {
  setTrack(track: Track): void;
  setSave(save: SaveData): void;
  setPhase(phase: Phase): void;
  setSelectedColor(index: number): void;
  setSelectedDifficulty(d: Difficulty): void;
  updateHud(race: Race | null, phase: Phase): void;
  showBanner(text: string, kind?: string, ms?: number): void;
  showResults(results: RaceResult[], meta: ResultsMeta): void;
  openOptions(): void;
  openCredits(): void;
  closeModals(): boolean;
  setTouchMode(enabled: boolean): void;
  showToast(text: string): void;
}

export function createUI(root: HTMLElement, actions: UIActions, initialSave: SaveData): GameUI {
  root.innerHTML = `
  <div id="overlay-root">
    <section id="screen-title" class="overlay">
      <div class="card title-card">
        <p class="eyebrow">COURSE KART ARCADE</p>
        <h1 class="logo">DUNE <span>RUSH</span></h1>
        <p class="tagline">Dérapez, boostez, semez la pagaille sur la Plage des Surfers.</p>
        <div class="menu-stack">
          <button id="btn-play" class="btn btn-primary btn-xl" type="button">Jouer</button>
          <div class="row">
            <button id="btn-options-title" class="btn" type="button">Options</button>
            <button id="btn-credits" class="btn" type="button">Crédits</button>
          </div>
        </div>
        <p id="title-record" class="small-note">Record : —</p>
      </div>
    </section>

    <section id="screen-select" class="overlay hidden">
      <div class="card select-card">
        <p class="eyebrow">PLAGE DES SURFERS</p>
        <h2 class="screen-title">Préparer la course</h2>
        <div class="select-grid">
          <div class="panel">
            <h3>Buggy « Riptide »</h3>
            <div class="swatches" id="color-group">
              <button type="button" class="swatch swatch-teal selected" data-color="0"><span class="dot"></span>Lagon</button>
              <button type="button" class="swatch swatch-coral" data-color="1" id="swatch-coral"><span class="dot"></span>Corail</button>
            </div>
            <p id="coral-hint" class="small-note">Corail se débloque à 30 pièces.</p>
          </div>
          <div class="panel">
            <h3>Difficulté</h3>
            <div class="segmented" id="difficulty-group">
              <button type="button" data-diff="easy">Facile</button>
              <button type="button" data-diff="normal" class="selected">Normal</button>
              <button type="button" data-diff="hard">Difficile</button>
            </div>
            <p id="diff-hint" class="small-note">Course équilibrée : drifts et items font la différence.</p>
          </div>
          <div class="panel">
            <h3>Circuit</h3>
            <p class="track-name">Plage des Surfers <span>3 tours · 5 karts</span></p>
            <p id="select-best" class="small-note">Meilleur temps : —</p>
            <p id="select-coins" class="small-note">Pièces : 0</p>
          </div>
        </div>
        <div class="row row-between">
          <button id="btn-back-title" class="btn btn-ghost" type="button">Retour</button>
          <button id="btn-launch" class="btn btn-primary btn-xl" type="button">Lancer la course</button>
        </div>
      </div>
    </section>

    <div id="hud" class="hud hidden" aria-live="off">
      <div class="hud-top">
        <div class="hud-pill hud-pos" id="hud-position">5/5</div>
        <div class="hud-pill" id="hud-lap">Tour 1/3</div>
        <div class="hud-times"><span id="hud-time">0:00.00</span><span id="hud-lap-time">0:00.00</span></div>
        <div class="hud-right">
          <div class="hud-items">
            <div class="item-slot" id="item-slot-0"><span class="item-key">E</span></div>
            <div class="item-slot" id="item-slot-1"></div>
          </div>
          <div class="hud-pill hud-coins">◈ <span id="hud-coins">0</span></div>
        </div>
      </div>
      <div class="hud-bottom">
        <div class="hud-gauge">
          <span class="gauge-label" id="drift-label">DRIFT</span>
          <div class="gauge-track"><div id="drift-bar-fill"></div></div>
        </div>
        <div id="hud-offroad" class="hud-offroad hidden">HORS-PISTE</div>
        <canvas id="minimap" width="150" height="150" aria-label="Mini-carte du circuit"></canvas>
      </div>
    </div>

    <section id="screen-pause" class="overlay overlay-dim hidden">
      <div class="card pause-card">
        <p class="eyebrow">COURSE EN PAUSE</p>
        <h2 class="screen-title">Pause</h2>
        <div class="menu-stack">
          <button id="btn-resume" class="btn btn-primary" type="button">Reprendre</button>
          <button id="btn-restart" class="btn" type="button">Recommencer</button>
          <button id="btn-options-pause" class="btn" type="button">Options</button>
          <button id="btn-quit" class="btn btn-ghost" type="button">Quitter vers le titre</button>
        </div>
      </div>
    </section>

    <section id="screen-results" class="overlay overlay-dim hidden">
      <div class="card results-card">
        <p class="eyebrow">RÉSULTATS</p>
        <h2 class="screen-title" id="results-title">Course terminée</h2>
        <p id="results-sub" class="tagline"></p>
        <div id="results-badges" class="badges"></div>
        <table class="results-table">
          <thead><tr><th>#</th><th>Pilote</th><th>Temps</th><th>Meilleur tour</th><th>Pièces</th></tr></thead>
          <tbody id="results-body"></tbody>
        </table>
        <p id="results-record" class="small-note"></p>
        <div class="row row-between">
          <button id="btn-results-menu" class="btn btn-ghost" type="button">Menu</button>
          <button id="btn-results-retry" class="btn btn-primary btn-xl" type="button">Rejouer</button>
        </div>
      </div>
    </section>

    <section id="screen-options" class="overlay overlay-dim modal hidden">
      <div class="card options-card">
        <p class="eyebrow">RÉGLAGES</p>
        <h2 class="screen-title">Options</h2>
        <div class="options-grid">
          <label class="opt-line" for="opt-music"><span>Musique</span><input id="opt-music" type="range" min="0" max="1" step="0.05" /><output id="opt-music-val">60 %</output></label>
          <label class="opt-line" for="opt-sfx"><span>Effets &amp; moteur</span><input id="opt-sfx" type="range" min="0" max="1" step="0.05" /><output id="opt-sfx-val">80 %</output></label>
          <label class="check-line" for="opt-muted"><input id="opt-muted" type="checkbox" /><span>Couper tout le son</span></label>
          <label class="check-line" for="opt-auto"><input id="opt-auto" type="checkbox" /><span>Auto-accélération</span></label>
          <label class="check-line" for="opt-reduce"><input id="opt-reduce" type="checkbox" /><span>Réduire les secousses et particules</span></label>
        </div>
        <div class="row row-between">
          <button id="btn-reset-save" class="btn btn-danger" type="button">Réinitialiser la sauvegarde</button>
          <button id="btn-options-close" class="btn btn-primary" type="button">Fermer</button>
        </div>
      </div>
    </section>

    <section id="screen-credits" class="overlay overlay-dim modal hidden">
      <div class="card options-card">
        <p class="eyebrow">GÉNÉRIQUE</p>
        <h2 class="screen-title">Crédits</h2>
        <p class="credits-text">Dune Rush — prototype de course kart arcade.</p>
        <p class="credits-text">Moteur : PixiJS 8 + @pixi/3d 0.2. Modèles 3D : Sculta (procédural). Audio : synthèse WebAudio. Images de référence : flux-schnell. Polices système.</p>
        <p class="credits-text">IP originale : aucun contenu de Beach Buggy Racing n'est utilisé.</p>
        <div class="row row-end"><button id="btn-credits-close" class="btn btn-primary" type="button">Fermer</button></div>
      </div>
    </section>
  </div>
  <div id="banner-live" class="banner banner-live hidden" aria-live="off"></div>
  <div id="banner-msg" class="banner banner-msg hidden" aria-live="polite"></div>
  <div id="touch-controls" class="touch-controls hidden">
    <div id="touch-steer" class="touch-steer" aria-label="Volant tactile"><div class="touch-steer-thumb" id="touch-steer-thumb"></div><span>VOLANT</span></div>
    <div class="touch-right">
      <div class="touch-items">
        <button id="touch-item-back" class="touch-btn touch-btn-sm" type="button">ITEM ←</button>
        <button id="touch-item" class="touch-btn touch-btn-sm" type="button">ITEM →</button>
      </div>
      <button id="touch-drift" class="touch-btn" type="button">DRIFT</button>
      <div class="touch-pedals">
        <button id="touch-brake" class="touch-btn" type="button">FREIN</button>
        <button id="touch-gas" class="touch-btn touch-btn-primary" type="button">GAZ</button>
      </div>
    </div>
  </div>
  <div id="toast" class="toast hidden" role="status"></div>
  `;

  const $ = <T extends HTMLElement>(sel: string): T => root.querySelector(sel) as T;
  const screenTitle = $('#screen-title');
  const screenSelect = $('#screen-select');
  const screenPause = $('#screen-pause');
  const screenResults = $('#screen-results');
  const screenOptions = $('#screen-options');
  const screenCredits = $('#screen-credits');
  const hud = $('#hud');
  const touchControls = $('#touch-controls');
  const bannerLive = $('#banner-live');
  const bannerMsg = $('#banner-msg');
  const toast = $('#toast');

  let save = initialSave;
  let phase: Phase = 'title';
  let touchMode = false;
  let selectedColor = 0;
  let bannerTimer: number | null = null;
  let toastTimer: number | null = null;
  let track: Track | null = null;
  let mapBounds = { minX: 0, maxX: 1, minZ: 0, maxZ: 1 };

  const bindClick = (sel: string, fn: () => void): void => {
    $(sel).addEventListener('click', () => fn());
  };

  bindClick('#btn-play', () => actions.onPlay());
  bindClick('#btn-options-title', () => actions.onOpenOptions());
  bindClick('#btn-credits', () => actions.onOpenCredits());
  bindClick('#btn-back-title', () => actions.onBackToTitle());
  bindClick('#btn-launch', () => actions.onLaunch());
  bindClick('#btn-resume', () => actions.onResume());
  bindClick('#btn-restart', () => actions.onRestart());
  bindClick('#btn-options-pause', () => actions.onOpenOptions());
  bindClick('#btn-quit', () => actions.onQuitToTitle());
  bindClick('#btn-results-menu', () => actions.onQuitToTitle());
  bindClick('#btn-results-retry', () => actions.onRestart());
  bindClick('#btn-options-close', () => actions.onCloseOptions());
  bindClick('#btn-credits-close', () => actions.onCloseCredits());
  bindClick('#btn-reset-save', () => actions.onResetSave());

  // Couleur
  root.querySelectorAll<HTMLButtonElement>('#color-group .swatch').forEach((btn) => {
    btn.addEventListener('click', () => {
      const idx = Number(btn.dataset.color);
      if (idx === 1 && !save.unlocks.coral) return;
      actions.onSelectColor(idx);
    });
  });
  // Difficulté
  root.querySelectorAll<HTMLButtonElement>('#difficulty-group button').forEach((btn) => {
    btn.addEventListener('click', () => actions.onSelectDifficulty(btn.dataset.diff as Difficulty));
  });

  // Options : lecture des champs
  const optMusic = $<HTMLInputElement>('#opt-music');
  const optSfx = $<HTMLInputElement>('#opt-sfx');
  const optMuted = $<HTMLInputElement>('#opt-muted');
  const optAuto = $<HTMLInputElement>('#opt-auto');
  const optReduce = $<HTMLInputElement>('#opt-reduce');
  const readSettings = (): Settings => {
    const s: Settings = {
      ...save.settings,
      musicVolume: Number(optMusic.value),
      sfxVolume: Number(optSfx.value),
      muted: optMuted.checked,
      autoAccel: optAuto.checked,
      reduceMotion: optReduce.checked,
    };
    return s;
  };
  const refreshOptionLabels = (): void => {
    $('#opt-music-val').textContent = `${Math.round(Number(optMusic.value) * 100)} %`;
    $('#opt-sfx-val').textContent = `${Math.round(Number(optSfx.value) * 100)} %`;
  };
  for (const el of [optMusic, optSfx]) {
    el.addEventListener('input', () => {
      refreshOptionLabels();
      actions.onSettingsChange(readSettings());
    });
  }
  for (const el of [optMuted, optAuto, optReduce]) {
    el.addEventListener('change', () => actions.onSettingsChange(readSettings()));
  }

  // --- Tactile ---
  const steerPad = $('#touch-steer');
  const steerThumb = $('#touch-steer-thumb');
  let steerPointer: number | null = null;
  const updateSteer = (clientX: number): void => {
    const rect = steerPad.getBoundingClientRect();
    const v = Math.max(-1, Math.min(1, ((clientX - rect.left) / rect.width) * 2 - 1));
    steerThumb.style.transform = `translateX(${v * 32}px)`;
    actions.onTouchSteer(v);
  };
  const endSteer = (): void => {
    steerPointer = null;
    steerThumb.style.transform = 'translateX(0px)';
    actions.onTouchSteer(0);
  };
  steerPad.addEventListener('pointerdown', (e) => {
    steerPointer = e.pointerId;
    steerPad.setPointerCapture?.(e.pointerId);
    updateSteer(e.clientX);
    e.preventDefault();
  });
  steerPad.addEventListener('pointermove', (e) => {
    if (steerPointer === e.pointerId) updateSteer(e.clientX);
  });
  steerPad.addEventListener('pointerup', endSteer);
  steerPad.addEventListener('pointercancel', endSteer);
  steerPad.addEventListener('lostpointercapture', () => {
    if (steerPointer !== null) endSteer();
  });

  const bindHoldButton = (sel: string, kind: 'gas' | 'brake' | 'drift'): void => {
    const el = $(sel);
    const down = (e: PointerEvent): void => {
      el.classList.add('pressed');
      try {
        el.setPointerCapture(e.pointerId);
      } catch {
        /* ignore */
      }
      actions.onTouchButton(kind, true);
      e.preventDefault();
    };
    const up = (): void => {
      el.classList.remove('pressed');
      actions.onTouchButton(kind, false);
    };
    el.addEventListener('pointerdown', down);
    el.addEventListener('pointerup', up);
    el.addEventListener('pointercancel', up);
    el.addEventListener('lostpointercapture', up);
  };
  bindHoldButton('#touch-gas', 'gas');
  bindHoldButton('#touch-brake', 'brake');
  bindHoldButton('#touch-drift', 'drift');
  const bindItemTap = (sel: string, backwards: boolean): void => {
    const el = $(sel);
    el.addEventListener('pointerdown', (e) => {
      actions.onTouchItem(backwards);
      e.preventDefault();
    });
  };
  bindItemTap('#touch-item', false);
  bindItemTap('#touch-item-back', true);

  // Fermeture options/crédits au clavier (Échap géré par main via closeModals)
  root.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' && (document.activeElement as HTMLElement | null)?.tagName === 'BUTTON') return;
  });

  function refreshSaveViews(): void {
    const rec = save.bestTimes['plage-des-surfers'];
    const recTxt = rec ? `Record : ${formatTime(rec.total)} · meilleur tour ${formatTime(rec.bestLap)}` : 'Record : —';
    $('#title-record').textContent = recTxt;
    $('#select-best').textContent = rec ? `Meilleur temps : ${formatTime(rec.total)}` : 'Meilleur temps : —';
    $('#select-coins').textContent = `Pièces : ${save.coins}`;
    const coralBtn = $<HTMLButtonElement>('#swatch-coral');
    coralBtn.disabled = !save.unlocks.coral;
    coralBtn.classList.toggle('locked', !save.unlocks.coral);
    $('#coral-hint').textContent = save.unlocks.coral
      ? 'Corail débloqué : nouvelle livrée pour le buggy.'
      : `Corail se débloque à 30 pièces (${save.coins}/30).`;
    // Difficulté
    root.querySelectorAll<HTMLButtonElement>('#difficulty-group button').forEach((b) => {
      b.classList.toggle('selected', b.dataset.diff === save.settings.difficulty);
    });
    $('#diff-hint').textContent = DIFF_HINTS[save.settings.difficulty];
    // Champs options
    optMusic.value = String(save.settings.musicVolume);
    optSfx.value = String(save.settings.sfxVolume);
    optMuted.checked = save.settings.muted;
    optAuto.checked = save.settings.autoAccel;
    optReduce.checked = save.settings.reduceMotion;
    refreshOptionLabels();
    // Sélection couleur
    if (selectedColor === 1 && !save.unlocks.coral) selectedColor = 0;
    root.querySelectorAll<HTMLButtonElement>('#color-group .swatch').forEach((b) => {
      b.classList.toggle('selected', Number(b.dataset.color) === selectedColor);
    });
  }

  function setPhase(next: Phase): void {
    phase = next;
    screenTitle.classList.toggle('hidden', next !== 'title');
    screenSelect.classList.toggle('hidden', next !== 'select');
    screenPause.classList.toggle('hidden', next !== 'paused');
    screenResults.classList.toggle('hidden', next !== 'results');
    hud.classList.toggle('hidden', !(next === 'countdown' || next === 'racing' || next === 'paused'));
    touchControls.classList.toggle('hidden', !(touchMode && (next === 'countdown' || next === 'racing')));
    if (next === 'title' || next === 'select' || next === 'results') {
      hideBannerMsg();
      setLiveBanner(null, '');
    }
    if (next !== 'paused') screenPause.classList.add('hidden');
  }

  function setLiveBanner(text: string | null, kind: string): void {
    if (!text) {
      bannerLive.classList.add('hidden');
      bannerLive.textContent = '';
      return;
    }
    bannerLive.textContent = text;
    bannerLive.className = `banner banner-live ${kind}`;
    if (kind === 'count') bannerLive.classList.add('count-pop');
  }

  function hideBannerMsg(): void {
    if (bannerTimer !== null) {
      window.clearTimeout(bannerTimer);
      bannerTimer = null;
    }
    bannerMsg.classList.add('hidden');
  }

  function showBanner(text: string, kind = 'info', ms = 1100): void {
    if (bannerTimer !== null) window.clearTimeout(bannerTimer);
    bannerMsg.textContent = text;
    bannerMsg.className = `banner banner-msg ${kind}`;
    bannerTimer = window.setTimeout(() => {
      bannerMsg.classList.add('hidden');
      bannerTimer = null;
    }, ms);
  }

  function showToast(text: string): void {
    if (toastTimer !== null) window.clearTimeout(toastTimer);
    toast.textContent = text;
    toast.classList.remove('hidden');
    toastTimer = window.setTimeout(() => {
      toast.classList.add('hidden');
      toastTimer = null;
    }, 2000);
  }

  // --- Mini-carte ---
  function drawMinimap(race: Race): void {
    const canvas = $<HTMLCanvasElement>('#minimap');
    const ctx = canvas.getContext('2d');
    if (!ctx || !track) return;
    const W = canvas.width;
    const H = canvas.height;
    ctx.clearRect(0, 0, W, H);
    const pad = 10;
    const sx = (W - pad * 2) / (mapBounds.maxX - mapBounds.minX || 1);
    const sz = (H - pad * 2) / (mapBounds.maxZ - mapBounds.minZ || 1);
    const s = Math.min(sx, sz);
    const offX = pad + ((W - pad * 2) - (mapBounds.maxX - mapBounds.minX) * s) / 2;
    const offZ = pad + ((H - pad * 2) - (mapBounds.maxZ - mapBounds.minZ) * s) / 2;
    const px = (x: number): number => offX + (x - mapBounds.minX) * s;
    const pz = (z: number): number => offZ + (z - mapBounds.minZ) * s;
    ctx.fillStyle = 'rgba(9, 38, 48, 0.55)';
    ctx.beginPath();
    ctx.roundRect(0, 0, W, H, 14);
    ctx.fill();
    ctx.lineJoin = 'round';
    ctx.beginPath();
    const n = track.count;
    for (let i = 0; i <= n; i += 3) {
      const p = track.sample((i % n) * track.step);
      if (i === 0) ctx.moveTo(px(p.x), pz(p.z));
      else ctx.lineTo(px(p.x), pz(p.z));
    }
    ctx.closePath();
    ctx.strokeStyle = 'rgba(255, 241, 207, 0.9)';
    ctx.lineWidth = 4;
    ctx.stroke();
    ctx.strokeStyle = 'rgba(197, 154, 109, 1)';
    ctx.lineWidth = 2;
    ctx.stroke();
    // Karts (adversaires d'abord, joueur au-dessus)
    const ordered = [...race.karts].sort((a, b) => Number(a.isPlayer) - Number(b.isPlayer));
    for (const k of ordered) {
      ctx.beginPath();
      ctx.arc(px(k.x), pz(k.z), k.isPlayer ? 4.5 : 3.2, 0, Math.PI * 2);
      ctx.fillStyle = k.isPlayer ? '#fff7e6' : `#${(KART_COLORS[k.colorIndex] ?? 0xffffff).toString(16).padStart(6, '0')}`;
      ctx.fill();
      ctx.lineWidth = k.isPlayer ? 2 : 1;
      ctx.strokeStyle = k.isPlayer ? '#f26b2e' : 'rgba(8, 30, 40, 0.8)';
      ctx.stroke();
    }
  }

  function setSlot(el: HTMLElement, item: string | undefined, showKey: boolean): void {
    if (item) {
      el.className = `item-slot item-${item}`;
      el.innerHTML = `<span class="item-label">${ITEM_LABELS[item] ?? item}</span>${showKey ? '<span class="item-key">E</span>' : ''}`;
    } else {
      el.className = 'item-slot';
      el.innerHTML = showKey ? '<span class="item-key">E</span>' : '';
    }
  }

  function updateHud(race: Race | null, currentPhase: Phase): void {
    if (phase !== currentPhase) setPhase(currentPhase);
    // Bannière live (décompte / GO)
    if (race && currentPhase === 'countdown') {
      setLiveBanner(String(Math.max(1, Math.ceil(race.countdown))), 'count');
    } else if (race && currentPhase === 'racing' && race.goBanner > 0) {
      setLiveBanner('GO !', 'go');
    } else {
      setLiveBanner(null, '');
    }
    if (!race || !(currentPhase === 'countdown' || currentPhase === 'racing' || currentPhase === 'paused')) return;
    const p = race.player;
    $('#hud-position').textContent = `${p.position}/5`;
    $('#hud-lap').textContent = `Tour ${Math.max(1, Math.min(race.totalLaps, p.lap || 1))}/${race.totalLaps}`;
    const lapTime = p.started && !p.finished ? Math.max(0, race.time - p.lapStartTime) : 0;
    $('#hud-time').textContent = formatTime(p.finished ? (p.finishTime ?? race.time) : race.time);
    $('#hud-lap-time').textContent = formatTime(lapTime);
    $('#hud-coins').textContent = String(p.coins);
    setSlot($('#item-slot-0'), p.items[0], true);
    setSlot($('#item-slot-1'), p.items[1], false);
    // Jauge drift / boost
    const fill = $('#drift-bar-fill');
    const label = $('#drift-label');
    if (p.boostTime > 0) {
      fill.style.width = `${Math.min(100, (p.boostTime / 1.5) * 100)}%`;
      fill.className = 'boost';
      label.textContent = 'BOOST';
    } else if (p.drifting) {
      const pct = Math.min(100, (p.driftCharge / 1.4) * 100);
      fill.style.width = `${pct}%`;
      fill.className = p.driftTier >= 2 ? 'tier2' : p.driftTier >= 1 ? 'tier1' : 'tier0';
      label.textContent = p.driftTier >= 2 ? 'DRIFT ★★' : p.driftTier >= 1 ? 'DRIFT ★' : 'DRIFT';
    } else {
      fill.style.width = '0%';
      fill.className = '';
      label.textContent = 'DRIFT';
    }
    $('#hud-offroad').classList.toggle('hidden', !(p.started && !p.finished && !p.onRoad && Math.abs(p.speed) > 4));
    drawMinimap(race);
  }

  function showResults(results: RaceResult[], meta: ResultsMeta): void {
    const player = results.find((r) => r.isPlayer);
    const pos = player?.position ?? 1;
    const titles = ['', 'Victoire !', '2e place', '3e place', '4e place', '5e place'];
    $('#results-title').textContent = titles[pos] ?? 'Course terminée';
    $('#results-sub').textContent =
      pos === 1 ? 'Personne ne vous a rattrapé sur le sable.' : 'Rejouez pour améliorer votre temps et décrocher la première place.';
    const badges = $('#results-badges');
    badges.innerHTML = '';
    if (meta.newRecord) {
      const b = document.createElement('span');
      b.className = 'badge badge-record';
      b.textContent = 'NOUVEAU RECORD';
      badges.appendChild(b);
    }
    if (meta.unlockedCoral) {
      const b = document.createElement('span');
      b.className = 'badge badge-unlock';
      b.textContent = 'LIVRÉE CORAIL DÉBLOQUÉE';
      badges.appendChild(b);
    }
    const body = $('#results-body');
    body.innerHTML = '';
    for (const r of results) {
      const tr = document.createElement('tr');
      if (r.isPlayer) tr.className = 'is-player';
      const cells = [
        String(r.position),
        r.isPlayer ? `${r.name} (vous)` : r.name,
        r.time !== null ? formatTime(r.time) : '—',
        formatTime(r.bestLap),
        String(r.coins),
      ];
      for (const c of cells) {
        const td = document.createElement('td');
        td.textContent = c;
        tr.appendChild(td);
      }
      body.appendChild(tr);
    }
    const rec = save.bestTimes['plage-des-surfers'];
    $('#results-record').textContent = rec
      ? `Record du circuit : ${formatTime(rec.total)} · meilleur tour ${formatTime(rec.bestLap)} · pièces totales ${save.coins}`
      : '';
    setPhase('results');
  }

  function openOptions(): void {
    refreshSaveViews();
    screenOptions.classList.remove('hidden');
    optMusic.focus({ preventScroll: true });
  }
  function openCredits(): void {
    screenCredits.classList.remove('hidden');
  }
  function closeModals(): boolean {
    let closed = false;
    if (!screenOptions.classList.contains('hidden')) {
      screenOptions.classList.add('hidden');
      closed = true;
    }
    if (!screenCredits.classList.contains('hidden')) {
      screenCredits.classList.add('hidden');
      closed = true;
    }
    return closed;
  }

  function setTouchMode(enabled: boolean): void {
    touchMode = enabled;
    root.classList.toggle('touch-mode', enabled);
    const inRace = phase === 'countdown' || phase === 'racing';
    touchControls.classList.toggle('hidden', !(enabled && inRace));
  }

  const api: GameUI = {
    setTrack(t: Track) {
      track = t;
      let minX = Infinity;
      let maxX = -Infinity;
      let minZ = Infinity;
      let maxZ = -Infinity;
      for (let i = 0; i < t.count; i++) {
        const x = t.xs[i]!;
        const z = t.zs[i]!;
        minX = Math.min(minX, x);
        maxX = Math.max(maxX, x);
        minZ = Math.min(minZ, z);
        maxZ = Math.max(maxZ, z);
      }
      mapBounds = { minX: minX - 8, maxX: maxX + 8, minZ: minZ - 8, maxZ: maxZ + 8 };
    },
    setSave(next: SaveData) {
      save = next;
      refreshSaveViews();
    },
    setPhase,
    setSelectedColor(index: number) {
      selectedColor = index;
      root.querySelectorAll<HTMLButtonElement>('#color-group .swatch').forEach((b) => {
        b.classList.toggle('selected', Number(b.dataset.color) === index);
      });
    },
    setSelectedDifficulty(d: Difficulty) {
      root.querySelectorAll<HTMLButtonElement>('#difficulty-group button').forEach((b) => {
        b.classList.toggle('selected', b.dataset.diff === d);
      });
      $('#diff-hint').textContent = DIFF_HINTS[d];
    },
    updateHud,
    showBanner,
    showResults,
    openOptions,
    openCredits,
    closeModals,
    setTouchMode,
    showToast,
  };

  refreshSaveViews();
  setPhase('title');
  return api;
}
