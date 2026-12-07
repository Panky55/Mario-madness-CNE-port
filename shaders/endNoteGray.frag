#pragma header

// The End's ColorSwap saturation = -100 clamps HSV saturation to zero.
// Preserve its HSV value (max channel), alpha and Flixel color transform.
void main() {
	vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
	float value = max(color.r, max(color.g, color.b));
	gl_FragColor = vec4(vec3(value), color.a);
}
