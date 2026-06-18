import path from 'node:path';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';

import protobuf from 'protobufjs';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const protoPath = path.join(scriptDir, '..', 'proto', 'gameobject', 'lua_ddf.proto');
const [filePath] = process.argv.slice(2);

if (!filePath) {
  console.error('Usage: node tools/inspect-lua-module.js <luac-or-scriptc-file>');
  process.exit(1);
}

const root = new protobuf.Root();
const protoRoot = path.dirname(path.dirname(protoPath));
root.resolvePath = (origin, target) => (path.isAbsolute(target) ? target : path.join(protoRoot, target));
await root.load(protoPath);

const LuaModule = root.lookupType('dmLuaDDF.LuaModule');
const module = LuaModule.decode(fs.readFileSync(filePath));

const output = {
  filename: module.source?.filename,
  scriptLength: module.source?.script?.length ?? 0,
  bytecodeLength: module.source?.bytecode?.length ?? 0,
  bytecode32Length: module.source?.bytecode32?.length ?? 0,
  bytecode64Length: module.source?.bytecode64?.length ?? 0,
  deltaLength: module.source?.delta?.length ?? 0,
  modules: module.modules,
  resources: module.resources,
  propertyResources: module.propertyResources,
};

console.log(JSON.stringify(output, null, 2));

if (module.source?.script?.length) {
  fs.writeFileSync(`${filePath}.script.lua`, module.source.script);
}
if (module.source?.bytecode?.length) {
  fs.writeFileSync(`${filePath}.bytecode.bin`, module.source.bytecode);
}
if (module.source?.bytecode32?.length) {
  fs.writeFileSync(`${filePath}.bytecode32.bin`, module.source.bytecode32);
}
if (module.source?.bytecode64?.length) {
  fs.writeFileSync(`${filePath}.bytecode64.bin`, module.source.bytecode64);
}
