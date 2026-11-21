shader_type canvas_item;
render_mode unshaded;

// =============================================================================
// dimension_objects.gdshader
// Animación ambiental de elementos distintivos para Dimensión de los Ecos
// 1. Astrolabio Dorado (Armillary Sphere): rotación celestial de anillos y destellos
// 2. Banderas Rojas (Left & Right Banners): oscilación fluida de tela y pliegues
// 3. Piedras Flotantes (Floating Stone Arches & Islands): levitación y deriva cósmica
// DRAGON BALL: ECOS — Pixel Art HD (1672 x 941)
// =============================================================================

uniform float clock = 0.0;
uniform float speed : hint_range(0.1, 4.0) = 1.0;
uniform int kind = 0;
// kind 0: Astrolabio dorado
// kind 1: Bandera roja izquierda
// kind 2: Bandera roja derecha
// kind 3: Fragmento de arco flotante 1 (arriba izquierda)
// kind 4: Fragmento de arco flotante 2 (abajo derecha, bloque superior)
// kind 5: Fragmento de arco flotante 3 (abajo derecha, bloque inferior)
// kind 6: Isla flotante templo (centro izquierda)
// kind 7: Isla flotante nevada (centro derecha)

uniform vec2 patch_pos = vec2(0.0, 0.0);
uniform vec2 patch_size = vec2(100.0, 100.0);
uniform float margin = 16.0;

// Parámetros específicos ajustables
uniform float astrolabe_rot_speed : hint_range(0.1, 2.0) = 0.45;
uniform float banner_wave_speed : hint_range(0.5, 4.0) = 2.2;
uniform float banner_wave_amp : hint_range(0.5, 6.0) = 3.0;
uniform float stone_float_speed : hint_range(0.2, 3.0) = 1.4;
uniform float stone_float_amp : hint_range(0.5, 5.0) = 2.6;

// Identifica exclusivamente la tela de la bandera (carmesí / borgoña y bordados dorados)
// Protege al 100% las columnas de mármol, el arco de piedra y el cielo púrpura.
bool is_banner_cloth(vec4 c) {
	// Carmesí / borgoña de la tela
	bool is_crimson = (c.r > 0.30 && c.r > c.g * 1.22 && c.r > c.b * 1.05);
	// Bordado y emblema solar dorado
	bool is_gold_emblem = (c.r > 0.52 && c.g > 0.38 && c.b < 0.36);
	// Sombra oscura profunda de los pliegues de la tela
	bool is_shadow_fold = (c.r > 0.18 && c.r > c.g * 1.15 && c.r >= c.b && c.b < 0.28);

	return (is_crimson || is_gold_emblem || is_shadow_fold);
}

