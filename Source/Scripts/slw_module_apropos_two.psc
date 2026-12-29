Scriptname slw_module_apropos_two extends slw_base_module  
import slw_log
import slw_util
import slw_interface_appr2

Bool Property Module_Ready = false auto hidden

slw_config Property config Auto
Actor Property PlayerRef Auto

;--------------------------------------------------
;Apropos2
Quest ActorsQuest
String VAG_STATE = "AP2Vaginal"
String ANAL_STATE = "AP2Anal"
String ORAL_STATE = "AP2Oral"
int EMPTY = -1
int[] vag_prv
int[] oral_prv
int[] anal_prv
; The status icons and the meter stack both read the player every pass, and
; every read walks all aliases of the Apropos2 actors quest: a read this young
; is handed out again. An event-driven pass comes at least a second after the
; last one ended, so it always reads afresh.
Int[] _wearCache
Actor _wearCacheTarget
Float _wearCacheAt = 0.0
Float WEAR_CACHE_SECONDS = 0.5

;override
Bool Function isInterfaceActive()
	Return Module_Ready
EndFunction

Function _ensurePrvArrays()
	If !vag_prv || vag_prv.Length < getSlotCount()
		vag_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
	If !oral_prv || oral_prv.Length < getSlotCount()
		oral_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
	If !anal_prv || anal_prv.Length < getSlotCount()
		anal_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
EndFunction

;override
Function resetInterface()
	vag_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	oral_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
   	anal_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	Module_Ready = false
EndFunction

;override
Function initInterface()
	_ensurePrvArrays()
	If (!Module_Ready && isAprReady())
		slw_log.WriteLog("ModuleAPR: Apropos2.esp found")

		;ActorsQuest = Game.GetFormFromFile(0x02902C, "Apropos2.esp") as Quest
		ActorsQuest = Quest.GetQuest("Apropos2Actors")
		
		if !ActorsQuest
			slw_log.WriteLog("ModuleAPR: Apropos2.esp is not yet initialised")
			return
		endif

		Module_Ready = true
		if GetAproposAlias(PlayerRef, ActorsQuest) == None
			String akActorName = playerRef.GetLeveledActorBase().GetName()
			slw_log.WriteLog("Actor "+ akActorName + " is not yet registered in Apropos2")
		EndIf
	endif
EndFunction

;override
Event onWidgetReload(slw_bars iBars, Actor target, Int slot)
	_ensurePrvArrays()
	vag_prv[slot] = EMPTY
	oral_prv[slot] = EMPTY
   	anal_prv[slot] = EMPTY
	String oralName = getIconNameForSlot(ORAL_STATE, slot)
	String analName = getIconNameForSlot(ANAL_STATE, slot)
	String vagName = getIconNameForSlot(VAG_STATE, slot)
	iBars.releaseIcon(slwGetModName(), oralName)
	iBars.releaseIcon(slwGetModName(), analName)
	iBars.releaseIcon(slwGetModName(), vagName)
	if !target
		return
	endif
	if(config.isOnForSlot(config.module_apropos_two_wt, slot, config.MOD_AP2) && isInterfaceActive())
		_loadApropos2Oral(iBars, slot)
		_loadApropos2Anal(iBars, slot)
		_loadApropos2Vag(iBars, slot)
	endif
EndEvent

;override
Event onWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
	_ensurePrvArrays()
	String oralName = getIconNameForSlot(ORAL_STATE, slot)
	String analName = getIconNameForSlot(ANAL_STATE, slot)
	String vagName = getIconNameForSlot(VAG_STATE, slot)
	If target && config.isOnForSlot(config.module_apropos_two_wt, slot, config.MOD_AP2) && isInterfaceActive()
		_loadApropos2Oral(iBars, slot)
		_loadApropos2Anal(iBars, slot)
		_loadApropos2Vag(iBars, slot)
	Else
		iBars.releaseIcon(slwGetModName(), oralName)
		iBars.releaseIcon(slwGetModName(), analName)
		iBars.releaseIcon(slwGetModName(), vagName)
		oral_prv[slot] = EMPTY
		anal_prv[slot] = EMPTY
		vag_prv[slot] = EMPTY
	EndIf
EndEvent

