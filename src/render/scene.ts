import { Application, Assets, Container, Graphics, Point, Sprite, isWebGPUSupported } from 'pixi.js';
import {
  Container3D,
  CubeGeometry,
  CylinderGeometry,
  DirectionalLight,
  Geometry3D,
  Material3D,
  Mesh3D,
  Model3D,
  PlaneGeometry,
  SphereGeometry,
  Vector3,
  View3D,
} from '@pixi/3d';
import type { Scene3DSource } from '@pixi/3d';
import type { Phase, RaceEvent, Settings } from '../core/types';
import { TUNING } from '../core/tuning';
import { KART_COLORS, type Race } from '../game/race';
import { Track } from '../game/track';

export interface GameScene {
  app: Application;
  rendererName: string;
  readonly fps: number;
  setRace(race: Race | null): void;
  update(dt: number, race: Race | null, settings: Settings, phase: Phase): void;
  applyEvents(events: RaceEvent[], race: Race | null, reduceMotion: boolean): void;
  setQuality(low: boolean): void;
  readonly lowQuality: boolean;
}

interface Particle {
  sprite: Sprite;
  x: number;
  y: number;
  z: number;
  vx: number;
  vy: number;
  vz: number;
  life: number;
  maxLife: number;
  size: number;
  gravity: number;
}

interface KartNode {
  root: Container3D;
  model: Model3D | null;
  tintApplied: number | null;
}

function ribbonGeometry(track: Track, centerLat: number, width: number, y: number): Geometry3D {
  const n = track.count;
  const positions = new Float32Array(n * 2 * 3);
  const normals = new Float32Array(n * 2 * 3);
  const indices = new Uint32Array(n * 6);
  for (let i = 0; i < n; i++) {
    const p = track.sample(i * track.step);
    const rx = p.tz;
    const rz = -p.tx;
    const lx = p.x + rx * (centerLat - width / 2);
    const lz = p.z + rz * (centerLat - width / 2);
    const rxp = p.x + rx * (centerLat + width / 2);
    const rzp = p.z + rz * (centerLat + width / 2);
    const o = i * 6;
    positions.set([lx, y, lz, rxp, y, rzp], o);
    normals.set([0, 1, 0, 0, 1, 0], o);
    const a = i * 2;
    const b = a + 1;
    const c = ((i + 1) % n) * 2;
    const d = c + 1;
    const io = i * 6;
    indices.set([a, c, b, b, c, d], io);
  }
  return new Geometry3D({ positions, normals, indices });
}

function wrapAngle(a: number): number {
  while (a > Math.PI) a -= Math.PI * 2;
  while (a < -Math.PI) a += Math.PI * 2;
  return a;
}

function isSoftwareRenderer(): boolean {
  try {
    const c = document.createElement('canvas');
    const gl = (c.getContext('webgl2') || c.getContext('webgl')) as WebGLRenderingContext | null;
    if (!gl) return true;
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    const name = ext ? String(gl.getParameter(ext.UNMASKED_RENDERER_WEBGL)) : String(gl.getParameter(gl.RENDERER));
    gl.getExtension('WEBGL_lose_context')?.loseContext();
    return /swiftshader|llvmpipe|software|basic render/i.test(name);
  } catch {
    return false;
  }
}

