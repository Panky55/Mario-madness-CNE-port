// Note.hx:152-158: coins are optional (`ignoreNote = mustPress`), including
// during botplay. They remain ordinary hittable notes for manual input; the
// stage's onNoteHit restores Luigi's life and moves him upwards.
function onNoteCreation(event) {
	if (event.noteType == "Coin Note") event.note.extra.set("mmCoinNote", true);
}

function postCreate() {
	var ps = PlayState.instance;
	if (ps == null || ps.strumLines == null) return;
	for (line in ps.strumLines.members)
		if (line != null && line.data != null && line.data.type == 1)
			line.onNoteUpdate.add(mmCoinUpdate);
}

function mmCoinUpdate(event) {
	if (event.note != null && event.note.extra.get("mmCoinNote") == true)
		event.cancelAutoCPUHit();
}

function onPlayerMiss(event) {
	if (event.noteType != "Coin Note") return;
	event.cancel();
	// CNE returns before deleting a cancelled miss. Delete the passed coin
	// ourselves so it cannot report another miss on the following frame.
	var note = event.note;
	if (note != null && note.strumLine != null) note.strumLine.deleteNote(note);
}

function onPlayerHit(event) {
	if (event.noteType != "Coin Note") return;
	FlxG.sound.play(Paths.sound("refill"));
}
