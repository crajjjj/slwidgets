Scriptname slw_module_pregnancy extends slw_base_module  
import slw_log
import slw_util
import slw_interface_fm
import slw_interface_eggfact36
import slw_interface_sgo4

slw_config Property config Auto
Actor Property PlayerRef Auto

int EMPTY = -1
int FM3_EMPTY = -2
; must stay outside the FM3 Tweaks faction-rank range (-121..127, -1 = not in faction)
int FM3T_EMPTY = -999
; must stay outside the FM Reloaded rank range (0..120, negative = not in faction)
int FMR_EMPTY = -999
int[] gems_state_prv
Float[] GemPrePercent

Bool Property Plugin_EstrusChaurus = false auto hidden
Bool Property Plugin_EstrusSpider = false auto hidden
Bool Property Plugin_EstrusDwemer = false auto hidden
Bool Property Plugin_EstrusUnified = false auto hidden
Bool Property Plugin_EggFactory = false auto hidden
Bool Property Plugin_BeeingFemale = false auto hidden
Bool Property Plugin_FertilityMode3 = false auto hidden
Bool Property Plugin_FM3Tweaks = false auto hidden
Bool Property Plugin_FMReloaded = false auto hidden
Bool Property Plugin_HentaiPregnancy = false auto hidden
Bool Property Plugin_SGO4 = false auto hidden
Bool Property Plugin_CurseOfLife = false auto hidden
Bool Property Plugin_OMania = false auto hidden

Spell _BFStatePregnant 
Faction _HentaiPregnantFaction
;deprecated
Faction _EggFactoryPregnantFaction
;EggFactory
Quest EggFactoryMasterTimerQuest
;BeeingFemale
Quest fwControllerQuest

Spell _ChaurusBreederSpell
Keyword _zzEstrusParasiteKeyword

Spell _SpiderBreederSpell
Keyword _zzEstrusSpiderParasiteKWD

Spell _DwemerBreederSpell
Keyword _zzEstrusDwemerParasiteKWD
;FM
Quest _FMStorage
Spell _JSW_BB_Trimester1
Spell _JSW_BB_Trimester2
Spell _JSW_BB_Trimester3
Spell _JSW_BB_Ovulation
Faction _FM3TweaksTrackedFaction
Faction _FMReloadedFaction

;SGO4
Quest _sgo4_db

;OMania: the egg items its own egg list names for these kinds
Form _OManiaChaurusEggs
Form _OManiaSpiderEgg
Form _OManiaDwarvenOil
; The icons more than one mod can drive, one bit each. Per slot,
; _pass_want collects what any handler wants this pass and _shared_shown
; what the last pass left loaded (255 = not known, as on a save from before)
Int Property ICON_TRIMESTER1 = 1 AutoReadOnly
Int Property ICON_TRIMESTER2 = 2 AutoReadOnly
Int Property ICON_TRIMESTER3 = 4 AutoReadOnly
Int Property ICON_CUM = 8 AutoReadOnly
Int Property ICON_EGGS = 16 AutoReadOnly
Int Property ICON_CHAURUS = 32 AutoReadOnly
Int Property ICON_SPIDER = 64 AutoReadOnly
Int Property ICON_SPHERES = 128 AutoReadOnly
Int[] _pass_want
Int[] _shared_shown

;Pregnancy
String Pregnancy_Basic = "Pregnancy_Basic"
String Pregnancy_Trimester1 = "Pregnancy_Trimester1"
String Pregnancy_Trimester2 = "Pregnancy_Trimester2"
String Pregnancy_Trimester3 = "Pregnancy_Trimester3"
String Pregnancy_CumInflation = "Pregnancy_CumInflation"
String Pregnancy_Ovulation = "Pregnancy_Ovulation"
String Pregnancy_Fetus = "Pregnancy_Fetus"
String Pregnancy_Eggs = "Pregnancy_Eggs"
String Pregnancy_Spider_Eggs = "Pregnancy_Spider_Eggs"
String Pregnancy_Chaurus_Eggs = "Pregnancy_Chaurus_Eggs"
String Pregnancy_Dwemer_Spheres = "Pregnancy_Dwemer_Spheres"
String Pregnancy_Gems = "Pregnancy_Gems"

String akActorName

string iconbasepath = "widgets/iwant/widgets/library/pregnancymod/"

