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
	var labels = ["F", "E", "D", "C", "B", "A", "A+", "S", "S+"];
	var limits = [0.2, 0.4, 0.5, 0.6, 0.69, 0.7, 0.8, 0.9, 1.0];
	for (i in 0...limits.length) if (value < limits[i]) return labels[i];
	return "SS+";
}

function mmHudTick() {
	if (mmHudTime == null) return;
	var ps = PlayState.instance;
	var color = mmHudColour();
	if (mmHudStandard) {
		mmHudLoadFrame();
		var acc:Float = ps.accuracy;
		scoreTxt.text = "Score: " + ps.songScore + "      Misses: " + ps.misses + "      Rating: " + mmHudRating(acc)
			+ (acc < 0 ? "" : " (" + Math.floor(acc * 100) + "%)");
		scoreTxt.color = color;
		var scoreRow:Float = (camHUD.downscroll ? FlxG.height * 0.11 : FlxG.height * 0.89) + 36;
		scoreTxt.y = mmHudScreenY(scoreTxt, scoreRow);
	}
	var music = FlxG.sound.music;
	if (music != null && music.length > 0) {
		var now = Math.max(0, music.time - Options.songOffset);
		var total = Math.max(1, music.length + mmHudTimeOffset.value * 1000);
		var seconds:Int = Std.int(Math.max(0, Math.floor((music.length - now) / 1000 + mmHudTimeOffset.value)));
		mmHudTime.text = mmHudWorld != null ? Std.string(seconds)
			: Std.int(seconds / 60) + ":" + (seconds % 60 < 10 ? "0" : "") + (seconds % 60);
		if (mmHudTimeBar != null) mmHudTimeBar.value = Math.max(0, Math.min(1, now / total));
	}
	var row:Float = camHUD.downscroll ? FlxG.height - 45 : (mmHudWorld != null ? 44 : 20);
	mmHudTime.x = 434 + mmHudJitter.x;
	mmHudTime.y = mmHudScreenY(mmHudTime, row + mmHudJitter.y);
	if (mmHudWorld != null) mmHudWorld.y = mmHudScreenY(mmHudWorld, row - 24);
	if (mmHudTimeBar != null) {
		if (color != mmHudColor) mmHudTimeBar.createFilledBar(FlxColor.BLACK, color);
		mmHudTime.color = color;
		mmHudTimeBG.x = 434 + mmHudJitter.x;
		mmHudTimeBG.y = mmHudScreenY(mmHudTimeBG, row + mmHudTime.height / 4 + mmHudJitter.y);
		mmHudTimeBar.x = mmHudTimeBG.x + 4;
		mmHudTimeBar.y = mmHudScreenY(mmHudTimeBar, row + mmHudTime.height / 4 + 4 + mmHudJitter.y);
		mmHudTimeBG.alpha = mmHudTimeBar.alpha;
		mmHudTimeBG.visible = mmHudTimeBar.visible;
	}
	mmHudColor = color;
}

function onStartSong() {
	if (mmHudStage != "betamansion") mmHudFadeTime(1, 0.5, FlxEase.circOut);
}

function postUpdate(elapsed) {
	mmHudTick();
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
		if (trigger == 9) {
			mmHudFadeTime(0, 1, FlxEase.linear);
			FlxTween.tween(healthBarBG, {alpha: 0}, 1);
		} else if (trigger == 10) {
			for (s in [mmHudTime, mmHudTimeBar, healthBarBG]) if (s != null) s.alpha = 1;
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
