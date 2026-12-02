shader_type canvas_item;

// A grounded two-leg cycle, measured in source texture pixels. The upper
// silhouette stays still while the two feet exchange their leading position.
uniform float phase = 0.0;
uniform float active = 0.0;
uniform float hip_y = 205.0;
uniform float foot_y = 315.0;
uniform float split_x = 160.0;
uniform float stride = 80.0;
// x at the hip, x at the foot, shin half-width, boot half-width.
uniform vec4 rear_leg = vec4(165.0, 130.0, 18.0, 26.0);
uniform vec4 front_leg = vec4(183.0, 207.0, 18.0, 26.0);
varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

float leg_mask(vec2 pixel, vec4 leg) {
	float t = clamp((pixel.y - hip_y) / (foot_y - hip_y), 0.0, 1.0);
	float center = mix(leg.x, leg.y, t);
	float width = mix(leg.z, leg.w + 8.0, smoothstep(0.80, 0.95, t));
	return (1.0 - smoothstep(width - 1.0, width, abs(pixel.x - center))) * step(hip_y, pixel.y);
}

vec4 leg_sample(sampler2D sprite, vec2 texel, vec2 pixel, float side, float travel, float lift, vec4 leg) {
	float weight = clamp((pixel.y - hip_y) / (foot_y - hip_y), 0.0, 1.0);
	vec2 source = pixel + vec2(side * travel * weight, lift * weight);
	vec4 color = texture(sprite, source * texel);
	// Keep the two source legs separate even when their destinations cross.
	float belongs = side > 0.0 ? step(split_x, source.x) : 1.0 - step(split_x, source.x);
	color.a *= belongs * leg_mask(source, leg);
	return color;
}

void fragment() {
	vec4 tint = sprite_tint;
	vec4 original = texture(TEXTURE, UV);
	if (active > 0.5) {
		vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
		float travel = (1.0 - cos(phase)) * 0.5 * stride;
		// Only the swinging foot clears the floor: two source pixels at most.
		vec4 rear = leg_sample(TEXTURE, TEXTURE_PIXEL_SIZE, pixel, -1.0, travel, max(0.0, sin(phase)) * 2.0, rear_leg);
		vec4 front = leg_sample(TEXTURE, TEXTURE_PIXEL_SIZE, pixel, 1.0, travel, max(0.0, -sin(phase)) * 2.0, front_leg);
		float original_mask = mix(leg_mask(pixel, rear_leg), leg_mask(pixel, front_leg), step(split_x, pixel.x));
		original.a *= 1.0 - original_mask;
		float alpha = front.a + rear.a * (1.0 - front.a);
		vec3 rgb = front.rgb * front.a + rear.rgb * rear.a * (1.0 - front.a);
		rgb += original.rgb * original.a * (1.0 - alpha);
		alpha += original.a * (1.0 - alpha);
		rgb /= max(alpha, 0.0001);
		COLOR = vec4(rgb, alpha) * tint;
	} else {
		COLOR = original * tint;
	}
}
