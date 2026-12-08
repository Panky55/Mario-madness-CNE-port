import data.ui.MMMenu;
import funkin.editors.EditorPicker;
import funkin.backend.system.Flags;

var mmMainButtons = [];
var mmMainCorners = [];
var mmMainLocks = [];
var mmMainRow = 1;
var mmMainColumn = 2;
var mmMainBusy = false;
var mmMainHint = null;
var mmMainReady = 0.0;
var mmMainChoices = [["Patch"], ["MainGame", "WarpZone", "Freeplay"], ["Options", "Credits"]];

function create() {
	mmMenuBackground();
	mmMenuMusic("freakyMenu", false, true);
	var positions = [[1280 / 1.85, 5], [1280 / 2.62 - 299.5, 170], [1280 / 6.6 + 0.05, 520]];
	var gaps = [0, 10, 40];
	for (row in 0...mmMainChoices.length) {
		var items = [];
		for (column in 0...mmMainChoices[row].length) {
			var choice = mmMainChoices[row][column];
			var button = mmMenuAnim("mainmenu/MM_Menu_Assets", choice + "Normal", 0, 0, 30);
			button.animation.addByPrefix("selected", choice + "Selected", 30, true);
			button.x = positions[row][0] + column * (button.width + gaps[row]);
			button.y = positions[row][1];
			button.scrollFactor.set(row == 1 ? 1.4 : 1, row == 1 ? 0.95 : 0.7);
			items.push({sprite: button, choice: choice, x: button.x, y: button.y, locked: choice == "MainGame" || choice == "WarpZone"});
		}
		mmMainButtons.push(items);
	}
	for (row in mmMainButtons) for (item in row) if (item.locked) {
		item.sprite.color = 0xFFFFFFFF;
		item.sprite.shader = new CustomShader("menuLocked");
		item.sprite.alpha = 0.45;
		var lock = mmMenuAnim("modstuff/freeplay/Freeplay_Assets", "lock");
		lock.scale.set(0.65, 0.65);
		lock.updateHitbox();
		lock.scrollFactor.set(1.4, 0.95);
		mmMainLocks.push({sprite: lock, item: item});
	}
	for (i in 0...4) {
		var corner = mmMenuAnim("mainmenu/MM_Menu_Assets", "Corner" + (i + 1));
		mmMainCorners.push(corner);
	}
	mmMainHint = mmMenuText("", 0, 650, FlxG.width, 20, 0xFFFF0000, "mariones.ttf", "center");
	var help = mmMenuText("Arrows / Mouse: Select   Enter: Confirm   Tab: Mods", 0, 690, FlxG.width, 16, 0xFFAA3333, "mariones.ttf", "center");
	help.scrollFactor.set();
	mmMainHint.scrollFactor.set();
	mmMainRefresh(false);
	mmMenuCamera.zoom = 1.1;
	mmMenuTween(mmMenuCamera, {zoom: 1}, 1.3, {ease: FlxEase.circInOut});
}

function mmMainRefresh(?sound) {
	if (sound == null) sound = true;
	if (sound) mmMenuSound();
	for (row in 0...mmMainButtons.length) for (column in 0...mmMainButtons[row].length) {
		var item = mmMainButtons[row][column];
		item.sprite.animation.play(row == mmMainRow && column == mmMainColumn ? "selected" : "idle");
		if (item.locked) { item.sprite.color = 0xFFFFFFFF; item.sprite.alpha = 0.45; }
	}
	var choice = mmMainButtons[mmMainRow][mmMainColumn].choice;
	mmMainHint.text = choice == "MainGame" ? "Story Mode - Locked" : (choice == "WarpZone" ? "Warp Zone - Locked" : "");
}

