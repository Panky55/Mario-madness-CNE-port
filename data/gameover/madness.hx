import funkin.game.PlayState;
import funkin.game.Character;
import funkin.menus.FreeplayState;
import funkin.menus.StoryMenuState;
import flixel.addons.display.FlxBackdrop;
import openfl.system.System;

// Mario-Madness/source/GameOverSubstate.hx. Gameplay dispatch excludes Old
// charts and stages with an in-scene death. Own the substate so an early
// confirm cannot cut off Turmoil's death or arm CNE's standard retry timer.
var mmLossStage:String = "";
var mmCorpse = null;
var mmLossCam = null;
var mmLossMusic:String = "gameOverNew";
var mmLossRetry:String = "gameOverEndNew";
var mmLossBpm:Float = 50;
var mmLossFade:Float = 2;
var mmLossLoop:Bool = false;
var mmLossLeaving:Bool = false;
var mmLossCustom:Bool = false;
var mmLossPng:Bool = false;
var mmLossWaiting:Bool = false;
var mmLossFollowing:Bool = false;
var mmLossClock:Float = 0;
var mmLossTargetX:Float = 0;
var mmLossTargetY:Float = 0;
var mmLossCamX:Float = 0;
var mmLossCamY:Float = 0;
var mmLossTimers = [];
var mmLossTweens = [];
var mmLossVoice = null;
var mmLossSounds = [];
var mmLossVoiceCount:Int = 0;
var mmLossMouse:Bool = false;
var mmLossCurtain = null;
var mmLossButton = null;
var mmLossPulse = null;
var mmLossTv = null;
var mmLossForestBf = null;
var mmLossMario = null;
var mmLossDust = null;
var mmLossFace = null;
var mmLossHead = null;
var mmLossHand = null;
var mmLossSuff = null;
var mmLossContinue = null;
var mmLossTime = null;
var mmLossCountdown:Int = 0;
var mmLossShake = {value: 0.0};

function mmLossAfter(seconds:Float, fn) {
	var timer = new FlxTimer();
	mmLossTimers.push(timer);
	timer.start(seconds, function(tmr) { if (!mmLossLeaving) fn(); });
	return timer;
}

function mmLossTween(obj, props, seconds:Float, ?options) {
	var tween = FlxTween.tween(obj, props, seconds, options);
	mmLossTweens.push(tween);
	return tween;
}

function mmLossSound(path:String, ?volume:Float, ?music:Bool) {
	var sound = FlxG.sound.play(music == true ? Paths.music(path) : Paths.sound(path), volume == null ? 1 : volume);
	mmLossSounds.push(sound);
	return sound;
}

function mmLossImage(path:String) {
	var sprite = new FlxSprite().loadGraphic(Paths.image(path));
	sprite.cameras = [mmLossCam];
	add(sprite);
	return sprite;
}

function mmLossAtlas(path:String, prefix:String, ?loop:Bool, ?fps:Int) {
	var sprite = new FlxSprite();
	sprite.frames = Paths.getSparrowAtlas(path);
	sprite.animation.addByPrefix("idle", prefix, fps == null ? 24 : fps, loop == null ? true : loop);
	sprite.animation.play("idle", true);
	sprite.antialiasing = true;
	sprite.cameras = [mmLossCam];
	add(sprite);
	return sprite;
}

function mmLossBlack() {
	var sprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
	sprite.scale.x = 10;
	sprite.scale.y = 10;
	sprite.cameras = [mmLossCam];
	add(sprite);
	return sprite;
}

function mmLossAnim(name:String) {
	mmCorpse.playAnim(name, true, "LOCK");
	// Psych stores animation offsets on the sprite, in unscaled pixels. CNE
	// stores them in frameOffset, which is scaled with the atlas instead.
	mmCorpse.offset.x = mmCorpse.frameOffset.x;
	mmCorpse.offset.y = mmCorpse.frameOffset.y;
	mmCorpse.frameOffset.x = 0;
	mmCorpse.frameOffset.y = 0;
}

