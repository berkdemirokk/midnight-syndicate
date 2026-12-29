import { preview } from 'vite'; import { launch } from './browser.mjs';
// Finds pixels that are not finite numbers (they show as black and white specks once blurred) and the mesh that writes them, looking four ways.
//   DIST=<build> node tools/qa_nan.mjs place,day|sunset|night,0|1(rain),<seconds> ...
const v = await preview({ preview: { port: 0 }, build: { outDir: process.env.DIST ?? 'dist' }, logLevel: 'error' }), b = await launch();
for (const a of process.argv.slice(2)) { const [place, time, wet, skip, more = ''] = a.split(','), p = await b.newPage({ viewport: { width: 852, height: 393 } });
  await p.addInitScript(() => { const t = new EventTarget(); window.__THREE_DEVTOOLS__ = t; window.__o = []; t.addEventListener('observe', e => window.__o.push(e.detail)); });
  await p.goto(`http://localhost:${v.httpServer.address().port}/?tier=phone&place=${place}&time=${time}${wet === '1' ? '&rain' : ''}&auto&skip=${skip}${more}`); await p.waitForFunction('window.__frames>1 && window.__race', null, { timeout: 60000 }); await p.waitForTimeout(1500);
  console.log(a, await p.evaluate(async () => {
    const R = window.__o.find(o => o.isWebGLRenderer || o.capabilities), scenes = window.__o.filter(o => o.isScene); let hit = null;
    for (const s of scenes) { const was = s.onBeforeRender; s.onBeforeRender = function (r, sc, cam, tgt) { was.apply(this, arguments); if (sc.children.length > 5 && cam.isPerspectiveCamera && (!hit || cam.fov !== undefined)) hit = { s: sc, cam }; }; }
    await new Promise(r => { let n = 0; const f = () => ++n > 3 ? r() : requestAnimationFrame(f); f(); });
    if (!hit) return 'no scene';
    const cur = R.getRenderTarget(), W = 1704, H = 786; let T; const mk = () => { const o = window.__t; return o; };
    // borrow the constructor of a render target from the scene's own environment target
    let C = null; const seen = new Set(); const old = R.setRenderTarget; R.setRenderTarget = function (t) { if (t && t.isWebGLRenderTarget) { C ??= t.constructor; window.__type ??= t.texture.type; if (t.texture.type === 1016) window.__type = 1016; } return old.apply(this, arguments); };
    await new Promise(r => { let n = 0; const f = () => ++n > 3 ? r() : requestAnimationFrame(f); f(); }); R.setRenderTarget = old; if (!C) return 'no target';
    T = new C(W, H, { type: 1016 }); const px = new Uint16Array(W * H * 4), tm = R.toneMapping;
    const count = () => { R.setRenderTarget(T); R.clear(); R.render(hit.s, hit.cam); R.readRenderTargetPixels(T, 0, 0, W, H, px); let n = 0, at = null, big = 0; for (let i = 0; i < px.length; i++) { if ((i & 3) === 3) continue; if ((px[i] & 0x7c00) === 0x7c00) { n++; at ??= [(i >> 2) % W, H - Math.floor((i >> 2) / W)]; } else if (!(px[i] & 0x8000) && px[i] > 0x6400) big++; } return { n, at, big }; };
    const all = count(); { const o0 = hit.cam.rotation.y, y0 = hit.cam.rotation.order; let sum = all.n; const near = []; if (!window.__one) { for (let k = 1; k < 4; k++) { hit.cam.rotateY(Math.PI / 2); hit.cam.updateMatrixWorld(); const c = count(); sum += c.n; if (c.n) near.push(k + ':' + c.at); } } if (!sum) return 'clean, four ways'; if (!all.n) return 'turned ' + sum + ' ' + near.join(' '); hit.cam.rotateY(Math.PI / 2); hit.cam.updateMatrixWorld(); } const out = [JSON.stringify(all)];
    const list = []; hit.s.traverseVisible(o => { if (o.isMesh || o.isPoints || o.isLine) list.push(o); });
    for (const o of list) { o.visible = false; const c = count(); o.visible = true; if (c.n < all.n) out.push(`${o.name || o.type} ${o.material.type} order ${o.renderOrder} left ${c.n} parent ${o.parent?.name}|${o.parent?.type} verts ${o.geometry.attributes.position?.count} attrs ${Object.keys(o.geometry.attributes)} frag ${String(o.material.fragmentShader ?? '').slice(0, 160)}`); }
    R.setRenderTarget(cur); return out.join('\n');
  })); await p.close(); }
await b.close(); await v.close(); process.exit(0);
