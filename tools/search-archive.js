import fs from 'node:fs';

import { parseArchiveIndex, readArchiveEntry } from './defold-archive.js';

const [indexPath, dataPath, ...terms] = process.argv.slice(2);

if (!indexPath || !dataPath || terms.length === 0) {
  console.error('Usage: node tools/search-archive.js <game.arci> <game.arcd> <term> [term...]');
  process.exit(1);
}

const indexBuffer = fs.readFileSync(indexPath);
const dataBuffer = fs.readFileSync(dataPath);
const archive = parseArchiveIndex(indexBuffer);

for (let index = 0; index < archive.entries.length; index += 1) {
  const entry = archive.entries[index];
  if (entry.isEncrypted) {
    continue;
  }

  let content;
  try {
    content = readArchiveEntry(dataBuffer, entry);
  } catch {
    continue;
  }

  const text = content.toString('latin1');
  const hit = terms.find((term) => text.includes(term));
  if (!hit) {
    continue;
  }

  const start = Math.max(0, text.indexOf(hit) - 120);
  const end = Math.min(text.length, text.indexOf(hit) + hit.length + 180);
  const snippet = text.slice(start, end).replaceAll('\u0000', '\\0');
  console.log(JSON.stringify({
    index,
    size: entry.size,
    compressedSize: entry.compressedSize,
    flags: entry.flags,
    compressed: entry.isCompressed,
    hit,
    snippet,
  }, null, 2));
}
