const MASK_64 = (1n << 64n) - 1n;
const M = 0xc6a4a7935bd1e995n;
const R = 47n;

function mmix(hash, value) {
  let mixed = (value * M) & MASK_64;
  mixed ^= mixed >> R;
  mixed = (mixed * M) & MASK_64;
  hash = (hash * M) & MASK_64;
  hash ^= mixed;
  return hash & MASK_64;
}

export function dmHashBuffer64(buffer) {
  let hash = 0n;
  let offset = 0;
  let remaining = buffer.length;

  while (remaining >= 8) {
    let value = 0n;
    for (let index = 0; index < 8; index += 1) {
      value |= BigInt(buffer[offset + index]) << BigInt(index * 8);
    }
    hash = mmix(hash, value);
    offset += 8;
    remaining -= 8;
  }

  let tail = 0n;
  for (let index = 0; index < remaining; index += 1) {
    tail |= BigInt(buffer[offset + index]) << BigInt(index * 8);
  }

  hash = mmix(hash, tail);
  hash = mmix(hash, BigInt(buffer.length));
  hash ^= hash >> R;
  hash = (hash * M) & MASK_64;
  hash ^= hash >> R;

  return hash & MASK_64;
}

export function dmHashString64(value) {
  return dmHashBuffer64(Buffer.from(value, 'utf8')).toString(16).padStart(16, '0');
}
