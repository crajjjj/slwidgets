Scriptname slw_module_hygiene extends slw_base_module
{The state of an actor's body, for the player and the tracked NPCs:
dirtiness from Bathing in Skyrim Renewed or Dirt and Blood, wetness from Wet
Function (Redux or NG) or Frostfall (player only), blood from Just Blood or
Dirt and Blood and wounds from Combat Wound. Where two mods show one icon, the
worse of the two counts. The wound switch sits with the health icons on the
Toggles page; it lives here because this module already tracks NPCs.

Dirt: Renewed stores the player's dirt in a global and an NPC's in a
StorageUtil float on the actor, both as a fraction from 0 to 1 (its tiers and
its overlay alpha are on that scale), despite the global's name
mzinDirtinessPercentage.

Wetness is on the mods' own scale, 0 up to a cap (10 by default), with 1
the level below which an actor counts as dry. The icon shows the part above
dry as a percentage of the rest, which is the strength both mods drive their
wet look with. Redux keeps the value in a StorageUtil float on the actor and
its settings (cap, dry) on its MCM quest; NG keeps the value in its DLL and
exposes it, and the cap, through WetFunctionNG.* natives. NG wins when both
are loaded.

Frostfall (4.0.4) keeps the player's wetness in a global, 0 to 750; its last
level, drenched, starts at 700, the icon's last stage. It can be switched on
and off in the middle of a game (FrostfallRunning 2 / 1), so the player's
wetness icon comes and goes with the update pass, not only with the switches.

Blood: Just Blood's four stages are the effects of one ability, conditioned
on health below 75, 50, 40 and 25 percent (or dead), and off for ghosts,
summons and while swimming. With the Papyrus Extender loaded the stage is the
highest of them that is active (see Dirt and Blood below for why); without
it, health against those thresholds, confirmed by the first stage's effect
being on the actor, so an actor Just Blood does not cover reads clean.

Dirt and Blood keeps the player in one state spell at a time: recently
washed, dirt 1-4, or blood 1-4, which is that dirt level with blood on it.
Its dirt goes on the dirtiness icon at every other stage (player only: NPCs
get dirt as random decoration by trade, not as a state), its blood on the
blood icon. NPC blood is five ability effects by health (85, 65, 45, 25, 10
percent), and a follower's the same effects from a potion it has them drink
below 60 percent. An ability keeps its condition-failed effects on the actor
flagged inactive, so those are read from the active ones only, through po3's
GetActiveEffects; without the Papyrus Extender (Dirt and Blood runs without
it) an NPC's Dirt and Blood blood reads clean. The fifth level shares the
icon's last stage.

Wounds: Combat Wound puts each wound on as a SlaveTats tattoo of its own
section and has Fade Tattoos take it off once faded (6 game hours by
default). The stage is how many the actor wears, 4 or more the last.}
import slw_log
import slw_util

Bool Property Plugin_Bathing = false auto hidden
; any wetness source (Redux or NG)
Bool Property Plugin_WetFunction = false auto hidden
Bool Property Plugin_WetFunctionNG = false auto hidden
Bool Property Plugin_JustBlood = false auto hidden
Bool Property Plugin_CombatWound = false auto hidden
Bool Property Plugin_DirtAndBlood = false auto hidden
Bool Property Plugin_Frostfall = false auto hidden

slw_config Property config Auto
Actor Property PlayerRef Auto

GlobalVariable _playerDirt
Quest _wfrConfig
; Just Blood's four stage effects
MagicEffect[] _jbBlood
Bool _po3 = false
; Dirt and Blood: the player's dirt and blood spells by level (index 0 = 1),
; the NPC blood effects by level
Spell[] _dnbDirt
Spell[] _dnbBlood
MagicEffect[] _dnbNpcBlood
GlobalVariable _ffRunning
GlobalVariable _ffWetness
; the player's wetness icon is loaded
Bool _wetLoaded = false

String DIRT_STATE = "Dirtiness"
String WET_STATE = "Wetness"
String BLOOD_STATE = "Blood"
String WOUND_STATE = "Wounds"
String WOUND_SECTION = "Collygon - Wounds"
string iconbasepath = "widgets/iwant/widgets/library/hygiene/"
string woundbasepath = "widgets/iwant/widgets/library/health/wound/wound"
int EMPTY = -1
int[] dirt_state_prv
int[] wet_state_prv
int[] blood_state_prv
int[] wound_state_prv

