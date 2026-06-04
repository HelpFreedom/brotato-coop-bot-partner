# Как работает Co-op Bot Partner — детальный разбор

Этот документ дополняет `HOW_IT_WORKS.md` из мода **Full Auto Bot** и описывает
**только то, что отличается в Co-op-моде**. Архитектура `potential_field.gd`,
`shop_strategy.gd`, `build_profiles.gd`, `combat_model.gd`, `config.gd` —
**идентична** одиночному моду, тут читать нечего, см. предыдущий док.

Если в этом файле что-то кажется упущенным — скорее всего это либо
наследие первого мода, либо часть `bot_runner`-логики, которая поменялась
только за счёт подстановки `bot_idx` вместо `0`.

---

## 0. Содержание

1. В чём принципиальное отличие от Full Auto Bot
2. Жизненный цикл с точки зрения игрока
3. Активация и идентификация бот-слота
4. Расширения, которых не было в одиночном моде
5. Адаптация `coop_bot_runner` (что изменилось относительно `bot_runner`)
6. Coop-специфичные фиксы и обходы багов
7. Камера, UI, координация с человеком
8. Известные ограничения и потенциальные улучшения
9. Что НЕ делается (и почему)

---

## 1. В чём принципиальное отличие от Full Auto Bot

В одиночном моде бот **заменял управление одиночным игроком целиком**.
Игрок жал кнопку с роботом на экране сложности, после чего автоматизация
брала на себя всё: движение, шоп, level-up, сундуки. Камера и UI
оставались без изменений, потому что игрок-то один.

В co-op-моде роли распределены:

| Сторона     | Кто решает                                                |
|-------------|-----------------------------------------------------------|
| **Slot 0** (P1) | Реальный человек со своим устройством ввода          |
| **Slot 1** (P2) | Бот, фейково-зарегистрированный как «второй игрок»   |

Это даёт **другую инженерную задачу**:

- Бот не управляет всем — только своим слотом, **рядом** с живым человеком.
- Шоп, level-up и сундуки в Brotato в co-op уже разделены на разные
  контейнеры на каждого игрока — нам не надо строить эту изоляцию, она
  есть из коробки. Достаточно «нажимать» только за слот бота.
- Активация — не пользовательский клик, а автоматика: как только
  включён co-op-режим и человек присоединился, мод сам добавляет бота
  как второго игрока.

Дальше всё про **второго игрока (бота)** и про то, как мы вклиниваемся
ровно в его слот, не задевая первого.

---

## 2. Жизненный цикл с точки зрения игрока

1. Игрок открывает экран выбора персонажа.
2. Включает галку «Совместный режим» (Coop).
3. Удерживает клавишу для присоединения как P1.
4. **Как только P1 в списке `CoopService.connected_players` — наш
   мод автоматически добавляет фейкового второго игрока через
   `CoopService._add_player(8, KEYBOARD_AND_MOUSE)`.**
5. Расширение `character_selection.gd` ловит сигнал
   `connected_players_updated`, видит появление слота бота и **сразу
   же выбирает случайного разблокированного персонажа для него +
   подтверждает выбор** через `_set_selected_element(bot_idx)`.
6. Игрок-человек спокойно выбирает себе персонажа.
7. На экране выбора оружия — то же самое: `weapon_selection.gd`-extension
   через `_ready` + `call_deferred` рандомно выбирает разблокированное
   стартовое оружие/предмет для бота и подтверждает.
8. На экране сложности игрок жмёт, например, D6 — это «главный игрок»
   решает (потому что бот == P2, а не P1).
9. Стартует забег. Появляются два персонажа.
10. **В бою** бот двигается сам через `coop_bot_runner.current_move_vector`.
    P1 двигается обычным input-ом.
11. **В шопе** бот разбирается со своей половиной (свои предметы, свой
    gold, свой GoButton). Игрок-человек — со своей.
12. **В level-up диалоге** Brotato показывает options последовательно по
    `RunData.get_player_count()`. Если у бота есть pending level-up, он
    отвечает мгновенно. Игрок — на своей скорости.
13. **При смерти** одного игрока — стандартное coop-поведение: камера
    схлопывается на выжившего, второй ждёт окончания волны.

