#include "TogglesPage.h"

#include "Bridge.h"
#include "PageCommon.h"
#include "Text.h"
#include "Translations.h"

// Render runs inside the framework's callback for the page, on its render
// thread; OnVmReset comes from the game thread. g_lock keeps them apart.

namespace Toggles
{
	namespace
	{
		using PageCommon::Colored;

		constexpr int    kVersion = 1;         // slw_config.editorToggles's "v="
		constexpr int    kInfoVersion = 1;     // slw_config.editorToggleInfo's "v="
		constexpr double kConfirmAfter = 1.5;  // seconds after a click before the list is read back
		constexpr double kInfoAfter = 3.0;     // and before the notes are: the icons follow a click on the next update pass

		enum class Kind
		{
			Section,
			Group,
			Toggle,
			Icon  // one icon of the group whose switch is the Toggle above it
		};

		struct Row
		{
			Kind        kind = Kind::Toggle;
			std::string key;    // the switch's property name; empty for headers
			std::string label;  // translated
			std::string help;   // translated
			bool        on = false;
			bool        installed = false;
			std::string source;  // the notes beside it, from g_info: the mod its icon reads
			std::string value;   // and what that mod reports for the player now
		};

		struct Info
		{
			std::string source;
			std::string value;
		};

		// Where the two columns of notes start, measured: a label's width is not
		// known before it is drawn, so each frame notes where its items ended and
		// the next frame puts the columns past the widest.
		struct Columns
		{
			float source = 0.0f;
			float value = 0.0f;
		};

		std::mutex                              g_lock;
		PageCommon::PageState                   g_page{ Bridge::Query::Toggles, "switches", "SL Widgets is not running: load a game, then Refresh." };
		std::vector<Row>                        g_rows;
		bool                                    g_have = false;
		std::unordered_map<std::string, double> g_clickedAt;  // key -> time of its last click, until a read that saw it
		std::unordered_map<std::string, Info>   g_info;       // lower-case key -> the notes beside that switch
		double                                  g_infoAt = 0.0;     // read the notes again at this time; 0 = nothing owed
		bool                                    g_infoFailed = false;  // the scripts have none to give (older than the DLL)
		Columns                                 g_columns;   // in use this frame
		Columns                                 g_measured;  // the widest ends seen this frame
		bool                                    g_loggedFault = false;

		// "v=1|s=<key>|h=<key>|t=<property>,<label key>,<help key>,<on>,<installed>|u=<the same fields>|..."
		bool Parse(std::string_view a_text, std::vector<Row>& a_out, std::string& a_error)
		{
			a_out.clear();
			bool sawVersion = false;
			for (const auto item : Text::Split(a_text, '|')) {
				const auto eq = item.find('=');
				if (eq == std::string_view::npos) {
					continue;
				}
				const auto tag = item.substr(0, eq);
				const auto value = item.substr(eq + 1);
				if (tag == "v"sv) {
					int version = 0;
					if (!Text::ToInt(value, version) || version != kVersion) {
						a_error = std::format("the scripts report toggles version {} but the DLL reads {}: install both from the same release", std::string{ value }, kVersion);
						return false;
					}
					sawVersion = true;
				} else if (tag == "s"sv || tag == "h"sv) {
					a_out.push_back({ tag == "s"sv ? Kind::Section : Kind::Group, {}, Translations::Get(value), {}, false, true });
				} else if (tag == "t"sv || tag == "u"sv) {
					const auto f = Text::Split(value, ',');
					int        on = 0, installed = 0;
					if (f.size() < 5 || f[0].empty() || !Text::ToInt(f[3], on) || !Text::ToInt(f[4], installed)) {
						a_error = "a switch entry does not read";
						return false;
					}
					a_out.push_back({ tag == "t"sv ? Kind::Toggle : Kind::Icon, std::string{ f[0] }, Translations::Get(f[1]), Translations::Get(f[2]), on != 0, installed != 0 });
				}
			}
			if (!sawVersion) {
				a_error = "no toggles version in the answer";
				return false;
			}
			return true;
		}