;override
Bool Function isInterfaceActive()
	Return Plugin_Bathing || Plugin_WetFunction || Plugin_JustBlood || Plugin_CombatWound || Plugin_DirtAndBlood || Plugin_Frostfall
EndFunction

Function _ensurePrvArrays()
	If !dirt_state_prv || dirt_state_prv.Length < getSlotCount()
		dirt_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
	If !wet_state_prv || wet_state_prv.Length < getSlotCount()
		wet_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
	If !blood_state_prv || blood_state_prv.Length < getSlotCount()
		blood_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
	If !wound_state_prv || wound_state_prv.Length < getSlotCount()
		wound_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
EndFunction

;override
Function resetInterface()
	dirt_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	wet_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	blood_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	wound_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	Plugin_Bathing = false
	Plugin_WetFunction = false
	Plugin_WetFunctionNG = false
	Plugin_JustBlood = false
	Plugin_CombatWound = false
	Plugin_DirtAndBlood = false
	Plugin_Frostfall = false
	_wetLoaded = false
EndFunction

;override
Function initInterface()
	_ensurePrvArrays()
	If !Plugin_Bathing && isBathingReady()
		WriteLog("ModuleHygiene: Bathing in Skyrim Renewed found")
		_playerDirt = Game.GetFormFromFile(0x000DA8, "Bathing in Skyrim.esp") as GlobalVariable
		Plugin_Bathing = _playerDirt != None
	EndIf
	If !Plugin_WetFunction
		If isWetFunctionNGReady()
			WriteLog("ModuleHygiene: WetFunctionNG.esp found")
			Plugin_WetFunctionNG = true
			Plugin_WetFunction = true
		ElseIf isWetFunctionReady()
			WriteLog("ModuleHygiene: WetFunction.esp (Redux) found")
			; WetFunctionMCM, the form Redux stores its settings on
			_wfrConfig = Game.GetFormFromFile(0x000800, "WetFunction.esp") as Quest
			Plugin_WetFunction = true
		EndIf
	EndIf
	If !Plugin_JustBlood && isJustBloodReady()
		WriteLog("ModuleHygiene: JustBlood.esp found")
		_jbBlood = new MagicEffect[4]
		_jbBlood[0] = Game.GetFormFromFile(0x000885, "JustBlood.esp") as MagicEffect   ; Dirty_Effect_Blood1
		_jbBlood[1] = Game.GetFormFromFile(0x000886, "JustBlood.esp") as MagicEffect
		_jbBlood[2] = Game.GetFormFromFile(0x000887, "JustBlood.esp") as MagicEffect
		_jbBlood[3] = Game.GetFormFromFile(0x000888, "JustBlood.esp") as MagicEffect   ; Dirty_Effect_Blood4
		Plugin_JustBlood = _allEffects(_jbBlood)
		If !Plugin_JustBlood
			WriteLog("ModuleHygiene: a Just Blood effect was not found", 2)
		EndIf
	EndIf
	If !Plugin_CombatWound && isCombatWoundReady()
		WriteLog("ModuleHygiene: Combat Wound.esp and SlaveTats found")
		Plugin_CombatWound = true
	EndIf
	If !Plugin_DirtAndBlood && isDirtAndBloodReady()
		_initDirtAndBlood()
	EndIf
	_initFrostfall()
	_po3 = isPapyrusExtenderReady()
EndFunction

; Every load, so Frostfall removed in the middle of a save is noticed
Function _initFrostfall()
	If !isFrostfallReady()
		Plugin_Frostfall = false
		Return
	EndIf
	Bool wasOn = Plugin_Frostfall
	_ffRunning = Game.GetFormFromFile(0x06DCFB, "Frostfall.esp") as GlobalVariable   ; FrostfallRunning
	_ffWetness = Game.GetFormFromFile(0x06458C, "Frostfall.esp") as GlobalVariable   ; _Frost_AttributeWetness
	Plugin_Frostfall = _ffRunning && _ffWetness
	If !Plugin_Frostfall
		WriteLog("ModuleHygiene: a Frostfall global was not found (3.4 or newer is needed)", 2)
	ElseIf !wasOn
		WriteLog("ModuleHygiene: Frostfall.esp found")
	EndIf
EndFunction

