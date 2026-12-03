shader_type canvas_item;
// Pixel Art filter strictly for character portraits in HUD & Cutscene Dialog.
// Leaves all HUD text, bars, and dialog typography 100% crisp HD.

uniform int mode = 1; // 0 = Hi-Res Off (Cheat), 1 = Fine Pixels, 2 = Retro Pixels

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
		COLOR = texture(TEXTURE, UV);
	} else {
		// Snap UV inside the AtlasTexture's portrait region
		vec2 tex_sz = vec2(textureSize(TEXTURE, 0));
		float step_px = (mode == 1) ? 2.5 : 4.2;
		vec2 cell = floor((UV * tex_sz) / step_px);
		vec2 snapped_uv = ((cell + vec2(0.5)) * step_px) / tex_sz;

		vec4 c = texture(TEXTURE, snapped_uv);
		if (c.a <= 0.01) {
			COLOR = vec4(0.0);
		} else {
			float levels = (mode == 1) ? 32.0 : 20.0;
			float dither_amt = (mode == 1) ? 0.42 : 0.62;
			float d = bayer4(cell) * (dither_amt / levels);
			vec3 rgb = floor(clamp(c.rgb + vec3(d), 0.0, 1.0) * levels + 0.5) / levels;
			COLOR = vec4(rgb, c.a);
		}
	}
}
