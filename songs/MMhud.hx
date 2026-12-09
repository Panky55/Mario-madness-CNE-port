import flixel.ui.FlxBar;
import flixel.text.FlxText.FlxTextBorderStyle;

// Shared HUD from PlayState.hx:4808-4879, 5202-5233, 5506-5516,
// 6639-6645, 7496-7504 and 7932-7957. Keep CNE's live health bar and score
// objects so the existing stage fades, camera moves and character colours
// continue to affect them. The source's custom frame replaces the plain BG.
var mmHudStage = "";
var mmHudSong = "";
var mmHudFrameName = "";
var mmHudStandard = false;
var mmHudTime = null;
var mmHudTimeBG = null;
var mmHudTimeBar = null;
var mmHudWorld = null;
var mmHudTimeOffset = {value: 0.0};
var mmHudTimeOffsetTween = null;
var mmHudJitter = {x: 0.0, y: 0.0};
var mmHudJitterTweens = [];
var mmHudJitterTimer = null;
var mmHudColor:Int = 0xFFF42626;
var mmHudRatingLabels = ["F", "E", "D", "C", "B", "A", "A+", "S", "S+"];
var mmHudRatingLimits = [0.2, 0.4, 0.5, 0.6, 0.69, 0.7, 0.8, 0.9, 1.0];
var mmHudRefs = null;

function mmHudBot():Bool {
	return strumLines != null && strumLines.members.length > 1
		&& strumLines.members[1] != null && strumLines.members[1].cpu;
}

function mmHudColour():Int {
	if (mmHudStage == "landstage") return 0xFFADADAD;
	if (mmHudStage != "virtual" && mmHudBot()) return 0xFF25CD49;
	return 0xFFF42626;
}

// Source rows are physical screen coordinates. HudCamera mirrors sprites in
// downscroll; account for each object's own height, including text layout.
function mmHudScreenY(s, y:Float):Float {
	var mirrored = camHUD != null && camHUD.downscroll
		&& s.cameras != null && s.cameras[0] == camHUD;
	return mirrored ? camHUD.height - y - s.height : y;
}

