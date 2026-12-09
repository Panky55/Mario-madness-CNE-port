// Source PlayState.popUpScore uses rating/ and numbers/. Codename shares one
// prefix, so copies of the source digits live beside the rating artwork.
function postCreate() {
	if (PlayState.SONG.stage == "piracy") {
		minDigitDisplay = -1;
		comboGroup.y += 160;
	}
}

function onPlayerHit(event) {
	if (event == null || event.cancelled || !event.player || event.note == null) return;
	var stageName = (PlayState.SONG == null) ? "" : PlayState.SONG.stage;
	// Somari uses the animated pixelUI/judgements atlas, ported in its stage.
	if (stageName == "somari") return;

	// The source's `pixelShitPart1 = 'gb'` on Landstage prefixes both the
	// rating/combo art and the separate GB number sheet.
	event.ratingPrefix = (stageName == "landstage") ? "rating/gb" : "rating/";
	event.ratingSuffix = "";
	// The source creates the combo word but never adds it to the state.
	// Codename's displayCombo flag controls that word, not the digits.
	event.displayCombo = false;
	event.ratingScale = (stageName == "piracy") ? 0.3 : 0.7;
	event.numScale = 0.5;
	event.ratingAntialiasing = Options.antialiasing;
	event.numAntialiasing = Options.antialiasing;
}

function onPostNoteHit(event) {
	if (event == null || event.cancelled || !event.player || event.note == null
		|| event.note.isSustainNote || PlayState.SONG.stage != "virtual") return;
	// Apply after Codename resets recycled sprites when displaying a popup.
	for (sprite in comboGroup.members)
		if (sprite != null && sprite.alive) sprite.color = 0xFFFF0000;
}
