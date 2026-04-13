export const DEFAULT_DEFOLD_KEY = Buffer.from('aQj8CScgNP4VsfXK', 'utf8');

function toIntArray(data, length) {
  const result = new Array(length >> 2).fill(0);
  for (let index = 0; index < data.length; index += 1) {
    const wordIndex = index >>> 2;
    result[wordIndex] |= (data[index] & 0xff) << ((3 - (index & 3)) << 3);
  }
  return result;
}

function toByteArray(data) {
  const length = data.length << 2;
  const result = Buffer.alloc(length);
  for (let index = 0; index < length; index += 1) {
    result[index] = (data[index >>> 2] >>> ((3 - (index & 3)) << 3)) & 0xff;
  }
  return result;
}

function encryptBlock(values, key) {
  let sum = 0;
  const delta = -1640531527;
  let v0 = values[0] | 0;
  let v1 = values[1] | 0;

  for (let round = 0; round < 32; round += 1) {
    v0 = (v0 + ((((v1 << 4) ^ (v1 >>> 5)) + v1) ^ (sum + key[sum & 3]))) | 0;
    sum = (sum + delta) | 0;
    v1 = (v1 + ((((v0 << 4) ^ (v0 >>> 5)) + v0) ^ (sum + key[(sum >>> 11) & 3]))) | 0;
  }

  return [v0, v1];
}

export function encryptXteaCtr(input, keyBuffer = DEFAULT_DEFOLD_KEY) {
  const result = Buffer.alloc(input.length);
  const counter = [0, 0];
  let encryptedCounter = Buffer.alloc(8);
  const key = toIntArray(keyBuffer, 16);

  for (let index = 0; index < input.length; index += 1) {
    if (index % 8 === 0) {
      encryptedCounter = toByteArray(encryptBlock(counter, key));
      counter[1] = (counter[1] + 1) | 0;
    }
    result[index] = (input[index] ^ encryptedCounter[index % 8]) & 0xff;
  }

  return result;
}

export const decryptXteaCtr = encryptXteaCtr;