function mmHudText(x:Float, row:Float, width:Float, text:String, size:Int, color:Int, font:String) {
	var s = new FlxText(x, 0, width, text, size);
	s.setFormat(Paths.font(font), size, color, "center", FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
	s.borderSize = 2;
	s.scrollFactor.set(0, 0);
	s.cameras = [camHUD];
	s.y = mmHudScreenY(s, row);
	return s;
}

function postCreate() {
	mmHudStage = PlayState.SONG.stage;
	var meta = PlayState.SONG.meta;
	mmHudSong = meta == null || meta.displayName == null ? "" : Std.string(meta.displayName).toLowerCase();
	// These stages own different HUDs in the source. The End already ports
	// its VHS clock; Somari and Piracy deliberately have no ordinary timer.
	if (mmHudStage == "endstage" || mmHudStage == "somari" || mmHudStage == "piracy") return;
	var vhs = mmHudStage == "warioworld" && mmHudSong != "apparition old" && mmHudSong != "forbidden star";
	mmHudStandard = !vhs;
	mmHudColor = mmHudColour();
	if (mmHudStandard) {
		// The shared HUD owns the score line. The default updater otherwise
		// replaces it every frame, dirtying the text graphic even without a hit.
		updateRatingStuff = null;
		var down = camHUD.downscroll;
		var barRow:Float = (down ? FlxG.height * 0.11 : FlxG.height * 0.89) + 4;
		healthBar.x = (FlxG.width - healthBar.width) / 2;
		healthBar.y = mmHudScreenY(healthBar, barRow);
		mmHudLoadFrame();
		healthBarBG.x = (FlxG.width - healthBarBG.width) / 2;
		healthBarBG.y = mmHudScreenY(healthBarBG, barRow - 9);
		// The frame masks the ends of the rectangular fill and sits below icons.
		remove(healthBarBG, true);
		insert(members.indexOf(healthBar) + 1, healthBarBG);
		for (icon in [iconP1, iconP2]) if (icon != null)
			icon.y = mmHudScreenY(icon, barRow - icon.height / 2);
		scoreTxt.fieldWidth = FlxG.width;
		scoreTxt.x = 0;
		scoreTxt.setFormat(Paths.font("mario2.ttf"), 15, mmHudColor, "center", FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		scoreTxt.borderSize = 1.25;
		missesTxt.visible = false;
		accuracyTxt.visible = false;
	}
	var marioTime = mmHudStage == "forest" || mmHudStage == "hatebg";
	mmHudTime = mmHudText(434, 20, 400, "", vhs ? 70 : 22,
		vhs ? FlxColor.WHITE : (marioTime ? 0xFFF4DA8F : mmHudColor), vhs ? "vcr.ttf" : "mario2.ttf");
	mmHudTime.alpha = 0;
	if (marioTime) {
		mmHudWorld = mmHudText(434, 20, 400, "TIME", 22, 0xFFF4DA8F, "mario2.ttf");
		add(mmHudWorld);
	} else if (!vhs) {
		mmHudTimeBG = new FlxSprite().loadGraphic(Paths.image("timeBar"));
		mmHudTimeBG.color = FlxColor.BLACK;
		mmHudTimeBG.scrollFactor.set(0, 0);
		mmHudTimeBG.cameras = [camHUD];
		mmHudTimeBG.alpha = 0;
		// A null direction selects FlxBar's LEFT_TO_RIGHT default. The old
		// FILL_LEFT_TO_RIGHT class constant is absent from CNE's Flixel fork.
		mmHudTimeBar = new FlxBar(438, 0, null,
			Std.int(mmHudTimeBG.width - 8), Std.int(mmHudTimeBG.height - 8), null, "", 0, 1);
		mmHudTimeBar.createFilledBar(FlxColor.BLACK, mmHudColor);
		mmHudTimeBar.numDivisions = 800;
		mmHudTimeBar.scrollFactor.set(0, 0);
		mmHudTimeBar.cameras = [camHUD];
		mmHudTimeBar.alpha = 0;
		add(mmHudTimeBG);
		add(mmHudTimeBar);
	}
	add(mmHudTime);
	if (mmHudStage == "landstage" && mmHudSong != "golden land old") mmHudTimeOffset.value = -97.073;
	if (mmHudSong == "demise") mmHudTimeOffset.value = -20.10;
	// Use ScriptPack for new HUD objects, never nonexistent PlayState fields.
	PlayState.instance.scripts.set("mmHud", {
		time: mmHudTime, timeBar: mmHudTimeBar, timeBG: mmHudTimeBG,
		timeGimmick: function(seconds:Float) mmHudTimeGimmick(seconds)
	});
	// Keep the live objects together. Reading these through one local avoids
	// repeating global lookups and helper calls in the 2025 HScript runtime.
	mmHudRefs = {
		state: PlayState.instance, lines: strumLines, sound: FlxG.sound,
		engine: FlxG, options: Options, stage: mmHudStage, standard: mmHudStandard,
		score: scoreTxt, time: mmHudTime, bar: mmHudTimeBar, bg: mmHudTimeBG, world: mmHudWorld,
		offset: mmHudTimeOffset, jitter: mmHudJitter, bot: mmHudBot(), color: mmHudColor,
		scoreValue: null, missesValue: null, accuracyValue: -999.0, seconds: -1,
		dirty: true, music: null, lastMusicTime: -1.0, nextMusicTime: -1.0,
		musicLength: -1.0, songOffset: 0.0, timeOffset: 0.0, wasVisible: false,
		down: null, cameraHeight: -1.0, screenHeight: -1.0, jitterX: 0.0, jitterY: 0.0,
		scoreCamera: null, timeCamera: null, bgCamera: null, barCamera: null,
		scoreY: 0.0, timeX: 0.0, timeY: 0.0, worldY: 0.0,
		bgX: 0.0, bgY: 0.0, barX: 0.0, barY: 0.0
	};
	mmHudTick();
}

function mmHudLoadFrame() {
	var name = mmHudStage == "landstage" ? "GBhealthBarNEW"
		: (mmHudBot() && mmHudStage != "virtual" ? "healthBarNEWluigi" : "healthBarNEW");
	if (name == mmHudFrameName) return;
	mmHudFrameName = name;
	healthBarBG.loadGraphic(Paths.image(name));
	// loadGraphic retains the stage's alpha, visibility, flip and camera.
}

function mmHudRating(value:Float):String {
	if (value < 0) return "?";
	for (i in 0...mmHudRatingLimits.length) if (value < mmHudRatingLimits[i]) return mmHudRatingLabels[i];
	return "SS+";
}

function mmHudTick() {
	var h = mmHudRefs;
	if (h == null) return;
	var hud = camHUD;
	// All-Stars hides the whole camera during its intros. Refresh on the first
	// visible frame; hidden text and progress cannot affect those cutscenes.
	if (h.stage == "allfinal" && (!hud.visible || hud.alpha <= 0)) return;
	var layout = h.down != hud.downscroll || h.cameraHeight != hud.height
		|| h.screenHeight != h.engine.height || h.jitterX != h.jitter.x || h.jitterY != h.jitter.y
		|| h.scoreCamera != h.score.cameras[0] || h.timeCamera != h.time.cameras[0];
	var bot = h.lines.members.length > 1 && h.lines.members[1] != null && h.lines.members[1].cpu;
	if (bot != h.bot) {
		h.bot = bot;
		h.color = mmHudColour();
		mmHudColor = h.color;
		if (h.standard) mmHudLoadFrame();
		if (h.bar != null) h.bar.createFilledBar(FlxColor.BLACK, h.color);
	}
	if (h.standard) {
		var ps = h.state;
		var acc:Float = ps.accuracy;
		var score = ps.songScore;
		var misses = ps.misses;
		if (score != h.scoreValue || misses != h.missesValue || acc != h.accuracyValue) {
			var rating = mmHudRating(acc);
			h.score.text = "Score: " + score + "      Misses: " + misses + "      Rating: " + rating
				+ (acc < 0 ? "" : " (" + Math.floor(acc * 100) + "%)");
			h.scoreValue = score;
			h.missesValue = misses;
			h.accuracyValue = acc;
			layout = true;
		}
		if (h.score.color != h.color) h.score.color = h.color;
	}
	var music = h.sound.music;
	if (music != null && music.length > 0) {
		var now = music.time - h.options.songOffset;
		if (now < 0) now = 0;
		var length = music.length;
		var total = length + h.offset.value * 1000;
		if (total < 1) total = 1;
		var remaining = (length - now) / 1000 + h.offset.value;
		var seconds:Int = remaining <= 0 ? 0 : Std.int(remaining);
		if (seconds != h.seconds) {
			h.seconds = seconds;
			h.time.text = h.world != null ? Std.string(seconds)
				: Std.int(seconds / 60) + ":" + (seconds % 60 < 10 ? "0" : "") + (seconds % 60);
			layout = true;
		}
		if (h.bar != null) {
			var progress = now / total;
			h.bar.value = progress > 1 ? 1 : progress;
		}
		if (h.stage == "allfinal") {
			// FlxBar displays discrete divisions. The remaining-time label and
			// fill have no visible change before these audio-clock deadlines.
			h.music = music; h.lastMusicTime = music.time; h.musicLength = length;
			h.songOffset = h.options.songOffset; h.timeOffset = h.offset.value;
			h.nextMusicTime = seconds > 0 ? length + h.timeOffset * 1000 - seconds * 1000 + h.songOffset : 1e30;
			if (h.bar != null && now < total) {
				var division = Std.int((now / total) * h.bar.numDivisions) + 1;
				var nextFill = total * division / h.bar.numDivisions + h.songOffset;
				if (nextFill < h.nextMusicTime) h.nextMusicTime = nextFill;
			}
			h.dirty = false;
		}
	}
	if (h.bar != null && (h.bgCamera != h.bg.cameras[0] || h.barCamera != h.bar.cameras[0])) layout = true;
	if (layout) {
		h.down = hud.downscroll;
		h.cameraHeight = hud.height;
		h.screenHeight = h.engine.height;
		h.jitterX = h.jitter.x; h.jitterY = h.jitter.y;
		h.scoreCamera = h.score.cameras[0]; h.timeCamera = h.time.cameras[0];
		var row:Float = h.down ? h.screenHeight - 45 : (h.world != null ? 44 : 20);
		if (h.standard) h.scoreY = mmHudScreenY(h.score, (h.down ? h.screenHeight * 0.11 : h.screenHeight * 0.89) + 36);
		h.timeX = 434 + h.jitterX;
		h.timeY = mmHudScreenY(h.time, row + h.jitterY);
		if (h.world != null) h.worldY = mmHudScreenY(h.world, row - 24);
		if (h.bar != null) {
			h.bgCamera = h.bg.cameras[0]; h.barCamera = h.bar.cameras[0];
			h.bgX = h.timeX;
			h.bgY = mmHudScreenY(h.bg, row + h.time.height / 4 + h.jitterY);
			h.barX = h.bgX + 4;
			h.barY = mmHudScreenY(h.bar, row + h.time.height / 4 + 4 + h.jitterY);
		}
	}
	if (h.standard && h.score.y != h.scoreY) h.score.y = h.scoreY;
	if (h.time.x != h.timeX) h.time.x = h.timeX;
	if (h.time.y != h.timeY) h.time.y = h.timeY;
	if (h.world != null && h.world.y != h.worldY) h.world.y = h.worldY;
	if (h.bar != null) {
		if (h.time.color != h.color) h.time.color = h.color;
		if (h.bg.x != h.bgX) h.bg.x = h.bgX;
		if (h.bg.y != h.bgY) h.bg.y = h.bgY;
		if (h.bar.x != h.barX) h.bar.x = h.barX;
		if (h.bar.y != h.barY) h.bar.y = h.barY;
		h.bg.alpha = h.bar.alpha;
		h.bg.visible = h.bar.visible;
	}
}

function onStartSong() {
	if (mmHudStage != "betamansion") mmHudFadeTime(1, 0.5, FlxEase.circOut);
}

function postUpdate(elapsed) {
	var h = mmHudRefs;
	if (h == null) return;
	if (h.stage == "allfinal") {
		var hud = camHUD;
		if (!hud.visible || hud.alpha <= 0) {
			h.wasVisible = false;
			return;
		}
		// The frame's opacity still follows native tweens on every frame.
		if (h.bg.alpha != h.bar.alpha) h.bg.alpha = h.bar.alpha;
		if (h.bg.visible != h.bar.visible) h.bg.visible = h.bar.visible;
		var music = h.sound.music;
		var time = music == null ? -1 : music.time;
		if (!h.dirty && h.wasVisible && music == h.music && music != null
			&& time >= h.lastMusicTime && (time == h.lastMusicTime || time < h.nextMusicTime)
			&& music.length == h.musicLength && h.options.songOffset == h.songOffset && h.offset.value == h.timeOffset
			&& h.down == hud.downscroll && h.cameraHeight == hud.height && h.screenHeight == h.engine.height
			&& h.bot == (h.lines.members.length > 1 && h.lines.members[1] != null && h.lines.members[1].cpu)
			&& h.scoreCamera == h.score.cameras[0]
			&& h.timeCamera == h.time.cameras[0] && h.bgCamera == h.bg.cameras[0] && h.barCamera == h.bar.cameras[0]) return;
		h.wasVisible = true;
	}
	mmHudTick();
}

function onPostNoteHit(event) {
	var h = mmHudRefs;
	if (h != null && h.stage == "allfinal" && event.player && !event.cancelled
		&& (event.countScore || event.accuracy != null)) h.dirty = true;
}

function onPlayerMiss(event) {
	var h = mmHudRefs;
	if (h != null && h.stage == "allfinal") h.dirty = true;
}

function mmHudFadeTime(alpha:Float, seconds:Float, ease) {
	for (s in [mmHudTime, mmHudTimeBar]) if (s != null)
		FlxTween.tween(s, {alpha: alpha}, seconds, {ease: ease});
}

function onSongEnd(event) {
	if (event.cancelled) return;
	for (s in [mmHudTime, mmHudTimeBG, mmHudTimeBar, mmHudWorld]) if (s != null) s.visible = false;
}

function onEvent(event) {
	if (mmHudTime == null) return;
	if (mmHudRefs != null) mmHudRefs.dirty = true;
	var name = event.event.name;
	var universal = name == "Triggers Universal";
	var trigger = Std.parseInt(event.event.params[0]);
	// Restore the timer halves of the source's existing stage HUD fades.
	if (mmHudStage == "betamansion" && (universal || name == "Triggers Alone")) {
		if (trigger == 4 || trigger == 5) mmHudFadeTime(trigger == 4 ? 1 : 0, 2, FlxEase.linear);
	}
	if (mmHudStage == "exesequel" && (universal || name == "Triggers Starman Slaughter") && trigger == 16)
		mmHudFadeTime(0, 0.5, FlxEase.linear);
	if (mmHudStage == "nesbeat" && (universal || name == "Triggers Unbeatable")) {
		// Source customHB alpha also drives the fill, frame and score line
		// (PlayState.hx:7986-7990), including its misses and rating.
		var hideFinale = trigger == 20 && Std.parseFloat(event.event.params[1]) == 1;
		if (trigger == 9 || hideFinale) {
			var duration = hideFinale ? 0.5 : 1;
			for (s in [healthBar, healthBarBG, scoreTxt, missesTxt, accuracyTxt])
				FlxTween.tween(s, {alpha: 0}, duration, {ease: hideFinale ? FlxEase.quadInOut : FlxEase.linear});
		} else if (trigger == 10) {
			for (s in [healthBar, healthBarBG, scoreTxt, missesTxt, accuracyTxt]) s.alpha = 1;
		}
		if (trigger == 9) {
			mmHudFadeTime(0, 1, FlxEase.linear);
		} else if (trigger == 10) {
			for (s in [mmHudTime, mmHudTimeBar]) if (s != null) s.alpha = 1;
		}
	}
}

// PlayState.hx:6484-6494, 12224-12255. Golden Land/Demise initially hide a
// portion of the remaining time; the chart event restores it. Only Demise
// shakes the three timer sprites while that offset changes.
function mmHudTimeGimmick(seconds:Float) {
	if (mmHudTimeOffsetTween != null) mmHudTimeOffsetTween.cancel();
	mmHudTimeOffsetTween = FlxTween.tween(mmHudTimeOffset, {value: 0}, seconds,
		{ease: mmHudSong == "demise" ? FlxEase.linear : FlxEase.quadInOut});
	if (mmHudSong != "demise") return;
	for (t in mmHudJitterTweens) t.cancel();
	if (mmHudJitterTimer != null) mmHudJitterTimer.cancel();
	mmHudJitter.x = 0; mmHudJitter.y = 0;
	mmHudJitterTweens = [
		FlxTween.tween(mmHudJitter, {x: 12}, 0.04, {type: FlxTween.PINGPONG}),
		FlxTween.tween(mmHudJitter, {y: 6}, 0.02, {type: FlxTween.PINGPONG})
	];
	mmHudJitterTimer = new FlxTimer().start(seconds, function(tmr) {
		for (t in mmHudJitterTweens) t.cancel();
		mmHudJitterTweens = [];
	});
}
