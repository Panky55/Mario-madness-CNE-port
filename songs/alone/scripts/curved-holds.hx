// Alone's player field uses a continuous textured ribbon instead of separate
// rotated sustain sprites. Native notes remain in their NoteGroup for input,
// clipping, misses and health. This file is loaded only by modern Alone.
var curveTracks = [];
var curveLive = [];
var curvePool = [];
var curveGroup = null;
var curveLine = null;
var curveCursor = 0;
var curveLastTime:Float = -1e30;
var curveReady = false;

function curveSpeed() {
	var speed = curveLine.data.scrollSpeed;
	if (speed == null) speed = PlayState.instance.scrollSpeed;
	return speed;
}

function curveLead(speed:Float) {
	return (camHUD.height / Math.max(0.1, camHUD.zoom) + 256) / (0.45 * speed);
}

function curveUV(frame, graphic) {
	var rect = frame.frame;
	return [(rect.x + 0.5) / graphic.width, (rect.y + 0.5) / graphic.height,
		(rect.width - 1) / graphic.width, (rect.height - 1) / graphic.height];
}

function curveCollect() {
	// Walk the preallocated chart once, not every frame. Group by the native
	// sustainParent so adjacent holds in the same lane never join together.
	for (note in curveLine.notes.members) {
		if (note == null || !note.isSustainNote || note.sustainParent == null) continue;
		var head = note.sustainParent;
		var track = head.extra.get("aloneCurve");
		if (track == null) {
			var bodyAnim = note.animation.getByName("hold");
			var capAnim = note.animation.getByName("holdend");
			if (bodyAnim == null || capAnim == null || note.graphic == null) continue;
			var body = note.frames.frames[bodyAnim.frames[0]];
			var cap = note.frames.frames[capAnim.frames[0]];
			track = {head: head, lane: head.noteData % curveLine.members.length,
				start: head.strumTime, end: head.strumTime, pieces: [], visibility: [],
				graphic: note.graphic, body: curveUV(body, note.graphic), cap: curveUV(cap, note.graphic),
				width: body.sourceSize.x * Math.abs(note.scale.x),
				capHeight: cap.sourceSize.y * Math.abs(head.scale.y),
				headWidth: head.width, headHeight: head.height, slot: null};
			head.extra.set("aloneCurve", track);
			curveTracks.push(track);
		}
		track.pieces.push(note);
		track.visibility.push(note.visible);
		track.end = Math.max(track.end, note.strumTime + note.sustainLength);
	}
	curveTracks.sort(function(a, b) return a.start < b.start ? -1 : a.start > b.start ? 1 : 0);
}

function curveNewSlot() {
	var sprite = new FlxSprite();
	sprite.active = false;
	sprite.moves = false;
	sprite.visible = false;
	sprite.antialiasing = true;
	sprite.scrollFactor.set(0, 0);
	sprite.cameras = [camHUD];
	var shader = new CustomShader("aloneHold");
	var box = [0.0, 0.0, 1.0, 1.0];
	var wave = [0.0, 0.0, 28.0, 0.0];
	var span = [0.0, 0.0, 1.0, 1.0];
	var width = [35.0];
	// A traveling ripple varies the source sway's phase, so the two motions
	// cannot subtract their displacements and flatten the body.
	var ripple = [0.25, 20.0 / FlxG.height, 0.0, 80.0];
	shader.data.ribbonBox.value = box;
	shader.data.ribbonWave.value = wave;
	shader.data.ribbonSpan.value = span;
	shader.data.ribbonWidth.value = width;
	shader.data.ribbonRipple.value = ripple;
	shader.data.ribbonFrequency.value = [10.0 / FlxG.height];
	sprite.shader = shader;
	curveGroup.add(sprite);
	return {sprite: sprite, shader: shader, box: box, wave: wave, span: span, width: width, ripple: ripple};
}

function postCreate() {
	if (Options != null && Options.gameplayShaders == false) return;
	if (strumLines == null || strumLines.members.length < 2) return;
	curveLine = strumLines.members[1];
	if (curveLine == null || curveLine.notes == null || curveSpeed() <= 0) return;
	curveCollect();
	if (curveTracks.length == 0) return;
	curveGroup = new FlxTypedGroup();
	curveGroup.active = false;
	curveGroup.cameras = [camHUD];
	var at = members.indexOf(strumLines);
	if (at < 0) add(curveGroup); else insert(at, curveGroup);
	// Warm enough slots for the chart's peak on-screen overlap. Textures and
	// shaders are reused; no bitmap drawing or shader creation in the frame loop.
	var events = [];
	var lead = curveLead(curveSpeed());
	for (track in curveTracks) {
		events.push([track.start - lead, 1]);
		events.push([track.end + 250, -1]);
	}
	events.sort(function(a, b) return a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : b[1] - a[1]);
	var live = 0;
	var peak = 0;
	for (event in events) {
		live += event[1];
		peak = Std.int(Math.max(peak, live));
	}
	try {
		for (i in 0...peak) curvePool.push(curveNewSlot());
	} catch (error:Dynamic) {
		trace("[Alone] Curved holds unavailable: " + error);
		return;
	}
	for (track in curveTracks) for (note in track.pieces) note.visible = false;
	curveReady = true;
}