;override
Event onWidgetStatusUpdate(slw_bars iBars, Actor target, Int slot)
	_ensurePrvArrays()
	if !target
		return
	endif
	if (config.isOnForSlot(config.module_apropos_two_wt, slot, config.MOD_AP2) && isInterfaceActive())
		int[] states = _readWearStates(target)
		int oral_curr = states[2]
		if oral_prv[slot] == EMPTY || oral_curr != oral_prv[slot]
			setIconStatus(iBars, getIconNameForSlot(ORAL_STATE, slot), oral_curr)
			oral_prv[slot] = oral_curr
		endif
		int anal_curr = states[1]
		if anal_prv[slot] == EMPTY || anal_curr != anal_prv[slot]
			setIconStatus(iBars, getIconNameForSlot(ANAL_STATE, slot), anal_curr)
			anal_prv[slot] = anal_curr
		endif
		int vag_curr = states[0]
		if vag_prv[slot] == EMPTY || vag_curr != vag_prv[slot]
			setIconStatus(iBars, getIconNameForSlot(VAG_STATE, slot), vag_curr)
			vag_prv[slot] = vag_curr
		endif
	endIf
EndEvent

; Wear and tear stages (0-8): [0] vaginal, [1] anal, [2] oral. Call only
; while isInterfaceActive(): the actors quest is unset before. Read only.
Int[] Function getWearStatesFor(Actor target)
	Return _readWearStates(target)
EndFunction

; The Toggles page's note beside a switch: "<the mod read>,<the player's
; stage now>". part: 0 vaginal, 1 anal, 2 oral, anything else the group's
; switch (no value). Call only while isInterfaceActive().
String Function editorInfo(Int part)
	If part < 0 || part > 2
		Return "Apropos2,"
	EndIf
	Int[] states = _readWearStates(PlayerRef)
	If !states || states.Length < 3
		Return "Apropos2,"
	EndIf
	Return "Apropos2,stage " + states[part] + "/8"
EndFunction

Int[] Function _readWearStates(Actor target)
	Float now = Utility.GetCurrentRealTime()
	; a stamp ahead of the clock is from the last session
	If _wearCache && target == _wearCacheTarget && now >= _wearCacheAt && now - _wearCacheAt < WEAR_CACHE_SECONDS
		Return _wearCache
	EndIf
	_wearCache = GetWearStates(target, ActorsQuest)
	_wearCacheTarget = target
	_wearCacheAt = now
	Return _wearCache
EndFunction

Function _loadApropos2Oral(slw_bars iBars, Int slot)
	String[] s = new String[9]
	String[] d = new String[9]
	Int[] r = new Int[9]
	Int[] g = new Int[9]
	Int[] b = new Int[9]
	Int[] a = new Int[9]
	string iconbasepath = "widgets/iwant/widgets/library/apropos2/oral/oral"
	; Oral
	; Not Damaged
	s[0] = iconbasepath + "0.dds"
	d[0] = "Normal"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 33
	; Slightly Damaged
	s[1] = iconbasepath + "1.dds"
	d[1] = "Slightly Damaged"
	r[1] = 255
	g[1] = 171
	b[1] = 171
	a[1] = 75
	; Moderately Damaged
	s[2] = iconbasepath + "2.dds"
	d[2] = "Moderately Damaged"
	r[2] = 255
	g[2] = 142
	b[2] = 142
	a[2] = 100
	; Highly Damaged
	s[3] = iconbasepath + "3.dds"
	d[3] = "Highly Damaged"
	r[3] = 255
	g[3] = 114
	b[3] = 114
	a[3] = 100
	; Extremely Damaged
	s[4] = iconbasepath + "4.dds"
	d[4] = "Extremely Damaged"
	r[4] = 255
	g[4] = 114
	b[4] = 114
	a[4] = 100
	; Completely Damaged
	s[5] = iconbasepath + "5.dds"
	d[5] = "Completely Damaged"
	r[5] = 255
	g[5] = 85
	b[5] = 85
	a[5] = 100
	; Totally Damaged
	s[6] = iconbasepath + "6.dds"
	d[6] = "Totally Damaged"
	r[6] = 255
	g[6] = 57
	b[6] = 57
	a[6] = 100
	; Super Damaged
	s[7] = iconbasepath + "7.dds"
	d[7] = "Super Damaged"
	r[7] = 255
	g[7] = 28
	b[7] = 28
	a[7] = 100
	; Mega Damaged
	s[8] = iconbasepath + "8.dds"
	d[8] = "Mega Damaged"
	r[8] = 255
	g[8] = 0
	b[8] = 0
	a[8] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(ORAL_STATE, r, g, b, a)
	If config.loadIconForSlot(iBars, getIconNameForSlot(ORAL_STATE, slot), d, s, r, g, b, a, slot) >= 0
		; a new icon: the next update sets its stage
		oral_prv[slot] = EMPTY
	EndIf
EndFunction

