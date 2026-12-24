// Vectors, triangles and a small ray tree shared by trace.cpp and city.cpp.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>
struct V { float x, y, z; V operator+(V b) const { return {x + b.x, y + b.y, z + b.z}; } V operator-(V b) const { return {x - b.x, y - b.y, z - b.z}; } V operator*(float k) const { return {x * k, y * k, z * k}; } V operator*(V b) const { return {x * b.x, y * b.y, z * b.z}; } };
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; } static V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static float len(V a) { return std::sqrt(dot(a, a)); } static V nrm(V a) { return a * (1 / std::max(len(a), 1e-9f)); } static float lum(V c) { return .3f * c.x + .59f * c.y + .11f * c.z; }
struct Tri { V a, e1, e2, n; }; struct Node { V lo, hi; int l, r, a, b; };
static std::vector<Tri> T; static std::vector<int> ord; static std::vector<Node> N; static std::vector<V> alb;
static float ax(V v, int k) { return k == 0 ? v.x : k == 1 ? v.y : v.z; }
static int build(int a, int b, std::vector<V> &c) {
  Node n; n.lo = {1e9, 1e9, 1e9}; n.hi = {-1e9, -1e9, -1e9}; V cl = n.lo, ch = n.hi;
  for (int i = a; i < b; i++) { const Tri &t = T[ord[i]]; for (V p : {t.a, t.a + t.e1, t.a + t.e2}) { n.lo = {std::min(n.lo.x, p.x), std::min(n.lo.y, p.y), std::min(n.lo.z, p.z)}; n.hi = {std::max(n.hi.x, p.x), std::max(n.hi.y, p.y), std::max(n.hi.z, p.z)}; } V p = c[ord[i]]; cl = {std::min(cl.x, p.x), std::min(cl.y, p.y), std::min(cl.z, p.z)}; ch = {std::max(ch.x, p.x), std::max(ch.y, p.y), std::max(ch.z, p.z)}; }
  n.a = a; n.b = b; n.l = n.r = -1; int id = N.size(); N.push_back(n); if (b - a <= 4) return id;
  int best = -1, bs = 0; float bc = 1e30f; const int B = 16;
  for (int k = 0; k < 3; k++) { float lo = ax(cl, k), w = ax(ch, k) - lo; if (w < 1e-6f) continue; struct { V lo, hi; int n; } q[B]; for (auto &x : q) x = {{1e9, 1e9, 1e9}, {-1e9, -1e9, -1e9}, 0};
    for (int i = a; i < b; i++) { int j = std::min(B - 1, int((ax(c[ord[i]], k) - lo) / w * B)); const Tri &t = T[ord[i]]; for (V p : {t.a, t.a + t.e1, t.a + t.e2}) { q[j].lo = {std::min(q[j].lo.x, p.x), std::min(q[j].lo.y, p.y), std::min(q[j].lo.z, p.z)}; q[j].hi = {std::max(q[j].hi.x, p.x), std::max(q[j].hi.y, p.y), std::max(q[j].hi.z, p.z)}; } q[j].n++; }
    for (int s = 1; s < B; s++) { float cost = 0; for (int side = 0; side < 2; side++) { V l = {1e9, 1e9, 1e9}, h = {-1e9, -1e9, -1e9}; int m = 0; for (int j = side ? s : 0; j < (side ? B : s); j++) if (q[j].n) { m += q[j].n; l = {std::min(l.x, q[j].lo.x), std::min(l.y, q[j].lo.y), std::min(l.z, q[j].lo.z)}; h = {std::max(h.x, q[j].hi.x), std::max(h.y, q[j].hi.y), std::max(h.z, q[j].hi.z)}; } if (!m) { cost = 1e30f; break; } V d = h - l; cost += m * (d.x * d.y + d.y * d.z + d.z * d.x); } if (cost < bc) { bc = cost; best = k; bs = s; } } }
  int m; if (best < 0) m = (a + b) / 2; else { float lo = ax(cl, best), w = ax(ch, best) - lo; m = std::partition(ord.begin() + a, ord.begin() + b, [&](int i) { return std::min(B - 1, int((ax(c[i], best) - lo) / w * B)) < bs; }) - ord.begin(); if (m == a || m == b) m = (a + b) / 2; }
  int l = build(a, m, c), r = build(m, b, c); N[id].l = l; N[id].r = r; return id;
}
/** Nearest hit, or any hit closer than tm when any is set. */
static int hit(V o, V d, float tm, float &t, bool any) {
  V inv{1 / d.x, 1 / d.y, 1 / d.z}; int st[64], sp = 0, id = -1; st[sp++] = 0; t = tm;
  while (sp) { const Node &n = N[st[--sp]]; float a = (n.lo.x - o.x) * inv.x, b = (n.hi.x - o.x) * inv.x, lo = std::min(a, b), hi = std::max(a, b); a = (n.lo.y - o.y) * inv.y; b = (n.hi.y - o.y) * inv.y; lo = std::max(lo, std::min(a, b)); hi = std::min(hi, std::max(a, b)); a = (n.lo.z - o.z) * inv.z; b = (n.hi.z - o.z) * inv.z; lo = std::max(lo, std::min(a, b)); hi = std::min(hi, std::max(a, b));
    if (hi < std::max(lo, 0.f) || lo > t) continue; if (n.l >= 0) { st[sp++] = n.l; st[sp++] = n.r; continue; }
    for (int i = n.a; i < n.b; i++) { const Tri &q = T[ord[i]]; V p = cross(d, q.e2); float det = dot(q.e1, p); if (std::fabs(det) < 1e-12f) continue; float f = 1 / det; V s = o - q.a; float u = f * dot(s, p); if (u < 0 || u > 1) continue; V r = cross(s, q.e1); float v = f * dot(d, r); if (v < 0 || u + v > 1) continue; float h = f * dot(q.e2, r); if (h > 1e-4f && h < t) { t = h; id = ord[i]; if (any) return id; } } }
  return id;
}
struct Rng { uint32_t s; float operator()() { s ^= s << 13; s ^= s >> 17; s ^= s << 5; return (s >> 8) * (1.f / 16777216.f); } };
static V clampf(V c, float m) { float l = lum(c); return l > m ? c * (m / l) : c; }
static V hemi(V n, Rng &R) { float a = 6.2831853f * R(), z = 2 * R() - 1, s = std::sqrt(std::max(0.f, 1 - z * z)); return nrm(n + V{s * std::cos(a), s * std::sin(a), z} * .999f); }
