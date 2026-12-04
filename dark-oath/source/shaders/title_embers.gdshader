shader_type canvas_item;
render_mode unshaded;
float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
void fragment() {
	vec2 resolution = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = floor(UV * resolution / 3.0) * 3.0;
	vec3 fire = vec3(0.0);
	float alpha = 0.0;
	for (int i = 0; i < 48; i++) {
		float seed = float(i);
		float age = fract(TIME / 8.0 + hash(seed + 2.0));
		float x = hash(seed + 5.0) * resolution.x + sin(age * 11.0 + seed) * 15.0;
		float y = resolution.y - age * (70.0 + hash(seed + 9.0) * 140.0);
		float size = 2.0 + hash(seed + 12.0) * 3.0;
		float spark = step(abs(p.x - x), size) * step(abs(p.y - y), size);
		float fade = sin(age * 3.14159) * (1.0 - age);
		fire += vec3(1.0, 0.25 + hash(seed) * 0.5, 0.04) * spark;
		alpha = max(alpha, spark * fade);
	}
	COLOR = vec4(fire, alpha);
}
