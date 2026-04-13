import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';

import { parseArchiveIndex, readArchiveEntry } from '../tools/defold-archive.js';
import { encryptXteaCtr, DEFAULT_DEFOLD_KEY } from '../tools/defold-crypto.js';

const require = createRequire(import.meta.url);
const lz4 = require('lz4js');

function makeHeader({
  version = 5,
  entryCount = 2,
  entryOffset = 0xB0,
  hashOffset = 0x30,
  hashLength = 20,
}) {
  const buffer = Buffer.alloc(0x30);
  buffer.writeUInt32BE(version, 0x00);
  buffer.writeUInt32BE(entryCount, 0x10);
  buffer.writeUInt32BE(entryOffset, 0x14);
  buffer.writeUInt32BE(hashOffset, 0x18);
  buffer.writeUInt32BE(hashLength, 0x1c);
  return buffer;
}

function makeEntry({ offset, size, compressedSize, flags }) {
  const buffer = Buffer.alloc(16);
  buffer.writeUInt32BE(offset, 0x00);
  buffer.writeUInt32BE(size, 0x04);
  buffer.writeUInt32BE(compressedSize, 0x08);
  buffer.writeUInt32BE(flags, 0x0c);
  return buffer;
}

test('parseArchiveIndex reads Defold v5 header and entries', () => {
  const hashes = Buffer.alloc(64 * 2);
  hashes[0] = 0xaa;
  hashes[64] = 0xbb;
  const header = makeHeader({});
  const entries = Buffer.concat([
    makeEntry({ offset: 16, size: 30, compressedSize: 20, flags: 2 }),
    makeEntry({ offset: 64, size: 12, compressedSize: 0xffffffff, flags: 0 }),
  ]);
  const buffer = Buffer.concat([header, hashes, entries]);

  const parsed = parseArchiveIndex(buffer);

  assert.equal(parsed.version, 5);
  assert.equal(parsed.entryCount, 2);
  assert.equal(parsed.hashLength, 20);
  assert.deepEqual(parsed.entries, [
    {
      hash: hashes.subarray(0, 64),
      offset: 16,
      size: 30,
      compressedSize: 20,
      flags: 2,
      isCompressed: true,
      isEncrypted: false,
      isLiveUpdate: false,
    },
    {
      hash: hashes.subarray(64, 128),
      offset: 64,
      size: 12,
      compressedSize: 0xffffffff,
      flags: 0,
      isCompressed: false,
      isEncrypted: false,
      isLiveUpdate: false,
    },
  ]);
});

test('parseArchiveIndex rejects unsupported versions', () => {
  const buffer = makeHeader({ version: 4, entryCount: 0, entryOffset: 0x30, hashOffset: 0x30 });

  assert.throws(() => parseArchiveIndex(buffer), /Unsupported archive index version: 4/);
});

test('readArchiveEntry returns stored bytes for uncompressed entries', () => {
  const indexBuffer = Buffer.concat([
    makeHeader({ entryCount: 1, entryOffset: 0x70, hashOffset: 0x30 }),
    Buffer.alloc(64),
    makeEntry({ offset: 4, size: 5, compressedSize: 0xffffffff, flags: 0 }),
  ]);
  const { entries } = parseArchiveIndex(indexBuffer);
  const dataBuffer = Buffer.from([0x00, 0x00, 0x00, 0x00, ...Buffer.from('hello')]);

  const entryData = readArchiveEntry(dataBuffer, entries[0]);

  assert.equal(entryData.toString('utf8'), 'hello');
});

test('readArchiveEntry decompresses compressed entries', () => {
  const source = Buffer.from('RESET SAVE '.repeat(8));
  const compressed = Buffer.alloc(256);
  const compressedLength = lz4.compressBlock(source, compressed, 0, source.length, lz4.makeBuffer(1 << 16));
  assert.ok(compressedLength > 0);
  const indexBuffer = Buffer.concat([
    makeHeader({ entryCount: 1, entryOffset: 0x70, hashOffset: 0x30 }),
    Buffer.alloc(64),
    makeEntry({ offset: 0, size: source.length, compressedSize: compressedLength, flags: 2 }),
  ]);
  const { entries } = parseArchiveIndex(indexBuffer);

  const entryData = readArchiveEntry(Buffer.from(compressed.subarray(0, compressedLength)), entries[0]);

  assert.equal(entryData.toString('utf8'), source.toString('utf8'));
});

test('readArchiveEntry decrypts encrypted entries with the default Defold key', () => {
  const source = Buffer.from('gui script source');
  const encrypted = encryptXteaCtr(source, DEFAULT_DEFOLD_KEY);
  const indexBuffer = Buffer.concat([
    makeHeader({ entryCount: 1, entryOffset: 0x70, hashOffset: 0x30 }),
    Buffer.alloc(64),
    makeEntry({ offset: 0, size: source.length, compressedSize: 0xffffffff, flags: 1 }),
  ]);
  const { entries } = parseArchiveIndex(indexBuffer);

  const entryData = readArchiveEntry(Buffer.from(encrypted), entries[0]);

  assert.equal(entryData.toString('utf8'), source.toString('utf8'));
});
