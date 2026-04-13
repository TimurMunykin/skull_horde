import fs from 'node:fs';

import protobuf from 'protobufjs';

const proto = `syntax = "proto2";
package dmRenderDDF;

enum FontTextureFormat {
  TYPE_BITMAP = 0;
  TYPE_DISTANCE_FIELD = 1;
}

enum FontRenderMode {
  MODE_SINGLE_LAYER = 0;
  MODE_MULTI_LAYER = 1;
}

message FontMap {
  optional string material = 1 [default = ""];
  optional string glyph_bank = 2 [default = ""];
  optional string font = 3 [default = ""];
  optional uint32 size = 4 [default = 0];
  optional uint32 antialias = 5 [default = 1];
  optional float shadow_x = 6 [default = 0.0];
  optional float shadow_y = 7 [default = 0.0];
  optional uint32 shadow_blur = 8 [default = 0];
  optional float shadow_alpha = 9 [default = 1.0];
  optional float alpha = 10 [default = 1.0];
  optional float outline_alpha = 11 [default = 1.0];
  optional float outline_width = 12 [default = 0.0];
  optional uint32 layer_mask = 13 [default = 1];
  optional FontTextureFormat output_format = 14 [default = TYPE_BITMAP];
  optional FontRenderMode render_mode = 15 [default = MODE_SINGLE_LAYER];
  optional bool all_chars = 16 [default = false];
  optional string characters = 17 [default = ""];
  optional uint32 cache_width = 18 [default = 0];
  optional uint32 cache_height = 19 [default = 0];
  optional float sdf_spread = 20 [default = 1.0];
  optional float sdf_outline = 21 [default = 0.0];
  optional float sdf_shadow = 22 [default = 0.0];
  optional uint32 padding = 23 [default = 0];
}`;

const [inputPath, outputPath, glyphBankPath] = process.argv.slice(2);

if (!inputPath || !outputPath || !glyphBankPath) {
  console.error('Usage: node tools/patch-font-map.js <input.fontc> <output.fontc> <glyph-bank-path>');
  process.exit(1);
}

const root = protobuf.parse(proto).root;
const FontMap = root.lookupType('dmRenderDDF.FontMap');
const fontMap = FontMap.decode(fs.readFileSync(inputPath));
fontMap.glyphBank = glyphBankPath;
fs.writeFileSync(outputPath, FontMap.encode(fontMap).finish());
console.log(outputPath);
