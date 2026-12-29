# SKSE Menu

Since 3.3 every SL Widgets setting lives in the [SKSE Menu Framework](https://www.nexusmods.com/skyrimspecialedition/mods/120352) menu, section **SL Widgets**, and applies while the menu is open, with the game in view. The [MCM](mcm-reference.md) only shows whether the mod is enabled and which supported mods were found.

---

## Requirements

- **SKSE Menu Framework 3.8 or newer: required for every setting.** SL Widgets switches itself on the first time it runs a few seconds into the game, so the icons come without it, but without the framework nothing can be set up or switched off in game; the MCM's General page says so.
- `SLWidgetsMenu.dll` ships in the SL Widgets archive under `SKSE/Plugins`. It draws the pages and, since 4.0.0, runs the status bars, so without it there are no icons. It needs Address Library for SKSE Plugins.

---

## Opening it

1. Load a game.
2. Open the SKSE Menu Framework menu with its hotkey.
3. Pick the **SL Widgets** section, then a page: **General**, **Toggles**, **Meters**, **NPC Tracking**, **Positions** or **Presets**.

The game freezes while the menu is open, but the widgets keep updating, so a change shows on the real icons at once. Move the framework's panel aside if it covers what you are placing. Hover a setting for what it does.

---

## General

| Setting | Default | Description |
|---------|---------|-------------|
| **Mod enabled** | On (set by the mod itself the first time it runs) | Starts or stops SL Widgets. Stopping removes every icon and stops the update script; starting loads the icons switched on. On its first run the mod switches itself on once its status bars are up, and the switch waits for the same moment (a few seconds after a load) |
| **Update interval** | 5 | Seconds between status checks (1-60). Changes that SLA, Fill Her Up or Apropos2 SE 1.0020+ report (see [Supported Mods](supported-mods.md)) are checked within a second or two whatever the interval |
| **Color Preset** | Default | The icon colour scheme: the `.json` files in `SKSE/Plugins/SlWidgets/IconPresets/` (see [Color presets](customization.md#color-presets)) |

**Maintenance:**

| Button | Description |
|--------|-------------|
| **Reset modules** | Rechecks every supported mod and sets the modules up again. Use it after installing or removing a supported mod mid-session. Available while the mod is enabled |
| **Add icon placeholder** | Puts an invisible icon into the next free place of a player bar. It holds that place, so icons that come and go use the next free one or the next bar. Move it like any icon on the [Positions](#positions) page. Since 4.0.0 placeholders stay in the save |
| **Remove icon placeholders** | *Since 4.0.0.* Removes all of them and frees their places |

---

## Toggles

*Since 3.2.* The player's icon switches, grouped by mod. A switch whose mod is not installed is greyed out and marked *(not installed)*. A switch applies within a second or two: the icon appears or goes while the menu is still open. The labels come from SL Widgets' own translation files, in the game's language.

*Since 4.0.7.* Beside each switch the page names the mod that icon reads on your install, and what that mod reports for your character right now: a percent where the mod has one, otherwise the icon's stage (`stage 3/8`), a count or a word. Where several mods can feed one icon you see which one does (`Bathing in Skyrim + Dirt and Blood`, or the one needs mod that runs your hunger). It is read when the page opens and a few seconds after a click; **Refresh** reads it again. The switches of tracked NPCs have no such notes.

### Stage icon groups

| Switch | Requires | Description |
|--------|----------|-------------|
| **Arousal Icon Enabled** | `SexLabAroused.esm` | Heart icon tracking arousal (9 stages) |
| **Exposure Icon Enabled** | `SexLabAroused.esm` | Eye icon tracking exposure/nudity (9 stages) |
| **W&T Icon Enabled** | `Apropos2.esp` | Three icons for vaginal, anal, and oral wear & tear (9 stages each) |
| **FHU Total Icon Enabled** | `sr_FillHerUp.esp` | Combined cum pool (9 stages) |
| **FHU Vaginal Pool Icon Enabled** | `sr_FillHerUp.esp` | Vaginal cum pool (9 stages) |
| **FHU Anal Pool Icon Enabled** | `sr_FillHerUp.esp` | Anal cum pool (9 stages) |
| **FHU Oral Pool Icon Enabled** | `sr_FillHerUp.esp` | Oral cum pool (9 stages) |
| **Milk Icon Enabled** | MME, SGO4, MAL, or OMania | Milk level (9 stages) |
| **MME Lactacid Icon Enabled** | `MilkModNEW.esp` | Lactacid level (9 stages) |
| **Pee Icon Enabled** | PAF, MiniNeeds, AlivePeeing, or Private Needs | Bladder fill (5 stages) |
| **Poop Icon Enabled** | PAF, MiniNeeds, or Private Needs | Bowel fill (5 stages) |
| **Food / Thirst / Fatigue Icon Enabled** | SunHelm, Survival Mode (no thirst), iNeed, or Realistic Needs and Diseases | Survival needs (9 stages each, player only) |
| **Cold Icon Enabled** | SunHelm, Survival Mode, or Frostfall | Cold (9 stages, player only) |
| **Dirtiness Icon Enabled** | `Bathing in Skyrim.esp` (Renewed) | Dirt percentage (9 stages), also per NPC slot |
| **Wetness Icon Enabled** | `WetFunctionNG.esp`, `WetFunction.esp`, or `Frostfall.esp` (player only) | Wetness (9 stages), also per NPC slot |
| **Pubic / Armpit Hair Icon Enabled** | `SPH - Skyrim Pubic Hair.esp` or `yps-ImmersivePiercing.esp` | Body hair length (6 / 7 stages, player only) |
| **Hair Length Icon Enabled** | `yps-ImmersivePiercing.esp`, its hair control switched on | Head hair length (9 stages, player only) |
| **Baby Health Icon Enabled** | `BeeingFemale.esm` | Unborn health while pregnant (9 stages), also per NPC slot |
| **Stress / Fear Icon Enabled** | `Stress and Fear.esp` | Stress (9 stages) and phobia count (player only) |
| **Modesty Icon Enabled** | `Advanced Nudity Detection.esp`, **Use Dynamic Modesty** on in its menu | Immodesty rank: one icon (8 stages) with strict rules, one each for top and bottom (5 stages) without (player only) |
| **Injuries Icon Enabled** | `BladeAndBlunt.esp` | Injury severity (4 stages, player only) |
| **Diseases Icon Enabled** | none (SunHelm Diseases, Realistic Needs and Diseases, or iNeed for stages 2 and 3) | Worst disease stage, shown only while a disease is held (player only) |
| **Encumbered Icon Enabled** | none | Carried weight, shown only from 90% of the limit on (player only) |
| **Cum Craving Icon Enabled** | `SL Survival.esp`, its cum addiction switched on | Cum hunger (4 stages) with the addiction level as dots, shown only while addicted and not satisfied (player only) |

### Toggle icon groups

| Switch | Requires | Description |
|--------|----------|-------------|
| **Parasites Icons Enabled** | `SexLab-Parasites.esp` | Spider egg and chaurus worm infection indicators |
| **Pregnancy Icons Enabled** | Any pregnancy mod | Full set of pregnancy state icons for all detected pregnancy mods |
| **Defeat Icon Enabled** | `SexLabDefeat.esp` | Weakened/raped state indicator (player only) |

### Single icons

*Since 4.0.3.* Three switches stand for several icons. Each of those icons has its own switch right below, so you can keep the group and drop the icons you do not want. They are greyed out while the group itself is off.

| Group | Its icons |
|-------|-----------|
| **W&T Icon Enabled** | Vaginal, anal, oral |
| **Parasites Icons Enabled** | Spider eggs, chaurus worm, vaginal chaurus worm |
| **Pregnancy Icons Enabled** | Pregnant, 1st / 2nd / 3rd trimester, cum inside, ovulation, fetus, eggs, spider eggs, chaurus eggs, dwemer spheres, soul gems |

Hover over a switch to see which mods show that icon.

The section **Icons of all tracked NPCs** at the end of the page has the same switches for the NPCs you track: one set for all of them, apart from the player's. Which groups an NPC shows at all is set for each NPC on the [NPC Tracking](npc-tracking.md) page.

---

## Meters

Bars rather than status icons: one stack of iWant Widgets meters, for the player only, each with an icon beside it. See [Supported Mods](supported-mods.md#meter-stack). The stack's place and size are on the [Positions](#positions) page.

| Setting | Default | Description |
|---------|---------|-------------|
| **Meter Style** | Standard bars | How the whole stack is drawn, see below. After a change all meters show for half a minute once the menu closes |
| **Upright Bars** | Off | Stands the bars up side by side, see below. Greyed out for tubes, rings and numbers |
| **Always Show Meters** | Off | On: every meter stays on screen. Off: a meter appears when its value moves by 5 points or more, or its icon changes stage, and fades out again after the time below. The willpower meter keeps its own rule either way: up during a scene, while willpower is below 100 |
| **Fade Out After** | 10 | Seconds a meter stays up after a change (2-120). Greyed out while meters are always shown |

*Since 4.0.* Besides the standard bars there are seven more styles:

![Slim, segmented, labeled and panel bars, upright tubes, rings and numbers](assets/meter-styles.png)

Bars, rings and numbers stack from top to bottom; tubes stand side by side. Rings fill in steps of 5%. Labeled bars have the meter's name and number above them, and when a value drops, a pale trail marks for a moment where it was. Panel bars stand in a dark box with the name and percentage; the tip of the bar turns yellow from 25%, orange from 50% and red from 75%, and from 90% on the frame flashes at every change. For willpower it is the other way round: red means it is nearly gone. The names on both are in English. The icon of a custom pack shows beside the bars and the numbers.

Tubes and rings show the value right around the icon, so with the ring and diamond icons, which have a frame already, they use plain symbols of their own. With the **Classic icons** they show the same icons as the status bars, stage by stage (since 4.0.1):

![The same styles with the Classic icons](assets/meter-styles-classic.png)

**Upright Bars** turns any of the bar styles, the standard one too: the bars stand side by side, fill from the bottom and have their icons under them. Names and numbers then read from bottom to top. An upright stack is taller, so if its icons leave the screen, move it up on the [Positions](#positions) page.

![The five bar styles standing upright](assets/meter-styles-upright.png)

One switch per meter, grouped by mod, in the order they stack; a switch is greyed out while its mod is not installed. All are off by default:

| Switch | Requires | Description |
|--------|----------|-------------|
| **Willpower Meter Enabled** | `SLOVE.esp` | SLO VE willpower, during a scene: see [Supported Mods](supported-mods.md#slo-ve-willpower-bar) |
| **Arousal Meter Enabled** | `SexLabAroused.esm` | SexLab Aroused arousal |
| **FHU Total / Vaginal Pool / Anal Pool / Oral Pool Meter Enabled** | `sr_FillHerUp.esp` | Fill Her Up pools |
| **Vaginal / Anal / Oral W&T Meter Enabled** | `Apropos2.esp` | Apropos2 wear and tear |
| **Milk Meter Enabled** | MME, SGO4, MAL, or OMania | How full of milk the player is, like the milk icon (since 4.0.2) |

A change rebuilds the stack within a second or two, and it then shows whole for half a minute so you can see where it sits.

---

## NPC Tracking

How tracking works is on the [NPC Tracking](npc-tracking.md) page.

| Setting | Default | Description |
|---------|---------|-------------|
| **Pick Hotkey** | none | **Set**, then press a key: aiming at an NPC and pressing it tracks that NPC in a free slot, pressing it on a tracked NPC stops. **Clear** removes the key. Escape closes the menu rather than becoming the key |
| **Font** | Default (Everywhere) | Font of the name labels; changing it recreates them |
| **Size** | 24 | Text height of the labels (10-60); changing it recreates them |
| **Label Color** | White | Colour of the labels, applied as you pick it |

Per slot (NPC 1 to 8, named after the actor tracked there; greyed out while the slot is empty):

| Setting | Description |
|---------|-------------|
| **Clear Slot** | Stops tracking that NPC: its icons and label go |
| Icon switches | Arousal, Exposure, W&T, FHU total / vaginal / anal / oral, Milk, Lactacid, Parasites, Pregnancy, Dirtiness, Wetness, Baby health, Blood, Wounds. Independent of the player's switches |
| **Label Offset X / Y** | Nudge the label (±200) from its place above the slot's bar |
| **Custom label** | Shown in place of the actor's name; empty uses the name. Applied on Enter or when you leave the field |

---

## Positions

| Group | Sliders | Applies |
|-------|---------|---------|
| Icon spacing | Spacing % (80-300), **iWant default** | when you release the slider |
| Bar 0 to Bar 3 | X, Y, Size, Orientation (ten shapes) | X and Y follow the slider as you drag; size and orientation when you release it |
| NPC slots | X, Y, Spacing | when you release the slider; all rows and their name labels move as one cluster |
| Meter stack | X, Y, Scale | when you release the slider; the stack rebuilds a moment later and shows itself for 30 seconds |

**Reset NPC layout** puts the cluster back in its default corner (1100, 600) with spacing 105 and clears the per-slot label offsets. Positions need the status bars to be up (a few seconds after a load).

What a change writes:

- **Icon spacing** (*since 3.4.1*) is how far a line bar (left, right, up, down) puts each icon from the one before, in % of the icon size. The default is 150, which leaves a gap of about half an icon; 100 puts the icons edge to edge. It is one value for all bars, the NPC bars included. Circles and half circles keep their shape. **iWant default** puts back 150.
- **Bars 0 to 3** are the player's bars. Since 4.0.0 they are SL Widgets' own and hold only its icons.
- **The NPC cluster** writes the anchor of the [NPC Tracking](npc-tracking.md#bar-layout) cluster and its spacing.
- **The meter stack** writes the stack's center and size.

Values are in the game's 1280 × 720 HUD units (see [Screen coordinates](customization.md#screen-coordinates)).

### Icons in the bars

*Since 3.3.* Under each player bar, **Icons** lists the icons it holds, in the order the bar draws them. **^** and **v** move an icon one place along its bar; **to 0** ... **to 3** move it to the first free place of another player bar (greyed out while that bar is full, ten icons).

Since 4.0.0 a move is remembered in the save: the icon goes back to its place after a load, a preset, or when it comes and goes with its state (pregnancy, diseases, injuries). While such an icon is away, its place stays free for it as long as there is any other.

---

## Presets

*Since 3.2.* The [settings presets](customization.md#settings-presets): the list, with the active one marked; **Load** the one picked; **Save over** it (after a confirmation); or save the current settings under a new name with **Save as new**. A preset holds the icon switches, the meters, the NPC slot switches and, since 3.2, the layout: the player bars, the NPC cluster and the meter stack (since 3.4.1 the icon spacing too; an older preset leaves the spacing as it is).

Loading a preset reloads every icon, which takes a second or two.

---

## Notes

- Everything the pages change lives in the save.
- Each page has a status line with **Refresh**, which reads the values again after a change on another page.
- A bar iWant has hidden is marked *(hidden by iWant right now)*; it takes a move all the same.
- The pages and the scripts must come from the same SL Widgets release: an older `slw_bridge.pex` under a newer DLL shows a message on the page instead of the settings.
- On the title screen, with no game loaded, the pages say SL Widgets is not running.
