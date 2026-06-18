import path from 'node:path';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';

import protobuf from 'protobufjs';

async function loadGuiType() {
  const scriptDir = path.dirname(fileURLToPath(import.meta.url));
  const protoPath = path.join(scriptDir, '..', 'proto', 'gamesys', 'gui_ddf.proto');
  const root = new protobuf.Root();
  const protoRoot = path.dirname(path.dirname(protoPath));
  root.resolvePath = (origin, target) => (path.isAbsolute(target) ? target : path.join(protoRoot, target));
  await root.load(protoPath);
  return root.lookupType('dmGuiDDF.SceneDesc');
}

const [inputPath, outputPath, replacementsPath] = process.argv.slice(2);

if (!inputPath || !outputPath || !replacementsPath) {
  console.error('Usage: node tools/patch-guic.js <input.guic> <output.guic> <replacements.json>');
  process.exit(1);
}

const SceneDesc = await loadGuiType();
const scene = SceneDesc.decode(fs.readFileSync(inputPath));
const replacements = JSON.parse(fs.readFileSync(replacementsPath, 'utf8'));

for (const node of scene.nodes) {
  const replacement = replacements[node.id];
  if (replacement !== undefined) {
    node.text = replacement;
  }
}

for (const layout of scene.layouts) {
  for (const node of layout.nodes) {
    const replacement = replacements[node.id];
    if (replacement !== undefined) {
      node.text = replacement;
    }
  }
}

fs.writeFileSync(outputPath, SceneDesc.encode(scene).finish());
console.log(outputPath);
