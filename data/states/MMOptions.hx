import data.ui.MMMenu;
import funkin.options.OptionsMenu;
import funkin.options.keybinds.KeybindsOptions;
import funkin.backend.system.framerate.Framerate;

var mmOptionsPage = "";
var mmOptionsSelected = 0;
var mmOptionsRows = [];
var mmOptionsEntries = [];
var mmOptionsTitle = null;
var mmOptionsDescription = null;
var mmOptionsBackgrounds = ["Mushroom Kingdom", "Bedrock City", "Green Hill Zone", "Bowser Castle", "Hackroom Forest", "Gameboy Land", "Hunting Area"];

function create() {
	mmMenuBackground();
	mmMenuMusic("options", true);
	mmOptionsTitle = mmMenuText("Options", 0, 35, FlxG.width, 42, 0xFFFF0000, "mariones.ttf", "center");
	var panel = new FlxSprite(120, 615).makeGraphic(1040, 75, 0xFF000000);
	panel.alpha = 0.75; add(panel);
	mmOptionsDescription = mmMenuText("", 145, 627, 990, 18, 0xFFFF0000, "mariones.ttf", "center");
	mmMenuText("Mario's Madness\nv2.0.1", 5, 680, 400, 16);
	mmOptionsOpen("");
}

function mmOptionsEntry(name, key, description, ?kind, ?step, ?min, ?max) {
	if (kind == null) kind = "bool";
	if (step == null) step = 1;
	if (min == null) min = 0;
	if (max == null) max = 1;
	return {name: name, key: key, description: description, kind: kind, step: step, min: min, max: max};
}

function mmOptionsOpen(page) {
	mmOptionsPage = page;
	mmOptionsSelected = 0;
	for (row in mmOptionsRows) { remove(row, true); row.destroy(); }
	mmOptionsRows = [];
	mmOptionsTitle.text = page == "" ? "Options" : page;
	mmOptionsEntries = switch (page) {
		case "Notes": [
			mmOptionsEntry("Downscroll", "downscroll", "Notes scroll from top to bottom."),
			mmOptionsEntry("Ghost Tapping", "ghostTapping", "Empty presses do not count as misses."),
			mmOptionsEntry("Note Splashes", "splashesEnabled", "Show splashes when hitting notes."),
			mmOptionsEntry("Note Delay", "songOffset", "Adjust note timing in milliseconds. Hold Shift for larger steps.", "number", 1, -500, 500),
			mmOptionsEntry("Hit Window", "hitWindow", "Codename's note hit window in milliseconds.", "number", 5, 50, 500)
		];
		case "Preferences": [
			mmOptionsEntry("Low Quality", "lowMemoryMode", "Use less memory for assets."),
			mmOptionsEntry("Anti-Aliasing", "antialiasing", "Smooth sprite edges."),
			mmOptionsEntry("Framerate", "framerate", "Set the game's frame rate.", "number", 10, 60, 240),
			mmOptionsEntry("Flashing Lights", "flashingMenu", "Enable flashes in menus and supported effects."),
			mmOptionsEntry("Camera Zooms", "camZoomOnBeat", "Enable the camera's beat zoom."),
			mmOptionsEntry("FPS Counter", "fpsCounter", "Display the frame rate counter."),
			mmOptionsEntry("Auto Pause", "autoPause", "Pause when the game loses focus.")
		];
		case "Mario Options": [
			mmOptionsEntry("Menu BG", "mmMenuBG", "Choose the original menu's scrolling backdrop.", "background", 1, 0, 6),
			mmOptionsEntry("Menu Effects", "mmMenuEffects", "Enable the original title/menu shaders.", "saveBool"),
			mmOptionsEntry("Enable Resume Wait", "mmResumeWait", "Count down for three beats before resuming a paused song.", "saveBool")
		];
		default: [
			mmOptionsEntry("Notes", "", "Note scrolling, splashes and timing settings.", "page"),
			mmOptionsEntry("Controls", "", "Change keyboard and controller bindings.", "controls"),
			mmOptionsEntry("Preferences", "", "Graphics and gameplay preferences.", "page"),
			mmOptionsEntry("Mario Options", "", "Menu backgrounds, effects and the pause countdown.", "page"),
			mmOptionsEntry("Engine Settings", "", "All other Codename Engine settings.", "engine")
		];
	};
	var gap = mmOptionsEntries.length > 5 ? 65 : 90;
	var first = 350 - (mmOptionsEntries.length - 1) * gap / 2;
	for (i in 0...mmOptionsEntries.length) {
		var row = mmMenuText("", 100, first + i * gap, FlxG.width - 200, mmOptionsPage == "" ? 48 : 32, 0xFFFF0000, "mariones.ttf", "center");
		row.borderSize = 4;
		mmOptionsRows.push(row);
	}
	mmOptionsRefresh();
}

