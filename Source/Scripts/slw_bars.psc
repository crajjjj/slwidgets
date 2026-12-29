Scriptname slw_bars extends Quest
{SL Widgets' own status bars (4.0.0), in place of iWant Status Bars. The
 bookkeeping is the DLL's (slw_barcore): which icon sits where and what every
 widget should look like. This script keeps the bar settings in the save,
 loads the widgets through iWant Widgets (the Flash original or the Prisma
 edition) and applies the widget calls the engine hands out. The function
 names are iWant Status Bars' own, so the modules and the controller call it
 the way they called iWant.}

import slw_log

slw_config Property config Auto
Actor Property PlayerRef Auto

iWant_Widgets Property iWidgets Auto Hidden

; 4 player bars, then two per NPC slot (slw_widget_controller._getBarForSlot)
Int Property TOTAL_STATUS_BARS = 20 AutoReadOnly Hidden
Int Property ICONS_PER_STATUS_BAR = 10 AutoReadOnly Hidden
Int Property MAX_STATES_PER_ICON = 10 AutoReadOnly Hidden
Int Property PLAYER_BARS = 4 AutoReadOnly Hidden
Int Property SPACING_DEFAULT = 150 AutoReadOnly Hidden

; The bar settings. They live here, in the save; the engine gets a copy at
; the start of every session and on every change.
Int[] _barX
Int[] _barY
Int[] _barType
Int[] _barSize
Int[] _barAutoTime
Int[] _barKey
Bool[] _barAuto
Bool[] _barSkip
Bool[] _barToggle
Bool[] _barHold
Bool[] _barVisible
Int _spacing = 150
; where the player moved icons to, the engine's GetPins string
String _pins = ""

Bool _ready = False
Bool _found = False
; Bumped whenever the widget ids die (a game load, a reset of iWant Widgets).
; A thread that holds ids from before checks it after every call out.
Int _gen = 0
Bool _pumping = False
Bool _pumpAgain = False
Int _probes = 0
; the player has been told this load that the bars cannot start
Bool _told = False
; True from _startSession's first line until the engine holds the session's
; bars. Until then the engine still reads as empty, and gameLoad would take
; the session for the save's dead one.
Bool _starting = False
; This script has been registered for iWant's reset event in an earlier load.
; SKSE keeps the registration in its co-save, so the event of a later load
; cannot be missed.
Bool _listens = False
; this load began with the registration in place: the probe gives the reset
; event RESET_WAIT_PROBES rounds before it looks for iWant Widgets itself
Bool _waitForReset = False
Int Property RESET_WAIT_PROBES = 3 AutoReadOnly Hidden

; ---------------------------------------------------------------------------
; Session
; ---------------------------------------------------------------------------

Bool Function hasEngine() Global
	Return SKSE.GetPluginVersion("SLWidgetsMenu") > 0 && slw_barcore.GetVersion() > 0
EndFunction

; The DLL empties the engine before every game load, so a save's own _ready says
; nothing until a session of this load has filled it again.
Bool Function isReady()
	Return _ready && iWidgets && _engineFilled()
EndFunction

; An empty engine has no bar 0; one that is there has a size of 1 or more.
Bool Function _engineFilled()
	Return slw_barcore.GetBar(0, 3) > 0
EndFunction

; iWant Status Bars' API level the callers were written against
Int Function GetAPIVersion()
	Return 4
EndFunction

Event OnInit()
	gameLoad()
EndEvent

