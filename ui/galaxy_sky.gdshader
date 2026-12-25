shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, blend_add;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.85, 0.88, 1.0, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.3;

void fragment() {
	ALBEDO = texture(tex, UV).rgb * tint.rgb * opacity;
	ALPHA = 1.0;
}