function mmLossBackdrop(path:String, vx:Float, vy:Float, ?scale:Float, ?alpha:Float) {
	var sprite = new FlxBackdrop(Paths.image(path), FlxAxes.XY);
	sprite.scale.x = scale == null ? 1 : scale;
	sprite.scale.y = scale == null ? 1 : scale;
	sprite.updateHitbox();
	sprite.velocity.x = vx;
	sprite.velocity.y = vy;
	sprite.alpha = alpha == null ? 1 : alpha;
	sprite.cameras = [mmLossCam];
	add(sprite);
	return sprite;
}

function create(event) {
	event.cancelled = true;
	cancelConductorUpdate = true;
	mmLossStage = PlayState.SONG.stage;
	mmLossCam = game.camGame;
	mmLossCam.target = null;
	mmLossCam.scroll.x = 0;
	mmLossCam.scroll.y = 0;
	mmLossCam.bgColor = FlxColor.BLACK;
	mmLossCam.visible = true;
	mmLossCam.alpha = 1;
	mmLossCam.zoom *= mmLossCam.zoomMultiplier;
	mmLossCam.zoomMultiplier = 1;
	mmLossMouse = FlxG.mouse.visible;
	// Native gameOver stops the main inst/vocals, but the source stops its
	// separate alternate instrumental too (Abandoned and Overdue).
	var alt = game.scripts.get("mmAlt");
	if (alt != null) alt.stop();
	if (mmLossStage == "wetworld") {
		var contrast = game.scripts.get("mmContrast");
		if (contrast != null) {
			contrast.data.brightness.value = [1.0];
			contrast.data.contrast.value = [1.0];
		}
	}
	var loss:String = "fnf_loss_sfx";
	var name:String = event.character;
	switch (name) {
		case "bfPowerdeath":
			event.x -= 200; event.y -= 200;
			loss = "POWERSTARDEATH";
			mmLossMusic = "POWERSTARDEATH_LOOP_60BPM"; mmLossRetry = "POWERSTARDEATH_RETRY";
		case "luigi-ldo":
			event.x += 780; event.y -= 200; loss = "LDOLuigideath";
			// The source references LDOconfirm/LDOgameover, but ships neither.
		case "bfbaddeath":
			event.x -= 85; event.y -= 85; loss = "fnf_loss_sfx2";
			mmLossMusic = "badover"; mmLossRetry = "badoverEND"; mmLossBpm = 75;
		case "bfexenewdeath":
			event.x -= 175; event.y -= 260;
			mmLossMusic = "mario_gameovernew"; mmLossRetry = "mario_retry"; mmLossBpm = 120;
		case "bf_PDdeath", "bf_demisedeath":
			event.x -= name == "bf_PDdeath" ? 400 : 600;
			event.y -= name == "bf_PDdeath" ? 450 : 150;
			loss = name == "bf_PDdeath" ? "MXdeathpowerdown" : "MXdeathdemise";
			mmLossMusic = "MXgameover"; mmLossRetry = "MXconfirm"; mmLossBpm = 106;
		case "bfsecretgameover":
			event.x -= 600; event.y -= 360; loss = "fnf_loss_sfx2";
			mmLossMusic = "SHgameover"; mmLossCustom = true;
	}
	// Luigi is explicitly unflipped in the source. Construct that orientation
	// directly so CNE's remembered base flip cannot mirror his death offsets.
	var corpsePlayer:Bool = name != "luigi-ldo";
	mmCorpse = new Character(event.x, event.y, name, corpsePlayer, false);
	mmCorpse.globalOffset.x = 0;
	mmCorpse.globalOffset.y = 0;
	mmCorpse.playerOffsets = corpsePlayer;
	mmCorpse.danceOnBeat = false;
	if (name == "luigi-ldo") mmCorpse.flipX = false;
	mmCorpse.offset.x = 0; mmCorpse.offset.y = 0;
	mmCorpse.frameOffset.x = 0; mmCorpse.frameOffset.y = 0;
	if (mmCorpse.animation.exists("idle")) mmLossAnim("idle");
	mmCorpse.cameras = [mmLossCam];
	add(mmCorpse);
	// getGraphicMidpoint includes scaled frame size, unlike a character's
	// camera target (which adds gameplay camera offsets). Source captures this
	// from the constructor's idle, before switching to firstDeath.
	var middle = mmCorpse.getGraphicMidpoint();
	mmLossTargetX = middle.x; mmLossTargetY = middle.y;
	middle.put();
	mmLossAnim("firstDeath");
	if (mmLossStage == "meatworld") {
		mmLossTargetX -= 1000; mmLossTargetY -= 300;
		loss = "TOOPOOP_LUIGI"; mmLossMusic = "overdueGameover";
	}
	mmLossCamX = mmLossCam.width * 0.5;
	mmLossCamY = mmLossCam.height * 0.5;
	switch (mmLossStage) {
		case "bootleg": loss = "gran_gag_sounddesign"; mmLossMusic = "GD/ghost_" + FlxG.random.int(1, 24);
		case "castlestar": mmLossVoiceCount = 4; mmLossFade = 6;
		case "turmoilsweep": loss = "turmoil_death1";
		case "warioworld":
			mmLossPng = true; loss = "gameoverwario"; mmLossRetry = "bowlaugh";
			mmLossImage("modstuff/gameovers/wariodeath").screenCenter();
		case "directstream":
			mmLossPng = true; loss = "fnf_loss_sfx2"; mmLossMusic = "SCgameover";
			var bg = mmLossImage("modstuff/gameovers/so_cool_gameover"); bg.screenCenter();
			mmLossButton = mmLossImage("modstuff/gameovers/so_cool_button");
			mmLossButton.x = bg.x + 540; mmLossButton.y = bg.y + 545; mmLossButton.alpha = 0;
			mmLossReveal(1, 5);
		case "superbad": mmLossFade = 4; mmLossCustom = true; mmLossBadDay();
		case "forest":
			mmLossPng = true; loss = "CDdeath"; mmLossMusic = "CDgameover"; mmLossRetry = "CDconfirm"; mmLossFade = 4;
			mmLossBackdrop("modstuff/gameovers/coro/glitches_back", -500, 400, 0.5, 0.5);
			mmLossBackdrop("modstuff/gameovers/coro/glitches_back", -350, 280);
			mmLossAtlas("modstuff/gameovers/coro/cd_sky", "sky").screenCenter();
			var floor = mmLossAtlas("modstuff/gameovers/coro/cd_gameover_ground", "floor and ceiling");
			floor.screenCenter(); floor.y -= 15;
			mmLossForestBf = mmLossAtlas("modstuff/gameovers/coro/cd_gameover_bf", "bf idle");
			mmLossForestBf.animation.addByPrefix("turn", "bf confirm", 24, false);
			mmLossForestBf.screenCenter(); mmLossForestBf.x += 67; mmLossForestBf.y += 79;
			var front = mmLossBackdrop("modstuff/gameovers/coro/glitches_front", -180, 0);
			mmLossImage("modstuff/gameovers/coro/cd_gradient").screenCenter();
			mmLossReveal(2.5, 10);
			mmLossTween(front, {y: front.y + 150}, 1.3, {ease: FlxEase.quadInOut, onComplete: function(twn) {
				mmLossForestGlitch(front);
			}});
		case "piracy":
			mmLossPng = true; loss = "hallyboostart"; mmLossMusic = "hallyboogameover"; mmLossRetry = "hallybooretry";
			mmLossBpm = 170; mmLossVoiceCount = 6;
			var bg = mmLossBackdrop("mario/piracy/HallyBG4", -40, -40, 1.6, 0.3); bg.antialiasing = false;
			mmLossButton = mmLossImage("modstuff/gameovers/hallyboodeath");
			mmLossButton.scale.x = 0.3; mmLossButton.scale.y = 0.3; mmLossButton.updateHitbox();
			mmLossButton.screenCenter(); mmLossButton.y = 0; mmLossButton.x -= 400;
			mmLossPulse = mmLossImage("modstuff/gameovers/hallyboodeath2");
			mmLossPulse.screenCenter(); mmLossPulse.y = 0; mmLossPulse.x -= 400;
			mmLossPulse.scale.x = 0.95; mmLossPulse.scale.y = 0.95;
			if (game.downscroll) mmLossButton.y += 344; else mmLossPulse.y += 384;
			mmLossReveal(2.5, 10);
		case "landstage":
			mmLossCustom = true; mmCorpse.visible = false; mmLossCam.zoom = 0.8;
			loss = "GBdeath"; mmLossMusic = "GBgameover"; mmLossRetry = "GBconfirm";
			var bg = mmLossImage("modstuff/gameovers/golden_land_gameover");
			bg.scale.x = 3; bg.scale.y = 3; bg.updateHitbox(); bg.screenCenter(); bg.y -= 90; bg.alpha = 0;
			mmLossAfter(1.5, function() {
				mmLossStart();
				mmLossTween(bg, {alpha: 1}, 20, {ease: FlxEase.sineInOut});
				mmLossTween(mmLossCam, {zoom: 1}, 20, {ease: FlxEase.sineInOut});
			});
		case "hatebg":
			if (PlayState.SONG.meta.displayName == "Oh God No") {
				mmLossPng = true; loss = "OGN_die"; mmLossMusic = "OGN_gameover"; mmLossRetry = "OGN_gameoverretry";
				var bg = mmLossImage("modstuff/gameovers/OGNdeath"); bg.screenCenter(); bg.alpha = 0;
				mmLossAfter(7.5, function() { mmLossStart(); mmLossTween(bg, {alpha: 1}, 15, {ease: FlxEase.sineInOut}); });
			}
		case "nesbeat":
			mmLossPng = true; loss = "UBdeath"; mmLossMusic = "UBgameover"; mmLossRetry = "UBconfirm"; mmLossBpm = 108;
			mmLossAtlas("modstuff/gameovers/YCBU_GameOver_Assets", "color screen").screenCenter();
			var text = mmLossAtlas("modstuff/gameovers/YCBU_GameOver_Assets", "text");
			text.screenCenter(); text.x -= 75; text.y += 330;
			mmLossCurtain = mmLossBlack(); mmLossCurtain.visible = false;
			mmLossTv = mmLossAtlas("mario/promo/tv_trans", "transition", false); mmLossTv.screenCenter(); mmLossTv.visible = false;
			mmLossAfter(1.5, mmLossStart);
		case "racing":
			mmLossCustom = true; mmCorpse.visible = false; loss = "racelose";
			var bg = mmLossImage("modstuff/gameovers/gfsosboluda");
			bg.setGraphicSize(Std.int(bg.width * 1.5)); bg.screenCenter(); bg.visible = false;
			mmLossAfter(0.7, function() { mmLossCam.flash(FlxColor.BLACK, 0.5); bg.visible = true; });
			mmLossAfter(1.8, mmLossRestart);
		case "virtual":
			// This screen keeps the gameplay zoom: its prompt at y=646 and
			// countdown at y=765 sit in the extended view below the centre.
			mmLossCustom = true; mmCorpse.visible = false; mmLossVoiceCount = 5; mmLossVirtual();
		case "promoshow", "wetworld", "endstage":
			mmLossCustom = true; mmCorpse.visible = false; loss = "fnf_loss_sfx2";
			mmLossFace = mmLossAtlas("mario/promo/Greenio_GameOver_Assets", "faceless hang");
			mmLossFace.animation.addByPrefix("scare", "faceless scare", 24, false);
			mmLossFace.screenCenter(); mmLossFace.alpha = 0; mmLossFace.scale.x = 0.5; mmLossFace.scale.y = 0.5;
			mmLossCam.zoom = 0.8; mmLossCountdown = 35; mmLossCount();
	}
	if (mmLossPng) { mmCorpse.visible = false; mmLossCam.zoom = 1; }
	Conductor.changeBPM(mmLossBpm);
	mmLossSound(loss);
}

