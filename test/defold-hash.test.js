import test from 'node:test';
import assert from 'node:assert/strict';

import { dmHashString64 } from '../tools/defold-hash.js';

test('dmHashString64 matches known Defold hash values', () => {
  assert.equal(dmHashString64(''), '0000000000000000');
  assert.equal(dmHashString64('/main_menu/main_menu/main_menu.goc'), '9a733276cb7da753');
  assert.equal(dmHashString64('/main_menu/reset_save/reset_save.goc'), 'f5a0a10d07c322ee');
});
