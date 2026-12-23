#include "Bars.h"

#include "BarsEngine.h"

namespace Bars
{
	namespace
	{
		constexpr auto kScript = "slw_barcore"sv;
		constexpr std::int32_t kVersion = 1;

		// natives arrive from any VM thread at once
		std::mutex g_lock;
		Engine     g_engine;

		using Tag = RE::StaticFunctionTag;
		using Lock = std::scoped_lock<std::mutex>;

		std::string_view View(const RE::BSFixedString& a_text)
		{
			const auto* text = a_text.data();
			return text ? std::string_view{ text } : std::string_view{};
		}

		std::int32_t GetVersion(Tag*)
		{
			return kVersion;
		}

		void Reset(Tag*, std::int32_t a_barCount, std::int32_t a_seatsPerBar, std::int32_t a_autoBars)
		{
			const Lock lock(g_lock);
			g_engine.Reset(a_barCount, a_seatsPerBar, a_autoBars);
		}

		void SetBar(Tag*, std::int32_t a_bar, std::int32_t a_x, std::int32_t a_y, std::int32_t a_type, std::int32_t a_size, std::int32_t a_flags, std::int32_t a_autoHideSeconds)
		{
			const Lock lock(g_lock);
			g_engine.SetBar(a_bar, a_x, a_y, a_type, a_size, a_flags, a_autoHideSeconds);
		}

		std::int32_t GetBar(Tag*, std::int32_t a_bar, std::int32_t a_what)
		{
			const Lock lock(g_lock);
			return g_engine.GetBar(a_bar, a_what);
		}

		void SetBarVisible(Tag*, std::int32_t a_bar, bool a_visible)
		{
			const Lock lock(g_lock);
			g_engine.SetBarVisible(a_bar, a_visible);
		}

		float GetBarLastChange(Tag*, std::int32_t a_bar)
		{
			const Lock lock(g_lock);
			return static_cast<float>(g_engine.GetBarLastChange(a_bar));
		}

		void SetSpacing(Tag*, std::int32_t a_percent)
		{
			const Lock lock(g_lock);
			g_engine.SetSpacing(a_percent);
		}

		std::int32_t GetSpacing(Tag*)
		{
			const Lock lock(g_lock);
			return g_engine.GetSpacing();
		}

		std::int32_t AddIcon(Tag*, RE::BSFixedString a_name, std::vector<RE::BSFixedString> a_files, std::vector<std::int32_t> a_r,
			std::vector<std::int32_t> a_g, std::vector<std::int32_t> a_b, std::vector<std::int32_t> a_a, std::int32_t a_bar, std::int32_t a_altBar)
		{
			// the arrays may differ in length: only the stages all of them describe
			const auto count = std::min({ a_files.size(), a_r.size(), a_g.size(), a_b.size(), a_a.size(), static_cast<std::size_t>(Engine::kMaxStages) });
			std::vector<StageInit> stages(count);
			for (std::size_t i = 0; i < count; ++i) {
				stages[i].hasFile = !View(a_files[i]).empty();
				stages[i].r = a_r[i];
				stages[i].g = a_g[i];
				stages[i].b = a_b[i];
				stages[i].a = a_a[i];
			}
			const Lock lock(g_lock);
			return g_engine.AddIcon(View(a_name), stages, a_bar, a_altBar);
		}

		void SetIconWidget(Tag*, std::int32_t a_icon, std::int32_t a_stage, std::int32_t a_widget)
		{
			const Lock lock(g_lock);
			g_engine.SetIconWidget(a_icon, a_stage, a_widget);
		}

		void FinishIcon(Tag*, std::int32_t a_icon)
		{
			const auto now = Now();
			const Lock lock(g_lock);
			g_engine.FinishIcon(a_icon, now);
		}

		bool RemoveIcon(Tag*, RE::BSFixedString a_name)
		{
			const Lock lock(g_lock);
			return g_engine.RemoveIcon(View(a_name));
		}

		bool SetStatus(Tag*, RE::BSFixedString a_name, std::int32_t a_stage)
		{
			const auto now = Now();
			const Lock lock(g_lock);
			return g_engine.SetStatus(View(a_name), a_stage, now);
		}

		std::int32_t FindIcon(Tag*, RE::BSFixedString a_name)
		{
			const Lock lock(g_lock);
			return g_engine.FindIcon(View(a_name));
		}

		RE::BSFixedString GetIconName(Tag*, std::int32_t a_icon)
		{
			std::string name;
			{
				const Lock lock(g_lock);
				name = g_engine.GetIconName(a_icon);
			}
			return RE::BSFixedString{ name };
		}

		std::int32_t GetIconInfo(Tag*, std::int32_t a_icon, std::int32_t a_what, std::int32_t a_arg)
		{
			const Lock lock(g_lock);
			return g_engine.GetIconInfo(a_icon, a_what, a_arg);
		}

