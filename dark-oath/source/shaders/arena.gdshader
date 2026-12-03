shader_type canvas_item;

// Gothic multi-layer Parallax Sky + World-locked Seamless Tiling Dirt Road.
uniform sampler2D sky_tex : source_color, filter_linear, repeat_enable;
uniform sampler2D moon_tex : source_color, filter_linear;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float cam_x = 640.0;
uniform vec2 view_size = vec2(1280.0, 720.0);
uniform float stage_len = 4600.0;
uniform float cloister = 0.0;
uniform float foundry = 0.0;
uniform float spire = 0.0;
uniform float mint = 0.0;
uniform float village = 0.0;
uniform float pixel_snap = 0.0;

void fragment() {
	vec2 uv = UV;
	float horizon = 0.415;
	vec3 col = vec3(0.03, 0.025, 0.045);

	if (uv.y < horizon) {
		float sky_v = clamp(uv.y / horizon, 0.0, 1.0);

		// Layer 1: Far Gothic storm clouds (slow parallax + subtle wind drift)
		float cloud_u = fract((uv.x * view_size.x + cam_x * 0.09 + TIME * 5.0) / 1280.0);
		vec3 far_clouds = texture(sky_tex, vec2(cloud_u, sky_v * 0.68)).rgb;

		// Layer 2: Single veiled Gothic moon (ultra-slow parallax across the entire stage)
		float moon_cx = 0.74 - (cam_x / max(stage_len, 1.0)) * 0.18;
		vec2 moon_uv = (vec2(uv.x, sky_v) - vec2(moon_cx, 0.30)) / vec2(0.15, 0.46) + vec2(0.5);
		vec4 moon_s = vec4(0.0);
		if (moon_uv.x > 0.0 && moon_uv.x < 1.0 && moon_uv.y > 0.0 && moon_uv.y < 1.0) {
			moon_s = texture(moon_tex, moon_uv);
		}
		col = mix(far_clouds, moon_s.rgb, moon_s.a * 0.92);

		// Layer 3: Mid-far Gothic cathedral spires & jagged ridges (faster parallax = 0.24)
		if (sky_v > 0.38) {
			float spire_u = fract((uv.x * view_size.x + cam_x * 0.24) / 1280.0);
			float spire_v = mix(0.50, 0.99, clamp((sky_v - 0.38) / 0.62, 0.0, 1.0));
			vec3 spire_sample = texture(sky_tex, vec2(spire_u, spire_v)).rgb;
			float blend = smoothstep(0.38, 0.66, sky_v);
			col = mix(col, spire_sample, blend);
		}

		// Cohesive Gothic crimson-indigo grading & horizon mist
		col *= vec3(0.94, 0.90, 1.02);
		vec3 mist_col = vec3(0.11, 0.085, 0.13);
		col = mix(col, mist_col, smoothstep(0.76, 1.0, sky_v) * 0.68);
	} else {
		float fz = clamp((uv.y - horizon) / (1.0 - horizon), 0.0, 1.0);
		float world_x = cam_x - view_size.x * 0.5 + uv.x * view_size.x;
		float ground_y = (uv.y - horizon) * view_size.y;
		// World-space pixel-grid lock eliminates sub-pixel blur/sharp shimmering under Pixel Art filter
		if (pixel_snap > 0.01) {
			world_x = (floor(world_x / pixel_snap) + 0.5) * pixel_snap;
			ground_y = (floor(ground_y / pixel_snap) + 0.5) * pixel_snap;
		}

		// World-locked 2D seamless dirt road texture (zero sliding under feet!)
		vec2 tile_uv = vec2(world_x / 360.0, ground_y / 290.0);
		vec3 dirt = texture(dirt_tex, tile_uv).rgb;
		// Subtle secondary macro-variation to break up long-stage repetition naturally
		vec3 macro = texture(dirt_tex, tile_uv * 0.27 + vec2(0.37, 0.61)).rgb;
		dirt = mix(dirt, dirt * (0.78 + macro * 1.15), 0.35);

		// Worn central road path vs darker mossy forest verges at top & bottom
		float road_band = smoothstep(0.04, 0.24, fz) * (1.0 - smoothstep(0.78, 0.98, fz));
		vec3 verge_tint = vec3(0.58, 0.56, 0.64);
		vec3 road_tint = vec3(1.06, 0.98, 0.94);
		col = dirt * mix(verge_tint, road_tint, road_band);

		// Cold Gothic moonlight cast from above + horizon treeline fog
		col += vec3(0.025, 0.028, 0.045) * road_band;
		vec3 treeline_fog = vec3(0.09, 0.07, 0.11);
		col = mix(treeline_fog, col, smoothstep(0.0, 0.15, fz));
	}

	// Stage 2: drowned cloister — black-green water and violet mist.
	if (cloister > 0.01) {
		vec3 drowned = col * vec3(0.42, 0.78, 0.62) + vec3(0.015, 0.035, 0.03);
		col = mix(col, drowned, cloister * 0.78);
		if (uv.y > horizon) {
			float ripple = sin((uv.x * view_size.x + cam_x) * 0.035 + TIME * 1.3) * 0.5 + 0.5;
			col += vec3(0.04, 0.10, 0.09) * ripple * cloister * 0.16;
		} else {
			col += vec3(0.05, 0.02, 0.08) * cloister * 0.25;
		}
	}

	// Stage 6: bellfoundry — amber fire under a soot sky.
	if (foundry > 0.01) {
		vec3 hot = col * vec3(1.18, 0.70, 0.36) + vec3(0.055, 0.018, 0.0);
		col = mix(col, hot, foundry * 0.74);
		if (uv.y > horizon) {
			float ember = sin((uv.x * view_size.x + cam_x) * 0.02 + TIME * 2.4) * 0.5 + 0.5;
			col += vec3(0.14, 0.045, 0.0) * ember * foundry * 0.20;
		} else {
			col += vec3(0.11, 0.035, 0.0) * foundry * 0.24;
		}
	}

	// Stage 7: eclipse spire — gold air and a dark disc over the moon.
	if (spire > 0.01) {
		vec3 eclipse = col * vec3(1.08, 0.86, 0.40) + vec3(0.03, 0.02, 0.0);
		col = mix(col, eclipse, spire * 0.72);
		if (uv.y < horizon) {
			float disc = smoothstep(0.09, 0.025, length(uv - vec2(0.62, 0.16)));
			col = mix(col, col * vec3(0.12, 0.09, 0.05), disc * spire);
			col += vec3(0.12, 0.08, 0.02) * spire * 0.16;
		} else {
			col += vec3(0.06, 0.04, 0.0) * spire * 0.12;
		}
	}

	// Stage 8: the mint — wet gold stone.
	if (mint > 0.01) {
		vec3 gilt = col * vec3(1.12, 0.92, 0.48) + vec3(0.04, 0.03, 0.0);
		col = mix(col, gilt, mint * 0.7);
		if (uv.y > horizon) {
			float sheen = sin((uv.x * view_size.x + cam_x) * 0.018 + TIME * 0.8) * 0.5 + 0.5;
			col += vec3(0.1, 0.07, 0.01) * sheen * mint * 0.16;
		}
	}

	if (village > 0.01) {
		vec3 lane = col * vec3(0.95, 1.02, 0.78) + vec3(0.02, 0.025, 0.0);
		col = mix(col, lane, village * 0.55);
	}

	// Subtle Gothic edge vignette
	vec2 vg = uv * 2.0 - 1.0;
	col *= 1.0 - dot(vg * vec2(0.75, 0.95), vg * vec2(0.75, 0.95)) * 0.24;
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