;override
Function initInterface()
	_ensurePrvArrays()
	akActorName = playerRef.GetLeveledActorBase().GetName()
	
	; Estrus Unified merges the three Estrus plugins into EstrusUnified.esp and
	; answers through its DLL, so there are no form IDs to read; while it is
	; present the three legacy blocks below stay off
	If (!Plugin_EstrusUnified && isEUReady())
		If EstrusUnifiedAPI.IsReady()
			WriteLog("ModulePregnancy: EstrusUnified.esp found, API version " + EstrusUnifiedAPI.GetAPIVersion())
			Plugin_EstrusUnified = true
		Else
			WriteLog("ModulePregnancy: EstrusUnified.esp found but EstrusUnified.dll is not ready", 1)
		EndIf
	ElseIf (Plugin_EstrusUnified && !isEUReady())
		WriteLog("ModulePregnancy: Estrus Unified no longer installed")
		Plugin_EstrusUnified = false
	EndIf
	If Plugin_EstrusUnified
		; every load: the set is idempotent, and a save whose Estrus Unified
		; co-save was lost would otherwise never hear a change again
		EstrusUnifiedAPI.RegisterForPregnancyEvents(self)
		If Plugin_EstrusChaurus || Plugin_EstrusSpider || Plugin_EstrusDwemer
			; a save that moved from the legacy plugins to Unified: nothing else
			; clears these, and their blocks would release the icons Unified sets
			WriteLog("ModulePregnancy: Estrus Unified present, the legacy Estrus plugins are off")
			Plugin_EstrusChaurus = false
			Plugin_EstrusSpider = false
			Plugin_EstrusDwemer = false
		EndIf
	EndIf

	If (!Plugin_EstrusChaurus && !Plugin_EstrusUnified && isECReady())
		WriteLog("ModulePregnancy: EstrusChaurus.esp found")
		_ChaurusBreederSpell = Game.GetFormFromFile(0x19121, "EstrusChaurus.esp") as Spell
		_zzEstrusParasiteKeyword = Game.GetFormFromFile(0x160A8, "EstrusChaurus.esp") as Keyword
		Plugin_EstrusChaurus = true
		if !_ChaurusBreederSpell || !_zzEstrusParasiteKeyword
			WriteLog("ModulePregnancy: _ChaurusBreederSpell or _zzEstrusParasiteKeyword  not found", 2)
			Plugin_EstrusChaurus = false
		endif
	endif
	
	If (!Plugin_EstrusSpider && !Plugin_EstrusUnified && isESReady())
		WriteLog("ModulePregnancy: EstrusSpider.esp found")
		_SpiderBreederSpell = Game.GetFormFromFile(0x4e255, "EstrusSpider.esp") as Spell
		_zzEstrusSpiderParasiteKWD = Game.GetFormFromFile(0x4F2A3, "EstrusSpider.esp") as Keyword
		Plugin_EstrusSpider = true
		if (!_SpiderBreederSpell || !_zzEstrusSpiderParasiteKWD)
			WriteLog("ModulePregnancy: _SpiderBreederSpell or _zzEstrusSpiderParasiteKWD not found", 2)
			Plugin_EstrusSpider = false
		endif
		
	endif
	
	If (!Plugin_EstrusDwemer && !Plugin_EstrusUnified && isEDReady())
		WriteLog("ModulePregnancy: EstrusDwemer.esp found")
		_DwemerBreederSpell = Game.GetFormFromFile(0x4e255, "EstrusDwemer.esp") as Spell 
		_zzEstrusDwemerParasiteKWD = Game.GetFormFromFile(0x4F2A3, "EstrusDwemer.esp") as Keyword
		Plugin_EstrusDwemer = true
		if (!_DwemerBreederSpell || !_zzEstrusDwemerParasiteKWD)
			WriteLog("ModulePregnancy: _DwemerBreederSpell or _zzEstrusDwemerParasiteKWD not found", 2)
			Plugin_EstrusDwemer = false
		endif
	endif
	
	If (!Plugin_BeeingFemale && isBFReady())
		WriteLog("ModulePregnancy: BeeingFemale.esm found")
		_BFStatePregnant = Game.GetFormFromFile(0x28a0, "BeeingFemale.esm") as Spell
		fwControllerQuest = Game.GetFormFromFile(0x182A, "BeeingFemale.esm") as Quest
		Plugin_BeeingFemale = true
		if !_BFStatePregnant
			WriteLog("ModulePregnancy: _BFStatePregnant not found", 2)
			Plugin_BeeingFemale = false
		endif
		if !fwControllerQuest
			WriteLog("ModulePregnancy: fwControllerQuest not found", 2)
			Plugin_BeeingFemale = false
		endif
	endif
	
	If (!Plugin_HentaiPregnancy && isHPReady())
		WriteLog("ModulePregnancy: HentaiPregnancy.esm found")
		_HentaiPregnantFaction = ( Game.GetFormFromFile(0x12085, "HentaiPregnancy.esm") as Faction )
		Plugin_HentaiPregnancy = true
		if !_HentaiPregnantFaction
			WriteLog("ModulePregnancy: _HentaiPregnantFaction not found", 2)
			Plugin_HentaiPregnancy = false
		endif
	endif

	If (!Plugin_EggFactory && isEFReady())
		WriteLog("ModulePregnancy: EggFactory found")
		EggFactoryMasterTimerQuest = Game.GetFormFromFile(0x03D261, "EggFactory.esp") as Quest
		Plugin_EggFactory = true
		if !EggFactoryMasterTimerQuest
			WriteLog("ModulePregnancy: EggFactoryMasterTimerQuest not found", 2)
			Plugin_EggFactory = false
		endif

	endif

	; Fertility Mode Reloaded is a fork that ships the SAME "Fertility Mode.esm"
	; filename, so it must be probed before plain FM3 or it gets routed into the
	; FM3 handler, whose storage-script reads error against the fork. Its
	; canonical per-actor state is the ImmersiveEffectsFaction rank (a record
	; that exists only in the fork, which is also what the probe keys on).
	If (!Plugin_FMReloaded && isFMReloadedReady())
		WriteLog("ModulePregnancy: Fertility Mode Reloaded found")
		_FMReloadedFaction = Game.GetFormFromFile(0x02666B, "Fertility Mode.esm") as Faction
		Plugin_FMReloaded = true
		if !_FMReloadedFaction
			WriteLog("ModulePregnancy: _FMReloadedFaction not found", 2)
			Plugin_FMReloaded = false
		endif
	endif

	If (!Plugin_FMReloaded && !Plugin_FertilityMode3 && isFM3Ready())
		WriteLog("ModulePregnancy: Fertility Mode found")
		_FMStorage = Game.GetFormFromFile(0x000D62,"Fertility Mode.esm") as Quest
		_JSW_BB_Trimester1 = Game.GetFormFromFile(0x01B816,"Fertility Mode.esm") as Spell
 		_JSW_BB_Trimester2 = Game.GetFormFromFile(0x01B818,"Fertility Mode.esm") as Spell
 		_JSW_BB_Trimester3 = Game.GetFormFromFile(0x01B81A,"Fertility Mode.esm") as Spell
		_JSW_BB_Ovulation = Game.GetFormFromFile(0x0181E2,"Fertility Mode.esm") as Spell
		Plugin_FertilityMode3 = true
		if !_FMStorage
			WriteLog("ModulePregnancy: _FMStorage not found", 2)
			Plugin_FertilityMode3 = false
		endif
		if !_JSW_BB_Trimester1
			WriteLog("ModulePregnancy: _JSW_BB_Trimester1 not found", 2)
			Plugin_FertilityMode3 = false
		endif
		if !_JSW_BB_Trimester2
			WriteLog("ModulePregnancy: _JSW_BB_Trimester2 not found", 2)
			Plugin_FertilityMode3 = false
		endif
		if !_JSW_BB_Trimester3
			WriteLog("ModulePregnancy: _JSW_BB_Trimester3 not found", 2)
			Plugin_FertilityMode3 = false
		endif
		if !_JSW_BB_Ovulation
			WriteLog("ModulePregnancy: _JSW_BB_Ovulation not found", 2)
			Plugin_FertilityMode3 = false
		endif
		if Plugin_FertilityMode3
			WriteLog("ModulePregnancy: FM3 fully initialized, all forms resolved")
		else
			WriteLog("ModulePregnancy: FM3 init failed, one or more forms missing", 2)
		endif
	endif

	; FM3 Fixes and Tweaks rewrites _JSW_BB_Utility and never applies the
	; trimester/ovulation UI spells, so the HasSpell path shows nothing there.
	; Its canonical per-actor state is the tracked-females faction rank instead.
	If (Plugin_FertilityMode3 && !Plugin_FM3Tweaks && isFM3TweaksReady())
		WriteLog("ModulePregnancy: FM3 Fixes and Tweaks found")
		_FM3TweaksTrackedFaction = Game.GetFormFromFile(0x000862, "Fertility Mode 3 Fixes and Updates.esp") as Faction
		Plugin_FM3Tweaks = true
		if !_FM3TweaksTrackedFaction
			WriteLog("ModulePregnancy: _FM3TweaksTrackedFaction not found", 2)
			Plugin_FM3Tweaks = false
		endif
	endif

	; A cached-but-null handle is re-resolved rather than trusted: a save made
	; against the pre-1.12 base mod carries a handle into a merged SGO4IF install
	; that points at nothing, while the persisted Plugin_SGO4 flag still says true.
	If ((!Plugin_SGO4 || !_sgo4_db) && isSGO4Ready())
		WriteLog("ModulePregnancy: SGO4IF found")
		_sgo4_db = getSGO4Database()
		if _sgo4_db
			Plugin_SGO4 = true
		else
			Plugin_SGO4 = false
			WriteLog("ModulePregnancy: SGO4 database quest not found", 2)
		endif
	ElseIf (Plugin_SGO4 && !isSGO4Ready())
		WriteLog("ModulePregnancy: SGO4 no longer installed")
		Plugin_SGO4 = false
		_sgo4_db = none
	endif

	If (!Plugin_CurseOfLife && isCurseOfLifeReady())
		WriteLog("ModulePregnancy: Curse of life found")
		Plugin_CurseOfLife = true
	endif

	; slw_config detects it once per load, so a save that kept the plugin but
	; lost the DLL stops calling unbound natives
	Bool om = config.OManiaReady
	If om && !Plugin_OMania
		WriteLog("ModulePregnancy: OMania found")
	ElseIf !om && Plugin_OMania
		WriteLog("ModulePregnancy: OMania no longer installed")
	EndIf
	Plugin_OMania = om
	If om
		_OManiaChaurusEggs = Game.GetFormFromFile(0x03AD56, "Skyrim.esm")
		_OManiaSpiderEgg = Game.GetFormFromFile(0x09151B, "Skyrim.esm")
		_OManiaDwarvenOil = Game.GetFormFromFile(0x0F11C0, "Skyrim.esm")
	EndIf

	if isInterfaceActive()
		WriteLog("ModulePregnancy: active plugins - EC:" + Plugin_EstrusChaurus + " ES:" + Plugin_EstrusSpider + " ED:" + Plugin_EstrusDwemer + " EU:" + Plugin_EstrusUnified + " BF:" + Plugin_BeeingFemale + " HP:" + Plugin_HentaiPregnancy + " EF:" + Plugin_EggFactory + " FM3:" + Plugin_FertilityMode3 + " FM3T:" + Plugin_FM3Tweaks + " FMR:" + Plugin_FMReloaded + " SGO4:" + Plugin_SGO4 + " COL:" + Plugin_CurseOfLife + " OM:" + Plugin_OMania)
	else
		WriteLog("ModulePregnancy: no pregnancy mods detected")
	endif

