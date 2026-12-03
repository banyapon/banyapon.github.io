shader_type canvas_item;
// High-detail Pixel Art post-processing filter (Fine HD Pixel / Retro 16-bit Pixel)
// Preserves Dark Oath's dark-inked gothic silhouettes with crisp grid snapping and subtle Bayer 4x4 dithering.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform int mode = 0; // 0 = Off, 1 = Fine Pixel Art (540x304), 2 = Retro Pixel Art (360x202)

float bayer4(vec2 p) {
	ivec2 ip = ivec2(mod(p, 4.0));
	int idx = ip.y * 4 + ip.x;
	const float m[16] = float[16](
		 0.0,  8.0,  2.0, 10.0,
		12.0,  4.0, 14.0,  6.0,
		 3.0, 11.0,  1.0,  9.0,
		15.0,  7.0, 13.0,  5.0
	);
	return (m[idx] / 16.0) - 0.5;
}

void fragment() {
	if (mode == 0) {
		COLOR = texture(screen_tex, SCREEN_UV);
	} else {
		// Virtual pixel resolution: Fine HD Pixel Art vs Classic 16-bit Retro
		vec2 grid = (mode == 1) ? vec2(540.0, 304.0) : vec2(360.0, 202.0);
		vec2 cell = floor(SCREEN_UV * grid);
		vec2 snapped_uv = (cell + vec2(0.5)) / grid;

		vec3 col = texture(screen_tex, snapped_uv).rgb;

		// Edge-gated crispness: sharpens dark-ink silhouettes without causing ground texture shimmer
		vec2 px = 1.0 / grid;
		vec3 c_l = texture(screen_tex, snapped_uv - vec2(px.x, 0.0)).rgb;
		vec3 c_r = texture(screen_tex, snapped_uv + vec2(px.x, 0.0)).rgb;
		vec3 c_u = texture(screen_tex, snapped_uv - vec2(0.0, px.y)).rgb;
		vec3 c_d = texture(screen_tex, snapped_uv + vec2(0.0, px.y)).rgb;
		vec3 avg = (c_l + c_r + c_u + c_d) * 0.25;
		vec3 diff = col - avg;
		float edge_strength = smoothstep(0.08, 0.22, length(diff));
		float sharpen = ((mode == 1) ? 0.22 : 0.16) * edge_strength;
		col = clamp(col + diff * sharpen, 0.0, 1.0);

		// Ordered Bayer 4x4 dithering + Gothic color quantization
		float levels = (mode == 1) ? 32.0 : 20.0;
		float dither_amt = (mode == 1) ? 0.42 : 0.62;
		float d = bayer4(cell) * (dither_amt / levels);
		col = floor(clamp(col + vec3(d), 0.0, 1.0) * levels + 0.5) / levels;

		COLOR = vec4(col, 1.0);
	}
}
