SL Widgets SSE
==============

<p align="center">
  <a href="https://www.nexusmods.com/skyrimspecialedition/mods/164162"><img src="https://img.shields.io/badge/⬇%20Download-Nexus%20Mods-d9782d?style=for-the-badge" alt="Download on Nexus"></a>
</p>

<p align="center">
  <a href="https://crajjjj.github.io/slwidgets/"><img src="https://img.shields.io/badge/docs-GitHub%20Pages-brightgreen?logo=readthedocs&logoColor=white" alt="Documentation"></a>
  <a href="https://github.com/crajjjj/slwidgets/actions/workflows/docs.yml"><img src="https://github.com/crajjjj/slwidgets/actions/workflows/docs.yml/badge.svg" alt="Deploy docs"></a>
  <a href="https://github.com/crajjjj/slwidgets/releases/latest"><img src="https://img.shields.io/github/v/release/crajjjj/slwidgets?label=release" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/Skyrim-SE%2FAE-orange" alt="Skyrim SE/AE">
  <img src="https://img.shields.io/badge/scripting-Papyrus-8A2BE2" alt="Papyrus">
  <img src="https://img.shields.io/badge/content-18%2B-black" alt="18+ content">
  <img src="https://img.shields.io/badge/license-GPL--3.0-blue" alt="License: GPL-3.0">
</p>

A HUD mod that shows SexLab-related status icons for the player **and up to eight NPCs**: arousal, milk, wear & tear, cum, pregnancy, parasites, needs, survival, hygiene, hair, baby health, stress, injuries, diseases and carried weight. 210+ icons and a stack of meters, all configurable in game.

📖 **Full documentation:** https://crajjjj.github.io/slwidgets/

## Features

- **9-stage gauges** (arousal, milk, cum, wear & tear, needs…) and **condition toggles** (pregnancy, parasites, defeat). Browse them all in the [Icon Gallery](https://crajjjj.github.io/slwidgets/icons/).
- **Status bars of its own** (4.0): four player bars and two per tracked NPC. iWant Status Bars is no longer needed.
- **Track up to 8 NPCs** (3 before 4.0) alongside the player, each with its own icon set and floating name label: see [NPC Tracking](https://crajjjj.github.io/slwidgets/npc-tracking/).
- **Meters in eight styles** (4.0): bars, segmented, tubes, rings, plain numbers and more, lying or upright. See [Meters](https://crajjjj.github.io/slwidgets/position-editor/#meters).
- **Broad mod support** (SexLab Aroused, Apropos2, Fill Her Up, MME/SGO4/MAL, the major pregnancy frameworks, and more) — see [Supported Mods](https://crajjjj.github.io/slwidgets/supported-mods/).
- **Survival and body status** (3.0): SunHelm food, thirst, cold and fatigue, or Survival Mode hunger, cold and exhaustion (stock or Survival Mode Improved, 3.4.1), or iNeed, Realistic Needs and Diseases and Frostfall (4.0.4); Bathing in Skyrim Renewed dirtiness and Wet Function (Redux or NG) wetness; Dirt and Blood dirt and blood or Just Blood bloodstains (3.4.1); SPH or YPS Immersive Fashion pubic and armpit hair, YPS head hair length (4.0.6); BeeingFemale baby health; Stress and Fear; Advanced Nudity Detection modesty (4.0.6); Blade and Blunt injuries; Combat Wound wounds (3.4.1); diseases; SexLab Survival cum craving (4.0.5).
- **Three icon styles** (3.0, 3.4.5): the ring set, every icon in the same style, white to red as a value worsens; the classic icons, now covering every set; or diamond badges. Chosen in the installer. See [Icon styles](https://crajjjj.github.io/slwidgets/customization/#icon-styles).
- **Custom icon packs** to restyle the look — see [Custom Icon Packs](https://crajjjj.github.io/slwidgets/custom-packs/).
- **Every setting in the SKSE menu** (3.3): General, Toggles, Meters, NPC Tracking, Positions and Presets pages in the SKSE Menu Framework menu; icons appear, go and move on the HUD as you change them, and a preset carries the layout too. The MCM shows the state and the dependency check. See [SKSE Menu](https://crajjjj.github.io/slwidgets/position-editor/).

## Requirements

- iWant Widgets (the original, or its [Prisma edition](https://crajjjj.github.io/slwidgets/prisma/) on top of it)
- PapyrusUtil
- SKSE / SkyUI / Address Library for SKSE Plugins
- SKSE Menu Framework 3.8+ (every setting is in its menu, enabling the mod included)

iWant Status Bars is no longer needed since 4.0. **Updating from 3.x?** Keep it installed for the first load, so your bar layout moves over: see [Updating from 3.x](https://crajjjj.github.io/slwidgets/getting-started/#updating-from-3x). Skyrim LE is not supported since 4.0; 3.4.7 is the last version for it.

Every SexLab / pregnancy / needs integration is **optional** — install only the ones you use. Full list with per-mod notes: [Supported Mods](https://crajjjj.github.io/slwidgets/supported-mods/).

## Installation

Install with any mod manager (the plugin is ESL-flagged); the mod switches itself on a few seconds into the game, and its settings are in the SKSE Menu Framework menu, section SL Widgets. The installer asks which icon style you want, the ring set, the classic icons or the diamond badges; reinstall to switch. Step-by-step instructions: [Getting Started](https://crajjjj.github.io/slwidgets/getting-started/).

Custom icon packs (optional `.dds`-only downloads) install the same way — see [Custom Icon Packs](https://crajjjj.github.io/slwidgets/custom-packs/).

## Compatibility

Works alongside common UI overhauls. Mods that heavily alter `hudmenu.gfx`/`hudmenu.swf` can stop the icons from drawing. More fixes on the [Troubleshooting](https://crajjjj.github.io/slwidgets/troubleshooting/) page.

## Documentation

| Page | What's there |
|------|--------------|
| [Getting Started](https://crajjjj.github.io/slwidgets/getting-started/) | Install & first-time setup |
| [Supported Mods](https://crajjjj.github.io/slwidgets/supported-mods/) | Every integration + requirements |
| [Icon Gallery](https://crajjjj.github.io/slwidgets/icons/) | Preview of every icon |
| [Custom Icon Packs](https://crajjjj.github.io/slwidgets/custom-packs/) | Alternative icon styles |
| [NPC Tracking](https://crajjjj.github.io/slwidgets/npc-tracking/) | Tracking up to 8 NPCs |
| [SKSE Menu](https://crajjjj.github.io/slwidgets/position-editor/) | Every setting |
| [MCM Reference](https://crajjjj.github.io/slwidgets/mcm-reference/) | What the MCM shows |
| [Customization](https://crajjjj.github.io/slwidgets/customization/) | Make your own icons |
| [Troubleshooting](https://crajjjj.github.io/slwidgets/troubleshooting/) | Logs, fixes, common issues |