EndFunction

;override
Bool Function isInterfaceActive()
	Return (Plugin_EstrusSpider || 	Plugin_EstrusChaurus || Plugin_EstrusDwemer || Plugin_EstrusUnified || Plugin_BeeingFemale || Plugin_HentaiPregnancy || Plugin_EggFactory || Plugin_FertilityMode3 || Plugin_FMReloaded || Plugin_SGO4 || Plugin_CurseOfLife || Plugin_OMania)
EndFunction

Function _ensurePrvArrays()
	If !gems_state_prv || gems_state_prv.Length < getSlotCount()
		gems_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
	If !GemPrePercent || GemPrePercent.Length < getSlotCount()
		GemPrePercent = Utility.CreateFloatArray(getSlotCount(), 0.0)
	EndIf
	If !_fm3_actorIndex_prv || _fm3_actorIndex_prv.Length < getSlotCount()
		_fm3_actorIndex_prv = Utility.CreateIntArray(getSlotCount(), FM3_EMPTY)
	EndIf
	If !_fm3t_rank_prv || _fm3t_rank_prv.Length < getSlotCount()
		_fm3t_rank_prv = Utility.CreateIntArray(getSlotCount(), FM3T_EMPTY)
	EndIf
	If !_fmr_rank_prv || _fmr_rank_prv.Length < getSlotCount()
		_fmr_rank_prv = Utility.CreateIntArray(getSlotCount(), FMR_EMPTY)
	EndIf
	If !_bf_state_prv || _bf_state_prv.Length < getSlotCount()
		_bf_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
	If !_hp_rank_prv || _hp_rank_prv.Length < getSlotCount()
		_hp_rank_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	EndIf
	If !_pass_want || _pass_want.Length < getSlotCount()
		_pass_want = Utility.CreateIntArray(getSlotCount(), 0)
	EndIf
	If !_shared_shown || _shared_shown.Length < getSlotCount()
		_shared_shown = Utility.CreateIntArray(getSlotCount(), 255)
	EndIf
