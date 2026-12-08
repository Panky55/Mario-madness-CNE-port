import funkin.backend.scripting.Script;

function create() {
	// MusicBeatTransition's FunkinParentDisabler pauses every playing effect
	// before super.create() calls this hook, regardless of sound.persist.
	// Incoming transitions do not pause sounds and must never start any.
	if (newState == null) return;
	var session = Script.staticVariables.get("mmMenuSession");
	if (session == null || session.sounds == null) return;
	for (entry in session.sounds) {
		var sound = entry.sound;
		// loadEmbedded replaces onComplete when the pool reuses a sound.
		if (sound != null && sound.exists && sound.onComplete == entry.complete && !sound.playing)
			sound.play();
	}
}
