shader_type spatial;
// 湖岸沙滩：UV 圆外 discard（椭圆环），里面是带噪声的沙色
render_mode cull_disabled;

uniform vec3 sand_color : source_color = vec3(0.84, 0.76, 0.57);
uniform vec3 sand_dark : source_color = vec3(0.66, 0.58, 0.40);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	if (length(d) > 1.0) {
		discard;
	}
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = noise2(wp.xz * 2.3);
	float n2 = noise2(wp.xz * 7.0 + 3.0);
	ALBEDO = mix(sand_dark, sand_color, clamp(n * 0.7 + n2 * 0.3, 0.0, 1.0));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