EndFunction

;override
Function resetInterface()
	Plugin_EstrusSpider = false
	Plugin_EstrusChaurus = false
	Plugin_EstrusDwemer = false
	If Plugin_EstrusUnified && isEUReady()
		EstrusUnifiedAPI.UnregisterForPregnancyEvents(self)
	EndIf
	Plugin_EstrusUnified = false
	Plugin_BeeingFemale = false
	Plugin_HentaiPregnancy = false
	Plugin_EggFactory = false
	Plugin_FertilityMode3 = false
	Plugin_FM3Tweaks = false
	Plugin_FMReloaded = false
	Plugin_SGO4 = false
	Plugin_CurseOfLife = false
	Plugin_OMania = false
	gems_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	GemPrePercent = Utility.CreateFloatArray(getSlotCount(), 0.0)
	_fm3_actorIndex_prv = Utility.CreateIntArray(getSlotCount(), FM3_EMPTY)
	_fm3t_rank_prv = Utility.CreateIntArray(getSlotCount(), FM3T_EMPTY)
	_fmr_rank_prv = Utility.CreateIntArray(getSlotCount(), FMR_EMPTY)
	_bf_state_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	_hp_rank_prv = Utility.CreateIntArray(getSlotCount(), EMPTY)
	_pass_want = Utility.CreateIntArray(getSlotCount(), 0)
	_shared_shown = Utility.CreateIntArray(getSlotCount(), 255)
EndFunction

;override
Event onWidgetReload(slw_bars iBars, Actor target, Int slot)
	_ensurePrvArrays()
	_releasePregnancyIcons(iBars, slot)
	; or the gems stay away until they grow: an NPC untracked and tracked again
	gems_state_prv[slot] = EMPTY
EndEvent

;override
Event onWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
	_ensurePrvArrays()
	If !target || !config.isOnForSlot(config.module_pregnancy_enabled, slot, config.MOD_PREG) || !isInterfaceActive()
		_releasePregnancyIcons(iBars, slot)
		gems_state_prv[slot] = EMPTY
		GemPrePercent[slot] = 0.0
	ElseIf iBars._getIconID(slwGetModName(), getIconNameForSlot(Pregnancy_Gems, slot)) < 0
		; handleSGO4 loads the gems on a change only: one switched back on by itself
		; comes back on the next update
		gems_state_prv[slot] = EMPTY
	EndIf
EndEvent

;override
Event onWidgetStatusUpdate(slw_bars iBars, Actor target, Int slot)
	_ensurePrvArrays()
	if !target
		return
	endif
	if (config.isOnForSlot(config.module_pregnancy_enabled, slot, config.MOD_PREG) && isInterfaceActive())
		_reloadPregnancyIcons(iBars, target, slot)
	endIf
EndEvent

; Estrus Unified reports a pregnancy starting (1-3) or ending (0); the icons
; follow on the next pass, pulled forward as the other mods' events are
Event OnEstrusUnifiedPregnancyChanged(Actor target, Int pregnancyType)
	If Plugin_EstrusUnified && config && config.widget_controller && config.widget_controller._isShown(target)
		config.widget_controller._refreshSoon(0.2)
	EndIf
EndEvent

Function _releasePregnancyIcons(slw_bars iBars, Int slot)
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Basic, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_CumInflation, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Ovulation, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Fetus, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Eggs, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Spider_Eggs, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Chaurus_Eggs, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Dwemer_Spheres, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Gems, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Trimester1, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Trimester2, slot))
	iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Trimester3, slot))
	_shared_shown[slot] = 0
EndFunction


 Function _reloadPregnancyIcons(slw_bars iBars, Actor target, Int slot)
	; The icons more than one mod can drive are collected and applied once at
	; the end. A handler that loaded and released them itself let a mod
	; reading "not pregnant" drop an icon a later handler then loaded again,
	; every pass (BF and Estrus Unified on the chaurus eggs, EggFactory and
	; Curse of Life on the eggs)
	_pass_want[slot] = 0

	if Plugin_OMania
		handleOMania(target, slot)
	endif

	if Plugin_FMReloaded
		handleFMReloaded(iBars, target, slot)
	elseif Plugin_FM3Tweaks
		handleFM3Tweaks(iBars, target, slot)
	elseif Plugin_FertilityMode3
		handleFertilityMode3(iBars, target, slot)
	elseif Plugin_HentaiPregnancy
		handleHentaiPregnancy(iBars, target, slot)
	elseif Plugin_BeeingFemale
		handleBeeingFemale(iBars, target, slot)
	endif

	;Soul Gem Oven 4
	if Plugin_SGO4
		handleSGO4(iBars, target, slot)
	endif


	;EggFactory
	If Plugin_EggFactory
		if isEggFactPregnant(EggFactoryMasterTimerQuest, target) ;EggFactoryPregCheck Faction
			_want(slot, ICON_EGGS)
		endif
	endif

	;Estrus Unified: one answer for the three parasite kinds (0 none, 1 chaurus,
	;2 spider, 3 dwemer), player and NPC alike
	if Plugin_EstrusUnified
		Int euKind = EstrusUnifiedAPI.GetPregnancyType(target)
		if euKind == 1
			_want(slot, ICON_CHAURUS)
		endif
		if euKind == 2
			_want(slot, ICON_SPIDER)
		endif
		if euKind == 3
			_want(slot, ICON_SPHERES)
		endif
	endif

	;Estrus Chaurus+
	if Plugin_EstrusChaurus
		if target.HasSpell(_ChaurusBreederSpell) || target.WornHasKeyword(_zzEstrusParasiteKeyword)
			_want(slot, ICON_CHAURUS)
		endif
	endif

	;Estrus Spider+
	if Plugin_EstrusSpider
		if target.HasSpell( _SpiderBreederSpell) || target.WornHasKeyword(_zzEstrusSpiderParasiteKWD) ;SpiderBreeder spell
			_want(slot, ICON_SPIDER)
		endif
	endif

	;Estrus Dwemer+
	if Plugin_EstrusDwemer
		if target.HasSpell(_DwemerBreederSpell) || target.WornHasKeyword(_zzEstrusDwemerParasiteKWD)  ;DwemerBreeder spell
			_want(slot, ICON_SPHERES)
		endif
	endif

	;Curse Of Life — global state, only meaningful for player
	if Plugin_CurseOfLife && slot == 0
		handleCOF(slot)
	endif

	_applySharedIcons(iBars, slot)
