Scriptname slw_module_sunhelm extends slw_base_module
{Survival needs of the player: SunHelm's food, thirst, cold and fatigue, the
Creation Club Survival Mode's hunger, cold and exhaustion on the food, cold
and fatigue icons (Survival Mode has no thirst), and since 4.0.4 iNeed's or
Realistic Needs and Diseases' hunger, thirst and fatigue and Frostfall's
exposure as cold. Player only: iNeed's followers have no level of their own to
read, the others track nobody else.

A need shows one mod, the first of these that runs it now: SunHelm, Survival
Mode, iNeed, RND, and for cold SunHelm, Survival Mode, Frostfall.

SunHelm's and Survival Mode's needs are the percent of the level their worst
stage starts at, the share SunHelm itself works its stages from. The SunHelm
quests are held as Quest; slw_interface_sunhelm does the casts.

SunHelm turns a need off by stopping its quest (StopSystem), which leaves the
level where it was, so a SunHelm need shows only while its quest runs, and it
wins a need that both mods run.

Survival Mode keeps each need's level in a global. Its own scripts stop a
need's quest to turn the need off and hard-code the stage thresholds (the
worst stage at hunger 770, cold 800, exhaustion 800). Survival Mode Improved
strips those scripts and runs the needs in its DLL: there a need is on while
the mode is, its SMI_<need>ShouldBeEnabled global is set and its
SMI_Current<need>Stage global is not -1 (the DLL also stops a need with its
switch on: a vampire's hunger by its ini, a race without needs, Oblivion,
jail, and leaves the level frozen), and its worst stage is its
Survival_<need>Stage5Value global.

iNeed counts down, from 110 (full) to 0, and at 0 goes on worsening by its
penalty, 1 to 3: the first six stages are the way down, the last three the
penalties. The level is a property of its quest script (slw_interface_ineed
does the cast), penalty and rate are globals. A need it does not run has a
rate of 0; the mod switched off is its EnableMod property.

RND counts points up from 0, against four (hunger five) level thresholds that
are far from even (hunger 5, 30, 60, 120, 240). Each level gets an equal share
of the icon, so the stages keep step with RND's own messages. All globals. A
rate of 0 is its way to switch a need off; a vampire's hunger and thirst it
stops, unless its mortal vampire setting is on, and leaves them at 10.

Frostfall's exposure runs from 0 to 120 with a level every 20; its last level,
freezing to death, starts at 100, the icon's last stage. FrostfallRunning is 2
while the mod is on, 1 while it is off. Globals too.}
import slw_log
import slw_util

; SunHelm found (the name predates Survival Mode support)
Bool Property Module_Ready = false auto hidden
Bool Property Plugin_Survival = false auto hidden
Bool Property Plugin_SurvivalImproved = false auto hidden
Bool Property Plugin_INeed = false auto hidden
Bool Property Plugin_RND = false auto hidden
Bool Property Plugin_Frostfall = false auto hidden

slw_config Property config Auto
Actor Property PlayerRef Auto

Quest _hungerQ
Quest _thirstQ
Quest _coldQ
Quest _fatigueQ

; Survival Mode, indexed like the needs below (1, thirst, stays empty)
GlobalVariable _svEnabled
GlobalVariable _svEnabledShared
GlobalVariable[] _svLevel
GlobalVariable[] _svWorst
GlobalVariable[] _svSwitch
; SMI's current stage per need: -1 while its DLL has the need stopped
GlobalVariable[] _svStage
Quest[] _svQuest
Float SV_WORST_DEFAULT = 800.0

; iNeed and RND, indexed like the needs below (2, cold, stays empty)
Quest _inQuest
GlobalVariable[] _inRate
GlobalVariable[] _inPenalty
GlobalVariable _rndState
GlobalVariable _rndMortalVampire
Keyword _vampire
GlobalVariable[] _rndPoints
GlobalVariable[] _rndRate
; where a need's levels 1-5 start, five entries per need: [need * 5 + level - 1]
GlobalVariable[] _rndLevels
GlobalVariable _ffRunning
GlobalVariable _ffExposure

String FOOD_STATE = "SH_Food"
String THIRST_STATE = "SH_Thirst"
String COLD_STATE = "SH_Cold"
String FATIGUE_STATE = "SH_Fatigue"
string iconbasepath = "widgets/iwant/widgets/library/sunhelm/"
int EMPTY = -1
; per need, index 0 food, 1 thirst, 2 cold, 3 fatigue
int[] _prv
Bool[] _loaded

