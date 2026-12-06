// A stable height field makes water collect in the same shallow basins over time.
float pooled_water(vec2 uv, float seconds) {
	vec2 p = uv * vec2(17.0, 76.0);
	float basin = sin(p.x + 0.8 * sin(p.y * 0.61)) * 0.42
		+ cos(p.y + 0.5 * sin(p.x * 1.17)) * 0.31
		+ sin(p.x * 1.87 + p.y * 1.43) * 0.15
		+ sin(p.x * 3.8 - p.y * 2.1) * 0.08;
	float level = mix(-1.05, 0.19, 1.0 - exp(-seconds / 13.0));
	return (1.0 - smoothstep(level - 0.055, level + 0.055, basin))
		* smoothstep(0.72, 0.76, uv.y);
}