; Every game load (slw_system_alias), and the first run. The widget ids of the
; last session are gone and iWant Widgets announces itself again.
; SKSE keeps mod event registrations in the save, so iWant's reset event can
; have started this load's session before the load handler gets here. That
; session stays: starting over would forget its widgets and leave them on
; screen under a second set.
Function gameLoad()
	; read in one go, before the first call out lets another thread in
	Int gen = _gen
	Bool starting = _starting
	Bool listened = _listens
	; A session whose start is under way has not filled the engine yet, and
	; one that starts during the calls below moves _gen. Until 4.0.7 the first
	; of the two was taken for dead: _found went back to False on a live
	; session, and the probe started it over ten seconds later with its
	; widgets still on screen (an iWant Widgets that answers no ping; 1.35's
	; answer started it over at once, before anything was drawn).
	Bool live = starting || (hasEngine() && _engineFilled())
	If !live && gen == _gen
		_gen += 1
		_ready = False
		_found = False
		_pumping = False
		_pumpAgain = False
	EndIf
	_probes = 0
	_told = False
	_waitForReset = listened
	_ensureArrays()
	RegisterForModEvent("iWantWidgetsReset", "OniWantWidgetsReset")
	RegisterForModEvent("iWantWidgetsPingResponse", "OniWantWidgetsPingResponse")
	_listens = True
	_registerKeys()
	If _found
		Return
	EndIf
	; No ping from here (until 4.0.7 there was one). iWant Widgets 1.35 answers
	; a ping at once, before its stage of this load is up, and its load calls
	; do not wait for the stage either (SkyUI's Ready stays True after the
	; first start): a widget call sent then is lost and its caller waits five
	; minutes for the answer, with no icons. The reset event is sent when the
	; stage is up, so it starts the session; the probe is for a load in which
	; it went out before this script had registered for it.
	RegisterForSingleUpdate(10.0)
EndFunction

; iWant Widgets' quest, under every name its installer gives the plugin: the
; ESL, the same as an ESP (its "Alternate" option), the LE one. Until 4.0.4 only
; the ESL was looked for, and an ESP with scripts that answer no ping (before
; 1.35, or iWant Widgets NG up to 1.2.8) was missed for the whole session when
; its reset event came before this script had registered for it.
iWant_Widgets Function _findWidgets()
	String[] files = new String[3]
	files[0] = "iWant Widgets.esl"
	files[1] = "iWant Widgets.esp"
	files[2] = "iWant Widgets LE.esp"
	Int i = 0
	While i < files.Length
		If i == 0 || Game.IsPluginInstalled(files[i])
			iWant_Widgets w = Game.GetFormFromFile(0x000800, files[i]) As iWant_Widgets
			If w
				Return w
			EndIf
		EndIf
		i += 1
	EndWhile
	Return None
EndFunction

; Why there are no icons, on the screen: once per load, and not to a player who
; has the mod switched off.
Function _tell(String reason)
	If _told || !config || !config.wantsBars()
		Return
	EndIf
	_told = True
	Notification("No icons: " + reason)
EndFunction

; The probe behind the reset event: iWant Widgets 1.35 answers a ping, and any
; edition can be found by form. Ends when the widgets are found, or after
; three minutes without them (not installed); the next load tries again.
; It never starts a session over: only iWant's reset empties the stage, and a
; second start without one leaves the first one's widgets on screen for good.
Event OnUpdate()
	If _found
		Return
	EndIf
	_probes += 1
	If isReady()
		_found = True
		Return
	EndIf
	If _waitForReset && _probes < RESET_WAIT_PROBES
		; the reset event of this load is still to come: looking for iWant
		; Widgets now would start the session before its stage is up
		RegisterForSingleUpdate(10.0)
		Return
	EndIf
	iWant_Widgets w = _findWidgets()
	If _found
		; it announced itself during the search
		Return
	EndIf
	If w
		_found = True
		iWidgets = w
		WriteLog("Bars: iWant Widgets found by form")
		_startSession()
		Return
	EndIf
	If _probes < 18
		SendModEvent("iWantWidgetsPing", "SLWidgetsBars", 1.0)
		RegisterForSingleUpdate(10.0)
	Else
		WriteLog("Bars: iWant Widgets not found, giving up until the next load", 2)
		_tell("iWant Widgets was not found")
	EndIf
EndEvent

Event OniWantWidgetsPingResponse(String eventName, String strArg, Float numArg, Form sender)
	If strArg != "SLWidgetsBars" || _found
		Return
	EndIf
	; as in the probe: a session that is up is not started over
	Bool up = isReady()
	; _found once more, a session can have started during the call above
	If up || _found
		_found = True
		Return
	EndIf
	iWant_Widgets w = sender As iWant_Widgets
	If w
		_found = True
		iWidgets = w
		WriteLog("Bars: iWant Widgets answered the ping")
		_startSession()
	EndIf
