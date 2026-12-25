shader_type canvas_item;


uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform bool use_luminance_mask = false;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float mask = tex.a;
	if (use_luminance_mask) {
		float luminance = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		mask *= (1.0 - luminance);
	}
	COLOR = vec4(tint.rgb, tint.a * mask * opacity);
}
