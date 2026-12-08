// PlayState.hx:15435-15456 / 7600-7606: a poison hit counts as a miss,
// adds .002 drain per 60Hz tick, and refreshes its two-second timer.
// Keep the existing behavior for the Old songs.
var poisonTime:Float = 0;
var mmSourcePoison:Bool = false;
var mmPoisonDrain:Float = 0;
var mmPoisonLeft:Float = 0;

function create() {
	var meta = PlayState.SONG.meta;
	mmSourcePoison = meta != null && StringTools.trim(Std.string(meta.displayName)).toLowerCase() == "its a me";
}

function onNoteCreation(event) {
	if (mmSourcePoison && event.noteType == "Nota veneno") event.note.avoid = true;
}

function update(elapsed:Float) {
	if (mmSourcePoison) {
		if (mmPoisonDrain > 0) {
			mmPoisonLeft -= elapsed;
			health -= mmPoisonDrain * (60 * elapsed);
			if (mmPoisonLeft <= 0) mmPoisonDrain = 0;
		}
		return;
	}
	if (poisonTime > 0) {
		poisonTime -= elapsed;
		health -= (elapsed * Math.floor(poisonTime + 1) / 3);
	}
}

function onPlayerHit(event) {
	if (event.noteType != "Nota veneno") return;
	if (mmSourcePoison) {
		event.cancel();
		event.unmuteVocals = false;
		var note = event.note;
		if (note != null && note.strumLine != null) {
			note.extra.set("mmPoisonHit", true);
			PlayState.instance.noteMiss(note.strumLine, note);
			if (!note.isSustainNote && Options.splashesEnabled && note.__strum != null)
				PlayState.instance.splashHandler.showSplash(note.splash, note.__strum);
		}
		mmPoisonDrain += 0.002;
		mmPoisonLeft = 2;
		return;
	}
	if (poisonTime < 0) poisonTime = 0;
	poisonTime++;
	event.cancel();
}

function onPlayerMiss(event) {
	if (event.noteType != "Nota veneno") return;
	if (mmSourcePoison) {
		var note = event.note;
		if (note != null && note.extra.get("mmPoisonHit") == true) {
			event.deleteNote = false;
			event.score = 0;
			event.gfSad = false;
			event.playMissSound = false;
			event.preventResetCombo();
			event.preventStunned();
			return;
		}
		event.cancel();
		if (note != null && note.strumLine != null) note.strumLine.deleteNote(note);
		return;
	}
	event.cancel();
}