function curveRelease(track) {
	if (track.slot == null) return;
	track.slot.sprite.visible = false;
	curvePool.push(track.slot);
	track.slot = null;
}

function curveDraw(track, now:Float, speed:Float) {
	var first = null;
	// Native NoteGroup removes missed/consumed pieces. The first surviving
	// piece determines the start; wasGoodHit supplies continuous receptor clipping.
	for (note in track.pieces) if (note.exists && (first == null || note.strumTime < first.strumTime)) first = note;
	if (first == null) return false;
	var slot = track.slot;
	var sprite = slot.sprite;
	var receptor = curveLine.members[track.lane];
	var pixelsPerMs = 0.45 * speed;
	var receptorY = receptor.y + track.headHeight * 0.5;
	var startY = receptorY + (track.start - now) * pixelsPerMs;
	var endY = receptorY + (track.end - now) * pixelsPerMs;
	var from = first.wasGoodHit ? Math.max(first.strumTime, now) : first.strumTime;
	var visibleY = Math.max(startY, receptorY + (from - now) * pixelsPerMs);
	var padding = track.width + 4;
	var view = camHUD.height / Math.max(0.1, camHUD.zoom);
	var top = Math.max(visibleY - padding, (camHUD.height - view) * 0.5 - padding);
	var bottom = Math.min(endY + padding, (camHUD.height + view) * 0.5 + padding);
	sprite.visible = bottom > top && first.alpha > 0 && curveLine.visible;
	if (!sprite.visible) return true;
	// MMmodfields: drunk=0.5, amplitude=28, phase=time+lane*0.2. Removing the
	// receptor's cosine gives exactly the head's existing horizontal motion.
	var phase = now / 1000 + track.lane * 0.2;
	var amplitude = Note.swagWidth * 0.25;
	var centre = receptor.x + track.headWidth * 0.5 - amplitude * Math.cos(phase);
	var left = centre - amplitude - padding;
	var width = 2 * (amplitude + padding);
	var height = bottom - top;
	sprite.x = left;
	sprite.y = top;
	sprite.width = width;
	sprite.height = height;
	sprite.scale.x = width / sprite.frameWidth;
	sprite.scale.y = height / sprite.frameHeight;
	sprite.flipY = camHUD.downscroll;
	sprite.alpha = first.alpha;
	slot.box[0] = left; slot.box[1] = top; slot.box[2] = width; slot.box[3] = height;
	slot.wave[0] = centre; slot.wave[1] = receptorY; slot.wave[2] = amplitude; slot.wave[3] = phase;
	// Shorten the attachment fade as the hold is consumed. A fixed 80px fade
	// swallowed the entire remaining tail; reduce depth only for tight bends.
	slot.ripple[3] = Math.min(80, Math.max(8, (endY - visibleY) * 0.25));
	slot.ripple[0] = 0.25 * Math.min(1, slot.ripple[3] / 40);
	slot.ripple[2] = -now / 1000 * 2.4 + track.lane * 1.3;
	slot.span[0] = visibleY; slot.span[1] = startY; slot.span[2] = endY;
	slot.span[3] = Math.min(track.capHeight, endY - startY);
	slot.width[0] = track.width;
	return true;
}

// PlayState calls this immediately before rendering, after every script's
// postUpdate. MMmodfields has then finished moving the receptors and fading
// the notes, even though song scripts load before the shared song scripts.
function draw(event) {
	if (!curveReady) return;
	var now = Conductor.songPosition;
	var speed = curveSpeed();
	if (speed <= 0) return;
	if (now < curveLastTime) {
		for (track in curveLive) curveRelease(track);
		curveLive.resize(0);
		curveCursor = 0;
	}
	curveLastTime = now;
	var limit = now + curveLead(speed);
	while (curveCursor < curveTracks.length && curveTracks[curveCursor].start <= limit) {
		var track = curveTracks[curveCursor++];
		if (track.end + 250 < now) continue;
		if (curvePool.length == 0) curvePool.push(curveNewSlot());
		track.slot = curvePool.pop();
		track.slot.sprite.loadGraphic(track.graphic);
		track.slot.sprite.origin.set(0, 0);
		track.slot.sprite.offset.set(0, 0);
		track.slot.shader.data.ribbonBody.value = track.body;
		track.slot.shader.data.ribbonCap.value = track.cap;
		curveLive.push(track);
	}
	var keep = 0;
	for (track in curveLive) {
		if (track.end + 250 < now || !curveDraw(track, now, speed)) {
			curveRelease(track);
			continue;
		}
		curveLive[keep++] = track;
	}
	curveLive.resize(keep);
}

function destroy() {
	for (track in curveTracks) {
		for (i in 0...track.pieces.length) {
			var note = track.pieces[i];
			if (note.exists) note.visible = track.visibility[i];
		}
		track.head.extra.remove("aloneCurve");
	}
}