EndFunction

;BeeingFemale
; $FW_MENU_INFO_StateName0	Follicular phase
; $FW_MENU_INFO_StateName1	Ovulating
; $FW_MENU_INFO_StateName2	Luteal phase
; $FW_MENU_INFO_StateName3	Menstruation
; $FW_MENU_INFO_StateName4	1st Trimester
; $FW_MENU_INFO_StateName5	2nd Trimester
; $FW_MENU_INFO_StateName6	3rd Trimester
; $FW_MENU_INFO_StateName7	Labor pains
; $FW_MENU_INFO_StateName8	Replanish
; $FW_MENU_INFO_StateName20	Pregnant
; $FW_MENU_INFO_StateName21	Pregnant by chaurus
int[] _bf_state_prv

Function handleBeeingFemale(slw_bars iBars, Actor target, Int slot)
	int st = StorageUtil.GetIntValue(target, "FW.CurrentState", 0)
	bool isCumInside = slw_interface_bf.HasRelevantSperm(fwControllerQuest, target)
	if st != _bf_state_prv[slot]
		WriteLog("ModulePregnancy: BF state changed " + _bf_state_prv[slot] + " -> " + st + ", cum:" + isCumInside)
		_bf_state_prv[slot] = st
	endif

	bool showOvulation = (st == 1 || st == 2)
	bool showCumInflation = (st < 4 && isCumInside)
	bool showBasic = (st == 20)
	bool showTrimester1 = (st == 4)
	bool showTrimester2 = (st == 5)
	bool showTrimester3 = (st == 6 || st == 7)
	bool showChaurusEggs = (st == 21)

	if showOvulation
		_loadOvulationIcon(iBars, slot)
	else
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Ovulation, slot))
	endif

	if showCumInflation
		_want(slot, ICON_CUM)
	endif

	if showBasic
		_loadBasicIcon(iBars, slot)
	else
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Basic, slot))
	endif

	if showTrimester1
		_want(slot, ICON_TRIMESTER1)
	endif

	if showTrimester2
		_want(slot, ICON_TRIMESTER2)
	endif

	if showTrimester3
		_want(slot, ICON_TRIMESTER3)
	endif

	if showChaurusEggs
		_want(slot, ICON_CHAURUS)
	endif

EndFunction
int[] _fm3_actorIndex_prv

Function handleFertilityMode3(slw_bars iBars, Actor target, Int slot)
	int actorIndex = getFMActorIndex(_FMStorage, target)
	if actorIndex != _fm3_actorIndex_prv[slot]
		if actorIndex == -1
			WriteLog("ModulePregnancy: FM3 player not in TrackedActors, releasing icons", 1)
		else
			WriteLog("ModulePregnancy: FM3 player tracked at index " + actorIndex)
		endif
		_fm3_actorIndex_prv[slot] = actorIndex
	endif
	if (actorIndex == -1)
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Ovulation, slot))
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Fetus, slot))
		return
	endIf

	if target.HasSpell(_JSW_BB_Ovulation)
		_loadOvulationIcon(iBars, slot)
	else
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Ovulation, slot))
	endif

	if target.HasSpell(_JSW_BB_Trimester1)
		_want(slot, ICON_TRIMESTER1)
	endif

	if target.HasSpell(_JSW_BB_Trimester2)
		_want(slot, ICON_TRIMESTER2)
	endif

	if target.HasSpell(_JSW_BB_Trimester3)
		_want(slot, ICON_TRIMESTER3)
	endif

	; Fired for inflated actors
	If hasFMSperm(_FMStorage, actorIndex)
		_want(slot, ICON_CUM)
	EndIf

EndFunction

int[] _fm3t_rank_prv

; FM3 Fixes and Tweaks encodes each tracked actor's cycle state in its
; tracked-females faction rank (kept current by the mod's own update cycle,
; for NPCs as well as the player):
;   pregnant           -> rank = pregnancy progress percent, masked to 0..127
;   birth recovery     -> rank = -85 - progress (down to -121)
;   other cycle states -> rank = stateId * -10 - 5 (ovulation phase: -5 / -15)
;   not tracked        -> not in the faction (GetFactionRank returns -1)
; Trimester length is always PregnancyDuration / 3, so the percent splits into
; trimesters at thirds. Full term (state 20, percent >= 100) stays on trimester 3.
Function handleFM3Tweaks(slw_bars iBars, Actor target, Int slot)
	int rank = target.GetFactionRank(_FM3TweaksTrackedFaction)
	if rank != _fm3t_rank_prv[slot]
		WriteLog("ModulePregnancy: FM3Tweaks faction rank changed " + _fm3t_rank_prv[slot] + " -> " + rank)
		_fm3t_rank_prv[slot] = rank
	endif

	bool showOvulation = (rank == -5 || rank == -15)
	bool showTrimester1 = (rank >= 0 && rank < 34)
	bool showTrimester2 = (rank >= 34 && rank < 67)
	bool showTrimester3 = (rank >= 67)

	if showOvulation
		_loadOvulationIcon(iBars, slot)
	else
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Ovulation, slot))
	endif

	if showTrimester1
		_want(slot, ICON_TRIMESTER1)
	endif

	if showTrimester2
		_want(slot, ICON_TRIMESTER2)
	endif

	if showTrimester3
		_want(slot, ICON_TRIMESTER3)
	endif
EndFunction

int[] _fmr_rank_prv

