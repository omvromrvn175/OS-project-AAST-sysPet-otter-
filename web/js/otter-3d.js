import * as THREE from './vendor/three.module.js';

const mount = document.getElementById('main-otter');
const stage = document.getElementById('pet-stage');
if (!mount || !stage) throw new Error('Otter model mount was not found.');

const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)').matches;
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(32, 1, 0.1, 60);
camera.position.set(0, 0.35, 6.8);
const renderer = new THREE.WebGLRenderer({ alpha: true, antialias: true, powerPreference: 'low-power' });
renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 1.7));
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.15;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
mount.replaceChildren(renderer.domElement);

scene.add(new THREE.HemisphereLight(0xf2fff8, 0x80604a, 2.5));
const keyLight = new THREE.DirectionalLight(0xffdfb5, 3.8);
keyLight.position.set(-3, 5, 5);
keyLight.castShadow = true;
scene.add(keyLight);
const fillLight = new THREE.DirectionalLight(0xb5e4d9, 2.0);
fillLight.position.set(4, 1, 3);
scene.add(fillLight);

const model = new THREE.Group();
model.position.y = -0.05;
scene.add(model);
const contactShadow = new THREE.Mesh(new THREE.CircleGeometry(1, 64), new THREE.MeshBasicMaterial({ color: 0x27483e, transparent: true, opacity: 0.16, depthWrite: false }));
contactShadow.rotation.x = -Math.PI / 2;
contactShadow.position.set(0, -1.68, 0.05);
contactShadow.scale.set(1.16, 0.43, 1);
model.add(contactShadow);
const furMat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.92 });
const darkFurMat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.96 });
const creamMat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.88 });
const muzzleMat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.82 });
const earMat = new THREE.MeshStandardMaterial({ color: 0x754934, roughness: 0.94 });
const innerEarMat = new THREE.MeshStandardMaterial({ color: 0xd18c79, roughness: 0.83 });
const noseMat = new THREE.MeshPhysicalMaterial({ color: 0x382720, roughness: 0.28, clearcoat: 0.8, clearcoatRoughness: 0.18 });
const eyeWhiteMat = new THREE.MeshStandardMaterial({ color: 0xfff4df, roughness: 0.24 });
const irisMat = new THREE.MeshPhysicalMaterial({ color: 0x754226, roughness: 0.2, clearcoat: 0.8 });
const pupilMat = new THREE.MeshPhysicalMaterial({ color: 0x171411, roughness: 0.08, clearcoat: 1 });
const glintMat = new THREE.MeshBasicMaterial({ color: 0xffffff });
const whiskerMat = new THREE.MeshStandardMaterial({ color: 0xdcc8a7, roughness: 0.72 });

function makeFurTexture(base, shades, seed) {
  const canvas = document.createElement('canvas');
  canvas.width = 512; canvas.height = 512;
  const ctx = canvas.getContext('2d');
  let state = seed >>> 0;
  const random = () => { state = (state * 1664525 + 1013904223) >>> 0; return state / 4294967296; };
  ctx.fillStyle = base; ctx.fillRect(0, 0, 512, 512);
  const glow = ctx.createLinearGradient(0, 0, 512, 512);
  glow.addColorStop(0, 'rgba(255,222,176,.2)'); glow.addColorStop(.5, 'rgba(48,27,19,.03)'); glow.addColorStop(1, 'rgba(36,22,19,.22)');
  ctx.fillStyle = glow; ctx.fillRect(0, 0, 512, 512);
  for (let i = 0; i < 22000; i++) {
    const x = random() * 512, y = random() * 512;
    const shade = shades[Math.floor(random() * shades.length)];
    ctx.strokeStyle = shade;
    ctx.globalAlpha = .11 + random() * .26;
    ctx.lineWidth = .35 + random() * .7;
    const length = 2 + random() * 9;
    ctx.beginPath(); ctx.moveTo(x, y); ctx.quadraticCurveTo(x + (random() - .5) * 3, y + length * .5, x + (random() - .5) * 5, y + length); ctx.stroke();
  }
  ctx.globalAlpha = 1;
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.wrapS = THREE.RepeatWrapping;
  texture.anisotropy = Math.min(4, renderer.capabilities.getMaxAnisotropy());
  return texture;
}