EndEvent

; Sent on every load and whenever the widget stage is emptied: every id is
; gone, so the session starts over.
Event OniWantWidgetsReset(String eventName, String strArg, Float numArg, Form sender)
	iWant_Widgets w = sender As iWant_Widgets
	If w
		iWidgets = w
	EndIf
	If iWidgets
		_found = True
		_startSession()
	EndIf
EndEvent

Function _startSession()
	If !hasEngine()
		WriteLog("Bars: SLWidgetsMenu.dll is missing or too old, no icons", 2)
		_tell("SLWidgetsMenu.dll did not load, check SKSE")
		Return
	EndIf
	; in one go, before the next call out: gameLoad reads _gen and _found
	_gen += 1
	_found = True
	_ready = False
	_starting = True
	_pumping = False
	_pumpAgain = False
	_ensureArrays()
	slw_barcore.Reset(TOTAL_STATUS_BARS, ICONS_PER_STATUS_BAR, PLAYER_BARS)
	slw_barcore.SetSpacing(_spacing)
	slw_barcore.SetPins(_pins)
	Int bar = 0
	While bar < TOTAL_STATUS_BARS
		_pushBar(bar)
		bar += 1
	EndWhile
	_starting = False
	_ready = True
	WriteLog("Bars: ready")
	If config && config.widget_controller
		config.widget_controller.onBarsReady()
	EndIf
EndFunction

Function _ensureArrays()
	Int n = TOTAL_STATUS_BARS
	If _barX && _barX.Length == n
		Return
	EndIf
	If !_barX
		_barX = Utility.CreateIntArray(n, 1210)
		_barY = Utility.CreateIntArray(n, 650)
		_barType = Utility.CreateIntArray(n, 0)
		_barSize = Utility.CreateIntArray(n, 25)
		_barAutoTime = Utility.CreateIntArray(n, 30)
		_barKey = Utility.CreateIntArray(n, -1)
		_barAuto = Utility.CreateBoolArray(n, False)
		_barSkip = Utility.CreateBoolArray(n, True)
		_barToggle = Utility.CreateBoolArray(n, False)
		_barHold = Utility.CreateBoolArray(n, False)
		_barVisible = Utility.CreateBoolArray(n, True)
		; the player bars stack upward from the bottom right, as iWant's did
		Int i = 0
		While i < n
			_barY[i] = 650 - i * 37
			i += 1
		EndWhile
		Return
	EndIf
	; a later build with more bars
	_barX = Utility.ResizeIntArray(_barX, n, 1210)
	_barY = Utility.ResizeIntArray(_barY, n, 650)
	_barType = Utility.ResizeIntArray(_barType, n, 0)
	_barSize = Utility.ResizeIntArray(_barSize, n, 25)
	_barAutoTime = Utility.ResizeIntArray(_barAutoTime, n, 30)
	_barKey = Utility.ResizeIntArray(_barKey, n, -1)
	_barAuto = Utility.ResizeBoolArray(_barAuto, n, False)
	_barSkip = Utility.ResizeBoolArray(_barSkip, n, True)
	_barToggle = Utility.ResizeBoolArray(_barToggle, n, False)
	_barHold = Utility.ResizeBoolArray(_barHold, n, False)
	_barVisible = Utility.ResizeBoolArray(_barVisible, n, True)
EndFunction

Bool Function _validBar(Int bar)
	Return _barX && bar >= 0 && bar < _barX.Length
EndFunction

Function _pushBar(Int bar)
	Int flags = 0
	If _barAuto[bar]
		flags += 1
	EndIf
	If _barSkip[bar]
		flags += 2
	EndIf
	slw_barcore.SetBar(bar, _barX[bar], _barY[bar], _barType[bar], _barSize[bar], flags, _barAutoTime[bar])
	slw_barcore.SetBarVisible(bar, _barVisible[bar])
