Scriptname slw_interface_yps Hidden
{YPS Immersive Fashion's hair, player only. The lengths are StorageUtil values
on None. Its switches are read from its menu script, passed as a plain Quest
and cast to yps_PC_MCM (stubbed in Source/ApiHeaders) only inside these global
functions, so nothing that merely holds the quest needs YPS's script to
resolve. YPS mirrors the switches into StorageUtil too, but before its setup
question turns body hair on, so those stay 0 until the player clicks the
switch in its menu: they are only the fallback when the cast fails.}
import slw_util

; Head hair: off, or not started yet, YPS leaves the length where it was
Bool Function isHairOn(Quest q) Global
	yps_PC_MCM yps = q as yps_PC_MCM
	If yps
		Return yps.HairControlEnabled
	EndIf
	Return StorageUtil.GetIntValue(None, "ypsHairControlEnabled", 0) != 0
EndFunction

Bool Function isPubicOn(Quest q) Global
	yps_PC_MCM yps = q as yps_PC_MCM
	If yps
		Return yps.PubicHairEnabled
	EndIf
	Return StorageUtil.GetIntValue(None, "ypsPubicHairEnabled", 0) != 0
EndFunction

Bool Function isArmpitOn(Quest q) Global
	yps_PC_MCM yps = q as yps_PC_MCM
	If yps
		Return yps.ArmpitHairEnabled
	EndIf
	Return StorageUtil.GetIntValue(None, "ypsArmpitHairEnabled", 0) != 0
EndFunction

; Head hair, 1 bald to 21 past the floor; 0 before a length was chosen
Int Function getHairLength() Global
	Return StorageUtil.GetIntValue(None, "YpsCurrentHairLengthStage", 0)
EndFunction

; Body hair, part "Pubic" or "Armpit": 0 shaved to 5 full, -1 unknown. The
; value is written on a change only, so until the first one the stage comes
; from the flag YPS sets for it when it starts.
Int Function getBodyHairStage(String part) Global
	Int stage = StorageUtil.GetIntValue(None, "yps_" + part + "HairStage", -1)
	If stage >= 0
		Return clampInt(stage, 0, 5)
	EndIf
	stage = 5
	While stage >= 0 && StorageUtil.GetIntValue(None, "yps" + part + "HairStage" + stage, 0) == 0
		stage -= 1
	EndWhile
	Return stage
EndFunction