; Fertility Mode Reloaded encodes each tracked actor's state in its
; ImmersiveEffectsFaction rank (kept current by the mod's own update cycle,
; for NPCs as well as the player):
;   1-100 pregnancy progress percent, 101-115 birth recovery,
;   116 menstruation, 117 follicular, 118 ovulation, 119 luteal, 120 labor,
;   0 cleared (and cleared actors are removed from the faction, so
;   GetFactionRank then returns its not-in-faction negative)
; The rank is 1 + (progress * 99), so the trimester thirds land exactly on
; 34 and 67. Labor stays on trimester 3; recovery and the non-ovulation cycle
; phases show nothing.
; Only the faction is read -- the fork's storage script is never touched, so
; its property-type drift across FMR releases cannot error here.
Function handleFMReloaded(slw_bars iBars, Actor target, Int slot)
	int rank = target.GetFactionRank(_FMReloadedFaction)
	if rank != _fmr_rank_prv[slot]
		WriteLog("ModulePregnancy: FM Reloaded faction rank changed " + _fmr_rank_prv[slot] + " -> " + rank)
		_fmr_rank_prv[slot] = rank
	endif

	bool showOvulation = (rank == 118)
	bool showTrimester1 = (rank >= 1 && rank < 34)
	bool showTrimester2 = (rank >= 34 && rank < 67)
	bool showTrimester3 = (rank >= 67 && rank <= 100) || (rank == 120)

	if showOvulation
		_loadOvulationIcon(iBars, slot)
	else
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Ovulation, slot))
	endif

	if showTrimester1
		_want(slot, ICON_TRIMESTER1)
	endif

	if showTrimester2
		_want(slot, ICON_TRIMESTER2)
	endif

	if showTrimester3
		_want(slot, ICON_TRIMESTER3)
	endif
EndFunction

Function handleSGO4(slw_bars iBars, Actor target, Int slot)
	int gems_state_curr = gotGems(_sgo4_db, target)
	Float GemTotalPercent = gotGemTotalPercent(_sgo4_db, target)
	GemTotalPercent = ((GemTotalPercent*100.0) as Int) /100.0
	if gems_state_curr > 0
		if gems_state_prv[slot] == EMPTY || gems_state_prv[slot] != gems_state_curr || GemPrePercent[slot] != GemTotalPercent
			iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Gems, slot))
			_loadGemsIcon(iBars, slot, GemTotalPercent)
			if gems_state_curr >= 6
				setIconStatus(iBars, getIconNameForSlot(Pregnancy_Gems, slot), 5)
			else
				setIconStatus(iBars, getIconNameForSlot(Pregnancy_Gems, slot), gems_state_curr - 1)
			endif
			gems_state_prv[slot] = gems_state_curr
			GemPrePercent[slot] = GemTotalPercent
		endif
	else
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Gems, slot))
		gems_state_prv[slot] = EMPTY
		GemPrePercent[slot] = 0.0
	endif
EndFunction

Function handleCOF(Int slot)
	; Overall Status
	float CharusCurrentSize = StorageUtil.GetFloatValue(none, "CurseOfLife_CharusCurrentSize", 0.0)
	float SpiderCurrentSize = StorageUtil.GetFloatValue(none, "CurseOfLife_SpiderCurrentSize", 0.0)
	float DragonCurrentSize = StorageUtil.GetFloatValue(none, "CurseOfLife_DragonCurrentSize", 0.0)
	float BlessingCurrentSize = StorageUtil.GetFloatValue(none, "CurseOfLife_BlessingCurrentSize", 0.0)

	if (CharusCurrentSize > 0)
		_want(slot, ICON_CHAURUS)
	endif

	if (SpiderCurrentSize > 0)
		_want(slot, ICON_SPIDER)
	endif

	if (DragonCurrentSize > 0 || BlessingCurrentSize > 0)
		_want(slot, ICON_EGGS)
	endif

EndFunction

int[] _hp_rank_prv

;Hentai pregnancy LE/SE
	;You can check pregnancy through "HentaiPregnantFaction" its ranks are: 1- actor is cuminflated 2- actor is cuminflated and will be pregnant 3- actor is pregnant
Function handleHentaiPregnancy(slw_bars iBars, Actor target, Int slot)
	int _HentaiPregnantFactionRank = target.GetFactionRank(_HentaiPregnantFaction)
	if _HentaiPregnantFactionRank != _hp_rank_prv[slot]
		WriteLog("ModulePregnancy: HP faction rank changed " + _hp_rank_prv[slot] + " -> " + _HentaiPregnantFactionRank)
		_hp_rank_prv[slot] = _HentaiPregnantFactionRank
	endif
	if _HentaiPregnantFactionRank == 1
			_want(slot, ICON_CUM)
			iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Fetus, slot))
			iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Ovulation, slot))
	Elseif _HentaiPregnantFactionRank == 2
			_want(slot, ICON_CUM)
			_loadOvulationIcon(iBars, slot)
			iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Fetus, slot))
	ElseIf _HentaiPregnantFactionRank == 3
			_loadFetusIcon(iBars, slot)
			iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Ovulation, slot))
	Else
			iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Ovulation, slot))
			iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Fetus, slot))
	endif
EndFunction

