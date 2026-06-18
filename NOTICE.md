# Notices

This repository is an unofficial community workspace. Skull Horde and its
original game assets/text belong to their respective rights holders. Do not
distribute Steam game archives through this repository.

## Fonts

The repository includes fonts used to build Cyrillic-capable Defold font
resources:

- `font_build/fonts/NotoSans-Regular.ttf`
- `font_build/fonts/DejaVuSerif.ttf`

`NotoSans-Regular.ttf` is from Google's Noto font family and is licensed under
the SIL Open Font License, Version 1.1.

`DejaVuSerif.ttf` is from the DejaVu fonts project. DejaVu changes are public
domain; the base Bitstream Vera font is covered by the Bitstream Vera license.

On Debian/Ubuntu systems these files correspond to:

- `/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf`
- `/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf`

## Third-Party Tools

Some third-party tools may exist in a maintainer's local checkout but are
ignored by git and should not be committed:

- Defold `bob.jar`
- local JDK/JRE folders
- Java decompiler jars
- release archives

The LuaJIT decompiler source under `tools/luajit-decompiler-src/` keeps its
own upstream license files.
