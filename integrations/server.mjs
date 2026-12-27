// SPDX-License-Identifier: Apache-2.0
// Stdio MCP bridge. Resolve Studio relative to this file, never the client's cwd.
import { execFileSync, spawn } from 'node:child_process';
import { copyFileSync, existsSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const mac = process.platform === 'darwin';
const studio = join(root, mac ? 'Studio' : 'Studio.exe');
const recipes = join(root, 'characters');
const idPattern = '^[A-Za-z][A-Za-z0-9_-]{0,39}$';
const identifier = new RegExp(idPattern);
const numberMap = {
  type: 'object', propertyNames: { pattern: idPattern },
  additionalProperties: { type: 'number' }, maxProperties: 128
};
const edit = {
  character: { type: 'string', pattern: idPattern, description: 'Recipe basename from forge_catalog. Defaults to Sauron.' },
  frame: { type: 'integer', minimum: 0, maximum: 4194303 },
  params: { ...numberMap, description: 'Recipe parameters such as crown or train.' },
  joints: { ...numberMap, description: 'Joint angles in whole degrees such as head_turn.' },
  blends: { ...numberMap, description: 'Blend weights for recipes with a facial rig.' }
};

function tool(name, description, properties, readOnlyHint = true) {
  return {
    name, description, inputSchema: { type: 'object', properties, additionalProperties: false },
    annotations: { readOnlyHint, destructiveHint: false, openWorldHint: false }
  };
}

const tools = [
  tool('forge_catalog', 'List installed character recipes, clips and the connected project folder.', {}),
  tool('forge_schema', 'Read Studio field names, limits and Forge commands. Use a section such as joints or forge3.geometry.',
    { section: { type: 'string', description: 'Optional dot-separated schema section.' } }),
  tool('forge_check', 'Validate a recipe and preview edits as JSON without saving.', edit),
  tool('forge_preview', 'Render one inline PNG with the supplied edits. Requires a local graphics context.',
    { ...edit, view: { type: 'string', enum: ['editor', 'timeline', 'hero', 'front', 'side', 'back', 'portrait'] } }),
  tool('forge_export', 'Save a static OBJ, MTL and editable snapshot in a fresh exports folder.', edit, false),
  tool('forge_open', 'Open a new visible Studio window with the supplied edits. Use only when requested.', edit, false)
];

function validate(name, args) {
  const spec = tools.find(tool => tool.name === name);
  if (!spec) throw Error('Unknown Blood Forge tool');
  if (!args || typeof args !== 'object' || Array.isArray(args)) throw Error('Expected an argument object');
  for (const [key, value] of Object.entries(args)) {
    const fields = spec.inputSchema.properties;
    if (!Object.hasOwn(fields, key)) throw Error('Unknown argument ' + key);
    const field = fields[key];
    if (field.type === 'object') {
      if (!value || typeof value !== 'object' || Array.isArray(value) || Object.keys(value).length > field.maxProperties)
        throw Error('Expected a numeric map for ' + key);
      for (const [k, v] of Object.entries(value)) {
        if (!identifier.test(k) || !Number.isFinite(v) || (key === 'joints' && !Number.isInteger(v)))
          throw Error('Invalid ' + key + ' entry');
      }
    } else if (field.type === 'integer') {
      if (!Number.isInteger(value) || value < field.minimum || value > field.maximum) throw Error('Invalid frame');
    } else if (typeof value !== 'string' || (field.enum && !field.enum.includes(value)) ||
        (field.pattern && !identifier.test(value))) throw Error('Invalid ' + key);
  }
}

function regular(path) {
  return existsSync(path) && lstatSync(path).isFile();
}

function catalog() {
  return readdirSync(recipes).filter(file => file.endsWith('.forge') && regular(join(recipes, file)))
    .map(file => file.slice(0, -6)).filter(id => identifier.test(id)).sort()
    .map(character => ({ character, clip: regular(join(recipes, character + '.pose')) }));
}

function run(cwd, args) {
  if (!regular(studio)) throw Error(`${studio} is missing. Run ${mac ? './build.sh' : '.\\build.ps1'} in ${root}`);
  try {
    return execFileSync(studio, args, {
      cwd, timeout: 60000, maxBuffer: 4 * 1024 * 1024, encoding: 'utf8', windowsHide: true,
      stdio: ['ignore', 'pipe', 'pipe']
    });
  } catch (error) {
    throw Error(String(error.stdout || error.stderr || error.message).trim().slice(0, 1500));
  }
}

const text = value => ({ type: 'text', text: JSON.stringify(value) });

async function call(name, args) {
  validate(name, args);
  if (name === 'forge_catalog') return [text({ root, built: regular(studio), recipes: catalog() })];
  if (name === 'forge_schema') {
    let item = JSON.parse(run(root, ['--schema']));
    if (args.section) {
      for (const key of args.section.split('.')) {
        if (!identifier.test(key) || !item || !Object.hasOwn(item, key)) throw Error('Unknown schema section');
        item = item[key];
      }
    }
    return [text(item)];
  }

  const character = args.character ?? 'Sauron';
  const entry = catalog().find(x => x.character === character);
  if (!entry) throw Error('Unknown recipe. Use forge_catalog to list available names.');
  const recipe = join(recipes, character + '.forge');
  const flags = ['--character', recipe];
  if (entry.clip) flags.push('--pose');
  if (args.frame !== undefined) flags.push('--frame', String(args.frame));
  for (const [map, option] of [['params', '--param'], ['joints', '--joint'], ['blends', '--blend']]) {
    for (const [k, v] of Object.entries(args[map] ?? {})) flags.push(option, k + '=' + v);
  }

  // Each operation owns its working directory. Never replace the artist's session.
  const retain = name === 'forge_export' || name === 'forge_open';
  const base = retain ? join(root, 'exports') : tmpdir();
  if (retain) mkdirSync(base, { recursive: true });
  const cwd = mkdtempSync(join(base, 'forge-'));
  let keep = false;
  try {
    if (entry.clip) copyFileSync(join(recipes, character + '.pose'), join(cwd, character + '.pose'));
    const report = JSON.parse(run(cwd, [...flags, '--check']));
    if (!report.valid) throw Error('Invalid geometry');
    if (name === 'forge_check') return [text(report)];
    if (name === 'forge_open') {
      const child = spawn(studio, flags, { cwd, detached: true, stdio: 'ignore' });
      await new Promise((resolve, reject) => {
        child.once('spawn', resolve);
        child.once('error', reject);
      });
      child.unref();
      keep = true;
      return [text({ name: report.name, pid: child.pid, workingDirectory: cwd })];
    }
    if (name === 'forge_export') {
      run(cwd, [...flags, '--export', '--snapshot']);
      const files = readdirSync(cwd).map(f => join(cwd, f));
      keep = true;
      return [text({ name: report.name, frame: report.frame, recipe, files })];
    }
    const view = args.view ?? 'editor';
    const input = view === 'timeline' ? ['--timeline', '--preview'] : view === 'editor' ? ['--preview'] : ['--sheet'];
    run(cwd, [...flags, ...input]);
    const suffix = view === 'hero' ? '' : '-' + (view === 'timeline' ? 'editor' : view);
    const image = readFileSync(join(cwd, report.name + suffix + '.png'));
    return [text({ name: report.name, frame: report.frame, view }),
      { type: 'image', mimeType: 'image/png', data: image.toString('base64') }];
  } finally {
    if (!keep) rmSync(cwd, { recursive: true, force: true, maxRetries: 3 });
  }
}

function send(id, message) {
  process.stdout.write(JSON.stringify({ jsonrpc: '2.0', id, ...message }) + '\n');
}

const versions = ['2025-11-25', '2025-06-18', '2025-03-26', '2024-11-05'];
for await (const line of createInterface({ input: process.stdin, crlfDelay: Infinity })) {
  let request;
  try {
    request = JSON.parse(line);
  } catch {
    send(null, { error: { code: -32700, message: 'Parse error' } });
    continue;
  }
  if (request?.jsonrpc !== '2.0' || typeof request.method !== 'string') {
    send(null, { error: { code: -32600, message: 'Invalid request' } });
    continue;
  }
  if (!Object.hasOwn(request, 'id')) continue;
  const { id, method, params } = request;
  if (method === 'initialize') {
    const requested = params?.protocolVersion;
    send(id, { result: {
      protocolVersion: versions.includes(requested) ? requested : versions[0],
      capabilities: { tools: {} }, serverInfo: { name: 'blood-forge', version: '1.0.0' }
    } });
  } else if (method === 'ping') send(id, { result: {} });
  else if (method === 'tools/list') send(id, { result: { tools } });
  else if (method === 'tools/call') {
    try {
      const content = await call(params?.name, params?.arguments ?? {});
      send(id, { result: { content } });
    } catch (error) {
      send(id, { result: { isError: true, content: [{ type: 'text', text: error.message }] } });
    }
  } else send(id, { error: { code: -32601, message: 'Method not found' } });
}
