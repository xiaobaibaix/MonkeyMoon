shader_type spatial;
// 湖面：椭圆内绘制，深浅水色 + 流动噪声亮纹 + 岸边白沫圈
render_mode cull_disabled, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.07, 0.27, 0.42);
uniform vec3 shallow_color : source_color = vec3(0.24, 0.56, 0.62);
uniform vec3 foam_color : source_color = vec3(0.88, 0.95, 0.96);
uniform float wave_scale = 0.55;
uniform float wave_speed = 0.25;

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
	vec2 d = (UV - 0.5) * 2.0;
	float r = length(d);
	if (r > 1.0) {
		discard;
	}
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	float n1 = fbm(wp.xz * wave_scale + vec2(t, t * 0.5));
	float n2 = fbm(wp.xz * wave_scale * 2.1 + vec2(-t * 0.7, t * 0.3) + 13.0);
	float n = n1 * 0.6 + n2 * 0.4;
	vec3 col = mix(shallow_color, deep_color, smoothstep(0.1, 0.95, r));
	col = mix(col, shallow_color * 1.2, n * 0.45);
	float glint = smoothstep(0.60, 0.78, n) * 0.40;
	col = mix(col, foam_color, glint);
	float rim = smoothstep(0.90, 0.985, r);
	col = mix(col, foam_color, rim * 0.55);
	ALBEDO = col;
	ROUGHNESS = 0.07;
	SPECULAR = 0.65;
	METALLIC = 0.0;
}
