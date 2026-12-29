Scriptname slw_module_sldefeat extends slw_base_module  
import slw_log
import slw_util

slw_config Property config Auto
Actor Property PlayerRef Auto

Bool Property Module_Ready = false auto hidden
;SL Defeat
String DEFEAT_RAPED_STATE = "Defeat_Raped"

MagicEffect _defeatWeakened

string iconbasepath = "widgets/iwant/widgets/library/defeatmod/"
;override
Bool Function isInterfaceActive()
	Return  Module_Ready
EndFunction
;override
Function resetInterface()
	Module_Ready = false
EndFunction

;override
Function initInterface()
	If (!Module_Ready && isSLDefeatReady())
		WriteLog("ModuleDefeat: SexLabDefeat.esp found")
		Module_Ready = true 
		_defeatWeakened = Game.GetFormFromFile(0x0012C9, "SexLabDefeat.esp") as MagicEffect
		if !_defeatWeakened
			WriteLog("ModuleDefeat:: _defeatWeakened magicEffect not found", 2)
			Module_Ready = false 
		else
			WriteLog("ModuleDefeat:: _defeatWeakened found")
		endif
	endif
EndFunction

;override
Event onWidgetReload(slw_bars iBars, Actor target, Int slot)
	_releaseDefeatIcons(iBars)
EndEvent

;override
Event onWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
	If !config.isOn(config.module_defeat_enabled) || !isInterfaceActive()
		_releaseDefeatIcons(iBars)
	EndIf
EndEvent

;override
Event onWidgetStatusUpdate(slw_bars iBars, Actor target, Int slot)
	if (config.isOn(config.module_defeat_enabled) && isInterfaceActive())
		_reloadDefeatIcons(iBars)
	endIf
EndEvent

; The Toggles page's note beside the switch: "<the mod read>,<whether its
; weakened effect is on the player now>". Call only while isInterfaceActive().
String Function editorInfo()
	If PlayerRef.HasMagicEffect(_defeatWeakened)
		Return "SexLab Defeat,active"
	EndIf
	Return "SexLab Defeat,not active"
EndFunction

Function _reloadDefeatIcons(slw_bars iBars)
	if !isInterfaceActive()
		return
	endif
	if PlayerRef.HasMagicEffect(_defeatWeakened)
		_loadDefeatRapedIcon(iBars)
	Else
		iBars.releaseIcon(slwGetModName(),DEFEAT_RAPED_STATE)
	endif
EndFunction

Function _releaseDefeatIcons(slw_bars iBars)
	if !isInterfaceActive()
		return
	endif
	iBars.releaseIcon(slwGetModName(), DEFEAT_RAPED_STATE)
EndFunction

Function _loadDefeatRapedIcon(slw_bars iBars)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	; SLDefeatRaped
	s[0] = iconbasepath + "raped.dds"
	d[0] = "Defeat Raped"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(DEFEAT_RAPED_STATE, r, g, b, a)
	iBars.loadIcon(slwGetModName(), DEFEAT_RAPED_STATE, d, s, r, g, b, a)
EndFunction	

