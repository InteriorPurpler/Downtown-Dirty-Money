## Weapons — оружие: таблицы, инвентарь, стрельба, ближний бой, метательное, огонь.
extends Node

# ================= ОРУЖИЕ =================
# kind: melee — ближний бой, bullet — пули, flame — огнемёт, wave — гравиволна,
# throw — бросок под курсор, gl — гранатомёт (навесом), rocket — ракета
# st: [урон, скорострельность, дальность] по шкале 1–5 (для магазина)
var WEAPON_CATS = [{ "id": "all", "name": "Всё" }, { "id": "melee", "name": "Ближний бой" }, { "id": "pistol", "name": "Пистолеты" }, { "id": "auto", "name": "Автоматы" }, { "id": "heavy", "name": "Тяжёлое" }, { "id": "explosive", "name": "Взрывчатка" }, { "id": "gear", "name": "Снаряжение" }]
var WEAPONS = [{ "id": "fists", "name": "Кулаки", "cat": "melee", "kind": "melee", "price": 0, "cd": 0.35, "range": 50, "arc": 1.8, "knock": 200, "swing": 0.18, "st": [1, 3, 1], "desc": "Всегда с тобой." }, { "id": "bat", "name": "Бейсбольная бита", "cat": "melee", "kind": "melee", "price": 150, "cd": 0.5, "range": 62, "arc": 2.2, "knock": 300, "carDmg": 8, "multi": true, "breaks": true, "swing": 0.26, "mlen": 17, "st": [2, 2, 2], "desc": "Классика уличных разборок." }, { "id": "golf", "name": "Клюшка для гольфа", "cat": "melee", "kind": "melee", "price": 400, "cd": 0.6, "range": 64, "arc": 2.0, "knock": 700, "nonLethal": true, "carDmg": 6, "multi": true, "breaks": true, "swing": 0.3, "mlen": 19, "st": [1, 2, 2], "desc": "Отправляет прохожих в полёт. Фор!" }, { "id": "knife", "name": "Нож", "cat": "melee", "kind": "melee", "price": 250, "cd": 0.28, "range": 46, "arc": 1.5, "knock": 110, "lethal": true, "swing": 0.16, "mlen": 9, "st": [3, 4, 1], "desc": "Тихо и смертельно." }, { "id": "katana", "name": "Катана", "cat": "melee", "kind": "melee", "price": 1200, "cd": 0.38, "range": 76, "arc": 3.0, "knock": 240, "lethal": true, "multi": true, "carDmg": 14, "breaks": true, "swing": 0.22, "mlen": 24, "st": [4, 3, 3], "desc": "Режет всех в широком секторе." }, { "id": "chainsaw", "name": "Бензопила", "cat": "melee", "kind": "melee", "price": 4000, "cd": 0.09, "range": 58, "arc": 1.4, "knock": 70, "lethal": true, "multi": true, "carDmg": 7, "breaks": true, "auto": true, "saw": true, "top": { "len": 20, "w": 6, "c": "#ff8f00", "two": true }, "st": [5, 5, 1], "desc": "Пилит людей, машины и столбы." }, { "id": "pistol", "name": "Пистолет", "cat": "pistol", "kind": "bullet", "price": 300, "ammoPack": 30, "ammoPrice": 40, "startAmmo": 60, "cd": 0.2, "spread": 0.035, "speed": 780, "life": 0.85, "carDmg": 8, "knock": 230, "driveBy": true, "snd": "pistol", "shake": 0.6, "top": { "len": 9, "w": 3.2, "c": "#1b1b1b" }, "st": [2, 3, 3], "desc": "Надёжный 9 мм. Стреляет и из машины." }, { "id": "deagle", "name": "Desert Eagle", "cat": "pistol", "kind": "bullet", "price": 1500, "ammoPack": 14, "ammoPrice": 90, "startAmmo": 28, "cd": 0.45, "spread": 0.015, "speed": 980, "life": 0.9, "carDmg": 24, "knock": 420, "pierce": 1, "driveBy": true, "snd": "deagle", "shake": 3, "top": { "len": 11, "w": 3.8, "c": "#9e9e9e" }, "st": [4, 1, 4], "desc": "Прошивает насквозь. Отдача — зверь." }, { "id": "sawnoff", "name": "Обрез", "cat": "pistol", "kind": "bullet", "price": 1800, "ammoPack": 12, "ammoPrice": 100, "startAmmo": 24, "cd": 0.7, "pellets": 6, "spread": 0.38, "speed": 720, "life": 0.28, "carDmg": 6, "knock": 380, "driveBy": true, "snd": "shotgun", "shake": 4, "top": { "len": 13, "w": 4.4, "c": "#4e342e" }, "st": [4, 1, 1], "desc": "Дробовик в кармане. Работает из машины." }, { "id": "uzi", "name": "Узи", "cat": "auto", "kind": "bullet", "price": 2000, "ammoPack": 60, "ammoPrice": 100, "startAmmo": 120, "cd": 0.065, "spread": 0.13, "speed": 720, "life": 0.7, "carDmg": 5, "knock": 180, "driveBy": true, "snd": "smg", "shake": 0.5, "top": { "len": 11, "w": 3.6, "c": "#263238" }, "st": [2, 5, 2], "desc": "Ливень свинца. Отлично из окна машины." }, { "id": "tommy", "name": "Томми-ган", "cat": "auto", "kind": "bullet", "price": 3500, "ammoPack": 100, "ammoPrice": 180, "startAmmo": 100, "cd": 0.075, "spread": 0.09, "speed": 760, "life": 0.8, "carDmg": 7, "knock": 220, "driveBy": true, "snd": "smg", "shake": 0.7, "top": { "len": 18, "w": 4, "c": "#5d4037", "two": true }, "st": [3, 5, 3], "desc": "Гангстерская классика с дисковым магазином." }, { "id": "ak", "name": "АК-47", "cat": "auto", "kind": "bullet", "price": 4500, "ammoPack": 60, "ammoPrice": 200, "startAmmo": 90, "cd": 0.1, "spread": 0.05, "speed": 920, "life": 0.9, "carDmg": 11, "knock": 340, "snd": "rifle", "shake": 1, "top": { "len": 22, "w": 3.6, "c": "#3e2723", "two": true }, "st": [4, 4, 4], "desc": "Мощный и точный. Легенда." }, { "id": "minigun", "name": "Миниган", "cat": "auto", "kind": "bullet", "price": 25000, "ammoPack": 300, "ammoPrice": 900, "startAmmo": 500, "cd": 0.028, "spread": 0.11, "speed": 950, "life": 0.85, "carDmg": 8, "knock": 360, "spin": true, "slow": true, "snd": "minigun", "shake": 1.2, "top": { "len": 22, "w": 7, "c": "#424242", "two": true }, "st": [5, 5, 4], "desc": "Шесть стволов. Нужно раскрутить. Конец всему." }, { "id": "shotgun", "name": "Дробовик", "cat": "heavy", "kind": "bullet", "price": 2500, "ammoPack": 16, "ammoPrice": 120, "startAmmo": 24, "cd": 0.75, "pellets": 9, "spread": 0.3, "speed": 780, "life": 0.34, "carDmg": 7, "knock": 450, "snd": "shotgun", "shake": 4, "top": { "len": 22, "w": 3.6, "c": "#5d4037", "two": true }, "st": [5, 1, 2], "desc": "В упор сносит всё." }, { "id": "sniper", "name": "Снайперская винтовка", "cat": "heavy", "kind": "bullet", "price": 7000, "ammoPack": 10, "ammoPrice": 250, "startAmmo": 15, "cd": 1.1, "spread": 0, "speed": 2400, "life": 0.65, "carDmg": 50, "knock": 650, "pierce": 4, "laser": true, "scope": true, "snd": "sniper", "shake": 3, "tracer": "rgba(255,90,90,0.95)", "tw": 2, "top": { "len": 28, "w": 3, "c": "#1b2a1b", "two": true }, "st": [5, 1, 5], "desc": "Лазерный прицел, пробивает 4 цели." }, { "id": "flamer", "name": "Огнемёт", "cat": "heavy", "kind": "flame", "price": 9000, "ammoPack": 200, "ammoPrice": 350, "startAmmo": 250, "cd": 0.035, "auto": true, "snd": "flame", "tank": true, "top": { "len": 20, "w": 4.5, "c": "#b71c1c", "two": true }, "st": [4, 5, 2], "desc": "Поджигает людей, машины и асфальт." }, { "id": "gravity", "name": "Гравипушка", "cat": "heavy", "kind": "wave", "price": 30000, "ammoPack": 10, "ammoPrice": 1200, "startAmmo": 15, "cd": 0.9, "snd": "wave", "shake": 9, "top": { "len": 18, "w": 6, "c": "#5e35b1", "two": true }, "st": [5, 1, 3], "desc": "Ударная волна раскидывает машины как игрушки." }, { "id": "grenade", "name": "Гранаты", "cat": "explosive", "kind": "throw", "proj": "grenade", "price": 600, "ammoPack": 5, "ammoPrice": 450, "startAmmo": 5, "cd": 0.6, "st": [5, 1, 3], "desc": "Бросок под курсор. Взрыв через 2 секунды." }, { "id": "molotov", "name": "Коктейль Молотова", "cat": "explosive", "kind": "throw", "proj": "molotov", "price": 500, "ammoPack": 5, "ammoPrice": 350, "startAmmo": 5, "cd": 0.6, "st": [3, 1, 3], "desc": "Разливает горящее море." }, { "id": "c4", "name": "Липкая бомба", "cat": "explosive", "kind": "throw", "proj": "c4", "price": 1500, "ammoPack": 5, "ammoPrice": 700, "startAmmo": 5, "cd": 0.5, "st": [5, 1, 2], "desc": "Липнет к машинам. Подрыв: G или правая кнопка мыши." }, { "id": "gl", "name": "Гранатомёт", "cat": "explosive", "kind": "gl", "proj": "glnade", "price": 12000, "ammoPack": 8, "ammoPrice": 500, "startAmmo": 12, "cd": 0.8, "snd": "gl", "shake": 3, "top": { "len": 20, "w": 6, "c": "#37474f", "two": true }, "st": [5, 2, 4], "desc": "Навесом по курсору, взрыв от касания." }, { "id": "rpg", "name": "РПГ-7", "cat": "explosive", "kind": "rocket", "price": 18000, "ammoPack": 4, "ammoPrice": 600, "startAmmo": 6, "cd": 1.2, "snd": "rocket", "shake": 6, "top": { "len": 26, "w": 5, "c": "#556b2f", "two": true }, "st": [5, 1, 5], "desc": "Ракета взрывается от попадания во что угодно." }]
var WEAPON_BY_ID = {}
var GEAR = [{ "id": "armor", "name": "Бронежилет", "cat": "gear", "price": 600, "desc": "Поглощает 70% урона. 100 единиц брони." }, { "id": "medkit", "name": "Аптечка", "cat": "gear", "price": 300, "desc": "Полностью восстанавливает здоровье." }]
var _filled_WEAPONS = U.fill_keys([WEAPONS, GEAR])
var CRATE_POOL = ["bat", "knife", "golf", "pistol", "uzi", "sawnoff", "shotgun", "molotov", "grenade", "tommy", "deagle"]
# ----- иконки оружия (вид сбоку) в рамке 100×40 -----
var ICONS = { "fists": [["c", "#f1c27d", 50, 20, 13], ["r", "#d9a066", 40, 9, 22, 6], ["r", "#e0ac69", 60, 16, 8, 10]], "bat": [["p", "#b07a3c", [[10, 23], [90, 15], [95, 20], [90, 25], [10, 27]]], ["r", "#3e2723", 4, 22, 9, 6]], "golf": [["r", "#cfd8dc", 12, 19, 72, 3], ["r", "#212121", 4, 17.5, 16, 6], ["p", "#90a4ae", [[82, 13], [97, 16], [97, 28], [84, 26]]]], "knife": [["p", "#cfd8dc", [[42, 15], [94, 19], [42, 25]]], ["r", "#3e2723", 12, 16, 28, 9], ["r", "#9e9e9e", 38, 12, 4, 16]], "katana": [["p", "#eceff1", [[32, 17], [97, 14], [96, 18], [32, 22]]], ["r", "#1a1a1a", 4, 16, 24, 7], ["r", "#b8860b", 27, 12, 4, 15]], "chainsaw": [["r", "#ff8f00", 6, 13, 34, 19], ["r", "#212121", 10, 7, 22, 5], ["r", "#9e9e9e", 38, 17, 58, 10], ["r", "#616161", 40, 20, 54, 4]], "pistol": [["r", "#37474f", 28, 12, 48, 9], ["p", "#263238", [[32, 21], [46, 21], [42, 36], [30, 36]]], ["r", "#263238", 46, 21, 8, 5]], "deagle": [["r", "#bdbdbd", 20, 10, 64, 12], ["r", "#9e9e9e", 20, 10, 64, 4], ["p", "#212121", [[26, 22], [44, 22], [40, 38], [24, 38]]]], "sawnoff": [["r", "#455a64", 40, 12, 50, 5], ["r", "#37474f", 40, 17, 50, 5], ["p", "#6d4c41", [[6, 22], [42, 13], [42, 25], [14, 33]]]], "uzi": [["r", "#263238", 24, 12, 46, 12], ["r", "#37474f", 70, 15, 12, 4], ["r", "#212121", 42, 24, 9, 15], ["r", "#455a64", 6, 14, 20, 3]], "tommy": [["p", "#8d5a2b", [[4, 18], [28, 14], [28, 24], [8, 30]]], ["r", "#37474f", 26, 12, 30, 11], ["r", "#455a64", 56, 14, 36, 6], ["c", "#263238", 44, 30, 8], ["r", "#8d5a2b", 64, 20, 6, 10]], "ak": [["p", "#8d5a2b", [[4, 17], [26, 14], [26, 24], [6, 29]]], ["r", "#37474f", 26, 13, 34, 10], ["r", "#8d5a2b", 60, 14, 16, 7], ["r", "#263238", 76, 15, 21, 4], ["p", "#263238", [[40, 23], [48, 23], [53, 37], [45, 38]]], ["p", "#3e2723", [[30, 23], [36, 23], [34, 32], [29, 32]]]], "minigun": [["r", "#757575", 46, 10, 50, 4], ["r", "#616161", 46, 16, 50, 4], ["r", "#757575", 46, 22, 50, 4], ["r", "#424242", 14, 7, 34, 23], ["r", "#212121", 18, 2, 20, 5], ["p", "#b8860b", [[20, 30], [30, 30], [26, 39], [16, 39]]]], "shotgun": [["p", "#6d4c41", [[4, 18], [26, 15], [26, 24], [8, 30]]], ["r", "#37474f", 26, 14, 20, 9], ["r", "#455a64", 46, 14, 50, 4], ["r", "#5d4037", 54, 18, 22, 6]], "sniper": [["p", "#2e3b2e", [[4, 17], [30, 15], [30, 24], [10, 30]]], ["r", "#263238", 30, 15, 30, 7], ["r", "#212121", 60, 16, 37, 3], ["r", "#111111", 34, 7, 26, 6], ["c", "#4fc3f7", 60, 10, 2.6]], "flamer": [["r", "#b71c1c", 20, 14, 46, 8], ["r", "#616161", 66, 15, 26, 5], ["r", "#ff8f00", 24, 22, 24, 12], ["c", "#ffab00", 95, 17, 3.5]], "gravity": [["p", "#5e35b1", [[8, 22], [30, 10], [70, 12], [70, 28], [30, 30]]], ["c", "#b388ff", 82, 20, 11], ["c", "#5e35b1", 82, 20, 7], ["c", "#00e5ff", 40, 20, 5]], "grenade": [["c", "#556b2f", 50, 25, 13], ["r", "#9e9e9e", 45, 6, 9, 7], ["r", "#757575", 53, 8, 12, 4]], "molotov": [["p", "#2e7d32", [[40, 38], [60, 38], [60, 20], [54, 14], [54, 6], [46, 6], [46, 14], [40, 20]]], ["r", "#e0c090", 45, 1, 10, 6], ["c", "#ff9800", 50, 2, 4]], "c4": [["r", "#9e9e9e", 26, 11, 48, 22], ["r", "#424242", 26, 18, 48, 5], ["r", "#e53935", 66, 6, 2, 8], ["r", "#1e88e5", 70, 6, 2, 8], ["c", "#ff1744", 34, 15, 2.5]], "gl": [["p", "#455a64", [[4, 18], [24, 14], [24, 24], [8, 30]]], ["r", "#37474f", 24, 12, 34, 12], ["r", "#455a64", 56, 10, 40, 14], ["c", "#263238", 40, 27, 9]], "rpg": [["r", "#556b2f", 6, 15, 78, 8], ["r", "#2e7d32", 78, 12, 8, 14], ["p", "#33691e", [[86, 12], [98, 19], [86, 26]]], ["r", "#3e2723", 36, 23, 6, 11], ["r", "#3e2723", 54, 23, 6, 11], ["r", "#212121", 46, 8, 6, 7]], "armor": [["p", "#37474f", [[30, 4], [42, 4], [50, 10], [58, 4], [70, 4], [74, 36], [26, 36]]], ["r", "#546e7a", 34, 14, 32, 8], ["r", "#546e7a", 34, 25, 32, 8]], "medkit": [["r", "#eceff1", 28, 8, 44, 28], ["r", "#e53935", 46, 12, 8, 20], ["r", "#e53935", 40, 18, 20, 8], ["r", "#b0bec5", 42, 4, 16, 5]] }
var SLOT_CATS = ["melee", "pistol", "auto", "heavy", "explosive"]
# ----- метательное, ракеты -----
const PROJ_G = 620

