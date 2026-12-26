#include "Mal.h"

#include "MAL_API.h"

namespace Mal
{
	namespace
	{
		using Interface = MammariesAndLactation::MALInterfaceV1;

		constexpr auto kScript = "slw_bridge"sv;

		// The first version with this interface. An older DLL is left alone: a
		// table of functions in another order would be called blindly.
		constexpr REL::Version kMinVersion{ 2, 0, 0, 0 };

		const Interface* Request()
		{
			const auto dll = ::GetModuleHandleW(L"MammariesAndLactation.dll");
			if (!dll) {
				return nullptr;
			}
			const auto* data = reinterpret_cast<const SKSE::PluginVersionData*>(::GetProcAddress(dll, "SKSEPlugin_Version"));
			const auto  version = data ? data->GetPluginVersion() : REL::Version{};
			if (version < kMinVersion) {
				logger::warn("Mammaries And Lactation {} is older than {}: not used", version, kMinVersion);
				return nullptr;
			}
			// 2.0.0 exports the first name; the header handed out with it asks for the second
			using RequestFn = void* (*)(MammariesAndLactation::InterfaceVersion);
			auto request = reinterpret_cast<RequestFn>(::GetProcAddress(dll, "RequestMALAPI"));
			if (!request) {
				request = reinterpret_cast<RequestFn>(::GetProcAddress(dll, "RequestMALRAPI"));
			}
			const auto* api = request ? static_cast<const Interface*>(request(MammariesAndLactation::InterfaceVersion::V1)) : nullptr;
			if (api) {
				logger::info("Mammaries And Lactation {} connected", version);
			} else {
				logger::warn("Mammaries And Lactation {} does not offer its API: no milk from it", version);
			}
			return api;
		}

		// Asked for once, on the first call from a script: every plugin is loaded by then
		const Interface* Api()
		{
			static const Interface* const api = Request();
			return api;
		}

		bool HasMalApi(RE::StaticFunctionTag*)
		{
			return Api() != nullptr;
		}

		// Stored milk and the most the actor can hold, both 0 for one MAL does not
		// track. Always two numbers: an empty array would reach the script as None.
		std::vector<float> GetMalMilk(RE::StaticFunctionTag*, RE::Actor* a_actor)
		{
			std::vector<float> milk{ 0.0f, 0.0f };
			const auto*        api = a_actor ? Api() : nullptr;
			if (!api) {
				return milk;
			}
			// the limit first: MAL logs a line for each question, so one is enough for an actor it does not track
			const auto limit = api->GetActorStoredMilkLimit(a_actor);
			if (!(limit > 0.0f)) {  // NaN too
				return milk;
			}
			const auto stored = api->GetActorStoredMilk(a_actor);
			milk[0] = stored > 0.0f ? stored : 0.0f;
			milk[1] = limit;
			return milk;
		}
	}

	bool Register(RE::BSScript::IVirtualMachine* a_vm)
	{
		if (!a_vm) {
			return false;
		}
		a_vm->RegisterFunction("HasMalApi"sv, kScript, HasMalApi, true);
		// On the main thread, like MAL's own natives: its actor map has no lock
		a_vm->RegisterFunction("GetMalMilk"sv, kScript, GetMalMilk);
		return true;
	}
}