function mmLossReveal(delay:Float, duration:Float) {
	mmLossCurtain = mmLossBlack();
	mmLossAfter(delay, function() {
		mmLossStart();
		if (mmLossButton != null) FlxG.mouse.visible = true;
		mmLossTween(mmLossCurtain, {alpha: 0}, duration, {ease: FlxEase.sineInOut});
	});
}

function mmLossForestGlitch(front) {
	mmLossAfter(2.1, function() {
		mmLossTween(front, {y: front.y - 75}, 0.8, {ease: FlxEase.quadInOut, onComplete: function(twn) {
			mmLossTween(front, {y: front.y + 150}, 1.3, {ease: FlxEase.quadInOut});
			mmLossForestGlitch(front);
		}});
	});
}

function mmLossStart() {
	if (mmLossLoop || mmLossLeaving) return;
	mmLossLoop = true; mmLossClock = 0;
	FlxG.sound.playMusic(Paths.music(mmLossMusic), 1, true);
	if (mmCorpse.animation.exists("deathLoop")) mmLossAnim("deathLoop");
	mmLossPlayVoice(2.5);
}

function mmLossPlayVoice(delay:Float) {
	if (mmLossVoiceCount == 0) return;
	mmLossAfter(delay, function() {
		var music = FlxG.sound.music;
		var volume:Float = music.volume;
		mmLossTween(music, {volume: volume / 2}, 1, {onComplete: function(twn) {
			if (mmLossLeaving) return;
			mmLossVoice = mmLossSound(mmLossStage + "/line" + FlxG.random.int(1, mmLossVoiceCount), 0.7);
			mmLossAfter(mmLossVoice.length / 1000, function() { mmLossTween(music, {volume: volume}, 1); });
		}});
	});
}

