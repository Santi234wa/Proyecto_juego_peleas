shader_type canvas_item;
render_mode unshaded;

// Crisp pixel-art Dragon Radar HUD accent (bottom-right Storyboard 2 beat).
uniform float clock = 0.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 q = (floor(UV * 64.0) + 0.5) / 64.0;
	vec2 p = (q - 0.5) * 2.0;
	float r = length(p);
	if (r > 0.96) {
		COLOR = vec4(0.0);
	} else if (r > 0.86) {
		// Metallic casing rim
		COLOR = vec4(vec3(0.75, 0.78, 0.82), fade_alpha);
	} else if (r > 0.81) {
		COLOR = vec4(vec3(0.08, 0.12, 0.10), fade_alpha);
	} else {
		vec3 col = vec3(0.03, 0.24, 0.10);
		// Pixel grid lines
		vec2 grid = abs(fract(p * 4.0) - 0.5);
		if (grid.x > 0.44 || grid.y > 0.44) {
			col = vec3(0.08, 0.48, 0.20);
		}
		// Axis crosshairs
		if (abs(p.x) < 0.035 || abs(p.y) < 0.035) {
			col = vec3(0.14, 0.68, 0.28);
		}
		// Concentric radar ring
		if (abs(r - 0.44) < 0.032) {
			col = vec3(0.14, 0.68, 0.28);
		}
		// Rotating sweep line
		float ang = atan(p.y, p.x);
		float sweep_ang = mod(clock * 4.2, 6.2831853) - 3.14159265;
		float delta_a = mod(sweep_ang - ang + 6.2831853, 6.2831853);
		col += vec3(0.10, 0.55, 0.22) * exp(-delta_a * 2.4) * 0.65;

		// Pulsing orange-gold 4-star Dragon Ball blip at center-top-left
		float blip_pulse = 0.5 + 0.5 * sin(clock * 14.0);
		if (length(p - vec2(-0.18, -0.22)) < 0.08) {
			col = mix(vec3(1.0, 0.68, 0.10), vec3(1.0, 0.95, 0.55), blip_pulse);
		}
		// Center triangle marker
		if (abs(p.x) < 0.05 && p.y > -0.04 && p.y < 0.05) {
			col = vec3(0.85, 1.0, 0.85);
		}
		COLOR = vec4(col, fade_alpha * 0.92);
	}
}
