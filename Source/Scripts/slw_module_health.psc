Scriptname slw_module_health extends slw_base_module
{Injuries from Blade and Blunt, diseases, carried weight and SexLab Survival's
cum hunger, for the player.

Blade and Blunt's DLL puts one of three spells on the player (Minor, Major,
Critical Injury): the injury icon is a four-step check of them.

Diseases: every vanilla disease is a spell the actor holds, which is stage 1.
SunHelm Diseases makes each one a three-stage chain by adding stage 2 and 3
spells (a stage spell replaces the one before), and brings seven diseases of
its own with the same three stages. Realistic Needs and Diseases (4.0.4) adds
spells for its stages 1 and 2 on top of six vanilla diseases, which stay held:
icon stages 2 and 3. iNeed (4.0.4) gives a disease a stage of its own, 1 to 4,
which it keeps in a global (4 shares the icon's last stage); with that setting
off its stomach rot is one more plain spell. The disease icon shows the worst
stage across all of them, and only while one is held: it needs no other mod,
so it must not take a bar position on every install. The scan is up to 60
spell checks, so its result is reused for DISEASE_RECHECK seconds; diseases
move in game hours.

Encumbered (4.0.0): what the player carries against what they can carry, two
actor values, so it needs no other mod either and is shown the same way: only
from ENCUMBERED_WARN percent of the limit on.

Craving (4.0.5): SexLab Survival's cum hunger, five levels against four limit
globals, which it moves with the addiction (its beast levels setting), so they
are read, not copied. Addiction is a pool, a tier every 100 points: 0 not
addicted, then tolerant, addict, dump, junkie. The mod raises the hunger only
from tier 1 on, and stops its quest when cum addiction is switched off, which
leaves the globals where they were. Shown only while the quest runs, the
player is addicted and not satisfied. The tier is the badge on the icon, one
to four dots: four tiers of five stages are more than one icon can hold
(slw_bars.MAX_STATES_PER_ICON), so each tier has its own pictures and the icon
is loaded again when the tier changes.}
import slw_log
import slw_util

Bool Property Plugin_BladeBlunt = false auto hidden
Bool Property Plugin_SunHelmDiseases = false auto hidden
Bool Property Plugin_RND = false auto hidden
Bool Property Plugin_INeed = false auto hidden
; SexLab Survival, with the forms of its cum addiction found
Bool Property Plugin_SLS = false auto hidden

slw_config Property config Auto
Actor Property PlayerRef Auto

Spell[] _injury      ; stage 1..3 = index 0..2
Spell[] _disease1
Spell[] _disease2
Spell[] _disease3
; _SNDiseaseStage, None without iNeed
GlobalVariable _inDisease
Quest _slsQuest
GlobalVariable _slsPool
GlobalVariable _slsHunger
; hunger below entry i is stage i, from the last one on stage 4
GlobalVariable[] _slsLimits

String INJURY_STATE = "Injuries"
String DISEASE_STATE = "Diseases"
string iconbasepath = "widgets/iwant/widgets/library/health/"
int EMPTY = -1
int _injury_prv = -1
int _disease_prv = -1
Bool _diseaseLoaded = false
Int _diseaseCached = 0
Float _diseaseCheckedAt = -1.0
Float DISEASE_RECHECK = 20.0

; Read-only properties, not variables: a variable added to a script an
; existing save holds can come up empty there.
String Property ENCUMBERED_STATE = "Encumbered" AutoReadOnly Hidden
Int Property ENCUMBERED_WARN = 90 AutoReadOnly Hidden
Bool _encumberedLoaded = false
Int _encumbered_prv = -1
String Property CRAVING_STATE = "Craving" AutoReadOnly Hidden
; the addiction tier whose pictures are loaded, 0 while there is no icon
Int _cravingTier = 0
Int _craving_prv = -1

;override
Bool Function isInterfaceActive()
	; diseases and carried weight are always there to watch
	Return true
EndFunction

;override
Function resetInterface()
	Plugin_BladeBlunt = false
	Plugin_SunHelmDiseases = false
	Plugin_RND = false
	Plugin_INeed = false
	Plugin_SLS = false
	_injury_prv = EMPTY
	_disease_prv = EMPTY
	_diseaseLoaded = false
	_diseaseCheckedAt = -1.0
	Spell[] noSpells   ; assigning None to an array logs a cast error
	_disease1 = noSpells
	_encumbered_prv = EMPTY
	_encumberedLoaded = false
	_craving_prv = EMPTY
	_cravingTier = 0