function update(elapsed:Float) {
	// Only advance the shader clocks, not the paused chart's stage events.
	game.scripts.call("mmTvTick", [elapsed]);
	if (mmLossLeaving) return;
	if (controls.BACK) { mmLossExit(); return; }
	if (controls.ACCEPT) mmLossConfirm();
	if (mmLossButton != null) {
		var hovered:Bool = FlxG.mouse.overlaps(mmLossButton, mmLossCam);
		if (mmLossStage == "directstream") mmLossButton.alpha = hovered ? 1 : 0;
		if (hovered && FlxG.mouse.justPressed) mmLossConfirm();
	}
	if (mmLossLeaving) return;
	var anim = mmCorpse.animation.curAnim;
	if (!mmLossPng && mmCorpse.visible && anim != null) {
		if (anim.name == "firstDeath" && (anim.curFrame >= 12 || mmCorpse.curCharacter == "bf-goomba")) mmLossFollowing = true;
		if (mmLossFollowing) {
			var rate:Float = mmCorpse.curCharacter == "luigi-ldo" ? 1.6 : (mmLossStage == "secretbg" ? 1 : 0.6);
			var t:Float = Math.min(elapsed * rate, 1);
			mmLossCamX += (mmLossTargetX - mmLossCamX) * t;
			mmLossCamY += (mmLossTargetY - mmLossCamY) * t;
			var follow:Float = mmCorpse.curCharacter == "luigi-ldo" ? 0.2 :
				(mmCorpse.curCharacter == "bf-goomba" || (mmLossStage == "secretbg" && mmLossWaiting) ? 0.25 : 1);
			var cameraLerp:Float = 1 - Math.pow(1 - follow, elapsed * 60);
			mmLossCam.scroll.x += (mmLossCamX - mmLossCam.width * 0.5 - mmLossCam.scroll.x) * cameraLerp;
			mmLossCam.scroll.y += (mmLossCamY - mmLossCam.height * 0.5 - mmLossCam.scroll.y) * cameraLerp;
			if (mmLossStage == "secretbg") mmLossCam.zoom += (1.1 - mmLossCam.zoom) * t;
		}
		if (!mmLossLoop && !mmLossWaiting && anim.name == "firstDeath" && anim.finished) {
			if (mmCorpse.curCharacter == "bf-goomba") {
				mmLossWaiting = true;
				mmLossAfter(1, function() { mmCorpse.alpha = 0; mmLossTween(mmCorpse, {alpha: 1}, 7, {ease: FlxEase.quadInOut}); mmLossStart(); });
			} else if (mmCorpse.curCharacter == "bfsecretgameover") {
				mmLossWaiting = true;
				mmLossAfter(1, function() { mmLossSound("SHtalk"); mmLossAfter(4.1, function() {
					mmLossAnim("secondDeath"); mmLossSound("SHdeath"); mmLossAfter(3, mmLossStart);
				}); });
			} else if (!mmLossCustom && mmCorpse.curCharacter != "luigi-ldo") mmLossStart();
		}
	}
	if (mmLossLoop) {
		mmLossClock += elapsed;
		var interval:Float = Math.floor(1 + mmLossBpm / 60);
		if (mmLossClock >= interval) {
			mmLossClock %= interval;
			if (mmCorpse.animation.exists("deathLoop")) mmLossAnim("deathLoop");
			if (mmLossPulse != null) { mmLossPulse.scale.x = 1; mmLossPulse.scale.y = 1; mmLossTween(mmLossPulse.scale, {x: 0.95, y: 0.95}, 0.4, {ease: FlxEase.quadOut}); }
			if (mmLossStage == "nesbeat") { mmLossCam.zoom = 1.1; mmLossTween(mmLossCam, {zoom: 1}, 0.4, {ease: FlxEase.quadOut}); }
		}
	}
	if (mmLossStage == "virtual" && mmLossCountdown > 1 && mmLossCountdown <= 4) mmLossCam.shake(mmLossShake.value, 0.08);
	if (FlxG.sound.music != null && FlxG.sound.music.playing) Conductor.songPosition = FlxG.sound.music.time;
}

