shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float brightness = max(tex.r, max(tex.g, tex.b));
	// Smooth black-key mask preserves glowing edges without a black rectangle.
	COLOR *= vec4(tex.rgb, tex.a * smoothstep(0.025, 0.22, brightness));
}