EndFunction

; ---------------------------------------------------------------------------
; The widget calls
; ---------------------------------------------------------------------------

; Applies what the engine owes the screen. One thread at a time, since two
; would apply their halves of the list out of order; a caller that finds the
; pump taken leaves a note and the pump goes round once more. The loop ends
; when the engine has nothing left and no note is waiting; a game load ends
; it through _gen.
Function pump()
	If _pumping
		_pumpAgain = True
		Return
	EndIf
	_pumping = True
	Int gen = _gen
	iWant_Widgets w = iWidgets
	Bool more = True
	While more
		Int[] ops = slw_barcore.TakeOps(100)
		If gen != _gen
			Return
		EndIf
		If !ops || ops.Length < 5
			If _pumpAgain
				_pumpAgain = False
			Else
				_pumping = False
				more = False
			EndIf
		ElseIf !w
			; no stage to draw on: the calls are dropped
			_pumpAgain = False
		Else
			Int n = ops.Length
			Int i = 0
			While i + 4 < n
				Int op = ops[i]
				Int id = ops[i + 1]
				If op == 1
					w.setPos(id, ops[i + 2], ops[i + 3])
				ElseIf op == 2
					w.setSize(id, ops[i + 2], ops[i + 3])
				ElseIf op == 3
					w.setRGB(id, ops[i + 2], ops[i + 3], ops[i + 4])
				ElseIf op == 4
					w.setTransparency(id, ops[i + 2])
				ElseIf op == 5
					w.doTransition(id, ops[i + 2], ops[i + 3], delay = ops[i + 4])
				ElseIf op == 6
					w.setVisible(id, ops[i + 2])
				ElseIf op == 7
					w.destroy(id)
				EndIf
				If gen != _gen
					Return
				EndIf
				i += 5
			EndWhile
		EndIf
	EndWhile
EndFunction

