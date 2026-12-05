import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { CROP_MAP, EXTRA_PLOT_POSITIONS, LAND_SLOTS, PALETTE, PETS, PLOT_POSITIONS } from './config';
import type { GameState } from './engine';

export type InteractTarget =
  | { kind: 'plot'; plotId: number }
  | { kind: 'seedShop' }
  | { kind: 'upgrades' }
  | { kind: 'juicer' }
  | { kind: 'cart' }
  | { kind: 'worldStore'; tab: 'store' | 'weather' }
  | { kind: 'trade' };

export interface WorldCallbacks {
  getState: () => GameState;
  getPhase: () => 'title' | 'playing' | 'paused';
  onTick: (dt: number) => void;
  onInteract: (target: InteractTarget) => void;
  onNearbyChange: (target: InteractTarget | null) => void;
}

interface PlotVisual {
  id: number;
  group: THREE.Group;
  soilMesh: THREE.Mesh;
  ringMesh: THREE.Mesh;
  stemMesh: THREE.Mesh;
  bloomGroup: THREE.Group;
  fruitMeshes: THREE.Mesh[];
  auraMesh: THREE.Mesh;
  hitMesh: THREE.Mesh;
}

interface ButterflyActor {
  group: THREE.Group;
  leftWing: THREE.Mesh;
  rightWing: THREE.Mesh;
  center: THREE.Vector3;
  phase: number;
  speed: number;
}

interface ParticleItem {
  active: boolean;
  pos: THREE.Vector3;
  vel: THREE.Vector3;
  life: number;
  maxLife: number;
  color: THREE.Color;
  scale: number;
}

const _vec3A = new THREE.Vector3();
const _vec3B = new THREE.Vector3();
const _mat4 = new THREE.Matrix4();
const _quat = new THREE.Quaternion();
const _scaleVec = new THREE.Vector3();
const _color = new THREE.Color();

function detectSoftwareGl(): boolean {
  try {
    const canvas = document.createElement('canvas');
    const gl = canvas.getContext('webgl2');
    if (!gl) return true;
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    const param = ext ? ext.UNMASKED_RENDERER_WEBGL : gl.RENDERER;
    const gpu = String(gl.getParameter(param));
    gl.getExtension('WEBGL_lose_context')?.loseContext();
    return /SwiftShader|llvmpipe|softpipe|Software|Basic Render/i.test(gpu);
  } catch {
    return true;
  }
}

function createProceduralGrassTexture(renderer: THREE.WebGLRenderer): THREE.CanvasTexture {
  const canvas = document.createElement('canvas');
  canvas.width = 256;
  canvas.height = 256;
  const ctx = canvas.getContext('2d')!;
  ctx.fillStyle = '#57ca6f';
  ctx.fillRect(0, 0, 256, 256);
  for (let i = 0; i < 420; i++) {
    const x = (i * 73) % 256;
    const y = (i * 137) % 256;
    ctx.fillStyle = i % 3 === 0 ? 'rgba(58,150,74,0.48)' : 'rgba(116,228,136,0.34)';
    ctx.fillRect(x, y, 4 + (i % 5), 3 + (i % 4));
  }
  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(6, 6);
  tex.anisotropy = renderer.capabilities.getMaxAnisotropy();
  return tex;
}