export async function createGameScene(container: HTMLElement): Promise<GameScene> {
  const softwareRenderer = isSoftwareRenderer();
  // --- Renderer PixiJS : WebGPU si réellement dispo, sinon WebGL2 ---
  let preference: 'webgpu' | 'webgl' = 'webgl';
  if (!softwareRenderer) {
    try {
      if (await isWebGPUSupported()) preference = 'webgpu';
    } catch {
      preference = 'webgl';
    }
  }
  const initOpts = {
    resizeTo: window,
    background: '#8fd3ff',
    antialias: !softwareRenderer,
    resolution: softwareRenderer ? 0.5 : Math.min(window.devicePixelRatio || 1, 2),
    autoDensity: true,
    preference,
  } as const;
  let app = new Application();
  try {
    await app.init(initOpts);
  } catch {
    // WebGPU présent mais inutilisable : repli WebGL2
    app = new Application();
    await app.init({ ...initOpts, preference: 'webgl' });
  }
  container.appendChild(app.canvas);
  app.canvas.style.display = 'block';
  app.canvas.style.width = '100%';
  app.canvas.style.height = '100%';
  app.canvas.setAttribute('aria-label', 'Vue 3D de la course Dune Rush');
  const rendererName = preference === 'webgpu' && app.renderer.name !== 'webgl' ? 'webgpu' : 'webgl';

  // --- Vue 3D (ombres désactivées : scène légère, 60 fps privilégié) ---
  let lowQuality = softwareRenderer;
  const view = new View3D({
    autoResize: true,
    shadowQuality: 'low',
    toneMapping: 'aces',
    environment: { skyColor: 0xbfe6ff, groundColor: 0xd9b884, intensity: 0.9 },
  });
  app.stage.addChild(view);
  view.camera.fov = TUNING.cameraFov;
  view.camera.near = 0.1;
  view.camera.far = 700;

  const world = new Container3D();
  view.root.addChild(world);

  const sun = new DirectionalLight({ color: 0xfff3dc, intensity: 2.4, castShadow: false });
  sun.position.set(-30, 60, 20);
  sun.lookAt({ x: 0, y: 0, z: 0 });
  view.root.addChild(sun);

  const track = new Track();

  // --- Sol : océan + île de sable + rubans de piste ---
  const oceanMat = new Material3D({ baseColor: 0x2aa7d6, roughness: 0.25, metallic: 0.1 });
  const ocean = new Mesh3D({
    geometry: new PlaneGeometry({ width: 1200, height: 1200 }),
    material: oceanMat,
    castShadow: false,
    receiveShadow: false,
  });
  ocean.rotation.x = -Math.PI / 2;
  ocean.position.y = -0.08;
  world.addChild(ocean);

  const sandMat = new Material3D({ baseColor: 0xf1d29a, roughness: 0.95, metallic: 0 });
  const island = new Mesh3D({
    geometry: new PlaneGeometry({ width: 340, height: 230 }),
    material: sandMat,
    castShadow: false,
    receiveShadow: false,
  });
  island.rotation.x = -Math.PI / 2;
  island.position.set(5, 0, 5);
  world.addChild(island);

  const roadMat = new Material3D({ baseColor: 0xc59a6d, roughness: 0.9, metallic: 0 });
  const road = new Mesh3D({ geometry: ribbonGeometry(track, 0, track.halfWidth * 2, 0.05), material: roadMat, castShadow: false, receiveShadow: false });
  world.addChild(road);

  const lineMat = new Material3D({ baseColor: 0xfff1cf, roughness: 0.6, metallic: 0 });
  const edgeL = new Mesh3D({ geometry: ribbonGeometry(track, -(track.halfWidth - 0.18), 0.36, 0.065), material: lineMat, castShadow: false, receiveShadow: false });
  const edgeR = new Mesh3D({ geometry: ribbonGeometry(track, track.halfWidth - 0.18, 0.36, 0.065), material: lineMat, castShadow: false, receiveShadow: false });
  world.addChild(edgeL, edgeR);

  // Ligne de départ blanche
  const startLine = new Mesh3D({
    geometry: new CubeGeometry({ width: track.halfWidth * 2, height: 0.04, depth: 1.4 }),
    material: new Material3D({ baseColor: 0xfaf7ee, roughness: 0.6 }),
    castShadow: false,
    receiveShadow: false,
  });
  const startWorld = track.worldAt(0, 0);
  startLine.position.set(startWorld.x, 0.075, startWorld.z);
  startLine.rotation.y = startWorld.heading;
  world.addChild(startLine);

  // --- Chargement des GLB Sculta ---
  const assets: Record<string, Scene3DSource | null> = {};
  const modelNames = ['buggy', 'palm_low', 'ramp', 'coin_low', 'item_box', 'boost_pad', 'checkpoint_arch', 'barrel'];
  await Promise.all(
    modelNames.map(async (name) => {
      try {
        assets[name] = await Assets.load<Scene3DSource>(`./models/glb/${name}.glb`);
      } catch (err) {
        console.warn(`[scene] modèle manquant : ${name}`, err);
        assets[name] = null;
      }
    }),
  );

  const addModel = (
    source: Scene3DSource | null,
    opts: { scale?: number; x?: number; y?: number; z?: number; rotY?: number; sx?: number; sy?: number; sz?: number },
  ): Model3D | null => {
    if (!source) return null;
    const model = new Model3D({ source, castShadow: false });
    const sc = opts.scale ?? 1;
    model.scale.set(opts.sx ?? sc, opts.sy ?? sc, opts.sz ?? sc);
    model.position.set(opts.x ?? 0, opts.y ?? 0, opts.z ?? 0);
    model.rotation.y = opts.rotY ?? 0;
    world.addChild(model);
    return model;
  };

  // Décor statique
  for (const p of track.decoration.palm) {
    addModel(assets.palm_low, { scale: p.scale, x: p.x, z: p.z, rotY: p.rotY });
  }
  for (const b of track.decoration.barrels) {
    addModel(assets.barrel, { scale: b.scale, x: b.x, z: b.z, rotY: b.rotY });
  }
  for (const a of track.decoration.arches) {
    addModel(assets.checkpoint_arch, { scale: 1.45, x: a.x, z: a.z, rotY: a.rotY });
  }
  addModel(assets.ramp, { scale: 1.1, x: track.ramp.x, z: track.ramp.z, rotY: track.ramp.rotY });
  for (const pad of track.boostPads) {
    addModel(assets.boost_pad, { sx: 1.7, sy: 1, sz: 1.48, x: pad.x, y: 0.07, z: pad.z, rotY: pad.rotY });
  }

  // --- Noeuds dynamiques : boîtes, pièces ---
  const boxNodes: Array<Model3D | null> = [];
  const boxAnchors: { x: number; z: number }[] = [];
  for (const b of track.itemBoxDefs) {
    const node = addModel(assets.item_box, { scale: 1.25, x: b.x, y: 1.55, z: b.z });
    boxNodes.push(node);
    boxAnchors.push({ x: b.x, z: b.z });
  }
  const coinNodes: Array<Model3D | null> = [];
  const coinAnchors: { x: number; z: number }[] = [];
  for (const c of track.coinDefs) {
    const node = addModel(assets.coin_low, { scale: 0.95, x: c.x, y: 1.05, z: c.z });
    coinNodes.push(node);
    coinAnchors.push({ x: c.x, z: c.z });
  }

  // --- Karts (5 slots course + 1 aperçu menu) ---
  const kartNodes: KartNode[] = [];
  for (let i = 0; i < 6; i++) {
    const root = new Container3D();
    world.addChild(root);
    let model: Model3D | null = null;
    if (assets.buggy) {
      model = new Model3D({ source: assets.buggy, castShadow: false });
      model.rotation.y = Math.PI; // GLB Sculta : avant -Z -> +Z attendu par le wrapper
      model.scale.set(TUNING.cpuKartScale, TUNING.cpuKartScale, TUNING.cpuKartScale);
      root.addChild(model);
    }
    root.visible = false;
    kartNodes.push({ root, model, tintApplied: null });
  }

  function applyTint(node: KartNode, colorIndex: number): void {
    if (!node.model || node.tintApplied === colorIndex) return;
    const main = KART_COLORS[colorIndex] ?? 0x0f7f86;
    const accent = colorIndex === 0 ? 0xf26b2e : 0xffe7c2;
    try {
      node.model.materials = (mat) => {
        const label = (mat as unknown as { label?: string }).label;
        if (label === 'buggy_paint_teal') return mat.clone({ baseColor: main });
        if (label === 'buggy_paint_coral') return mat.clone({ baseColor: accent });
        return mat;
      };
      node.tintApplied = colorIndex;
    } catch {
      node.tintApplied = colorIndex;
    }
  }

  // --- Effets dynamiques : balles, huiles ---
  const ballMat = new Material3D({ baseColor: 0xff5a4a, roughness: 0.35, emissive: { color: 0xff8a3a, strength: 0.35 } });
  const ballNodes: Mesh3D[] = [];
  for (let i = 0; i < 4; i++) {
    const m = new Mesh3D({ geometry: new SphereGeometry({ radius: 0.45, widthSegments: 14, heightSegments: 8 }), material: ballMat, castShadow: false });
    m.visible = false;
    world.addChild(m);
    ballNodes.push(m);
  }
  const oilMat = new Material3D({ baseColor: 0x18121f, roughness: 0.2, metallic: 0.2, alphaMode: 'blend', alpha: 0.88 });
  const oilGeo = new CylinderGeometry({ radiusTop: 1.35, radiusBottom: 1.5, height: 0.05, radialSegments: 18 });
  const oilNodes: Mesh3D[] = [];
  for (let i = 0; i < 4; i++) {
    const m = new Mesh3D({ geometry: oilGeo, material: oilMat, castShadow: false, receiveShadow: false });
    m.visible = false;
    world.addChild(m);
    oilNodes.push(m);
  }

  // --- Particules 2D projetées depuis le monde ---
  const particleLayer = new Container();
  app.stage.addChild(particleLayer);
  const circle = new Graphics().circle(0, 0, 10).fill(0xffffff);
  const particleTex = app.renderer.generateTexture(circle);
  circle.destroy();
  const particles: Particle[] = [];
  for (let i = 0; i < 90; i++) {
    const sprite = new Sprite(particleTex);
    sprite.anchor.set(0.5);
    sprite.visible = false;
    particleLayer.addChild(sprite);
    particles.push({ sprite, x: 0, y: 0, z: 0, vx: 0, vy: 0, vz: 0, life: 0, maxLife: 1, size: 0.5, gravity: 0 });
  }
  const anchorVec = new Vector3();
  const screenPoint = new Point();

  function spawnParticle(x: number, y: number, z: number, color: number, count: number, speed: number, size = 0.55, gravity = 2.5): void {
    let spawned = 0;
    for (const p of particles) {
      if (p.life > 0) continue;
      const a = Math.random() * Math.PI * 2;
      const up = Math.random() * speed * 0.45 + speed * 0.15;
      p.x = x + (Math.random() - 0.5) * 0.5;
      p.y = y;
      p.z = z + (Math.random() - 0.5) * 0.5;
      p.vx = Math.cos(a) * speed * (0.4 + Math.random() * 0.6);
      p.vz = Math.sin(a) * speed * (0.4 + Math.random() * 0.6);
      p.vy = up;
      p.life = 0.35 + Math.random() * 0.35;
      p.maxLife = p.life;
      p.size = size * (0.6 + Math.random() * 0.6);
      p.gravity = gravity;
      p.sprite.tint = color;
      p.sprite.visible = true;
      if (++spawned >= count) break;
    }
  }

  // --- Brouillard / ciel : simple couleur de fond Pixi (#8fd3ff) ---
  let elapsed = 0;
  let attractTime = 0;
  let shake = 0;
  let previewShown = true;
  const camPos = new Vector3(0, 5, -10);
  let camInit = false;
  let lastRace: Race | null = null;

  const previewNode = kartNodes[5]!;

  function setRace(race: Race | null): void {
    lastRace = race;
    if (!race) {
      previewShown = true;
      previewNode.root.visible = assets.buggy !== null;
      for (let i = 0; i < 5; i++) kartNodes[i]!.root.visible = false;
      for (const n of boxNodes) if (n) n.visible = false;
      for (const n of coinNodes) if (n) n.visible = false;
      for (const n of ballNodes) n.visible = false;
      for (const n of oilNodes) n.visible = false;
      return;
    }
    previewShown = false;
    previewNode.root.visible = false;
    for (let i = 0; i < 5; i++) {
      const k = race.karts[i];
      const node = kartNodes[i]!;
      if (!k) {
        node.root.visible = false;
        continue;
      }
      node.root.visible = assets.buggy !== null;
      applyTint(node, k.colorIndex);
    }
    for (const n of boxNodes) if (n) n.visible = true;
    for (const n of coinNodes) if (n) n.visible = true;
    camInit = false;
  }

  // Position initiale de l'aperçu (sur la ligne de départ)
  {
    const grid = track.worldAt(track.length - 10, 0);
    previewNode.root.position.set(grid.x, 0, grid.z);
    previewNode.root.rotation.y = grid.heading;
    previewNode.root.visible = assets.buggy !== null;
  }
  for (const n of boxNodes) if (n) n.visible = false;
  for (const n of coinNodes) if (n) n.visible = false;

  function syncDynamic(race: Race, dt: number): void {
    // Boîtes
    for (let i = 0; i < boxNodes.length; i++) {
      const node = boxNodes[i];
      const box = race.boxes[i];
      if (!node || !box) continue;
      node.visible = box.active;
      if (box.active) {
        node.position.set(box.x, 1.55 + Math.sin(elapsed * 2 + i) * 0.22, box.z);
        node.rotation.y += dt * 1.3;
      }
    }
    // Pièces
    for (let i = 0; i < coinNodes.length; i++) {
      const node = coinNodes[i];
      const coin = race.coins[i];
      if (!node || !coin) continue;
      node.visible = coin.active;
      if (coin.active) {
        node.position.set(coin.x, 1.05 + Math.sin(elapsed * 3 + i * 0.7) * 0.1, coin.z);
        node.rotation.y += dt * 3.2;
      }
    }
    // Balles
    for (let i = 0; i < ballNodes.length; i++) {
      const mesh = ballNodes[i]!;
      const p = race.projectiles[i];
      if (!p) {
        mesh.visible = false;
        continue;
      }
      mesh.visible = true;
      mesh.position.set(p.x, p.y + Math.sin(elapsed * 12 + p.id) * 0.12, p.z);
      mesh.rotation.y += dt * 8;
    }
    // Huiles
    for (let i = 0; i < oilNodes.length; i++) {
      const mesh = oilNodes[i]!;
      const o = race.oils[i];
      if (!o) {
        mesh.visible = false;
        continue;
      }
      mesh.visible = true;
      mesh.position.set(o.x, 0.1, o.z);
      const s = 1 + Math.sin(elapsed * 3 + o.id) * 0.06;
      mesh.scale.set(s, 1, s);
    }
  }

  function updateParticles(dt: number): void {
    for (const p of particles) {
      if (p.life <= 0) continue;
      p.life -= dt;
      if (p.life <= 0) {
        p.sprite.visible = false;
        continue;
      }
      p.vy -= p.gravity * dt;
      p.x += p.vx * dt;
      p.y = Math.max(0.05, p.y + p.vy * dt);
      p.z += p.vz * dt;
      anchorVec.set(p.x, p.y, p.z);
      const sp = view.worldToScreen(anchorVec, screenPoint);
      if (!sp) {
        p.sprite.visible = false;
        continue;
      }
      const f = p.life / p.maxLife;
      p.sprite.visible = true;
      p.sprite.position.set(sp.x, sp.y);
      p.sprite.scale.set(0.06 * p.size * (0.5 + f), 0.06 * p.size * (0.5 + f));
      p.sprite.alpha = Math.min(1, f * 1.6) * 0.75;
    }
  }

  function updateCamera(dt: number, race: Race | null, settings: Settings, phase: Phase): void {
    const cam = view.camera;
    if (!race || phase === 'title' || phase === 'select') {
      attractTime += dt;
      const c = track.worldAt(0, 0);
      const ang = attractTime * 0.22 + 2.2;
      cam.fov = 52;
      cam.position.set(c.x + Math.sin(ang) * 15, 5.4, c.z + Math.cos(ang) * 15);
      cam.lookAt({ x: c.x, y: 1.4, z: c.z });
      return;
    }
    const p = race.player;
    const fx = Math.sin(p.heading);
    const fz = Math.cos(p.heading);
    const dist = TUNING.cameraDistance + (p.boostTime > 0 ? -0.4 : 0);
    const dx = p.x - fx * dist;
    const dy = TUNING.cameraHeight + p.y * 0.55;
    const dz = p.z - fz * dist;
    if (!camInit) {
      camPos.set(dx, dy, dz);
      camInit = true;
    }
    const k = 1 - Math.exp(-6.5 * dt);
    camPos.x += (dx - camPos.x) * k;
    camPos.y += (dy - camPos.y) * k;
    camPos.z += (dz - camPos.z) * k;
    shake = Math.max(0, shake - dt * 2.8);
    const amp = settings.reduceMotion || phase === 'paused' ? 0 : shake;
    const sx = amp > 0 ? (Math.random() - 0.5) * amp * 0.5 : 0;
    const sy = amp > 0 ? (Math.random() - 0.5) * amp * 0.4 : 0;
    cam.position.set(camPos.x + sx, camPos.y + sy, camPos.z + sx * 0.6);
    cam.lookAt({ x: p.x + fx * TUNING.cameraLookAhead, y: 1.15 + p.y * 0.5, z: p.z + fz * TUNING.cameraLookAhead });
    const targetFov = TUNING.cameraFov + (p.boostTime > 0 ? TUNING.cameraFovBoost : 0);
    cam.fov += (targetFov - cam.fov) * Math.min(1, dt * 4.5);
  }

  function update(dt: number, race: Race | null, settings: Settings, phase: Phase): void {
    elapsed += dt;
    // Karts
    if (race) {
      for (let i = 0; i < race.karts.length; i++) {
        const k = race.karts[i]!;
        const node = kartNodes[i];
        if (!node) continue;
        node.root.visible = assets.buggy !== null;
        node.root.position.set(k.x, k.y, k.z);
        node.root.rotation.y = k.heading + k.driftVisual;
        // émission continue de particules
        if (!settings.reduceMotion && phase !== 'paused') {
          if (k.drifting && Math.abs(k.speed) > 10) {
            const bx = k.x - Math.sin(k.heading) * 1.2;
            const bz = k.z - Math.cos(k.heading) * 1.2;
            if (Math.random() < 0.7) spawnParticle(bx, 0.2, bz, 0xfff0d0, 1, 1.6, 0.35, 1.2);
          } else if (k.boostTime > 0) {
            const bx = k.x - Math.sin(k.heading) * 1.6;
            const bz = k.z - Math.cos(k.heading) * 1.6;
            if (Math.random() < 0.85) spawnParticle(bx, 0.45, bz, Math.random() < 0.5 ? 0xffb347 : 0x5fe6ff, 1, 1.8, 0.45, 0.4);
          } else if (!k.onRoad && Math.abs(k.speed) > 8 && Math.random() < 0.45) {
            const bx = k.x - Math.sin(k.heading) * 1.2;
            const bz = k.z - Math.cos(k.heading) * 1.2;
            spawnParticle(bx, 0.15, bz, 0xf3dfb2, 1, 1.4, 0.4, 1.5);
          }
        }
      }
      syncDynamic(race, dt);
    } else if (previewShown && previewNode.root.visible) {
      previewNode.root.rotation.y += dt * 0.35;
    }
    updateParticles(dt);
    updateCamera(dt, race, settings, phase);
  }

  function applyEvents(events: RaceEvent[], race: Race | null, reduceMotion: boolean): void {
    if (!race) return;
    for (const ev of events) {
      const k = ev.kartId !== undefined ? race.karts.find((x) => x.id === ev.kartId) : undefined;
      if (ev.type === 'coin' && k && !reduceMotion) spawnParticle(k.x, 1.2, k.z, 0xffd34d, 5, 2.6, 0.4, 1.5);
      else if (ev.type === 'itembox' && k && !reduceMotion) spawnParticle(k.x, 1.3, k.z, 0xff9a3c, 8, 3, 0.5, 1.5);
      else if ((ev.type === 'itemHit' || ev.type === 'oilHit') && k && !reduceMotion) {
        spawnParticle(k.x, 1, k.z, ev.type === 'oilHit' ? 0x3a2d4a : 0xff5a4a, 12, 4, 0.55, 1.5);
        shake = Math.max(shake, 0.5);
      } else if (ev.type === 'jump' && k) shake = Math.max(shake, 0.12);
      else if (ev.type === 'land' && k) {
        shake = Math.max(shake, 0.35);
        if (!reduceMotion) spawnParticle(k.x, 0.15, k.z, 0xf3dfb2, 8, 2.4, 0.5, 1.5);
      } else if (ev.type === 'miniturbo' && k && !reduceMotion) spawnParticle(k.x, 0.5, k.z, 0xffb347, 6, 2.2, 0.4, 0.5);
      else if (ev.type === 'finish' && k && !reduceMotion) {
        for (let i = 0; i < 4; i++) spawnParticle(k.x + (i - 1.5) * 1.2, 1.4, k.z, i % 2 ? 0x5fe6ff : 0xffd34d, 12, 5, 0.6, 2.2);
      }
    }
  }

  function setQuality(low: boolean): void {
    if (low === lowQuality) return;
    lowQuality = low;
    try {
      app.renderer.resolution = low ? 0.75 : Math.min(window.devicePixelRatio || 1, 2);
      app.renderer.resize(window.innerWidth, window.innerHeight);
    } catch {
      // ignoré
    }
  }

  return {
    app,
    rendererName,
    get fps() {
      return app.ticker.FPS;
    },
    setRace,
    update,
    applyEvents,
    setQuality,
    get lowQuality() {
      return lowQuality;
    },
  };
}
