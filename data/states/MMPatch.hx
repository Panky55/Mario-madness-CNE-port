import data.ui.MMMenu;

var mmPatchText = null;
var mmPatchCamera = null;
var mmPatchTarget = 30.0;
var mmPatchDrag = false;
var mmPatchMouseY = 0.0;
var mmPatchDragY = 30.0;

function create() {
	FlxG.mouse.visible = true;
	mmMenuMusic("freakyMenu");
	mmPatchCamera = mmMenuCamera = FlxG.camera;
	mmMenuPicture("mainmenu/Patch/patch0");
	mmMenuPicture("mainmenu/Patch/patch1", 10, 40);
	mmMenuText("2.0.1\n01/23/2024", 40, 80, 360, 24);
	mmPatchText = mmMenuText(Assets.getText(Paths.txt("Patchs/0")), 500, 30, 700, 36, 0xFFFFFFFF, "ModernDOS.ttf");
	var glitch = mmMenuShader(mmPatchCamera, "menuGlitch");
	if (glitch != null) { glitch.time = 0; glitch.glitchAmount = 0.4; }
	mmMenuShader(mmPatchCamera, "tvStatic");
	var help = mmMenuText("Scroll / Drag: Browse   Back: Main Menu", 0, 690, FlxG.width, 16, 0xFFFF0000, "mariones.ttf", "center");
	help.scrollFactor.set();
}

function update(elapsed) {
	if (subState != null) return;
	mmMenuTick(elapsed);
	if (controls.BACK) { mmMenuSound("cancelMenu"); FlxG.switchState(new ModState("MMMainMenu")); return; }
	if (controls.SWITCHMOD) { mmMenuMods(); return; }
	if (FlxG.mouse.justPressed && FlxG.mouse.screenX > 470) {
		mmPatchDrag = true; mmPatchMouseY = FlxG.mouse.screenY; mmPatchDragY = mmPatchText.y;
	}
	if (!FlxG.mouse.pressed) mmPatchDrag = false;
	if (mmPatchDrag) mmPatchTarget = mmPatchDragY + FlxG.mouse.screenY - mmPatchMouseY;
	mmPatchTarget += FlxG.mouse.wheel * 50;
	if (controls.UP) mmPatchTarget += elapsed * 500;
	if (controls.DOWN) mmPatchTarget -= elapsed * 500;
	mmPatchTarget = Math.max(Math.min(30, FlxG.height - mmPatchText.height - 45), Math.min(30, mmPatchTarget));
	mmPatchText.y += (mmPatchTarget - mmPatchText.y) * Math.min(1, elapsed * 9);
}

function destroy() { mmMenuDispose(); }