export function mountSkyGreenhouseWorld(
  container: HTMLElement,
  callbacks: WorldCallbacks,
): () => void {
  const isSoftwareGl = detectSoftwareGl();

  const renderer = new THREE.WebGLRenderer({
    antialias: !isSoftwareGl,
    powerPreference: 'high-performance',
  });
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 0.96;
  renderer.setPixelRatio(isSoftwareGl ? 1 : Math.min(window.devicePixelRatio, 2));
  renderer.shadowMap.enabled = !isSoftwareGl;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.setSize(container.clientWidth || window.innerWidth, container.clientHeight || window.innerHeight);
  renderer.domElement.style.display = 'block';
  renderer.domElement.style.width = '100%';
  renderer.domElement.style.height = '100%';
  container.appendChild(renderer.domElement);

  const scene = new THREE.Scene();
  scene.background = new THREE.Color('#9dd7f5');
  scene.fog = new THREE.Fog('#a9def7', 68, 185);

  const pmrem = new THREE.PMREMGenerator(renderer);
  scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
  pmrem.dispose();

  const camera = new THREE.PerspectiveCamera(
    50,
    (container.clientWidth || window.innerWidth) / (container.clientHeight || window.innerHeight),
    0.5,
    320,
  );
  camera.position.set(22, 18, 28);

  // Lighting: warm sun key + cool sky hemisphere fill
  const hemi = new THREE.HemisphereLight('#bfe8ff', '#4b8a3a', 0.68);
  scene.add(hemi);

  const sunLight = new THREE.DirectionalLight('#fff0cf', 1.45);
  sunLight.position.set(28, 42, 20);
  if (!isSoftwareGl) {
    sunLight.castShadow = true;
    sunLight.shadow.mapSize.set(1024, 1024);
    sunLight.shadow.camera.near = 5;
    sunLight.shadow.camera.far = 120;
    sunLight.shadow.camera.left = -40;
    sunLight.shadow.camera.right = 40;
    sunLight.shadow.camera.top = 40;
    sunLight.shadow.camera.bottom = -40;
    sunLight.shadow.bias = -0.0005;
  }
  scene.add(sunLight);

  // Shared materials
  const grassTex = createProceduralGrassTexture(renderer);
  const grassMat = new THREE.MeshStandardMaterial({ color: 0xffffff, map: grassTex, roughness: 0.85 });
  const soilMat = new THREE.MeshStandardMaterial({ color: PALETTE.soil, roughness: 0.95 });
  const wateredSoilMat = new THREE.MeshStandardMaterial({ color: PALETTE.soilDark, roughness: 0.55 });
  const woodMat = new THREE.MeshStandardMaterial({ color: PALETTE.wood, roughness: 0.82 });
  const woodDarkMat = new THREE.MeshStandardMaterial({ color: PALETTE.woodDark, roughness: 0.85 });
  const creamMat = new THREE.MeshStandardMaterial({ color: PALETTE.cream, roughness: 0.7 });
  const stoneMat = new THREE.MeshStandardMaterial({ color: PALETTE.stone, roughness: 0.88 });
  const stoneDarkMat = new THREE.MeshStandardMaterial({ color: PALETTE.stoneDark, roughness: 0.9 });
  const leafMat = new THREE.MeshStandardMaterial({ color: PALETTE.leaf, roughness: 0.75 });
  const leafDarkMat = new THREE.MeshStandardMaterial({ color: PALETTE.leafDark, roughness: 0.78 });
  const barkMat = new THREE.MeshStandardMaterial({ color: PALETTE.bark, roughness: 0.92 });
  const cloudMat = new THREE.MeshStandardMaterial({ color: PALETTE.cloud, roughness: 0.9 });
  const blushMat = new THREE.MeshStandardMaterial({ color: PALETTE.blush, roughness: 0.75 });
  const goldMat = new THREE.MeshStandardMaterial({ color: PALETTE.gold, roughness: 0.35, metalness: 0.35 });
  const metalMat = new THREE.MeshStandardMaterial({ color: PALETTE.metal, roughness: 0.38, metalness: 0.65 });
  const glassMat = new THREE.MeshPhysicalMaterial({
    color: PALETTE.glass,
    roughness: 0.12,
    metalness: 0.05,
    transparent: true,
    opacity: isSoftwareGl ? 0.36 : 0.42,
    depthWrite: false,
  });

  const interactables: THREE.Object3D[] = [];
  const interactionAnchors: { target: InteractTarget; pos: THREE.Vector3; radius: number }[] = [];

  const registerInteract = (mesh: THREE.Object3D, target: InteractTarget, pos: THREE.Vector3, radius = 4.2) => {
    mesh.userData.interactTarget = target;
    interactables.push(mesh);
    interactionAnchors.push({ target, pos: pos.clone(), radius });
  };

  // Sun orb high in the sky
  const sunGroup = new THREE.Group();
  const sunCore = new THREE.Mesh(
    new THREE.SphereGeometry(4.2, 16, 16),
    new THREE.MeshBasicMaterial({ color: '#fff3b0' }),
  );
  const sunHalo = new THREE.Mesh(
    new THREE.SphereGeometry(5.8, 16, 16),
    new THREE.MeshBasicMaterial({ color: '#ffe082', transparent: true, opacity: 0.28, depthWrite: false }),
  );
  sunGroup.add(sunCore, sunHalo);
  sunGroup.position.set(42, 48, -32);
  scene.add(sunGroup);

  // Decorative floating sky clouds
  const skyClouds: THREE.Group[] = [];
  const cloudCoords: [number, number, number, number][] = [
    [-46, 22, -26, 1.3],
    [48, 25, -14, 1.1],
    [-38, 19, 34, 1.25],
    [44, 21, 38, 1.0],
    [0, 28, -72, 1.4],
  ];
  for (const [cx, cy, cz, sc] of cloudCoords) {
    const cg = new THREE.Group();
    const c1 = new THREE.Mesh(new THREE.SphereGeometry(3.5, 12, 12), cloudMat);
    const c2 = new THREE.Mesh(new THREE.SphereGeometry(2.7, 12, 12), cloudMat);
    c2.position.set(2.8, -0.4, 0.3);
    const c3 = new THREE.Mesh(new THREE.SphereGeometry(2.4, 12, 12), cloudMat);
    c3.position.set(-2.6, -0.5, -0.2);
    cg.add(c1, c2, c3);
    cg.scale.set(sc, sc * 0.65, sc);
    cg.position.set(cx, cy, cz);
    scene.add(cg);
    skyClouds.push(cg);
  }

  // Helper: composite 4-part tree
  const buildTree = (x: number, y: number, z: number, scale = 1): THREE.Group => {
    const g = new THREE.Group();
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.32, 0.45, 2.8, 8), barkMat);
    trunk.position.y = 1.4;
    trunk.castShadow = !isSoftwareGl;
    const c1 = new THREE.Mesh(new THREE.SphereGeometry(1.55, 12, 12), leafMat);
    c1.position.set(0, 3.4, 0);
    c1.castShadow = !isSoftwareGl;
    const c2 = new THREE.Mesh(new THREE.SphereGeometry(1.15, 10, 10), leafDarkMat);
    c2.position.set(0.95, 2.9, 0.25);
    const c3 = new THREE.Mesh(new THREE.SphereGeometry(1.1, 10, 10), leafMat);
    c3.position.set(-0.9, 3.0, -0.25);
    g.add(trunk, c1, c2, c3);
    g.scale.setScalar(scale);
    g.position.set(x, y, z);
    return g;
  };

  // Helper: composite bush
  const buildBush = (x: number, y: number, z: number, scale = 1): THREE.Group => {
    const g = new THREE.Group();
    const b1 = new THREE.Mesh(new THREE.SphereGeometry(0.75, 10, 10), leafMat);
    b1.position.set(0, 0.5, 0);
    const b2 = new THREE.Mesh(new THREE.SphereGeometry(0.55, 10, 10), leafDarkMat);
    b2.position.set(0.5, 0.4, 0.1);
    const b3 = new THREE.Mesh(new THREE.SphereGeometry(0.5, 10, 10), leafMat);
    b3.position.set(-0.48, 0.38, -0.1);
    g.add(b1, b2, b3);
    g.scale.setScalar(scale);
    g.position.set(x, y, z);
    return g;
  };

  // ── 1. Main Sky Island (centered at 0, 0, 0) ───────────────────────────────
  const islandGroup = new THREE.Group();
  const islandTop = new THREE.Mesh(new THREE.BoxGeometry(52, 2.4, 48), grassMat);
  islandTop.position.set(0, -1.2, 0);
  islandTop.receiveShadow = !isSoftwareGl;
  islandGroup.add(islandTop);

  // Tapered rocky/earth underside so floating sky island looks grounded in 3D
  const islandUnder = new THREE.Mesh(new THREE.ConeGeometry(34, 14, 12), stoneDarkMat);
  islandUnder.rotation.x = Math.PI;
  islandUnder.rotation.y = Math.PI / 8;
  islandUnder.position.set(0, -9.2, 0);
  islandGroup.add(islandUnder);

  // Cloud cushions tucked beneath island
  for (const [ox, oz, rad] of [
    [-16, -14, 6.5],
    [16, -12, 6.0],
    [-14, 14, 6.2],
    [15, 13, 6.8],
  ]) {
    const puff = new THREE.Mesh(new THREE.SphereGeometry(rad, 12, 12), cloudMat);
    puff.scale.set(1.2, 0.55, 1.1);
    puff.position.set(ox, -3.8, oz);
    islandGroup.add(puff);
  }

  // Stone border perimeter
  for (let i = 0; i < 36; i++) {
    const a = (i / 36) * Math.PI * 2;
    const rx = Math.cos(a) * 24.5;
    const rz = Math.sin(a) * 22.5;
    const st = new THREE.Mesh(
      new THREE.BoxGeometry(i % 3 === 0 ? 1.9 : 1.4, 0.75, 1.5),
      i % 2 === 0 ? stoneMat : stoneDarkMat,
    );
    st.position.set(rx, 0.35, rz);
    st.rotation.y = -a;
    islandGroup.add(st);
  }

  // Spawn plaza & path
  const plaza = new THREE.Mesh(new THREE.CylinderGeometry(4.2, 4.4, 0.22, 24), stoneMat);
  plaza.position.set(0, 0.11, 5.5);
  plaza.receiveShadow = !isSoftwareGl;
  islandGroup.add(plaza);

  const plazaPad = new THREE.Mesh(new THREE.CylinderGeometry(2.2, 2.2, 0.28, 20), goldMat);
  plazaPad.position.set(0, 0.14, 5.5);
  islandGroup.add(plazaPad);

  for (const pz of [2.2, 9.2, 12.2, 15.2]) {
    const step = new THREE.Mesh(new THREE.CylinderGeometry(1.1, 1.2, 0.16, 10), stoneDarkMat);
    step.position.set(0, 0.08, pz);
    islandGroup.add(step);
  }

  // Welcome Arch
  const archGroup = new THREE.Group();
  const postL = new THREE.Mesh(new THREE.BoxGeometry(0.45, 3.6, 0.45), woodDarkMat);
  postL.position.set(-2.6, 1.8, 0);
  const postR = new THREE.Mesh(new THREE.BoxGeometry(0.45, 3.6, 0.45), woodDarkMat);
  postR.position.set(2.6, 1.8, 0);
  const archBeam = new THREE.Mesh(new THREE.BoxGeometry(6.2, 0.55, 0.6), woodMat);
  archBeam.position.set(0, 3.7, 0);
  const archSign = new THREE.Mesh(new THREE.BoxGeometry(4.6, 0.9, 0.25), creamMat);
  archSign.position.set(0, 4.35, 0);
  archGroup.add(postL, postR, archBeam, archSign);
  archGroup.position.set(0, 0, 8.2);
  islandGroup.add(archGroup);

  // Island corner trees, bushes, flowers
  for (const [tx, tz, sc] of [
    [-20, -18, 1.15],
    [20, -18, 1.05],
    [-20, 17, 1.1],
    [20, 17, 1.0],
  ]) {
    islandGroup.add(buildTree(tx, 0, tz, sc));
  }
  for (const [bx, bz] of [
    [-15, 11],
    [15, 11],
    [-18, -2],
    [18, -2],
  ]) {
    islandGroup.add(buildBush(bx, 0, bz, 1));
  }
  const flowerPalette = ['#ff8cb4', '#ffe16e', '#ffffff', '#ff9e6d'];
  for (let i = 0; i < 14; i++) {
    const fx = -14 + ((i * 19) % 28);
    const fz = i % 2 === 0 ? 12 + (i % 4) : -17 - (i % 3);
    const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.35, 6), leafDarkMat);
    stem.position.set(fx, 0.18, fz);
    const bloom = new THREE.Mesh(
      new THREE.SphereGeometry(0.18, 8, 8),
      new THREE.MeshStandardMaterial({ color: flowerPalette[i % flowerPalette.length], roughness: 0.6 }),
    );
    bloom.position.set(fx, 0.38, fz);
    islandGroup.add(stem, bloom);
  }
  scene.add(islandGroup);

  // ── 2. Greenhouse Glass Roof & Picket Fence ────────────────────────────────
  const greenhouseGroup = new THREE.Group();
  for (const [px, pz] of [
    [-12.5, -15],
    [12.5, -15],
    [-12.5, 1],
    [12.5, 1],
  ]) {
    const post = new THREE.Mesh(new THREE.BoxGeometry(0.45, 7.2, 0.45), woodDarkMat);
    post.position.set(px, 3.6, pz);
    greenhouseGroup.add(post);
  }
  const ridgeBeam = new THREE.Mesh(new THREE.BoxGeometry(26, 0.45, 0.45), woodMat);
  ridgeBeam.position.set(0, 9.2, -7);
  greenhouseGroup.add(ridgeBeam);

  const roofSlopeL = new THREE.Mesh(new THREE.BoxGeometry(26.5, 0.16, 9.6), glassMat);
  roofSlopeL.position.set(0, 8.1, -11.3);
  roofSlopeL.rotation.x = 0.23;
  const roofSlopeR = new THREE.Mesh(new THREE.BoxGeometry(26.5, 0.16, 9.6), glassMat);
  roofSlopeR.position.set(0, 8.1, -2.7);
  roofSlopeR.rotation.x = -0.23;
  greenhouseGroup.add(roofSlopeL, roofSlopeR);

  // Picket fence along garden perimeter
  for (let x = -12; x <= 12; x += 2.4) {
    const picketBack = new THREE.Mesh(new THREE.BoxGeometry(0.26, 1.05, 0.16), creamMat);
    picketBack.position.set(x, 0.52, -15.2);
    greenhouseGroup.add(picketBack);
    if (Math.abs(x) > 3.5) {
      const picketFront = new THREE.Mesh(new THREE.BoxGeometry(0.26, 1.05, 0.16), creamMat);
      picketFront.position.set(x, 0.52, 1.2);
      greenhouseGroup.add(picketFront);
    }
  }
  scene.add(greenhouseGroup);

  // ── 3. Interactive Garden Plots (6 starter + 2 unlockable extra plots) ──────
  const allPlotPositions = [...PLOT_POSITIONS, ...EXTRA_PLOT_POSITIONS];
  const plotVisuals: PlotVisual[] = [];
  for (let i = 0; i < allPlotPositions.length; i++) {
    const plotId = i + 1;
    const [px, , pz] = allPlotPositions[i];
    const g = new THREE.Group();
    g.position.set(px, 0, pz);
    g.visible = i < PLOT_POSITIONS.length;

    // Planter wood border + soil
    const border = new THREE.Mesh(new THREE.BoxGeometry(4.4, 0.55, 4.4), woodMat);
    border.position.y = 0.27;
    border.castShadow = !isSoftwareGl;
    border.receiveShadow = !isSoftwareGl;

    const soil = new THREE.Mesh(new THREE.BoxGeometry(3.8, 0.62, 3.8), soilMat.clone());
    soil.position.y = 0.31;
    soil.receiveShadow = !isSoftwareGl;

    const ring = new THREE.Mesh(
      new THREE.RingGeometry(2.35, 2.65, 28),
      new THREE.MeshBasicMaterial({ color: '#ffd76e', side: THREE.DoubleSide, transparent: true, opacity: 0 }),
    );
    ring.rotation.x = -Math.PI / 2;
    ring.position.y = 0.06;

    // Plant visual sub-group
    const stem = new THREE.Mesh(
      new THREE.CylinderGeometry(0.14, 0.2, 1.2, 8),
      new THREE.MeshStandardMaterial({ color: '#4ab66a', roughness: 0.7 }),
    );
    stem.position.y = 0.9;
    stem.visible = false;

    const bloomGroup = new THREE.Group();
    bloomGroup.position.y = 1.65;
    bloomGroup.visible = false;

    const fruitMeshes: THREE.Mesh[] = [];
    for (let f = 0; f < 4; f++) {
      const angle = (f / 4) * Math.PI * 2;
      const orb = new THREE.Mesh(
        new THREE.SphereGeometry(f === 0 ? 0.58 : 0.36, 10, 10),
        new THREE.MeshStandardMaterial({ color: '#ffd700', roughness: 0.4 }),
      );
      if (f > 0) {
        orb.position.set(Math.cos(angle) * 0.65, -0.15, Math.sin(angle) * 0.65);
      } else {
        orb.position.set(0, 0.15, 0);
      }
      bloomGroup.add(orb);
      fruitMeshes.push(orb);
    }

    const aura = new THREE.Mesh(
      new THREE.TorusGeometry(1.15, 0.08, 8, 24),
      new THREE.MeshBasicMaterial({ color: '#ffd76e', transparent: true, opacity: 0.85 }),
    );
    aura.rotation.x = Math.PI / 2;
    aura.position.y = 0.95;
    aura.visible = false;

    const hitMesh = new THREE.Mesh(
      new THREE.BoxGeometry(4.6, 2.4, 4.6),
      new THREE.MeshBasicMaterial({ visible: false }),
    );
    hitMesh.position.y = 1.2;

    g.add(border, soil, ring, stem, bloomGroup, aura, hitMesh);
    scene.add(g);

    registerInteract(hitMesh, { kind: 'plot', plotId }, new THREE.Vector3(px, 0, pz), 4.6);
    plotVisuals.push({
      id: plotId,
      group: g,
      soilMesh: soil,
      ringMesh: ring,
      stemMesh: stem,
      bloomGroup,
      fruitMeshes,
      auraMesh: aura,
      hitMesh,
    });
  }

  // ── 4. Seed Stall & Upgrade Stand ──────────────────────────────────────────
  const buildStall = (
    pos: THREE.Vector3,
    stripeColors: string[],
    target: InteractTarget,
  ) => {
    const g = new THREE.Group();
    g.position.copy(pos);
    const base = new THREE.Mesh(new THREE.BoxGeometry(4.6, 0.4, 3.2), stoneMat);
    base.position.y = 0.2;
    const counter = new THREE.Mesh(new THREE.BoxGeometry(3.8, 1.0, 1.5), woodMat);
    counter.position.set(0, 0.9, 0.3);
    const postL = new THREE.Mesh(new THREE.BoxGeometry(0.28, 3.0, 0.28), woodDarkMat);
    postL.position.set(-1.7, 1.7, -0.4);
    const postR = new THREE.Mesh(new THREE.BoxGeometry(0.28, 3.0, 0.28), woodDarkMat);
    postR.position.set(1.7, 1.7, -0.4);
    g.add(base, counter, postL, postR);

    stripeColors.forEach((col, idx) => {
      const w = 4.4 / stripeColors.length;
      const stripe = new THREE.Mesh(
        new THREE.BoxGeometry(w, 0.25, 2.8),
        new THREE.MeshStandardMaterial({ color: col, roughness: 0.65 }),
      );
      stripe.position.set(-2.2 + (idx + 0.5) * w, 3.2, 0.1);
      g.add(stripe);
    });

    const hit = new THREE.Mesh(new THREE.BoxGeometry(4.8, 3.4, 3.4), new THREE.MeshBasicMaterial({ visible: false }));
    hit.position.y = 1.7;
    g.add(hit);
    scene.add(g);
    registerInteract(hit, target, pos, 4.5);
  };

  buildStall(new THREE.Vector3(14.5, 0, 2.5), ['#ff8cb4', '#fff8e7', '#6ee787', '#fff8e7'], { kind: 'seedShop' });
  buildStall(new THREE.Vector3(-14.5, 0, 2.5), ['#69d2ff', '#fff8e7', '#ffd76e', '#fff8e7'], { kind: 'upgrades' });

  // ── 5. Sky Juicer (Mixer) ──────────────────────────────────────────────────
  const juicerPos = new THREE.Vector3(5.5, 0, 11.5);
  const juicerGroup = new THREE.Group();
  juicerGroup.position.copy(juicerPos);
  const jBase = new THREE.Mesh(new THREE.CylinderGeometry(1.6, 1.8, 0.8, 16), stoneMat);
  jBase.position.y = 0.4;
  const jTank = new THREE.Mesh(new THREE.CylinderGeometry(1.1, 1.1, 1.8, 16), glassMat);
  jTank.position.y = 1.7;
  const jCore = new THREE.Mesh(
    new THREE.SphereGeometry(0.55, 12, 12),
    new THREE.MeshStandardMaterial({ color: '#ff82b4', roughness: 0.35 }),
  );
  jCore.position.y = 1.6;
  const juicerGear = new THREE.Mesh(new THREE.TorusGeometry(0.95, 0.16, 8, 12), goldMat);
  juicerGear.rotation.x = Math.PI / 2;
  juicerGear.position.y = 2.75;
  const jHit = new THREE.Mesh(new THREE.BoxGeometry(3.6, 3.2, 3.6), new THREE.MeshBasicMaterial({ visible: false }));
  jHit.position.y = 1.6;
  juicerGroup.add(jBase, jTank, jCore, juicerGear, jHit);
  scene.add(juicerGroup);
  registerInteract(jHit, { kind: 'juicer' }, juicerPos, 4.0);

  // ── 6. Delivery Cart + South Rainbow Bridge + Cloud Market ─────────────────
  const bridgeGroup = new THREE.Group();
  const bridgeDeck = new THREE.Mesh(new THREE.BoxGeometry(9.6, 0.5, 16), stoneMat);
  bridgeDeck.position.set(0, -0.25, 22);
  bridgeGroup.add(bridgeDeck);
  const stripeW = 9.2 / PALETTE.bridge.length;
  PALETTE.bridge.forEach((col, i) => {
    const s = new THREE.Mesh(
      new THREE.BoxGeometry(stripeW, 0.12, 15.4),
      new THREE.MeshStandardMaterial({ color: col, emissive: col, emissiveIntensity: 0.25, roughness: 0.5 }),
    );
    s.position.set(-4.6 + (i + 0.5) * stripeW, 0.06, 22);
    bridgeGroup.add(s);
  });
  scene.add(bridgeGroup);

  const marketPos = new THREE.Vector3(0, 0, 34);
  const marketGroup = new THREE.Group();
  marketGroup.position.copy(marketPos);
  const mPlatform = new THREE.Mesh(new THREE.BoxGeometry(18, 1.8, 13), cloudMat);
  mPlatform.position.y = -0.9;
  const mArchL = new THREE.Mesh(new THREE.BoxGeometry(0.6, 4.2, 0.6), goldMat);
  mArchL.position.set(-4.2, 2.1, -5.2);
  const mArchR = new THREE.Mesh(new THREE.BoxGeometry(0.6, 4.2, 0.6), goldMat);
  mArchR.position.set(4.2, 2.1, -5.2);
  const mArchTop = new THREE.Mesh(new THREE.BoxGeometry(9.6, 0.8, 0.8), blushMat);
  mArchTop.position.set(0, 4.4, -5.2);
  marketGroup.add(mPlatform, mArchL, mArchR, mArchTop);

  for (const sx of [-6.5, 6.5]) {
    const stall = new THREE.Mesh(new THREE.BoxGeometry(3.2, 1.6, 3.6), woodMat);
    stall.position.set(sx, 0.8, 1.2);
    const awning = new THREE.Mesh(new THREE.BoxGeometry(3.8, 0.35, 4.2), blushMat);
    awning.position.set(sx, 2.8, 1.2);
    marketGroup.add(stall, awning);
  }
  scene.add(marketGroup);

  // Delivery Cart (travels from Z=11.5 across bridge to Z=32)
  const cartStart = new THREE.Vector3(-6.2, 0, 11.5);
  const cartGroup = new THREE.Group();
  cartGroup.position.copy(cartStart);
  const cartBed = new THREE.Mesh(new THREE.BoxGeometry(2.6, 0.65, 3.8), woodMat);
  cartBed.position.y = 0.72;
  const cartCanopy = new THREE.Mesh(new THREE.BoxGeometry(2.8, 0.25, 3.8), blushMat);
  cartCanopy.position.y = 2.4;
  cartGroup.add(cartBed, cartCanopy);
  for (const [wx, wz] of [
    [-1.25, -1.3],
    [1.25, -1.3],
    [-1.25, 1.3],
    [1.25, 1.3],
  ]) {
    const post = new THREE.Mesh(new THREE.BoxGeometry(0.16, 1.4, 0.16), woodDarkMat);
    post.position.set(wx * 0.9, 1.65, wz * 0.95);
    const wheel = new THREE.Mesh(new THREE.CylinderGeometry(0.45, 0.45, 0.25, 12), metalMat);
    wheel.rotation.z = Math.PI / 2;
    wheel.position.set(wx, 0.45, wz);
    cartGroup.add(post, wheel);
  }
  const cartCrateMeshes: THREE.Mesh[] = [];
  for (let c = 0; c < 6; c++) {
    const crate = new THREE.Mesh(
      new THREE.BoxGeometry(0.8, 0.65, 0.8),
      new THREE.MeshStandardMaterial({ color: PALETTE.gold, roughness: 0.5 }),
    );
    crate.position.set((c % 2 === 0 ? -0.55 : 0.55), 1.35 + Math.floor(c / 2) * 0.55, -0.8 + (c % 3) * 0.8);
    crate.visible = false;
    cartGroup.add(crate);
    cartCrateMeshes.push(crate);
  }
  const cartHit = new THREE.Mesh(new THREE.BoxGeometry(3.4, 2.8, 4.4), new THREE.MeshBasicMaterial({ visible: false }));
  cartHit.position.y = 1.4;
  cartGroup.add(cartHit);
  scene.add(cartGroup);
  registerInteract(cartHit, { kind: 'cart' }, cartStart, 4.4);

  // ── 7. North Rainbow Lobby Bridge + World Lobby (World Store & Trade Post) ─
  const northBridge = new THREE.Mesh(new THREE.BoxGeometry(7.2, 0.45, 15), stoneMat);
  northBridge.position.set(0, -0.22, -26);
  scene.add(northBridge);
  const nbW = 6.8 / PALETTE.bridge.length;
  PALETTE.bridge.forEach((col, i) => {
    const s = new THREE.Mesh(
      new THREE.BoxGeometry(nbW, 0.1, 14.4),
      new THREE.MeshStandardMaterial({ color: col, roughness: 0.55 }),
    );
    s.position.set(-3.4 + (i + 0.5) * nbW, 0.05, -26);
    scene.add(s);
  });

  const lobbyGroup = new THREE.Group();
  lobbyGroup.position.set(0, 0, -43);
  const lobbyDeck = new THREE.Mesh(new THREE.BoxGeometry(32, 2.2, 22), grassMat);
  lobbyDeck.position.y = -1.1;
  lobbyDeck.receiveShadow = !isSoftwareGl;
  lobbyGroup.add(lobbyDeck);

  // World Store Building (west side of lobby)
  const wsGroup = new THREE.Group();
  wsGroup.position.set(-9, 0, -2);
  const wsBase = new THREE.Mesh(new THREE.BoxGeometry(6.8, 0.5, 4.6), stoneMat);
  wsBase.position.y = 0.25;
  const wsBody = new THREE.Mesh(new THREE.BoxGeometry(6.0, 2.6, 3.6), creamMat);
  wsBody.position.y = 1.7;
  const wsRoof = new THREE.Mesh(new THREE.BoxGeometry(6.8, 0.5, 4.4), blushMat);
  wsRoof.position.y = 3.2;
  const wsHit = new THREE.Mesh(new THREE.BoxGeometry(7.2, 3.8, 5.0), new THREE.MeshBasicMaterial({ visible: false }));
  wsHit.position.y = 1.8;
  wsGroup.add(wsBase, wsBody, wsRoof, wsHit);
  lobbyGroup.add(wsGroup);
  registerInteract(wsHit, { kind: 'worldStore', tab: 'store' }, new THREE.Vector3(-9, 0, -45), 5.2);

  // Trade Post (east side of lobby)
  const tpGroup = new THREE.Group();
  tpGroup.position.set(9, 0, -2);
  const tpBase = new THREE.Mesh(new THREE.BoxGeometry(4.4, 0.45, 4.4), stoneMat);
  tpBase.position.y = 0.22;
  const tpPillarL = new THREE.Mesh(new THREE.BoxGeometry(0.65, 2.0, 0.65), woodMat);
  tpPillarL.position.set(-1.3, 1.2, 0);
  const tpPillarR = new THREE.Mesh(new THREE.BoxGeometry(0.65, 2.0, 0.65), woodMat);
  tpPillarR.position.set(1.3, 1.2, 0);
  const tpRoof = new THREE.Mesh(new THREE.BoxGeometry(4.8, 0.4, 3.2), blushMat);
  tpRoof.position.y = 2.6;
  const tpHit = new THREE.Mesh(new THREE.BoxGeometry(5.0, 3.2, 5.0), new THREE.MeshBasicMaterial({ visible: false }));
  tpHit.position.y = 1.5;
  tpGroup.add(tpBase, tpPillarL, tpPillarR, tpRoof, tpHit);
  lobbyGroup.add(tpGroup);
  registerInteract(tpHit, { kind: 'trade' }, new THREE.Vector3(9, 0, -45), 5.2);

  lobbyGroup.add(buildTree(-13, 0, 6, 0.95));
  lobbyGroup.add(buildTree(13, 0, 6, 0.95));
  scene.add(lobbyGroup);

  // ── 8. Expandable Land Regions (built dynamically when unlocked) ───────────
  const builtLandGroups: Record<string, THREE.Group> = {};
  const ensureLandRegion = (slotId: string) => {
    if (builtLandGroups[slotId]) return;
    const slot = LAND_SLOTS.find((l) => l.id === slotId);
    if (!slot) return;
    const g = new THREE.Group();
    const [cx, cy, cz] = slot.center;
    const [sx, sy, sz] = slot.size;
    const plat = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), grassMat);
    plat.position.set(cx, cy - sy / 2, cz);
    plat.receiveShadow = !isSoftwareGl;
    g.add(plat);
    g.add(buildTree(cx - sx * 0.28, 0, cz - sz * 0.28, 1.0));
    g.add(buildTree(cx + sx * 0.28, 0, cz + sz * 0.28, 0.95));
    g.add(buildBush(cx + sx * 0.2, 0, cz - sz * 0.2, 1.0));

    // Connecting bridge anchored from island/market outer edge (matches fixed LandManager.server.luau!)
    const startVec =
      slotId === 'south1'
        ? new THREE.Vector3(0, 0, 39)
        : slotId === 'far_east'
          ? new THREE.Vector3(46, 0, 0)
          : new THREE.Vector3(cx, 0, cz).normalize().multiplyScalar(23);
    const endVec = new THREE.Vector3(cx, 0, cz);
    const mid = startVec.clone().add(endVec).multiplyScalar(0.5);
    const len = startVec.distanceTo(endVec);
    const bridge = new THREE.Mesh(new THREE.BoxGeometry(3.2, 0.25, Math.max(2, len)), stoneMat);
    bridge.position.set(mid.x, -0.05, mid.z);
    bridge.lookAt(endVec.x, -0.05, endVec.z);
    g.add(bridge);

    scene.add(g);
    builtLandGroups[slotId] = g;
  };

  // ── 9. Player Gardener, Co-Op Partner Maya & Flying Pet ────────────────────
  const buildCharacter = (shirtColor: string, hatColor: string): THREE.Group => {
    const g = new THREE.Group();
    const shadow = new THREE.Mesh(
      new THREE.CircleGeometry(0.65, 16),
      new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.3, depthWrite: false }),
    );
    shadow.rotation.x = -Math.PI / 2;
    shadow.position.y = 0.02;
    const torso = new THREE.Mesh(
      new THREE.CapsuleGeometry(0.36, 0.55, 6, 10),
      new THREE.MeshStandardMaterial({ color: shirtColor, roughness: 0.7 }),
    );
    torso.position.y = 0.82;
    torso.castShadow = !isSoftwareGl;
    const head = new THREE.Mesh(
      new THREE.SphereGeometry(0.34, 12, 12),
      new THREE.MeshStandardMaterial({ color: '#ffd9b3', roughness: 0.65 }),
    );
    head.position.y = 1.56;
    const brim = new THREE.Mesh(
      new THREE.CylinderGeometry(0.55, 0.55, 0.08, 14),
      new THREE.MeshStandardMaterial({ color: hatColor, roughness: 0.75 }),
    );
    brim.position.y = 1.82;
    const crown = new THREE.Mesh(
      new THREE.CylinderGeometry(0.32, 0.36, 0.28, 12),
      new THREE.MeshStandardMaterial({ color: hatColor, roughness: 0.75 }),
    );
    crown.position.y = 1.98;
    g.add(shadow, torso, head, brim, crown);
    return g;
  };

  const playerMesh = buildCharacter('#5cc66f', '#ffe082');
  playerMesh.position.set(0, 0, 5.5);
  scene.add(playerMesh);

  const mayaMesh = buildCharacter('#ff82b4', '#fff8e7');
  mayaMesh.position.set(9, 0, -40);
  scene.add(mayaMesh);

  // Flying companion pet group
  const petGroup = new THREE.Group();
  const petBody = new THREE.Mesh(
    new THREE.SphereGeometry(0.42, 12, 12),
    new THREE.MeshStandardMaterial({ color: '#dc96f0', roughness: 0.45 }),
  );
  const petWingL = new THREE.Mesh(
    new THREE.BoxGeometry(0.9, 0.08, 0.48),
    new THREE.MeshStandardMaterial({ color: '#aa6ed2', roughness: 0.5 }),
  );
  petWingL.position.set(-0.62, 0.1, 0);
  const petWingR = new THREE.Mesh(
    new THREE.BoxGeometry(0.9, 0.08, 0.48),
    new THREE.MeshStandardMaterial({ color: '#aa6ed2', roughness: 0.5 }),
  );
  petWingR.position.set(0.62, 0.1, 0);
  petGroup.add(petBody, petWingL, petWingR);
  petGroup.visible = false;
  scene.add(petGroup);
  let lastPetKey: string | null = null;

  // ── 10. Ambient Butterflies ────────────────────────────────────────────────
  const butterflies: ButterflyActor[] = [];
  const bfColors = ['#ff82b4', '#ffe578', '#69d2ff', '#c891ff'];
  for (let i = 0; i < 6; i++) {
    const bf = new THREE.Group();
    const wMat = new THREE.MeshStandardMaterial({ color: bfColors[i % bfColors.length], roughness: 0.4 });
    const lw = new THREE.Mesh(new THREE.BoxGeometry(0.26, 0.03, 0.34), wMat);
    lw.position.x = -0.14;
    const rw = new THREE.Mesh(new THREE.BoxGeometry(0.26, 0.03, 0.34), wMat);
    rw.position.x = 0.14;
    bf.add(lw, rw);
    scene.add(bf);
    butterflies.push({
      group: bf,
      leftWing: lw,
      rightWing: rw,
      center: new THREE.Vector3(-8 + (i % 3) * 8, 2.2, -10 + Math.floor(i / 3) * 8),
      phase: i * 1.1,
      speed: 0.65 + (i % 3) * 0.2,
    });
  }

  // ── 11. Pooled InstancedMesh Particle System (Weather + Fireworks) ─────────
  const PARTICLE_CAP = 120;
  const particlePool: ParticleItem[] = Array.from({ length: PARTICLE_CAP }, () => ({
    active: false,
    pos: new THREE.Vector3(),
    vel: new THREE.Vector3(),
    life: 0,
    maxLife: 1,
    color: new THREE.Color('#ffffff'),
    scale: 0.2,
  }));
  const particleMesh = new THREE.InstancedMesh(
    new THREE.SphereGeometry(0.24, 6, 6),
    new THREE.MeshBasicMaterial({ color: '#ffffff' }),
    PARTICLE_CAP,
  );
  particleMesh.frustumCulled = false;
  particleMesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  scene.add(particleMesh);
  let lastFireworksAt = -99;

  const spawnParticle = (
    x: number,
    y: number,
    z: number,
    vx: number,
    vy: number,
    vz: number,
    colorHex: string,
    maxLife: number,
    scale: number,
  ) => {
    const slot = particlePool.find((p) => !p.active);
    if (!slot) return;
    slot.active = true;
    slot.pos.set(x, y, z);
    slot.vel.set(vx, vy, vz);
    slot.life = 0;
    slot.maxLife = maxLife;
    slot.color.set(colorHex);
    slot.scale = scale;
  };

  // ── 12. Input, Raycasting & Resize ─────────────────────────────────────────
  const keys = new Set<string>();
  const playerVelY = { val: 0 };
  const playerGrounded = { val: true };
  let yawOffset = 0;
  let camZoom = 1.0;
  let dragging = false;
  let dragMoved = false;
  let lastPointerX = 0;
  const raycaster = new THREE.Raycaster();
  const pointerNdc = new THREE.Vector2();
  let lastNearbyKey = '';

  const onKeyDown = (e: KeyboardEvent) => {
    keys.add(e.code);
    if (e.code === 'Space' && callbacks.getPhase() === 'playing' && playerGrounded.val) {
      playerVelY.val = 9.5;
      playerGrounded.val = false;
    }
    if (e.code === 'KeyE' && callbacks.getPhase() === 'playing') {
      const near = findNearestAnchor();
      if (near) callbacks.onInteract(near);
    }
  };
  const onKeyUp = (e: KeyboardEvent) => keys.delete(e.code);
  const onBlur = () => keys.clear();

  const onPointerDown = (e: PointerEvent) => {
    if (callbacks.getPhase() !== 'playing') return;
    dragging = true;
    dragMoved = false;
    lastPointerX = e.clientX;
  };

  const onPointerMove = (e: PointerEvent) => {
    if (!dragging) return;
    const dx = e.clientX - lastPointerX;
    if (Math.abs(dx) > 3) dragMoved = true;
    yawOffset -= dx * 0.006;
    lastPointerX = e.clientX;
  };

  const isTargetUnlocked = (target: InteractTarget): boolean => {
    if (target.kind !== 'plot') return true;
    return callbacks.getState().plots.some((p) => p.id === target.plotId);
  };

  const canStandAt = (x: number, z: number, ownedLand: string[]): boolean => {
    // Main Sky Island
    if (x >= -24.5 && x <= 24.5 && z >= -22.5 && z <= 22.5) return true;
    // South Rainbow Bridge + Cloud Market
    if (x >= -4.2 && x <= 4.2 && z >= 14 && z <= 30) return true;
    if (x >= -8.2 && x <= 8.2 && z >= 27.5 && z <= 39.5) return true;
    // North Rainbow Bridge + World Lobby
    if (x >= -3.2 && x <= 3.2 && z >= -34 && z <= -18) return true;
    if (x >= -15 && x <= 15 && z >= -52.5 && z <= -32) return true;
    // Unlocked expandable land regions + access corridors
    for (const id of ownedLand) {
      const slot = LAND_SLOTS.find((l) => l.id === id);
      if (!slot) continue;
      const [cx, , cz] = slot.center;
      const [sx, , sz] = slot.size;
      if (Math.abs(x - cx) <= sx * 0.48 && Math.abs(z - cz) <= sz * 0.48) return true;
      // Bridge corridor check (distance from segment between island/market anchor and slot center)
      const ax = id === 'south1' ? 0 : id === 'far_east' ? 46 : (cx / Math.hypot(cx, cz)) * 23;
      const az = id === 'south1' ? 39 : id === 'far_east' ? 0 : (cz / Math.hypot(cx, cz)) * 23;
      const dx = cx - ax;
      const dz = cz - az;
      const lenSq = dx * dx + dz * dz;
      if (lenSq > 0.01) {
        const proj = THREE.MathUtils.clamp(((x - ax) * dx + (z - az) * dz) / lenSq, 0, 1);
        const px = ax + proj * dx;
        const pz = az + proj * dz;
        if (Math.hypot(x - px, z - pz) <= 1.8) return true;
      }
    }
    return false;
  };

  const onPointerUp = (e: PointerEvent) => {
    if (!dragging) return;
    dragging = false;
    if (dragMoved || callbacks.getPhase() !== 'playing') return;
    const rect = renderer.domElement.getBoundingClientRect();
    pointerNdc.x = ((e.clientX - rect.left) / rect.width) * 2 - 1;
    pointerNdc.y = -((e.clientY - rect.top) / rect.height) * 2 + 1;
    raycaster.setFromCamera(pointerNdc, camera);
    const hits = raycaster.intersectObjects(interactables, false);
    for (const hit of hits) {
      const target = hit.object.userData.interactTarget as InteractTarget | undefined;
      if (target && isTargetUnlocked(target)) {
        callbacks.onInteract(target);
        break;
      }
    }
  };

  const onWheel = (e: WheelEvent) => {
    if (callbacks.getPhase() !== 'playing') return;
    camZoom = THREE.MathUtils.clamp(camZoom + e.deltaY * 0.0008, 0.72, 1.45);
  };

  const onResize = () => {
    const w = container.clientWidth || window.innerWidth;
    const h = container.clientHeight || window.innerHeight;
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    renderer.setSize(w, h);
  };

  window.addEventListener('keydown', onKeyDown);
  window.addEventListener('keyup', onKeyUp);
  window.addEventListener('blur', onBlur);
  window.addEventListener('resize', onResize);
  renderer.domElement.addEventListener('pointerdown', onPointerDown);
  window.addEventListener('pointermove', onPointerMove);
  window.addEventListener('pointerup', onPointerUp);
  renderer.domElement.addEventListener('wheel', onWheel, { passive: true });

  const findNearestAnchor = (): InteractTarget | null => {
    let best: InteractTarget | null = null;
    let bestDist = Infinity;
    for (const a of interactionAnchors) {
      if (!isTargetUnlocked(a.target)) continue;
      const d = Math.hypot(playerMesh.position.x - a.pos.x, playerMesh.position.z - a.pos.z);
      if (d <= a.radius && d < bestDist) {
        bestDist = d;
        best = a.target;
      }
    }
    return best;
  };

  if (!isSoftwareGl) {
    renderer.compile(scene, camera);
  }

  // ── 13. Frame Loop with Software-WebGL Pacing ──────────────────────────────
  let frameId = 0;
  let lastTime = performance.now();
  let disposed = false;

  const afterDraw = (cb: () => void) => {
    const gl = renderer.getContext() as WebGL2RenderingContext;
    const sync = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0);
    gl.flush();
    const poll = () => {
      if (disposed) return;
      const status = sync ? gl.getSyncParameter(sync, gl.SYNC_STATUS) : gl.SIGNALED;
      if (status === gl.UNSIGNALED) {
        frameId = window.setTimeout(poll, 5);
      } else {
        if (sync) gl.deleteSync(sync);
        frameId = window.setTimeout(cb, 80);
      }
    };
    frameId = window.setTimeout(poll, 5);
  };

  const tick = () => {
    if (disposed) return;
    const now = performance.now();
    const rawDt = (now - lastTime) / 1000;
    lastTime = now;
    const dt = Math.min(Math.max(rawDt, 0.001), 0.05);
    const phase = callbacks.getPhase();

    if (phase === 'playing') {
      callbacks.onTick(dt);
    }

    const state = callbacks.getState();

    // Player movement (only in playing phase)
    if (phase === 'playing') {
      let mx = 0;
      let mz = 0;
      if (keys.has('KeyW') || keys.has('ArrowUp')) mz -= 1;
      if (keys.has('KeyS') || keys.has('ArrowDown')) mz += 1;
      if (keys.has('KeyA') || keys.has('ArrowLeft')) mx -= 1;
      if (keys.has('KeyD') || keys.has('ArrowRight')) mx += 1;

      if (mx !== 0 || mz !== 0) {
        const len = Math.hypot(mx, mz);
        mx /= len;
        mz /= len;
        const cosY = Math.cos(yawOffset);
        const sinY = Math.sin(yawOffset);
        const wx = mx * cosY + mz * sinY;
        const wz = -mx * sinY + mz * cosY;
        const speed = 13.5;
        const nextX = playerMesh.position.x + wx * speed * dt;
        const nextZ = playerMesh.position.z + wz * speed * dt;
        if (canStandAt(nextX, nextZ, state.ownedLand)) {
          playerMesh.position.x = nextX;
          playerMesh.position.z = nextZ;
        } else if (canStandAt(nextX, playerMesh.position.z, state.ownedLand)) {
          playerMesh.position.x = nextX;
        } else if (canStandAt(playerMesh.position.x, nextZ, state.ownedLand)) {
          playerMesh.position.z = nextZ;
        }
        playerMesh.rotation.y = Math.atan2(wx, wz);
      }

      if (!playerGrounded.val) {
        playerVelY.val -= 24 * dt;
        playerMesh.position.y += playerVelY.val * dt;
        if (playerMesh.position.y <= 0) {
          playerMesh.position.y = 0;
          playerVelY.val = 0;
          playerGrounded.val = true;
        }
      }

      const near = findNearestAnchor();
      const key = near ? JSON.stringify(near) : '';
      if (key !== lastNearbyKey) {
        lastNearbyKey = key;
        callbacks.onNearbyChange(near);
      }
    }

    // Co-Op partner Maya patrols gently near Trade Post / South Island
    const t = now * 0.001;
    mayaMesh.position.x = 9 + Math.sin(t * 0.55) * 2.2;
    mayaMesh.position.z = -38 + Math.cos(t * 0.45) * 2.4;
    mayaMesh.rotation.y = Math.sin(t * 0.55) * 0.5;

    // Update plots visually (starter 6 + unlocked extra plots 7-8)
    for (const pv of plotVisuals) {
      const sp = state.plots.find((p) => p.id === pv.id);
      if (!sp) {
        pv.group.visible = false;
        continue;
      }
      pv.group.visible = true;
      pv.soilMesh.material = sp.watered ? wateredSoilMat : soilMat;
      const mat = pv.ringMesh.material as THREE.MeshBasicMaterial;
      if (sp.crop) {
        const cfg = CROP_MAP[sp.crop];
        pv.stemMesh.visible = true;
        pv.bloomGroup.visible = true;
        const stageScale = 0.25 + sp.growth * 0.85;
        pv.stemMesh.scale.set(1, stageScale, 1);
        pv.stemMesh.position.y = 0.35 + stageScale * 0.55;
        pv.bloomGroup.position.y = 0.55 + stageScale * 1.15;
        pv.bloomGroup.scale.setScalar(0.35 + sp.growth * 0.75);
        pv.bloomGroup.rotation.y = t * (sp.growth >= 1 ? 1.1 : 0.3);

        const fruitColor =
          sp.mutation === 'Galaxy'
            ? '#c88cff'
            : sp.mutation === 'Golden'
              ? '#ffd75a'
              : cfg?.color ?? '#ffd700';
        for (const fm of pv.fruitMeshes) {
          (fm.material as THREE.MeshStandardMaterial).color.set(fruitColor);
          (fm.material as THREE.MeshStandardMaterial).emissive.set(sp.growth >= 1 ? fruitColor : '#000000');
          (fm.material as THREE.MeshStandardMaterial).emissiveIntensity = sp.growth >= 1 ? 0.3 : 0;
        }
        pv.auraMesh.visible = sp.growth >= 1;
        if (sp.growth >= 1) {
          (pv.auraMesh.material as THREE.MeshBasicMaterial).color.set(
            sp.mutation === 'Galaxy' ? '#b37bff' : '#ffd76e',
          );
          pv.auraMesh.rotation.z = t * 1.4;
        }
        mat.opacity = sp.growth >= 1 ? 0.75 : 0.35;
        mat.color.set(sp.growth >= 1 ? '#ffd76e' : sp.watered ? '#69d2ff' : '#80df90');
      } else {
        pv.stemMesh.visible = false;
        pv.bloomGroup.visible = false;
        pv.auraMesh.visible = false;
        mat.opacity = 0.14;
        mat.color.set('#ffffff');
      }
    }

    // Juicer spin
    juicerGear.rotation.z = t * 1.6;

    // Cart driving along Rainbow Bridge
    const cartTargetZ = cartStart.z + state.cartProgress * 20.5;
    const cartTargetX = THREE.MathUtils.lerp(cartStart.x, 0, Math.min(1, state.cartProgress * 2.2));
    cartGroup.position.x = THREE.MathUtils.damp(cartGroup.position.x, cartTargetX, 8, dt);
    cartGroup.position.z = THREE.MathUtils.damp(cartGroup.position.z, cartTargetZ, 8, dt);
    cartCrateMeshes.forEach((cm, idx) => {
      cm.visible = idx < state.cartItems.length;
    });

    // Build any newly purchased land slots in 3D
    for (const id of state.ownedLand) {
      ensureLandRegion(id);
    }

    // Active flying companion pet
    if (state.activePet) {
      const petCfg = PETS.find((p) => p.key === state.activePet);
      if (petCfg) {
        petGroup.visible = true;
        if (lastPetKey !== petCfg.key) {
          lastPetKey = petCfg.key;
          (petBody.material as THREE.MeshStandardMaterial).color.set(petCfg.bodyColor);
          (petWingL.material as THREE.MeshStandardMaterial).color.set(petCfg.wingColor);
          (petWingR.material as THREE.MeshStandardMaterial).color.set(petCfg.wingColor);
          petGroup.scale.setScalar(petCfg.bodySize);
        }
        const orbitA = t * petCfg.flightSpeed;
        const tx = playerMesh.position.x + Math.cos(orbitA) * petCfg.orbitRadius;
        const tz = playerMesh.position.z + Math.sin(orbitA) * petCfg.orbitRadius;
        const ty = petCfg.flightHeight + Math.sin(t * 3.5) * 0.45;
        petGroup.position.set(
          THREE.MathUtils.damp(petGroup.position.x, tx, 6, dt),
          THREE.MathUtils.damp(petGroup.position.y, ty, 6, dt),
          THREE.MathUtils.damp(petGroup.position.z, tz, 6, dt),
        );
        petGroup.rotation.y = -orbitA;
        const flap = Math.sin(t * 10) * 0.55;
        petWingL.rotation.z = flap;
        petWingR.rotation.z = -flap;
      }
    } else {
      petGroup.visible = false;
    }

    // Ambient butterflies
    for (const bf of butterflies) {
      const a = t * bf.speed + bf.phase;
      bf.group.position.set(
        bf.center.x + Math.cos(a) * 3.2,
        bf.center.y + Math.sin(a * 2.1) * 0.45,
        bf.center.z + Math.sin(a * 0.8) * 3.2,
      );
      bf.group.rotation.y = -a;
      const flap = Math.sin(t * 11 + bf.phase) * 0.65;
      bf.leftWing.rotation.z = flap;
      bf.rightWing.rotation.z = -flap;
    }

    // Sky cloud drift
    skyClouds.forEach((cg, idx) => {
      cg.position.x += Math.sin(t * 0.12 + idx) * 0.01;
    });

    // Weather particles & fireworks bursts
    if (state.fireworksBurstAt !== lastFireworksAt && state.fireworksBurstAt > 0) {
      lastFireworksAt = state.fireworksBurstAt;
      for (let i = 0; i < 36; i++) {
        const a = (i / 36) * Math.PI * 2;
        const spd = 4 + (i % 5) * 1.4;
        spawnParticle(
          marketPos.x,
          4.5,
          marketPos.z - 2,
          Math.cos(a) * spd,
          5 + (i % 4) * 2.2,
          Math.sin(a) * spd,
          PALETTE.bridge[i % PALETTE.bridge.length],
          1.4,
          0.9,
        );
      }
    }
    // Sun orb scaling & glow for SunnyBoost / SuperSun / CosmicStorm
    const targetSunScale =
      state.weatherType === 'SuperSun'
        ? 1.48
        : state.weatherType === 'CosmicStorm'
          ? 1.25
          : state.weatherType === 'SunnyBoost'
            ? 1.15
            : 1.0;
    const curSunScale = THREE.MathUtils.damp(sunGroup.scale.x, targetSunScale, 4, dt);
    sunGroup.scale.setScalar(curSunScale);
    (sunHalo.material as THREE.MeshBasicMaterial).opacity =
      state.weatherType === 'SuperSun' ? 0.45 : state.weatherType === 'CosmicStorm' ? 0.36 : 0.28;

    // Weather particles across all 9 weather types
    const wt = state.weatherType;
    if (
      wt === 'BubbleRain' ||
      wt === 'DoubleRain' ||
      wt === 'RainbowRain' ||
      wt === 'GalaxyRain' ||
      wt === 'Starfall' ||
      wt === 'GoldenStarfall' ||
      wt === 'CosmicStorm'
    ) {
      const spawnRain = (color: string, vy: number, scale: number) =>
        spawnParticle(
          (Math.random() - 0.5) * 36,
          19,
          (Math.random() - 0.5) * 32,
          0,
          vy,
          0,
          color,
          1.6,
          scale,
        );

      if (wt === 'BubbleRain' && Math.random() < 0.6) {
        spawnRain('#78c8ff', -11, 0.55);
      } else if (wt === 'DoubleRain') {
        spawnRain('#4faeff', -14, 0.65);
        if (Math.random() < 0.65) spawnRain('#92dcff', -13, 0.5);
      } else if (wt === 'RainbowRain' && Math.random() < 0.8) {
        spawnRain(PALETTE.bridge[Math.floor(Math.random() * PALETTE.bridge.length)], -11.5, 0.65);
      } else if (wt === 'GalaxyRain' && Math.random() < 0.85) {
        const galaxyCols = ['#7864dc', '#c850ff', '#6290ff'];
        spawnRain(galaxyCols[Math.floor(Math.random() * galaxyCols.length)], -12.5, 0.65);
      } else if (wt === 'Starfall' && Math.random() < 0.65) {
        spawnParticle(
          (Math.random() - 0.5) * 36,
          19,
          (Math.random() - 0.5) * 32,
          (Math.random() - 0.5) * 1.5,
          -6,
          (Math.random() - 0.5) * 1.5,
          '#ffd76e',
          1.8,
          1.05,
        );
      } else if (wt === 'GoldenStarfall' && Math.random() < 0.85) {
        spawnParticle(
          (Math.random() - 0.5) * 36,
          20,
          (Math.random() - 0.5) * 32,
          (Math.random() - 0.5) * 2.0,
          -6.5,
          (Math.random() - 0.5) * 2.0,
          Math.random() < 0.5 ? '#ffd746' : '#fff29c',
          1.8,
          1.25,
        );
      } else if (wt === 'CosmicStorm') {
        spawnRain(Math.random() < 0.5 ? '#9d5cff' : '#64a8ff', -14, 0.65);
        if (Math.random() < 0.6) {
          spawnParticle(
            (Math.random() - 0.5) * 36,
            20,
            (Math.random() - 0.5) * 32,
            (Math.random() - 0.5) * 2.2,
            -7,
            (Math.random() - 0.5) * 2.2,
            '#ffd746',
            1.7,
            1.2,
          );
        }
      }
    }

    for (let i = 0; i < PARTICLE_CAP; i++) {
      const p = particlePool[i];
      if (!p.active) {
        _scaleVec.set(0, 0, 0);
        _mat4.compose(_vec3A.set(0, -100, 0), _quat, _scaleVec);
        particleMesh.setMatrixAt(i, _mat4);
        continue;
      }
      p.life += dt;
      if (p.life >= p.maxLife) {
        p.active = false;
        continue;
      }
      p.pos.addScaledVector(p.vel, dt);
      const s = p.scale * (1 - p.life / p.maxLife);
      _scaleVec.setScalar(Math.max(0.01, s));
      _mat4.compose(p.pos, _quat, _scaleVec);
      particleMesh.setMatrixAt(i, _mat4);
      particleMesh.setColorAt(i, _color.copy(p.color));
    }
    particleMesh.instanceMatrix.needsUpdate = true;
    if (particleMesh.instanceColor) particleMesh.instanceColor.needsUpdate = true;

    // Camera choreography: orbital flyover on Title, smooth damped follow when Playing
    if (phase === 'title') {
      const orbit = t * 0.22;
      _vec3A.set(Math.sin(orbit) * 29, 17.5 + Math.sin(t * 0.4) * 1.5, Math.cos(orbit) * 30);
      camera.position.lerp(_vec3A, 1 - Math.exp(-3 * dt));
      camera.lookAt(0, 2.2, 2);
    } else {
      const dist = 20 * camZoom;
      const height = 13.5 * camZoom;
      _vec3A.set(
        playerMesh.position.x + Math.sin(yawOffset) * dist,
        playerMesh.position.y + height,
        playerMesh.position.z + Math.cos(yawOffset) * dist,
      );
      camera.position.x = THREE.MathUtils.damp(camera.position.x, _vec3A.x, 7, dt);
      camera.position.y = THREE.MathUtils.damp(camera.position.y, _vec3A.y, 7, dt);
      camera.position.z = THREE.MathUtils.damp(camera.position.z, _vec3A.z, 7, dt);
      _vec3B.set(playerMesh.position.x, playerMesh.position.y + 1.8, playerMesh.position.z - 2);
      camera.lookAt(_vec3B);
    }

    renderer.render(scene, camera);

    if (isSoftwareGl) {
      afterDraw(tick);
    } else {
      frameId = requestAnimationFrame(tick);
    }
  };

  if (isSoftwareGl) {
    afterDraw(tick);
  } else {
    frameId = requestAnimationFrame(tick);
  }

  return () => {
    disposed = true;
    cancelAnimationFrame(frameId);
    clearTimeout(frameId);
    window.removeEventListener('keydown', onKeyDown);
    window.removeEventListener('keyup', onKeyUp);
    window.removeEventListener('blur', onBlur);
    window.removeEventListener('resize', onResize);
    renderer.domElement.removeEventListener('pointerdown', onPointerDown);
    window.removeEventListener('pointermove', onPointerMove);
    window.removeEventListener('pointerup', onPointerUp);
    renderer.domElement.removeEventListener('wheel', onWheel);
    renderer.dispose();
    if (renderer.domElement.parentNode === container) {
      container.removeChild(renderer.domElement);
    }
  };
}
