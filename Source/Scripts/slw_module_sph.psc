Scriptname slw_module_sph extends slw_base_module
{Hair, for the player: SPH - Skyrim Pubic Hair and, since 4.0.6, YPS Immersive
Fashion.

Pubic 0-5 and armpit 0-6 are SPH's stages, pubic with the shaving style folded
in. Read from SPH's main quest script through slw_interface_sph. SPH also
mirrors both into globals, but only when its shave and growth-cream menus open,
so up to 3.4.3 the icons read those and never followed growth. The globals stay
as the fallback when the quest cannot be cast. Player only: SPH's NPC hair is a
separate add-on.

YPS (through slw_interface_yps) fills those two icons where SPH does not run
them: all of them without SPH, the armpits also while SPH's own are switched
off. Head hair length is YPS's alone. Each shows only while its switch in YPS's
menu is on, so an icon can come and go between two loads; getPubicStage,
getArmpitStage and getHairStage return -1 for nothing to show.}
import slw_log
import slw_util

; SPH, with its globals found
Bool Property Module_Ready = false auto hidden
Bool Property Plugin_YPS = false auto hidden

slw_config Property config Auto
Actor Property PlayerRef Auto

GlobalVariable _pubicLength
GlobalVariable _armpitStage
Quest _sphMain
Bool _sphFallbackLogged = false
Quest _ypsMain

String PUBIC_STATE = "SPH_Pubic"
String ARMPIT_STATE = "SPH_Armpit"
; a property: a script variable new in an update comes up empty in a save
String Property HAIR_STATE = "YPS_Hair" AutoReadOnly Hidden
string iconbasepath = "widgets/iwant/widgets/library/sph/"
int EMPTY = -1
int _pubic_prv = -1
int _armpit_prv = -1
int _hair_prv = -1
; the icon is on the bar; showing one resets its _prv
Bool _pubicShown = false
Bool _armpitShown = false
Bool _hairShown = false

;override
Bool Function isInterfaceActive()
	Return Module_Ready || Plugin_YPS
EndFunction

;override
Function resetInterface()
	Module_Ready = false
	Plugin_YPS = false
	_pubic_prv = EMPTY
	_armpit_prv = EMPTY
	_hair_prv = EMPTY
	_pubicShown = false
	_armpitShown = false
	_hairShown = false
EndFunction

;override
Function initInterface()
	_initSPH()
	_initYPS()
EndFunction

Function _initSPH()
	If !isSPHReady()
		If Module_Ready
			; the plugin left the load order: its forms read None from now on
			WriteLog("ModuleSPH: SPH no longer installed")
			Module_Ready = false
			_sphMain = None
		EndIf
		Return
	EndIf
	If !Module_Ready
		WriteLog("ModuleSPH: SPH - Skyrim Pubic Hair.esp found")
		_pubicLength = Game.GetFormFromFile(0x000880, "SPH - Skyrim Pubic Hair.esp") as GlobalVariable
		_armpitStage = Game.GetFormFromFile(0x000882, "SPH - Skyrim Pubic Hair.esp") as GlobalVariable
		If _pubicLength && _armpitStage
			Module_Ready = true
		Else
			WriteLog("ModuleSPH: SPH_GPubicLength / SPH_GArmpitStage not found (SPH 2.0 or newer is needed)", 2)
		EndIf
	EndIf
	; outside the first-detection block: a save from 3.4.3 or older is already
	; Module_Ready without it
	If Module_Ready && !_sphMain
		_sphMain = Game.GetFormFromFile(0x000800, "SPH - Skyrim Pubic Hair.esp") as Quest
	EndIf
EndFunction

; Every load, so the mod removed in the middle of a save is noticed. Without
; the quest the lengths still read, and the switches fall back to StorageUtil
Function _initYPS()
	If !isYPSReady()
		Plugin_YPS = false
		_ypsMain = None
		Return
	EndIf
	_ypsMain = Game.GetFormFromFile(0x0073BC, "yps-ImmersivePiercing.esp") as Quest   ; YPS01
	If !Plugin_YPS
		If _ypsMain
			WriteLog("ModuleSPH: yps-ImmersivePiercing.esp found")
		Else
			WriteLog("ModuleSPH: YPS's quest YPS01 (0x73BC) was not found; its hair switches are read from StorageUtil", 1)
		EndIf
	EndIf
	Plugin_YPS = true
EndFunction

; For the switches on the Toggles page too: a mod runs this hair
Bool Function canShowPubic()
	Return Module_Ready || (Plugin_YPS && slw_interface_yps.isPubicOn(_ypsMain))
EndFunction

