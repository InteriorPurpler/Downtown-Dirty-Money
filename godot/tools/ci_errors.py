"""Сжимает лог Godot до уникальных ошибок «файл:строка — текст» и печатает их как аннотации GitHub (≤4 КБ каждая)."""
import re, sys
lines = open(sys.argv[1], errors='replace').read().replace('\r', '').split('\n')
out, seen = [], set()
for i, l in enumerate(lines):
    m = re.search(r'(SCRIPT ERROR|ERROR|WARNING): (.*)', l)
    if not m or 'Failed to compile depended' in l or 'is not compiling' in l or 'still in use at exit' in l: continue
    msg = m.group(2).strip()
    where = ''
    for k in range(i + 1, min(i + 3, len(lines))):
        w = re.search(r'at: (?:GDScript::reload )?\(?(res://[^)\s]+|[^\s]+ \([^)]*\))', lines[k])
        if w: where = w.group(1).replace('res://scripts/', ''); break
    if m.group(1) == 'WARNING' and 'res://' not in where: continue
    key = where + ' ' + msg
    if key in seen: continue
    # окружение CI-машины, а не проект: нет звуковой карты, нет Vulkan (Godot сам переходит на OpenGL)
    if any(x in where for x in ('audio_driver_alsa', 'audio_driver_pulseaudio', 'rendering_context_driver_vulkan', 'rendering_device_vulkan')): continue
    seen.add(key); out.append(('W ' if m.group(1) == 'WARNING' else '') + where + ' — ' + msg)
# первопричины — вперёд, каскад («не удалось загрузить/разрешить класс») — в конец
out.sort(key=lambda e: (e.startswith('W '), any(x in e for x in ('Could not resolve', 'Failed to load script', 'Cannot infer the type'))))
open('errors.txt', 'w').write('\n'.join(out))
chunk = ''
for e in out + ['']:
    if len(chunk) + len(e) > 3800 or not e:
        if chunk: print('::error title=godot::' + chunk.replace('%', '%25').replace('\n', '%0A'))
        chunk = ''
    chunk += e + '\n'
sys.exit(1 if any(not e.startswith('W ') for e in out) else 0)
