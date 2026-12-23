#include "BarsEngine.h"

#include <algorithm>
#include <charconv>
#include <cmath>

namespace Bars
{
	namespace
	{
		constexpr std::int32_t kFadeInFrames = 30;   // 30 frames = 1 s
		constexpr std::int32_t kFadeOutFrames = 15;
		// Nobody taking the calls (the script stopped): past this the queue is cut
		// down instead of growing for the rest of the session.
		constexpr std::size_t kMaxPending = 50000;
		constexpr std::size_t kMaxPins = 4096;

		std::string Lower(std::string_view a_text)
		{
			std::string out(a_text);
			for (auto& c : out) {
				if (c >= 'A' && c <= 'Z') {
					c = static_cast<char>(c - 'A' + 'a');
				}
			}
			return out;
		}

		bool ParseInt(std::string_view a_text, std::int32_t& a_out)
		{
			if (a_text.empty()) {
				return false;
			}
			const auto* end = a_text.data() + a_text.size();
			const auto  result = std::from_chars(a_text.data(), end, a_out);
			return result.ec == std::errc{} && result.ptr == end;
		}

		// Papyrus rounds this way in iWant Widgets: Math.Floor(v + 0.5)
		std::int32_t Round(float a_value)
		{
			return static_cast<std::int32_t>(std::floor(a_value + 0.5f));
		}
	}

	void Engine::Clear()
	{
		Reset(0, 0, 0);
		_pins.clear();
		_spacing = 150;
	}

	void Engine::Reset(std::int32_t a_barCount, std::int32_t a_seatsPerBar, std::int32_t a_autoBars)
	{
		a_barCount = std::clamp(a_barCount, 0, kMaxBars);
		_seatsPerBar = std::clamp(a_seatsPerBar, 0, kMaxSeats);
		_autoBars = std::clamp(a_autoBars, 0, a_barCount);
		_bars.assign(static_cast<std::size_t>(a_barCount), Bar{});
		for (auto& bar : _bars) {
			bar.seats.assign(static_cast<std::size_t>(_seatsPerBar), -1);
		}
		_icons.clear();
		_nextIcon = 0;
		_byName.clear();
		_cache.clear();
		_ops.clear();
	}

	Engine::Icon* Engine::IconAt(std::int32_t a_icon)
	{
		const auto found = _icons.find(a_icon);
		return found == _icons.end() ? nullptr : &found->second;
	}

	const Engine::Icon* Engine::IconAt(std::int32_t a_icon) const
	{
		return const_cast<Engine*>(this)->IconAt(a_icon);
	}

	std::int32_t Engine::ShownWidget(const Icon& a_icon) const
	{
		if (a_icon.shown < 0 || a_icon.shown >= static_cast<std::int32_t>(a_icon.stages.size())) {
			return -1;
		}
		return a_icon.stages[static_cast<std::size_t>(a_icon.shown)].widget;
	}

	std::int32_t Engine::SeatSize(const Bar& a_bar, std::int32_t a_seat) const
	{
		// the centre icon of an orbit is drawn twice as large
		return a_bar.type == 5 && a_seat == 0 ? a_bar.size * 2 : a_bar.size;
	}

	bool Engine::Counts(const Bar& a_bar, const Icon& a_icon, double a_now) const
	{
		if (!a_icon.finished || ShownWidget(a_icon) < 0) {
			return false;
		}
		if (!(a_bar.flags & kSkipHidden)) {
			return true;
		}
		const auto& stage = a_icon.stages[static_cast<std::size_t>(a_icon.shown)];
		const bool  autoHidden = a_icon.hideAt > 0.0 && a_now > a_icon.hideAt;
		return stage.a > 0 && !autoHidden;
	}

	void Engine::Push(std::int32_t a_op, std::int32_t a_widget, std::int32_t a_a, std::int32_t a_b, std::int32_t a_c)
	{
		if (_ops.size() >= kMaxPending) {
			// A lost destroy would leave a widget on screen for good, so those stay.
			// The rest is forgotten along with the cache, which makes every later
			// position, size and colour be queued again.
			std::erase_if(_ops, [](const OpEntry& a_entry) { return a_entry.op != kDestroy; });
			if (_ops.size() >= kMaxPending) {
				_ops.clear();
			}
			_cache.clear();
			for (auto& bar : _bars) {
				bar.dirtyLayout = true;
				bar.dirtySize = true;
			}
		}
		_ops.push_back({ a_op, a_widget, a_a, a_b, a_c });
	}

