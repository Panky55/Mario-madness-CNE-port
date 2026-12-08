// TitleScreenShaders.TVStatic, on the pause panel's sprite rather than a camera.
#pragma header
uniform float iTime;

float random(vec2 noise) {
	return fract(sin(dot(noise.xy, vec2(10.998, 98.233))) * 12433.14159265359);
}

void main() {
	vec2 uv = openfl_TextureCoordv.xy;
	vec2 uv2 = fract(uv * fract(sin(iTime * 20.0)));
	float strength = clamp(sin(iTime / 2.0), 0.3, 0.8);
	vec3 colour = vec3(random(uv2) - 0.1) * strength;
	vec4 background = flixel_texture2D(bitmap, uv);
	gl_FragColor = vec4(background.rgb - colour, background.a);
}