func _init() -> void:
	# ================= УТИЛИТЫ =================
	# ================= ЗВУК (WebAudio, синтез) =================
	# ================= МУЗЫКА ИЗ КОНЦОВКИ РОЛИКОВ (порт video/tools/music.js) =================
	# Тот же синт-хип-хоп в ля миноре, что звучит на итогах миссии в роликах: 808-бас, пэд, арпеджио, лид.
	# В игре — финальный оборот «lift»-секции, укороченный до ровно 5 секунд (2 такта при 96 BPM: G → Am).
	# монтажные SFX карточки «Миссия выполнена»: удар, касса, тики строк статистики
	# финал «lift»-секции концовки роликов: { pad 1, arp .5, lead .6, kick 1, bass 1, hat .6 }
	# G → Am
	# 2 такта = 5.0 с
	# шина эффектов: всё «мирское» идёт через неё, чтобы глушить мир в сцене смерти
	# реверберация города (синтетический импульсный отклик) — на всю шину эффектов
	# эхо от стен домов: задержка ~0.23 с с затухающей обратной связью (выстрелы, взрывы)
	# шум дождя
	# две сирены с панорамой и эффектом Доплера
	# без звука
	# o: { pan — стерео (-1..1), echo — посыл в эхо от домов, delay — задержка (звук издалека) }
	# громкость и панорама источника относительно героя
	# ранние отражения от стен домов + диффузный хвост
	# многослойный взрыв: треск ударной волны, удар, гул, раскатистый хвост с эхом и падающие обломки.
	# Далёкие взрывы глуше и приходят с задержкой (скорость звука).
	# крик — формантный синтез (пила + вибрато через фильтры гласной «а»), мужской или женский голос
	# приглушение мира: 0 — обычный звук, 1 — глухая «вата»
	# часы: «тик» и «так» — сухие, мимо фильтра
	# щёлк наручников
	# «вуп» сирены
	# «Миссия выполнена»: музыка из концовки роликов, ровно 5 секунд; мир на это время приглушается
	# уже отключено
	# сирены: на 1–2 звёздах «йелп» (две ноты), с 3 звёзд — плавный вой; высота × Доплер
	# ================= ВВОД =================
	# ================= КОНСТАНТЫ И СОСТОЯНИЕ =================
	# кинематографичная смерть и возрождение
	# ================= ГЕНЕРАЦИЯ ГОРОДА =================
	# Больница: вход снизу, перед ним площадка до дороги
	# Полицейский участок: вход сверху, к дороге
	# Оружейный магазин: вход снизу, к перекрёстку у старта
	# припаркованная скорая — её тоже можно угнать
	# ничего не должно стоять внутри домов
	# бордюр
	# люки, трещины, стоп-линии и стрелки
	# на восток
	# ================= ГОРОД: кварталы разных типов =================
	# Г-образный дом и внутренний дворик
	# не на дорожках
	# АЗС: магазинчик в глубине, навес и колонки (взрываются!)
	# стройка: каркас будущего дома, кран, кучи материалов
	# светофоры на каждом внутреннем перекрёстке: по одному на подход, справа от полосы
	# цикл: зелёный по горизонтали → жёлтый → все красные → зелёный по вертикали → ...
	# свет на асфальте
	# кронштейн от столба и головка светофора
	# сигнал для машины трафика перед ближайшим перекрёстком
	# ---- отрисовка крыш ----
	# стены (видны снизу и справа)
	# парапет
	# крыша
	# каркас стройки: перекрытия и балки
	# фон кварталов (рисуется один раз в groundCanvas)
	# ================= ЧАСТИЦЫ / ТЕКСТЫ / ДЕНЬГИ =================
	# ================= УРОН / ВЗРЫВЫ =================
	# ===== ДЕТАЛЬНЫЕ ПОВРЕЖДЕНИЯ МАШИН =====
	# Кузов — контур из 24 точек; удар вминает точки около места контакта (в координатах машины).
	# Спереди мнётся и открывается капот, отлетает бампер, трескается лобовое; сбоку двери
	# повисают (болтаются на поворотах) и отваливаются. Пули оставляют дыры.
	# Без двери (или с выбитым стеклом) водитель открыт — пули попадают в него, а не в железо.
	# точка удара (мир) → точка на контуре кузова (локально)
	# зона по ребру кузова, куда пришёлся удар: перед, зад или бок (-1 левый/водительский, 1 правый)
	# доля удара по боку, которая приходится на дверь (крылья спереди/сзади задевают её слабее)
	# взрыв самой машины: детали разлетаются
	# удар в переднее крыло ведёт и капот
	# насколько открыт водитель для пули, прилетевшей в точку h (0 — броня кузова)
	# дверь на передней петле: на поворотах её выносит наружу, встречный поток на скорости прижимает
	# пар из-под капота
	# проезжающие машины пинают обломки
	# хаос засчитывается игроку, только если взрыв — его рук дело
	# табельный ствол
	# ================= КОЛЛИЗИИ =================
	# не ломаются
	# точка удара — по нормали от центра
	# в статистику и комбо идёт только то, что сломал игрок (пулей, пешком или своей машиной)
	# бензоколонка: взрыв и пожар, может зацепить соседние
	# vn < 0 — сближаются: импульс расталкивает (a назад по u, b вперёд по u)
	# кулдаун пары: машины, прижатые друг к другу, не бьются каждый кадр
	# ================= ФИЗИКА МАШИНЫ =================
	# мокрый асфальт — заносит
	# ================= ИИ ТРАФИКА =================
	# кто сидит за рулём (для отрисовки и угона)
	# ограничение скорости: горожане не гоняют и сбрасывают скорость перед поворотом/перекрёстком
	# светофор: на красный стоим у стоп-линии, на жёлтый — тормозим, если успеваем
	# ================= ПОЛИЦИЯ =================
	# Уровни розыска:
	# ★      — 1 машина; офицеры выходят и пытаются надеть наручники (не стреляют)
	# ★★     — 2 машины; офицеры стреляют, машины идут на таран
	# ★★★    — 3 машины по 2 офицера; кордоны на дороге впереди игрока
	# ★★★★   — 4 машины; стрельба из окон на ходу
	# ★★★★★  — 5 машин; два кордона сразу, быстрое подкрепление
	# перемещение офицера с обходом препятствий: упёрся — пробует обойти боком
	# сцена: при аресте окружают и держат на мушке
	# отбой — расходятся
	# уклонение от несущейся машины игрока
	# не успел среагировать
	# офицер на кордоне: держит позицию и стреляет
	# огневая позиция: держим дистанцию 120–230 и смещаемся вбок
	# Навигация патрульной машины по сетке дорог (манхэттенский маршрут от перекрёстка к перекрёстку).
	# Если до цели прямая видимость и недалеко — едем напрямик.
	# на перекрёстке: выбираем следующий перекрёсток в сторону цели
	# цель на этой же улице
	# съехали с дороги — возвращаемся на ближайшую
	# на дороге за пределами экрана; в погоне на машине — чаще спереди и сбоку
	# офицеры работают пешком, машина ждёт
	# таран: целимся в машину игрока с небольшим упреждением и не тормозим
	# рядом с пешим игроком: тормозим и высаживаем офицеров
	# стрельба из окна на ходу
	# перед поворотом на перекрёстке сбрасываем скорость
	# упёрлись — сдаём назад с обратным рулём
	# совсем застрял далеко от игрока — переставляем на дорогу
	# Кордон: две машины поперёк дороги перед перекрёстком впереди игрока + офицеры с оружием
	# кордоны
	# задержание: пешком — офицер вплотную или стоящая рядом патрульная машина;
	# в машине — почти стоим, а рядом офицер или нас зажали патрульные машины
	for w in WEAPONS:
		WEAPON_BY_ID[w.id] = w

