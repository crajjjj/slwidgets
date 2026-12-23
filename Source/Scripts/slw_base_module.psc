Scriptname slw_base_module extends Quest Hidden
import slw_log
import slw_util


Function moduleSetup()
	initInterface()
EndFunction

Function moduleReset()
	resetInterface()
EndFunction

; @interface
Bool Function isInterfaceActive()
	Return False
EndFunction

; @interface
Event onWidgetReload(slw_bars iBars, Actor target, Int slot)
	WriteLog("slw_base_module UIUpdate() not overriden", 2)
EndEvent

; @interface
Event onWidgetToggleUpdate(slw_bars iBars, Actor target, Int slot)
EndEvent

; @interface
Event onWidgetStatusUpdate(slw_bars iBars, Actor target, Int slot)
	WriteLog("slw_base_module UpdateStatus() not overriden", 2)
EndEvent

; @interface
Function initInterface()
	WriteLog("slw_base_module initInterface() not overriden", 2)
EndFunction	

; @interface
Function resetInterface()
	WriteLog("slw_base_module resetInterface() not overriden", 2)
EndFunction	

	

; The one way a module sets a stage. Until 4.0.0 it raised the stage's widget
; first, so iWant's draw would seat it; the engine seats a stage itself now.
Function setIconStatus(slw_bars iBars, String name, Int status)
	iBars.setIconStatus(slwGetModName(), name, status)
EndFunction
