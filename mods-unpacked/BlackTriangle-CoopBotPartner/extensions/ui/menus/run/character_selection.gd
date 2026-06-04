extends "res://ui/menus/run/character_selection.gd"

# Auto-bot for co-op character selection.
#
# Why we DEFER the bot's confirmation:
# In Brotato's signal flow, when a human joins (`_add_player(device_X)`),
# `connected_players_updated` fires synchronously. Our handler reacts by
# calling `_add_player(8)` for the bot — which fires a SECOND nested signal
# emit. Brotato's own `_on_connected_players_updated` then runs again and
# calls `Utils.focus_player_control(element, 1)` for the bot slot — all
# within the same physics tick that the human's input arrived in. If we
# also auto-confirm the bot in that tick (via `_set_selected_element(1)`),
# we set `panel[1].selected=true` and `_has_player_selected[1]=true` while
# the human's focus emulator is still being established for slot 0. With a
# gamepad attached via Steam Input, that race can leave the human's slot
# without responsive input until they kill the run.
#
# Fix: auto-pick the bot's CHARACTER (so the panel visually shows what it
# will play), but DON'T auto-confirm. We override `_on_element_pressed` to
# detect when the human has finished selecting their own character —
# THEN we confirm the bot's pick, on the same tick. BaseSelection's
# all-selected check fires, the 0.8s coop transition timer starts, and we
# go to weapon select.

const _BOT_DEVICE := 8
# Wait this long after a human joins before adding the bot. The synchronous
# signal cascade — human joins → emit → we add bot → emit again → Brotato
# focus_player_control(bot) — all in the same tick was breaking the human's
# input setup, especially under gamepad/Steam Input. Letting the human's
# join fully settle for a second avoids that race entirely.
const _BOT_JOIN_DELAY_SEC := 1.0

var _bot_join_scheduled := false


func _ready() -> void:
    ._ready()
    var coop_service = get_node_or_null("/root/CoopService")
    if coop_service != null:
        var _e1 = coop_service.connect(
            "connected_players_updated", self, "_on_bot_coop_players_updated"
        )


func _on_bot_coop_players_updated(connected_players) -> void:
    if not RunData.is_coop_run:
        return
    _maybe_schedule_bot_join(connected_players)
    _auto_pick_character_for_bot(connected_players)


func _maybe_schedule_bot_join(connected_players) -> void:
    if _bot_join_scheduled:
        return
    if not _should_add_bot(connected_players):
        return
    _bot_join_scheduled = true
    _delayed_bot_join()


func _delayed_bot_join() -> void:
    yield(get_tree().create_timer(_BOT_JOIN_DELAY_SEC), "timeout")
    _bot_join_scheduled = false
    if not RunData.is_coop_run:
        return
    var coop_service = get_node_or_null("/root/CoopService")
    if coop_service == null:
        return
    # Re-check: the world may have changed during the 1s delay (user
    # cancelled, joined another device, etc.). Bail if the conditions to
    # add the bot no longer hold.
    if not _should_add_bot(coop_service.connected_players):
        return
    coop_service._add_player(_BOT_DEVICE, coop_service.PlayerType.KEYBOARD_AND_MOUSE)


func _should_add_bot(connected_players) -> bool:
    var coop_service = get_node_or_null("/root/CoopService")
    if coop_service == null:
        return false
    if coop_service.is_device_assigned(_BOT_DEVICE):
        return false
    var human_count := 0
    for entry in connected_players:
        if entry.size() > 0 and entry[0] != _BOT_DEVICE:
            human_count += 1
    # Exactly one human → we want a bot partner. Zero or two+ → don't
    # interfere (zero: too early, two+: user already managed extra slots
    # themselves).
    return human_count == 1


func _auto_pick_character_for_bot(connected_players) -> void:
    var bot_index := _find_bot_index(connected_players)
    if bot_index < 0:
        return
    if bot_index >= _player_characters.size():
        return
    if _player_characters[bot_index] != null:
        return
    var pick = _pick_random_unlocked_character(bot_index)
    if pick == null:
        return
    # Just record the pick — DON'T call _set_selected_element here. We'll
    # confirm the bot AFTER the human confirms theirs (see override below).
    _player_characters[bot_index] = pick


# When the human presses an element to confirm their own character, the
# base implementation marks them selected. We piggy-back on that moment
# to ALSO confirm the bot, so BaseSelection's "all selected" check fires
# the transition timer on the same tick.
func _on_element_pressed(element, inventory_player_index: int) -> void:
    ._on_element_pressed(element, inventory_player_index)
    if not RunData.is_coop_run:
        return
    var bot_index := _find_bot_index_via_service()
    if bot_index < 0:
        return
    if _has_player_selected[bot_index]:
        return
    if _player_characters[bot_index] == null:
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
    # Confirm the bot now that the human is selected. Deferred so the
    # confirm happens after the current input event finishes processing.
    call_deferred("_set_selected_element", bot_index)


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


func _find_bot_index(connected_players) -> int:
    for i in connected_players.size():
        if connected_players[i].size() > 0 and connected_players[i][0] == _BOT_DEVICE:
            return i
    return -1


func _find_bot_index_via_service() -> int:
    var svc = get_node_or_null("/root/CoopService")
    if svc == null:
        return -1
    return _find_bot_index(svc.connected_players)
