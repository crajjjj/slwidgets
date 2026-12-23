#pragma once

// The status bar engine proper: seats, stages and the queue of widget calls.
// Standard library only and no lock of its own (Bars.cpp holds the mutex and
// supplies the clock), so a test program can drive it outside the game.

#include <cstdint>
#include <deque>
#include <map>
#include <string>
#include <string_view>
#include <unordered_map>
#include <vector>

namespace Bars
{
	enum Op : std::int32_t
	{
		kSetPos = 1,
		kSetSize = 2,
		kSetRGB = 3,
		kSetTransparency = 4,
		kDoTransition = 5,
		kSetVisible = 6,
		kDestroy = 7
	};

	enum BarFlag : std::int32_t
	{
		kAutoHide = 1,
		kSkipHidden = 2
	};

	struct StageInit
	{
		bool         hasFile{ false };
		std::int32_t r{ 255 }, g{ 255 }, b{ 255 }, a{ 100 };
	};

	class Engine
	{
	public:
		static constexpr std::int32_t kMaxBars = 64;
		static constexpr std::int32_t kMaxSeats = 32;
		static constexpr std::int32_t kMaxIcons = 512;
		static constexpr std::int32_t kMaxStages = 10;
		static constexpr std::int32_t kMaxTake = 400;
		static constexpr std::int32_t kOffScreen = 10000;

		// a new game or another save: nothing of the old one may stay, pins included
		void Clear();
		void Reset(std::int32_t a_barCount, std::int32_t a_seatsPerBar, std::int32_t a_autoBars);

		void         SetBar(std::int32_t a_bar, std::int32_t a_x, std::int32_t a_y, std::int32_t a_type, std::int32_t a_size, std::int32_t a_flags, std::int32_t a_autoHideSeconds);
		std::int32_t GetBar(std::int32_t a_bar, std::int32_t a_what) const;
		void         SetBarVisible(std::int32_t a_bar, bool a_visible);
		double       GetBarLastChange(std::int32_t a_bar) const;
		std::int32_t BarCount() const { return static_cast<std::int32_t>(_bars.size()); }

		void         SetSpacing(std::int32_t a_percent);
		std::int32_t GetSpacing() const { return _spacing; }

		std::int32_t AddIcon(std::string_view a_name, const std::vector<StageInit>& a_stages, std::int32_t a_bar, std::int32_t a_altBar);
		void         SetIconWidget(std::int32_t a_icon, std::int32_t a_stage, std::int32_t a_widget);
		void         FinishIcon(std::int32_t a_icon, double a_now);
		bool         RemoveIcon(std::string_view a_name);
		bool         SetStatus(std::string_view a_name, std::int32_t a_stage, double a_now);

		std::int32_t FindIcon(std::string_view a_name) const;
		std::string  GetIconName(std::int32_t a_icon) const;
		std::int32_t GetIconInfo(std::int32_t a_icon, std::int32_t a_what, std::int32_t a_arg) const;
		std::int32_t GetSeat(std::int32_t a_bar, std::int32_t a_seat) const;
		std::int32_t NextFreeSeat(std::int32_t a_bar) const;
		bool         MoveIcon(std::int32_t a_icon, std::int32_t a_bar, std::int32_t a_seat);

		std::string GetPins() const;
		// where an icon belongs, loaded or not; a_bar -1 forgets it
		void        SetPin(std::string_view a_name, std::int32_t a_bar, std::int32_t a_seat);
		// seats the icons of the player bars anew, as if they were added now
		void        ApplyPins();
		void        SetPins(std::string_view a_pins);

		void                      Redraw();
		std::vector<std::int32_t> TakeOps(std::int32_t a_maxOps, double a_now);
		std::size_t               PendingOps() const { return _ops.size(); }

