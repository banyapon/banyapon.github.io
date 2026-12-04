shader_type canvas_item;

// Fine pixelation for the title logo only.
uniform float columns = 960.0;

void fragment() {
	vec2 grid = vec2(columns, columns * 0.42);
	vec2 uv = (floor(UV * grid) + vec2(0.5)) / grid;
	COLOR = texture(TEXTURE, uv);
}
