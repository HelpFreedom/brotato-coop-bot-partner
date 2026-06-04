extends "res://entities/units/movement_behaviors/player_movement_behavior.gd"

# Intercepts get_movement() only for the bot's player slot. The bot is
# identified by its reserved device ID (CoopService debug device range);
# the human's movement_behavior keeps reading device input normally.

const _BOT_DEVICE := 8

var _runner_cache: Node = null


func get_movement() -> Vector2:
    if device == _BOT_DEVICE:
        var runner := _get_runner()
        if runner != null and runner.is_active():
            return runner.current_move_vector
    return .get_movement()


func _get_runner() -> Node:
    if _runner_cache != null and is_instance_valid(_runner_cache):
        return _runner_cache
    var root := get_tree().get_root()
    var r = root.get_node_or_null("ModLoader/BlackTriangle-CoopBotPartner/CoopBotRunner")
    if r != null:
        _runner_cache = r
        return r
    return _find_runner_recursive(root, 4)


func _find_runner_recursive(node: Node, depth: int) -> Node:
    if node == null or depth < 0:
        return null
    if node.name == "CoopBotRunner":
        _runner_cache = node
        return node
    for c in node.get_children():
        var r = _find_runner_recursive(c, depth - 1)
        if r != null:
            return r
    return null
