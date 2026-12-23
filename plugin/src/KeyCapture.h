#pragma once

// "Press a key": one capture for every hotkey row of the menu. A row arms it
// under a name of its own, the framework's input callback takes the next key
// press, and the row collects it on a later frame. Escape is never taken: the
// framework closes its menu on it.

namespace KeyCapture
{
	constexpr int kNone = -2;  // nothing captured (-1 is "no hotkey", a value a row holds)

	// Once, when the pages are registered; the callback lives as long as the game
	void Register();

	void Arm(std::string_view a_owner);
	// True while a_owner waits for its key. The armed row calls this every frame
	// it is drawn: a capture whose row is not drawn any more ends by itself, so a
	// key typed elsewhere is not taken for the hotkey.
	bool Armed(std::string_view a_owner);
	void Cancel();
	// Also drops a key captured and not collected yet
	void Reset();

	// The key captured for a_owner (a DirectInput scan code), once; else kNone
	int Take(std::string_view a_owner);

	// "F5", "Left Shift", "none" for a negative code
	std::string KeyName(int a_code);
}