Bool Function _frostfallRuns()
	Return Plugin_Frostfall && _ffRunning.GetValue() == 2.0
EndFunction

; Wetness this install can show now, for the switch on the Toggles page
Bool Function canShowWetness()
	Return Plugin_WetFunction || _frostfallRuns()
EndFunction

Bool Function _allSpells(Spell[] list)
	Int i = list.Length
	While i > 0
		i -= 1
		If !list[i]
			Return false
		EndIf
	EndWhile
	Return true
EndFunction

Bool Function _allEffects(MagicEffect[] list)
	Int i = list.Length
	While i > 0
		i -= 1
		If !list[i]
			Return false
		EndIf
	EndWhile
	Return true
EndFunction

Function _initDirtAndBlood()
	String p = "Dirt and Blood - Dynamic Visuals.esp"
	_dnbDirt = new Spell[4]
	_dnbDirt[0] = Game.GetFormFromFile(0x000806, p) as Spell   ; Dirty_Spell_Dirt1
	_dnbDirt[1] = Game.GetFormFromFile(0x000807, p) as Spell
	_dnbDirt[2] = Game.GetFormFromFile(0x000808, p) as Spell
	_dnbDirt[3] = Game.GetFormFromFile(0x000838, p) as Spell   ; Dirty_Spell_Dirt4
	_dnbBlood = new Spell[4]
	_dnbBlood[0] = Game.GetFormFromFile(0x000809, p) as Spell  ; Dirty_Spell_Blood1
	_dnbBlood[1] = Game.GetFormFromFile(0x00080A, p) as Spell
	_dnbBlood[2] = Game.GetFormFromFile(0x00080B, p) as Spell
	_dnbBlood[3] = Game.GetFormFromFile(0x000839, p) as Spell  ; Dirty_Spell_Blood4
	_dnbNpcBlood = new MagicEffect[5]
	_dnbNpcBlood[0] = Game.GetFormFromFile(0x000840, p) as MagicEffect   ; Dirty_NPCEffect_Blood1
	_dnbNpcBlood[1] = Game.GetFormFromFile(0x00083F, p) as MagicEffect
	_dnbNpcBlood[2] = Game.GetFormFromFile(0x00081D, p) as MagicEffect
	_dnbNpcBlood[3] = Game.GetFormFromFile(0x00081E, p) as MagicEffect
	_dnbNpcBlood[4] = Game.GetFormFromFile(0x00081F, p) as MagicEffect   ; Dirty_NPCEffect_Blood5
	Plugin_DirtAndBlood = _allSpells(_dnbDirt) && _allSpells(_dnbBlood) && _allEffects(_dnbNpcBlood)
	If Plugin_DirtAndBlood
		WriteLog("ModuleHygiene: Dirt and Blood found")
	Else
		WriteLog("ModuleHygiene: a Dirt and Blood spell or effect was not found", 2)
	EndIf
EndFunction

Bool Function _dirtOn(Int slot)
	Return (Plugin_Bathing || (Plugin_DirtAndBlood && slot == 0)) && config.isOnForSlot(config.module_dirtiness, slot, config.MOD_DIRT)
EndFunction

Bool Function _wetOn(Int slot)
	Return (Plugin_WetFunction || (slot == 0 && _frostfallRuns())) && config.isOnForSlot(config.module_wetness, slot, config.MOD_WET)
EndFunction

; Dirt and Blood's NPC blood is read through the Papyrus Extender only, so
; without it an NPC slot with Dirt and Blood alone gets no icon at all
Bool Function _bloodOn(Int slot)
	Return (Plugin_JustBlood || (Plugin_DirtAndBlood && (slot == 0 || _po3))) && config.isOnForSlot(config.module_blood, slot, config.MOD_BLOOD)
EndFunction

Bool Function _woundsOn(Int slot)
	Return Plugin_CombatWound && config.isOnForSlot(config.module_wounds, slot, config.MOD_WOUNDS)
EndFunction