	void Engine::QueuePos(std::int32_t a_widget, std::int32_t a_x, std::int32_t a_y, bool a_force)
	{
		auto& cache = _cache[a_widget];
		if (!a_force && cache.hasPos && cache.x == a_x && cache.y == a_y) {
			return;
		}
		Push(kSetPos, a_widget, a_x, a_y);
		auto& after = _cache[a_widget];  // Push may have emptied the cache
		after.hasPos = true;
		after.x = a_x;
		after.y = a_y;
	}

	void Engine::QueueSize(std::int32_t a_widget, std::int32_t a_size, bool a_force)
	{
		auto& cache = _cache[a_widget];
		if (!a_force && cache.hasSize && cache.size == a_size) {
			return;
		}
		Push(kSetSize, a_widget, a_size, a_size);
		auto& after = _cache[a_widget];
		after.hasSize = true;
		after.size = a_size;
	}

	void Engine::QueueRGB(std::int32_t a_widget, const Stage& a_stage, bool a_force)
	{
		auto& cache = _cache[a_widget];
		if (!a_force && cache.hasRGB && cache.r == a_stage.r && cache.g == a_stage.g && cache.b == a_stage.b) {
			return;
		}
		Push(kSetRGB, a_widget, a_stage.r, a_stage.g, a_stage.b);
		auto& after = _cache[a_widget];
		after.hasRGB = true;
		after.r = a_stage.r;
		after.g = a_stage.g;
		after.b = a_stage.b;
	}

	void Engine::QueueAlpha(std::int32_t a_widget, std::int32_t a_alpha)
	{
		Push(kSetTransparency, a_widget, a_alpha);
		auto& after = _cache[a_widget];
		after.hasAlpha = true;
		after.alpha = a_alpha;
	}

	void Engine::QueueVisible(std::int32_t a_widget, bool a_visible, bool a_force)
	{
		const std::int32_t value = a_visible ? 1 : 0;
		auto&              cache = _cache[a_widget];
		if (!a_force && cache.hasVisible && cache.visible == value) {
			return;
		}
		Push(kSetVisible, a_widget, value);
		auto& after = _cache[a_widget];
		after.hasVisible = true;
		after.visible = value;
	}

	void Engine::QueueFade(std::int32_t a_widget, std::int32_t a_target, std::int32_t a_frames, std::int32_t a_delay)
	{
		// never held back by the cache: a fade already running has to be overridden
		Push(kDoTransition, a_widget, a_target, a_frames, a_delay);
		auto& after = _cache[a_widget];
		after.hasAlpha = true;
		after.alpha = a_target;
	}

	void Engine::MarkAll()
	{
		for (auto& bar : _bars) {
			bar.dirtyLayout = true;
		}
	}

	void Engine::SetBar(std::int32_t a_bar, std::int32_t a_x, std::int32_t a_y, std::int32_t a_type, std::int32_t a_size, std::int32_t a_flags, std::int32_t a_autoHideSeconds)
	{
		if (!ValidBar(a_bar)) {
			return;
		}
		auto& bar = _bars[static_cast<std::size_t>(a_bar)];
		a_type = a_type < 0 || a_type > 9 ? 0 : a_type;
		a_size = std::clamp(a_size, 1, 1000);
		if (bar.type != a_type || bar.size != a_size) {
			bar.dirtySize = true;
		}
		bar.x = a_x;
		bar.y = a_y;
		bar.type = a_type;
		bar.size = a_size;
		bar.flags = a_flags;
		bar.autoHideSeconds = std::max(a_autoHideSeconds, 0);
		bar.dirtyLayout = true;
	}

