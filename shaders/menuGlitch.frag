// Mario-Madness/source/TitleScreenShaders.hx: NTSCGlitch.
#pragma header

uniform float time;
uniform vec2 resolution;
uniform float glitchAmount;
uniform bool cameraMode;

vec4 tex2D(sampler2D tex, vec2 p) {
	vec4 col = cameraMode ? textureCam(tex, p) : flixel_texture2D(tex, p);
	if (0.5 < abs(p.x - 0.5)) col = vec4(0.1);
	return col;
}

float hash(vec2 v) {
	return fract(sin(dot(v, vec2(89.44, 19.36))) * 22189.22);
}

float iHash(vec2 v, vec2 r) {
	float h00 = hash(floor(v * r + vec2(0.0, 0.0)) / r);
	float h10 = hash(floor(v * r + vec2(1.0, 0.0)) / r);
	float h01 = hash(floor(v * r + vec2(0.0, 1.0)) / r);
	float h11 = hash(floor(v * r + vec2(1.0, 1.0)) / r);
	vec2 ip = smoothstep(vec2(0.0), vec2(1.0), mod(v * r, 1.0));
	return (h00 * (1.0 - ip.x) + h10 * ip.x) * (1.0 - ip.y) + (h01 * (1.0 - ip.x) + h11 * ip.x) * ip.y;
}

float noise(vec2 v) {
	float sum = 0.0;
	for (int i = 1; i < 9; i++) {
		sum += iHash(v + vec2(i), vec2(2.0 * pow(2.0, float(i)))) / pow(2.0, float(i));
	}
	return sum;
}

void main() {
	vec2 uvn = cameraMode ? getCamPos(openfl_TextureCoordv.xy) : openfl_TextureCoordv.xy;
	uvn.x += (noise(vec2(uvn.y, time)) - 0.5) * 0.002;
	uvn.x += (noise(vec2(uvn.y * 100.0, time * 10.0)) - 0.5) * (0.01 * glitchAmount);
	vec4 col = tex2D(bitmap, uvn);
	col *= 1.0 + clamp(noise(vec2(0.0, uvn.y + time * 0.2)) * 0.6 - 0.25, 0.0, 0.1);
	gl_FragColor = col;
}
