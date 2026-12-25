shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always;


uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec3 light_world_pos = vec3(0.0, 6.0, 0.0);
uniform vec3 ambient_floor : source_color = vec3(0.09, 0.11, 0.16);

varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 tex_color = texture(albedo_tex, UV).rgb;
	vec3 n = normalize(world_normal);
	vec3 light_dir = normalize(light_world_pos - world_pos);
	float ndotl = max(dot(n, light_dir), 0.0);
	vec3 shade = mix(ambient_floor, vec3(1.0), ndotl);
	ALBEDO = tex_color * tint.rgb * shade;
}