	std::int32_t Engine::GetBar(std::int32_t a_bar, std::int32_t a_what) const
	{
		if (!ValidBar(a_bar)) {
			return 0;
		}
		const auto& bar = _bars[static_cast<std::size_t>(a_bar)];
		switch (a_what) {
		case 0:
			return bar.x;
		case 1:
			return bar.y;
		case 2:
			return bar.type;
		case 3:
			return bar.size;
		case 4:
			return bar.flags;
		case 5:
			return bar.autoHideSeconds;
		case 6:
			return bar.visible ? 1 : 0;
		default:
			return 0;
		}
	}

	void Engine::SetBarVisible(std::int32_t a_bar, bool a_visible)
	{
		if (!ValidBar(a_bar)) {
			return;
		}
		auto& bar = _bars[static_cast<std::size_t>(a_bar)];
		bar.visible = a_visible;
		bar.dirtyLayout = true;
		for (const auto id : bar.seats) {
			if (const auto* icon = IconAt(id)) {
				for (const auto& stage : icon->stages) {
					if (stage.widget >= 0) {
						QueueVisible(stage.widget, a_visible);
					}
				}
			}
		}
	}

	double Engine::GetBarLastChange(std::int32_t a_bar) const
	{
		return ValidBar(a_bar) ? _bars[static_cast<std::size_t>(a_bar)].lastChange : 0.0;
	}

	void Engine::SetSpacing(std::int32_t a_percent)
	{
		_spacing = std::clamp(a_percent, 50, 400);
		MarkAll();
	}

	std::int32_t Engine::NextFreeSeat(std::int32_t a_bar) const
	{
		if (!ValidBar(a_bar)) {
			return -1;
		}
		const auto& seats = _bars[static_cast<std::size_t>(a_bar)].seats;
		for (std::size_t s = 0; s < seats.size(); ++s) {
			if (seats[s] < 0) {
				return static_cast<std::int32_t>(s);
			}
		}
		return -1;
	}

	// a seat that is pinned to an icon which is not loaded right now
	bool Engine::SeatKept(std::int32_t a_bar, std::int32_t a_seat) const
	{
		return std::any_of(_pins.begin(), _pins.end(), [&](const auto& a_entry) {
			return a_entry.second.bar == a_bar && a_entry.second.rank == a_seat && !_byName.contains(a_entry.first);
		});
	}

	std::int32_t Engine::FreeSeatInBar(std::int32_t a_bar, bool a_leaveKept) const
	{
		if (!ValidBar(a_bar)) {
			return -1;
		}
		for (std::int32_t s = 0; s < _seatsPerBar; ++s) {
			if (GetSeat(a_bar, s) < 0 && !(a_leaveKept && SeatKept(a_bar, s))) {
				return s;
			}
		}
		return -1;
	}

	// The place of an icon that names no bar: its pin, else the first player bar
	// with room. a_seat stays -1 when every player bar is full.
	void Engine::PickSeat(const std::string& a_key, std::int32_t& a_bar, std::int32_t& a_seat) const
	{
		a_bar = -1;
		a_seat = -1;
		if (const auto pin = _pins.find(a_key); pin != _pins.end()) {
			a_bar = pin->second.bar;
			// its old seat when that is free, so a full reload restores the order
			if (ValidBar(a_bar) && pin->second.rank < _seatsPerBar && GetSeat(a_bar, pin->second.rank) < 0) {
				a_seat = pin->second.rank;
			} else {
				a_seat = FreeSeatInBar(a_bar, true);
				if (a_seat < 0) {
					a_seat = FreeSeatInBar(a_bar, false);
				}
			}
		}
		// Icons come and go with their state: the seat of one that is away stays
		// free for it as long as there is any other.
		for (const bool leaveKept : { true, false }) {
			for (std::int32_t b = 0; a_seat < 0 && b < _autoBars; ++b) {
				a_bar = b;
				a_seat = FreeSeatInBar(b, leaveKept);
			}
		}
	}

	std::int32_t Engine::GetSeat(std::int32_t a_bar, std::int32_t a_seat) const
	{
		if (!ValidBar(a_bar) || a_seat < 0 || a_seat >= _seatsPerBar) {
			return -1;
		}
		return _bars[static_cast<std::size_t>(a_bar)].seats[static_cast<std::size_t>(a_seat)];
	}

