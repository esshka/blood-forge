// SPDX-License-Identifier: Apache-2.0
// Exercise MCP over stdin/stdout against a fresh copy of the compiled editor.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, realpathSync, rmSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const source = fileURLToPath(new URL('../', import.meta.url));
// Node resolves the server module's path through /var -> /private/var on macOS.
const dir = realpathSync(mkdtempSync(join(tmpdir(), 'Blood Forge plugin ')));
const render = process.argv.includes('--render');
const request = (id, method, params) => ({ jsonrpc: '2.0', id, method, params });
const call = (id, name, args = {}) => request(id, 'tools/call', { name, arguments: args });
const edit = { character: 'Sauron', frame: 22, params: { crown: 51 }, joints: { head_turn: 15 } };

try {
  mkdirSync(join(dir, 'integrations'));
  mkdirSync(join(dir, 'characters'));
  const studio = process.platform === 'darwin' ? 'Studio' : 'Studio.exe';
  for (const file of [studio, 'integrations/server.mjs', 'characters/BaradDur.parts',
    'characters/Sauron.forge', 'characters/Sauron.pose']) copyFileSync(join(source, file), join(dir, file));
  const requests = [
    request(1, 'initialize', { protocolVersion: '2025-06-18', capabilities: {}, clientInfo: { name: 'check', version: '1' } }),
    request(undefined, 'notifications/initialized', {}),
    request(2, 'tools/list'), call(3, 'forge_catalog'), call(4, 'forge_schema', { section: 'forge3.geometry' }),
    call(5, 'forge_check', edit), call(6, 'forge_export', edit),
    call(7, 'forge_check', { character: '../Sauron' }),
    call(8, 'forge_check', { params: { crown: 1000 } }),
    call(9, 'forge_check', { joints: { head_turn: 12.4 } }),
    call(10, 'forge_open', { executable: 'unexpected' }),
    call(11, 'forge_preview', { view: '../test' }),
    call(12, 'forge_check'), request(13, 'ping'),
    call(14, 'forge_check', { frame: -1 }),
    call(15, 'forge_schema', { section: 'constructor' })
  ];
  if (render) {
    requests.push(call(16, 'forge_preview', { ...edit, view: 'timeline' }));
    requests.push(call(17, 'forge_preview', { ...edit, view: 'hero' }));
  }
  const child = spawnSync(process.execPath, [join(dir, 'integrations/server.mjs')], {
    cwd: tmpdir(), input: requests.map(r => JSON.stringify(r)).join('\n') + '\n',
    timeout: 120000, maxBuffer: 8 * 1024 * 1024, encoding: 'utf8'
  });
  if (child.error) throw child.error;
  assert.equal(child.status, 0, child.stderr);
  const messages = child.stdout.trim().split('\n').map(line => JSON.parse(line));
  assert.equal(messages.length, requests.length - 1);
  const results = new Map(messages.map(msg => [msg.id, msg.result]));
  const data = id => JSON.parse(results.get(id).content[0].text);
  assert.equal(results.get(1).protocolVersion, '2025-06-18');
  assert.deepEqual(results.get(2).tools.map(t => t.name).sort(),
    ['forge_catalog','forge_check','forge_export','forge_open','forge_preview','forge_schema']);
  assert.deepEqual(data(3).recipes, [{ character: 'Sauron', clip: true }]);
  assert.match(JSON.stringify(data(4)), /extrude/);
  assert.equal(data(5).valid, true);
  assert.equal(data(5).frame, 22);
  assert.equal(data(5).params.crown, 51);
  assert.equal(data(5).angles.head_turn, 15);
  const files = data(6).files;
  for (const ext of ['obj','mtl','pose','params','profile']) {
    const file = files.find(f => f.endsWith('.' + ext));
    assert(file && file.startsWith(join(dir, 'exports')) && statSync(file).size > 0);
  }
  for (const id of [7,8,9,10,11,14,15]) assert.equal(results.get(id).isError, true, 'Expected error ' + id);
  assert.equal(data(12).frame, 0);
  assert.equal(data(12).params.crown, 47);
  assert.deepEqual(results.get(13), {});
  assert.equal(readdirSync(join(dir, 'exports')).length, 1);
  assert.deepEqual(readFileSync(join(dir, 'characters/Sauron.pose')), readFileSync(join(source, 'characters/Sauron.pose')));
  if (render) {
    for (const id of [16,17]) {
      assert.equal(data(id).frame, 22);
      const png = results.get(id).content[1];
      assert.equal(png.mimeType, 'image/png');
      const bytes = Buffer.from(png.data, 'base64');
      assert(bytes.length > 10000);
      assert.equal(bytes.subarray(0, 8).toString('hex'), '89504e470d0a1a0a');
      assert.equal(bytes.readUInt32BE(16), id === 16 ? 1360 : 1280);
    }
  }
  console.log('Blood Forge MCP passed ' + messages.length + ' requests.');
} finally {
  rmSync(dir, { recursive: true, force: true, maxRetries: 3 });
}
