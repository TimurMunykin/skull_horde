import path from 'node:path';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';

import protobuf from 'protobufjs';

async function loadGuiProto() {
  const scriptDir = path.dirname(fileURLToPath(import.meta.url));
  const protoPath = path.join(scriptDir, '..', 'proto', 'gamesys', 'gui_ddf.proto');
  const root = new protobuf.Root();
  const protoRoot = path.dirname(path.dirname(protoPath));
  root.resolvePath = (origin, target) => (path.isAbsolute(target) ? target : path.join(protoRoot, target));
  await root.load(protoPath);
  return root.lookupType('dmGuiDDF.SceneDesc');
}

const [filePath] = process.argv.slice(2);

if (!filePath) {
  console.error('Usage: node tools/inspect-guic.js <guic-file>');
  process.exit(1);
}

const SceneDesc = await loadGuiProto();
const decoded = SceneDesc.decode(fs.readFileSync(filePath));
const scene = SceneDesc.toObject(decoded, { defaults: true });

const output = {
  script: scene.script,
  fonts: scene.fonts,
  nodes: scene.nodes
    .filter((node) => node.text || node.id || node.font)
    .map((node) => ({ id: node.id, text: node.text, font: node.font, type: node.type, parent: node.parent })),
  layouts: scene.layouts.map((layout) => ({
    name: layout.name,
    nodes: layout.nodes
      .filter((node) => node.text || node.id || node.font)
      .map((node) => ({ id: node.id, text: node.text, font: node.font, type: node.type, parent: node.parent })),
  })),
};

console.log(JSON.stringify(output, null, 2));
