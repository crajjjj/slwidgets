Scriptname slw_barcore Hidden
{The status bar engine in SLWidgetsMenu.dll (plugin\src\Bars.cpp): which icon
 sits where, what each widget should look like, and the list of widget calls
 that gets the screen there. It holds no widget library: slw_bars loads the
 widgets through iWant Widgets and applies the calls. Nothing here is saved;
 the engine is emptied on every game load and slw_bars fills it again.
 Signatures are an interface: never change one, add a function.}

; 0 when the DLL is missing (the native is unbound). 1 = 4.0.0.
Int Function GetVersion() Global Native

; Drops every icon, seat, widget id and pending call, and sets the bar count,
; the seats per bar and how many of the first bars take icons that ask for no
; bar. Every bar starts at 0 / 0, line to the left, size 25, visible.
Function Reset(Int barCount, Int seatsPerBar, Int autoBars) Global Native

; type: 0-3 lines (left, right, up, down), 4 circle, 5 orbit, 6-9 half circles
; (lower, upper, left, right). flags: 1 = auto-hide (an icon shows on a
; change and fades after autoHideSeconds), 2 = an icon at alpha 0 takes no
; seat. Marks the bar for a redraw and a resize.
Function SetBar(Int bar, Int x, Int y, Int type, Int size, Int flags, Int autoHideSeconds) Global Native
; what: 0 x, 1 y, 2 type, 3 size, 4 flags, 5 autoHideSeconds, 6 visible (0/1)
Int Function GetBar(Int bar, Int what) Global Native
Function SetBarVisible(Int bar, Bool visible) Global Native
; real seconds (Utility.GetCurrentRealTime's clock) of the last stage change
; of an icon in the bar, 0 = none this session
Float Function GetBarLastChange(Int bar) Global Native

; Line bars step size * percent / 100 per icon, 150 = iWant's own.
Function SetSpacing(Int percent) Global Native
Int Function GetSpacing() Global Native

; A new icon, with no widgets yet. The arrays give one entry per stage (at
; most 10 are kept); an empty file is a stage with nothing to show. bar >= 0
; asks for that bar and altBar when it is full; bar -1 takes the icon's
; pinned bar, else the first of the auto bars with a free seat. Returns the
; icon id, -1 when there is no room for another icon, -2 when the name is
; taken. An icon without a seat is still loaded, it just shows nowhere.
Int Function AddIcon(String name, String[] files, Int[] r, Int[] g, Int[] b, Int[] a, Int bar, Int altBar) Global Native
; The widget iWant Widgets made for one stage of the icon. When the icon was
; removed meanwhile, the widget's destroy is queued instead.
Function SetIconWidget(Int icon, Int stage, Int widget) Global Native
; Every widget is in: queues their size, colour and alpha 0, and shows stage 0.
Function FinishIcon(Int icon) Global Native
; Queues the destroy of the icon's widgets and frees its seat. False = no
; such icon.
Bool Function RemoveIcon(String name) Global Native
; False = no such icon. The same stage again queues nothing.
Bool Function SetStatus(String name, Int stage) Global Native

Int Function FindIcon(String name) Global Native
String Function GetIconName(Int icon) Global Native
; what: 0 bar (-1 none), 1 seat, 2 shown stage, 3 widget of stage arg (-1),
; 4 alpha of stage arg, 5 number of stages
Int Function GetIconInfo(Int icon, Int what, Int arg) Global Native
; icon id in the seat, -1 empty
Int Function GetSeat(Int bar, Int seat) Global Native
Int Function NextFreeSeat(Int bar) Global Native
; Seats the icon: seat -1 = the bar's next free seat; a taken seat swaps the
; two icons. Remembers the icon's bar and order by name (the pins), so the
; move is repeated when the icon is added again. False = no room or bad ids.
Bool Function MoveIcon(Int icon, Int bar, Int seat) Global Native
; The pins as one string for the save, "name>bar>rank|name>bar>rank".
String Function GetPins() Global Native
Function SetPins(String pins) Global Native
; One pin, also for an icon that is not loaded; bar -1 forgets it. While a
; pinned icon is away, icons without a pin leave its seat free as long as any
; other seat is.
Function SetPin(String name, Int bar, Int seat) Global Native
; Seats every icon of the player bars anew by its pin, those without one after
; them, as if they were added now. Makes no pins.
Function ApplyPins() Global Native

; Marks every bar for a redraw.
Function Redraw() Global Native

; The widget calls owed, oldest first, five Ints each: op, widget, a, b, c.
; Taken calls are gone from the engine. At most maxOps calls per take; an
; empty array = nothing owed. Lays the changed bars out first.
;   1 setPos(widget, a, b)           2 setSize(widget, a, b)
;   3 setRGB(widget, a, b, c)        4 setTransparency(widget, a)
;   5 doTransition(widget, a, frames = b, delay = c)
;   6 setVisible(widget, a)          7 destroy(widget)
Int[] Function TakeOps(Int maxOps) Global Native
