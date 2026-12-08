import data.ui.MMMenu;

var mmTitleWarning = null;
var mmTitleWarningText = null;
var mmTitleHud = null;
var mmTitleWorld = null;
var mmTitleCurtain = null;
var mmTitleBlack = null;
var mmTitleLogo = null;
var mmTitleEnter = null;
var mmTitleBf = null;
var mmTitleGf = null;
var mmTitleHands = [];
var mmTitleBusy = false;
var mmTitleReady = false;
var mmTitleBeat = -1;
var mmTitleNoise = null;
var mmTitleBloom = null;

function create() {
	FlxG.mouse.visible = false;
	if (!mmMenuSession.warningSeen) {
		if (FlxG.sound.music != null) FlxG.sound.music.stop();
		mmMenuSession.musicName = "";
		mmTitleWarning = mmMenuPicture("warningscreen");
		mmTitleWarning.screenCenter();
		mmTitleWarningText = mmMenuText("Press Enter to continue", 0, FlxG.height - 55, FlxG.width, 20, 0xFFFF0000, "mariones.ttf", "center");
	} else mmTitleBuild();
}

function mmTitleBuild() {
	mmTitleWorld = mmMenuCamera = FlxG.camera;
	mmTitleWorld.zoom = 0.89;
	mmTitleWorld.scroll.y = -50;
	mmTitleHud = new FlxCamera();
	mmTitleHud.bgColor = 0;
	FlxG.cameras.add(mmTitleHud, false);
	for (camera in [mmTitleWorld, mmTitleHud]) {
		var ntsc = mmMenuShader(camera, "menuNtsc");
		if (ntsc != null) { ntsc.uFrame = 0; ntsc.uScanlineEffect = 1; }
		var bloom = mmMenuShader(camera, "menuBloom");
		if (bloom != null) { bloom.Size = 3; bloom.dim = 2; bloom.Quality = 8; bloom.Directions = 16; }
		if (camera == mmTitleHud) mmTitleBloom = bloom;
	}
	if (mmMenuEffects()) {
		mmTitleNoise = new CustomShader("tvStatic");
		mmTitleNoise.iTime = 0; mmTitleNoise.strengthMulti = 1; mmTitleNoise.imtoolazytonamethis = 0;
		mmTitleWorld.addShader(mmTitleNoise);
	}
	var staticSprite = mmMenuAnim("modstuff/estatica_uwu", "Estatica papu", 0, -350, 15);
	staticSprite.alpha = 0.33;
	staticSprite.color = 0xFFFF0000;
	staticSprite.antialiasing = false;
	staticSprite.screenCenter(FlxAxes.X);
	// The source title uses a 921x691 game area and a (-170,-26.5) group.
	var dx = (FlxG.width - 921) / 2 - 170;
	var dy = (FlxG.height - 691) / 2 - 26.5;
	mmMenuPicture("title/floor", -40.0567375886525 + dx, 360 + dy, 0.95);
	for (i in 0...2) {
		var hand = mmMenuAnim("title/titleAssets", "Spookihand", 96 + 601 * i + dx, 125 + dy);
		hand.scale.set(0.75, 0.75); hand.updateHitbox(); hand.flipX = i == 1;
		var glitch = null;
		if (mmMenuEffects()) { glitch = new CustomShader("menuGlitch"); glitch.cameraMode = false; glitch.time = 0; glitch.glitchAmount = 0.2; hand.shader = glitch; }
		mmTitleHands.push({sprite: hand, y: 125 + dy, shader: glitch});
	}
	mmTitleBf = mmMenuAnim("title/titleAssets", "BF", 303 + dx, 312 + dy, 24, false);
	mmTitleGf = mmMenuAnim("title/titleAssets", "GF", 705 + dx, 230 + dy, 24, false);
	for (sprite in [mmTitleBf, mmTitleGf]) { sprite.scale.set(0.75, 0.75); sprite.updateHitbox(); }
	mmTitleLogo = mmMenuPicture("title/MMv2LogoFINAL", 0, 60, 0.295 * 0.9);
	mmTitleLogo.screenCenter(FlxAxes.X); mmTitleLogo.cameras = [mmTitleHud];
	mmTitleEnter = mmMenuAnim("title/enter", "EnterLoop", 0, 560, 24, false);
	mmTitleEnter.animation.addByPrefix("press", "EnterBegin", 24, false);
	mmTitleEnter.screenCenter(FlxAxes.X); mmTitleEnter.x -= 2; mmTitleEnter.cameras = [mmTitleHud];
	mmTitleCurtain = mmMenuPicture("title/duh");
	mmTitleCurtain.scale.set(1.289 * 0.9, 1.286 * 0.9);
	mmTitleCurtain.updateHitbox(); mmTitleCurtain.screenCenter();
	mmTitleCurtain.y = -682.501606766917 * 0.25;
	mmTitleCurtain.cameras = [mmTitleHud];
	// Extend the curtain art across the wider CNE viewport without resizing the window.
	mmTitleCurtain.scale.x *= Math.max(1, FlxG.width / mmTitleCurtain.width);
	mmTitleCurtain.updateHitbox(); mmTitleCurtain.screenCenter(FlxAxes.X);
	mmTitleBlack = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
	mmTitleBlack.cameras = [mmTitleHud]; add(mmTitleBlack);
	var stepSeconds = 60 / 45.593 / 4;
	mmMenuDelay(stepSeconds * 2, function(_) {
		mmMenuMusic("freakyMenu", true);
		FlxG.sound.music.volume = 0;
		FlxG.sound.music.fadeIn(stepSeconds * 32, 0, 0.8);
		mmMenuTween(mmTitleBlack, {alpha: 0}, stepSeconds * 6, {onComplete: function(_) { mmTitleReady = true; }});
		mmMenuTween(mmTitleCurtain, {y: -682.501606766917}, stepSeconds * 4, {ease: FlxEase.circOut});
		mmMenuTween(mmTitleWorld, {zoom: 0.89}, stepSeconds * 12, {ease: FlxEase.circOut});
	});
}

