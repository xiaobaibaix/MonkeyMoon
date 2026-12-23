shader_type canvas_item;
render_mode blend_mix;

// MonkeyMoon · 猴子块毛绒外观原型（throwaway，作者：DSGS lead）
// UV 是“静止坐标”（每格中心 = cells × 80），顶点来自 piece.gd 的变形桁架。
// 在静止坐标里用 SDF 画整块的外轮廓（整块是一个多边形，不再逐格拼；多边形由
// piece.gd 把静止轮廓内收 bevel 像素后喂进来，这里再鼓回去 → 凸角磨圆、不向外扩）
// → 噪声啃出绒毛边 → 法线打光。
// UV 永远绑在静止位置，所以块被重力拉变形时，花纹不会“游泳”。
// 目标管线：Compatibility（GL/Metal）2D canvas；无纹理采样（只有程序噪声）。

group_uniforms colors;
uniform vec4 base_color : source_color = vec4(1.0, 0.62, 0.5, 1.0);
uniform vec4 shade_color : source_color = vec4(0.45, 0.24, 0.38, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform float heat = 0.0;
uniform float seed = 0.0;
// 块的刚体旋转（弧度）：canvas_item 拿不到 MODEL_MATRIX，由 piece.gd 每步喂进来，
// 让光照方向固定在屏幕空间（不会跟着块一起转）。
uniform float piece_rot = 0.0;

group_uniforms shape;
// 整块“内收 bevel 像素”后的静止轮廓多边形（piece.gd 用 Geometry2D.offset_polygon 算好，
// 最多 36 个点，X 块是 32 个）。没用到的点补 (0,0)，由 poly_count 截断。
uniform vec2 poly[36];
uniform int poly_count = 0;
// 软枕边的厚度：轮廓向里倒角这么多像素。SDF 减掉它 → 凸角磨圆，但整体不向外扩。
uniform float bevel = 18.0;
uniform float fuzz = 9.0;
// 整块的中心（静止坐标）：毛向从中心向外梳，不再一格一个中心。
uniform vec2 center = vec2(0.0);
// 整块最远角到中心的距离（静止坐标）：给整块的“鼓包”法线做归一化。
uniform float radius = 100.0;

group_uniforms;
const vec2 LIGHT_DIR = vec2(-0.45, -0.89);

// —— 外观调参（F2 面板实时拖；默认值 = v10 调好的值）——
group_uniforms tune;
uniform float strand_freq = 1.0;   // 毛丝密度倍率
uniform float tuft_freq = 1.0;     // 大绒团频率倍率
uniform float grain_amt = 0.09;    // 绒面颗粒
uniform float fur_amt = 1.0;       // 毛向刷纹强度倍率
uniform float dome_amt = 0.55;     // 整块鼓包法线强度
uniform float rim_amt = 0.16;      // 边缘高光
uniform float spec_amt = 0.06;     // 柔光
uniform float shell_offset = 2.6;  // 毛壳视差错位（px/层）
uniform float shell_growth = 0.70; // 毛壳噪声幅度增长
uniform float shell_alpha = 0.62;  // 毛壳浓度
uniform int shell_count = 2;       // 毛壳层数


float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		a *= 0.5;
	}
	return s;
}

// 任意简单多边形（可以凹）的带符号距离：内部为负。
float sd_polygon(vec2 p) {
	float d = dot(p - poly[0], p - poly[0]);
	float s = 1.0;
	for (int i = 0; i < 36; i++) {
		if (i >= poly_count) { break; }
		int j = i - 1;
		if (j < 0) { j = poly_count - 1; }
		vec2 a = poly[i];
		vec2 b = poly[j];
		vec2 e = b - a;
		vec2 w = p - a;
		vec2 bv = w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
		d = min(d, dot(bv, bv));
		bvec3 c = bvec3(p.y >= a.y, p.y < b.y, e.x * w.y > e.y * w.x);
		if (all(c) || all(not(c))) { s = -s; }
	}
	return s * sqrt(d);
}

float shape_sdf(vec2 p) {
	return sd_polygon(p) - bevel;
}

