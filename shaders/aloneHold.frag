#pragma header

// One textured ribbon for a whole hold. The curve is evaluated per pixel,
// rather than rotating the engine's separate sustain rectangles.
uniform vec4 ribbonBox;      // logical HUD x/y/width/height
uniform vec4 ribbonWave;     // base centre x, receptor centre y, amplitude, phase
uniform vec4 ribbonSpan;     // visible start y, original start y, end y, cap height
uniform vec4 ribbonBody;     // body frame UV rectangle, inset to pixel centres
uniform vec4 ribbonCap;      // end frame UV rectangle, inset to pixel centres
uniform float ribbonWidth;
uniform float ribbonFrequency;
uniform vec4 ribbonRipple;   // phase depth, frequency, phase, distance to fade in

// Centre, first derivative and second derivative. Use the same function for
// drawing and normal projection so the shorter ripple stays a connected ribbon.
vec3 curve(float y) {
	// The head keeps MMmodfields' original sway. Ease the new motion out of
	// its attachment point, with zero added displacement and slope there.
	float d = (y - ribbonSpan.x) / ribbonRipple.w;
	float fade = exp(-d * d);
	float envelope = 1.0 - fade;
	float slope = 2.0 * d * fade / ribbonRipple.w;
	float curvature = 2.0 * (1.0 - 2.0 * d * d) * fade
		/ (ribbonRipple.w * ribbonRipple.w);
	float ripplePhase = (y - ribbonWave.y) * ribbonRipple.y + ribbonRipple.z;
	float s = sin(ripplePhase), c = cos(ripplePhase);
	// Warp the broad wave's phase instead of adding another displacement.
	// The old additive waves could cancel and leave long, almost straight runs.
	float phase = ribbonWave.w + (y - ribbonWave.y) * ribbonFrequency
		+ ribbonRipple.x * envelope * s;
	float phaseSlope = ribbonFrequency
		+ ribbonRipple.x * (slope * s + envelope * ribbonRipple.y * c);
	float phaseCurvature = ribbonRipple.x * (curvature * s
		+ 2.0 * slope * ribbonRipple.y * c - envelope * ribbonRipple.y * ribbonRipple.y * s);
	return vec3(ribbonWave.x + ribbonWave.z * cos(phase),
		-ribbonWave.z * sin(phase) * phaseSlope,
		-ribbonWave.z * (cos(phase) * phaseSlope * phaseSlope + sin(phase) * phaseCurvature));
}

void main() {
	vec2 pixel = ribbonBox.xy + openfl_TextureCoordv * ribbonBox.zw;
	float y = pixel.y;
	// Project onto the curve's normal. This keeps the ribbon's width constant
	// through a bend, including the rounded end sampled from the original art.
	for (int i = 0; i < 3; i++) {
		vec3 path = curve(y);
		float dx = path.x - pixel.x;
		y -= (dx * path.y + y - pixel.y)
			/ max(0.25, 1.0 + path.y * path.y + dx * path.z);
	}
	vec3 path = curve(y);
	float normal = ((pixel.x - path.x) - path.y * (pixel.y - y))
		/ sqrt(1.0 + path.y * path.y);
	float u = 0.5 + normal / ribbonWidth;
	// Clip at the receptor in HUD space when a held note is consumed. Using
	// projected y here would leave a slanted edge sticking across the receptor.
	if (u < 0.0 || u > 1.0 || pixel.y < ribbonSpan.x || y > ribbonSpan.z) {
		gl_FragColor = vec4(0.0);
		return;
	}
	float capStart = ribbonSpan.z - ribbonSpan.w;
	vec2 uv;
	if (y >= capStart) {
		float v = clamp((y - capStart) / ribbonSpan.w, 0.0, 1.0);
		uv = ribbonCap.xy + vec2(u, v) * ribbonCap.zw;
	} else {
		// A single cross-section avoids repeating the old body's top/bottom
		// edges as little bands along the curve.
		uv = ribbonBody.xy + vec2(u, 0.5) * ribbonBody.zw;
	}
	gl_FragColor = flixel_texture2D(bitmap, uv);
}