function mmLossVirtual() {
	mmLossHead = mmLossImage("mario/virtual/MrVGameover2"); mmLossHead.setGraphicSize(Std.int(mmLossHead.width * 1.2)); mmLossHead.updateHitbox(); mmLossHead.screenCenter(FlxAxes.Y); mmLossHead.x += 800; mmLossHead.alpha = 0;
	mmLossHand = mmLossImage("mario/virtual/MrVGameover3"); mmLossHand.setGraphicSize(Std.int(mmLossHand.width * 1.2)); mmLossHand.updateHitbox(); mmLossHand.screenCenter(FlxAxes.Y); mmLossHand.x -= 100; mmLossHand.alpha = 0;
	mmLossSuff = mmLossImage("mario/virtual/MrVGameover1"); mmLossSuff.setGraphicSize(Std.int(mmLossSuff.width * 1.2)); mmLossSuff.updateHitbox(); mmLossSuff.screenCenter(); mmLossSuff.alpha = 0;
	mmLossTime = new FlxText(248, 765, 400, "TIME", 62);
	mmLossTime.setFormat(Paths.font("ModernDOS.ttf"), 62, FlxColor.RED, "center");
	mmLossTime.screenCenter(FlxAxes.X); mmLossTime.antialiasing = false; mmLossTime.visible = false; mmLossTime.cameras = [mmLossCam]; add(mmLossTime);
	mmLossContinue = mmLossImage("mario/virtual/MrVGameover4"); mmLossContinue.screenCenter(FlxAxes.X); mmLossContinue.y = mmLossTime.y - 119; mmLossContinue.visible = false;
	mmLossCountdown = 24; mmLossCount();
}

