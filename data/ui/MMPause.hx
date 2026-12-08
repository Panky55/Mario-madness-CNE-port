import data.ui.MMMenu;

var mmPauseCamera = null;
var mmPauseButtons = [];
var mmPauseInformation = [];
var mmPausePanel = null;
var mmPauseArrow = null;
var mmPauseSomari = null;
var mmPauseBackdrop = null;
var mmPauseBotLabel = null;
var mmPauseShader = null;
var mmPauseBusy = false;
var mmPauseRetro = false;
var mmPausePiracy = false;
var mmPauseDetails = false;
var mmPauseMouse = false;
var mmPauseCountdown = null;

function create(event) {
	event.cancel();
	var stage = PlayState.SONG.stage;
	mmPauseRetro = stage == "somari";
	mmPausePiracy = stage == "piracy";
	var cutscene = event.options.indexOf("Resume Cutscene") >= 0;
	if (!cutscene) event.options = ["Resume", "Restart Song", "Botplay", "Exit to menu"];
	event.music = stage == "bootleg" ? "GD/breakfast1" : (stage == "warioworld" ? "Wario/breakfast1" : "breakfast" + FlxG.random.int(1, 3));
	mmPauseMouse = FlxG.mouse.visible;
	FlxG.mouse.visible = true;
	mmPauseCamera = new FlxCamera(0, 0, FlxG.width, FlxG.height);
	mmPauseCamera.bgColor = 0;
	FlxG.cameras.add(mmPauseCamera, false);
	cameras = [mmPauseCamera];
	mmPauseBackdrop = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
	mmPauseBackdrop.alpha = 0; add(mmPauseBackdrop);
	mmMenuTween(mmPauseBackdrop, {alpha: 0.7}, 0.4, {ease: FlxEase.quartOut});
	var infoX = mmPausePiracy ? 26 : 566;
	var color = mmPausePiracy ? 0xFFFF0000 : 0xFFFFFFFF;
	var mode = mmMenuText("Freeplay", infoX, 31, 630, 17, color);
	mmPauseInformation.push(mode);
	var topLine = new FlxSprite(infoX, 61).makeGraphic(630, 3, color); add(topLine); mmPauseInformation.push(topLine);
	var name = PlayState.SONG.meta.displayName;
	mmPauseInformation.push(mmMenuText(name, infoX, 71, 630, 22, color));
	var author = game.scripts.get("mmAuthorText");
	if (author == null) author = "";
	var composer = mmMenuText(StringTools.replace(Std.string(author), "\n", " "), infoX, 111, 630, 17, color);
	mmPauseInformation.push(composer);
	var path = Paths.txt("ui/descriptions/" + PlayState.SONG.meta.name);
	var description = Assets.exists(path) ? StringTools.trim(Assets.getText(path)).split("\n") : ["", ""];
	var credits = mmMenuText(description.length > 1 ? StringTools.trim(description.slice(1).join("\n")) : "", infoX, 151, 630, 17, color);
	mmPauseInformation.push(credits);
	var descY = credits.y + credits.height + 20;
	mmPauseInformation.push(mmMenuText("Description", infoX, descY, 630, 17, color));
	var descLine = new FlxSprite(infoX, descY + 30).makeGraphic(630, 3, color); add(descLine); mmPauseInformation.push(descLine);
	mmPauseInformation.push(mmMenuText(description[0], infoX, descY + 40, 630, 17, color));
	for (sprite in mmPauseInformation) {
		sprite.alpha = 0;
		if (!mmPauseRetro) mmMenuTween(sprite, {alpha: 1}, 0.4, {startDelay: 0.3, ease: FlxEase.quartOut});
	}
	if (mmPauseRetro) {
		mmPauseSomari = mmMenuPicture("modstuff/pause/imtiredofthisfuckingmenu", 260, 60, 0.9);
		mmPauseSomari.alpha = 0.5;
	}
	mmPausePanel = mmMenuPicture("modstuff/pause/momichi" + (mmPauseRetro ? "PIXEL" : ""), -550, 0, mmPauseRetro ? 3.71 : 1);
	mmPausePanel.screenCenter(FlxAxes.Y);
	mmPausePanel.y += mmPauseRetro ? -4 : 0;
	mmPausePanel.antialiasing = !mmPauseRetro && Options.antialiasing;
	mmMenuTween(mmPausePanel, {x: mmPauseRetro ? 300 : -200}, 0.2, {ease: FlxEase.backOut});
	if (!mmPauseRetro && Options.gameplayShaders) {
		mmPauseShader = new CustomShader("menuStatic");
		mmPauseShader.iTime = 0;
		mmPausePanel.shader = mmPauseShader;
	}
	var files = ["Resume", "Restart", "Botplay", "Exit"];
	var prefixes = ["credits", "freeplay", "options", "Exit"];
	for (i in 0...event.options.length) {
		var slot = i;
		if (cutscene) slot = StringTools.startsWith(event.options[i], "Resume") ? 0 : (StringTools.startsWith(event.options[i], "Restart") ? 1 : 3);
		var button = mmMenuAnim("mainmenu/pause/Mario_pause_" + files[slot] + (mmPauseRetro ? "PIXEL" : ""), prefixes[slot] + " white", -330, 88 + (mmPauseRetro ? 20 : 0) + i * (mmPauseRetro ? 130 : 150));
		button.animation.addByPrefix("selected", prefixes[slot] + " basic", 24, true);
		button.scale.set(mmPauseRetro ? 3.468 : 0.5, mmPauseRetro ? 3.468 : 0.5);
		button.updateHitbox(); button.antialiasing = !mmPauseRetro && Options.antialiasing;
		mmMenuTween(button, {x: mmPauseRetro ? 320 : 20}, 0.2, {ease: FlxEase.backOut});
		mmPauseButtons.push(button);
		if (cutscene && event.options[i] == "Skip Cutscene") {
			button.visible = false;
			var label = mmMenuText("Skip Cutscene", mmPauseRetro ? 320 : 20, button.y + 24, button.width, 30, color, "mariones.ttf", "center");
			mmPauseButtons[i] = label;
		}
	}
	mmPauseBotLabel = mmMenuText("BOTPLAY", 20, FlxG.height - 40, FlxG.width - 40, 32, color, "vcr.ttf", "right");
	mmPauseBotLabel.visible = game.playerStrums != null && game.playerStrums.cpu;
	if (mmPauseRetro || mmPausePiracy) {
		mmPauseArrow = mmMenuPicture("modstuff/pause/arrow", mmPausePiracy ? 40 : 760, mmPausePiracy ? 670 : 350, 3.71);
		mmPauseArrow.antialiasing = false;
	}
	mmPauseHighlight();
}