		// "v=1|i=<key of the switch>,<mods>,<value>|...": the value may hold commas
		bool ParseInfo(std::string_view a_text, std::unordered_map<std::string, Info>& a_out)
		{
			bool sawVersion = false;
			for (const auto item : Text::Split(a_text, '|')) {
				const auto eq = item.find('=');
				if (eq == std::string_view::npos) {
					continue;
				}
				const auto tag = item.substr(0, eq);
				const auto value = item.substr(eq + 1);
				if (tag == "v"sv) {
					int version = 0;
					if (!Text::ToInt(value, version) || version != kInfoVersion) {
						return false;
					}
					sawVersion = true;
				} else if (tag == "i"sv) {
					const auto f = Text::Fields(value, 3);
					if (f.size() == 3 && !f[0].empty()) {
						// a string the scripts build can come back in another casing than
						// the same key in the switch list
						a_out[Text::Lower(f[0])] = { std::string{ f[1] }, std::string{ f[2] } };
					}
				}
			}
			return sawVersion;
		}

		void ApplyInfo()
		{
			for (auto& row : g_rows) {
				row.source.clear();
				row.value.clear();
				if (row.key.empty() || !row.installed) {
					continue;
				}
				if (const auto info = g_info.find(Text::Lower(row.key)); info != g_info.end()) {
					row.source = info->second.source;
					row.value = info->second.value;
				}
			}
		}

		// The notes' own read: when the page comes up, on Refresh, and some time
		// after a click. No status line for it: the notes are an extra, and scripts
		// older than the DLL have none to give (one warning in the log per ask).
		void RequestInfo()
		{
			g_infoAt = 0.0;
			Bridge::Request(Bridge::Query::ToggleInfo, true);
		}

		void ServeInfo(double a_now)
		{
			std::string text, error;
			if (Bridge::Take(Bridge::Query::ToggleInfo, text, error)) {
				std::unordered_map<std::string, Info> parsed;
				g_infoFailed = !error.empty();
				if (error.empty() && ParseInfo(text, parsed)) {
					g_info = std::move(parsed);
				} else {
					g_info.clear();
				}
				ApplyInfo();
			}
			if (g_infoAt > 0.0 && a_now >= g_infoAt) {
				g_infoAt = 0.0;
				if (!g_infoFailed && !Bridge::Request(Bridge::Query::ToggleInfo, false)) {
					g_infoAt = a_now + 1.0;  // one still out: ask again after it
				}
			}
		}

		void TakeAnswer()
		{
			std::string text;
			if (!g_page.Take(text)) {
				return;
			}
			std::vector<Row> parsed;
			std::string      why;
			if (!Parse(text, parsed, why)) {
				g_page.SetStatus(why, true);
				return;
			}
			// A switch clicked after the newest read was asked for may be missing
			// from this answer: it keeps its clicked value until a read asked for
			// after the click (the one a click schedules) shows what the game holds.
			for (auto& row : parsed) {
				const auto clicked = g_clickedAt.find(row.key);
				if (clicked == g_clickedAt.end()) {
					continue;
				}
				if (clicked->second >= g_page.LastRequestAt()) {
					for (const auto& old : g_rows) {
						if (old.key == row.key) {
							row.on = old.on;
						}
					}
				} else {
					g_clickedAt.erase(clicked);
				}
			}
			g_rows = std::move(parsed);
			ApplyInfo();
			g_have = true;
			g_page.SetStatus("Switches read.", false);
		}

		// Moves on along the line to a column: a_column from the window's left,
		// never closer than one letter to the item just drawn. Notes where that
		// item ended, for the next frame's column. Relative moves only: an offset
		// from the window's edge would be off inside a group or a table.
		void NextColumn(float a_column, float& a_measured)
		{
			Ui::SameLine(0.0f, 0.0f);
			const float end = Ui::GetCursorPosX();
			a_measured = std::max(a_measured, end);
			Ui::SameLine(0.0f, std::max(a_column - end, Ui::GetFontSize()));
		}

