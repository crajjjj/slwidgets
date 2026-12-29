Scriptname slw_config extends Quest
import slw_util
import slw_log

slw_widget_controller Property widget_controller auto
; 4.0.0: SL Widgets' own status bars, on the modules quest (filled in the plugin)
slw_bars Property bars Auto

; The bars, also for a save whose slw_config was made before the property
; existed, should the plugin's value not reach it: the script sits on the
; modules quest.
slw_bars Function getBars()
	If !bars
		bars = Game.GetFormFromFile(0x000801, "SLWidgets.esp") As slw_bars
	EndIf
	Return bars
EndFunction

slw_module_sla Property module_sla auto
slw_module_apropos_two  property module_apropos_two auto
slw_module_fhu property module_fhu auto
slw_module_mme property module_mme auto
slw_module_slp property module_slp auto
slw_module_pregnancy property module_pregnancy auto
slw_module_paf property module_paf auto
slw_module_sldefeat property module_defeat auto
; 3.0.0: survival, hygiene, hair, baby health, stress, injuries and diseases
slw_module_sunhelm property module_sunhelm auto
slw_module_hygiene property module_hygiene auto
slw_module_sph property module_sph auto
slw_module_baby property module_baby auto
slw_module_stress property module_stress auto
slw_module_health property module_health auto


Int property updateInterval = 5 auto hidden
String property activePreset = "Default" auto hidden
String property activeSettingsPreset = "Default" auto hidden
Bool property slw_stopped = True auto hidden
; SLWidgetsMenu.dll's report at each game load: 1 its pages are up, 2 the
; installed SKSE Menu Framework lacks what they need; 0 no report (yet)
Int property skseMenuReport = 0 auto hidden
; OMania with its DLL, detected once per load in moduleSetup: the check calls
; a native, which logs an unbound-native error each time the DLL is missing
Bool property OManiaReady = false auto hidden

Int _iconColors = 0

Bool property module_sla_arousal = True auto hidden
Bool property module_sla_exposure = True auto hidden
Bool property module_apropos_two_wt = True auto hidden
Bool property module_fhu_cum = True auto hidden
Bool property module_fhu_cum_anal = True auto hidden
Bool property module_fhu_cum_vaginal = True auto hidden
Bool property module_fhu_cum_oral = True auto hidden
Bool property module_mme_milk = True auto hidden
Bool property module_mme_lactacid = True auto hidden
Bool property module_parasites_enabled = True auto hidden
Bool property module_pregnancy_enabled = True auto hidden
Bool property module_paf_pee = True auto hidden
Bool property module_paf_poo = True auto hidden
Bool property module_defeat_enabled = True auto hidden
; 3.0.0 icons, player switches. Dirtiness, wetness and baby health are also
; per NPC slot (MOD_DIRT, MOD_WET, MOD_BABY); the rest are player only. The
; food, thirst, cold and fatigue switches cover every needs mod
; slw_module_sunhelm reads, not SunHelm alone.
Bool property module_sh_food = True auto hidden
Bool property module_sh_thirst = True auto hidden
Bool property module_sh_cold = True auto hidden
Bool property module_sh_fatigue = True auto hidden
Bool property module_dirtiness = True auto hidden
Bool property module_wetness = True auto hidden
Bool property module_sph_pubic = True auto hidden
Bool property module_sph_armpit = True auto hidden
Bool property module_baby_health = True auto hidden
Bool property module_saf_stress = True auto hidden
Bool property module_saf_fear = True auto hidden
Bool property module_injuries = True auto hidden
Bool property module_diseases = True auto hidden
; 4.0.0: carried weight, player only
Bool property module_encumbered = True auto hidden
; 4.0.5: SexLab Survival's cum hunger, player only
Bool property module_craving = True auto hidden
; 4.0.6: YPS Immersive Fashion's head hair length, player only
Bool property module_yps_hair = True auto hidden
; 4.0.6: Advanced Nudity Detection's modesty ranks, player only
Bool property module_and_modesty = True auto hidden
; The switches added since this save was made, up to which version they were
; given their default: a property added to a script an existing save holds can
; come up False there. See _defaultNewSwitches.
Int _switchesVersion = 0
; 3.4.1: Just Blood and Combat Wound, also per NPC slot (MOD_BLOOD, MOD_WOUNDS)
Bool property module_blood = True auto hidden
Bool property module_wounds = True auto hidden
; SLO VE willpower: a bar (iWant Widgets meter), not a status icon. Meter 0 of
; the meter stack, and its switch (isMeterOn(0)), player only.
; Off by default since 3.0.0, like every meter. A save keeps the value it has.
Bool property module_slove_willpower = False auto hidden

; The meter stack (slw_widget_controller): one switch per meter, player only.
; Indexed by meter number, see getMeterPresetKey; slot 0 is unused, willpower keeps
; module_slove_willpower. Lazily created, all off.
Bool[] _meter_use

; NPC tracking — slot 0 is player (handled by widget_controller.PlayerRef), slots 1..N_NPC are NPCs
Actor Property npc1 Auto Hidden
Actor Property npc2 Auto Hidden
Actor Property npc3 Auto Hidden

; Label widget IDs for NPC slots (set when iWant widgets are initialized; -1 = not yet created)
Int Property npc1_labelId = -1 Auto Hidden
Int Property npc2_labelId = -1 Auto Hidden
Int Property npc3_labelId = -1 Auto Hidden

; Custom label text per NPC slot. Empty string falls back to the actor's display name.
String Property npc1_customLabel = "" Auto Hidden
String Property npc2_customLabel = "" Auto Hidden
String Property npc3_customLabel = "" Auto Hidden
; 4.0.0: slots 4-8, indexed by slot (0-3 unused: those keep the properties
; above, which the saves hold)
Actor[] _npcMore
Int[] _npcMoreLabelId
String[] _npcMoreLabel

Function _ensureNpcMore()
	If !_npcMore || _npcMore.Length < 9
		_npcMore = new Actor[9]
		_npcMoreLabelId = Utility.CreateIntArray(9, -1)
		_npcMoreLabel = Utility.CreateStringArray(9, "")
	EndIf
EndFunction

; Hotkey for crosshair-pick assignment (-1 = unset)
Int Property npcHotkey = -1 Auto Hidden

; Per-slot sub-toggle enables. Arrays sized 9 since 4.0.0 (index 0 is the player, 1..8 are NPCs).
; Each parallels a player sub-toggle (module_sla_arousal etc.) so NPCs can opt in
; to specific icons independently of the player.
Bool[] _slot_use_sla_arousal
Bool[] _slot_use_sla_exposure
Bool[] _slot_use_ap2
Bool[] _slot_use_fhu_cum
Bool[] _slot_use_fhu_anal
Bool[] _slot_use_fhu_vaginal
Bool[] _slot_use_fhu_oral
Bool[] _slot_use_mme_milk
Bool[] _slot_use_mme_lactacid
Bool[] _slot_use_slp
Bool[] _slot_use_preg
Bool[] _slot_use_dirt
Bool[] _slot_use_wet
Bool[] _slot_use_baby
Bool[] _slot_use_blood
Bool[] _slot_use_wounds

; Sub-toggle codes for isOnForSlot lookup
Int Property MOD_SLA_AROUSAL = 1 AutoReadOnly
Int Property MOD_SLA_EXPOSURE = 2 AutoReadOnly
Int Property MOD_AP2 = 3 AutoReadOnly
Int Property MOD_FHU_CUM = 4 AutoReadOnly
Int Property MOD_FHU_ANAL = 5 AutoReadOnly
Int Property MOD_FHU_VAGINAL = 6 AutoReadOnly
Int Property MOD_FHU_ORAL = 7 AutoReadOnly
Int Property MOD_MME_MILK = 8 AutoReadOnly
Int Property MOD_MME_LACTACID = 9 AutoReadOnly
Int Property MOD_SLP = 10 AutoReadOnly
Int Property MOD_PREG = 11 AutoReadOnly
Int Property MOD_DIRT = 12 AutoReadOnly
Int Property MOD_WET = 13 AutoReadOnly
Int Property MOD_BABY = 14 AutoReadOnly
Int Property MOD_BLOOD = 15 AutoReadOnly
Int Property MOD_WOUNDS = 16 AutoReadOnly

Event OnInit()
	; a fresh install has every switch at its default; what the player or a
	; preset sets before the first moduleSetup has to stay
	_switchesVersion = 40007
	_ensureSlotToggles()
	If npcHotkey >= 0
		RegisterForKey(npcHotkey)
	EndIf
	; A fresh install (a new game, or the mod added to a save): switch on once
	; iWant Status Bars is up, see autoEnableIfPending. A save that already has
	; this script never runs OnInit again, so one switched off by hand stays off.
	_autoEnablePending = True
	_autoEnablePolls = 0
	RegisterForSingleUpdate(AUTO_ENABLE_POLL_S)
EndEvent

; The poll behind the first run: the ready event is the normal trigger, but
; on a starved VM it can be processed before this mod's OnInit registered for
; it, and iWant never re-sends it within a session. So for about three
; minutes after OnInit the bars are also looked for by form
; (adoptBarsIfReady), and whichever comes first switches the mod on; the
; other finds the flag spent. Gives up quietly when iWant is not installed;
; the event covers the next load then.
;
; Either way the switch waits until iWant has been quiet for
; AUTO_ENABLE_SETTLE_S (3.4.7). On a new game iWant Widgets can send its
; reset twice at once, and iWant Status Bars then runs two _reset()s side by
; side, each ending in a ready event. One that started before the other set
; barsInitialized builds every bar and icon array again, so a switch on the
; first ready event lost its icons, or the Default preset's bar layout
; (skipped while isReady() was false, or written over), at random. Every
; ready event pushes the switch out again (autoEnableWhenSettled).
Float Property AUTO_ENABLE_POLL_S = 10.0 AutoReadOnly Hidden
Int Property AUTO_ENABLE_POLLS = 18 AutoReadOnly Hidden
Float Property AUTO_ENABLE_SETTLE_S = 5.0 AutoReadOnly Hidden
Int _autoEnablePolls = 0

Event OnUpdate()
	If !_autoEnablePending || !slw_stopped
		Return
	EndIf
	slw_widget_controller wc = widget_controller
	If wc.adoptBarsIfReady()
		; half a second of slack: the update fires about as late as it was asked
		If wc.secondsSinceBarsReady() >= AUTO_ENABLE_SETTLE_S - 0.5 && wc.iBars.isReady()
			autoEnableIfPending()
			Return
		EndIf
		_autoEnablePolls += 1
		If _autoEnablePolls < AUTO_ENABLE_POLLS
			RegisterForSingleUpdate(AUTO_ENABLE_SETTLE_S)
		EndIf
		Return
	EndIf
	_autoEnablePolls += 1
	If _autoEnablePolls < AUTO_ENABLE_POLLS
		RegisterForSingleUpdate(AUTO_ENABLE_POLL_S)
	EndIf
EndEvent

; Whether the player is waiting for icons: the mod is on, or about to switch
; itself on for the first time.
Bool Function wantsBars()
	Return !slw_stopped || _autoEnablePending
EndFunction

; The controller's ready handler, on every iWant ready event: the first run
; switches on AUTO_ENABLE_SETTLE_S after the last one (a pending single
; update is replaced, so each event pushes it out), not on the first. A spent
; poll is armed again: every event earns one more look.
Function autoEnableWhenSettled()
	If _autoEnablePending && slw_stopped
		RegisterForSingleUpdate(AUTO_ENABLE_SETTLE_S)
	EndIf
EndFunction