;override
Bool Function isInterfaceActive()
	Return Module_Ready || Plugin_Survival || Plugin_INeed || Plugin_RND || Plugin_Frostfall
EndFunction

; A need this install can show now: Survival Mode's three only while the mode
; is on (its plugin comes with every Anniversary install, used or not), the
; others' while their mod is switched on
Bool Function canShowNeed(Int need)
	If Module_Ready || (Plugin_Survival && need != 1 && _survivalModeOn())
		Return true
	ElseIf need == 2
		Return _frostfallRuns()
	EndIf
	Return _iNeedOn() || _rndOn()
EndFunction

Bool Function _iNeedOn()
	Return Plugin_INeed && slw_interface_ineed.isEnabled(_inQuest)
EndFunction

Bool Function _rndOn()
	Return Plugin_RND && _rndState.GetValue() == 1.0
EndFunction

Bool Function _frostfallRuns()
	Return Plugin_Frostfall && _ffRunning.GetValue() == 2.0
EndFunction

Bool Function _survivalModeOn()
	Return _svEnabled.GetValue() >= 1.0 || (_svEnabledShared && _svEnabledShared.GetValue() >= 1.0)
EndFunction

Function _ensureArrays()
	If !_prv || _prv.Length < getSlotCount()
		_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
	If !_loaded || _loaded.Length < getSlotCount()
		_loaded = Utility.CreateBoolArray(getSlotCount(), false)
	EndIf
EndFunction

;override
Function resetInterface()
	Module_Ready = false
	Plugin_Survival = false
	Plugin_SurvivalImproved = false
	Plugin_INeed = false
	Plugin_RND = false
	Plugin_Frostfall = false
	GlobalVariable[] noLevels   ; assigning None to an array logs a cast error
	_svLevel = noLevels
	_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	_loaded = Utility.CreateBoolArray(getSlotCount(), false)
EndFunction

;override
Function initInterface()
	_ensureArrays()
	If !Module_Ready && isSunHelmReady()
		WriteLog("ModuleSunHelm: SunHelmSurvival.esp found")
		_hungerQ = Game.GetFormFromFile(0x008EE8, "SunHelmSurvival.esp") as Quest
		_thirstQ = Game.GetFormFromFile(0x05C470, "SunHelmSurvival.esp") as Quest
		_coldQ = Game.GetFormFromFile(0x6A13C2, "SunHelmSurvival.esp") as Quest
		_fatigueQ = Game.GetFormFromFile(0x01E844, "SunHelmSurvival.esp") as Quest
		If _hungerQ && _thirstQ && _coldQ && _fatigueQ
			Module_Ready = true
		Else
			WriteLog("ModuleSunHelm: a SunHelm need quest was not found (hunger " + _hungerQ + ", thirst " + _thirstQ + ", cold " + _coldQ + ", fatigue " + _fatigueQ + ")", 2)
		EndIf
	EndIf
	; every load: Survival Mode Improved can come or go mid-save, and a save
	; from 3.4.3 or older lacks SMI's stage globals
	If isSurvivalModeReady()
		_initSurvival()
	ElseIf Plugin_Survival
		; the plugin left the load order: its forms read None from now on
		WriteLog("ModuleSunHelm: Survival Mode no longer installed")
		Plugin_Survival = false
		Plugin_SurvivalImproved = false
		GlobalVariable[] noLevels
		_svLevel = noLevels
	EndIf
	_initINeed()
	_initRND()
	_initFrostfall()
EndFunction

; These three run on every load too. The flag goes off first when the plugin is
; gone, and is set last when it is there, so nothing reads a form not yet found
Function _initINeed()
	If !isINeedReady()
		Plugin_INeed = false
		Return
	EndIf
	Bool wasOn = Plugin_INeed
	String p = "iNeed.esp"
	Quest q = Game.GetFormFromFile(0x000D62, p) as Quest                     ; _SNQuest
	GlobalVariable[] rate = new GlobalVariable[4]
	rate[0] = Game.GetFormFromFile(0x005933, p) as GlobalVariable      ; _SNHungerRate
	rate[1] = Game.GetFormFromFile(0x005934, p) as GlobalVariable      ; _SNThirstRate
	rate[3] = Game.GetFormFromFile(0x005932, p) as GlobalVariable      ; _SNFatigueRate
	GlobalVariable[] penalty = new GlobalVariable[4]
	penalty[0] = Game.GetFormFromFile(0x0012DB, p) as GlobalVariable   ; _SNHungerPenalty
	penalty[1] = Game.GetFormFromFile(0x004378, p) as GlobalVariable   ; _SNThirstPenalty
	penalty[3] = Game.GetFormFromFile(0x0012DC, p) as GlobalVariable   ; _SNFatiguePenalty
	_inQuest = q
	_inRate = rate
	_inPenalty = penalty
	Plugin_INeed = q && rate[0] && rate[1] && rate[3] && penalty[0] && penalty[1] && penalty[3]
	If !Plugin_INeed
		WriteLog("ModuleSunHelm: iNeed's quest or a need global was not found", 2)
	ElseIf !wasOn
		WriteLog("ModuleSunHelm: iNeed.esp found")
	EndIf
