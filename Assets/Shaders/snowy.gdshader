shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Yapılar, surlar ve kayalar: palet, kışın üstü kar. Yalnız yukarı bakan yüzler beyazlar; çatının kendi rengi aralardan görünür.
uniform sampler2D palette : source_color, filter_nearest, repeat_enable;
uniform vec3 snow_color : source_color = vec3(0.914, 0.918, 0.878);      // season_palette.gd SNOW'un açığı
uniform float snow : hint_range(0.0, 1.0) = 0.0;
uniform float low = 0.4;        // bunun altına kar düşmez: tezgâh, zemin, eşik temiz kalır
uniform float bare = 0.57;      // büyüdükçe kar azalır (0.57: yüzün ~%37'si karlı)
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = texture(palette, UV).rgb;
	if (snow > 0.0) {
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		// köşeli öbekler, keskin kenar: iki yönde kırık dalga. Kış gelirken öbekler büyür
		float lump = abs(fract(at.x * 1.7 + at.z * 0.8) - 0.5) + abs(fract(at.z * 1.9 - at.x * 0.7 + at.y * 1.3) - 0.5);
		c = mix(c, snow_color, step(mix(1.01, bare, snow), lump) * step(0.45, up) * step(low, at.y) * 0.9);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
