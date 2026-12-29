# SL Widgets — Project Notes for Claude

## Git Commits
Do **not** include `Co-Authored-By` trailer in commit messages.

## Project Type
Skyrim SE mod. Scripts are written in **Papyrus** (`.psc`), compiled to `.pex`.

## Build

Papyrus is compiled with Pyro from the repo root; the game must not be
running when the output is deployed:

```sh
# pyro.exe comes with the VSCode papyrus-lang extension
# (%USERPROFILE%\.vscode\extensions\joelday.papyrus-lang-vscode-*\pyro\pyro.exe)
pyro.exe -i skyrimse.ppj --game-path "C:\SteamLibrary\steamapps\common\Skyrim Special Edition"
# Sources: Source/Scripts/*.psc -> Scripts/*.pex; also rewrites Build/SLWidgets.zip
```

The SKSE menu DLL is a separate build (see "SKSE menu plugin" below); run it
before Pyro for a release, since the zip packs the DLL.

### Import order matters (and `skyrimse.ppj` is gitignored)

The ppj holds machine-absolute paths so it is not in the repo — which means
import-order constraints live only here. When two dependency folders ship the
same script name, the FIRST import wins, and compiling against the wrong copy
produces a `.pex` that mismatches at runtime with no compile-time warning:

- **`_JSW_BB_Storage`**: `fmPlus` declares `SpermCount` as `int[]`, while every
  real Fertility Mode variant (3.0.1 and Reloaded) ships `float[]`. A Fertility
  Mode source folder must be imported BEFORE `fmPlus`, or `hasFMSperm()` throws
  "Mismatched types" on every widget update for FM3 users.
- **BeeingFemale NG**: the ppj imports the BF NG repo's `dist\Core\source\scripts`
  (live, not a release extract), and `slw_interface_bf` compiles against its
  `FWController`, which pulls `FWSystem`. Since BF 3.6 that references
  `SexlabRegistry` (SexLab P+), so a P+ `Source\Scripts` folder must be
  imported AFTER classic SexLab (classic keeps winning the shared script
  names, as before); without it Pyro fails with "variable SexLabRegistry is
  undefined" in FWSystem.psc (3.4.5 build). Since BF 3.6.10 its
  `FWPCBirth` names `PCB_Controller`, a hand-written header in
  `build\PCBirth 1.0\Scripts\Source` (the BF ppj imports the same folder);
  without it Pyro fails with "unknown type pcb_controller" (3.4.7 build).

### Release archive (3.4.0+: one FOMOD)

`python build_release.py` turns Pyro's `Build/SLWidgets.zip` (the whole mod as
a flat tree; run the plugin build first, since the zip packs the DLL) into
`Build/SLWidgets <version>.zip`, a FOMOD whose one choice is the icon style:
`00 Core` (everything but the icon library and the Default / HideEmpty
presets), `01 Ring Icons`, `02 Classic Icons` (`art/classic/library` +
`art/classic/presets` + `IconStyle.json`) and, since 3.4.5, `03 Diamond Icons` (`art/diamond`,
the same layout; `build_release.ALT_STYLES` lists the non-ring styles). The
installer XML and the preview images live in `fomod/` (`build_icons.py
--sheet` draws the images; the packager stamps the version into `info.xml`,
the tracked file included). Every option installs a COMPLETE library, so the
packager refuses a style library that does not mirror the ring one file for
file, and a `ModuleConfig.xml` that offers a folder it did not write. It also
checks the DLL version, every DDS header and the translation files. The user
asked for the FOMOD on 2026-10-27 (having turned one down for 3.0.0); until
3.3.0 the classic icons were a separate overlay zip.
### Icons (3.0.0+)

`python build_icons.py` (Pillow 11.2+ and resvg-py) draws every set under
`Interface/.../library/` from `art/ring/glyphs/*.svg` and writes the shipped
`Default.json` / `HideEmpty.json` colour presets from its ramp (palette A since
3.4.0: white -> ice blue -> violet -> magenta -> red, chosen to stand apart from
the gold-to-red and green-to-red ramps other HUD widget mods use; `CLASSIC_RAMP` is the 3.0 gold ramp,
kept for the classic pack; milk and lactacid keep one colour). Icons stay
white-on-transparent: every colour is an iWant per-stage tint, so a style is
art plus a colour preset. The classic art lives in `art/classic/library` with
its presets in `art/classic/presets`; the sets new in 3.0.0 get their classic
art from the same script, drawn in the classic look (`build(..., classic=True)`:
no ring, a big 6 px outline, bottom fill, nothing inside until it rises), so the
classic library mirrors the ring one file for file. The pubic and armpit sets
are one hand-drawn glyph per stage (`pubic-0..5`, `armpit-0..6`, and since
4.0.6 the head hair `hair-0..8` and the clothes on hangers `modesty-0..7`, `top-0..4`,
`bottom-0..4`, in
`draw_custom_glyphs.py`, weight B of the 2026-10-27 drafts, a razor on the
shaved stage): their rows carry `fills = "full"`: the glyph is drawn full and only the
ring sweeps (`build(..., glyph_frac=1.0)`; `sunhelm/cold` also has a glyph list
but keeps the bottom-up fill). `fillStageColors` in `slw_util` is the same ramp as the code default of
every 3.0.0 icon. `build_willpower_icon.py` now writes the classic brain into
`art/classic`.

The **diamond style** (3.4.5, the user's ask from a HUD screenshot of status
effects in diamonds with their values above: "this style as a third option")
is `build_diamond` in the same script, drawn for EVERY set into
`art/diamond/library` from the same glyphs: the glyph solid on a translucent
diamond plate whose edge sweeps clockwise from the top corner with the stage
(round caps, no arrowhead); toggle icons keep a full edge and fill the glyph
as the ring does (trimesters, gems); a badge (FHU vaginal / anal / oral) sits
under a smaller main glyph, centred, since a diamond has no room at a corner.
The reference's DARK plate is impossible: iWant colours a widget with Flash
`ColorTransform.rgb` (one flat colour over every opaque pixel, `setColor` in
`iWantWidgets.as`; the Prisma renderer reproduces it), so only the alpha
channel distinguishes plate from glyph and the plate is the tint at
`DIAMOND_PLATE_A` (100/255). The values above the icons were NOT built: they
would be per-icon text widgets following iWant's seats (the `_placeIdleStages`
geometry could place them) fed with percents only some modules have. The
style ships the ring's two presets as its own copy (`art/diamond/presets`).

Every `.dds` is written through `savedds.save_dxt5`, never `Image.save`:
Pillow's DDS writer puts `(width + 3) * 4` in `dwPitchOrLinearSize` and 32 in
the bit count of a FourCC pixel format, and the 3.0.0 / 3.0.1 icons, shipped
that way, drew as diagonal streaks in the Flash iWant Widgets (two user
reports). nefaram runs the Prisma renderer, which decodes DDS through WIC and
showed them fine, so a release must also be looked at with Prisma disabled.
`build_release.py` refuses to package a library with such a header;
`python savedds.py --check <folder>` lists offenders, `--fix` rewrites them.

### Registering a module script (3.0.0+)