furMat.map = makeFurTexture('#a76e45', ['#d19c69', '#70472f', '#b98256', '#e0b27b'], 17);
darkFurMat.map = makeFurTexture('#76503c', ['#aa7752', '#4d3429', '#8a6045'], 43);
creamMat.map = makeFurTexture('#f0d8b5', ['#fff0cc', '#bc966d', '#dfc29a'], 71);
muzzleMat.map = makeFurTexture('#ffe7c8', ['#fff6e5', '#d0b18b', '#eed7b3'], 97);
furMat.bumpMap = furMat.map; furMat.bumpScale = 0.065;
darkFurMat.bumpMap = darkFurMat.map; darkFurMat.bumpScale = 0.05;
creamMat.bumpMap = creamMat.map; creamMat.bumpScale = 0.035;
muzzleMat.bumpMap = muzzleMat.map; muzzleMat.bumpScale = 0.018;

function sphere(parent, name, material, position, scale, segments = 32) {
  const mesh = new THREE.Mesh(new THREE.SphereGeometry(1, segments, Math.max(16, segments >> 1)), material);
  mesh.name = name;
  mesh.position.set(...position);
  mesh.scale.set(...scale);
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  parent.add(mesh);
  return mesh;
}

function tube(parent, points, radius, material, segments = 24) {
  const curve = new THREE.CatmullRomCurve3(points.map((point) => new THREE.Vector3(...point)));
  const mesh = new THREE.Mesh(new THREE.TubeGeometry(curve, segments, radius, 7, false), material);
  mesh.castShadow = true;
  parent.add(mesh);
  return mesh;
}

