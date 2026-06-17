# Maximus Godot Port

This folder is the Godot 4.x migration target for the browser game.

Open `godot/` in Godot and run `scenes/Main.tscn`.

Current first-pass port:

- main menu modes: story foundation and sprint run
- full 16-stage sprint route: expanded tower levels plus boss arenas
- biome-aware procedural side-view tower levels
- CharacterBody2D player controller
- restored higher jump, dash, double jump, and wall-claw progression pickups
- sprite-sheet based Maximus rendering
- skeleton / imp / cultist enemies plus archer, bomber, shield legionary, harpy, wraith, lamia, and sentinel
- sword slash VFX from the generated effects atlas
- collectible gold / flask / ammo pickups
- animated exit portal
- Godot boss encounters for Gargoyle, Chaos Reaper, Mantis, Soul, and Hex, with Reaper/Hex special ground hazards
- camera follow
- HUD with generated Roman dark fantasy icons
- catacombs music
- spell casting: «Молния Минервы» on L/V — mana-based projectile (replaced pilum throw), mana bar in HUD, mana crystals from pickups
- dash i-frames restored (roll grants invulnerability like the web version)
- BFS reachability validation in LevelGenerator — levels regenerate until exit and ability scrolls are reachable
- music loads via ResourceLoader (export-safe)
- Russian boss names on the HUD boss bar
- generated Roman-gothic tile and enemy graphics wired through SpriteDB/LevelView

Local Godot runtime for this workspace:

- `../tools/Godot.app` is Godot 4.6.3 stable for macOS Universal, downloaded from the official Godot site.
- In this sandbox, run CLI checks with `HOME="$PWD/../.godot-home" ../tools/Godot.app/Contents/MacOS/Godot --headless --path . --quit` from inside `godot/`.
- Stage generation smoke test: `HOME="$PWD/../.godot-home" ../tools/Godot.app/Contents/MacOS/Godot --headless --path . --script res://scripts/StageSmokeTest.gd`.
- Gameplay smoke test (boot + spell cast + hit): `HOME="$PWD/../.godot-home" ../tools/Godot.app/Contents/MacOS/Godot --headless --path . --script res://scripts/GameSmokeTest.gd`.

The previous HTML/Electron game now lives in `../web-legacy/` (including built installers in `web-legacy/dist/`). Art-pack sources are in `../web-legacy/assets/generated/dark-roman-pack/`.

## Graphics pipeline (2026-06-11)

- `scripts/SheetAnim.gd` — единый аниматор спрайтшитов: именованные анимации,
  перезапуск при смене состояния, постоянная мировая высота, якорь по ногам,
  настраиваемый inset от краёв ячеек.
- Правильные сетки листов: герой 8×8, враги 6×10, **боссы 4×5** (раньше код резал 5×4 —
  главный источник артефактов), vfx 6×5, иконки HUD 5×4.
- Спрайтшиты очищены от «протечек» арта через границы ячеек (одноразовая обработка
  связных компонент; исходники без очистки — в `../web-legacy/assets/generated/`).
- У врагов задействованы кадры атаки и трупов (затухание вместо мгновенного исчезновения).
- `scripts/ImpactVfx.gd` — одноразовые вспышки (попадание молнии, пыль при смерти врага).
- Скриншот-проверка: `SHOT_STAGE=N [SHOT_CAST=1] Godot --path . --script res://scripts/ScreenshotTest.gd`
  (без --headless) — сохраняет кадр стадии N в корень репозитория.

## Backlog-правки (2026-06-14)

- **Анимации без «ног наверху»:** `tools/clean_sheets.py` переписан — удаляет
  связные компоненты, прижатые к ВЕРХ/НИЗ границы ячейки (ступни соседнего
  ряда), сохраняя оружие/плащ. Прогнан по всем листам героя/оружия/врагов;
  `tools/gen_weapon_animation_sheets.py` теперь чистит листы автоматически.
- **Платформы по силам героя:** достижимость в `LevelGenerator` считается от
  РЕАЛЬНЫХ способностей игрока (`generate(..., can_double, can_dash)`), а не от
  индекса биома. Чинит «слишком высокий двор» в истории (biome 12 без двойного
  прыжка). `StageSmokeTest.gd` проверяет оба маршрута и явно — двор.
- **Различия оружия:** парные кинжалы быстрее (`dur` 0.17→0.12), копьё
  дальнобойнее (`reach` 116→150) — см. `WeaponDB.gd`.
- **Усиления оружия в конце уровня:** «заточка / лёгкая хватка / длинный хват»
  усиливают ОРУЖИЕ В РУКАХ и привязаны к нему (`Player.weapon_mods`,
  `Player.upgrade_weapon`, `Main._weapon_upgrade_option`).
- **TileDB — основа графики тайлов:** вся графика окружения (земля, факелы,
  платформы, шипы, декор) описана в `scripts/TileDB.gd` (аналог SpriteDB).
  Темы + тинт держат локации в одном стиле. Спека — `godot/TILES.md`.
