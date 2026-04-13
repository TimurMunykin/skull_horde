import fs from 'node:fs';

import { parseArchiveIndex, readArchiveEntry } from './defold-archive.js';

const [indexPath, dataPath, entryIndexRaw, outputPath] = process.argv.slice(2);

if (!indexPath || !dataPath || entryIndexRaw === undefined) {
  console.error('Usage: node tools/dump-entry.js <game.arci> <game.arcd> <entry-index> [output-file]');
  process.exit(1);
}

const entryIndex = Number.parseInt(entryIndexRaw, 10);
const indexBuffer = fs.readFileSync(indexPath);
const dataBuffer = fs.readFileSync(dataPath);
const archive = parseArchiveIndex(indexBuffer);
const entry = archive.entries[entryIndex];

if (!entry) {
  console.error(`Entry ${entryIndex} not found`);
  process.exit(1);
}

const content = readArchiveEntry(dataBuffer, entry);
if (outputPath) {
  fs.writeFileSync(outputPath, content);
  console.log(outputPath);
} else {
  process.stdout.write(content);
}