function makeBodyGeometry() {
  const profile = [
    [0.04, -1.72, 0.06], [0.4, -1.58, 0.32], [0.68, -1.31, 0.5],
    [0.82, -0.91, 0.63], [0.83, -0.48, 0.63], [0.7, -0.12, 0.53],
    [0.6, 0.22, 0.48], [0.75, 0.57, 0.58], [0.88, 0.96, 0.68],
    [0.88, 1.3, 0.68], [0.75, 1.57, 0.58], [0.44, 1.78, 0.38], [0.04, 1.88, 0.05]
  ].map(([rx, y, rz]) => new THREE.Vector3(rx * 1.12, y, rz));
  const curve = new THREE.CatmullRomCurve3(profile, false, 'catmullrom', 0.12);
  const vertical = 96, radial = 72;
  const positions = [], uvs = [], indices = [];
  for (let row = 0; row <= vertical; row++) {
    const shape = curve.getPoint(row / vertical);
    for (let col = 0; col <= radial; col++) {
      const angle = (col / radial) * Math.PI * 2;
      positions.push(Math.cos(angle) * shape.x, shape.y, Math.sin(angle) * shape.z);
      uvs.push(col / radial, row / vertical);
      if (row < vertical && col < radial) {
        const a = row * (radial + 1) + col, b = a + radial + 1;
        indices.push(a, b, a + 1, b, b + 1, a + 1);
      }
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  geometry.setAttribute('uv', new THREE.Float32BufferAttribute(uvs, 2));
  geometry.setIndex(indices); geometry.computeVertexNormals(); geometry.computeBoundingSphere();
  return geometry;
}

// A single sculpted pear-shaped mesh gives the body and head a connected silhouette.
const body = new THREE.Mesh(makeBodyGeometry(), furMat);
body.name = 'sculpted otter body and head'; body.castShadow = true; body.receiveShadow = true;
model.add(body);
sphere(model, 'throat and belly', creamMat, [0, -0.43, 0.55], [0.56, 1.03, 0.22], 40);
sphere(model, 'left cheek', muzzleMat, [-0.29, 0.72, 0.61], [0.39, 0.27, 0.2], 36);
sphere(model, 'right cheek', muzzleMat, [0.29, 0.72, 0.61], [0.39, 0.27, 0.2], 36);

// Ears with warm inner fur.
for (const side of [-1, 1]) {
  sphere(model, 'ear', earMat, [side * 0.72, 1.72, 0.03], [0.24, 0.29, 0.19]);
  sphere(model, 'inner ear', innerEarMat, [side * 0.73, 1.73, 0.19], [0.135, 0.17, 0.055], 24);
}

const eyes = [];
for (const side of [-1, 1]) {
  const eye = new THREE.Group();
  eye.position.set(side * 0.36, 1.3, 0.69);
  eye.userData.baseX = eye.position.x;
  model.add(eye);
  sphere(eye, 'eye surround', muzzleMat, [0, 0, -0.018], [0.267, 0.32, 0.12], 36);
  const features = new THREE.Group(); eye.add(features);
  sphere(features, 'eye white', eyeWhiteMat, [0, 0, 0.065], [0.215, 0.267, 0.12], 36);
  sphere(features, 'iris', irisMat, [0.012, -0.012, 0.16], [0.152, 0.191, 0.09], 32);
  sphere(features, 'pupil', pupilMat, [0.018, -0.008, 0.226], [0.105, 0.145, 0.06], 32);
  sphere(features, 'eye catchlight', glintMat, [-0.028, 0.068, 0.279], [0.042, 0.05, 0.018], 16);
  sphere(features, 'small eye catchlight', glintMat, [0.055, -0.06, 0.28], [0.018, 0.022, 0.012], 12);
  const closedLid = tube(eye, [[-0.16, -0.01, 0.13], [0, -0.045, 0.17], [0.16, -0.01, 0.13]], 0.018, darkFurMat, 14);
  closedLid.visible = false;
  eyes.push({ group: eye, features, closedLid });
}

sphere(model, 'nose bridge', muzzleMat, [0, 1.0, 0.72], [0.27, 0.17, 0.16]);
sphere(model, 'nose', noseMat, [0, 1.08, 0.89], [0.23, 0.16, 0.16], 36);
// A subtle philtrum and smile curves are modeled as fine tubes.
const mouthMat = new THREE.MeshStandardMaterial({ color: 0x654639, roughness: 0.76 });
tube(model, [[0, 0.99, 1.035], [0, 0.88, 1.035]], 0.012, mouthMat, 10);
tube(model, [[0, 0.89, 1.03], [-0.13, 0.83, 1.015], [-0.24, 0.86, 0.99]], 0.012, mouthMat, 16);
tube(model, [[0, 0.89, 1.03], [0.13, 0.83, 1.015], [0.24, 0.86, 0.99]], 0.012, mouthMat, 16);

// Forepaws rest over the belly; haunches and webbed feet ground the seated pose.
const arms = [];
for (const side of [-1, 1]) {
  const rig = new THREE.Group();
  rig.position.set(side * 0.57, 0.02, 0.54);
  model.add(rig);
  const arm = sphere(rig, 'forearm', furMat, [-side * 0.15, -0.38, 0.08], [0.24, 0.52, 0.25], 32);
  arm.rotation.z = side * 0.12;
  sphere(rig, 'paw', darkFurMat, [-side * 0.17, -0.79, 0.23], [0.25, 0.2, 0.18]);
  for (let toe = 0; toe < 3; toe++) sphere(rig, 'small toe', darkFurMat, [-side * 0.17 + (toe - 1) * 0.095, -0.89, 0.34], [0.055, 0.075, 0.06], 16);
  sphere(model, 'haunch', darkFurMat, [side * 0.66, -1.12, 0.13], [0.36, 0.37, 0.34]);
  sphere(model, 'webbed foot', darkFurMat, [side * 0.64, -1.43, 0.4], [0.34, 0.16, 0.29]);
  arms.push({ side, rig });
}

const yawnMouth = sphere(model, 'animated open mouth', mouthMat, [0, 0.82, 0.82], [0.135, 0.025, 0.045], 28);
const tongueMat = new THREE.MeshStandardMaterial({ color: 0xd77878, roughness: 0.52 });
const tongue = sphere(model, 'tongue', tongueMat, [0, 0.78, 0.86], [0.07, 0.008, 0.012], 20);
const sweatMat = new THREE.MeshPhysicalMaterial({ color: 0x72d3dd, roughness: 0.16, clearcoat: 1, transparent: true, opacity: 0.9 });
const sweatDrop = sphere(model, 'sweat drop', sweatMat, [0.78, 1.34, 0.63], [0.045, 0.075, 0.035], 24);
sweatDrop.visible = false;
const zCanvas = document.createElement('canvas');
zCanvas.width = 128; zCanvas.height = 128;
const zContext = zCanvas.getContext('2d');
zContext.font = '900 100px system-ui'; zContext.textAlign = 'center'; zContext.textBaseline = 'middle'; zContext.fillStyle = '#5f9f92'; zContext.fillText('Z', 64, 64);
const zTexture = new THREE.CanvasTexture(zCanvas); zTexture.colorSpace = THREE.SRGBColorSpace;
const zSprites = [0, 1].map((index) => {
  const sprite = new THREE.Sprite(new THREE.SpriteMaterial({ map: zTexture, transparent: true, depthTest: false }));
  sprite.scale.set(index ? 0.24 : 0.36, index ? 0.24 : 0.36, 1);
  sprite.position.set(0.72 + index * 0.18, 1.9 + index * 0.28, 0.2);
  sprite.visible = false; model.add(sprite); return sprite;
});

// A thick tapered tail curls behind the seated body.
const tailPivot = new THREE.Group();
tailPivot.position.set(0.58, -0.88, -0.24);
model.add(tailPivot);
const tailCurve = new THREE.CatmullRomCurve3([
  new THREE.Vector3(0, 0, 0), new THREE.Vector3(0.35, -0.12, -0.04),
  new THREE.Vector3(0.65, -0.32, 0.03), new THREE.Vector3(0.82, -0.61, 0.1)
]);
const tailMesh = new THREE.Mesh(new THREE.TubeGeometry(tailCurve, 32, 0.2, 12, false), darkFurMat);
tailMesh.castShadow = true;
tailPivot.add(tailMesh);
sphere(tailPivot, 'tail tip', darkFurMat, [0.82, -0.61, 0.1], [0.2, 0.19, 0.2]);

// Fine whiskers and brows frame the face without the spiky silhouette of the first draft.
for (const side of [-1, 1]) {
  tube(model, [[side * 0.18, 1.56, 0.75], [side * 0.37, 1.64, 0.7], [side * 0.55, 1.57, 0.64]], 0.025, furMat, 16);
  for (let i = 0; i < 3; i++) {
    const y = 0.71 - i * 0.065;
    tube(model, [[side * 0.35, y, 0.81], [side * 0.72, y + (i - 1) * 0.045, 0.79], [side * (1.04 + i * 0.03), y + (i - 1) * 0.105, 0.72]], 0.006, whiskerMat, 14);
  }
}

const resizeObserver = new ResizeObserver(() => {
  const width = Math.max(1, mount.clientWidth);
  const height = Math.max(1, mount.clientHeight);
  renderer.setSize(width, height, false);
  camera.aspect = width / height;
  camera.updateProjectionMatrix();
});
resizeObserver.observe(mount);

function setMood(mood) {
  eyes.forEach((eye) => {
    eye.features.visible = mood !== 'sleeping';
    eye.closedLid.visible = mood === 'sleeping';
    eye.features.userData.targetY = mood === 'tired' ? 0.9 : mood === 'worried' ? 0.96 : mood === 'scared' ? 1.1 : 1;
  });
  sweatDrop.visible = mood === 'feverish';
  zSprites.forEach((sprite) => { sprite.visible = mood === 'sleeping'; });
  yawnMouth.visible = mood === 'tired' || mood === 'hungry' || mood === 'feverish';
  yawnMouth.scale.y = mood === 'tired' ? 0.1 : mood === 'feverish' ? 0.09 : 0.02;
  tongue.visible = mood === 'tired' || mood === 'feverish';
  if (reducedMotion) arms.forEach(({ side, rig }) => {
    const pose = mood === 'scared' ? 2.3 : mood === 'tired' && side === -1 ? 2.5 : mood === 'feverish' && side === 1 ? 2.5 : mood === 'hungry' ? 1.3 : mood === 'worried' ? 0.55 : 0;
    rig.rotation.z = -side * pose;
  });
  if (model.userData.mood !== mood) model.userData.moodStartedAt = performance.now() / 1000;
  model.userData.mood = mood;
}
setMood(stage.dataset.mood || 'happy');
new MutationObserver(() => setMood(stage.dataset.mood || 'happy')).observe(stage, { attributes: true, attributeFilter: ['data-mood'] });

let blinkAt = performance.now() + 2200;
const clock = new THREE.Clock();
function animate(now) {
  const elapsed = clock.getElapsedTime();
  const mood = model.userData.mood || 'happy';
  const moodElapsed = now / 1000 - (model.userData.moodStartedAt || 0);
  let mouthOpen = 0;
  if (mood === 'tired') {
    const phase = moodElapsed % 7;
    mouthOpen = phase < 0.8 ? phase / 0.8 : phase < 2.1 ? 1 : phase < 2.8 ? 1 - (phase - 2.1) / 0.7 : 0;
  } else if (mood === 'hungry') {
    mouthOpen = 0.12 + Math.max(0, Math.sin(moodElapsed * 2.4)) * 0.22;
  } else if (mood === 'feverish') {
    mouthOpen = 0.22 + Math.sin(moodElapsed * 3.8) * 0.1;
  }
  if (reducedMotion) mouthOpen = mood === 'tired' ? 0.42 : mood === 'feverish' ? 0.24 : 0;
  yawnMouth.scale.y = 0.015 + mouthOpen * 0.17;
  tongue.scale.y = 0.008 + mouthOpen * 0.045;
  zSprites.forEach((sprite, index) => {
    sprite.position.y = 1.9 + index * 0.28 + (reducedMotion ? 0 : (elapsed * 0.2 + index * 0.35) % 0.42);
    sprite.material.opacity = reducedMotion ? 0.85 : 0.45 + 0.45 * Math.sin(elapsed * 1.4 + index);
  });
  sweatDrop.position.y = 1.34 + (reducedMotion ? 0 : Math.sin(elapsed * 5) * 0.07);
  const eyeGlance = !reducedMotion && mood === 'worried' ? Math.sin(moodElapsed * 2.8) * 0.045 : !reducedMotion && mood === 'scared' ? Math.sin(moodElapsed * 7) * 0.025 : 0;
  eyes.forEach((eye, index) => { eye.group.position.x = eye.group.userData.baseX + eyeGlance; });
  if (!reducedMotion) {
    const isSleeping = mood === 'sleeping';
    const isScared = mood === 'scared';
    const isFeverish = mood === 'feverish';
    const tiredRub = mood === 'tired' ? Math.max(0, Math.sin((moodElapsed - 2.8) * 2.6)) : 0;
    const hungryReach = mood === 'hungry' ? (0.5 + 0.5 * Math.sin(moodElapsed * 1.6)) : 0;
    const feverWipe = mood === 'feverish' ? (0.5 + 0.5 * Math.sin(moodElapsed * 2.4)) : 0;
    model.position.y = -0.05 + Math.sin(elapsed * (isSleeping ? 1.05 : 1.6)) * (isSleeping ? 0.025 : 0.045);
    model.rotation.y = Math.sin(elapsed * 0.38) * 0.055 + (isScared ? Math.sin(elapsed * 11) * 0.018 : 0);
    model.rotation.z = isFeverish ? Math.sin(elapsed * 8) * 0.012 : isScared ? Math.sin(elapsed * 11) * 0.025 : 0;
    model.position.x = isScared ? Math.sin(elapsed * 10) * 0.045 : mood === 'worried' ? Math.sin(elapsed * 1.2) * 0.012 : 0;
    tailPivot.rotation.z = Math.sin(elapsed * (isSleeping ? 0.45 : isScared ? 7 : 1.5)) * (isSleeping ? 0.018 : isScared ? 0.22 : 0.12);
    arms.forEach(({ side, rig }) => {
      let reach = 0;
      if (mood === 'tired' && side === -1) reach = tiredRub * 2.75;
      else if (mood === 'hungry') reach = (side === -1 ? hungryReach : 1 - hungryReach) * 2.25;
      else if (mood === 'feverish' && side === 1) reach = feverWipe * 2.65;
      else if (mood === 'scared') reach = 2.3 + Math.sin(elapsed * 13 + side) * 0.16;
      else if (mood === 'worried') reach = 0.55 + Math.sin(elapsed * 3.2 + side) * 0.1;
      else if (mood === 'happy' && side === -1) reach = 0.18 + Math.max(0, Math.sin(elapsed * 2.2)) * 0.55;
      rig.position.y = 0.02 + ((mood === 'tired' && side === -1) ? tiredRub * 0.42 : (mood === 'feverish' && side === 1) ? feverWipe * 0.36 : mood === 'scared' ? 0.24 : 0);
      rig.rotation.z = -side * reach;
    });
    if (model.userData.mood !== 'sleeping' && now > blinkAt) {
      eyes.forEach((eye) => { eye.features.userData.blink = now; });
      blinkAt = now + 2600 + Math.random() * 2800;
    }
    eyes.forEach((eye) => {
      const t = eye.features.userData.blink ? Math.min(1, (now - eye.features.userData.blink) / 115) : 1;
      const blink = eye.features.userData.blink ? (t < 0.5 ? 1 - t * 1.7 : 0.15 + (t - 0.5) * 1.7) : 1;
      const target = eye.features.userData.targetY ?? 1;
      eye.features.scale.y += (target * Math.max(0.12, Math.min(1, blink)) - eye.features.scale.y) * 0.42;
      if (t >= 1) delete eye.features.userData.blink;
    });
  }
  renderer.render(scene, camera);
  requestAnimationFrame(animate);
}
requestAnimationFrame(animate);

// Retain the original vector otter if WebGL is unavailable on a teammate's machine.
renderer.domElement.addEventListener('webglcontextlost', (event) => {
  event.preventDefault();
  const template = document.getElementById('otter-template');
  if (template) mount.replaceChildren(template.content.firstElementChild.cloneNode(true));
}, { once: true });