EndFunction

Function _initRND()
	If !isRNDReady()
		Plugin_RND = false
		Return
	EndIf
	Bool wasOn = Plugin_RND
	String p = "RealisticNeedsandDiseases.esp"
	GlobalVariable running = Game.GetFormFromFile(0x012C4C, p) as GlobalVariable   ; RND_State
	GlobalVariable mortal = Game.GetFormFromFile(0x058239, p) as GlobalVariable    ; RND_MortalVamp
	GlobalVariable[] points = new GlobalVariable[4]
	points[0] = Game.GetFormFromFile(0x002884, p) as GlobalVariable    ; RND_HungerPoints
	points[1] = Game.GetFormFromFile(0x002E07, p) as GlobalVariable    ; RND_ThirstPoints
	points[3] = Game.GetFormFromFile(0x00BAC2, p) as GlobalVariable    ; RND_SleepPoints
	GlobalVariable[] rate = new GlobalVariable[4]
	rate[0] = Game.GetFormFromFile(0x002DE7, p) as GlobalVariable      ; RND_HungerPointsPerHour
	rate[1] = Game.GetFormFromFile(0x002E08, p) as GlobalVariable      ; RND_ThirstPointsPerHour
	rate[3] = Game.GetFormFromFile(0x00BAC3, p) as GlobalVariable      ; RND_SleepPointsPerHour
	GlobalVariable[] levels = new GlobalVariable[20]
	Bool found = running && mortal && points[0] && points[1] && points[3] && rate[0] && rate[1] && rate[3]
	; RND_HungerLevel01-05, RND_ThirstLevel01-04, RND_SleepLevel01-04
	found = _addLevels(levels, 0, 5, 0x002DEA, p) && found
	found = _addLevels(levels, 5, 4, 0x002E0B, p) && found
	found = _addLevels(levels, 15, 4, 0x00BAC5, p) && found
	_rndState = running
	_rndMortalVampire = mortal
	_vampire = Game.GetFormFromFile(0x0A82BB, "Skyrim.esm") as Keyword
	_rndPoints = points
	_rndRate = rate
	_rndLevels = levels
	Plugin_RND = found
	If !found
		WriteLog("ModuleSunHelm: a Realistic Needs and Diseases global was not found", 2)
	ElseIf !wasOn
		WriteLog("ModuleSunHelm: RealisticNeedsandDiseases.esp found")
	EndIf
EndFunction

; count globals with consecutive form IDs into the list from index at on;
; false when one is missing
Bool Function _addLevels(GlobalVariable[] list, Int at, Int count, Int formId, String plugin)
	Bool found = true
	Int i = 0
	While i < count
		list[at + i] = Game.GetFormFromFile(formId + i, plugin) as GlobalVariable
		found = found && list[at + i]
		i += 1
	EndWhile
	Return found
EndFunction

Function _initFrostfall()
	If !isFrostfallReady()
		Plugin_Frostfall = false
		Return
	EndIf
	Bool wasOn = Plugin_Frostfall
	_ffRunning = Game.GetFormFromFile(0x06DCFB, "Frostfall.esp") as GlobalVariable    ; FrostfallRunning
	_ffExposure = Game.GetFormFromFile(0x00183D, "Frostfall.esp") as GlobalVariable   ; _Frost_AttributeExposure
	Plugin_Frostfall = _ffRunning && _ffExposure
	If !Plugin_Frostfall
		WriteLog("ModuleSunHelm: a Frostfall global was not found (3.4 or newer is needed)", 2)
	ElseIf !wasOn
		WriteLog("ModuleSunHelm: Frostfall.esp found")
	EndIf
EndFunction

