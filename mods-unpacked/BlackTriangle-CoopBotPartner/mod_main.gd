extends Node

# Co-op Bot Partner — mod entry point.
#
# Activation flow (fully automatic, no hotkey):
#   1. Player opens the character-selection screen.
#   2. Player toggles "Co-op" on.
#   3. character_selection extension fake-joins the bot (CoopService device 8)
#      and auto-picks a random unlocked character for it.
#   4. Human joins normally with their device → becomes the second slot.
#   5. Bot is whichever slot has device == BOT_DEVICE (regardless of order).
#
# The CoopBotRunner discovers the bot's player_index dynamically from
# CoopService.connected_players every tick, so the order of joins doesn't
# matter for the rest of the code.

const LOG_NAME := "BlackTriangle:CoopBotPartner"

const _RUNNER_SCRIPT := preload(
    "res://mods-unpacked/BlackTriangle-CoopBotPartner/bot/coop_bot_runner.gd"
)


func _init():
    ModLoaderLog.info("Init", LOG_NAME)
    ModLoaderMod.install_script_extension(
        "res://mods-unpacked/BlackTriangle-CoopBotPartner/extensions/entities/units/movement_behaviors/player_movement_behavior.gd"
    )
    ModLoaderMod.install_script_extension(
        "res://mods-unpacked/BlackTriangle-CoopBotPartner/extensions/ui/menus/run/character_selection.gd"
    )
    ModLoaderMod.install_script_extension(
        "res://mods-unpacked/BlackTriangle-CoopBotPartner/extensions/ui/menus/run/weapon_selection.gd"
    )


func _ready():
    ModLoaderLog.info("Ready", LOG_NAME)
    var runner = _RUNNER_SCRIPT.new()
    runner.name = "CoopBotRunner"
    add_child(runner)