; OMania answers per actor through OMania.dll, player and NPC alike.
; IsPregnant turns true only once a pregnancy has implanted (OMania's own
; readout waits for the same), and a male carrier holds an egg without
; gestating, so neither shows a pregnancy icon. A baby splits into trimesters
; at thirds of its progress (-1 = not measured: no trimester); an egg clutch
; shows the icon of its kind, keyed on the egg item OMania reports. Its egg
; list is user-editable, so only the vanilla chaurus eggs, spider egg and
; dwarven oil (a construct's clutch) are told apart and every other gestation
; is "eggs".
Function handleOMania(Actor target, Int slot)
	If OMania.IsPregnant(target) && !OMania.IsCarrier(target)
		If OMania.IsGestatingBaby(target)
			Float progress = OMania.GetProgress(target)
			If progress >= 0.0
				Int pct = (progress * 100.0) as Int
				If pct < 34
					_want(slot, ICON_TRIMESTER1)
				ElseIf pct < 67
					_want(slot, ICON_TRIMESTER2)
				Else
					_want(slot, ICON_TRIMESTER3)
				EndIf
			EndIf
		Else
			Form egg = OMania.GetGestationForm(target)
			If egg && egg == _OManiaChaurusEggs
				_want(slot, ICON_CHAURUS)
			ElseIf egg && egg == _OManiaSpiderEgg
				_want(slot, ICON_SPIDER)
			ElseIf egg && egg == _OManiaDwarvenOil
				_want(slot, ICON_SPHERES)
			Else
				_want(slot, ICON_EGGS)
			EndIf
		EndIf
	EndIf
	If OMania.IsInflated(target)
		_want(slot, ICON_CUM)
	EndIf
EndFunction

Function _want(Int slot, Int icon)
	_pass_want[slot] = Math.LogicalOr(_pass_want[slot], icon)
EndFunction

; The cycle mod _reloadPregnancyIcons hands the actor to, one at most: 0 none,
; 1 Fertility Mode Reloaded, 2 FM3 Fixes and Tweaks, 3 Fertility Mode, 4 Hentai
; Pregnancy, 5 BeeingFemale
Int Function _cycleMod()
	If Plugin_FMReloaded
		Return 1
	ElseIf Plugin_FM3Tweaks
		Return 2
	ElseIf Plugin_FertilityMode3
		Return 3
	ElseIf Plugin_HentaiPregnancy
		Return 4
	ElseIf Plugin_BeeingFemale
		Return 5
	EndIf
	Return 0
EndFunction

String Function _cycleName(Int cycle)
	If cycle == 1
		Return "Fertility Mode Reloaded"
	ElseIf cycle == 2
		Return "Fertility Mode Fixes and Tweaks"
	ElseIf cycle == 3
		Return "Fertility Mode"
	ElseIf cycle == 4
		Return "Hentai Pregnancy"
	EndIf
	Return "BeeingFemale"
EndFunction

; Whether that cycle mod's handler can bring this icon up (slw_config's icon
; numbers: 6 basic, 7-9 trimesters, 10 cum, 11 ovulation, 12 fetus, 15 chaurus
; eggs). Keep in step with the handle* functions.
Bool Function _cycleDrives(Int cycle, Int index)
	If index == 6
		Return cycle == 5
	ElseIf index >= 7 && index <= 9
		Return cycle != 4
	ElseIf index == 10
		Return cycle >= 3
	ElseIf index == 11
		Return true
	ElseIf index == 12
		Return cycle == 4
	ElseIf index == 15
		Return cycle == 5
	EndIf
	Return false
EndFunction

; The Toggles page's note beside a switch: the mods found here that can bring
; a pregnancy icon up, "A + B". index is slw_config's icon number (6 basic to
; 17 gems), anything else the group's switch: every pregnancy mod found.
; Keep in step with _reloadPregnancyIcons and the handle* functions.
String Function editorSource(Int index)
	Bool all = index < 6 || index > 17
	Int cycle = _cycleMod()
	String s = ""
	If Plugin_OMania && (all || (index >= 7 && index <= 10) || (index >= 13 && index <= 16))
		s = addSource(s, "OMania")
	EndIf
	If cycle > 0 && (all || _cycleDrives(cycle, index))
		s = addSource(s, _cycleName(cycle))
	EndIf
	If Plugin_SGO4 && (all || index == 17)
		s = addSource(s, "Soulgem Oven")
	EndIf
	If Plugin_EggFactory && (all || index == 13)
		s = addSource(s, "Egg Factory")
	EndIf
	If Plugin_EstrusUnified && (all || (index >= 14 && index <= 16))
		s = addSource(s, "Estrus Unified")
	EndIf
	If Plugin_EstrusChaurus && (all || index == 15)
		s = addSource(s, "Estrus Chaurus")
	EndIf
	If Plugin_EstrusSpider && (all || index == 14)
		s = addSource(s, "Estrus Spider")
	EndIf
	If Plugin_EstrusDwemer && (all || index == 16)
		s = addSource(s, "Estrus Dwemer")
	EndIf
	If Plugin_CurseOfLife && (all || (index >= 13 && index <= 15))
		s = addSource(s, "Curse of Life")
	EndIf
	Return s
EndFunction

; Each shared icon is loaded while any mod wants it (every pass, as the
; handlers always did, so an icon dropped elsewhere comes back) and released
; once no mod does. A release only follows a pass that left the icon loaded,
; or a save where that is not known
Function _applySharedIcons(slw_bars iBars, Int slot)
	Int want = _pass_want[slot]
	Int shown = _shared_shown[slot]
	If want != shown
		WriteLog("ModulePregnancy: shared icons on slot " + slot + " " + shown + " -> " + want)
	EndIf

	If Math.LogicalAnd(want, ICON_TRIMESTER1) != 0
		_loadTrimester1Icon(iBars, slot)
	ElseIf Math.LogicalAnd(shown, ICON_TRIMESTER1) != 0
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Trimester1, slot))
	EndIf
	If Math.LogicalAnd(want, ICON_TRIMESTER2) != 0
		_loadTrimester2Icon(iBars, slot)
	ElseIf Math.LogicalAnd(shown, ICON_TRIMESTER2) != 0
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Trimester2, slot))
	EndIf
	If Math.LogicalAnd(want, ICON_TRIMESTER3) != 0
		_loadTrimester3Icon(iBars, slot)
	ElseIf Math.LogicalAnd(shown, ICON_TRIMESTER3) != 0
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Trimester3, slot))
	EndIf
	If Math.LogicalAnd(want, ICON_CUM) != 0
		_loadCumInflationIcon(iBars, slot)
	ElseIf Math.LogicalAnd(shown, ICON_CUM) != 0
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_CumInflation, slot))
	EndIf
	If Math.LogicalAnd(want, ICON_EGGS) != 0
		_loadEggsIcon(iBars, slot)
	ElseIf Math.LogicalAnd(shown, ICON_EGGS) != 0
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Eggs, slot))
	EndIf
	If Math.LogicalAnd(want, ICON_CHAURUS) != 0
		_loadChaurusEggsIcon(iBars, slot)
	ElseIf Math.LogicalAnd(shown, ICON_CHAURUS) != 0
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Chaurus_Eggs, slot))
	EndIf
	If Math.LogicalAnd(want, ICON_SPIDER) != 0
		_loadSpiderEggsIcon(iBars, slot)
	ElseIf Math.LogicalAnd(shown, ICON_SPIDER) != 0
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Spider_Eggs, slot))
	EndIf
	If Math.LogicalAnd(want, ICON_SPHERES) != 0
		_loadSphereIcon(iBars, slot)
	ElseIf Math.LogicalAnd(shown, ICON_SPHERES) != 0
		iBars.releaseIcon(slwGetModName(), getIconNameForSlot(Pregnancy_Dwemer_Spheres, slot))
	EndIf
	_shared_shown[slot] = want