---

## 3. Активация и идентификация бот-слота

### 3.1 Фейк-устройство 8

В `CoopService.gd` зашиты «debug-device id» 8…11 — диапазон
зарезервирован для отладочного режима с несколькими клавиатурами.
Мы пользуемся этим диапазоном как **законным каналом для регистрации
бота**: `CoopService._add_player(8, PlayerType.KEYBOARD_AND_MOUSE)`
просто пушит в `connected_players` запись `[8, KEYBOARD_AND_MOUSE]`,
точно так же как настоящее устройство, только никакого реального ввода
от него не приходит.

Почему именно 8, а не любой другой? Потому что:

- Если занять обычный device-id (0..6), Brotato может попытаться
  читать ввод с него и упасть либо «застрять» при ожидании ввода.
- Диапазон 8..11 в `CoopService` помечен как `FIRST_DEBUG_DEVICE_ID` —
  игра уже знает, что для таких ID не существует InputMap-биндингов и
  не ожидает их.

Единственный побочный эффект: лог Brotato сыпет `ERROR: The InputMap
action "ui_*_8" doesn't exist` каждый раз когда какой-нибудь UI-узел
пытается опросить ввод устройства 8. Это **косметика**, не ломает
ничего важного, но логи замусоривает.

### 3.2 Поиск бот-слота во время игры

В `coop_bot_runner.gd` константа `BOT_DEVICE = 8` и метод:

```gdscript
func get_bot_player_index() -> int:
    var svc = get_node_or_null("/root/CoopService")
    if svc == null:
        return -1
    for i in svc.connected_players.size():
        if svc.connected_players[i].size() > 0 and svc.connected_players[i][0] == BOT_DEVICE:
            return i
    return -1
```

Слот бота **определяется динамически на каждом обращении**. Это важно,
потому что:

- Порядок присоединения мог бы быть разным. В текущей версии мы добавляем
  бота **после** человека → бот всегда на slot 1. Но если завтра логику
  поменяем (например, режим «бот + бот»), привязка к device 8 продолжит
  работать.
- Никакого хардкода «slot 1» в коде нет (за одним исключением —
  movement-extension, см. ниже).

`is_active()` возвращает true только если идёт co-op и бот-слот
существует:

```gdscript
func is_active() -> bool:
    if not RunData.is_coop_run:
        return false
    var idx := get_bot_player_index()
    return idx >= 0 and idx < RunData.get_player_count()
```

### 3.3 Почему человек обязан присоединиться первым

Изначально мы пробовали ставить бота в slot 0. Это ломало UX по двум
причинам:

- **Экран сложности.** «Run options panel» (выбор сложности, зоны и
  Endless-режима) привязан исключительно к slot 0. В коде
  character_selection.gd это даже зашито через `assert (player_index ==
  0, "[CharacterSelection] only player 0 should be able to focus run
  options")`. Если бот окажется в slot 0, он будет «владельцем» этих
  настроек — игрок не сможет выбрать сложность.
- **Level-up-порядок.** `_show_next_player_options()` идёт по
  `player_index in RunData.get_player_count()`. Когда бот в slot 0, он
  делает свой пик первым, потом — человек. С точки зрения «бот делает
  всё мгновенно, человек думает» — нормально, но если человек ещё
  думает над персонажем и пьёт чай, а бот уже сделал свой пик и
  заблокировал переход, выглядит странно.

Поэтому `character_selection.gd`-extension ждёт пока в
`connected_players` появится **любая запись с device ≠ 8** (то есть
живой человек). Только после этого вызывается
`CoopService._add_player(8, KEYBOARD_AND_MOUSE)`. Гарантия: slot 0 =
человек, slot 1 = бот.

---

## 4. Расширения, которых не было в одиночном моде

### 4.1 `extensions/ui/menus/run/character_selection.gd`

Два хука:

- `connected_players_updated` сигнал на `/root/CoopService` — реагирует
  на любое изменение состава подключённых.
- В `_ready` ещё вызываем `_ensure_bot_present_after_human` отложенно,
  на случай если игрок зашёл на экран с уже включённым co-op-режимом
  с прошлой сессии.

Когда бот добавлен, выбираем ему персонажа:

```gdscript
func _pick_random_unlocked_character(bot_index: int):
    var unlocked = _get_unlocked_elements(bot_index)
    var possible: Array = _get_all_possible_elements(bot_index)
    var available: Array = []
    for element in possible:
        if element != null and element.my_id_hash in unlocked:
            available.append(element)
    if available.empty():
        return null
    randomize()
    return available[randi() % available.size()]
```

`_get_unlocked_elements` возвращает массив `my_id_hash` разблокированных
персонажей (или всех, если включён debug-флаг unlock all). Дальше
фильтруем все возможные персонажи по этому списку и берём рандом.

**Важно:** вместо имитации клика по элементу (что в первой версии не
работало, потому что `_on_element_pressed` читает `inventory_player_index`
не из аргумента, а из `FocusEmulatorSignal.get_player_index(element)`,
который не выставлен у программного «клика»), мы делаем напрямую:

```gdscript
_player_characters[bot_index] = pick
call_deferred("_set_selected_element", bot_index)
```

Запись в `_player_characters` — это и есть «персонаж выбран». Вызов
`_set_selected_element(bot_index)` из родительского `BaseSelection`
ставит `_has_player_selected[bot_index] = true`, что эквивалентно
подтверждению. Когда человек тоже подтвердит свой выбор, BaseSelection
увидит «все готовы» и стартует таймер на 0.8с перед переходом к выбору
оружия.

### 4.2 `extensions/ui/menus/run/weapon_selection.gd`

Аналог character_selection-extension, но для выбора оружия.
Сложности здесь больше:

- `_ready` родительского `weapon_selection.gd` имеет цикл, который
  **автоматически селектит** игроков, у чьего персонажа нет ни weapon
  slot-ов, ни starting items. Их пропускаем (наш `_has_player_selected[bot_index]`
  уже true).
- Стартовое оружие выбирается из `_get_all_possible_elements(bot_idx)`
  → `ItemService.get_ordered_starting_weapons(character.starting_weapons)`
  + `get_ordered_starting_items(character.starting_items)`. То есть
  доступно ровно то, что предоставляет персонаж бота.
- Фильтр разблокированности через `_get_unlocked_elements` (специфичный
  для `WeaponSelection`: смотрит `ProgressData.weapons_unlocked` и
  `items_unlocked`).

**Hack-ник:** базовый `_on_element_focused` в `weapon_selection.gd`
**безусловно сбрасывает** `_player_weapons[player_index] = null` и
вызывает `_clear_selected_element(player_index)` для слота, чьему
инвентарю принадлежит сфокусированный элемент. Для человека это
правильно: при наведении на разное оружие предыдущий выбор отменяется.
Для бота это убийственно: после `_ready` Godot фокусирует первый
элемент в каждом инвентаре, что мгновенно сбрасывает наш программный
пик.

Поэтому переопределяем:

```gdscript
func _on_element_focused(element, inventory_player_index: int, displayPanelData: bool = true) -> void:
    var focused_slot := -1
    if element != null:
        focused_slot = FocusEmulatorSignal.get_player_index(element)
    if _bot_index_cached >= 0 and focused_slot == _bot_index_cached:
        return
    ._on_element_focused(element, inventory_player_index, displayPanelData)
```

Для слота бота — игнорируем фокус-события. Для человека — стандартный
поток.

Ещё одна тонкость с тайми́нгом: `BaseSelection._ready` отложенно вызывает
`focus_player_control` для каждого игрока (в том числе слота бота). Эти
deferred-вызовы попадают в очередь раньше нашего `_auto_pick_for_bot`.
Мы решаем это «двойным defer»-ом:

```gdscript
func _ready() -> void:
    ._ready()
    _bot_index_cached = _find_bot_index()
    call_deferred("_auto_pick_for_bot_step1")

func _auto_pick_for_bot_step1() -> void:
    call_deferred("_auto_pick_for_bot")
```

Первый `call_deferred` встаёт в очередь после `focus_player_control`-ов.
Второй гарантированно отрабатывает в следующем idle-frame, когда
focus-события уже прогремели. Наш пик становится последним «голосом» и
выживает.

После выбора:

```gdscript
_player_weapons[bot_index] = pick
var panel = _get_panels()[bot_index]
if panel != null:
    panel.set_data(pick, bot_index)
    panel.show()
_set_selected_element(bot_index)
```

`panel.set_data(pick, bot_index)` нужно для того, чтобы оружие было
**видимо** в панели бота (имитирует то, что делает `_on_element_focused`
для нормального клика). Без этого вызова селект бота принимается
движком, но игрок не видит «галочки/иконки» в слоте бота и считает,
что бот не подтвердил.

### 4.3 `extensions/entities/units/movement_behaviors/player_movement_behavior.gd`

Здесь главное отличие от одиночного мода: **идентификация бота по
устройству, а не по player_index**.

```gdscript
const _BOT_DEVICE := 8

func get_movement() -> Vector2:
    if device == _BOT_DEVICE:
        var runner := _get_runner()
        if runner != null and runner.is_active():
            return runner.current_move_vector
    return .get_movement()
```

Это работает потому что `EntitySpawner` при спавне игрока проставляет
`player._movement_behavior.device =
CoopService.connected_players[player_index][0]`. У бота device == 8,
поэтому проверка надёжная.

Преимущество подхода — расширение **никогда не задевает человека**.
Даже если по какой-то причине бот окажется на slot 0, переключатель
останется корректным.

Поиск runner-а в дереве сцены — тот же что и в одиночном моде:
сначала пробуем фиксированный путь
`ModLoader/BlackTriangle-CoopBotPartner/CoopBotRunner`, потом
рекурсивный fallback на случай если ModLoader сменит схему.

---

## 5. Адаптация `coop_bot_runner.gd`

Структура файла **идентична** `bot_runner.gd` из FullAutoBot:
`_handle_combat`, `_handle_shop`, `_handle_overlay` и набор хелперов.

### 5.1 Что поменялось

| Было (FullAutoBot) | Стало (CoopBotPartner) |
|---|---|
| `RunData.get_player_gold(0)` | `RunData.get_player_gold(bot_idx)` |
| `RunData.get_player_character(0)` | `RunData.get_player_character(bot_idx)` |
| `RunData.get_player_weapons(0)` | `RunData.get_player_weapons(bot_idx)` |
| `Utils.get_stat(hash, 0)` | `Utils.get_stat(hash, bot_idx)` |
| `shop._get_shop_items_container(0)` | `shop._get_shop_items_container(bot_idx)` |
| `shop._on_GoButton_pressed(0)` | `shop._on_GoButton_pressed(bot_idx)` |
| `ui._get_player_container(0)` | `ui._get_player_container(bot_idx)` |
| `var active: bool = false` (UI-флаг) | `is_active()` — авто-детект по `is_coop_run` + наличию бота |

Каждая функция, которая обращается к данным игрока, теперь принимает
`bot_idx` как параметр или вычисляет его через `get_bot_player_index()`.
В `_handle_combat` мы вызываем `get_bot_player_index()` один раз в
`_gather_combat_state`, дальше передаём по аргументам. В обработчиках
шопа и оверлея — то же самое.

### 5.2 Выбор UpgradesUI

В co-op-сцене `main.gd` поднимает **две** UpgradesUI-ноды:

- `_upgrades_ui` (`is_coop_ui = false`) — single-player UI, в co-op
  не активна.
- `_coop_upgrades_ui` (`is_coop_ui = true`) — собственно coop-вариант.

Обе подписаны на `upgrade_selected` → `main.on_upgrade_selected`, но
`_ready` у каждой проверяет `RunData.is_coop_run != is_coop_ui` и
выходит, если не подходит. Так что в co-op-режиме реально активна
только coop-версия.

Наш `_get_upgrades_ui` это учитывает:

```gdscript
func _get_upgrades_ui(scene):
    if "_coop_upgrades_ui" in scene and scene._coop_upgrades_ui != null and scene._coop_upgrades_ui.visible:
        return scene._coop_upgrades_ui
    if "_upgrades_ui" in scene: return scene._upgrades_ui
    if scene.has_method("get_node_or_null"):
        var coop = scene.get_node_or_null("%CoopUpgradesUI")
        if coop != null and coop.visible: return coop
        return scene.get_node_or_null("%UpgradesUI")
    return null
```