function mmMainSelect() {
	var item = mmMainButtons[mmMainRow][mmMainColumn];
	if (item.locked) { mmMenuSound("cancelMenu"); return; }
	mmMainBusy = true;
	mmMenuSound("confirmMenu");
	mmMenuBloomFlash(45, 0.3, 0, 0.5);
	for (row in mmMainButtons) for (other in row)
		if (other != item) mmMenuTween(other.sprite, {alpha: 0}, 0.3, {ease: FlxEase.circInOut});
	for (entry in mmMainLocks) mmMenuTween(entry.sprite, {alpha: 0}, 0.3);
	for (corner in mmMainCorners) mmMenuTween(corner, {alpha: 0}, 0.4);
	mmMenuTween(item.sprite, {x: (FlxG.width - item.sprite.width) / 2, y: (FlxG.height - item.sprite.height) / 2, alpha: 0}, 0.6, {ease: FlxEase.circOut});
	mmMenuTween(mmMenuCamera, {zoom: 1.1}, 0.6, {ease: FlxEase.circOut});
	var destination = switch (item.choice) {
		case "Freeplay": "MMFreeplay";
		case "Options": "MMOptions";
		case "Credits": "MMCredits";
		default: "MMPatch";
	};
	if (item.choice == "Freeplay") mmMenuSession.inSongs = false;
	mmMenuDelay(0.6, function(_) { FlxG.switchState(new ModState(destination)); });
}

function update(elapsed) {
	if (subState != null) return;
	mmMenuTick(elapsed, !mmMainBusy);
	mmMainReady += elapsed;
	if (mmMainBusy) return;
	for (row in 0...mmMainButtons.length) for (column in 0...mmMainButtons[row].length) {
		var item = mmMainButtons[row][column];
		item.sprite.offset.y = Math.floor(8 * Math.sin(mmMenuTime / 2 + column * 0.5 + row * 2));
		item.sprite.offset.x = Math.floor(8 * Math.sin(mmMenuTime / 8 + row / 4)) / 2;
	}
	for (entry in mmMainLocks) {
		var sprite = entry.item.sprite;
		entry.sprite.setPosition(sprite.x + (sprite.width - entry.sprite.width) / 2, sprite.y + (sprite.height - entry.sprite.height) / 2);
		entry.sprite.offset.set(sprite.offset.x, sprite.offset.y);
	}
	var selected = mmMainButtons[mmMainRow][mmMainColumn].sprite;
	var gap = 12.5 + 7.5 * (0.5 + 0.5 * Math.sin(mmMenuTime * Math.PI / 1.5));
	var widths = [555, 271, 390];
	var heights = [88.05, 275.5, 131.05];
	for (i in 0...4) {
		var right = i % 2 == 1;
		var bottom = i >= 2;
		var corner = mmMainCorners[i];
		corner.scrollFactor.set(selected.scrollFactor.x, selected.scrollFactor.y);
		corner.x = selected.x - selected.offset.x + (right ? widths[mmMainRow] + gap - corner.width / 1.9 : -gap);
		corner.y = selected.y - selected.offset.y + (bottom ? heights[mmMainRow] + gap - corner.height / 1.75 : -gap);
	}
	if (controls.SWITCHMOD) { mmMenuMods(); return; }
	if (controls.DEV_ACCESS && Options.devMode && !Flags.DISABLE_EDITORS) {
		persistentUpdate = false; persistentDraw = true;
		openSubState(new EditorPicker());
		return;
	}
	var oldRow = mmMainRow;
	var oldColumn = mmMainColumn;
	if (controls.UP_P || controls.DOWN_P) {
		mmMainRow = (mmMainRow + (controls.DOWN_P ? 1 : 2)) % 3;
		mmMainColumn = Std.int(Math.min(mmMainColumn, mmMainButtons[mmMainRow].length - 1));
	}
	if (controls.LEFT_P || controls.RIGHT_P)
		mmMainColumn = (mmMainColumn + (controls.RIGHT_P ? 1 : mmMainButtons[mmMainRow].length - 1)) % mmMainButtons[mmMainRow].length;
	var mouseMoved = mmMenuMouseMoved();
	var hovered = false;
	for (row in 0...mmMainButtons.length) for (column in 0...mmMainButtons[row].length)
		if (FlxG.mouse.overlaps(mmMainButtons[row][column].sprite)) {
			hovered = true;
			if (mouseMoved || FlxG.mouse.justPressed) { mmMainRow = row; mmMainColumn = column; }
		}
	if (oldRow != mmMainRow || oldColumn != mmMainColumn) mmMainRefresh();
	if (mmMainReady >= 0.6 && (controls.ACCEPT || (hovered && FlxG.mouse.justPressed))) mmMainSelect();
	if (controls.BACK) { mmMenuSound("cancelMenu"); FlxG.switchState(new ModState("MMTitle")); }
}

function destroy() { mmMenuDispose(); }
