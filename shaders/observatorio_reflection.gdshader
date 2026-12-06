shader_type canvas_item;
#include "res://shaders/observatorio_water.gdshaderinc"

uniform float clock;
uniform float wet_seconds;
uniform float dry_reflectivity;
uniform float floor_start;
uniform vec4 stage_bounds;
uniform float floor_y;
varying vec2 world_pos;
varying vec4 tint;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

void fragment() {
	vec2 floor_uv = (world_pos - stage_bounds.xy) / stage_bounds.zw;
	float water = pooled_water(floor_uv, wet_seconds) * smoothstep(floor_start, floor_start + 0.015, floor_uv.y);
	float depth = world_pos.y - floor_y;
	float shimmer = sin(world_pos.y * 0.39 + clock * 4.0 + floor_uv.x * 17.0);
	vec2 shift = dFdx(UV) * shimmer * mix(0.35, 1.7, water);
	vec4 pose = texture(TEXTURE, UV + shift) * tint;
	float fade = 1.0 - smoothstep(8.0, 137.0, depth);
	pose.rgb *= mix(vec3(0.60, 0.68, 0.79), vec3(0.81, 0.91, 0.98), water);
	pose.a *= step(0.0, depth) * fade * mix(dry_reflectivity, 0.78, water);
	COLOR = pose;
}