func draw_weapon_icon(g, id, x, y, w, h):
	var shapes = U.at(ICONS, id)
	if not shapes:
		return
	var s = min(w / 100.0, h / 40.0)
	g.save()
	g.translate(x + (w - 100 * s) / 2.0, y + (h - 40 * s) / 2.0)
	g.scale(s, s)
	var path = func(sh):
		if sh[0] == "r":
			g.rr(sh[2], sh[3], sh[4], sh[5], min(2, sh[4] / 2.0, sh[5] / 2.0))
		elif sh[0] == "c":
			g.begin_path()
			g.arc(sh[2], sh[3], sh[4], 0, TAU)
		else:
			g.begin_path()
			for i in len(sh[2]):
				var px = sh[2][i][0]
				var py = sh[2][i][1]
				if i:
					g.line_to(px, py)
				else:
					g.move_to(px, py)
			g.close_path()
	
	# светлый контур, чтобы тёмные стволы читались на тёмном фоне
	g.stroke_style = "rgba(255,255,255,0.55)"
	g.line_width = max(1.6, 1.4 / s)
	g.line_join = "round"
	for sh in shapes:
		path.call(sh)
		g.stroke()
	for sh in shapes:
		g.fill_style = sh[1]
		path.call(sh)
		g.fill()
	g.restore()