Сначала пытаемся coop-вариант, потом fallback на single-player. На
практике в co-op-забеге всегда возвращается `_coop_upgrades_ui`.

### 5.3 Combat-state — только бот

В `_gather_combat_state` массив `players` намеренно содержит **только**
бот-игрока, а не обоих:

```gdscript
state["players"] = [{
    "x": bot_player.global_position.x,
    "y": bot_player.global_position.y,
    "hp": bot_player.current_stats.health,
    "max_hp": bot_player.max_stats.health,
    "speed": bot_player.max_stats.speed,
}]
state["player"] = state["players"][0]
```

`potential_field` использует `state["player"]` как «себя» и строит
вектор движения относительно своей позиции. Включать сюда позицию
человека не нужно: бот не должен прятаться за партнёра, кайтить его и
т.п. Каждый сам по себе для целей движения.

Враги, боссы, снаряды, лут — общие, потому что они общие в игровом
мире.

---

## 6. Coop-специфичные фиксы

### 6.1 GoButton-toggle защита

В одиночном моде `_shop_go(shop)` просто звал `_on_GoButton_pressed(0)`
каждый тик — это не повторялось, потому что после первого нажатия
сцена менялась на следующую волну.

В co-op `_on_GoButton_pressed(player_index)` — **toggle**: первое
нажатие выставляет `_player_pressed_go_button[player_index] = true` и
показывает галочку, второе сбрасывает и галочку прячет. Без guard-а
бот мерцал «подтверждено / не подтверждено» каждые 0.25с пока человек
дочитывал предметы.

Решение:

```gdscript
func _shop_go(shop) -> void:
    var bot_idx := get_bot_player_index()
    if bot_idx < 0:
        return
    if "_player_pressed_go_button" in shop and bot_idx < shop._player_pressed_go_button.size():
        if shop._player_pressed_go_button[bot_idx]:
            return
    if shop.has_method("_on_GoButton_pressed"):
        shop._on_GoButton_pressed(bot_idx)
```

Один раз нажали — больше не дёргаем. Бот ждёт пока человек тоже
подтвердит, тогда волна стартует.

### 6.2 Замедление level-up-пиков (`LEVELUP_ACTION_INTERVAL = 1.0`)

Это самый интересный фикс. Подробно — раздел про сам баг ниже.

В коде:

```gdscript
const ACTION_INTERVAL = 0.25
const LEVELUP_ACTION_INTERVAL = 1.0
```

В `_handle_overlay` для level-up:

```gdscript
if now - _last_levelup_action_at < LEVELUP_ACTION_INTERVAL:
    return
```

Шоп и сундуки остаются на 0.25с (там бы баг не воспроизводится), а
level-up растянут до ~1с между кликами — это совпадает с темпом
обычного человеческого ввода.

### 6.3 Баг, который этот фикс обходит

В co-op UpgradesUI в Brotato 1.1.15.4 есть **race condition**: если
программно вызывать `pc._on_choose_button_pressed(upgrade_data)`
быстрее ~1с между вызовами, эффект пика применяется **многократно**
до того, как сигнал-чейн успевает продвинуть очередь
`_upgrades_to_process` и перерисовать кнопки апгрейдов.

Конкретное наблюдение из bug-trace-логов:
- Бот в волне 1 сделал 12 пиков (`pc._on_choose_button_pressed` × 12,
  по одному раз в 0.25с).
- Из этих 12 пиков **10 раз применился +5 % damage и 2 раза +3 max_hp**
  → суммарный +50 % damage и +6 max_hp.
- Но `RunData.get_player_level(bot_idx)` показывал **level=1** до
  и после всех пиков. То есть `level_up()` реально вызывался **1
  раз**, а apply_item_effects срабатывал 12.

Почему это происходит — точно не выяснено без правки кода Brotato.
Гипотезы:

- Кнопки `_upgrade_uis` не перерисовывают `upgrade_data` за 0.25с между
  нашими вызовами, и мы читаем тот же data, что и в прошлом тике.
  `_button_pressed`-флаг с таймером 0.1с не защищает, потому что 0.25 >
  0.1.
