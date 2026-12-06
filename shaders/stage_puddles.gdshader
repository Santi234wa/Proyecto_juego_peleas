shader_type canvas_item;
#include "res://shaders/observatorio_water.gdshaderinc"
uniform float wet_seconds;
uniform float floor_start;
uniform float clock;
void fragment() {
	float water = pooled_water(UV, wet_seconds) * smoothstep(floor_start, floor_start + 0.015, UV.y);
	float ripple = sin(UV.y * 420.0 + clock * 3.1 + UV.x * 14.0);
	vec2 sky = vec2(UV.x + ripple * 0.002, clamp(floor_start - (UV.y - floor_start) * 2.8, 0.01, 0.95));
	vec3 reflected = texture(TEXTURE, sky).rgb * vec3(0.65, 0.78, 0.89);
	COLOR = vec4(reflected, water * 0.47);
}
