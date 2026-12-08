// Keep the native settings' controls and save logic, with the mod's background.
function postCreate() {
	bg.loadGraphic(Paths.image("modstuff/freeplay/HUD_Freeplay_2"));
	bg.color = 0xFFFF0000;
	bg.antialiasing = Options.antialiasing;
	updateBG();
	FlxG.sound.playMusic(Paths.music("options"), 0.8);
}
