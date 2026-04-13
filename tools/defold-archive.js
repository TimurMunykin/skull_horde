import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const lz4 = require('lz4js');

import { encryptXteaCtr, DEFAULT_DEFOLD_KEY } from './defold-crypto.js';

const ENTRY_SIZE = 16;
const HEADER_SIZE = 0x30;
const HASH_SIZE = 64;

export function parseArchiveIndex(buffer) {
  const version = buffer.readUInt32BE(0x00);
  if (version !== 5) {
    throw new Error(`Unsupported archive index version: ${version}`);
  }

  const entryCount = buffer.readUInt32BE(0x10);
  const entryOffset = buffer.readUInt32BE(0x14);
  const hashOffset = buffer.readUInt32BE(0x18);
  const hashLength = buffer.readUInt32BE(0x1c);
  const entries = [];

  for (let index = 0; index < entryCount; index += 1) {
    const hashStart = hashOffset + index * HASH_SIZE;
    const entryStart = entryOffset + index * ENTRY_SIZE;
    const compressedSize = buffer.readUInt32BE(entryStart + 0x08);
    const flags = buffer.readUInt32BE(entryStart + 0x0c);

    entries.push({
      hash: buffer.subarray(hashStart, hashStart + HASH_SIZE),
      offset: buffer.readUInt32BE(entryStart + 0x00),
      size: buffer.readUInt32BE(entryStart + 0x04),
      compressedSize,
      flags,
      isCompressed: compressedSize !== 0xffffffff,
      isEncrypted: (flags & 1) !== 0,
      isLiveUpdate: (flags & 4) !== 0,
    });
  }

  return {
    version,
    headerSize: HEADER_SIZE,
    entryCount,
    entryOffset,
    hashOffset,
    hashLength,
    entries,
  };
}

export function readArchiveEntry(dataBuffer, entry) {
  const length = entry.isCompressed ? entry.compressedSize : entry.size;
  let input = Buffer.from(dataBuffer.subarray(entry.offset, entry.offset + length));
  if (entry.isEncrypted) {
    input = encryptXteaCtr(input, DEFAULT_DEFOLD_KEY);
  }
  if (!entry.isCompressed) {
    return input;
  }

  const output = Buffer.alloc(entry.size);
  lz4.decompressBlock(input, output, 0, input.length, 0);
  return output;
}