- Сигнал `levelled_up` может иметь несколько подключений к
  `main.on_levelled_up` (например, если сцена main.gd ребутается без
  disconnect), и каждый emit добавляет N entries в `_upgrades_to_process`
  при одном реальном level-up. Бот видит N entries и обрабатывает их.

Какая бы из гипотез ни была правильной — фикс через замедление
работает: на 1.0с темп нашего бота укладывается в человеческий рабочий
цикл UI, и баг не воспроизводится. Стат-инфляция исчезает.

Single-player FullAutoBot этим багом **не страдает**, потому что в
solo используется другая UpgradesUI (без `CoopUpgradesUIPlayerContainer`
с focus-emulator-обвязкой). Race-окно там либо отсутствует, либо
короче.

---

## 7. Камера, UI, координация с человеком

### 7.1 Камера — не трогаем

В первой итерации обсуждалась идея «камера всегда на человеке».
Решено **оставить стандартное co-op-поведение Brotato**: камера
усредняет позиции живых игроков и приближается на одного оставшегося,
когда другой умер.

Почему:

- Это **визуально приятнее** и предсказуемее для игрока.
- Дополнительной возни с `MyCamera`-расширением нет — оно сложное
  (зум, snap, edge-detection).
- Если бот умер — камера сама схлопнется на человеке. Если человек
  умер — на боте. Это и есть то, чего хотел изначальный дизайн, просто
  бесплатно.

### 7.2 UI — Brotato делает разделение сам

В co-op-режиме движок Brotato показывает:

- **HP/XP-плашки** — по одной на каждого игрока, со своим цветом
  (см. `CoopService.get_player_color(player_index)`).
- **Иконки «things to process»** (накопленные level-up-ы и сундуки)
  — отдельная плашка на игрока по `_things_to_process_player_containers[i]`.
- **Шоп** — отдельный `CoopShopPlayerContainer` на каждого игрока с
  собственным gold/reroll/go.
- **Level-up dialog** — `CoopUpgradesUIPlayerContainer` на каждого
  игрока, показывается последовательно (один игрок «занят выбором» —
  другой пока ждёт).

**Мы не правим ни одну из этих UI-плашек.** Нашему боту не нужны
визуальные изменения — он просто пользуется тем что Brotato и так
показывает.

### 7.3 Координация в level-up

Никакой явной координации нет. Brotato в `_show_next_player_options`
сам идёт по `RunData.get_player_count()` и показывает диалог тому, кто
сейчас не выбирает. Когда бот сделал свой пик, его контейнер уходит в
`finish()` (галочка + спрятанный список апгрейдов), а у человека всё
ещё открыт диалог.

Если у бота **накопилось несколько pending level-up-ов** (например,
после длинной волны он сразу левелит 2-3 раза), он их жуёт по одному
с интервалом 1.0с (см. фикс §6.2). Человек в это время делает свой
выбор.

### 7.4 Координация в шопе

Та же история. У каждого свой `CoopShopPlayerContainer` с собственным:

- `shop_items_container` (свой набор предметов на продажу)
- `gold_label` / `RunData.get_player_gold(player_index)` (свои деньги)
- `reroll_button` (свой реролл)
- `go_button` (своя кнопка «начать волну»)

Бот покупает, рерольит, комбинит, продаёт через container/shop методы,
передавая `bot_idx`. Человек делает то же самое для своего слота. Волна
стартует когда **оба** нажали GoButton.

---

## 8. Известные ограничения и потенциальные улучшения

### 8.1 InputMap-спам в логах

При каждом UI-событии Brotato пытается опросить input по action-ам
`ui_*_8` (для нашего фейк-устройства). Эти action-ы не зарегистрированы,
и движок выплёвывает ERROR:

```
ERROR: The InputMap action "ui_left_8" doesn't exist. Did you mean "ui_left_0"?
```

В лог сыпется сотни таких строк за минуту игры. Это **косметика** —
ничего не ломает, но шум.

Возможный фикс: на старте мода зарегистрировать пустые InputMap-action-ы
для device 8 (`InputMap.add_action("ui_left_8")` и т.д.) Чтобы движок
их находил и возвращал `0`. Не делал, потому что это побочный косметический
вопрос.