		std::int32_t GetSeat(Tag*, std::int32_t a_bar, std::int32_t a_seat)
		{
			const Lock lock(g_lock);
			return g_engine.GetSeat(a_bar, a_seat);
		}

		std::int32_t NextFreeSeat(Tag*, std::int32_t a_bar)
		{
			const Lock lock(g_lock);
			return g_engine.NextFreeSeat(a_bar);
		}

		bool MoveIcon(Tag*, std::int32_t a_icon, std::int32_t a_bar, std::int32_t a_seat)
		{
			const Lock lock(g_lock);
			return g_engine.MoveIcon(a_icon, a_bar, a_seat);
		}

		RE::BSFixedString GetPins(Tag*)
		{
			std::string pins;
			{
				const Lock lock(g_lock);
				pins = g_engine.GetPins();
			}
			return RE::BSFixedString{ pins };
		}

		void SetPins(Tag*, RE::BSFixedString a_pins)
		{
			const Lock lock(g_lock);
			g_engine.SetPins(View(a_pins));
		}

		void SetPin(Tag*, RE::BSFixedString a_name, std::int32_t a_bar, std::int32_t a_seat)
		{
			const Lock lock(g_lock);
			g_engine.SetPin(View(a_name), a_bar, a_seat);
		}

		void ApplyPins(Tag*)
		{
			const Lock lock(g_lock);
			g_engine.ApplyPins();
		}

		void RedrawNative(Tag*)
		{
			Redraw();
		}

		// An empty vector reaches Papyrus as None, which is the "nothing owed" slw_bars tests for
		std::vector<std::int32_t> TakeOps(Tag*, std::int32_t a_maxOps)
		{
			const auto now = Now();
			const Lock lock(g_lock);
			return g_engine.TakeOps(a_maxOps, now);
		}
	}

	double Now()
	{
		// what Utility.GetCurrentRealTime divides by 1000: the script compares the two
		return static_cast<double>(RE::GetDurationOfApplicationRunTime()) / 1000.0;
	}

	void Clear()
	{
		const Lock lock(g_lock);
		g_engine.Clear();
	}

	void Redraw()
	{
		const Lock lock(g_lock);
		g_engine.Redraw();
	}

	bool Register(RE::BSScript::IVirtualMachine* a_vm)
	{
		if (!a_vm) {
			return false;
		}
		// Nothing here touches the game, and the lock is held for a moment only, so
		// every native runs on the calling VM thread instead of waiting a frame.
		a_vm->RegisterFunction("GetVersion"sv, kScript, GetVersion, true);
		a_vm->RegisterFunction("Reset"sv, kScript, Reset, true);
		a_vm->RegisterFunction("SetBar"sv, kScript, SetBar, true);
		a_vm->RegisterFunction("GetBar"sv, kScript, GetBar, true);
		a_vm->RegisterFunction("SetBarVisible"sv, kScript, SetBarVisible, true);
		a_vm->RegisterFunction("GetBarLastChange"sv, kScript, GetBarLastChange, true);
		a_vm->RegisterFunction("SetSpacing"sv, kScript, SetSpacing, true);
		a_vm->RegisterFunction("GetSpacing"sv, kScript, GetSpacing, true);
		a_vm->RegisterFunction("AddIcon"sv, kScript, AddIcon, true);
		a_vm->RegisterFunction("SetIconWidget"sv, kScript, SetIconWidget, true);
		a_vm->RegisterFunction("FinishIcon"sv, kScript, FinishIcon, true);
		a_vm->RegisterFunction("RemoveIcon"sv, kScript, RemoveIcon, true);
		a_vm->RegisterFunction("SetStatus"sv, kScript, SetStatus, true);
		a_vm->RegisterFunction("FindIcon"sv, kScript, FindIcon, true);
		a_vm->RegisterFunction("GetIconName"sv, kScript, GetIconName, true);
		a_vm->RegisterFunction("GetIconInfo"sv, kScript, GetIconInfo, true);
		a_vm->RegisterFunction("GetSeat"sv, kScript, GetSeat, true);
		a_vm->RegisterFunction("NextFreeSeat"sv, kScript, NextFreeSeat, true);
		a_vm->RegisterFunction("MoveIcon"sv, kScript, MoveIcon, true);
		a_vm->RegisterFunction("GetPins"sv, kScript, GetPins, true);
		a_vm->RegisterFunction("SetPins"sv, kScript, SetPins, true);
		a_vm->RegisterFunction("SetPin"sv, kScript, SetPin, true);
		a_vm->RegisterFunction("ApplyPins"sv, kScript, ApplyPins, true);
		a_vm->RegisterFunction("Redraw"sv, kScript, RedrawNative, true);
		a_vm->RegisterFunction("TakeOps"sv, kScript, TakeOps, true);
		return true;
	}
}
