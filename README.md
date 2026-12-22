# Co-op Bot Partner — Brotato

[Русская версия →](README.ru.md)

[![Steam Workshop](https://img.shields.io/badge/Steam_Workshop-Subscribe-1b2838?logo=steam&logoColor=white)](https://steamcommunity.com/sharedfiles/filedetails/?id=3738502567)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL_3.0-blue.svg)](LICENSE)

<p>
  <a href="https://www.youtube.com/@Black_Triangle"><img src=".github/channels/youtube.svg" alt="YouTube · Black Triangle" width="132" height="36"></a>
  <a href="https://t.me/black_triangle_tg"><img src=".github/channels/telegram.svg" alt="Telegram · Black Triangle" width="132" height="36"></a>
  <a href="https://max.ru/black_triangle_tg"><img src=".github/channels/max.svg" alt="MAX · Black Triangle" width="132" height="36"></a>
  <a href="https://vkvideo.ru/@club236684424"><img src=".github/channels/vk-video-en.svg" alt="VK Video · Black Triangle" width="132" height="36"></a>
</p>

![preview](preview.png)

A Brotato mod that turns **Player 2 into a fully autonomous AI partner**
during local co-op. You play your own character with your own input
device — the bot drives the other slot: movement, dodging, shop, level-up
picks, crates. Sit down for a couch-style run without needing a second
human.

**→ Subscribe on [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3738502567)**

![demo](demo.gif)

---

## What it does

- Toggles a **bot partner** into the second slot the moment you enable
  the *Co-op* checkbox on the character-select screen. You join with
  your device, the bot quietly joins a second later and picks itself a
  random unlocked character.
- Bot drives **movement, shop, level-up, and crate** decisions in
  parallel with you. Both halves of the co-op shop, both halves of the
  level-up dialog — each player handles their own.
- Per-character strategies for all **64 characters** (50 base + 14 from
  *Abyssal Terrors*), reusing the same DPS / effective-HP combat
  evaluator and potential-field movement core as our single-player
  [Full Auto Bot](https://github.com/HelpFreedom/brotato-full-autobot).
- Handles the awkward characters too: **Bull** (no weapons),
  **Demon** (pays for shop with HP), **Bandit** (steals items when
  short on gold).

## How to use

1. **[Subscribe on Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3738502567)**
   *(or grab the latest release zip from this repo and drop it in
   `<Brotato>/mods/`)*.
2. Make sure **ModLoader** is installed and enabled.
3. From the main menu enable **Co-op Bot Partner** under *Mods*.
4. Hit *Play* → on the character-select screen, toggle the **Co-op**
   checkbox.
5. Press your *Accept* button to join slot 0. **Wait ~1 second** —
   the bot joins slot 1 and auto-picks a random character.
6. Pick your own character and weapon. Confirm.
7. The bot will auto-confirm right after you. Pick your difficulty —
   the bot will play the slot alongside you.

## What stays from base co-op

- **Camera** — vanilla mid-point camera, snaps to the survivor when
  one of you dies.
- **HP/XP UI** — per-player panels in their corners, exactly as
  Brotato shows them in normal co-op.
- **Shop / level-up split** — each player has their own container;
  the bot only ever touches its own slot's buttons.

## Compatibility

- Brotato **1.1.15+**
- Requires **ModLoader 6.x**
- Works with the *Abyssal Terrors* DLC characters
- Local co-op only (no Steam Remote Play guests — wouldn't make sense)
- Linux (Steam Proton), Windows, macOS — pure GDScript, no native
  binaries

## Known limitations

- **Bot picks a random unlocked character.** It might roll a hard pick
  like Pacifist or Wounded. There's no "set bot character" UI yet —
  if you want a steady partner, restart until you get one you like.
- **Crate distribution is whoever-walks-over-it.** No strict 50/50.
- **Level-up and shop picks are paced at 1s/click.** This is a
  defensive workaround for an upstream race condition in Brotato's
  co-op upgrade dialog — clicking faster makes a single level-up
  apply its stat several times. See the technical notes in
  [HOW_IT_WORKS.md](HOW_IT_WORKS.md) for details.

## Looking for a single-player auto-bot?

This mod is the co-op sibling. If you want a one-click full-auto
solo-mode bot, install our other mod:
[Full Auto Bot](https://github.com/HelpFreedom/brotato-full-autobot)
([Workshop link](https://steamcommunity.com/sharedfiles/filedetails/?id=3737864106)).
Same engine, runs solo on D6.

## Issues and feedback

- Open an issue on [GitHub](https://github.com/HelpFreedom/brotato-coop-bot-partner/issues).
- Or post in the Workshop comments.

## Contributors

See [CONTRIBUTORS.md](CONTRIBUTORS.md). The mod was built by **Black
Triangle** in collaboration with **Claude (Anthropic Opus 4.7)**.

## Technical deep-dive

Curious how the mod hooks into Brotato's co-op plumbing? Read
[HOW_IT_WORKS.md](HOW_IT_WORKS.md) — covers the bot-slot device trick,
the deferred join, the upstream race we're working around, and the
character/weapon auto-pick mechanisms.

## License

**GNU General Public License v3.0** — see [LICENSE](LICENSE).

Brotato is © Blobfish. This mod ships only its own original code; no
decompiled Brotato sources are included.
