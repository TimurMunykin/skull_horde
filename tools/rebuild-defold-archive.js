import fs from 'node:fs';
import crypto from 'node:crypto';

import { parseArchiveIndex } from './defold-archive.js';
import { decodeManifestFile } from './defold-manifest.js';
import { dmHashString64 } from './defold-hash.js';

function align(length, alignment) {
  return (length + alignment - 1) & ~(alignment - 1);
}

function sha1(buffer) {
  return crypto.createHash('sha1').update(buffer).digest();
}

function md5(buffer) {
  return crypto.createHash('md5').update(buffer).digest();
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

const protoPath = '/mnt/2ff8307b-9b5b-4fa5-8217-119c66b5f2ae/repo/skull_horde/proto/resource/liveupdate_ddf.proto';
const arciBuffer = fs.readFileSync(arciPath);
const arcdBuffer = fs.readFileSync(arcdPath);
const archive = parseArchiveIndex(arciBuffer);
const replacements = JSON.parse(fs.readFileSync(replacementsPath, 'utf8'));
const replacementBuffers = new Map(Object.entries(replacements).map(([url, filePath]) => [url, fs.readFileSync(filePath)]));
const { ManifestFile, ManifestData, manifestFile, manifestData } = await decodeManifestFile(fs.readFileSync(manifestPath), protoPath);

const records = archive.entries.map((entry) => {
  const rawLength = entry.isCompressed ? entry.compressedSize : entry.size;
  const rawData = Buffer.from(arcdBuffer.subarray(entry.offset, entry.offset + rawLength));
  const hashHex = Buffer.from(entry.hash.subarray(0, archive.hashLength)).toString('hex');
  return {
    hashHex,
    hashBuffer: Buffer.from(entry.hash.subarray(0, archive.hashLength)),
    rawData,
    size: entry.size,
    compressedSize: entry.compressedSize,
    flags: entry.flags,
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

  const newHash = sha1(replacementBuffer);
  record.hashBuffer = newHash;
  record.hashHex = newHash.toString('hex');
  record.rawData = replacementBuffer;
  record.size = replacementBuffer.length;
  record.compressedSize = 0xffffffff;
  record.flags = 0;

  resource.hash.data = newHash;
  resource.size = replacementBuffer.length;
  resource.compressedSize = 0xffffffff;
  resource.flags = 1;
}

records.sort((left, right) => Buffer.compare(left.hashBuffer, right.hashBuffer));

const arcdChunks = [];
const entryBuffers = [];
let offset = 0;
for (const record of records) {
  const alignedOffset = align(offset, 4);
  if (alignedOffset > offset) {
    arcdChunks.push(Buffer.alloc(alignedOffset - offset));
    offset = alignedOffset;
  }

  const entryOffset = offset;
  arcdChunks.push(record.rawData);
  offset += record.rawData.length;

  const entryBuffer = Buffer.alloc(16);
  entryBuffer.writeUInt32BE(entryOffset, 0);
  entryBuffer.writeUInt32BE(record.size, 4);
  entryBuffer.writeUInt32BE(record.compressedSize, 8);
  entryBuffer.writeUInt32BE(record.flags, 12);
  entryBuffers.push(entryBuffer);
}

const arcdOut = Buffer.concat(arcdChunks);
const hashSection = Buffer.concat(records.map((record) => hashBlock(record.hashBuffer)));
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
