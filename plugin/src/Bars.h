#pragma once

// The status bar engine behind the slw_barcore natives (the engine itself is
// BarsEngine.h). It holds no widgets: slw_bars loads them through iWant Widgets
// and applies the calls TakeOps hands out. Every function here takes the one
// engine lock, so it may be called from any thread.

namespace Bars
{
	// The slw_barcore natives. Registered at load whether or not the framework is there.
	bool Register(RE::BSScript::IVirtualMachine* a_vm);

	// Empties the engine, pins included: the VM is reset and the script fills it again.
	void Clear();

	// Real seconds since the game started, the clock of Utility.GetCurrentRealTime
	double Now();

	// Marks every bar for a redraw
	void Redraw();
}
