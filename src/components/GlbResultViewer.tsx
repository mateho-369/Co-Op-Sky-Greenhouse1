import React, { useEffect, useRef, useState } from 'react';
import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';

interface GlbResultViewerProps {
  glbUrl: string;
  title: string;
  fallbackImage?: string;
}

export const GlbResultViewer: React.FC<GlbResultViewerProps> = ({
  glbUrl,
  title,
  fallbackImage,
}) => {
  const hostRef = useRef<HTMLDivElement | null>(null);
  const [status, setStatus] = useState<'loading' | 'ready' | 'error'>('loading');
  const [triStats, setTriStats] = useState<{ tris: number; parts: number } | null>(null);

  useEffect(() => {
    const container = hostRef.current;
    if (!container) return;

    let disposed = false;
    let rafId = 0;
    let renderer: THREE.WebGLRenderer | null = null;
    let pmrem: THREE.PMREMGenerator | null = null;
    let envTex: THREE.Texture | null = null;
    let controls: OrbitControls | null = null;
    let loadedRoot: THREE.Object3D | null = null;

    setStatus('loading');
    setTriStats(null);

    try {
      const width = Math.max(container.clientWidth, 240);
      const height = Math.max(container.clientHeight, 240);

      renderer = new THREE.WebGLRenderer({
        antialias: true,
        alpha: true,
        powerPreference: 'high-performance',
      });
      renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
      renderer.setSize(width, height);
      renderer.toneMapping = THREE.ACESFilmicToneMapping;
      renderer.toneMappingExposure = 1.02;
      renderer.outputColorSpace = THREE.SRGBColorSpace;
      renderer.domElement.style.width = '100%';
      renderer.domElement.style.height = '100%';
      renderer.domElement.style.display = 'block';
      container.innerHTML = '';
      container.appendChild(renderer.domElement);

      const scene = new THREE.Scene();
      pmrem = new THREE.PMREMGenerator(renderer);
      envTex = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
      scene.environment = envTex;
      scene.environmentIntensity = 0.65;

      const camera = new THREE.PerspectiveCamera(36, width / height, 0.05, 500);
      controls = new OrbitControls(camera, renderer.domElement);
      controls.enableDamping = true;
      controls.dampingFactor = 0.07;
      controls.autoRotate = true;
      controls.autoRotateSpeed = 1.4;
      controls.enablePan = false;

      const hemi = new THREE.HemisphereLight(0xffffff, 0x7b8d9e, 0.55);
      scene.add(hemi);

      const key = new THREE.DirectionalLight(0xffffff, 2.2);
      key.position.set(-4, 7, -6);
      scene.add(key);

      const fill = new THREE.DirectionalLight(0xd9ecff, 0.7);
      fill.position.set(5, 3, 5);
      scene.add(fill);

      const floorDisc = new THREE.Mesh(
        new THREE.CircleGeometry(1.1, 40),
        new THREE.MeshBasicMaterial({
          color: 0xd9ddd6,
          transparent: true,
          opacity: 0.55,
        }),
      );
      floorDisc.rotation.x = -Math.PI / 2;
      scene.add(floorDisc);

      const loader = new GLTFLoader();
      loader.load(
        glbUrl,
        (gltf) => {
          if (disposed || !renderer || !controls) return;
          const model = gltf.scene;
          loadedRoot = model;

          let tris = 0;
          let parts = 0;
          model.traverse((obj) => {
            if (obj instanceof THREE.Mesh) {
              parts += 1;
              const geo = obj.geometry;
              tris += geo.index
                ? geo.index.count / 3
                : geo.attributes.position
                  ? geo.attributes.position.count / 3
                  : 0;
              const mats = Array.isArray(obj.material) ? obj.material : [obj.material];
              for (const mat of mats) {
                if (mat) {
                  mat.side = THREE.DoubleSide;
                }
              }
            }
          });

          const box = new THREE.Box3().setFromObject(model);
          const size = new THREE.Vector3();
          const center = new THREE.Vector3();
          const sphere = new THREE.Sphere();
          box.getSize(size);
          box.getCenter(center);
          box.getBoundingSphere(sphere);

          // Center model horizontally and ground at Y = 0
          model.position.x -= center.x;
          model.position.z -= center.z;
          model.position.y -= box.min.y;
          scene.add(model);

          const maxDim = Math.max(size.x, size.y, size.z, 0.1);
          const radius = Math.max(sphere.radius, maxDim * 0.5);
          const footprint = Math.max(size.x, size.z, maxDim * 0.5) * 0.65;
          floorDisc.scale.setScalar(Math.min(radius * 0.9, footprint));

          const targetY = size.y * 0.5;
          controls.target.set(0, targetY, 0);

          // Front in Roblox Studio faces -Z; use exact vertical/horizontal FOV distance with breathing room
          const vFov = THREE.MathUtils.degToRad(camera.fov);
          const aspect = Math.max(width / height, 0.6);
          const hFov = 2 * Math.atan(Math.tan(vFov / 2) * aspect);
          const limitingHalfFov = Math.min(vFov, hFov) / 2;
          const dist = (radius / Math.sin(limitingHalfFov)) * 1.16;
          const viewDir = new THREE.Vector3(0.46, 0.22, -0.86).normalize();
          camera.position.set(
            viewDir.x * dist,
            targetY + viewDir.y * dist,
            viewDir.z * dist,
          );
          camera.near = Math.max(0.01, maxDim * 0.01);
          camera.far = Math.max(100, dist * 12);
          camera.updateProjectionMatrix();
          controls.minDistance = radius * 0.9;
          controls.maxDistance = dist * 3.0;
          controls.update();

          setTriStats({ tris: Math.round(tris), parts });
          setStatus('ready');

          // Render initial frame right away, then spin smoothly at ~30fps cap for light CPU usage
          renderer.render(scene, camera);
          let lastDraw = performance.now();
          const animate = (now: number) => {
            if (disposed || !renderer || !controls) return;
            rafId = window.requestAnimationFrame(animate);
            if (now - lastDraw < 32) return;
            lastDraw = now;
            controls.update();
            renderer.render(scene, camera);
          };
          rafId = window.requestAnimationFrame(animate);
        },
        undefined,
        () => {
          if (!disposed) setStatus('error');
        },
      );

      const observer = new ResizeObserver(() => {
        if (!container || !renderer) return;
        const w = Math.max(container.clientWidth, 160);
        const h = Math.max(container.clientHeight, 160);
        camera.aspect = w / h;
        camera.updateProjectionMatrix();
        renderer.setSize(w, h);
      });
      observer.observe(container);

      return () => {
        disposed = true;
        observer.disconnect();
        if (rafId) window.cancelAnimationFrame(rafId);
        controls?.dispose();
        if (loadedRoot) {
          loadedRoot.traverse((obj) => {
            if (obj instanceof THREE.Mesh) {
              obj.geometry?.dispose();
              const mats = Array.isArray(obj.material) ? obj.material : [obj.material];
              mats.forEach((m) => m?.dispose());
            }
          });
        }
        envTex?.dispose();
        pmrem?.dispose();
        renderer?.dispose();
      };
    } catch {
      setStatus('error');
    }

    return () => {
      disposed = true;
      if (rafId) window.cancelAnimationFrame(rafId);
      renderer?.dispose();
    };
  }, [glbUrl]);

  if (status === 'error' && fallbackImage) {
    return (
      <img
        src={fallbackImage}
        alt={`${title} 3D GLB result`}
        className="h-full w-full object-contain"
      />
    );
  }

  return (
    <div className="relative h-full w-full">
      <div
        ref={hostRef}
        aria-label={`${title} live 3D GLB preview`}
        className="h-full w-full cursor-grab active:cursor-grabbing"
      />
      {status === 'loading' && (
        <div className="pointer-events-none absolute inset-0 flex items-center justify-center bg-[#eceee9]/80 text-xs font-medium text-neutral-600">
          Loading 3D .GLB…
        </div>
      )}
      {status === 'ready' && triStats && (
        <div className="pointer-events-none absolute bottom-2 left-2 rounded-md bg-black/65 px-2 py-0.5 font-mono-num text-[10px] font-medium text-white backdrop-blur-xs">
          {triStats.tris.toLocaleString()} tris · Drag 3D
        </div>
      )}
    </div>
  );
};