# ----- инвентарь -----
func weapon_def():
	return U.orv(U.at(WEAPON_BY_ID, G.player.weapon), WEAPON_BY_ID.fists)

func owned_weapons():
	return WEAPONS.filter(func(w): return U.at(G.player.ammo, w.id) != null)

func give_weapon(id, amount):
	var w = U.at(WEAPON_BY_ID, id)
	var is_new = U.at(G.player.ammo, id) == null
	if w.kind == "melee":
		G.player.ammo[id] = INF
	else:
		G.player.ammo[id] = min(9999, (U.at(G.player.ammo, id) if U.at(G.player.ammo, id) else 0) + (amount if amount else 0))
	return is_new

func select_weapon(id):
	if U.at(G.player.ammo, id) == null or id == G.player.weapon:
		return
	G.player.weapon = id
	G.player.wCd = 0.15
	G.player.spin = 0
	G.player.wSwitchT = 1.6
	Snd.click()

func cycle_weapon(dir):
	var list = owned_weapons()
	var i = U.find_index(list, func(w): return w.id == G.player.weapon)
	i = U.jmod(i + dir + len(list), len(list))
	select_weapon(list[i].id)

func slot_weapon(i):
	var list = owned_weapons().filter(func(w): return w.cat == SLOT_CATS[i])
	if not len(list):
		G.player.wSwitchT = 1.2
		return
	var cur = U.find_index(list, func(w): return w.id == G.player.weapon)
	select_weapon(list[U.jmod(cur + 1, len(list))].id)

