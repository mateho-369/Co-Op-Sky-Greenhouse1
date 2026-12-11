import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import {
  BOSS_ARENA_CENTER,
  BOSS_ARENA_HALF_SIZE,
  BOSS_BRIDGE_BOUNDS,
  BOSSES,
  CROP_MAP,
  EXTRA_PLOT_POSITIONS,
  LAND_SLOTS,
  PALETTE,
  PETS,
  PLOT_POSITIONS,
  type CombatSkillKey,
} from './config';
import type { GameState, PlayerSimContext } from './engine';
import { createSignTexture, createWorldTextures, type SignTheme } from './worldMaterials';

export type InteractTarget =
  | { kind: 'plot'; plotId: number }
  | { kind: 'seedShop' }
  | { kind: 'upgrades' }
  | { kind: 'juicer' }
  | { kind: 'cart' }
  | { kind: 'worldStore'; tab: 'store' | 'weather' }
  | { kind: 'trade' }
  | { kind: 'boss' }
  | { kind: 'bossAltar' };

export interface WorldApi {
  warpToBossArena: () => void;
}

export interface WorldCallbacks {
  getState: () => GameState;
  getPhase: () => 'title' | 'playing' | 'paused';
  onTick: (dt: number, playerCtx: PlayerSimContext) => void;
  onInteract: (target: InteractTarget) => void;
  onAttackBasic: (playerPos: [number, number]) => void;
  onSkill: (skillKey: CombatSkillKey, playerPos: [number, number]) => void;
  onNearbyChange: (target: InteractTarget | null) => void;
  onWorldReady?: (api: WorldApi) => void;
}

interface PlotVisual {
  id: number;
  group: THREE.Group;
  soilMesh: THREE.Mesh;
  ringMesh: THREE.Mesh;
  cropGroup: THREE.Group;
  stemMesh: THREE.Mesh;
  rosetteGroup: THREE.Group;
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
  scene.background = new THREE.Color('#9cd3ef');
  scene.fog = new THREE.Fog('#b2ddf4', 72, 195);

  const pmrem = new THREE.PMREMGenerator(renderer);
  scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
  pmrem.dispose();

  const camera = new THREE.PerspectiveCamera(
    48,
    (container.clientWidth || window.innerWidth) / (container.clientHeight || window.innerHeight),
    0.5,
    320,
  );
  camera.position.set(22, 18, 28);

  // Lighting: warm sun key + balanced botanical sky fill
  const hemi = new THREE.HemisphereLight('#cdeaff', '#487440', 0.72);
  scene.add(hemi);

  const sunLight = new THREE.DirectionalLight('#fff2d6', 1.42);
  sunLight.position.set(28, 42, 22);
  if (!isSoftwareGl) {
    sunLight.castShadow = true;
    sunLight.shadow.mapSize.set(1024, 1024);
    sunLight.shadow.camera.near = 5;
    sunLight.shadow.camera.far = 120;
    sunLight.shadow.camera.left = -42;
    sunLight.shadow.camera.right = 42;
    sunLight.shadow.camera.top = 42;
    sunLight.shadow.camera.bottom = -42;
    sunLight.shadow.bias = -0.0005;
  }
  scene.add(sunLight);

  // Procedural PBR Textures & Materials
  const textures = createWorldTextures(renderer);
  const disposableTextures: THREE.Texture[] = Object.values(textures);

