// A shader that uses a word GLSL ES 3.0 keeps for itself fails to compile, and everything drawn with it vanishes
// (snowy streets lost their signs and arcades to a local called "patch"). Scan the shader text for such names.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join } from 'node:path';

const KEPT = ['patch', 'sample', 'filter', 'input', 'output', 'active', 'common', 'partition', 'resource', 'subroutine', 'superp', 'buffer', 'shared', 'coherent', 'volatile', 'restrict', 'precise', 'noperspective', 'smooth', 'centroid', 'flat', 'invariant', 'layout', 'half', 'fixed', 'long', 'short', 'double', 'unsigned', 'goto', 'inline', 'noinline', 'public', 'static', 'extern', 'external', 'interface', 'cast', 'namespace', 'using', 'union', 'enum', 'typedef', 'template', 'this', 'packed', 'sizeof', 'asm', 'class', 'texture', 'row_major'];
const files = (d: string): string[] => readdirSync(d).flatMap(f => { const p = join(d, f); return statSync(p).isDirectory() ? files(p) : p.endsWith('.ts') ? [p] : []; });

test('no shader names a variable with a word GLSL keeps', () => {
  const bad: string[] = [], decl = new RegExp(`\\b(?:float|int|vec[234]|ivec[234]|mat[234]|bool|uint)\\s+(?:[A-Za-z_]\\w*\\s*(?:=[^,;]*)?,\\s*)*(${KEPT.join('|')})\\b`, 'g');
  const inList = new RegExp(`,\\s*(${KEPT.join('|')})\\s*=(?!=)`, 'g');
  for (const f of files('src')) {
    const src = readFileSync(f, 'utf8');
    for (const part of src.split('`').filter((_, i) => i % 2)) { // the text inside template strings, where the shaders live
      if (!/gl_FragColor|gl_Position|void main|vec3|vec4/.test(part)) continue;
      for (const re of [decl, inList]) for (const m of part.matchAll(re)) bad.push(`${f}: ${m[1]} in "${m[0].slice(0, 60)}"`);
    }
  }
  assert.deepEqual(bad, []);
});