func held_geom(w):
	if w.id == "rpg":
		return { "x0": -9, "y": 6 }
	return { "x0": 3, "y": 2.6 } if U.g(w, "top") and U.g(w.top, "two") else { "x0": 10.5, "y": 1.6 }

func aim_point():
	if not Inp.is_touch:
		return Cam.screen_to_world(Inp.mouse.x, Inp.mouse.y)
	var a = G.player.car.angle if G.player.state == "driving" and G.player.car else G.player.angle
	return { "x": G.player.x + cos(a) * 260, "y": G.player.y + sin(a) * 260 }

func panic_nearby(x, y, r):
	for p in G.peds:
		if not p.cop and p.state == "walk" and U.dist2(p.x, p.y, x, y) < r * r and randf() < 0.6:
			Damage.ped_flee(p, x, y)

# главная функция использования оружия (каждый кадр)
func update_weapon(dt, from_car):
	var w = weapon_def()
	G.player.wCd -= dt
	G.player.swingT -= dt
	G.player.throwT -= dt
	G.player.wSwitchT -= dt
	G.player.punchT -= dt
	G.player.panicCd -= dt
	G.player.driveT -= dt
	G.player.noDriveHintT -= dt
	G.player.recoil = max(0, G.player.recoil - dt * 9)
	var trig = U.orv(U.gor(Inp.mouse, "down", Inp.key("f")), Inp.touch_btn.fire)
	if U.g(w, "spin"):
		var before = G.player.spin
		G.player.spin = clamp(G.player.spin + (dt * 1.8 if trig else -dt * 1.2), 0, 1)
		if trig and before < 0.55 and randf() < dt * 14:
			Snd.tone(120 + G.player.spin * 260, 0.08, "sawtooth", 0.04)
	if not trig:
		G.player.trigHeld = false
		return
	var first = not G.player.trigHeld
	G.player.trigHeld = true
	if G.player.wCd > 0:
		return
	if from_car and not U.g(w, "driveBy"):
		if first and G.player.noDriveHintT <= 0 and w.id != "fists":
			G.player.noDriveHintT = 6
			Hud.toast("Из машины стреляют только пистолеты, обрез и ПП")
		return
	if w.kind == "melee":
		if not from_car:
			do_melee(w)
		return
	var ammo = U.at(G.player.ammo, w.id)
	if ammo <= 0:
		if first:
			Snd.empty()
			Fx.add_floater(G.player.x, G.player.y - 30, "Нет патронов!", "#ff8a80")
		G.player.wCd = 0.3
		return
	if U.g(w, "spin") and G.player.spin < 0.55:
		return
	var aim = aim_point()
	var a = atan2(aim.y - G.player.y, aim.x - G.player.x) if from_car else G.player.angle
	G.player.wCd = w.cd
	G.player.ammo[w.id] = ammo - 1
	var fwd = 14
	var lat = 8
	if U.g(w, "top"):
		var g = held_geom(w)
		fwd = People.PERSON_SCALE * (g.x0 + w.top.len)
		lat = People.PERSON_SCALE * g.y
	if from_car:
		fwd = G.player.car.wid * 0.5 + 10
		lat = 0
		G.player.driveT = 0.35
		G.player.driveAng = a
	var ca = cos(a)
	var sa = sin(a)
	var sx = G.player.x + ca * fwd - sa * lat
	var sy = G.player.y + sa * fwd + ca * lat
	G.player.recoil = 1
	if U.g(w, "snd"):
		Snd.gun(w.snd)
	if U.g(w, "shake"):
		G.cam.shake = min(14, G.cam.shake + w.shake)
	if G.wanted == 1 and w.kind != "throw" and Police.nearest_cop_dist() < 450:
		Fx.add_crime(1)
	if G.player.panicCd <= 0 and w.kind != "throw":
		G.player.panicCd = 0.3
		panic_nearby(G.player.x, G.player.y, 260)
	if w.kind == "bullet":
		fire_bullets(w, sx, sy, a)
		Fx.spawn_particles(sx, sy, 3, { "type": "flash", "color": "#ffeaa7", "spMin": 10, "spMax": 60, "lifeMin": 0.03, "lifeMax": 0.08, "sMin": 4, "sMax": 11 if U.g(w, "pellets") else 8 })
	elif w.kind == "flame":
		for k in range(2):
			var aa = a + U.rand(-0.16, 0.16)
			var sp = U.rand(300, 380)
			G.flames.append({ "x": sx, "y": sy, "vx": cos(aa) * sp + G.player.vx * 0.5, "vy": sin(aa) * sp + G.player.vy * 0.5, "t": 0, "life": U.rand(0.38, 0.52), "hit": null })
		if randf() < 0.3:
			Snd.gun("flame")
	elif w.kind == "wave":
		do_gravity_wave(sx, sy, a)
	elif w.kind == "rocket":
		G.projectiles.append({ "kind": "rocket", "x": sx, "y": sy, "vx": cos(a) * 720, "vy": sin(a) * 720, "z": 0, "vz": 0, "t": 0, "ang": a, "rot": null, "stuck": null, "car": null })
		Fx.spawn_particles(G.player.x - cos(a) * 26, G.player.y - sin(a) * 26, 4, { "type": "smoke", "color": "#9e9e9e", "spMin": 40, "spMax": 120, "vx": -cos(a) * 90, "vy": -sin(a) * 90, "lifeMin": 0.3, "lifeMax": 0.6, "sMin": 4, "sMax": 8 })
	elif w.kind == "throw" or w.kind == "gl":
		throw_projectile(w, aim.x, aim.y, sx, sy)

