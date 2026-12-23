#include "KeyCapture.h"

#include "Ui.h"

// Arm, Armed, Cancel and Take come from the render and game threads, the input
// callback from the input thread: it only touches the atomics.

namespace KeyCapture
{
	namespace
	{
		constexpr std::int64_t kGraceMs = 500;  // the armed row not drawn for this long: the page was left

		std::atomic<bool>         g_capturing{ false };
		std::atomic<int>          g_captured{ kNone };
		std::atomic<std::int64_t> g_seen{ 0 };  // steady ms when the armed row was last drawn
		std::mutex                g_lock;
		std::string               g_owner;  // the row armed, under g_lock

		std::int64_t SteadyMs()
		{
			return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
		}

		// Called by the framework for each input event; consumes the key it takes
		bool __stdcall OnInput(RE::InputEvent* a_event)
		{
			if (g_capturing.load() && SteadyMs() - g_seen.load() > kGraceMs) {
				g_capturing.store(false);
			}
			if (!g_capturing.load() || !a_event || a_event->GetEventType() != RE::INPUT_EVENT_TYPE::kButton ||
				a_event->GetDevice() != RE::INPUT_DEVICE::kKeyboard) {
				return false;
			}
			const auto* button = a_event->AsButtonEvent();
			if (!button || !button->IsDown()) {
				return false;
			}
			const auto code = static_cast<int>(button->GetIDCode());
			if (code == 0x01) {
				return false;
			}
			g_captured.store(code);
			g_capturing.store(false);
			return true;
		}
	}

	void Register()
	{
		SKSEMenuFramework::AddInputEvent(&OnInput);
	}

	void Arm(std::string_view a_owner)
	{
		{
			std::scoped_lock lock{ g_lock };
			g_owner = std::string{ a_owner };
		}
		g_captured.store(kNone);
		g_seen.store(SteadyMs());
		g_capturing.store(true);
	}

	bool Armed(std::string_view a_owner)
	{
		if (!g_capturing.load()) {
			return false;
		}
		std::scoped_lock lock{ g_lock };
		if (g_owner != a_owner) {
			return false;
		}
		g_seen.store(SteadyMs());
		return true;
	}

	void Cancel()
	{
		g_capturing.store(false);
	}

	void Reset()
	{
		g_capturing.store(false);
		g_captured.store(kNone);
	}

	int Take(std::string_view a_owner)
	{
		if (g_captured.load() == kNone) {
			return kNone;
		}
		std::scoped_lock lock{ g_lock };
		return g_owner == a_owner ? g_captured.exchange(kNone) : kNone;
	}

	std::string KeyName(int a_code)
	{
		static const std::unordered_map<int, const char*> kNames{
			{ 0x02, "1" }, { 0x03, "2" }, { 0x04, "3" }, { 0x05, "4" }, { 0x06, "5" }, { 0x07, "6" }, { 0x08, "7" }, { 0x09, "8" }, { 0x0A, "9" }, { 0x0B, "0" },
			{ 0x0C, "-" }, { 0x0D, "=" }, { 0x0E, "Backspace" }, { 0x0F, "Tab" },
			{ 0x10, "Q" }, { 0x11, "W" }, { 0x12, "E" }, { 0x13, "R" }, { 0x14, "T" }, { 0x15, "Y" }, { 0x16, "U" }, { 0x17, "I" }, { 0x18, "O" }, { 0x19, "P" },
			{ 0x1A, "[" }, { 0x1B, "]" }, { 0x1C, "Enter" }, { 0x1D, "Left Ctrl" },
			{ 0x1E, "A" }, { 0x1F, "S" }, { 0x20, "D" }, { 0x21, "F" }, { 0x22, "G" }, { 0x23, "H" }, { 0x24, "J" }, { 0x25, "K" }, { 0x26, "L" },
			{ 0x27, ";" }, { 0x28, "'" }, { 0x29, "`" }, { 0x2A, "Left Shift" }, { 0x2B, "\\" },
			{ 0x2C, "Z" }, { 0x2D, "X" }, { 0x2E, "C" }, { 0x2F, "V" }, { 0x30, "B" }, { 0x31, "N" }, { 0x32, "M" },
			{ 0x33, "," }, { 0x34, "." }, { 0x35, "/" }, { 0x36, "Right Shift" }, { 0x37, "Num *" }, { 0x38, "Left Alt" }, { 0x39, "Space" }, { 0x3A, "Caps Lock" },
			{ 0x3B, "F1" }, { 0x3C, "F2" }, { 0x3D, "F3" }, { 0x3E, "F4" }, { 0x3F, "F5" }, { 0x40, "F6" }, { 0x41, "F7" }, { 0x42, "F8" }, { 0x43, "F9" }, { 0x44, "F10" },
			{ 0x45, "Num Lock" }, { 0x46, "Scroll Lock" },
			{ 0x47, "Num 7" }, { 0x48, "Num 8" }, { 0x49, "Num 9" }, { 0x4A, "Num -" }, { 0x4B, "Num 4" }, { 0x4C, "Num 5" }, { 0x4D, "Num 6" }, { 0x4E, "Num +" },
			{ 0x4F, "Num 1" }, { 0x50, "Num 2" }, { 0x51, "Num 3" }, { 0x52, "Num 0" }, { 0x53, "Num ." }, { 0x57, "F11" }, { 0x58, "F12" },
			{ 0x9C, "Num Enter" }, { 0x9D, "Right Ctrl" }, { 0xB5, "Num /" }, { 0xB8, "Right Alt" }, { 0xC5, "Pause" },
			{ 0xC7, "Home" }, { 0xC8, "Up" }, { 0xC9, "Page Up" }, { 0xCB, "Left" }, { 0xCD, "Right" }, { 0xCF, "End" }, { 0xD0, "Down" }, { 0xD1, "Page Down" },
			{ 0xD2, "Insert" }, { 0xD3, "Delete" },
		};
		if (a_code < 0) {
			return "none";
		}
		const auto found = kNames.find(a_code);
		return found != kNames.end() ? std::string{ found->second } : std::format("key 0x{:02X}", a_code);
	}
}
