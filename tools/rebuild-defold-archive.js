import fs from 'node:fs';
import crypto from 'node:crypto';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

import { parseArchiveIndex } from './defold-archive.js';
import { decodeManifestFile } from './defold-manifest.js';
import { dmHashString64 } from './defold-hash.js';
import { encryptXteaCtr } from './defold-crypto.js';

const require = createRequire(import.meta.url);
const lz4 = require('lz4js');

function align(length, alignment) {
  return (length + alignment - 1) & ~(alignment - 1);
}

function sha1(buffer) {
  return crypto.createHash('sha1').update(buffer).digest();
}

function md5(buffer) {
  return crypto.createHash('md5').update(buffer).digest();
}

function compressLz4Block(buffer) {
  const src = Uint8Array.from(buffer);
  const dst = lz4.makeBuffer(lz4.compressBound(src.length));
  const hashTable = new Uint32Array(1 << 16);
  const compressedLength = lz4.compressBlock(src, dst, 0, src.length, hashTable);
  if (!compressedLength || compressedLength >= src.length) {
    return null;
  }
  return Buffer.from(dst.slice(0, compressedLength));
}

function encodeReplacementData(decodedBuffer, originalRecord) {
  let rawData = Buffer.from(decodedBuffer);
  let compressedSize = 0xffffffff;
  let flags = originalRecord.flags;

  if ((flags & 2) !== 0) {
    const compressed = compressLz4Block(rawData);
    if (!compressed) {
      throw new Error('Failed to LZ4-compress replacement data for a resource that is compressed in the original archive');
    }
    rawData = compressed;
    compressedSize = rawData.length;
  } else {
    compressedSize = 0xffffffff;
  }

  if ((flags & 1) !== 0) {
    rawData = encryptXteaCtr(rawData);
  }

  return {
    rawData,
    size: decodedBuffer.length,
    compressedSize,
    flags,
  };
}

function hashBlock(hashBuffer) {
  const block = Buffer.alloc(64);
  hashBuffer.copy(block, 0);
  return block;
}

const [arciPath, arcdPath, manifestPath, replacementsPath, outputDir] = process.argv.slice(2);

if (!arciPath || !arcdPath || !manifestPath || !replacementsPath || !outputDir) {
  console.error('Usage: node tools/rebuild-defold-archive.js <game.arci> <game.arcd> <game.dmanifest> <replacements.json> <output-dir>');
  process.exit(1);
}

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const protoPath = path.join(scriptDir, '..', 'proto', 'resource', 'liveupdate_ddf.proto');
const arciBuffer = fs.readFileSync(arciPath);
const arcdBuffer = fs.readFileSync(arcdPath);
const archive = parseArchiveIndex(arciBuffer);
const replacements = JSON.parse(fs.readFileSync(replacementsPath, 'utf8'));
const replacementsDir = path.dirname(path.resolve(replacementsPath));
const replacementBuffers = new Map(
  Object.entries(replacements).map(([url, filePath]) => {
    const resolvedPath = path.isAbsolute(filePath) ? filePath : path.resolve(replacementsDir, filePath);
    return [url, fs.readFileSync(resolvedPath)];
  }),
);
const { ManifestFile, ManifestData, manifestFile, manifestData } = await decodeManifestFile(fs.readFileSync(manifestPath), protoPath);

const records = archive.entries.map((entry) => {
  const rawLength = entry.isCompressed ? entry.compressedSize : entry.size;
  const rawData = Buffer.from(arcdBuffer.subarray(entry.offset, entry.offset + rawLength));
  const hashHex = Buffer.from(entry.hash.subarray(0, archive.hashLength)).toString('hex');
  return {
    hashHex,
    hashBuffer: Buffer.from(entry.hash.subarray(0, archive.hashLength)),
    rawData,
    offset: entry.offset,
    size: entry.size,
    compressedSize: entry.compressedSize,
    flags: entry.flags,
    originalFlags: entry.flags,
    originalSize: entry.size,
    originalCompressedSize: entry.compressedSize,
  };
});

const recordByHash = new Map(records.map((record) => [record.hashHex, record]));