func fire_bullets(w, sx, sy, a):
	var n = U.gor(w, "pellets", 1)
	for i in range(n):
		var aa = a + U.rand(-w.spread, w.spread)
		var sp = w.speed * (U.rand(0.85, 1.1) if n > 1 else 1)
		G.bullets.append({ "x": sx, "y": sy, "vx": cos(aa) * sp, "vy": sin(aa) * sp, "life": w.life * (U.rand(0.8, 1.15) if n > 1 else 1), "owner": "player", "carDmg": w.carDmg, "knock": w.knock, "pierce": U.gor(w, "pierce", 0), "lethal": not not U.g(w, "lethal"), "color": w.tracer, "width": w.tw, "hit": null, "gang": null, "dmg": null })

func do_melee(w):
	G.player.wCd = w.cd
	G.player.swingT = U.gor(w, "swing", 0.2)
	G.player.swingDur = G.player.swingT
	if w.id == "fists":
		G.player.punchT = 0.18
	if U.g(w, "saw"):
		Snd.gun("saw")
	else:
		Snd.gun("swing")
	var fx = cos(G.player.angle)
	var fy = sin(G.player.angle)
	var hit = false
	for p in G.peds:
		var dx = p.x - G.player.x
		var dy = p.y - G.player.y
		var d = U.hyp(dx, dy)
		if d > w.range or abs(U.ang_diff(atan2(dy, dx), G.player.angle)) > w.arc / 2.0:
			continue
		if p.state == "downed":
			if U.g(w, "lethal") and not p.dead:
				p.dead = true
				p.bloodT = 0
				blood(p.x, p.y, 8)
				hit = true
			continue
		Damage.knock_ped(p, fx * w.knock, fy * w.knock, not not U.g(w, "lethal"), true, not not U.g(w, "nonLethal"))
		if U.g(w, "lethal"):
			blood(p.x, p.y, 10)
		if not p.cop:
			Fx.add_crime(1)
		Fx.add_combo()
		G.stats.pedsHit += 1
		hit = true
		if not U.g(w, "multi"):
			break
	if U.g(w, "carDmg"):
		for c in G.cars:
			if c.wrecked or c == G.player.car:
				continue
			var dx = c.x - G.player.x
			var dy = c.y - G.player.y
			var d = U.hyp(dx, dy)
			if d > w.range + c.wid * 0.5 or abs(U.ang_diff(atan2(dy, dx), G.player.angle)) > w.arc / 2.0:
				continue
			Damage.damage_car(c, w.carDmg, true, G.player.x, G.player.y, "crash")
			if c.ai == "traffic":
				c.ai = null
			Fx.spawn_particles(G.player.x + fx * 26, G.player.y + fy * 26, 5, { "type": "spark", "color": "#ffd700", "spMin": 60, "spMax": 200, "lifeMin": 0.1, "lifeMax": 0.35, "sMin": 1.5, "sMax": 3, "grav": 200 })
			if not U.g(w, "saw"):
				Snd.crash(0.12)
			hit = true
	if U.g(w, "breaks"):
		for pr in G.props:
			if not pr.alive or U.at(Phys.HARD_PROPS, pr.type):
				continue
			var dx = pr.x - G.player.x
			var dy = pr.y - G.player.y
			var d = U.hyp(dx, dy)
			if d < w.range + pr.r and abs(U.ang_diff(atan2(dy, dx), G.player.angle)) < w.arc / 2.0:
				Phys.destroy_prop(pr, null)
				hit = true
	if hit:
		Snd.punch()
		if U.g(w, "lethal"):
			Snd.gun("slash")
		G.cam.shake = min(8, G.cam.shake + (0.8 if U.g(w, "saw") else 2))

func blood(x, y, n):
	Fx.spawn_particles(x, y, n, { "type": "spark", "color": "#b71c1c", "spMin": 40, "spMax": 170, "lifeMin": 0.2, "lifeMax": 0.5, "sMin": 2, "sMax": 4, "grav": 160 })

func do_gravity_wave(sx, sy, a):
	var R = 320
	var half = 0.62
	G.particles.append({ "x": sx, "y": sy, "vx": 0, "vy": 0, "life": 0, "maxLife": 0.4, "size": 8, "color": "#b388ff", "type": "wave", "grav": 0, "rot": a, "vr": 0, "maxR": R })
	G.particles.append({ "x": sx, "y": sy, "vx": 0, "vy": 0, "life": 0, "maxLife": 0.55, "size": 4, "color": "#00e5ff", "type": "wave", "grav": 0, "rot": a, "vr": 0, "maxR": R * 0.8 })
	for i in range(22):
		var aa = a + U.rand(-half, half)
		var sp = U.rand(250, 600)
		G.particles.append({ "x": sx, "y": sy, "vx": cos(aa) * sp, "vy": sin(aa) * sp, "life": 0, "maxLife": U.rand(0.3, 0.6), "size": U.rand(2, 4), "color": "#b388ff" if randf() < 0.5 else "#80deea", "type": "spark", "grav": 0, "rot": 0, "vr": 0, "maxR": null })
	var in_cone = func(x, y, extra):
		var dx = x - sx
		var dy = y - sy
		var d = U.hyp(dx, dy)
		return d if d < R + extra and abs(U.ang_diff(atan2(dy, dx), a)) < half else -1
	
	for p in G.peds:
		var d = in_cone.call(p.x, p.y, 0)
		if d < 0 or p.state == "downed":
			continue
		var k = 1 - d / float(R)
		var ux = (p.x - sx) / float(max(d, 1))
		var uy = (p.y - sy) / float(max(d, 1))
		Damage.knock_ped(p, ux * (450 + 650 * k), uy * (450 + 650 * k), true, true)
		if not p.cop:
			Fx.add_crime(1)
		Fx.add_combo()
		G.stats.pedsHit += 1
	for c in G.cars:
		if c == G.player.car:
			continue
		var d = in_cone.call(c.x, c.y, c.wid)
		if d < 0:
			continue
		var k = 1 - d / float(R + c.wid)
		var ux = (c.x - sx) / float(max(d, 1))
		var uy = (c.y - sy) / float(max(d, 1))
		c.vx += ux * (520 + 780 * k)
		c.vy += uy * (520 + 780 * k)
		c.angle += U.rand(-1.2, 1.2) * k
		if c.ai == "traffic":
			c.ai = null
		Damage.damage_car(c, 12 + 30 * k, true, sx, sy, "blast")
	for pr in G.props:
		if pr.alive and not U.at(Phys.HARD_PROPS, pr.type) and in_cone.call(pr.x, pr.y, 0) >= 0:
			Phys.destroy_prop(pr, null)
	Fx.add_combo()