	std::int32_t Engine::AddIcon(std::string_view a_name, const std::vector<StageInit>& a_stages, std::int32_t a_bar, std::int32_t a_altBar)
	{
		if (a_name.empty()) {
			return -1;
		}
		auto key = Lower(a_name);
		if (_byName.contains(key)) {
			return -2;
		}

		if (_icons.size() >= static_cast<std::size_t>(kMaxIcons) || _nextIcon == INT32_MAX) {
			return -1;
		}
		const std::int32_t id = _nextIcon++;

		std::int32_t bar = -1;
		std::int32_t seat = -1;
		if (a_bar >= 0) {
			bar = a_bar;
			seat = NextFreeSeat(bar);
			if (seat < 0 && a_altBar >= 0) {
				bar = a_altBar;
				seat = NextFreeSeat(bar);
			}
		} else {
			PickSeat(key, bar, seat);
		}

		auto& icon = _icons[id];
		icon.name = std::string(a_name);
		icon.key = key;
		const auto count = std::min(a_stages.size(), static_cast<std::size_t>(kMaxStages));
		icon.stages.resize(count);
		for (std::size_t i = 0; i < count; ++i) {
			icon.stages[i].hasFile = a_stages[i].hasFile;
			icon.stages[i].r = a_stages[i].r;
			icon.stages[i].g = a_stages[i].g;
			icon.stages[i].b = a_stages[i].b;
			icon.stages[i].a = std::clamp(a_stages[i].a, 0, 100);
		}
		if (seat >= 0) {
			icon.bar = bar;
			icon.seat = seat;
			_bars[static_cast<std::size_t>(bar)].seats[static_cast<std::size_t>(seat)] = id;
		}
		_byName.emplace(std::move(key), id);
		return id;
	}

	void Engine::SetIconWidget(std::int32_t a_icon, std::int32_t a_stage, std::int32_t a_widget)
	{
		auto* icon = IconAt(a_icon);
		if (!icon || a_stage < 0 || a_stage >= static_cast<std::int32_t>(icon->stages.size())) {
			// The icon was removed while its widgets were loading, and nobody else
			// knows this one. Not in an empty engine: there the id is from before a
			// game load (a script the save resumed) and may be another mod's by now.
			if (a_widget >= 0 && !_bars.empty()) {
				Push(kDestroy, a_widget);
				_cache.erase(a_widget);
			}
			return;
		}
		icon->stages[static_cast<std::size_t>(a_stage)].widget = a_widget;
		if (a_widget >= 0) {
			_cache.erase(a_widget);  // a new widget: nothing is known about it
		}
	}

	void Engine::FinishIcon(std::int32_t a_icon, double a_now)
	{
		auto* icon = IconAt(a_icon);
		if (!icon) {
			return;
		}
		const bool seated = ValidBar(icon->bar);
		for (const auto& stage : icon->stages) {
			if (stage.widget < 0) {
				continue;
			}
			if (seated) {
				const auto& bar = _bars[static_cast<std::size_t>(icon->bar)];
				QueueSize(stage.widget, SeatSize(bar, icon->seat), true);
				QueueVisible(stage.widget, bar.visible, true);
			} else {
				QueueVisible(stage.widget, true, true);
			}
			QueueAlpha(stage.widget, 0);
			QueueRGB(stage.widget, stage, true);
			if (!seated) {
				QueuePos(stage.widget, kOffScreen, kOffScreen, true);
			}
		}
		icon->finished = true;
		if (seated) {
			_bars[static_cast<std::size_t>(icon->bar)].lastChange = a_now;
		}
		// the stage a SetStatus asked for while the widgets were loading, else 0
		ApplyStage(*icon, a_now);
	}

	void Engine::ApplyStage(Icon& a_icon, double a_now)
	{
		a_icon.hideAt = 0.0;
		const bool seated = ValidBar(a_icon.bar);
		if (seated) {
			_bars[static_cast<std::size_t>(a_icon.bar)].dirtyLayout = true;
		}
		const auto widget = ShownWidget(a_icon);
		if (widget < 0) {
			return;  // the bar stays dirty: the others close the gap on the next take
		}
		const auto stage = a_icon.stages[static_cast<std::size_t>(a_icon.shown)];
		QueueRGB(widget, stage);
		if (seated) {
			// now, so the position is queued ahead of the fade in
			LayoutBar(a_icon.bar, a_now);
		}
		QueueFade(widget, stage.a, kFadeInFrames, 0);
		if (seated) {
			const auto& bar = _bars[static_cast<std::size_t>(a_icon.bar)];
			if ((bar.flags & kAutoHide) && bar.autoHideSeconds > 0) {
				QueueFade(widget, 0, kFadeOutFrames, bar.autoHideSeconds * 30);
				a_icon.hideAt = a_now + bar.autoHideSeconds + 0.5;
			}
		}
	}

