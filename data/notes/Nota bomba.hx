// Note.hx:168-175: ignoreNote = mustPress, hitCausesMiss = true.
// Avoiding a bomb is safe; hitting one runs noteMiss, then loses one health
// (PlayState.hx:15435-15440/15482-15485).
function onNoteCreation(event) {
	if (event.noteType != "Nota bomba") return;
	event.noteSprite = "game/notes/bombMario_NOTE_assets";
	event.note.avoid = true;
}

function onPlayerMiss(event) {
	if (event.noteType != "Nota bomba") return;
	var note = event.note;
	if (note != null && note.extra.get("mmBombHit") == true) {
		// goodNoteHit still owns this note and deletes it after the hit callback.
		event.deleteNote = false;
		// Source noteMiss charges health/misses and plays the miss animation,
		// without CNE's extra score, combo, sound, GF or input-stun penalties.
		event.score = 0;
		event.gfSad = false;
		event.playMissSound = false;
		event.preventResetCombo();
		event.preventStunned();
		return;
	}
	event.cancel();
	// CNE 1.0.1 returns before deleting a cancelled miss. Remove the passed
	// bomb ourselves so it cannot dispatch another miss on the next frame.
	if (note != null && note.strumLine != null) note.strumLine.deleteNote(note);
}

function onPlayerHit(event) {
	if (event.noteType != "Nota bomba") return;
	event.cancel();
	event.unmuteVocals = false;
	var note = event.note;
	if (note != null && note.strumLine != null) {
		note.extra.set("mmBombHit", true);
		PlayState.instance.noteMiss(note.strumLine, note);
	}
	PlayState.instance.health -= 1;
}
