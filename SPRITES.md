# Спека графики — для художника/разработчика (codex)

Вся игровая графика подключается через **один файл-манифест**:
[`scripts/SpriteDB.gd`](scripts/SpriteDB.gd). Игровой код спрайты не настраивает —
он просто вызывает `SpriteDB.make("имя_актёра")`.

## Как добавить/заменить спрайты — 3 шага

1. Нарисуй спрайтшит PNG (RGBA, прозрачный фон) и положи в `assets/sprites/`.
2. Прогони нормализацию и генерацию метаданных:
   `python3 tools/sprite_pipeline_assets.py`. Рядом с каждым PNG появится JSON с
   размером клетки, сеткой и точкой регистрации.
3. Проверь листы валидатором:
   `python3 tools/validate_sheet.py assets/sprites/<лист>.json`.
4. Опиши лист в `SpriteDB.SHEETS` и анимации в `SpriteDB.ACTORS`. Готово.

Если PNG ещё не нарисован — игра НЕ ломается: SpriteDB подставит
`fallback_actor` (другой актёр с перекраской `fallback_tint`) или плейсхолдер-шахматку.

## Правила листов

- Сетка строго равномерная: кадр = `cell_w × cell_h`, размеры PNG кратны сетке.
- Рядом с каждым PNG хранится одноимённый JSON. `SpriteDB` читает из него сетку
  и якорь, а `tools/SpriteFramesImporter.gd` может пересобрать `SpriteFrames`.
- Общая палитра зафиксирована в
  `assets/sprites/palettes/maximus_dark_roman_v1.json`; новые листы должны
  указывать её в `palette_id`.
- **Арт не должен пересекать границы ячеек.** Поля ~12px у краёв каждой ячейки.
- Один ряд = одна анимация (или связка), кадры слева направо.
- Все кадры персонажа смотрят ВПРАВО (отражение делает движок).
- Ноги на одной высоте во всех кадрах — спрайт якорится по низу.
- **Не оставляй пустых/полупрозрачных кадров внутри играемого диапазона** — иначе
  анимация мигнёт «в пустоту». Боевые ряды героя (cast/roll/double_jump/air_dash)
  движок проигрывает по 7 кадров (0-6); 8-й кадр ряда не используется, его можно
  оставлять пустым или дорисовать (тогда расширь `frames` в SpriteDB).

## Текущие листы

| Лист | Файл | Сетка | Ряды |
|---|---|---|---|
| Герой | `hero-spritesheet.png` | 8×8 | 0 idle, 1 бег, 2 прыжок, 3 атака, 4 выстрел магией, 5 перекат, 6 двойной прыжок, 7 рывок в воздухе |
| Герой с оружием | `hero-gladius/spear/greatsword/daggers-spritesheet.png` | 8×8 | те же ряды, полностью перерисованный герой под каждый тип оружия |
| Враги | `enemies-spritesheet.png` | 6×10 | 0 скелет, 1 бес, 2 культист, 3 скелет-лучник, 4 чёрт-бомбер, 5 легионер-щитник, 6 гарпия, 7 призрак, 8 ламия, 9 часовой-автоматон; кадры: 0-2 ходьба/движение, 3-4 атака, 5 труп |
| Боссы | `bosses-spritesheet.png` | **4×5** | 0 Гаргулья, 1 Жнец, 2 Богомол, 3 Магистр Душ, 4 Гекс; кадры: 0-1 покой, 2-3 атака |
| VFX | `vfx-atlas.png` | 6×5 | 0 слэши меча; (2,4) пыль, (3,3) вспышка, (4,4) портал |
| Магия | `spell-bolt-spritesheet.png` | 6×1 | 0-5 рисованный болт «Молнии Минервы» |
| Иконки | `../ui/hud-icons.png` | 5×4 | (0,0) сердце, (1,0)/(2,0) фляги, (4,0) монета, (0,1) мана, (1,1)-(3,1) свитки, (4,3) щит |
| Оружие | `../ui/weapon-icons.png` | 4×1 | 0 гладиус, 1 пилум-копьё, 2 спата-двуручник, 3 парные кинжалы |
| Инструкторы | `legion-instructors-spritesheet.png` | 4×1 | союзные легионеры-наставники, 4 idle-позы |
| Хронос | `chronos-spritesheet.png` | 4×1 | Хронос в белом церемониальном доспехе, 4 idle/gesture-позы |
| NPC двора | `story-npcs-spritesheet.png` | 4×2 | 0 торговец Маркус, 1 Старый Эльф-Узник; 4 idle/talk-позы |
| Босс-легионер | `tentacle-legionary-spritesheet.png` | 4×2 | 0 покой, 1 выброс щупалец |
| Орк-самурай | `orc-samurai-spritesheet.png` | 4×2 | 0 покой, 1 атака катаной |
| Орк-ронин | `hero-orc-ronin-spritesheet.png` | 8×8 | орочий облик игрока: те же ряды, что у героя |