function mmLossCount() {
	if (mmLossStage == "virtual") {
		mmLossTime.text = Std.string(mmLossCountdown);
		switch (mmLossCountdown) {
			case 20:
				mmLossContinue.visible = true; mmLossTime.visible = true;
				FlxG.sound.playMusic(Paths.music("mrvover"), 1, true); mmLossPlayVoice(1.5);
			case 15: mmLossTween(mmLossHand, {alpha: 1}, 5); mmLossTween(mmLossHead, {alpha: 1}, 5);
			case 4: mmLossTween(mmLossSuff, {alpha: 1}, 3); mmLossTween(mmLossShake, {value: 0.05}, 3, {ease: FlxEase.quadIn});
			case 1: mmLossCam.zoom *= 1.5;
			case 0:
				mmLossCleanup();
				if (FlxG.sound.music != null) FlxG.sound.music.stop();
				System.exit(0);
		}
	} else {
		switch (mmLossCountdown) {
			case 34: FlxG.sound.playMusic(Paths.music("greenioover"), 1, true);
			case 30: mmLossTween(mmLossFace, {alpha: 0.75}, 25); mmLossTween(mmLossFace.scale, {x: 1.2, y: 1.2}, 25);
			case 1:
				mmLossFace.animation.play("scare", true); mmLossFace.updateHitbox(); mmLossFace.screenCenter();
				mmLossFace.scale.x = 1; mmLossFace.scale.y = 1; mmLossFace.x += 80; mmLossFace.y += 70;
				mmLossAfter(0.373, function() { mmLossFace.alpha = 0; mmLossRestart(); });
		}
	}
	if (mmLossCountdown > 0) mmLossAfter(1, function() { mmLossCountdown--; mmLossCount(); });
}

