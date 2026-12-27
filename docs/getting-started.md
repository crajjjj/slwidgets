# Getting Started

## Hard requirements

These must be installed and working before SL Widgets will function at all.

| Mod | Notes |
|-----|-------|
| **iWant Widgets** | Draws the icons, the meters and the NPC name labels. Optionally replaceable by the [Prisma renderer](prisma.md) |
| **PapyrusUtil** | Used for preset save/load (JSON) |
| **SKSE** and **Address Library** | For the plugins above and for `SLWidgetsMenu.dll`, which ships with SL Widgets and runs its status bars |
| **SkyUI** | Required for the MCM, which shows the state and the dependency check |
| **SKSE Menu Framework** | 3.8 or newer. Every setting is in its menu, enabling the mod included: see [SKSE Menu](position-editor.md) |

!!! note "iWant Status Bars"
    Not needed since 4.0.0: SL Widgets has status bars of its own. Keep it if another mod uses it; the two work side by side. Updating from 3.x? See [below](#updating-from-3x).

!!! note "Skyrim LE"
    Not supported since 4.0.0, because the status bars run in an SKSE plugin for SE and AE. The last version for LE is 3.4.7.

---

## Installation

1. Install all hard requirements first.
2. Install SL Widgets via your mod manager. The installer asks which icon style you want: the ring set, the classic icons or the diamond badges (see [Icon styles](customization.md#icon-styles)); reinstall to switch.
3. The ESP is **ESL-flagged** — it will not consume a load order slot on SE.
4. Launch the game, open the SKSE Menu Framework menu with its hotkey, and pick the **SL Widgets** section.

That's it. SL Widgets auto-detects which of your installed mods are present and activates only the relevant icon sets.

---

## Updating from 3.x

SL Widgets 3.x put its icons into iWant Status Bars. 4.0.0 has bars of its own and moves your layout over by itself:

1. Keep iWant Status Bars installed for the first load after the update.
2. Load your save and wait about half a minute. The bars take the places, sizes, shapes, hotkeys and icon order you had in iWant Status Bars, and SL Widgets' icons leave it.
3. Save. If no other mod uses iWant Status Bars, you can remove it now.

If you removed it before the update, the bars start at their default places: set them on the [Positions](position-editor.md#positions) page, or load a settings preset that holds a layout.

!!! note "Another mod still uses iWant Status Bars"
    Its icons stay where they were, which is now also where SL Widgets' bars are. Move one of the two, on the Positions page or in iWant Status Bars' own MCM.

---

## First-time setup

### 1. Confirm mod detection

Open MCM → **SL Widgets** → **Maintenance** page. The dependency checklist shows every supported plugin and whether it was found. If an expected mod shows "Not Found", verify its ESP/ESM name matches what SL Widgets expects (see [Supported Mods](supported-mods.md)).

### 2. Configure icon placement

Move and resize the bars, reorder their icons or move an icon to another bar on the SKSE menu's [Positions](position-editor.md#positions) page. The icons move on the HUD as you change it.

### 3. Let it switch itself on

The mod switches itself on the first time it runs, on a new game or when it is added to a save, a few seconds after the HUD is up, with the shipped Default settings preset. Icons appear after the next update tick (default: 5 seconds); the MCM's General page shows **Enabled** from then on. To switch it off or on later, use **Mod enabled** on the SKSE menu's [General](position-editor.md#general) page.

### 4. Set up NPC tracking (optional)

If you want to track NPCs, set a **Pick Hotkey** on the SKSE menu's [NPC Tracking](position-editor.md#npc-tracking) page, then aim at any NPC in-game and press it. See [NPC Tracking](npc-tracking.md) for the full guide.

---

## Soft dependencies

None of these are required. SL Widgets detects them at runtime and silently skips any that are absent.

- SexLab Aroused SE (any version including SLAX / SLAM)
- Apropos2 SE
- Fill Her Up (Baka)
- Milk Mod Economy (MME)
- Soul Gem Oven 4 (SGO4)
- Mammaries And Lactation (MAL) 2.0.0+
- HentaiPregnancy
- BeeingFemale
- EggFactory
- EstrusChaurus / EstrusSpider / EstrusDwemer, or Estrus Unified
- Fertility Mode 3
- Curse of Life
- OMania (milk, pregnancy)
- SexLab-Parasites
- PAF / MiniNeeds / AlivePeeing SE / Private Needs - Orgasm
- SLDefeat
- SLO VE (a willpower bar)
- SunHelm Survival and SunHelm Diseases
- Survival Mode (Creation Club), stock or Survival Mode Improved
- iNeed 1.95
- Realistic Needs and Diseases
- Frostfall 3.4+
- Bathing in Skyrim Renewed 2.7+
- Dirt and Blood - Dynamic Visual Effects 2.2+
- Wet Function Redux or WetFunction NG
- SPH - Skyrim Pubic Hair 2.0+
- YPS Immersive Fashion 6.9.2 (hair)
- Stress and Fear
- Advanced Nudity Detection 4.1.5 or newer (modesty)
- Blade and Blunt 4.0+
- Just Blood - Dirt and Blood Lite
- Combat Wound (with SlaveTats and Fade Tattoos)
- SexLab Survival (cum addiction)

See [Supported Mods](supported-mods.md) for exactly what each one contributes.

---

## Incompatible mods

- Mods that replace `hudmenu.gfx` / `hudmenu.swf` directly (without a merge) can prevent iWant Widgets images from rendering. If your icons disappear entirely after installing another UI mod, check for `hudmenu.swf` conflicts. The [Prisma renderer](prisma.md) sidesteps this class of conflict entirely, since it does not draw through Flash.
- Tested compatible with Tsukiro, D&DDC, Licentia, Nefaram, Masterstroke, and similar curated lists.
