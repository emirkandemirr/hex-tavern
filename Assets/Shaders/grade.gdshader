shader_type canvas_item;
// Palet kilidi: tüm sahneye tek bir "sıcak, mum ışıklı diorama" renk dili uygular.
// Gölgeler sıcak mora/kahveye, parlak yerler krem-altına çekilir; hafif doygunluk ve köşe karartması.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 shadow_tint : source_color = vec3(0.22, 0.13, 0.20);
uniform vec3 light_tint : source_color = vec3(1.0, 0.93, 0.78);
uniform float tone_strength : hint_range(0.0, 1.0) = 0.22;
uniform float saturation : hint_range(0.5, 1.5) = 1.08;
uniform float contrast : hint_range(0.8, 1.4) = 1.06;
uniform float vignette : hint_range(0.0, 1.0) = 0.38;

void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// split-tone: gölgeye mor-kahve, ışığa krem
	vec3 toned = mix(c * mix(vec3(1.0), shadow_tint * 3.2, 1.0 - smoothstep(0.0, 0.55, l)), c * light_tint, smoothstep(0.45, 1.0, l));
	c = mix(c, toned, tone_strength);
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	vec2 d = SCREEN_UV - vec2(0.5);
	float v = smoothstep(0.35, 0.95, length(d * vec2(1.0, 1.15)));
	c *= 1.0 - vignette * v;
	COLOR = vec4(c, 1.0);
}
