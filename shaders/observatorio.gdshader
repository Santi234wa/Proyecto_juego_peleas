shader_type canvas_item;
uniform float clock;
uniform float start = -20.0;
uniform float origin = 0.5;
uniform vec4 ki : source_color = vec4(1.0);

void fragment() {
	vec2 uv = UV;
	vec3 base = texture(TEXTURE, uv).rgb;
	vec2 eclipse = (uv - vec2(0.50, 0.16)) * vec2(1.777, 1.0);
	float radius = length(eclipse);
	float sky = (1.0 - smoothstep(0.54, 0.71, uv.y)) * smoothstep(0.01, 0.13, max(base.g,base.b)-base.r);
	float clouds = sky * smoothstep(0.095, 0.14, radius);
	vec2 drift = vec2(sin(clock * 0.38 + uv.y * 17.0), cos(clock * 0.43 + uv.x * 15.0));
	vec3 color = texture(TEXTURE, uv + clouds * drift * vec2(0.005, 0.0018)).rgb;
	float corona = exp(-abs(radius - 0.089) * 97.0);
	color += vec3(0.29, 0.19, 0.07) * corona * (0.55 + 0.45 * sin(clock * 1.5 + atan(eclipse.y,eclipse.x) * 5.0));
	float storm = pow(max(0.0, cos(clock * 0.86 + 2.0)), 55.0);
	color += vec3(0.09, 0.37, 0.30) * storm * sky * exp(-abs(uv.x - 0.70) * 5.0);

	float floor_mask = smoothstep(0.715, 0.76, uv.y);
	if (floor_mask > 0.0) {
		vec2 ray_uv = vec2(uv.x + 0.003 * sin(uv.y * 250.0 + clock * 2.2), 0.70 - (uv.y - 0.70) * 2.15);
		vec3 reflection = texture(TEXTURE, ray_uv).rgb;
		float polish = floor_mask * smoothstep(0.05,0.52,max(base.b,base.g));
		color += polish * (reflection * 0.25 + storm * vec3(0.05,0.16,0.13));
		float age = clock - start;
		float wave = exp(-abs(abs(uv.x - origin) - age * 0.64) * 30.0);
		color += ki.rgb * wave * polish * (1.0 - smoothstep(0.7, 1.8, age));
	}
	COLOR = vec4(color, 1.0);
}
