import data.ui.MMMenu;

var mmFreeplayCategories = [];
var mmFreeplayCards = [];
var mmFreeplayPortraits = [];
var mmFreeplaySongUi = [];
var mmFreeplayCategory = 0;
var mmFreeplaySong = 0;
var mmFreeplayInSongs = false;
var mmFreeplayBusy = false;
var mmFreeplayTitle = null;
var mmFreeplayName = null;
var mmFreeplayHint = null;
var mmFreeplayArrows = [];

function create() {
	mmMenuBackground(true);
	mmMenuMusic("freakyMenu", false, true);
	mmMenuCamera.zoom = 0.94;
	mmFreeplayCategories = Json.parse(Assets.getText(Paths.json("ui/freeplay")));
	mmFreeplayCategory = Std.int(Math.max(0, Math.min(mmMenuSession.category, mmFreeplayCategories.length - 1)));
	mmFreeplayTitle = mmMenuAnim("modstuff/freeplay/Freeplay_Assets", "Title", 0, 32.5);
	mmFreeplayTitle.screenCenter(FlxAxes.X); mmFreeplayTitle.x += 20;
	var positions = [[56.55, 130.5], [257.35, 130.5], [442.65, 130.5], [638.55, 130.5], [833.8, 130.5], [1028, 130.5], [268.7, 472.35], [736.35, 472.35]];
	for (i in 0...mmFreeplayCategories.length) {
		var card = mmMenuAnim("modstuff/freeplay/Freeplay_Assets", mmFreeplayCategories[i].name, positions[i][0] - 25, positions[i][1] - 15);
		mmFreeplayCards.push(card);
	}
	var banner = mmMenuPicture("modstuff/freeplay/HUD_Freeplay_1", 0, 20);
	banner.screenCenter(FlxAxes.X); banner.color = 0xFFFF0000;
	mmFreeplaySongUi.push(banner);
	mmFreeplayName = mmMenuText("", 50, 620, 1180, 32, 0xFFFF0000, "Mario64.ttf", "center");
	mmFreeplayName.scrollFactor.set(0.4, 0.4);
	mmFreeplayName.borderSize = 4.4;
	mmFreeplaySongUi.push(mmFreeplayName);
	for (i in 0...2) {
		var arrow = mmMenuPicture("modstuff/freeplay/arrow", 0, 0, 0.6);
		arrow.flipX = i == 0; arrow.color = 0xFFFF0000;
		arrow.x = i == 0 ? 0 : FlxG.width - arrow.width;
		arrow.screenCenter(FlxAxes.Y);
		mmFreeplayArrows.push(arrow); mmFreeplaySongUi.push(arrow);
	}
	mmFreeplayHint = mmMenuText("", 0, 680, FlxG.width, 16, 0xFFCC3333, "mariones.ttf", "center");
	if (mmMenuSession.inSongs) mmFreeplayOpenSongs(false);
	else mmFreeplayShowCategories();
}

function mmFreeplayShowCategories() {
	mmFreeplayInSongs = mmMenuSession.inSongs = false;
	mmFreeplayTitle.visible = true;
	for (card in mmFreeplayCards) card.visible = true;
	for (sprite in mmFreeplaySongUi) sprite.visible = false;
	for (entry in mmFreeplayPortraits) entry.sprite.visible = false;
	mmFreeplayHint.text = "Arrows / Mouse: Select   Enter: Open   Back: Main Menu   Tab: Mods";
	mmFreeplayHighlight();
}

function mmFreeplayHighlight(?sound) {
	if (sound) mmMenuSound();
	mmMenuSession.category = mmFreeplayCategory;
	for (i in 0...mmFreeplayCards.length) {
		mmFreeplayCards[i].color = i == mmFreeplayCategory ? 0xFFFFFFFF : 0xFF505050;
		mmFreeplayCards[i].alpha = i == mmFreeplayCategory ? 1 : 0.9;
	}
}

function mmFreeplayOpenSongs(?sound) {
	if (sound == null) sound = true;
	if (sound) mmMenuSound("confirmMenu");
	mmFreeplayInSongs = mmMenuSession.inSongs = true;
	mmFreeplayTitle.visible = false;
	for (card in mmFreeplayCards) card.visible = false;
	for (sprite in mmFreeplaySongUi) sprite.visible = true;
	for (entry in mmFreeplayPortraits) { if (entry.move != null) entry.move.cancel(); remove(entry.sprite, true); entry.sprite.destroy(); }
	mmFreeplayPortraits = [];
	var songs = mmFreeplayCategories[mmFreeplayCategory].songs;
	mmFreeplaySong = sound ? 0 : Std.int(Math.max(0, Math.min(mmMenuSession.song, songs.length - 1)));
	for (i in 0...songs.length) {
		var portrait = mmMenuPicture("modstuff/freeplay/charicon/Char" + songs[i][2]);
		portrait.x = 640 + 430 * (i - mmFreeplaySong) - portrait.width / 2;
		portrait.y = 370 - portrait.height / 2 + (i == mmFreeplaySong ? 0 : 50);
		portrait.color = i == mmFreeplaySong ? 0xFFFF0000 : 0xFF610000;
		mmFreeplayPortraits.push({sprite: portrait, move: null});
	}
	// Keep arrows and labels above the portraits without destroying/recreating them.
	for (sprite in mmFreeplaySongUi) { remove(sprite, true); add(sprite); }
	remove(mmFreeplayHint, true); add(mmFreeplayHint);
	mmFreeplayHint.text = "Left / Right: Select   Enter: Play   Back: Categories   Tab: Mods";
	mmFreeplayChangeSong(0, false);
}

