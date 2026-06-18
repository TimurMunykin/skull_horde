# Contributing

Спасибо за помощь с русским переводом Skull Horde.

## Что можно присылать

- Исправления русского текста в `work/utilities.lang.lang.decompiled.lua`
- Улучшения инструментов в `tools/`
- Тесты для инструментов в `test/`
- Документацию по процессу сборки
- Проверенные обновления карт замен

## Что нельзя добавлять в коммит

- `game.arci`
- `game.arcd`
- `game.dmanifest`
- `game.projectc`
- `backups/`
- `work/patched-archive-*`
- `font_build/build-*`
- `tools/*.jar`
- `tools/jdk-*`
- релизные `.zip`-архивы
- скриншоты, если они явно не нужны для документации

Эти файлы либо принадлежат игре, либо являются локальными сгенерированными артефактами.

## Как править перевод

Правьте только основной файл:

```text
work/utilities.lang.lang.decompiled.lua
```

Сейчас русский текст кладется в английский слот `en`. Это осознанный компромисс: такой путь уже проверен и меньше ломает скрипты интерфейса.

Сохраняйте игровые форматирующие теги и подстановки:

- `<color=...>`
- `<img=...>`
- `<shakeletters>`
- `%s`, `%d` и другие подстановки
- `\n`

Не меняйте ключи строк без причины.

## Как проверять

Перед отправкой pull request:

```bash
npm test
```

Если вы меняли процесс сборки или карты замен, нужно собрать архивы и проверить запуск игры через Steam. В pull request укажите:

- сборка игры в Steam
- операционная система
- какие экраны проверены
- менялся ли `work/replacements/archive-replacements.json`

## Правило для карт замен

Безопасная карта замен по умолчанию:

- `/utilities/lang/lang.luac`
- `/utilities/fonts/body.fontc`
- `/_generated_Stoke-Regular_48719c63ab6e0cd1.glyph_bankc`

Не добавляйте `settings.luac`, `.guic`, `.gui_scriptc` и другие runtime-ресурсы без отдельной причины и ручной проверки запуска.

## For English-Speaking Contributors

The repository is primarily for a Russian translation, so the main documentation is in Russian. English setup notes are available in [docs/README.en.md](docs/README.en.md).
