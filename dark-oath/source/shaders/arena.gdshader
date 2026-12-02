shader_type canvas_item;

// Dark-fantasy belt-scroller arena. UV.y below the horizon is a perspective grid floor.
void fragment() {
	vec2 uv = UV;
	float horizon = 0.40;
	vec3 col = vec3(0.012, 0.01, 0.02);

	if (uv.y < horizon) {
		float t = clamp(uv.y / horizon, 0.0, 1.0);
		vec3 zenith = vec3(0.012, 0.012, 0.03);
		vec3 dusk = vec3(0.16, 0.07, 0.10);
		col = mix(zenith, dusk, pow(t, 1.35));

		// Moon.
		vec2 m = uv - vec2(0.80, 0.15);
		float moon = smoothstep(0.048, 0.030, length(m));
		float bite = smoothstep(0.040, 0.026, length(m - vec2(0.02, 0.008)));
		col += vec3(0.62, 0.70, 0.85) * moon * (1.0 - bite) * 0.95;

		// Stars.
		vec2 cell = floor(uv * vec2(220.0, 110.0));
		float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		float star = step(0.992, h) * (1.0 - t);
		col += vec3(0.75, 0.8, 1.0) * star;

		// Ruined wall and merlons just under the moon.
		float merlon = step(0.5, fract(uv.x * 16.0));
		float wall_top = horizon - 0.055 - merlon * 0.028;
		if (uv.y > wall_top) {
			vec3 stone = vec3(0.07, 0.055, 0.075);
			float mortar = step(0.92, fract(uv.x * 48.0));
			stone += vec3(0.03) * (1.0 - mortar);
			col = mix(col, stone, 0.92);
		}
		// Braziers along the wall.
		for (int i = 0; i < 4; i++) {
			float bx = 0.18 + float(i) * 0.22;
			vec2 bp = uv - vec2(bx, horizon - 0.02);
			float glow = exp(-dot(bp * vec2(18.0, 40.0), bp * vec2(18.0, 40.0)));
			col += vec3(0.55, 0.16, 0.05) * glow * (0.65 + 0.35 * sin(TIME * 3.0 + float(i)));
		}
	} else {
		float fz = clamp((uv.y - horizon) / (1.0 - horizon), 0.0, 1.0);
		float depth = pow(fz, 0.72);
		vec3 far_stone = vec3(0.055, 0.045, 0.065);
		vec3 near_stone = vec3(0.145, 0.115, 0.125);
		col = mix(far_stone, near_stone, depth);

		// Perspective grid. Columns tighten toward the horizon; rows compress with depth.
		float cols = mix(28.0, 8.0, depth);
		float gx = fract(uv.x * cols);
		float row = pow(fz, 0.55) * 18.0;
		float gy = fract(row);
		float vx = 1.0 - smoothstep(0.0, 0.045, gx) * smoothstep(0.0, 0.045, 1.0 - gx);
		float hy = 1.0 - smoothstep(0.0, 0.07, gy) * smoothstep(0.0, 0.07, 1.0 - gy);
		float grid = max(vx, hy * 0.85);
		vec3 grid_col = vec3(0.28, 0.30, 0.42);
		col = mix(col, grid_col, grid * (0.18 + depth * 0.55));

		// Faint center aisle.
		float aisle = exp(-pow((uv.x - 0.5) * 3.4, 2.0));
		col += vec3(0.10, 0.07, 0.14) * aisle * depth * 0.55;

		// Occasional ember cracks.
		float crack = step(0.988, fract(sin(floor(uv.x * 36.0) + floor(row) * 17.0) * 99.1));
		col += vec3(0.65, 0.18, 0.05) * crack * depth * 0.55;

		// Fog into the wall.
		col = mix(vec3(0.10, 0.05, 0.08), col, smoothstep(0.0, 0.22, fz));
	}

	// Vignette.
	vec2 vg = uv * 2.0 - 1.0;
	col *= 1.0 - dot(vg, vg) * 0.32;
	col = max(col, vec3(0.0));
	COLOR = vec4(col, 1.0);
}
