shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.80, 0.83, 1.0, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.3;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float edge_start : hint_range(0.0, 1.0) = 0.55;
uniform float core_end : hint_range(0.0, 0.5) = 0.20;

void fragment() {
	vec4 c = texture(tex, UV);
	float r = length(UV - vec2(0.5)) * 2.0;
	float rim = edge_start >= 0.999 ? 1.0 : 1.0 - smoothstep(edge_start, 1.0, r);
	float core = core_end <= 0.001 ? 1.0 : smoothstep(0.0, core_end, r);
	ALBEDO = c.rgb * tint.rgb * opacity * fade * rim * core;
	ALPHA = 1.0;
}