; Runs on every load. Each list is filled in a local and assigned whole: an
; update pass that wakes during the load reads the old list or the new one,
; never one half filled
Function _initSurvival()
	Bool wasOn = Plugin_Survival
	Bool wasImproved = Plugin_SurvivalImproved
	String cc = "ccQDRSSE001-SurvivalMode.esl"
	GlobalVariable enabled = Game.GetFormFromFile(0x000826, cc) as GlobalVariable   ; Survival_ModeEnabled
	GlobalVariable enabledShared = Game.GetFormFromFile(0x00314A, "Update.esm") as GlobalVariable ; Survival_ModeEnabledShared
	GlobalVariable[] level = new GlobalVariable[4]
	level[0] = Game.GetFormFromFile(0x00081A, cc) as GlobalVariable   ; Survival_HungerNeedValue
	level[2] = Game.GetFormFromFile(0x00081B, cc) as GlobalVariable   ; Survival_ColdNeedValue
	level[3] = Game.GetFormFromFile(0x000816, cc) as GlobalVariable   ; Survival_ExhaustionNeedValue
	Quest[] needQuest = new Quest[4]
	needQuest[0] = Game.GetFormFromFile(0x000894, cc) as Quest        ; Survival_NeedHungerQuest
	needQuest[2] = Game.GetFormFromFile(0x000896, cc) as Quest        ; Survival_NeedColdQuest
	needQuest[3] = Game.GetFormFromFile(0x000899, cc) as Quest        ; Survival_NeedExhaustionQuest
	GlobalVariable[] worst = new GlobalVariable[4]
	GlobalVariable[] switches = new GlobalVariable[4]
	GlobalVariable[] stage
	; the stock scripts hard-code 770 for the worst hunger stage, which this
	; global also holds; SMI overrides it (360) and reads it
	worst[0] = Game.GetFormFromFile(0x000805, cc) as GlobalVariable   ; Survival_HungerStage5Value
	Bool improved = isSurvivalModeImprovedReady()
	If improved
		String smi = "SurvivalModeImproved.esp"
		worst[2] = Game.GetFormFromFile(0x000D24, smi) as GlobalVariable    ; Survival_ColdStage5Value
		worst[3] = Game.GetFormFromFile(0x000A1B, smi) as GlobalVariable    ; Survival_ExhaustionStage5Value
		switches[0] = Game.GetFormFromFile(0x000F27, smi) as GlobalVariable   ; SMI_HungerShouldBeEnabled
		switches[2] = Game.GetFormFromFile(0x000F28, smi) as GlobalVariable   ; SMI_ColdShouldBeEnabled
		switches[3] = Game.GetFormFromFile(0x000F29, smi) as GlobalVariable   ; SMI_ExhaustionShouldBeEnabled
		stage = new GlobalVariable[4]
		stage[0] = Game.GetFormFromFile(0x000A14, smi) as GlobalVariable    ; SMI_CurrentHungerStage
		stage[2] = Game.GetFormFromFile(0x000D1E, smi) as GlobalVariable    ; SMI_CurrentColdStage
		stage[3] = Game.GetFormFromFile(0x000A1C, smi) as GlobalVariable    ; SMI_CurrentExhaustionStage
	EndIf
	_svEnabled = enabled
	_svEnabledShared = enabledShared
	_svQuest = needQuest
	_svWorst = worst
	_svSwitch = switches
	_svStage = stage
	_svLevel = level
	Plugin_SurvivalImproved = improved
	Plugin_Survival = enabled && level[0] && level[2] && level[3]
	If Plugin_Survival && (!wasOn || wasImproved != improved)
		WriteLog("ModuleSunHelm: Survival Mode found (Survival Mode Improved: " + improved + ")")
	ElseIf !Plugin_Survival
		WriteLog("ModuleSunHelm: a Survival Mode need global was not found", 2)
	EndIf
EndFunction

Quest Function _quest(Int need)
	If need == 0
		Return _hungerQ
	ElseIf need == 1
		Return _thirstQ
	ElseIf need == 2
		Return _coldQ
	EndIf
	Return _fatigueQ
EndFunction

String Function _iconName(Int need)
	If need == 0
		Return FOOD_STATE
	ElseIf need == 1
		Return THIRST_STATE
	ElseIf need == 2
		Return COLD_STATE
	EndIf
	Return FATIGUE_STATE
EndFunction

Bool Function _switchOn(Int need)
	If need == 0
		Return config.isOn(config.module_sh_food)
	ElseIf need == 1
		Return config.isOn(config.module_sh_thirst)
	ElseIf need == 2
		Return config.isOn(config.module_sh_cold)
	EndIf
	Return config.isOn(config.module_sh_fatigue)