function mmLossBadDay() {
	mmLossMario = mmLossAtlas("mario/BadMario/HUD_Mario_Blue", "mario walk", true, 12);
	mmLossMario.x = mmCorpse.x - 270; mmLossMario.y = mmCorpse.y + 70;
	mmLossMario.animation.addByIndices("stand", "mario walk", [0], "", 12, true);
	mmLossMario.animation.addByPrefix("spin", "mario spin jump", 18, true);
	mmLossMario.animation.addByPrefix("peace", "peace", 12, true);
	mmLossMario.animation.play("stand", true); mmLossMario.antialiasing = false; mmLossMario.scale.x = 4; mmLossMario.scale.y = 4;
	mmLossDust = mmLossAtlas("mario/BadMario/HUD_Mario_Blue", "dust cloud", false, 12);
	mmLossDust.x = mmLossMario.x + 60; mmLossDust.y = mmLossMario.y + 130;
	mmLossDust.antialiasing = false; mmLossDust.scale.x = 6; mmLossDust.scale.y = 6; mmLossDust.visible = false;
	mmLossAfter(1, function() {
		mmLossMario.animation.play("idle", true);
		mmLossTween(mmLossMario, {x: mmLossMario.x + 30}, 0.15, {ease: FlxEase.quadIn, onComplete: function(twn) {
			mmLossMario.animation.play("spin", true); mmLossSound("bad-day/smw_spinjump", 0.8);
			mmLossBadHop(300, -100, 150, 0.25, 0.35, function() {
				mmLossSound("bad-day/smw_shell_kick", 0.8); mmLossSound("fnf_loss_sfx3", 0.4);
				mmLossAnim("secondDeath"); mmLossBadPoof(70, 145);
				mmLossBadHop(180, -40, 160, 0.15, 0.4, function() {
					mmLossSound("bad-day/smw_break_block", 0.8); mmLossAnim("thirdDeath"); mmLossBadPoof(65, 130);
					mmLossBadHop(130, -40, 160, 0.15, 0.3, function() {
						mmLossMario.animation.play("idle", true);
						mmLossTween(mmLossMario, {x: mmLossMario.x + 130}, 0.6, {ease: FlxEase.quadIn, onComplete: function(twn) {
							mmLossMario.animation.play("peace", true); mmLossSound("bad-day/smw_item_reserve", 0.4);
							mmLossSound("bad-day/line" + FlxG.random.int(1, 6), 0.7); mmLossAnim("fourthDeath");
							mmLossAfter(0.75, function() {
								mmLossMario.animation.play("idle", true); mmLossStart();
								mmLossTween(mmLossMario, {x: mmLossMario.x + 240}, 1); mmLossTween(mmLossMario, {alpha: 0}, 1, {ease: FlxEase.quadIn});
							});
						}});
					});
				});
			});
		}});
	});
}

