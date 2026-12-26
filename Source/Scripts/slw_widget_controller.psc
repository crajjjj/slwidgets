Scriptname slw_widget_controller Extends Quest
import slw_util
import slw_log
slw_bars property iBars auto hidden
slw_config Property config Auto
Actor Property PlayerRef Auto

Bool property controller_initialised = False auto hidden

; Per-slot fine-tune offsets added on top of the auto-computed offset.
; Auto offset is derived from iWant's bar shape + icon size so the label
; always sits a sensible distance above the bar regardless of user changes
; in iWant's MCM. Final label position is:
;   (barX + autoOffsetX(bar) + userOffsetX, barY + autoOffsetY(bar) + userOffsetY)
Int Property npc1_labelOffsetX = 0 Auto Hidden
Int Property npc1_labelOffsetY = 0 Auto Hidden
Int Property npc2_labelOffsetX = 0 Auto Hidden
Int Property npc2_labelOffsetY = 0 Auto Hidden
Int Property npc3_labelOffsetX = 0 Auto Hidden
Int Property npc3_labelOffsetY = 0 Auto Hidden
; 4.0.0: slots 4-8, indexed by slot (the properties above stay for 1-3)
Int[] _labelOffX
Int[] _labelOffY

Function _ensureLabelOffsets()
	If !_labelOffX || _labelOffX.Length < 9
		_labelOffX = Utility.CreateIntArray(9, 0)
		_labelOffY = Utility.CreateIntArray(9, 0)
	EndIf
EndFunction

; Each NPC slot gets two iWant bars (20 positions — fits ~17-icon worst case).
; Player keeps bars 0..3 (40 positions). NPC1=4,5  NPC2=6,7  NPC3=8,9.
Int NPC_BARS_PER_SLOT = 2

; Anchor for the NPC bar group. (npcGroupX, npcGroupY) is the position of
; NPC1's primary bar: slot 1 sits at the bottom of the cluster and additional
; slots stack upward. If only NPC1 is assigned, the cluster is just one bar at
; the anchor, no visible empty space below it. Slots that would leave the
; stage at the top start another column (_placeNpcSlot).
; iWant uses a fixed 1280x720 Flash stage that Skyrim scales to any monitor
; resolution. Defaults match iWant's bottom-right anchor pattern.
Int Property npcGroupX = 1100 Auto Hidden
Int Property npcGroupY = 600 Auto Hidden

; Global label style (applies to all 3 NPC name labels). Font and size are
; baked in at creation by iWant.loadText — changing them requires destroying
; and recreating the widget (handled by refreshAllNpcLabels). Color can be
; applied to an existing widget via setRGB.
String Property npcLabelFont = "$EverywhereFont" Auto Hidden
Int Property npcLabelSize = 24 Auto Hidden
Int Property npcLabelR = 255 Auto Hidden
Int Property npcLabelG = 255 Auto Hidden
Int Property npcLabelB = 255 Auto Hidden