	private:
		struct Bar
		{
			std::int32_t              x{ 0 }, y{ 0 };
			std::int32_t              type{ 0 };
			std::int32_t              size{ 25 };
			std::int32_t              flags{ kSkipHidden };
			std::int32_t              autoHideSeconds{ 30 };
			bool                      visible{ true };
			double                    lastChange{ 0.0 };
			std::vector<std::int32_t> seats;
			bool                      dirtyLayout{ false };
			bool                      dirtySize{ false };
		};

		struct Stage
		{
			bool         hasFile{ false };
			std::int32_t r{ 255 }, g{ 255 }, b{ 255 }, a{ 100 };
			std::int32_t widget{ -1 };
		};

		struct Icon
		{
			std::string        name;
			std::string        key;  // lower case: Papyrus compares strings without case
			std::vector<Stage> stages;
			std::int32_t       shown{ 0 };
			bool               finished{ false };
			double             hideAt{ 0.0 };
			std::int32_t       bar{ -1 };
			std::int32_t       seat{ -1 };
		};

		// what was last queued for a widget; an unset field is always queued
		struct Cache
		{
			bool         hasPos{ false }, hasSize{ false }, hasRGB{ false }, hasAlpha{ false }, hasVisible{ false };
			std::int32_t x{ 0 }, y{ 0 }, size{ 0 }, r{ 0 }, g{ 0 }, b{ 0 }, alpha{ 0 }, visible{ 0 };
		};

		struct Pin
		{
			std::string  name;
			std::int32_t bar{ 0 };
			std::int32_t rank{ 0 };
		};

		struct OpEntry
		{
			std::int32_t op, widget, a, b, c;
		};

		bool         ValidBar(std::int32_t a_bar) const { return a_bar >= 0 && a_bar < static_cast<std::int32_t>(_bars.size()); }
		Icon*        IconAt(std::int32_t a_icon);
		const Icon*  IconAt(std::int32_t a_icon) const;
		bool         SeatKept(std::int32_t a_bar, std::int32_t a_seat) const;
		std::int32_t FreeSeatInBar(std::int32_t a_bar, bool a_leaveKept) const;
		void         PickSeat(const std::string& a_key, std::int32_t& a_bar, std::int32_t& a_seat) const;
		std::int32_t ShownWidget(const Icon& a_icon) const;
		std::int32_t SeatSize(const Bar& a_bar, std::int32_t a_seat) const;
		bool         Counts(const Bar& a_bar, const Icon& a_icon, double a_now) const;

		void Push(std::int32_t a_op, std::int32_t a_widget, std::int32_t a_a = 0, std::int32_t a_b = 0, std::int32_t a_c = 0);
		void QueuePos(std::int32_t a_widget, std::int32_t a_x, std::int32_t a_y, bool a_force = false);
		void QueueSize(std::int32_t a_widget, std::int32_t a_size, bool a_force = false);
		void QueueRGB(std::int32_t a_widget, const Stage& a_stage, bool a_force = false);
		void QueueAlpha(std::int32_t a_widget, std::int32_t a_alpha);
		void QueueVisible(std::int32_t a_widget, bool a_visible, bool a_force = false);
		void QueueFade(std::int32_t a_widget, std::int32_t a_target, std::int32_t a_frames, std::int32_t a_delay);

		void LayoutBar(std::int32_t a_bar, double a_now);
		void ApplyStage(Icon& a_icon, double a_now);
		void MarkAll();

		std::vector<Bar>                              _bars;
		std::int32_t                                  _seatsPerBar{ 0 };
		std::int32_t                                  _autoBars{ 0 };
		std::int32_t                                  _spacing{ 150 };
		// By id, and an id is never handed out twice between two resets: a script
		// thread still holding the id of a removed icon then reaches nothing.
		std::unordered_map<std::int32_t, Icon>        _icons;
		std::int32_t                                  _nextIcon{ 0 };
		std::unordered_map<std::string, std::int32_t> _byName;
		std::unordered_map<std::int32_t, Cache>       _cache;
		std::map<std::string, Pin>                    _pins;  // by lower case name
		std::deque<OpEntry>                           _ops;
	};
}
