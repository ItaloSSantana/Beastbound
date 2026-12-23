shader_type canvas_item;

// Recover the color of the nearest opaque pixel around transparent cutout edges.
void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	if (texel.a > 0.001 && texel.a < 0.995) {
		vec4 nearest = texel;
		for (int y = -2; y <= 2; y++) {
			for (int x = -2; x <= 2; x++) {
				vec4 neighbor = texture(TEXTURE, UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE);
				if (neighbor.a > nearest.a) {
					nearest = neighbor;
				}
			}
		}
		float correction = 1.0 - smoothstep(0.8, 0.995, texel.a);
		COLOR.rgb *= mix(texel.rgb, nearest.rgb, correction) / max(texel.rgb, vec3(0.0001));
	}
}