;override
Event onWidgetReload(slw_bars iBars, Actor target, Int slot)
	_ensurePrvArrays()
	dirt_state_prv[slot] = EMPTY
	wet_state_prv[slot] = EMPTY
	blood_state_prv[slot] = EMPTY
	wound_state_prv[slot] = EMPTY
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(DIRT_STATE, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(WET_STATE, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(BLOOD_STATE, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(WOUND_STATE, slot))
	If slot == 0
		_wetLoaded = false
	EndIf
	If !target
		Return
	EndIf
	If _dirtOn(slot)
		_loadDirtIcon(iBars, slot)
	EndIf
	If _wetOn(slot)
		_showWetIcon(iBars, slot)
	EndIf
	If _bloodOn(slot)
		_loadBloodIcon(iBars, slot)
	EndIf
	If _woundsOn(slot)
		_loadWoundIcon(iBars, slot)
	EndIf
EndEvent

;override
Event onWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
	_ensurePrvArrays()
	If target && _dirtOn(slot)
		_loadDirtIcon(iBars, slot)
	Else
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(DIRT_STATE, slot))
		dirt_state_prv[slot] = EMPTY
	EndIf
	If target && _wetOn(slot)
		_showWetIcon(iBars, slot)
	Else
		_hideWetIcon(iBars, slot)
	EndIf
	If target && _bloodOn(slot)
		_loadBloodIcon(iBars, slot)
	Else
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(BLOOD_STATE, slot))
		blood_state_prv[slot] = EMPTY
	EndIf
	If target && _woundsOn(slot)
		_loadWoundIcon(iBars, slot)
	Else
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(WOUND_STATE, slot))
		wound_state_prv[slot] = EMPTY
	EndIf
EndEvent

;override
Event onWidgetStatusUpdate(slw_bars iBars, Actor target, Int slot)
	_ensurePrvArrays()
	If !target
		Return
	EndIf
	Bool dirtOn = _dirtOn(slot)
	Bool bloodOn = _bloodOn(slot)
	; the player's Dirt and Blood state, read once for both icons
	Int dnb = 0
	If slot == 0 && Plugin_DirtAndBlood && (dirtOn || bloodOn)
		dnb = _dnbPlayerState()
	EndIf
	If dirtOn
		Int dirtCurr = percentToState9NotStrict(getDirtPercentFor(target))
		If (dnb % 10) * 2 > dirtCurr
			dirtCurr = (dnb % 10) * 2
		EndIf
		If dirt_state_prv[slot] == EMPTY || dirt_state_prv[slot] != dirtCurr
			setIconStatus(iBars, getIconNameForSlot(DIRT_STATE, slot), dirtCurr)
			dirt_state_prv[slot] = dirtCurr
		EndIf
	EndIf
	Bool wetOn = _wetOn(slot)
	If slot == 0 && wetOn != _wetLoaded
		; Frostfall was switched on or off
		If wetOn
			_showWetIcon(iBars, slot)
		Else
			_hideWetIcon(iBars, slot)
		EndIf
	EndIf
	If wetOn
		Int wetCurr = percentToState9NotStrict(getWetPercentFor(target))
		If wet_state_prv[slot] == EMPTY || wet_state_prv[slot] != wetCurr
			setIconStatus(iBars, getIconNameForSlot(WET_STATE, slot), wetCurr)
			wet_state_prv[slot] = wetCurr
		EndIf
	EndIf
	If bloodOn
		Int bloodCurr = getBloodStage(target)
		Int dnbBlood = 0
		If slot == 0
			If dnb > 10
				dnbBlood = dnb - 10
			EndIf
		ElseIf Plugin_DirtAndBlood
			dnbBlood = _dnbNpcBloodStage(target)
		EndIf
		If dnbBlood > bloodCurr
			bloodCurr = dnbBlood
		EndIf
		If blood_state_prv[slot] == EMPTY || blood_state_prv[slot] != bloodCurr
			setIconStatus(iBars, getIconNameForSlot(BLOOD_STATE, slot), bloodCurr)
			blood_state_prv[slot] = bloodCurr
		EndIf
	EndIf
	If _woundsOn(slot)
		Int woundCurr = clampInt(getWoundCount(target), 0, 4)
		If wound_state_prv[slot] == EMPTY || wound_state_prv[slot] != woundCurr
			setIconStatus(iBars, getIconNameForSlot(WOUND_STATE, slot), woundCurr)
			wound_state_prv[slot] = woundCurr
		EndIf
	EndIf
EndEvent

