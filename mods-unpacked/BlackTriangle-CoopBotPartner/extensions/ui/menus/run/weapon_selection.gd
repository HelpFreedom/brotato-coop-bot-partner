extends "res://ui/menus/run/weapon_selection.gd"

# Auto-pick a random unlocked starting weapon for the bot's slot and
# confirm AFTER the human confirms theirs. Same rationale as the
# character_selection extension: confirming the bot in the same tick
# the scene loads (alongside Brotato's deferred focus_player_control
# calls) can race with the human's input setup and break their slot
# under gamepad input. Confirming after the human's own confirm sits
# safely outside that race.

const _BOT_DEVICE := 8

var _bot_index_cached: int = -1


func _ready() -> void:
    ._ready()
    _bot_index_cached = _find_bot_index()
    # Two-deferred chain: BaseSelection._ready queues focus_player_control
    # for each player which fires _on_element_focused → would normally clear
    # any pre-set pick on the bot's slot. We outlast that queue so our pick
    # survives, then record the bot's choice (without confirming yet).
    call_deferred("_auto_pick_for_bot_step1")


func _auto_pick_for_bot_step1() -> void:
    call_deferred("_auto_pick_for_bot")


func _auto_pick_for_bot() -> void:
    if not RunData.is_coop_run:
        return
    var bot_index := _bot_index_cached
    if bot_index < 0:
        bot_index = _find_bot_index()
    if bot_index < 0 or bot_index >= _player_weapons.size():
        return
    if _has_player_selected[bot_index]:
        return
    var pick = _pick_random_unlocked_weapon(bot_index)
    if pick == null:
        return
    _player_weapons[bot_index] = pick
    var panel = _get_panels()[bot_index]
    if panel != null:
        panel.set_data(pick, bot_index)
        panel.show()
    # Normally we wait for the human to press something before confirming
    # the bot (see _on_element_pressed). BUT — characters like Bull have
    # neither weapon slots nor starting items, so base _ready auto-selects
    # them via _set_selected_element. There is no element press to hook,
    # so we'd wait forever. If we detect the human is already selected,
    # confirm the bot immediately and let BaseSelection's all-selected
    # check fire the transition timer.
    if _human_already_auto_selected(bot_index):
        call_deferred("_set_selected_element", bot_index)


func _human_already_auto_selected(bot_index: int) -> bool:
    for i in _has_player_selected.size():
        if i == bot_index:
            continue
        if i >= RunData.get_player_count():
            continue
        if _has_player_selected[i]:
            return true
    return false


# Preserve the bot's pre-set pick when focus would otherwise clear it
# (base _on_element_focused unconditionally resets _player_weapons and
# clears _has_player_selected for whichever slot the focused element
# belongs to — fine for the human, fatal for the bot's pre-pick).
func _on_element_focused(element, inventory_player_index: int, displayPanelData: bool = true) -> void:
    var focused_slot := -1
    if element != null:
        focused_slot = FocusEmulatorSignal.get_player_index(element)
    if _bot_index_cached >= 0 and focused_slot == _bot_index_cached:
        return
    ._on_element_focused(element, inventory_player_index, displayPanelData)


# When the human confirms their own weapon, also confirm the bot's so
# BaseSelection's "all selected" check triggers the transition timer.
func _on_element_pressed(element, inventory_player_index: int) -> void:
    ._on_element_pressed(element, inventory_player_index)
    if not RunData.is_coop_run:
        return
    var bot_index := _bot_index_cached
    if bot_index < 0:
        bot_index = _find_bot_index()
    if bot_index < 0:
        return
    if _has_player_selected[bot_index]:
        return
    if _player_weapons[bot_index] == null:
        return
    var human_just_selected := false
    for i in _has_player_selected.size():
        if i == bot_index:
            continue
        if _has_player_selected[i]:
            human_just_selected = true
            break
    if not human_just_selected:
        return
    call_deferred("_set_selected_element", bot_index)


func _pick_random_unlocked_weapon(bot_index: int):
    var unlocked: Array = _get_unlocked_elements(bot_index)
    var possible: Array = _get_all_possible_elements(bot_index)
    var available: Array = []
    for element in possible:
        if element != null and element.my_id_hash in unlocked:
            available.append(element)
    if available.empty():
        return null
    randomize()
    return available[randi() % available.size()]


func _find_bot_index() -> int:
    var svc = get_node_or_null("/root/CoopService")
    if svc == null:
        return -1
    for i in svc.connected_players.size():
        if svc.connected_players[i].size() > 0 and svc.connected_players[i][0] == _BOT_DEVICE:
            return i
    return -1
