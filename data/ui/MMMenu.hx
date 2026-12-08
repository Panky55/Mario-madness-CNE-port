import flixel.addons.display.FlxBackdrop;
import flixel.text.FlxTextBorderStyle;
import funkin.menus.ModSwitchMenu;
import funkin.backend.scripting.Script;

// Imported by the menu states; statics are cleared by the engine on mod switch.
var mmMenuSession = Script.staticVariables.get("mmMenuSession");
if (mmMenuSession == null) {
	mmMenuSession = {warningSeen: false, category: 0, song: 0, inSongs: false, music: null, musicName: ""};
	Script.staticVariables.set("mmMenuSession", mmMenuSession);
}
if (mmMenuSession.sounds == null) mmMenuSession.sounds = [];
var mmMenuTime = 0.0;
var mmMenuTweens = [];
var mmMenuTimers = [];
var mmMenuShaders = [];
var mmMenuCamera = null;
var mmMenuStatic = null;
var mmMenuFog = null;
var mmMenuBackdrop = null;
var mmMenuMouseX = -1.0;
var mmMenuMouseY = -1.0;

function mmMenuPicture(path, ?x, ?y, ?scale) {
	if (x == null) x = 0;
	if (y == null) y = 0;
	if (scale == null) scale = 1;
	var sprite = new FlxSprite(x, y).loadGraphic(Paths.image(path));
	sprite.antialiasing = Options.antialiasing;
	sprite.scale.set(scale, scale);
	sprite.updateHitbox();
	add(sprite);
	return sprite;
}

function mmMenuAnim(path, prefix, ?x, ?y, ?fps, ?loop) {
	if (x == null) x = 0;
	if (y == null) y = 0;
	if (fps == null) fps = 24;
	if (loop == null) loop = true;
	var sprite = new FlxSprite(x, y);
	sprite.frames = Paths.getSparrowAtlas(path);
	sprite.animation.addByPrefix("idle", prefix, fps, loop);
	sprite.animation.play("idle");
	sprite.antialiasing = Options.antialiasing;
	sprite.updateHitbox();
	add(sprite);
	return sprite;
}

function mmMenuText(text, x, y, ?width, ?size, ?color, ?font, ?align) {
	if (width == null) width = 0;
	if (size == null) size = 24;
	if (color == null) color = 0xFFFF0000;
	if (font == null) font = "mariones.ttf";
	if (align == null) align = "left";
	var label = new FlxText(x, y, width, text, size);
	label.setFormat(Paths.font(font), size, color, align, FlxTextBorderStyle.OUTLINE, 0xFF000000);
	label.borderSize = 1.7;
	label.antialiasing = Options.antialiasing;
	add(label);
	return label;
}

function mmMenuTween(target, values, seconds, ?options) {
	var tween = FlxTween.tween(target, values, seconds, options);
	mmMenuTweens.push(tween);
	return tween;
}

function mmMenuDelay(seconds, callback) {
	var timer = new FlxTimer().start(seconds, callback);
	mmMenuTimers.push(timer);
	return timer;
}

function mmMenuMusic(name, ?restart, ?skipIntro) {
	if (restart || mmMenuSession.musicName != name || mmMenuSession.music != FlxG.sound.music
		|| FlxG.sound.music == null || !FlxG.sound.music.playing) {
		FlxG.sound.playMusic(Paths.music(name), 0.8);
		if (skipIntro) FlxG.sound.music.play(true, 27706);
		mmMenuSession.music = FlxG.sound.music;
		mmMenuSession.musicName = name;
	}
}

function mmMenuSound(?name) {
	if (name == null) name = "scrollMenu";
	// These menus switch full states; let the cue finish across that switch.
	// play() keeps autoDestroy enabled, so the sound is released on completion.
	var sound = FlxG.sound.play(Paths.sound(name), 0.7);
	if (sound != null) {
		sound.persist = true;
		// Remove ownership before Flixel can recycle this object for a song's
		// cached effects or instrumental. A later menu tick is too late.
		var entry = {sound: sound, complete: null};
		entry.complete = function() { mmMenuSession.sounds.remove(entry); };
		sound.onComplete = entry.complete;
		mmMenuSession.sounds.push(entry);
	}
}

function mmMenuShader(camera, name) {
	if (!mmMenuEffects()) return null;
	var shader = new CustomShader(name);
	if (name == "tvStatic") {
		shader.iTime = 0; shader.strengthMulti = 1; shader.imtoolazytonamethis = 0;
	} else shader.cameraMode = true;
	camera.addShader(shader);
	mmMenuShaders.push({name: name, shader: shader, camera: camera});
	return shader;
}

function mmMenuEffects() {
	return Options.gameplayShaders && FlxG.save.data.mmMenuEffects != false;
}

function mmMenuBloomFlash(size, dim, endSize, seconds) {
	if (!Options.flashingMenu) return;
	for (entry in mmMenuShaders) if (entry.name == "menuBloom") {
		var shader = entry.shader;
		var values = {size: size, dim: dim};
		shader.Size = size; shader.dim = dim;
		mmMenuTween(values, {size: endSize, dim: 2}, seconds, {onUpdate: function(_) {
			shader.Size = values.size; shader.dim = values.dim;
		}});
	}
}