function mmLossBadHop(dx:Float, up:Float, down:Float, upTime:Float, downTime:Float, done) {
	mmLossTween(mmLossMario, {x: mmLossMario.x + dx}, upTime + downTime);
	mmLossTween(mmLossMario, {y: mmLossMario.y + up}, upTime, {ease: FlxEase.quadOut, onComplete: function(twn) {
		mmLossTween(mmLossMario, {y: mmLossMario.y + down}, downTime, {ease: FlxEase.quadIn, onComplete: function(twn) { if (!mmLossLeaving) done(); }});
	}});
}

function mmLossBadPoof(dx:Float, dy:Float) {
	mmLossDust.x = mmLossMario.x + dx; mmLossDust.y = mmLossMario.y + dy;
	mmLossDust.visible = true; mmLossDust.animation.play("idle", true);
}

function mmLossConfirm() {
	if (mmLossLeaving || mmLossStage == "racing") return;
	if (mmCorpse.curCharacter == "bf-goomba" && !mmLossLoop) return;
	mmLossCleanup(false);
	if (mmLossStage == "virtual") { mmLossRestart(); return; }
	if (mmCorpse.animation.exists("deathConfirm")) mmLossAnim("deathConfirm");
	if (mmLossMario != null) mmLossMario.visible = false;
	if (mmLossForestBf != null) { mmLossForestBf.animation.play("turn", true); mmLossForestBf.x -= 41; }
	if (mmLossTv != null && Options.flashingMenu) { mmLossTv.visible = true; mmLossCurtain.visible = true; mmLossTv.animation.play("idle", true); }
	var music = FlxG.sound.music;
	if (music != null) {
		if (mmLossStage == "landstage" || (mmLossStage == "hatebg" && mmLossPng)) mmLossTween(music, {volume: 0}, 2.5);
		else music.stop();
	}
	mmLossSound(mmLossRetry, 1, true);
	if (mmLossStage == "landstage") mmLossSound("GBchuckle", 1, true);
	// Cleanup has disabled the screen's callbacks; the retry owns this timer.
	var timer = new FlxTimer(); mmLossTimers.push(timer);
	timer.start(mmLossFade * 0.35, function(tmr) { mmLossCam.fade(FlxColor.BLACK, mmLossFade * 0.65, false, mmLossRestart); });
}

function mmLossRestart() {
	FlxG.switchState(new PlayState());
}

function mmLossExit() {
	mmLossCleanup();
	if (FlxG.sound.music != null) FlxG.sound.music.stop();
	PlayState.deathCounter = 0;
	FlxG.switchState(PlayState.isStoryMode ? new StoryMenuState() : new FreeplayState());
}

function mmLossCleanup(?stopSounds:Bool) {
	mmLossLeaving = true;
	for (timer in mmLossTimers) timer.cancel();
	mmLossTimers = [];
	for (tween in mmLossTweens) tween.cancel();
	mmLossTweens = [];
	if (mmLossVoice != null) mmLossVoice.stop();
	if (stopSounds != false) {
		for (sound in mmLossSounds) if (sound != null) sound.stop();
		mmLossSounds = [];
	}
	FlxG.mouse.visible = mmLossMouse;
}

function destroy() {
	mmLossCleanup();
}
