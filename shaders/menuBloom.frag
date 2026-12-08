// Mario-Madness/source/BloomShader.hx, by BBPANZU.
#pragma header

uniform float dim;
uniform float Directions;
uniform float Quality;
uniform float Size;
uniform bool cameraMode;

void main() {
	vec2 uv = cameraMode ? getCamPos(openfl_TextureCoordv.xy) : openfl_TextureCoordv.xy;
	float Pi = 6.28318530718;
	vec2 size = cameraMode ? _camSize.zw : openfl_TextureSize.xy;
	vec4 Color = cameraMode ? textureCam(bitmap, uv) : flixel_texture2D(bitmap, uv);
	for (float d = 0.0; d < Pi; d += Pi / Directions) {
		for (float i = 1.0 / Quality; i <= 1.0; i += 1.0 / Quality) {
			float ex = (cos(d) * Size * i) / size.x;
			float why = (sin(d) * Size * i) / size.y;
			Color += cameraMode ? textureCam(bitmap, uv + vec2(ex, why)) : flixel_texture2D(bitmap, uv + vec2(ex, why));
		}
	}
	Color /= (dim * Quality) * Directions - 15.0;
	vec4 bloom = ((cameraMode ? textureCam(bitmap, uv) : flixel_texture2D(bitmap, uv)) / dim) + Color;
	gl_FragColor = bloom;
}