EndFunction

;override
Function initInterface()
	If !Plugin_BladeBlunt && isBladeBluntReady()
		WriteLog("ModuleHealth: BladeAndBlunt.esp found")
		_injury = new Spell[3]
		_injury[0] = Game.GetFormFromFile(0x00084A, "BladeAndBlunt.esp") as Spell
		_injury[1] = Game.GetFormFromFile(0x00084B, "BladeAndBlunt.esp") as Spell
		_injury[2] = Game.GetFormFromFile(0x00084D, "BladeAndBlunt.esp") as Spell
		Plugin_BladeBlunt = _injury[0] && _injury[1] && _injury[2]
		If !Plugin_BladeBlunt
			WriteLog("ModuleHealth: the Blade and Blunt injury spells were not found (4.0 or newer is needed)", 2)
		EndIf
	EndIf
	; again when a mod with stages of its own came or went since the lists were
	; built: SunHelm Diseases' stage 2 and 3 replace the vanilla spell, so a
	; list without them loses a disease once it worsens
	If !_disease1 || Plugin_SunHelmDiseases != isSunHelmDiseasesReady() || Plugin_RND != isRNDReady() || Plugin_INeed != isINeedReady()
		_resolveDiseases()
	EndIf
	_initSexLabSurvival()
EndFunction

; Every load, so the mod removed in the middle of a save is noticed. The flag
; is set last, so nothing reads a form not yet found
Function _initSexLabSurvival()
	If !isSexLabSurvivalReady()
		Plugin_SLS = false
		Return
	EndIf
	Bool wasOn = Plugin_SLS
	String p = "SL Survival.esp"
	Quest q = Game.GetFormFromFile(0x097F8F, p) as Quest                       ; _SLS_CumAddictQuest
	GlobalVariable pool = Game.GetFormFromFile(0x097F90, p) as GlobalVariable     ; _SLS_CumAddictionPool
	GlobalVariable hunger = Game.GetFormFromFile(0x097F91, p) as GlobalVariable   ; _SLS_CumAddictionHunger
	GlobalVariable[] limits = new GlobalVariable[4]
	limits[0] = Game.GetFormFromFile(0x098FC6, p) as GlobalVariable               ; _SLS_CumHunger0
	limits[1] = Game.GetFormFromFile(0x098FC7, p) as GlobalVariable               ; _SLS_CumHunger1
	limits[2] = Game.GetFormFromFile(0x098FC8, p) as GlobalVariable               ; _SLS_CumHunger2
	limits[3] = Game.GetFormFromFile(0x098FC9, p) as GlobalVariable               ; _SLS_CumHunger3
	_slsQuest = q
	_slsPool = pool
	_slsHunger = hunger
	_slsLimits = limits
	Plugin_SLS = q && pool && hunger && limits[0] && limits[1] && limits[2] && limits[3]
	If !Plugin_SLS
		WriteLog("ModuleHealth: SexLab Survival's cum addiction quest or a global was not found", 2)
	ElseIf !wasOn
		WriteLog("ModuleHealth: SL Survival.esp found")
	EndIf
EndFunction