### 8.2 Чувствительность к Workshop vs локальной установке

ModLoader в Brotato в «steam» feature-tag-режиме сканирует **только
Workshop**, локальную папку `mods/` он игнорирует. Для тестирования
этого мода нужно либо:

- Положить zip в Workshop content folder (Steam удалит при следующем
  синке, годится только разово).
- Или включить наш `override.cfg` + `btfa_modloader_wrapper.gd`-хак из
  одиночного мода, который отключает Steam Workshop subsystem и
  возвращает сканирование локальной папки.

Для публикации в Workshop ничего этого не надо — конечный пользователь
просто подписывается.

### 8.3 Выбор персонажа боту — рандом

Сейчас бот выбирает **случайного** разблокированного персонажа. Это
имеет плюсы (разнообразие) и минусы:

- Бот может вытянуть Pacifist-а, Wounded или Bull — самых сложных
  персонажей, у которых даже одиночный FullAutoBot страдает.
- В таком случае забег с большой вероятностью провалится не из-за
  человека, а из-за того что бот не выживает на сложных билдах.

Возможные улучшения:

- Опция «бот всегда играет Soldier/Brawler» (надёжные персонажи) для
  тех, кому важна победа.
- Подбирать персонажа боту по контр-синергии к выбору человека (если
  человек выбрал танка-Brawler, бот берёт стрелка типа Gunslinger).
- UI-кнопка «перевыбрать персонажа боту» рядом с панелью.

### 8.4 Распределение сундуков

Сейчас сундуки в Brotato co-op-е достаются тому, кто первым добежал.
Никакой логики «50/50 поочерёдно», которую обсуждали в первоначальной
постановке задачи, мы **не реализовали**:

- Brotato не предоставляет API для «отдать этот сундук тому игроку».
  Сундук — это area2d, который при пересечении триггерит pickup.
- Чтобы это сделать, надо было бы расширить логику сундуков на уровне
  движка (потенциально через extension на их движение-behavior), что
  существенно сложнее остального мода.
- На практике это редко важно: бот не далеко уходит от лута своего
  радиуса притяжения, человек ходит вокруг своих целей. Распределение
  получается достаточно равномерным.

Если у мода появятся живые пользователи и реальный запрос — реализуем
честный 50/50.

### 8.5 Шоп — нет «sequential» режима

В первоначальной постановке хотелось «сначала бот закончит свой шоп,
потом человек». Сейчас оба шопят **параллельно**: бот делает свои
покупки за пол-секунды, человек копается сколько ему нужно. Бот ждёт
человека через GoButton-механизм (см. §6.1).

Это **по факту удобнее**: можно подсмотреть что купил бот пока думаешь
над своим выбором, и не ждать пока он начнёт. Менять не планируем.

### 8.6 Чувствительность к версии Brotato

Манифест объявляет совместимость с 1.1.15..1.1.15.4. Если Brotato
переедет на 1.2.x с изменениями в `CoopShop`/`CoopUpgradesUI`/
`CharacterSelection`/`WeaponSelection` — наши расширения могут не
найти ожидаемые поля и упасть/перестать работать.

Точки, где мы сильнее всего привязаны:

- `_get_panels()`, `_get_inventories()`, `_get_player_container()` —
  имена методов на `BaseSelection`/`UpgradesUI`/`CoopShop`. Если хоть
  один переименуют — мы упадём.
- `_player_characters`, `_player_weapons` — поля массивов выборов
  в `CharacterSelection`/`WeaponSelection`.
- `_has_player_selected` — поле массива «подтверждено» в `BaseSelection`.
- `_player_pressed_go_button` — поле массива в `BaseShop`.
- `_upgrades_to_process`, `_consumables_to_process` — массивы в `main.gd`.

Решение: тестировать после каждого обновления и при необходимости
расширять `compatible_game_version` в manifest.

---

## 9. Что НЕ делается (и почему)

### Не расширяем `main.gd`

`main.gd` — основной сценарный скрипт боя. Мы его не трогаем, потому
что:

- Все наши хуки идут через UI-расширения и работают с публичными
  методами/свойствами main-а.
- Расширять main.gd через ModLoader-script-extension — рискованно
  (main.gd большой, риск сломать что-то непредсказуемое).