Function _ensureSlotToggles()
	; Player (slot 0) defaults every sub-toggle on. NPCs default to a curated
	; subset that fits in a single 10-position iWant bar at steady state:
	;   SLA Arousal (1) + AP2 (3 icons under one toggle) + FHU Cum total (1)
	;   + MME Milk (1) + Pregnancy (~5 peak) ≈ 10 icons.
	; Other sub-toggles are off by default for NPCs — enabling them per slot
	; can push past the bar cap and overflow into another NPC's bar.
	If !_slot_use_sla_arousal
		_slot_use_sla_arousal = Utility.CreateBoolArray(9, True)
	EndIf
	If !_slot_use_sla_exposure
		_slot_use_sla_exposure = new Bool[9]
		_slot_use_sla_exposure[0] = True
	EndIf
	If !_slot_use_ap2
		_slot_use_ap2 = Utility.CreateBoolArray(9, True)
	EndIf
	If !_slot_use_fhu_cum
		_slot_use_fhu_cum = Utility.CreateBoolArray(9, True)
	EndIf
	If !_slot_use_fhu_anal
		_slot_use_fhu_anal = new Bool[9]
		_slot_use_fhu_anal[0] = True
	EndIf
	If !_slot_use_fhu_vaginal
		_slot_use_fhu_vaginal = new Bool[9]
		_slot_use_fhu_vaginal[0] = True
	EndIf
	If !_slot_use_fhu_oral
		_slot_use_fhu_oral = new Bool[9]
		_slot_use_fhu_oral[0] = True
	EndIf
	If !_slot_use_mme_milk
		_slot_use_mme_milk = Utility.CreateBoolArray(9, True)
	EndIf
	If !_slot_use_mme_lactacid
		_slot_use_mme_lactacid = new Bool[9]
		_slot_use_mme_lactacid[0] = True
	EndIf
	If !_slot_use_slp
		_slot_use_slp = new Bool[9]
		_slot_use_slp[0] = True
	EndIf
	If !_slot_use_preg
		_slot_use_preg = Utility.CreateBoolArray(9, True)
	EndIf
	; 3.0.0: off for NPCs by default, same bar-cap reasoning as above
	If !_slot_use_dirt
		_slot_use_dirt = new Bool[9]
		_slot_use_dirt[0] = True
	EndIf
	If !_slot_use_wet
		_slot_use_wet = new Bool[9]
		_slot_use_wet[0] = True
	EndIf
	If !_slot_use_baby
		_slot_use_baby = new Bool[9]
		_slot_use_baby[0] = True
	EndIf
	; 3.4.1: off for NPCs by default, as the 3.0.0 ones
	If !_slot_use_blood
		_slot_use_blood = new Bool[9]
		_slot_use_blood[0] = True
	EndIf
	If !_slot_use_wounds
		_slot_use_wounds = new Bool[9]
		_slot_use_wounds[0] = True
	EndIf
	; 4.0.0: 8 NPC slots. A save from before holds arrays of 4.
	If _slot_use_sla_arousal.Length < 9
		_slot_use_sla_arousal = Utility.ResizeBoolArray(_slot_use_sla_arousal, 9, True)
	EndIf
	If _slot_use_sla_exposure.Length < 9
		_slot_use_sla_exposure = Utility.ResizeBoolArray(_slot_use_sla_exposure, 9, False)
	EndIf
	If _slot_use_ap2.Length < 9
		_slot_use_ap2 = Utility.ResizeBoolArray(_slot_use_ap2, 9, True)
	EndIf
	If _slot_use_fhu_cum.Length < 9
		_slot_use_fhu_cum = Utility.ResizeBoolArray(_slot_use_fhu_cum, 9, True)
	EndIf
	If _slot_use_fhu_anal.Length < 9
		_slot_use_fhu_anal = Utility.ResizeBoolArray(_slot_use_fhu_anal, 9, False)
	EndIf
	If _slot_use_fhu_vaginal.Length < 9
		_slot_use_fhu_vaginal = Utility.ResizeBoolArray(_slot_use_fhu_vaginal, 9, False)
	EndIf
	If _slot_use_fhu_oral.Length < 9
		_slot_use_fhu_oral = Utility.ResizeBoolArray(_slot_use_fhu_oral, 9, False)
	EndIf
	If _slot_use_mme_milk.Length < 9
		_slot_use_mme_milk = Utility.ResizeBoolArray(_slot_use_mme_milk, 9, True)
	EndIf
	If _slot_use_mme_lactacid.Length < 9
		_slot_use_mme_lactacid = Utility.ResizeBoolArray(_slot_use_mme_lactacid, 9, False)
	EndIf
	If _slot_use_slp.Length < 9
		_slot_use_slp = Utility.ResizeBoolArray(_slot_use_slp, 9, False)
	EndIf
	If _slot_use_preg.Length < 9
		_slot_use_preg = Utility.ResizeBoolArray(_slot_use_preg, 9, True)
	EndIf
	If _slot_use_dirt.Length < 9
		_slot_use_dirt = Utility.ResizeBoolArray(_slot_use_dirt, 9, False)
	EndIf
	If _slot_use_wet.Length < 9
		_slot_use_wet = Utility.ResizeBoolArray(_slot_use_wet, 9, False)
	EndIf
	If _slot_use_baby.Length < 9
		_slot_use_baby = Utility.ResizeBoolArray(_slot_use_baby, 9, False)
	EndIf
	If _slot_use_blood.Length < 9
		_slot_use_blood = Utility.ResizeBoolArray(_slot_use_blood, 9, False)
	EndIf
	If _slot_use_wounds.Length < 9
		_slot_use_wounds = Utility.ResizeBoolArray(_slot_use_wounds, 9, False)
	EndIf
EndFunction

; Per-slot sub-toggles are independent of each other. The only global gate is
; slw_stopped (the master enable/disable). For slot 0 the player's existing
; sub-toggle (module_sla_arousal etc.) is the per-slot toggle; for NPC slots
; the _slot_use_* arrays store the toggle. Module dependency presence is
; checked separately by each module's isInterfaceActive().
Bool Function isOnForSlot(Bool playerSubToggle, Int slot, Int subCode)
	If slw_stopped
		Return False
	EndIf
	If slot == 0
		Return playerSubToggle
	EndIf
	Return getSlotModuleEnable(slot, subCode)
EndFunction

Bool Function getSlotModuleEnable(Int slot, Int subCode)
	_ensureSlotToggles()
	If subCode == MOD_SLA_AROUSAL
		Return _slot_use_sla_arousal[slot]
	ElseIf subCode == MOD_SLA_EXPOSURE
		Return _slot_use_sla_exposure[slot]
	ElseIf subCode == MOD_AP2
		Return _slot_use_ap2[slot]
	ElseIf subCode == MOD_FHU_CUM
		Return _slot_use_fhu_cum[slot]
	ElseIf subCode == MOD_FHU_ANAL
		Return _slot_use_fhu_anal[slot]
	ElseIf subCode == MOD_FHU_VAGINAL
		Return _slot_use_fhu_vaginal[slot]
	ElseIf subCode == MOD_FHU_ORAL
		Return _slot_use_fhu_oral[slot]
	ElseIf subCode == MOD_MME_MILK
		Return _slot_use_mme_milk[slot]
	ElseIf subCode == MOD_MME_LACTACID
		Return _slot_use_mme_lactacid[slot]
	ElseIf subCode == MOD_SLP
		Return _slot_use_slp[slot]
	ElseIf subCode == MOD_PREG
		Return _slot_use_preg[slot]
	ElseIf subCode == MOD_DIRT
		Return _slot_use_dirt[slot]
	ElseIf subCode == MOD_WET
		Return _slot_use_wet[slot]
	ElseIf subCode == MOD_BABY
		Return _slot_use_baby[slot]
	ElseIf subCode == MOD_BLOOD
		Return _slot_use_blood[slot]
	ElseIf subCode == MOD_WOUNDS
		Return _slot_use_wounds[slot]
	EndIf
	Return True
EndFunction

Function setSlotModuleEnable(Int slot, Int subCode, Bool enabled)
	_ensureSlotToggles()
	If subCode == MOD_SLA_AROUSAL
		_slot_use_sla_arousal[slot] = enabled
	ElseIf subCode == MOD_SLA_EXPOSURE
		_slot_use_sla_exposure[slot] = enabled
	ElseIf subCode == MOD_AP2
		_slot_use_ap2[slot] = enabled
	ElseIf subCode == MOD_FHU_CUM
		_slot_use_fhu_cum[slot] = enabled
	ElseIf subCode == MOD_FHU_ANAL
		_slot_use_fhu_anal[slot] = enabled
	ElseIf subCode == MOD_FHU_VAGINAL
		_slot_use_fhu_vaginal[slot] = enabled
	ElseIf subCode == MOD_FHU_ORAL
		_slot_use_fhu_oral[slot] = enabled
	ElseIf subCode == MOD_MME_MILK
		_slot_use_mme_milk[slot] = enabled
	ElseIf subCode == MOD_MME_LACTACID
		_slot_use_mme_lactacid[slot] = enabled
	ElseIf subCode == MOD_SLP
		_slot_use_slp[slot] = enabled
	ElseIf subCode == MOD_PREG
		_slot_use_preg[slot] = enabled
	ElseIf subCode == MOD_DIRT
		_slot_use_dirt[slot] = enabled
	ElseIf subCode == MOD_WET
		_slot_use_wet[slot] = enabled
	ElseIf subCode == MOD_BABY
		_slot_use_baby[slot] = enabled
	ElseIf subCode == MOD_BLOOD
		_slot_use_blood[slot] = enabled
	ElseIf subCode == MOD_WOUNDS
		_slot_use_wounds[slot] = enabled
	EndIf
EndFunction

; --- Meter stack ---

; slw_widget_controller.METER_COUNT too
Int Function getMeterCount()
	Return 10
EndFunction

; Meter numbers, which are also the stack's top-to-bottom order:
; 0 SLO VE willpower, 1 arousal, 2-5 Fill Her Up total / vaginal / anal /
; oral, 6-8 Apropos2 wear and tear vaginal / anal / oral, 9 milk.
; The meter's key in a settings preset. Each is one whole literal: JsonUtil's
; path functions match keys verbatim and case-sensitively, and Papyrus keeps
; one casing per string, so a key built from parts ("meter." + "arousal") can
; come out in another script's casing ("Arousal") and miss the file's key.
; Willpower travels as module_slove_willpower instead.
String Function getMeterPresetKey(Int meter)
	If meter == 1
		Return "meter.arousal"
	ElseIf meter == 2
		Return "meter.fhu_total"
	ElseIf meter == 3
		Return "meter.fhu_vaginal"
	ElseIf meter == 4
		Return "meter.fhu_anal"
	ElseIf meter == 5
		Return "meter.fhu_oral"
	ElseIf meter == 6
		Return "meter.wt_vaginal"
	ElseIf meter == 7
		Return "meter.wt_anal"
	ElseIf meter == 8
		Return "meter.wt_oral"
	ElseIf meter == 9
		Return "meter.milk"
	EndIf
	Return "meter.willpower"
EndFunction

Function _ensureMeterToggles()
	If !_meter_use
		; off until switched on (3.0.0); saves that already hold the array keep it
		_meter_use = Utility.CreateBoolArray(getMeterCount(), False)
	ElseIf _meter_use.Length < getMeterCount()
		; from a save with fewer meters: a new one starts off as well
		_meter_use = Utility.ResizeBoolArray(_meter_use, getMeterCount(), False)
	EndIf
EndFunction

; Willpower's switch predates the stack and stays module_slove_willpower, the
; name existing saves and settings presets know it by.
Bool Function isMeterOn(Int meter)
	If meter == 0
		Return module_slove_willpower
	EndIf
	_ensureMeterToggles()
	Return _meter_use[meter]
EndFunction

Function setMeterOn(Int meter, Bool enabled)
	If meter == 0
		module_slove_willpower = enabled
		Return
	EndIf
	_ensureMeterToggles()
	_meter_use[meter] = enabled
EndFunction

; All switches in one array, for a caller that reads every one of them each
; pass and would otherwise pay a cross-script call per meter. Read only.
Bool[] Function getMeterSwitches()
	_ensureMeterToggles()
	_meter_use[0] = module_slove_willpower
	Return _meter_use
EndFunction

; --- Single icons of a group ---
;
; Wear and tear, parasites and pregnancy have one switch for several icons, and
; each of those icons has a switch of its own below it: one bit per icon, set
; while it is off, so a save from before 4.0.3 (0) shows them all. One set for
; the player, one for all tracked NPCs. Settings presets hold the bits: a new
; icon goes at the end, no number is ever given to another icon.
Int Property GROUP_ICONS = 18 AutoReadOnly Hidden
Int Property GROUP_ICONS_ALL = 262143 AutoReadOnly Hidden
Int _iconsOff = 0
Int _npcIconsOff = 0

; 0-2 wear and tear, 3-5 parasites, 6-17 pregnancy: the icon's name in its module
String Function getGroupIconName(Int index)
	If index == 0
		Return "AP2Vaginal"
	ElseIf index == 1
		Return "AP2Anal"
	ElseIf index == 2
		Return "AP2Oral"
	ElseIf index == 3
		Return "Parasites_SpiderEggs"
	ElseIf index == 4
		Return "Parasites_ChaurusWorm"
	ElseIf index == 5
		Return "Parasites_ChaurusWormVag"
	ElseIf index == 6
		Return "Pregnancy_Basic"
	ElseIf index == 7
		Return "Pregnancy_Trimester1"
	ElseIf index == 8
		Return "Pregnancy_Trimester2"
	ElseIf index == 9
		Return "Pregnancy_Trimester3"
	ElseIf index == 10
		Return "Pregnancy_CumInflation"
	ElseIf index == 11
		Return "Pregnancy_Ovulation"
	ElseIf index == 12
		Return "Pregnancy_Fetus"
	ElseIf index == 13
		Return "Pregnancy_Eggs"
	ElseIf index == 14
		Return "Pregnancy_Spider_Eggs"
	ElseIf index == 15
		Return "Pregnancy_Chaurus_Eggs"
	ElseIf index == 16
		Return "Pregnancy_Dwemer_Spheres"
	EndIf
	Return "Pregnancy_Gems"
EndFunction

; The help text's key is this one + "_Info"
String Function groupIconLabelKey(Int index)
	If index == 0
		Return "$SLW_Icon_WT_Vaginal"
	ElseIf index == 1
		Return "$SLW_Icon_WT_Anal"
	ElseIf index == 2
		Return "$SLW_Icon_WT_Oral"
	ElseIf index == 3
		Return "$SLW_Icon_SLP_SpiderEggs"
	ElseIf index == 4
		Return "$SLW_Icon_SLP_Worm"
	ElseIf index == 5
		Return "$SLW_Icon_SLP_WormVag"
	ElseIf index == 6
		Return "$SLW_Icon_Preg_Basic"
	ElseIf index == 7
		Return "$SLW_Icon_Preg_Trimester1"
	ElseIf index == 8
		Return "$SLW_Icon_Preg_Trimester2"
	ElseIf index == 9
		Return "$SLW_Icon_Preg_Trimester3"
	ElseIf index == 10
		Return "$SLW_Icon_Preg_Cum"
	ElseIf index == 11
		Return "$SLW_Icon_Preg_Ovulation"
	ElseIf index == 12
		Return "$SLW_Icon_Preg_Fetus"
	ElseIf index == 13
		Return "$SLW_Icon_Preg_Eggs"
	ElseIf index == 14
		Return "$SLW_Icon_Preg_SpiderEggs"
	ElseIf index == 15
		Return "$SLW_Icon_Preg_ChaurusEggs"
	ElseIf index == 16
		Return "$SLW_Icon_Preg_Spheres"
	EndIf
	Return "$SLW_Icon_Preg_Gems"
EndFunction

; Plain arithmetic in these four: no call out, so two switches clicked in one
; go cannot write over each other's bit.
Int Function _iconsOffFor(Bool npc)
	If npc
		Return _npcIconsOff
	EndIf
	Return _iconsOff
