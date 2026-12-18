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

void fragment() {
	vec4 base = COLOR;
	float top = 1.0 - smoothstep(0.12, 0.40, UV.y);
	float spread = 1.0 - smoothstep(0.08, 0.49, abs(UV.x - 0.5));
	float interior = smoothstep(0.14, 0.29, UV.y) * (1.0 - smoothstep(0.70, 0.94, UV.y));
	vec3 rgb = base.rgb * (1.0 - pressed_amount * 0.14);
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
