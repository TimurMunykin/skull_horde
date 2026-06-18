# Skull Horde: неофициальный русский перевод

Это рабочий репозиторий для поддержки неофициального русского перевода Skull Horde. Репозиторий хранит исходники перевода, инструменты Defold и инструкции, но не хранит игровые архивы из Steam.

Документация на английском: [docs/README.en.md](docs/README.en.md)

## Что здесь есть

- `work/utilities.lang.lang.decompiled.lua` - главный исходник русского текста.
- `font_build/` - минимальный Defold-проект для пересборки `lang.luac`, шрифтов и банка глифов.
- `work/replacements/archive-replacements.json` - проверенный минимальный набор замен для патча.
- `tools/rebuild-defold-archive.js` - сборщик новых `game.arci`, `game.arcd`, `game.dmanifest`.
- `tools/inspect-*.js`, `tools/dump-entry.js`, `tools/search-archive.js` - утилиты для анализа Defold-ресурсов.
- `docs/WORKFLOW.md` - подробный текущий процесс сборки.

## Чего здесь нет

В репозиторий нельзя добавлять файлы игры и тяжелые сгенерированные артефакты:

- `game.arci`
- `game.arcd`
- `game.dmanifest`
- `game.projectc`
- `backups/`
- `work/patched-archive-*`
- `font_build/build-*`
- `tools/*.jar`, `tools/jdk-*`

Эти файлы игнорируются намеренно. Каждый участник собирает патч из своей легальной Steam-установки Skull Horde.

## Текущий проверенный статус

Проверенная сборка Steam:

- сборка Skull Horde в Steam: `23607100`
- путь установки Linux, который использовался для проверки: `$HOME/.steam/debian-installation/steamapps/common/Skull Horde`

Проверенный минимальный набор замен:

- `/utilities/lang/lang.luac`
- `/utilities/fonts/body.fontc`
- `/_generated_Stoke-Regular_48719c63ab6e0cd1.glyph_bankc`

Не добавляйте в основной набор замен `settings.luac`, `.guic` или `.gui_scriptc` без отдельной проверки запуска. Эти ресурсы уже ломали старт игры при смешивании версий.

## Если вышла новая версия игры

При обновлении Skull Horde в Steam не применяйте старые собранные архивы поверх новой версии. Сначала сохраните чистые файлы новой сборки:

```bash
export GAME="$HOME/.steam/debian-installation/steamapps/common/Skull Horde"
mkdir -p "backups/steam-build-НОМЕР_СБОРКИ"
cp "$GAME/game.arci" "$GAME/game.arcd" "$GAME/game.dmanifest" "$GAME/game.projectc" "backups/steam-build-НОМЕР_СБОРКИ/"
sha1sum "backups/steam-build-НОМЕР_СБОРКИ/"game.* > "backups/steam-build-НОМЕР_СБОРКИ/SHA1SUMS"
```

После этого обновите документацию:

- номер проверенной сборки Steam в `README.md` и `docs/WORKFLOW.md`;
- путь к backup-папке в примерах;
- список ресурсов в безопасном наборе замен, если он изменился;
- отдельные заметки по Windows, если проверка выполнялась на Windows.

Новая версия игры может крашиться со старым набором замен. Если игра не запускается, восстановите чистые `game.arci`, `game.arcd`, `game.dmanifest` из backup-папки или через Steam “Проверить целостность файлов”, а затем заново подбирайте минимальный набор замен от чистой базы.

## Быстрый старт для людей

Установите зависимости Node:

```bash
npm install
npm test
```

Укажите путь к игре:

```bash
export GAME="$HOME/.steam/debian-installation/steamapps/common/Skull Horde"
```

Сохраните чистые игровые архивы локально, чтобы не скачивать их заново через Steam:

```bash
mkdir -p "backups/steam-build-23607100"
cp "$GAME/game.arci" "$GAME/game.arcd" "$GAME/game.dmanifest" "$GAME/game.projectc" "backups/steam-build-23607100/"
sha1sum "backups/steam-build-23607100/"game.* > "backups/steam-build-23607100/SHA1SUMS"
```

Скачайте нужные Defold `bob.jar` локально. Эти JAR-файлы не добавляются в коммит:

```bash
mkdir -p tools
curl -L -o tools/bob-c648578.jar "https://d.defold.com/archive/beta/c648578eec5200898ae81cf17ef6430e1af1a37f/bob/bob.jar"
curl -L -o tools/bob-96510847.jar "https://d.defold.com/archive/beta/96510847a863f52a7f75084e0ea7a934ca60899a/bob/bob.jar"
```

Соберите выходные файлы Defold:

