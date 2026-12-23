shader_type canvas_item;
// Geçiş perdesi: altıgen açıklık küçülür, sahne değişir, yeniden açılır
uniform vec2 screen = vec2(1920.0, 1080.0);
uniform vec2 center = vec2(960.0, 540.0);
uniform float open = 1.0;      // 0 kapalı, 1 bütün ekran açık
uniform float reach = 1300.0;  // açıkken altıgenin iç yarıçapı
uniform vec4 ink : source_color = vec4(0.12, 0.07, 0.03, 1.0);

void fragment() {
	vec2 p = abs(UV * screen - center);
	float d = max(p.x, p.x * 0.5 + p.y * 0.8660254);   // sivri ucu yukarıda
	COLOR = vec4(ink.rgb, step(open * reach, d));
}