Bool Function canShowArmpit()
	Return Module_Ready || (Plugin_YPS && slw_interface_yps.isArmpitOn(_ypsMain))
EndFunction

Bool Function canShowHair()
	Return Plugin_YPS && slw_interface_yps.isHairOn(_ypsMain)
EndFunction

;override
Event onWidgetReload(slw_bars iBars, Actor target, Int slot)
	_releasePubic(iBars)
	_releaseArmpit(iBars)
	_releaseHair(iBars)
	If !target || !isInterfaceActive()
		Return
	EndIf
	If config.isOn(config.module_sph_pubic) && getPubicStage() >= 0
		_showPubic(iBars)
	EndIf
	If config.isOn(config.module_sph_armpit) && getArmpitStage() >= 0
		_showArmpit(iBars)
	EndIf
	If config.isOn(config.module_yps_hair) && getHairStage() >= 0
		_showHair(iBars)
	EndIf
EndEvent

;override
Event onWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
	Bool ready = target && isInterfaceActive()
	If ready && config.isOn(config.module_sph_pubic) && getPubicStage() >= 0
		_showPubic(iBars)
	Else
		_releasePubic(iBars)
	EndIf
	If ready && config.isOn(config.module_sph_armpit) && getArmpitStage() >= 0
		_showArmpit(iBars)
	Else
		_releaseArmpit(iBars)
	EndIf
	If ready && config.isOn(config.module_yps_hair) && getHairStage() >= 0
		_showHair(iBars)
	Else
		_releaseHair(iBars)
	EndIf
EndEvent

;override
Event onWidgetStatusUpdate(slw_bars iBars, Actor target, Int slot)
	If !target || !isInterfaceActive()
		Return
	EndIf
	If config.isOn(config.module_sph_pubic)
		Int pubicCurr = getPubicStage()
		If pubicCurr < 0
			If _pubicShown
				_releasePubic(iBars)
			EndIf
		Else
			If !_pubicShown
				_showPubic(iBars)
			EndIf
			If _pubic_prv != pubicCurr
				setIconStatus(iBars, PUBIC_STATE, pubicCurr)
				_pubic_prv = pubicCurr
			EndIf
		EndIf
	EndIf
	If config.isOn(config.module_sph_armpit)
		Int armpitCurr = getArmpitStage()
		If armpitCurr < 0
			If _armpitShown
				_releaseArmpit(iBars)
			EndIf
		Else
			If !_armpitShown
				_showArmpit(iBars)
			EndIf
			If _armpit_prv != armpitCurr
				setIconStatus(iBars, ARMPIT_STATE, armpitCurr)
				_armpit_prv = armpitCurr
			EndIf
		EndIf
	EndIf
	If config.isOn(config.module_yps_hair)
		Int hairCurr = getHairStage()
		If hairCurr < 0
			If _hairShown
				_releaseHair(iBars)
			EndIf
		Else
			If !_hairShown
				_showHair(iBars)
			EndIf
			If _hair_prv != hairCurr
				setIconStatus(iBars, HAIR_STATE, hairCurr)
				_hair_prv = hairCurr
			EndIf
		EndIf
	EndIf
EndEvent

; 0 shaved to 5 untamed. YPS's own 0-5 (a strip, a small, large and wild bush)
; fall on the same pictures
Int Function getPubicStage()
	If Module_Ready
		Int sphCurr = slw_interface_sph.getPubicLength(_sphMain)
		If sphCurr < 0
			_logFallback()
			sphCurr = _pubicLength.GetValue() as Int
		EndIf
		Return clampInt(sphCurr, 0, 5)
	EndIf
	If Plugin_YPS && slw_interface_yps.isPubicOn(_ypsMain)
		Return slw_interface_yps.getBodyHairStage("Pubic")
	EndIf
	Return -1
EndFunction

; 0 shaved to 6 very long. YPS has one stage less: its small and large bush are
; the last two pictures, the stage before them skips one
Int Function getArmpitStage()
	Bool ypsOn = Plugin_YPS && slw_interface_yps.isArmpitOn(_ypsMain)
	If Module_Ready && (!ypsOn || slw_interface_sph.areArmpitsOn(_sphMain))
		Int sphCurr = slw_interface_sph.getArmpitStage(_sphMain)
		If sphCurr < 0
			_logFallback()
			sphCurr = _armpitStage.GetValue() as Int
		EndIf
		Return clampInt(sphCurr, 0, 6)
	EndIf
	If ypsOn
		Int ypsCurr = slw_interface_yps.getBodyHairStage("Armpit")
		If ypsCurr >= 3
			ypsCurr += 1
		EndIf
		Return ypsCurr
	EndIf
	Return -1
