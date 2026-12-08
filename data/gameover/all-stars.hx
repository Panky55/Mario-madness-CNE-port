import funkin.game.PlayState;

// GameOverSubstate.hx: All Stars uses the normal BF/GF death sequence with
// special spawn offsets, camera follow from frame 12, and twelve voice lines.
var lossCamX:Float = 0;
var lossCamY:Float = 0;
var lossTargetX:Float = 0;
var lossTargetY:Float = 0;
var lossFollowing:Bool = false;
var lossLooping:Bool = false;
var lossLoopTime:Float = 0;
var lossLeaving:Bool = false;
var lossVoice = null;
var lossTimers = [];
var lossTweens = [];

function create(event) {
	if (event.character == "gfASdeath") {
		event.x += 250;
		event.y -= 420;
	} else {
		event.x -= 250;
		event.y -= 370;
	}
	event.gameOverSong = "gameOverNew";
	event.lossSFX = "fnf_loss_sfx";
	event.bpm = 50;
}

function postCreate() {
	// Source Character.position is not applied when constructing its corpse.
	// CNE applies globalOffset during every playAnim, so clear it here.
	character.globalOffset.x = 0;
	character.globalOffset.y = 0;
	character.playerOffsets = true;
	character.flipX = false;
	character.playAnim("firstDeath", true);
	lossTargetX = character.x + character.width * 0.5;
	lossTargetY = character.y + character.height * 0.5;
	lossCamX = FlxG.camera.width * 0.5;
	lossCamY = FlxG.camera.height * 0.5;
	FlxG.camera.target = null;
	FlxG.camera.scroll.x = 0;
	FlxG.camera.scroll.y = 0;
	// The atlas contains small opaque black blocks near its frame corners.
	// Source draws them against black; inheriting the gameplay background
	// exposes those blocks as rectangles beside BF's head.
	FlxG.camera.bgColor = FlxColor.BLACK;
}

function update(elapsed:Float) {
	var anim = character.animation.curAnim;
	if (!lossFollowing && anim != null && anim.name == "firstDeath" && anim.curFrame >= 12)
		lossFollowing = true;
	if (lossFollowing) {
		var t:Float = Math.min(elapsed * 0.6, 1);
		lossCamX += (lossTargetX - lossCamX) * t;
		lossCamY += (lossTargetY - lossCamY) * t;
		FlxG.camera.scroll.x = lossCamX - FlxG.camera.width * 0.5;
		FlxG.camera.scroll.y = lossCamY - FlxG.camera.height * 0.5;
	}
	// Source replays its non-looping deathLoop every floor(1 + 50/60) = 1s.
	if (lossLooping && !lossLeaving) {
		lossLoopTime += elapsed;
		if (lossLoopTime >= 1) {
			lossLoopTime %= 1;
			character.playAnim("deathLoop", true);
		}
	}
}

function deathStart(event) {
	// CNE also starts the idle when the loss sound ends. All Stars' animation
	// is longer, so wait for all of firstDeath, as the source does.
	var anim = character.animation.curAnim;
	if (anim != null && anim.name == "firstDeath" && !anim.finished)
		event.cancelled = true;
}

function postDeathStart() {
	Conductor.changeBPM(50);
	lossLooping = true;
	lossLoopTime = 0;
	lossTimers.push(new FlxTimer().start(2.5, function(tmr) {
		if (lossLeaving) return;
		var music = FlxG.sound.music;
		var volume:Float = music.volume;
		lossTweens.push(FlxTween.tween(music, {volume: volume / 2}, 1, {onComplete: function(twn) {
			if (lossLeaving) return;
			lossVoice = FlxG.sound.play(Paths.sound("allfinal/line" + FlxG.random.int(1, 12)), 0.7);
			lossTimers.push(new FlxTimer().start(lossVoice.length / 1000, function(tmr) {
				if (!lossLeaving) lossTweens.push(FlxTween.tween(music, {volume: volume}, 1));
			}));
		}}));
	}));
}

function stopLossAudio() {
	lossLeaving = true;
	for (t in lossTimers) t.cancel();
	lossTimers = [];
	for (t in lossTweens) t.cancel();
	lossTweens = [];
	if (lossVoice != null) lossVoice.stop();
}

function onEnd(event) {
	event.cancelled = true;
	stopLossAudio();
	character.playAnim("deathConfirm", true);
	if (FlxG.sound.music != null) FlxG.sound.music.stop();
	FlxG.sound.play(Paths.music("gameOverEndNew"));
	// Source: 0.7s hold, then 1.3s fade. Its retry sound lives in music/.
	lossTimers.push(new FlxTimer().start(0.7, function(tmr) {
		FlxG.camera.fade(FlxColor.BLACK, 1.3, false, function() {
			FlxG.switchState(new PlayState());
		});
	}));
}

function onReturnToMenu(event) {
	stopLossAudio();
}

function destroy() {
	stopLossAudio();
}
