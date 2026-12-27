# MCM Reference

Since 3.3 the SL Widgets MCM only shows: whether the mod is enabled, whether its settings can be reached, and which supported mods were found. Every setting is in the [SKSE Menu](position-editor.md), section **SL Widgets**.

---

## General

| Line | Shows |
|------|-------|
| **SL Widgets** | **Enabled** or **Disabled**. The mod switches itself on the first time it runs, a few seconds into the game; switch it off or on with **Mod enabled** on the SKSE menu's [General](position-editor.md#general) page |
| **SKSE menu** | **OK** when SKSE Menu Framework and `SLWidgetsMenu.dll` are both loaded and the pages are up; otherwise which one is missing, or that the framework is too old (3.8 or newer is needed). Without the pages nothing in SL Widgets can be changed in game |
| **Settings: SKSE menu, section SL Widgets** | Where the settings are |

---

## Maintenance

The version number heads the page, then the dependency check: **OK** or **Not Found** for every plugin SL Widgets looks for, grouped as on the [Supported Mods](supported-mods.md) page.

| Group | Plugins |
|-------|---------|
| Main | Status bars ready (iWant Widgets found), status bar engine (`SLWidgetsMenu.dll`), SexLab Aroused, Apropos2, Fill Her Up, MME, MAL, SexLab Parasites |
| Pregnancy | the nine pregnancy mods |
| Needs | PAF, MiniNeeds, AlivePeeing, Private Needs |
| Defeat | SexLab Defeat, SLO VE |
| Survival | SunHelm, Survival Mode, Survival Mode Improved, SunHelm Diseases, iNeed, Realistic Needs and Diseases, Frostfall, Bathing in Skyrim, Dirt and Blood, Wet Function Redux, WetFunction NG, Just Blood, SPH, YPS Immersive Fashion, Stress and Fear, Advanced Nudity Detection, Blade and Blunt, Combat Wound, SexLab Survival |

The **Reset modules** and **Add icon placeholder** buttons moved to the SKSE menu's [General](position-editor.md#general) page in 3.3.