function mmOptionsValue(entry) {
	if (entry.kind == "page" || entry.kind == "controls" || entry.kind == "engine") return "";
	if (entry.kind == "background") {
		var bg = FlxG.save.data.mmMenuBG;
		if (bg == null) bg = 0;
		return " < " + mmOptionsBackgrounds[Std.int(bg)] + " >";
	}
	if (entry.kind == "saveBool") {
		var value = Reflect.field(FlxG.save.data, entry.key);
		if (value == null) value = entry.key == "mmMenuEffects";
		return value ? "  [ON]" : "  [OFF]";
	}
	var value = Reflect.getProperty(Options, entry.key);
	if (entry.kind == "bool") return value ? "  [ON]" : "  [OFF]";
	return " < " + value + (entry.key == "songOffset" || entry.key == "hitWindow" ? " ms" : "") + " >";
}

function mmOptionsRefresh() {
	for (i in 0...mmOptionsRows.length) {
		mmOptionsRows[i].text = mmOptionsEntries[i].name + mmOptionsValue(mmOptionsEntries[i]);
		mmOptionsRows[i].color = i == mmOptionsSelected ? 0xFFFF0000 : 0xFF680F0F;
		mmOptionsRows[i].alpha = i == mmOptionsSelected ? 1 : 0.4;
	}
	mmOptionsDescription.text = mmOptionsEntries[mmOptionsSelected].description;
}

function mmOptionsChange(delta) {
	var entry = mmOptionsEntries[mmOptionsSelected];
	if (entry.kind == "page" || entry.kind == "controls" || entry.kind == "engine") return;
	if (entry.kind == "saveBool") {
		var value = Reflect.field(FlxG.save.data, entry.key);
		if (value == null) value = entry.key == "mmMenuEffects";
		Reflect.setField(FlxG.save.data, entry.key, !value);
		if (entry.key == "mmMenuEffects") mmMenuBackgroundFilters();
	} else if (entry.kind == "background") {
		var current = FlxG.save.data.mmMenuBG;
		if (current == null) current = 0;
		FlxG.save.data.mmMenuBG = (current + delta + 7) % 7;
		mmMenuBackdropTheme(FlxG.save.data.mmMenuBG);
	} else {
		var value = Reflect.getProperty(Options, entry.key);
		if (entry.kind == "bool") value = !value;
		else value = Math.max(entry.min, Math.min(entry.max, value + delta * entry.step * (FlxG.keys.pressed.SHIFT ? 10 : 1)));
		if (entry.key == "framerate") value = Std.int(value);
		Reflect.setProperty(Options, entry.key, value);
		// Manual quality settings must survive Options.applySettings().
		if (entry.key == "lowMemoryMode" || entry.key == "antialiasing") Options.quality = 2;
		Options.applySettings();
		if (Framerate.fpsCounter != null) Framerate.fpsCounter.visible = Options.fpsCounter;
		Options.save();
	}
	FlxG.save.flush();
	mmMenuSound();
	mmOptionsRefresh();
}

function mmOptionsAccept() {
	var entry = mmOptionsEntries[mmOptionsSelected];
	if (entry.kind == "page") { mmMenuSound("confirmMenu"); mmOptionsOpen(entry.name); }
	else if (entry.kind == "controls") {
		mmMenuSound("confirmMenu"); persistentUpdate = false; persistentDraw = true;
		openSubState(new KeybindsOptions());
	} else if (entry.kind == "engine") {
		mmMenuSound("confirmMenu");
		FlxG.switchState(new OptionsMenu(function(_) { FlxG.switchState(new ModState("MMOptions")); }));
	} else mmOptionsChange(1);
}

function update(elapsed) {
	if (subState != null) return;
	mmMenuTick(elapsed);
	if (controls.SWITCHMOD) { mmMenuMods(); return; }
	if (controls.BACK) {
		mmMenuSound("cancelMenu"); Options.save(); FlxG.save.flush();
		if (mmOptionsPage != "") mmOptionsOpen("");
		else FlxG.switchState(new ModState("MMMainMenu"));
		return;
	}
	var change = (controls.DOWN_P ? 1 : 0) - (controls.UP_P ? 1 : 0) - FlxG.mouse.wheel;
	var previous = mmOptionsSelected;
	mmOptionsSelected = (mmOptionsSelected + change % mmOptionsRows.length + mmOptionsRows.length) % mmOptionsRows.length;
	var moved = mmMenuMouseMoved();
	var hovered = false;
	for (i in 0...mmOptionsRows.length) if (FlxG.mouse.overlaps(mmOptionsRows[i])) {
		hovered = true;
		if (moved || FlxG.mouse.justPressed) mmOptionsSelected = i;
	}
	if (previous != mmOptionsSelected) { mmMenuSound(); mmOptionsRefresh(); }
	if (controls.LEFT_P || controls.RIGHT_P) mmOptionsChange(controls.LEFT_P ? -1 : 1);
	if (controls.ACCEPT || (hovered && FlxG.mouse.justPressed)) mmOptionsAccept();
}

function destroy() { mmMenuDispose(); }
