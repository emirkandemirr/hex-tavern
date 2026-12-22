shader_type canvas_item;
render_mode blend_mul;

// Yavaş kayan bulut gölgeleri (çarpma karışımı, tüm ekran)
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 drift = vec2(0.006, 0.0025);
uniform float strength : hint_range(0.0, 1.0) = 0.22;
uniform vec3 tint = vec3(0.70, 0.78, 0.95);

void fragment() {
	vec2 uv = UV * vec2(1.6, 0.9) + drift * TIME;
	float n = texture(noise_tex, uv).r;
	float cloud = smoothstep(0.52, 0.72, n);
	vec3 shade = mix(vec3(1.0), tint, cloud * strength * 3.0);
	COLOR = vec4(shade, 1.0);
}