Function _loadApropos2Anal(slw_bars iBars, Int slot)
	String[] s = new String[9]
	String[] d = new String[9]
	Int[] r = new Int[9]
	Int[] g = new Int[9]
	Int[] b = new Int[9]
	Int[] a = new Int[9]
	string iconbasepath = "widgets/iwant/widgets/library/apropos2/anal/ass"
	; Anal
	; Not Damaged
	s[0] = iconbasepath + "0.dds"
	d[0] = "Normal"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 33
	; Slightly Damaged
	s[1] = iconbasepath + "1.dds"
	d[1] = "Slightly Damaged"
	r[1] = 255
	g[1] = 171
	b[1] = 171
	a[1] = 75
	; Moderately Damaged
	s[2] = iconbasepath + "2.dds"
	d[2] = "Moderately Damaged"
	r[2] = 255
	g[2] = 142
	b[2] = 142
	a[2] = 100
	; Highly Damaged
	s[3] = iconbasepath + "3.dds"
	d[3] = "Highly Damaged"
	r[3] = 255
	g[3] = 114
	b[3] = 114
	a[3] = 100
	; Extremely Damaged
	s[4] = iconbasepath + "4.dds"
	d[4] = "Extremely Damaged"
	r[4] = 255
	g[4] = 114
	b[4] = 114
	a[4] = 100
	; Completely Damaged
	s[5] = iconbasepath + "5.dds"
	d[5] = "Completely Damaged"
	r[5] = 255
	g[5] = 85
	b[5] = 85
	a[5] = 100
	; Totally Damaged
	s[6] = iconbasepath + "6.dds"
	d[6] = "Totally Damaged"
	r[6] = 255
	g[6] = 57
	b[6] = 57
	a[6] = 100
	; Super Damaged
	s[7] = iconbasepath + "7.dds"
	d[7] = "Super Damaged"
	r[7] = 255
	g[7] = 28
	b[7] = 28
	a[7] = 100
	; Mega Damaged
	s[8] = iconbasepath + "8.dds"
	d[8] = "Mega Damaged"
	r[8] = 255
	g[8] = 0
	b[8] = 0
	a[8] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(ANAL_STATE, r, g, b, a)
	If config.loadIconForSlot(iBars, getIconNameForSlot(ANAL_STATE, slot), d, s, r, g, b, a, slot) >= 0
		; a new icon: the next update sets its stage
		anal_prv[slot] = EMPTY
	EndIf

EndFunction

Function _loadApropos2Vag(slw_bars iBars, Int slot)
	String[] s = new String[9]
	String[] d = new String[9]
	Int[] r = new Int[9]
	Int[] g = new Int[9]
	Int[] b = new Int[9]
	Int[] a = new Int[9]
	string iconbasepath = "widgets/iwant/widgets/library/apropos2/vaginal/vag"
	; Vaginal
	; Not Damaged
	s[0] = iconbasepath + "0.dds"
	d[0] = "Normal"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 33
	; Slightly Damaged
	s[1] = iconbasepath + "1.dds"
	d[1] = "Slightly Damaged"
	r[1] = 255
	g[1] = 192
	b[1] = 224
	a[1] = 75
	; Moderately Damaged
	s[2] = iconbasepath + "2.dds"
	d[2] = "Moderately Damaged"
	r[2] = 255
	g[2] = 142
	b[2] = 142
	a[2] = 100
	; Highly Damaged
	s[3] = iconbasepath + "3.dds"
	d[3] = "Highly Damaged"
	r[3] = 255
	g[3] = 114
	b[3] = 114
	a[3] = 100
	; Extremely Damaged
	s[4] = iconbasepath + "4.dds"
	d[4] = "Extremely Damaged"
	r[4] = 255
	g[4] = 114
	b[4] = 114
	a[4] = 100
	; Completely Damaged
	s[5] = iconbasepath + "5.dds"
	d[5] = "Completely Damaged"
	r[5] = 255
	g[5] = 85
	b[5] = 85
	a[5] = 100
	; Totally Damaged
	s[6] = iconbasepath + "6.dds"
	d[6] = "Totally Damaged"
	r[6] = 255
	g[6] = 57
	b[6] = 57
	a[6] = 100
	; Super Damaged
	s[7] = iconbasepath + "7.dds"
	d[7] = "Super Damaged"
	r[7] = 255
	g[7] = 28
	b[7] = 28
	a[7] = 100
	; Mega Damaged
	s[8] = iconbasepath + "8.dds"
	d[8] = "Mega Damaged"
	r[8] = 255
	g[8] = 0
	b[8] = 0
	a[8] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(VAG_STATE, r, g, b, a)
	If config.loadIconForSlot(iBars, getIconNameForSlot(VAG_STATE, slot), d, s, r, g, b, a, slot) >= 0
		; a new icon: the next update sets its stage
		vag_prv[slot] = EMPTY
	EndIf
EndFunction



