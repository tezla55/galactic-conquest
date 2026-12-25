shader_type canvas_item;


uniform vec4 glow_color : source_color = vec4(0.55, 0.78, 1.0, 1.0);
uniform float inner_edge : hint_range(0.0, 0.99) = 0.8625;
uniform float max_opacity : hint_range(0.0, 1.0) = 0.4;
uniform float dark_side_min : hint_range(0.0, 1.0) = 0.22;
uniform vec2 light_dir = vec2(0.0, 1.0);
uniform float angular_falloff : hint_range(0.2, 6.0) = 1.1;

const int MAX_OCCLUDERS = 4;
uniform int occluder_count = 0;
uniform vec2 occ_a[MAX_OCCLUDERS];
uniform vec2 occ_b[MAX_OCCLUDERS];
uniform float occ_r[MAX_OCCLUDERS];

float capsule_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	if (r > 1.0) {
		discard;
	}
	float radial = smoothstep(inner_edge, 1.0, r);
	float ang = dot(normalize(uv + vec2(1e-4)), light_dir);
	float lit = pow(clamp(ang, 0.0, 1.0), angular_falloff);
	float side = mix(dark_side_min, 1.0, lit);
	float visible = 1.0;
	for (int i = 0; i < MAX_OCCLUDERS; i++) {
		if (i >= occluder_count) { break; }
		float d = capsule_dist(uv, occ_a[i], occ_b[i]) - occ_r[i];
		visible = min(visible, smoothstep(0.0, 0.06, d));
	}
	COLOR = vec4(glow_color.rgb, glow_color.a * radial * side * max_opacity * visible);
}
