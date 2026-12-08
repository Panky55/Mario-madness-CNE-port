function postCreate() {
	bg.loadGraphic(Paths.image("modstuff/freeplay/HUD_Freeplay_2"));
	bg.color = 0xFFFF0000;
	bg.antialiasing = Options.antialiasing;
	bg.updateHitbox();
	bg.screenCenter();
	coloredBG.visible = false;
}
