// SPDX-License-Identifier: Apache-2.0
// Use the git inventory in a checkout and the actual files in an extracted ZIP.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { posix } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const archive = process.argv.includes('--archive');
const portable = process.argv.includes('--portable') || (!existsSync(root + 'package.blood') && existsSync(root + 'START.txt'));
const checkout = !archive && !portable && existsSync(root + '.git');

// A source ZIP may already have been built locally. Only ignore generated output
// in user workspaces. The release pipeline checks the full archive inventory.
function inventory(prefix = '') {
  const result = [];
  for (const item of readdirSync(root + prefix, { withFileTypes: true })) {
    const rel = posix.join(prefix, item.name);
    if (!archive && !prefix) {
      if (['.git', '.deps', '.blood', 'exports', 'dist', 'node_modules'].includes(rel)) continue;
      if (!portable && /\.(?:exe|obj|mtl|mp4|png|blend|profile|pose|params)$/i.test(rel)) continue;
    }
    if (item.isDirectory()) result.push(...inventory(rel));
    else if (item.isFile()) result.push(rel);
    else if (archive) throw Error('Unexpected archive entry: ' + rel);
  }
  return result;
}
const paths = checkout
  ? execFileSync('git', ['ls-files', '-z'], { cwd: root, encoding: 'utf8' }).split('\0').filter(Boolean)
  : inventory();
const files = new Set(paths);
const read = file => readFileSync(root + file, 'utf8');
const requireFile = file => assert(files.has(file) && existsSync(root + file), 'Missing or mis-cased file: ' + file);
assert.equal(new Set(paths.map(p => p.toLowerCase())).size, files.size, 'Case collision on Windows');
for (const file of ['README.md', 'LICENSE', 'THIRD_PARTY.md', 'AGENTS.md', 'CLAUDE.md',
  'connect.ps1', 'Open Sauron.cmd', 'characters/Sauron.forge', 'characters/Sauron.pose',
  'characters/BaradDur.parts', 'docs/guides/PLUGINS.md', 'docs/guides/CHARACTERS.md',
  'docs/reference/PROCEDURAL.md', 'integrations/test.mjs',
  'integrations/plugin/skills/forge/SKILL.md', 'scripts/check-workshop.ps1']) requireFile(file);
if (portable) {
  requireFile('Studio.exe');
  requireFile('START.txt');
} else {
  for (const file of ['package.blood', 'build.ps1', 'src/app/main.blood', 'src/mcp/server.blood',
    'src/mcp/install.blood', 'scripts/release.ps1',
    'scripts/render-sauron.py', '.github/workflows/ci.yml']) requireFile(file);
}

const manifests = ['.codex-plugin', '.claude-plugin'].map(folder => {
  const path = 'integrations/plugin/' + folder + '/plugin.json';
  requireFile(path);
  return JSON.parse(read(path));
});
for (const p of manifests) {
  assert.equal(p.name, 'blood-forge');
  assert.equal(p.version, manifests[0].version);
}
for (const client of ['codex', 'claude']) {
  const path = 'integrations/' + client + '-marketplace.json';
  requireFile(path);
  const catalog = JSON.parse(read(path));
  assert.equal(catalog.name, 'forge-local');
  assert.equal(catalog.plugins[0].name, manifests[0].name);
  const source = catalog.plugins[0].source;
  assert.equal(source.path ?? source, './plugins/blood-forge');
}

let links = 0;
for (const file of paths) {
  assert(!/(^|\/)(?:\.deps|\.git|dist|exports|node_modules)\//.test(file), 'Unexpected local directory: ' + file);
  assert(!/\.(?:zip|pem|key|pdb|lib|dll)$|(^|\/)\.env$|(^|\/)\.mcp\.json$/i.test(file), 'Unexpected file: ' + file);
  if (!portable) {
    assert(!/\.(?:exe|obj|mtl|mp4|blend|profile)$/i.test(file), 'Unexpected build output: ' + file);
    if (file.endsWith('.blood')) {
      assert(file === 'package.blood' || file.startsWith('src/') || file.startsWith('tests/'), file);
      if (file.startsWith('src/')) assert(!/^test "/m.test(read(file)), 'Move test to tests/: ' + file);
    }
  }
  if (!file.endsWith('.md')) continue;
  for (const [, href] of read(file).matchAll(/\]\(([^)\n]+)\)/g)) {
    if (/^https?:\/\//.test(href)) continue;
    const [rel, id] = decodeURIComponent(href).split('#');
    const dest = rel ? posix.join(posix.dirname(file), rel) : file;
    requireFile(dest);
    if (id) {
      const headings = [...read(dest).matchAll(/^#+ (.+)$/gm)].map(m =>
        m[1].trim().toLowerCase().replace(/[^a-z0-9 -]/g, '').replaceAll(' ', '-'));
      assert(headings.includes(id), 'Unknown heading in ' + file + ': ' + href);
    }
    links++;
  }
}
for (const [, library] of read('characters/Sauron.forge').matchAll(/^use (\S+)/gm)) requireFile('characters/' + library);
console.log('Checked ' + files.size + ' files and ' + links + ' internal documentation links.');
