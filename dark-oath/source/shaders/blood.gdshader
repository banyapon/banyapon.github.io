shader_type canvas_item;
// Retain the supplied red splatter, excluding its pale matte at the edges.
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float saturation = (pixel.r - max(pixel.g, pixel.b)) / max(pixel.r, 0.001);
	COLOR.a *= smoothstep(0.55, 0.86, saturation);
}