EndFunction

Int Function _iconBit(Int index)
	Int value = 1
	While index > 0
		value *= 2
		index -= 1
	EndWhile
	Return value
EndFunction

Bool Function isGroupIconOn(Int index, Bool npc)
	Return (_iconsOffFor(npc) / _iconBit(index)) % 2 == 0
EndFunction

Function setGroupIconOn(Int index, Bool npc, Bool enabled)
	If isGroupIconOn(index, npc) == enabled
		Return
	EndIf
	Int change = _iconBit(index)
	If enabled
		change = 0 - change
	EndIf
	If npc
		_npcIconsOff += change
	Else
		_iconsOff += change
	EndIf
EndFunction

; Whether an icon, by its name on that slot, is switched off by itself
Bool Function _isIconOff(String iconName, Int slot)
	Int off = _iconsOffFor(slot > 0)
	Int index = 0
	While off > 0
		If off % 2 == 1 && iconName == getIconNameForSlot(getGroupIconName(index), slot)
			Return True
		EndIf
		off /= 2
		index += 1
	EndWhile
	Return False
EndFunction

; The icons switched off by themselves leave the bars; loadIconForSlot keeps
; them from coming back.
Function _releaseOffIcons(slw_bars iBars, Int slot)
	Int off = _iconsOffFor(slot > 0)
	Int index = 0
	While off > 0
		If off % 2 == 1
			iBars.releaseIcon(slwGetModName(), getIconNameForSlot(getGroupIconName(index), slot))
		EndIf
		off /= 2
		index += 1
	EndWhile
EndFunction

; Loads an icon for a slot: the player's goes where the player last put it
; (else the first player bar with room), an NPC slot's straight into that
; slot's two bars. -4 for an icon that is switched off by itself; what else
; comes back is slw_bars.loadIcon's.
Int Function loadIconForSlot(slw_bars iBars, String iconName, String[] stateNames, String[] files, Int[] r, Int[] g, Int[] b, Int[] a, Int slot)
	If _isIconOff(iconName, slot)
		Return -4
	EndIf
	If slot == 0 || !widget_controller
		Return iBars.loadIcon(slwGetModName(), iconName, stateNames, files, r, g, b, a)
	EndIf
	Int primary = widget_controller._getBarForSlot(slot)
	Return iBars.loadIconInBar(iconName, files, r, g, b, a, primary, primary + 1)
EndFunction

; --- NPC slot management ---

Actor Function getNpcSlot(Int slot)
	If slot == 1
		Return npc1
	ElseIf slot == 2
		Return npc2
	ElseIf slot == 3
		Return npc3
	ElseIf slot >= 4 && slot <= 8
		_ensureNpcMore()
		Return _npcMore[slot]
	EndIf
	Return None
EndFunction

Function setNpcSlot(Int slot, Actor a)
	If slot == 1
		npc1 = a
	ElseIf slot == 2
		npc2 = a
	ElseIf slot == 3
		npc3 = a
	ElseIf slot >= 4 && slot <= 8
		_ensureNpcMore()
		_npcMore[slot] = a
	EndIf
EndFunction

Int Function getNpcLabelId(Int slot)
	If slot == 1
		Return npc1_labelId
	ElseIf slot == 2
		Return npc2_labelId
	ElseIf slot == 3
		Return npc3_labelId
	ElseIf slot >= 4 && slot <= 8
		_ensureNpcMore()
		Return _npcMoreLabelId[slot]
	EndIf
	Return -1
EndFunction

Function setNpcLabelId(Int slot, Int id)
	If slot == 1
		npc1_labelId = id
	ElseIf slot == 2
		npc2_labelId = id
	ElseIf slot == 3
		npc3_labelId = id
	ElseIf slot >= 4 && slot <= 8
		_ensureNpcMore()
		_npcMoreLabelId[slot] = id
	EndIf
EndFunction

String Function getNpcCustomLabel(Int slot)
	If slot == 1
		Return npc1_customLabel
	ElseIf slot == 2
		Return npc2_customLabel
	ElseIf slot == 3
		Return npc3_customLabel
	ElseIf slot >= 4 && slot <= 8
		_ensureNpcMore()
		Return _npcMoreLabel[slot]
	EndIf
	Return ""
EndFunction

Function setNpcCustomLabel(Int slot, String text)
	If slot == 1
		npc1_customLabel = text
	ElseIf slot == 2
		npc2_customLabel = text
	ElseIf slot == 3
		npc3_customLabel = text
	ElseIf slot >= 4 && slot <= 8
		_ensureNpcMore()
		_npcMoreLabel[slot] = text
	EndIf
EndFunction

; Returns slot index where this actor is already tracked, or 0 if not.
Int Function findNpcSlot(Actor a)
	If !a
		Return 0
	EndIf
	If a == npc1
		Return 1
	ElseIf a == npc2
		Return 2
	ElseIf a == npc3
		Return 3
	EndIf
	_ensureNpcMore()
	Int slot = 4
	While slot <= 8
		If _npcMore[slot] == a
			Return slot
		EndIf
		slot += 1
	EndWhile
	Return 0
EndFunction

; Returns first empty NPC slot index (1..N_NPC), or 0 if none.
Int Function findFirstEmptyNpcSlot()
	If !npc1
		Return 1
	EndIf
	If !npc2
		Return 2
	EndIf
	If !npc3
		Return 3
	EndIf
	_ensureNpcMore()
	Int slot = 4
	While slot <= 8
		If !_npcMore[slot]
			Return slot
		EndIf
		slot += 1
	EndWhile
	Return 0
EndFunction

Function setHotkey(Int keyCode)
	If npcHotkey >= 0
		UnregisterForKey(npcHotkey)
	EndIf
	npcHotkey = keyCode
	If npcHotkey >= 0
		RegisterForKey(npcHotkey)
	EndIf
EndFunction

Event OnKeyDown(Int keyCode)
	If keyCode != npcHotkey
		Return
	EndIf
	; Refuse when mod is disabled — otherwise we'd create a name label with no
	; icons under it (modules early-return when stopped).
	If slw_stopped
		Debug.Notification("SLWidgets: enable the mod first (SKSE menu, SL Widgets, General)")
		Return
	EndIf
	; Block hotkey while any menu is open (MCM, inventory, magic, container,
	; loading, main menu, dialogue, etc.) and while the player isn't loaded.
	If Utility.IsInMenuMode()
		Return
	EndIf
	Actor player = Game.GetPlayer()
	If !player || !player.Is3DLoaded()
		Return
	EndIf
	ObjectReference target = Game.GetCurrentCrosshairRef()
	If !target
		Return
	EndIf
	Actor a = target As Actor
	If !a || a == player
		Return
	EndIf
	; If actor already tracked, toggle off (clear that slot).
	Int existing = findNpcSlot(a)
	If existing > 0
		clearNpcSlot(existing)
		Debug.Notification("SLWidgets: cleared NPC slot " + existing + " (" + a.GetDisplayName() + ")")
		Return
	EndIf
	; no bars yet (hasBarsAPI), so nothing to put the icons in
	If widget_controller && !widget_controller.hasBarsAPI()
		Debug.Notification("SLWidgets: the status bars are not up yet, try again in a moment")
		Return
	EndIf
	; Otherwise assign to first empty slot, or refuse if all full.
	Int empty = findFirstEmptyNpcSlot()
	If empty == 0
		Debug.Notification("SLWidgets: All NPC slots full - clear one on the SKSE menu's NPC Tracking page.")
		Return
	EndIf
	setNpcSlot(empty, a)
	Debug.Notification("SLWidgets: tracking " + a.GetDisplayName() + " in NPC slot " + empty)
	; Trigger reload so icons for the new slot get registered
	If widget_controller
		widget_controller.reloadNpcSlot(empty)
	EndIf
EndEvent

Function clearNpcSlot(Int slot)
	Actor a = getNpcSlot(slot)
	setNpcSlot(slot, None)
	If widget_controller
		widget_controller.releaseNpcSlot(slot)
	EndIf
EndFunction

; Once per save and version: new switches start on, as on a fresh install.
; Bump the number with the next switch and set only that one.
Function _defaultNewSwitches()
	If _switchesVersion < 40000
		_switchesVersion = 40000
		module_encumbered = True
	EndIf
	If _switchesVersion < 40005
		_switchesVersion = 40005
		module_craving = True
	EndIf
	If _switchesVersion < 40006
		_switchesVersion = 40006
		module_yps_hair = True
	EndIf
	If _switchesVersion < 40007
		_switchesVersion = 40007
		module_and_modesty = True
	EndIf
EndFunction

Function moduleSetup()
	_defaultNewSwitches()
	OManiaReady = isOManiaReady()
	module_sla.moduleSetup()
	module_apropos_two.moduleSetup()
	module_fhu.moduleSetup()
	module_mme.moduleSetup()
	module_slp.moduleSetup()
	module_pregnancy.moduleSetup()
	module_paf.moduleSetup()
	module_defeat.moduleSetup()
	module_sunhelm.moduleSetup()
	module_hygiene.moduleSetup()
	module_sph.moduleSetup()
	module_baby.moduleSetup()
	module_stress.moduleSetup()
	module_health.moduleSetup()
EndFunction

;force modules to reinit after restart
Function moduleReset()
	module_sla.moduleReset()
	module_apropos_two.moduleReset()
	module_fhu.moduleReset()
	module_mme.moduleReset()
	module_slp.moduleReset()
	module_pregnancy.moduleReset()
	module_paf.moduleReset()
	module_defeat.moduleReset()
	module_sunhelm.moduleReset()
	module_hygiene.moduleReset()
	module_sph.moduleReset()
	module_baby.moduleReset()
	module_stress.moduleReset()
	module_health.moduleReset()
EndFunction

; The modules that track NPCs get every slot; the player-only ones (PAF,
; Defeat, and of the 3.0.0 set SunHelm, SPH, Stress and Fear, injuries and
; diseases) only slot 0.
Function moduleWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
	_releaseOffIcons(iBars, slot)
	module_sla.onWidgetToggleUpdate(iBars, target, slot)
	module_apropos_two.onWidgetToggleUpdate(iBars, target, slot)
	module_fhu.onWidgetToggleUpdate(iBars, target, slot)
	module_mme.onWidgetToggleUpdate(iBars, target, slot)
	module_slp.onWidgetToggleUpdate(iBars, target, slot)
	module_pregnancy.onWidgetToggleUpdate(iBars, target, slot)
	module_hygiene.onWidgetToggleUpdate(iBars, target, slot)
	module_baby.onWidgetToggleUpdate(iBars, target, slot)
	If slot == 0
		module_paf.onWidgetToggleUpdate(iBars, target, slot)
		module_defeat.onWidgetToggleUpdate(iBars, target, slot)
		module_sunhelm.onWidgetToggleUpdate(iBars, target, slot)
		module_sph.onWidgetToggleUpdate(iBars, target, slot)
		module_stress.onWidgetToggleUpdate(iBars, target, slot)
		module_health.onWidgetToggleUpdate(iBars, target, slot)
	EndIf
EndFunction

;doesn't work async with ibars
Function moduleWidgetReload(slw_bars iBars, Actor target, Int slot)
	module_sla.onWidgetReload(iBars, target, slot)
	module_apropos_two.onWidgetReload(iBars, target, slot)
	module_fhu.onWidgetReload(iBars, target, slot)
	module_mme.onWidgetReload(iBars, target, slot)
	module_slp.onWidgetReload(iBars, target, slot)
	module_pregnancy.onWidgetReload(iBars, target, slot)
	module_hygiene.onWidgetReload(iBars, target, slot)
	module_baby.onWidgetReload(iBars, target, slot)
	If slot == 0
		module_paf.onWidgetReload(iBars, target, slot)
		module_defeat.onWidgetReload(iBars, target, slot)
		module_sunhelm.onWidgetReload(iBars, target, slot)
		module_sph.onWidgetReload(iBars, target, slot)
		module_stress.onWidgetReload(iBars, target, slot)
		module_health.onWidgetReload(iBars, target, slot)
	EndIf
EndFunction

;doesn't work async with ibars
Function moduleWidgetStateUpdate(slw_bars iBars, Actor target, Int slot)
	module_sla.onWidgetStatusUpdate(iBars, target, slot)
	module_apropos_two.onWidgetStatusUpdate(iBars, target, slot)
	module_fhu.onWidgetStatusUpdate(iBars, target, slot)
	module_mme.onWidgetStatusUpdate(iBars, target, slot)
	module_slp.onWidgetStatusUpdate(iBars, target, slot)
	module_pregnancy.onWidgetStatusUpdate(iBars, target, slot)
	module_hygiene.onWidgetStatusUpdate(iBars, target, slot)
	module_baby.onWidgetStatusUpdate(iBars, target, slot)
	If slot == 0
		module_paf.onWidgetStatusUpdate(iBars, target, slot)
		module_defeat.onWidgetStatusUpdate(iBars, target, slot)
		module_sunhelm.onWidgetStatusUpdate(iBars, target, slot)
		module_sph.onWidgetStatusUpdate(iBars, target, slot)
		module_stress.onWidgetStatusUpdate(iBars, target, slot)
		module_health.onWidgetStatusUpdate(iBars, target, slot)
	EndIf
EndFunction

