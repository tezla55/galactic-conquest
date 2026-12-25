shader_type canvas_item;

uniform sampler2D group_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float open : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 base = textureLod(group_texture, SCREEN_UV, 0.0);
	float dist = abs(UV.y - 0.5) * 2.0;
	float vis = step(dist, open) * step(0.001, open);
	float running = step(0.001, open) * step(open, 0.995);
	float edge = smoothstep(0.07, 0.0, abs(dist - open)) * running;
	vec3 glow = vec3(0.8, 0.88, 1.0);
	float seed = step(open, 0.05) * step(0.001, open);
	float lit = max(edge * 0.85, seed);
	COLOR = vec4(mix(base.rgb, glow, lit), max(base.a * vis, lit * max(base.a, 0.0)));
}
