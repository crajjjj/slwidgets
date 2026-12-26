Scriptname slw_interface_ineed Hidden
{iNeed reads (4.0.4). Its need levels are properties of its quest script, not
globals, so slw_module_sunhelm keeps the quest as a plain Quest and only these
global functions cast it to _SNQuestScript (stubbed in Source/ApiHeaders):
same pattern and same reason as slw_interface_sunhelm. Called only once iNeed
was found.}

; the mod's own on/off setting
Bool Function isEnabled(Quest q) Global
	_SNQuestScript sys = q as _SNQuestScript
	Return sys && sys.EnableMod
EndFunction

; 110 (full) down to 0; need 0 hunger, 1 thirst, 3 fatigue
Float Function getLevel(Quest q, Int need) Global
	_SNQuestScript sys = q as _SNQuestScript
	If !sys
		Return 100.0
	ElseIf need == 0
		Return sys.HungerState
	ElseIf need == 1
		Return sys.ThirstState
	EndIf
	Return sys.FatigueState
EndFunction
