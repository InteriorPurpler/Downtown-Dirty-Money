# Downtown: Dirty Money — Godot 4 (серия 3.x)

Порт браузерной игры (`index.html`, v0.3.0-test) на **Godot 4.7.2**: та же игра один в один —
город, трафик, полиция, банды, оружие и магазин, сюжет из 6 миссий, подработки, день/ночь и погода,
синтезированный звук, сохранения в 3 слота, пауза и меню. Версия — **3.0.0-test**.

| Меню | Город | Ночь и ливень |
|---|---|---|
| ![](../docs/screenshots/godot/menu.png) | ![](../docs/screenshots/godot/city.png) | ![](../docs/screenshots/godot/night_rain.png) |
| **Погоня** | **Оружейная** | **Сохранения** |
| ![](../docs/screenshots/godot/driving.png) | ![](../docs/screenshots/godot/shop.png) | ![](../docs/screenshots/godot/saves.png) |

## Сборка EXE

Каждый пуш в `godot/` запускает GitHub Actions (`.github/workflows/godot-export.yml`):
импорт проекта → проверка скриптов → автотест всего сценария → экспорт **Windows `.exe`** и Linux.
Готовые файлы — во вкладке **Actions → последний запуск → Artifacts** (`DowntownDirtyMoney-windows`).
Скрипты в EXE хранятся в скомпилированном (бинарные токены) виде, проект упакован внутрь файла.

Локально: открыть папку `godot/` в **Godot 4.3 или новее** (проверяется в CI на 4.3, 4.4.1, 4.5.1, 4.6.3 и 4.7.2) → *Project → Export → Windows Desktop*.

### Производительность
- Отрисовка пакетами: все заливки и линии слоя уходят одной командой — ~200 draw calls за кадр вместо ~25 000.
- Кэш градиентов и звуков — по «форме»: прозрачность/громкость/панорама не пересоздают текстуры и звуки;
  новые звуки синтезируются в фоновом потоке, частые — заранее при запуске.
- Слой ночного света перерисовывается только когда нужен; canvas item'ы переиспользуются, а не создаются каждый кадр.
- `tests/perf_real.tscn` — замер настоящих кадров (ночь, ливень, погоня); в CI — сравнение «было/стало».

## Устройство

Механики разнесены по отдельным скриптам-автозагрузкам (см. `project.godot`):

| Папка | Модули |
|---|---|
| `scripts/core/` | `G` (состояние и константы), `C2D` (рисование в стиле Canvas 2D поверх RenderingServer), `U` (утилиты), `Inp` (клавиатура/мышь), `Store` (хранилище сохранений), `Obj`/`Ent` (сущности) |
| `scripts/world/` | `City` (генерация города, светофоры), `World` (живой мир, погода, свет), `Special` (гараж, банк) |
| `scripts/vehicles/` | `Cars` (физика машин), `CarDraw` (отрисовка, повреждения) |
| `scripts/ai/` | `Traffic`, `Police`, `Peds`, `Gangs` |
| `scripts/combat/` | `Weapons`, `Damage`, `Crates` |
| `scripts/player/` | `Player` (ходьба, угоны, пули) |
| `scripts/render/` | `Render`, `Cam`, `People`, `WeaponDraw` |
| `scripts/story/` | `Story`, `MissionTypes`, `MissionDraw`, `Phone`, `Saves` |
| `scripts/game/` | `Flow`, `Death` (WASTED/BUSTED), `Loop` |
| `scripts/ui/` | `Ui` (меню, пауза, слоты, магазин), `Hud`, `Shop`, `Logo`, `PassCard` |
| `scripts/audio/` | `Snd` (синтез звука, сирены с Доплером), `OutroMusic` |

Часть модулей перенесена вручную, часть — транслятором `tools/js2gd` (JS → GDScript) с ручными дополнениями
в `tools/js2gd/extra/`. Тесты: `tests/autotest.tscn` (весь сценарий игры), `tests/perf.tscn` (время кадра по подсистемам).
