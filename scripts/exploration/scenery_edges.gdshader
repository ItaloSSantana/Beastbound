shader_type canvas_item;
uniform float height_px = 1.0;
uniform float top_fade = 1.0;
uniform float bottom_fade = 0.0;
varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	if (top_fade > 0.0) {
		COLOR.a *= smoothstep(0.0, top_fade, local_y);
	}
	if (bottom_fade > 0.0) {
		COLOR.a *= 1.0 - smoothstep(height_px - bottom_fade, height_px, local_y);
	}
}
