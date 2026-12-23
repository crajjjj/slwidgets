Scriptname slw_system_alias extends ReferenceAlias
import slw_util

slw_config Property config Auto

Event onPlayerLoadGame()
	slw_log.InitLog()
	slw_log.WriteLog("System_alias: Game reload event")
	config.moduleSetup()
	config.widget_controller.startUpdates()
	; after the controller is set up for the session: the bars call it back
	; once iWant Widgets is found
	slw_bars bars = config.getBars()
	If bars
		bars.gameLoad()
	Else
		slw_log.WriteLog("System_alias: slw_bars is not on the modules quest, the plugin is older than the scripts", 2)
	EndIf
	slw_log.WriteLog("System_alias: startup complete, updates started")
endEvent