// Identifica los reflejos dorados y latón del astrolabio para destellos especulares
bool is_astrolabe_gold(vec4 c) {
	return (c.r > 0.45 && c.g > 0.35 && c.r > c.b * 1.35);
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 original = texture(TEXTURE, UV);
	float t = clock * speed;

	// =========================================================================
	// KIND 0: ASTROLABIO DORADO (Armillary Sphere)
	// Centro: (206, 489). Radio exterior: 52 px. Anillos interiores: < 44 px.
	// El soporte, pedestal y libros (Y >= 540) permanecen 100% estáticos.
	// =========================================================================
	if (kind == 0) {
		vec2 center = vec2(206.0, 489.0);
		vec2 v = p - center;
		float r = length(v);
		float r_outer = 52.0;
		float r_inner = 43.0;

		if (r <= r_outer && p.y < 540.0) {
			// Factor de rotación: 1.0 en anillos internos, 0.0 en el anillo exterior fijo
			float rot_factor = clamp((r_outer - r) / (r_outer - r_inner), 0.0, 1.0);
			rot_factor = smoothstep(0.0, 1.0, rot_factor);

			float angle = t * astrolabe_rot_speed * rot_factor;
			float cos_a = cos(angle);
			float sin_a = sin(angle);
			vec2 rot_v = vec2(v.x * cos_a - v.y * sin_a, v.x * sin_a + v.y * cos_a);
			vec2 sample_p = floor(center + rot_v + vec2(0.5));

			vec4 col = texture(TEXTURE, sample_p * TEXTURE_PIXEL_SIZE);

			// Destello especular dorado que recorre los anillos giratorios
			if (is_astrolabe_gold(col)) {
				float glint_angle = atan(v.y, v.x) + t * 2.0;
				float glint = pow(max(cos(glint_angle), 0.0), 8.0) * 0.22 * rot_factor;
				col.rgb = clamp(col.rgb + vec3(glint * 1.2, glint * 1.0, glint * 0.4), 0.0, 1.0);
			}

			COLOR = col;
		} else {
			COLOR = original;
		}
	}
	// =========================================================================
	// KIND 1 & 2: BANDERAS ROJAS (Left & Right Banners)
	// Ondulación física de tela con anclaje al asta superior y snap de píxel art.
	// =========================================================================
	else if (kind == 1 || kind == 2) {
		float y_top = (kind == 1) ? 220.0 : 260.0;
		float banner_h = 265.0;

		// Solo mover si cae dentro de la tela y por debajo del asta
		if (p.y >= y_top && is_banner_cloth(original)) {
			float h_norm = clamp((p.y - y_top) / banner_h, 0.0, 1.0);
			float weight = pow(h_norm, 1.5); // Anclaje progresivo al asta

			float wave_t = t * banner_wave_speed + ((kind == 2) ? 1.9 : 0.0);
			float k = 0.024;
			float phase = (p.y - y_top) * k;

			// Doble armónico para movimiento orgánico de tela ondeando en la brisa
			float wave1 = sin(wave_t - phase * 3.6);
			float wave2 = sin(wave_t * 1.8 - phase * 6.2) * 0.35;
			float sway_x = (wave1 + wave2) * banner_wave_amp * weight;
			float sway_y = -abs(sway_x) * 0.12;

			// Snap de pixel art
			vec2 offset = vec2(floor(sway_x + 0.5), floor(sway_y + 0.5));
			vec2 sample_p = p - offset;

			vec4 col = texture(TEXTURE, sample_p * TEXTURE_PIXEL_SIZE);

			// Modulación sutil de iluminación en los pliegues ondeantes
			float fold = cos(wave_t - phase * 3.6) * 0.07 * weight;
			col.rgb = clamp(col.rgb + vec3(fold * 0.8, fold * 0.3, fold * 0.4), 0.0, 1.0);

			COLOR = col;
		} else {
			COLOR = original;
		}
	}
	// =========================================================================
	// KIND 3-7: PIEDRAS FLOTANTES (Floating Arches & Islands)
	// Levitación y deriva cósmica con atenuación en los bordes del parche.
	// =========================================================================
	else if (kind >= 3 && kind <= 7) {
		// Cálculo de distancia a los bordes del parche para transición 100% continua
		vec2 local_p = p - patch_pos;
		float dist_left = local_p.x;
		float dist_right = patch_size.x - local_p.x;
		float dist_top = local_p.y;
		float dist_bottom = patch_size.y - local_p.y;
		float min_edge = min(min(dist_left, dist_right), min(dist_top, dist_bottom));

		float border_weight = clamp(min_edge / max(margin, 1.0), 0.0, 1.0);
		border_weight = smoothstep(0.0, 1.0, border_weight);

		// Fases y períodos independientes para cada piedra flotante
		float obj_t = t * stone_float_speed;
		float dy = 0.0;
		float dx = 0.0;

		if (kind == 3) {
			// Arco superior izquierdo del vórtice
			dy = sin(obj_t * 1.1) * (stone_float_amp * 1.0);
			dx = cos(obj_t * 0.6) * 1.0;
		} else if (kind == 4) {
			// Arco inferior derecho (bloque superior)
			dy = sin(obj_t * 0.95 + 1.8) * (stone_float_amp * 1.1);
			dx = cos(obj_t * 0.55 + 0.9) * 1.1;
		} else if (kind == 5) {
			// Arco inferior derecho (bloque inferior)
			dy = sin(obj_t * 1.05 + 3.4) * (stone_float_amp * 0.9);
			dx = cos(obj_t * 0.65 + 2.2) * 0.9;
		} else if (kind == 6) {
			// Isla flotante con templo (centro izquierda)
			dy = sin(obj_t * 0.7 + 0.8) * (stone_float_amp * 0.85);
			dx = cos(obj_t * 0.4 + 1.4) * 0.7;
		} else if (kind == 7) {
			// Isla flotante nevada (centro derecha)
			dy = sin(obj_t * 0.75 + 2.5) * (stone_float_amp * 0.85);
			dx = cos(obj_t * 0.45 + 3.1) * 0.7;
		}

		// Snap exacto de píxel art para mantener intacta la estética artesanal
		vec2 offset = vec2(floor(dx * border_weight + 0.5), floor(dy * border_weight + 0.5));
		vec2 sample_p = p - offset;

		COLOR = texture(TEXTURE, sample_p * TEXTURE_PIXEL_SIZE);
	} else {
		COLOR = original;
	}
}
