shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float alpha_mult : hint_range(0.0, 1.0) = 1.0;
uniform float blur_lod : hint_range(0.0, 8.0) = 0.0;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform vec2 uv_offset = vec2(0.0, 0.0);
uniform float emission_energy : hint_range(0.0, 1.0) = 0.08;

void fragment() {
	vec2 uv = UV * uv_scale + uv_offset;
	vec4 c = textureLod(tex, uv, blur_lod);
	ALBEDO = c.rgb * tint.rgb;
	ALPHA = c.a * tint.a * alpha_mult;
	EMISSION = c.rgb * tint.rgb * emission_energy;
}
