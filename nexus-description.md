Adult-mod status icons and meters on Skyrim's HUD (arousal, pregnancy, milk, cum, wear & tear, needs and more), for the player [b]and up to 8 NPCs[/b].

210+ icons. Configured in game through the SKSE Menu Framework menu; the MCM shows the state.

[url=https://crajjjj.github.io/slwidgets/]📖 SLWidgets Wiki — full docs with icon previews[/url]

[size=5][b]✨ Features[/b][/size]
[list]
[*][b]Two icon mechanics[/b]: 9-stage gauges that fill with a mod's value (arousal, milk, cum, wear & tear, needs) and condition toggles that pop in/out (pregnancy, parasites, defeat). [url=https://crajjjj.github.io/slwidgets/icons/]See every icon →[/url]
[*][b]NPC tracking[/b]: watch up to 8 NPCs alongside the player: aim at an NPC, press a hotkey, and they get their own icon set and a floating name label. [url=https://crajjjj.github.io/slwidgets/npc-tracking/]How it works →[/url]
[*][b]Broad mod support[/b]: SexLab Aroused, Apropos2, Fill Her Up, MME / SGO4 / MAL, the major pregnancy frameworks, and more. [url=https://crajjjj.github.io/slwidgets/supported-mods/]Full list →[/url]
[*][b]Meters[/b]: SLO VE willpower, arousal, the Fill Her Up pools, Apropos2 wear & tear and milk (4.0.2) as one stack at the right edge of the screen, in eight styles since 4.0 (bars, segmented, tubes, rings, plain numbers and more, lying or upright), always shown or fading in when a value changes; each meter is switched on in the SKSE menu. [url=https://crajjjj.github.io/slwidgets/supported-mods/#meter-stack]How they work →[/url]
[*][b]Survival and body status[/b] (3.0): SunHelm food, thirst, cold and fatigue, or Survival Mode hunger, cold and exhaustion (stock or Survival Mode Improved, 3.4.1), or iNeed, Realistic Needs and Diseases and Frostfall (4.0.4); Bathing in Skyrim Renewed dirtiness and Wet Function (Redux or NG) wetness; Dirt and Blood dirt and blood or Just Blood bloodstains (3.4.1); SPH or YPS Immersive Fashion pubic and armpit hair, YPS head hair length (4.0.6); BeeingFemale baby health; Stress and Fear; Advanced Nudity Detection modesty (4.0.6); Blade and Blunt injuries; Combat Wound wounds (3.4.1); diseases (SunHelm Diseases stages); carried weight (4.0); SexLab Survival cum craving (4.0.5). [url=https://crajjjj.github.io/slwidgets/supported-mods/#survival-hygiene-and-health-300]Details →[/url]
[*][b]Three icon styles[/b]: the ring set (3.0), every icon in the same style, white to red as a value worsens; the [b]Classic icons[/b] from before 3.0, now for every set; or the [b]Diamond icons[/b] (3.4.5), each a badge on a diamond. Pick one in the installer. [url=https://crajjjj.github.io/slwidgets/customization/#icon-styles]See the sets →[/url]
[*][b]Custom icon packs[/b]: restyle any icon set; grab one from the download section. [url=https://crajjjj.github.io/slwidgets/custom-packs/]Preview packs →[/url]
[*][b]SKSE menu[/b] (3.1, 3.2): icon switches, positions and presets in the SKSE Menu Framework menu; icons move on the HUD as you change them. [url=https://crajjjj.github.io/slwidgets/position-editor/]How it works →[/url]
[*][b]Settings presets[/b]: save and load your switches and layout, handy for new saves
[/list]

[size=5][b]⚙️ Installation[/b][/size]
[list]
[*]Install with any mod manager. The plugin is ESPFE (ESL-flagged).
[*][b]Updating from 3.x:[/b] keep iWant Status Bars installed for the first load, so your bar layout moves over, then save. After that SL Widgets no longer needs it
[*](Optional) Choose which icons are shown, and where, in the SKSE Menu Framework menu, section SL Widgets
[*](Optional) Save / load your SLWidgets settings on its Presets page, useful for new saves
[*](Optional) Pick the Classic icons (the icons from before 3.0, now for every set) or the Diamond icons in the installer, or install a custom icon pack from the download section (DDS textures only)
[/list]
[i]Step-by-step guide: [url=https://crajjjj.github.io/slwidgets/getting-started/]Getting Started →[/url][/i]

[b]Notes:[/b]
[list]
[*]Do not install both the ESL and ESP versions of iWant Widgets at once: they overlap and conflict
[*]Skyrim LE is not supported since 4.0 (the status bars run in an SKSE plugin for SE and AE); 3.4.7 is the last version for it
[/list]

[size=5][b]🖱️ Setup[/b][/size]

[b]Step 1: let it switch itself on[/b]
The mod switches itself on the first time it runs (a new game, or the mod added to a save), a few seconds into the game, with the Default settings preset. The SLWidgets MCM's General page shows [b]Enabled[/b] from then on, and says so if SKSE Menu Framework is missing. To switch it off or on later: the SKSE Menu Framework menu (its hotkey) → section [b]SL Widgets[/b] → [b]General[/b] → [b]Mod enabled[/b].

[b]Step 2: place the icons[/b]
The [b]Positions[/b] page moves and resizes the bars, reorders their icons and moves icons between bars while you watch the HUD.

[i]Every setting explained: [url=https://crajjjj.github.io/slwidgets/position-editor/]SKSE Menu →[/url][/i]

[size=5][b]📦 Requirements[/b][/size]

[b]Hard requirements[/b]
[list]
[*]iWant Widgets
[*]PapyrusUtil
[*]SKSE, SkyUI & Address Library for SKSE Plugins
[*]SKSE Menu Framework 3.8+ (every setting is in its menu)
[/list]

[b]Soft dependencies[/b] — install only the ones you use
[list]
[*]SexLab Aroused SE (any version, including SLAX)
[*]Apropos2 SE (ESL/ESP)
[*]Fill Her Up — Baka Edition 1.90+
[*]Milk Mod Economy
[*]Mammaries And Lactation (MAL) 2.0.0+
[*]SGO4 IF 1.12+ (merged builds only — the old base-mod layout is not supported)
[*]SexLab Parasites
[*]Fertility Mode v3 Fixes and Tweaks / FM Reloaded
[*]HentaiPregnancy
[*]BeeingFemale
[*]Egg Factory 3.0+
[*]EstrusChaurus / EstrusSpider / EstrusDwemer / Estrus Unified
[*]PAF
[*]MiniNeeds
[*]Alive Peeing SSE
[*]Private Needs - Orgasm
[*]SLDefeat
[*]Curse of Life (1.13.2+)
[*]OMania 4.0.3+ (milk and pregnancy)
[*]SLO VE 0.7.2+ (willpower shown as a bar with a brain icon, player only)
[*]SunHelm Survival and SunHelm Diseases
[*]Survival Mode (Creation Club), stock or Survival Mode Improved
[*]iNeed 1.95
[*]Realistic Needs and Diseases
[*]Frostfall 3.4+
[*]Bathing in Skyrim Renewed 2.7+
[*]Dirt and Blood - Dynamic Visual Effects 2.2+
[*]Wet Function Redux or WetFunction NG
[*]SPH - Skyrim Pubic Hair 2.0+
[*]Stress and Fear
[*]Advanced Nudity Detection (modesty)
[*]Blade and Blunt 4.0+
[*]Just Blood - Dirt and Blood Lite
[*]Combat Wound (with SlaveTats and Fade Tattoos)
[*]SexLab Survival (cum addiction)
[*]YPS Immersive Fashion (hair)
[/list]
[i]Which icons each mod adds: [url=https://crajjjj.github.io/slwidgets/supported-mods/]Supported Mods →[/url][/i]

[size=5][b]🔧 Troubleshooting[/b][/size]
[list]
[*]Check console messages and Papyrus logs
[*]Make sure only one iWidgets.esp is loaded
[*]Check the MCM Maintenance page for dependency status
[*]Toggle the mod off / on on the SKSE menu's General page
[*]Two sets of icons in one place? Another mod still uses iWant Status Bars: move one of the two
[*][b]NPC labels missing?[/b] Confirm the pick hotkey is bound, the NPC is loaded (same cell), and the mod is enabled
[*][b]NPC icons in the player's bar?[/b] Press [b]Reset NPC layout[/b] once on the SKSE menu's Positions page
[/list]
[i]More fixes and log locations: [url=https://crajjjj.github.io/slwidgets/troubleshooting/]Troubleshooting →[/url][/i]

[size=5][b]🎨 Custom Icons[/b][/size]

Want ready-made styles? Grab a pack from the download section — [url=https://crajjjj.github.io/slwidgets/custom-packs/]preview them on the wiki[/url]. To make your own, place icons in [font=Courier New]\Interface\exported\widgets\iwant\widgets\library[/font] following the existing naming convention. Format: [b].dds[/b], 100×100 px, BC3 compression, no mipmaps (GIMP can export this). [url=https://crajjjj.github.io/slwidgets/customization/]Full guide →[/url]

[i]Thanks to all contributors.[/i]
