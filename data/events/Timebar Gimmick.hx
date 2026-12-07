// PlayState.hx:12224-12255. MMhud owns the source's timer offset and the
// Demise-only jitter, so dispatch through ScriptPack rather than looking for
// timeBar/timeTxt fields which do not exist on CNE's PlayState.
function onEvent(event) {
	if (event.event.name != "Timebar Gimmick") return;
	var seconds = Std.parseFloat(event.event.params[0]);
	if (seconds == null || Math.isNaN(seconds)) seconds = 3;
	var ps = PlayState.instance;
	if (ps == null || ps.scripts == null) return;
	var hud = ps.scripts.get("mmHud");
	if (hud != null) hud.timeGimmick(seconds);
}