```bash
cp work/utilities.lang.lang.decompiled.lua font_build/utilities/lang/lang.lua

cd font_build
java -jar ../tools/bob-c648578.jar --root . --output build-c648 build
java -jar ../tools/bob-96510847.jar --root . --output build-96510847-refresh build
cd ..
```

Соберите архивы патча из чистой базы:

```bash
node tools/rebuild-defold-archive.js \
  "backups/steam-build-23607100/game.arci" \
  "backups/steam-build-23607100/game.arcd" \
  "backups/steam-build-23607100/game.dmanifest" \
  work/replacements/archive-replacements.json \
  work/patched-archive-local
```

Поставьте патч:

```bash
cp work/patched-archive-local/game.arci \
   work/patched-archive-local/game.arcd \
   work/patched-archive-local/game.dmanifest \
   "$GAME/"
```

После этого запустите игру через Steam и проверьте меню, настройки, вступление и несколько описаний предметов/юнитов.

## Windows

Для Windows есть отдельные заметки: [docs/WINDOWS_AGENT_HANDOFF.md](docs/WINDOWS_AGENT_HANDOFF.md).

Текущий статус: есть подтвержденный Windows-проход для версии игры `1.006` / Defold `1.12.4` с SHA `96510847a863f52a7f75084e0ea7a934ca60899a`. Он описан в [docs/WINDOWS_AGENT_HANDOFF.md](docs/WINDOWS_AGENT_HANDOFF.md) и использует полный набор замен языка и шрифтов.

Для последней проверенной Linux-сборки Steam `23607100` отдельная Windows-проверка в этой сессии не выполнялась. Если целевая Windows-установка отличается от уже проверенной версии, пересоберите патч на Windows и проверьте запуск игры перед публикацией.

Если кто-то из сообщества сделает Windows-проход для новой сборки с ИИ-агентом или вручную, будет полезно прислать pull request с обновленным `docs/WINDOWS_AGENT_HANDOFF.md`, картами замен и точными шагами проверки.

Коротко:

- сначала найдите реальную папку установки Skull Horde в Steam;
- обязательно сохраните чистые `game.arci`, `game.arcd`, `game.dmanifest`, `game.projectc`;
- пересобирайте `lang.luac` и архивы на Windows, если готовится публичный Windows-релиз;
- Linux-сборка удобна для разработки, но Windows-релиз нужно проверять запуском игры на Windows;
- не расширяйте набор замен без ручной проверки запуска.

## Как править перевод

Основной файл:

```text
work/utilities.lang.lang.decompiled.lua
```

Текущий подход заменяет английский слот `en` русским текстом. Это не полноценное добавление языка в меню игры, а минимально стабильный способ подменить строки без риска ломать скрипты интерфейса.

После правок:

```bash
cp work/utilities.lang.lang.decompiled.lua font_build/utilities/lang/lang.lua
cd font_build
java -jar ../tools/bob-96510847.jar --root . --output build-96510847-refresh build
cd ..
```

Дальше пересоберите архивы командой из быстрого старта.

## Инструкция для ИИ-агента

Если вы запустили Codex/Claude/другого агента внутри этого репозитория, дайте ему этот контекст:

```text
Это репозиторий неофициального русского перевода Skull Horde.

Главный исходник перевода:
work/utilities.lang.lang.decompiled.lua

Проверенная сборка Steam:
23607100

Игра находится в Steam-установке пользователя. Не добавляй игровые архивы в коммит:
game.arci, game.arcd, game.dmanifest, game.projectc.

Сгенерированные артефакты тоже не добавляй в коммит:
backups/, work/patched-archive-*/, font_build/build-*/, tools/*.jar, tools/jdk-*.

Безопасный набор замен сейчас:
/utilities/lang/lang.luac
/utilities/fonts/body.fontc
/_generated_Stoke-Regular_48719c63ab6e0cd1.glyph_bankc

Не добавляй settings.luac, .guic или .gui_scriptc в основной набор замен без отдельной ручной проверки запуска через Steam.

После каждого изменения сборки:
1. собрать архивы в новую папку work/patched-archive-*
2. скопировать game.arci/game.arcd/game.dmanifest в Steam-установку
3. попросить пользователя запустить игру через Steam
4. если это новая сборка игры, обновить README.md и docs/WORKFLOW.md
5. делать коммит только после подтверждения пользователя
```

## Юридическое

Это неофициальный проект сообщества и рабочее пространство для перевода. Skull Horde и все оригинальные игровые материалы/тексты принадлежат их правообладателям. Репозиторий не должен распространять игровые архивы Steam.

Код и документация репозитория лицензируются по MIT, где применимо. Сторонние шрифты и вложенные сторонние инструменты имеют свои лицензии; см. [NOTICE.md](NOTICE.md).
