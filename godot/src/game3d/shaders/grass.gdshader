shader_type spatial;
// 草地地面：世界坐标 fbm 噪声做深浅草色变化（平铺的大平面不至于一片死绿）
render_mode cull_back, diffuse_lambert;

uniform vec3 color_a : source_color = vec3(0.42, 0.60, 0.31);
uniform vec3 color_b : source_color = vec3(0.31, 0.48, 0.25);
uniform vec3 color_c : source_color = vec3(0.52, 0.66, 0.34);
uniform float noise_scale = 0.22;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise2(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz * noise_scale;
	float n = fbm(p);
	float n2 = fbm(p * 3.1 + 17.0);
	vec3 c = mix(color_b, color_a, smoothstep(0.25, 0.75, n));
	c = mix(c, color_c, smoothstep(0.55, 0.9, n2) * 0.35);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
