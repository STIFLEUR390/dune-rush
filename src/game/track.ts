/** Circuit « Plage des Surfers » : spline fermée, projection, décor et zones. */

export interface TrackSample {
  x: number;
  z: number;
  tx: number;
  tz: number;
  heading: number;
}

export interface TrackProjection {
  s: number;
  lateral: number;
  heading: number;
  x: number;
  z: number;
}

export interface BoostPadDef {
  s: number;
  lateral: number;
  x: number;
  z: number;
  rotY: number;
  halfLength: number;
  halfWidth: number;
}

export interface ItemBoxDef {
  id: number;
  s: number;
  lateral: number;
  x: number;
  z: number;
}

export interface CoinDef {
  id: number;
  s: number;
  lateral: number;
  x: number;
  z: number;
}

export interface ObstacleDef {
  x: number;
  z: number;
  radius: number;
}

export interface DecorationDef {
  palm: { x: number; z: number; rotY: number; scale: number }[];
  barrels: { x: number; z: number; rotY: number; scale: number }[];
  arches: { s: number; x: number; z: number; rotY: number; start: boolean }[];
  obstacles: ObstacleDef[];
}

/** Points de contrôle du circuit (XZ, fermé). Le départ est à P0, cap vers P1. */
export const TRACK_POINTS: [number, number][] = [
  [0, 72],
  [55, 68],
  [105, 48],
  [128, 10],
  [112, -34],
  [72, -60],
  [32, -54],
  [8, -28],
  [-24, -22],
  [-58, -48],
  [-98, -38],
  [-122, 2],
  [-104, 46],
  [-58, 70],
];

const TAU = Math.PI * 2;

export function wrapS(s: number, length: number): number {
  const r = s % length;
  return r < 0 ? r + length : r;
}

/** Différence signée la plus courte entre a et b sur un anneau de longueur L. */
export function signedDeltaS(a: number, b: number, length: number): number {
  let d = (b - a) % length;
  if (d > length / 2) d -= length;
  if (d < -length / 2) d += length;
  return d;
}

export class Track {
  readonly id = 'plage-des-surfers';
  readonly name = 'Plage des Surfers';
  readonly halfWidth = 5.5;
  readonly length: number;
  readonly count: number;
  readonly step: number;
  readonly xs: Float64Array;
  readonly zs: Float64Array;
  readonly txs: Float64Array;
  readonly tzs: Float64Array;
  readonly headings: Float64Array;

  readonly checkpointS: [number, number, number, number];
  readonly rampS: number;
  readonly ramp: { s: number; x: number; z: number; rotY: number };
  readonly boostPads: BoostPadDef[];
  readonly itemBoxDefs: ItemBoxDef[];
  readonly coinDefs: CoinDef[];
  readonly decoration: DecorationDef;

  constructor() {
    // 1) Échantillonnage dense de la spline Catmull-Rom fermée
    const densePts: { x: number; z: number }[] = [];
    const nCtrl = TRACK_POINTS.length;
    const perSeg = 48;
    for (let i = 0; i < nCtrl; i++) {
      const p0 = TRACK_POINTS[(i - 1 + nCtrl) % nCtrl]!;
      const p1 = TRACK_POINTS[i]!;
      const p2 = TRACK_POINTS[(i + 1) % nCtrl]!;
      const p3 = TRACK_POINTS[(i + 2) % nCtrl]!;
      for (let j = 0; j < perSeg; j++) {
        const t = j / perSeg;
        const t2 = t * t;
        const t3 = t2 * t;
        const x = 0.5 * (2 * p1[0] + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3);
        const z = 0.5 * (2 * p1[1] + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3);
        densePts.push({ x, z });
      }
    }
    const denseN = densePts.length;
    const cum: number[] = [0];
    for (let i = 1; i <= denseN; i++) {
      const a = densePts[i - 1]!;
      const b = densePts[i % denseN]!;
      cum.push(cum[i - 1]! + Math.hypot(b.x - a.x, b.z - a.z));
    }
    this.length = cum[denseN]!;
    // 2) Ré-échantillonnage à espacement constant (~1,5 m)
    const targetStep = 1.5;
    const n = Math.max(64, Math.round(this.length / targetStep));
    this.count = n;
    this.step = this.length / n;
    const xs = new Float64Array(n);
    const zs = new Float64Array(n);
    let denseIdx = 0;
    for (let i = 0; i < n; i++) {
      const dist = i * this.step;
      while (denseIdx < denseN - 1 && cum[denseIdx + 1]! < dist) denseIdx++;
      const d0 = cum[denseIdx]!;
      const d1 = cum[denseIdx + 1]!;
      const f = d1 > d0 ? (dist - d0) / (d1 - d0) : 0;
      const a = densePts[denseIdx]!;
      const b = densePts[(denseIdx + 1) % denseN]!;
      xs[i] = a.x + (b.x - a.x) * f;
      zs[i] = a.z + (b.z - a.z) * f;
    }
    const txs = new Float64Array(n);
    const tzs = new Float64Array(n);
    const headings = new Float64Array(n);
    for (let i = 0; i < n; i++) {
      const prev = (i - 1 + n) % n;
      const next = (i + 1) % n;
      let tx = xs[next]! - xs[prev]!;
      let tz = zs[next]! - zs[prev]!;
      const len = Math.hypot(tx, tz) || 1;
      tx /= len;
      tz /= len;
      txs[i] = tx;
      tzs[i] = tz;
      headings[i] = Math.atan2(tx, tz);
    }
    this.xs = xs;
    this.zs = zs;
    this.txs = txs;
    this.tzs = tzs;
    this.headings = headings;

    const L = this.length;
    this.checkpointS = [0, 0.25 * L, 0.5 * L, 0.75 * L];
    this.rampS = 0.44 * L;
    this.ramp = this.makeRamp();
    this.boostPads = this.makeBoostPads();
    this.itemBoxDefs = this.makeItemBoxes();
    this.coinDefs = this.makeCoins();
    this.decoration = this.makeDecoration();
  }