; Vertical spacing between primary/secondary bars within one NPC.
Int NPC_BAR_VSPACING = 40
; Stride between NPCs in the cluster (distance from one NPC's primary bar to
; the next NPC's primary bar). Default 105 = comfortable clearance with the
; default 40px intra-NPC spacing. User-tunable from MCM for cluster
; compactness; going below ~80 risks labels overlapping the previous NPC's
; secondary bar.
Int Property npcVerticalSpacing = 105 Auto Hidden
Int NPC_DEFAULT_ICON_SIZE = 18
Int NPC_DEFAULT_SHAPE = 0  ; line-left — icons grow leftward from the X anchor
                           ; so the bottom-right cluster fits on stage when X is
                           ; near the right edge (1279). Line-right would push
                           ; icons off-screen.

; iWant bar shape codes: 0=line-left, 1=line-right, 2=line-up, 3=line-down,
; 4=circle, 5=orbit, 6=lower half-circle, 7=upper half-circle.

; Per-slot "was the NPC present last OnUpdate tick?" — script-level, doesn't
; survive saves (which is fine: _restoreNpcLabelsAndIcons re-seeds it).
; Used to detect cell load/unload transitions so OnUpdate can refresh the
; label text once (adding/removing the "(away)" suffix) instead of every tick.
Bool[] _slot_present_prv

Function _ensurePresentPrv()
	If !_slot_present_prv || _slot_present_prv.Length < getSlotCount()
		_slot_present_prv = Utility.CreateBoolArray(getSlotCount(), False)
	EndIf
EndFunction

; Primary bar for the slot (where the label anchors). 1→4, 2→6, 3→8.
Int Function _getBarForSlot(Int slot)
	If slot <= 0
		Return 0
	EndIf
	Return slot * NPC_BARS_PER_SLOT + 2
EndFunction

; Secondary overflow bar. 1→5, 2→7, 3→9.
Int Function _getSecondaryBarForSlot(Int slot)
	If slot <= 0
		Return -1
	EndIf
	Return _getBarForSlot(slot) + 1
EndFunction

Function setNpcGroupPos(Int x, Int y)
	npcGroupX = x
	npcGroupY = y
EndFunction

; The highest place of a primary bar: its label sits 28 above it
Int Property NPC_TOP_Y = 40 AutoReadOnly Hidden

; How many slots stand above each other before the stage ends
Int Function _npcRowsPerColumn()
	Int slots = getNpcSlotCount()
	If npcGroupY <= NPC_TOP_Y || npcVerticalSpacing < 1
		Return 1
	EndIf
	Int rows = (npcGroupY - NPC_TOP_Y) / npcVerticalSpacing + 1
	If rows > slots
		rows = slots
	EndIf
	Return rows
EndFunction

; Puts a slot's two bars in their place in the cluster. With the default
; anchor and spacing six slots fit above each other; the rest go into a
; second column, to the left, the way the icons grow, or to the right when
; the anchor is too close to the left edge for that.
Function _placeNpcSlot(Int slot)
	Int rows = _npcRowsPerColumn()
	Int column = (slot - 1) / rows
	Int x = npcGroupX
	Int y = npcGroupY - ((slot - 1) % rows) * npcVerticalSpacing
	If column > 0
		Int columns = (getNpcSlotCount() + rows - 1) / rows
		; a full bar and a gap
		Int width = iBars.ICONS_PER_STATUS_BAR * NPC_DEFAULT_ICON_SIZE * iBars.getSpacing() / 100 + 20
		If npcGroupX - columns * width < 0 && npcGroupX + (columns - 1) * width <= 1279
			x += column * width
		Else
			x -= column * width
		EndIf
	EndIf
	iBars.setBarLayout(_getBarForSlot(slot), x, y, NPC_DEFAULT_SHAPE, NPC_DEFAULT_ICON_SIZE)
	iBars.setBarLayout(_getSecondaryBarForSlot(slot), x, y + NPC_BAR_VSPACING, NPC_DEFAULT_SHAPE, NPC_DEFAULT_ICON_SIZE)
EndFunction

Function setNpcVerticalSpacing(Int v)
	npcVerticalSpacing = v
	_layoutNpcBars()
EndFunction

; Auto-computed label offsets derived from iWant's bar shape + icon size.
; Shape codes: 0/1/2/3=lines, 4=circle, 5=orbit, 6/7=half-circles.
Int Function _autoLabelOffsetX(Int bar)
	If !iBars
		Return 0
	EndIf
	; Half-icon to the left of the anchor — visually centers a short name
	; on the first icon. Long names extend rightward; user can fine-tune.
	Return -iBars._getBarIconSize(bar) / 2
EndFunction

Int Function _autoLabelOffsetY(Int bar)
	If !iBars
		Return -40
	EndIf
	Int shape = iBars._getBarType(bar)
	Int s = iBars._getBarIconSize(bar)
	If shape <= 3
		; Line (left/right/up/down): place label one icon height above anchor.
		; For up-lines the anchor is at bar bottom; this puts the label inside
		; the line which is wrong, but uncommon enough to leave as a user-tunable.
		Return -(s + 10)
	ElseIf shape == 4 || shape == 5
		; Circle/orbit have radius = iconSize * 2 — label above the top of the ring.
		Return -(s * 2 + 15)
	ElseIf shape >= 6
		; Half-circle has radius = iconSize * 3.
		Return -(s * 3 + 15)
	EndIf
	Return -40
EndFunction

String EMPTY_STATE = "PLACEHOLDER"
String STATUS_BARS_EVENT_NAME = "iWantStatusBarsReady"

; 3.x: every placeholder ever made. Unused since 4.0.0, see _placeholders; kept
; for the saves that hold it.
int _emptyIconIndex = 0
int _checkPlugins = 0

bool Function isLoaded()
	return controller_initialised && iBars && iBars.isReady()
EndFunction

; The bars without their ready event: the script sits on quest 0x800 of
; iWant Status Bars.esp (ESL-flagged), the very object the event's sender is.
; Only the first-run poll uses it, for the case the event was processed before
; this script's OnInit registered for it, or its sender did not cast; the
; event stays the normal way in, since it also re-probes the API and restores
; the labels and icons. True when the bars are ready, however they came.
Bool Function adoptBarsIfReady()
	; 4.0.0: the bars are SL Widgets' own (slw_bars on the modules quest) and
	; call onBarsReady themselves; this covers a first-run poll that comes
	; before that call
	If !iBars
		iBars = config.getBars()
	EndIf
	Return isLoaded()
EndFunction

; Real seconds since iWant last said its bars are ready (the event, or the
; adoption above), for the first run's wait (slw_config.OnUpdate). 0 when
; not seen yet, or the stamp is from an earlier session (real time starts
; again near 0 with the game; iWant's event on the load stamps it anew).
Float _barsReadyAt = 0.0

Float Function secondsSinceBarsReady()
	Float now = Utility.GetCurrentRealTime()
	If _barsReadyAt <= 0.0 || now < _barsReadyAt
		Return 0.0
	EndIf
	Return now - _barsReadyAt
EndFunction

; True when iWant Status Bars exposes the 2.10 API (GetAPIVersion 4). The
; NPC-tracking layer needs getBarVisible and getBarLastChangeTime, and it
; needs 2.10's _findBarOfIcon fix: 2.09 and older return the wrong bar
; there, which would make reconciliation duplicate icons every tick. NPC
; slots stay disabled entirely when the probe fails. Player tracking works
; on any version.
Bool _iBarsApiProbed = False
Bool _iBarsApiOk = False

Bool Function hasBarsAPI()
	If !iBars
		; Nothing to probe: never report a capability from a stale save value.
		Return False
	EndIf
	; SL Widgets' own bars always have what the NPC layer needs
	Return True
EndFunction

; Assumed lifecycle: menu OnInit() -> OniWantStatusBarsReady......mcm enable -> setup() (Modules initialisation) -> UpdateIcons() -> ||controller_initialised|| -> UpdateIconStateStatus(in a loop)
Event OnInit()
	slw_log.InitLog()
	If !PlayerRef
		PlayerRef = Game.GetPlayer()
	EndIf
	controller_initialised = true
	; a new install has nothing in iWant Status Bars to carry over
	_iwantMigrated = True
	config.loadPreset(config.activePreset)
EndEvent

; iWant keeps an icon's per-stage colours from the call that registered it,
; and nothing re-registers the player's icons on a game load. A save that
; registered its icons with an older build therefore keeps the old colours
; (and lacks icons that build did not have) until a widget reload. This does
; that reload once per ICONS_VERSION: bump it when the registered icons or
; their default colours change. 30001 = 3.0.1 (the Default preset at full
; alpha; also brings 3.0.0's 13 new icons to saves upgraded from 2.3.0).
; 30400 = 3.4.0 (palette A, ice blue to magenta, and the hair glyphs).
; 30401 = 3.4.1 (the Blood and Wounds icons, which the hygiene module loads
; only on a widget reload). A read-only property, not a variable: a variable
; added to a script an existing save holds could come up 0 there.
Int Property ICONS_VERSION = 30401 AutoReadOnly Hidden
Int _iconsVersion = 0

Function _reloadIconsOnce()
	If _iconsVersion >= ICONS_VERSION
		Return
	EndIf
	If !iBars || !iBars.isReady()
		; not claimed: the next iWant-ready event tries again
		Return
	EndIf
	; claimed first: a second iWant-ready event during the reload must not
	; start another
	_iconsVersion = ICONS_VERSION
	If config.slw_stopped
		; nothing registered; enabling the mod loads every icon fresh
		Return
	EndIf
	WriteLog("WidgetController: icons registered by an older build, reloading them once")
	reloadWidgets()
EndFunction

; iWant Status Bars' ready event, the way in until 4.0.0. Kept as a handler a
; save may still have registered; it does nothing.
Event OniWantStatusBarsReady(String eventName, String strArg, Float numArg, Form sender)
EndEvent

; slw_bars calls this at the start of every session (a game load, a reset of
; iWant Widgets): the widget stage is empty and so is the bar engine, so
; every icon, label and meter is made again. iWant Widgets can announce
; itself twice in a row on a load; each call waits a moment and only the
; newest one asks for the build. The build itself is the update pass's
; (_buildSession): done here it would reset the modules under a running pass.
Int _barsReadySeq = 0
; Owed by onBarsReady, served first thing in _updatePass. Not one of the
; requests startUpdates drops: the session can start before it on a load.
Bool _sessionOwed = False
; False only in a save from before 4.0.0 (OnInit sets it on a new install)
Bool _iwantMigrated = False

Function onBarsReady()
	_barsReadySeq += 1
	Int seq = _barsReadySeq
	_barsReadyAt = Utility.GetCurrentRealTime()
	iBars = config.getBars()
	; The meter and label widgets of the last session are gone. Forgotten now
	; and not at the build, so one made in between is kept, not orphaned.
	_forgetMeters()
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		config.setNpcLabelId(slot, -1)
		slot += 1
	EndWhile
	Utility.Wait(1.0)
	If seq != _barsReadySeq || !iBars || !iBars.isReady()
		Return
	EndIf
	WriteLog("WidgetController: bars ready")
	_iconsVersion = ICONS_VERSION
	_sessionOwed = True
	If config.slw_stopped
		; no pass runs, and none can collide
		_buildSession()
	Else
		_refreshSoon(0.1)
	EndIf
	config.autoEnableWhenSettled()
	; With the mod off no pass comes to do the move from iWant, and the
	; Positions page would show, and let the player edit, bars the move changes
	; once the mod is on. Ends with the move, the mod switched on (the pass
	; takes over), a newer session, or after a minute.
	Int tries = 0
	While tries < 60 && !_iwantMigrated && config.slw_stopped && seq == _barsReadySeq
		_migrateFromIWant()
		Utility.Wait(1.0)
		tries += 1
	EndWhile
EndFunction

; Fills a new session of the bars. In the update pass, or with the mod off.
Function _buildSession()
	; first: a session that starts during the build owes one of its own
	_sessionOwed = False
	config.loadPreset(config.activePreset)
	_pushNpcBarLayout()
	If config.slw_stopped
		Return
	EndIf
	; a full reload covers these
	_recheckOwed = False
	_reloadOwed = False
	_togglePassOwed = False
	; The modules' "icon is loaded" flags and last stages are in the save,
	; and the engine is empty: start them over, as Reset modules does, so
	; the reload registers everything.
	config.moduleReset()
	config.moduleSetup()
	reloadWidgets()
EndFunction

; A save from before 4.0.0 had its icons and bar layout in iWant Status Bars.
; While that mod is still installed, the player bars' layout is copied over
; and this mod's icons are taken out of it, once; without it there is nothing
; to copy and the bars start at their defaults (a settings preset carries the
; layout too). iWant restores its icons for a while after a load, so a pass
; that finds it busy tries again on the next one. It can also run two resets
; side by side and call itself ready when the first is done (see
; slw_config.AUTO_ENABLE_SETTLE_S); an icon released under the second would
; get a new widget that nothing removes. So it has to have been ready for
; IWANT_SETTLE_S. _updatePass calls this, and onBarsReady while the mod is off.
Float Property IWANT_SETTLE_S = 5.0 AutoReadOnly Hidden
; real time of the pass that first found iWant ready, 0 = not yet this session
Float _iwantReadySince = 0.0

; What the player set in the bars before the move was done, which then leaves
; it alone: 0-3 a player bar, 4 the icon spacing, 5 the icons' places.
Bool[] _layoutEdited

Bool[] Function _getLayoutEdited()
	If !_layoutEdited
		_layoutEdited = new Bool[6]
	EndIf
	Return _layoutEdited
EndFunction

Function markLayoutEdited(Int what)
	Bool[] edited = _getLayoutEdited()
	edited[what] = True
EndFunction

Function _migrateFromIWant()
	If _iwantMigrated
		Return
	EndIf
	If !Game.IsPluginInstalled("iWant Status Bars.esp")
		_iwantMigrated = True
		Return
	EndIf
	If !slw_interface_iwantbars.isReady()
		_iwantReadySince = 0.0
		Return
	EndIf
	Float now = Utility.GetCurrentRealTime()
	If _iwantReadySince <= 0.0
		_iwantReadySince = now
	EndIf
	Float left = _iwantReadySince + IWANT_SETTLE_S - now
	If left > 0.0
		_refreshSoon(left)
		Return
	EndIf
	; claimed before the calls out: the pass and the wait in onBarsReady can
	; both get here when the mod is switched on meanwhile
	_iwantMigrated = True
	If !slw_interface_iwantbars.migrate(Self, _getLayoutEdited())
		_iwantMigrated = False
	Else
		WriteLog("WidgetController: layout and icons moved over from iWant Status Bars")
		; the width of the NPC columns follows the spacing that came over; the
		; pass moves the labels along
		_pushNpcBarLayout()
		iBars._drawAllBars()
		; an auto-hide bar starts its count when its icons are loaded, and
		; these were loaded before the option came over
		Int bar = 0
		While bar < 4
			If iBars._getBarShowOnChange(bar)
				_reloadOwed = True
			EndIf
			bar += 1
		EndWhile
		If _reloadOwed
			_refreshSoon(REFRESH_SOON)
		EndIf
	EndIf
EndFunction

;on game reload
;on enable mod button click
;on load settings
Function startUpdates()
	;Notification("WidgetController: moduleSetup")
	;just in case
	UnregisterForUpdate()
	UnregisterForModEvent(STATUS_BARS_EVENT_NAME)
	; Runs on every game load. The pass bookkeeping is real time from the last
	; session, which restarts near 0 with the game: a stamp left from there
	; would hold a refresh off for as long as that session ran. (Mod event
	; registrations do survive a load, SKSE keeps them in its co-save; they are
	; made again for the ones a newer build added.) A pass the save carried
	; over (Papyrus resumes saved stacks) sees _passGen move and leaves the
	; loop alone.
	_registerRefreshEvents()
	; requests from the SKSE menu are per session: one the save carried over is stale
	_presetOwed = ""
	_presetSaveOwed = ""
	_reloadOwed = False
	_recheckOwed = False
	_labelsOwed = False
	_iwantReadySince = 0.0
	If !iBars || !iBars.isReady()
		; no session in this load yet, so a build still owed is the last one's
		_sessionOwed = False
	EndIf
	_passGen += 1
	_passRunning = False
	_lastPassEnd = 0.0
	_refreshAt = 0.0
	RegisterForSingleUpdate(3)
EndFunction

Function stopUpdates()
	UnregisterForUpdate()
	UnregisterForModEvent(STATUS_BARS_EVENT_NAME)
	_unregisterRefreshEvents()
	_hideAllNpcLabels()
	_stopMeters()
EndFunction

Function _hideAllNpcLabels()
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		_hideNpcLabel(slot)
		slot += 1
	EndWhile
EndFunction

; ---------------------------------------------------------------------------
; Event-driven refresh
; ---------------------------------------------------------------------------
; The loop polls every updateInterval seconds. These mod events pull the next
; pass forward, so a value that just changed reaches the icons and meters in
; a second or two; polling stays the fallback for everything no event covers.
; - fhu.playerCumUpdate (Fill Her Up, player only): sent after a pool's new
;   amount is stored, on every fill, absorption and leak.
; - Apropos2WearTearChanged (Apropos2 SE 1.0020+): sent from the actor on
;   every wear and tear stage change.
; - sla_UpdateComplete (SLA NG): the end of a scan cycle.
; - slaUpdateExposure / slaSetArousalEffect / slaModArousalEffect /
;   slaOrgasm, and SexLabOrgasm: requests that SLA applies in its own
;   handler, so the pass waits a moment for it to land.
; A handler of a ModEvent.Create event must take exactly the arguments the
; sender pushes, or the VM never calls it: the signatures below copy SLA's
; and FHU's own.

; seconds from an event to its pass
Float REFRESH_SOON = 0.2
Float REFRESH_AFTER_SLA = 1.5
; Shortest idle time between the end of a pass and the next pass an event
; asks for, so a burst (FHU leaking, a vibrating device) cannot run passes
; back to back however long a pass takes.
Float REFRESH_MIN_GAP = 1.0
; real time of the pass an event asked for and no pass has served yet,
; 0 = none owed
Float _refreshAt = 0.0
; real time the last pass ended
Float _lastPassEnd = 0.0
Bool _passRunning = False
; bumped on every game load, see startUpdates
Int _passGen = 0

Function _registerRefreshEvents()
	RegisterForModEvent("fhu.playerCumUpdate", "OnFhuPlayerCumUpdate")
	RegisterForModEvent("Apropos2WearTearChanged", "OnApropos2WearTearChanged")
	RegisterForModEvent("sla_UpdateComplete", "OnSlaUpdateComplete")
	RegisterForModEvent("slaUpdateExposure", "OnSlaUpdateExposure")
	RegisterForModEvent("slaSetArousalEffect", "OnSlaSetArousalEffect")
	RegisterForModEvent("slaModArousalEffect", "OnSlaModArousalEffect")
	RegisterForModEvent("slaOrgasm", "OnSlaOrgasm")
	RegisterForModEvent("SexLabOrgasm", "OnSexLabOrgasm")
	; a registration a save from before 4.0.0 carries
	UnregisterForModEvent("iWantStatusBarsIconStatusChange")
EndFunction

Function _unregisterRefreshEvents()
	UnregisterForModEvent("fhu.playerCumUpdate")
	UnregisterForModEvent("Apropos2WearTearChanged")
	UnregisterForModEvent("sla_UpdateComplete")
	UnregisterForModEvent("slaUpdateExposure")
	UnregisterForModEvent("slaSetArousalEffect")
	UnregisterForModEvent("slaModArousalEffect")
	UnregisterForModEvent("slaOrgasm")
	UnregisterForModEvent("SexLabOrgasm")
	UnregisterForModEvent("iWantStatusBarsIconStatusChange")
EndFunction

Event OnFhuPlayerCumUpdate(Float current, Bool isAnal)
	_refreshSoon(REFRESH_SOON)
EndEvent

Event OnApropos2WearTearChanged(String eventName, String bodyPart, Float stage, Form sender)
	If _isShown(sender as Actor)
		_refreshSoon(REFRESH_SOON)
	EndIf
EndEvent

Event OnSlaUpdateComplete(String eventName, String strArg, Float numArg, Form sender)
	_refreshSoon(REFRESH_SOON)
EndEvent

Event OnSlaUpdateExposure(Form actorForm, Float exposureValue)
	If _isShown(actorForm as Actor)
		_refreshSoon(REFRESH_AFTER_SLA)
	EndIf
EndEvent

Event OnSlaSetArousalEffect(Form whoF, String effectId, Float initialValue, Int functionId, Float param, Float limit)
	If _isShown(whoF as Actor)
		_refreshSoon(REFRESH_AFTER_SLA)
	EndIf
EndEvent

Event OnSlaModArousalEffect(Form whoF, String effectId, Float modifier, Float limit)
	If _isShown(whoF as Actor)
		_refreshSoon(REFRESH_AFTER_SLA)
	EndIf
EndEvent

Event OnSlaOrgasm(Form whoF, Float enjoyment)
	If _isShown(whoF as Actor)
		_refreshSoon(REFRESH_AFTER_SLA)
	EndIf
EndEvent

Event OnSexLabOrgasm(Form who, Int enjoyment, Int orgasms)
	If _isShown(who as Actor)
		_refreshSoon(REFRESH_AFTER_SLA)
	EndIf
EndEvent

; iWant's own event, sent on every stage change of an icon in a bar, after
; its draw of the bars. That draw gives a seat only to a widget with an
; alpha, and the new stage gets its fade-in after the draw, so a stage shown
; before (faded to 0 when it left) comes up where it last sat, on top of the
; neighbour that closed up into its seat. For this mod's icons the base
; module raises the stage first (slw_base_module.setIconStatus); any other
; mod's icon, and iWant's own _resetIconVisibility, still come up that way.
; One more draw a moment after the last change of a burst seats them: by
; then the fade-in has begun under Flash (one second), and Prisma set the
; alpha at once. Every change starts a wait; only the newest one draws. A
; property, not a variable: one added to a script a save holds can come up 0.
Float Property REDRAW_AFTER_CHANGE = 0.3 AutoReadOnly Hidden
Int _redrawSeq = 0

; 4.0.0: nothing to do. The engine seats a stage before it fades it in, so
; the late draw is not needed, and iWant Status Bars' icons are not ours.
Event OniWantIconStatusChange(String eventName, String strArg, Float numArg, Form sender)
EndEvent

; The player or an actor in an NPC slot: anyone else's change shows nowhere.
Bool Function _isShown(Actor a)
	Return a && (a == PlayerRef || config.findNpcSlot(a) > 0)
EndFunction

; Asks for a pass delay seconds from now, but no sooner than REFRESH_MIN_GAP
; after the last pass ended. Registering a single update replaces the pending
; one, so the loop's own next tick moves with it.
Function _refreshSoon(Float delay)
	If config.slw_stopped
		Return
	EndIf
	Float now = Utility.GetCurrentRealTime()
	Float at = now + delay
	If at < _lastPassEnd + REFRESH_MIN_GAP
		at = _lastPassEnd + REFRESH_MIN_GAP
	EndIf
	; a refresh already owed at or before then covers this one
	If _refreshAt > 0.0 && _refreshAt <= at
		Return
	EndIf
	_refreshAt = at
	; a running pass schedules what it owes as it ends
	If !_passRunning
		RegisterForSingleUpdate(at - now)
	EndIf
EndFunction

; After a pass: the normal tick, or an owed refresh. One whose time has
; already gone by (asked for while the pass ran, after it had read that
; value) is still owed, REFRESH_MIN_GAP from now.
Function _scheduleNextTick()
	Float wait = config.updateInterval as Float
	If _refreshAt > 0.0
		Float owed = _refreshAt - Utility.GetCurrentRealTime()
		If owed < REFRESH_MIN_GAP
			owed = REFRESH_MIN_GAP
		EndIf
		If owed < wait
			wait = owed
		EndIf
	EndIf
	RegisterForSingleUpdate(wait)
EndFunction

;Main update function
Event OnUpdate()
	; One pass at a time, claimed before the first external call: that call
	; lets other threads in, and an event arriving then has to see the pass as
	; running, or the end of this pass would overwrite the refresh it asks for.
	If _passRunning
		; a tick pulled forward while a pass runs: that pass owes one more
		If _refreshAt <= 0.0
			_refreshAt = Utility.GetCurrentRealTime()
		EndIf
		Return
	EndIf
	_passRunning = True
	Int gen = _passGen
	; An owed refresh that is due now is what this pass serves. A later one
	; (an SLA request still landing) stays owed for the end of the pass.
	If _refreshAt <= Utility.GetCurrentRealTime() + 0.1
		_refreshAt = 0.0
	EndIf
	If config.slw_stopped
		_passRunning = False
		Return
	EndIf
	_updatePass()
	If gen != _passGen
		; a game load came in the middle, startUpdates owns the loop now
		Return
	EndIf
	_passRunning = False
	_lastPassEnd = Utility.GetCurrentRealTime()
	_scheduleNextTick()
EndEvent

Function _updatePass()
	; A new session of the bars, before anything that works on icons. Stays
	; owed while the bars are down.
	If _sessionOwed && iBars && iBars.isReady()
		_buildSession()
	EndIf
	; Presets asked for on the SKSE menu, before the iWant check: a load stores
	; its values with iWant down too, as the MCM's does. A load that worked
	; reloaded every icon, which covers a toggle pass owed before it.
	If _presetOwed != ""
		String presetName = _presetOwed
		_presetOwed = ""
		If config.applySettingsPreset(presetName)
			_togglePassOwed = False
		EndIf
	EndIf
	If _presetSaveOwed != ""
		String saveName = _presetSaveOwed
		_presetSaveOwed = ""
		config.savePresetAs(saveName)
	EndIf
	If _recheckOwed
		_recheckOwed = False
		config.moduleReset()
		config.moduleSetup()
	EndIf
	If _reloadOwed
		_reloadOwed = False
		; reloads every icon: a toggle pass owed before it is covered
		_togglePassOwed = False
		reloadWidgets()
	EndIf
	if !iBars || !iBars.isReady()
		return
	endif
	If !PlayerRef
		PlayerRef = Game.GetPlayer()
	EndIf
	If _npcReleaseOwed
		Int slot = 1
		While slot < _npcReleaseOwed.Length
			If _npcReleaseOwed[slot]
				_npcReleaseOwed[slot] = False
				releaseNpcSlot(slot)
				_togglePassOwed = True
			EndIf
			slot += 1
		EndWhile
	EndIf
	If _labelsOwed
		_labelsOwed = False
		refreshAllNpcLabelStyles()
	EndIf
	If _togglePassOwed
		_togglePassOwed = False
		toggleUpdateWidgets()
	EndIf
	_migrateFromIWant()
	; Slot 0 - player, always updates
	config.moduleWidgetStateUpdate(iBars, PlayerRef, 0)
	_updateMeters()
	; Status Bars older than 2.10: the NPC layer stays off, see
	; hasBarsAPI. Keep labels left over from an old save hidden.
	If !hasBarsAPI()
		_hideAllNpcLabels()
		Return
	EndIf
	; Slots 1..N_NPC — NPC targets; skip if unset or not currently loaded/alive.
	; Reconcile every tick — modules can register new icons during a status
	; update (pregnancy state change) and iWant auto-places them in bar 0;
	; reconciling here moves them into the slot's dedicated bar promptly.
	_ensurePresentPrv()
	Int slot = 1
	Int total = getSlotCount()
	Bool anyActive = False
	While slot < total
		Actor t = config.getNpcSlot(slot)
		If t
			anyActive = True
			Bool isNow = _isNpcPresent(t)
			Bool wasPrv = _slot_present_prv[slot]
			If isNow
				config.moduleWidgetStateUpdate(iBars, t, slot)
			EndIf
			; Absent NPCs: icons stay frozen at their last-known state. The
			; "(away)" label suffix added by _ensureNpcLabel signals that the
			; values are stale. Simplest behavior — no zero pass, no
			; release/reload churn, cluster shape stays constant.
			; Label: rewrite (adds/removes "(away)" suffix) on every presence
			; transition or when the widget was destroyed (e.g. by font/size
			; change while absent); otherwise the cheap visibility-only path.
			If config.getNpcLabelId(slot) < 0 || isNow != wasPrv
				_ensureNpcLabel(slot, t)
			Else
				_showNpcLabel(slot)
			EndIf
			_repositionNpcLabel(slot)
			_applyBarVisibilityToLabel(slot)
			_slot_present_prv[slot] = isNow
		EndIf
		slot += 1
	EndWhile
EndFunction

; True when the actor exists, is loaded into 3D, alive, and not deleted —
; i.e. it makes sense to show their icons + name label on screen.
Bool Function _isNpcPresent(Actor a)
	Return a && a.Is3DLoaded() && !a.IsDead() && !a.IsDeleted()
EndFunction

;ON mcm updates
function reloadWidgets()
	If (!iBars || !iBars.isReady())
		WriteLog("iBars not ready. Reloading widgets failed", 2)
		Return
	endIf
	WriteLogAndPrintConsole("WidgetController: reloading widgets")
	_loadPlaceholders()
	config.moduleWidgetReload(iBars, PlayerRef, 0)
	_updateMeters()
	_ensurePresentPrv()
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		Actor t = config.getNpcSlot(slot)
		If t
			If !config.slw_stopped && hasBarsAPI()
				; Always reload — even for absent NPCs — so toggle changes
				; from MCM take effect for the slot's bars. _ensureNpcLabel
				; auto-suffixes "(away)" when the NPC isn't present.
				config.moduleWidgetReload(iBars, t, slot)
				_reconcileNpcBars(slot)
				_ensureNpcLabel(slot, t)
				_applyBarVisibilityToLabel(slot)
				_slot_present_prv[slot] = _isNpcPresent(t)
			Else
				; Mod stopped, or Status Bars older than 2.10: release the
				; slot's icons and tear down label. There, loaded NPC icons
				; would be
				; auto-placed into the player's bars with reconciliation
				; disabled (see hasBarsAPI), so leftovers in the
				; save are actively released here instead.
				config.moduleWidgetReload(iBars, None, slot)
				_destroyNpcLabel(slot)
				_slot_present_prv[slot] = False
			EndIf
		EndIf
		slot += 1
	EndWhile
	iBars._drawAllBars()
endFunction

function toggleUpdateWidgets()
	If (!iBars || !iBars.isReady())
		Return
	endIf
	config.moduleWidgetToggleUpdate(iBars, PlayerRef, 0)
	_updateMeters()
	; Below Status Bars 2.10 a toggle update would load NPC icons that can never
	; be reconciled into the slot's bars (see hasBarsAPI), so skip the NPC
	; loop; reloadWidgets releases any leftovers.
	If !hasBarsAPI()
		Return
	EndIf
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		Actor t = config.getNpcSlot(slot)
		If t
			config.moduleWidgetToggleUpdate(iBars, t, slot)
		EndIf
		slot += 1
	EndWhile
endFunction

; Called from slw_config when a hotkey-pick assigns a new NPC to a slot.
Function reloadNpcSlot(Int slot)
	If !iBars || !iBars.isReady() || config.slw_stopped || !hasBarsAPI()
		Return
	EndIf
	Actor t = config.getNpcSlot(slot)
	If !t
		Return
	EndIf
	_ensurePresentPrv()
	config.moduleWidgetReload(iBars, t, slot)
	_reconcileNpcBars(slot)
	iBars._drawAllBars()
	_ensureNpcLabel(slot, t)
	_applyBarVisibilityToLabel(slot)
	; Hotkey-pick targets the crosshair actor — always currently present.
	; Seed prv so OnUpdate doesn't see a spurious absent→present transition
	; on the next tick and double-reload.
	_slot_present_prv[slot] = True
EndFunction

; Called from slw_config when a slot is cleared. Modules see target=None and
; release their per-slot icons; the cleared slot is then skipped on OnUpdate.
; Destroys (not just hides) the label widget — setVisible(0) leaves the Flash
; widget alive and any later call to _showNpcLabel/_ensureNpcLabel can bring
; it back; destroy guarantees the slot is visually gone until reassigned.
Function releaseNpcSlot(Int slot)
	If !iBars || !iBars.isReady()
		Return
	EndIf
	_ensurePresentPrv()
	config.moduleWidgetReload(iBars, None, slot)
	_destroyNpcLabel(slot)
	_slot_present_prv[slot] = False
EndFunction

; Restore all NPC slots after a game load (Flash widgets don't survive saves).
Function _restoreNpcLabelsAndIcons()
	If !iBars || !iBars.isReady()
		Return
	EndIf
	_ensurePresentPrv()
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		; Flash widget IDs from a previous session are stale — reset.
		config.setNpcLabelId(slot, -1)
		Actor t = config.getNpcSlot(slot)
		If t && !config.slw_stopped && hasBarsAPI()
			; Always load icons — even for absent NPCs — so the slot's bars
			; show neutral state-0 icons (loadIcon defaults to status 0) and
			; the cluster keeps a consistent shape. _ensureNpcLabel adds the
			; "(away)" suffix when applicable.
			config.moduleWidgetReload(iBars, t, slot)
			_reconcileNpcBars(slot)
			_ensureNpcLabel(slot, t)
			_applyBarVisibilityToLabel(slot)
			_slot_present_prv[slot] = _isNpcPresent(t)
		EndIf
		slot += 1
	EndWhile
	iBars._drawAllBars()
EndFunction

Int Function getNpcLabelOffsetX(Int slot)
	If slot == 1
		Return npc1_labelOffsetX
	ElseIf slot == 2
		Return npc2_labelOffsetX
	ElseIf slot == 3
		Return npc3_labelOffsetX
	ElseIf slot >= 4 && slot <= 8
		_ensureLabelOffsets()
		Return _labelOffX[slot]
	EndIf
	Return 0
EndFunction

Int Function getNpcLabelOffsetY(Int slot)
	If slot == 1
		Return npc1_labelOffsetY
	ElseIf slot == 2
		Return npc2_labelOffsetY
	ElseIf slot == 3
		Return npc3_labelOffsetY
	ElseIf slot >= 4 && slot <= 8
		_ensureLabelOffsets()
		Return _labelOffY[slot]
	EndIf
	Return 0
EndFunction

Function setNpcLabelOffset(Int slot, Int x, Int y)
	If slot == 1
		npc1_labelOffsetX = x
		npc1_labelOffsetY = y
	ElseIf slot == 2
		npc2_labelOffsetX = x
		npc2_labelOffsetY = y
	ElseIf slot == 3
		npc3_labelOffsetX = x
		npc3_labelOffsetY = y
	ElseIf slot >= 4 && slot <= 8
		_ensureLabelOffsets()
		_labelOffX[slot] = x
		_labelOffY[slot] = y
	EndIf
	; setPos has been seen to leave a ghost widget at the old position when
	; called on a stale ID (same issue _layoutNpcBars works around). Destroy
	; + recreate guarantees exactly one label at the new offset position.
	Actor t = config.getNpcSlot(slot)
	If t && !config.slw_stopped
		_destroyNpcLabel(slot)
		_ensureNpcLabel(slot, t)
	Else
		_repositionNpcLabel(slot)
	EndIf
EndFunction

; Final screen position = bar XY + per-slot offset. Bar XY may change when the
; user moves the bar in iWant MCM, so we recompute every time.
Function _repositionNpcLabel(Int slot)
	If !iBars || !iBars.iWidgets
		Return
	EndIf
	Int id = config.getNpcLabelId(slot)
	If id < 0
		Return
	EndIf
	Int bar = _getBarForSlot(slot)
	Int x = iBars._getBarX(bar) + _autoLabelOffsetX(bar) + getNpcLabelOffsetX(slot)
	Int y = iBars._getBarY(bar) + _autoLabelOffsetY(bar) + getNpcLabelOffsetY(slot)
	iBars.iWidgets.setPos(id, x, y)
EndFunction

Function _ensureNpcLabel(Int slot, Actor target)
	If !iBars || !iBars.iWidgets || !target
		Return
	EndIf
	; Guarding the single creation leaf keeps every MCM path (label offset,
	; custom text, font/size refresh, bar layout) from resurrecting labels
	; below Status Bars 2.10, where the NPC layer is disabled entirely.
	If !hasBarsAPI()
		Return
	EndIf
	Int id = config.getNpcLabelId(slot)
	; User-set custom text takes precedence over actor display name.
	String displayName = config.getNpcCustomLabel(slot)
	If displayName == ""
		displayName = target.GetDisplayName()
	EndIf
	; Slot stays assigned across cell transitions, but the NPC may not be in
	; the current cell. Suffix " (away)" so it's clear the slot is taken-but-
	; inactive rather than appearing as if Lydia is silently present.
	If !_isNpcPresent(target)
		displayName = displayName + " (away)"
	EndIf
	Int bar = _getBarForSlot(slot)
	Int x = iBars._getBarX(bar) + _autoLabelOffsetX(bar) + getNpcLabelOffsetX(slot)
	Int y = iBars._getBarY(bar) + _autoLabelOffsetY(bar) + getNpcLabelOffsetY(slot)
	If id < 0
		Int seq = _barsReadySeq
		id = iBars.iWidgets.loadText(displayName, npcLabelFont, npcLabelSize, x, y, True)
		If seq != _barsReadySeq
			; the stage was emptied during the call (a game load, a reset of iWant
			; Widgets): the id can be another mod's widget by now
			Return
		EndIf
		config.setNpcLabelId(slot, id)
		If seq != _barsReadySeq
			; onBarsReady cleared the ids just before this one was stored
			If config.getNpcLabelId(slot) == id
				config.setNpcLabelId(slot, -1)
			EndIf
			Return
		EndIf
	Else
		iBars.iWidgets.setText(id, displayName)
		iBars.iWidgets.setPos(id, x, y)
		iBars.iWidgets.setVisible(id, 1)
	EndIf
	iBars.iWidgets.setRGB(id, npcLabelR, npcLabelG, npcLabelB)
EndFunction

; Called from MCM after the user edits a slot's custom label so the on-screen
; widget reflects the new text immediately without waiting for a reload.
Function refreshNpcLabel(Int slot)
	Actor t = config.getNpcSlot(slot)
	If t && !config.slw_stopped
		_ensureNpcLabel(slot, t)
	EndIf
EndFunction

; Font/size are baked in at loadText time — destroy + recreate to apply changes.
Function _destroyNpcLabel(Int slot)
	If !iBars || !iBars.iWidgets
		Return
	EndIf
	Int id = config.getNpcLabelId(slot)
	If id >= 0
		iBars.iWidgets.destroy(id)
		config.setNpcLabelId(slot, -1)
	EndIf
EndFunction

; Called from MCM after the user changes font or size — destroys all label
; widgets and recreates them for any assigned slot. _ensureNpcLabel applies
; the "(away)" suffix when the NPC isn't currently in the cell.
Function refreshAllNpcLabelStyles()
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		_destroyNpcLabel(slot)
		Actor t = config.getNpcSlot(slot)
		If t && !config.slw_stopped
			_ensureNpcLabel(slot, t)
		EndIf
		slot += 1
	EndWhile
EndFunction

; Color changes don't require widget recreation — setRGB on the existing widget.
Function applyNpcLabelColors()
	If !iBars || !iBars.iWidgets
		Return
	EndIf
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		Int id = config.getNpcLabelId(slot)
		If id >= 0
			iBars.iWidgets.setRGB(id, npcLabelR, npcLabelG, npcLabelB)
		EndIf
		slot += 1
	EndWhile
EndFunction

Function setNpcLabelFont(String font)
	npcLabelFont = font
	refreshAllNpcLabelStyles()
EndFunction

Function setNpcLabelSize(Int size)
	npcLabelSize = size
	refreshAllNpcLabelStyles()
EndFunction

Function setNpcLabelColor(Int r, Int g, Int b)
	npcLabelR = r
	npcLabelG = g
	npcLabelB = b
	applyNpcLabelColors()
EndFunction

; Convenience wrappers for the MCM color picker, which works with a packed
; 0xRRGGBB Int instead of three separate components.
Int Function getNpcLabelColorPacked()
	Return npcLabelR * 65536 + npcLabelG * 256 + npcLabelB
EndFunction

Function setNpcLabelColorPacked(Int color)
	Int r = color / 65536
	Int g = (color - r * 65536) / 256
	Int b = color - r * 65536 - g * 256
	setNpcLabelColor(r, g, b)
EndFunction

; Base names of every icon a module can register for an NPC slot. Used to
; relocate icons into the slot's dedicated bar after registration. Allocated
; fresh on each call — 26-string allocation is cheap and avoids stale data
; if future updates add icon types (a cached array from a previous version
; would silently miss new entries).
String[] Function _getOwnedIconBaseNames()
	String[] names = new String[31]
	names[0] = "Arousal"
	names[1] = "Exposure"
	names[2] = "AP2Oral"
	names[3] = "AP2Anal"
	names[4] = "AP2Vaginal"
	names[5] = "FHUCum"
	names[6] = "FHUCumAnal"
	names[7] = "FHUCumVaginal"
	names[8] = "FHUCumOral"
	names[9] = "MMEMilk"
	names[10] = "MMELactacid"
	names[11] = "Parasites_SpiderEggs"
	names[12] = "Parasites_ChaurusWorm"
	names[13] = "Parasites_ChaurusWormVag"
	names[14] = "Pregnancy_Basic"
	names[15] = "Pregnancy_Trimester1"
	names[16] = "Pregnancy_Trimester2"
	names[17] = "Pregnancy_Trimester3"
	names[18] = "Pregnancy_CumInflation"
	names[19] = "Pregnancy_Ovulation"
	names[20] = "Pregnancy_Fetus"
	names[21] = "Pregnancy_Eggs"
	names[22] = "Pregnancy_Spider_Eggs"
	names[23] = "Pregnancy_Chaurus_Eggs"
	names[24] = "Pregnancy_Dwemer_Spheres"
	names[25] = "Pregnancy_Gems"
	; 3.0.0: the icons that also track NPCs
	names[26] = "Dirtiness"
	names[27] = "Wetness"
	names[28] = "BF_BabyHealth"
	; 3.4.1
	names[29] = "Blood"
	names[30] = "Wounds"
	Return names
EndFunction

; Move a single icon (by name) into one of the slot's two dedicated bars if
; it isn't already in either. Primary bar first; secondary as overflow.
; Returns True if the icon was actually moved so the caller can trigger
; a single _drawAllBars to update Flash positions.
Bool Function _placeOneIconInSlotBar(String iconName, Int slot)
	If !hasBarsAPI()
		Return False
	EndIf
	Int primaryBar = _getBarForSlot(slot)
	Int secondaryBar = _getSecondaryBarForSlot(slot)
	Int id = iBars._getIconID(slwGetModName(), iconName)
	If id == -1
		Return False
	EndIf
	Int currentBar = iBars._findBarOfIcon(id)
	; Already in one of the slot's bars — nothing to do.
	If currentBar == primaryBar || currentBar == secondaryBar
		Return False
	EndIf
	; Pick a destination — primary first, secondary if primary is full.
	; If both are full, leave the icon where it is rather than orphan it.
	Int targetBar = primaryBar
	Int newPos = iBars._nextFreeBarPosition(targetBar)
	If newPos < 0
		targetBar = secondaryBar
		newPos = iBars._nextFreeBarPosition(targetBar)
		If newPos < 0
			Return False
		EndIf
	EndIf
	; Clear old position so iWant's auto-scrub frees the slot
	If currentBar >= 0
		Int p = 0
		Bool found = False
		While p < 10 && !found
			If iBars._getBarIcon(currentBar, p) == id
				iBars._setBarIcon(currentBar, p, -1)
				found = True
			EndIf
			p += 1
		EndWhile
	EndIf
	iBars._setBarIcon(targetBar, newPos, id)
	Return True
EndFunction

; Walk every owned base name and ensure the slot-suffixed icon, if registered,
; sits in the slot's dedicated bar. _setBarIcon only updates iWant's internal
; array — Flash widgets stay at their old positions until _drawAllBars runs.
; Callers must invoke iBars._drawAllBars() themselves after a batch of
; reconciles so icons appear in the right place on the same tick.
Function _reconcileNpcBars(Int slot)
	If !iBars || !iBars.isReady() || slot <= 0 || !hasBarsAPI()
		Return
	EndIf
	String[] bases = _getOwnedIconBaseNames()
	Int i = 0
	While i < bases.Length
		String name = getIconNameForSlot(bases[i], slot)
		_placeOneIconInSlotBar(name, slot)
		i += 1
	EndWhile
EndFunction

; The NPC bars' places from the group anchor, without touching the labels:
; the start of a session, before any icon or label exists.
Function _pushNpcBarLayout()
	If !iBars || !iBars.isReady()
		Return
	EndIf
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		_placeNpcSlot(slot)
		slot += 1
	EndWhile
EndFunction

; Lay out NPC bars relative to the current group anchor. Preserves the user's
; per-slot label fine-tune offsets. Called when the user nudges the group
; X/Y sliders so dragging doesn't wipe their label customizations.
Function _layoutNpcBars()
	If !iBars || !iBars.isReady()
		Return
	EndIf
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		_placeNpcSlot(slot)
		; Destroy + recreate the label after a bar move. setPos has been seen
		; to leave a ghost widget at the old position when called on a stale
		; ID — recreating guarantees exactly one label at the new bar anchor.
		_destroyNpcLabel(slot)
		Actor t = config.getNpcSlot(slot)
		If t && !config.slw_stopped
			_ensureNpcLabel(slot, t)
		EndIf
		slot += 1
	EndWhile
	; _setBarIconSize only mutates the array — without _resizeAllBars existing
	; icons keep their old visual size until each one's next setIconStatus call
	; (which fires only on state change), causing gradual uneven resizing.
	iBars._resizeAllBars()
	; _setBarX/Y/Type/IconSize don't redraw — without _drawAllBars Flash widgets
	; stay at their last rendered positions.
	iBars._drawAllBars()
EndFunction

; "Reset NPC bar layout" MCM button. Full reset: snaps the group anchor back
; to the bottom-right of iWant's 1280x720 stage, re-applies bar positions,
; and zeroes per-slot label fine-tune offsets so labels return to the pure
; auto position.
Function applyDefaultNpcBarLayout()
	npcGroupX = 1100
	npcGroupY = 600
	npcVerticalSpacing = 105
	_layoutNpcBars()
	Int slot = 1
	Int total = getSlotCount()
	While slot < total
		setNpcLabelOffset(slot, 0, 0)
		slot += 1
	EndWhile
EndFunction

Function _hideNpcLabel(Int slot)
	If !iBars || !iBars.iWidgets
		Return
	EndIf
	Int id = config.getNpcLabelId(slot)
	If id >= 0
		iBars.iWidgets.setVisible(id, 0)
	EndIf
EndFunction

; Lightweight visibility toggle used on the OnUpdate hot path. Does NOT
; recreate or rewrite the widget — assumes _ensureNpcLabel ran earlier
; (slot assign / game-load restore / reloadWidgets).
Function _showNpcLabel(Int slot)
	If !iBars || !iBars.iWidgets
		Return
	EndIf
	Int id = config.getNpcLabelId(slot)
	If id >= 0
		iBars.iWidgets.setVisible(id, 1)
	EndIf
EndFunction

; If the user toggled the slot's primary bar off via iWant's hide hotkey
; (press-to-toggle or hold-to-show) OR the bar is in autohide mode and
; has timed out since the last status change, the icons disappear — we
; mirror that on the label so it doesn't orphan above empty space.
; Idempotent: cheap setVisible toggle, no widget recreation. Called
; after the regular show/ensure path so bar state always wins.
Function _applyBarVisibilityToLabel(Int slot)
	If !iBars || !iBars.iWidgets
		Return
	EndIf
	; Status Bars older than 2.10 has neither accessor, so leave the
	; label as the presence logic set it.
	If !hasBarsAPI()
		Return
	EndIf
	Int bar = _getBarForSlot(slot)
	If !iBars.getBarVisible(bar) || _isBarAutoHidden(bar)
		_hideNpcLabel(slot)
	EndIf
EndFunction

; iWant's autohide doesn't flip statusBarVisible — it fades widget alpha
; via Scaleform transitions. We detect the faded state by comparing the
; bar's last-change timestamp (Status Bars 2.10) against autoHideTime.
; +0.5s grace for the fade-out transition (iWant fades over 15 frames =
; 0.5s at 30fps).
Bool Function _isBarAutoHidden(Int bar)
	If !iBars._getBarShowOnChange(bar)
		Return False
	EndIf
	Float t = iBars.getBarLastChangeTime(bar)
	If t <= 0.0
		Return True
	EndIf
	Float now = Utility.GetCurrentRealTime()
	; GetCurrentRealTime restarts near 0 each launch but iWant keeps the
	; timestamp in the save, so a value ahead of the clock is last session's.
	; Nothing can be measured from it until the bar next changes.
	If t > now
		Return False
	EndIf
	Float window = iBars._getBarAutoHideTime(bar) As Float
	Return now > t + window + 0.5
EndFunction

; Placeholders: transparent icons that hold a seat, so that icons which come
; and go use another bar. PLACEHOLDER0 up to this many; the engine starts every
; load empty, so reloadWidgets loads the missing ones again, each to its pin.
Int _placeholders = 0

; The General page's "Add icon placeholder"
Function loadEmptyIcon()
	If !controller_initialised || !iBars || !iBars.isReady()
		WriteLogAndPrintConsole("iBars not loaded yet. Loading empty icon failed", 2)
		Return
	endIf
	addPlaceholder()
EndFunction

Int Function getPlaceholderCount()
	Return _placeholders
EndFunction

; One more placeholder in the next free seat: its name, "" with no seat left
String Function addPlaceholder()
	String iconName = EMPTY_STATE + _placeholders
	Int icon = _loadPlaceholder(iconName)
	If icon < 0
		Return ""
	EndIf
	Int bar = iBars._findBarOfIcon(icon)
	If bar < 0
		iBars.releaseIcon(slwGetModName(), iconName)
		Return ""
	EndIf
	_placeholders += 1
	iBars.pinIcon(iconName, bar, iBars._getIconSeat(icon))
	Return iconName
EndFunction

; The General page's "Remove icon placeholders"
Function removePlaceholders()
	If !iBars || !iBars.isReady()
		Return
	EndIf
	While _placeholders > 0
		_placeholders -= 1
		String iconName = EMPTY_STATE + _placeholders
		iBars.releaseIcon(slwGetModName(), iconName)
		iBars.pinIcon(iconName, -1, 0)
	EndWhile
EndFunction

Function _loadPlaceholders()
	If config.slw_stopped
		Return
	EndIf
	Int i = 0
	While i < _placeholders
		; one that is loaded already stays as it is
		_loadPlaceholder(EMPTY_STATE + i)
		i += 1
	EndWhile
EndFunction

Int Function _loadPlaceholder(String iconName)
	String[] s = new String[1]
	String[] d = new String[1]
	Int[] r = new Int[1]
	Int[] g = new Int[1]
	Int[] b = new Int[1]
	Int[] a = new Int[1]
	
	s[0] = "placeholder.dds"
	d[0] = iconName
	r[0] = 255
	g[0] = 255
	b[0] = 255
	a[0] = 0
	
	; This will fail silently if the icon is already loaded
	Return iBars.loadIcon(slwGetModName(), iconName, d, s, r, g, b, a)
EndFunction

; ---------------------------------------------------------------------------
; Meter stack: SLO VE willpower, SLA arousal, Fill Her Up pools, Apropos2
; wear and tear
; ---------------------------------------------------------------------------
; Player only. One meter per value (metersStyle says how it is drawn; what
; follows describes style 0, iWant Widgets' own meter) with an icon to its left: the
; brain for willpower, otherwise that value's Status Bars icon at the stage the
; icon in the bar shows (so a custom icon pack reaches the stack too). Raw
; Flash widgets like the NPC name labels, not Status Bars icons: the ids die
; with every game load (OniWantStatusBarsReady forgets them) and positions are
; widget CENTERS. An iWant meter is 334x30 on the stage at 100%, in the Flash
; widget and in the Prisma renderer alike; it is scaled with setZoom (iWant's
; docs: do not setSize a meter), the icon with setSize.
;
; (metersX, metersY) is the CENTER of the whole stack on the 1280x720 stage;
; the default sits at the right edge, half way down. Only meters that are
; switched on and whose mod is loaded get a row, top to bottom in meter number
; order (slw_config.getMeterPresetKey), and a row keeps its place while its meter is
; faded out, so each meter is always found in the same spot.
;
; Meter 0, willpower, keeps the rule it had as a bar of its own: up during a
; scene while willpower is below 100, whatever the display mode. The others
; follow metersAlwaysShow.
Int Property metersX = 1150 Auto Hidden
Int Property metersY = 360 Auto Hidden
Int Property metersScale = 60 Auto Hidden
; False: a meter comes up when its value changes and fades out
; metersHoldSeconds later. True: every meter stays up.
Bool Property metersAlwaysShow = False Auto Hidden
Int Property metersHoldSeconds = 10 Auto Hidden

; How the meters are drawn (4.0.0), one style for the whole stack:
;   0  iWant Widgets' own meter, the bar with the caps
;   1  slim bars        plate + fill
;   2  segmented bars   plate + fill + over (dividers, frame, shine)
;   3  upright tubes    plate + fill + over, side by side, a glyph under each
;   4  rings            plate + arc, a glyph in the middle
;   5  numbers          the icon and the percent as text
;   6  labeled bars     plate (track and name) + trail + fill, the number as text
;   7  panel bars       plate (box, name, framed track) + glow + fill, the number
;                       as text; the fill's tip gets hotter with the value
; Every layer but the text is a library widget (misc/meters, drawn by
; build_meters.py), so both iWant renderers draw them the same.
; The glyph of 3 and 4 stands in for a status icon that has a frame of its own
; (ring, diamond); classic icons have none and are used themselves, see
; _iconsAreBare.
Int Property metersStyle = 0 Auto Hidden
; How many meters there are, slw_config.getMeterCount too
Int Property METER_COUNT = 10 AutoReadOnly Hidden
; The bar styles (canTurnMeters) can stand: each row turned a quarter to the
; left, side by side, filling from the bottom, the icon under it and upright.
Bool Property metersUpright = False Auto Hidden
Int Property STYLE_IWANT = 0 AutoReadOnly Hidden
Int Property STYLE_SLIM = 1 AutoReadOnly Hidden
Int Property STYLE_SEGMENTS = 2 AutoReadOnly Hidden
Int Property STYLE_TUBES = 3 AutoReadOnly Hidden
Int Property STYLE_RINGS = 4 AutoReadOnly Hidden
Int Property STYLE_NUMBERS = 5 AutoReadOnly Hidden
Int Property STYLE_LABELED = 6 AutoReadOnly Hidden
Int Property STYLE_PANEL = 7 AutoReadOnly Hidden
; Sizes at 100%, the numbers build_meters.py draws for. AutoReadOnly, not
; variables: a variable added to a script comes up 0 in a save that knows it.
; A fill texture is 200 long, so 1% of zoom is two stage pixels and the center
; it is placed by moves in whole ones: the end it grows from never shakes.
Int Property BAR_LEN = 320 AutoReadOnly Hidden
Int Property BAR_INSET = 7 AutoReadOnly Hidden
Int Property SLIM_H = 16 AutoReadOnly Hidden
Int Property SLIM_FILL_H = 8 AutoReadOnly Hidden
Int Property SEGMENTS_H = 28 AutoReadOnly Hidden
Int Property SEGMENTS_FILL_H = 16 AutoReadOnly Hidden
Int Property TUBE_LEN = 160 AutoReadOnly Hidden
Int Property TUBE_W = 28 AutoReadOnly Hidden
Int Property TUBE_FILL_W = 16 AutoReadOnly Hidden
Int Property RING_SIZE = 84 AutoReadOnly Hidden
Int Property RING_STEPS = 20 AutoReadOnly Hidden
; the labeled bar: the row with name and number, the bar under it
Int Property LABEL_H = 20 AutoReadOnly Hidden
Int Property LABEL_BAR_H = 16 AutoReadOnly Hidden
Int Property LABEL_FILL_H = 12 AutoReadOnly Hidden
Int Property LABEL_INSET = 2 AutoReadOnly Hidden
Int Property LABEL_TEXT = 17 AutoReadOnly Hidden
; the panel bar: a box, the name's line above its middle, the bar below it
Int Property PANEL_LEN = 280 AutoReadOnly Hidden
Int Property PANEL_INSET = 32 AutoReadOnly Hidden
Int Property PANEL_H = 58 AutoReadOnly Hidden
Int Property PANEL_FILL_H = 16 AutoReadOnly Hidden
Int Property PANEL_BAR_DOWN = 12 AutoReadOnly Hidden
Int Property PANEL_TEXT_UP = 13 AutoReadOnly Hidden
Int Property PANEL_GLOW_H = 48 AutoReadOnly Hidden
Int Property PANEL_TEXT = 22 AutoReadOnly Hidden
; its frame lights up on a change from here on (_meterHeat)
Int Property PANEL_GLOW_FROM = 90 AutoReadOnly Hidden
Int Property FILL_FRAMES = 8 AutoReadOnly Hidden
; the trail of a labeled bar: how long it stays where the value was, then how
; long it takes to follow. The Prisma renderer jumps to the end of every
; transition but keeps its delay, so the wait is what shows the trail there.
Int Property TRAIL_WAIT = 15 AutoReadOnly Hidden
Int Property TRAIL_FRAMES = 12 AutoReadOnly Hidden

Int METER_W = 334
; icon edge at 100%: a little taller than the 30 px meter
Int METER_ICON = 48
Int METER_ICON_GAP = 6
; row pitch at 100%: the icon plus a gap
Int METER_ROW_PITCH = 56
; the fade Status Bars uses for its icons, 15 frames at 30 fps
Int METER_FADE_FRAMES = 15

; the iWant meter, the plate of a drawn style or the number
Int[] _meterBarId
; the fill of a bar or tube, the arc of a ring
Int[] _meterFillId
; what lies over the fill; for a ring the arc being replaced and for a panel bar
; the fill being replaced, for a labeled bar the trail under the fill
Int[] _meterOverId
; the number of a labeled or panel bar
Int[] _meterTextId
; the light on a panel bar's frame. It is out except for a moment in
; _flashPanel, so it does not fade with its row.
Int[] _meterGlowId
; the end a fill grows from: left edge (bars) or bottom (tubes, upright bars)
Int[] _meterFillFrom
; the style the stack on screen was built in; metersStyle is the one wanted
Int _metersBuiltStyle = 0
; the rows on screen are turned (metersUpright, in a style that can)
Bool _metersBuiltUpright = False
; the tubes and rings on screen use the status icons, not the meters' glyphs
Bool _metersBuiltBare = False
Int[] _meterIconId
; stage of the icon on screen, -1 = no icon widget
Int[] _meterIconStage
Int[] _meterIconX
Int[] _meterIconY
; percent the meter widget last drew, -1 = nothing yet
Int[] _meterDrawn
; The value a meter last counted a change at, -1 = never. Unlike the ids it
; survives a game load: a meter fades in on a CHANGE, and the first read after
; a load is not one (the value is still the one the save holds).
Int[] _meterSeen
Float[] _meterChangedAt
Bool[] _meterShown
; one bit per meter that has a row on screen, 0 = no stack
Int _metersBuiltMask = 0
Bool _metersRebuild = False
Bool _metersPreviewPending = False
Bool _metersBusy = False
Float _metersPreviewUntil = 0.0
; Bumped whenever the stack's widgets are dropped behind a running pass's back
; (game load, mod disabled). The pass checks it after every widget it creates
; and stops when it moved, so it can neither store an id into the new stack
; nor leave a widget on screen. A pass the save carried over (Papyrus resumes
; saved stacks) is the same case.
Int _metersGen = 0
; In fade mode a meter comes up when its value moves this many points from
; where it last did, or its icon changes stage. Every smaller step would keep
; a slowly draining value (FHU absorption, decaying arousal) up for good.
Int METER_CHANGE_MIN = 5

; The willpower bar's own place and state from 2.2.6, before it became the
; stack's top row. Unused; kept so the saves that hold them load clean.
Int Property willpowerBarX = 640 Auto Hidden
Int Property willpowerBarY = 640 Auto Hidden
Int Property willpowerBarScale = 60 Auto Hidden
Int WILLPOWER_METER_W = 334
Int WILLPOWER_ICON = 48
Int WILLPOWER_ICON_GAP = 6
Int _willpowerMeterId = -1
Int _willpowerIconId = -1
Int _willpowerPrv = -1
Bool _willpowerShown = False
Float _willpowerPreviewUntil = 0.0

Function _ensureMeterArrays()
	_meterBarId = _meterInts(_meterBarId, -1)
	_meterFillId = _meterInts(_meterFillId, -1)
	_meterOverId = _meterInts(_meterOverId, -1)
	_meterTextId = _meterInts(_meterTextId, -1)
	_meterGlowId = _meterInts(_meterGlowId, -1)
	_meterFillFrom = _meterInts(_meterFillFrom, 0)
	_meterIconId = _meterInts(_meterIconId, -1)
	_meterIconStage = _meterInts(_meterIconStage, -1)
	_meterIconX = _meterInts(_meterIconX, 0)
	_meterIconY = _meterInts(_meterIconY, 0)
	_meterDrawn = _meterInts(_meterDrawn, -1)
	_meterSeen = _meterInts(_meterSeen, -1)
	If !_meterChangedAt
		_meterChangedAt = Utility.CreateFloatArray(METER_COUNT, 0.0)
	ElseIf _meterChangedAt.Length < METER_COUNT
		_meterChangedAt = Utility.ResizeFloatArray(_meterChangedAt, METER_COUNT, 0.0)
	EndIf
	If !_meterShown
		_meterShown = Utility.CreateBoolArray(METER_COUNT, False)
	ElseIf _meterShown.Length < METER_COUNT
		_meterShown = Utility.ResizeBoolArray(_meterShown, METER_COUNT, False)
	EndIf
EndFunction

; An array at full length: made, or widened when the save holds it from a
; version with fewer meters
Int[] Function _meterInts(Int[] values, Int fill)
	If !values
		Return Utility.CreateIntArray(METER_COUNT, fill)
	ElseIf values.Length < METER_COUNT
		Return Utility.ResizeIntArray(values, METER_COUNT, fill)
	EndIf
	Return values
EndFunction

; The ids belong to a Flash stage that is gone (game load). Drop them without
; touching the stage: the same numbers may be another mod's widgets by now.
; _meterSeen stays.
Function _forgetMeters()
	_ensureMeterArrays()
	_metersGen += 1
	Int i = 0
	While i < METER_COUNT
		_meterBarId[i] = -1
		_meterFillId[i] = -1
		_meterOverId[i] = -1
		_meterTextId[i] = -1
		_meterGlowId[i] = -1
		_meterIconId[i] = -1
		_meterIconStage[i] = -1
		_meterDrawn[i] = -1
		_meterChangedAt[i] = 0.0
		_meterShown[i] = False
		i += 1
	EndWhile
	_metersBuiltMask = 0
	_metersRebuild = False
	_metersPreviewPending = False
	_metersPreviewUntil = 0.0
	; a pass that held it stops at its next check of _metersGen
	_metersBusy = False
EndFunction

; The mod is being disabled: everything goes, including what a running pass is
; still building, which stops at its next check of _metersGen.
Function _stopMeters()
	_metersGen += 1
	_destroyMeters()
	_metersRebuild = False
	_metersPreviewPending = False
	_metersBusy = False
EndFunction

Function _destroyMeters()
	_ensureMeterArrays()
	Bool live = iBars && iBars.iWidgets && iBars.isReady()
	Int i = 0
	While i < METER_COUNT
		If live
			If _meterBarId[i] >= 0
				iBars.iWidgets.destroy(_meterBarId[i])
			EndIf
			If _meterFillId[i] >= 0
				iBars.iWidgets.destroy(_meterFillId[i])
			EndIf
			If _meterOverId[i] >= 0
				iBars.iWidgets.destroy(_meterOverId[i])
			EndIf
			If _meterTextId[i] >= 0
				iBars.iWidgets.destroy(_meterTextId[i])
			EndIf
			If _meterGlowId[i] >= 0
				iBars.iWidgets.destroy(_meterGlowId[i])
			EndIf
			If _meterIconId[i] >= 0
				iBars.iWidgets.destroy(_meterIconId[i])
			EndIf
		EndIf
		_meterBarId[i] = -1
		_meterFillId[i] = -1
		_meterOverId[i] = -1
		_meterTextId[i] = -1
		_meterGlowId[i] = -1
		_meterIconId[i] = -1
		_meterIconStage[i] = -1
		_meterDrawn[i] = -1
		_meterShown[i] = False
		i += 1
	EndWhile
	_metersBuiltMask = 0
EndFunction

; MCM: the stack changed (a meter switched, a new place or size). It is
; rebuilt, not moved (setPos has left ghosts before, see setNpcLabelOffset),
; and then shown whole for half a minute, willpower included, since in fade
; mode or outside a scene there would otherwise be nothing to look at.
Function requestMetersRebuild()
	_metersRebuild = True
	_metersPreviewPending = True
EndFunction

Function setMetersLayout(Int x, Int y, Int scale)
	metersX = x
	metersY = y
	metersScale = scale
	requestMetersRebuild()
EndFunction

Function setMetersStyle(Int style)
	metersStyle = style
	requestMetersRebuild()
EndFunction

Function setMetersUpright(Bool on)
	metersUpright = on
	requestMetersRebuild()
EndFunction

; Tubes stand already, and rings and numbers have no length to turn
Bool Function canTurnMeters(Int style)
	Return style != STYLE_TUBES && style != STYLE_RINGS && style != STYLE_NUMBERS
EndFunction

Function _updateMeters()
	If !iBars || !iBars.iWidgets || !iBars.isReady()
		Return
	EndIf
	; One pass at a time: the update tick and the MCM both get here, and every
	; widget call lets the other thread in. Two passes building at once would
	; leave widgets on screen that nothing has an id for. The pass that finds
	; the stack busy asks for another soon instead of waiting out an interval.
	If _metersBusy
		_refreshSoon(REFRESH_SOON)
		Return
	EndIf
	_metersBusy = True
	Int gen = _metersGen
	_ensureMeterArrays()
	If !PlayerRef
		PlayerRef = Game.GetPlayer()
	EndIf
	Bool[] wanted = Utility.CreateBoolArray(METER_COUNT, False)
	Int mask = _wantedMeters(wanted)
	If gen != _metersGen
		Return
	EndIf
	If mask != _metersBuiltMask || _metersRebuild
		_metersRebuild = False
		_destroyMeters()
		If mask != 0 && !_buildMeters(wanted, gen)
			Return
		EndIf
		_metersBuiltMask = mask
	EndIf
	; The preview starts outside menus only, or a change made in the MCM (a
	; preset loaded there too) would spend its half minute behind the menu.
	; Updates wait while a menu is open, so the asked-for pass is the first one
	; after it closes.
	If _metersPreviewPending
		If Utility.IsInMenuMode()
			_refreshSoon(REFRESH_SOON)
		Else
			_metersPreviewPending = False
			_metersPreviewUntil = Utility.GetCurrentRealTime() + 30.0
		EndIf
	EndIf
	If mask != 0 && !_drawMeters(wanted, gen)
		Return
	EndIf
	_metersBusy = False
EndFunction

; Which meters get a row: switched on and their mod loaded. Fills wanted and
; returns the same set as a bit mask, so a change of the set is one compare.
Int Function _wantedMeters(Bool[] wanted)
	If config.slw_stopped
		Return 0
	EndIf
	Bool[] switches = config.getMeterSwitches()
	Bool sloveLoaded = isSloveReady()
	Bool slaLoaded = config.module_sla.isInterfaceActive()
	Bool fhuLoaded = config.module_fhu.isInterfaceActive()
	Bool wtLoaded = config.module_apropos_two.isInterfaceActive()
	Bool milkLoaded = config.module_mme.isInterfaceActive()
	Int mask = 0
	Int bit = 1
	Int i = 0
	While i < METER_COUNT
		Bool loaded = wtLoaded
		If i == 0
			loaded = sloveLoaded
		ElseIf i == 1
			loaded = slaLoaded
		ElseIf i <= 5
			loaded = fhuLoaded
		ElseIf i == 9
			loaded = milkLoaded
		EndIf
		If loaded && switches[i]
			wanted[i] = True
			mask += bit
		EndIf
		bit *= 2
		i += 1
	EndWhile
	Return mask
EndFunction

; Values 0-100 of the wanted meters. Willpower comes from the StorageUtil keys
; SLO VE documents for other mods (slw_interface_slove), so nothing here binds
; to SLO VE's scripts. Apropos2 only shares the wear and tear stage (0-8), so
; those meters move in eighths.
Int[] Function _readMeters(Bool[] wanted)
	Int[] v = Utility.CreateIntArray(METER_COUNT, 0)
	If wanted[0]
		v[0] = slw_interface_slove.getSloveWillpower(PlayerRef)
	EndIf
	If wanted[1]
		v[1] = config.module_sla.getArousalPercentFor(PlayerRef)
	EndIf
	Int i = 2
	While i <= 5
		If wanted[i]
			v[i] = config.module_fhu.getCumPercentFor(PlayerRef, i - 2)
		EndIf
		i += 1
	EndWhile
	If wanted[6] || wanted[7] || wanted[8]
		Int[] wear = config.module_apropos_two.getWearStatesFor(PlayerRef)
		v[6] = wear[0] * 100 / 8
		v[7] = wear[1] * 100 / 8
		v[8] = wear[2] * 100 / 8
	EndIf
	If wanted[9]
		v[9] = config.module_mme.getMilkPercentFor(PlayerRef)
	EndIf
	i = 0
	While i < METER_COUNT
		If v[i] < 0
			v[i] = 0
		ElseIf v[i] > 100
			v[i] = 100
		EndIf
		i += 1
	EndWhile
	Return v
EndFunction

; One row per wanted meter (a column, when they stand), created faded out;
; _drawMeters brings them up. The icons come later, once the value and so the
; stage is known. False when _metersGen moved under it.
Bool Function _buildMeters(Bool[] wanted, Int gen)
	Int rows = 0
	Int i = 0
	While i < METER_COUNT
		If wanted[i]
			rows += 1
		EndIf
		i += 1
	EndWhile
	Int style = metersStyle
	If style < STYLE_IWANT || style > STYLE_PANEL
		style = STYLE_IWANT
	EndIf
	Bool bare = (style == STYLE_TUBES || style == STYLE_RINGS) && _iconsAreBare()
	If gen != _metersGen
		Return False
	EndIf
	_metersBuiltStyle = style
	_metersBuiltBare = bare
	_metersBuiltUpright = metersUpright && canTurnMeters(style)
	Bool sideBySide = _metersBuiltUpright || style == STYLE_TUBES
	Int pitch = _meterPitch(style) * metersScale / 100
	Int x = metersX
	Int y = metersY
	If sideBySide
		x -= (rows - 1) * pitch / 2
	Else
		y -= (rows - 1) * pitch / 2
	EndIf
	i = 0
	While i < METER_COUNT
		If wanted[i]
			If !_buildMeterRow(i, style, x, y, gen)
				Return False
			EndIf
			If sideBySide
				x += pitch
			Else
				y += pitch
			EndIf
		EndIf
		i += 1
	EndWhile
	; the calls after a row's last widget let other threads in too: a stack
	; dropped there must not be counted as built
	Return gen == _metersGen
EndFunction

; Row to row at 100%: the icon, the ring or the tube's glyph plus a gap
Int Function _meterPitch(Int style)
	If style == STYLE_SLIM
		Return 52
	ElseIf style == STYLE_TUBES
		Return 46
	ElseIf style == STYLE_RINGS
		Return 92
	ElseIf style == STYLE_NUMBERS
		Return 54
	ElseIf style == STYLE_LABELED
		Return 48
	ElseIf style == STYLE_PANEL
		Return 64
	EndIf
	Return METER_ROW_PITCH
EndFunction

; Does the installed icon style draw its icons without a frame? Every style of
; the installer brings this file (build_release.py); no file means it does not.
Bool Function _iconsAreBare()
	Int file = JValue.readFromFile("Data/SKSE/Plugins/SlWidgets/IconStyle.json")
	If !file
		Return False
	EndIf
	Return JValue.solveInt(file, ".bareIcons", 0) != 0
EndFunction

; Icon edge at the stack's scale
Int Function _meterIconEdge(Int style)
	If style == STYLE_TUBES || style == STYLE_LABELED
		Return 40 * metersScale / 100
	ElseIf style == STYLE_RINGS
		If _metersBuiltBare
			; the widest classic icons reach into the corners of their square
			Return 42 * metersScale / 100
		EndIf
		Return 46 * metersScale / 100
	EndIf
	Return METER_ICON * metersScale / 100
EndFunction

; Length of a full fill in percent of its texture, half its stage pixels
Int Function _meterFillSteps(Int style)
	If style == STYLE_TUBES
		Return TUBE_LEN * metersScale / 200
	ElseIf style == STYLE_PANEL
		Return PANEL_LEN * metersScale / 200
	EndIf
	Return BAR_LEN * metersScale / 200
EndFunction

; Place a bar's row around the bar's middle (x, y): the icon off the empty end,
; and that end, which its fill grows from. reach = the bar's middle to its
; outer edge.
Function _placeMeterBar(Int meter, Int style, Int x, Int y, Int reach)
	Int away = reach + METER_ICON_GAP + _meterIconEdge(style) / 2
	If _metersBuiltUpright
		_meterIconX[meter] = x
		_meterIconY[meter] = y + away
		_meterFillFrom[meter] = y + _meterFillSteps(style)
	Else
		_meterIconX[meter] = x - away
		_meterIconY[meter] = y
		_meterFillFrom[meter] = x - _meterFillSteps(style)
	EndIf
EndFunction

; A point of a placed bar's row on the stage: along the bar from the end its
; fill grows from, and down from the row's middle line. An upright row is the
; lying one turned to the left: along goes up, down goes to the right.
Int Function _meterPointX(Int meter, Int along, Int down)
	If _metersBuiltUpright
		Return _meterIconX[meter] + down
	EndIf
	Return _meterFillFrom[meter] + along
EndFunction

Int Function _meterPointY(Int meter, Int along, Int down)
	If _metersBuiltUpright
		Return _meterFillFrom[meter] - along
	EndIf
	Return _meterIconY[meter] + down
EndFunction

; The widgets of one row, centered on (x, y). False when _metersGen moved
; under it.
Bool Function _buildMeterRow(Int meter, Int style, Int x, Int y, Int gen)
	iWant_Widgets w = iBars.iWidgets
	Int scale = metersScale
	Int iconSize = _meterIconEdge(style)
	Int inset = BAR_INSET * scale / 100
	Int steps = _meterFillSteps(style)
	If _metersBuiltUpright
		; the bar and the icon under it are centered together
		y -= (iconSize + METER_ICON_GAP) / 2
	EndIf
	If style == STYLE_SLIM || style == STYLE_SEGMENTS
		Int width = 2 * (steps + inset)
		_placeMeterBar(meter, style, x, y, steps + inset)
		If style == STYLE_SLIM
			If !_loadMeterLayer(_meterBarId, meter, "slim_plate", x, y, SLIM_H * scale / 100, width, gen)
				Return False
			EndIf
			Return _loadMeterFill(meter, "slim_fill", _meterPointX(meter, 0, 0), _meterPointY(meter, 0, 0), SLIM_FILL_H, 200, gen)
		EndIf
		Int height = SEGMENTS_H * scale / 100
		If !_loadMeterLayer(_meterBarId, meter, "seg_plate", x, y, height, width, gen)
			Return False
		EndIf
		If !_loadMeterFill(meter, "seg_fill", _meterPointX(meter, 0, 0), _meterPointY(meter, 0, 0), SEGMENTS_FILL_H, 200, gen)
			Return False
		EndIf
		Return _loadMeterLayer(_meterOverId, meter, "seg_over", x, y, height, width, gen)
	ElseIf style == STYLE_TUBES
		; the tube and the glyph under it are centered together
		Int mid = y - (iconSize + METER_ICON_GAP) / 2
		Int bottom = mid + steps
		Int tubeHeight = 2 * (steps + inset)
		_meterIconX[meter] = x
		_meterIconY[meter] = bottom + inset + METER_ICON_GAP + iconSize / 2
		_meterFillFrom[meter] = bottom
		If !_loadMeterLayer(_meterBarId, meter, "tube_plate", x, mid, tubeHeight, TUBE_W * scale / 100, gen)
			Return False
		EndIf
		If !_loadMeterFill(meter, "tube_fill", x, bottom, 200, TUBE_FILL_W, gen)
			Return False
		EndIf
		Return _loadMeterLayer(_meterOverId, meter, "tube_over", x, mid, tubeHeight, TUBE_W * scale / 100, gen)
	ElseIf style == STYLE_RINGS
		; the arc is art per step, so it comes with the value (_loadMeterArc)
		_meterIconX[meter] = x
		_meterIconY[meter] = y
		Return _loadMeterLayer(_meterBarId, meter, "ring_plate", x, y, RING_SIZE * scale / 100, RING_SIZE * scale / 100, gen)
	ElseIf style == STYLE_LABELED
		Return _buildLabeledRow(meter, x, y, gen)
	ElseIf style == STYLE_PANEL
		Return _buildPanelRow(meter, x, y, gen)
	EndIf
	Int id
	If style == STYLE_NUMBERS
		_meterIconX[meter] = x - 43 * scale / 100
		_meterIconY[meter] = y
		id = w.loadText("0%", "$EverywhereBoldFont", 36 * scale / 100, x + 30 * scale / 100, y, False)
	Else
		_placeMeterBar(meter, style, x, y, METER_W * scale / 100 / 2)
		id = w.loadMeter(x, y, False)
	EndIf
	If gen != _metersGen
		w.destroy(id)
		Return False
	EndIf
	_meterBarId[meter] = id
	If style == STYLE_NUMBERS
		_tintMeterFill(meter, id)
	Else
		w.setZoom(id, scale, scale)
		If _metersBuiltUpright
			w.setRotation(id, -90)
		EndIf
		_colorMeter(meter, id)
	EndIf
	w.setTransparency(id, 0)
	w.setVisible(id, 1)
	Return True
EndFunction

; A labeled bar: name and number in one line, the bar under it. The plate has as
; much clear room below the bar as the name takes above it, so the bar is what
; sits on the plate's center. The fill has its own colors, dark to light, and
; covers the trail; the trail only shows while a value drops. False when
; _metersGen moved under it.
Bool Function _buildLabeledRow(Int meter, Int x, Int y, Int gen)
	iWant_Widgets w = iBars.iWidgets
	Int scale = metersScale
	Int inset = LABEL_INSET * scale / 100
	Int steps = _meterFillSteps(STYLE_LABELED)
	Int down = LABEL_H * scale / 200
	_placeMeterBar(meter, STYLE_LABELED, x, y, steps + inset)
	Int fillX = _meterPointX(meter, 0, down)
	Int fillY = _meterPointY(meter, 0, down)
	If !_loadMeterLayer(_meterBarId, meter, "label_plate_" + _meterArtName(meter), _meterPointX(meter, steps, down), _meterPointY(meter, steps, down), (LABEL_BAR_H + 2 * LABEL_H) * scale / 100, 2 * (steps + inset), gen)
		Return False
	EndIf
	If !_loadMeterLayer(_meterOverId, meter, "label_trail", fillX, fillY, LABEL_FILL_H, 200, gen)
		Return False
	EndIf
	w.setZoom(_meterOverId[meter], 0, scale)
	If !_loadMeterFill(meter, "label_fill_" + _meterFamily(meter), fillX, fillY, LABEL_FILL_H, 200, gen)
		Return False
	EndIf
	Return _loadMeterNumber(meter, "0", "$EverywhereBoldFont", LABEL_TEXT * scale / 100, gen)
EndFunction

; A panel bar: a dark box with the name and number over a framed bar. As in the
; labeled bar, the clear room under the box puts the bar on the plate's center.
; False when _metersGen moved under it.
Bool Function _buildPanelRow(Int meter, Int x, Int y, Int gen)
	Int scale = metersScale
	Int inset = PANEL_INSET * scale / 100
	Int steps = _meterFillSteps(STYLE_PANEL)
	Int width = 2 * (steps + inset)
	Int down = PANEL_BAR_DOWN * scale / 100
	_placeMeterBar(meter, STYLE_PANEL, x, y, steps + inset)
	Int barX = _meterPointX(meter, steps, down)
	Int barY = _meterPointY(meter, steps, down)
	If !_loadMeterLayer(_meterBarId, meter, "panel_plate_" + _meterArtName(meter), barX, barY, (PANEL_H + 2 * PANEL_BAR_DOWN) * scale / 100, width, gen)
		Return False
	EndIf
	If !_loadMeterLayer(_meterGlowId, meter, "panel_glow", barX, barY, PANEL_GLOW_H * scale / 100, width, gen)
		Return False
	EndIf
	If !_loadMeterFill(meter, _panelFill(meter, 0), _meterPointX(meter, 0, down), _meterPointY(meter, 0, down), PANEL_FILL_H, 200, gen)
		Return False
	EndIf
	Return _loadMeterNumber(meter, "0%", "$EverywhereFont", PANEL_TEXT * scale / 100, gen)
EndFunction

; The number of a labeled or panel bar, faded out like its row. False when
; _metersGen moved under it.
Bool Function _loadMeterNumber(Int meter, String text, String font, Int size, Int gen)
	iWant_Widgets w = iBars.iWidgets
	Int along = _meterNumberAlong(0)
	Int down = _meterNumberDown()
	Int id = w.loadText(text, font, size, _meterPointX(meter, along, down), _meterPointY(meter, along, down), False)
	If gen != _metersGen
		w.destroy(id)
		Return False
	EndIf
	_meterTextId[meter] = id
	If _metersBuiltUpright
		w.setRotation(id, -90)
	EndIf
	w.setRGB(id, 236, 232, 224)
	w.setTransparency(id, 0)
	w.setVisible(id, 1)
	Return True
EndFunction

; How far along the bar the number's center is, so that it ends where the bar
; (labeled) or the box's margin (panel) does. A text is placed by its center and its width is not known
; in time, so it is counted, in hundredths of the text size: 46 for a digit of
; the HUD font, 73 for the percent sign.
Int Function _meterNumberAlong(Int pct)
	Int wide = 46
	If pct >= 100
		wide = 138
	ElseIf pct >= 10
		wide = 92
	EndIf
	Int size = LABEL_TEXT
	Int end = 2 * _meterFillSteps(_metersBuiltStyle)
	If _metersBuiltStyle == STYLE_PANEL
		size = PANEL_TEXT
		wide += 73
		end += (PANEL_INSET - 8) * metersScale / 100
	EndIf
	Return end - wide * size * metersScale / 20000
EndFunction

; From the row's middle to the line the name is in, rounded: it is a matter of
; a few pixels
Int Function _meterNumberDown()
	If _metersBuiltStyle == STYLE_PANEL
		Return 0 - (PANEL_TEXT_UP * metersScale + 50) / 100
	EndIf
	Return 0 - (LABEL_BAR_H * metersScale + 100) / 200
EndFunction

Function _setMeterNumber(Int meter, String text, Int pct)
	iWant_Widgets w = iBars.iWidgets
	Int along = _meterNumberAlong(pct)
	Int down = _meterNumberDown()
	w.setText(_meterTextId[meter], text)
	w.setPos(_meterTextId[meter], _meterPointX(meter, along, down), _meterPointY(meter, along, down))
EndFunction

; A meter's name in the file names of misc/meters
String Function _meterArtName(Int meter)
	If meter == 0
		Return "willpower"
	ElseIf meter == 1
		Return "arousal"
	ElseIf meter == 2
		Return "fhu_total"
	ElseIf meter == 3
		Return "fhu_vaginal"
	ElseIf meter == 4
		Return "fhu_anal"
	ElseIf meter == 5
		Return "fhu_oral"
	ElseIf meter == 6
		Return "wt_vaginal"
	ElseIf meter == 7
		Return "wt_anal"
	ElseIf meter == 8
		Return "wt_oral"
	EndIf
	Return "milk"
EndFunction

; Which colors its drawn fills have: willpower, arousal, cum, wear and tear, milk
Int Function _meterFamily(Int meter)
	If meter <= 1
		Return meter
	ElseIf meter <= 5
		Return 2
	ElseIf meter <= 8
		Return 3
	EndIf
	Return 4
EndFunction

; How close a meter is to its bad end, 0-100: willpower counts down to it
Int Function _meterHeat(Int meter, Int pct)
	If meter == 0
		Return 100 - pct
	EndIf
	Return pct
EndFunction

; The color a panel fill's tip has: its own, from 25 on yellow, from 50 orange,
; from 75 red
Int Function _panelTone(Int meter, Int pct)
	Int tone = _meterHeat(meter, pct) / 25
	If tone > 3
		tone = 3
	EndIf
	Return tone
EndFunction

String Function _panelFill(Int meter, Int tone)
	Return "panel_fill_" + _meterFamily(meter) + "_" + tone
EndFunction

; A panel fill's colors are art, so a new tone is a new widget. It comes up at
; the length the old one has, and the old one stays in _meterOverId until then,
; where _destroyMeters finds it. False when _metersGen moved under it.
Bool Function _swapPanelFill(Int meter, Int tone, Int gen)
	iWant_Widgets w = iBars.iWidgets
	Int down = PANEL_BAR_DOWN * metersScale / 100
	_meterOverId[meter] = _meterFillId[meter]
	_meterFillId[meter] = -1
	If !_loadMeterFill(meter, _panelFill(meter, tone), _meterPointX(meter, 0, down), _meterPointY(meter, 0, down), PANEL_FILL_H, 200, gen)
		Return False
	EndIf
	If _meterDrawn[meter] > 0
		Int n = _meterFillLength(meter, _meterDrawn[meter])
		w.setZoom(_meterFillId[meter], n, metersScale)
		w.setPos(_meterFillId[meter], _meterPointX(meter, n, down), _meterPointY(meter, n, down))
	EndIf
	If _meterShown[meter]
		w.setTransparency(_meterFillId[meter], 100)
	EndIf
	If gen != _metersGen
		Return False
	EndIf
	Int old = _meterOverId[meter]
	_meterOverId[meter] = -1
	w.destroy(old)
	Return True
EndFunction

; Light the frame up once. The light always ends out, whatever its row does.
Function _flashPanel(Int meter)
	iBars.iWidgets.doTransition(_meterGlowId[meter], 100, 4)
	iBars.iWidgets.doTransition(_meterGlowId[meter], 0, 10, "alpha", "none", "none", 10)
EndFunction

; Half the length of a bar's or tube's fill at a value, which is its scale too
Int Function _meterFillLength(Int meter, Int pct)
	Int n = pct * _meterFillSteps(_metersBuiltStyle) / 100
	If n == 0 && pct > 0
		n = 1
	EndIf
	Return n
EndFunction

; One piece of a drawn style, faded out like its row. Its id goes into
; ids[meter] before the next widget call lets another thread in: from then on
; _destroyMeters can take it down. False when _metersGen moved under it.
Bool Function _loadMeterLayer(Int[] ids, Int meter, String layer, Int x, Int y, Int height, Int width, Int gen)
	iWant_Widgets w = iBars.iWidgets
	Int id = w.loadLibraryWidget("misc/meters/" + layer, x, y, False)
	If gen != _metersGen
		w.destroy(id)
		Return False
	EndIf
	ids[meter] = id
	w.setSize(id, height, width)
	If _metersBuiltUpright
		; after the size: Flash would size what the turned piece covers
		w.setRotation(id, -90)
	EndIf
	w.setTransparency(id, 0)
	w.setVisible(id, 1)
	Return True
EndFunction

; The fill, empty, at the end it grows from. It is sized to its own texture
; first and only ever zoomed after that: Flash keeps one scale for both calls,
; the Prisma renderer multiplies them, and this way the two agree.
Bool Function _loadMeterFill(Int meter, String layer, Int x, Int y, Int height, Int width, Int gen)
	If !_loadMeterLayer(_meterFillId, meter, layer, x, y, height, width, gen)
		Return False
	EndIf
	Int id = _meterFillId[meter]
	If _metersBuiltStyle == STYLE_TUBES
		iBars.iWidgets.setZoom(id, metersScale, 0)
	Else
		iBars.iWidgets.setZoom(id, 0, metersScale)
	EndIf
	; labeled and panel fills are drawn in their colors
	If _metersBuiltStyle != STYLE_LABELED && _metersBuiltStyle != STYLE_PANEL
		_tintMeterFill(meter, id)
	EndIf
	Return True
EndFunction

; Bring a row to a value. False when _metersGen moved under it.
Bool Function _drawMeterValue(Int meter, Int pct, Int gen)
	iWant_Widgets w = iBars.iWidgets
	Int style = _metersBuiltStyle
	If style == STYLE_RINGS
		Return _loadMeterArc(meter, pct, gen)
	ElseIf style == STYLE_NUMBERS
		w.setText(_meterBarId[meter], pct + "%")
	ElseIf style == STYLE_IWANT
		w.setMeterPercent(_meterBarId[meter], pct)
		; willpower broken: the bar flashes on the way to 0
		If meter == 0 && pct <= 0 && _meterDrawn[meter] > 0
			w.doMeterFlash(_meterBarId[meter])
		EndIf
	Else
		If style == STYLE_PANEL
			Int oldTone = 0
			If _meterDrawn[meter] >= 0
				oldTone = _panelTone(meter, _meterDrawn[meter])
			EndIf
			Int tone = _panelTone(meter, pct)
			If tone != oldTone && !_swapPanelFill(meter, tone, gen)
				Return False
			EndIf
		EndIf
		; length and center move together, so the far end alone is seen moving
		Int id = _meterFillId[meter]
		Int n = _meterFillLength(meter, pct)
		Int center = _meterFillFrom[meter] + n
		String axis = "x"
		If _metersBuiltUpright || style == STYLE_TUBES
			center = _meterFillFrom[meter] - n
			axis = "y"
		EndIf
		; a turned fill still grows along its own x
		If style == STYLE_TUBES
			w.doTransition(id, n, FILL_FRAMES, "yscale")
		Else
			w.doTransition(id, n, FILL_FRAMES, "xscale")
		EndIf
		w.doTransition(id, center, FILL_FRAMES, axis)
		If style == STYLE_LABELED
			; the trail is ahead of a rising fill and stays behind a falling one
			Int frames = 1
			Int wait = 0
			If pct < _meterDrawn[meter]
				frames = TRAIL_FRAMES
				wait = TRAIL_WAIT
			EndIf
			w.doTransition(_meterOverId[meter], n, frames, "xscale", "regular", "out", wait)
			w.doTransition(_meterOverId[meter], center, frames, axis, "regular", "out", wait)
			_setMeterNumber(meter, pct As String, pct)
		ElseIf style == STYLE_PANEL
			_setMeterNumber(meter, pct + "%", pct)
		EndIf
	EndIf
	Return True
EndFunction

; A ring's arc is one texture per step of 5%. The new one is on screen before
; the old one goes, so the ring does not blink; the old id waits in
; _meterOverId, where _destroyMeters finds it. False when _metersGen moved
; under it.
Bool Function _loadMeterArc(Int meter, Int pct, Int gen)
	iWant_Widgets w = iBars.iWidgets
	Int step = (pct * RING_STEPS + 50) / 100
	If step == 0 && pct > 0
		step = 1
	ElseIf step == RING_STEPS && pct < 100
		step = RING_STEPS - 1
	EndIf
	; a ring has no end to grow from: _meterFillFrom holds the step its arc shows
	If _meterFillId[meter] >= 0 && _meterFillFrom[meter] == step
		Return True
	EndIf
	_meterOverId[meter] = _meterFillId[meter]
	_meterFillId[meter] = -1
	_meterFillFrom[meter] = step
	If step > 0
		Int edge = RING_SIZE * metersScale / 100
		If !_loadMeterLayer(_meterFillId, meter, "ring_" + step, _meterIconX[meter], _meterIconY[meter], edge, edge, gen)
			Return False
		EndIf
		_tintMeterFill(meter, _meterFillId[meter])
		If _meterShown[meter]
			w.setTransparency(_meterFillId[meter], 100)
		EndIf
	EndIf
	If gen != _metersGen
		Return False
	EndIf
	If _meterOverId[meter] >= 0
		Int old = _meterOverId[meter]
		_meterOverId[meter] = -1
		w.destroy(old)
	EndIf
	Return True
EndFunction

; False when _metersGen moved under it.
Bool Function _drawMeters(Bool[] wanted, Int gen)
	Int[] v = _readMeters(wanted)
	Float now = Utility.GetCurrentRealTime()
	Bool preview = now < _metersPreviewUntil
	; willpower drains only in a scene, which is when its row is up
	Bool inScene = wanted[0] && slw_interface_slove.isInScene(PlayerRef)
	Int i = 0
	While i < METER_COUNT
		If gen != _metersGen
			Return False
		EndIf
		If wanted[i] && _meterBarId[i] >= 0
			Int pct = v[i]
			Bool changed = pct != _meterDrawn[i]
			If changed
				If !_drawMeterValue(i, pct, gen)
					Return False
				EndIf
				_meterDrawn[i] = pct
			EndIf
			Int stage = _meterStage(i, pct)
			If stage != _meterIconStage[i] && !_loadMeterIcon(i, stage, gen)
				Return False
			EndIf
			; A meter never read before counts as changed, so a fresh install
			; in fade mode shows its meters once instead of nothing at all.
			Int seen = _meterSeen[i]
			Int moved = pct - seen
			If moved < 0
				moved = -moved
			EndIf
			If seen < 0 || moved >= METER_CHANGE_MIN || stage != _meterStage(i, seen)
				_meterChangedAt[i] = now
				_meterSeen[i] = pct
			ElseIf _meterChangedAt[i] > now
				; from the last session: the real-time clock restarts with the game
				_meterChangedAt[i] = 0.0
			EndIf
			Bool show = preview
			If i == 0
				show = show || (inScene && pct < 100)
			Else
				show = show || metersAlwaysShow || (_meterChangedAt[i] > 0.0 && now < _meterChangedAt[i] + metersHoldSeconds)
			EndIf
			If show != _meterShown[i]
				_fadeMeter(i, show)
			EndIf
			If changed && show && _metersBuiltStyle == STYLE_PANEL && _meterHeat(i, pct) >= PANEL_GLOW_FROM
				_flashPanel(i)
			EndIf
		EndIf
		i += 1
	EndWhile
	Return True
EndFunction

Function _fadeMeter(Int meter, Bool show)
	Int alpha = 0
	If show
		alpha = 100
	EndIf
	iBars.iWidgets.doTransition(_meterBarId[meter], alpha, METER_FADE_FRAMES)
	If _meterFillId[meter] >= 0
		iBars.iWidgets.doTransition(_meterFillId[meter], alpha, METER_FADE_FRAMES)
	EndIf
	If _meterOverId[meter] >= 0
		iBars.iWidgets.doTransition(_meterOverId[meter], alpha, METER_FADE_FRAMES)
	EndIf
	If _meterTextId[meter] >= 0
		iBars.iWidgets.doTransition(_meterTextId[meter], alpha, METER_FADE_FRAMES)
	EndIf
	If _meterIconId[meter] >= 0
		iBars.iWidgets.doTransition(_meterIconId[meter], alpha, METER_FADE_FRAMES)
	EndIf
	_meterShown[meter] = show
EndFunction

; A library widget's art is fixed at load, so a new stage means a new widget;
; stages change rarely. False when _metersGen moved under it.
Bool Function _loadMeterIcon(Int meter, Int stage, Int gen)
	iWant_Widgets w = iBars.iWidgets
	Int style = _metersBuiltStyle
	Bool glyph = (style == STYLE_TUBES || style == STYLE_RINGS) && !_metersBuiltBare
	If _meterIconId[meter] >= 0
		If glyph
			; one glyph for every stage; willpower's turns red when broken
			_meterIconStage[meter] = stage
			_tintMeterIcon(meter, stage, _meterIconId[meter])
			Return True
		EndIf
		w.destroy(_meterIconId[meter])
		_meterIconId[meter] = -1
	EndIf
	Int iconSize = _meterIconEdge(style)
	String path
	If glyph
		; bare, without the ring: these styles show the value right around it
		path = "misc/meters/glyph_" + _meterArtName(meter)
	Else
		path = _meterIconPath(meter, stage)
	EndIf
	Int id = w.loadLibraryWidget(path, _meterIconX[meter], _meterIconY[meter], False)
	If gen != _metersGen
		w.destroy(id)
		Return False
	EndIf
	_meterIconId[meter] = id
	_meterIconStage[meter] = stage
	w.setSize(id, iconSize, iconSize)
	_tintMeterIcon(meter, stage, id)
	If _meterShown[meter]
		w.setTransparency(id, 100)
	Else
		w.setTransparency(id, 0)
	EndIf
	w.setVisible(id, 1)
	Return True
EndFunction

; The stage the meter's icon shows in the Status Bars for the same value.
; Willpower has no status icon: its two stages are broken (0) and not.
Int Function _meterStage(Int meter, Int pct)
	If meter == 0
		If pct <= 0
			Return 0
		EndIf
		Return 1
	ElseIf meter == 1 || meter == 9
		Return percentToState9NotStrict(pct)
	ElseIf meter <= 5
		Return percentToState9(pct)
	EndIf
	; back from eighths, rounded: 12 -> 1, 87 -> 7
	Return (pct * 8 + 50) / 100
EndFunction

String Function _meterIconPath(Int meter, Int stage)
	If meter == 0
		; drawn by build_willpower_icon.py
		Return "slove/willpower"
	EndIf
	String base = "apropos2/oral/oral"
	If meter == 1
		base = "sla/arousal/aroused"
	ElseIf meter == 2
		base = "fhu/total/cum"
	ElseIf meter == 3
		base = "fhu/vaginal/cum"
	ElseIf meter == 4
		base = "fhu/anal/cum"
	ElseIf meter == 5
		base = "fhu/oral/cum"
	ElseIf meter == 6
		base = "apropos2/vaginal/vag"
	ElseIf meter == 7
		base = "apropos2/anal/ass"
	ElseIf meter == 9
		base = "mme/milk/milk"
	EndIf
	Return base + stage
EndFunction

; The light one of the two colors _colorMeter gives the iWant meter
Function _tintMeterFill(Int meter, Int id)
	If meter == 0
		iBars.iWidgets.setRGB(id, 200, 164, 255)
	ElseIf meter == 1
		iBars.iWidgets.setRGB(id, 255, 112, 192)
	ElseIf meter <= 5
		iBars.iWidgets.setRGB(id, 251, 245, 233)
	ElseIf meter <= 8
		iBars.iWidgets.setRGB(id, 255, 72, 72)
	Else
		iBars.iWidgets.setRGB(id, 214, 232, 255)
	EndIf
EndFunction

; Willpower purple; the others take the colors of their icons' stages:
; arousal pink, cum cream, wear and tear red. Milk is a cool white, to tell it
; from cum.
Function _colorMeter(Int meter, Int id)
	If meter == 0
		iBars.iWidgets.setMeterRGB(id, 200, 164, 255, 86, 50, 164, 255, 255, 255)
	ElseIf meter == 1
		iBars.iWidgets.setMeterRGB(id, 255, 112, 192, 128, 28, 88, 255, 255, 255)
	ElseIf meter <= 5
		iBars.iWidgets.setMeterRGB(id, 251, 245, 233, 128, 118, 100, 255, 255, 255)
	ElseIf meter <= 8
		iBars.iWidgets.setMeterRGB(id, 255, 72, 72, 128, 16, 16, 255, 255, 255)
	Else
		iBars.iWidgets.setMeterRGB(id, 214, 232, 255, 84, 104, 140, 255, 255, 255)
	EndIf
EndFunction

Function _tintMeterIcon(Int meter, Int stage, Int id)
	If meter == 0
		If stage == 0
			; broken
			iBars.iWidgets.setRGB(id, 255, 96, 96)
		Else
			iBars.iWidgets.setRGB(id, 255, 255, 255)
		EndIf
	ElseIf meter == 1
		iBars.iWidgets.setRGB(id, 255, 140, 202)
	ElseIf meter <= 5
		iBars.iWidgets.setRGB(id, 251, 245, 233)
	ElseIf meter <= 8
		iBars.iWidgets.setRGB(id, 255, 114, 114)
	Else
		iBars.iWidgets.setRGB(id, 253, 255, 245)
	EndIf
EndFunction

; ---------------------------------------------------------------------------
; Position editor (SLWidgetsMenu.dll, through slw_bridge)
;
; The DLL reads the whole layout as ONE string and writes through the setters
; the MCM uses, so iWant's arrays are only ever touched from the scripts.
; Player bars 0-3 go straight to iWant, as iWant's own MCM does. The NPC bars
; and the meter stack belong to their anchors (_layoutNpcBars, setMetersLayout),
; which is why the DLL moves those as a group and never bar by bar.
;
; Layout string: "v=2|b0=x,y,type,size,visible|...|b9=...
;   |npc=x,y,stride|n1=name ... n8=name|meters=x,y,scale,rows,always
;   |sp=icon spacing percent (0: out of reach)"
; The bars' icons come on their own (editorBarIcons), read only while the
; page shows them: they cost a call into iWant per seat.
; The version is the DLL's Layout::kVersion: bump both when a field changes.
; A new key needs no bump, since the DLL skips keys it does not know (sp, 3.4.1).
; ---------------------------------------------------------------------------

String Function editorLayout()
	If !iBars || !iBars.isReady()
		Return ""
	EndIf
	String s = "v=2"
	Int bar = 0
	While bar < iBars.TOTAL_STATUS_BARS
		s += "|b" + bar + "=" + iBars._getBarX(bar) + "," + iBars._getBarY(bar) + "," + iBars._getBarType(bar) + "," + iBars._getBarIconSize(bar) + "," + _editorBarVisible(bar)
		bar += 1
	EndWhile
	s += "|npc=" + npcGroupX + "," + npcGroupY + "," + npcVerticalSpacing
	Int nslot = 1
	While nslot < getSlotCount()
		s += "|n" + nslot + "=" + _editorSlotName(nslot)
		nslot += 1
	EndWhile
	s += "|meters=" + metersX + "," + metersY + "," + metersScale + "," + _editorMeterRows() + "," + (metersAlwaysShow As Int)
	s += "|sp=" + getIconSpacing()
	; 4.0.0: what iWant's own MCM held per bar. o<bar>=auto-hide 0/1, seconds,
	; skip hidden 0/1, hotkey (-1 none), key mode (0 off, 1 toggle, 2 hold)
	bar = 0
	While bar < 4
		s += "|o" + bar + "=" + (iBars._getBarShowOnChange(bar) As Int) + "," + iBars._getBarAutoHideTime(bar) + "," + (iBars._getBarHideOnAlpha0(bar) As Int) + "," + iBars._getBarHotkey(bar) + "," + iBars.getBarKeyMode(bar)
		bar += 1
	EndWhile
	Return s
EndFunction

; The icons of the player bars: "v=1|ic=bar,seat,icon id,label|..."
String Function editorBarIcons()
	If !iBars || !iBars.isReady()
		Return ""
	EndIf
	Return "v=1" + _editorBarIcons()
EndFunction

; The icons seated in the player bars, labelled as iWant labels them ("name -
; mod"). A released icon keeps its seat until the next draw scrubs it, and its
; label already reads "No Icon - No Icon", so it is left out.
String Function _editorBarIcons()
	String s = ""
	Int perBar = iBars.ICONS_PER_STATUS_BAR
	Int bar = 0
	While bar < 4
		Int seat = 0
		While seat < perBar
			Int icon = iBars._getBarIcon(bar, seat)
			If icon >= 0
				String label = iBars._getIconLabel(icon)
				If label != ""
					s += "|ic=" + bar + "," + seat + "," + icon + "," + label
				EndIf
			EndIf
			seat += 1
		EndWhile
		bar += 1
	EndWhile
	Return s
EndFunction

Int Function _editorBarVisible(Int bar)
	If hasBarsAPI()
		Return iBars.getBarVisible(bar) As Int
	EndIf
	Return 1
EndFunction

String Function _editorSlotName(Int slot)
	Actor a = config.getNpcSlot(slot)
	If a
		Return a.GetDisplayName()
	EndIf
	Return ""
EndFunction

Int Function _editorMeterRows()
	Bool[] wanted = Utility.CreateBoolArray(METER_COUNT, False)
	Int mask = _wantedMeters(wanted)
	Int rows = 0
	Int i = 0
	While i < METER_COUNT
		If wanted[i]
			rows += 1
		EndIf
		i += 1
	EndWhile
	Return rows
EndFunction

; The last signature of each iWant bar, from the 3.4.2 placement of idle
; stages. Unused since 4.0.0 (the engine places every stage itself); kept so
; the saves that hold it load clean.
Int[] _barSig

Function editorSetBarPos(Int bar, Int x, Int y)
	If !iBars || !iBars.isReady() || bar < 0 || bar > 3
		Return
	EndIf
	markLayoutEdited(bar)
	iBars._setBarX(bar, x)
	iBars._setBarY(bar, y)
	iBars._drawBar(bar)
EndFunction

; Icon moves in the player bars. The engine remembers a move by the icon's
; name (a pin, slw_bars._pins), so it lasts over loads and reloads, and the
; seat of a moved icon that is away stays free for it. Each move acts
; only while the icon still sits where the page saw it, so a list that went
; stale cannot move another icon. _setBarIcon clears an icon from every other
; seat before it seats it, and sizes it to its new bar.

; Swaps the icon with the next icon toward dir (-1 earlier, 1 later) in its
; bar; empty seats between are skipped, as the bar draws without them.
Function editorMoveIconInBar(Int bar, Int seat, Int icon, Int dir)
	If !iBars || !iBars.isReady() || bar < 0 || bar > 3 || icon < 0 || (dir != -1 && dir != 1)
		Return
	EndIf
	Int perBar = iBars.ICONS_PER_STATUS_BAR
	If seat < 0 || seat >= perBar || iBars._getBarIcon(bar, seat) != icon
		Return
	EndIf
	Int other = -1
	Int t = seat + dir
	While t >= 0 && t < perBar && other < 0
		Int candidate = iBars._getBarIcon(bar, t)
		If candidate >= 0
			other = candidate
		Else
			t += dir
		EndIf
	EndWhile
	If other < 0
		Return
	EndIf
	markLayoutEdited(5)
	; seating the icon on its neighbour's seat swaps the two
	iBars._setBarIcon(bar, t, icon)
	iBars._drawBar(bar)
EndFunction

; Moves the icon to the first free seat of another player bar
Function editorMoveIconToBar(Int bar, Int seat, Int icon, Int target)
	If !iBars || !iBars.isReady() || bar < 0 || bar > 3 || target < 0 || target > 3 || target == bar || icon < 0
		Return
	EndIf
	If seat < 0 || seat >= iBars.ICONS_PER_STATUS_BAR || iBars._getBarIcon(bar, seat) != icon
		Return
	EndIf
	Int free = iBars._nextFreeBarPosition(target)
	If free < 0
		Return
	EndIf
	markLayoutEdited(5)
	iBars._setBarIcon(target, free, icon)
	iBars._drawBar(bar)
	iBars._drawBar(target)
EndFunction

Function editorSetBarSize(Int bar, Int size)
	If !iBars || !iBars.isReady() || bar < 0 || bar > 3
		Return
	EndIf
	markLayoutEdited(bar)
	iBars._setBarIconSize(bar, size)
	iBars._resizeBar(bar)
	iBars._drawBar(bar)
EndFunction

; iWant's bar types, as its MCM applies them (the resize covers an orbit's
; double-sized center icon)
Function editorSetBarType(Int bar, Int type)
	If !iBars || !iBars.isReady() || bar < 0 || bar > 3
		Return
	EndIf
	markLayoutEdited(bar)
	iBars._setBarType(bar, type)
	iBars._resizeBar(bar)
	iBars._drawBar(bar)
EndFunction

; The player bars' own options (4.0.0; iWant's MCM had them). Auto-hide: the
; bar's icons come up on a change and fade seconds later. Skip hidden: an
; icon at alpha 0 leaves no gap. Hotkey mode 1 toggles the bar, 2 shows it
; while held.
Function editorSetBarAutoHide(Int bar, Bool on, Int seconds)
	If !iBars || !iBars.isReady() || bar < 0 || bar > 3
		Return
	EndIf
	markLayoutEdited(bar)
	iBars._setBarAutoHideTime(bar, clampInt(seconds, 1, 600))
	iBars._setBarShowOnChange(bar, on)
	; every icon of the bar shows again, and an auto-hide bar starts its count
	_reloadOwed = True
	_refreshSoon(REFRESH_SOON)
EndFunction

Function editorSetBarSkipHidden(Int bar, Bool on)
	If !iBars || !iBars.isReady() || bar < 0 || bar > 3
		Return
	EndIf
	markLayoutEdited(bar)
	iBars._setBarHideOnAlpha0(bar, on)
	iBars._drawBar(bar)
EndFunction

Function editorSetBarHotkey(Int bar, Int hotkey, Int mode)
	If !iBars || !iBars.isReady() || bar < 0 || bar > 3 || mode < 0 || mode > 2
		Return
	EndIf
	markLayoutEdited(bar)
	iBars.setBarHotkey(bar, hotkey, mode)
EndFunction

Function editorSetNpcGroup(Int x, Int y)
	setNpcGroupPos(x, y)
	_layoutNpcBars()
EndFunction

Function editorSetNpcSpacing(Int v)
	setNpcVerticalSpacing(v)
EndFunction

; The icon step of line bars, as a percent of the icon size (150 was iWant's
; own): how far a bar puts each icon from the one before. One value for every
; bar, kept by slw_bars in the save.
Int Property ICON_SPACING_MIN = 80 AutoReadOnly Hidden  ; Layout::kMinIconSpacing in the DLL
Int Property ICON_SPACING_MAX = 300 AutoReadOnly Hidden

; 0 while the bars are not up
Int Function getIconSpacing()
	If !iBars || !iBars.isReady()
		Return 0
	EndIf
	Return iBars.getSpacing()
EndFunction

; Sets it and redraws every bar; False while the bars are not up
Bool Function setIconSpacing(Int percent)
	If !iBars || !iBars.isReady()
		Return False
	EndIf
	markLayoutEdited(4)
	iBars.setSpacing(clampInt(percent, ICON_SPACING_MIN, ICON_SPACING_MAX))
	; the width of the NPC columns follows it; the pass moves the labels along
	_pushNpcBarLayout()
	iBars._drawAllBars()
	Return True
EndFunction

Function editorSetIconSpacing(Int percent)
	setIconSpacing(percent)
EndFunction

; The stack rebuilds on the next pass; ask for one now rather than waiting out
; the interval, so the move shows while the editor is still open.
Function editorSetMeters(Int x, Int y, Int scale)
	setMetersLayout(x, y, scale)
	_refreshSoon(0.2)
EndFunction

; A switch flipped on the SKSE menu's Toggles page. The MCM runs
; toggleUpdateWidgets once when it closes; the SKSE menu has no close the
; scripts can see, so each switch owes the pass and the next update pass
; serves it, which never runs two at once however fast the switches are
; clicked.
Bool _togglePassOwed = False

Function requestTogglePass()
	_togglePassOwed = True
	_refreshSoon(0.2)
EndFunction

; A player bar from a settings preset: all four values at once, one redraw
Function presetSetBar(Int bar, Int x, Int y, Int size, Int type)
	If !iBars || !iBars.isReady() || bar < 0 || bar > 3
		Return
	EndIf
	iBars._setBarX(bar, x)
	iBars._setBarY(bar, y)
	iBars._setBarIconSize(bar, size)
	iBars._setBarType(bar, type)
	iBars._resizeBar(bar)
	iBars._drawBar(bar)
EndFunction

; Presets loaded or saved on the SKSE menu's Presets page. Loading one
; releases and registers every icon again; the MCM does that in menu mode,
; with the update loop waiting, but the SKSE menu does not stop the loop.
; So a load is owed and the next update pass serves it, never alongside
; another pass, and a save waits its turn behind it rather than reading a
; half-applied load. While the mod is switched off no pass runs, and none
; can collide either.
String _presetOwed = ""
String _presetSaveOwed = ""

Function requestPresetLoad(String presetName)
	If config.slw_stopped
		config.applySettingsPreset(presetName)
		Return
	EndIf
	_presetOwed = presetName
	_refreshSoon(0.2)
EndFunction

Function requestPresetSave(String presetName)
	If config.slw_stopped
		config.savePresetAs(presetName)
		Return
	EndIf
	_presetSaveOwed = presetName
	_refreshSoon(0.2)
EndFunction

; A preset was loaded another way (the MCM): it supersedes a load still owed
Function forgetOwedPresetLoad()
	_presetOwed = ""
EndFunction

; Work the SKSE menu's General page owes the update pass: a widget reload
; (a new colour preset) and a module recheck (re-detecting installed mods).
; The MCM did both in menu mode with the loop waiting; served in the pass they
; never run alongside another one.
Bool _reloadOwed = False
Bool _recheckOwed = False

Function requestReload()
	_reloadOwed = True
	_refreshSoon(0.2)
EndFunction

Function requestModuleRecheck()
	_recheckOwed = True
	_refreshSoon(0.2)
EndFunction

; NPC label and slot work from the SKSE menu's NPC Tracking page: destroying
; and recreating labels or releasing a slot's icons while a pass draws the
; same slot left a stray label, so the values are stored at once and the
; widget work is owed to the next pass. With the mod off no pass runs and
; none can collide: the work is done at once, as the MCM did.
Bool _labelsOwed = False
Bool[] _npcReleaseOwed

Function requestLabelRebuild()
	If config.slw_stopped
		refreshAllNpcLabelStyles()
		Return
	EndIf
	_labelsOwed = True
	_refreshSoon(0.2)
EndFunction

Function requestNpcRelease(Int slot)
	If slot < 1 || slot > 8
		Return
	EndIf
	If config.slw_stopped
		releaseNpcSlot(slot)
		Return
	EndIf
	If !_npcReleaseOwed || _npcReleaseOwed.Length < 9
		_npcReleaseOwed = new Bool[9]
	EndIf
	_npcReleaseOwed[slot] = True
	_refreshSoon(0.2)
EndFunction

; The offsets only; the label is rebuilt where it is owed
Function storeNpcLabelOffset(Int slot, Int x, Int y)
	If slot == 1
		npc1_labelOffsetX = x
		npc1_labelOffsetY = y
	ElseIf slot == 2
		npc2_labelOffsetX = x
		npc2_labelOffsetY = y
	ElseIf slot == 3
		npc3_labelOffsetX = x
		npc3_labelOffsetY = y
	ElseIf slot >= 4 && slot <= 8
		_ensureLabelOffsets()
		_labelOffX[slot] = x
		_labelOffY[slot] = y
	EndIf
EndFunction