EndFunction

Bool Function _sunHelmRuns(Int need)
	If !Module_Ready
		Return false
	EndIf
	Quest q = _quest(need)
	Return q && q.IsRunning()
EndFunction

Bool Function _survivalRuns(Int need)
	If !Plugin_Survival || need == 1 || !_svLevel
		Return false
	EndIf
	If !_survivalModeOn()
		Return false
	EndIf
	If Plugin_SurvivalImproved
		; its DLL runs the needs, the quests have no scripts left to stop
		If _svSwitch[need] && _svSwitch[need].GetValue() < 1.0
			Return false
		EndIf
		; it also stops a need whose switch is on (a vampire's hunger by its
		; ini, a race without needs, Oblivion, jail) and leaves the value
		; frozen; a stopped need's stage is -1, a running one's 0-5
		Return !_svStage || !_svStage[need] || _svStage[need].GetValue() >= 0.0
	EndIf
	Quest q = _svQuest[need]
	Return q && q.IsRunning()
EndFunction

; not for cold
Bool Function _iNeedRuns(Int need)
	If !Plugin_INeed || _inRate[need].GetValue() <= 0.0
		Return false
	EndIf
	Return slw_interface_ineed.isEnabled(_inQuest)
EndFunction

; not for cold
Bool Function _rndRuns(Int need)
	If !_rndOn() || _rndRate[need].GetValue() <= 0.0
		Return false
	EndIf
	; vampires still get tired, but RND stops their hunger and thirst
	Return need == 3 || _rndMortalVampire.GetValue() == 1.0 || !PlayerRef.HasKeyword(_vampire)
EndFunction

; Which mod shows this need now: 0 none (icon off), 1 SunHelm, 2 Survival Mode,
; 3 iNeed, 4 RND, 5 Frostfall
Int Function _source(Int need)
	If !_switchOn(need)
		Return 0
	EndIf
	Return _sourceNow(need)
EndFunction

; The same, whatever the need's switch says
Int Function _sourceNow(Int need)
	If _sunHelmRuns(need)
		Return 1
	ElseIf _survivalRuns(need)
		Return 2
	ElseIf need == 2
		If _frostfallRuns()
			Return 5
		EndIf
	ElseIf _iNeedRuns(need)
		Return 3
	ElseIf _rndRuns(need)
		Return 4
	EndIf
	Return 0
EndFunction

; The Toggles page's note beside a need's switch: "<the mod read>,<the
; player's level now>", a percent where the mod has one. A need no mod runs
; now names the mod that would. Call only while canShowNeed(need).
String Function editorInfo(Int need)
	Int src = _sourceNow(need)
	If src == 0
		If Module_Ready
			Return "SunHelm,not running"
		ElseIf Plugin_Survival && need != 1 && _survivalModeOn()
			Return _sourceName(2) + ",not running"
		ElseIf need != 2 && _iNeedOn()
			Return "iNeed,not running"
		ElseIf need != 2 && _rndOn()
			Return _sourceName(4) + ",not running"
		EndIf
		Return ","
	ElseIf src <= 2
		Return _sourceName(src) + "," + _percent(need, src) + "%"
	EndIf
	Return _sourceName(src) + ",stage " + _stage(need, src) + "/8"
EndFunction

String Function _sourceName(Int src)
	If src == 1
		Return "SunHelm"
	ElseIf src == 2
		If Plugin_SurvivalImproved
			Return "Survival Mode Improved"
		EndIf
		Return "Survival Mode"
	ElseIf src == 3
		Return "iNeed"
	ElseIf src == 4
		Return "Realistic Needs and Diseases"
	EndIf
	Return "Frostfall"
EndFunction

; The icon's stage, 0-8, from the mod _source named
Int Function _stage(Int need, Int src)
	If src == 3
		Return _iNeedStage(need)
	ElseIf src == 4
		Return _rndStage(need)
	ElseIf src == 5
		Return shareToState9(_ffExposure.GetValue() / 100.0)
	EndIf
	Return percentToState9NotStrict(_percent(need, src))
EndFunction

Int Function _iNeedStage(Int need)
	Float level = slw_interface_ineed.getLevel(_inQuest, need)
	If level > 0.0
		Return clampInt(((100.0 - level) * 0.06) as Int, 0, 5)
	EndIf
	; iNeed writes the penalty a moment after the level reached 0
	Return clampInt(5 + (_inPenalty[need].GetValue() as Int), 6, 8)
