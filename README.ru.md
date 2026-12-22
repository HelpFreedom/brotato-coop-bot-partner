# Co-op Bot Partner — Brotato

[English version →](README.md)

[![Steam Workshop](https://img.shields.io/badge/Steam_Workshop-Подписаться-1b2838?logo=steam&logoColor=white)](https://steamcommunity.com/sharedfiles/filedetails/?id=3738502567)
[![Лицензия: GPL-3.0](https://img.shields.io/badge/License-GPL_3.0-blue.svg)](LICENSE)

<p>
  <a href="https://www.youtube.com/@Black_Triangle"><img src=".github/channels/youtube.svg" alt="YouTube · Чёрный Треугольник" width="132" height="36"></a>
  <a href="https://t.me/black_triangle_tg"><img src=".github/channels/telegram.svg" alt="Telegram · Чёрный Треугольник" width="132" height="36"></a>
  <a href="https://max.ru/black_triangle_tg"><img src=".github/channels/max.svg" alt="MAX · Чёрный Треугольник" width="132" height="36"></a>
  <a href="https://vkvideo.ru/@club236684424"><img src=".github/channels/vk-video.svg" alt="VK Видео · Чёрный Треугольник" width="132" height="36"></a>
</p>

![preview](preview.png)

Мод для Brotato, превращающий **второго игрока в полностью автономного
AI-напарника** в локальном coop-режиме. Ты играешь своим персонажем
своим устройством — бот рулит другим слотом: движение, уклонения,
магазин, level-up, сундуки. Запускай couch-стайл забег без необходимости
второго живого человека.

**→ Подписаться в [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3738502567)**

![демо](demo.gif)

---

## Что делает

- Подсаживает **бот-напарника** во второй слот сразу как только ты
  включишь галку *Совместный режим* на экране выбора персонажа. Ты
  присоединяешься своим устройством, бот тихо появляется через секунду
  и сам выбирает случайного разблокированного персонажа.
- Бот сам ведёт **движение, шоп, level-up и сундуки** параллельно с
  тобой. Обе половины coop-шопа, обе половины level-up-диалога —
  каждый игрок занимается своим.
- Индивидуальные стратегии для всех **64 персонажей** (50 базовых + 14
  из *Abyssal Terrors*), на том же DPS/EHP-движке и potential-field
  movement что и у нашего соло-мода
  [Full Auto Bot](https://github.com/HelpFreedom/brotato-full-autobot).
- Корректно работает со сложными персонажами: **Bull** (без оружия),
  **Demon** (платит в шопе HP), **Bandit** (крадёт предметы когда
  нет золота).

## Как использовать

1. **[Подпишись в Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3738502567)**
   *(или возьми release-zip из этого репозитория и положи в
   `<Brotato>/mods/`)*.
2. Убедись, что **ModLoader** установлен и включён.
3. В главном меню активируй **Co-op Bot Partner** в разделе *Mods*.
4. *Play* → на экране выбора персонажа включи галку **Coop**.
5. Удерживай *Accept* чтобы присоединиться slot-ом 0. **Подожди ~1
   секунду** — бот сам присоединится slot-ом 1 и выберет себе
   случайного персонажа.
6. Выбери своего персонажа и оружие. Подтверди.
7. Бот авто-подтвердит свой выбор сразу после твоего. Выбирай
   сложность — бот будет играть слот рядом с тобой.

## Что осталось от ванильного coop

- **Камера** — стандартная coop-камера: усредняет позицию двух
  игроков, схлопывается на выжившем когда один умер.
- **HP/XP UI** — по плашке на игрока в своих углах, как Brotato и
  показывает в обычном coop.
- **Шоп / level-up разделение** — у каждого игрока свой контейнер;
  бот трогает только кнопки своего слота.

## Совместимость

- Brotato **1.1.15+**
- Требует **ModLoader 6.x**
- Работает с персонажами DLC *Abyssal Terrors*
- Только **локальный** coop (не Steam Remote Play — там бот не имел бы
  смысла)
- Linux (Steam Proton), Windows, macOS — чистый GDScript, без нативных
  бинарей

## Известные ограничения

- **Бот выбирает рандомного разблокированного персонажа.** Может
  достаться сложный — Пацифист или Раненый. UI «задать персонажа боту»
  пока нет; если хочешь стабильного напарника — перезапускай до
  нужного.
- **Сундуки достаются тому кто первый подошёл.** Строгого 50/50 нет.
- **Level-up и шоп с интервалом 1 секунда между действиями.** Это
  защитный обход upstream-бага: в coop-овом level-up-диалоге Brotato
  быстрые клики приводят к тому что один реальный level-up применяет
  свой эффект несколько раз. Технические детали — в
  [HOW_IT_WORKS.md](HOW_IT_WORKS.md).

## Нужен соло-бот?

Этот мод — coop-версия. Если хочешь one-click full-auto solo-режим,
поставь наш другой мод:
[Full Auto Bot](https://github.com/HelpFreedom/brotato-full-autobot)
([ссылка в Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3737864106)).
Тот же движок, играет соло на D6.

## Баги и обратная связь

- Открой issue на [GitHub](https://github.com/HelpFreedom/brotato-coop-bot-partner/issues).
- Или напиши в комментариях к моду в Workshop.

## Авторы

См. [CONTRIBUTORS.md](CONTRIBUTORS.md). Мод создан **Black Triangle** в
коллаборации с **Claude (Anthropic Opus 4.7)**.

## Техническая документация

Любопытно как мод цепляется к coop-инфраструктуре Brotato? Читай
[HOW_IT_WORKS.md](HOW_IT_WORKS.md) — описан фейк-device трюк для слота
бота, отложенное присоединение, upstream race-condition с которой мы
боремся, и механики авто-выбора персонажа/оружия.

## Лицензия

**GNU General Public License v3.0** — см. [LICENSE](LICENSE).

Brotato © Blobfish. Этот мод содержит только свой собственный
оригинальный код; декомпилированных исходников Brotato в репозитории
нет.