### Не расширяем `RunData`

`RunData` — синглтон с критичными методами вроде `add_xp`,
`apply_item_effects`, `level_up`. Соблазн «починить» race condition в
co-op-level-up-е путём расширения `RunData` есть, но:

- Это **upstream-баг**, не наш. Чинить его внутри мода — значит
  обслуживать эту правку при каждом обновлении Brotato.
- Workaround через `LEVELUP_ACTION_INTERVAL = 1.0` работает и не лезет
  в чужой код.

### Не пишем `class_name`

В коде используются строковые preload-ы:

```gdscript
const _PROFILES_SCRIPT = preload("res://mods-unpacked/BlackTriangle-CoopBotPartner/bot/build_profiles.gd")
```

вместо `class_name` + прямой ссылки. Причина — `class_name`-таблица
ModLoader-а инициализируется **после** парсинга наших скриптов. Если
сослаться на `BuildProfiles.new()` через class_name на этапе парсинга,
парсер не найдёт класса и упадёт.

### Не делаем custom-камеру

Объяснено в §7.1. Стандартная coop-камера справляется.

### Не реализуем 50/50 распределение сундуков

Объяснено в §8.4. Игра делает это естественным образом «через ноги».

### Не пишем тесты

Brotato 3.5 с моддингом через ModLoader-script-extension не имеет
удобного unit-test-окружения. Наш «тест» — это запустить игру, сыграть
несколько забегов и посмотреть в лог. Соответственно весь
quality-control сидит в:

- bug-trace-логах (в момент разработки)
- наблюдении за поведением бота в реальной игре
- грепу `Утs.get_stat` / `RunData.get_player_*` на хардкод `0`

---

## 10. Файловая карта

```
mods-unpacked/BlackTriangle-CoopBotPartner/
├── manifest.json
├── mod_main.gd                              ← entry point, спавнит CoopBotRunner
├── assets/
│   └── bot_button.png                       ← на будущее, пока не используется
├── bot/
│   ├── config.gd                            ← КОПИЯ из одиночного мода
│   ├── combat_model.gd                      ← КОПИЯ
│   ├── build_profile.gd                     ← КОПИЯ
│   ├── build_profiles.gd                    ← КОПИЯ
│   ├── shop_strategy.gd                     ← КОПИЯ
│   ├── potential_field.gd                   ← КОПИЯ
│   └── coop_bot_runner.gd                   ← переписан под bot_idx
└── extensions/
    ├── entities/units/movement_behaviors/
    │   └── player_movement_behavior.gd      ← device==8 гейт
    └── ui/menus/run/
        ├── character_selection.gd           ← auto-add bot + auto-pick char
        └── weapon_selection.gd              ← auto-pick weapon + focus override
```

Всё что в `bot/` кроме `coop_bot_runner.gd` — **бит-в-бит** идентично
одиночному моду. Если когда-нибудь захотим расти их из единого
источника, придётся выносить в общий sub-проект или git submodule. Пока
дублирование удобнее.

---

## 11. Краткий чек-лист отличий от FullAutoBot

Для совсем быстрого ориентирования:

- ✅ Активация: не кнопка, а авто-подключение через `CoopService._add_player(8)`.
- ✅ Slot бота: динамический через device==8, не хардкод.
- ✅ Movement-extension: фильтр по `device == 8`, не по `player_index`.
- ✅ Auto-pick персонажа: через `_player_characters[bot_idx]` +
  `_set_selected_element(bot_idx)`.
- ✅ Auto-pick оружия: то же + override `_on_element_focused` чтобы фокус
  не сбрасывал пик.
- ✅ GoButton: проверяем `_player_pressed_go_button[bot_idx]` перед
  нажатием (toggle-защита).
- ✅ Level-up rate: 1.0с вместо 0.25с (обход upstream-race).
- ✅ UI/камера: не трогаем — Brotato co-op делает сам.
- ✅ Bot core (potential_field, shop_strategy, build_profiles,
  combat_model, config) — без изменений.

---

Если что-то осталось непонятным — копай `coop_bot_runner.gd`, там
весь run-time. Расширения тонкие и читаются за 10 минут.