func throw_projectile(w, tx, ty, sx, sy):
	var gl = w.kind == "gl"
	var dx = tx - G.player.x
	var dy = ty - G.player.y
	var d = U.orv(U.hyp(dx, dy), 1)
	var dist = clamp(d, 60, 300 if w.proj == "c4" else 480 if gl else 420)
	var ex = G.player.x + dx / float(d) * dist
	var ey = G.player.y + dy / float(d) * dist
	var T = 0.32 + dist / 1800.0 if gl else 0.55 + dist / 1400.0
	var z0 = 10 if gl else 16
	var vz = (0.5 * PROJ_G * T * T - z0) / float(T)
	G.projectiles.append({ "kind": w.proj, "x": sx, "y": sy, "vx": (ex - sx) / float(T), "vy": (ey - sy) / float(T), "z": z0, "vz": vz, "t": 0, "rot": U.rand(0, TAU), "stuck": false, "car": null, "ang": null })
	if not gl:
		G.player.throwT = 0.3
		Snd.gun("throw")

func detonate_c4():
	var n = 0
	for i in range(len(G.projectiles) - 1, -1, -1):
		var p = G.projectiles[i]
		if p.kind != "c4":
			continue
		if p.car and not p.car.wrecked:
			Damage.damage_car(p.car, 400, true, p.car.x, p.car.y, "blast")  # липкая бомба гарантированно рвёт машину
		Damage.explode(p.x, p.y, 110, true)
		G.projectiles.remove_at(i)
		n += 1
	if n:
		Snd.tone(1800, 0.06, "square", 0.06)

func add_fire(x, y, r, dur, by_player):
	G.fires.append({ "x": x, "y": y, "r": r, "t": dur, "max": dur, "byPlayer": by_player })
	if G.skids:
		var g = G.skids.create_radial_gradient(x, y, 0, x, y, r)
		g.add_color_stop(0, "rgba(20,12,8,0.45)")
		g.add_color_stop(1, "rgba(20,12,8,0)")
		G.skids.fill_style = g
		G.skids.begin_path()
		G.skids.arc(x, y, r, 0, TAU)
		G.skids.fill()

func break_molotov(p):
	add_fire(p.x, p.y, 62, 6, true)
	Fx.spawn_particles(p.x, p.y, 10, { "type": "debris", "color": "#66bb6a", "spMin": 60, "spMax": 200, "lifeMin": 0.3, "lifeMax": 0.7, "sMin": 2, "sMax": 4, "grav": 300 })
	Fx.spawn_particles(p.x, p.y, 18, { "type": "fire", "color": "#ff9f1c", "spMin": 60, "spMax": 220, "lifeMin": 0.3, "lifeMax": 0.7, "sMin": 6, "sMax": 14 })
	Snd.noise(0.25, 0.2, 5000, "highpass")
	Snd.noise(0.7, 0.25, 900)
	if Police.nearest_cop_dist() < 700:
		Fx.add_crime(1)
	Fx.add_combo()

func update_projectiles(dt):
	for i in range(len(G.projectiles) - 1, -1, -1):
		var p = G.projectiles[i]
		p.t += dt
		if p.kind == "rocket":
			p.x += p.vx * dt
			p.y += p.vy * dt
			if p.t > 0.05 and randf() < dt * 45:
				Fx.spawn_particles(p.x - p.vx * 0.02, p.y - p.vy * 0.02, 1, { "type": "smoke", "color": "#bdbdbd", "spMin": 5, "spMax": 25, "lifeMin": 0.3, "lifeMax": 0.6, "sMin": 3, "sMax": 6 })
			var hit = p.t > 1.8 or p.x < 0 or p.y < 0 or p.x > G.WORLD or p.y > G.WORLD or Phys.point_in_building(p.x, p.y)
			if not hit:
				for c in G.cars:
					if not c.wrecked and c != G.player.car and U.dist2(c.x, c.y, p.x, p.y) < pow(c.wid * 0.85, 2):
						hit = true
						Damage.damage_car(c, 300, true, p.x, p.y, "blast")
						break
			if not hit:
				for q in G.peds:
					if q.state != "downed" and U.dist2(q.x, q.y, p.x, p.y) < 14 * 14:
						hit = true
						break
			if not hit:
				for pr in G.props:
					if pr.alive and U.dist2(pr.x, pr.y, p.x, p.y) < pow(pr.r + 4, 2):
						hit = true
						break
			if hit:
				Damage.explode(p.x - p.vx * 0.01, p.y - p.vy * 0.01, 115, true)
				G.projectiles.remove_at(i)
			continue
		if p.stuck:
			if p.car:
				if G.cars.find(p.car) < 0:
					p.car = null
				else:
					var c = p.car
					var ca = cos(c.angle)
					var sa = sin(c.angle)
					p.x = c.x + ca * p.ox - sa * p.oy
					p.y = c.y + sa * p.ox + ca * p.oy
			continue
		var ox = p.x
		var oy = p.y
		p.vz -= PROJ_G * dt
		p.z += p.vz * dt
		p.x += p.vx * dt
		p.y += p.vy * dt
		p.rot += dt * 10
		# стены
		if Phys.point_in_building(p.x, p.y):
			if p.kind == "molotov":
				p.x = ox
				p.y = oy
				break_molotov(p)
				G.projectiles.remove_at(i)
				continue
			if p.kind == "glnade":
				Damage.explode(ox, oy, 95, true)
				G.projectiles.remove_at(i)
				continue
			if Phys.point_in_building(ox, p.y):
				p.vy = -p.vy * 0.45
			else:
				p.vx = -p.vx * 0.45
			p.x = ox
			p.y = oy
		# низко над землёй — задевает машины и людей
		if p.z < 24:
			var car = null
			for c in G.cars:
				if not c.wrecked and U.dist2(c.x, c.y, p.x, p.y) < pow(c.wid * 0.8, 2):
					car = c
					break
			var ped = null
			if not car:
				for q in G.peds:
					if q.state != "downed" and U.dist2(q.x, q.y, p.x, p.y) < 13 * 13:
						ped = q
						break
			if car or ped:
				if p.kind == "glnade":
					if car:
						Damage.damage_car(car, 70, true, p.x, p.y, "blast")
					Damage.explode(p.x, p.y, 95, true)
					G.projectiles.remove_at(i)
					continue
				if p.kind == "molotov":
					break_molotov(p)
					G.projectiles.remove_at(i)
					continue
				if p.kind == "c4" and car:
					p.stuck = true
					p.car = car
					var dx = p.x - car.x
					var dy = p.y - car.y
					var ca = cos(-car.angle)
					var sa = sin(-car.angle)
					p.ox = clamp(ca * dx - sa * dy, -car.len * 0.4, car.len * 0.4)
					p.oy = clamp(sa * dx + ca * dy, -car.wid * 0.35, car.wid * 0.35)
					Snd.tone(900, 0.05, "square", 0.05)
					continue
				if p.kind == "grenade" and car:
					p.vx *= -0.4
					p.vy *= -0.4
					p.x = ox
					p.y = oy
		if p.z <= 0:
			p.z = 0
			if p.kind == "molotov":
				break_molotov(p)
				G.projectiles.remove_at(i)
				continue
			if p.kind == "glnade":
				Damage.explode(p.x, p.y, 95, true)
				G.projectiles.remove_at(i)
				continue
			if p.kind == "c4":
				p.stuck = true
				p.vy = 0
				p.vx = p.vy
				Snd.tone(900, 0.05, "square", 0.05)
				continue
			if p.vz < -60:
				p.vz = -p.vz * 0.35
				Snd.tone(300, 0.04, "square", 0.03)
			else:
				p.vz = 0
			p.vx *= exp(-4 * dt)
			p.vy *= exp(-4 * dt)
		if p.kind == "grenade" and p.t > 2.1:
			Damage.explode(p.x, p.y, 105, true)
			G.projectiles.remove_at(i)