## Портреты и фоны истории

- Фон обучения: `assets/backgrounds/tutorial-roman-camp.png`.
- Портрет Хроноса для диалогов: `assets/portraits/chronos-portrait.png`.

## Лист Горгоны

Файл: `assets/sprites/gorgon-spritesheet.png`.

Требования:
- Сетка **4×2**, ячейка ~280×280 (итого 1120×560) или крупнее с той же пропорцией.
- Ряд 0 — покой: женщина-змея со змеями-волосами, греко-римский стиль, 4 кадра лёгкого покачивания.
- Ряд 1 — атака: глаза светятся ядовито-зелёным, змеи вздыблены, 4 кадра.
- Палитра: ядовитая зелень + бронза, под биом «Лес Горгоны» (`#2c4a26`/`#4c7a38`).
- Смотрит вправо, прозрачный фон, арт не пересекает границы ячеек.

Лист уже подключён в `SpriteDB.gd`; fallback остаётся только как страховка, если файл
будет удалён.

## Генерация добавленных листов

Новые строки героя/врагов и лист Горгоны пересобираются командой:

```bash
python3 tools/gen_new_animation_sheets.py
```

Источник для детализированных кадров героя, Горгоны, лучника и бомбера лежит в
`assets/source/generated-sprite-reference.png`, очищенная alpha-версия — в
`assets/source/generated-sprite-reference-alpha.png`.

Источник для врагов из беклога и визуальных образцов новых биомов лежит в
`assets/source/backlog-enemies-levels-reference.png`, очищенная alpha-версия — в
`assets/source/backlog-enemies-levels-reference-alpha.png`.

Превью новых анимаций героя с оружием лежат в `assets/source/previews/`:
`hero-gladius-animation-preview.gif`, `hero-spear-animation-preview.gif`,
`hero-greatsword-animation-preview.gif`, `hero-daggers-animation-preview.gif`.

Превью сюжетных ассетов лежат там же:
`orc-samurai-animation-preview.gif`, `hero-orc-ronin-animation-preview.gif`,
`tentacle-legionary-animation-preview.gif`, `story-npcs-animation-preview.gif`.

## GPT art pass для оружия

Одобренные high-resolution master strips лежат в
`assets/source/gpt-art-pass/`. Команда

```bash
python3 tools/apply_gpt_art_pass.py
```

нормализует их в фиксированные игровые ячейки: один масштаб на весь мувсет,
нижний центральный якорь, защитная рамка и очистка фрагментов соседнего кадра.
`gen_weapon_animation_sheets.py` автоматически применяет этот pass последним,
поэтому повторная процедурная сборка не затирает финальный attack-art.

## Проверка результата

```bash
# скриншот стадии (без --headless): 6 — Лес, 7 — Логово Горгоны, -1 — главное меню
cd godot
HOME="$PWD/../.godot-home" SHOT_STAGE=7 ../tools/Godot.app/Contents/MacOS/Godot \
  --path . --script res://scripts/ScreenshotTest.gd
```