; Dirt 0-100. Renewed's own GetActorDirtPercent has no return on its NPC
; branch (2.7.10), so the two stores are read directly: the player's global,
; and the float Renewed writes on every actor it tracks (0 for the rest).
; Both hold 0-1; read as a percent, as before 3.4.4, every value under 1.0
; truncated to 0 and the icon never left Clean.
Int Function getDirtPercentFor(Actor target)
	If !Plugin_Bathing
		Return 0
	EndIf
	Float pct
	If target == PlayerRef
		pct = _playerDirt.GetValue()
	Else
		pct = StorageUtil.GetFloatValue(target, "BiS_Dirtiness", 0.0)
	EndIf
	Return clampInt((pct * 100.0) as Int, 0, 100)
EndFunction

; Wetness 0-100: Wet Function's, for the player Frostfall's too, whichever is
; the wetter
Int Function getWetPercentFor(Actor target)
	Int pct = _wetFunctionPercent(target)
	If target == PlayerRef && _frostfallRuns()
		Int frostfall = clampInt((_ffWetness.GetValue() / 7.0) as Int, 0, 100)
		If frostfall > pct
			Return frostfall
		EndIf
	EndIf
	Return pct
EndFunction

; (wetness - dry) / (cap - dry). NG exposes the cap but not the dry level, so
; NG uses its ini default (1). Redux's settings are absent when its settings
; loader never ran; then the defaults (cap 10, dry 1) apply.
Int Function _wetFunctionPercent(Actor target)
	If !Plugin_WetFunction
		Return 0
	EndIf
	Float wet
	Float cap
	Float dry = 1.0
	If Plugin_WetFunctionNG
		wet = WetFunctionNG.GetWetness(target)
		cap = WetFunctionNG.GetWetnessCap()
	Else
		wet = StorageUtil.GetFloatValue(target, "WetFunction_Actor_wetness", 0.0)
		cap = 0.0
		If _wfrConfig
			cap = StorageUtil.GetFloatValue(_wfrConfig, "wetnessCap", 0.0)
			If cap > 0.0
				dry = StorageUtil.GetFloatValue(_wfrConfig, "wetnessDry", 1.0)
			EndIf
		EndIf
	EndIf
	If cap <= 0.0
		cap = 10.0
		dry = 1.0
	EndIf
	If cap <= dry
		Return 0
	EndIf
	Return clampInt((((wet - dry) / (cap - dry)) * 100.0) as Int, 0, 100)
EndFunction

; The player's Dirt and Blood state: 0 clean (or recently washed), 1-4 the
; dirt level, plus 10 when that level carries blood
Int Function _dnbPlayerState()
	Int i = 3
	While i >= 0
		If PlayerRef.HasSpell(_dnbBlood[i])
			Return i + 11
		ElseIf PlayerRef.HasSpell(_dnbDirt[i])
			Return i + 1
		EndIf
		i -= 1
	EndWhile
	Return 0
EndFunction

; An NPC's Dirt and Blood blood, 0-4: the highest of its blood effects that
; is active
Int Function _dnbNpcBloodStage(Actor target)
	Return clampInt(_highestActive(target, _dnbNpcBlood), 0, 4)
EndFunction

; 1 + the index of the last effect in the list that is active on the actor,
; 0 for none, and always 0 without the Papyrus Extender
Int Function _highestActive(Actor target, MagicEffect[] effects)
	If !_po3
		Return 0
	EndIf
	MagicEffect[] active = PO3_SKSEFunctions.GetActiveEffects(target, false)
	If !active
		Return 0
	EndIf
	Int i = effects.Length - 1
	While i >= 0
		If active.Find(effects[i]) >= 0
			Return i + 1
		EndIf
		i -= 1
	EndWhile
	Return 0
EndFunction

; 0 clean to 4 covered in blood, by Just Blood's own effects or thresholds
Int Function getBloodStage(Actor target)
	If !Plugin_JustBlood
		Return 0
	EndIf
	Float hp = target.GetActorValuePercentage("Health")
	If hp >= 0.75 && !target.IsDead()
		Return 0
	ElseIf _po3
		Return _highestActive(target, _jbBlood)
	EndIf
	Int stage = 0
	If hp < 0.25
		stage = 4
	ElseIf hp < 0.4
		stage = 3
	ElseIf hp < 0.5
		stage = 2
	ElseIf hp < 0.75
		stage = 1
	EndIf
	If stage > 0 && !target.HasMagicEffect(_jbBlood[0])
		Return 0
	EndIf
	Return stage
