Scriptname slw_interface_iwantbars Hidden
{The only script that still names iWant Status Bars: the one-off move of a
 save from before 4.0.0, which kept this mod's icons and bar layout in that
 mod. Global functions resolve when called, so nothing here is loaded unless
 the controller found iWant Status Bars installed.}

Bool Function isReady() Global
	iWant_Status_Bars old = Game.GetFormFromFile(0x000800, "iWant Status Bars.esp") As iWant_Status_Bars
	Return old && old.isReady()
EndFunction

; Copies the layout of iWant's bars 0-3 (the player bars) into SL Widgets'
; own and takes every SL Widgets icon out of iWant Status Bars. False while
; iWant is not ready (it restores its icons for a while after a load): the
; caller tries again later. Ready alone is not enough, see the caller's
; settle time (slw_widget_controller._migrateFromIWant).
Bool Function migrate(slw_bars bars) Global
	iWant_Status_Bars old = Game.GetFormFromFile(0x000800, "iWant Status Bars.esp") As iWant_Status_Bars
	If !old || !old.isReady() || !bars
		Return False
	EndIf
	Int bar = 0
	While bar < 4
		bars.setBarLayout(bar, old._getBarX(bar), old._getBarY(bar), old._getBarType(bar), old._getBarIconSize(bar))
		bars._setBarShowOnChange(bar, old._getBarShowOnChange(bar))
		bars._setBarAutoHideTime(bar, old._getBarAutoHideTime(bar))
		bars._setBarHideOnAlpha0(bar, old._getBarHideOnAlpha0(bar))
		Int mode = 0
		If old._getBarPressToToggle(bar)
			mode = 1
		ElseIf old._getBarHoldToShow(bar)
			mode = 2
		EndIf
		bars.setBarHotkey(bar, old._getBarHotkey(bar), mode)
		bar += 1
	EndWhile
	If slw_bridge.hasNatives()
		Float step = slw_bridge.GetIWantIconStep(old)
		If step >= 0.8 && step <= 3.0
			bars.setSpacing((step * 100.0 + 0.5) As Int)
		EndIf
	EndIf
	; this mod's icons, by the name they were registered under
	String modName = slw_util.slwGetModName()
	Int total = old.TOTAL_ICONS
	Int released = 0
	Int icon = 0
	While icon < total
		If old._getIconSourceModName(icon) == modName
			old._releaseIconByID(icon, False)
			released += 1
		EndIf
		icon += 1
	EndWhile
	If released > 0
		old._drawAllBars()
	EndIf
	bars._drawAllBars()
	slw_log.WriteLog("iWant Status Bars: " + released + " icons released, player bar layout copied")
	Return True
EndFunction