;disable toggles if module is not ready because of dependency check
;deprecated
Function moduleSyncConfig()
	if !module_sla.isInterfaceActive() 
		module_sla_arousal = false
		module_sla_exposure = false
	endIf
	
	if !module_apropos_two.isInterfaceActive()
		module_apropos_two_wt = false
	endIf

	if !module_fhu.isInterfaceActive()
		module_fhu_cum = false
		module_fhu_cum_anal = false
		module_fhu_cum_vaginal = false
		module_fhu_cum_oral = false
	endIf

	if !module_mme.isInterfaceActive()
		module_mme_milk = false
		module_mme_lactacid = false
	endIf

	if !module_slp.isInterfaceActive()
		module_parasites_enabled = false
	endIf

	if !module_pregnancy.isInterfaceActive()
		module_pregnancy_enabled = false
	endIf

	if !module_paf.isInterfaceActive()
		module_paf_pee = false
		module_paf_poo = false
	endIf

	if !module_defeat.isInterfaceActive()
		module_defeat_enabled = false
	endIf
	
EndFunction

;to deal with upgrades later
;Not used
Function SetDefaults()
	WriteLog("Setting Defaults")
	slw_stopped = False
    updateInterval = 5

	module_sla_arousal = True
    module_sla_exposure = True
	module_apropos_two_wt = True
	module_fhu_cum = True
	module_fhu_cum_anal = True
	module_fhu_cum_vaginal = True
	module_fhu_cum_oral= True
	module_mme_milk = True
	module_mme_lactacid = True
	module_parasites_enabled = True
	module_pregnancy_enabled = True
	module_paf_pee = True
	module_paf_poo = True
	module_defeat_enabled = True
	module_sh_food = True
	module_sh_thirst = True
	module_sh_cold = True
	module_sh_fatigue = True
	module_dirtiness = True
	module_wetness = True
	module_sph_pubic = True
	module_sph_armpit = True
	module_baby_health = True
	module_saf_stress = True
	module_saf_fear = True
	module_injuries = True
	module_diseases = True
	module_encumbered = True
	module_craving = True
	module_yps_hair = True
	module_and_modesty = True
	module_blood = True
	module_wounds = True
EndFunction

Function DisableWidgets()
	WriteLog("Disabling widgets")
	slw_stopped = True
	updateInterval = 5

	module_sla_arousal = false
    module_sla_exposure = false
	module_apropos_two_wt = false
	module_fhu_cum = false
	module_fhu_cum_anal = false
	module_fhu_cum_vaginal = false
	module_fhu_cum_oral = false
	module_mme_milk = false
	module_mme_lactacid = false
	module_parasites_enabled = false
	module_pregnancy_enabled = false
	module_paf_pee = false
	module_paf_poo = false
	module_defeat_enabled = false
	module_sh_food = false
	module_sh_thirst = false
	module_sh_cold = false
	module_sh_fatigue = false
	module_dirtiness = false
	module_wetness = false
	module_sph_pubic = false
	module_sph_armpit = false
	module_baby_health = false
	module_saf_stress = false
	module_saf_fear = false
	module_injuries = false
	module_diseases = false
	module_encumbered = false
	module_craving = false
	module_yps_hair = false
	module_and_modesty = false
	module_blood = false
	module_wounds = false
EndFunction

Bool function isOn(bool prop)
	return !slw_stopped && prop
endFunction

Function loadPreset(String presetName)
	If _iconColors
		JValue.release(_iconColors)
		_iconColors = 0
	EndIf
	_iconColors = JValue.readFromFile("Data/SKSE/Plugins/SlWidgets/IconPresets/" + presetName + ".json")
	If _iconColors
		JValue.retain(_iconColors)
	EndIf
EndFunction

Function ApplyIconColors(String iconKey, Int[] r, Int[] g, Int[] b, Int[] a)
	If !_iconColors
		Return
	EndIf
	String base = "." + iconKey + "."
	Int jR = JValue.solveObj(_iconColors, base + "r")
	Int jG = JValue.solveObj(_iconColors, base + "g")
	Int jB = JValue.solveObj(_iconColors, base + "b")
	Int jA = JValue.solveObj(_iconColors, base + "a")
	If !jR && !jG && !jB && !jA
		Return
	EndIf
	Int i = 0
	If jR
		Int[] pR = JArray.asIntArray(jR)
		While i < r.Length && i < pR.Length
			If pR[i] >= 0
				r[i] = pR[i]
			EndIf
			i = i + 1
		EndWhile
	EndIf
	i = 0
	If jG
		Int[] pG = JArray.asIntArray(jG)
		While i < g.Length && i < pG.Length
			If pG[i] >= 0
				g[i] = pG[i]
			EndIf
			i = i + 1
		EndWhile
	EndIf
	i = 0
	If jB
		Int[] pB = JArray.asIntArray(jB)
		While i < b.Length && i < pB.Length
			If pB[i] >= 0
				b[i] = pB[i]
			EndIf
			i = i + 1
		EndWhile
	EndIf
	i = 0
	If jA
		Int[] pA = JArray.asIntArray(jA)
		While i < a.Length && i < pA.Length
			If pA[i] >= 0
				a[i] = pA[i]
			EndIf
			i = i + 1
		EndWhile
	EndIf
EndFunction

String[] Function getPresetNames()
	String dir = "Data/SKSE/Plugins/SlWidgets/IconPresets"
	String[] names = MiscUtil.FilesInFolder(dir, ".json")
	If !names || names.Length == 0
		String[] fallback = new String[1]
		fallback[0] = "Default"
		Return fallback
	EndIf
	Int i = 0
	While i < names.Length
		String fn = names[i]
		Int len = StringUtil.GetLength(fn)
		If len > 5
			names[i] = StringUtil.Substring(fn, 0, len - 5)
		EndIf
		i = i + 1
	EndWhile
	Return names
EndFunction

String[] Function getSettingsPresetNames()
	String dir = "Data/SKSE/Plugins/SlWidgets/SettingsPresets"
	String[] names = MiscUtil.FilesInFolder(dir, ".json")
	If !names || names.Length == 0
		String[] fallback = new String[1]
		fallback[0] = "Default"
		Return fallback
	EndIf
	Int i = 0
	While i < names.Length
		String fn = names[i]
		Int len = StringUtil.GetLength(fn)
		If len > 5
			names[i] = StringUtil.Substring(fn, 0, len - 5)
		EndIf
		i = i + 1
	EndWhile
	Return names
EndFunction

Bool Function loadSettingsPreset(String presetName)
	String path = "..\\SlWidgets\\SettingsPresets\\" + presetName
	If !jsonutil.IsGood(path)
		WriteLog("SLWidgets: Can't load settings preset '" + presetName + "'. Errors: {" + jsonutil.getErrors(path) + "}", 2)
		Return false
	EndIf
	updateInterval = jsonutil.GetPathIntValue(path, "updateInterval", updateInterval)
	activePreset = jsonutil.GetPathStringValue(path, "activePreset", activePreset)
	module_sla_arousal = jsonutil.GetPathBoolValue(path, "module_sla_arousal", module_sla_arousal)
	module_sla_exposure = jsonutil.GetPathBoolValue(path, "module_sla_exposure", module_sla_exposure)
	module_apropos_two_wt = jsonutil.GetPathBoolValue(path, "module_apropos_two_wt", module_apropos_two_wt)
	module_fhu_cum = jsonutil.GetPathBoolValue(path, "module_fhu_cum", module_fhu_cum)
	module_fhu_cum_anal = jsonutil.GetPathBoolValue(path, "module_fhu_cum_anal", module_fhu_cum_anal)
	module_fhu_cum_vaginal = jsonutil.GetPathBoolValue(path, "module_fhu_cum_vaginal", module_fhu_cum_vaginal)
	module_fhu_cum_oral = jsonutil.GetPathBoolValue(path, "module_fhu_cum_oral", module_fhu_cum_oral)
	module_mme_milk = jsonutil.GetPathBoolValue(path, "module_mme_milk", module_mme_milk)
	module_mme_lactacid = jsonutil.GetPathBoolValue(path, "module_mme_lactacid", module_mme_lactacid)
	module_parasites_enabled = jsonutil.GetPathBoolValue(path, "module_parasites_enabled", module_parasites_enabled)
	module_pregnancy_enabled = jsonutil.GetPathBoolValue(path, "module_pregnancy_enabled", module_pregnancy_enabled)
	module_paf_pee = jsonutil.GetPathBoolValue(path, "module_paf_pee", module_paf_pee)
	module_paf_poo = jsonutil.GetPathBoolValue(path, "module_paf_poo", module_paf_poo)
	module_defeat_enabled = jsonutil.GetPathBoolValue(path, "module_defeat_enabled", module_defeat_enabled)
	module_slove_willpower = jsonutil.GetPathBoolValue(path, "module_slove_willpower", module_slove_willpower)
	module_sh_food = jsonutil.GetPathBoolValue(path, "module_sh_food", module_sh_food)
	module_sh_thirst = jsonutil.GetPathBoolValue(path, "module_sh_thirst", module_sh_thirst)
	module_sh_cold = jsonutil.GetPathBoolValue(path, "module_sh_cold", module_sh_cold)
	module_sh_fatigue = jsonutil.GetPathBoolValue(path, "module_sh_fatigue", module_sh_fatigue)
	module_dirtiness = jsonutil.GetPathBoolValue(path, "module_dirtiness", module_dirtiness)
	module_wetness = jsonutil.GetPathBoolValue(path, "module_wetness", module_wetness)
	module_sph_pubic = jsonutil.GetPathBoolValue(path, "module_sph_pubic", module_sph_pubic)
	module_sph_armpit = jsonutil.GetPathBoolValue(path, "module_sph_armpit", module_sph_armpit)
	module_baby_health = jsonutil.GetPathBoolValue(path, "module_baby_health", module_baby_health)
	module_saf_stress = jsonutil.GetPathBoolValue(path, "module_saf_stress", module_saf_stress)
	module_saf_fear = jsonutil.GetPathBoolValue(path, "module_saf_fear", module_saf_fear)
	module_injuries = jsonutil.GetPathBoolValue(path, "module_injuries", module_injuries)
	module_diseases = jsonutil.GetPathBoolValue(path, "module_diseases", module_diseases)
	module_encumbered = jsonutil.GetPathBoolValue(path, "module_encumbered", module_encumbered)
	module_craving = jsonutil.GetPathBoolValue(path, "module_craving", module_craving)
	module_yps_hair = jsonutil.GetPathBoolValue(path, "module_yps_hair", module_yps_hair)
	module_and_modesty = jsonutil.GetPathBoolValue(path, "module_and_modesty", module_and_modesty)
	module_blood = jsonutil.GetPathBoolValue(path, "module_blood", module_blood)
	module_wounds = jsonutil.GetPathBoolValue(path, "module_wounds", module_wounds)
	_iconsOff = _presetInt(path, "icons.off", _iconsOff, 0, GROUP_ICONS_ALL)
	_npcIconsOff = _presetInt(path, "icons.npcoff", _npcIconsOff, 0, GROUP_ICONS_ALL)
	_loadMeterSettings(path)
	_loadLayoutSettings(path)
	_loadNpcSlotToggles(path)
	Return true
EndFunction

; Everything on the Meters page: which meters are on, how they show, and the
; stack's place and size. Willpower's switch travels as module_slove_willpower,
; so the loops start at meter 1. A preset without these keys (older ones, the
; shipped ones) leaves the current values alone.
Function _loadMeterSettings(String path)
	_ensureMeterToggles()
	Int i = 1
	While i < getMeterCount()
		_meter_use[i] = jsonutil.GetPathBoolValue(path, getMeterPresetKey(i), _meter_use[i])
		i += 1
	EndWhile
	slw_widget_controller wc = widget_controller
	If !wc
		Return
	EndIf
	wc.metersAlwaysShow = jsonutil.GetPathBoolValue(path, "meters.alwaysshow", wc.metersAlwaysShow)
	; A preset is a file anyone can edit: held to the MCM's slider ranges, so a
	; 0 cannot make every meter invisible (no hold time, zero size).
	wc.metersHoldSeconds = clampInt(jsonutil.GetPathIntValue(path, "meters.holdseconds", wc.metersHoldSeconds), 2, 120)
	; Only a real move goes through the layout setter: it rebuilds the stack
	; and shows it for half a minute at the new place. A key the file lacks
	; leaves its value alone. The ranges are the Positions page's.
	Int x = _presetInt(path, "meters.x", wc.metersX, -1280, 2559)
	Int y = _presetInt(path, "meters.y", wc.metersY, -720, 719)
	Int scale = _presetInt(path, "meters.scale", wc.metersScale, 20, 200)
	If x != wc.metersX || y != wc.metersY || scale != wc.metersScale
		wc.setMetersLayout(x, y, scale)
	EndIf
	Int style = _presetInt(path, "meters.style", wc.metersStyle, 0, 7)
	If style != wc.metersStyle
		wc.setMetersStyle(style)
	EndIf
	Bool upright = jsonutil.GetPathBoolValue(path, "meters.upright", wc.metersUpright)
	If upright != wc.metersUpright
		wc.setMetersUpright(upright)
	EndIf
EndFunction


Function _saveMeterSettings(String path)
	_ensureMeterToggles()
	Int i = 1
	While i < getMeterCount()
		jsonutil.SetPathIntValue(path, getMeterPresetKey(i), _meter_use[i] as Int)
		i += 1
	EndWhile
	slw_widget_controller wc = widget_controller
	If !wc
		Return
	EndIf
	jsonutil.SetPathIntValue(path, "meters.alwaysshow", wc.metersAlwaysShow as Int)
	jsonutil.SetPathIntValue(path, "meters.holdseconds", wc.metersHoldSeconds)
	jsonutil.SetPathIntValue(path, "meters.x", wc.metersX)
	jsonutil.SetPathIntValue(path, "meters.y", wc.metersY)
	jsonutil.SetPathIntValue(path, "meters.scale", wc.metersScale)
	jsonutil.SetPathIntValue(path, "meters.style", wc.metersStyle)
	jsonutil.SetPathIntValue(path, "meters.upright", wc.metersUpright as Int)
EndFunction