func update_flames(dt):
	for i in range(len(G.flames) - 1, -1, -1):
		var f = G.flames[i]
		f.t += dt
		f.x += f.vx * dt
		f.y += f.vy * dt
		f.vx *= exp(-2.2 * dt)
		f.vy *= exp(-2.2 * dt)
		var dead = f.t > f.life
		if not dead and Phys.point_in_building(f.x, f.y):
			dead = true
		var r = 8 + f.t * 26
		if not dead:
			for p in G.peds:
				if not p.charred and U.dist2(p.x, p.y, f.x, f.y) < r * r:
					ignite_ped(p, true)
			for c in G.cars:
				if c.wrecked or c == G.player.car or U.g(f, "hit") and f.hit == c:
					continue
				if U.dist2(c.x, c.y, f.x, f.y) < pow(c.wid * 0.7 + r * 0.5, 2):
					Damage.damage_car(c, 2.2, true)
					f.hit = c
					if c.ai == "traffic" and randf() < 0.05:
						c.ai = null
		if dead:
			if randf() < 0.06:
				add_fire(f.x, f.y, 24, 2.5, true)
			G.flames.remove_at(i)

func update_fires(dt):
	for i in range(len(G.fires) - 1, -1, -1):
		var f = G.fires[i]
		f.t -= dt
		if f.t <= 0:
			G.fires.remove_at(i)
			continue
		var k = clamp(f.t / float(f.max) * 1.5, 0, 1)
		var n = min(6, f.r * dt * 0.9 * k)
		while n > 0:
			if n < 1 and randf() > n:
				break
			n -= 1
			var a = U.rand(0, TAU)
			var rr0 = sqrt(randf()) * f.r
			Fx.spawn_particles(f.x + cos(a) * rr0, f.y + sin(a) * rr0, 1, { "type": "fire", "color": U.choice(["#ff6b35", "#ffd166", "#ff9f1c", "#e85d04"]), "spMin": 5, "spMax": 40, "lifeMin": 0.25, "lifeMax": 0.6, "sMin": 5, "sMax": 11 })
		for p in G.peds:
			if not p.charred and U.dist2(p.x, p.y, f.x, f.y) < f.r * f.r:
				ignite_ped(p, f.byPlayer)
		for c in G.cars:
			if not c.wrecked and U.dist2(c.x, c.y, f.x, f.y) < pow(f.r + c.wid * 0.4, 2):
				Damage.damage_car(c, 16 * dt, f.byPlayer)
		if G.player.state == "foot" and U.dist2(G.player.x, G.player.y, f.x, f.y) < f.r * f.r:
			Damage.damage_player(16 * dt)

func ignite_ped(p, by_player):
	if U.nn(p.burnT) > 0 or p.charred:
		return
	p.burnT = U.rand(2.2, 3.2)
	p.burnByPlayer = by_player
	if p.state != "downed":
		Fx.ped_say(p, U.choice(["ГОРЮ!", "АААА!", "Воды!", "Горячо!"]))
		Snd.scream()
	if by_player:
		Fx.add_combo()
		if not p.cop:
			Fx.add_crime(1)

func char_ped(p):
	p.charred = true
	p.burnT = 0
	p.shirt = "#2b2b2b"
	p.pants = "#1f1f1f"
	p.skin = "#4a3428"
	p.hair = "#141414"

# горящий человек мечется и через пару секунд падает
func update_burning(p, dt):
	p.burnT -= dt
	if randf() < dt * 28:
		Fx.spawn_particles(p.x + U.rand(-5, 5), p.y + U.rand(-5, 5), 1, { "type": "fire", "color": U.choice(["#ff6b35", "#ffd166", "#ff9f1c"]), "spMin": 10, "spMax": 50, "lifeMin": 0.2, "lifeMax": 0.45, "sMin": 4, "sMax": 8 })
	if p.state == "downed":
		if U.nn(p.burnT) <= 0:
			char_ped(p)
			p.dead = true
		return false
	p.angle += U.rand(-7, 7) * dt
	var sp = 150
	p.x += cos(p.angle) * sp * dt
	p.y += sin(p.angle) * sp * dt
	p.moveAng = p.angle
	p.animSpeed = 1.6
	p.walkPhase += dt * sp * 0.115
	Phys.collide_buildings(p, p.r)
	p.x = clamp(p.x, 16, G.WORLD - 16)
	p.y = clamp(p.y, 16, G.WORLD - 16)
	if U.nn(p.burnT) <= 0:
		char_ped(p)
		Damage.knock_ped(p, cos(p.angle) * 80, sin(p.angle) * 80, true, p.burnByPlayer)
	return true

