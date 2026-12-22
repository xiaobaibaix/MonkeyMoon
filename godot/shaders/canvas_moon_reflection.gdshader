// canvas_moon_reflection.gdshader
// Author: engine-programmer (story-011)
// Purpose: presentation-only wave displacement for a reflection-type moon
//          (TR-scene-level-020, ADR-0007). The node sits exactly on the
//          judgement circle; every visual offset (sink below the water line
//          and the ripple) is produced here in the vertex stage. No level
//          data, position or judgement circle is ever changed by this shader.
// Target: Godot 4.7 Compatibility renderer (gl_compatibility), 2D canvas_item.
// Budget: one texture sample, no loops, no extra render pass; vertex stage is
//         O(1) per vertex (a single Sprite2D quad).

shader_type canvas_item;
render_mode unshaded;

group_uniforms reflection;
// Screen-space offset below the judgement circle: 0.05 cells = 5 px at 1 cell
// = 100 px (GDD SL6: reflection-type moon is 0.05 cells under the water line).
uniform float sink_px : hint_range(0.0, 20.0, 0.5) = 5.0;
// Screen-space ripple amplitude and wavelength of the horizontal wave.
uniform float wave_amplitude_px : hint_range(0.0, 20.0, 0.5) = 4.0;
uniform float wave_length_px : hint_range(10.0, 400.0, 1.0) = 120.0;
uniform float wave_speed : hint_range(0.0, 10.0, 0.1) = 1.8;
// How much of the vertical wave leaks into the horizontal axis (0..1).
uniform float ripple_ratio : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float opacity : hint_range(0.0, 1.0, 0.01) = 0.62;
uniform vec4 tint : source_color = vec4(0.78, 0.88, 1.0, 1.0);

void vertex() {
	// The Sprite2D is scaled so its disc matches moon_radius. Shader offsets
	// are authored in screen pixels, so undo the model scale per axis.
	float model_scale = max(length(MODEL_MATRIX[0].xy), 0.0001);
	// Vertex position relative to the sprite centre, in texture pixels.
	vec2 local_px = (UV - vec2(0.5)) / TEXTURE_PIXEL_SIZE;
	float phase = local_px.x / wave_length_px * TAU + TIME * wave_speed;
	float sink_local = sink_px / model_scale;
	float amplitude_local = wave_amplitude_px / model_scale;
	// Vertical sink + travelling sine ripple; a small horizontal wobble keeps
	// the reflection from looking like a rigid stamp.
	VERTEX.y += sink_local + sin(phase) * amplitude_local;
	VERTEX.x += cos(phase * 0.7 + local_px.y * 0.05) * amplitude_local * ripple_ratio;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float caustic = 0.5 + 0.5 * sin(UV.x * 24.0 + TIME * wave_speed * 1.3);
	vec3 rgb = mix(tex.rgb, tint.rgb, 0.35 + 0.15 * caustic);
	COLOR = vec4(rgb, tex.a * opacity);
}
