shader_type canvas_item;
render_mode unshaded;

uniform sampler2D relief_map : filter_linear, repeat_disable;
uniform bool high_contrast = false;

float elevation(vec2 point) {
	return texture(relief_map, clamp(point, vec2(0.0), vec2(1.0))).r;
}

void fragment() {
	float height = elevation(UV);
	vec2 gradient = vec2(elevation(UV + vec2(0.012, 0.0)) - elevation(UV - vec2(0.012, 0.0)),
		elevation(UV + vec2(0.0, 0.016)) - elevation(UV - vec2(0.0, 0.016)));
	vec3 normal = normalize(vec3(-gradient * 9.0, 1.0));
	float light = dot(normal, normalize(vec3(-0.52, -0.62, 0.80)));
	vec3 lowland = vec3(0.18, 0.30, 0.22);
	vec3 upland = vec3(0.64, 0.54, 0.37);
	vec3 ridge = vec3(0.78, 0.76, 0.66);
	vec3 earth = mix(lowland, upland, smoothstep(0.02, 0.81, height));
	earth = mix(earth, ridge, smoothstep(0.72, 1.0, height));
	float isoline = abs(fract(height * 10.0 + 0.17) - 0.5);
	float contour = (1.0 - smoothstep(0.026, 0.12, isoline)) * smoothstep(0.003, 0.023, length(gradient));
	float grain = fract(sin(dot(floor(UV * vec2(480.0, 340.0)), vec2(22.917, 74.031))) * 4318.27);
	vec3 shaded = earth * (0.76 + 0.33 * light) - vec3(0.12 * contour) + (grain - 0.5) * 0.045;
	if (high_contrast) {
		shaded = vec3(0.12 + height * 0.37) - vec3(0.18 * contour);
	}
	COLOR = vec4(shaded, 1.0);
}