function mmTitleAccept() {
	mmTitleBusy = true;
	mmMenuSound("confirmMenu");
	mmMenuBloomFlash(36, 0.25, 3, 1.5);
	mmTitleEnter.offset.set(127, 85);
	mmTitleEnter.animation.play("press", true);
	mmTitleEnter.animation.finishCallback = function(_) { mmTitleEnter.visible = false; };
	var stepSeconds = 60 / 45.593 / 4;
	mmMenuTween(mmTitleWorld, {zoom: mmTitleWorld.zoom + 0.075}, stepSeconds * 4, {ease: FlxEase.circOut});
	mmMenuDelay(stepSeconds * 2, function(_) {
		mmMenuTween(mmTitleCurtain, {y: 3}, stepSeconds * 4.6, {ease: FlxEase.quintOut});
		mmMenuTween(mmTitleBlack, {alpha: 1}, stepSeconds * 2, {startDelay: 0.04,
			onComplete: function(_) { FlxG.switchState(new ModState("MMMainMenu")); }});
	});
}

function update(elapsed) {
	if (subState != null) return;
	mmMenuTick(elapsed);
	if (mmTitleWarning != null) {
		if (!mmTitleBusy && (controls.ACCEPT || controls.BACK)) {
			mmTitleBusy = true;
			mmMenuSession.warningSeen = true;
			mmMenuTween(mmTitleWarningText, {alpha: 0}, 0.3);
			mmMenuTween(mmTitleWarning, {alpha: 0}, 0.5, {onComplete: function(_) {
				remove(mmTitleWarning, true); mmTitleWarning.destroy(); mmTitleWarning = null;
				remove(mmTitleWarningText, true); mmTitleWarningText.destroy();
				mmTitleBusy = false; mmTitleBuild();
			}});
		}
		return;
	}
	var songTime = FlxG.sound.music != null ? FlxG.sound.music.time : 0;
	var beat = songTime / 1000 * 45.593 / 60;
	if (mmTitleNoise != null) mmTitleNoise.iTime = songTime;
	for (i in 0...mmTitleHands.length) {
		var entry = mmTitleHands[i];
		entry.sprite.y = entry.y + 20 * Math.cos(beat / 2 * Math.PI);
		entry.sprite.offset.x = 80.125 + Math.sin(mmMenuTime * 27 + i) * 3.5;
		entry.sprite.angle = 10 * (i == 1 ? -1 : 1) * Math.sin(beat / 2 * Math.PI);
		if (entry.shader != null) entry.shader.time = songTime;
	}
	mmTitleLogo.y = 60 + 7.5 * Math.cos(beat / 3 * Math.PI);
	var currentBeat = Std.int(beat);
	if (currentBeat != mmTitleBeat) {
		mmTitleBeat = currentBeat;
		mmTitleBf.animation.play("idle", true); mmTitleGf.animation.play("idle", true);
		if (currentBeat % 2 == 0 && !mmTitleBusy) mmTitleEnter.animation.play("idle", true);
	}
	if (mmTitleBloom != null && !mmTitleBusy) mmTitleBloom.Size = 1 + 0.5 * Math.sin(beat * 2);
	if (mmTitleReady && !mmTitleBusy && controls.ACCEPT) mmTitleAccept();
	if (controls.SWITCHMOD && !mmTitleBusy) mmMenuMods();
}

function destroy() {
	mmMenuDispose();
	if (mmTitleHud != null && FlxG.cameras.list.contains(mmTitleHud)) FlxG.cameras.remove(mmTitleHud);
}
