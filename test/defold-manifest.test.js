import test from 'node:test';
import assert from 'node:assert/strict';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import protobuf from 'protobufjs';

import { parseManifestResources } from '../tools/defold-manifest.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const protoPath = path.join(__dirname, '..', 'proto', 'resource', 'liveupdate_ddf.proto');

test('parseManifestResources returns urls and content hashes', async () => {
  const root = new protobuf.Root();
  root.resolvePath = (origin, target) => (path.isAbsolute(target) ? target : path.join(__dirname, '..', 'proto', target));
  await root.load(protoPath);
  const ManifestFile = root.lookupType('dmLiveUpdateDDF.ManifestFile');
  const ManifestData = root.lookupType('dmLiveUpdateDDF.ManifestData');

  const manifestData = ManifestData.encode(ManifestData.create({
    header: {
      resourceHashAlgorithm: 'HASH_SHA1',
      signatureHashAlgorithm: 'HASH_SHA256',
      signatureSignAlgorithm: 'SIGN_RSA',
      projectIdentifier: { data: Buffer.from('01', 'hex') },
    },
    resources: [
      {
        hash: { data: Buffer.from('00112233445566778899aabbccddeeff00112233', 'hex') },
        url: '/main_menu/reset_save/reset_save.goc',
        urlHash: '123',
        size: 100,
        compressedSize: 90,
        flags: 1,
      },
    ],
  })).finish();

  const manifestFile = ManifestFile.encode(ManifestFile.create({
    data: manifestData,
    signature: Buffer.from('abcd', 'hex'),
    version: 5,
  })).finish();

  const resources = await parseManifestResources(manifestFile, protoPath);

  assert.deepEqual(resources, [
    {
      url: '/main_menu/reset_save/reset_save.goc',
      hashHex: '00112233445566778899aabbccddeeff00112233',
      urlHash: '123',
      size: 100,
      compressedSize: 90,
      flags: 1,
    },
  ]);
});
