# Инструменты записи и монтажа

С их помощью сняты и смонтированы ролики из `video/`. Пути в скриптах рассчитаны на рабочую папку `/tmp/t` и на репозиторий в `/home/user/Downtown-Dirty-Money`.

| Файл | Назначение |
|---|---|
| `head.js`, `mk.sh` | headless-обвязка: подгружает игру из `index.html` в Node.js с виртуальными часами, фейковым DOM, seed-рандомом и офлайн-звуком |
| `rec.js` | бот-игрок и рекордер. Проходит главу `CH=0..5`, пишет `raw.mp4`, `game.wav` и `log.json` (журнал событий) |
| `runall.sh` | записывает все 6 глав. Если бот провалил главу, повторяет её с другим seed |
| `plan.js` | строит монтажные листы (EDL) по журналам: эпизоды, фильм, `meta.json` с таймкодами |
| `edit.js` | мини-NLE. Отрисовывает EDL: рампы скорости, переходы, титры, плашки, микс звука, кодирование x264 |
| `music.js` | процедурный саундтрек и SFX (свуши, удары, райзеры, касса) на Web Audio |
| `thumbs.js` | превью для YouTube |
| `templates.js` | тексты для YouTube: название, описание с таймкодами, теги |
| `renderall.sh` | последовательный рендер проектов |
| `stubs/` | заглушки libasound/libdbus/pipewire, нужны `node-web-audio-api` в контейнере без звука |

Зависимости: `npm i @napi-rs/canvas node-web-audio-api @expo-google-fonts/{roboto,russo-one,rubik-mono-one,oswald}` и `ffmpeg`.

Заглушки собираются так: `gcc -shared -fPIC -Wl,--version-script=X.map -o X X.c`.