EndFunction

Int Function _rndStage(Int need)
	Float points = _rndPoints[need].GetValue()
	Int levels = 4
	If need == 0
		levels = 5
	EndIf
	Float from = 0.0
	Int i = 0
	While i < levels
		Float next = _rndLevels[need * 5 + i].GetValue()
		If points < next
			Return shareToState9((i + (points - from) / (next - from)) / levels)
		EndIf
		from = next
		i += 1
	EndWhile
	Return 8
EndFunction

Int Function _percent(Int need, Int src)
	If src == 2
		Return _survivalPercent(need)
	ElseIf need == 0
		Return slw_interface_sunhelm.getHungerPercent(_hungerQ)
	ElseIf need == 1
		Return slw_interface_sunhelm.getThirstPercent(_thirstQ)
	ElseIf need == 2
		Return slw_interface_sunhelm.getColdPercent(_coldQ)
	EndIf
	Return slw_interface_sunhelm.getFatiguePercent(_fatigueQ)
EndFunction

Int Function _survivalPercent(Int need)
	Float worst = SV_WORST_DEFAULT
	If _svWorst[need]
		worst = _svWorst[need].GetValue()
	EndIf
	If worst <= 0.0
		Return 0
	EndIf
	Return clampInt(((_svLevel[need].GetValue() / worst) * 100.0) as Int, 0, 100)
EndFunction

Function _release(slw_bars iBars, Int need)
	_loaded[need] = false
	_prv[need] = EMPTY
	iBars.releaseIcon(slwGetModName(), _iconName(need))
EndFunction

; Load the icon when its switch is on and a mod runs that need, release it
; otherwise; returns the source (_source). The flag is claimed before the
; external load call, so a release that runs while the load is in flight
; leaves the flag false and the next tick loads again (a no-op when the icon
; is there).
Int Function _sync(slw_bars iBars, Int need)
	Int src = _source(need)
	If src > 0
		If !_loaded[need]
			_loaded[need] = true
			_loadIcon(iBars, need)
		EndIf
	ElseIf _loaded[need]
		_release(iBars, need)
	EndIf
	Return src
EndFunction

;override
Event onWidgetReload(slw_bars iBars, Actor target, Int slot)
	_ensureArrays()
	Int need = 0
	While need < 4
		_release(iBars, need)
		need += 1
	EndWhile
	If !target || !isInterfaceActive()
		Return
	EndIf
	need = 0
	While need < 4
		_sync(iBars, need)
		need += 1
	EndWhile
EndEvent

;override
Event onWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
	_ensureArrays()
	Int need = 0
	While need < 4
		If target && isInterfaceActive()
			_sync(iBars, need)
		ElseIf _loaded[need]
			_release(iBars, need)
		EndIf
		need += 1
	EndWhile
EndEvent

;override
Event onWidgetStatusUpdate(slw_bars iBars, Actor target, Int slot)
	_ensureArrays()
	If !target || !isInterfaceActive()
		Return
	EndIf
	Int need = 0
	While need < 4
		Int src = _sync(iBars, need)
		If src > 0 && _loaded[need]
			Int stage = _stage(need, src)
			If _prv[need] == EMPTY || _prv[need] != stage
				setIconStatus(iBars, _iconName(need), stage)
				_prv[need] = stage
			EndIf
		EndIf
		need += 1
	EndWhile
EndEvent

Function _loadIcon(slw_bars iBars, Int need)
	String[] d
	String path
	If need == 0
		d = StringUtil.Split("Full,Satisfied,Content,Peckish,Hungry,Very Hungry,Famished,Starving,Starved", ",")
		path = iconbasepath + "food/food"
	ElseIf need == 1
		d = StringUtil.Split("Quenched,Refreshed,Fine,Slightly Dry,Thirsty,Very Thirsty,Parched,Dehydrated,Dying of Thirst", ",")
		path = iconbasepath + "thirst/thirst"
	ElseIf need == 2
		d = StringUtil.Split("Warm,Comfortable,Cool,Chilly,Cold,Very Cold,Freezing,Frostbitten,Hypothermic", ",")
		path = iconbasepath + "cold/cold"
	Else
		d = StringUtil.Split("Rested,Fresh,Fine,Tired,Weary,Very Tired,Exhausted,Drained,Collapsing", ",")
		path = iconbasepath + "fatigue/fatigue"
	EndIf
	loadStageIcon(config, iBars, _iconName(need), 0, path, d)
EndFunction
