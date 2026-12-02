shader_type canvas_item;

// Atlas is 4 columns by 5 rows. INSTANCE_CUSTOM: r=column, g=row, b=flip, a=visible.
varying flat vec4 custom_data;
varying vec4 tint;

void vertex() {
	custom_data = INSTANCE_CUSTOM;
	tint = COLOR;
}

void fragment() {
	if (custom_data.a < 0.5) {
		discard;
	}
	vec2 cell = vec2(1.0 / 4.0, 1.0 / 5.0);
	float col = clamp(custom_data.r, 0.0, 3.0);
	float row = clamp(custom_data.g, 0.0, 4.0);
	vec2 uv = UV;
	if (custom_data.b > 0.5) {
		uv.x = 1.0 - uv.x;
	}
	uv = vec2(col, row) * cell + uv * cell;
	vec4 tex = texture(TEXTURE, uv);
	if (tex.a < 0.08) {
		discard;
	}
	COLOR = tex * tint;
}