  /** Point, tangente et cap à la distance curviligne s (m, bouclé). */
  sample(s: number): TrackSample {
    const L = this.length;
    let ss = s % L;
    if (ss < 0) ss += L;
    const f = ss / this.step;
    const i0 = Math.floor(f) % this.count;
    const i1 = (i0 + 1) % this.count;
    const t = f - Math.floor(f);
    let tx = this.txs[i0]! + (this.txs[i1]! - this.txs[i0]!) * t;
    let tz = this.tzs[i0]! + (this.tzs[i1]! - this.tzs[i0]!) * t;
    const len = Math.hypot(tx, tz) || 1;
    tx /= len;
    tz /= len;
    return {
      x: this.xs[i0]! + (this.xs[i1]! - this.xs[i0]!) * t,
      z: this.zs[i0]! + (this.zs[i1]! - this.zs[i0]!) * t,
      tx,
      tz,
      heading: Math.atan2(tx, tz),
    };
  }

  /** Position monde à partir de s et du décalage latéral (+ = droite du pilote). */
  worldAt(s: number, lateral = 0): { x: number; z: number; heading: number } {
    const p = this.sample(s);
    const rx = p.tz;
    const rz = -p.tx;
    return { x: p.x + rx * lateral, z: p.z + rz * lateral, heading: p.heading };
  }

