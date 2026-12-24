// Offline path tracer for the garage: light for a lightmap (plus mean light direction) and for vertices. g++ -O3 -march=native -fopenmp
// usage: trace <dir> <samples lightmap> <samples vertex>. Reads scene.raw, writes light.raw (f32 rgb + dir xyz + mask per texel) and vlight.raw (f32 rgb).
#include "bvh.h"
struct Lamp { V c, col; float pow = 0, r = 0; std::vector<int> tri; std::vector<float> cdf; float area = 0; }; static std::vector<Lamp> L; static std::vector<Tri> LT; static std::vector<float> LA;
/** Direct light at p. The lamp is drawn by power over distance, then a point on it by area. dir collects the luminance-weighted direction. */
static V direct(V p, V n, Rng &R, V &dir) {
  static thread_local std::vector<float> w; w.resize(L.size()); float sum = 0; for (size_t i = 0; i < L.size(); i++) { V d = L[i].c - p; float d2 = dot(d, d); sum += w[i] = L[i].pow / (d2 + L[i].r * L[i].r * .3f + .01f) * (dot(d, n) < -L[i].r ? 0.f : 1.f); } if (sum <= 0) return {0, 0, 0};
  float u = R() * sum; size_t i = 0; while (i + 1 < L.size() && u >= w[i]) u -= w[i++]; const Lamp &l = L[i]; if (w[i] <= 0) return {0, 0, 0}; float pl = w[i] / sum, k = R() * l.area; size_t j = std::lower_bound(l.cdf.begin(), l.cdf.end(), k) - l.cdf.begin(); j = std::min(j, l.tri.size() - 1); const Tri &t = LT[l.tri[j]];
  float a = std::sqrt(R()), b = R(); V q = t.a + t.e1 * (a * (1 - b)) + t.e2 * (a * b), d = q - p; float d2 = std::max(dot(d, d), 1e-4f), dl = std::sqrt(d2); d = d * (1 / dl); float cs = dot(n, d), cl = -dot(t.n, d); if (cs <= 0 || cl <= 0) return {0, 0, 0}; float tt; if (hit(p, d, dl - 2e-3f, tt, true) >= 0) return {0, 0, 0};
  V e = l.col * (cs * cl / std::max(d2, .004f) * l.area / pl / 3.14159265f); dir = dir + d * lum(e); return e; // outgoing light of a white surface
}
static V gather(V p, V n, Rng &R, V &dir, bool &inside) {
  V out = direct(p, n, R, dir), d = hemi(n, R), d0 = d, tp{1, 1, 1}, ind{0, 0, 0}; V o = p;
  for (int b = 0; b < 4; b++) { float t; int h = hit(o, d, 1e9f, t, false); if (h < 0) break; const Tri &q = T[h]; V m = q.n; if (dot(m, d) > 0) { if (b == 0 && t < .12f) inside = true; m = m * -1; } tp = tp * alb[h]; o = o + d * t + m * 2e-3f; V dummy{0, 0, 0}; ind = ind + tp * direct(o, m, R, dummy); d = hemi(m, R); }
  ind = clampf(ind, 1.2f); dir = dir + d0 * lum(ind); return clampf(out, 24.f) + ind;
}
template <class X> static void rd(FILE *f, std::vector<X> &v, size_t n) { v.resize(n); if (fread(v.data(), sizeof(X), n, f) != n) { puts("short read"); exit(1); } }
int main(int, char **av) {
  std::string D = av[1]; int sL = atoi(av[2]), sV = atoi(av[3]); FILE *f = fopen((D + "/scene.raw").c_str(), "rb"); std::vector<uint32_t> h, lampId, lmId; rd(f, h, 6); int nt = h[0], nl = h[1], nm = h[2], nv = h[3], S = h[4]; std::vector<float> a, b, c, d, m, v; rd(f, a, nt * 9); rd(f, b, nt * 3); rd(f, c, nl * 9); rd(f, d, nl * 3); rd(f, lampId, nl); rd(f, m, nm * 24); rd(f, lmId, nm); rd(f, v, nv * 7); fclose(f);
  auto tri = [](const float *p) { V A{p[0], p[1], p[2]}, B{p[3], p[4], p[5]}, C{p[6], p[7], p[8]}; Tri t{A, B - A, C - A, {}}; t.n = nrm(cross(t.e1, t.e2)); return t; };
  for (int i = 0; i < nt; i++) { T.push_back(tri(&a[i * 9])); alb.push_back({b[i * 3], b[i * 3 + 1], b[i * 3 + 2]}); ord.push_back(i); } std::vector<V> cen; for (auto &t : T) cen.push_back(t.a + (t.e1 + t.e2) * (1 / 3.f)); N.reserve(nt * 2); build(0, nt, cen);
  L.resize(h[5]); for (int i = 0; i < nl; i++) { Tri t = tri(&c[i * 9]); float ar = .5f * len(cross(t.e1, t.e2)); Lamp &l = L[lampId[i]]; l.tri.push_back(LT.size()); LT.push_back(t); l.area += ar; l.cdf.push_back(l.area); l.c = l.c * 1 + (t.a + (t.e1 + t.e2) * (1 / 3.f)) * ar; l.col = {d[i * 3], d[i * 3 + 1], d[i * 3 + 2]}; }
  for (auto &l : L) if (l.area > 0) { l.c = l.c * (1 / l.area); l.pow = l.area * lum(l.col); for (int j : l.tri) for (V p : {LT[j].a, LT[j].a + LT[j].e1, LT[j].a + LT[j].e2}) l.r = std::max(l.r, len(p - l.c)); }
  // Lightmap: rasterise charts into the atlas, trace, filter within a chart
  std::vector<V> P(S * S), Q(S * S), C(S * S), Dn(S * S); std::vector<int> id(S * S, -1);
  for (int i = 0; i < nm; i++) { const float *p = &m[i * 24]; float u[3], w[3]; for (int k = 0; k < 3; k++) { u[k] = p[k * 8 + 6] * S; w[k] = p[k * 8 + 7] * S; } float ar = (u[1] - u[0]) * (w[2] - w[0]) - (u[2] - u[0]) * (w[1] - w[0]); if (std::fabs(ar) < 1e-9f) continue;
    for (int y = std::max(0.f, std::floor(std::min({w[0], w[1], w[2]}) - 1)); y <= std::min(S - 1.f, std::max({w[0], w[1], w[2]}) + 1); y++) for (int x = std::max(0.f, std::floor(std::min({u[0], u[1], u[2]}) - 1)); x <= std::min(S - 1.f, std::max({u[0], u[1], u[2]}) + 1); x++) {
      float X = x + .5f, Y = y + .5f, k1 = ((X - u[0]) * (w[2] - w[0]) - (u[2] - u[0]) * (Y - w[0])) / ar, k2 = ((u[1] - u[0]) * (Y - w[0]) - (X - u[0]) * (w[1] - w[0])) / ar, k0 = 1 - k1 - k2; float e = .02f; if (k0 < -e || k1 < -e || k2 < -e) continue; V o{0, 0, 0}, n{0, 0, 0}; float k[3] = {k0, k1, k2}; for (int j = 0; j < 3; j++) { o = o + V{p[j * 8], p[j * 8 + 1], p[j * 8 + 2]} * k[j]; n = n + V{p[j * 8 + 3], p[j * 8 + 4], p[j * 8 + 5]} * k[j]; } int q = y * S + x; P[q] = o; Q[q] = nrm(n); id[q] = lmId[i]; } }
  #pragma omp parallel for schedule(dynamic, 4)
  for (int y = 0; y < S; y++) for (int x = 0; x < S; x++) { int q = y * S + x; if (id[q] < 0) continue; Rng R{uint32_t(q * 2654435761u) | 1u}; for (int i = 0; i < 8; i++) R(); V n = Q[q], t = nrm(std::fabs(n.y) > .9f ? cross(n, {1, 0, 0}) : cross(n, {0, 1, 0})), b2 = cross(n, t), s{0, 0, 0}, dr{0, 0, 0}; int in = 0; for (int i = 0; i < sL; i++) { bool ins = false; V o = P[q] + n * 3e-3f + t * ((R() - .5f) * .03f) + b2 * ((R() - .5f) * .03f); s = s + gather(o, n, R, dr, ins); in += ins; } if (in > sL * .45f) { id[q] = -2; continue; } C[q] = s * (1.f / sL); Dn[q] = dr * (1.f / sL); }
  // Clean-up: cap fireflies at the neighbourhood's level, then an edge-stopping blur steered by a smoothed copy, so noise cannot steer it
  auto near = [&](int q, int x, int y, int i, int j) { int X = x + i, Y = y + j; if (X < 0 || Y < 0 || X >= S || Y >= S) return -1; int r = Y * S + X; return id[r] != id[q] || dot(Q[q], Q[r]) < .9f || std::fabs(dot(P[r] - P[q], Q[q])) > .06f ? -1 : r; };
  auto each = [&](std::vector<V> &to, auto f) { auto t = to;
    #pragma omp parallel for schedule(dynamic, 16)
    for (int y = 0; y < S; y++) for (int x = 0; x < S; x++) if (id[y * S + x] >= 0) t[y * S + x] = f(y * S + x, x, y); to = t; };
  each(C, [&](int q, int x, int y) { float l[25]; int n = 0; for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { int r = near(q, x, y, i, j); if (r >= 0) l[n++] = lum(C[r]); } std::nth_element(l, l + n / 2, l + n); return clampf(C[q], l[n / 2] * 1.6f + 1e-3f); });
  std::vector<V> G = C; for (int k = 0; k < 2; k++) each(G, [&](int q, int x, int y) { V s{0, 0, 0}; int w = 0; for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { int r = near(q, x, y, i, j); if (r >= 0) { s = s + G[r]; w++; } } return s * (1.f / w); });
  for (int pass = 0; pass < 4; pass++) { int st = 1 << pass; const float g[3] = {.375f, .25f, .0625f}; auto C0 = C, D0 = Dn; auto blur = [&](const std::vector<V> &A, int q, int x, int y) { V s{0, 0, 0}; float w = 0, l0 = lum(G[q]); for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { int r = near(q, x, y, i * st, j * st); if (r < 0) continue; float dl = (lum(G[r]) - l0) / (l0 * .22f + .004f), k = g[std::abs(i)] * g[std::abs(j)] * std::exp(-dl * dl); s = s + A[r] * k; w += k; } return s * (1 / w); };
    each(C, [&](int q, int x, int y) { return blur(C0, q, x, y); }); each(Dn, [&](int q, int x, int y) { return blur(D0, q, x, y); }); }
  for (int pass = 0; pass < 6; pass++) { auto id2 = id; auto C2 = C; auto D2 = Dn; for (int y = 0; y < S; y++) for (int x = 0; x < S; x++) { int q = y * S + x; if (id[q] >= 0) continue; V s{0, 0, 0}, dr{0, 0, 0}; int w = 0; for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { int X = x + i, Y = y + j; if (X < 0 || Y < 0 || X >= S || Y >= S || id[Y * S + X] < 0) continue; s = s + C[Y * S + X]; dr = dr + Dn[Y * S + X]; w++; id2[q] = id[Y * S + X]; } if (w) { C2[q] = s * (1.f / w); D2[q] = dr * (1.f / w); } } id = id2; C = C2; Dn = D2; }
  FILE *o = fopen((D + "/light.raw").c_str(), "wb"); for (int q = 0; q < S * S; q++) { V n = id[q] >= 0 ? nrm(Dn[q] + Q[q] * 1e-6f) : V{0, 1, 0}; float z[7] = {C[q].x, C[q].y, C[q].z, n.x, n.y, n.z, id[q] >= 0 ? 1.f : 0.f}; fwrite(z, 4, 7, o); } fclose(o);
  std::vector<V> E(nv);
  #pragma omp parallel for schedule(dynamic, 64)
  for (int i = 0; i < nv; i++) { const float *p = &v[i * 7]; V n = nrm({p[3], p[4], p[5]}), s{0, 0, 0}, dr{0, 0, 0}; Rng R{uint32_t((i + 77) * 2654435761u) | 1u}; for (int k = 0; k < 8; k++) R(); int ok = 0; for (int k = 0; k < sV; k++) { V m = n; if (p[6] > .5f && (k & 1)) m = m * -1; V o = V{p[0], p[1], p[2]} + m * 8e-3f; bool in = false; V e = gather(o, m, R, dr, in); if (in) continue; s = s + e; ok++; } E[i] = s * (1.f / std::max(ok, 1)); }
  o = fopen((D + "/vlight.raw").c_str(), "wb"); fwrite(E.data(), 12, nv, o); fclose(o); printf("baked %d tris, %d lamps\n", nt, (int)L.size());
}
