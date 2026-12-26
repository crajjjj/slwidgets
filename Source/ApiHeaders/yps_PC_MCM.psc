Scriptname yps_PC_MCM extends Quest
{SL Widgets compile stub for YPS Immersive Fashion's menu script
(yps-ImmersivePiercing.esp, quest YPS01 0x73BC). Only the switches
slw_interface_yps reads, declared as in YPS 6.9.2 (there it extends
SKI_ConfigBase). The cast and the reads resolve by name at runtime; never
shipped (YPS ships the real script).}

bool property HairControlEnabled = true auto
bool property PubicHairEnabled = false auto
bool property ArmpitHairEnabled = false auto