	bool Engine::SetStatus(std::string_view a_name, std::int32_t a_stage, double a_now)
	{
		auto* icon = IconAt(FindIcon(a_name));
		if (!icon) {
			return false;
		}
		if (!icon->finished) {
			icon->shown = a_stage;
			return true;
		}
		if (icon->shown == a_stage) {
			return true;
		}
		if (const auto old = ShownWidget(*icon); old >= 0) {
			QueueFade(old, 0, kFadeOutFrames, 0);
		}
		icon->shown = a_stage;
		if (ValidBar(icon->bar)) {
			_bars[static_cast<std::size_t>(icon->bar)].lastChange = a_now;
		}
		ApplyStage(*icon, a_now);
		return true;
	}

	bool Engine::RemoveIcon(std::string_view a_name)
	{
		const auto id = FindIcon(a_name);
		auto*      icon = IconAt(id);
		if (!icon) {
			return false;
		}
		for (const auto& stage : icon->stages) {
			if (stage.widget >= 0) {
				Push(kDestroy, stage.widget);
				_cache.erase(stage.widget);
			}
		}
		if (ValidBar(icon->bar)) {
			auto& bar = _bars[static_cast<std::size_t>(icon->bar)];
			if (icon->seat >= 0 && icon->seat < static_cast<std::int32_t>(bar.seats.size())) {
				bar.seats[static_cast<std::size_t>(icon->seat)] = -1;
			}
			bar.dirtyLayout = true;
		}
		_byName.erase(icon->key);
		_icons.erase(id);
		return true;
	}

	std::int32_t Engine::FindIcon(std::string_view a_name) const
	{
		const auto found = _byName.find(Lower(a_name));
		return found == _byName.end() ? -1 : found->second;
	}

	std::string Engine::GetIconName(std::int32_t a_icon) const
	{
		const auto* icon = IconAt(a_icon);
		return icon ? icon->name : std::string{};
	}

	std::int32_t Engine::GetIconInfo(std::int32_t a_icon, std::int32_t a_what, std::int32_t a_arg) const
	{
		const auto* icon = IconAt(a_icon);
		if (!icon) {
			return -1;
		}
		const bool stageOk = a_arg >= 0 && a_arg < static_cast<std::int32_t>(icon->stages.size());
		switch (a_what) {
		case 0:
			return icon->bar;
		case 1:
			return icon->seat;
		case 2:
			return icon->shown;
		case 3:
			return stageOk ? icon->stages[static_cast<std::size_t>(a_arg)].widget : -1;
		case 4:
			return stageOk ? icon->stages[static_cast<std::size_t>(a_arg)].a : -1;
		case 5:
			return static_cast<std::int32_t>(icon->stages.size());
		default:
			return -1;
		}
	}

