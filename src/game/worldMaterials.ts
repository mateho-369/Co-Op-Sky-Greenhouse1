import * as THREE from 'three';

export interface WorldTextureSet {
  grassMap: THREE.CanvasTexture;
  grassBump: THREE.CanvasTexture;
  woodMap: THREE.CanvasTexture;
  woodBump: THREE.CanvasTexture;
  stoneMap: THREE.CanvasTexture;
  stoneBump: THREE.CanvasTexture;
  soilDryMap: THREE.CanvasTexture;
  soilWetMap: THREE.CanvasTexture;
  soilBump: THREE.CanvasTexture;
  gaugeMap: THREE.CanvasTexture;
  canopySeedMap: THREE.CanvasTexture;
  canopyUpgradeMap: THREE.CanvasTexture;
  cliffMap: THREE.CanvasTexture;
  cliffBump: THREE.CanvasTexture;
  marbleMap: THREE.CanvasTexture;
  marbleBump: THREE.CanvasTexture;
}

function finalizeTexture(
  canvas: HTMLCanvasElement,
  anisotropy: number,
  options: { srgb?: boolean; repeatX?: number; repeatY?: number },
): THREE.CanvasTexture {
  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = options.srgb ? THREE.SRGBColorSpace : THREE.NoColorSpace;
  if (options.repeatX && options.repeatY) {
    tex.wrapS = THREE.RepeatWrapping;
    tex.wrapT = THREE.RepeatWrapping;
    tex.repeat.set(options.repeatX, options.repeatY);
  }
  tex.anisotropy = anisotropy;
  tex.needsUpdate = true;
  return tex;
}

function createMeadowTextures(anisotropy: number) {
  const size = 256;
  const albedo = document.createElement('canvas');
  albedo.width = size;
  albedo.height = size;
  const ctx = albedo.getContext('2d')!;

  ctx.fillStyle = '#4ea85d';
  ctx.fillRect(0, 0, size, size);

  const bump = document.createElement('canvas');
  bump.width = size;
  bump.height = size;
  const bctx = bump.getContext('2d')!;
  bctx.fillStyle = '#808080';
  bctx.fillRect(0, 0, size, size);

  // Soft sunlit meadow patches
  for (let i = 0; i < 40; i++) {
    const x = (i * 83) % size;
    const y = (i * 149) % size;
    const r = 14 + (i % 18);
    const grad = ctx.createRadialGradient(x, y, 2, x, y, r);
    grad.addColorStop(0, i % 2 === 0 ? 'rgba(116, 198, 114, 0.28)' : 'rgba(52, 134, 68, 0.26)');
    grad.addColorStop(1, 'rgba(78, 168, 93, 0)');
    ctx.fillStyle = grad;
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fill();
  }

  // Fine botanical grass blades
  for (let i = 0; i < 650; i++) {
    const x = (i * 53 + (i % 7) * 11) % size;
    const y = (i * 97 + (i % 5) * 13) % size;
    const len = 4 + (i % 6);
    ctx.strokeStyle = i % 3 === 0 ? 'rgba(38, 108, 52, 0.44)' : 'rgba(138, 212, 126, 0.36)';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.moveTo(x, y);
    ctx.lineTo(x + ((i % 3) - 1) * 1.5, y - len);
    ctx.stroke();

    bctx.strokeStyle = i % 2 === 0 ? '#9c9c9c' : '#686868';
    bctx.lineWidth = 1;
    bctx.beginPath();
    bctx.moveTo(x, y);
    bctx.lineTo(x, y - len);
    bctx.stroke();
  }

  return {
    grassMap: finalizeTexture(albedo, anisotropy, { srgb: true, repeatX: 7, repeatY: 7 }),
    grassBump: finalizeTexture(bump, anisotropy, { srgb: false, repeatX: 7, repeatY: 7 }),
  };
}