  const grassMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.grassMap,
    bumpMap: textures.grassBump,
    bumpScale: 0.035,
    roughness: 0.86,
  });
  const soilDryMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.soilDryMap,
    bumpMap: textures.soilBump,
    bumpScale: 0.05,
    roughness: 0.94,
  });
  const soilWetMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.soilWetMap,
    bumpMap: textures.soilBump,
    bumpScale: 0.05,
    roughness: 0.48,
  });
  const woodMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.woodMap,
    bumpMap: textures.woodBump,
    bumpScale: 0.025,
    roughness: 0.78,
  });
  const woodDarkMat = new THREE.MeshStandardMaterial({
    color: '#6e492e',
    map: textures.woodMap,
    bumpMap: textures.woodBump,
    bumpScale: 0.025,
    roughness: 0.82,
  });
  const creamMat = new THREE.MeshStandardMaterial({ color: '#f5efe2', roughness: 0.72 });
  const marbleMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.marbleMap,
    bumpMap: textures.marbleBump,
    bumpScale: 0.025,
    roughness: 0.34,
    metalness: 0.06,
  });
  const cliffMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.cliffMap,
    bumpMap: textures.cliffBump,
    bumpScale: 0.065,
    roughness: 0.92,
  });
  const crystalAnchorMat = new THREE.MeshStandardMaterial({
    color: '#88e7ff',
    emissive: '#35b4ee',
    emissiveIntensity: 0.65,
    roughness: 0.16,
    metalness: 0.18,
  });
  const stoneMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.stoneMap,
    bumpMap: textures.stoneBump,
    bumpScale: 0.04,
    roughness: 0.86,
  });
  const stoneDarkMat = new THREE.MeshStandardMaterial({
    color: '#8f99a3',
    map: textures.stoneMap,
    bumpMap: textures.stoneBump,
    bumpScale: 0.04,
    roughness: 0.9,
  });
  const leafMat = new THREE.MeshStandardMaterial({ color: '#469e58', roughness: 0.72, side: THREE.DoubleSide });
  const leafDarkMat = new THREE.MeshStandardMaterial({ color: '#2d7540', roughness: 0.76, side: THREE.DoubleSide });
  const barkMat = new THREE.MeshStandardMaterial({ color: '#6b4932', roughness: 0.9 });
  const cloudMat = new THREE.MeshStandardMaterial({ color: '#f9fbfe', roughness: 0.92 });
  const blushMat = new THREE.MeshStandardMaterial({ color: '#9c4c63', roughness: 0.65 });
  const brassMat = new THREE.MeshStandardMaterial({ color: '#cfa352', roughness: 0.28, metalness: 0.78 });
  const bronzeMat = new THREE.MeshStandardMaterial({ color: '#29362e', roughness: 0.42, metalness: 0.68 });
  const copperMat = new THREE.MeshStandardMaterial({ color: '#bd6d46', roughness: 0.34, metalness: 0.75 });
  const steelMat = new THREE.MeshStandardMaterial({ color: '#b4bec7', roughness: 0.32, metalness: 0.72 });
  const lanternGlowMat = new THREE.MeshStandardMaterial({
    color: '#ffe9a8',
    emissive: '#ffbf5e',
    emissiveIntensity: 0.85,
    roughness: 0.3,
  });
  const glassMat = new THREE.MeshPhysicalMaterial({
    color: '#d9f2ff',
    roughness: 0.08,
    metalness: 0.04,
    clearcoat: 0.65,
    transparent: true,
    opacity: isSoftwareGl ? 0.34 : 0.38,
    depthWrite: false,
  });

  // Helper: custom triangulated scalloped bat-dragon wing webbing
  const createBatWingGeometry = (isOuter: boolean, side: -1 | 1): THREE.BufferGeometry => {
    const geom = new THREE.BufferGeometry();
    const s = side;
    if (!isOuter) {
      // Inner patagium stretching from shoulder (0,0,0) -> elbow -> trailing flank
      const verts = new Float32Array([
        0, 0, 0,
        s * 0.68, 0.02, -0.02,
        s * 0.48, -0.04, -0.44,
        s * 0.06, -0.03, -0.54,
        s * 0.26, 0.01, -0.22,
      ]);
      const indices = s > 0 ? [0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4] : [0, 4, 1, 1, 4, 2, 2, 4, 3, 3, 4, 0];
      geom.setAttribute('position', new THREE.BufferAttribute(verts, 3));
      geom.setIndex(indices);
    } else {
      // Outer phalanx membrane stretching from wrist (0,0,0) across 3 finger tips with scalloped trailing bays
      const verts = new Float32Array([
        0, 0, 0,
        s * 0.34, 0.04, 0.05,
        s * 0.88, -0.02, -0.18,
        s * 0.58, -0.04, -0.46,
        s * 0.24, -0.05, -0.56,
        -s * 0.16, -0.03, -0.42,
      ]);
      const indices = s > 0 ? [0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5] : [0, 2, 1, 0, 3, 2, 0, 4, 3, 0, 5, 4];
      geom.setAttribute('position', new THREE.BufferAttribute(verts, 3));
      geom.setIndex(indices);
    }
    geom.computeVertexNormals();
    return geom;
  };

  // Helper: articulated organic Sky Dragon sculpture / pet builder
  const buildDragonVisual = (
    bodyMat: THREE.Material,
    wingMat: THREE.Material,
    accentMat: THREE.Material,
  ) => {
    const group = new THREE.Group();

    // Contoured LatheGeometry barrel ribcage + narrow waist + pelvis
    const torsoProfile = [
      new THREE.Vector2(0.01, -0.48),
      new THREE.Vector2(0.18, -0.34),
      new THREE.Vector2(0.26, -0.14),
      new THREE.Vector2(0.32, 0.08),
      new THREE.Vector2(0.28, 0.3),
      new THREE.Vector2(0.16, 0.44),
      new THREE.Vector2(0.01, 0.48),
    ];
    const torso = new THREE.Mesh(new THREE.LatheGeometry(torsoProfile, 10), bodyMat);
    torso.rotation.x = Math.PI / 2;
    torso.scale.set(0.95, 1.0, 0.86);

    const chestKeel = new THREE.Mesh(new THREE.ConeGeometry(0.19, 0.56, 6), accentMat);
    chestKeel.rotation.x = Math.PI * 0.64;
    chestKeel.position.set(0, -0.13, 0.22);

    // S-curved serpent neck via CatmullRomCurve3 TubeGeometry
    const neckCurve = new THREE.CatmullRomCurve3([
      new THREE.Vector3(0, 0.08, 0.34),
      new THREE.Vector3(0, 0.26, 0.5),
      new THREE.Vector3(0, 0.42, 0.6),
      new THREE.Vector3(0, 0.48, 0.72),
    ]);
    const neck = new THREE.Mesh(new THREE.TubeGeometry(neckCurve, 8, 0.13, 7, false), bodyMat);

    // Sculpted dragon skull, flared brow ridge, wedge snout & lower jaw
    const skull = new THREE.Mesh(new THREE.SphereGeometry(0.18, 9, 8), bodyMat);
    skull.scale.set(0.95, 0.8, 1.15);
    skull.position.set(0, 0.5, 0.78);

    const snout = new THREE.Mesh(new THREE.ConeGeometry(0.125, 0.36, 5), bodyMat);
    snout.rotation.x = Math.PI / 2;
    snout.rotation.y = Math.PI / 5;
    snout.scale.set(0.95, 1.0, 0.72);
    snout.position.set(0, 0.48, 1.02);

    const jaw = new THREE.Mesh(new THREE.ConeGeometry(0.09, 0.28, 4), accentMat);
    jaw.rotation.x = Math.PI / 2 + 0.16;
    jaw.scale.set(1.0, 1.0, 0.5);
    jaw.position.set(0, 0.41, 0.96);

    // Twin swept S-curved horns (TubeGeometry) + glowing eyes
    for (const s of [-1, 1] as const) {
      const hornCurve = new THREE.CatmullRomCurve3([
        new THREE.Vector3(s * 0.09, 0.57, 0.72),
        new THREE.Vector3(s * 0.16, 0.68, 0.56),
        new THREE.Vector3(s * 0.21, 0.73, 0.38),
      ]);
      const horn = new THREE.Mesh(new THREE.TubeGeometry(hornCurve, 6, 0.034, 5, false), accentMat);
      const cheekSpur = new THREE.Mesh(new THREE.ConeGeometry(0.036, 0.18, 4), accentMat);
      cheekSpur.rotation.set(-1.1, 0, s * -0.45);
      cheekSpur.position.set(s * 0.15, 0.45, 0.68);
      const eye = new THREE.Mesh(new THREE.SphereGeometry(0.044, 6, 6), accentMat);
      eye.position.set(s * 0.13, 0.53, 0.88);
      group.add(horn, cheekSpur, eye);
    }

    // Graded dorsal ridge spines from neck to pelvis
    const spineCoords: [number, number, number][] = [
      [0, 0.44, 0.54],
      [0, 0.33, 0.32],
      [0, 0.28, 0.1],
      [0, 0.24, -0.12],
      [0, 0.18, -0.32],
    ];
    spineCoords.forEach(([sx, sy, sz], idx) => {
      const fin = new THREE.Mesh(new THREE.ConeGeometry(0.048, 0.2 - idx * 0.02, 4), accentMat);
      fin.position.set(sx, sy, sz);
      fin.rotation.x = -0.58;
      group.add(fin);
    });

    // Sweeping S-curved tail + diamond spade tip
    const tailCurve = new THREE.CatmullRomCurve3([
      new THREE.Vector3(0, 0.04, -0.36),
      new THREE.Vector3(0, 0.01, -0.68),
      new THREE.Vector3(0.08, -0.05, -0.98),
      new THREE.Vector3(0.02, -0.08, -1.24),
    ]);
    const tail = new THREE.Mesh(new THREE.TubeGeometry(tailCurve, 8, 0.065, 6, false), bodyMat);
    const tailSpade = new THREE.Mesh(new THREE.OctahedronGeometry(0.14, 0), accentMat);
    tailSpade.scale.set(1.15, 0.3, 1.55);
    tailSpade.position.set(0.02, -0.08, -1.3);

    // Sculpted 2-joint phalanx bat wings
    const buildWing = (side: -1 | 1) => {
      const innerPivot = new THREE.Group();
      innerPivot.position.set(side * 0.24, 0.18, 0.16);
      const armBone = new THREE.Mesh(new THREE.CylinderGeometry(0.042, 0.052, 0.7, 6), bodyMat);
      armBone.rotation.z = Math.PI / 2;
      armBone.position.set(side * 0.34, 0.01, 0);
      const memInner = new THREE.Mesh(createBatWingGeometry(false, side), wingMat);

      const outerPivot = new THREE.Group();
      outerPivot.position.set(side * 0.68, 0.02, -0.02);

      // Lead wing spar + 2 trailing phalanx struts
      const leadSpar = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.04, 0.9, 6), bodyMat);
      leadSpar.rotation.z = Math.PI / 2;
      leadSpar.rotation.y = side * -0.22;
      leadSpar.position.set(side * 0.44, 0.01, -0.08);
      const thumbClaw = new THREE.Mesh(new THREE.ConeGeometry(0.032, 0.14, 4), accentMat);
      thumbClaw.position.set(side * 0.02, 0.08, 0.05);
      thumbClaw.rotation.x = 0.5;
      const memOuter = new THREE.Mesh(createBatWingGeometry(true, side), wingMat);

      outerPivot.add(leadSpar, thumbClaw, memOuter);
      innerPivot.add(armBone, memInner, outerPivot);
      return { innerPivot, outerPivot };
    };

    const leftWing = buildWing(-1);
    const rightWing = buildWing(1);

    group.add(
      torso,
      chestKeel,
      neck,
      skull,
      snout,
      jaw,
      tail,
      tailSpade,
      leftWing.innerPivot,
      rightWing.innerPivot,
    );

    return {
      group,
      petWingL: leftWing.innerPivot,
      petWingR: rightWing.innerPivot,
      petOuterWingL: leftWing.outerPivot,
      petOuterWingR: rightWing.outerPivot,
    };
  };

  // Helper: architectural conservatory lantern
  const buildLantern = (x: number, y: number, z: number): THREE.Group => {
    const lg = new THREE.Group();
    const cap = new THREE.Mesh(new THREE.ConeGeometry(0.22, 0.16, 6), bronzeMat);
    cap.position.y = 0.2;
    const bulb = new THREE.Mesh(new THREE.CylinderGeometry(0.14, 0.11, 0.24, 6), lanternGlowMat);
    bulb.position.y = 0.03;
    const base = new THREE.Mesh(new THREE.CylinderGeometry(0.14, 0.12, 0.06, 6), bronzeMat);
    base.position.y = -0.11;
    const rod = new THREE.Mesh(new THREE.CylinderGeometry(0.025, 0.025, 0.2, 6), bronzeMat);
    rod.position.y = 0.34;
    lg.add(cap, bulb, base, rod);
    lg.position.set(x, y, z);
    return lg;
  };

  // Helper: framed double-sided architectural sign plaque (zero Z-fighting)
  const addDoubleSign = (
    parent: THREE.Object3D,
    width: number,
    height: number,
    depth: number,
    y: number,
    z: number,
    title: string,
    subtitle: string | undefined,
    theme: SignTheme,
  ) => {
    const signGroup = new THREE.Group();
    signGroup.position.set(0, y, z);

    const backing = new THREE.Mesh(new THREE.BoxGeometry(width + 0.14, height + 0.14, depth), woodDarkMat);
    const topCap = new THREE.Mesh(new THREE.BoxGeometry(width + 0.24, 0.08, depth + 0.08), brassMat);
    topCap.position.y = height / 2 + 0.08;

    const tex = createSignTexture(renderer, title, subtitle, theme);
    disposableTextures.push(tex);
    const faceMat = new THREE.MeshStandardMaterial({
      map: tex,
      roughness: 0.45,
      metalness: 0.08,
      polygonOffset: true,
      polygonOffsetFactor: -1,
    });

    const frontFace = new THREE.Mesh(new THREE.PlaneGeometry(width, height), faceMat);
    frontFace.position.z = depth / 2 + 0.014;
    const backFace = new THREE.Mesh(new THREE.PlaneGeometry(width, height), faceMat);
    backFace.position.z = -(depth / 2 + 0.014);
    backFace.rotation.y = Math.PI;

    signGroup.add(backing, topCap, frontFace, backFace);
    parent.add(signGroup);
    return signGroup;
  };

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
    new THREE.MeshBasicMaterial({ color: '#fff3b8' }),
  );
  const sunHalo = new THREE.Mesh(
    new THREE.SphereGeometry(5.8, 16, 16),
    new THREE.MeshBasicMaterial({ color: '#ffe082', transparent: true, opacity: 0.26, depthWrite: false }),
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

  // Helper: composite sculpted tree with root flare & layered canopy
  const buildTree = (x: number, y: number, z: number, scale = 1): THREE.Group => {
    const g = new THREE.Group();
    const roots = new THREE.Mesh(new THREE.CylinderGeometry(0.42, 0.62, 0.4, 8), barkMat);
    roots.position.y = 0.2;
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.44, 2.8, 8), barkMat);
    trunk.position.y = 1.4;
    trunk.castShadow = !isSoftwareGl;
    const c1 = new THREE.Mesh(new THREE.SphereGeometry(1.55, 12, 12), leafMat);
    c1.position.set(0, 3.45, 0);
    c1.castShadow = !isSoftwareGl;
    const c2 = new THREE.Mesh(new THREE.SphereGeometry(1.15, 10, 10), leafDarkMat);
    c2.position.set(0.95, 2.9, 0.28);
    const c3 = new THREE.Mesh(new THREE.SphereGeometry(1.1, 10, 10), leafMat);
    c3.position.set(-0.9, 3.0, -0.25);
    const c4 = new THREE.Mesh(new THREE.SphereGeometry(0.92, 10, 10), leafDarkMat);
    c4.position.set(0.15, 4.1, -0.35);
    g.add(roots, trunk, c1, c2, c3, c4);
    g.scale.setScalar(scale);
    g.position.set(x, y, z);
    return g;
  };

  // Helper: composite botanical shrub with tiny blossoms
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

  // Layered striated basalt cliff under-island + glowing Aether Crystal Anchor Cluster
  const islandShelf = new THREE.Mesh(new THREE.CylinderGeometry(28.5, 23.0, 5.2, 12), cliffMat);
  islandShelf.position.set(0, -4.8, 0);
  islandShelf.scale.set(1.02, 1, 0.94);
  islandGroup.add(islandShelf);

  const islandUnder = new THREE.Mesh(new THREE.ConeGeometry(24.5, 13.5, 10), cliffMat);
  islandUnder.rotation.x = Math.PI;
  islandUnder.rotation.y = Math.PI / 8;
  islandUnder.position.set(0, -11.5, 0);
  islandGroup.add(islandUnder);

  const cragAngles = [0.2, 1.25, 2.35, 3.3, 4.4, 5.45];
  cragAngles.forEach((ang, idx) => {
    const crag = new THREE.Mesh(
      new THREE.CylinderGeometry(3.8 + (idx % 2), 1.4, 8.5 + (idx % 3) * 1.4, 7),
      cliffMat,
    );
    crag.position.set(Math.cos(ang) * 18.5, -7.2 - (idx % 2) * 1.2, Math.sin(ang) * 16.5);
    crag.rotation.set(Math.sin(ang) * 0.18, ang, -Math.cos(ang) * 0.22);
    islandGroup.add(crag);
  });

  // Glowing cyan aether crystal core stabilizing the floating island
  const anchorCrystalMain = new THREE.Mesh(new THREE.OctahedronGeometry(3.6, 0), crystalAnchorMat);
  anchorCrystalMain.scale.set(0.7, 2.2, 0.7);
  anchorCrystalMain.position.set(0, -17.4, 0);
  islandGroup.add(anchorCrystalMain);
  for (let c = 0; c < 4; c++) {
    const ca = (c / 4) * Math.PI * 2 + 0.4;
    const shard = new THREE.Mesh(new THREE.OctahedronGeometry(1.9, 0), crystalAnchorMat);
    shard.scale.set(0.55, 1.9, 0.55);
    shard.position.set(Math.cos(ca) * 2.4, -15.4, Math.sin(ca) * 2.4);
    shard.rotation.set(Math.sin(ca) * 0.45, ca, -Math.cos(ca) * 0.45);
    islandGroup.add(shard);
  }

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

  // Dressed ashlar perimeter kerb stones aligned flush to island edges (leaving north/south bridge openings)
  for (let x = -25; x <= 25; x += 2.5) {
    if (Math.abs(x) > 4.2) {
      const stN = new THREE.Mesh(new THREE.BoxGeometry(2.3, 0.58, 0.85), Math.abs(x) % 5 === 0 ? stoneDarkMat : stoneMat);
      stN.position.set(x, 0.28, -23.5);
      const stS = new THREE.Mesh(new THREE.BoxGeometry(2.3, 0.58, 0.85), Math.abs(x) % 5 === 0 ? stoneDarkMat : stoneMat);
      stS.position.set(x, 0.28, 23.5);
      islandGroup.add(stN, stS);
    }
  }
  for (let z = -22; z <= 22; z += 2.75) {
    const stW = new THREE.Mesh(new THREE.BoxGeometry(0.85, 0.58, 2.5), Math.round(z) % 2 === 0 ? stoneMat : stoneDarkMat);
    stW.position.set(-25.5, 0.28, z);
    const stE = new THREE.Mesh(new THREE.BoxGeometry(0.85, 0.58, 2.5), Math.round(z) % 2 === 0 ? stoneMat : stoneDarkMat);
    stE.position.set(25.5, 0.28, z);
    islandGroup.add(stW, stE);
  }
  for (const [cx, cz] of [
    [-25.5, -23.5],
    [25.5, -23.5],
    [-25.5, 23.5],
    [25.5, 23.5],
  ]) {
    const pier = new THREE.Mesh(new THREE.BoxGeometry(1.15, 0.9, 1.15), stoneDarkMat);
    pier.position.set(cx, 0.45, cz);
    const pierCap = new THREE.Mesh(new THREE.BoxGeometry(1.25, 0.14, 1.25), brassMat);
    pierCap.position.set(cx, 0.96, cz);
    islandGroup.add(pier, pierCap);
  }

  // Spawn courtyard plaza with stone kerb & brass compass inlay
  const plaza = new THREE.Mesh(new THREE.CylinderGeometry(4.3, 4.5, 0.2, 24), stoneMat);
  plaza.position.set(0, 0.1, 5.5);
  plaza.receiveShadow = !isSoftwareGl;
  islandGroup.add(plaza);

  const plazaRim = new THREE.Mesh(new THREE.TorusGeometry(4.25, 0.12, 8, 28), stoneDarkMat);
  plazaRim.rotation.x = Math.PI / 2;
  plazaRim.position.set(0, 0.18, 5.5);
  islandGroup.add(plazaRim);

  const plazaPad = new THREE.Mesh(new THREE.CylinderGeometry(2.1, 2.1, 0.25, 24), brassMat);
  plazaPad.position.set(0, 0.13, 5.5);
  islandGroup.add(plazaPad);

  const plazaCenterStone = new THREE.Mesh(new THREE.CylinderGeometry(1.65, 1.65, 0.27, 24), creamMat);
  plazaCenterStone.position.set(0, 0.135, 5.5);
  islandGroup.add(plazaCenterStone);

  for (const pz of [2.2, 9.4, 12.1, 14.8]) {
    const step = new THREE.Mesh(new THREE.CylinderGeometry(1.15, 1.25, 0.14, 12), stoneMat);
    step.position.set(0, 0.07, pz);
    islandGroup.add(step);
  }

  // Welcome Arch with stone plinths, knee braces, lanterns, and crisp botanical signage
  const archGroup = new THREE.Group();
  for (const sx of [-2.7, 2.7]) {
    const plinth = new THREE.Mesh(new THREE.BoxGeometry(0.9, 0.5, 0.9), stoneDarkMat);
    plinth.position.set(sx, 0.25, 0);
    const post = new THREE.Mesh(new THREE.BoxGeometry(0.46, 3.6, 0.46), woodDarkMat);
    post.position.set(sx, 2.05, 0);
    const cap = new THREE.Mesh(new THREE.BoxGeometry(0.62, 0.18, 0.62), brassMat);
    cap.position.set(sx, 3.92, 0);
    const brace = new THREE.Mesh(new THREE.BoxGeometry(0.22, 1.15, 0.22), woodMat);
    brace.position.set(sx < 0 ? sx + 0.45 : sx - 0.45, 3.3, 0);
    brace.rotation.z = sx < 0 ? -Math.PI / 4 : Math.PI / 4;
    archGroup.add(plinth, post, cap, brace);
    archGroup.add(buildLantern(sx < 0 ? sx + 0.62 : sx - 0.62, 2.95, 0));
  }
  const archBeam = new THREE.Mesh(new THREE.BoxGeometry(6.5, 0.48, 0.56), woodMat);
  archBeam.position.set(0, 3.95, 0);
  archGroup.add(archBeam);
  addDoubleSign(archGroup, 4.6, 1.15, 0.26, 4.78, 0, 'SKY GREENHOUSE', 'Botanical Conservatory', 'forest');
  archGroup.position.set(0, 0, 8.2);
  islandGroup.add(archGroup);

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
    [-21.8, 1.5],
    [18, -2],
  ]) {
    islandGroup.add(buildBush(bx, 0, bz, 1));
  }
  const flowerPalette = ['#f288a9', '#f6d265', '#fcfaf4', '#ee9b67'];
  for (let i = 0; i < 16; i++) {
    const fx = -14 + ((i * 19) % 28);
    const fz = i % 2 === 0 ? 12 + (i % 4) : -17 - (i % 3);
    const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.05, 0.35, 6), leafDarkMat);
    stem.position.set(fx, 0.18, fz);
    const bloom = new THREE.Mesh(
      new THREE.SphereGeometry(0.16, 8, 8),
      new THREE.MeshStandardMaterial({ color: flowerPalette[i % flowerPalette.length], roughness: 0.55 }),
    );
    bloom.position.set(fx, 0.38, fz);
    islandGroup.add(stem, bloom);
  }
  scene.add(islandGroup);

  // ── 2. Victorian Botanical Conservatory & Framed Picket Fence ──────────────
  const greenhouseGroup = new THREE.Group();
  const columnCoords: [number, number][] = [
    [-12.5, -15],
    [0, -15],
    [12.5, -15],
    [-12.5, -7],
    [12.5, -7],
    [-12.5, 1],
    [12.5, 1],
  ];
  for (const [px, pz] of columnCoords) {
    const footing = new THREE.Mesh(new THREE.BoxGeometry(0.88, 0.55, 0.88), stoneDarkMat);
    footing.position.set(px, 0.275, pz);
    const post = new THREE.Mesh(new THREE.BoxGeometry(0.42, 7.2, 0.42), bronzeMat);
    post.position.set(px, 3.85, pz);
    post.castShadow = !isSoftwareGl;
    const collar = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.18, 0.56), brassMat);
    collar.position.set(px, 7.35, pz);
    greenhouseGroup.add(footing, post, collar);
  }
  // Entrance lanterns flanking the front conservatory posts
  greenhouseGroup.add(buildLantern(-12.5, 3.4, 1.55));
  greenhouseGroup.add(buildLantern(12.5, 3.4, 1.55));

  // Eave plates + central bronze ridge beam + brass ridge finials
  const eaveBack = new THREE.Mesh(new THREE.BoxGeometry(25.8, 0.28, 0.36), bronzeMat);
  eaveBack.position.set(0, 7.35, -15);
  const eaveFront = new THREE.Mesh(new THREE.BoxGeometry(25.8, 0.28, 0.36), bronzeMat);
  eaveFront.position.set(0, 7.35, 1);
  const ridgeBeam = new THREE.Mesh(new THREE.BoxGeometry(26.2, 0.38, 0.38), bronzeMat);
  ridgeBeam.position.set(0, 9.25, -7);
  greenhouseGroup.add(eaveBack, eaveFront, ridgeBeam);

  for (const fx of [-12.5, 0, 12.5]) {
    const finialBase = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.2, 0.45, 8), brassMat);
    finialBase.position.set(fx, 9.65, -7);
    const finialOrb = new THREE.Mesh(new THREE.SphereGeometry(0.18, 10, 10), brassMat);
    finialOrb.position.set(fx, 9.95, -7);
    greenhouseGroup.add(finialBase, finialOrb);
  }

  // Sloped glass panels
  const roofSlopeL = new THREE.Mesh(new THREE.BoxGeometry(25.8, 0.12, 8.6), glassMat);
  roofSlopeL.position.set(0, 8.32, -11.0);
  roofSlopeL.rotation.x = 0.235;
  const roofSlopeR = new THREE.Mesh(new THREE.BoxGeometry(25.8, 0.12, 8.6), glassMat);
  roofSlopeR.position.set(0, 8.32, -3.0);
  roofSlopeR.rotation.x = -0.235;
  greenhouseGroup.add(roofSlopeL, roofSlopeR);

  // Structural roof rafters, curved bronze arch trusses & hanging botanical baskets
  for (const rx of [-12.5, -6.25, 0, 6.25, 12.5]) {
    const rafterL = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.24, 8.8), bronzeMat);
    rafterL.position.set(rx, 8.32, -11.0);
    rafterL.rotation.x = 0.235;
    const rafterR = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.24, 8.8), bronzeMat);
    rafterR.position.set(rx, 8.32, -3.0);
    rafterR.rotation.x = -0.235;

    const archTruss = new THREE.Mesh(new THREE.TorusGeometry(7.92, 0.12, 6, 18, Math.PI), bronzeMat);
    archTruss.rotation.y = Math.PI / 2;
    archTruss.scale.set(1, 0.24, 1);
    archTruss.position.set(rx, 7.35, -7.0);
    greenhouseGroup.add(rafterL, rafterR, archTruss);
  }

  const basketCoords: [number, number, string][] = [
    [-6.25, -10.5, '#ff8cb4'],
    [6.25, -10.5, '#ffd76e'],
    [-6.25, -3.5, '#8ee6ff'],
    [6.25, -3.5, '#ff8cb4'],
  ];
  for (const [bx, bz, bloomHex] of basketCoords) {
    const bg = new THREE.Group();
    const chain = new THREE.Mesh(new THREE.CylinderGeometry(0.025, 0.025, 2.75, 5), brassMat);
    chain.position.y = 1.375;
    const bowl = new THREE.Mesh(new THREE.CylinderGeometry(0.42, 0.24, 0.3, 8), copperMat);
    const moss = new THREE.Mesh(new THREE.SphereGeometry(0.44, 8, 8), leafMat);
    moss.scale.set(1.05, 0.55, 1.05);
    moss.position.y = 0.12;
    const bMat = new THREE.MeshStandardMaterial({ color: bloomHex, emissive: bloomHex, emissiveIntensity: 0.18, roughness: 0.4 });
    bg.add(chain, bowl, moss);
    for (let f = 0; f < 4; f++) {
      const fa = (f / 4) * Math.PI * 2;
      const fl = new THREE.Mesh(new THREE.SphereGeometry(0.12, 6, 6), bMat);
      fl.position.set(Math.cos(fa) * 0.34, 0.2, Math.sin(fa) * 0.34);
      bg.add(fl);
    }
    bg.position.set(bx, 6.28, bz);
    greenhouseGroup.add(bg);
  }

  // Sky Dragon Sanctuary Monument (west lawn focal centerpiece)
  const sanctuaryGroup = new THREE.Group();
  sanctuaryGroup.position.set(-19.0, 0, -5.8);
  sanctuaryGroup.rotation.y = 0.88;
  const sStep1 = new THREE.Mesh(new THREE.CylinderGeometry(2.3, 2.55, 0.42, 8), marbleMat);
  sStep1.position.y = 0.21;
  const sStep2 = new THREE.Mesh(new THREE.CylinderGeometry(1.75, 1.95, 0.44, 8), marbleMat);
  sStep2.position.y = 0.64;
  const sTrim = new THREE.Mesh(new THREE.TorusGeometry(1.76, 0.08, 6, 16), brassMat);
  sTrim.rotation.x = Math.PI / 2;
  sTrim.position.y = 0.86;
  const sPillar = new THREE.Mesh(new THREE.CylinderGeometry(0.95, 1.25, 1.45, 8), stoneDarkMat);
  sPillar.position.y = 1.56;
  const sCrystalCore = new THREE.Mesh(new THREE.OctahedronGeometry(0.85, 0), crystalAnchorMat);
  sCrystalCore.scale.set(0.72, 1.85, 0.72);
  sCrystalCore.position.y = 2.85;
  sanctuaryGroup.add(sStep1, sStep2, sTrim, sPillar, sCrystalCore);

  for (let sc = 0; sc < 5; sc++) {
    const sa = (sc / 5) * Math.PI * 2;
    const spire = new THREE.Mesh(new THREE.OctahedronGeometry(0.45, 0), crystalAnchorMat);
    spire.scale.set(0.55, 1.7, 0.55);
    spire.position.set(Math.cos(sa) * 0.78, 2.45, Math.sin(sa) * 0.78);
    spire.rotation.set(Math.sin(sa) * 0.42, sa, -Math.cos(sa) * 0.42);
    sanctuaryGroup.add(spire);
  }

  const statueBodyMat = new THREE.MeshStandardMaterial({ color: '#6b4ad8', roughness: 0.34, metalness: 0.22 });
  const statueWingMat = new THREE.MeshStandardMaterial({ color: '#9c72f5', roughness: 0.42, side: THREE.DoubleSide });
  const statueAccentMat = new THREE.MeshStandardMaterial({
    color: '#ffe08a',
    emissive: '#f5b841',
    emissiveIntensity: 0.4,
    roughness: 0.25,
    metalness: 0.45,
  });
  const statueDragon = buildDragonVisual(statueBodyMat, statueWingMat, statueAccentMat);
  statueDragon.group.scale.setScalar(1.55);
  statueDragon.group.position.set(0, 3.65, 0);
  statueDragon.petWingL.rotation.z = 0.32;
  statueDragon.petWingR.rotation.z = -0.32;
  statueDragon.petOuterWingL.rotation.z = 0.28;
  statueDragon.petOuterWingR.rotation.z = -0.28;
  sanctuaryGroup.add(statueDragon.group);
  sanctuaryGroup.add(buildLantern(-1.6, 1.65, 1.2));
  sanctuaryGroup.add(buildLantern(1.6, 1.65, 1.2));
  islandGroup.add(sanctuaryGroup);

  // Framed garden picket fence with continuous upper & lower rails
  const backRailTop = new THREE.Mesh(new THREE.BoxGeometry(24.8, 0.14, 0.16), creamMat);
  backRailTop.position.set(0, 0.85, -15.2);
  const backRailBot = new THREE.Mesh(new THREE.BoxGeometry(24.8, 0.14, 0.16), creamMat);
  backRailBot.position.set(0, 0.26, -15.2);
  greenhouseGroup.add(backRailTop, backRailBot);

  for (const sideX of [-8.0, 8.0]) {
    const frontRailTop = new THREE.Mesh(new THREE.BoxGeometry(8.8, 0.14, 0.16), creamMat);
    frontRailTop.position.set(sideX, 0.85, 1.2);
    const frontRailBot = new THREE.Mesh(new THREE.BoxGeometry(8.8, 0.14, 0.16), creamMat);
    frontRailBot.position.set(sideX, 0.26, 1.2);
    greenhouseGroup.add(frontRailTop, frontRailBot);
  }

  for (let x = -12; x <= 12; x += 2.0) {
    const isPost = Math.abs(x) % 4 === 0;
    const picketBack = new THREE.Mesh(
      new THREE.BoxGeometry(isPost ? 0.34 : 0.22, isPost ? 1.22 : 1.04, isPost ? 0.34 : 0.14),
      creamMat,
    );
    picketBack.position.set(x, isPost ? 0.61 : 0.52, -15.2);
    greenhouseGroup.add(picketBack);
    if (isPost) {
      const cap = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.08, 0.4), woodMat);
      cap.position.set(x, 1.25, -15.2);
      greenhouseGroup.add(cap);
    }

    if (Math.abs(x) > 3.5) {
      const picketFront = new THREE.Mesh(
        new THREE.BoxGeometry(isPost ? 0.34 : 0.22, isPost ? 1.22 : 1.04, isPost ? 0.34 : 0.14),
        creamMat,
      );
      picketFront.position.set(x, isPost ? 0.61 : 0.52, 1.2);
      greenhouseGroup.add(picketFront);
      if (isPost) {
        const capF = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.08, 0.4), woodMat);
        capF.position.set(x, 1.25, 1.2);
        greenhouseGroup.add(capF);
      }
    }
  }
  scene.add(greenhouseGroup);

  // ── 3. Interactive Raised Planters & Botanical Crops (Plots 1–8) ───────────
  const allPlotPositions = [...PLOT_POSITIONS, ...EXTRA_PLOT_POSITIONS];
  const plotVisuals: PlotVisual[] = [];
  for (let i = 0; i < allPlotPositions.length; i++) {
    const plotId = i + 1;
    const [px, , pz] = allPlotPositions[i];
    const g = new THREE.Group();
    g.position.set(px, 0, pz);
    g.visible = i < PLOT_POSITIONS.length;

    // 4-rail perimeter timber frame with corner posts & brass finial caps (soil stays clearly recessed inside)
    for (const [cx, cz] of [
      [-2.1, -2.1],
      [2.1, -2.1],
      [-2.1, 2.1],
      [2.1, 2.1],
    ]) {
      const cPost = new THREE.Mesh(new THREE.BoxGeometry(0.36, 0.68, 0.36), woodDarkMat);
      cPost.position.set(cx, 0.34, cz);
      cPost.castShadow = !isSoftwareGl;
      const finial = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.08, 0.42), brassMat);
      finial.position.set(cx, 0.71, cz);
      g.add(cPost, finial);
    }

    const railF = new THREE.Mesh(new THREE.BoxGeometry(4.0, 0.52, 0.28), woodMat);
    railF.position.set(0, 0.26, 2.1);
    const railB = new THREE.Mesh(new THREE.BoxGeometry(4.0, 0.52, 0.28), woodMat);
    railB.position.set(0, 0.26, -2.1);
    const railL = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.52, 4.0), woodMat);
    railL.position.set(-2.1, 0.26, 0);
    const railR = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.52, 4.0), woodMat);
    railR.position.set(2.1, 0.26, 0);
    g.add(railF, railB, railL, railR);

    // Brass corner drip-irrigation valve
    const valvePipe = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.38, 8), copperMat);
    valvePipe.position.set(-1.72, 0.56, -1.72);
    const valveHead = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.06, 0.08, 8), brassMat);
    valveHead.position.set(-1.72, 0.77, -1.72);
    g.add(valvePipe, valveHead);

    // Furrowed soil bed seated cleanly inside the 4 rails
    const soil = new THREE.Mesh(new THREE.BoxGeometry(3.88, 0.44, 3.88), soilDryMat);
    soil.position.y = 0.23;
    soil.receiveShadow = !isSoftwareGl;

    const ring = new THREE.Mesh(
      new THREE.RingGeometry(2.38, 2.6, 32),
      new THREE.MeshBasicMaterial({ color: '#cfa352', side: THREE.DoubleSide, transparent: true, opacity: 0 }),
    );
    ring.rotation.x = -Math.PI / 2;
    ring.position.y = 0.05;

    // Multi-part botanical plant hierarchy (stem + sculpted 4-blade rosette + sepal calyx + faceted fruit & angled petals)
    const cropGroup = new THREE.Group();
    cropGroup.position.y = 0.44;
    cropGroup.visible = false;

    const stem = new THREE.Mesh(
      new THREE.CylinderGeometry(0.1, 0.18, 1.15, 8),
      new THREE.MeshStandardMaterial({ color: '#3f9653', roughness: 0.7 }),
    );
    stem.position.y = 0.56;

    const rosetteGroup = new THREE.Group();
    rosetteGroup.position.y = 0.34;
    const leafProfile = [
      new THREE.Vector2(0.01, 0),
      new THREE.Vector2(0.18, 0.22),
      new THREE.Vector2(0.24, 0.5),
      new THREE.Vector2(0.14, 0.78),
      new THREE.Vector2(0.01, 0.92),
    ];
    const curvedLeafGeo = new THREE.LatheGeometry(leafProfile, 6);
    for (let l = 0; l < 4; l++) {
      const la = (l / 4) * Math.PI * 2 + Math.PI / 4;
      const leaf = new THREE.Mesh(curvedLeafGeo, l % 2 === 0 ? leafMat : leafDarkMat);
      leaf.scale.set(0.8, 1.0, 0.34);
      leaf.position.set(Math.cos(la) * 0.22, 0.08, Math.sin(la) * 0.22);
      leaf.rotation.y = -la;
      leaf.rotation.z = -Math.PI / 2 + 0.35;
      rosetteGroup.add(leaf);
    }

    const bloomGroup = new THREE.Group();
    bloomGroup.position.y = 1.16;
    const calyx = new THREE.Mesh(new THREE.CylinderGeometry(0.32, 0.14, 0.2, 6), leafDarkMat);
    calyx.position.y = -0.06;
    bloomGroup.add(calyx);

    const fruitMeshes: THREE.Mesh[] = [];
    const heart = new THREE.Mesh(
      new THREE.OctahedronGeometry(0.44, 1),
      new THREE.MeshStandardMaterial({ color: '#ffd76e', roughness: 0.22, metalness: 0.14 }),
    );
    heart.position.set(0, 0.24, 0);
    bloomGroup.add(heart);
    fruitMeshes.push(heart);

    const petalProfile = [
      new THREE.Vector2(0.02, 0),
      new THREE.Vector2(0.18, 0.14),
      new THREE.Vector2(0.22, 0.36),
      new THREE.Vector2(0.12, 0.56),
      new THREE.Vector2(0.01, 0.64),
    ];
    const curvedPetalGeo = new THREE.LatheGeometry(petalProfile, 6);
    for (let f = 0; f < 6; f++) {
      const angle = (f / 6) * Math.PI * 2;
      const petal = new THREE.Mesh(
        curvedPetalGeo,
        new THREE.MeshStandardMaterial({ color: '#ffd76e', roughness: 0.28 }),
      );
      petal.scale.set(0.9, 1.0, 0.38);
      petal.position.set(Math.cos(angle) * 0.28, 0.08, Math.sin(angle) * 0.28);
      petal.rotation.y = -angle;
      petal.rotation.z = -Math.PI / 2 + 0.58;
      bloomGroup.add(petal);
      fruitMeshes.push(petal);
    }
    cropGroup.add(stem, rosetteGroup, bloomGroup);

    const aura = new THREE.Mesh(
      new THREE.TorusGeometry(1.1, 0.06, 8, 28),
      new THREE.MeshBasicMaterial({ color: '#e5be67', transparent: true, opacity: 0.85 }),
    );
    aura.rotation.x = Math.PI / 2;
    aura.position.y = 0.85;
    aura.visible = false;

    const hitMesh = new THREE.Mesh(
      new THREE.BoxGeometry(4.6, 2.5, 4.6),
      new THREE.MeshBasicMaterial({ visible: false }),
    );
    hitMesh.position.y = 1.25;

    g.add(soil, ring, cropGroup, aura, hitMesh);
    scene.add(g);

    registerInteract(hitMesh, { kind: 'plot', plotId }, new THREE.Vector3(px, 0, pz), 4.6);
    plotVisuals.push({
      id: plotId,
      group: g,
      soilMesh: soil,
      ringMesh: ring,
      cropGroup,
      stemMesh: stem,
      rosetteGroup,
      bloomGroup,
      fruitMeshes,
      auraMesh: aura,
      hitMesh,
    });
  }

  // ── 4. Seed Conservatory & Tool Upgrade Stalls ─────────────────────────────
  const buildStall = (
    pos: THREE.Vector3,
    yaw: number,
    canopyTex: THREE.CanvasTexture,
    title: string,
    subtitle: string,
    theme: SignTheme,
    crateColors: string[],
    target: InteractTarget,
  ) => {
    const g = new THREE.Group();
    g.position.copy(pos);
    g.rotation.y = yaw;

    // Stepped stone foundation
    const base = new THREE.Mesh(new THREE.BoxGeometry(5.0, 0.36, 3.6), stoneMat);
    base.position.y = 0.18;
    base.receiveShadow = !isSoftwareGl;

    // Detailed timber counter + brass countertop trim
    const counter = new THREE.Mesh(new THREE.BoxGeometry(4.0, 1.0, 1.45), woodMat);
    counter.position.set(0, 0.86, 0.35);
    const counterTop = new THREE.Mesh(new THREE.BoxGeometry(4.2, 0.1, 1.65), woodDarkMat);
    counterTop.position.set(0, 1.39, 0.35);

    // 4 Timber posts with brass collars
    for (const [px, pz] of [
      [-1.85, -0.95],
      [1.85, -0.95],
      [-1.85, 0.95],
      [1.85, 0.95],
    ]) {
      const post = new THREE.Mesh(new THREE.BoxGeometry(0.24, 3.0, 0.24), woodDarkMat);
      post.position.set(px, 1.86, pz);
      const collar = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.14, 0.3), brassMat);
      collar.position.set(px, 0.45, pz);
      g.add(post, collar);
    }

    // Sloped canvas-textured awning + brass front valance
    const awningMat = new THREE.MeshStandardMaterial({ map: canopyTex, roughness: 0.72 });
    const awning = new THREE.Mesh(new THREE.BoxGeometry(4.6, 0.18, 2.95), awningMat);
    awning.position.set(0, 3.45, 0.08);
    awning.rotation.x = 0.14;
    const valance = new THREE.Mesh(new THREE.BoxGeometry(4.64, 0.22, 0.14), brassMat);
    valance.position.set(0, 3.18, 1.5);

    // Front display crates filled with botanical orbs
    crateColors.forEach((col, idx) => {
      const cx = -1.15 + idx * 1.15;
      const crateBox = new THREE.Mesh(new THREE.BoxGeometry(0.86, 0.54, 0.72), woodDarkMat);
      crateBox.position.set(cx, 0.63, 1.42);
      const sample = new THREE.Mesh(
        new THREE.SphereGeometry(0.24, 10, 10),
        new THREE.MeshStandardMaterial({ color: col, roughness: 0.38 }),
      );
      sample.position.set(cx, 0.95, 1.42);
      g.add(crateBox, sample);
    });

    g.add(base, counter, counterTop, awning, valance);
    g.add(buildLantern(2.02, 2.7, 0.95));
    addDoubleSign(g, 3.5, 0.9, 0.2, 4.1, 0.1, title, subtitle, theme);

    const hit = new THREE.Mesh(new THREE.BoxGeometry(5.2, 3.8, 3.8), new THREE.MeshBasicMaterial({ visible: false }));
    hit.position.y = 1.9;
    g.add(hit);
    scene.add(g);
    registerInteract(hit, target, pos, 4.6);
  };

  buildStall(
    new THREE.Vector3(14.5, 0, 2.5),
    -0.42,
    textures.canopySeedMap,
    'SEED SHOP',
    'Botanical Varieties',
    'forest',
    ['#ff8cb4', '#ffd76e', '#69d2ff'],
    { kind: 'seedShop' },
  );
  buildStall(
    new THREE.Vector3(-14.5, 0, 2.5),
    0.42,
    textures.canopyUpgradeMap,
    'UPGRADES',
    'Tools & Ascension',
    'slate',
    ['#69d2ff', '#cfa352', '#c88cff'],
    { kind: 'upgrades' },
  );

  // ── 5. Sky Juicer (Artisan Botanical Press & Boiler) ───────────────────────
  const juicerPos = new THREE.Vector3(5.5, 0, 11.5);
  const juicerGroup = new THREE.Group();
  juicerGroup.position.copy(juicerPos);

  const jPlinth = new THREE.Mesh(new THREE.CylinderGeometry(1.75, 1.95, 0.4, 8), stoneMat);
  jPlinth.position.y = 0.2;
  const jDeck = new THREE.Mesh(new THREE.CylinderGeometry(1.5, 1.58, 0.45, 16), woodDarkMat);
  jDeck.position.y = 0.62;
  const jBoiler = new THREE.Mesh(new THREE.CylinderGeometry(1.02, 1.06, 0.85, 16), steelMat);
  jBoiler.position.y = 1.25;
  const jBand = new THREE.Mesh(new THREE.CylinderGeometry(1.06, 1.06, 0.12, 16), brassMat);
  jBand.position.y = 1.62;
  const jTank = new THREE.Mesh(new THREE.CylinderGeometry(0.92, 0.96, 1.35, 16), glassMat);
  jTank.position.y = 2.35;
  const jCore = new THREE.Mesh(
    new THREE.SphereGeometry(0.52, 14, 14),
    new THREE.MeshStandardMaterial({ color: '#d95380', roughness: 0.28, emissive: '#59162e', emissiveIntensity: 0.25 }),
  );
  jCore.position.y = 2.3;
  const jCap = new THREE.Mesh(new THREE.CylinderGeometry(1.0, 1.0, 0.18, 16), copperMat);
  jCap.position.y = 3.1;
  const jHopper = new THREE.Mesh(new THREE.CylinderGeometry(0.75, 0.24, 0.65, 14), copperMat);
  jHopper.position.y = 3.5;

  // Brass pressure gauge dial facing camera (+Z)
  const jGaugeRing = new THREE.Mesh(new THREE.CylinderGeometry(0.32, 0.32, 0.14, 16), brassMat);
  jGaugeRing.rotation.x = Math.PI / 2;
  jGaugeRing.position.set(0, 1.32, 1.08);
  const jGaugeFace = new THREE.Mesh(
    new THREE.CircleGeometry(0.26, 20),
    new THREE.MeshStandardMaterial({ map: textures.gaugeMap, roughness: 0.35 }),
  );
  jGaugeFace.position.set(0, 1.32, 1.155);

  // Spigot & sample jam/cake jars on side oak shelf
  const jSpigotPipe = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.08, 0.55, 8), copperMat);
  jSpigotPipe.rotation.z = Math.PI / 2;
  jSpigotPipe.position.set(-1.18, 1.25, 0);
  const jShelf = new THREE.Mesh(new THREE.BoxGeometry(0.9, 0.1, 1.1), woodMat);
  jShelf.position.set(1.38, 0.92, 0.25);
  const jamJar = new THREE.Mesh(
    new THREE.CylinderGeometry(0.16, 0.16, 0.34, 10),
    new THREE.MeshStandardMaterial({ color: '#d95380', roughness: 0.25 }),
  );
  jamJar.position.set(1.36, 1.14, 0.05);
  const cakeJar = new THREE.Mesh(
    new THREE.CylinderGeometry(0.18, 0.18, 0.3, 10),
    new THREE.MeshStandardMaterial({ color: '#e69b3a', roughness: 0.35 }),
  );
  cakeJar.position.set(1.36, 1.12, 0.48);

  // Dual brass flywheel gears
  const juicerGear = new THREE.Mesh(new THREE.TorusGeometry(0.68, 0.11, 8, 14), brassMat);
  juicerGear.rotation.x = Math.PI / 2;
  juicerGear.position.y = 3.22;
  const juicerGearSide = new THREE.Mesh(new THREE.TorusGeometry(0.4, 0.08, 8, 12), brassMat);
  juicerGearSide.rotation.y = Math.PI / 2;
  juicerGearSide.position.set(1.12, 2.35, 0);

  // Freestanding signboard next to Sky Juicer
  const jSignPost = new THREE.Mesh(new THREE.BoxGeometry(0.18, 1.85, 0.18), woodDarkMat);
  jSignPost.position.set(-1.95, 0.92, 0.85);
  const jSignHolder = new THREE.Group();
  jSignHolder.position.set(-1.95, 1.9, 0.85);
  addDoubleSign(jSignHolder, 2.2, 0.72, 0.16, 0, 0, 'SKY JUICER', '2.5× Artisan Treats', 'berry');

  const jHit = new THREE.Mesh(new THREE.BoxGeometry(4.2, 3.8, 4.0), new THREE.MeshBasicMaterial({ visible: false }));
  jHit.position.y = 1.9;
  juicerGroup.add(
    jPlinth,
    jDeck,
    jBoiler,
    jBand,
    jTank,
    jCore,
    jCap,
    jHopper,
    jGaugeRing,
    jGaugeFace,
    jSpigotPipe,
    jShelf,
    jamJar,
    cakeJar,
    juicerGear,
    juicerGearSide,
    jSignPost,
    jSignHolder,
    jHit,
  );
  scene.add(juicerGroup);
  registerInteract(jHit, { kind: 'juicer' }, juicerPos, 4.2);

  // ── 6. Delivery Cart + South Rainbow Bridge + Cloud Market ─────────────────
  const bridgeGroup = new THREE.Group();
  const bridgeDeck = new THREE.Mesh(new THREE.BoxGeometry(9.6, 0.5, 16), stoneMat);
  bridgeDeck.position.set(0, -0.25, 22);
  bridgeGroup.add(bridgeDeck);
  const stripeW = 9.2 / PALETTE.bridge.length;
  PALETTE.bridge.forEach((col, i) => {
    const s = new THREE.Mesh(
      new THREE.BoxGeometry(stripeW, 0.12, 15.4),
      new THREE.MeshStandardMaterial({ color: col, emissive: col, emissiveIntensity: 0.2, roughness: 0.5 }),
    );
    s.position.set(-4.6 + (i + 0.5) * stripeW, 0.06, 22);
    bridgeGroup.add(s);
  });
  for (const bx of [-4.75, 4.75]) {
    for (let bz = 15; bz <= 29; bz += 3.5) {
      const bollard = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.2, 0.9, 8), stoneDarkMat);
      bollard.position.set(bx, 0.45, bz);
      const cap = new THREE.Mesh(new THREE.SphereGeometry(0.16, 8, 8), brassMat);
      cap.position.set(bx, 0.95, bz);
      bridgeGroup.add(bollard, cap);
    }
  }
  scene.add(bridgeGroup);

  const marketPos = new THREE.Vector3(0, 0, 34);
  const marketGroup = new THREE.Group();
  marketGroup.position.copy(marketPos);
  const mPlatform = new THREE.Mesh(new THREE.BoxGeometry(18.5, 1.8, 13.5), cloudMat);
  mPlatform.position.y = -0.9;
  const mPaving = new THREE.Mesh(new THREE.BoxGeometry(16.8, 0.18, 11.8), stoneMat);
  mPaving.position.y = 0.09;
  const mArchL = new THREE.Mesh(new THREE.BoxGeometry(0.55, 4.3, 0.55), brassMat);
  mArchL.position.set(-4.3, 2.15, -5.2);
  const mArchR = new THREE.Mesh(new THREE.BoxGeometry(0.55, 4.3, 0.55), brassMat);
  mArchR.position.set(4.3, 2.15, -5.2);
  const mArchTop = new THREE.Mesh(new THREE.BoxGeometry(9.8, 0.65, 0.72), woodDarkMat);
  mArchTop.position.set(0, 4.45, -5.2);
  marketGroup.add(mPlatform, mPaving, mArchL, mArchR, mArchTop);
  addDoubleSign(marketGroup, 5.4, 1.15, 0.24, 5.25, -5.2, 'CLOUD MARKET', 'Co-Op Delivery Exchange', 'ivory');

  for (const sx of [-6.4, 6.4]) {
    const stall = new THREE.Mesh(new THREE.BoxGeometry(3.2, 1.4, 3.6), woodMat);
    stall.position.set(sx, 0.75, 1.2);
    const awning = new THREE.Mesh(new THREE.BoxGeometry(3.8, 0.28, 4.2), blushMat);
    awning.position.set(sx, 2.85, 1.2);
    const trim = new THREE.Mesh(new THREE.BoxGeometry(3.85, 0.12, 4.25), brassMat);
    trim.position.set(sx, 2.68, 1.2);
    marketGroup.add(stall, awning, trim);
    for (const pz of [-0.5, 2.9]) {
      const post = new THREE.Mesh(new THREE.BoxGeometry(0.22, 2.8, 0.22), woodDarkMat);
      post.position.set(sx < 0 ? sx + 1.45 : sx - 1.45, 1.4, pz);
      marketGroup.add(post);
    }
  }
  scene.add(marketGroup);

  // Detailed Delivery Cart (spoked wheels, slatted rails, steering yoke, lanterns, framed crates)
  const cartStart = new THREE.Vector3(-6.2, 0, 11.5);
  const cartGroup = new THREE.Group();
  cartGroup.position.copy(cartStart);

  const cartBed = new THREE.Mesh(new THREE.BoxGeometry(2.7, 0.45, 3.9), woodMat);
  cartBed.position.y = 0.72;
  const cartTrim = new THREE.Mesh(new THREE.BoxGeometry(2.78, 0.12, 3.98), brassMat);
  cartTrim.position.y = 0.52;

  // Slatted cargo side rails (left, right, back)
  for (const sx of [-1.28, 1.28]) {
    const topRail = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.14, 3.75), woodDarkMat);
    topRail.position.set(sx, 1.42, 0);
    cartGroup.add(topRail);
    for (let sz = -1.6; sz <= 1.6; sz += 0.8) {
      const picket = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.55, 0.14), woodMat);
      picket.position.set(sx, 1.15, sz);
      cartGroup.add(picket);
    }
  }
  const backRail = new THREE.Mesh(new THREE.BoxGeometry(2.55, 0.45, 0.14), woodDarkMat);
  backRail.position.set(0, 1.18, -1.85);

  const cartCanopy = new THREE.Mesh(
    new THREE.BoxGeometry(2.95, 0.22, 4.05),
    new THREE.MeshStandardMaterial({ map: textures.canopySeedMap, roughness: 0.7 }),
  );
  cartCanopy.position.y = 2.55;
  const canopyTrim = new THREE.Mesh(new THREE.BoxGeometry(3.0, 0.12, 4.1), brassMat);
  canopyTrim.position.y = 2.42;

  // Front steering yoke + warm carriage lanterns
  const yokeL = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.12, 1.1), woodDarkMat);
  yokeL.position.set(-0.65, 0.78, 2.4);
  const yokeR = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.12, 1.1), woodDarkMat);
  yokeR.position.set(0.65, 0.78, 2.4);
  const yokeBar = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.08, 1.5, 10), brassMat);
  yokeBar.rotation.z = Math.PI / 2;
  yokeBar.position.set(0, 0.78, 2.95);
  cartGroup.add(cartBed, cartTrim, backRail, cartCanopy, canopyTrim, yokeL, yokeR, yokeBar);
  cartGroup.add(buildLantern(-1.2, 2.08, 1.85));
  cartGroup.add(buildLantern(1.2, 2.08, 1.85));

  const cartWheelGroups: THREE.Group[] = [];
  for (const [wx, wz] of [
    [-1.4, -1.3],
    [1.4, -1.3],
    [-1.4, 1.3],
    [1.4, 1.3],
  ]) {
    const post = new THREE.Mesh(new THREE.BoxGeometry(0.16, 1.55, 0.16), woodDarkMat);
    post.position.set(wx * 0.88, 1.72, wz * 1.22);
    const postCollar = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.12, 0.22), brassMat);
    postCollar.position.set(wx * 0.88, 1.02, wz * 1.22);

    const wheelGroup = new THREE.Group();
    wheelGroup.position.set(wx, 0.48, wz);
    const tire = new THREE.Mesh(new THREE.TorusGeometry(0.42, 0.07, 8, 16), bronzeMat);
    tire.rotation.y = Math.PI / 2;
    const hub = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.12, 0.22, 10), brassMat);
    hub.rotation.z = Math.PI / 2;
    const spokeA = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.78, 0.07), woodDarkMat);
    const spokeB = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.07, 0.78), woodDarkMat);
    wheelGroup.add(tire, hub, spokeA, spokeB);

    cartGroup.add(post, postCollar, wheelGroup);
    cartWheelGroups.push(wheelGroup);
  }

  const cartCrateGroups: THREE.Group[] = [];
  for (let c = 0; c < 6; c++) {
    const cg = new THREE.Group();
    const box = new THREE.Mesh(new THREE.BoxGeometry(0.84, 0.55, 0.84), woodDarkMat);
    const orb = new THREE.Mesh(
      new THREE.SphereGeometry(0.24, 10, 10),
      new THREE.MeshStandardMaterial({
        color: c % 2 === 0 ? '#ffd76e' : '#ff8cb4',
        roughness: 0.4,
      }),
    );
    orb.position.y = 0.28;
    cg.add(box, orb);
    cg.position.set(c % 2 === 0 ? -0.58 : 0.58, 1.24 + Math.floor(c / 2) * 0.56, -0.82 + (c % 3) * 0.85);
    cg.visible = false;
    cartGroup.add(cg);
    cartCrateGroups.push(cg);
  }

  const cartHit = new THREE.Mesh(new THREE.BoxGeometry(3.6, 2.9, 4.8), new THREE.MeshBasicMaterial({ visible: false }));
  cartHit.position.y = 1.45;
  cartGroup.add(cartHit);
  scene.add(cartGroup);
  registerInteract(cartHit, { kind: 'cart' }, cartStart, 4.4);

  // ── 7. North Rainbow Bridge + World Lobby (World Store & Trade Post) ───────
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
  const wsBase = new THREE.Mesh(new THREE.BoxGeometry(7.0, 0.5, 4.8), stoneMat);
  wsBase.position.y = 0.25;
  const wsBody = new THREE.Mesh(new THREE.BoxGeometry(6.2, 2.6, 3.8), creamMat);
  wsBody.position.y = 1.75;
  for (const px of [-3.05, 3.05]) {
    for (const pz of [-1.85, 1.85]) {
      const pilaster = new THREE.Mesh(new THREE.BoxGeometry(0.28, 2.6, 0.28), woodDarkMat);
      pilaster.position.set(px, 1.75, pz);
      wsGroup.add(pilaster);
    }
  }
  const wsWinL = new THREE.Mesh(new THREE.BoxGeometry(1.4, 1.2, 0.12), lanternGlowMat);
  wsWinL.position.set(-1.6, 1.85, 1.9);
  const wsWinR = new THREE.Mesh(new THREE.BoxGeometry(1.4, 1.2, 0.12), lanternGlowMat);
  wsWinR.position.set(1.6, 1.85, 1.9);
  const wsDoor = new THREE.Mesh(new THREE.BoxGeometry(1.1, 1.8, 0.16), woodDarkMat);
  wsDoor.position.set(0, 1.4, 1.9);
  const wsRoof = new THREE.Mesh(new THREE.BoxGeometry(7.1, 0.45, 4.7), bronzeMat);
  wsRoof.position.y = 3.25;
  const wsRoofTrim = new THREE.Mesh(new THREE.BoxGeometry(7.2, 0.12, 4.8), brassMat);
  wsRoofTrim.position.y = 3.05;
  wsGroup.add(wsBase, wsBody, wsWinL, wsWinR, wsDoor, wsRoof, wsRoofTrim);
  addDoubleSign(wsGroup, 4.4, 1.0, 0.22, 4.05, 1.95, 'WORLD STORE', 'Weather · Pets · Land', 'slate');

  const wsHit = new THREE.Mesh(new THREE.BoxGeometry(7.4, 4.2, 5.2), new THREE.MeshBasicMaterial({ visible: false }));
  wsHit.position.y = 2.0;
  wsGroup.add(wsHit);
  lobbyGroup.add(wsGroup);
  registerInteract(wsHit, { kind: 'worldStore', tab: 'store' }, new THREE.Vector3(-9, 0, -45), 5.2);

  // Trade Post Pavilion (east side of lobby)
  const tpGroup = new THREE.Group();
  tpGroup.position.set(9, 0, -2);
  const tpBase = new THREE.Mesh(new THREE.BoxGeometry(4.8, 0.45, 4.6), stoneMat);
  tpBase.position.y = 0.22;
  const tpPillarL = new THREE.Mesh(new THREE.BoxGeometry(0.42, 2.35, 0.42), woodDarkMat);
  tpPillarL.position.set(-1.65, 1.4, 0);
  const tpPillarR = new THREE.Mesh(new THREE.BoxGeometry(0.42, 2.35, 0.42), woodDarkMat);
  tpPillarR.position.set(1.65, 1.4, 0);
  const tpCounter = new THREE.Mesh(new THREE.BoxGeometry(2.6, 0.9, 1.2), woodMat);
  tpCounter.position.set(0, 0.88, 0);
  const tpScaleStand = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.14, 0.55, 8), brassMat);
  tpScaleStand.position.set(0, 1.6, 0);
  const tpScaleBeam = new THREE.Mesh(new THREE.BoxGeometry(0.75, 0.05, 0.05), brassMat);
  tpScaleBeam.position.set(0, 1.85, 0);
  const tpRoof = new THREE.Mesh(new THREE.BoxGeometry(5.0, 0.35, 3.6), bronzeMat);
  tpRoof.position.y = 2.75;
  const tpTrim = new THREE.Mesh(new THREE.BoxGeometry(5.08, 0.1, 3.68), brassMat);
  tpTrim.position.y = 2.58;
  tpGroup.add(tpBase, tpPillarL, tpPillarR, tpCounter, tpScaleStand, tpScaleBeam, tpRoof, tpTrim);
  tpGroup.add(buildLantern(1.8, 2.1, 1.1));
  addDoubleSign(tpGroup, 3.6, 0.9, 0.2, 3.45, 1.2, 'TRADE POST', 'Co-Op with Maya', 'forest');

  const tpHit = new THREE.Mesh(new THREE.BoxGeometry(5.2, 3.6, 5.2), new THREE.MeshBasicMaterial({ visible: false }));
  tpHit.position.y = 1.6;
  tpGroup.add(tpHit);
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

    const startVec =
      slotId === 'south1'
        ? new THREE.Vector3(0, 0, 39)
        : slotId === 'far_east'
          ? new THREE.Vector3(46, 0, 0)
          : new THREE.Vector3(cx, 0, cz).normalize().multiplyScalar(23);
    const endVec = new THREE.Vector3(cx, 0, cz);
    const mid = startVec.clone().add(endVec).multiplyScalar(0.5);
    const len = startVec.distanceTo(endVec);
    const bridge = new THREE.Mesh(new THREE.BoxGeometry(3.4, 0.28, Math.max(2, len)), stoneMat);
    bridge.position.set(mid.x, -0.05, mid.z);
    bridge.lookAt(endVec.x, -0.05, endVec.z);
    g.add(bridge);

    scene.add(g);
    builtLandGroups[slotId] = g;
  };

  // ── 8B. East Obsidian Bridge & Boss Citadel Arena ─────────────────────────
  const obsidianMat = new THREE.MeshStandardMaterial({ color: '#212636', roughness: 0.78, metalness: 0.16 });
  const basaltDarkMat = new THREE.MeshStandardMaterial({ color: '#141724', roughness: 0.85, metalness: 0.12 });
  const runeVioletMat = new THREE.MeshStandardMaterial({
    color: '#9f6dff',
    emissive: '#8146ff',
    emissiveIntensity: 0.72,
    roughness: 0.3,
  });

  const citadelEnv = new THREE.Group();
  const [acx, , acz] = BOSS_ARENA_CENTER;
  const bridgeCenterX = (BOSS_BRIDGE_BOUNDS.minX + BOSS_BRIDGE_BOUNDS.maxX) * 0.5;
  const bridgeCenterZ = (BOSS_BRIDGE_BOUNDS.minZ + BOSS_BRIDGE_BOUNDS.maxZ) * 0.5;
  const bridgeWidthX = BOSS_BRIDGE_BOUNDS.maxX - BOSS_BRIDGE_BOUNDS.minX;
  const bridgeDepthZ = BOSS_BRIDGE_BOUNDS.maxZ - BOSS_BRIDGE_BOUNDS.minZ;

  const eastBridgeDeck = new THREE.Mesh(
    new THREE.BoxGeometry(bridgeWidthX + 1.5, 0.52, bridgeDepthZ),
    obsidianMat,
  );
  eastBridgeDeck.position.set(bridgeCenterX, -0.26, bridgeCenterZ);
  eastBridgeDeck.receiveShadow = !isSoftwareGl;
  citadelEnv.add(eastBridgeDeck);

  for (const cz of [BOSS_BRIDGE_BOUNDS.minZ + 0.35, BOSS_BRIDGE_BOUNDS.maxZ - 0.35]) {
    const curb = new THREE.Mesh(new THREE.BoxGeometry(bridgeWidthX + 1.5, 0.36, 0.34), basaltDarkMat);
    curb.position.set(bridgeCenterX, 0.16, cz);
    citadelEnv.add(curb);
    for (const bx of [26, 30, 34]) {
      const post = new THREE.Mesh(new THREE.BoxGeometry(0.32, 1.1, 0.32), basaltDarkMat);
      post.position.set(bx, 0.55, cz);
      const flame = new THREE.Mesh(new THREE.OctahedronGeometry(0.24, 0), runeVioletMat);
      flame.position.set(bx, 1.32, cz);
      citadelEnv.add(post, flame);
    }
  }

  const arenaSize = BOSS_ARENA_HALF_SIZE * 2;
  const citadelDeck = new THREE.Mesh(new THREE.BoxGeometry(arenaSize, 2.6, arenaSize), obsidianMat);
  citadelDeck.position.set(acx, -1.3, acz);
  citadelDeck.receiveShadow = !isSoftwareGl;
  const citadelUnder = new THREE.Mesh(new THREE.ConeGeometry(arenaSize * 0.42, 7.2, 6), basaltDarkMat);
  citadelUnder.rotation.x = Math.PI;
  citadelUnder.position.set(acx, -5.8, acz);
  const arenaFloorRing = new THREE.Mesh(
    new THREE.RingGeometry(10.8, 11.45, 42),
    new THREE.MeshBasicMaterial({ color: '#78e0ff', transparent: true, opacity: 0.38, side: THREE.DoubleSide }),
  );
  arenaFloorRing.rotation.x = -Math.PI / 2;
  arenaFloorRing.position.set(acx, 0.04, acz);
  citadelEnv.add(citadelDeck, citadelUnder, arenaFloorRing);

  // 6 Obsidian Rune Pillars crowned with crystals around the arena perimeter
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + Math.PI / 6;
    const px = acx + Math.cos(a) * 12.2;
    const pz = acz + Math.sin(a) * 12.2;
    const pShaft = new THREE.Mesh(new THREE.BoxGeometry(1.3, 4.4, 1.3), basaltDarkMat);
    pShaft.position.set(px, 2.2, pz);
    const pCap = new THREE.Mesh(new THREE.BoxGeometry(1.6, 0.38, 1.6), obsidianMat);
    pCap.position.set(px, 4.5, pz);
    const pCrystal = new THREE.Mesh(new THREE.OctahedronGeometry(0.65, 0), runeVioletMat);
    pCrystal.scale.set(0.7, 1.6, 0.7);
    pCrystal.position.set(px, 5.4, pz);
    citadelEnv.add(pShaft, pCap, pCrystal);
  }

  // Boss Summon Altar near Citadel West Entrance
  const altarPos = new THREE.Vector3(38.2, 0, -17.0);
  const altarGroup = new THREE.Group();
  altarGroup.position.copy(altarPos);
  const altarBase = new THREE.Mesh(new THREE.BoxGeometry(2.2, 0.95, 2.2), basaltDarkMat);
  altarBase.position.y = 0.48;
  const altarOrb = new THREE.Mesh(new THREE.OctahedronGeometry(0.55, 0), runeVioletMat);
  altarOrb.position.y = 1.65;
  addDoubleSign(altarGroup, 2.8, 0.72, 0.16, 2.45, 0, 'BOSS CITADEL', 'Summon · Skills [Q][R][C]', 'slate');
  const altarHit = new THREE.Mesh(new THREE.BoxGeometry(2.8, 2.8, 2.8), new THREE.MeshBasicMaterial({ visible: false }));
  altarHit.position.y = 1.4;
  altarGroup.add(altarBase, altarOrb, altarHit);
  citadelEnv.add(altarGroup);
  registerInteract(altarHit, { kind: 'bossAltar' }, altarPos, 3.8);

  scene.add(citadelEnv);

  // ── 9. Articulated Gardener Player, Co-Op Partner Maya & Flying Pet ────────
  interface CharacterRig {
    group: THREE.Group;
    leftLegPivot: THREE.Group;
    rightLegPivot: THREE.Group;
    leftArmPivot: THREE.Group;
    rightArmPivot: THREE.Group;
    wateringCanGroup: THREE.Group;
    bladeGroup: THREE.Group;
    aegisShieldMesh: THREE.Mesh;
  }

  const buildCharacter = (
    shirtColor: string,
    apronColor: string,
    hatColor: string,
    ribbonColor: string,
    hasTools: boolean,
  ): CharacterRig => {
    const g = new THREE.Group();
    const shadow = new THREE.Mesh(
      new THREE.CircleGeometry(0.62, 16),
      new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.28, depthWrite: false }),
    );
    shadow.rotation.x = -Math.PI / 2;
    shadow.position.y = 0.02;

    const bootMat = new THREE.MeshStandardMaterial({ color: '#4b311e', roughness: 0.8 });
    const legMat = new THREE.MeshStandardMaterial({ color: '#394b59', roughness: 0.8 });
    const skinMat = new THREE.MeshStandardMaterial({ color: '#ffd9b8', roughness: 0.65 });
    const eyeMat = new THREE.MeshStandardMaterial({ color: '#1b241f', roughness: 0.3 });

    const buildLegPivot = (lx: number) => {
      const hip = new THREE.Group();
      hip.position.set(lx, 0.56, 0);
      const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.1, 0.1, 0.42, 8), legMat);
      leg.position.set(0, -0.21, 0);
      const boot = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.16, 0.28), bootMat);
      boot.position.set(0, -0.48, 0.03);
      hip.add(leg, boot);
      return hip;
    };
    const leftLegPivot = buildLegPivot(-0.15);
    const rightLegPivot = buildLegPivot(0.15);

    const torso = new THREE.Mesh(
      new THREE.CylinderGeometry(0.28, 0.32, 0.68, 12),
      new THREE.MeshStandardMaterial({ color: shirtColor, roughness: 0.72 }),
    );
    torso.position.y = 0.88;
    torso.castShadow = !isSoftwareGl;

    const apron = new THREE.Mesh(
      new THREE.BoxGeometry(0.44, 0.56, 0.12),
      new THREE.MeshStandardMaterial({ color: apronColor, roughness: 0.78 }),
    );
    apron.position.set(0, 0.82, 0.26);

    const armMat = new THREE.MeshStandardMaterial({ color: shirtColor, roughness: 0.72 });
    const leftArmPivot = new THREE.Group();
    leftArmPivot.position.set(-0.36, 1.06, 0.04);
    const armL = new THREE.Mesh(new THREE.CapsuleGeometry(0.08, 0.32, 4, 8), armMat);
    armL.position.set(0, -0.18, 0);
    armL.rotation.z = 0.14;
    leftArmPivot.add(armL);

    const rightArmPivot = new THREE.Group();
    rightArmPivot.position.set(0.36, 1.06, 0.06);
    const armR = new THREE.Mesh(new THREE.CapsuleGeometry(0.08, 0.32, 4, 8), armMat);
    armR.position.set(0, -0.18, 0);
    armR.rotation.z = -0.16;
    rightArmPivot.add(armR);

    const wateringCanGroup = new THREE.Group();
    wateringCanGroup.position.set(0.08, -0.44, 0.14);

    const bladeGroup = new THREE.Group();
    bladeGroup.position.set(0.05, -0.38, 0.16);
    bladeGroup.visible = false;

    if (hasTools) {
      // Watering Can
      const canProfile = [
        new THREE.Vector2(0.01, -0.13),
        new THREE.Vector2(0.14, -0.13),
        new THREE.Vector2(0.17, -0.02),
        new THREE.Vector2(0.14, 0.1),
        new THREE.Vector2(0.11, 0.14),
      ];
      const canBody = new THREE.Mesh(new THREE.LatheGeometry(canProfile, 10), brassMat);
      const spoutCurve = new THREE.CatmullRomCurve3([
        new THREE.Vector3(0, -0.07, 0.13),
        new THREE.Vector3(0, 0.02, 0.24),
        new THREE.Vector3(0, 0.12, 0.34),
      ]);
      const canSpout = new THREE.Mesh(new THREE.TubeGeometry(spoutCurve, 6, 0.025, 6, false), copperMat);
      const roseHead = new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.025, 0.05, 8), brassMat);
      roseHead.rotation.x = Math.PI / 3;
      roseHead.position.set(0, 0.13, 0.36);
      const canHandle = new THREE.Mesh(new THREE.TorusGeometry(0.11, 0.018, 5, 10, Math.PI), copperMat);
      canHandle.rotation.y = Math.PI / 2;
      canHandle.position.set(0, 0.13, 0);
      wateringCanGroup.add(canBody, canSpout, roseHead, canHandle);

      // Procedural Celestial Blade (immediately visible, swapped by Tool_CelestialBlade.glb when loaded)
      const fallbackBlade = new THREE.Group();
      const grip = new THREE.Mesh(new THREE.CylinderGeometry(0.036, 0.04, 0.32, 8), woodDarkMat);
      const guard = new THREE.Mesh(new THREE.BoxGeometry(0.46, 0.09, 0.14), brassMat);
      guard.position.y = 0.18;
      const gem = new THREE.Mesh(
        new THREE.OctahedronGeometry(0.08, 0),
        new THREE.MeshStandardMaterial({ color: '#58e2ff', emissive: '#38bdf8', emissiveIntensity: 0.7 }),
      );
      gem.position.y = 0.18;
      const steel = new THREE.Mesh(
        new THREE.BoxGeometry(0.14, 1.08, 0.045),
        new THREE.MeshStandardMaterial({ color: '#dceeff', emissive: '#64d2ff', emissiveIntensity: 0.22, metalness: 0.7, roughness: 0.2 }),
      );
      steel.position.y = 0.74;
      const tip = new THREE.Mesh(
        new THREE.ConeGeometry(0.08, 0.26, 4),
        new THREE.MeshStandardMaterial({ color: '#e6f6ff', emissive: '#58e2ff', emissiveIntensity: 0.35, metalness: 0.7, roughness: 0.2 }),
      );
      tip.rotation.y = Math.PI / 4;
      tip.scale.set(1.2, 1, 0.45);
      tip.position.y = 1.41;
      fallbackBlade.add(grip, guard, gem, steel, tip);
      fallbackBlade.rotation.x = Math.PI * 0.42;
      bladeGroup.add(fallbackBlade);

      rightArmPivot.add(wateringCanGroup, bladeGroup);
    }

    const head = new THREE.Mesh(new THREE.SphereGeometry(0.32, 14, 14), skinMat);
    head.position.y = 1.5;

    for (const ex of [-0.1, 0.1]) {
      const eye = new THREE.Mesh(new THREE.SphereGeometry(0.038, 8, 8), eyeMat);
      eye.position.set(ex, 1.52, 0.29);
      g.add(eye);
    }

    const hatMat = new THREE.MeshStandardMaterial({ color: hatColor, roughness: 0.72 });
    const brim = new THREE.Mesh(new THREE.CylinderGeometry(0.54, 0.56, 0.07, 16), hatMat);
    brim.position.y = 1.75;
    const crown = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.34, 0.26, 14), hatMat);
    crown.position.y = 1.91;
    const ribbon = new THREE.Mesh(
      new THREE.CylinderGeometry(0.35, 0.35, 0.07, 14),
      new THREE.MeshStandardMaterial({ color: ribbonColor, roughness: 0.6 }),
    );
    ribbon.position.y = 1.81;

    const aegisShieldMesh = new THREE.Mesh(
      new THREE.SphereGeometry(1.18, 18, 14),
      new THREE.MeshBasicMaterial({ color: '#4ff3e8', transparent: true, opacity: 0.28, wireframe: true }),
    );
    aegisShieldMesh.position.y = 1.02;
    aegisShieldMesh.visible = false;

    g.add(shadow, leftLegPivot, rightLegPivot, torso, apron, leftArmPivot, rightArmPivot, head, brim, crown, ribbon, aegisShieldMesh);
    return { group: g, leftLegPivot, rightLegPivot, leftArmPivot, rightArmPivot, wateringCanGroup, bladeGroup, aegisShieldMesh };
  };

  const playerRig = buildCharacter('#2a7a52', '#f4efe3', '#e5c687', '#1d6342', true);
  const playerMesh = playerRig.group;
  playerMesh.position.set(0, 0, 5.5);
  scene.add(playerMesh);

  const mayaRig = buildCharacter('#b04d6c', '#faf6ec', '#f5efe2', '#9c4c63', false);
  const mayaMesh = mayaRig.group;
  mayaMesh.position.set(9, 0, -40);
  scene.add(mayaMesh);

  // Sculpted Anatomical Flying Dragon / Sky Companion Pet (+ Pet_drake.glb rig)
  const petBodyMat = new THREE.MeshStandardMaterial({ color: '#dc96f0', roughness: 0.42, metalness: 0.1 });
  const petWingMat = new THREE.MeshStandardMaterial({ color: '#aa6ed2', roughness: 0.48, side: THREE.DoubleSide });
  const petAccentMat = new THREE.MeshStandardMaterial({
    color: '#ffe09b',
    emissive: '#ffe09b',
    emissiveIntensity: 0.45,
    roughness: 0.25,
  });

  const procPet = buildDragonVisual(petBodyMat, petWingMat, petAccentMat);
  const petGroup = new THREE.Group();
  petGroup.add(procPet.group);
  petGroup.visible = false;
  scene.add(petGroup);
  let glbDrakeRig: {
    group: THREE.Group;
    wingL: THREE.Group | null;
    wingR: THREE.Group | null;
    tail: THREE.Group | null;
  } | null = null;
  let lastPetKey: string | null = null;

  // ── 9B. Articulated Raid Boss & Combat Telegraph / VFX Stage ──────────────
  const bossGroup = new THREE.Group();
  bossGroup.position.set(BOSS_ARENA_CENTER[0], 0, BOSS_ARENA_CENTER[2]);
  scene.add(bossGroup);

  const bossShadow = new THREE.Mesh(
    new THREE.CircleGeometry(2.4, 20),
    new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.38, depthWrite: false }),
  );
  bossShadow.rotation.x = -Math.PI / 2;
  bossShadow.position.y = 0.05;
  bossGroup.add(bossShadow);

  const bossHitMesh = new THREE.Mesh(
    new THREE.CylinderGeometry(2.6, 2.8, 5.8, 12),
    new THREE.MeshBasicMaterial({ visible: false }),
  );
  bossHitMesh.position.y = 2.9;
  bossGroup.add(bossHitMesh);
  registerInteract(bossHitMesh, { kind: 'boss' }, new THREE.Vector3(acx, 0, acz), 8);

  // Variant 1: Procedural Elder Crystal Golem (swapped seamlessly by Boss_crystal_golem.glb once loaded!)
  const golemStoneMat = new THREE.MeshStandardMaterial({ color: '#455264', roughness: 0.72, metalness: 0.18 });
  const golemCoreMat = new THREE.MeshStandardMaterial({ color: '#62e8ff', emissive: '#38bdf8', emissiveIntensity: 0.78, roughness: 0.2 });
  const procGolemGroup = new THREE.Group();
  const pgTorso = new THREE.Mesh(new THREE.DodecahedronGeometry(1.5, 0), golemStoneMat);
  pgTorso.scale.set(1.15, 1.35, 0.9);
  pgTorso.position.y = 3.1;
  const pgChestCore = new THREE.Mesh(new THREE.OctahedronGeometry(0.6, 0), golemCoreMat);
  pgChestCore.position.set(0, 3.1, 0.95);
  const pgHead = new THREE.Mesh(new THREE.BoxGeometry(1.1, 1.0, 1.0), golemStoneMat);
  pgHead.position.set(0, 4.7, 0.15);
  const pgVisor = new THREE.Mesh(new THREE.BoxGeometry(0.82, 0.24, 0.15), golemCoreMat);
  pgVisor.position.set(0, 4.72, 0.65);

  const pgLLeg = new THREE.Group(); pgLLeg.position.set(-0.85, 1.85, 0);
  const pgLLegMesh = new THREE.Mesh(new THREE.BoxGeometry(0.85, 1.85, 0.95), golemStoneMat);
  pgLLegMesh.position.y = -0.92; pgLLeg.add(pgLLegMesh);
  const pgRLeg = new THREE.Group(); pgRLeg.position.set(0.85, 1.85, 0);
  const pgRLegMesh = new THREE.Mesh(new THREE.BoxGeometry(0.85, 1.85, 0.95), golemStoneMat);
  pgRLegMesh.position.y = -0.92; pgRLeg.add(pgRLegMesh);

  const pgLArm = new THREE.Group(); pgLArm.position.set(-1.95, 3.85, 0);
  const pgLArmMesh = new THREE.Mesh(new THREE.BoxGeometry(0.82, 2.2, 0.82), golemStoneMat);
  pgLArmMesh.position.y = -1.0;
  const pgLSpire = new THREE.Mesh(new THREE.ConeGeometry(0.45, 1.25, 5), golemCoreMat);
  pgLSpire.position.set(-0.2, 0.45, 0); pgLSpire.rotation.z = 0.35;
  pgLArm.add(pgLArmMesh, pgLSpire);

  const pgRArm = new THREE.Group(); pgRArm.position.set(1.95, 3.85, 0);
  const pgRArmMesh = new THREE.Mesh(new THREE.BoxGeometry(0.82, 2.2, 0.82), golemStoneMat);
  pgRArmMesh.position.y = -1.0;
  const pgRSpire = new THREE.Mesh(new THREE.ConeGeometry(0.45, 1.25, 5), golemCoreMat);
  pgRSpire.position.set(0.2, 0.45, 0); pgRSpire.rotation.z = -0.35;
  const pgHammerStick = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.12, 2.6, 8), woodDarkMat);
  pgHammerStick.rotation.x = Math.PI / 2; pgHammerStick.position.set(0, -1.95, 0.8);
  const pgHammerHead = new THREE.Mesh(new THREE.BoxGeometry(0.95, 0.95, 1.35), golemCoreMat);
  pgHammerHead.position.set(0, -1.95, 2.05);
  pgRArm.add(pgRArmMesh, pgRSpire, pgHammerStick, pgHammerHead);

  procGolemGroup.add(pgTorso, pgChestCore, pgHead, pgVisor, pgLLeg, pgRLeg, pgLArm, pgRArm);
  bossGroup.add(procGolemGroup);

  interface GlbBossRig {
    group: THREE.Group;
    lArm: THREE.Group | null;
    rArm: THREE.Group | null;
    lLeg: THREE.Group | null;
    rLeg: THREE.Group | null;
    emissiveMeshes: THREE.MeshStandardMaterial[];
  }
  let glbGolemRig: GlbBossRig | null = null;

  // Variant 2: Ignis Sky Wyrm Boss
  const wyrmBodyMat = new THREE.MeshStandardMaterial({ color: '#b83226', roughness: 0.42, metalness: 0.16 });
  const wyrmWingMat = new THREE.MeshStandardMaterial({ color: '#781f18', roughness: 0.48, side: THREE.DoubleSide });
  const wyrmCoreMat = new THREE.MeshStandardMaterial({ color: '#ffb844', emissive: '#ff8a24', emissiveIntensity: 0.72, roughness: 0.25 });
  const wyrmVisual = buildDragonVisual(wyrmBodyMat, wyrmWingMat, wyrmCoreMat);
  wyrmVisual.group.scale.setScalar(2.6);
  wyrmVisual.group.position.y = 2.8;
  wyrmVisual.group.visible = false;
  bossGroup.add(wyrmVisual.group);

  // Variant 3: Void Aether Overlord Boss
  const overlordGroup = new THREE.Group();
  const ovMat = new THREE.MeshStandardMaterial({ color: '#2b1e48', roughness: 0.46, metalness: 0.25 });
  const ovCoreMat = new THREE.MeshStandardMaterial({ color: '#cf8cff', emissive: '#a855f7', emissiveIntensity: 0.82, roughness: 0.2 });
  const ovRobe = new THREE.Mesh(new THREE.ConeGeometry(1.5, 3.6, 8), ovMat);
  ovRobe.position.y = 1.9;
  const ovCore = new THREE.Mesh(new THREE.OctahedronGeometry(0.65, 0), ovCoreMat);
  ovCore.position.y = 3.2;
  const ovCrown = new THREE.Mesh(new THREE.SphereGeometry(0.62, 10, 10), ovMat);
  ovCrown.position.y = 4.45;
  const ovRing1 = new THREE.Mesh(new THREE.TorusGeometry(2.2, 0.1, 8, 28), ovCoreMat);
  ovRing1.position.y = 3.2;
  const ovRing2 = new THREE.Mesh(new THREE.TorusGeometry(1.75, 0.08, 8, 24), brassMat);
  ovRing2.position.y = 3.2;
  const ovLArm = new THREE.Group(); ovLArm.position.set(-1.35, 3.5, 0);
  const ovLArmM = new THREE.Mesh(new THREE.BoxGeometry(0.45, 1.5, 0.45), ovMat); ovLArmM.position.y = -0.7;
  ovLArm.add(ovLArmM);
  const ovRArm = new THREE.Group(); ovRArm.position.set(1.35, 3.5, 0);
  const ovRArmM = new THREE.Mesh(new THREE.BoxGeometry(0.45, 1.5, 0.45), ovMat); ovRArmM.position.y = -0.7;
  const ovStaff = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.08, 3.8, 8), brassMat);
  ovStaff.rotation.x = Math.PI / 2; ovStaff.position.set(0, -1.2, 0.8);
  const ovOrb = new THREE.Mesh(new THREE.SphereGeometry(0.32, 10, 10), ovCoreMat);
  ovOrb.position.set(0, -1.2, 2.7);
  ovRArm.add(ovRArmM, ovStaff, ovOrb);
  overlordGroup.add(ovRobe, ovCore, ovCrown, ovRing1, ovRing2, ovLArm, ovRArm);
  overlordGroup.visible = false;
  bossGroup.add(overlordGroup);

  // Boss Attack Telegraphs & Active Skill VFX Meshes
  const tgOuterRing = new THREE.Mesh(
    new THREE.RingGeometry(0.86, 1.0, 40),
    new THREE.MeshBasicMaterial({ color: '#ff4455', transparent: true, opacity: 0.78, side: THREE.DoubleSide }),
  );
  tgOuterRing.rotation.x = -Math.PI / 2;
  tgOuterRing.visible = false;
  scene.add(tgOuterRing);

  const tgFillDisc = new THREE.Mesh(
    new THREE.CircleGeometry(1.0, 36),
    new THREE.MeshBasicMaterial({ color: '#ff6b4a', transparent: true, opacity: 0.32, side: THREE.DoubleSide }),
  );
  tgFillDisc.rotation.x = -Math.PI / 2;
  tgFillDisc.visible = false;
  scene.add(tgFillDisc);

  const eruptionRings: THREE.Mesh[] = Array.from({ length: 3 }, () => {
    const m = new THREE.Mesh(
      new THREE.RingGeometry(2.3, 3.1, 24),
      new THREE.MeshBasicMaterial({ color: '#ff9632', transparent: true, opacity: 0.78, side: THREE.DoubleSide }),
    );
    m.rotation.x = -Math.PI / 2;
    m.visible = false;
    scene.add(m);
    return m;
  });

  const slashWaveMesh = new THREE.Mesh(
    new THREE.TorusGeometry(2.8, 0.22, 8, 24, Math.PI * 1.15),
    new THREE.MeshBasicMaterial({ color: '#4de4ff', transparent: true, opacity: 0.9 }),
  );
  slashWaveMesh.rotation.x = Math.PI / 2;
  slashWaveMesh.visible = false;
  scene.add(slashWaveMesh);

  const starfallMeteors: THREE.Mesh[] = Array.from({ length: 3 }, () => {
    const m = new THREE.Mesh(
      new THREE.SphereGeometry(0.7, 10, 10),
      new THREE.MeshBasicMaterial({ color: '#ffd048', transparent: true, opacity: 0.92 }),
    );
    m.visible = false;
    scene.add(m);
    return m;
  });

  const petBoltGeo = new THREE.CylinderGeometry(0.08, 0.08, 1, 6);
  petBoltGeo.rotateX(Math.PI / 2);
  const petBoltMesh = new THREE.Mesh(
    petBoltGeo,
    new THREE.MeshBasicMaterial({ color: '#6ee7ff', transparent: true, opacity: 0.88 }),
  );
  petBoltMesh.visible = false;
  scene.add(petBoltMesh);

  // Async GLB Loader for real sculpted Blade, Boss Crystal Golem, and Night Drake
  const gltfLoader = new GLTFLoader();

  const attachNamesToPivot = (rootObj: THREE.Object3D, names: string[], pivotLocal: THREE.Vector3): THREE.Group | null => {
    const matched: THREE.Object3D[] = [];
    for (const n of names) {
      const obj = rootObj.getObjectByName(n);
      if (obj) matched.push(obj);
    }
    if (matched.length === 0) return null;
    rootObj.updateMatrixWorld(true);
    const pivot = new THREE.Group();
    pivot.position.copy(pivotLocal);
    rootObj.add(pivot);
    pivot.updateMatrixWorld(true);
    for (const m of matched) {
      pivot.attach(m);
    }
    return pivot;
  };

  gltfLoader.load(
    '/previews/results/Tool_CelestialBlade.glb',
    (gltf) => {
      if (disposed) return;
      const model = gltf.scene;
      const box = new THREE.Box3().setFromObject(model);
      const size = box.getSize(new THREE.Vector3());
      const maxDim = Math.max(size.x, size.y, size.z, 0.01);
      const sc = 1.65 / maxDim;
      model.scale.setScalar(sc);
      const box2 = new THREE.Box3().setFromObject(model);
      const c2 = box2.getCenter(new THREE.Vector3());
      model.position.set(-c2.x, -box2.min.y - 0.12, -c2.z);
      const wrapper = new THREE.Group();
      wrapper.add(model);
      wrapper.rotation.x = Math.PI * 0.42;
      playerRig.bladeGroup.clear();
      playerRig.bladeGroup.add(wrapper);
    },
    undefined,
    () => {},
  );

  gltfLoader.load(
    '/previews/results/Boss_crystal_golem.glb',
    (gltf) => {
      if (disposed) return;
      const model = gltf.scene;
      model.rotation.y = Math.PI;
      model.updateMatrixWorld(true);
      const box = new THREE.Box3().setFromObject(model);
      const size = box.getSize(new THREE.Vector3());
      const maxDim = Math.max(size.x, size.y, size.z, 0.01);
      const sc = 5.2 / maxDim;
      model.scale.setScalar(sc);
      model.updateMatrixWorld(true);
      const box2 = new THREE.Box3().setFromObject(model);
      const c2 = box2.getCenter(new THREE.Vector3());
      model.position.set(-c2.x, -box2.min.y, -c2.z);

      const rigRoot = new THREE.Group();
      rigRoot.add(model);
      rigRoot.updateMatrixWorld(true);

      const jointWorldPos = (name: string, fallback: THREE.Vector3, topBias = 0.25): THREE.Vector3 => {
        const obj = rigRoot.getObjectByName(name);
        if (!obj) return fallback;
        const b = new THREE.Box3().setFromObject(obj);
        const c = b.getCenter(new THREE.Vector3());
        c.y += (b.max.y - b.min.y) * topBias;
        return c;
      };

      const lArm = attachNamesToPivot(
        rigRoot,
        ['Pauldron_L', 'CrystalCluster_L', 'UpperArm_L', 'Forearm_L', 'Fist_L'],
        jointWorldPos('UpperArm_L', new THREE.Vector3(-1.8, 3.8, 0)),
      );
      const rArm = attachNamesToPivot(
        rigRoot,
        ['Pauldron_R', 'CrystalCluster_R', 'UpperArm_R', 'Forearm_R', 'Fist_R', 'HammerHandle', 'HammerHead'],
        jointWorldPos('UpperArm_R', new THREE.Vector3(1.8, 3.8, 0)),
      );
      const lLeg = attachNamesToPivot(
        rigRoot,
        ['Thigh_L', 'Knee_L', 'Shin_L', 'Foot_L'],
        jointWorldPos('Thigh_L', new THREE.Vector3(-0.85, 1.8, 0)),
      );
      const rLeg = attachNamesToPivot(
        rigRoot,
        ['Thigh_R', 'Knee_R', 'Shin_R', 'Foot_R'],
        jointWorldPos('Thigh_R', new THREE.Vector3(0.85, 1.8, 0)),
      );

      const emissiveMeshes: THREE.MeshStandardMaterial[] = [];
      rigRoot.traverse((child) => {
        if ((child as THREE.Mesh).isMesh) {
          const mat = (child as THREE.Mesh).material;
          if (mat && (mat as THREE.MeshStandardMaterial).isMeshStandardMaterial) {
            emissiveMeshes.push(mat as THREE.MeshStandardMaterial);
          }
        }
      });

      rigRoot.visible = false;
      bossGroup.add(rigRoot);
      glbGolemRig = { group: rigRoot, lArm, rArm, lLeg, rLeg, emissiveMeshes };
    },
    undefined,
    () => {},
  );

  gltfLoader.load(
    '/previews/results/Pet_drake.glb',
    (gltf) => {
      if (disposed) return;
      const model = gltf.scene;
      const box = new THREE.Box3().setFromObject(model);
      const size = box.getSize(new THREE.Vector3());
      const maxDim = Math.max(size.x, size.y, size.z, 0.01);
      const sc = 2.0 / maxDim;
      model.scale.setScalar(sc);
      model.updateMatrixWorld(true);
      const box2 = new THREE.Box3().setFromObject(model);
      const c2 = box2.getCenter(new THREE.Vector3());
      model.position.set(-c2.x, -c2.y, -c2.z);

      const rigRoot = new THREE.Group();
      rigRoot.add(model);
      rigRoot.updateMatrixWorld(true);

      const findPivot = (name: string, fallback: THREE.Vector3, innerXShift = 0): THREE.Vector3 => {
        const obj = rigRoot.getObjectByName(name);
        if (!obj) return fallback;
        const b = new THREE.Box3().setFromObject(obj);
        const c = b.getCenter(new THREE.Vector3());
        c.x += (b.max.x - b.min.x) * innerXShift;
        return c;
      };

      const wingL = attachNamesToPivot(rigRoot, ['Wing_L'], findPivot('Wing_L', new THREE.Vector3(-0.3, 0.2, 0), 0.35));
      const wingR = attachNamesToPivot(rigRoot, ['Wing_R'], findPivot('Wing_R', new THREE.Vector3(0.3, 0.2, 0), -0.35));
      const tail = attachNamesToPivot(rigRoot, ['Tail', 'Tail_Spade'], findPivot('Tail', new THREE.Vector3(0, 0, -0.45), 0));

      rigRoot.visible = false;
      petGroup.add(rigRoot);
      glbDrakeRig = { group: rigRoot, wingL, wingR, tail };
    },
    undefined,
    () => {},
  );

  let lastAnimSeq = -1;
  let swordSwingAnim = 0;
  let slashVfxTimer = 0;
  let slashVfxPos = new THREE.Vector3();
  let starfallVfxTimer = 0;
  let starfallTargetPos = new THREE.Vector3();
  let walkPhase = 0;
  let cameraTrauma = 0;
  let lastRespawnSeq = 0;
  let lastSlamTriggeredAt = -99;
  let lastHurtTriggeredAt = -99;
  let lastPetBoltTriggeredAt = -99;
  let prevBossX = BOSS_ARENA_CENTER[0];
  let prevBossZ = BOSS_ARENA_CENTER[2];
  let bossWalkPhase = 0;

  if (callbacks.onWorldReady) {
    callbacks.onWorldReady({
      warpToBossArena: () => {
        playerMesh.position.set(37.5, 0, -17.0);
        playerVelY.val = 0;
        playerGrounded.val = true;
      },
    });
  }

  // ── 10. Ambient Swallowtail Butterflies ───────────────────────────────────
  const createButterflyWingGeo = (side: -1 | 1): THREE.BufferGeometry => {
    const geom = new THREE.BufferGeometry();
    const s = side;
    const verts = new Float32Array([
      0, 0, 0.08,
      s * 0.26, 0.02, 0.18,
      s * 0.22, 0.01, -0.02,
      s * 0.18, -0.01, -0.18,
      0, 0, -0.1,
    ]);
    const indices = s > 0 ? [0, 1, 2, 0, 2, 4, 4, 2, 3] : [0, 2, 1, 0, 4, 2, 4, 3, 2];
    geom.setAttribute('position', new THREE.BufferAttribute(verts, 3));
    geom.setIndex(indices);
    geom.computeVertexNormals();
    return geom;
  };
  const bfLeftGeo = createButterflyWingGeo(-1);
  const bfRightGeo = createButterflyWingGeo(1);

  const butterflies: ButterflyActor[] = [];
  const bfColors = ['#f288a9', '#f6d265', '#69d2ff', '#c891ff'];
  for (let i = 0; i < 6; i++) {
    const bf = new THREE.Group();
    const wMat = new THREE.MeshStandardMaterial({
      color: bfColors[i % bfColors.length],
      roughness: 0.35,
      side: THREE.DoubleSide,
    });
    const lw = new THREE.Mesh(bfLeftGeo, wMat);
    const rw = new THREE.Mesh(bfRightGeo, wMat);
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
    if (callbacks.getPhase() !== 'playing') return;
    if (e.code === 'Space' && playerGrounded.val) {
      playerVelY.val = 9.5;
      playerGrounded.val = false;
    } else if (e.code === 'KeyE') {
      const near = findNearestAnchor();
      if (near) callbacks.onInteract(near);
    } else if (e.code === 'KeyF') {
      callbacks.onAttackBasic([playerMesh.position.x, playerMesh.position.z]);
    } else if (e.code === 'KeyQ') {
      callbacks.onSkill('slash', [playerMesh.position.x, playerMesh.position.z]);
    } else if (e.code === 'KeyR') {
      callbacks.onSkill('starfall', [playerMesh.position.x, playerMesh.position.z]);
    } else if (e.code === 'KeyC') {
      const prevDash = callbacks.getState().skillCooldowns.dash ?? 0;
      const elapsed = callbacks.getState().elapsed;
      callbacks.onSkill('dash', [playerMesh.position.x, playerMesh.position.z]);
      if (elapsed >= prevDash) {
        const dashDirX = Math.sin(playerMesh.rotation.y);
        const dashDirZ = Math.cos(playerMesh.rotation.y);
        const nextX = playerMesh.position.x + dashDirX * 3.8;
        const nextZ = playerMesh.position.z + dashDirZ * 3.8;
        if (canStandAt(nextX, nextZ, callbacks.getState().ownedLand)) {
          playerMesh.position.x = nextX;
          playerMesh.position.z = nextZ;
        }
      }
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
    if (Math.hypot(x + 19.0, z + 5.8) < 2.2) return false;
    if (x >= -24.5 && x <= 24.5 && z >= -22.5 && z <= 22.5) return true;
    // East Obsidian Bridge + Boss Citadel Arena
    if (
      x >= BOSS_BRIDGE_BOUNDS.minX - 0.5 &&
      x <= BOSS_BRIDGE_BOUNDS.maxX + 0.5 &&
      z >= BOSS_BRIDGE_BOUNDS.minZ + 0.4 &&
      z <= BOSS_BRIDGE_BOUNDS.maxZ - 0.4
    ) {
      return true;
    }
    if (
      Math.abs(x - BOSS_ARENA_CENTER[0]) <= BOSS_ARENA_HALF_SIZE - 0.6 &&
      Math.abs(z - BOSS_ARENA_CENTER[2]) <= BOSS_ARENA_HALF_SIZE - 0.6
    ) {
      return true;
    }
    if (x >= -4.2 && x <= 4.2 && z >= 14 && z <= 30) return true;
    if (x >= -8.2 && x <= 8.2 && z >= 27.5 && z <= 39.5) return true;
    if (x >= -3.2 && x <= 3.2 && z >= -34 && z <= -18) return true;
    if (x >= -15 && x <= 15 && z >= -52.5 && z <= -32) return true;
    for (const id of ownedLand) {
      const slot = LAND_SLOTS.find((l) => l.id === id);
      if (!slot) continue;
      const [cx, , cz] = slot.center;
      const [sx, , sz] = slot.size;
      if (Math.abs(x - cx) <= sx * 0.48 && Math.abs(z - cz) <= sz * 0.48) return true;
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
      callbacks.onTick(dt, {
        x: playerMesh.position.x,
        y: playerMesh.position.y,
        z: playerMesh.position.z,
      });
    }

    const state = callbacks.getState();

    // Handle defeat respawn back to Sky Conservatory safely
    if (state.playerRespawnSeq !== lastRespawnSeq) {
      lastRespawnSeq = state.playerRespawnSeq;
      playerMesh.position.set(0, 0, 5.5);
      playerVelY.val = 0;
      playerGrounded.val = true;
    }

    // Player movement & distance-synced limb swing
    let movingDist = 0;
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
        const speed = state.shieldUntil > state.elapsed ? 16.5 : 13.5;
        const prevPx = playerMesh.position.x;
        const prevPz = playerMesh.position.z;
        const nextX = prevPx + wx * speed * dt;
        const nextZ = prevPz + wz * speed * dt;
        if (canStandAt(nextX, nextZ, state.ownedLand)) {
          playerMesh.position.x = nextX;
          playerMesh.position.z = nextZ;
        } else if (canStandAt(nextX, prevPz, state.ownedLand)) {
          playerMesh.position.x = nextX;
        } else if (canStandAt(prevPx, nextZ, state.ownedLand)) {
          playerMesh.position.z = nextZ;
        }
        movingDist = Math.hypot(playerMesh.position.x - prevPx, playerMesh.position.z - prevPz);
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

    // Trigger combat swing / VFX / camera trauma on new attacks or boss slams
    if (state.boss.lastSkillSeq !== lastAnimSeq) {
      lastAnimSeq = state.boss.lastSkillSeq;
      swordSwingAnim = 0.34;
      cameraTrauma = Math.min(1, cameraTrauma + (state.boss.lastSkillKind === 'starfall' ? 0.55 : 0.3));
      if (state.boss.lastSkillKind === 'slash' || state.boss.lastSkillKind === 'basic') {
        slashVfxTimer = 0.28;
        slashVfxPos.set(state.boss.lastSkillX, 2.2, state.boss.lastSkillZ);
      } else if (state.boss.lastSkillKind === 'starfall') {
        starfallVfxTimer = 0.45;
        starfallTargetPos.set(state.boss.lastSkillX, 0, state.boss.lastSkillZ);
      }
    }
    if (state.boss.lastSlamAt !== lastSlamTriggeredAt && state.boss.lastSlamAt > 0) {
      lastSlamTriggeredAt = state.boss.lastSlamAt;
      cameraTrauma = Math.min(1, cameraTrauma + 0.45);
      for (let p = 0; p < 14; p++) {
        const a = (p / 14) * Math.PI * 2;
        spawnParticle(state.boss.x, 0.8, state.boss.z, Math.cos(a) * 6, 4.5, Math.sin(a) * 6, '#ff6a4d', 0.55, 0.7);
      }
    }
    if (state.playerHurtAt !== lastHurtTriggeredAt && state.playerHurtAt > 0) {
      lastHurtTriggeredAt = state.playerHurtAt;
      cameraTrauma = Math.min(1, cameraTrauma + 0.6);
    }

    // Animate player legs & arms (walk stride + sword swing + Aegis Barrier + tool auto-swap)
    walkPhase += movingDist * 2.3;
    const legSwing = movingDist > 0.002 ? Math.sin(walkPhase) * 0.62 : 0;
    playerRig.leftLegPivot.rotation.x = legSwing;
    playerRig.rightLegPivot.rotation.x = -legSwing;
    playerRig.leftArmPivot.rotation.x = -legSwing * 0.7;

    const inCombatZone = playerMesh.position.x >= 24.5 && playerMesh.position.z <= -6;
    const recentStrike = state.elapsed - state.boss.lastStrikeAt < 2.6;
    const holdBlade = inCombatZone || recentStrike;
    playerRig.bladeGroup.visible = holdBlade;
    playerRig.wateringCanGroup.visible = !holdBlade;
    playerRig.aegisShieldMesh.visible = state.shieldUntil > state.elapsed;
    if (playerRig.aegisShieldMesh.visible) {
      playerRig.aegisShieldMesh.rotation.y += dt * 2.4;
    }

    if (swordSwingAnim > 0) {
      swordSwingAnim = Math.max(0, swordSwingAnim - dt);
      const u = 1 - swordSwingAnim / 0.34;
      const swingCurve = u < 0.3 ? -u * 4.5 : -1.35 + (u - 0.3) * 3.8;
      playerRig.rightArmPivot.rotation.x = swingCurve;
    } else {
      playerRig.rightArmPivot.rotation.x = legSwing * 0.65;
    }

    // Co-Op partner Maya patrols gently near Trade Post
    const t = now * 0.001;
    mayaMesh.position.x = 9 + Math.sin(t * 0.55) * 2.2;
    mayaMesh.position.z = -38 + Math.cos(t * 0.45) * 2.4;
    mayaMesh.rotation.y = Math.sin(t * 0.55) * 0.5;
    mayaRig.leftLegPivot.rotation.x = Math.sin(t * 3.2) * 0.32;
    mayaRig.rightLegPivot.rotation.x = -Math.sin(t * 3.2) * 0.32;

    // ── Animate East Citadel Boss (GLB Golem / Ignis Wyrm / Void Overlord) ──
    const bState = state.boss;
    const bossCfg = BOSSES[bState.id] ?? BOSSES.crystal_golem;
    bossGroup.visible = bState.active;
    if (bState.active) {
      bossGroup.position.set(bState.x, 0, bState.z);
      bossGroup.rotation.y = bState.yaw;

      const bStepDist = Math.hypot(bState.x - prevBossX, bState.z - prevBossZ);
      prevBossX = bState.x;
      prevBossZ = bState.z;
      bossWalkPhase += bStepDist > 0.002 ? bStepDist * 1.45 : dt * 1.8;

      const isWindingSlam = bState.telegraph?.kind === 'slam';
      const armWalkSwing = bStepDist > 0.002 ? Math.sin(bossWalkPhase) * 0.55 : Math.sin(t * 2.2) * 0.16;
      const armPitchL = isWindingSlam ? -1.85 : armWalkSwing;
      const armPitchR = isWindingSlam ? -1.85 : -armWalkSwing;
      const legWalkSwing = bStepDist > 0.002 ? Math.sin(bossWalkPhase) * 0.48 : 0;

      const useGlbGolem = bState.id === 'crystal_golem' && glbGolemRig !== null;
      if (glbGolemRig) glbGolemRig.group.visible = useGlbGolem;
      procGolemGroup.visible = bState.id === 'crystal_golem' && !useGlbGolem;
      wyrmVisual.group.visible = bState.id === 'ignis_wyrm';
      overlordGroup.visible = bState.id === 'void_overlord';

      if (useGlbGolem && glbGolemRig) {
        if (glbGolemRig.lArm) glbGolemRig.lArm.rotation.x = armPitchL;
        if (glbGolemRig.rArm) glbGolemRig.rArm.rotation.x = armPitchR;
        if (glbGolemRig.lLeg) glbGolemRig.lLeg.rotation.x = -legWalkSwing;
        if (glbGolemRig.rLeg) glbGolemRig.rLeg.rotation.x = legWalkSwing;
        const hitFlash = state.elapsed - bState.lastHitAt < 0.16 ? 1.4 : bState.phase2 ? 0.55 : 0.2;
        for (const m of glbGolemRig.emissiveMeshes) {
          m.emissiveIntensity = Math.max(m.emissiveIntensity > 0 ? 0.2 : 0, hitFlash);
        }
      } else if (procGolemGroup.visible) {
        pgLArm.rotation.x = armPitchL;
        pgRArm.rotation.x = armPitchR;
        pgLLeg.rotation.x = -legWalkSwing;
        pgRLeg.rotation.x = legWalkSwing;
      } else if (wyrmVisual.group.visible) {
        wyrmVisual.group.position.y = 2.8 + Math.sin(t * 3.1) * 0.45;
        const wFlap = Math.sin(t * 6.5) * 0.48;
        wyrmVisual.petWingL.rotation.z = wFlap;
        wyrmVisual.petWingR.rotation.z = -wFlap;
        wyrmVisual.petOuterWingL.rotation.z = Math.sin(t * 6.5 - 0.6) * 0.35;
        wyrmVisual.petOuterWingR.rotation.z = -Math.sin(t * 6.5 - 0.6) * 0.35;
      } else if (overlordGroup.visible) {
        overlordGroup.position.y = Math.sin(t * 2.5) * 0.35;
        ovRing1.rotation.x = t * 1.4;
        ovRing1.rotation.y = t * 0.9;
        ovRing2.rotation.z = -t * 1.7;
        ovLArm.rotation.x = armPitchL;
        ovRArm.rotation.x = armPitchR;
      }
    }

    // Telegraph Ground Rings
    const tg = bState.telegraph;
    if (tg && bState.active) {
      const dur = Math.max(0.1, tg.firesAt - tg.startedAt);
      const prog = THREE.MathUtils.clamp((state.elapsed - tg.startedAt) / dur, 0, 1);
      if (tg.kind === 'eruption' && tg.spots) {
        tgOuterRing.visible = false;
        tgFillDisc.visible = false;
        eruptionRings.forEach((er, idx) => {
          const sp = tg.spots?.[idx];
          if (sp) {
            er.visible = true;
            er.position.set(sp[0], 0.08, sp[1]);
            er.scale.setScalar(0.5 + prog * 0.55);
          } else {
            er.visible = false;
          }
        });
      } else {
        eruptionRings.forEach((er) => (er.visible = false));
        const col = tg.kind === 'nova' ? '#b855ff' : '#ff4455';
        tgOuterRing.visible = true;
        tgOuterRing.position.set(tg.x, 0.08, tg.z);
        tgOuterRing.scale.setScalar(tg.radius);
        (tgOuterRing.material as THREE.MeshBasicMaterial).color.set(col);
        tgFillDisc.visible = true;
        tgFillDisc.position.set(tg.x, 0.07, tg.z);
        tgFillDisc.scale.setScalar(Math.max(0.2, tg.radius * prog));
        (tgFillDisc.material as THREE.MeshBasicMaterial).color.set(col);
      }
    } else {
      tgOuterRing.visible = false;
      tgFillDisc.visible = false;
      eruptionRings.forEach((er) => (er.visible = false));
    }

    // Crescent Slash / Starfall / Pet Bolt VFX
    if (slashVfxTimer > 0) {
      slashVfxTimer = Math.max(0, slashVfxTimer - dt);
      const frac = 1 - slashVfxTimer / 0.28;
      slashWaveMesh.visible = true;
      slashWaveMesh.position.copy(slashVfxPos);
      slashWaveMesh.scale.setScalar(0.7 + frac * 1.45);
      slashWaveMesh.rotation.z = playerMesh.rotation.y + frac * 2.2;
      (slashWaveMesh.material as THREE.MeshBasicMaterial).opacity = 1 - frac;
    } else {
      slashWaveMesh.visible = false;
    }

    if (starfallVfxTimer > 0) {
      starfallVfxTimer = Math.max(0, starfallVfxTimer - dt);
      const frac = 1 - starfallVfxTimer / 0.45;
      starfallMeteors.forEach((m, idx) => {
        m.visible = true;
        const ox = (idx - 1) * 2.4;
        const oz = (idx % 2 === 0 ? 1 : -1) * 1.6;
        m.position.set(starfallTargetPos.x + ox, THREE.MathUtils.lerp(18, 0.6, frac), starfallTargetPos.z + oz);
        (m.material as THREE.MeshBasicMaterial).opacity = frac > 0.85 ? (1 - frac) * 6 : 0.95;
      });
    } else {
      starfallMeteors.forEach((m) => (m.visible = false));
    }

    // Companion Pet Bolt Visual
    if (bState.lastPetBoltAt !== lastPetBoltTriggeredAt && bState.active && state.activePet) {
      lastPetBoltTriggeredAt = bState.lastPetBoltAt;
      petBoltMesh.visible = true;
      _vec3A.copy(petGroup.position);
      _vec3B.set(bState.x, 2.8, bState.z);
      const d = _vec3A.distanceTo(_vec3B);
      petBoltMesh.position.copy(_vec3A).lerp(_vec3B, 0.5);
      petBoltMesh.scale.set(1, 1, Math.max(0.5, d));
      petBoltMesh.lookAt(_vec3B);
      (petBoltMesh.material as THREE.MeshBasicMaterial).color.set(bossCfg.coreColor);
    } else if (petBoltMesh.visible && state.elapsed - bState.lastPetBoltAt > 0.22) {
      petBoltMesh.visible = false;
    }

    // Update plots visually
    for (const pv of plotVisuals) {
      const sp = state.plots.find((p) => p.id === pv.id);
      if (!sp) {
        pv.group.visible = false;
        continue;
      }
      pv.group.visible = true;
      pv.soilMesh.material = sp.watered ? soilWetMat : soilDryMat;
      const mat = pv.ringMesh.material as THREE.MeshBasicMaterial;
      if (sp.crop) {
        const cfg = CROP_MAP[sp.crop];
        pv.cropGroup.visible = true;
        const stageScale = 0.3 + sp.growth * 0.85;
        pv.stemMesh.scale.set(1, stageScale, 1);
        pv.stemMesh.position.y = stageScale * 0.52;
        pv.rosetteGroup.scale.setScalar(0.55 + sp.growth * 0.6);
        pv.bloomGroup.position.y = stageScale * 1.1;
        pv.bloomGroup.scale.setScalar(0.35 + sp.growth * 0.72);
        pv.bloomGroup.rotation.y = t * (sp.growth >= 1 ? 0.95 : 0.25);

        const fruitColor =
          sp.mutation === 'Galaxy'
            ? '#c88cff'
            : sp.mutation === 'Golden'
              ? '#ffd75a'
              : cfg?.color ?? '#ffd700';
        for (const fm of pv.fruitMeshes) {
          (fm.material as THREE.MeshStandardMaterial).color.set(fruitColor);
          (fm.material as THREE.MeshStandardMaterial).emissive.set(sp.growth >= 1 ? fruitColor : '#000000');
          (fm.material as THREE.MeshStandardMaterial).emissiveIntensity = sp.growth >= 1 ? 0.28 : 0;
        }
        pv.auraMesh.visible = sp.growth >= 1;
        if (sp.growth >= 1) {
          (pv.auraMesh.material as THREE.MeshBasicMaterial).color.set(
            sp.mutation === 'Galaxy' ? '#b37bff' : '#e5be67',
          );
          pv.auraMesh.rotation.z = t * 1.3;
        }
        mat.opacity = sp.growth >= 1 ? 0.78 : 0.35;
        mat.color.set(sp.growth >= 1 ? '#e5be67' : sp.watered ? '#5faad9' : '#65bf7a');
      } else {
        pv.cropGroup.visible = false;
        pv.auraMesh.visible = false;
        mat.opacity = 0.14;
        mat.color.set('#ffffff');
      }
    }

    // Juicer flywheels spin smoothly
    juicerGear.rotation.z = t * 1.6;
    juicerGearSide.rotation.x = -t * 2.4;

    // Cart driving along Rainbow Bridge + rotating spoked wheels
    const prevZ = cartGroup.position.z;
    const cartTargetZ = cartStart.z + state.cartProgress * 20.5;
    const cartTargetX = THREE.MathUtils.lerp(cartStart.x, 0, Math.min(1, state.cartProgress * 2.2));
    cartGroup.position.x = THREE.MathUtils.damp(cartGroup.position.x, cartTargetX, 8, dt);
    cartGroup.position.z = THREE.MathUtils.damp(cartGroup.position.z, cartTargetZ, 8, dt);
    const dzWheel = cartGroup.position.z - prevZ;
    for (const wg of cartWheelGroups) {
      wg.rotation.x += dzWheel * 1.8;
    }
    cartCrateGroups.forEach((cm, idx) => {
      cm.visible = idx < state.cartItems.length;
    });

    for (const id of state.ownedLand) {
      ensureLandRegion(id);
    }

    // Active flying companion pet (custom Pet_drake.glb with flapping Wing_L/Wing_R + procedural flyers)
    if (state.activePet) {
      const petCfg = PETS.find((p) => p.key === state.activePet);
      if (petCfg) {
        petGroup.visible = true;
        const useGlbDrake = petCfg.key === 'drake' && glbDrakeRig !== null;
        procPet.group.visible = !useGlbDrake;
        if (glbDrakeRig) glbDrakeRig.group.visible = useGlbDrake;

        if (lastPetKey !== petCfg.key) {
          lastPetKey = petCfg.key;
          const accentHex =
            petCfg.key === 'drake'
              ? '#be76ff'
              : petCfg.key === 'dragon'
                ? '#ffc648'
                : petCfg.key === 'phoenix'
                  ? '#fff5a0'
                  : '#ffe09b';
          petBodyMat.color.set(petCfg.bodyColor);
          petWingMat.color.set(petCfg.wingColor);
          petAccentMat.color.set(accentHex);
          petAccentMat.emissive.set(accentHex);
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
        petGroup.rotation.z = Math.sin(t * 3.5) * 0.14;
        const flap = Math.sin(t * 9.5) * 0.52;
        const outerLag = Math.sin(t * 9.5 - 0.7) * 0.42;
        if (useGlbDrake && glbDrakeRig) {
          if (glbDrakeRig.wingL) glbDrakeRig.wingL.rotation.z = flap;
          if (glbDrakeRig.wingR) glbDrakeRig.wingR.rotation.z = -flap;
          if (glbDrakeRig.tail) glbDrakeRig.tail.rotation.y = Math.sin(t * 6.0) * 0.25;
        } else {
          procPet.petWingL.rotation.z = flap;
          procPet.petWingR.rotation.z = -flap;
          procPet.petOuterWingL.rotation.z = outerLag;
          procPet.petOuterWingR.rotation.z = -outerLag;
        }
      }
    } else {
      petGroup.visible = false;
    }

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

    skyClouds.forEach((cg, idx) => {
      cg.position.x += Math.sin(t * 0.12 + idx) * 0.01;
    });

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
      state.weatherType === 'SuperSun' ? 0.45 : state.weatherType === 'CosmicStorm' ? 0.36 : 0.26;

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

    if (phase === 'title') {
      const orbit = t * 0.22;
      _vec3A.set(Math.sin(orbit) * 29, 17.5 + Math.sin(t * 0.4) * 1.5, Math.cos(orbit) * 30);
      camera.position.lerp(_vec3A, 1 - Math.exp(-3 * dt));
      camera.lookAt(0, 2.4, 1.5);
    } else {
      cameraTrauma = Math.max(0, cameraTrauma - dt * 1.8);
      const shake = cameraTrauma * cameraTrauma * 0.48;
      const sx = shake > 0.002 ? Math.sin(t * 58) * shake : 0;
      const sy = shake > 0.002 ? Math.cos(t * 47) * shake * 0.7 : 0;
      const dist = 20 * camZoom;
      const height = 13.5 * camZoom;
      _vec3A.set(
        playerMesh.position.x + Math.sin(yawOffset) * dist + sx,
        playerMesh.position.y + height + sy,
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
    scene.traverse((obj) => {
      const mesh = obj as THREE.Mesh;
      if (mesh.geometry) mesh.geometry.dispose();
      const mat = mesh.material;
      if (Array.isArray(mat)) mat.forEach((m) => m.dispose());
      else if (mat) mat.dispose();
    });
    if (scene.environment) scene.environment.dispose();
    for (const tex of disposableTextures) tex.dispose();
    renderer.dispose();
    if (renderer.domElement.parentNode === container) {
      container.removeChild(renderer.domElement);
    }
  };
}