	bool Engine::MoveIcon(std::int32_t a_icon, std::int32_t a_bar, std::int32_t a_seat)
	{
		auto* icon = IconAt(a_icon);
		if (!icon || !ValidBar(a_bar)) {
			return false;
		}
		if (a_seat == -1) {
			a_seat = NextFreeSeat(a_bar);
		}
		if (a_seat < 0 || a_seat >= _seatsPerBar) {
			return false;
		}
		const auto oldBar = icon->bar;
		const auto oldSeat = icon->seat;
		const bool hadSeat = ValidBar(oldBar) && oldSeat >= 0;
		auto&      target = _bars[static_cast<std::size_t>(a_bar)].seats[static_cast<std::size_t>(a_seat)];

		if (target == a_icon) {
			return true;  // already there: nothing moves and no pin is made
		}
		{
			auto* other = IconAt(target);
			if (other && !hadSeat) {
				return false;  // nowhere to put the icon that sits there
			}
			if (hadSeat) {
				_bars[static_cast<std::size_t>(oldBar)].seats[static_cast<std::size_t>(oldSeat)] = other ? target : -1;
			}
			if (other) {
				other->bar = oldBar;
				other->seat = oldSeat;
				_pins[other->key] = Pin{ other->name, oldBar, oldSeat };
			}
			target = a_icon;
			icon->bar = a_bar;
			icon->seat = a_seat;

			auto& to = _bars[static_cast<std::size_t>(a_bar)];
			to.dirtyLayout = true;
			to.dirtySize = true;
			if (hadSeat) {
				auto& from = _bars[static_cast<std::size_t>(oldBar)];
				from.dirtyLayout = true;
				from.dirtySize = true;
				// the two bars may differ in visibility
				if (other) {
					for (const auto& stage : other->stages) {
						if (stage.widget >= 0) {
							QueueVisible(stage.widget, from.visible);
						}
					}
				}
			}
			for (const auto& stage : icon->stages) {
				if (stage.widget >= 0) {
					QueueVisible(stage.widget, to.visible);
				}
			}
		}
		_pins[icon->key] = Pin{ icon->name, a_bar, a_seat };
		return true;
	}

	std::string Engine::GetPins() const
	{
		std::string out;
		for (const auto& [key, pin] : _pins) {
			if (pin.name.find('|') != std::string::npos) {
				continue;  // it would not read back
			}
			if (!out.empty()) {
				out += '|';
			}
			out += pin.name;
			out += '>';
			out += std::to_string(pin.bar);
			out += '>';
			out += std::to_string(pin.rank);
		}
		return out;
	}

	void Engine::SetPin(std::string_view a_name, std::int32_t a_bar, std::int32_t a_seat)
	{
		if (a_name.empty()) {
			return;
		}
		auto key = Lower(a_name);
		if (a_bar < 0 || a_seat < 0) {
			_pins.erase(key);
		} else if (_pins.contains(key) || _pins.size() < kMaxPins) {
			_pins[std::move(key)] = Pin{ std::string(a_name), a_bar, a_seat };
		}
	}

	void Engine::ApplyPins()
	{
		std::vector<std::int32_t> ids;
		for (std::int32_t b = 0; b < _autoBars; ++b) {
			auto& bar = _bars[static_cast<std::size_t>(b)];
			for (auto& seat : bar.seats) {
				if (seat >= 0) {
					ids.push_back(seat);
					seat = -1;
				}
			}
			bar.dirtyLayout = true;
			bar.dirtySize = true;
		}
		// the pinned ones first, or an icon without a pin could take their seat
		std::stable_partition(ids.begin(), ids.end(), [&](std::int32_t a_id) { return _pins.contains(IconAt(a_id)->key); });
		for (const auto id : ids) {
			auto* icon = IconAt(id);
			PickSeat(icon->key, icon->bar, icon->seat);
			// as many seats as before, so there is one for everybody
			auto& bar = _bars[static_cast<std::size_t>(icon->bar)];
			bar.seats[static_cast<std::size_t>(icon->seat)] = id;
			for (const auto& stage : icon->stages) {
				if (stage.widget >= 0) {
					QueueVisible(stage.widget, bar.visible);
				}
			}
		}
	}

	void Engine::SetPins(std::string_view a_pins)
	{
		_pins.clear();
		while (!a_pins.empty() && _pins.size() < kMaxPins) {
			const auto bar = a_pins.find('|');
			const auto entry = a_pins.substr(0, bar);
			a_pins = bar == std::string_view::npos ? std::string_view{} : a_pins.substr(bar + 1);

			// from the right, so a name with a '>' in it still reads
			const auto second = entry.rfind('>');
			if (second == std::string_view::npos || second == 0) {
				continue;
			}
			const auto first = entry.rfind('>', second - 1);
			if (first == std::string_view::npos || first == 0) {
				continue;
			}
			Pin pin;
			pin.name = std::string(entry.substr(0, first));
			if (!ParseInt(entry.substr(first + 1, second - first - 1), pin.bar) || !ParseInt(entry.substr(second + 1), pin.rank) ||
				pin.bar < 0 || pin.rank < 0) {
				continue;
			}
			auto key = Lower(pin.name);
			_pins[std::move(key)] = std::move(pin);
		}
	}