for (const resource of manifestData.resources) {
  const urlHashHex = dmHashString64(resource.url || '');
  void urlHashHex;
}

for (const [url, replacementBuffer] of replacementBuffers.entries()) {
  const urlHash = BigInt(`0x${dmHashString64(url)}`).toString();
  const resource = manifestData.resources.find((item) => item.urlHash.toString() === urlHash);
  if (!resource) {
    throw new Error(`Manifest resource not found for ${url}`);
  }

  const oldHashHex = Buffer.from(resource.hash.data).toString('hex');
  const record = recordByHash.get(oldHashHex);
  if (!record) {
    throw new Error(`Archive record not found for ${url}`);
  }

  const encoded = encodeReplacementData(replacementBuffer, record);
  const newHash = sha1(replacementBuffer);
  record.hashBuffer = newHash;
  record.hashHex = newHash.toString('hex');
  record.rawData = encoded.rawData;
  record.size = encoded.size;
  record.compressedSize = encoded.compressedSize;
  record.flags = encoded.flags;

  resource.hash.data = newHash;
  resource.size = encoded.size;
  resource.compressedSize = encoded.compressedSize;
}

const arcdChunks = [Buffer.from(arcdBuffer)];
const entryBuffers = [];
let nextOffset = arcdBuffer.length;
for (let index = 0; index < records.length; index += 1) {
  const record = records[index];
  let entryOffset = record.offset;

  if (record.rawData.length !== (archive.entries[index].isCompressed ? archive.entries[index].compressedSize : archive.entries[index].size)
      || record.hashHex !== Buffer.from(archive.entries[index].hash.subarray(0, archive.hashLength)).toString('hex')
      || record.flags !== archive.entries[index].flags
      || record.size !== archive.entries[index].size
      || record.compressedSize !== archive.entries[index].compressedSize) {
    const alignedOffset = align(nextOffset, 4);
    if (alignedOffset > nextOffset) {
      arcdChunks.push(Buffer.alloc(alignedOffset - nextOffset));
      nextOffset = alignedOffset;
    }

    entryOffset = nextOffset;
    record.offset = entryOffset;
    arcdChunks.push(record.rawData);
    nextOffset += record.rawData.length;
  }
}

const arcdOut = Buffer.concat(arcdChunks);
records.sort((left, right) => Buffer.compare(left.hashBuffer, right.hashBuffer));
const hashSection = Buffer.concat(records.map((record) => hashBlock(record.hashBuffer)));
for (const record of records) {
  const entryBuffer = Buffer.alloc(16);
  entryBuffer.writeUInt32BE(record.offset, 0);
  entryBuffer.writeUInt32BE(record.size, 4);
  entryBuffer.writeUInt32BE(record.compressedSize, 8);
  entryBuffer.writeUInt32BE(record.flags, 12);
  entryBuffers.push(entryBuffer);
}
const entrySection = Buffer.concat(entryBuffers);
const entryOffset = align(0x30 + hashSection.length, 4);
const arciOut = Buffer.alloc(entryOffset + entrySection.length);
arciOut.writeUInt32BE(5, 0x00);
arciOut.writeUInt32BE(0, 0x04);
arciOut.writeBigUInt64BE(0n, 0x08);
arciOut.writeUInt32BE(records.length, 0x10);
arciOut.writeUInt32BE(entryOffset, 0x14);
arciOut.writeUInt32BE(0x30, 0x18);
arciOut.writeUInt32BE(archive.hashLength, 0x1c);
hashSection.copy(arciOut, 0x30);
entrySection.copy(arciOut, entryOffset);
const indexMd5 = md5(arciOut.subarray(0x30));
indexMd5.copy(arciOut, 0x20);

manifestFile.data = ManifestData.encode(manifestData).finish();
manifestFile.archiveIdentifier = indexMd5;
const dmanifestOut = ManifestFile.encode(manifestFile).finish();

fs.mkdirSync(outputDir, { recursive: true });
fs.writeFileSync(`${outputDir}/game.arci`, arciOut);
fs.writeFileSync(`${outputDir}/game.arcd`, arcdOut);
fs.writeFileSync(`${outputDir}/game.dmanifest`, dmanifestOut);

console.log(outputDir);
