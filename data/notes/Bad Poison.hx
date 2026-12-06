// 'Bad Poison' - a hazard note; hitting it plays the poison scroll sound and
// builds up a purple poison overlay. Ported from Mario's Madness
// (source/PlayState.hx: Bad Poison branch + badPoisonVG sprite).
var poisonVG:FlxSprite;

function create() {
	if (!Assets.exists(Paths.image("mario/BadMario/poisonVG"))) return;
	poisonVG = new FlxSprite(0, 0).loadGraphic(Paths.image("mario/BadMario/poisonVG"));
	poisonVG.cameras = [camHUD];
	poisonVG.alpha = 0;
	add(poisonVG);
}

// Note.hx:231-237 sets `ignoreNote = mustPress` on this type: letting one scroll
// past is how it is played, so it must not count as a miss.
function onPlayerMiss(event) {
	if (event.noteType != "Bad Poison") return;
	var note = event.note;
	if (note != null && note.extra.get("mmBadPoisonHit") == true) {
		// goodNoteHit will delete the note after the nested miss has applied
		// health/accuracy/misses. Do not destroy it while its hit is dispatching.
		event.deleteNote = false;
		event.score = 0;
		event.playMissSound = false;
		event.preventStunned();
		return;
	}
	event.cancel();
	// A cancelled miss also skips CNE's deleteNote. Leaving the poison alive
	// made it trigger this callback every frame after its window had passed.
	if (note != null && note.strumLine != null) note.strumLine.deleteNote(note);
}

// Note.hx:231-237 reloads the type's sheet as `badMario_NOTE_assets` - the evil
// mushroom. `songs/noteskin.hx` maps it too; a type's own script is guaranteed to
// be loaded for it.
function onNoteCreation(event) {
	if (event.noteType != "Bad Poison") return;
	event.noteSprite = "game/notes/badMario_NOTE_assets";
	// CNE's botplay and normal-note priority use this flag; the source's
	// ignoreNote/hitCausesMiss pair makes poison a hazard, not a normal hit.
	event.note.avoid = true;
}

function onPlayerHit(event) {
	if (event.noteType != "Bad Poison") return;
	// PlayState.hx:15435-15440 calls noteMiss for hitCausesMiss. A poison hit
	// must not award score, health, combo or an ordinary singing animation.
	event.cancel();
	event.unmuteVocals = false;
	var note = event.note;
	if (note != null && note.strumLine != null) {
		note.extra.set("mmBadPoisonHit", true);
		PlayState.instance.noteMiss(note.strumLine, note);
	}
	FlxG.sound.play(Paths.sound("bad-day/smw_scroll"), 0.8);
	if (poisonVG != null)
		FlxTween.tween(poisonVG, {alpha: Math.min(poisonVG.alpha + 0.15, 1)}, 0.1, {ease: FlxEase.quadOut});
}