; ---------------------------------------------------------------------------
; Icons (iWant Status Bars' public API)
; ---------------------------------------------------------------------------

; -1 no room, -2 the name is loaded already, -3 the bars are not up
Int Function loadIcon(String sourceMod, String iconName, String[] stateNames, String[] files, Int[] r, Int[] g, Int[] b, Int[] a, Bool redraw = True)
	Return loadIconInBar(iconName, files, r, g, b, a, -1, -1)
EndFunction

; bar -1 = the icon's own place: where the player moved it, else the first
; player bar with a free seat. An NPC slot's icon names its two bars.
Int Function loadIconInBar(String iconName, String[] files, Int[] r, Int[] g, Int[] b, Int[] a, Int bar, Int altBar)
	If !isReady()
		Return -3
	EndIf
	Int gen = _gen
	Int id = slw_barcore.AddIcon(iconName, files, r, g, b, a, bar, altBar)
	If id < 0
		Return id
	EndIf
	Int n = files.Length
	If n > MAX_STATES_PER_ICON
		n = MAX_STATES_PER_ICON
	EndIf
	Int i = 0
	While i < n
		If files[i] != ""
			Int w = iWidgets.loadWidget(files[i])
			If gen != _gen
				; the stage was emptied meanwhile, and the engine with it
				Return -3
			EndIf
			slw_barcore.SetIconWidget(id, i, w)
		EndIf
		i += 1
	EndWhile
	slw_barcore.FinishIcon(id)
	pump()
	Return id
EndFunction

Function releaseIcon(String sourceMod, String name)
	If _ready && slw_barcore.RemoveIcon(name)
		pump()
	EndIf
EndFunction

Function setIconStatus(String sourceMod, String name, Int status)
	If _ready && slw_barcore.SetStatus(name, status)
		pump()
	EndIf
EndFunction

Int Function _getIconID(String sourceMod, String name)
	Return slw_barcore.FindIcon(name)
EndFunction

String Function _getIconLabel(Int icon)
	Return slw_barcore.GetIconName(icon)
EndFunction

Int Function _findBarOfIcon(Int icon)
	Return slw_barcore.GetIconInfo(icon, 0, 0)
EndFunction

Int Function _getIconSeat(Int icon)
	Return slw_barcore.GetIconInfo(icon, 1, 0)
EndFunction

Int Function _getIconStatus(Int icon)
	Return slw_barcore.GetIconInfo(icon, 2, 0)
EndFunction

Int Function _getIconWidget(Int icon, Int status)
	Return slw_barcore.GetIconInfo(icon, 3, status)
EndFunction

Int Function _getIconAlpha(Int icon, Int status)
	Return slw_barcore.GetIconInfo(icon, 4, status)
EndFunction

; ---------------------------------------------------------------------------
; Seats
; ---------------------------------------------------------------------------

Int Function _getBarIcon(Int bar, Int position)
	Return slw_barcore.GetSeat(bar, position)
EndFunction

Int Function _nextFreeBarPosition(Int bar)
	Return slw_barcore.NextFreeSeat(bar)
EndFunction

; Seats an icon; one already in that seat takes the mover's old seat. An icon
; leaves its old seat by itself, so clearing a seat (icon -1) is nothing to do.
Function _setBarIcon(Int bar, Int position, Int icon)
	If icon < 0
		Return
	EndIf
	If slw_barcore.MoveIcon(icon, bar, position)
		_pins = slw_barcore.GetPins()
	EndIf
EndFunction

; Where an icon belongs from now on, by name and loaded or not; bar -1 forgets
; it. The icon itself does not move until applyPins.
Function pinIcon(String iconName, Int bar, Int seat)
	; the pins of an empty engine are not the save's
	If isReady()
		slw_barcore.SetPin(iconName, bar, seat)
		_pins = slw_barcore.GetPins()
	EndIf
EndFunction

; The caller redraws (_drawAllBars).
Function applyPins()
	slw_barcore.ApplyPins()
EndFunction

; ---------------------------------------------------------------------------
; Bars
; ---------------------------------------------------------------------------

Function _drawAllBars()
	If _ready
		slw_barcore.Redraw()
		pump()
	EndIf
EndFunction

Function _drawBar(Int bar)
	_drawAllBars()
EndFunction

; The engine sizes a bar's icons itself when its size or shape changes.
Function _resizeBar(Int bar)
EndFunction

Function _resizeAllBars()
EndFunction

Function _setBarX(Int bar, Int x)
	If _validBar(bar)
		_barX[bar] = x
		_pushBar(bar)
	EndIf
EndFunction

Function _setBarY(Int bar, Int y)
	If _validBar(bar)
		_barY[bar] = y
		_pushBar(bar)
	EndIf
EndFunction

Function _setBarType(Int bar, Int type)
	If _validBar(bar)
		_barType[bar] = type
		_pushBar(bar)
	EndIf
EndFunction

Function _setBarIconSize(Int bar, Int size)
	If _validBar(bar)
		_barSize[bar] = size
		_pushBar(bar)
	EndIf
EndFunction

; one call for a bar set whole (the NPC cluster, a preset)
Function setBarLayout(Int bar, Int x, Int y, Int type, Int size)
	If _validBar(bar)
		_barX[bar] = x
		_barY[bar] = y
		_barType[bar] = type
		_barSize[bar] = size
		_pushBar(bar)
	EndIf
EndFunction

Int Function _getBarX(Int bar)
	If _validBar(bar)
		Return _barX[bar]
	EndIf
	Return 0
EndFunction

Int Function _getBarY(Int bar)
	If _validBar(bar)
		Return _barY[bar]
	EndIf
	Return 0
EndFunction

Int Function _getBarType(Int bar)
	If _validBar(bar)
		Return _barType[bar]
	EndIf
	Return 0
EndFunction

Int Function _getBarIconSize(Int bar)
	If _validBar(bar)
		Return _barSize[bar]
	EndIf
	Return 25
EndFunction

; Auto-hide: the bar's icons come up on a change and fade after the time.
Function _setBarShowOnChange(Int bar, Bool s)
	If _validBar(bar)
		_barAuto[bar] = s
		_pushBar(bar)
	EndIf
EndFunction

Bool Function _getBarShowOnChange(Int bar)
	Return _validBar(bar) && _barAuto[bar]
EndFunction

Function _setBarAutoHideTime(Int bar, Int t)
	If _validBar(bar)
		_barAutoTime[bar] = t
		_pushBar(bar)
	EndIf
EndFunction

Int Function _getBarAutoHideTime(Int bar)
	If _validBar(bar)
		Return _barAutoTime[bar]
	EndIf
	Return 30
EndFunction

; Skip hidden icons: one at alpha 0 leaves no gap.
Function _setBarHideOnAlpha0(Int bar, Bool s)
	If _validBar(bar)
		_barSkip[bar] = s
		_pushBar(bar)
	EndIf
EndFunction

Bool Function _getBarHideOnAlpha0(Int bar)
	Return _validBar(bar) && _barSkip[bar]
EndFunction

Bool Function getBarVisible(Int bar)
	Return !_validBar(bar) || _barVisible[bar]
EndFunction

Float Function getBarLastChangeTime(Int bar)
	Return slw_barcore.GetBarLastChange(bar)
EndFunction

Int Function getSpacing()
	Return _spacing
EndFunction

Function setSpacing(Int percent)
	_spacing = percent
	slw_barcore.SetSpacing(percent)
EndFunction

; ---------------------------------------------------------------------------
; Bar hotkeys: press to toggle the bar, or hold to show it
; ---------------------------------------------------------------------------

Function _registerKeys()
	Int bar = 0
	While bar < _barKey.Length
		If _barKey[bar] > 0
			RegisterForKey(_barKey[bar])
		EndIf
		bar += 1
	EndWhile
EndFunction

Int Function _getBarHotkey(Int bar)
	If _validBar(bar)
		Return _barKey[bar]
	EndIf
	Return -1
EndFunction

; mode 0 = no hotkey use, 1 = press to toggle, 2 = hold to show
Int Function getBarKeyMode(Int bar)
	If !_validBar(bar)
		Return 0
	EndIf
	If _barToggle[bar]
		Return 1
	ElseIf _barHold[bar]
		Return 2
	EndIf
	Return 0
EndFunction

Function setBarHotkey(Int bar, Int hotkey, Int mode)
	If !_validBar(bar)
		Return
	EndIf
	Int old = _barKey[bar]
	_barKey[bar] = hotkey
	_barToggle[bar] = (mode == 1)
	_barHold[bar] = (mode == 2)
	; a bar hidden by its key must not stay hidden once the key is gone
	Bool visible = !(mode == 2 && hotkey > 0)
	_barVisible[bar] = visible
	If old > 0 && old != hotkey && !_keyInUse(old)
		UnregisterForKey(old)
	EndIf
	If hotkey > 0
		RegisterForKey(hotkey)
	EndIf
	If _ready
		slw_barcore.SetBarVisible(bar, visible)
		pump()
	EndIf
EndFunction

Bool Function _keyInUse(Int keyCode)
	Int bar = 0
	While bar < _barKey.Length
		If _barKey[bar] == keyCode
			Return True
		EndIf
		bar += 1
	EndWhile
	Return False
EndFunction

Function _keyChange(Int keyCode, Bool down)
	If !_barKey || (down && Utility.IsInMenuMode())
		Return
	EndIf
	Bool changed = False
	Int bar = 0
	While bar < _barKey.Length
		If _barKey[bar] == keyCode
			Bool was = _barVisible[bar]
			If _barHold[bar]
				_barVisible[bar] = down
			ElseIf _barToggle[bar] && down
				_barVisible[bar] = !was
			EndIf
			If _barVisible[bar] != was
				changed = True
				If _ready
					slw_barcore.SetBarVisible(bar, _barVisible[bar])
				EndIf
			EndIf
		EndIf
		bar += 1
	EndWhile
	If changed && _ready
		pump()
	EndIf
EndFunction

Event OnKeyDown(Int keyCode)
	_keyChange(keyCode, True)
EndEvent

Event OnKeyUp(Int keyCode, Float holdTime)
	_keyChange(keyCode, False)
EndEvent
