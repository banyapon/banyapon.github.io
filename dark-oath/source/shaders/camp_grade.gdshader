shader_type canvas_item;
render_mode blend_mix, unshaded;

// Camp screen grade: warm vignette and fine grain over the existing camp UI.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;
	col = mix(col, col * vec3(1.08, 0.9, 0.72) + vec3(0.03, 0.015, 0.0), 0.55);
	float grain = fract(sin(dot(SCREEN_UV * vec2(1280.0, 720.0), vec2(12.9898, 78.233)) + TIME * 13.0) * 43758.5453);
	col += (grain - 0.5) * 0.045;
	vec2 vg = UV * 2.0 - 1.0;
	col *= 1.0 - dot(vg, vg) * 0.28;
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
