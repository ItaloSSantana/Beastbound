shader_type canvas_item;
render_mode unshaded;

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float hover_amount : hint_range(0.0, 1.0) = 0.0;
uniform float pressed_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec2 ripple_origin = vec2(0.5);
uniform float ripple_progress : hint_range(0.0, 1.0) = 1.0;
uniform float sweep_progress : hint_range(0.0, 1.0) = 1.0;
uniform float sweep_amount : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.0;
uniform bool royal_surface = false;
uniform bool royal_gem = false;
uniform bool inactive_tab = false;
uniform sampler2D royal_marble : source_color, filter_linear, repeat_disable;
uniform float royal_detail : hint_range(0.0, 1.0) = 0.0;
varying vec4 vertex_tint;

void vertex() {
	vertex_tint = COLOR;
}

// Keep the SVG's corners and central jewel at their original proportions.
// Only the straight, undecorated strips between them expand horizontally.
float royal_u(float x) {
	if (!royal_gem) {
		float edge = 24.0 / (128.0 * max(aspect, 1.0));
		if (x < edge) { return x / edge * (24.0 / 128.0); }
		if (x > 1.0 - edge) { return 1.0 - (1.0 - x) / edge * (24.0 / 128.0); }
		return mix(24.0 / 128.0, 104.0 / 128.0, (x - edge) / (1.0 - 2.0 * edge));
	}
	float edge = 40.0 / (128.0 * max(aspect, 1.0));
	float center_half = 20.0 / (128.0 * max(aspect, 1.0));
	float center_left = 0.5 - center_half;
	float center_right = 0.5 + center_half;
	if (x < edge) {
		return mix(0.0, 40.0 / 128.0, x / edge);
	}
	if (x < center_left) {
		return mix(40.0 / 128.0, 44.0 / 128.0, (x - edge) / max(center_left - edge, 0.00001));
	}
	if (x < center_right) {
		return mix(44.0 / 128.0, 84.0 / 128.0, (x - center_left) / (2.0 * center_half));
	}
	if (x < 1.0 - edge) {
		return mix(84.0 / 128.0, 88.0 / 128.0, (x - center_right) / max(1.0 - edge - center_right, 0.00001));
	}
	return mix(88.0 / 128.0, 1.0, (x - (1.0 - edge)) / edge);
}

void fragment() {
	vec4 base = COLOR;
	if (royal_surface && aspect > 1.0) {
		base = texture(TEXTURE, vec2(royal_u(UV.x), UV.y)) * vertex_tint;
	}
	float top = 1.0 - smoothstep(0.12, 0.40, UV.y);
	float spread = 1.0 - smoothstep(0.08, 0.49, abs(UV.x - 0.5));
	float interior = smoothstep(0.14, 0.29, UV.y) * (1.0 - smoothstep(0.70, 0.94, UV.y));
	// Darken only the inactive tab face, retaining its gold frame.
	float tab_shade = inactive_tab ? mix(1.0, 0.72, interior) : 1.0;
	vec3 face = base.rgb;
	if (royal_detail > 0.0) {
		// Sample only the original jade interior, excluding border and ornaments.
		vec3 marble = texture(royal_marble, mix(vec2(0.095, 0.31), vec2(0.905, 0.73), UV)).rgb;
		float veins = smoothstep(0.14, 0.54, marble.g) * smoothstep(0.04, 0.20, marble.g - marble.r);
		float edge_fade = smoothstep(0.06, 0.14, UV.x) * (1.0 - smoothstep(0.86, 0.94, UV.x));
		float face_fade = smoothstep(0.14, 0.24, UV.y) * (1.0 - smoothstep(0.76, 0.86, UV.y));
		face = mix(face, marble * vertex_tint.rgb, veins * edge_fade * face_fade * royal_detail);
	}
	vec3 rgb = face * tab_shade * (1.0 - pressed_amount * 0.14);
	rgb += vec3(0.34, 0.23, 0.07) * top * spread * strength;
	rgb += vec3(0.015, 0.14, 0.075) * interior * hover_amount;
	vec2 offset = (UV - ripple_origin) * vec2(aspect, 1.0);
	float radius = mix(0.09, 0.92, ripple_progress);
	float radial = (1.0 - smoothstep(0.0, radius, length(offset))) * (1.0 - ripple_progress);
	rgb += vec3(0.20, 0.28, 0.11) * radial;
	float sweep_x = mix(-0.20, 1.20, sweep_progress);
	float sweep = (1.0 - smoothstep(0.0, 0.095, abs(UV.x - sweep_x + (UV.y - 0.5) * 0.10)));
	float envelope = sin(sweep_progress * 3.14159265);
	rgb += vec3(0.23, 0.19, 0.08) * sweep * envelope * sweep_amount;
	COLOR = vec4(rgb, base.a);
}