void fragment() {
	vec2 p = UV;
	float d = shape_sdf(p);

	// 静止坐标里的 SDF 梯度 → 外法线
	float e = 0.8;
	vec2 grad = vec2(
		shape_sdf(p + vec2(e, 0.0)) - shape_sdf(p - vec2(e, 0.0)),
		shape_sdf(p + vec2(0.0, e)) - shape_sdf(p - vec2(0.0, e)));
	grad = normalize(grad + vec2(1e-5, 1e-5));

	// 绒毛边：从整块中心向外梳的毛丝噪声（横向高频、径向低频），再叠一层大绒团。
	// 用极坐标（弧长 × 半径）而不是 SDF 梯度：梯度在格间脊线上会翻向，
	// 用它会露出一条条“格线”；极坐标整块连续。
	vec2 v = p - center;
	float rr = length(v) + 0.5;
	float ang = atan(v.y, v.x);
	float across = ang * rr * 0.22;
	float along = rr;
	float strand = fbm(vec2(across * 0.46 * strand_freq + seed * 3.1, along * 0.18 * strand_freq + seed));
	float tuft = fbm(vec2(across * 0.13 * tuft_freq + seed * 7.3, along * 0.10 * tuft_freq + 5.0));
	float ragged = fuzz * ((strand - 0.5) * 1.5 + (tuft - 0.5) * 0.9);
	float edge = d + ragged;

	float aa = max(fwidth(edge) * 0.75, 0.55);
	float alpha = 1.0 - smoothstep(-aa, aa, edge);

	// 软枕的立体法线：整块中间朝上，越靠外轮廓越朝外；往里 bevel 像素后 t = 0（平顶）
	float t = clamp(1.0 + d / bevel, 0.0, 1.0);
	float cr = cos(piece_rot);
	float sr = sin(piece_rot);
	vec2 gs = vec2(grad.x * cr - grad.y * sr, grad.x * sr + grad.y * cr);
	gs = normalize(gs + vec2(1e-5, 1e-5));
	// 整块像一个鼓起来的软包：从中心向外微微拱起（局部法线），边沿再靠 SDF 倒角收边
	vec2 dir = normalize(v + vec2(1e-5, 1e-5));
	vec2 ds = vec2(dir.x * cr - dir.y * sr, dir.x * sr + dir.y * cr);
	float dome = clamp(rr / radius, 0.0, 1.0);
	vec3 n = normalize(vec3(gs * t * 1.15 + ds * dome * dome_amt, 1.0 - t * 0.82));
	vec3 L = normalize(vec3(LIGHT_DIR, 0.62));
	float ndl = dot(n, L);
	float wrap = clamp(ndl * 0.5 + 0.5, 0.0, 1.0);

	vec3 col = mix(shade_color.rgb, base_color.rgb, smoothstep(0.10, 0.82, wrap));
	col = mix(col, rim_color.rgb, smoothstep(0.70, 1.0, wrap) * 0.30);

	// 绒面细颗粒
	float grain = vnoise(p * 0.62 + seed * 11.0) - 0.5;
	col *= 1.0 + grain * grain_amt;
	// 顺着“从中心往外”的毛向刷一层短绒：横向高频、径向低频，像梳过的毛
	float fur_a = vnoise(vec2(across * 0.85 + seed * 5.0, along * 0.22));
	float fur_b = vnoise(vec2(across * 0.30 + seed * 13.0, along * 0.16 + 3.0));
	col *= mix(1.0, 0.90 + fur_a * 0.13 + fur_b * 0.10, fur_amt);

	// 受力过热 → 泛红
	col = mix(col, vec3(1.0, 0.30, 0.22), clamp(heat, 0.0, 1.0) * 0.42);

	// 边缘亮边（毛尖受光）
	float rim = smoothstep(0.55, 1.0, t) * clamp(dot(gs, LIGHT_DIR) * 0.5 + 0.5, 0.0, 1.0);
	col += rim_color.rgb * rim * rim_amt;

	// 毛绒是哑光的：只留一点很宽的柔光，不要像果冻/塑料那样一颗颗亮斑
	vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
	float spec = pow(max(dot(n, H), 0.0), 9.0) * spec_amt;

	vec3 body_col = col + spec;

	// —— 多层毛壳（“多层视差偏移”思路的 2D 实现）——
	// 身体后面再垫 2 层更稀的毛边：每层把形状 SDF 沿光方向错开一点（视差），
	// 噪声幅度更大、颜色更亮、透明度更低。从最外层往内层 over 合成，
	// 轮廓外就有一圈有厚度的毛尖，而不是一条硬边。
	vec3 out_c = vec3(0.0);
	float out_a = 0.0;
	for (int k = 2; k >= 1; k--) {
		if (k > shell_count) { continue; }
		float kk = float(k);
		vec2 off = LIGHT_DIR * kk * shell_offset;
		float dk = shape_sdf(p - off);
		float sk = fbm(vec2(across * 0.46 * strand_freq + seed * 3.1 + kk * 5.3, along * 0.18 * strand_freq + seed + kk * 3.7));
		float tk = fbm(vec2(across * 0.13 * tuft_freq + seed * 7.3 + kk * 2.1, along * 0.10 * tuft_freq + 5.0 + kk * 1.9));
		float raggk = fuzz * (1.0 + shell_growth * kk) * ((sk - 0.5) * 1.5 + (tk - 0.5) * 0.9);
		float ak = (1.0 - smoothstep(-aa, aa, dk + raggk)) * shell_alpha * (1.0 - 0.32 * kk);
		vec3 ck = mix(body_col, rim_color.rgb, 0.30 + 0.12 * kk);
		out_c = ck * ak + out_c * (1.0 - ak);
		out_a = ak + out_a * (1.0 - ak);
	}
	out_c = body_col * alpha + out_c * (1.0 - alpha);
	out_a = alpha + out_a * (1.0 - alpha);
	COLOR = vec4(out_c / max(out_a, 1e-4), out_a * base_color.a);
}