EndFunction

; The Toggles page's note beside a switch: "<the mods read>,<the player's
; level now>", worked out as onWidgetStatusUpdate does. what: 0 dirt, 1
; wetness, 2 blood, 3 wounds. Call only for an icon a mod found here feeds.
String Function editorInfo(Int what)
	String source = ""
	Int stage = 0
	Int dnb = 0
	If what == 0
		If Plugin_Bathing
			source = "Bathing in Skyrim"
		EndIf
		If !Plugin_DirtAndBlood
			Return source + "," + getDirtPercentFor(PlayerRef) + "%"
		EndIf
		; Dirt and Blood has four levels and no percent: the worse of the two
		source = addSource(source, "Dirt and Blood")
		stage = percentToState9NotStrict(getDirtPercentFor(PlayerRef))
		dnb = (_dnbPlayerState() % 10) * 2
		If dnb > stage
			stage = dnb
		EndIf
		Return source + ",stage " + stage + "/8"
	ElseIf what == 1
		If Plugin_WetFunctionNG
			source = "Wet Function NG"
		ElseIf Plugin_WetFunction
			source = "Wet Function Redux"
		EndIf
		If _frostfallRuns()
			source = addSource(source, "Frostfall")
		EndIf
		Return source + "," + getWetPercentFor(PlayerRef) + "%"
	ElseIf what == 2
		stage = getBloodStage(PlayerRef)
		If Plugin_JustBlood
			source = "Just Blood"
		EndIf
		If Plugin_DirtAndBlood
			source = addSource(source, "Dirt and Blood")
			dnb = _dnbPlayerState() - 10
			If dnb > stage
				stage = dnb
			EndIf
		EndIf
		Return source + ",stage " + stage + "/4"
	EndIf
	Return "Combat Wound," + countText(getWoundCount(PlayerRef), "wound", "wounds")
EndFunction

; The wounds the actor wears, through SlaveTats' own query (it returns true
; on an error, and then nothing counts)
Int Function getWoundCount(Actor target)
	If !Plugin_CombatWound
		Return 0
	EndIf
	Int template = JValue.retain(JMap.object())
	Int matches = JValue.retain(JArray.object())
	JMap.setStr(template, "section", WOUND_SECTION)
	Int n = 0
	If !SlaveTats.query_applied_tattoos(target, template, matches)
		n = JArray.count(matches)
	EndIf
	JValue.release(matches)
	JValue.release(template)
	Return n
EndFunction

Function _loadDirtIcon(slw_bars iBars, Int slot)
	String[] d = StringUtil.Split("Clean,Fresh,Dusty,Slightly Dirty,Dirty,Grimy,Very Dirty,Filthy,Reeking", ",")
	loadStageIcon(config, iBars, DIRT_STATE, slot, iconbasepath + "dirt/dirt", d)
EndFunction

; the flag is claimed before the external load call, as in slw_module_sunhelm
Function _showWetIcon(slw_bars iBars, Int slot)
	If slot == 0
		_wetLoaded = true
	EndIf
	_loadWetIcon(iBars, slot)
EndFunction

Function _hideWetIcon(slw_bars iBars, Int slot)
	If slot == 0
		_wetLoaded = false
	EndIf
	wet_state_prv[slot] = EMPTY
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(WET_STATE, slot))
EndFunction

Function _loadWetIcon(slw_bars iBars, Int slot)
	String[] d = StringUtil.Split("Dry,Damp,Sweaty,Moist,Wet,Very Wet,Soaked,Drenched,Dripping", ",")
	loadStageIcon(config, iBars, WET_STATE, slot, iconbasepath + "wet/wet", d)
EndFunction

Function _loadBloodIcon(slw_bars iBars, Int slot)
	; Just Blood's own effect names
	String[] d = StringUtil.Split("Clean,Bloodstains,Large Bloodstains,Quite Bloody,Covered in Blood", ",")
	loadStageIcon(config, iBars, BLOOD_STATE, slot, iconbasepath + "blood/blood", d)
EndFunction

Function _loadWoundIcon(slw_bars iBars, Int slot)
	String[] d = StringUtil.Split("No Wounds,One Wound,Two Wounds,Three Wounds,Four or More Wounds", ",")
	loadStageIcon(config, iBars, WOUND_STATE, slot, woundbasepath, d)
EndFunction