; The preset key of a 3.0.0+ NPC toggle, as one whole literal per slot: the
; parts "dirt" / "wet" / "baby" are common words, and a string built from
; parts can take another script's casing from Papyrus' string pool and then
; miss the file's key (JsonUtil path functions are case-sensitive).
String Function _npcPresetKey(Int slot, Int subCode)
	If subCode == MOD_DIRT
		If slot == 1
			Return "npc.1.dirt"
		ElseIf slot == 2
			Return "npc.2.dirt"
		ElseIf slot == 3
			Return "npc.3.dirt"
		ElseIf slot == 4
			Return "npc.4.dirt"
		ElseIf slot == 5
			Return "npc.5.dirt"
		ElseIf slot == 6
			Return "npc.6.dirt"
		ElseIf slot == 7
			Return "npc.7.dirt"
		EndIf
		Return "npc.8.dirt"
	ElseIf subCode == MOD_WET
		If slot == 1
			Return "npc.1.wet"
		ElseIf slot == 2
			Return "npc.2.wet"
		ElseIf slot == 3
			Return "npc.3.wet"
		ElseIf slot == 4
			Return "npc.4.wet"
		ElseIf slot == 5
			Return "npc.5.wet"
		ElseIf slot == 6
			Return "npc.6.wet"
		ElseIf slot == 7
			Return "npc.7.wet"
		EndIf
		Return "npc.8.wet"
	ElseIf subCode == MOD_BLOOD
		If slot == 1
			Return "npc.1.blood"
		ElseIf slot == 2
			Return "npc.2.blood"
		ElseIf slot == 3
			Return "npc.3.blood"
		ElseIf slot == 4
			Return "npc.4.blood"
		ElseIf slot == 5
			Return "npc.5.blood"
		ElseIf slot == 6
			Return "npc.6.blood"
		ElseIf slot == 7
			Return "npc.7.blood"
		EndIf
		Return "npc.8.blood"
	ElseIf subCode == MOD_WOUNDS
		If slot == 1
			Return "npc.1.wounds"
		ElseIf slot == 2
			Return "npc.2.wounds"
		ElseIf slot == 3
			Return "npc.3.wounds"
		ElseIf slot == 4
			Return "npc.4.wounds"
		ElseIf slot == 5
			Return "npc.5.wounds"
		ElseIf slot == 6
			Return "npc.6.wounds"
		ElseIf slot == 7
			Return "npc.7.wounds"
		EndIf
		Return "npc.8.wounds"
	EndIf
	If slot == 1
		Return "npc.1.baby"
	ElseIf slot == 2
		Return "npc.2.baby"
	ElseIf slot == 3
		Return "npc.3.baby"
	ElseIf slot == 4
		Return "npc.4.baby"
	ElseIf slot == 5
		Return "npc.5.baby"
	ElseIf slot == 6
		Return "npc.6.baby"
	ElseIf slot == 7
		Return "npc.7.baby"
	EndIf
	Return "npc.8.baby"
EndFunction

Function _loadNpcSlotToggles(String path)
	_ensureSlotToggles()
	Int slot = 1
	While slot <= 8
		String base = "npc." + slot + "."
		_slot_use_sla_arousal[slot] = jsonutil.GetPathBoolValue(path, base + "sla_arousal", _slot_use_sla_arousal[slot])
		_slot_use_sla_exposure[slot] = jsonutil.GetPathBoolValue(path, base + "sla_exposure", _slot_use_sla_exposure[slot])
		_slot_use_ap2[slot] = jsonutil.GetPathBoolValue(path, base + "ap2", _slot_use_ap2[slot])
		_slot_use_fhu_cum[slot] = jsonutil.GetPathBoolValue(path, base + "fhu_cum", _slot_use_fhu_cum[slot])
		_slot_use_fhu_anal[slot] = jsonutil.GetPathBoolValue(path, base + "fhu_anal", _slot_use_fhu_anal[slot])
		_slot_use_fhu_vaginal[slot] = jsonutil.GetPathBoolValue(path, base + "fhu_vaginal", _slot_use_fhu_vaginal[slot])
		_slot_use_fhu_oral[slot] = jsonutil.GetPathBoolValue(path, base + "fhu_oral", _slot_use_fhu_oral[slot])
		_slot_use_mme_milk[slot] = jsonutil.GetPathBoolValue(path, base + "mme_milk", _slot_use_mme_milk[slot])
		_slot_use_mme_lactacid[slot] = jsonutil.GetPathBoolValue(path, base + "mme_lactacid", _slot_use_mme_lactacid[slot])
		_slot_use_slp[slot] = jsonutil.GetPathBoolValue(path, base + "slp", _slot_use_slp[slot])
		_slot_use_preg[slot] = jsonutil.GetPathBoolValue(path, base + "preg", _slot_use_preg[slot])
		_slot_use_dirt[slot] = jsonutil.GetPathBoolValue(path, _npcPresetKey(slot, MOD_DIRT), _slot_use_dirt[slot])
		_slot_use_wet[slot] = jsonutil.GetPathBoolValue(path, _npcPresetKey(slot, MOD_WET), _slot_use_wet[slot])
		_slot_use_baby[slot] = jsonutil.GetPathBoolValue(path, _npcPresetKey(slot, MOD_BABY), _slot_use_baby[slot])
		_slot_use_blood[slot] = jsonutil.GetPathBoolValue(path, _npcPresetKey(slot, MOD_BLOOD), _slot_use_blood[slot])
		_slot_use_wounds[slot] = jsonutil.GetPathBoolValue(path, _npcPresetKey(slot, MOD_WOUNDS), _slot_use_wounds[slot])
		slot += 1
	EndWhile
EndFunction

Bool Function saveSettingsPreset(String presetName)
	String path = "..\\SlWidgets\\SettingsPresets\\" + presetName
	jsonutil.SetPathIntValue(path, "updateInterval", updateInterval)
	jsonutil.SetPathStringValue(path, "activePreset", activePreset)
	jsonutil.SetPathIntValue(path, "module_sla_arousal", module_sla_arousal as Int)
	jsonutil.SetPathIntValue(path, "module_sla_exposure", module_sla_exposure as Int)
	jsonutil.SetPathIntValue(path, "module_apropos_two_wt", module_apropos_two_wt as Int)
	jsonutil.SetPathIntValue(path, "module_fhu_cum", module_fhu_cum as Int)
	jsonutil.SetPathIntValue(path, "module_fhu_cum_anal", module_fhu_cum_anal as Int)
	jsonutil.SetPathIntValue(path, "module_fhu_cum_vaginal", module_fhu_cum_vaginal as Int)
	jsonutil.SetPathIntValue(path, "module_fhu_cum_oral", module_fhu_cum_oral as Int)
	jsonutil.SetPathIntValue(path, "module_mme_milk", module_mme_milk as Int)
	jsonutil.SetPathIntValue(path, "module_mme_lactacid", module_mme_lactacid as Int)
	jsonutil.SetPathIntValue(path, "module_parasites_enabled", module_parasites_enabled as Int)
	jsonutil.SetPathIntValue(path, "module_pregnancy_enabled", module_pregnancy_enabled as Int)
	jsonutil.SetPathIntValue(path, "module_paf_pee", module_paf_pee as Int)
	jsonutil.SetPathIntValue(path, "module_paf_poo", module_paf_poo as Int)
	jsonutil.SetPathIntValue(path, "module_defeat_enabled", module_defeat_enabled as Int)
	jsonutil.SetPathIntValue(path, "module_slove_willpower", module_slove_willpower as Int)
	jsonutil.SetPathIntValue(path, "module_sh_food", module_sh_food as Int)
	jsonutil.SetPathIntValue(path, "module_sh_thirst", module_sh_thirst as Int)
	jsonutil.SetPathIntValue(path, "module_sh_cold", module_sh_cold as Int)
	jsonutil.SetPathIntValue(path, "module_sh_fatigue", module_sh_fatigue as Int)
	jsonutil.SetPathIntValue(path, "module_dirtiness", module_dirtiness as Int)
	jsonutil.SetPathIntValue(path, "module_wetness", module_wetness as Int)
	jsonutil.SetPathIntValue(path, "module_sph_pubic", module_sph_pubic as Int)
	jsonutil.SetPathIntValue(path, "module_sph_armpit", module_sph_armpit as Int)
	jsonutil.SetPathIntValue(path, "module_baby_health", module_baby_health as Int)
	jsonutil.SetPathIntValue(path, "module_saf_stress", module_saf_stress as Int)
	jsonutil.SetPathIntValue(path, "module_saf_fear", module_saf_fear as Int)
	jsonutil.SetPathIntValue(path, "module_injuries", module_injuries as Int)
	jsonutil.SetPathIntValue(path, "module_diseases", module_diseases as Int)
	jsonutil.SetPathIntValue(path, "module_encumbered", module_encumbered as Int)
	jsonutil.SetPathIntValue(path, "module_craving", module_craving as Int)
	jsonutil.SetPathIntValue(path, "module_yps_hair", module_yps_hair as Int)
	jsonutil.SetPathIntValue(path, "module_and_modesty", module_and_modesty as Int)
	jsonutil.SetPathIntValue(path, "module_blood", module_blood as Int)
	jsonutil.SetPathIntValue(path, "module_wounds", module_wounds as Int)
	jsonutil.SetPathIntValue(path, "icons.off", _iconsOff)
	jsonutil.SetPathIntValue(path, "icons.npcoff", _npcIconsOff)
	_saveMeterSettings(path)
	_saveLayoutSettings(path)
	_saveNpcSlotToggles(path)
	If !jsonutil.Save(path, false)
		WriteLog("SLWidgets: Error saving settings preset '" + presetName + "'", 2)
		Return false
	EndIf
	Return true
EndFunction

