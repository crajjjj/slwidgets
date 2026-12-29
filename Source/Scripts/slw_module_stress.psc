Scriptname slw_module_stress extends slw_base_module
{Stress and Fear: the player's stress (the mod's 0-100 global) and fear.
The mod has no fear number: fear is the phobias the player carries, one
spell per creature type, picked up when badly hurt by that type and shed by
conquering it. The fear icon counts them, stage 8 for eight or more.
Player only, like the mod.

4.0.6: Advanced Nudity Detection's modesty, the player's too. A rank is a
faction rank, the rules in force a global, so nothing of AND's is called. Its
strict rules rank the whole (0-7), the others top and bottom apart (0-4), and
AND moves only the ranks of the rules in force: one icon or two, never the
three together, and none while its dynamic modesty is off.}
import slw_log
import slw_util

; Stress and Fear, with its global found
Bool Property Module_Ready = false auto hidden
Bool Property Plugin_AND = false auto hidden

slw_config Property config Auto
Actor Property PlayerRef Auto

GlobalVariable _stressTotal
Spell[] _phobias
GlobalVariable _andRules
Faction[] _andRanks

String STRESS_STATE = "Stress"
String FEAR_STATE = "Fear"
string iconbasepath = "widgets/iwant/widgets/library/stress/"
int EMPTY = -1
int _stress_prv = -1
int _fear_prv = -1
; the phobia count is 24 spell checks; phobias come and go with fights, so
; the count is reused for PHOBIA_RECHECK seconds
Int _phobiaCached = 0
Float _phobiaCheckedAt = -1.0
Float PHOBIA_RECHECK = 15.0
; properties: a script variable new in an update comes up empty in a save
String Property MODESTY_STATE = "AND_Modesty" AutoReadOnly Hidden
String Property MODESTY_TOP_STATE = "AND_ModestyTop" AutoReadOnly Hidden
String Property MODESTY_BOTTOM_STATE = "AND_ModestyBottom" AutoReadOnly Hidden
; per part (0 strict, 1 top, 2 bottom): -1 not known (the modules were reset, the
; bars not), 0 not on the bar, 1 on it with no stage sent yet, else the stage
; sent + 2
Int[] _modestyOnBar

;override
Bool Function isInterfaceActive()
	Return Module_Ready || Plugin_AND
EndFunction

;override
Function resetInterface()
	Module_Ready = false
	Plugin_AND = false
	_stress_prv = EMPTY
	_fear_prv = EMPTY
	_phobiaCheckedAt = -1.0
	Int[] unknown = new Int[3]
	unknown[0] = -1
	unknown[1] = -1
	unknown[2] = -1
	_modestyOnBar = unknown
EndFunction

;override
Function initInterface()
	_initStressFear()
	_initAND()
EndFunction

; Every load, so the mod removed in the middle of a save is noticed
Function _initAND()
	If !isANDReady()
		Plugin_AND = false
		Return
	EndIf
	String plugin = "Advanced Nudity Detection.esp"
	_andRules = Game.GetFormFromFile(0x00086F, plugin) as GlobalVariable   ; AND_DynamicModesty
	Faction[] ranks = new Faction[3]
	ranks[0] = Game.GetFormFromFile(0x00086D, plugin) as Faction           ; AND_ModestyFaction
	ranks[1] = Game.GetFormFromFile(0x0008A3, plugin) as Faction           ; AND_TopModestyFaction
	ranks[2] = Game.GetFormFromFile(0x0008A4, plugin) as Faction           ; AND_BottomModestyFaction
	_andRanks = ranks
	Bool found = _andRules && ranks[0] && ranks[1] && ranks[2]
	If found && !Plugin_AND
		WriteLog("ModuleStress: Advanced Nudity Detection.esp found")
	ElseIf !found
		WriteLog("ModuleStress: Advanced Nudity Detection's modesty was not found (4.1.5 or newer is needed)", 1)
	EndIf
	Plugin_AND = found
EndFunction

