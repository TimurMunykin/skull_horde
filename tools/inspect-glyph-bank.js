import fs from 'node:fs';

import protobuf from 'protobufjs';

import { parseArchiveIndex, readArchiveEntry } from './defold-archive.js';

const proto = `syntax = "proto2";
package dmRenderDDF;

enum FontTextureFormat {
  TYPE_BITMAP = 0;
  TYPE_DISTANCE_FIELD = 1;
}

message GlyphBank {
  message Glyph {
    required uint32 character = 1;
    optional float width = 2 [default = 0];
    optional float advance = 3 [default = 0];
    optional float left_bearing = 4 [default = 0];
    optional int32 ascent = 5 [default = 0];
    optional int32 descent = 6 [default = 0];
    optional int32 x = 7 [default = 0];
    optional int32 y = 8 [default = 0];
    optional uint64 glyph_data_offset = 9;
    optional uint64 glyph_data_size = 10;
  }

  repeated Glyph glyphs = 1;
  optional uint64 glyph_padding = 2 [default = 0];
  optional uint32 glyph_channels = 3 [default = 0];
  optional bytes glyph_data = 4;
  optional float max_ascent = 5 [default = 0];
  optional float max_descent = 6 [default = 0];
  optional float max_advance = 7 [default = 0];
  optional float max_width = 8 [default = 0];
  optional float max_height = 9 [default = 0];
  optional FontTextureFormat image_format = 10 [default = TYPE_BITMAP];
  optional float sdf_spread = 11 [default = 1];
  optional float sdf_outline = 12 [default = 0];
  optional float sdf_shadow = 13 [default = 0];
  optional uint32 cache_width = 14 [default = 0];
  optional uint32 cache_height = 15 [default = 0];
  optional uint32 cache_cell_width = 16 [default = 0];
  optional uint32 cache_cell_height = 17 [default = 0];
  optional uint32 cache_cell_max_ascent = 18 [default = 0];
  optional uint32 padding = 19 [default = 0];
  optional bool is_monospaced = 20 [default = false];
}`;

const [indexPath, dataPath, ...entryArgs] = process.argv.slice(2);

if (!indexPath || !dataPath || entryArgs.length === 0) {
  console.error('Usage: node tools/inspect-glyph-bank.js <game.arci> <game.arcd> <entry> [entry...]');
  process.exit(1);
}

const root = protobuf.parse(proto).root;
const GlyphBank = root.lookupType('dmRenderDDF.GlyphBank');
const index = parseArchiveIndex(fs.readFileSync(indexPath));
const data = fs.readFileSync(dataPath);

for (const entryArg of entryArgs) {
  const entryIndex = Number.parseInt(entryArg, 10);
  const glyphBank = GlyphBank.decode(readArchiveEntry(data, index.entries[entryIndex]));
  const codepoints = glyphBank.glyphs.map((glyph) => glyph.character);
  const cyrillic = codepoints.filter((code) => code >= 0x0400 && code <= 0x04ff);
  console.log(JSON.stringify({
    entryIndex,
    glyphCount: codepoints.length,
    hasCyrillic: cyrillic.length > 0,
    sampleCyrillic: cyrillic.slice(0, 20),
  }, null, 2));
}
