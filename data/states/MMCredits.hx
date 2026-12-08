import data.ui.MMMenu;

var mmCreditsCamera = null;
var mmCreditsTarget = 200.0;
var mmCreditsBottom = 12920.0;

function create() {
	mmCreditsCamera = mmMenuCamera = FlxG.camera;
	FlxG.mouse.visible = true;
	mmMenuMusic("creditsmenu", true);
	var bg = mmMenuPicture("modstuff/freeplay/HUD_Freeplay_2");
	bg.screenCenter(); bg.color = 0xFFFF0000; bg.scrollFactor.set();
	var noise = mmMenuAnim("modstuff/estatica_uwu", "Estatica papu", 0, 0, 15);
	noise.color = 0xFFFF0000; noise.alpha = 0.3; noise.antialiasing = false; noise.scrollFactor.set();
	var overlay = mmMenuPicture("credits/credits1");
	overlay.screenCenter(); overlay.scrollFactor.set();
	for (i in 0...41) {
		var info = StringTools.trim(Assets.getText(Paths.txt("creditsTexts/dev" + (i + 1)))).split("\n");
		var y = i * 300 + 60;
		var portrait = mmMenuPicture("credits/Char" + (i + 1), i % 2 == 0 ? -50 : 850, y - 160, 0.85);
		portrait.color = 0xFFFF0000;
		var panel = new FlxSprite(400, y - 9).makeGraphic(500, 275, 0xFF000000);
		panel.alpha = 0.5; add(panel);
		mmMenuText(StringTools.trim(info[0]), 430, y - 10, 0, 48, 0xFFFF0000, "Mario64.ttf");
		mmMenuText(StringTools.trim(info[1]), 430, y + 40, 0, 26, 0xFFFF0000, "Mario64.ttf");
		mmMenuText(StringTools.trim(info.slice(2).join("\n")), 430, y + 72, 450, 21, 0xFFFF0000, "Mario64.ttf");
	}
	var thanks = StringTools.trim(Assets.getText(Paths.txt("creditsTexts/specialThanks"))).split("\n");
	var thanksY = 40 * 300 + 425;
	var panel = new FlxSprite((FlxG.width - 700) / 2, thanksY).makeGraphic(700, (thanks.length + 4) * 35, 0xFF000000);
	panel.alpha = 0.5; add(panel);
	mmMenuText("Special Thanks", 0, thanksY + 20, FlxG.width, 48, 0xFFFF0000, "Mario64.ttf", "center");
	for (i in 0...thanks.length)
		mmMenuText(StringTools.trim(thanks[i]), 0, thanksY + 90 + i * 30, FlxG.width, 21, 0xFFFF0000, "Mario64.ttf", "center");
	mmCreditsBottom = Math.max(200, thanksY + panel.height - FlxG.height / 2 + 40);
	mmCreditsCamera.scroll.y = mmCreditsTarget - FlxG.height / 2;
	var help = mmMenuText("Scroll / Up / Down: Browse   Back: Main Menu", 0, FlxG.height - 30, FlxG.width, 16, 0xFFFF0000, "mariones.ttf", "center");
	help.scrollFactor.set();
}

function update(elapsed) {
	if (subState != null) return;
	mmMenuTick(elapsed);
	if (controls.BACK) { mmMenuSound("cancelMenu"); FlxG.switchState(new ModState("MMMainMenu")); return; }
	if (controls.SWITCHMOD) { mmMenuMods(); return; }
	mmCreditsTarget -= FlxG.mouse.wheel * 40;
	if (controls.UP) mmCreditsTarget -= elapsed * 650;
	if (controls.DOWN) mmCreditsTarget += elapsed * 650;
	if (FlxG.keys.justPressed.HOME) mmCreditsTarget = 200;
	if (FlxG.keys.justPressed.END) mmCreditsTarget = mmCreditsBottom;
	mmCreditsTarget = Math.max(200, Math.min(mmCreditsBottom, mmCreditsTarget));
	mmCreditsCamera.scroll.y += (mmCreditsTarget - FlxG.height / 2 - mmCreditsCamera.scroll.y) * Math.min(1, elapsed * 5);
}

function destroy() { mmMenuDispose(); }