; The disease lists, built on the first load and again whenever SunHelm
; Diseases, RND or iNeed comes or goes: 15 vanilla spells (7 diseases incl.
; Sanguinare Vampiris, their trap variants, Dragonborn's Droops), then the
; spells of those that are loaded. A stage cached from the old lists is dropped.
Function _resolveDiseases()
	Spell[] s1 = new Spell[24]
	Spell[] s2 = new Spell[24]
	Spell[] s3 = new Spell[24]
	Int n1 = 0
	Int n2 = 0
	Int n3 = 0
	n1 = _add(s1, n1, 0x0B877C, "Skyrim.esm")   ; Ataxia
	n1 = _add(s1, n1, 0x0B877E, "Skyrim.esm")   ; Bone Break Fever
	n1 = _add(s1, n1, 0x0B877F, "Skyrim.esm")   ; Brain Rot
	n1 = _add(s1, n1, 0x0B8781, "Skyrim.esm")   ; Rattles
	n1 = _add(s1, n1, 0x0B8782, "Skyrim.esm")   ; Rockjoint
	n1 = _add(s1, n1, 0x0B8783, "Skyrim.esm")   ; Witbane
	n1 = _add(s1, n1, 0x0B8780, "Skyrim.esm")   ; Sanguinare Vampiris
	n1 = _add(s1, n1, 0x10A24A, "Skyrim.esm")   ; trap variants
	n1 = _add(s1, n1, 0x10A24C, "Skyrim.esm")
	n1 = _add(s1, n1, 0x10A24D, "Skyrim.esm")
	n1 = _add(s1, n1, 0x10A24E, "Skyrim.esm")
	n1 = _add(s1, n1, 0x10A24F, "Skyrim.esm")
	n1 = _add(s1, n1, 0x10A250, "Skyrim.esm")
	n1 = _add(s1, n1, 0x0037E9, "Dawnguard.esm")    ; trap Sanguinare Vampiris
	n1 = _add(s1, n1, 0x0285C1, "Dragonborn.esm")   ; Droops
	Plugin_SunHelmDiseases = isSunHelmDiseasesReady()
	If Plugin_SunHelmDiseases
		WriteLog("ModuleHealth: SunHelmDiseases.esp found")
		String p = "SunHelmDiseases.esp"
		; SunHelm's own diseases, stage 1
		n1 = _add(s1, n1, 0x000837, p)   ; Feeble Limb
		n1 = _add(s1, n1, 0x000838, p)   ; Shakes
		n1 = _add(s1, n1, 0x000839, p)   ; Wither
		n1 = _add(s1, n1, 0x00083A, p)   ; Damp Worm
		n1 = _add(s1, n1, 0x00083D, p)   ; Chills
		n1 = _add(s1, n1, 0x000840, p)   ; Swamp Fever
		n1 = _add(s1, n1, 0x000849, p)   ; Astral Vapors
		; stage 2
		n2 = _add(s2, n2, 0x00083C, p)
		n2 = _add(s2, n2, 0x00083E, p)
		n2 = _add(s2, n2, 0x000841, p)
		n2 = _add(s2, n2, 0x000843, p)
		n2 = _add(s2, n2, 0x000845, p)
		n2 = _add(s2, n2, 0x000847, p)
		n2 = _add(s2, n2, 0x00084A, p)
		n2 = _add(s2, n2, 0x00084C, p)
		n2 = _add(s2, n2, 0x00084E, p)
		n2 = _add(s2, n2, 0x000850, p)
		n2 = _add(s2, n2, 0x000852, p)
		n2 = _add(s2, n2, 0x000854, p)
		n2 = _add(s2, n2, 0x000856, p)
		n2 = _add(s2, n2, 0x000858, p)
		; stage 3
		n3 = _add(s3, n3, 0x00083B, p)
		n3 = _add(s3, n3, 0x00083F, p)
		n3 = _add(s3, n3, 0x000842, p)
		n3 = _add(s3, n3, 0x000844, p)
		n3 = _add(s3, n3, 0x000846, p)
		n3 = _add(s3, n3, 0x000848, p)
		n3 = _add(s3, n3, 0x00084B, p)
		n3 = _add(s3, n3, 0x00084D, p)
		n3 = _add(s3, n3, 0x00084F, p)
		n3 = _add(s3, n3, 0x000851, p)
		n3 = _add(s3, n3, 0x000853, p)
		n3 = _add(s3, n3, 0x000855, p)
		n3 = _add(s3, n3, 0x000857, p)
		n3 = _add(s3, n3, 0x000859, p)
	EndIf
	Plugin_RND = isRNDReady()
	If Plugin_RND
		WriteLog("ModuleHealth: RealisticNeedsandDiseases.esp found")
		String r = "RealisticNeedsandDiseases.esp"
		; RND_Disease<name>Stage1
		n2 = _add(s2, n2, 0x00A530, r)   ; Ataxia
		n2 = _add(s2, n2, 0x00F623, r)   ; Bone Break Fever
		n2 = _add(s2, n2, 0x00F62D, r)   ; Brain Rot
		n2 = _add(s2, n2, 0x00F61C, r)   ; Rattles
		n2 = _add(s2, n2, 0x00F0AE, r)   ; Rockjoint
		n2 = _add(s2, n2, 0x00F0B4, r)   ; Witbane
		; RND_Disease<name>Stage2
		n3 = _add(s3, n3, 0x00A534, r)
		n3 = _add(s3, n3, 0x00F625, r)
		n3 = _add(s3, n3, 0x00F62F, r)
		n3 = _add(s3, n3, 0x00F61E, r)
		n3 = _add(s3, n3, 0x00F0AF, r)
		n3 = _add(s3, n3, 0x00F0B2, r)
	EndIf
	Plugin_INeed = isINeedReady()
	_inDisease = None
	If Plugin_INeed
		WriteLog("ModuleHealth: iNeed.esp found")
		_inDisease = Game.GetFormFromFile(0x01E2D2, "iNeed.esp") as GlobalVariable   ; _SNDiseaseStage
		n1 = _add(s1, n1, 0x03B2D2, "iNeed.esp")   ; _SNDisSalmonVanillaSpell, stomach rot without stages
	EndIf
	_disease1 = s1
	_disease2 = s2
	_disease3 = s3
	_diseaseCheckedAt = -1.0
	WriteLog("ModuleHealth: " + (n1 + n2 + n3) + " disease spells resolved")
EndFunction

Int Function _add(Spell[] list, Int n, Int formId, String plugin)
	Spell sp = Game.GetFormFromFile(formId, plugin) as Spell
	If sp && n < list.Length
		list[n] = sp
		Return n + 1
	EndIf
	Return n
EndFunction

Bool Function _injuryOn()
	Return Plugin_BladeBlunt && config.isOn(config.module_injuries)
EndFunction

Bool Function _diseaseOn()
	Return config.isOn(config.module_diseases)
EndFunction

Bool Function _encumberedOn()
	Return config.isOn(config.module_encumbered)
EndFunction

Bool Function _cravingOn()
	Return Plugin_SLS && config.isOn(config.module_craving)
EndFunction

; Cum addiction is switched on in SexLab Survival: also for the switch on the
; Toggles page
Bool Function canShowCraving()
	Return Plugin_SLS && _slsQuest.IsRunning()
EndFunction

;override
Event onWidgetReload(slw_bars iBars, Actor target, Int slot)
	_injury_prv = EMPTY
	iBars.releaseIcon(slwGetModName(), INJURY_STATE)
	_releaseDisease(iBars)
	_releaseEncumbered(iBars)
	_releaseCraving(iBars)
	_diseaseCheckedAt = -1.0
	If !target
		Return
	EndIf
	If _injuryOn()
		_loadInjuryIcon(iBars)
	EndIf
	; the disease, encumbered and craving icons are loaded by the status update
	; that finds something to show
EndEvent

;override
Event onWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
	If target && _injuryOn()
		_loadInjuryIcon(iBars)
	Else
		iBars.releaseIcon(slwGetModName(), INJURY_STATE)
		_injury_prv = EMPTY
	EndIf
	If (!target || !_diseaseOn()) && _diseaseLoaded
		_releaseDisease(iBars)
	EndIf
	If (!target || !_encumberedOn()) && _encumberedLoaded
		_releaseEncumbered(iBars)
	EndIf
	If (!target || !_cravingOn()) && _cravingTier > 0
		_releaseCraving(iBars)
	EndIf
EndEvent

Function _releaseDisease(slw_bars iBars)
	_diseaseLoaded = false
	_disease_prv = EMPTY
	iBars.releaseIcon(slwGetModName(), DISEASE_STATE)
EndFunction

Function _releaseEncumbered(slw_bars iBars)
	_encumberedLoaded = false
	_encumbered_prv = EMPTY
	iBars.releaseIcon(slwGetModName(), ENCUMBERED_STATE)
EndFunction

Function _releaseCraving(slw_bars iBars)
	_cravingTier = 0
	_craving_prv = EMPTY
	iBars.releaseIcon(slwGetModName(), CRAVING_STATE)
EndFunction

;override
Event onWidgetStatusUpdate(slw_bars iBars, Actor target, Int slot)
	If !target
		Return
	EndIf
	If _injuryOn()
		Int injuryCurr = getInjuryStage(target)
		If _injury_prv == EMPTY || _injury_prv != injuryCurr
			setIconStatus(iBars, INJURY_STATE, injuryCurr)
			_injury_prv = injuryCurr
		EndIf
	EndIf
	If _diseaseOn()
		Int diseaseCurr = _cachedDiseaseStage(target)
		If diseaseCurr == 0
			If _diseaseLoaded
				_releaseDisease(iBars)
			EndIf
		Else
			If !_diseaseLoaded
				; claimed before the external load call, as in slw_module_baby
				_diseaseLoaded = true
				_loadDiseaseIcon(iBars)
			EndIf
			If _disease_prv == EMPTY || _disease_prv != diseaseCurr
				setIconStatus(iBars, DISEASE_STATE, diseaseCurr)
				_disease_prv = diseaseCurr
			EndIf
		EndIf
	EndIf
	If _encumberedOn()
		Int encumberedCurr = getEncumberedStage(target)
		If encumberedCurr == 0
			If _encumberedLoaded
				_releaseEncumbered(iBars)
			EndIf
		Else
			If !_encumberedLoaded
				; claimed before the external load call, as above
				_encumberedLoaded = true
				_encumbered_prv = EMPTY
				_loadEncumberedIcon(iBars)
			EndIf
			If _encumbered_prv != encumberedCurr
				setIconStatus(iBars, ENCUMBERED_STATE, encumberedCurr)
				_encumbered_prv = encumberedCurr
			EndIf
		EndIf
	EndIf
	If _cravingOn()
		Int cravingCurr = 0
		Int tierCurr = getCravingTier()
		If tierCurr > 0
			cravingCurr = getCravingStage()
		EndIf
		If cravingCurr == 0
			If _cravingTier > 0
				_releaseCraving(iBars)
			EndIf
		Else
			If _cravingTier != tierCurr
				If _cravingTier > 0
					; a new tier has a badge, and so pictures, of its own
					_releaseCraving(iBars)
				EndIf
				; claimed before the external load call, as above
				_cravingTier = tierCurr
				_craving_prv = EMPTY
				_loadCravingIcon(iBars, tierCurr)
			EndIf
			If _craving_prv != cravingCurr
				setIconStatus(iBars, CRAVING_STATE, cravingCurr)
				_craving_prv = cravingCurr
			EndIf
		EndIf
	EndIf
EndEvent

; getDiseaseStage, reused for DISEASE_RECHECK seconds. Real time restarts at
; every game launch, so a stamp from before a load (now < stamp) counts as
; stale too.
Int Function _cachedDiseaseStage(Actor target)
	Float now = Utility.GetCurrentRealTime()
	If _diseaseCheckedAt < 0.0 || now < _diseaseCheckedAt || now - _diseaseCheckedAt >= DISEASE_RECHECK
		_diseaseCached = getDiseaseStage(target)
		_diseaseCheckedAt = now
	EndIf
	Return _diseaseCached
EndFunction

; The Toggles page's note beside a switch: "<the mods read>,<the player's
; level now>". what: 0 injuries (only while Plugin_BladeBlunt), 1 diseases,
; 2 carried weight, 3 craving (only while canShowCraving()).
String Function editorInfo(Int what)
	Int stage = 0
	If what == 0
		stage = getInjuryStage(PlayerRef)
		If stage == 1
			Return "Blade and Blunt,minor"
		ElseIf stage == 2
			Return "Blade and Blunt,major"
		ElseIf stage == 3
			Return "Blade and Blunt,critical"
		EndIf
		Return "Blade and Blunt,none"
	ElseIf what == 1
		String source = "Skyrim"
		If Plugin_SunHelmDiseases
			source = addSource(source, "SunHelm Diseases")
		EndIf
		If Plugin_RND
			source = addSource(source, "Realistic Needs and Diseases")
		EndIf
		If Plugin_INeed
			source = addSource(source, "iNeed")
		EndIf
		stage = _cachedDiseaseStage(PlayerRef)
		If stage == 0
			Return source + ",healthy"
		EndIf
		Return source + ",stage " + stage + "/3"
	ElseIf what == 2
		Return "Skyrim," + (PlayerRef.GetActorValue("InventoryWeight") as Int) + "/" + (PlayerRef.GetActorValue("CarryWeight") as Int)
	EndIf
	stage = getCravingTier()
	If stage == 0
		Return "SexLab Survival,not addicted"
	EndIf
	Return "SexLab Survival,tier " + stage + " hunger " + getCravingStage() + "/4"
EndFunction

; 0 unhurt, 1 minor, 2 major, 3 critical: the worst injury spell held
Int Function getInjuryStage(Actor target)
	If !Plugin_BladeBlunt
		Return 0
	EndIf
	Int i = 2
	While i >= 0
		If _injury[i] && target.HasSpell(_injury[i])
			Return i + 1
		EndIf
		i -= 1
	EndWhile
	Return 0
EndFunction

; 0 fine, 1 from ENCUMBERED_WARN percent of the limit on, 2 over it: the
; game's own rule for no longer running. A limit of 0 or less (a drain) with
; nothing carried is fine.
Int Function getEncumberedStage(Actor target)
	Float carried = target.GetActorValue("InventoryWeight")
	Float limit = target.GetActorValue("CarryWeight")
	If carried <= 0.0
		Return 0
	ElseIf carried > limit
		Return 2
	ElseIf carried * 100.0 >= limit * ENCUMBERED_WARN
		Return 1
	EndIf
	Return 0
EndFunction

; SexLab Survival's addiction tier: 0 not addicted (or switched off there),
; 1 tolerant, 2 addict, 3 dump, 4 junkie
Int Function getCravingTier()
	If !canShowCraving()
		Return 0
	EndIf
	Return clampInt((_slsPool.GetValue() / 100.0) as Int, 0, 4)
EndFunction

; Its hunger level: 0 satisfied, 1 peckish, 2 hungry, 3 starving, 4 ravenous
Int Function getCravingStage()
	Float hunger = _slsHunger.GetValue()
	Int i = 0
	While i < 4
		If hunger < _slsLimits[i].GetValue()
			Return i
		EndIf
		i += 1
	EndWhile
	Return 4
EndFunction

; 0 healthy, 1 infected, 2 worsening, 3 severe: the worst stage of any
; disease held. A stage spell replaces the one before it, so no list can be
; skipped; callers go through _cachedDiseaseStage.
Int Function getDiseaseStage(Actor target)
	If !_disease1
		_resolveDiseases()
	EndIf
	Int own = 0
	If _inDisease
		own = clampInt(_inDisease.GetValue() as Int, 0, 3)
	EndIf
	If own == 3 || _hasAny(target, _disease3)
		Return 3
	ElseIf own == 2 || _hasAny(target, _disease2)
		Return 2
	ElseIf own == 1 || _hasAny(target, _disease1)
		Return 1
	EndIf
	Return 0
EndFunction

Bool Function _hasAny(Actor target, Spell[] list)
	If !list
		Return false
	EndIf
	Int i = 0
	While i < list.Length
		If list[i]
			If target.HasSpell(list[i])
				Return true
			EndIf
		Else
			; the lists are filled from the front
			Return false
		EndIf
		i += 1
	EndWhile
	Return false
EndFunction

Function _loadInjuryIcon(slw_bars iBars)
	; Blade and Blunt's own spell names
	String[] d = StringUtil.Split("Unhurt,Minor Injury,Major Injury,Critical Injury", ",")
	loadStageIcon(config, iBars, INJURY_STATE, 0, iconbasepath + "injury/injury", d)
EndFunction

Function _loadDiseaseIcon(slw_bars iBars)
	String[] d = StringUtil.Split("Healthy,Infected,Worsening,Severe", ",")
	loadStageIcon(config, iBars, DISEASE_STATE, 0, iconbasepath + "disease/disease", d)
EndFunction

Function _loadEncumberedIcon(slw_bars iBars)
	String[] d = StringUtil.Split("Fine,Nearly Full,Encumbered", ",")
	loadStageIcon(config, iBars, ENCUMBERED_STATE, 0, iconbasepath + "encumbered/encumbered", d)
EndFunction

Function _loadCravingIcon(slw_bars iBars, Int tier)
	String[] d = StringUtil.Split("Satisfied,Peckish,Hungry,Starving,Ravenous", ",")
	loadStageIcon(config, iBars, CRAVING_STATE, 0, iconbasepath + "craving" + tier + "/craving", d)
EndFunction