function createTimberTextures(anisotropy: number) {
  const size = 256;
  const albedo = document.createElement('canvas');
  albedo.width = size;
  albedo.height = size;
  const ctx = albedo.getContext('2d')!;

  const bump = document.createElement('canvas');
  bump.width = size;
  bump.height = size;
  const bctx = bump.getContext('2d')!;

  ctx.fillStyle = '#9a6842';
  ctx.fillRect(0, 0, size, size);
  bctx.fillStyle = '#888888';
  bctx.fillRect(0, 0, size, size);

  const plankCount = 4;
  const plankH = size / plankCount;
  for (let p = 0; p < plankCount; p++) {
    const y0 = p * plankH;
    ctx.fillStyle = p % 2 === 0 ? '#a16e47' : '#8e5e39';
    ctx.fillRect(0, y0, size, plankH - 2);

    // Subtle wood grain fibers
    for (let g = 0; g < 18; g++) {
      const gy = y0 + 3 + ((g * 19) % (plankH - 6));
      ctx.strokeStyle = g % 2 === 0 ? 'rgba(64, 38, 18, 0.16)' : 'rgba(218, 174, 128, 0.12)';
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(0, gy);
      ctx.bezierCurveTo(size * 0.3, gy + ((g % 3) - 1) * 2, size * 0.7, gy - ((g % 3) - 1) * 2, size, gy);
      ctx.stroke();

      bctx.strokeStyle = g % 2 === 0 ? '#767676' : '#969696';
      bctx.beginPath();
      bctx.moveTo(0, gy);
      bctx.lineTo(size, gy);
      bctx.stroke();
    }

    // Plank seam
    ctx.fillStyle = 'rgba(42, 24, 12, 0.45)';
    ctx.fillRect(0, y0 + plankH - 2, size, 2);
    bctx.fillStyle = '#383838';
    bctx.fillRect(0, y0 + plankH - 2, size, 2);

    // Brass joinery pins
    for (const px of [24, size - 24]) {
      ctx.fillStyle = 'rgba(58, 35, 18, 0.5)';
      ctx.beginPath();
      ctx.arc(px, y0 + plankH * 0.5, 2.5, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  return {
    woodMap: finalizeTexture(albedo, anisotropy, { srgb: true, repeatX: 2, repeatY: 2 }),
    woodBump: finalizeTexture(bump, anisotropy, { srgb: false, repeatX: 2, repeatY: 2 }),
  };
}

function createStoneTextures(anisotropy: number) {
  const size = 256;
  const albedo = document.createElement('canvas');
  albedo.width = size;
  albedo.height = size;
  const ctx = albedo.getContext('2d')!;

  const bump = document.createElement('canvas');
  bump.width = size;
  bump.height = size;
  const bctx = bump.getContext('2d')!;

  // Mortar background
  ctx.fillStyle = '#9aa3ab';
  ctx.fillRect(0, 0, size, size);
  bctx.fillStyle = '#404040';
  bctx.fillRect(0, 0, size, size);

  const rows = 4;
  const cols = 4;
  const rh = size / rows;
  const cw = size / cols;
  const shades = ['#d5dce2', '#ccd4dc', '#dde3e8', '#c6cfd8'];

  for (let r = 0; r < rows; r++) {
    const offset = r % 2 === 0 ? 0 : cw * 0.5;
    for (let c = -1; c <= cols; c++) {
      const x = c * cw + offset + 2;
      const y = r * rh + 2;
      ctx.fillStyle = shades[(r * 3 + c + 4) % shades.length];
      ctx.fillRect(x, y, cw - 4, rh - 4);

      bctx.fillStyle = '#9a9a9a';
      bctx.fillRect(x, y, cw - 4, rh - 4);
    }
  }

  // Travertine mineral speckle
  for (let i = 0; i < 360; i++) {
    const sx = (i * 67) % size;
    const sy = (i * 113) % size;
    ctx.fillStyle = i % 2 === 0 ? 'rgba(90, 102, 114, 0.14)' : 'rgba(255, 255, 255, 0.16)';
    ctx.fillRect(sx, sy, 2, 2);
  }

  return {
    stoneMap: finalizeTexture(albedo, anisotropy, { srgb: true, repeatX: 2, repeatY: 2 }),
    stoneBump: finalizeTexture(bump, anisotropy, { srgb: false, repeatX: 2, repeatY: 2 }),
  };
}

function createSoilTextures(anisotropy: number) {
  const size = 256;
  const makeSoil = (base: string, ridgeLight: string, ridgeDark: string) => {
    const c = document.createElement('canvas');
    c.width = size;
    c.height = size;
    const ctx = c.getContext('2d')!;
    ctx.fillStyle = base;
    ctx.fillRect(0, 0, size, size);

    // Tilled garden furrows
    const furrows = 8;
    const fh = size / furrows;
    for (let f = 0; f < furrows; f++) {
      const y = f * fh;
      ctx.fillStyle = ridgeDark;
      ctx.fillRect(0, y, size, 7);
      ctx.fillStyle = ridgeLight;
      ctx.fillRect(0, y + 9, size, 8);
    }

    for (let i = 0; i < 420; i++) {
      const x = (i * 71) % size;
      const y = (i * 131) % size;
      ctx.fillStyle = i % 2 === 0 ? ridgeDark : ridgeLight;
      ctx.fillRect(x, y, 2 + (i % 3), 2);
    }
    return c;
  };

  const dry = makeSoil('#3c2617', 'rgba(84, 56, 36, 0.45)', 'rgba(28, 16, 8, 0.55)');
  const wet = makeSoil('#22140b', 'rgba(54, 34, 20, 0.45)', 'rgba(12, 6, 2, 0.65)');

  const bump = document.createElement('canvas');
  bump.width = size;
  bump.height = size;
  const bctx = bump.getContext('2d')!;
  bctx.fillStyle = '#7c7c7c';
  bctx.fillRect(0, 0, size, size);
  for (let f = 0; f < 8; f++) {
    const y = f * (size / 8);
    bctx.fillStyle = '#4a4a4a';
    bctx.fillRect(0, y, size, 8);
    bctx.fillStyle = '#a8a8a8';
    bctx.fillRect(0, y + 10, size, 12);
  }

  return {
    soilDryMap: finalizeTexture(dry, anisotropy, { srgb: true, repeatX: 1, repeatY: 1 }),
    soilWetMap: finalizeTexture(wet, anisotropy, { srgb: true, repeatX: 1, repeatY: 1 }),
    soilBump: finalizeTexture(bump, anisotropy, { srgb: false, repeatX: 1, repeatY: 1 }),
  };
}

function createGaugeTexture(anisotropy: number): THREE.CanvasTexture {
  const size = 256;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d')!;

  const cx = size / 2;
  const cy = size / 2;

  ctx.fillStyle = '#f8f4e8';
  ctx.beginPath();
  ctx.arc(cx, cy, 120, 0, Math.PI * 2);
  ctx.fill();

  ctx.strokeStyle = '#9c7838';
  ctx.lineWidth = 10;
  ctx.beginPath();
  ctx.arc(cx, cy, 114, 0, Math.PI * 2);
  ctx.stroke();

  // Colored pressure arc
  ctx.lineWidth = 14;
  ctx.strokeStyle = '#2e7d54';
  ctx.beginPath();
  ctx.arc(cx, cy, 88, Math.PI * 0.78, Math.PI * 1.45);
  ctx.stroke();

  ctx.strokeStyle = '#d99126';
  ctx.beginPath();
  ctx.arc(cx, cy, 88, Math.PI * 1.45, Math.PI * 1.9);
  ctx.stroke();

  ctx.strokeStyle = '#c84242';
  ctx.beginPath();
  ctx.arc(cx, cy, 88, Math.PI * 1.9, Math.PI * 2.22);
  ctx.stroke();

  // Ticks
  for (let i = 0; i <= 10; i++) {
    const a = Math.PI * 0.78 + (i / 10) * Math.PI * 1.44;
    ctx.strokeStyle = '#2b241d';
    ctx.lineWidth = i % 2 === 0 ? 4 : 2;
    ctx.beginPath();
    ctx.moveTo(cx + Math.cos(a) * 68, cy + Math.sin(a) * 68);
    ctx.lineTo(cx + Math.cos(a) * 96, cy + Math.sin(a) * 96);
    ctx.stroke();
  }

  ctx.fillStyle = '#3b3228';
  ctx.font = 'bold 24px sans-serif';
  ctx.textAlign = 'center';
  ctx.fillText('PRESSURE', cx, cy + 56);

  // Needle
  ctx.strokeStyle = '#b73232';
  ctx.lineWidth = 6;
  ctx.lineCap = 'round';
  ctx.beginPath();
  ctx.moveTo(cx, cy);
  ctx.lineTo(cx + 52, cy - 42);
  ctx.stroke();

  ctx.fillStyle = '#b88e3d';
  ctx.beginPath();
  ctx.arc(cx, cy, 12, 0, Math.PI * 2);
  ctx.fill();

  return finalizeTexture(canvas, anisotropy, { srgb: true });
}

function createAwningTexture(
  anisotropy: number,
  colA: string,
  colB: string,
): THREE.CanvasTexture {
  const size = 256;
  const canvas = document.createElement('canvas');
  canvas.width = size;
  canvas.height = size;
  const ctx = canvas.getContext('2d')!;
  const stripes = 6;
  const sw = size / stripes;
  for (let i = 0; i < stripes; i++) {
    ctx.fillStyle = i % 2 === 0 ? colA : colB;
    ctx.fillRect(i * sw, 0, sw + 1, size);
  }
  // Subtle canvas weave shading
  ctx.fillStyle = 'rgba(20, 26, 22, 0.08)';
  ctx.fillRect(0, size - 22, size, 22);
  return finalizeTexture(canvas, anisotropy, { srgb: true, repeatX: 1, repeatY: 1 });
}

function createBasaltCliffTextures(anisotropy: number) {
  const size = 256;
  const albedo = document.createElement('canvas');
  albedo.width = size;
  albedo.height = size;
  const ctx = albedo.getContext('2d')!;

  const bump = document.createElement('canvas');
  bump.width = size;
  bump.height = size;
  const bctx = bump.getContext('2d')!;

  ctx.fillStyle = '#3c4854';
  ctx.fillRect(0, 0, size, size);
  bctx.fillStyle = '#787878';
  bctx.fillRect(0, 0, size, size);

  // Diagonal volcanic rock strata bands
  for (let band = 0; band < 10; band++) {
    const y0 = band * (size / 10);
    ctx.fillStyle = band % 2 === 0 ? 'rgba(78, 92, 106, 0.36)' : 'rgba(34, 42, 50, 0.42)';
    ctx.beginPath();
    ctx.moveTo(0, y0);
    ctx.lineTo(size, y0 + 14);
    ctx.lineTo(size, y0 + 32);
    ctx.lineTo(0, y0 + 18);
    ctx.closePath();
    ctx.fill();

    bctx.fillStyle = band % 2 === 0 ? '#9c9c9c' : '#585858';
    bctx.fillRect(0, y0, size, 12);
  }

  // Sharp mineral fracture lines & warm sandstone flecks
  for (let i = 0; i < 65; i++) {
    const sx = (i * 73) % size;
    const sy = (i * 107) % size;
    ctx.strokeStyle = i % 3 === 0 ? 'rgba(130, 146, 160, 0.25)' : 'rgba(20, 26, 34, 0.52)';
    ctx.lineWidth = 1.4;
    ctx.beginPath();
    ctx.moveTo(sx, sy);
    ctx.lineTo((sx + 28) % size, sy + ((i % 5) - 2) * 8);
    ctx.stroke();

    bctx.strokeStyle = '#303030';
    bctx.lineWidth = 2;
    bctx.beginPath();
    bctx.moveTo(sx, sy);
    bctx.lineTo((sx + 28) % size, sy + ((i % 5) - 2) * 8);
    bctx.stroke();
  }

  // Subtle glowing sky-mineral veins inside deep cliff fissures
  for (let i = 0; i < 16; i++) {
    const cx = (i * 97 + 19) % size;
    const cy = (i * 61 + 31) % size;
    ctx.fillStyle = i % 2 === 0 ? 'rgba(96, 198, 232, 0.22)' : 'rgba(204, 176, 118, 0.2)';
    ctx.fillRect(cx, cy, 5, 2);
  }

  return {
    cliffMap: finalizeTexture(albedo, anisotropy, { srgb: true, repeatX: 3, repeatY: 2 }),
    cliffBump: finalizeTexture(bump, anisotropy, { srgb: false, repeatX: 3, repeatY: 2 }),
  };
}

function createMarbleTextures(anisotropy: number) {
  const size = 256;
  const albedo = document.createElement('canvas');
  albedo.width = size;
  albedo.height = size;
  const ctx = albedo.getContext('2d')!;

  const bump = document.createElement('canvas');
  bump.width = size;
  bump.height = size;
  const bctx = bump.getContext('2d')!;

  ctx.fillStyle = '#f3eee4';
  ctx.fillRect(0, 0, size, size);
  bctx.fillStyle = '#848484';
  bctx.fillRect(0, 0, size, size);

  // Soft cloudy mineral bloom
  for (let i = 0; i < 18; i++) {
    const x = (i * 89) % size;
    const y = (i * 137) % size;
    const r = 24 + (i % 24);
    const grad = ctx.createRadialGradient(x, y, 2, x, y, r);
    grad.addColorStop(0, i % 2 === 0 ? 'rgba(214, 194, 152, 0.22)' : 'rgba(182, 194, 204, 0.2)');
    grad.addColorStop(1, 'rgba(243, 238, 228, 0)');
    ctx.fillStyle = grad;
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fill();
  }

  // Organic golden-taupe & slate marble veins
  for (let v = 0; v < 14; v++) {
    const startY = (v * 37) % size;
    ctx.strokeStyle = v % 3 === 0 ? 'rgba(188, 154, 92, 0.35)' : 'rgba(142, 152, 162, 0.28)';
    ctx.lineWidth = v % 3 === 0 ? 1.8 : 1.1;
    ctx.beginPath();
    ctx.moveTo(0, startY);
    ctx.bezierCurveTo(
      size * 0.32,
      startY + ((v % 3) - 1) * 28,
      size * 0.68,
      startY - ((v % 4) - 1.5) * 24,
      size,
      (startY + 24) % size,
    );
    ctx.stroke();

    bctx.strokeStyle = '#747474';
    bctx.lineWidth = 1;
    bctx.beginPath();
    bctx.moveTo(0, startY);
    bctx.lineTo(size, (startY + 24) % size);
    bctx.stroke();
  }

  return {
    marbleMap: finalizeTexture(albedo, anisotropy, { srgb: true, repeatX: 2, repeatY: 2 }),
    marbleBump: finalizeTexture(bump, anisotropy, { srgb: false, repeatX: 2, repeatY: 2 }),
  };
}

export function createWorldTextures(renderer: THREE.WebGLRenderer): WorldTextureSet {
  const anisotropy = Math.min(8, renderer.capabilities.getMaxAnisotropy());
  const { grassMap, grassBump } = createMeadowTextures(anisotropy);
  const { woodMap, woodBump } = createTimberTextures(anisotropy);
  const { stoneMap, stoneBump } = createStoneTextures(anisotropy);
  const { soilDryMap, soilWetMap, soilBump } = createSoilTextures(anisotropy);
  const gaugeMap = createGaugeTexture(anisotropy);
  const canopySeedMap = createAwningTexture(anisotropy, '#1d6342', '#f7f3e8');
  const canopyUpgradeMap = createAwningTexture(anisotropy, '#234c6b', '#f7f3e8');
  const { cliffMap, cliffBump } = createBasaltCliffTextures(anisotropy);
  const { marbleMap, marbleBump } = createMarbleTextures(anisotropy);

  return {
    grassMap,
    grassBump,
    woodMap,
    woodBump,
    stoneMap,
    stoneBump,
    soilDryMap,
    soilWetMap,
    soilBump,
    gaugeMap,
    canopySeedMap,
    canopyUpgradeMap,
    cliffMap,
    cliffBump,
    marbleMap,
    marbleBump,
  };
}

export type SignTheme = 'forest' | 'ivory' | 'slate' | 'berry';

const SIGN_THEMES: Record<
  SignTheme,
  { bg: string; border: string; title: string; subtitle: string; badge: string }
> = {
  forest: {
    bg: '#183c2a',
    border: '#c9a252',
    title: '#fbf8f0',
    subtitle: '#d8e6dc',
    badge: '#2a6647',
  },
  ivory: {
    bg: '#f8f4ea',
    border: '#9f7b38',
    title: '#1c2b22',
    subtitle: '#54665b',
    badge: '#e9e2d2',
  },
  slate: {
    bg: '#1e3a4f',
    border: '#cfa95b',
    title: '#faf7f0',
    subtitle: '#cbe0ee',
    badge: '#2b5370',
  },
  berry: {
    bg: '#4e2137',
    border: '#d6ab5b',
    title: '#fcf7f2',
    subtitle: '#f0cfd9',
    badge: '#6c314e',
  },
};

export function createSignTexture(
  renderer: THREE.WebGLRenderer,
  title: string,
  subtitle?: string,
  theme: SignTheme = 'forest',
): THREE.CanvasTexture {
  const palette = SIGN_THEMES[theme];
  const w = 512;
  const h = 160;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d')!;

  ctx.fillStyle = palette.bg;
  ctx.fillRect(0, 0, w, h);

  // Subtle top bevel tint
  ctx.fillStyle = palette.badge;
  ctx.fillRect(10, 10, w - 20, h - 20);

  // Outer & inner brass pinstripe frame
  ctx.strokeStyle = palette.border;
  ctx.lineWidth = 6;
  ctx.strokeRect(8, 8, w - 16, h - 16);

  ctx.lineWidth = 2;
  ctx.strokeRect(18, 18, w - 36, h - 36);

  // Corner brass rivets
  ctx.fillStyle = palette.border;
  for (const [rx, ry] of [
    [28, 28],
    [w - 28, 28],
    [28, h - 28],
    [w - 28, h - 28],
  ]) {
    ctx.beginPath();
    ctx.arc(rx, ry, 4.5, 0, Math.PI * 2);
    ctx.fill();
  }

  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillStyle = palette.title;
  ctx.font = subtitle ? '700 48px Georgia, "Fraunces", serif' : '700 54px Georgia, "Fraunces", serif';
  ctx.fillText(title, w / 2, subtitle ? h * 0.42 : h * 0.51);

  if (subtitle) {
    ctx.fillStyle = palette.subtitle;
    ctx.font = '600 24px "Plus Jakarta Sans", sans-serif';
    ctx.fillText(subtitle.toUpperCase(), w / 2, h * 0.72);
  }

  return finalizeTexture(canvas, Math.min(8, renderer.capabilities.getMaxAnisotropy()), {
    srgb: true,
  });
}
