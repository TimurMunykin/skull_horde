import test from 'node:test';
import assert from 'node:assert/strict';

import { encryptXteaCtr, DEFAULT_DEFOLD_KEY } from '../tools/defold-crypto.js';

test('encryptXteaCtr decrypts Defold resource data symmetrically', () => {
  const source = Buffer.from('main menu gui script');
  const encrypted = encryptXteaCtr(source, DEFAULT_DEFOLD_KEY);
  const decrypted = encryptXteaCtr(encrypted, DEFAULT_DEFOLD_KEY);

  assert.notDeepEqual(encrypted, source);
  assert.deepEqual(decrypted, source);
});