EndFunction

Function _loadBasicIcon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	; HentaiPregnant
	s[0] = iconbasepath + "basic.dds"
	d[0] = "PregnantBasic"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Basic, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Basic, slot), d, s, r, g, b, a, slot)
EndFunction

Function _loadTrimester1Icon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	s[0] = iconbasepath + "preg1.dds"
	d[0] = "Pregnancy_Trimester1"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Trimester1, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Trimester1, slot), d, s, r, g, b, a, slot)
EndFunction	

Function _loadTrimester2Icon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	s[0] = iconbasepath + "preg2.dds"
	d[0] = "Pregnancy_Trimester2"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Trimester2, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Trimester2, slot), d, s, r, g, b, a, slot)
EndFunction

Function _loadTrimester3Icon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	s[0] = iconbasepath + "preg3.dds"
	d[0] = "Pregnancy_Trimester3"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Trimester3, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Trimester3, slot), d, s, r, g, b, a, slot)
EndFunction	

Function _loadEggsIcon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	s[0] = iconbasepath + "eggs.dds"
	d[0] = "PregnantEggs"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Eggs, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Eggs, slot), d, s, r, g, b, a, slot)
EndFunction	

Function _loadFetusIcon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	; HentaiPregnant
	s[0] = iconbasepath + "fetus.dds"
	d[0] = "PregnantFetus"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Fetus, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Fetus, slot), d, s, r, g, b, a, slot)
EndFunction	

Function _loadChaurusEggsIcon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	s[0] = iconbasepath + "chaurusEggs.dds"
	d[0] = "PregnantChaurus"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Chaurus_Eggs, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Chaurus_Eggs, slot), d, s, r, g, b, a, slot)
EndFunction	

Function _loadSpiderEggsIcon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	s[0] = iconbasepath + "spiderEggs.dds"
	d[0] = "PregnantSpider"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Spider_Eggs, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Spider_Eggs, slot), d, s, r, g, b, a, slot)
EndFunction	

Function _loadSphereIcon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	s[0] = iconbasepath + "spheres.dds"
	d[0] = "PregnantSpheres"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Dwemer_Spheres, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Dwemer_Spheres, slot), d, s, r, g, b, a, slot)
EndFunction	

Function _loadCumInflationIcon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	int random = Utility.RandomInt(1,100)
	If (random>=50)
		s[0] = iconbasepath + "cum.dds"
	Else
		s[0] = iconbasepath + "cum1.dds"
	EndIf
	
	d[0] = "PregnantCum"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_CumInflation, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_CumInflation, slot), d, s, r, g, b, a, slot)
EndFunction	

Function _loadOvulationIcon(slw_bars iBars, Int slot)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	s[0] = iconbasepath + "ovulation.dds"
	d[0] = "PregnantOvulation"
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 100

	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Ovulation, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Ovulation, slot), d, s, r, g, b, a, slot)
EndFunction

Function _loadGemsIcon(slw_bars iBars, Int slot, Float GemPercent)
	String[] s = new String[6]
	String[] d = new String[6]
	Int[] r = new Int[6]
	Int[] g = new Int[6]
	Int[] b = new Int[6]
	Int[] a = new Int[6]

	s[0] = iconbasepath + "gems.dds"
	d[0] = "PregnantGems"

	s[1] = iconbasepath + "gems2.dds"
	d[1] = "PregnantGems_2"

	s[2] = iconbasepath + "gems3.dds"
	d[2] = "PregnantGems_3"

	s[3] = iconbasepath + "gems4.dds"
	d[3] = "PregnantGems_4"

	s[4] = iconbasepath + "gems5.dds"
	d[4] = "PregnantGems_5"

	s[5] = iconbasepath + "gems6.dds"
	d[5] = "PregnantGems_6"

	int i = 0
	While (i < 6)
		a[i] = 100
		if GemPercent < 0.1
			r[i] = 255
			g[i] = 255
			b[i] = 255
		Elseif GemPercent < 0.2
			r[i] = 255
			g[i] = 192
			b[i] = 224
		Elseif GemPercent < 0.3
			r[i] = 255
			g[i] = 171
			b[i] = 212
		Elseif GemPercent < 0.4
			r[i] = 255
			g[i] = 140
			b[i] = 202
		Elseif GemPercent < 0.5
			r[i] = 255
			g[i] = 112
			b[i] = 192
		Elseif GemPercent < 0.6
			r[i] = 255
			g[i] = 84
			b[i] = 167
		Elseif GemPercent < 1.0
			r[i] = 255
			g[i] = 8
			b[i] = 127
		Else
			r[i] = 255
			g[i] = 0
			b[i] = 0
		endif
		i += 1
	EndWhile
	; This will fail silently if the icon is already loaded
	config.ApplyIconColors(Pregnancy_Gems, r, g, b, a)
	config.loadIconForSlot(iBars, getIconNameForSlot(Pregnancy_Gems, slot), d, s, r, g, b, a, slot)
EndFunction
