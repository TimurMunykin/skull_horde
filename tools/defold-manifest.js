import path from 'node:path';

import protobuf from 'protobufjs';

export async function loadDefoldProto(protoPath) {
  const root = new protobuf.Root();
  const protoRoot = path.dirname(path.dirname(protoPath));
  root.resolvePath = (origin, target) => (path.isAbsolute(target) ? target : path.join(protoRoot, target));
  return root.load(protoPath);
}

export async function decodeManifestFile(manifestFileBuffer, protoPath) {
  const root = await loadDefoldProto(protoPath);
  const ManifestFile = root.lookupType('dmLiveUpdateDDF.ManifestFile');
  const ManifestData = root.lookupType('dmLiveUpdateDDF.ManifestData');
  const manifestFile = ManifestFile.decode(manifestFileBuffer);
  const manifestData = ManifestData.decode(manifestFile.data);

  return {
    root,
    ManifestFile,
    ManifestData,
    manifestFile,
    manifestData,
  };
}

export async function parseManifestResources(manifestFileBuffer, protoPath) {
  const { manifestData } = await decodeManifestFile(manifestFileBuffer, protoPath);

  return manifestData.resources.map((resource) => ({
    url: resource.url,
    hashHex: Buffer.from(resource.hash.data).toString('hex'),
    urlHash: resource.urlHash.toString(),
    size: resource.size,
    compressedSize: resource.compressedSize,
    flags: resource.flags,
  }));
}