function mmMenuBackgroundFilters() {
	for (entry in mmMenuShaders) entry.camera.removeShader(entry.shader);
	mmMenuShaders = [];
	var glitch = mmMenuShader(mmMenuCamera, "menuGlitch");
	if (glitch != null) { glitch.time = mmMenuTime; glitch.glitchAmount = 0.4; }
	var bloom = mmMenuShader(mmMenuCamera, "menuBloom");
	if (bloom != null) { bloom.Size = 1; bloom.Quality = 8; bloom.dim = 2; bloom.Directions = 16; }
}

function mmMenuBackdropTheme(bg) {
	mmMenuBackdrop.loadGraphic(Paths.image("mainmenu/bgs/bg" + bg));
	if (bg == 2 || bg == 3) {
		mmMenuBackdrop.frames = Paths.getSparrowAtlas("mainmenu/bgs/bg" + bg);
		mmMenuBackdrop.animation.addByPrefix("idle", "bg", 5, true);
		mmMenuBackdrop.animation.play("idle");
	}
	mmMenuBackdrop.scale.set(4, 4);
	mmMenuBackdrop.updateHitbox();
	mmMenuBackdrop.screenCenter(FlxAxes.Y);
	mmMenuBackdrop.y -= 40;
}

function mmMenuBackground(?freeplay) {
	mmMenuCamera = FlxG.camera;
	FlxG.mouse.visible = true;
	var bg = FlxG.save.data.mmMenuBG;
	if (bg == null || bg < 0 || bg > 6) bg = 0;
	mmMenuBackdrop = new FlxBackdrop(Paths.image("mainmenu/bgs/bg" + bg), FlxAxes.X);
	mmMenuBackdropTheme(bg);
	mmMenuBackdrop.scrollFactor.set();
	mmMenuBackdrop.velocity.x = -40;
	mmMenuBackdrop.color = 0xFFFF0000;
	mmMenuBackdrop.antialiasing = false;
	add(mmMenuBackdrop);
	if (freeplay) {
		var wash = mmMenuPicture("modstuff/freeplay/HUD_Freeplay_2", 0, 0, 1.4);
		wash.screenCenter();
		wash.scrollFactor.set();
		wash.color = 0xFFFF0000;
	}
	mmMenuStatic = mmMenuAnim("modstuff/estatica_uwu", "Estatica papu", 0, 0, 15);
	mmMenuStatic.color = 0xFFFF0000;
	mmMenuStatic.alpha = freeplay ? 0.3 : 0.7;
	mmMenuStatic.antialiasing = false;
	mmMenuStatic.scrollFactor.set();
	mmMenuFog = mmMenuPicture("modstuff/126");
	mmMenuFog.alpha = 0.9;
	mmMenuFog.screenCenter();
	mmMenuFog.scrollFactor.set();
	mmMenuBackgroundFilters();
}

function mmMenuTick(elapsed, ?parallax) {
	mmMenuTime += elapsed;
	var sounds = mmMenuSession.sounds;
	var soundIndex = sounds.length;
	while (soundIndex > 0) {
		soundIndex--;
		var entry = sounds[soundIndex];
		if (entry.sound == null || !entry.sound.exists || entry.sound.onComplete != entry.complete)
			sounds.splice(soundIndex, 1);
	}
	// Completed transitions should not retain old portraits while browsing categories.
	var i = mmMenuTweens.length;
	while (i > 0) {
		i--;
		if (mmMenuTweens[i].finished || mmMenuTweens[i].active == false) mmMenuTweens.splice(i, 1);
	}
	for (entry in mmMenuShaders) {
		if (entry.name == "menuGlitch") entry.shader.time = mmMenuTime;
		if (entry.name == "menuNtsc") entry.shader.uFrame = FlxG.sound.music != null ? FlxG.sound.music.time : mmMenuTime * 1000;
		if (entry.name == "tvStatic") entry.shader.iTime = mmMenuTime;
	}
	if (parallax && mmMenuCamera != null) {
		var blend = Math.min(1, elapsed * 8);
		mmMenuCamera.scroll.x += ((FlxG.mouse.screenX - FlxG.width / 2) * 0.015 - mmMenuCamera.scroll.x) * blend;
		mmMenuCamera.scroll.y += ((FlxG.mouse.screenY - FlxG.height / 2 - 6) * 0.015 - mmMenuCamera.scroll.y) * blend;
	}
}

function mmMenuMouseMoved() {
	var moved = mmMenuMouseX != FlxG.mouse.screenX || mmMenuMouseY != FlxG.mouse.screenY;
	mmMenuMouseX = FlxG.mouse.screenX;
	mmMenuMouseY = FlxG.mouse.screenY;
	return moved;
}

function mmMenuMods() {
	persistentUpdate = false;
	persistentDraw = true;
	openSubState(new ModSwitchMenu());
}

function mmMenuDispose() {
	for (tween in mmMenuTweens) if (tween != null) tween.cancel();
	for (timer in mmMenuTimers) if (timer != null) timer.cancel();
	// Camera resets precede old-state destruction; never reset the new camera here.
	FlxG.mouse.visible = false;
}