EndFunction

; YPS's 21 lengths on the icon's nine stages (one icon holds ten,
; slw_bars.MAX_STATES_PER_ICON). From cropped on a stage ends where YPS's
; fashion bonus for the length changes: 4, 7, 9, 12, 15
Int Function getHairStage()
	If !canShowHair()
		Return -1
	EndIf
	Int hairLength = slw_interface_yps.getHairLength()
	If hairLength < 1
		Return -1        ; no length chosen yet
	ElseIf hairLength == 1
		Return 0         ; bald
	ElseIf hairLength <= 3
		Return 1         ; short, long stubbles
	ElseIf hairLength == 4
		Return 2         ; cropped
	ElseIf hairLength <= 6
		Return 3         ; ear, chin
	ElseIf hairLength == 7
		Return 4         ; neck
	ElseIf hairLength <= 9
		Return 5         ; shoulder, armpit
	ElseIf hairLength <= 12
		Return 6         ; bra strap, mid back, waist
	ElseIf hairLength <= 15
		Return 7         ; hip, tailbone, classic
	EndIf
	Return 8             ; mid-thigh to past the floor
EndFunction

; The Toggles page's note beside a switch: "<the mod read>,<the player's
; stage now>", the mod being the one the stage getters ask. what: 0 pubic,
; 1 armpit, 2 head hair. Call only while that icon's canShow is true.
String Function editorInfo(Int what)
	String source = "YPS Immersive Fashion"
	Int stage = -1
	Int last = 8
	If what == 0
		If Module_Ready
			source = "Skyrim Pubic Hair"
		EndIf
		stage = getPubicStage()
		last = 5
	ElseIf what == 1
		If Module_Ready && (!(Plugin_YPS && slw_interface_yps.isArmpitOn(_ypsMain)) || slw_interface_sph.areArmpitsOn(_sphMain))
			source = "Skyrim Pubic Hair"
		EndIf
		stage = getArmpitStage()
		last = 6
	Else
		stage = getHairStage()
	EndIf
	If stage < 0
		Return source + ","
	EndIf
	Return source + ",stage " + stage + "/" + last
EndFunction

; The globals change only when SPH's menus open, so a fallback to them is a
; frozen icon: worth one line in the log
Function _logFallback()
	If !_sphFallbackLogged
		_sphFallbackLogged = true
		WriteLog("ModuleSPH: SPH_Main (quest 0x800) could not be read; the icons follow SPH's menu globals, which change only when its menus open", 1)
	EndIf
EndFunction

Function _releasePubic(slw_bars iBars)
	_pubicShown = false
	_pubic_prv = EMPTY
	iBars.releaseIcon(slwGetModName(), PUBIC_STATE)
EndFunction

Function _releaseArmpit(slw_bars iBars)
	_armpitShown = false
	_armpit_prv = EMPTY
	iBars.releaseIcon(slwGetModName(), ARMPIT_STATE)
EndFunction

Function _releaseHair(slw_bars iBars)
	_hairShown = false
	_hair_prv = EMPTY
	iBars.releaseIcon(slwGetModName(), HAIR_STATE)
EndFunction

; The engine refuses a name it already holds, so showing a shown icon does
; nothing. The flag is set before the external load call, which lets another
; update in
Function _showPubic(slw_bars iBars)
	If !_pubicShown
		_pubicShown = true
		_pubic_prv = EMPTY
	EndIf
	; SPH's own stage names
	String[] d = StringUtil.Split("Shaved,Shadow,Stubble,Short,Long,Untamed", ",")
	loadStageIcon(config, iBars, PUBIC_STATE, 0, iconbasepath + "pubic/pubic", d)
EndFunction

Function _showArmpit(slw_bars iBars)
	If !_armpitShown
		_armpitShown = true
		_armpit_prv = EMPTY
	EndIf
	String[] d = StringUtil.Split("Shaved,Shadow,Stubble,Short,Medium,Long,Very Long", ",")
	loadStageIcon(config, iBars, ARMPIT_STATE, 0, iconbasepath + "armpit/armpit", d)
EndFunction

Function _showHair(slw_bars iBars)
	If !_hairShown
		_hairShown = true
		_hair_prv = EMPTY
	EndIf
	String[] d = StringUtil.Split("Bald,Stubble,Cropped,Chin,Neck,Shoulder,Back,Hip,Thigh and longer", ",")
	loadStageIcon(config, iBars, HAIR_STATE, 0, "widgets/iwant/widgets/library/yps/hair/hair", d)
EndFunction
