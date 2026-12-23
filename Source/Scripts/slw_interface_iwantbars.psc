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
; own, with the seat of every icon, and takes every SL Widgets icon out of
; iWant Status Bars. False while iWant is not ready (it restores its icons for
; a while after a load): the caller tries again later. Ready alone is not
; enough, see the caller's settle time (slw_widget_controller._migrateFromIWant).
; edited: what the player has set in the new bars already and keeps, 0-3 a
; bar, 4 the icon spacing, 5 the icons' places.
Bool Function migrate(slw_widget_controller wc, Bool[] edited) Global
	iWant_Status_Bars old = Game.GetFormFromFile(0x000800, "iWant Status Bars.esp") As iWant_Status_Bars
	slw_bars bars = wc.iBars
	If !old || !old.isReady() || !bars || !bars.isReady()
		Return False
	EndIf
	Int bar = 0
	While bar < 4
		If !edited[bar]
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
		EndIf
		bar += 1
	EndWhile
	If !edited[4] && slw_bridge.hasNatives()
		Float step = slw_bridge.GetIWantIconStep(old)
		If step >= 0.8 && step <= 3.0
			bars.setSpacing((step * 100.0 + 0.5) As Int)
		EndIf
	EndIf
	String modName = slw_util.slwGetModName()
	; Where the icons sit, read before they go. An NPC slot's icons have bars
	; of their own; a placeholder is made again here, under a number of ours.
	Int perBar = bars.ICONS_PER_STATUS_BAR
	String[] names = Utility.CreateStringArray(4 * perBar, "")
	Int[] places = Utility.CreateIntArray(4 * perBar, -1)
	Int count = 0
	Int place = 0
	While place < 4 * perBar
		Int id = old._getBarIcon(place / perBar, place % perBar)
		If id >= 0 && old._getIconSourceModName(id) == modName
			String iconName = old._getIconFriendlyName(id)
			If StringUtil.Find(iconName, "PLACEHOLDER") == 0
				iconName = wc.addPlaceholder()
			ElseIf StringUtil.Find(iconName, "_NPC") >= 0
				iconName = ""
			EndIf
			If iconName != ""
				names[count] = iconName
				places[count] = place
				count += 1
			EndIf
		EndIf
		place += 1
	EndWhile
	; this mod's icons, by the name they were registered under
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
	If !edited[5]
		Int i = 0
		While i < count
			; also for an icon that is not loaded at the moment
			bars.pinIcon(names[i], places[i] / perBar, places[i] % perBar)
			i += 1
		EndWhile
		bars.applyPins()
	EndIf
	bars._drawAllBars()
	slw_log.WriteLog("iWant Status Bars: " + released + " icons released, player bar layout and " + count + " icon places copied")
	Return True
EndFunction
