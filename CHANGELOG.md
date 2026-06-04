# Changelog

All notable changes to **Co-op Bot Partner** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [0.1.0] — 2026-06-04

### Added
- Auto-join bot to player 2 slot when co-op mode is toggled — fires
  one second after the human joins, to avoid racing with their input
  setup.
- Random unlocked character + random starting weapon picked
  automatically for the bot's slot.
- Bot drives movement, shop, level-up, and crate decisions on its own
  slot in parallel with the human player.
- Per-character strategies for all 64 base + DLC characters, reusing
  the single-player Full Auto Bot's bot core.
- **Bull** support: bot recognises the human or itself is on a
  weapon-less character and auto-completes the weapon-select step.
- **Demon** support: bot evaluates shop affordability against
  `RunData.get_player_currency` (which returns HP for Demon) instead
  of gold, so it stops hammering an unbuyable item when out of HP.
- **Bandit** support: bot uses the steal action when it can't pay for
  a desired item with currency but has `item_steals` available.
- GoButton toggle guard: bot only presses *Go* once per shop;
  doesn't keep flipping the ready checkmark.
- **1 second click pacing** for level-up and shop actions — defensive
  workaround for an upstream race condition in Brotato's co-op upgrade
  dialog and shop where rapid clicks apply the picked stat multiple
  times per real level-up.

### Compatibility
- Brotato 1.1.15+
- ModLoader 6.x
- Tested with the *Abyssal Terrors* DLC characters.

[0.1.0]: https://github.com/HelpFreedom/brotato-coop-bot-partner/releases/tag/v0.1.0
