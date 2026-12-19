import type { InputState } from './types';

const LEFT_KEYS = ['ArrowLeft', 'KeyA', 'KeyQ'];
const RIGHT_KEYS = ['ArrowRight', 'KeyD'];
const UP_KEYS = ['ArrowUp', 'KeyW', 'KeyZ'];
const DOWN_KEYS = ['ArrowDown', 'KeyS'];
const DRIFT_KEYS = ['Space', 'ShiftLeft', 'ShiftRight'];
const ITEM_KEYS = ['KeyE', 'KeyX', 'KeyC'];

/**
 * Entrées clavier (flèches + ZQSD/WASD), gamepad (mapping standard) et tactile.
 * `enabled` coupe les raccourcis de jeu quand un menu est ouvert.
 */
export class InputManager {
  enabled = false;
  autoAccel = false;
  onPause?: () => void;

  private keys = new Set<string>();
  private touchSteer = 0;
  private touchGas = false;
  private touchBrake = false;
  private touchDrift = false;
  private itemQueue: boolean[] = [];
  private prevPadButtons: boolean[] = [];
  private windowListeners: Array<[string, EventListener]> = [];

  constructor() {
    const add = (target: Window, type: string, fn: EventListener) => {
      target.addEventListener(type, fn);
      this.windowListeners.push([type, fn]);
    };
    add(window, 'keydown', this.onKeyDown as EventListener);
    add(window, 'keyup', this.onKeyUp as EventListener);
    add(window, 'blur', this.onBlur as EventListener);
  }

  dispose(): void {
    for (const [type, fn] of this.windowListeners) window.removeEventListener(type, fn);
    this.windowListeners = [];
  }

  private onKeyDown = (e: KeyboardEvent): void => {
    const target = e.target as HTMLElement | null;
    if (target && (target.tagName === 'INPUT' || target.tagName === 'SELECT' || target.tagName === 'TEXTAREA')) return;
    if (this.enabled && (UP_KEYS.includes(e.code) || DOWN_KEYS.includes(e.code) || LEFT_KEYS.includes(e.code) || RIGHT_KEYS.includes(e.code) || e.code === 'Space')) {
      e.preventDefault();
    }
    if (e.code === 'Escape') {
      this.onPause?.();
      return;
    }
    if (e.repeat) return;
    this.keys.add(e.code);
    if (this.enabled && ITEM_KEYS.includes(e.code)) this.itemQueue.push(e.code === 'KeyC');
  };

  private onKeyUp = (e: KeyboardEvent): void => {
    this.keys.delete(e.code);
  };

  private onBlur = (): void => {
    this.keys.clear();
    this.touchGas = false;
    this.touchBrake = false;
    this.touchDrift = false;
    this.touchSteer = 0;
  };

  // --- API tactile (appelée par l'UI) ---
  setTouchSteer(v: number): void {
    this.touchSteer = Math.max(-1, Math.min(1, v));
  }
  setTouchGas(down: boolean): void {
    this.touchGas = down;
  }
  setTouchBrake(down: boolean): void {
    this.touchBrake = down;
  }
  setTouchDrift(down: boolean): void {
    this.touchDrift = down;
  }
  pressItem(backwards = false): void {
    this.itemQueue.push(backwards);
  }

  private readKeyPressure(codes: string[]): boolean {
    for (const c of codes) if (this.keys.has(c)) return true;
    return false;
  }

  private pollGamepad(): { steer: number; throttle: number; drift: boolean } {
    const nav = navigator as Navigator & { getGamepads?: () => ArrayLike<Gamepad | null> };
    const pads = nav.getGamepads ? nav.getGamepads() : null;
    if (!pads) return { steer: 0, throttle: 0, drift: false };
    let pad: Gamepad | null = null;
    for (let i = 0; i < pads.length; i++) {
      if (pads[i]) {
        pad = pads[i];
        break;
      }
    }
    if (!pad) return { steer: 0, throttle: 0, drift: false };
    const b = pad.buttons;
    const pressed = (i: number) => Boolean(b[i] && (b[i]!.pressed || b[i]!.value > 0.5));
    const ax = pad.axes[0] ?? 0;
    const steer = Math.abs(ax) > 0.15 ? ax : 0;
    const rt = b[7]?.value ?? 0;
    const lt = b[6]?.value ?? 0;
    const throttle = Math.max(-1, Math.min(1, rt - lt));
    const drift = pressed(4) || pressed(5);
    // items : X (2) ; pause : Start (9)
    const itemNow = pressed(2);
    const wasItem = this.prevPadButtons[2] ?? false;
    if (this.enabled && itemNow && !wasItem) this.itemQueue.push(false);
    const pauseNow = pressed(9);
    const wasPause = this.prevPadButtons[9] ?? false;
    if (pauseNow && !wasPause) this.onPause?.();
    this.prevPadButtons = b.map((btn) => btn.pressed || btn.value > 0.5);
    return { steer, throttle, drift };
  }

  /** Consomme l'état d'entrée courant (les appuis d'item en attente sont vidés). */
  getState(): InputState {
    const left = this.readKeyPressure(LEFT_KEYS);
    const right = this.readKeyPressure(RIGHT_KEYS);
    const up = this.readKeyPressure(UP_KEYS);
    const down = this.readKeyPressure(DOWN_KEYS);

    let steer = (right ? 1 : 0) - (left ? 1 : 0);
    let throttle = (up ? 1 : 0) - (down ? 1 : 0);
    let drift = this.readKeyPressure(DRIFT_KEYS);

    if (this.touchSteer !== 0) steer = this.touchSteer;
    if (this.touchGas) throttle = 1;
    if (this.touchBrake) throttle = -1;
    if (this.touchDrift) drift = true;

    try {
      const pad = this.pollGamepad();
      if (pad.steer !== 0) steer = pad.steer;
      if (pad.throttle !== 0) throttle = pad.throttle;
      if (pad.drift) drift = true;
    } catch {
      // gamepad indisponible : on garde clavier/tactile
    }

    if (this.autoAccel && throttle === 0) throttle = 1;

    let item = false;
    let itemBack = false;
    if (this.itemQueue.length > 0) {
      item = true;
      itemBack = this.itemQueue.shift() === true;
    }

    return {
      throttle: Math.max(-1, Math.min(1, throttle)),
      steer: Math.max(-1, Math.min(1, steer)),
      drift,
      item,
      itemBack,
    };
  }
}