  /** Projection d'un point monde sur la piste (s le plus proche, latéral signé). */
  project(x: number, z: number): TrackProjection {
    const n = this.count;
    const xs = this.xs;
    const zs = this.zs;
    let best = 0;
    let bestD = Infinity;
    for (let i = 0; i < n; i++) {
      const dx = x - xs[i]!;
      const dz = z - zs[i]!;
      const d = dx * dx + dz * dz;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    const tx = this.txs[best]!;
    const tz = this.tzs[best]!;
    const dx = x - xs[best]!;
    const dz = z - zs[best]!;
    const along = dx * tx + dz * tz;
    const s = wrapS(best * this.step + along, this.length);
    const lateral = dx * tz - dz * tx; // dot((dx,dz), right=(tz,-tx))
    return { s, lateral, heading: Math.atan2(tx, tz), x: xs[best]!, z: zs[best]! };
  }

  /** Zone de raccourci sableux (plus large, hors-piste) autour de 0.54–0.66 L. */
  isShortcutZone(s: number): boolean {
    const frac = wrapS(s, this.length) / this.length;
    return frac > 0.54 && frac < 0.66;
  }

  /** Limite latérale franchissable (murs invisibles) à la distance s. */
  corridorLimit(s: number): number {
    return this.halfWidth + (this.isShortcutZone(s) ? 21 : 9);
  }

  private makeRamp(): { s: number; x: number; z: number; rotY: number } {
    const w = this.worldAt(this.rampS, 0);
    return { s: this.rampS, x: w.x, z: w.z, rotY: w.heading - Math.PI / 2 };
  }

  private makeBoostPads(): BoostPadDef[] {
    const defs = [
      { frac: 0.06, lateral: 0 },
      { frac: 0.32, lateral: 1.6 },
      { frac: 0.7, lateral: -1.6 },
    ];
    return defs.map((d) => {
      const s = d.frac * this.length;
      const w = this.worldAt(s, d.lateral);
      return {
        s,
        lateral: d.lateral,
        x: w.x,
        z: w.z,
        rotY: w.heading + Math.PI, // le modèle pointe vers -Z en glTF
        halfLength: 2.6,
        halfWidth: 1.7,
      };
    });
  }

  private makeItemBoxes(): ItemBoxDef[] {
    const defs: ItemBoxDef[] = [];
    let id = 0;
    for (const frac of [0.12, 0.38, 0.72]) {
      for (const lateral of [-2.1, 2.1]) {
        const s = frac * this.length;
        const w = this.worldAt(s, lateral);
        defs.push({ id: id++, s, lateral, x: w.x, z: w.z });
      }
    }
    return defs;
  }

  private makeCoins(): CoinDef[] {
    const defs: CoinDef[] = [];
    let id = 0;
    const row = (frac: number, lateral: number, count: number, spacing = 2.2) => {
      for (let i = 0; i < count; i++) {
        const s = frac * this.length + i * spacing;
        const w = this.worldAt(s, lateral);
        defs.push({ id: id++, s: wrapS(s, this.length), lateral, x: w.x, z: w.z });
      }
    };
    row(0.045, -1.8, 5);
    row(0.16, 1.8, 6);
    row(0.24, -1.2, 4);
    row(0.405, 0, 4, 2.0);
    row(0.515, 2.0, 5);
    row(0.62, -2.0, 6);
    row(0.78, 1.5, 6);
    row(0.88, -1.5, 5);
    row(0.955, 0, 5);
    return defs;
  }

  private makeDecoration(): DecorationDef {
    const palm: DecorationDef['palm'] = [];
    const barrels: DecorationDef['barrels'] = [];
    const arches: DecorationDef['arches'] = [];
    const obstacles: ObstacleDef[] = [];
    const L = this.length;

    // Palmiers autour du circuit (hors piste) — version allégée pour le rendu
    for (let i = 0; i < 12; i++) {
      const frac = (i + 0.35) / 12;
      // évite de planter un palmier sur la rampe ou dans la zone raccourci
      if (frac > 0.53 && frac < 0.67) continue;
      const s = frac * L;
      const side = i % 2 === 0 ? 1 : -1;
      const lateral = side * (this.halfWidth + 4.4 + ((i * 7) % 5) * 1.15);
      const w = this.worldAt(s, lateral);
      const scale = 1.15 + ((i * 13) % 7) * 0.12;
      palm.push({ x: w.x, z: w.z, rotY: i * 1.7, scale });
      obstacles.push({ x: w.x, z: w.z, radius: 0.55 * scale });
    }
    // quelques palmiers décoratifs au large (infield / plage)
    for (const [x, z] of [
      [-20, 90],
      [40, 96],
      [160, 20],
      [-150, -20],
    ] as [number, number][]) {
      palm.push({ x, z, rotY: x * 0.1, scale: 1.4 });
    }

    // Barils : encadrent le raccourci sableux + 2 au bord de piste
    const barrelDefs: [number, number][] = [
      [0.555, this.halfWidth + 4.2],
      [0.575, -(this.halfWidth + 5.2)],
      [0.595, this.halfWidth + 5.6],
      [0.615, -(this.halfWidth + 4.4)],
      [0.635, this.halfWidth + 4.6],
      [0.645, -(this.halfWidth + 5.8)],
      [0.2, this.halfWidth + 3.2],
      [0.8, -(this.halfWidth + 3.2)],
    ];
    for (const [frac, lateral] of barrelDefs) {
      const w = this.worldAt(frac * L, lateral);
      const scale = 1.15;
      barrels.push({ x: w.x, z: w.z, rotY: frac * 9, scale });
      obstacles.push({ x: w.x, z: w.z, radius: 0.55 * scale });
    }

    // Arches : départ (s=0) + 3 checkpoints
    for (let i = 0; i < 4; i++) {
      const s = this.checkpointS[i]!;
      const w = this.worldAt(s, 0);
      arches.push({ s, x: w.x, z: w.z, rotY: w.heading, start: i === 0 });
    }

    return { palm, barrels, arches, obstacles };
  }
}