function mmFreeplayChangeSong(change, ?sound) {
	if (sound == null) sound = true;
	var songs = mmFreeplayCategories[mmFreeplayCategory].songs;
	mmFreeplaySong = (mmFreeplaySong + change + songs.length) % songs.length;
	mmMenuSession.song = mmFreeplaySong;
	if (sound) mmMenuSound();
	mmFreeplayName.text = songs[mmFreeplaySong][0];
	for (i in 0...mmFreeplayPortraits.length) {
		var entry = mmFreeplayPortraits[i];
		if (entry.move != null) entry.move.cancel();
		entry.sprite.color = i == mmFreeplaySong ? 0xFFFF0000 : 0xFF610000;
		entry.move = mmMenuTween(entry.sprite, {
			x: 640 + 430 * (i - mmFreeplaySong) - entry.sprite.width / 2,
			y: 370 - entry.sprite.height / 2 + (i == mmFreeplaySong ? 0 : 50)
		}, 0.2, {ease: FlxEase.expoOut});
	}
}

function mmFreeplayPlay() {
	mmFreeplayBusy = true;
	mmMenuSound("FREEPLAY_START");
	mmMenuBloomFlash(2, 0.1, 0, 0.5);
	if (Options.flashingMenu) mmMenuCamera.shake(0.002, 0.2);
	FlxG.mouse.visible = false;
	var song = mmFreeplayCategories[mmFreeplayCategory].songs[mmFreeplaySong][1];
	for (entry in mmFreeplayPortraits) {
		if (entry.move != null) entry.move.cancel();
		mmMenuTween(entry.sprite, {alpha: 0}, entry == mmFreeplayPortraits[mmFreeplaySong] ? 2 : 1, {ease: FlxEase.quadIn});
	}
	for (sprite in mmFreeplaySongUi) mmMenuTween(sprite, {alpha: 0}, 1, {ease: FlxEase.quadIn});
	mmMenuTween(mmFreeplayHint, {alpha: 0}, 0.3);
	mmMenuTween(mmMenuCamera, {zoom: mmMenuCamera.zoom + 0.2}, 2, {ease: FlxEase.cubeOut});
	FlxG.sound.music.fadeOut(0.2);
	mmMenuSession.musicName = "";
	mmMenuSession.music = null;
	var black = new FlxSprite().makeGraphic(FlxG.width * 2, FlxG.height * 2, 0xFF000000);
	black.screenCenter(); black.scrollFactor.set(); black.alpha = 0; add(black);
	mmMenuTween(black, {alpha: 1}, 2, {startDelay: 1, onComplete: function(_) {
		Options.freeplayLastSong = song;
		Options.freeplayLastDifficulty = "normal";
		Options.freeplayLastVariation = null;
		PlayState.loadSong(song, "normal", null, false, false);
		FlxG.switchState(new PlayState());
	}});
}

function update(elapsed) {
	if (subState != null) return;
	mmMenuTick(elapsed, !mmFreeplayInSongs && !mmFreeplayBusy);
	if (mmFreeplayBusy) return;
	if (controls.SWITCHMOD) { mmMenuMods(); return; }
	var mouseMoved = mmMenuMouseMoved();
	if (mmFreeplayInSongs) {
		if (controls.LEFT_P || FlxG.mouse.wheel > 0) mmFreeplayChangeSong(-1);
		if (controls.RIGHT_P || FlxG.mouse.wheel < 0) mmFreeplayChangeSong(1);
		if (FlxG.mouse.justPressed) {
			if (FlxG.mouse.overlaps(mmFreeplayArrows[0])) mmFreeplayChangeSong(-1);
			else if (FlxG.mouse.overlaps(mmFreeplayArrows[1])) mmFreeplayChangeSong(1);
			else if (FlxG.mouse.overlaps(mmFreeplayPortraits[mmFreeplaySong].sprite)) { mmFreeplayPlay(); return; }
		}
		if (controls.ACCEPT) { mmFreeplayPlay(); return; }
		if (controls.BACK) { mmMenuSound("cancelMenu"); mmFreeplayShowCategories(); }
	} else {
		mmFreeplayTitle.offset.y = Math.floor(8 * Math.sin(mmMenuTime + 3.432));
		var oldCategory = mmFreeplayCategory;
		if (controls.LEFT_P) mmFreeplayCategory = (mmFreeplayCategory + 7) % 8;
		if (controls.RIGHT_P) mmFreeplayCategory = (mmFreeplayCategory + 1) % 8;
		if (controls.UP_P || controls.DOWN_P) mmFreeplayCategory = mmFreeplayCategory < 6 ? (mmFreeplayCategory < 3 ? 6 : 7) : (mmFreeplayCategory == 6 ? 1 : 4);
		var hovered = false;
		for (i in 0...mmFreeplayCards.length) {
			var card = mmFreeplayCards[i];
			card.offset.y = Math.floor(8 * Math.sin(mmMenuTime + i * 0.2)) * 0.75;
			if (FlxG.mouse.overlaps(card)) {
				hovered = true;
				if (mouseMoved || FlxG.mouse.justPressed) mmFreeplayCategory = i;
			}
		}
		if (oldCategory != mmFreeplayCategory) mmFreeplayHighlight(true);
		if (controls.ACCEPT || (hovered && FlxG.mouse.justPressed)) { mmFreeplayOpenSongs(); return; }
		if (controls.BACK) { mmMenuSound("cancelMenu"); FlxG.switchState(new ModState("MMMainMenu")); }
	}
}

function destroy() { mmMenuDispose(); }
