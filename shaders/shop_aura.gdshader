shader_type canvas_item;
render_mode unshaded;

// =============================================================================
// shop_aura.gdshader
// Aura de Ki artesanal animada para tarjetas de la Tienda de Ecos
// Capas de flama ascendente, halo exterior, núcleo luminoso y chispas ascendentes.
// =============================================================================

uniform float clock = 0.0;
uniform vec4 outer_color : source_color = vec4(0.55, 0.48, 1.0, 0.42);
uniform vec4 mid_color : source_color = vec4(0.84, 0.82, 1.0, 0.72);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 0.92);
uniform float pixel_grid : hint_range(32.0, 256.0) = 96.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		v += amp * value_noise(p);
		p *= 2.15;
		amp *= 0.48;
	}
	return v;
}

void fragment() {
	// Discretización sutil para mantener estética pixel/arcade
	vec2 q_uv = floor(UV * pixel_grid + 0.5) / pixel_grid;

	// Coordenadas centradas en el cuerpo del luchador (ligeramente por encima de los pies)
	vec2 p = q_uv - vec2(0.5, 0.56);
	// Forma de flama/gota: más ancha en torso/pies, más afilada hacia arriba
	float taper = mix(0.95, 1.55, clamp(1.0 - q_uv.y, 0.0, 1.0));
	vec2 flame_p = vec2(p.x * taper * 2.35, p.y * 1.45);
	float dist = length(flame_p);

	// Flujo ascendente turbulento de energía Ki
	float t = clock * 2.2;
	float n1 = fbm(vec2(q_uv.x * 6.5, q_uv.y * 5.0 + t * 0.95));
	float n2 = fbm(vec2(q_uv.x * 11.0 - 1.7, q_uv.y * 8.5 + t * 1.55));
	float flame_wave = n1 * 0.65 + n2 * 0.35;

	// Picos verticales de flama Ki
	float spikes = sin(q_uv.x * 26.0 + n1 * 4.0) * 0.06;
	float field = dist - (flame_wave - 0.42) * 0.56 - spikes;

	// Anillos de intensidad escalonados
	float outer_mask = smoothstep(0.68, 0.38, field);
	float mid_mask = smoothstep(0.45, 0.24, field);
	float core_mask = smoothstep(0.28, 0.10, dist - (n2 - 0.5) * 0.14);

	// Atenuación en bordes del contenedor para evitar recortes
	float bounds = smoothstep(0.0, 0.14, q_uv.x) * smoothstep(1.0, 0.86, q_uv.x)
		* smoothstep(0.0, 0.16, q_uv.y) * smoothstep(1.0, 0.90, q_uv.y);

	// Chispas ascendentes de Ki (pixel-sharp)
	vec2 spark_cell = floor(vec2(q_uv.x * 28.0, q_uv.y * 34.0 + clock * 4.5));
	float spark_rnd = hash21(spark_cell);
	float spark = step(0.972, spark_rnd) * smoothstep(0.62, 0.18, dist);

	vec3 col = outer_color.rgb;
	col = mix(col, mid_color.rgb, mid_mask);
	col = mix(col, core_color.rgb, clamp(core_mask + spark, 0.0, 1.0));

	float alpha = (outer_mask * outer_color.a + mid_mask * mid_color.a * 0.55 + core_mask * core_color.a * 0.45 + spark * 0.85) * bounds;
	COLOR = vec4(col, clamp(alpha, 0.0, 1.0));
}