Function _initStressFear()
	If Module_Ready || !isStressFearReady()
		Return
	EndIf
	WriteLog("ModuleStress: Stress and Fear.esp found")
	String plugin = "Stress and Fear.esp"
	_stressTotal = Game.GetFormFromFile(0x000801, plugin) as GlobalVariable
	; the 24 phobia spells of Stress and Fear 2.07 (Stress_PhobiaSpell_*)
	Int[] ids = new Int[24]
	ids[0] = 0x000817
	ids[1] = 0x000824
	ids[2] = 0x00082F
	ids[3] = 0x000833
	ids[4] = 0x000839
	ids[5] = 0x00083E
	ids[6] = 0x000843
	ids[7] = 0x000848
	ids[8] = 0x00084D
	ids[9] = 0x000852
	ids[10] = 0x000857
	ids[11] = 0x00085C
	ids[12] = 0x000861
	ids[13] = 0x000866
	ids[14] = 0x00086B
	ids[15] = 0x000870
	ids[16] = 0x000878
	ids[17] = 0x00087E
	ids[18] = 0x000883
	ids[19] = 0x000888
	ids[20] = 0x00088D
	ids[21] = 0x000892
	ids[22] = 0x000897
	ids[23] = 0x000898
	Spell[] found = new Spell[24]
	Int n = 0
	Int i = 0
	While i < ids.Length
		Spell sp = Game.GetFormFromFile(ids[i], plugin) as Spell
		If sp
			found[n] = sp
			n += 1
		EndIf
		i += 1
	EndWhile
	_phobias = found
	If _stressTotal
		Module_Ready = true
		WriteLog("ModuleStress: " + n + " phobia spells resolved")
	Else
		WriteLog("ModuleStress: Stress_Total not found", 2)
	EndIf
EndFunction

;override
Event onWidgetReload(slw_bars iBars, Actor target, Int slot)
	_stress_prv = EMPTY
	_fear_prv = EMPTY
	_phobiaCheckedAt = -1.0
	iBars.releaseIcon(slwGetModName(), STRESS_STATE)
	iBars.releaseIcon(slwGetModName(), FEAR_STATE)
	iBars.releaseIcon(slwGetModName(), MODESTY_STATE)
	iBars.releaseIcon(slwGetModName(), MODESTY_TOP_STATE)
	iBars.releaseIcon(slwGetModName(), MODESTY_BOTTOM_STATE)
	; after the releases: an update let in between them may have loaded one, and
	; loading a loaded icon again does nothing, while a missed one stays away
	_modestyOnBar = new Int[3]
	If !target || !isInterfaceActive()
		Return
	EndIf
	If Module_Ready && config.isOn(config.module_saf_stress)
		_loadStressIcon(iBars)
	EndIf
	If Module_Ready && config.isOn(config.module_saf_fear)
		_loadFearIcon(iBars)
	EndIf
	_updateModesty(iBars, target)
EndEvent

;override
Event onWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
	Bool ready = target && Module_Ready
	If ready && config.isOn(config.module_saf_stress)
		_loadStressIcon(iBars)
	Else
		iBars.releaseIcon(slwGetModName(), STRESS_STATE)
		_stress_prv = EMPTY
	EndIf
	If ready && config.isOn(config.module_saf_fear)
		_loadFearIcon(iBars)
	Else
		iBars.releaseIcon(slwGetModName(), FEAR_STATE)
		_fear_prv = EMPTY
	EndIf
	_updateModesty(iBars, target)
EndEvent

;override
Event onWidgetStatusUpdate(slw_bars iBars, Actor target, Int slot)
	If !target || !isInterfaceActive()
		Return
	EndIf
	If Module_Ready && config.isOn(config.module_saf_stress)
		Int stressCurr = percentToState9NotStrict(getStressPercent())
		If _stress_prv == EMPTY || _stress_prv != stressCurr
			setIconStatus(iBars, STRESS_STATE, stressCurr)
			_stress_prv = stressCurr
		EndIf
	EndIf
	If Module_Ready && config.isOn(config.module_saf_fear)
		Int fearCurr = clampInt(_cachedPhobiaCount(target), 0, 8)
		If _fear_prv == EMPTY || _fear_prv != fearCurr
			setIconStatus(iBars, FEAR_STATE, fearCurr)
			_fear_prv = fearCurr
		EndIf
	EndIf
	_updateModesty(iBars, target)
EndEvent

; AND's rules in force: 0 none (no AND, or its dynamic modesty is off), 1
; strict, 2 top and bottom apart. AND keeps the global in step with its menu.
Int Function getModestyRules()
	If !Plugin_AND
		Return 0
	EndIf
	Return _andRules.GetValue() as Int
EndFunction

; For the switch on the Toggles page too
Bool Function canShowModesty()
	Return getModestyRules() > 0
EndFunction

; part 0 the whole, 1 top, 2 bottom; -1 for a part the rules do not rank. An
; actor AND has not ranked yet is not in the faction (-2): modest, as in its menu
Int Function getModestyStage(Int part, Actor target)
	Int rules = getModestyRules()
	If part == 0 && rules == 1
		Return clampInt(target.GetFactionRank(_andRanks[0]), 0, 7)
	ElseIf part > 0 && rules == 2
		Return clampInt(target.GetFactionRank(_andRanks[part]), 0, 4)
	EndIf
	Return -1
