# js2gd

Транслятор, которым игровая логика из `index.html` переносится в GDScript 4 по модулям.
Разделы файла → автозагрузки задаются в `ranges.json`, описания модулей — в `headers.json`.
Функции из `skip.json` (DOM, localStorage, главный цикл браузера) написаны вручную в `extra/<Модуль>.gd`
и дописываются в конец сгенерированного файла.

    npm i acorn            # один раз
    node godot/tools/js2gd/js2gd.js

Вручную портированные модули (`core/`, `world/city.gd`, `fx/`, `combat/damage.gd`, `physics/`, `vehicles/cars.gd`,
`ai/traffic.gd`, `ai/police.gd`, `audio/`, `ui/ui.gd`, `main.gd`) транслятор не трогает.
