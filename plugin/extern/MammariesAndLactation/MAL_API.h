#pragma once

namespace MammariesAndLactation {
	enum struct InterfaceVersion : UINT8 { V1 };

	struct MALInterfaceV1 {
		//[[nodiscard]] virtual int GetPluginIndex(std::string PluginName) const noexcept = 0;
		[[nodiscard]] virtual bool RegisterPlugin(std::string PluginName) const noexcept = 0;
		[[nodiscard]] virtual bool UnregisterPlugin(std::string PluginName) const noexcept = 0;
		[[nodiscard]] virtual void DisableDefaultDialogue(std::string PluginName, bool Disable) const noexcept = 0;
		[[nodiscard]] virtual void ChangeActorLactationCurve(RE::Actor* akFemale, float CurveChange) const noexcept = 0;
		[[nodiscard]] virtual void ChangeActorLactationMultiplier(RE::Actor* akFemale, float MultChange) const noexcept = 0;
		[[nodiscard]] virtual void ChangeActorLactationAidTimer(RE::Actor* akFemale, int TimerChange, bool OverrideLimit = false) const noexcept = 0;
		[[nodiscard]] virtual void ChangeActorStoredMilk(RE::Actor* akFemale, float MilkChange, bool AddToTotalProduced = true) const noexcept = 0;
		[[nodiscard]] virtual bool GetActorIsLactating(RE::Actor* akFemale) const noexcept = 0;
		[[nodiscard]] virtual bool GetActorIsPregnant(RE::Actor* akFemale) const noexcept = 0;
		[[nodiscard]] virtual bool GetActorShouldLactate(RE::Actor* akFemale) const noexcept = 0;
		[[nodiscard]] virtual float GetActorStoredMilk(RE::Actor* akFemale) const noexcept = 0;
		[[nodiscard]] virtual float GetActorStoredMilkLimit(RE::Actor* akFemale) const noexcept = 0;
		[[nodiscard]] virtual int GetActorMilkFullness(RE::Actor* akFemale) const noexcept = 0; //int is percentage (ie: 40 = 40% full)
		[[nodiscard]] virtual double GetActorTotalMilkProduced(RE::Actor* akFemale) const noexcept = 0;
		[[nodiscard]] virtual void LockMilkPump(RE::TESObjectREFR* PumpObject) const noexcept = 0;
		[[nodiscard]] virtual void UnlockMilkPump(RE::TESObjectREFR* PumpObject) const noexcept = 0;
		[[nodiscard]] virtual void RegisterNPC(RE::Actor* akFemale) const noexcept = 0;
		[[nodiscard]] virtual void UnregisterNPC(RE::Actor* akFemale) const noexcept = 0;
	};

	[[nodiscard]] inline void* RequestAPI(InterfaceVersion thisInterface = InterfaceVersion::V1) {
		auto ModuleHandle = GetModuleHandle("MammariesAndLactation.dll");
		if (!ModuleHandle) {
			return nullptr;
		}

		using RequestFn = void* (*)(InterfaceVersion);
		auto fn = reinterpret_cast<RequestFn>(GetProcAddress(ModuleHandle, "RequestMALRAPI"));
		return fn ? fn(thisInterface) : nullptr;
	}
}