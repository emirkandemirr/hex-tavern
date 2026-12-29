shader_type canvas_item;
// Arkadaki manzaranın yeşili mevsimle döner: kışın karlı, sonbaharda sarı. Gök ve dağ aynı kalır.
uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform float gold : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = COLOR;      // doku ve gün ışığı çarpılmış gelir
	float green = smoothstep(0.0, 0.12, c.g - max(c.b, c.r * 0.97));
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(c.rgb, vec3(1.25, 0.98, 0.42) * l, green * gold * 0.6);
	c.rgb = mix(c.rgb, mix(vec3(l), vec3(0.88, 0.89, 0.86), 0.62), green * snow * 0.9);
	COLOR = c;
}
