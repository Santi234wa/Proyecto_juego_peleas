shader_type canvas_item;
render_mode unshaded;

// El reloj lo proporciona el nodo: se detiene con SceneTree.paused.
uniform float clock = 0.0;
uniform float strength = 0.7;
uniform float ripple_amplitude = 2.0;
uniform float mist_opacity = 0.035;
uniform bool waterfall = false;
uniform float reflection_amount : hint_range(0.0, 1.0) = 0.42;

// A ray bounces off a rippled surface and intersects a vertical backdrop
// at depth zero. Coordinates in that plane map to the painted scenery.
vec3 reflected_scenery(sampler2D scenery, vec2 pixel_size, vec2 p, float time) {
	float depth = max(p.y - 600.0, 0.0) * 2.5;
	vec2 wave = vec2(sin(p.x * 0.035 + floor(p.y * 0.45) + time * 2.1),
		cos(floor(p.y * 0.32) - time * 1.7));
	vec3 normal = normalize(vec3(wave.x * 0.07, 1.0, wave.y * 0.065));
	vec3 ray = reflect(normalize(vec3(0.0, -0.65, -1.0)), normal);
	float distance_to_backdrop = depth / max(-ray.z, 0.01);
	vec2 hit = vec2(p.x, 596.0) + vec2(ray.x, -ray.y) * distance_to_backdrop;
	return texture(scenery, (floor(hit) + 0.5) * pixel_size).rgb;
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 original = texture(TEXTURE, UV);
	float edge;
	vec2 offset = vec2(0.0);
	float light = 0.0;
	float mist = 0.0;
	if (waterfall) {
		edge = smoothstep(699.0, 707.0, p.y) * (1.0 - smoothstep(739.0, 748.0, p.y));
		edge *= smoothstep(423.0, 439.0, p.x) * (1.0 - smoothstep(1203.0, 1219.0, p.x));
		float flow = sin(p.y * 0.24 - clock * 4.5 + sin(floor(p.x / 5.0) * 1.7));
		float strands = sin(floor(p.x / 3.0) * 2.13);
		offset.y = floor(flow * ripple_amplitude * 0.75 * strength + 0.5) * edge;
		light = flow * (0.035 + 0.018 * strands) * edge;
		mist = (0.5 + 0.5 * sin(p.x * 0.013 - clock * 0.32 + sin(p.x * 0.031)))
			* smoothstep(716.0, 738.0, p.y) * edge * mist_opacity;
	} else {
		float top = mix(630.0, 602.0, smoothstep(846.0, 864.0, p.x));
		edge = smoothstep(top, top + 9.0, p.y) * (1.0 - smoothstep(674.0, 682.0, p.y));
		edge *= smoothstep(410.0, 430.0, p.x) * (1.0 - smoothstep(1216.0, 1233.0, p.x));
		float wave = sin(floor(p.y / 3.0) * 1.7 + clock * 1.25) + 0.35 * sin(p.x * 0.028 - clock * 0.6);
		offset.x = floor(wave * ripple_amplitude * strength + 0.5) * edge;
		// Los reflejos existentes aportan el color; no se recolorea todo el agua.
		float reflection = smoothstep(0.48, 0.85, max(original.r, original.b));
		light = sin(p.x * 0.04 + floor(p.y / 3.0) * 2.0 - clock * 1.2) * 0.025 * reflection * edge;
	}
	// Two overlapping passes transport the painted highlights continuously.
	float cycle = fract(clock * (waterfall ? 1.25 : 0.45));
	float second = fract(cycle + 0.5);
	vec2 travel = waterfall ? vec2(0.0, 21.0) : vec2(17.0, 1.5);
	vec2 p1 = p + round((offset - travel * strength * cycle) * edge);
	vec2 p2 = p + round((offset - travel * strength * second) * edge);
	if (waterfall) {
		p1.y = clamp(p1.y, 699.0, 748.0);
		p2.y = clamp(p2.y, 699.0, 748.0);
	}
	vec4 water = mix(texture(TEXTURE, p1 * TEXTURE_PIXEL_SIZE),
		texture(TEXTURE, p2 * TEXTURE_PIXEL_SIZE), abs(2.0 * cycle - 1.0));
	if (!waterfall) {
		if (reflection_amount > 0.0) {
			// Preserve the brightest hand-painted streaks on top of the reflection.
			float weight = reflection_amount * strength * (1.0 - smoothstep(0.52, 0.92, water.r));
			water.rgb = mix(water.rgb, reflected_scenery(TEXTURE, TEXTURE_PIXEL_SIZE, p, clock), weight);
		}
		float crest = sin(p.x * 0.08 + floor(p.y * 0.4) * 2.3 - clock * 3.0);
		float glint = smoothstep(0.78, 0.99, crest) * smoothstep(0.44, 0.82, original.r);
		water.rgb += vec3(0.22, 0.14, 0.12) * glint * strength;
	}
	water.rgb += vec3(0.72, 0.65, 1.0) * light * strength;
	water.rgb = mix(water.rgb, vec3(0.65, 0.64, 0.86), mist * strength);
	COLOR = vec4(mix(original.rgb, water.rgb, edge), original.a);
}
