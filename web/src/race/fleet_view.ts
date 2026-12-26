/** Many vehicles for few draws: a model is flattened into one geometry carrying its colours, then instanced. Shared by traffic_view and police_view. */
import * as THREE from 'three';
// @ts-expect-error three ships this without types
import { MeshoptSimplifier } from 'three/examples/jsm/libs/meshopt_simplifier.module.js';
import { mergeGeometries, mergeVertices } from 'three/examples/jsm/utils/BufferGeometryUtils.js';

/** Every mesh of a model as one geometry, each painted by `colour`; undefined leaves a mesh out. */
export const flatten = (root: THREE.Object3D, colour: (m: THREE.Mesh) => THREE.Color | undefined, extra: THREE.BufferGeometry[] = []): THREE.BufferGeometry => {
  const parts: THREE.BufferGeometry[] = [...extra]; root.updateMatrixWorld(true);
  root.traverse(o => {
    const m = o as THREE.Mesh, c = m.isMesh ? colour(m) : undefined; if (!c) return;
    let g = m.geometry.index ? m.geometry.toNonIndexed() : m.geometry.clone(); g.applyMatrix4(m.matrixWorld); if (!g.getAttribute('normal')) g.computeVertexNormals();
    parts.push(tinted(g, c));
  });
  return mergeGeometries(parts)!;
};
/** Thinned to about this many triangles: a passing vehicle does not earn more of the phone's budget. */
export const thin = async (g: THREE.BufferGeometry, most: number): Promise<THREE.BufferGeometry> => {
  await MeshoptSimplifier.ready; const w = mergeVertices(g, 1e-3), pos = w.getAttribute('position').array as Float32Array, ix = new Uint32Array(w.index!.array);
  const [small] = MeshoptSimplifier.simplify(ix, pos, 3, most * 3, 0.03, []); w.setIndex(new THREE.BufferAttribute(small, 1)); g.dispose(); return w;
};
/** Position, normal and one colour, nothing else, so that any two can be merged. */
export const tinted = (g: THREE.BufferGeometry, c: THREE.Color): THREE.BufferGeometry => {
  const flat = g.index ? g.toNonIndexed() : g, n = flat.getAttribute('position').count, col = new Float32Array(n * 3); for (let i = 0; i < n; i++) c.toArray(col, i * 3);
  const out = new THREE.BufferGeometry(); // copied out as plain floats: the models store theirs in different ways
  for (const name of ['position', 'normal'] as const) { const src = flat.getAttribute(name), to = new Float32Array(n * 3); for (let i = 0; i < n; i++) to.set([src.getX(i), src.getY(i), src.getZ(i)], i * 3); out.setAttribute(name, new THREE.BufferAttribute(to, 3)); }
  out.setAttribute('color', new THREE.BufferAttribute(col, 3)); return out;
};
export const box = (w: number, h: number, l: number, x: number, y: number, z: number, c: number): THREE.BufferGeometry => tinted(new THREE.BoxGeometry(w, h, l).translate(x, y, z), new THREE.Color(c));

/** Soft additive light (lamp halos, pools on the road, blue and red over a house front) and the dark patch under a vehicle. All of one owner's are one draw. */
export class Glows {
  readonly mesh: THREE.InstancedMesh; private n = 0;
  private readonly o = new THREE.Object3D(); private readonly c = new THREE.Color();
  constructor(private readonly most: number) {
    const m = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, // light adds, shadow covers side: THREE.DoubleSide, forceSinglePass: true,
      vertexShader: `varying vec2 vU; varying vec3 vC; void main(){ vU=uv*2.-1.; vC=instanceColor; gl_Position=projectionMatrix*viewMatrix*modelMatrix*instanceMatrix*vec4(position,1.); }`,
      fragmentShader: `varying vec2 vU; varying vec3 vC; void main(){ if(vC.r<0.){ vec2 e=smoothstep(vec2(1.),vec2(.45),abs(vU)); gl_FragColor=vec4(0.,0.,0.,.68*e.x*e.y); return; } float a=max(0.,1.-dot(vU,vU)); gl_FragColor=vec4(vC*a*a,0.); }` });
    this.mesh = new THREE.InstancedMesh(new THREE.PlaneGeometry(1, 1), m, most); this.mesh.setColorAt(0, this.c); this.mesh.count = 0; this.mesh.frustumCulled = false; this.mesh.renderOrder = 2;
  }
  /** A patch w by h: flat on the road when face is undefined, else turned as given. */
  put(x: number, y: number, z: number, w: number, h: number, r: number, g: number, b: number, face?: THREE.Quaternion, yaw = 0): void {
    if (this.n >= this.most) return; const o = this.o; o.position.set(x, y, z); o.scale.set(w, h, 1);
    if (face) o.quaternion.copy(face); else o.rotation.set(-Math.PI / 2, 0, yaw, 'YXZ'); o.updateMatrix();
    this.mesh.setMatrixAt(this.n, o.matrix); this.mesh.setColorAt(this.n++, this.c.setRGB(r, g, b));
  }
  /** The soft dark patch under a vehicle w wide and h long. */
  shade(x: number, z: number, w: number, h: number, yaw: number): void { this.put(x, 0.025, z, w, h, -1, 0, 0, undefined, yaw); }
  done(): void { this.mesh.count = this.n; this.n = 0; this.mesh.instanceMatrix.needsUpdate = true; this.mesh.instanceColor!.needsUpdate = true; }
}
