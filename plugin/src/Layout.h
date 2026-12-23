#pragma once

// The SL Widgets layout as slw_widget_controller.editorLayout() reports it, in
// stage units (iWant's fixed 1280x720 Flash stage; positions are widget centers).

namespace Layout
{
	constexpr int kVersion = 2;  // slw_widget_controller.editorLayout's "v="
	constexpr int kIconsVersion = 1;  // slw_widget_controller.editorBarIcons's "v="
	constexpr int kBars = 10;    // the bars the model keeps; the layout string names more (the NPC slots'), which Parse skips
	constexpr int kPlayerBars = 4;  // bars 0-3 hold the player's icons; the ones after are the NPC slots', laid out from the cluster anchor
	constexpr int kNpcSlots = 8;    // slw_util.getSlotCount() - 1; "n1".."n8" in the layout string
	constexpr int kIconsPerBar = 10;  // iWant ICONS_PER_STATUS_BAR
	constexpr int kOrientations = 10;  // iWant bar types: 0 left, 1 right, 2 up, 3 down, 4 circle, 5 orbit, 6-9 half circles

	// What the mod accepts: iWant's locked slider range and the SL Widgets MCM's
	constexpr int kMinX = -1280, kMaxX = 2559;
	constexpr int kMinY = -720, kMaxY = 1439;
	constexpr int kMinBarSize = 8, kMaxBarSize = 100;
	constexpr int kMinNpcSpacing = 50, kMaxNpcSpacing = 200;
	constexpr int kMaxMetersY = 719;  // the MCM's slider must still be able to show the value
	constexpr int kMinMetersScale = 20, kMaxMetersScale = 200;
	constexpr int kMinIconSpacing = 80, kMaxIconSpacing = 300;  // percent; Natives::kMin/kMaxIconStep, slw_widget_controller.setIconSpacing
	constexpr int kDefaultIconSpacing = 150;  // iWant's own step
	constexpr int kMinAutoHideSeconds = 1, kMaxAutoHideSeconds = 600;
	constexpr int kKeyModes = 3;

	// An icon seated in a player bar, as iWant labels it ("name - mod")
	struct Icon
	{
		int         seat = 0;
		int         id = -1;  // iWant's icon id: a move acts only while this icon still sits in that seat
		std::string label;
	};

	struct Bar
	{
		int  x = 640;
		int  y = 360;
		int  type = 0;
		int  size = 25;
		bool visible = true;  // iWant's own show/hide; a hidden bar takes a move all the same
		// The "o<bar>" entry (player bars, scripts from 4.0.0): without it the page
		// shows none of these
		bool hasOptions = false;
		bool autoHide = false;
		int  autoHideSeconds = 30;
		bool skipHidden = true;
		int  hotkey = -1;  // a DirectInput scan code, -1 none
		int  keyMode = 0;  // 0 off, 1 press to toggle, 2 hold to show
		std::vector<Icon> icons;  // seat order, which is the order the bar draws (player bars only)
	};

	struct Npc
	{
		int                                x = 1100;  // slot 1's primary bar anchor; the slots after it stack upward by stride
		int                                y = 600;
		int                                stride = 105;
		std::array<std::string, kNpcSlots> names;  // the actor in each slot, "" when empty
	};

	struct Meters
	{
		int  x = 1150;  // the stack's center
		int  y = 360;
		int  scale = 60;  // percent
		int  rows = 0;    // meters switched on whose mod is loaded
		bool always = false;
	};

	struct Model
	{
		std::array<Bar, kBars> bars;
		Npc                    npc;
		Meters                 meters;
		// The icon step of every line bar, percent of the icon size: -1 the
		// scripts do not report it, 0 the bars are not up
		int                    iconSpacing = -1;
	};

	// Parses editorLayout's string. False, with a_error, on a version the parser
	// does not know or a value that does not read; what parsed before that stays.
	bool Parse(std::string_view a_text, Model& a_out, std::string& a_error);

	// The player bars' icons from editorBarIcons's string, into the bars' icons
	bool ParseIcons(std::string_view a_text, Model& a_out, std::string& a_error);

	int Clamp(int a_v, int a_min, int a_max);
}