EndFunction

; The rules can change at any time, so every pass loads and releases too
Function _updateModesty(slw_bars iBars, Actor target)
	If !_modestyOnBar
		_modestyOnBar = new Int[3]
	EndIf
	Bool wanted = target && Plugin_AND && config.isOn(config.module_and_modesty)
	Int part = 0
	While part < 3
		Int stage = -1
		If wanted
			stage = getModestyStage(part, target)
		EndIf
		If stage < 0
			If _modestyOnBar[part] != 0
				_modestyOnBar[part] = 0
				iBars.releaseIcon(slwGetModName(), _modestyName(part))
			EndIf
		Else
			If _modestyOnBar[part] <= 0
				; claimed before the external load call, which lets another update in
				_modestyOnBar[part] = 1
				_loadModestyIcon(iBars, part)
			EndIf
			If _modestyOnBar[part] != stage + 2
				setIconStatus(iBars, _modestyName(part), stage)
				_modestyOnBar[part] = stage + 2
			EndIf
		EndIf
		part += 1
	EndWhile
EndFunction

String Function _modestyName(Int part)
	If part == 0
		Return MODESTY_STATE
	ElseIf part == 1
		Return MODESTY_TOP_STATE
	EndIf
	Return MODESTY_BOTTOM_STATE
EndFunction

Int Function getStressPercent()
	If !_stressTotal
		Return 0
	EndIf
	Return clampInt(_stressTotal.GetValue() as Int, 0, 100)
EndFunction

; The Toggles page's note beside a switch: "<the mod read>,<the player's
; level now>". what: 0 stress, 1 fear (both only while Module_Ready), 2
; modesty (only while canShowModesty()).
String Function editorInfo(Int what)
	If what == 0
		Return "Stress and Fear," + getStressPercent() + "%"
	ElseIf what == 1
		Return "Stress and Fear," + countText(_cachedPhobiaCount(PlayerRef), "phobia", "phobias")
	ElseIf getModestyRules() == 2
		Return "Advanced Nudity Detection,top " + getModestyStage(1, PlayerRef) + "/4 bottom " + getModestyStage(2, PlayerRef) + "/4"
	EndIf
	Return "Advanced Nudity Detection,stage " + getModestyStage(0, PlayerRef) + "/7"
EndFunction

; real time restarts at every game launch: a stamp from before a load is stale
Int Function _cachedPhobiaCount(Actor target)
	Float now = Utility.GetCurrentRealTime()
	If _phobiaCheckedAt < 0.0 || now < _phobiaCheckedAt || now - _phobiaCheckedAt >= PHOBIA_RECHECK
		_phobiaCached = getPhobiaCount(target)
		_phobiaCheckedAt = now
	EndIf
	Return _phobiaCached
EndFunction

Int Function getPhobiaCount(Actor target)
	Int count = 0
	Int i = 0
	While i < _phobias.Length
		If _phobias[i] && target.HasSpell(_phobias[i])
			count += 1
		EndIf
		i += 1
	EndWhile
	Return count
EndFunction

Function _loadStressIcon(slw_bars iBars)
	String[] d = StringUtil.Split("Calm,Relaxed,Uneasy,Tense,Stressed,Very Stressed,Anxious,Overwhelmed,Breaking", ",")
	loadStageIcon(config, iBars, STRESS_STATE, 0, iconbasepath + "stress/stress", d)
EndFunction

Function _loadFearIcon(slw_bars iBars)
	String[] d = StringUtil.Split("No Phobia,1 Phobia,2 Phobias,3 Phobias,4 Phobias,5 Phobias,6 Phobias,7 Phobias,8+ Phobias", ",")
	loadStageIcon(config, iBars, FEAR_STATE, 0, iconbasepath + "fear/fear", d)
EndFunction

; AND's own rank names
Function _loadModestyIcon(slw_bars iBars, Int part)
	String base = "widgets/iwant/widgets/library/and/"
	If part == 0
		String[] d = StringUtil.Split("Modest,Reasonable,Relaxed,Comfortable,Tease,Brazen,Immodest,Shameless", ",")
		loadStageIcon(config, iBars, MODESTY_STATE, 0, base + "modesty/modesty", d)
		Return
	EndIf
	String[] ranks = StringUtil.Split("Shy,Comfortable,Brazen,Immodest,Shameless", ",")
	If part == 1
		loadStageIcon(config, iBars, MODESTY_TOP_STATE, 0, base + "top/top", ranks)
	Else
		loadStageIcon(config, iBars, MODESTY_BOTTOM_STATE, 0, base + "bottom/bottom", ranks)
	EndIf
EndFunction