function mmPauseHighlight() {
	for (i in 0...mmPauseButtons.length) {
		var sprite = mmPauseButtons[i];
		if (sprite.animation.exists("selected")) sprite.animation.play(i == curSelected ? "selected" : "idle");
		sprite.alpha = i == curSelected ? 1 : 0.9;
		sprite.color = i == curSelected ? 0xFFFFFFFF : 0xFF878282;
	}
}

function mmPauseToggleDetails(show) {
	if (mmPauseDetails == show) return;
	mmPauseDetails = show;
	var panelX = show ? (mmPausePiracy ? -900 : -200) : (mmPauseRetro ? 300 : -200);
	mmMenuTween(mmPausePanel, {x: panelX}, 0.2, {ease: FlxEase.backOut});
	for (sprite in mmPauseButtons)
		mmMenuTween(sprite, {x: show ? (mmPausePiracy ? -900 : -200) : (mmPauseRetro ? 320 : 20)}, 0.2, {ease: FlxEase.backOut});
	if (mmPauseSomari != null) mmMenuTween(mmPauseSomari, {alpha: show ? 1 : 0.5}, 0.2);
	mmPauseArrow.flipX = show;
}

function onSelectOption(event) {
	if (event.name == "Botplay") {
		event.cancel();
		var player = game.playerStrums;
		if (player != null) { player.cpu = !player.cpu; game.validScore = false; mmPauseBotLabel.visible = player.cpu; }
		mmMenuSound();
	} else if (event.name == "Resume" && FlxG.save.data.mmResumeWait == true) {
		event.cancel();
		if (mmPauseBusy) return;
		mmPauseBusy = true;
		for (sprite in mmPauseButtons) sprite.visible = false;
		for (sprite in mmPauseInformation) sprite.visible = false;
		mmPausePanel.visible = false;
		if (mmPauseArrow != null) mmPauseArrow.visible = false;
		if (mmPauseSomari != null) mmPauseSomari.visible = false;
		mmPauseCountdown = mmMenuText("", 0, FlxG.height / 2 - 50, FlxG.width, 72, mmPausePiracy ? 0xFFFF0000 : 0xFFFFFFFF, "vcr.ttf", "center");
		var seconds = 60 / Conductor.bpm;
		for (i in 0...3) {
			var count = 3 - i;
			mmMenuDelay(seconds * (i + 1), function(_) { mmPauseCountdown.text = Std.string(count); mmMenuSound("Metronome_Tick"); });
		}
		mmMenuDelay(seconds * 4, function(_) { close(); });
	}
}

function update(elapsed) {
	if (subState != null) return;
	mmMenuTick(elapsed);
	if (pauseMusic != null) pauseMusic.volume = Math.min(0.5, pauseMusic.volume + elapsed * 0.5);
	if (mmPauseShader != null) mmPauseShader.iTime = mmMenuTime;
	if (mmPauseBusy) return;
	if (mmPauseArrow != null) {
		mmPauseArrow.x = (mmPausePiracy ? 40 : (mmPauseDetails ? 360 : 760)) - (Std.int(mmMenuTime * 2) % 2) * 10;
		if (controls.LEFT_P || controls.RIGHT_P || (FlxG.mouse.justPressed && FlxG.mouse.overlaps(mmPauseArrow)))
			mmPauseToggleDetails(controls.RIGHT_P || (!controls.LEFT_P && !mmPauseDetails));
		if (mmPauseDetails) { if (controls.BACK) mmPauseToggleDetails(false); return; }
	}
	var previous = curSelected;
	var change = (controls.DOWN_P ? 1 : 0) - (controls.UP_P ? 1 : 0) - FlxG.mouse.wheel;
	curSelected = (curSelected + change % mmPauseButtons.length + mmPauseButtons.length) % mmPauseButtons.length;
	var moved = mmMenuMouseMoved();
	var hovered = false;
	for (i in 0...mmPauseButtons.length) if (FlxG.mouse.overlaps(mmPauseButtons[i])) {
		hovered = true;
		if (moved || FlxG.mouse.justPressed) curSelected = i;
	}
	if (previous != curSelected) { mmMenuSound(); mmPauseHighlight(); }
	if (controls.BACK) { curSelected = 0; selectOption(); }
	else if (controls.ACCEPT || (hovered && FlxG.mouse.justPressed)) selectOption();
}

function destroy() {
	mmMenuDispose();
	FlxG.mouse.visible = mmPauseMouse;
	if (mmPauseCamera != null && FlxG.cameras.list.contains(mmPauseCamera)) FlxG.cameras.remove(mmPauseCamera);
}
