shader_type canvas_item;

// Remove neutral white fringe left by the panel's original cutout.
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float hi = max(pixel.r, max(pixel.g, pixel.b));
	float lo = min(pixel.r, min(pixel.g, pixel.b));
	float neutral = 1.0 - smoothstep(0.035, 0.12, hi - lo);
	float bright = smoothstep(0.48, 0.75, hi);
	COLOR.a *= 1.0 - neutral * bright;
}