		// a_groupOn: the switch of the group an Icon row belongs to
		void DrawToggle(std::size_t a_index, Row& a_row, bool a_groupOn, double a_now)
		{
			PageCommon::IdScope id{ static_cast<int>(a_index) };
			const std::string   tip = a_row.help + (!a_row.installed ? "\n\nNot installed." : !a_groupOn ? "\n\nThe group is switched off." : "");
			bool                value = a_row.on;
			bool                clicked = false;
			{
				PageCommon::DisabledScope disabled{ !a_row.installed || !a_groupOn };
				clicked = Ui::Checkbox(a_row.label.c_str(), &value);
			}
			PageCommon::Tooltip(tip);

			// every row ends in the first column, drawn or empty, so the columns
			// are measured before the notes arrive and do not jump when they do
			NextColumn(g_columns.source, g_measured.source);
			if (!a_row.installed) {
				// its icons are greyed out with it
				Colored(PageCommon::kHint, a_row.kind == Kind::Toggle ? "(not installed)" : "");
				return;
			}
			Colored(PageCommon::kHint, a_row.source.c_str());
			if (!a_row.value.empty()) {
				// only a mod's name that a value follows counts for the second column: a
				// group's switch lists every mod found and has no value
				NextColumn(g_columns.value, g_measured.value);
				Ui::TextUnformatted(a_row.value.c_str());
			}
			if (clicked) {
				a_row.on = value;
				g_clickedAt[a_row.key] = a_now;
				g_page.ConfirmAt(a_now + kConfirmAfter);
				g_infoAt = a_now + kInfoAfter;
				Bridge::SetToggle(a_row.key, value);
			}
		}

		void DrawRows(double a_now)
		{
			std::optional<PageCommon::IndentScope> indent;  // the switches of a group
			bool                                   groupOn = true;
			const float                            gap = Ui::GetFontSize() * 1.5f;
			g_columns = { g_measured.source + gap, g_measured.value + gap };
			g_measured = {};
			for (std::size_t i = 0; i < g_rows.size(); ++i) {
				auto& row = g_rows[i];
				if (row.kind == Kind::Section || row.kind == Kind::Group) {
					indent.reset();
				}
				switch (row.kind) {
				case Kind::Section:
					Ui::Spacing();
					Ui::Separator();
					Colored(PageCommon::kHint, row.label.c_str());
					break;
				case Kind::Group:
					Ui::Spacing();
					Ui::TextUnformatted(row.label.c_str());
					indent.emplace();
					break;
				case Kind::Toggle:
					DrawToggle(i, row, true, a_now);
					groupOn = row.on;
					break;
				case Kind::Icon:
					{
						PageCommon::IndentScope inner;
						DrawToggle(i, row, groupOn, a_now);
						break;
					}
				}
			}
		}
	}

	void Render()
	{
		try {
			std::scoped_lock lock{ g_lock };
			const double     now = Ui::GetTime();
			if (g_page.BeginFrame(now)) {
				// the page just came up (or came back): the MCM or a preset may have changed a switch meanwhile
				g_have = false;
				RequestInfo();
			}
			TakeAnswer();
			ServeInfo(now);
			if (g_page.DrawStatusLine(now)) {
				RequestInfo();
			}

			if (g_have) {
				DrawRows(now);
				Ui::Spacing();
				Ui::Separator();
			}
			Colored(PageCommon::kHint, "The player's icons, and below them the single icons of all tracked NPCs. A switch applies within a second or two, while this menu stays open. The switches of one NPC are on the NPC Tracking page, the meter switches on the Meters page.");
			Colored(PageCommon::kHint, "Beside a switch: the mod its icon reads on this install, and what that mod reports for the player now. Refresh reads it again.");
			g_page.ServeConfirm(now, false);
		} catch (const std::exception& e) {
			if (!g_loggedFault) {
				g_loggedFault = true;
				logger::error("toggles page failed: {}", e.what());
			}
		} catch (...) {
			if (!g_loggedFault) {
				g_loggedFault = true;
				logger::error("toggles page failed");
			}
		}
	}

	void OnVmReset()
	{
		std::scoped_lock lock{ g_lock };
		g_have = false;
		g_rows.clear();
		g_clickedAt.clear();
		g_info.clear();
		g_infoAt = 0.0;
		g_infoFailed = false;
		g_page.Reset();
	}
}