New module scripts need an ESP edit: a script entry on the `SLWidgetsModules`
quest (0x801) with `config` -> 0x800 and `PlayerRef` -> player, and an object
property on `slw_config` (quest 0x800) pointing at 0x801. `dotnet run --project
tools/esp/SlwEsp -- SLWidgets.esp` does both for the names listed in its
`Program.cs` (add a pair there for a new module). Mutagen rewrites the file
(not byte-faithful: it recomputes the header's next FormID), which is fine for
this two-record plugin; check it afterwards (houseCARL / xEdit).

### SKSE menu plugin (`plugin\`, 3.1.0+)

`SLWidgetsMenu.dll`, pages in SKSE Menu Framework's menu (section "SL Widgets"),
and since 3.3.0 the ONLY place settings change: the MCM is read-only (the
user, 2026-10-27: "make it informational only"). It shows General (the
enabled state, whether SKSE Menu Framework and this DLL are loaded, through
`SKSE.GetPluginVersion` of `SKSEMenuFramework` / `SLWidgetsMenu`) and
Maintenance (the dependency check). The mod starts disabled
(`slw_stopped = True`) and, since 3.4.5, switches itself on ONCE per install:
`slw_config.OnInit` (a new game, or the mod added to a save; a save that has
the script never runs it again, so one switched off by hand stays off) sets
`_autoEnablePending`, and `slw_config.OnUpdate` calls
`autoEnableIfPending()`, which applies the shipped Default
settings preset (stored only, the mod still stopped) and runs the menu's
enable flow (`_editorRequestEnabled(True)`), once iWant has sent no ready
event for 5 s (`AUTO_ENABLE_SETTLE_S`, 3.4.7): the controller's
`OniWantStatusBarsReady` handler stamps `_barsReadyAt` and calls
`config.autoEnableWhenSettled()`, which pushes the single update out again.
Until 3.4.6 the switch ran on the FIRST ready event, and a new game failed
at random (reports after an SKSE Menu Framework update, which only
coincided): iWant Widgets can send its reset twice at once, so iWant Status
Bars runs two `_reset()`s side by side, each ending in a ready event, and
one that checks `barsInitialized` before the other has set it builds every
bar and icon array again. The switch then lost its icons, or the Default
preset's bar layout (`_loadLayoutSettings` skips while `isReady()` is false),
seen in nefaram's Papyrus log of 2026-12-10 (two resets at 01:00:19, the
switch at 01:00:21 while the second still ran). It hangs off the ready event
because icons registered before iWant is up are lost for the session, the
same reason the menu's switch waits for it, and `iBars` is only ever set
from that event (iWant re-sends it on every load, so a missed one costs a
load, not the install); a switch by hand clears the flag. A poll backs the
event for the first run only: `OnInit` also starts `slw_config.OnUpdate`
(10 s, 18 tries), which asks `slw_widget_controller.adoptBarsIfReady()` to
resolve the bars by form (quest 0x800 of `iWant Status Bars.esp`, ESL, the
object the event's sender is) when the event has not delivered them, since
a starved VM can process the event before this mod's `OnInit` registered
and iWant never re-sends it within a session. So SKSE Menu
Framework is required for every SETTING and for switching the mod off or
back on, but a fresh install shows its icons without it. A setting that moves leaves the MCM in the same
release ("no deferred work"). `OnConfigOpen` rebuilds `Pages` on every open,
so a changed page list needs no save migration. Pages, in menu order:

- **General / Meters / NPC Tracking** (3.3.0, `SettingsPage.cpp`): one generic
  page drawing rows the scripts describe (`slw_config.editorGeneral` /
  `editorMeters` / `editorNpc`; the row grammar is in the comment above
  `editorGeneral`: header, text, switch, slider, button, choice, colour,
  hotkey, text field). Every change comes back as `slw_bridge.SetSetting(key,
  value as text)` to `slw_config.editorSet`, which does what the MCM's handler
  for that option did. Work that reloads icons or resets modules (colour
  preset, Reset modules) is owed to `_updatePass` (`requestReload`,
  `requestModuleRecheck`), and so is NPC label and slot work (Clear Slot,
  font, size, offsets, custom label: the values are stored at once,
  `requestLabelRebuild` / `requestNpcRelease` owe the widget work), which
  raced the pass's own label creation. Enable/disable runs the MCM's flows
  (`_editorSetEnabled`) one at a time through `_editorRequestEnabled`, the
  latest wish winning; enabling waits for iWant (`isLoaded`), as the MCM's
  switch did, since icons registered before it are lost for the session.
  The hotkey is captured through the framework's input callback
  (`RegisterInpoutEvent`, sic): the next keyboard key down, consumed, Escape
  excluded (the framework closes on it); the capture disarms when its row
  has not been drawn for 0.5 s (the page was left) or a text field is in
  use. A text field is written on Enter, on losing focus, and when the menu
  closes or the page is left mid-edit. A choice whose current value is not
  listed sends index -1 (nothing selected). A new setting is a row in the
  page's editor function and a branch in `editorSet`; no DLL change.
- The DLL reports at each game load whether its pages registered
  (`slw_bridge.SetMenuReport` -> `slw_config.skseMenuReport`, 1 up, 2 the
  framework lacks a probed export), so the MCM's status line can say the
  framework is too old rather than OK.
- **Never hand `DispatchStaticCall` a call the VM cannot run** (4.0.7,
  `Bridge.cpp` `Refusal`). The game's dispatch looks the function up and
  uses the result unchecked (SkyrimSE.exe 1.6.1170, Address Library
  104802 + 0xAE, read from the 1.7.104 exe), so it crashes instead of
  returning false when the script has no such function, or when the script
  failed to link: the type lookup (VM vfunc 9) refuses a failed script
  once, keeps it as "linked invalid" and answers true from then on. A
  broken install (a missing or mixed `slw_*.pex`) so passed the first call
  and crashed on the next one, as in a Nexus crash log of 2026-12-29
  (`SetMenuReport`, second load of a session, DLL 4.0.2 or later). `Refusal`
  checks the type is linked valid and holds the global function first; a
  refused call is one warning in `SLWidgetsMenu.log`.

- **Toggles** (3.2.0, `TogglesPage.cpp`): the player icon switches, grouped by
  mod, greyed while the mod is not installed. The MCM's Toggles page is gone.
  Since 4.0.3 the three groups with one switch for several icons (Apropos2
  wear and tear, parasites, pregnancy) list their single icons below it, and a
  last section holds the same 18 switches once for all tracked NPCs.
  Since 4.0.7 two columns of notes sit beside each player switch (the user:
  "near the toggle - show source mod and value if possible"): the mod its
  icon reads on this install (several can feed one icon: `Bathing in Skyrim +
  Dirt and Blood`, the need mod that runs a need now) and what that mod
  reports for the player now (a percent where the mod has one, else
  `stage 3/8`, a count, or a word). They are a read of their own,
  `slw_bridge.GetToggleInfo` -> `slw_config.editorToggleInfo`
  (`v=1|i=<switch key>,<mods>,<value>`, `Toggles::kInfoVersion`), asked for
  when the page comes up, on Refresh and 3 s after a click, since it calls
  into every mod and the switch list must not wait for that. Each module
  answers for its own icons with `editorInfo(what)` returning
  `"<mods>,<value>"`, built from the getters the icons use, so a new icon
  needs a branch there and a line in `editorToggleInfo`, and no DLL change.
  The pregnancy icons answer `active` / `not active` from what the bars hold
  (`slw_bars._getIconID`), only while the group and the icon are switched on:
  up to five mods decide each, and their logic is not copied
  (`slw_module_pregnancy.editorSource` names which can, keep it in step with
  the `handle*` functions). NPC switches get no notes. Scripts older than
  the DLL have no `GetToggleInfo`: `Refusal` turns the call down, the columns
  stay empty and the switches work. The columns are placed by measuring
  (`NextColumn`: where each label ended last frame, through
  `igGetCursorPosX`), with relative `SameLine` moves only, since no ImGui
  struct may be read to compute a text width.
- **Positions** (3.1.0, `PositionsPage.cpp`): sliders for X, Y, size and
  orientation of iWant's player bars 0-3, X, Y and spacing of the NPC cluster,
  X, Y and scale of the meter stack, the NPC layout reset. The MCM's sliders for
  these are gone since 3.2.0 (iWant's own MCM still has its bar sliders). The
  user asked for exactly this and turned down a drag editor with boxes over
  the HUD (built first, then replaced): "I need just x y z and orientation.
  No boxes."
- **Icon spacing** (3.4.1, top of the Positions page, asked by a player: big
  icons left big gaps): iWant's line bars step `size * BAR_SPACING_PERCENTAGE`
  per icon, a private script `Float` (1.5), ONE value for every bar of every
  mod; circles use inline literals and cannot change. No script can reach a
  non-property variable, and SL Widgets redrawing its own bars is undone,
  since iWant runs `_drawAllBars` on every icon status change. So the DLL's
  natives `slw_bridge.GetIWantIconStep` / `SetIWantIconStep` (`Natives.cpp`,
  registered at load, framework or not) find the quest's bound
  `iWant_Status_Bars` object and read / write the variable by name; the
  scripts then `_drawAllBars`. It stays iWant's state, saved with its script
  like the bars (SL Widgets keeps no copy, nothing re-applied at load).
  Percent 80-300 (`Layout::kMin/kMaxIconSpacing`, `Natives::kMin/kMaxIconStep`,
  `slw_widget_controller.ICON_SPACING_MIN/MAX`: keep the three in step);
  layout key `sp=` (0 = out of reach: no DLL per `slw_bridge.hasNatives`, or
  an iWant build without the variable, and the page then says so); preset key
  `bars.spacing`.
- **Icon moves** (3.3.0, on the Positions page): each player bar's icons with
  ^ / v and "to bar N", the one-off moves iWant's own MCM makes
  (`editorMoveIconInBar` swaps with the next seated icon, `editorMoveIconToBar`
  takes the target's `_nextFreeBarPosition`; iWant's `_setBarIcon` clears the
  icon's old seat and sizes it to the bar). The layout string lists the icons
  through their own read, `slw_widget_controller.editorBarIcons`
  (`ic=bar,seat,id,label`, labels from iWant's public `iconLabel[]`), asked
  for only while an Icons list is open since it costs a call into iWant per
  seat; a move acts only while that id still sits in that seat, and the
  neighbour search skips the seats the list leaves out (blank / released). Moves do not stick:
  iWant re-seats an icon in the first free place whenever it is loaded again
  (switch off/on, preset, enable, state icons), and the user accepted that over
  a stored placement re-applied every pass ("its fine they don't stick").
- **Idle stages placed after a layout change** (3.4.2, a player's report: an
  "up" bar's icon came back as a line to the left after bathing). Each stage
  of an iWant icon is its own widget, `_drawBar` places only the shown one,
  and with Skip Hidden Icons on (iWant's default) a draw passes over a widget
  at alpha 0, which every stage is once faded out. So a stage shown earlier
  keeps its last place and fades in there on its next turn, in the bar's old
  place and shape. iWant's own MCM has the same gap; a game load hides it
  (iWant makes every widget again). Each update pass, before the modules set
  any stage, `_placeAfterLayoutChanges` compares one signature per bar from
  the DLL (`slw_bridge.GetIWantBarSignatures`: X, Y, shape, size, Skip Hidden,
  the seated icons, a line's step, read from iWant's private arrays) with the
  last seen (`_barSig`, kept in the save) and, for a bar that changed,
  `_placeIdleStages` puts every stage an icon does not show where iWant's
  draw would put it once shown, at alpha 0, with iWant's own geometry
  (iWantWidgets.as `drawLine` / `drawCircle` / `drawOrbit`). So it covers the
  SKSE menu, iWant's MCM, presets and icons that come and go, with no call at
  each edit. Not parked offscreen: a later fade of every stage to 0 (an
  auto-hide bar's `_hideIcon`, `_resetIconVisibility`) would then lose the
  stage offscreen. The shown stage is iWant's private `iconActiveStatus`
  (`GetIWantIconState`); both natives run on the calling VM thread, and
  `hasLayoutNatives` checks the DLL version and that they are bound (unbound,
  the stage read answers 0, a real stage). Left as iWant does it: a bar
  closing up when a shown stage turns hidden (no seat changes, so no
  signature change), and a third-party icon changing between an edit and the
  next pass.
- **Stages raised before they show** (3.4.6, reported as icons stacking on
  one another): the same draw, on every stage change. iWant draws the bars
  before it fades the new stage in, so a stage the icon showed before (at
  alpha 0 since it left) gets no seat, its neighbours close up, and it fades
  in on top of the one that took its seat, until the next change in any bar
  draws again; a bar whose last change was such a return stays that way for
  a whole tick. Nothing to do with script load (the README and the
  troubleshooting page said so until 3.4.6). `slw_base_module.setIconStatus`
  is the one way a module sets a stage: it raises the stage's widget to
  alpha 1 first (iWant's own 2.10 trick for a fresh widget, applied to every
  turn), so the draw seats it and iWant fades it from 1. The raise is
  skipped for a stage at alpha 0 and, with the 3.4.2 DLL, for the stage
  shown already (an auto-hide bar would leave it at 1). Icons of other mods,
  and iWant's own `_resetIconVisibility`, still come up on a neighbour: the
  controller listens to iWant's `iWantStatusBarsIconStatusChange` and draws
  the bars 0.3 s after the last change of a burst (`OniWantIconStatusChange`,
  one waiting thread per change, only the newest draws), by when the fade-in
  has begun under Flash and Prisma has set the alpha. Flash `drawLine` and
  Prisma's both advance the cursor only for a widget they draw (checked in
  `iWantWidgets.as` and Prisma's `index.html`).
- **Presets** (3.2.0, `PresetsPage.cpp`): the settings presets, load, save over,
  save as new.

The MCM script (`slw_menu`) keeps its two CK-filled properties; the option
variables, handlers and states of the moved pages were removed in 3.3.0 (a
removed script variable is dropped from the save with a log line). SkyUI option ids
carry their page number and the variables holding them live in the save, so
renumbering the pages made old ids match options of another page (a 3.1.0
meter id clicked the 3.2.0 NPC page): `_forgetOptionIds` resets every id on
`OnConfigOpen`. Add any new ID-based option variable to it.

A change is written into the game while the menu is open and the icons follow
(the framework freezes time, Papyrus keeps running). Build from `plugin\`:
`xmake f -m release && xmake`; after a VERSION change `xmake f -c -m release -y && xmake`, since an unchanged configure keeps the old version resource (a 3.3.0 DLL came out of a 3.4.0 tree until the packager's check caught it) (VS 2022, xmake 3.0+, the CommonLibSSE-NG
submodule at `plugin\lib\commonlibsse-ng`, shallow at v7.1.0: `git submodule
update --init --recursive`). The DLL lands in `SKSE\Plugins`, which the ppj zips
with the rest of `SKSE`, so a release build runs it before Pyro;
`build_release.py` refuses a zip without a DLL of the current version.

- **Version**: the target's `on_load` reads `slw_util.GetVersionString()`, the
  same line `build_release.py` reads. The description scope of xmake.lua cannot
  read files, hence the hook. **After a version bump run `xmake f -c -m
  release`** (the `-c` matters): the version resource is a config file xmake
  regenerates only on a clean reconfigure, so a plain rebuild, or `xmake f`
  with unchanged options, keeps the old FileVersion (3.2.0 first built as
  3.1.0.0; the packager caught it). ProductVersion stays 0.0.0.
- **Never installs**: `XSE_TES5_MODS_PATH` is set on this machine and the
  commonlib plugin rule would `xmake install` into `<mods>\SLWidgetsMenu`;
  `on_config` repoints `installdir` and an empty `on_install` replaces the
  rule's. Build with the variable cleared as well.
- **Where state lives**: nowhere new. The DLL is a view over the save. Each
  page reads ONE string through a `Bridge::Query` and writes through setters:
  - Positions reads `slw_widget_controller.editorLayout()` and writes
    `editorSetBarPos` / `editorSetBarSize` / `editorSetBarType` (iWant's setters
    + `_resizeBar` + `_drawBar`, as iWant's MCM does), `editorSetNpcGroup`
    (`setNpcGroupPos` + `_layoutNpcBars`), `editorSetNpcSpacing` and
    `editorSetMeters` (`setMetersLayout` + `_refreshSoon`). The NPC bars and the
    meter stack are never moved bar by bar: the controller re-derives them from
    their anchors.
  - Presets reads `slw_config.editorPresets()` and writes `slw_bridge.LoadPreset`
    / `SavePreset` (`requestPresetLoad` / `requestPresetSave`: owed and served
    at the top of `_updatePass`, before its iWant check, load first, so a save
    never reads a half-applied load; at once while the mod is stopped).
    `slw_config.applySettingsPreset` is the one way to load and use a preset,
    MCM included: it supersedes a load still owed (`forgetOwedPresetLoad`), and
    while the mod is stopped it only stores the values (setting modules up
    would wake a disabled mod; enabling does it). `startUpdates` drops owed
    requests a save carried over. Names are file names: the DLL takes letters,
    digits, space and `- _ ( )`, the bridge refuses path characters again.
  - Toggles reads `slw_config.editorToggles()`: the rows in MCM order, each with
    its property name, its label and help translation keys, its value and the
    MCM's greyed-out condition. `slw_config.setToggleByKey` writes one, then
    `slw_widget_controller.requestTogglePass` owes the `toggleUpdateWidgets`
    pass the MCM runs on close; `_updatePass` serves it, so passes never
    overlap however fast switches are clicked. A new player switch is a row in
    `editorToggles` and a branch in `setToggleByKey`, no DLL change.
    `u=` rows (4.0.3) are the single icons of the group whose switch is the
    `t=` above them, drawn one step in and greyed while it is off.
  - **Single icons** (4.0.3): 18 icons, numbered in
    `slw_config.getGroupIconName` (0-2 wear and tear, 3-5 parasites, 6-17
    pregnancy), one bit each in `_iconsOff` (player) and `_npcIconsOff` (all
    NPC slots), set = OFF, so a save or preset without them shows everything.
    Presets store the bits (`icons.off`, `icons.npcoff`): append only, never
    renumber. Switch keys `icon.<n>` / `npcicon.<n>`. `loadIconForSlot` is the
    gate (returns -4), `_releaseOffIcons` at the head of
    `moduleWidgetToggleUpdate` takes a switched-off icon down. A module that
    loads or stages such an icon only on a change has to forget its last
    value when the icon is new or missing (Apropos2 `*_prv`, the soul gems'
    `gems_state_prv`), or the icon comes back late or at stage 0. A new icon in
    a group: next number, name, `$SLW_Icon_*` label and `_Info` text,
    `GROUP_ICONS` and `GROUP_ICONS_ALL`, the range in `editorToggles`.
- **Labels** come from the mod's own `Interface\Translations\SLWidgets_<LANG>.txt`
  (`Translations.cpp`: the game's `sLanguage`, English filling the gaps, keys
  matched case-insensitively since Papyrus may hand a key back in another
  casing). Keys travel from the scripts as whole literals, as the MCM uses them.
- **Pages share `PageCommon::PageState`**: the read when a page comes up
  (after a 1 s gap without frames), the read owed after a write, Refresh, the
  status line, the timeout message, and `LastRequestAt`, the time the newest
  read was asked for: an answer is no newer than that, so Toggles keeps a
  clicked value only against a read asked for before the click, and Presets
  judges a save or a load only from a read asked for after it (retrying until
  8 s / 15 s, since the work waits for an update pass). ImGui pushes go
  through `IdScope` / `DisabledScope` / `IndentScope`, so an exception cannot
  leave one open in the framework's window.
- **Write rules** (`PositionsPage.cpp`): X and Y of a player bar are written
  every 150 ms while the slider is held (one `_setBarX/Y` + `_drawBar`, cheap);
  size, orientation, the NPC cluster and the meters on release only, since
  each of those is a resize pass, a full `_layoutNpcBars` or a stack rebuild.
  `kCloseMenu` flushes a slider still held. Every page reads back 1.5 s after
  a write (Positions never while a slider is held, Toggles keeping a value
  clicked in the last 4 s) and whenever it comes up after a 1 s gap.
- **The bridge** is `slw_bridge.psc`, hidden global functions the DLL reaches
  with `DispatchStaticCall` on the SKSE task queue; an answer arrives on a VM
  thread. Its signatures are an interface: the VM rejects a call whose argument
  count differs, silently, so never change one, add a function. Each string
  carries `v=1`; `Layout::kVersion` / `Toggles::kVersion` must match (bump
  both sides); a NEW key needs no bump, since `Layout::Parse` skips keys it
  does not know. Never name a Papyrus parameter `key`: `Key` is a vanilla type,
  and the compiler reads the name as the type. Since 3.4.1 the bridge also
  carries the DLL's natives (the other direction); without the DLL they are
  unbound, so callers check `hasNatives()` (`SKSE.GetPluginVersion`) first.
- **Framework facts** (SKSE-Menu-Framework-3 source, 2026-10): registration
  lists are unlocked and the loading screen renders at kDataLoaded, so
  everything registers at `kPostPostLoad`. A blocking window sets
  `Main::freezeTime` (Papyrus runs on), blocks game input and draws the
  cursor. Escape calls `WindowManager::Close` and dispatches `kCloseMenu`.
  nefaram runs 3.8, which lacks `GetMainWindow`; the pages need nothing of it.
- **ImGui rules** as SLO VE's: the vendored header only through `Ui.h`, no
  ImGui structs read, every export used is on the probe list in `Env.cpp`.
  Slider commits follow SLO VE's `IsItemActive` / `wasActive` pattern.

## Important: CK-Filled Properties

Script properties filled via the Creation Kit (CK) in the ESP/ESM must NOT be removed from `.psc` files even if unused in code. Removing them breaks the form binding. To clean up, you must also clear the property in the ESP. When in doubt, leave them as dead weight.

## Papyrus Language Notes

### Reserved keywords (case-insensitive, cannot be used as identifiers)
`As`, `Auto`, `AutoReadOnly`, `Bool`, `Else`, `ElseIf`, `EndEvent`, `EndFunction`, `EndIf`, `EndProperty`, `EndState`, `EndWhile`, `Event`, `Extends`, `False`, `Float`, `Function`, `Global`, `If`, `Import`, `Int`, `Length`, `Native`, `New`, `None`, `Parent`, `Property`, `Return`, `ScriptName`, `Self`, `State`, `String`, `True`, `While`

### Control flow
- No `break` or `continue` -- use flags or early `return` to exit loops.
- Only `if/elseif/else/endif` and `while/endwhile`. No for-loops, switch, or do-while.
- Logical `||` and `&&` short-circuit.

### Variables & types
- Five base types: `Bool`, `Int`, `Float`, `String`, plus object references and arrays.
- Value types (Bool/Int/Float/String) are copied on assignment. Objects/arrays are by reference.
- Variables inside `while` loops persist across iterations (NOT reset each iteration). Always initialize explicitly.
- Script-level variables can only be initialized with literals, not expressions. Function-level can use expressions.
- Division by zero and modulus by zero produce undefined results (engine logs error).

### Arrays
- Max 128 elements. Size must be an integer literal (`new int[128]`), not a variable.
- `array[i] += 5` does NOT compile -- use `array[i] = array[i] + 5`.
- No arrays of arrays. Arrays are passed/assigned by reference.
- String comparison is case-insensitive everywhere, `==` included, as are `Find()`/`RFind()` and the SKSE string functions. The VM keeps one copy of each string regardless of case, with the casing it was first seen in by ANY loaded script, so a string built at run time can come back in another mod's casing (`"$SLW_Meter_" + "willpower"` came out `$SLW_Meter_Willpower`).
- SkyUI's translation lookup IS case-sensitive, so write every `$` MCM key as one whole literal, never by concatenation (see `slw_menu._meterLabel`).

### Properties & optional mod dependencies
- Global/static function calls (e.g. `MME_Storage.getMilkCurrent(...)`) resolve lazily at call time, not script load. Safe to reference optional mods if guarded by `Game.GetModByName()`.
- Properties typed to external scripts resolve at script load -- the type must exist or the script fails to load entirely.
- Auto property getters/setters are external calls in threading context.

### States
- Script can be in only one state at a time. `GotoState("")` returns to empty state.
- State function signatures must exactly match the empty-state definition.
- Call `GotoState()` BEFORE external calls, not after (threading safety).

### Threading
- Only one thread can run a script instance at a time. Any external call (including `Debug.Trace()`, property access on other objects) unlocks the script, allowing other threads in.
- After an external call returns, local assumptions about script state may be stale.
- Internal operations (own variables, own properties, array ops) do NOT unlock.

### Misc gotchas
- Compiler does not check all code paths for return values -- missing returns cause undefined behavior.
- `parent.FunctionName()` calls one level up, not necessarily the base definition.
- Unary minus can misbehave without spaces: write `x = y - 1` not `x = y-1`.

## Code Conventions

- Keep UTF-16 LE BOM encoding for translation files (`Interface/Translations/`).
- Keep edits ASCII unless the file already contains non-ASCII.
- Comments: write them when the WHY is non-obvious — a hidden constraint, a subtle invariant, a workaround for a specific bug, or behavior that would surprise a reader. Multi-line comments are fine when the explanation warrants it. Don't explain WHAT the code does; don't reference callers or issue numbers.

## Key Files
| File | Purpose |
|------|---------|
| `Source/Scripts/slw_util.psc` | Global helpers, all `isXxxReady()` dependency checks, slot constants + `getIconNameForSlot()` |
| `Source/Scripts/slw_config.psc` | Central config; wires all modules, holds player toggle properties, NPC slot management, per-slot sub-toggle arrays, hotkey, settings preset save/load |
| `Source/Scripts/slw_widget_controller.psc` | Main update loop, NPC bar reconciliation, name label management, default layout; the meter stack (willpower bar included) at the end |
| `Source/Scripts/slw_base_module.psc` | Base class for all modules (extends Quest) |
| `Source/Scripts/slw_module_mme.psc` | Milk module: MME + SGO4 + MAL summed, OMania (a fill fraction) maxed with that sum. `getMilkPercentFor(actor)` serves the icon and the meter |
| `Source/Scripts/slw_menu.psc` | MCM (extends SKI_ConfigBase), read-only since 3.3.0: General (enabled state, SKSE menu state) and Maintenance (dependency check). Every setting is on the SKSE menu |
| `Source/Scripts/slw_interface_sgo4.psc` | Thin wrapper for SGO4 script API |
| `Source/Scripts/slw_interface_slove.psc` | SLO VE willpower, read from StorageUtil (no compile-time dependency on SLO VE) |
| `Source/Scripts/slw_module_sunhelm.psc` | 3.0.0: SunHelm food, thirst, cold, fatigue (player only). Holds the need quests as plain `Quest` (a variable typed to a foreign script must resolve when the module loads, which fails without SunHelm); an icon shows only while its quest `IsRunning()`, since SunHelm switches a need off by stopping it. 3.4.1: the Creation Club Survival Mode on the food / cold / fatigue icons (same switches, SunHelm wins a need both run), see the Survival Mode row under External Mod API Patterns. 4.0.4: iNeed and RND (food, thirst, fatigue) and Frostfall (cold) after those two; `_source(need)` picks the mod, `_stage(need, src)` its stage |
| `Source/Scripts/slw_interface_ineed.psc` | 4.0.4: the global cast helpers for iNeed's quest script (stub `Source/ApiHeaders/_SNQuestScript.psc`), same pattern as `slw_interface_sunhelm` |
| `Source/Scripts/slw_interface_sunhelm.psc` | 3.0.0: the global cast helpers for SunHelm (stub types in `Source/ApiHeaders/_SH*.psc`), same pattern as `slw_interface_sgo4` |
| `Source/Scripts/slw_module_hygiene.psc` | 3.0.0: Bathing in Skyrim Renewed dirtiness (its global `mzinDirtinessPercentage` 0xDA8 and NPC float `BiS_Dirtiness` hold a 0-1 FRACTION, capped at 1.0 in `mzinGetDirtyOverTime`; read as 0-100 the icon sat at Clean until 3.4.4) + Wet Function wetness, player and NPC slots (`MOD_DIRT`, `MOD_WET`); 3.4.1 adds Just Blood blood and Combat Wound wounds (`MOD_BLOOD`, `MOD_WOUNDS`) and Dirt and Blood on the dirt (player only) and blood icons, the worse source winning, the wounds here only because this module tracks NPCs (its switch sits under Health on the Toggles page). Wetness is on the mods' 0..cap scale (cap 10, dry 1 by default) and shown as (wet - dry) / (cap - dry): WetFunction NG through its `WetFunctionNG.GetWetness` / `GetWetnessCap` natives (stub in `Source/ApiHeaders`), Redux from StorageUtil with its cap / dry read off its MCM quest 0x800. 4.0.4: Frostfall's wetness for the player, the wetter source winning; Frostfall starts and stops mid-game, so `_wetLoaded` lets the update pass load and release that icon |
| `Source/Scripts/slw_module_sph.psc` | 3.0.0: SPH pubic (6 stages) and armpit (7 stages) hair, player only. Since 3.4.4 read from `SPH_Main` on quest 0x800 (`PubicLength()`, `ArmpitStage`, 0 while `!ArmpitsOn`) through `slw_interface_sph` (stub `Source/ApiHeaders/SPH_Main.psc`): SPH's globals `SPH_GPubicLength` 0x880 / `SPH_GArmpitStage` 0x882 are written only by `UpdateGlobals()` when its shave or growth-cream menu opens, so before 3.4.4 the icons never followed growth (a new game showed Shaved). The globals stay as the fallback when the cast fails. 4.0.6 adds YPS Immersive Fashion through `slw_interface_yps`: head hair (`YPS_Hair`, `getHairStage`, YPS's 21 lengths on nine stages) and a second source for the pubic and armpit icons, SPH first. YPS's switches can turn an icon off between two loads, so each stage getter returns -1 for nothing to show and `_pubicShown` / `_armpitShown` / `_hairShown` say what is on the bar. The preset keys and toggles keep their `sph` names |
| `Source/Scripts/slw_module_baby.psc` | 3.0.0: BeeingFemale unborn health (`FW.UnbornHealth`), shown only while `FW.CurrentState` is 4-7 (not the pregnancy spell, which BF keeps through Replenish), player and NPC slots (`MOD_BABY`), scale inverted (100 = stage 0) |
| `Source/Scripts/slw_module_stress.psc` | 3.0.0: Stress and Fear stress global + phobia count, player only; its toggles are `module_saf_stress` / `module_saf_fear` because `module_stress` is the module object property. 4.0.6 adds Advanced Nudity Detection's modesty (`AND_Modesty`, or `AND_ModestyTop` + `AND_ModestyBottom`, by the rules in force): `_updateModesty` runs in all three events and loads, sets and releases, `_modestyOnBar` keeps per part 0 (not on the bar), 1 (loaded) or the stage sent + 2, so an array a save does not have yet starts right. `isInterfaceActive()` is true for either mod: the stress and fear code tests `Module_Ready` |
| `Source/Scripts/slw_module_health.psc` | 3.0.0: Blade and Blunt injury spells (4 stages) + worst disease stage over vanilla (Sanguinare included), SunHelm Diseases and RND stage spells and iNeed's stage global (4.0.4), player only. `isInterfaceActive()` is always true (vanilla diseases), so the disease icon shows only while a disease is held, and its scan (up to 60 spells) is cached 20 s (the phobia count in `slw_module_stress` 15 s) 4.0.0 adds Encumbered (`InventoryWeight` against `CarryWeight`, shown only from 90% on; `getEncumberedStage`). 4.0.5 adds Craving (SexLab Survival's cum hunger, shown only while addicted and not satisfied; `getCravingTier` / `getCravingStage`): one icon, but a picture folder per addiction tier (`craving1`..`craving4`, the dots badge), since 4 tiers x 5 stages are over the 10 an icon can hold, so `_cravingTier` keeps the loaded tier and a new one releases and loads the icon again |
| `Source/ApiHeaders/*.psc` | Compile-only headers, imported by the ppj but never built into `Scripts`: stubs for foreign script types cast at runtime (SGO4, SunHelm, iNeed, SPH, YPS: only the members SL Widgets reads, `extends Quest`; the cast resolves by script name in game) and the global-native APIs of DLL mods (Estrus Unified, WetFunction NG, OMania: `Hidden` scripts of `Global Native` functions, signatures byte-identical to the mod's own source). The real mods ship these scripts, so a stub must never reach `Scripts` or the zip |
| `build_icons.py` | 3.0.0: draws the whole icon set into `Interface/.../library/` from `art/ring/glyphs/*.svg` (needs `pip install pillow resvg-py`), the classic look of the sets new in 3.0.0 into `art/classic/library` (3.4.0), the diamond style of every set into `art/diamond/library` (3.4.5), the shipped Default / HideEmpty presets from its ramp (the diamond's copy too); adds the new keys to the white presets and to the classic presets; `--sheet` renders the overviews `docs/assets/ring-style.png`, `classic-style.png` (the classic set, tinted with the classic Default preset but shown in full) and `diamond-style.png`, and the `fomod/` preview images |
| `art/ring/draw_custom_glyphs.py` | Writes the hand-drawn glyphs (vulva, anus, ovum, belly, sperm, sun, snowflake) into `art/ring/glyphs/`; the rest are game-icons.net files (CC BY 3.0, credits in `art/ring/glyphs/CREDITS.md`) |
| `plugin/` | 3.1.0+: `SLWidgetsMenu.dll`, the SKSE menu pages (xmake + CommonLibSSE-NG, SKSE Menu Framework). `SettingsPage.cpp` (General, Meters, NPC Tracking) / `TogglesPage.cpp` / `PositionsPage.cpp` / `PresetsPage.cpp` the pages, `Layout.cpp` the layout string's model, `Translations.cpp` the MCM strings, `Bridge.cpp` the Papyrus calls, `Env.cpp` the export probe, `Mal.cpp` the milk of Mammaries And Lactation (4.0.2, header in `extern/`) |
| `Source/Scripts/slw_bridge.psc` | 3.1.0: the global functions the DLL calls; forwards to the `editor*` functions at the end of `slw_widget_controller`. Signatures are an interface |
| `build_release.py` | 3.4.0: builds the FOMOD `Build/SLWidgets <version>.zip` from Pyro's zip + the `ALT_STYLES` folders (`art/classic`, `art/diamond`) + `fomod/`, after checking the DLL version, the DDS headers, the translation files and that every style library mirrors the ring one; run after the plugin and Papyrus builds |
| `fomod/` | 3.4.0: `info.xml` (version stamped by the packager), `ModuleConfig.xml` (Core + the icon style choice), `ring.png` / `classic.png` / `diamond.png` previews |
| `tools/esp/SlwEsp/` | Mutagen (dotnet 9) tool that registers module scripts in `SLWidgets.esp` (script on the modules quest + object property on `slw_config`); idempotent, keeps a `.bak` |
| `build_meters.py` | 4.0.0: draws the meter styles' art into `library/misc/meters`; `--sheet` also `docs/assets/meter-styles.png` and `meter-styles-classic.png`, `--preview PNG [--classic]` one of them alone |
| `build_willpower_icon.py` | Draws the classic brain icon of the willpower bar into `art/classic/library/slove/`; the shipped one comes from `build_icons.py` |
| `build_aio_pack.py` | The SL Widgets pack for Needs Widget AIO 3.0+ (its own `VERSION`, a separate download), a FOMOD of ONE choice between two sets (`FOMOD_STEPS`, the user's call 2026-12-11; no ring or diamond styles, AIO's own looks give the frame): `01 SLW Classic` = every classic set (`art/classic/library`, `CLASSIC_PICTURES`) as `Interface/NeedsWidget/icons/<icon>_slw-classic[-<name>].swf`, kept as its own bitmap (DefineBitsLossless2 + clipped bitmap fill, traced dark halo), a set with stages as ONE picture with a frame per AIO stage (stage i -> its stage round(i*(n-1)/5), explicit lists for pregnancy / soul gem; `preg3.dds` is the same file as `fetus.dds`) plus the AS2 `art/aio/stage_switch.as` in frame 1, which reads the icon's stage from the widget (`_root.icons[n].stage`, n from the parent clip `icon<n>`; AIO internals, not an API) and `gotoAndStop`s (working in game since 2026-12-11), plus the style `SKSE/Plugins/NeedsWidget/Styles/slw_classic.ini` (no frame, `sMeter = none`, classic ramp, `bOwnColors = 1`); `02 SLW New` = every glyph in `art/ring/glyphs` traced into a vector SWF `<icon>_slw-<name>.swf` (`PICTURES`; 64-unit canvas, glyph fitted to 52, white over three dark halo bands, the format of AIO's own pictures), one drawing each, no style. A second step (the user's asks 2026-12-16/17) picks `Replace its own` (default) or `Add only` for the set picked on page 1: the pages set FOMOD condition flags (`slw_set` classic/new, `slw_replace` on/off) and `conditionalFileInstalls` installs `03 Replace With Classic` or `04 Replace With New` (`REPLACE_FOLDERS`): the set's pictures again under AIO's OWN picture names (`DEFAULT_PICTURES`, art -> (classic, new) pair: built-ins `hunger`, `cold`, ..., `wetness` from its `Needs.cpp` DefaultArt, extra icons by their ini's `sArt`, the NSFW add-on's too; classic 33 names, new 34 with `temperature`; byte-identical copies), so an icon on its own picture shows the SL Widgets one with no picking; the pack must sit above AIO and the add-on in MO2. Neither set: encumbrance, vitality, corruption, feet, attributes, and Hair Length (YPS head hair, not SPH). AIO lists pictures per icon by the part before `_`. FFDec compiles the stage script once; its DoAction bytecode is cached in `art/aio/stage_switch.bin` behind the source's sha256. Writes `Build/aio/` and `Build/SLWidgets AIO Pack <ver>.zip`; every SWF is read back and compared before zipping; `--sheet` writes the presentation `docs/assets/aio-pack.png`. Needs numpy + scipy on top of Pillow + resvg-py |
| `Interface/Translations/SLWidgets_*.txt` | MCM translation strings (10 languages) |

## Module Pattern
All modules extend `slw_base_module` and override:
- `isInterfaceActive()` — returns true if any supported plugin is loaded (dependency check)
- `initInterface()` — detect plugins, set `Plugin_Xxx = true`, register events, allocate `_*_prv` arrays
- `resetInterface()` — clear all plugin flags and state
- `onWidgetReload(iBars, target, slot)` — load/release icons for the given slot+target, reset `_*_prv[slot]`
- `onWidgetToggleUpdate(iBars, target, slot)` — react to MCM toggle changes for the slot
- `onWidgetStatusUpdate(iBars, target, slot)`: read current value from `target`, call the base module's `setIconStatus(iBars, name, status)` only on change (never iWant's own: the base helper raises the stage first, see the 3.4.6 note under the SKSE menu plugin)

State change tracking pattern: store previous state in `int[] _foo_prv` (sized N_SLOTS=4, EMPTY=-1 sentinel), update icon only when `prv[slot] == EMPTY || prv[slot] != curr`. Initialize lazily via `_ensurePrvArrays()` helper called at the top of each event handler.

Icon names are slot-aware via `getIconNameForSlot(BASE, slot)` from `slw_util` — slot 0 (player) keeps unsuffixed name for save-compat (`"Arousal"`), NPC slots get `_NPC{n}` suffix (`"Arousal_NPC1"`).

API calls use the `target` parameter, not the module's `PlayerRef` property. The dispatcher in `slw_config.moduleWidgetStateUpdate` passes `PlayerRef` for slot 0 and the assigned NPC actor for slots 1-3. Modules that don't support NPCs (PAF, SLDefeat) get called only with `slot == 0` from the dispatcher.

## Pregnancy icons several mods drive (3.4.3+)

Trimester 1/2/3, cum inflation, eggs, chaurus eggs, spider eggs and dwemer spheres (`ICON_*` bits in `slw_module_pregnancy`) can each be driven by more than one installed mod. A handler never loads or releases those: it calls `_want(slot, ICON_X)`, and `_applySharedIcons` at the end of `_reloadPregnancyIcons` loads every wanted icon and releases only an unwanted one the last pass left loaded (`_shared_shown`, 255 = not known, so a save from before releases whatever is unwanted once; `_releasePregnancyIcons` sets it to 0). Before 3.4.3 each handler loaded and released them itself, and a mod reading "not pregnant" dropped an icon a later handler loaded again, every pass (BF and Estrus Unified on the chaurus eggs, EggFactory and Curse of Life on the eggs). The icons only one mod drives (basic, ovulation, fetus, gems) stay direct. A new pregnancy source calls `_want` for these and never touches them otherwise.

## Adding Support for a New Mod
0. A new module script also needs registering in the ESP (see "Registering a module script" above) and its `slw_module_x Property module_x auto` on `slw_config`. Mind the names: the module object property and the Bool toggles share one namespace on `slw_config` (`module_stress` is the object, so the toggles are `module_saf_stress` / `module_saf_fear`). A stage icon of any length registers with `loadStageIcon(config, iBars, baseName, slot, basepath, captions)` from `slw_util`: it applies the ramp defaults and the colour preset by the BASE name (presets know no `_NPCn` names) and loads through `config.loadIconForSlot`, which puts an NPC slot's icon straight into that slot's bar; captions come from `StringUtil.Split`. An icon that comes and goes keeps a loaded flag and claims it BEFORE the external load call, so a concurrent release cannot leave it stale. A preset key goes in as one whole literal (`slw_config._npcPresetKey`).
1. Add `isXxxReady()` to `slw_util.psc` using `isDependencyReady("Mod.esp")`
2. Add `Plugin_Xxx` flag to the relevant module
3. `initInterface()`: detect + init; `resetInterface()`: clear
4. `onWidgetReload(iBars, target, slot)`: load icons via `getIconNameForSlot()`; `onWidgetStatusUpdate(iBars, target, slot)`: query API with `target`
5. Add config toggle property to `slw_config.psc` (player sub-toggle), and give it its default once for existing saves in `_defaultNewSwitches` (a property added to a script a save holds can come up False there)
6. If mod supports NPCs: add `_slot_use_X` Bool[] array, `MOD_X` AutoReadOnly Int constant, and entries in `_ensureSlotToggles`/`isOnForSlot`/`getSlotModuleEnable`/`setSlotModuleEnable`. Update modules to call `config.isOnForSlot(playerToggle, slot, MOD_X)` instead of `config.isOn(playerToggle)`.
7. Add the player switch to the SKSE menu: a row in `slw_config.editorToggles` (property name, label and help translation keys, the installed condition) and a branch in `setToggleByKey`; no DLL change. If NPC-capable, add a `_editorNpcModule` row to `slw_config.editorNpc` (the SKSE menu's NPC Tracking page) and keep the code inside the `MOD_SLA_AROUSAL..MOD_WOUNDS` range `_editorSetNpc` accepts (widen it for a new last code)
8. Add the icon's base name to `_getOwnedIconBaseNames()` in `slw_widget_controller.psc` so it gets reconciled into NPC bars
9. Add dependency check to the MCM's Maintenance page (`slw_menu.Debug()`)
10. Add translation key to all 10 `Interface/Translations/SLWidgets_*.txt` files
11. Extend settings preset save/load (`_saveNpcSlotToggles` / `_loadNpcSlotToggles`) if NPC-capable

## NPC Tracking Architecture

**Slot model**: `getSlotCount() = 4` (1 player + 3 NPCs). Slot 0 is always the player; slots 1-3 are NPCs assigned via crosshair-pick hotkey. Constants from `slw_util.psc`.

**Multi-target flow**:
- `slw_widget_controller.OnUpdate` iterates slots → calls `config.moduleWidgetStateUpdate(iBars, target, slot)` for each active target
- `config.moduleWidgetStateUpdate` fans out to every module's `onWidgetStatusUpdate(iBars, target, slot)`. PAF and SLDefeat are gated `If slot == 0`.
- Each module uses `target` for API calls, indexes `_*_prv[slot]` for change detection, calls `iBars.setIconStatus(slwGetModName(), getIconNameForSlot(STATE, slot), value)`

**NPC slot assignment** (`slw_config`):
- 3 `Actor Property npcN Auto Hidden` properties
- Hotkey via `RegisterForKey` / `OnKeyDown` reads `Game.GetCurrentCrosshairRef()`, finds slot via `findFirstEmptyNpcSlot()` / `findNpcSlot(actor)`, calls `widget_controller.reloadNpcSlot(slot)` or `releaseNpcSlot(slot)`. Refuses when `slw_stopped` or any menu is open.

**Per-slot sub-toggles** (16 per slot): `_slot_use_sla_arousal`, `_slot_use_sla_exposure`, `_slot_use_ap2`, `_slot_use_fhu_cum/anal/vaginal/oral`, `_slot_use_mme_milk/lactacid`, `_slot_use_slp`, `_slot_use_preg`, and since 3.0.0 / 3.4.1 `_slot_use_dirt/wet/baby/blood/wounds`: all `Bool[]` sized 4, lazy-init in `_ensureSlotToggles`. Module codes `MOD_*` are AutoReadOnly Int constants 1-16.

**Gating logic** (`isOnForSlot`):
- `slw_stopped` is the only global gate
- Slot 0: returns the player's sub-toggle directly (no per-slot gating)
- Slot 1-3: returns `_slot_use_*[slot]` — **independent** of player sub-toggles
- Dependency check (`isInterfaceActive()`) stays in the module

**Bar layout** (`slw_widget_controller`):
- Slot N maps to two iWant bars: primary `slot*2+2` (4, 6, 8), secondary `slot*2+3` (5, 7, 9). Player keeps bars 0-3.
- Group anchored at `(npcGroupX, npcGroupY)`. NPC1 sits at the anchor (bottom of cluster), NPC2/3 stack upward — reversed Y so empty slots leave no visual gap below.
- `_reconcileNpcBars(slot)` walks 31 known icon names from `_getOwnedIconBaseNames()` (cached) and moves each into its slot's primary bar (or secondary if primary is full). Runs every OnUpdate tick to catch dynamic icons (pregnancy state transitions).
- Reconciliation uses iWant internals: `_getIconID`, `_findBarOfIcon`, `_nextFreeBarPosition`, `_setBarIcon`, `_getBarIcon`. Checks free position *before* clearing old to avoid orphaning.

**Name labels** (Flash text widgets via iWant):
- `_ensureNpcLabel(slot, target)` creates via `iBars.iWidgets.loadText(name, font, size, x, y, visible)` on first call, then `setText`/`setPos`/`setVisible` on subsequent calls
- Label IDs cached in `slw_config.npcN_labelId` (Auto Hidden Int, -1 sentinel). Flash widgets don't survive saves → `_restoreNpcLabelsAndIcons` (called from `OniWantStatusBarsReady`) resets IDs to -1 and recreates
- Position: `bar XY + _autoLabelOffset{X,Y}(bar) + per-slot user offset`. Auto offset derived from `_getBarType` + `_getBarIconSize`. User per-slot offsets in `npcN_labelOffset{X,Y}` add on top for fine-tune.
- Recomputed every OnUpdate tick so labels follow the bar when user moves it in iWant's MCM
- `_isNpcPresent(actor)` (`Is3DLoaded && !IsDead && !IsDeleted`) gates visibility. Unloaded NPCs → `_hideNpcLabel(slot)`. `OnUpdate`, `reloadWidgets`, and `_restoreNpcLabelsAndIcons` all check `!slw_stopped && _isNpcPresent(t)` before calling `_ensureNpcLabel`.

**Lifecycle hooks**:
| Trigger | Effect |
|---------|--------|
| Hotkey assign | `config.setNpcSlot` + `controller.reloadNpcSlot` → modules register icons, reconcile, label shown |
| Hotkey toggle-off / MCM Clear | `controller.releaseNpcSlot` → modules release icons, label hidden |
| Game load | `OniWantStatusBarsReady` → `_restoreNpcLabelsAndIcons` resets stale Flash IDs, re-registers icons + labels for assigned slots |
| Mod disable | `stopUpdates` → `_hideAllNpcLabels`, `moduleReset` clears state, `reloadWidgets` releases icons (labels stay hidden due to `slw_stopped` check) |
| Mod enable | `moduleReset` + `moduleSetup` + `reloadWidgets` (labels shown for present NPCs) + `startUpdates` |
| NPC unloads | next OnUpdate tick: `_isNpcPresent == False` → `_hideNpcLabel`. When NPC re-loads → label reappears |

**Settings presets** (`slw_config.loadSettingsPreset` / `saveSettingsPreset`): JSON via PapyrusUtil. Keys `npc.{slot}.{sub_toggle_name}` store per-slot toggles. Helpers `_loadNpcSlotToggles` / `_saveNpcSlotToggles`. `icons.off` / `icons.npcoff` (4.0.3) are the single-icon bits. Missing keys in legacy presets fall back to runtime values. Since 3.2.0 they also carry the layout (`_saveLayoutSettings` / `_loadLayoutSettings`): `bars.<0-3>.x` / `.y` / `.size` / `.type` (iWant's player bars through `iBars`; `_barPresetKey` hands out whole literals) and `npcgroup.x` / `.y` / `.spacing`. `_presetInt` leaves a value alone when the file lacks its key (an older preset changes nothing, whatever the current value) and clamps only what the file holds: bars to iWant's own MCM ranges (±10000, size 0-150, type 0-9), the NPC anchor and the meter stack to the Positions page's (`plugin/src/Layout.h`; keep the two in step). The layout is applied only while iWant is up, the NPC part only with `hasBarsAPI()`; otherwise the preset's switches apply and the layout waits for the next load. `applySettingsPreset` is the one way to load a preset and use it (MCM and SKSE menu).

## Meter Stack (2.3.0)

The things here that are NOT Status Bars icons: one stack of iWant Widgets **meters**, player only, at the right edge half way down, each with an icon to its left. Ten meters, numbered in stack order (`slw_config.getMeterPresetKey`): 0 SLO VE willpower (brain icon), 1 SLA arousal, 2-5 FHU total / vaginal / anal / oral, 6-8 Apropos2 W&T vaginal / anal / oral, 9 milk (4.0.2: MME, SGO4, MAL, OMania). The count is `METER_COUNT` in the controller and `getMeterCount()` in slw_config, kept in step; a save holds the arrays at the length of its version, so `_ensureMeterArrays` / `_ensureMeterToggles` widen them (a new meter goes at the END, starts off). One position and size for the whole group (`metersX` / `metersY` = the stack's CENTER, `metersScale`), as the user asked. Icon colours (3.0.0): only the shipped `Default` preset is fully visible at every stage (the user's call); `HideEmpty` keeps stage 0 at alpha 0 and the white / classic presets keep their alphas, so the module code defaults (33 / 75) stay as they were. iWant keeps the colours an icon was registered with, so `slw_widget_controller._reloadIconsOnce` (on iWant-ready) runs one `reloadWidgets` per `ICONS_VERSION` (30400 in 3.4.0 for palette A; 30001 in 3.0.1): bump it when the registered icons or their default colours change. Every meter starts switched off since 3.0.0 (the user's ask): `module_slove_willpower` defaults False and `_meter_use` is created all False; a save that already holds them keeps its values, so there is deliberately no migration.

- **No module, no ESP change.** Raw Flash widgets like the NPC name labels, so the code lives in `slw_widget_controller` (the block at the end of the file): `_updateMeters` from `OnUpdate` / `reloadWidgets` / `toggleUpdateWidgets`, `_stopMeters` from `stopUpdates`, `_forgetMeters` from `OniWantStatusBarsReady`. A `slw_base_module` script would have needed a new script binding in `SLWidgets.esp`.
- **Ids die with the game load.** `_forgetMeters` drops them WITHOUT touching the stage: after a load the same numbers may belong to another mod's widgets. Only `_destroyMeters` (in-session) destroys.
- **`_metersGen`** is bumped by `_forgetMeters` (load) and `_stopMeters` (mod disabled). A pass captures it and checks it right after every widget it creates (`_buildMeters`, `_loadMeterIcon`) and on each row of `_drawMeters`; when it moved, the pass destroys the widget it just made and returns without touching `_metersBusy` or the mask. Papyrus saves running stacks and resumes them on load, so a pass saved mid-build is the same case; without this it wrote the old mask over a half-built stack and those rows never appeared.
- **Sizes.** An iWant meter is 334x30 on the stage at 100%, in the Flash widget and in the Prisma renderer alike (read from the Prisma `index.html`); positions are widget CENTERS. A meter is scaled with `setZoom` (iWant's docs: do not `setSize` a meter), the icon with `setSize`.
- **Styles (4.0.0).** `metersStyle` (`STYLE_*`, 0 = the iWant meter, the default) draws the whole stack another way: slim and segmented bars, upright tubes (side by side), rings, numbers, labeled bars, panel bars. A drawn row is library widgets from `misc/meters` (`build_meters.py`; `misc` ships in Core, outside the icon styles): plate in `_meterBarId`, fill in `_meterFillId`, overlay in `_meterOverId`, all looping through `_destroyMeters` / `_forgetMeters` / `_fadeMeter`. `_metersBuiltStyle` is the style on screen; draw code reads that one, never `metersStyle`. The fill is a 200-long block sized once to its own texture and then only zoomed (Flash keeps one scale for `setSize` and `setZoom`, Prisma multiplies them), so 1% of zoom is two stage pixels and the center moves in whole ones; `xscale` / `x` (tubes: `yscale` / `y`) are tweened together. A ring's arc is a texture per 5% (`_loadMeterArc`): the new one loads first, the old id waits in `_meterOverId` so a teardown still finds it. `_loadMeterLayer` stores an id before its next external call for the same reason. The geometry constants are AutoReadOnly properties and must match `build_meters.py`. **The Prisma renderer does not animate:** its `doTransition` sets the end value at once and only keeps the delay, so a style may not depend on a tween to be seen. Labeled bars (`_buildLabeledRow`): the name is art in the plate (`label_plate_*`; both renderers center text and measure it late or never, so a live name could not start at the bar's left end), the number is text in `_meterTextId`, right-aligned by digit count; the fill has its own gradient (`label_fill_*`, not tinted) and must stay opaque, because the trail (`_meterOverId`) lies under it at the same length; a drop moves the trail `TRAIL_WAIT` frames later, which shows it in Prisma too. Panel bars (`_buildPanelRow`): same plate, fill and number, and the fill's tip color follows `_meterHeat` (willpower counts down) in four tones, `panel_fill_<family>_<tone>`; a new tone is a new widget (`_swapPanelFill`), the old one parked in `_meterOverId`. The frame's light (`_meterGlowId`) is not part of `_fadeMeter`: `_flashPanel` always ends with it out.
- **Icons in tubes and rings (4.0.1).** An icon with a frame of its own (ring, diamond) cannot sit in a ring, so these two styles use `glyph_*` from `misc/meters`; with the classic icons, which are bare, they load the status icon at its stage like every other style (the user's call: no mix of icons). Which it is comes from `SKSE/Plugins/SlWidgets/IconStyle.json` (`bareIcons` 0 / 1), read once per build into `_metersBuiltBare`. Every installer option ships its own copy (`art/<style>/IconStyle.json`), so switching styles always replaces it.
- **Upright bars (4.0.0).** `metersUpright` turns the rows of the bar styles (`canTurnMeters`) a quarter to the left; draw code reads `_metersBuiltUpright`. A bar row is placed once (`_placeMeterBar`) and everything on it is then a point `_meterPointX` / `_meterPointY(meter, along, down)`, which is where the turn happens; never add an offset to `_meterFillFrom` or `_meterIconX` / `_meterIconY` directly. A widget is sized first and turned after (`setRotation(id, -90)`): Flash's `_width` / `_height` measure the turned box. Zoom stays in the widget's own axes, so a turned fill still grows by `xscale` while its center moves by `y`. Icons are not turned.
- **Rows are a bit mask** (`_wantedMeters`): switched on (`config.getMeterSwitches()`, one call for all) AND the mod loaded (`isSloveReady()` for willpower, the module's `isInterfaceActive()` for the rest). A changed mask, or `_metersRebuild`, destroys and rebuilds the whole stack (`setPos` has left ghosts before); a row keeps its place while faded out.
- **Switches.** `isMeterOn(0)` is `module_slove_willpower` (the name saves and presets already know); the others live in the `Bool[] _meter_use` (slot 0 unused).
- **Values come from the modules**, not from the icons: `getArousalPercentFor` / `getCumPercentFor` / `getWearStatesFor` / `getMilkPercentFor`, which wrap the `slw_interface_*` percent readers, so the meters work with the status icons switched off. The W&T read walks every alias of the Apropos2 actors quest, so `slw_module_apropos_two._readWearStates` hands out a read younger than 0.5 s again (icons and meters read the player in the same pass). Apropos2 keeps the W&T amount private, so those meters show the stage (0-8) as eighths.
- **The icon follows the stage** the status icon would show (`_meterStage`, same `percentToState9*` thresholds), from the same library paths, so custom packs apply. A library widget's art is fixed at load, so a stage change destroys and reloads the icon widget (`_loadMeterIcon`). Willpower's two "stages" are broken (red brain) and not; the bar flashes on the way to 0.
- **Showing.** Willpower keeps the rule it had as a bar of its own: up while `slw_interface_slove.isInScene` and below 100, whatever the mode. The others: `metersAlwaysShow`, or fade mode (the default), where a change stamps `_meterChangedAt` and the row is up until `metersHoldSeconds` after it. A change is a move of `METER_CHANGE_MIN` (5) points from `_meterSeen`, the value the last change was counted at, or a different icon stage: every 1-point step would keep a slowly draining value (FHU absorption, decaying arousal) up for good. Rows are faded with `doTransition` (15 frames, as Status Bars does). The fade-out is decided on the update tick, NOT with a delayed `doTransition`: the Prisma renderer cancels a pending delayed transition when a new one starts, but nothing here could confirm the Flash original does, and a stale delayed fade would hide a meter that just changed again.
- **`_meterSeen` survives the game load on purpose** (only the ids are forgotten), so the first read after a load is not a change and nothing pops up. A meter never read (-1) counts as changed, so an updated save shows its meters once.
- **MCM changes only flag** (`requestMetersRebuild`, `setMetersLayout`); the next pass rebuilds. The 30 s preview (`_metersPreviewUntil`, willpower included, outside a scene too) starts only outside menu mode: a pass that runs while the menu is open (a preset loaded there, the close pass if menu mode lingers) leaves `_metersPreviewPending` set and asks the loop for a pass, which comes once the menu is closed (updates wait while a menu is open).
- **`_metersBusy`** keeps the tick and the MCM-driven pass from building two stacks at once (every widget call lets the other thread in). A pass that finds it held asks the loop for another pass soon (`_refreshSoon`) instead of dropping the work until the next interval. `_forgetMeters` and `_stopMeters` clear it, together with the `_metersGen` bump that stops the pass holding it.
- **Settings presets** carry `meter.arousal` ... `meter.milk` (1-9; willpower travels as `module_slove_willpower`), `meters.alwaysshow`, `meters.holdseconds`, `meters.x`, `meters.y`, `meters.upright`, `meters.scale`, `meters.style`. Each key is ONE string literal (`getMeterPresetKey`): JsonUtil's `GetPath*` / `SetPath*` match keys verbatim and case-sensitively (only plain `GetValue` / `SetValue` lowercase), and Papyrus keeps one casing per string, so a key built from parts can take another script's casing and miss. Loaded values are clamped to the MCM's slider ranges (`_clampInt`); a preset with a different position goes through `setMetersLayout` (rebuild + preview).
- **2.2.6 leftovers.** The willpower bar had its own place (`willpowerBarX` / `Y` / `Scale`, default 640 / 640 / 60) and widget state (`_willpowerMeterId` ...), and the MCM its own option ids (`_slove_*`). The properties and controller variables are kept declared and unused because saves hold them; the MCM's option ids went with the rest of its options in 3.3.0.

### Willpower value

- **The value is a projection.** SLO VE applies recovery only when the actor's next scene starts, so `slw_interface_slove.getSloveWillpower` adds the recovery for the whole game hours since `SLOVE_LastSexTime` (`SLOVE_RecoverPerHour`, written by SLO VE 0.7.2+; 10 when missing) and treats a break (`SLOVE_BrokenPoints`) as 0 until its hours have passed, then 100. It must stay in step with `SLOVE_Resistance.CalculateStartupResistance` in the SLO VE repo; SLO VE's `docs/authors/integration.md` has the same formula. SLO VE keeps the time stamp current during a scene, which is why the bar does not climb there.
- "In a scene" is `slw_interface_slove.isInScene`: SexLab's animating faction (`SexLab.esm` 0xE50F, the test behind SexLab's own `IsActorActive`, same record on classic and P+), looked up by form id so nothing compiles against SexLab.
- To see it without a scene: change the stack's X, Y or size in the MCM (the 30 s preview). `slovetest willpower 40` (SLO VE's console command; it writes the real willpower) only shows the bar during a scene.

## Event-Driven Refresh (2.3.0)

The update loop polls every `updateInterval` seconds; some mod events pull the next pass forward so icons and meters follow a change in a second or two. Code: the "Event-driven refresh" block in `slw_widget_controller`, right after `stopUpdates`.

| Event | Sender | Delay | Notes |
|---|---|---|---|
| `fhu.playerCumUpdate` (Float, Bool) | Fill Her Up, player only | 0.2 s | after the pool's new amount is stored: fills, absorption, leaks (bursty) |
| `Apropos2WearTearChanged` (standard, sender = actor) | Apropos2 SE 1.0020+ | 0.2 s | added to the user's Apropos2 SE fork for this; stock Apropos2 sends nothing |
| `sla_UpdateComplete` (standard) | SLA NG | 0.2 s | end of SLA's scan, 120 s by default |
| `slaUpdateExposure` (Form, Float), `slaSetArousalEffect` (Form, String, Float, Int, Float, Float), `slaModArousalEffect` (Form, String, Float, Float), `slaOrgasm` (Form, Float), `SexLabOrgasm` (Form, Int, Int) | other mods asking SLA for a change, SexLab | 1.5 s | SLA applies them in its own handler, so the pass waits; SLA NG has no arousal-changed event, and direct native calls into SLA NG are left to polling |

- **Handler signatures must match the pushed arguments exactly** for `ModEvent.Create` events, or the VM never calls the handler; the table copies SLA's and FHU's own handlers.
- Registered in `startUpdates` (every game load, through `slw_system_alias`, since registrations do not survive a load), unregistered in `stopUpdates`. Events for actors that are neither the player nor in an NPC slot are ignored (`_isShown`).
- `_refreshSoon` records the time in `_refreshAt` (the refresh OWED) and re-registers the single update (which REPLACES the pending one), never sooner than `REFRESH_MIN_GAP` (1 s) after the last pass ENDED (`_lastPassEnd`), so long passes cannot run back to back; not when a refresh owed at or before then exists; and not while a pass runs, which schedules what it owes as it ends.
- `OnUpdate` is a guard around `_updatePass`. `_passRunning` is claimed before the first external call (an event arriving at that yield must see the pass as running, or the end of the pass would replace the registration the event made). A tick that arrives while a pass runs marks a refresh owed. At pass start only a refresh that is due is cleared; a later one (an SLA request still landing) stays owed. `_scheduleNextTick` ends every pass with the normal interval or the owed refresh, which waits at least `REFRESH_MIN_GAP` even when its time has gone by (it was asked for after the pass had read that value).
- `startUpdates` (every load) bumps `_passGen` and resets `_passRunning`, `_lastPassEnd` and `_refreshAt`: real-time stamps from the last session (the clock restarts near 0) would hold a refresh off for as long as that session ran. A pass the save carried over sees `_passGen` move and returns without touching the loop.

## Translation Files
- Encoding: **UTF-16LE with BOM**, CRLF line endings
- Format: `$KEY\tValue` (tab-separated)
- Must use Python (not sed) to edit — sed corrupts the UTF-16LE encoding

## HUD Coordinate System

iWant Status Bars (and any other Scaleform-based HUD widget mod) uses Skyrim's **fixed 1280×720 Flash stage**, NOT the monitor's actual pixel dimensions. Skyrim scales the rendered Flash stage to fit whatever resolution the user is running — 1080p, 1440p ultrawide, 4K, anything. The same `(X, Y)` coordinate produces the same visual position on every monitor.

**Implications for new positioning code:**
- Valid range is **0–1279 / 0–719** by default
- Bottom-right anchor for SL Widgets convention: ~1100, ~600 (matches iWant's own bottom-right of ~1210, ~650)
- Slider ranges should default to `0–1279` and `0–719` for X/Y; if you anticipate users with HUD overhauls that extend the stage, allow override (iWant offers a "Position Lock" toggle that unlocks ±10000)
- DO NOT set defaults based on monitor pixel dimensions (1920, 3840, etc.) — those values land off-stage and only render for users with extended-stage HUD mods
- Existing saves that stored off-stage coordinates from earlier dev builds (e.g., `npcGroupX = 1700`) keep those values via property persistence; document that users should reset via MCM if they want the standard stage anchor

0..1279 / 0..719 stays the rule for any position SL Widgets picks itself. iWant's own MCM is more permissive as of 2.10: its X/Y sliders derive their range from the Position Lock toggle, locked to -1280..2559 / -720..1439 (2.09 locked them to the stage, 0..1279 / 0..719) and unlocked to +-10000. That range exists for extended-stage HUD overhauls and for the Prisma renderer, which centers the stage so ultrawide margins sit at negative X. The vestigial `min_pos_*` / `max_pos_*` variables in iWant's MCM are still written by the lock toggle but no longer read.

## Own status bars (4.0.0)

iWant Status Bars is no longer a dependency: the bars are SL Widgets' own.
iWant Widgets (the Flash original or the Prisma edition) stays the renderer
and the one iWant requirement. Everything below "iWant Status Bars API
requirement", and every note above about iWant's draw, its private step,
`_placeIdleStages`, the stage raise and `OniWantIconStatusChange`, describes
3.x: those workarounds are gone or inert, since the engine seats a stage
before it fades it in.

- **Engine** (`plugin/src/BarsEngine.cpp`, natives in `Bars.cpp`, contract
  `Source/Scripts/slw_barcore.psc`): icons, seats, per-widget cache and the
  layout geometry (a port of iWant Widgets' drawLine / drawCircle /
  drawOrbit). It owns no widgets and saves nothing: it is emptied on
  `kPreLoadGame` / `kNewGame` and by `Reset`. It hands out widget calls as
  Int quintuples (`TakeOps`); icon ids are never reused within a session.
- **`slw_bars.psc`** (script on the modules quest 0x801, property
  `slw_config.bars`, added with `tools/esp/SlwEsp`): keeps the bar settings in
  the save (20 bars: 4 player + 2 per NPC slot for 8 slots), finds iWant
  Widgets (reset event, 1.35's ping, or form 0x800 of `iWant Widgets.esl` /
  `.esp` / ` LE.esp`, `_findWidgets`; what keeps the bars from starting goes on
  the screen once per load, `_tell`),
  loads widgets and runs `pump()`, the one thread that applies the engine's
  calls (`_pumping` / `_pumpAgain`, ended by `_gen` on a load). It keeps iWant
  Status Bars' function names, so modules call it as they called iWant; the
  parameter type everywhere is `slw_bars`.
- **Session**: every game load `slw_system_alias` calls `bars.gameLoad()`;
  once the widgets are found `slw_bars._startSession` resets the engine,
  pushes bars, spacing and pins, and calls `slw_widget_controller.onBarsReady`,
  which forgets the label and meter ids at once and (after 1 s, newest call
  only) owes the build to `_updatePass` (`_sessionOwed` -> `_buildSession`:
  modules reset, EVERY icon reloaded). Never build on the event thread: it
  ran beside the pass and both migrated (nefaram's log, 2026-12-22).
  Nothing about icons survives a load, so `ICONS_VERSION` no longer matters.
- **iWant's reset can beat `gameLoad()`**: SKSE keeps mod event registrations
  in the co-save, so from the second 4.0.0 load on the session may already
  run when the load handler gets there. `gameLoad` keeps it when the engine
  has a bar 0 (`_engineFilled`; the DLL empties the engine on `kPreLoadGame`).
  `startUpdates` keeps `_sessionOwed` then too.
- **Only iWant's reset event starts a session over (4.0.7).** A second
  `_startSession` without a stage wipe forgets every widget id and leaves the
  first HUD on screen for good, under the new one (unchecked meters "stay").
  Three rules keep that from happening, all in `slw_bars`:
  `gameLoad` also keeps a session whose start is under way (`_starting`, set
  before the engine is filled; until 4.0.7 it reset `_found` on that live
  session and the probe restarted it by form ten seconds later, on every
  iWant that answers no ping). `gameLoad` sends no ping: 1.35 answers at
  once, before its stage of this load is up (seen on nefaram 2026-12-29, two
  "Bars: ready" one second apart), and stock iWant's load calls do not wait
  for the stage (`SKI_WidgetBase.Ready` returns `_initialized`), so a call
  sent then is lost and its caller polls 300 s. And the probe and the ping
  answer return when `isReady()`. With the registration already in the save
  (`_listens`) the probe gives the reset event `RESET_WAIT_PROBES` rounds
  (30 s) before it looks by form; a first run looks after 10 s. The log names
  every start that is not the reset event's ("found by form", "answered the
  ping").
- An NPC slot's icon is loaded straight into its bars
  (`loadIconInBar`); `_reconcileNpcBars` runs on reloads only.
- **Icon moves stick** now: `MoveIcon` records a pin (name -> bar, seat),
  `slw_bars._pins` keeps the string in the save. A pinned seat whose icon is
  away is "kept" (`Engine::SeatKept`): icons without a pin take it only when
  no other seat is free, else every icon that comes and goes lost its place on
  a load. `SetPin(name, bar, seat)` (bar -1 forgets) and `ApplyPins()` (reseat
  all player-bar icons, pinned first) set a whole arrangement at once; moving
  icons one by one through swaps cannot, a swap pins its partner too.
- **Bar options** iWant's MCM held (auto-hide + seconds, skip hidden, hotkey
  toggle / hold) are on the Positions page: layout keys `o0..o3`, bridge
  `SetBarAutoHide` / `SetBarSkipHidden` / `SetBarHotkey`.
- **Migration** (`slw_interface_iwantbars.migrate`, the only script naming
  `iWant_Status_Bars`): a save from before 4.0.0 with iWant Status Bars still
  installed gets its player bar layout, icon arrangement (as pins) and
  placeholders copied and SL Widgets' icons released from iWant, once
  (`_iwantMigrated`: set at once on a new install, else claimed before the
  call and reset on failure). It runs after iWant has been ready for
  `IWANT_SETTLE_S` (its two resets can overlap), also while the mod is off
  (wait loop in `onBarsReady`, 60 s cap). What the player edited before it ran
  is left alone (`_layoutEdited`: 0-3 bars, 4 spacing, 5 icon places). The
  bars take exactly iWant's place, also when other mods still use iWant Status
  Bars: the user's call.
- **Placeholders** are saved as names in
  `slw_widget_controller._placeholders` and made again after every load
  (`_loadPlaceholders`); `_emptyIconIndex` is unused but persisted, keep it.
- **8 follower slots** (`getSlotCount()` 9): slots 1-3 keep their saved
  properties (`npc1..3`, label ids, custom labels, label offsets); slots 4-8
  live in arrays indexed by slot (`slw_config._npcMore*`,
  `slw_widget_controller._labelOffX/Y`), and every per-slot array a 3.x save
  holds at length 4 is widened on use (Length checks, `ResizeBoolArray`).
  `_placeNpcSlot` stacks them upward from the anchor and starts another
  column (left, or right near the left edge) for slots that would leave the
  stage at the top (`NPC_TOP_Y`); at the defaults that is slots 7 and 8.
- **Widget ids**: an id from before a stage reset may be another mod's now, so
  never destroy one after `_gen` moved. `Engine::SetIconWidget` destroys the
  widget of an icon removed mid-load, but not in an empty engine.
  `_ensureNpcLabel` compares `_barsReadySeq` around `loadText` for the same
  reason.
- **No LE**: the bars need `SLWidgetsMenu.dll` (SKSE + Address Library), so
  3.4.7 is the last version for Skyrim LE.
- The ppj imports `build\SlaveTatsSE-1.3.9` (BF NG 3.6.13's `FWController`
  calls `SlaveTats.compile_cache`, which 1.3.0 lacks).

## iWant Status Bars API requirement

SL Widgets used to ship a patched fork of `iwant_status_bars.psc` /
`_mcm.psc`. Everything in it landed upstream in iWant Status Bars 2.10, so
the fork is gone: the mod now compiles and runs against the stock release.

- Compile-time: `skyrimse.ppj` imports the two dependency folders under
  `mods/build`, each a full extract of its Nexus release with the archive
  kept beside it: `iWant Widgets 1.35/00 - Main/Source/Scripts` and
  `iWant Status Bars 2.11/00 - Main/Source/Scripts`. Bump to a new release
  by extracting it next to these and repointing the two `<Import>` lines,
  which is also why the unversioned `iwantstatusbars` / `iwantWidgets`
  folders are no longer imported. 2.11's scripts still report
  `GetVersion()` 2.10 and every comment in them says 2.10, so 2.10 is the
  API level to code against. There is no in-repo copy to shadow the
  folders any more.
- Runtime: `slw_widget_controller.hasBarsAPI()` probes `iBars.GetAPIVersion()`
  once per bars reset (2.09 and older have no such function, so the call
  errors once into the log and returns 0, which is the detection mechanism)
  and caches the result. Below API 4 the entire NPC-tracking layer is
  disabled: OnUpdate NPC loop, `reloadNpcSlot`, `_restoreNpcLabelsAndIcons`,
  `_reconcileNpcBars`, `_placeOneIconInSlotBar`, `_applyBarVisibilityToLabel`,
  the NPC loops in `reloadWidgets` / `toggleUpdateWidgets`, and the
  label-creation leaf `_ensureNpcLabel`; the assign hotkey refuses with a
  notification (clearing stays allowed), and `reloadWidgets` actively
  releases NPC icons and labels left in the save. Player tracking (slot 0)
  works on any version. The Debug MCM page shows the probe result
  (`$SLW_Iwant_SB_Patch_Check`).
- What 2.10 added that NPC tracking needs: `getBarVisible`,
  `getBarLastChangeTime`, the `_findBarOfIcon` fix (2.09 compares
  `_getBarIcon()` as Bool, and -1 is truthy, so reconciliation would
  duplicate icons every tick), and `loadIcon` guarding `_nextFreeBarPosition`
  against `bar == -1`. Any new 2.10-only iBars call MUST be gated behind
  `hasBarsAPI()`.

## External Mod API Patterns
| Mod | Access pattern |
|-----|---------------|
| MME | Direct global script calls: `MME_Storage.getMilkCurrent(playerRef)` |
| SGO4 | SGO4IF 1.12+ only. `slw_interface_sgo4.getSGO4Database()` resolves the DB via `SGO4_QuestController_Main.Get().Data`; accessors cast the `Quest` to `SGO4_QuestDatabase_Main`. The pre-1.12 `dse_sgo_*` / `dse-soulgem-oven.esp` layout is not supported |
| MAL | 2.0.0+ only (4.0.2), through the C++ API of its DLL: `plugin/src/Mal.cpp`, natives `slw_bridge.HasMalApi()` / `GetMalMilk(actor)` -> `[stored, limit]`, both 0 for an actor MAL does not track. See "MAL API" below |
| Estrus Unified | `EstrusUnifiedAPI` natives (compile stub in `Source/ApiHeaders`, copied from the mod's source): `GetPregnancyType(actor)` 0/1/2/3 = none/chaurus/spider/dwemer, player and NPC alike; the pregnancy module registers itself for `OnEstrusUnifiedPregnancyChanged`. It replaces the three legacy Estrus plugins, whose form-ID blocks stay off while it is present. Source extract: `mods\build\Estrus Unified 1.1` |
| OMania | `OMania` global natives (header `Source/ApiHeaders/OMania.psc`). `slw_config.moduleSetup` sets `OManiaReady` = `slw_util.isOManiaReady()` once per load (`OMania.esp` AND a non-empty `OMania.GetVersion()`; plugin without DLL = every native unbound, and the check itself then logs one error, hence once); both modules and the MCM read the property. No version gate: 4.0.3's DLL reports "0.1.0". Pregnancy (`handleOMania`): `IsPregnant` (true only after implantation) and not `IsCarrier`; `IsGestatingBaby` -> trimesters at progress thirds (progress < 0 = not measured, no trimester), else the egg item from `GetGestationForm` (Skyrim.esm chaurus eggs 0x03AD56 / spider egg 0x09151B / dwarven oil 0x0F11C0, anything else = eggs; OMania's egg list is user-editable JSON); `IsInflated` -> cum inflation. Milk: `IsLactating` + `GetPressure` (a fraction, past 1.0 overfull) taken as the max with the MME/SGO4/MAL sum, not added. OMania's mod events (`OMania_BabyBorn` etc., names from DLL strings, sender unverified) are not used; polling covers it. Source extract: `mods\build\OMania-4.0.3` |
| Survival Mode (3.4.1) | Creation Club `ccQDRSSE001-SurvivalMode.esl`, on every Anniversary install, so the gate is `Survival_ModeEnabled` (0x826) or Update.esm's `Survival_ModeEnabledShared` (0x314A). Levels in the need globals (hunger 0x81A, cold 0x81B, exhaustion 0x816), shown as level over the worst stage's start. The stock scripts hard-code the stages (hunger also has the global 0x805, 770; cold and exhaustion 800) and stop a need's quest (0x894 / 0x896 / 0x899) to switch it off. Survival Mode Improved (`SurvivalModeImproved.esp`, SKSE) strips every script off those quests and runs the needs in its DLL: its switches are `SMI_HungerShouldBeEnabled` / `Cold` / `Exhaustion` (0xF27-0xF29) and its worst stages `Survival_ColdStage5Value` 0xD24 / `Survival_ExhaustionStage5Value` 0xA1B (hunger keeps 0x805, overridden). Since 3.4.4 its `SMI_Current<Need>Stage` globals (hunger 0xA14, cold 0xD1E, exhaustion 0xA1C) are read too: the DLL writes 0-5 while a need runs and -1 when it stops one with the switch still on (a vampire's hunger by its ini, a race without needs, Oblivion, jail; source `NeedBase.h` StopNeed), leaving the value frozen, so a stage below 0 hides the icon. `_initSurvival` runs on every load, so SMI added or removed mid-save is picked up. Extracts (CC scripts decompiled): `mods\build\slw_integrations` |
| iNeed (4.0.4) | `iNeed.esp` 1.95, quest `_SNQuest` 0xD62. The levels exist only as properties of its script (`HungerState`, `ThirstState`, `FatigueState`, 110 full to 0; `EnableMod`). At 0 the globals `_SNHungerPenalty` 0x12DB / `_SNThirstPenalty` 0x4378 / `_SNFatiguePenalty` 0x12DC go on 1-3 (they are -2..0 before): stages 0-5 are the way down, 6-8 the penalties. Need off = rate global 0 (`_SNHungerRate` 0x5933, `_SNThirstRate` 0x5934, `_SNFatigueRate` 0x5932). Disease stage = `_SNDiseaseStage` 0x1E2D2 (0-4); with iNeed's disease setting off its stomach rot is the plain spell 0x3B2D2 |
| Realistic Needs and Diseases (4.0.4) | `RealisticNeedsandDiseases.esp`, globals only. Running = `RND_State` 0x12C4C is 1. Points up from 0 (`RND_HungerPoints` 0x2884, `RND_ThirstPoints` 0x2E07, `RND_SleepPoints` 0xBAC2), thresholds `RND_HungerLevel01-05` 0x2DEA-0x2DEE (5 / 30 / 60 / 120 / 240), `RND_ThirstLevel01-04` 0x2E0B-0x2E0E (40 / 80 / 160 / 240), `RND_SleepLevel01-04` 0xBAC5-0xBAC8 (30 / 60 / 120 / 240): uneven, so each level gets an equal share of the icon. Need off = points per hour 0 (0x2DE7 / 0x2E08 / 0xBAC3). For a vampire it stops hunger and thirst and leaves them at 10, unless `RND_MortalVamp` 0x58239 is 1. Diseases: the vanilla spell stays held, `RND_Disease<name>Stage1` / `Stage2` are added as it progresses |
| Frostfall (4.0.4) | `Frostfall.esp` 3.4+, globals only (no `FrostUtil` calls, so no stubs): `FrostfallRunning` 0x6DCFB (2 on, 1 off), `_Frost_AttributeExposure` 0x183D (0-120, a level every 20, the last from 100, at rest 20), `_Frost_AttributeWetness` 0x6458C (0-750, levels above 200 / 550 / 700 in the script; the header of `GetPlayerWetness` gives other numbers) |
| SexLab Survival (4.0.5) | `SL Survival.esp`, globals and one quest, same FormIDs in 0.685 and 0.809. Addiction pool `_SLS_CumAddictionPool` 0x97F90 (0-550, a tier every 100, the last from 400), hunger `_SLS_CumAddictionHunger` 0x97F91 against `_SLS_CumHunger0-3` 0x98FC6-0x98FC9 (0.5 / 1.3 / 2 / 2.6, times the tier with its beast levels setting on, so read them). `_SLS_CumAddictQuest` 0x97F8F stops when cum addiction is switched off and leaves the globals as they were. Updated per game hour and on a swallow; it also sends `_SLS_CumHungerChange` (not needed, the update pass reads the globals) |
| YPS Immersive Fashion (4.0.6) | `yps-ImmersivePiercing.esp` 6.9.2, quest `YPS01` 0x73BC (carries `yps_PC_MCM` and `YpsPiercingTicker`), lengths in StorageUtil on None. Head hair `YpsCurrentHairLengthStage` 1-21 (0 / missing before one is chosen; also a global of that name, 0x251D24). Body hair `yps_PubicHairStage` / `yps_ArmpitHairStage` 0-5 are written on a CHANGE only: until then the stage is the one flag of `ypsPubicHairStage0..5` / `ypsArmpitHairStage0..5` that is 1. Switches: the properties `HairControlEnabled` / `PubicHairEnabled` / `ArmpitHairEnabled` of `yps_PC_MCM`; their StorageUtil copies (`ypsHairControlEnabled`, ...) are written by `InitPages` BEFORE the setup question sets the properties, and by an MCM click, so they can be stale. Hair control off leaves the length as it was. It sends `yps_HairStageChange` / `yps_PubicHairStageChange` / `yps_ArmpitHairStageChange` (not needed, the update pass reads the values) |
| Advanced Nudity Detection (4.0.6) | `Advanced Nudity Detection.esp` (ESL flag), forms only, same in 4.1.5 and 4.2.0. Ranks are faction ranks: `AND_ModestyFaction` 0x86D (0-7), `AND_TopModestyFaction` 0x8A3 and `AND_BottomModestyFaction` 0x8A4 (0-4); -2 before AND has seen the actor, its menu shows that as Modest. The global `AND_DynamicModesty` 0x86F is 0 off, 1 strict rules, 2 top and bottom rules (from the DLL: every writer, the menu, a load and the mod events, keeps it in step); without Dynamic Feminine Female Modesty Animations (`Modesty_Keyword.esp`) it stays 0 unless another mod enables it through AND's event. AND moves only the ranks of the rules in force, the others go stale, so never show both. The record's rank names say Shameless at 6, the messages and titles Immodest at 6 and Shameless at 7 (only with permanent shameless allowed). NPCs have the same factions, but each its own rule set, kept in the DLL (`AND_MCM.GetFemaleActorData(actor)[9]`), which is why the icons are player only |
| Just Blood (3.4.1) | No scripts: one ability (`Dirty_Spell_Blood1` 0x809, SPID to NPCs, a quest alias for the player) whose four effects (0x885-0x888) are conditioned on health below 0.75 / 0.5 / 0.4 / 0.25 or dead, and off for ghosts, summons and while swimming. Read as the highest of the four effects that is active, through `PO3_SKSEFunctions.GetActiveEffects` when the Papyrus Extender is loaded; without it, as health against those thresholds confirmed by `HasMagicEffect(0x885)` (whether the engine counts a condition-failed ability effect there is not established; that reading is right either way except while swimming) |
| Dirt and Blood (3.4.1) | `Dirt and Blood - Dynamic Visuals.esp`. The player holds one state spell: `Dirty_Spell_Clean` 0x80C, `Dirt1-4` 0x806 / 0x807 / 0x808 / 0x838, or `Blood1-4` 0x809 / 0x80A / 0x80B / 0x839 (dirt level N with blood on it), read with `HasSpell` (added by `AddSpell`). NPCs: the SPID ability 0xDE6 with five effects by health (`Dirty_NPCEffect_Blood1-5` 0x840 / 0x83F / 0x81D / 0x81E / 0x81F, < 0.85 / 0.65 / 0.45 / 0.25 / 0.10) that skip the player's allies (relationship rank 3); allies below 0.6 drink potions 0x835 / 0x834 / 0x827 carrying Blood2-4 for 300 s. Read through `PO3_SKSEFunctions.GetActiveEffects(target, false)`, never `HasMagicEffect`. Dirt and Blood does NOT require po3 (its `Dirty_Script` tests for it and falls back), so `_highestActive` returns 0 without it and `_bloodOn` gives an NPC slot no blood icon when Dirt and Blood is its only source. NPC dirt (0x822) is random decoration by faction / class with `GetRandomPercent` conditions, so it is not read. Extract with sources: `mods\build\slw_integrations\DirtAndBlood` |
| Combat Wound (3.4.1) | Wounds are SlaveTats tattoos in section `Collygon - Wounds` (one per power-attack hit, player and followers), faded and removed by Fade Tattoos after the MCM's duration (6 game hours). Counted with `SlaveTats.query_applied_tattoos` and a `{section}` template (JContainers; the query returns TRUE on an error) |

## MAL API
- MAL 2.0.0 dropped the mod events of 1.x (the user's call: older versions are not supported). Its header is copied unchanged to `plugin/extern/MammariesAndLactation/MAL_API.h`; the README beside it has the source and what was checked against the DLL.
- **The header's own `RequestAPI()` returns null with 2.0.0**: it asks for `RequestMALRAPI`, the DLL exports `RequestMALAPI`. `Mal.cpp` asks for the exported name first, then the header's.
- `Mal.cpp` refuses a DLL older than 2.0.0 (`SKSEPlugin_Version`). Bump that check only if a later header changes the order of the functions.
- `isMALReady()` = the plugin AND `slw_bridge.hasMal()`, which first checks our own DLL's version: an older `SLWidgetsMenu.dll` lacks the natives. Asked again on every load.
- `GetMalMilk` runs on the main thread, as MAL's own natives do: its actor map has no lock. MAL sends no event when milk changes, so it is polled on the update tick, and writes one line to its log per question.
- `_mal_milk_cur` / `_mal_milk_max` in `slw_module_mme` are unused and stay declared: saves hold them.

## Icon States
- `percentToState9NotStrict(int percent)` — maps 0–100% to states 0–8 (used for milk, lactacid)
- `percentToState9(int percent)` — stricter thresholds variant
- `percentToState5(int percent)` — maps to states 0–4