Function _saveNpcSlotToggles(String path)
	_ensureSlotToggles()
	Int slot = 1
	While slot <= 8
		String base = "npc." + slot + "."
		jsonutil.SetPathIntValue(path, base + "sla_arousal", _slot_use_sla_arousal[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "sla_exposure", _slot_use_sla_exposure[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "ap2", _slot_use_ap2[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "fhu_cum", _slot_use_fhu_cum[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "fhu_anal", _slot_use_fhu_anal[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "fhu_vaginal", _slot_use_fhu_vaginal[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "fhu_oral", _slot_use_fhu_oral[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "mme_milk", _slot_use_mme_milk[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "mme_lactacid", _slot_use_mme_lactacid[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "slp", _slot_use_slp[slot] as Int)
		jsonutil.SetPathIntValue(path, base + "preg", _slot_use_preg[slot] as Int)
		jsonutil.SetPathIntValue(path, _npcPresetKey(slot, MOD_DIRT), _slot_use_dirt[slot] as Int)
		jsonutil.SetPathIntValue(path, _npcPresetKey(slot, MOD_WET), _slot_use_wet[slot] as Int)
		jsonutil.SetPathIntValue(path, _npcPresetKey(slot, MOD_BABY), _slot_use_baby[slot] as Int)
		jsonutil.SetPathIntValue(path, _npcPresetKey(slot, MOD_BLOOD), _slot_use_blood[slot] as Int)
		jsonutil.SetPathIntValue(path, _npcPresetKey(slot, MOD_WOUNDS), _slot_use_wounds[slot] as Int)
		slot += 1
	EndWhile
EndFunction
; ---------------------------------------------------------------------------
; Toggles page (SLWidgetsMenu.dll, through slw_bridge)
;
; The MCM's Toggles page as data: one row per player icon switch, in the MCM's
; order, with the translation keys of its label and help text and whether its
; mod is installed (the MCM's greyed-out flag). The DLL draws the rows and
; resolves the keys from Interface\Translations itself, so a new switch needs a
; row here and a branch in setToggleByKey, and no DLL change.
;
; Format: "v=1|s=<section key>|h=<group key>|t=<property>,<label key>,<help key>,<on>,<installed>|..."
; "u=" has the fields of "t=": an icon of the group whose switch is the t= above
; it. Its key is icon.<number>, an NPC one's npcicon.<number> (getGroupIconName).
; The version is the DLL's Toggles::kVersion: bump both when a field changes.
; ---------------------------------------------------------------------------

String Function editorToggles()
	String s = "v=1"
	s += "|s=$SLW_Static"

	s += "|h=$SLW_Sexlab_Aroused"
	Bool sla = module_sla.isInterfaceActive()
	s += _editorToggle("module_sla_arousal", "$SLW_Arousal_Icon_Enabled", "$SLW_Arousal_Toggle_Info", module_sla_arousal, sla)
	s += _editorToggle("module_sla_exposure", "$SLW_Exposure_Icon_Enabled", "$SLW_Exposure_Toggle_Info", module_sla_exposure, sla)

	s += "|h=$SLW_Apropos2"
	Bool wt = module_apropos_two.isInterfaceActive()
	s += _editorToggle("module_apropos_two_wt", "$SLW_WT_Icon_Enabled", "$SLW_WT_Toggle_Info", module_apropos_two_wt, wt)
	s += _editorIcons(0, 2, False, wt)

	s += "|h=$SLW_FHU"
	Bool fhu = module_fhu.isInterfaceActive()
	s += _editorToggle("module_fhu_cum", "$SLW_FHU_TI", "$SLW_FHU_Toggle_Info", module_fhu_cum, fhu)
	s += _editorToggle("module_fhu_cum_vaginal", "$SLW_FHU_VI", "$SLW_FHU_Vaginal_Toggle_Info", module_fhu_cum_vaginal, fhu)
	s += _editorToggle("module_fhu_cum_anal", "$SLW_FHU_AI", "$SLW_FHU_Anal_Toggle_Info", module_fhu_cum_anal, fhu)
	s += _editorToggle("module_fhu_cum_oral", "$SLW_FHU_OI", "$SLW_FHU_Oral_Toggle_Info", module_fhu_cum_oral, fhu)

	s += "|h=$SLW_MME"
	s += _editorToggle("module_mme_milk", "$SLW_MME_MI", "$SLW_MME_Milk_Toggle_Info", module_mme_milk, module_mme.isInterfaceActive())
	s += _editorToggle("module_mme_lactacid", "$SLW_MME_LI", "$SLW_MME_Lactacid_Toggle_Info", module_mme_lactacid, isMMEReady())

	s += "|h=$SLW_Needs"
	Bool paf = module_paf.isInterfaceActive()
	s += _editorToggle("module_paf_pee", "$SLW_Needs_Pee", "$SLW_PAF_Pee_Info", module_paf_pee, paf)
	s += _editorToggle("module_paf_poo", "$SLW_Needs_Poop", "$SLW_PAF_Poo_Info", module_paf_poo, paf)

	s += "|h=$SLW_SunHelm"
	s += _editorToggle("module_sh_food", "$SLW_SH_Food", "$SLW_SH_Food_Info", module_sh_food, module_sunhelm.canShowNeed(0))
	s += _editorToggle("module_sh_thirst", "$SLW_SH_Thirst", "$SLW_SH_Thirst_Info", module_sh_thirst, module_sunhelm.canShowNeed(1))
	s += _editorToggle("module_sh_cold", "$SLW_SH_Cold", "$SLW_SH_Cold_Info", module_sh_cold, module_sunhelm.canShowNeed(2))
	s += _editorToggle("module_sh_fatigue", "$SLW_SH_Fatigue", "$SLW_SH_Fatigue_Info", module_sh_fatigue, module_sunhelm.canShowNeed(3))

	s += "|h=$SLW_Hygiene"
	s += _editorToggle("module_dirtiness", "$SLW_Dirtiness_Icon", "$SLW_Dirtiness_Info", module_dirtiness, module_hygiene.Plugin_Bathing || module_hygiene.Plugin_DirtAndBlood)
	s += _editorToggle("module_wetness", "$SLW_Wetness_Icon", "$SLW_Wetness_Info", module_wetness, module_hygiene.canShowWetness())
	s += _editorToggle("module_blood", "$SLW_Blood_Icon", "$SLW_Blood_Info", module_blood, module_hygiene.Plugin_JustBlood || module_hygiene.Plugin_DirtAndBlood)

	s += "|h=$SLW_SPH"
	s += _editorToggle("module_sph_pubic", "$SLW_SPH_Pubic", "$SLW_SPH_Pubic_Info", module_sph_pubic, module_sph.canShowPubic())
	s += _editorToggle("module_sph_armpit", "$SLW_SPH_Armpit", "$SLW_SPH_Armpit_Info", module_sph_armpit, module_sph.canShowArmpit())
	s += _editorToggle("module_yps_hair", "$SLW_YPS_Hair", "$SLW_YPS_Hair_Info", module_yps_hair, module_sph.canShowHair())

	s += "|h=$SLW_BabyHealth"
	s += _editorToggle("module_baby_health", "$SLW_BabyHealth_Icon", "$SLW_BabyHealth_Info", module_baby_health, module_baby.isInterfaceActive())

	s += "|h=$SLW_StressFear"
	Bool saf = module_stress.Module_Ready
	s += _editorToggle("module_saf_stress", "$SLW_Stress_Icon", "$SLW_Stress_Info", module_saf_stress, saf)
	s += _editorToggle("module_saf_fear", "$SLW_Fear_Icon", "$SLW_Fear_Info", module_saf_fear, saf)

	s += "|h=$SLW_Modesty"
	s += _editorToggle("module_and_modesty", "$SLW_Modesty_Icon", "$SLW_Modesty_Info", module_and_modesty, module_stress.canShowModesty())

	s += "|h=$SLW_Health"
	s += _editorToggle("module_injuries", "$SLW_Injuries_Icon", "$SLW_Injuries_Info", module_injuries, module_health.Plugin_BladeBlunt)
	; read by the hygiene module, which tracks NPCs
	s += _editorToggle("module_wounds", "$SLW_Wounds_Icon", "$SLW_Wounds_Info", module_wounds, module_hygiene.Plugin_CombatWound)
	s += _editorToggle("module_diseases", "$SLW_Diseases_Icon", "$SLW_Diseases_Info", module_diseases, module_health.isInterfaceActive())
	s += _editorToggle("module_encumbered", "$SLW_Encumbered_Icon", "$SLW_Encumbered_Info", module_encumbered, module_health.isInterfaceActive())
	s += _editorToggle("module_craving", "$SLW_Craving_Icon", "$SLW_Craving_Info", module_craving, module_health.canShowCraving())

	s += "|s=$SLW_Conditional"

	s += "|h=$SLW_SLP"
	Bool slp = module_slp.isInterfaceActive()
	s += _editorToggle("module_parasites_enabled", "$SLW_SLP_Icon", "$SLW_Parasites_Toggle_Info", module_parasites_enabled, slp)
	s += _editorIcons(3, 5, False, slp)

	s += "|h=$SLW_Pregnancy"
	Bool preg = module_pregnancy.isInterfaceActive()
	s += _editorToggle("module_pregnancy_enabled", "$SLW_Pregnancy_Icons", "$SLW_Pregnancy_Toggle_Info", module_pregnancy_enabled, preg)
	s += _editorIcons(6, 17, False, preg)

	s += "|h=$SLW_Defeat"
	s += _editorToggle("module_defeat_enabled", "$SLW_Defeat_Icon", "$SLW_Defeat_Toggle_Info", module_defeat_enabled, module_defeat.isInterfaceActive())

	; one set for every tracked NPC; the groups themselves are switched per slot
	s += "|s=$SLW_NPC_Icons"
	s += "|h=$SLW_Apropos2" + _editorIcons(0, 2, True, wt)
	s += "|h=$SLW_SLP" + _editorIcons(3, 5, True, slp)
	s += "|h=$SLW_Pregnancy" + _editorIcons(6, 17, True, preg)
	Return s
EndFunction

; The single icons of a group. The player's sit under the group's switch (u=)
String Function _editorIcons(Int first, Int last, Bool npc, Bool installed)
	String s = ""
	Int index = first
	While index <= last
		If npc
			s += "|t=npcicon." + index
		Else
			s += "|u=icon." + index
		EndIf
		String label = groupIconLabelKey(index)
		s += "," + label + "," + label + "_Info," + (isGroupIconOn(index, npc) As Int) + "," + (installed As Int)
		index += 1
	EndWhile
	Return s
EndFunction

String Function _editorToggle(String toggleKey, String label, String help, Bool on, Bool installed)
	Return "|t=" + toggleKey + "," + label + "," + help + "," + (on As Int) + "," + (installed As Int)
EndFunction

; ---------------------------------------------------------------------------
; The notes beside the switches of the Toggles page (4.0.7): the mod each icon
; reads on this install and what that mod reports for the player now. A read
; of its own (slw_bridge.GetToggleInfo), asked for when the page comes up, on
; Refresh and a few seconds after a click, so the switches never wait for the
; calls into other mods made here.
;
; Format: "v=1|i=<key of the switch>,<mods>,<value>|..." (the modules'
; editorInfo gives the last two). A switch whose mod is not installed has no
; entry, the NPC switches have none, either field may be empty. Plain text: the
; mod names are names, the values numbers and a few English words, as the rest
; of the page's own text is. No comma or pipe in a mod name.
; The version is the DLL's Toggles::kInfoVersion: bump both when a field changes.
; ---------------------------------------------------------------------------

String Function editorToggleInfo()
	String s = "v=1"
	If module_sla.isInterfaceActive()
		s += "|i=module_sla_arousal," + module_sla.editorInfo(0)
		s += "|i=module_sla_exposure," + module_sla.editorInfo(1)
	EndIf
	If module_apropos_two.isInterfaceActive()
		s += "|i=module_apropos_two_wt," + module_apropos_two.editorInfo(-1)
		s += "|i=icon.0," + module_apropos_two.editorInfo(0)
		s += "|i=icon.1," + module_apropos_two.editorInfo(1)
		s += "|i=icon.2," + module_apropos_two.editorInfo(2)
	EndIf
	If module_fhu.isInterfaceActive()
		s += "|i=module_fhu_cum," + module_fhu.editorInfo(0)
		s += "|i=module_fhu_cum_vaginal," + module_fhu.editorInfo(1)
		s += "|i=module_fhu_cum_anal," + module_fhu.editorInfo(2)
		s += "|i=module_fhu_cum_oral," + module_fhu.editorInfo(3)
	EndIf
	If module_mme.isInterfaceActive()
		s += "|i=module_mme_milk," + module_mme.editorInfo(0)
	EndIf
	If module_mme.Plugin_MME
		s += "|i=module_mme_lactacid," + module_mme.editorInfo(1)
	EndIf
	If module_paf.isInterfaceActive()
		s += "|i=module_paf_pee," + module_paf.editorInfo(0)
		s += "|i=module_paf_poo," + module_paf.editorInfo(1)
	EndIf
	If module_sunhelm.canShowNeed(0)
		s += "|i=module_sh_food," + module_sunhelm.editorInfo(0)
	EndIf
	If module_sunhelm.canShowNeed(1)
		s += "|i=module_sh_thirst," + module_sunhelm.editorInfo(1)
	EndIf
	If module_sunhelm.canShowNeed(2)
		s += "|i=module_sh_cold," + module_sunhelm.editorInfo(2)
	EndIf
	If module_sunhelm.canShowNeed(3)
		s += "|i=module_sh_fatigue," + module_sunhelm.editorInfo(3)
	EndIf
	If module_hygiene.Plugin_Bathing || module_hygiene.Plugin_DirtAndBlood
		s += "|i=module_dirtiness," + module_hygiene.editorInfo(0)
	EndIf
	If module_hygiene.canShowWetness()
		s += "|i=module_wetness," + module_hygiene.editorInfo(1)
	EndIf
	If module_hygiene.Plugin_JustBlood || module_hygiene.Plugin_DirtAndBlood
		s += "|i=module_blood," + module_hygiene.editorInfo(2)
	EndIf
	If module_sph.canShowPubic()
		s += "|i=module_sph_pubic," + module_sph.editorInfo(0)
	EndIf
	If module_sph.canShowArmpit()
		s += "|i=module_sph_armpit," + module_sph.editorInfo(1)
	EndIf
	If module_sph.canShowHair()
		s += "|i=module_yps_hair," + module_sph.editorInfo(2)
	EndIf
	If module_baby.isInterfaceActive()
		s += "|i=module_baby_health," + module_baby.editorInfo()
	EndIf
	If module_stress.Module_Ready
		s += "|i=module_saf_stress," + module_stress.editorInfo(0)
		s += "|i=module_saf_fear," + module_stress.editorInfo(1)
	EndIf
	If module_stress.canShowModesty()
		s += "|i=module_and_modesty," + module_stress.editorInfo(2)
	EndIf
	If module_health.Plugin_BladeBlunt
		s += "|i=module_injuries," + module_health.editorInfo(0)
	EndIf
	If module_hygiene.Plugin_CombatWound
		s += "|i=module_wounds," + module_hygiene.editorInfo(3)
	EndIf
	s += "|i=module_diseases," + module_health.editorInfo(1)
	s += "|i=module_encumbered," + module_health.editorInfo(2)
	If module_health.canShowCraving()
		s += "|i=module_craving," + module_health.editorInfo(3)
	EndIf
	If module_slp.isInterfaceActive()
		s += "|i=module_parasites_enabled," + module_slp.editorInfo(-1)
		s += "|i=icon.3," + module_slp.editorInfo(0)
		s += "|i=icon.4," + module_slp.editorInfo(1)
		s += "|i=icon.5," + module_slp.editorInfo(2)
	EndIf
	If module_pregnancy.isInterfaceActive()
		s += "|i=module_pregnancy_enabled," + module_pregnancy.editorSource(-1) + ","
		; A pregnancy icon comes and goes with the state of up to five mods, so
		; its value is what the bars hold: known only while the icon may show
		slw_bars b = getBars()
		Bool live = b && !slw_stopped && module_pregnancy_enabled && widget_controller && widget_controller.isLoaded()
		Int index = 6
		While index <= 17
			String source = module_pregnancy.editorSource(index)
			s += "|i=icon." + index + "," + source + ","
			If source != "" && live && isGroupIconOn(index, False)
				If b._getIconID(slwGetModName(), getGroupIconName(index)) >= 0
					s += "active"
				Else
					s += "not active"
				EndIf
			EndIf
			index += 1
		EndWhile
	EndIf
	If module_defeat.isInterfaceActive()
		s += "|i=module_defeat_enabled," + module_defeat.editorInfo()
	EndIf
	Return s
EndFunction

; A switch of editorToggles by its key, which is the property's name. False for
; a key it does not know (a DLL newer than these scripts).
Bool Function setToggleByKey(String toggleKey, Bool value)
	If toggleKey == "module_sla_arousal"
		module_sla_arousal = value
	ElseIf toggleKey == "module_sla_exposure"
		module_sla_exposure = value
	ElseIf toggleKey == "module_apropos_two_wt"
		module_apropos_two_wt = value
	ElseIf toggleKey == "module_fhu_cum"
		module_fhu_cum = value
	ElseIf toggleKey == "module_fhu_cum_vaginal"
		module_fhu_cum_vaginal = value
	ElseIf toggleKey == "module_fhu_cum_anal"
		module_fhu_cum_anal = value
	ElseIf toggleKey == "module_fhu_cum_oral"
		module_fhu_cum_oral = value
	ElseIf toggleKey == "module_mme_milk"
		module_mme_milk = value
	ElseIf toggleKey == "module_mme_lactacid"
		module_mme_lactacid = value
	ElseIf toggleKey == "module_paf_pee"
		module_paf_pee = value
	ElseIf toggleKey == "module_paf_poo"
		module_paf_poo = value
	ElseIf toggleKey == "module_sh_food"
		module_sh_food = value
	ElseIf toggleKey == "module_sh_thirst"
		module_sh_thirst = value
	ElseIf toggleKey == "module_sh_cold"
		module_sh_cold = value
	ElseIf toggleKey == "module_sh_fatigue"
		module_sh_fatigue = value
	ElseIf toggleKey == "module_dirtiness"
		module_dirtiness = value
	ElseIf toggleKey == "module_wetness"
		module_wetness = value
	ElseIf toggleKey == "module_sph_pubic"
		module_sph_pubic = value
	ElseIf toggleKey == "module_sph_armpit"
		module_sph_armpit = value
	ElseIf toggleKey == "module_baby_health"
		module_baby_health = value
	ElseIf toggleKey == "module_saf_stress"
		module_saf_stress = value
	ElseIf toggleKey == "module_saf_fear"
		module_saf_fear = value
	ElseIf toggleKey == "module_injuries"
		module_injuries = value
	ElseIf toggleKey == "module_diseases"
		module_diseases = value
	ElseIf toggleKey == "module_encumbered"
		module_encumbered = value
	ElseIf toggleKey == "module_craving"
		module_craving = value
	ElseIf toggleKey == "module_yps_hair"
		module_yps_hair = value
	ElseIf toggleKey == "module_and_modesty"
		module_and_modesty = value
	ElseIf toggleKey == "module_blood"
		module_blood = value
	ElseIf toggleKey == "module_wounds"
		module_wounds = value
	ElseIf toggleKey == "module_parasites_enabled"
		module_parasites_enabled = value
	ElseIf toggleKey == "module_pregnancy_enabled"
		module_pregnancy_enabled = value
	ElseIf toggleKey == "module_defeat_enabled"
		module_defeat_enabled = value
	Else
		String[] parts = StringUtil.Split(toggleKey, ".")
		If parts.Length != 2 || (parts[0] != "icon" && parts[0] != "npcicon")
			Return False
		EndIf
		Int index = parts[1] As Int
		If index < 0 || index >= GROUP_ICONS
			Return False
		EndIf
		setGroupIconOn(index, parts[0] == "npcicon", value)
	EndIf
	Return True
EndFunction

; ---------------------------------------------------------------------------
; Settings presets: the layout (3.2.0), loading as a whole, and the SKSE
; menu's Presets page
; ---------------------------------------------------------------------------

; A settings preset loaded and put to work: the one way to load a preset, for
; both menus. While the mod is switched off the values are only stored: setting
; the modules up would wake a disabled mod, and enabling it sets them up and
; reloads the icons anyway. A load asked for earlier and not yet served is
; superseded by this one.
Bool Function applySettingsPreset(String presetName)
	If !loadSettingsPreset(presetName)
		Return False
	EndIf
	activeSettingsPreset = presetName
	loadPreset(activePreset)
	widget_controller.forgetOwedPresetLoad()
	If !slw_stopped
		moduleReset()
		moduleSetup()
		widget_controller.reloadWidgets()
	EndIf
	Return True
EndFunction

; Save the current settings as a preset and make it the active one
Bool Function savePresetAs(String presetName)
	If !saveSettingsPreset(presetName)
		Return False
	EndIf
	activeSettingsPreset = presetName
	Return True
EndFunction

; The Presets page's list: "v=1|a=<active preset>|p=<name>|p=<name>|..."
; The version is the DLL's Presets::kVersion: bump both when a field changes.
String Function editorPresets()
	String s = "v=1|a=" + activeSettingsPreset
	String[] names = getSettingsPresetNames()
	Int i = 0
	While i < names.Length
		s += "|p=" + names[i]
		i += 1
	EndWhile
	Return s
EndFunction

; The layout keys of a player bar, one whole literal each: JsonUtil's path
; functions match keys verbatim, and a key built from parts can come back in
; another script's casing (see getMeterPresetKey). Field 0 x, 1 y, 2 icon size,
; 3 iWant bar type (the line-up: left, right, up, down, circle, ...).
String Function _barPresetKey(Int bar, Int field)
	If bar == 0
		If field == 0
			Return "bars.0.x"
		ElseIf field == 1
			Return "bars.0.y"
		ElseIf field == 2
			Return "bars.0.size"
		EndIf
		Return "bars.0.type"
	ElseIf bar == 1
		If field == 0
			Return "bars.1.x"
		ElseIf field == 1
			Return "bars.1.y"
		ElseIf field == 2
			Return "bars.1.size"
		EndIf
		Return "bars.1.type"
	ElseIf bar == 2
		If field == 0
			Return "bars.2.x"
		ElseIf field == 1
			Return "bars.2.y"
		ElseIf field == 2
			Return "bars.2.size"
		EndIf
		Return "bars.2.type"
	EndIf
	If field == 0
		Return "bars.3.x"
	ElseIf field == 1
		Return "bars.3.y"
	ElseIf field == 2
		Return "bars.3.size"
	EndIf
	Return "bars.3.type"
EndFunction

; iWant's player bars 0-3 (position, icon size, line-up), iWant's icon spacing
; (bars.spacing, one value for every line bar) and the NPC cluster (anchor,
; spacing). The meter stack travels in _saveMeterSettings. Without
; iWant up the bars cannot be read, and a preset saved then keeps whatever bar
; keys the file already held.
Function _saveLayoutSettings(String path)
	slw_widget_controller wc = widget_controller
	If !wc
		Return
	EndIf
	jsonutil.SetPathIntValue(path, "npcgroup.x", wc.npcGroupX)
	jsonutil.SetPathIntValue(path, "npcgroup.y", wc.npcGroupY)
	jsonutil.SetPathIntValue(path, "npcgroup.spacing", wc.npcVerticalSpacing)
	slw_bars sb = getBars()
	If !sb || !sb.isReady()
		Return
	EndIf
	Int bar = 0
	While bar < 4
		jsonutil.SetPathIntValue(path, _barPresetKey(bar, 0), sb._getBarX(bar))
		jsonutil.SetPathIntValue(path, _barPresetKey(bar, 1), sb._getBarY(bar))
		jsonutil.SetPathIntValue(path, _barPresetKey(bar, 2), sb._getBarIconSize(bar))
		jsonutil.SetPathIntValue(path, _barPresetKey(bar, 3), sb._getBarType(bar))
		bar += 1
	EndWhile
	Int spacing = wc.getIconSpacing()
	If spacing > 0
		jsonutil.SetPathIntValue(path, "bars.spacing", spacing)
	EndIf
EndFunction

; Only a key the file holds changes anything: a missing key (a preset from
; before 3.2.0) leaves that value alone, whatever it is, and a value read is
; held to what iWant's own MCM allows (a preset is a file anyone can edit).
; The bars and the NPC anchor are laid out only while iWant is up, and the
; NPC part only with the NPC layer on (hasBarsAPI); otherwise the layout is
; left as it is, and loading the preset again once iWant is up applies it.
Function _loadLayoutSettings(String path)
	slw_widget_controller wc = widget_controller
	If !wc
		Return
	EndIf
	slw_bars sb = getBars()
	If !sb || !sb.isReady()
		Return
	EndIf
	If wc.hasBarsAPI()
		Int gx = _presetInt(path, "npcgroup.x", wc.npcGroupX, -1280, 2559)
		Int gy = _presetInt(path, "npcgroup.y", wc.npcGroupY, -720, 1439)
		Int gs = _presetInt(path, "npcgroup.spacing", wc.npcVerticalSpacing, 50, 200)
		If gx != wc.npcGroupX || gy != wc.npcGroupY || gs != wc.npcVerticalSpacing
			wc.setNpcGroupPos(gx, gy)
			; lays the NPC bars out again from the new anchor
			wc.setNpcVerticalSpacing(gs)
		EndIf
	EndIf
	Int bar = 0
	While bar < 4
		Int x = sb._getBarX(bar)
		Int y = sb._getBarY(bar)
		Int size = sb._getBarIconSize(bar)
		Int type = sb._getBarType(bar)
		Int nx = _presetInt(path, _barPresetKey(bar, 0), x, -10000, 10000)
		Int ny = _presetInt(path, _barPresetKey(bar, 1), y, -10000, 10000)
		Int nsize = _presetInt(path, _barPresetKey(bar, 2), size, 0, 150)
		Int ntype = _presetInt(path, _barPresetKey(bar, 3), type, 0, 9)
		If _presetHas(path, _barPresetKey(bar, 0))
			; also when nothing changes: the move from iWant must not undo it
			wc.markLayoutEdited(bar)
		EndIf
		If nx != x || ny != y || nsize != size || ntype != type
			wc.presetSetBar(bar, nx, ny, nsize, ntype)
		EndIf
		bar += 1
	EndWhile
	; iWant's icon step, every line bar's (3.4.1); left alone when out of reach
	Int spacing = wc.getIconSpacing()
	If spacing > 0
		If _presetHas(path, "bars.spacing")
			wc.markLayoutEdited(4)
		EndIf
		Int nspacing = _presetInt(path, "bars.spacing", spacing, wc.ICON_SPACING_MIN, wc.ICON_SPACING_MAX)
		If nspacing != spacing
			wc.setIconSpacing(nspacing)
		EndIf
	EndIf
EndFunction

Bool Function _presetHas(String path, String presetKey)
	Int missing = -2147483647
	Return jsonutil.GetPathIntValue(path, presetKey, missing) != missing
EndFunction

; A preset value: the file's, held to [low, high], or the current one untouched
; when the file lacks the key. No real value is this far out of every range.
Int Function _presetInt(String path, String presetKey, Int current, Int low, Int high)
	Int missing = -2147483647
	Int value = jsonutil.GetPathIntValue(path, presetKey, missing)
	If value == missing
		Return current
	EndIf
	Return clampInt(value, low, high)
EndFunction

; ---------------------------------------------------------------------------
; The SKSE menu's General, Meters and NPC Tracking pages (3.3.0), which hold
; what the MCM's pages of those names held; the MCM only shows the state now.
; Each page is a list of rows the DLL draws as it is told:
;
;   v=1                                            version (the DLL's SettingsPage::kVersion)
;   h=<label>                                      a header (a $key or plain text)
;   b=<key>,<enabled>,<0|1>,<label>,<help>         a switch
;   i=<key>,<enabled>,<value>,<min>,<max>,<label>,<help>   a slider, applied on release
;   a=<key>,<enabled>,<label>,<help>               a button
;   c=<key>,<enabled>,<index>,<label>,<help>,<option>;<option>;...   a choice (index -1: none listed)
;   rgb=<key>,<enabled>,<0xRRGGBB as int>,<label>,<help>   a colour
;   k=<key>,<enabled>,<DirectInput key code, -1 none>,<label>,<help>   a hotkey
;   s=<key>,<enabled>,<label>,<help>,<text>        a text field
;
; A row's key comes back with its new value as text (a switch 0 or 1, a
; button 1, a choice its index) through editorSet. Labels and help are
; translation keys, and so may be a choice's options; free text stands last in
; its row.
; ---------------------------------------------------------------------------

String Function editorGeneral()
	slw_widget_controller wc = widget_controller
	String s = "v=1|h=$SLW_General"
	String stateHelp = "$SLW_Enabled_Info"
	If slw_stopped
		stateHelp = "$SLW_Disabled_Info"
	EndIf
	; enabling needs iWant up, as the MCM's switch did: icons registered before
	; it are lost for the session. Disabling is always possible.
	Bool canSwitch = !slw_stopped || (wc && wc.isLoaded())
	s += "|b=general.enabled," + (canSwitch As Int) + "," + ((!slw_stopped) As Int) + ",$SLW_Mod_Enabled," + stateHelp
	s += "|i=general.interval,1," + updateInterval + ",1,60,$SLW_Update_Interval,$SLW_UpdateInterval_Info"
	String[] names = getPresetNames()
	Int index = -1
	String options = ""
	Int i = 0
	While i < names.Length
		If names[i] == activePreset
			index = i
		EndIf
		If i > 0
			options += ";"
		EndIf
		options += names[i]
		i += 1
	EndWhile
	s += "|c=general.colorpreset,1," + index + ",$SLW_Color_Preset,$SLW_Color_Preset_Info," + options
	s += "|h=$SLW_Debug_Page"
	s += "|a=general.recheck," + ((!slw_stopped) As Int) + ",$SLW_Recheck,$SLW_UpdateDeps_Info"
	s += "|a=general.placeholder," + ((wc && wc.isLoaded()) As Int) + ",$SLW_Empty_Icon_Add,$SLW_Empty_Icon_Add_Info"
	s += "|a=general.placeholder.clear," + ((wc && wc.isLoaded() && wc.getPlaceholderCount() > 0) As Int) + ",$SLW_Empty_Icon_Clear,$SLW_Empty_Icon_Clear_Info"
	Return s
EndFunction

String Function editorMeters()
	slw_widget_controller wc = widget_controller
	Bool always = wc.metersAlwaysShow
	String s = "v=1|h=$SLW_Meters"
	; the options in the order of slw_widget_controller's STYLE_ numbers
	s += "|c=meters.style,1," + wc.metersStyle + ",$SLW_Meters_Style,$SLW_Meters_Style_Info,$SLW_Meters_Style_Game;$SLW_Meters_Style_Slim;$SLW_Meters_Style_Segments;$SLW_Meters_Style_Tubes;$SLW_Meters_Style_Rings;$SLW_Meters_Style_Numbers;$SLW_Meters_Style_Labeled;$SLW_Meters_Style_Panel"
	s += "|b=meters.upright," + (wc.canTurnMeters(wc.metersStyle) As Int) + "," + (wc.metersUpright As Int) + ",$SLW_Meters_Upright,$SLW_Meters_Upright_Info"
	s += "|b=meters.always,1," + (always As Int) + ",$SLW_Meters_Always,$SLW_Meters_Always_Info"
	s += "|i=meters.hold," + ((!always) As Int) + "," + wc.metersHoldSeconds + ",2,120,$SLW_Meters_Hold,$SLW_Meters_Hold_Info"
	s += "|h=$SLW_SLOVE" + _editorMeter(0, isSloveReady(), "$SLW_Willpower_Bar_Info")
	s += "|h=$SLW_Sexlab_Aroused" + _editorMeter(1, module_sla.isInterfaceActive(), "$SLW_Meter_Arousal_Info")
	Bool fhu = module_fhu.isInterfaceActive()
	s += "|h=$SLW_FHU" + _editorMeter(2, fhu, "$SLW_Meter_FHU_Info") + _editorMeter(3, fhu, "$SLW_Meter_FHU_Info")
	s += _editorMeter(4, fhu, "$SLW_Meter_FHU_Info") + _editorMeter(5, fhu, "$SLW_Meter_FHU_Info")
	Bool wt = module_apropos_two.isInterfaceActive()
	s += "|h=$SLW_Apropos2" + _editorMeter(6, wt, "$SLW_Meter_WT_Info") + _editorMeter(7, wt, "$SLW_Meter_WT_Info")
	s += _editorMeter(8, wt, "$SLW_Meter_WT_Info")
	s += "|h=$SLW_Milk" + _editorMeter(9, module_mme.isInterfaceActive(), "$SLW_Meter_Milk_Info")
	Return s
EndFunction

String Function _editorMeter(Int meter, Bool loaded, String help)
	Return "|b=meter." + meter + "," + (loaded As Int) + "," + (isMeterOn(meter) As Int) + "," + meterLabelKey(meter) + "," + help
EndFunction

; Each label is one translation key, spelled out whole: a key built from parts
; can come back in another script's casing (see the Arrays notes in CLAUDE.md).
String Function meterLabelKey(Int meter)
	If meter == 0
		Return "$SLW_Meter_willpower"
	ElseIf meter == 1
		Return "$SLW_Meter_arousal"
	ElseIf meter == 2
		Return "$SLW_Meter_fhu_total"
	ElseIf meter == 3
		Return "$SLW_Meter_fhu_vaginal"
	ElseIf meter == 4
		Return "$SLW_Meter_fhu_anal"
	ElseIf meter == 5
		Return "$SLW_Meter_fhu_oral"
	ElseIf meter == 6
		Return "$SLW_Meter_wt_vaginal"
	ElseIf meter == 7
		Return "$SLW_Meter_wt_anal"
	ElseIf meter == 8
		Return "$SLW_Meter_wt_oral"
	EndIf
	Return "$SLW_Meter_milk"
EndFunction

String Function editorNpc()
	slw_widget_controller wc = widget_controller
	String s = "v=1|h=$SLW_NPC_Tracking"
	s += "|k=npc.hotkey,1," + npcHotkey + ",$SLW_NPC_Hotkey,$SLW_NPC_Hotkey_Info"
	s += "|h=$SLW_NPC_Label_Style"
	String[] fonts = getNpcFontKeys()
	String[] fontLabels = getNpcFontLabels()
	Int fontIndex = -1
	String options = ""
	Int i = 0
	While i < fonts.Length
		If fonts[i] == wc.npcLabelFont
			fontIndex = i
		EndIf
		If i > 0
			options += ";"
		EndIf
		options += fontLabels[i]
		i += 1
	EndWhile
	s += "|c=npc.font,1," + fontIndex + ",$SLW_NPC_Label_Font,," + options
	s += "|i=npc.labelsize,1," + wc.npcLabelSize + ",10,60,$SLW_NPC_Label_Size,"
	s += "|rgb=npc.labelcolor,1," + wc.getNpcLabelColorPacked() + ",$SLW_NPC_Label_Color,$SLW_NPC_Label_Color_Info"
	Int slot = 1
	While slot <= 8
		Actor a = getNpcSlot(slot)
		Int on = (a != None) As Int
		String name = "(empty)"
		If a
			name = a.GetDisplayName()
		EndIf
		s += "|h=NPC " + slot + ": " + name
		s += "|a=npc." + slot + ".clear," + on + ",$SLW_NPC_Clear,"
		s += _editorNpcModule(slot, MOD_SLA_AROUSAL, "$SLW_Arousal_Icon_Enabled", on)
		s += _editorNpcModule(slot, MOD_SLA_EXPOSURE, "$SLW_Exposure_Icon_Enabled", on)
		s += _editorNpcModule(slot, MOD_AP2, "$SLW_WT_Icon_Enabled", on)
		s += _editorNpcModule(slot, MOD_FHU_CUM, "$SLW_FHU_TI", on)
		s += _editorNpcModule(slot, MOD_FHU_VAGINAL, "$SLW_FHU_VI", on)
		s += _editorNpcModule(slot, MOD_FHU_ANAL, "$SLW_FHU_AI", on)
		s += _editorNpcModule(slot, MOD_FHU_ORAL, "$SLW_FHU_OI", on)
		s += _editorNpcModule(slot, MOD_MME_MILK, "$SLW_MME_MI", on)
		s += _editorNpcModule(slot, MOD_MME_LACTACID, "$SLW_MME_LI", on)
		s += _editorNpcModule(slot, MOD_SLP, "$SLW_SLP_Icon", on)
		s += _editorNpcModule(slot, MOD_PREG, "$SLW_Pregnancy_Icons", on)
		s += _editorNpcModule(slot, MOD_DIRT, "$SLW_Dirtiness_Icon", on)
		s += _editorNpcModule(slot, MOD_WET, "$SLW_Wetness_Icon", on)
		s += _editorNpcModule(slot, MOD_BABY, "$SLW_BabyHealth_Icon", on)
		s += _editorNpcModule(slot, MOD_BLOOD, "$SLW_Blood_Icon", on)
		s += _editorNpcModule(slot, MOD_WOUNDS, "$SLW_Wounds_Icon", on)
		s += "|i=npc." + slot + ".labelx," + on + "," + wc.getNpcLabelOffsetX(slot) + ",-200,200,$SLW_NPC_Label_OffsetX,"
		s += "|i=npc." + slot + ".labely," + on + "," + wc.getNpcLabelOffsetY(slot) + ",-200,200,$SLW_NPC_Label_OffsetY,"
		s += "|s=npc." + slot + ".label," + on + ",$SLW_NPC_Custom_Label,$SLW_NPC_Custom_Label_Info," + getNpcCustomLabel(slot)
		slot += 1
	EndWhile
	Return s
EndFunction

String Function _editorNpcModule(Int slot, Int code, String label, Int enabled)
	Return "|b=npc." + slot + "." + code + "," + enabled + "," + (getSlotModuleEnable(slot, code) As Int) + "," + label + ","
EndFunction

; Fonts that ship with Skyrim and read well at HUD sizes; the first supports
; every character range
String[] Function getNpcFontKeys()
	String[] fonts = new String[7]
	fonts[0] = "$EverywhereFont"
	fonts[1] = "$EverywhereBoldFont"
	fonts[2] = "$EverywhereMediumFont"
	fonts[3] = "$SkyrimBooks"
	fonts[4] = "$SkyrimBooks_Gaelic"
	fonts[5] = "$HandwrittenFont"
	fonts[6] = "$DragonFont"
	Return fonts
EndFunction

String[] Function getNpcFontLabels()
	String[] labels = new String[7]
	labels[0] = "Default (Everywhere)"
	labels[1] = "Everywhere Bold"
	labels[2] = "Everywhere Medium"
	labels[3] = "Skyrim Books"
	labels[4] = "Skyrim Books Gaelic"
	labels[5] = "Handwritten"
	labels[6] = "Dragon"
	Return labels
EndFunction

; A row of the General, Meters or NPC Tracking page changed: does what the
; MCM's handler for that option did. Work that reloads icons or resets the
; modules is owed to the widget controller's update pass, as preset loads
; are, so it never runs alongside a pass.
Function editorSet(String settingKey, String value)
	slw_widget_controller wc = widget_controller
	Int n = value As Int
	If settingKey == "general.enabled"
		If n == 0 || wc.isLoaded()
			_editorRequestEnabled(n != 0)
		EndIf
	ElseIf settingKey == "general.interval"
		updateInterval = clampInt(n, 1, 60)
	ElseIf settingKey == "general.colorpreset"
		String[] names = getPresetNames()
		If n >= 0 && n < names.Length
			activePreset = names[n]
			loadPreset(activePreset)
			If !slw_stopped
				wc.requestReload()
			EndIf
		EndIf
	ElseIf settingKey == "general.recheck"
		If !slw_stopped
			wc.requestModuleRecheck()
		EndIf
	ElseIf settingKey == "general.placeholder"
		wc.LoadEmptyIcon()
	ElseIf settingKey == "general.placeholder.clear"
		wc.removePlaceholders()
	ElseIf settingKey == "meters.always"
		wc.metersAlwaysShow = n != 0
		wc.requestTogglePass()
	ElseIf settingKey == "meters.style"
		wc.setMetersStyle(clampInt(n, 0, 7))
		wc.requestTogglePass()
	ElseIf settingKey == "meters.upright"
		wc.setMetersUpright(n != 0)
		wc.requestTogglePass()
	ElseIf settingKey == "meters.hold"
		wc.metersHoldSeconds = clampInt(n, 2, 120)
	ElseIf settingKey == "npc.hotkey"
		setHotkey(n)
	ElseIf settingKey == "npc.font"
		String[] fonts = getNpcFontKeys()
		If n >= 0 && n < fonts.Length
			wc.npcLabelFont = fonts[n]
			wc.requestLabelRebuild()
		EndIf
	ElseIf settingKey == "npc.labelsize"
		wc.npcLabelSize = clampInt(n, 10, 60)
		wc.requestLabelRebuild()
	ElseIf settingKey == "npc.labelcolor"
		wc.setNpcLabelColorPacked(n)
	Else
		String[] parts = StringUtil.Split(settingKey, ".")
		If parts.Length == 2 && parts[0] == "meter"
			Int meter = parts[1] As Int
			If meter >= 0 && meter < getMeterCount()
				setMeterOn(meter, n != 0)
				wc.requestMetersRebuild()
				wc.requestTogglePass()
			EndIf
		ElseIf parts.Length == 3 && parts[0] == "npc"
			Int slot = parts[1] As Int
			If slot >= 1 && slot <= 8
				_editorSetNpc(slot, parts[2], value)
			EndIf
		EndIf
	EndIf
EndFunction

Function _editorSetNpc(Int slot, String field, String value)
	slw_widget_controller wc = widget_controller
	Int n = value As Int
	If field == "clear"
		; the slot empties at once; releasing its icons and label is owed
		setNpcSlot(slot, None)
		wc.requestNpcRelease(slot)
	ElseIf field == "labelx"
		wc.storeNpcLabelOffset(slot, clampInt(n, -200, 200), wc.getNpcLabelOffsetY(slot))
		wc.requestLabelRebuild()
	ElseIf field == "labely"
		wc.storeNpcLabelOffset(slot, wc.getNpcLabelOffsetX(slot), clampInt(n, -200, 200))
		wc.requestLabelRebuild()
	ElseIf field == "label"
		setNpcCustomLabel(slot, value)
		wc.requestLabelRebuild()
	Else
		Int code = field As Int
		If code >= MOD_SLA_AROUSAL && code <= MOD_WOUNDS
			setSlotModuleEnable(slot, code, n != 0)
			wc.requestTogglePass()
		EndIf
	EndIf
EndFunction

; One enable or disable flow at a time. Each flow yields at every module and
; widget call, so a second switch arriving meanwhile only records the wish;
; the running flow sees it when it ends and runs again until the mod is in
; the state last asked for. The flag is claimed before the first external call.
Bool _enableBusy = False
Int _enableWanted = -1

Function _editorRequestEnabled(Bool enable)
	_enableWanted = enable As Int
	If _enableBusy
		Return
	EndIf
	_enableBusy = True
	While _enableWanted >= 0 && (_enableWanted == 1) == slw_stopped
		_editorSetEnabled(_enableWanted == 1)
	EndWhile
	_enableWanted = -1
	_enableBusy = False
EndFunction

; The first time the mod runs (OnInit set the flag: a new game, or the mod
; added to a save) it switches itself on here, called once iWant Status Bars
; has announced it is up and gone quiet (OnUpdate): icons registered before that are lost for the session,
; which is why the menu's switch waits for the same event. The shipped Default
; settings preset is applied first, stored only while the mod is stopped, and
; the enable flow sets the modules up from it. A missing preset file changes
; nothing (loadSettingsPreset logs it) and the mod still switches on.
Bool _autoEnablePending = False

Function autoEnableIfPending()
	If !_autoEnablePending
		Return
	EndIf
	_autoEnablePending = False
	If !slw_stopped
		Return
	EndIf
	WriteLog("SLWidgets: first run, switching on with the Default settings preset")
	applySettingsPreset("Default")
	_editorRequestEnabled(True)
EndFunction

; The MCM's enable and disable flows. Enabling runs while no pass does (the
; loop starts at the end); disabling sets slw_stopped first, so no new pass
; starts, as the MCM's flow did.
Function _editorSetEnabled(Bool enable)
	slw_widget_controller wc = widget_controller
	; a switch by hand supersedes the first-run one
	_autoEnablePending = False
	slw_stopped = !enable
	If enable
		moduleReset()
		moduleSetup()
		wc.reloadWidgets()
		wc.startUpdates()
	Else
		wc.stopUpdates()
		moduleReset()
		wc.reloadWidgets()
	EndIf
EndFunction
