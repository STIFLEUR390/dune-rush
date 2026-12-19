import type { Settings } from './types';

type SfxName =
  | 'click'
  | 'count'
  | 'go'
  | 'coin'
  | 'box'
  | 'item'
  | 'turbo'
  | 'drift1'
  | 'drift2'
  | 'miniturbo'
  | 'hit'
  | 'oil'
  | 'jump'
  | 'land'
  | 'wall'
  | 'lap'
  | 'finish'
  | 'turboStart'
  | 'stall';

/**
 * Audio synthétisé en WebAudio (aucun fichier externe) : moteur, musique
 * légère et SFX. Le contexte n'est créé qu'après une interaction utilisateur.
 */
export class GameAudio {
  private ctx: AudioContext | null = null;
  private master!: GainNode;
  private musicGain!: GainNode;
  private sfxGain!: GainNode;
  private engineOsc: OscillatorNode | null = null;
  private engineFilter: BiquadFilterNode | null = null;
  private engineGain: GainNode | null = null;
  private musicTimer: number | null = null;
  private musicScene: 'none' | 'title' | 'race' = 'none';
  private musicStep = 0;
  private nextNoteTime = 0;
  private settings: Settings | null = null;

  /** Crée/réveille le contexte audio après un geste utilisateur. */
  async unlock(): Promise<void> {
    if (typeof window === 'undefined') return;
    const Ctor = window.AudioContext ?? (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
    if (!Ctor) return;
    if (!this.ctx) {
      this.ctx = new Ctor();
      this.master = this.ctx.createGain();
      this.musicGain = this.ctx.createGain();
      this.sfxGain = this.ctx.createGain();
      this.musicGain.connect(this.master);
      this.sfxGain.connect(this.master);
      this.master.connect(this.ctx.destination);
      if (this.settings) this.applySettings(this.settings);
    }
    if (this.ctx.state === 'suspended') {
      try {
        await this.ctx.resume();
      } catch {
        // ignoré : le navigateur redemandera un geste
      }
    }
  }

  applySettings(settings: Settings): void {
    this.settings = settings;
    if (!this.ctx) return;
    this.master.gain.value = settings.muted ? 0 : 1;
    this.musicGain.gain.value = settings.musicVolume;
    this.sfxGain.gain.value = settings.sfxVolume;
  }

  setMusicScene(scene: 'none' | 'title' | 'race'): void {
    if (this.musicScene === scene) return;
    this.musicScene = scene;
    if (!this.ctx) return;
    if (scene === 'none') {
      this.stopMusicLoop();
      return;
    }
    this.stopMusicLoop();
    this.nextNoteTime = this.ctx.currentTime + 0.08;
    this.musicStep = 0;
    const stepMs = scene === 'race' ? 145 : 190;
    this.musicTimer = window.setInterval(() => this.scheduleMusic(), stepMs);
  }

  private stopMusicLoop(): void {
    if (this.musicTimer !== null) {
      window.clearInterval(this.musicTimer);
      this.musicTimer = null;
    }
  }

  private scheduleMusic(): void {
    if (!this.ctx || this.musicScene === 'none') return;
    const race = this.musicScene === 'race';
    const scale = race ? [261.63, 329.63, 392.0, 523.25, 440.0, 349.23] : [261.63, 329.63, 392.0, 440.0, 523.25, 392.0];
    const bass = race ? [130.81, 130.81, 164.81, 146.83] : [130.81, 146.83, 164.81, 196.0];
    const step = this.musicStep++;
    const t = Math.max(this.ctx.currentTime + 0.02, this.nextNoteTime);
    const stepDur = race ? 0.145 : 0.19;
    // mélodie
    const note = scale[(step * 3 + (step % 4 === 0 ? 1 : 0)) % scale.length]!;
    this.tone(note, t, stepDur * 0.85, 'triangle', 0.12, this.musicGain);
    if (step % 2 === 0) this.tone(note * 2, t, stepDur * 0.44, 'sine', 0.05, this.musicGain);
    // basse
    if (step % 2 === 0) this.tone(bass[(step / 2) % bass.length]!, t, stepDur * 1.6, 'sawtooth', 0.06, this.musicGain, 380);
    this.nextNoteTime = t + stepDur;
  }

  private tone(
    freq: number,
    start: number,
    dur: number,
    type: OscillatorType,
    gain: number,
    dest?: GainNode,
    filterFreq?: number,
    slideTo?: number,
  ): void {
    if (!this.ctx) return;
    const osc = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(Math.max(20, freq), start);
    if (slideTo !== undefined) osc.frequency.exponentialRampToValueAtTime(Math.max(20, slideTo), start + dur);
    g.gain.setValueAtTime(0.0001, start);
    g.gain.exponentialRampToValueAtTime(Math.max(0.0002, gain), start + Math.min(0.02, dur * 0.2));
    g.gain.exponentialRampToValueAtTime(0.0001, start + dur);
    let last: AudioNode = osc;
    if (filterFreq) {
      const filter = this.ctx.createBiquadFilter();
      filter.type = 'lowpass';
      filter.frequency.value = filterFreq;
      osc.connect(filter);
      last = filter;
    }
    last.connect(g);
    g.connect(dest ?? this.sfxGain);
    osc.start(start);
    osc.stop(start + dur + 0.03);
  }

  private noise(start: number, dur: number, gain: number, highpass = 200): void {
    if (!this.ctx) return;
    const len = Math.max(1, Math.floor(this.ctx.sampleRate * dur));
    const buf = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
    const data = buf.getChannelData(0);
    for (let i = 0; i < len; i++) data[i] = (Math.random() * 2 - 1) * (1 - i / len);
    const src = this.ctx.createBufferSource();
    src.buffer = buf;
    const filter = this.ctx.createBiquadFilter();
    filter.type = 'highpass';
    filter.frequency.value = highpass;
    const g = this.ctx.createGain();
    g.gain.value = gain;
    src.connect(filter);
    filter.connect(g);
    g.connect(this.sfxGain);
    src.start(start);
  }

  sfx(name: SfxName): void {
    const ctx = this.ctx;
    if (!ctx) return;
    const t = ctx.currentTime + 0.005;
    switch (name) {
      case 'click':
        this.tone(660, t, 0.05, 'square', 0.06);
        break;
      case 'count':
        this.tone(440, t, 0.14, 'square', 0.1);
        break;
      case 'go':
        this.tone(880, t, 0.4, 'square', 0.12);
        break;
      case 'coin':
        this.tone(1318, t, 0.06, 'square', 0.08);
        this.tone(1760, t + 0.055, 0.1, 'square', 0.07);
        break;
      case 'box':
        this.tone(660, t, 0.08, 'triangle', 0.12);
        this.tone(990, t + 0.07, 0.14, 'triangle', 0.11);
        break;
      case 'item':
        this.tone(520, t, 0.07, 'square', 0.08);
        break;
      case 'turbo':
        this.tone(180, t, 0.45, 'sawtooth', 0.12, undefined, 900, 620);
        this.noise(t, 0.35, 0.08, 500);
        break;
      case 'turboStart':
        this.tone(220, t, 0.35, 'sawtooth', 0.12, undefined, 1200, 820);
        this.noise(t, 0.25, 0.08, 600);
        break;
      case 'stall':
        this.tone(110, t, 0.28, 'sawtooth', 0.1, undefined, 300, 70);
        break;
      case 'drift1':
        this.noise(t, 0.08, 0.06, 1800);
        break;
      case 'drift2':
        this.noise(t, 0.14, 0.09, 2600);
        this.tone(880, t, 0.12, 'triangle', 0.05);
        break;
      case 'miniturbo':
        this.tone(330, t, 0.25, 'sawtooth', 0.09, undefined, 1400, 880);
        break;
      case 'hit':
        this.noise(t, 0.22, 0.16, 300);
        this.tone(120, t, 0.22, 'square', 0.11, undefined, undefined, 55);
        break;
      case 'oil':
        this.noise(t, 0.18, 0.08, 150);
        this.tone(140, t, 0.2, 'sine', 0.09, undefined, undefined, 60);
        break;
      case 'jump':
        this.tone(300, t, 0.25, 'triangle', 0.09, undefined, undefined, 700);
        break;
      case 'land':
        this.noise(t, 0.14, 0.1, 120);
        this.tone(80, t, 0.14, 'sine', 0.1);
        break;
      case 'wall':
        this.noise(t, 0.1, 0.1, 220);
        break;
      case 'lap':
        this.tone(523, t, 0.1, 'triangle', 0.1);
        this.tone(659, t + 0.09, 0.1, 'triangle', 0.1);
        this.tone(784, t + 0.18, 0.2, 'triangle', 0.11);
        break;
      case 'finish':
        [523, 659, 784, 1047].forEach((f, i) => this.tone(f, t + i * 0.11, 0.28, 'triangle', 0.11));
        break;
    }
  }

  /** Met à jour le son moteur selon la vitesse (0..1) ; actif seulement en course. */
  updateEngine(speedRatio: number, active: boolean): void {
    const ctx = this.ctx;
    if (!ctx) return;
    if (!this.engineOsc) {
      const osc = ctx.createOscillator();
      osc.type = 'sawtooth';
      const filter = ctx.createBiquadFilter();
      filter.type = 'lowpass';
      filter.frequency.value = 600;
      const gain = ctx.createGain();
      gain.gain.value = 0;
      osc.connect(filter);
      filter.connect(gain);
      gain.connect(this.sfxGain);
      osc.start();
      this.engineOsc = osc;
      this.engineFilter = filter;
      this.engineGain = gain;
    }
    const r = Math.max(0, Math.min(1, speedRatio));
    const targetFreq = 58 + r * 150;
    this.engineOsc.frequency.setTargetAtTime(targetFreq, ctx.currentTime, 0.05);
    if (this.engineFilter) this.engineFilter.frequency.setTargetAtTime(400 + r * 1400, ctx.currentTime, 0.08);
    if (this.engineGain) this.engineGain.gain.setTargetAtTime(active ? 0.035 + r * 0.04 : 0, ctx.currentTime, 0.08);
  }

  setPaused(paused: boolean): void {
    if (!this.ctx) return;
    if (paused && this.ctx.state === 'running') void this.ctx.suspend();
    if (!paused && this.ctx.state === 'suspended') void this.ctx.resume();
    if (paused) this.updateEngine(0, false);
  }
}
