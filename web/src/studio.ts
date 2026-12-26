/** Studio light: large soft boxes on a dark sweep, so panel shape reads from the reflections. */
import * as THREE from 'three';
export function studioEnv(r: THREE.WebGLRenderer, bright = false): THREE.Texture {
  const s = new THREE.Scene(), add = (w: number, h: number, p: [number, number, number], k: number, c = 0xffffff): void => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), side: THREE.DoubleSide })); m.position.set(...p); m.lookAt(0, 0, 0); s.add(m);
  };
  s.background = new THREE.Color(bright ? 0x9a9da2 : 0x0b0d11);
  const floor = new THREE.Mesh(new THREE.CircleGeometry(40, 32), new THREE.MeshBasicMaterial({ color: bright ? 0x808285 : 0x15171c })); floor.rotation.x = -Math.PI / 2; floor.position.y = -1; s.add(floor);
  add(7, 16, [0, 11, 0], bright ? 3 : 4.2); add(2.2, 18, [-11, 5, 0], 3.4, 0xf2f6ff); add(2.2, 18, [11, 5, 0], 3.4, 0xfff4e8);
  add(14, 2, [0, 5, -14], 2.6); add(14, 2, [0, 5, 14], 2.2);
  const g = new THREE.PMREMGenerator(r), t = g.fromScene(s, 0.012).texture; g.dispose(); return t;
}
