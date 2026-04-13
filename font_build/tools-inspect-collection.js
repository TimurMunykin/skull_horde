import fs from 'node:fs';

import protobuf from 'protobufjs';

const proto = `syntax = "proto2";
package dmGameObjectDDF;

message InstanceDesc {
  required string id = 1;
  required string prototype = 2;
  repeated string children = 3;
}

message CollectionDesc {
  required string name = 1;
  repeated InstanceDesc instances = 2;
}`;

const [filePath] = process.argv.slice(2);
const root = protobuf.parse(proto).root;
const CollectionDesc = root.lookupType('dmGameObjectDDF.CollectionDesc');
const decoded = CollectionDesc.decode(fs.readFileSync(filePath));
console.log(JSON.stringify(CollectionDesc.toObject(decoded, { defaults: true }), null, 2));