	void Engine::Redraw()
	{
		MarkAll();
	}

	void Engine::LayoutBar(std::int32_t a_bar, double a_now)
	{
		if (!ValidBar(a_bar)) {
			return;
		}
		auto& bar = _bars[static_cast<std::size_t>(a_bar)];
		bar.dirtyLayout = false;

		// the seats that take a place, in seat order
		std::vector<std::int32_t> placed;
		placed.reserve(bar.seats.size());
		for (std::size_t s = 0; s < bar.seats.size(); ++s) {
			const auto* icon = IconAt(bar.seats[s]);
			if (icon && Counts(bar, *icon, a_now)) {
				placed.push_back(static_cast<std::int32_t>(s));
			}
		}

		const auto place = [&](std::int32_t a_seat, std::int32_t a_x, std::int32_t a_y) {
			const auto* icon = IconAt(bar.seats[static_cast<std::size_t>(a_seat)]);
			QueuePos(ShownWidget(*icon), a_x, a_y);
		};

		if (bar.type <= 3) {
			const auto change = static_cast<std::int32_t>(bar.size * _spacing / 100.0);
			const auto dx = bar.type == 0 ? -change : bar.type == 1 ? change : 0;
			const auto dy = bar.type == 2 ? -change : bar.type == 3 ? change : 0;
			std::int32_t k = 0;
			for (const auto seat : placed) {
				place(seat, bar.x + dx * k, bar.y + dy * k);
				++k;
			}
		} else {
			if (bar.type == 5 && !placed.empty() && placed.front() == 0) {
				place(0, bar.x, bar.y);
				placed.erase(placed.begin());
			}
			const bool  half = bar.type >= 6;
			const float radius = static_cast<float>(half ? bar.size * 3 : bar.size * 2);
			const float start = bar.type == 7 ? 180.0f : bar.type == 8 ? 90.0f : bar.type == 9 ? 270.0f : 0.0f;
			const auto  n = static_cast<std::int32_t>(placed.size());
			float       step = 0.0f;
			if (half) {
				step = n > 1 ? 180.0f / static_cast<float>(n - 1) : 0.0f;
			} else if (n > 0) {
				step = 360.0f / static_cast<float>(n);
			}
			std::int32_t k = 0;
			for (const auto seat : placed) {
				// Papyrus' Math.cos and sin take degrees
				const float angle = (start + step * static_cast<float>(k)) * 0.017453292519943295f;
				place(seat, Round(static_cast<float>(bar.x) + radius * std::cos(angle)), Round(static_cast<float>(bar.y) + radius * std::sin(angle)));
				++k;
			}
		}

		if (bar.dirtySize) {
			bar.dirtySize = false;
			for (std::size_t s = 0; s < bar.seats.size(); ++s) {
				const auto* icon = IconAt(bar.seats[s]);
				if (!icon) {
					continue;
				}
				const auto size = SeatSize(bar, static_cast<std::int32_t>(s));
				for (const auto& stage : icon->stages) {
					if (stage.widget >= 0) {
						QueueSize(stage.widget, size);
					}
				}
			}
		}
	}

	std::vector<std::int32_t> Engine::TakeOps(std::int32_t a_maxOps, double a_now)
	{
		for (std::int32_t b = 0; b < static_cast<std::int32_t>(_bars.size()); ++b) {
			if (_bars[static_cast<std::size_t>(b)].dirtyLayout || _bars[static_cast<std::size_t>(b)].dirtySize) {
				LayoutBar(b, a_now);
			}
		}
		const auto count = std::min(_ops.size(), static_cast<std::size_t>(std::clamp(a_maxOps, 1, kMaxTake)));
		std::vector<std::int32_t> out;
		out.reserve(count * 5);
		for (std::size_t i = 0; i < count; ++i) {
			const auto& op = _ops.front();
			out.insert(out.end(), { op.op, op.widget, op.a, op.b, op.c });
			_ops.pop_front();
		}
		return out;
	}
}
