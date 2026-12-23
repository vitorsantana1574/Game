shader_type canvas_item;
render_mode unshaded;
// A sala inteira e o escuro em volta. O retângulo cobre o dobro da cena, com a sala no meio.
#include "sede_luz.gdshaderinc"
uniform sampler2D fundo_dia : filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo_quente : filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo_led : filter_linear_mipmap, repeat_disable;

float sorte(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float nevoa(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sorte(i), sorte(i + vec2(1.0, 0.0)), f.x), mix(sorte(i + vec2(0.0, 1.0)), sorte(i + 1.0), f.x), f.y);
}

void fragment() {
	vec2 u = UV * 2.0 - 0.5;
	vec2 v = clamp(u, vec2(0.0005), vec2(0.9995));
	float cabe = step(abs(u.x - 0.5), 0.499) * step(abs(u.y - 0.5), 0.499);
	vec4 d = texture(fundo_dia, v);
	vec4 q = texture(fundo_quente, v);
	float dentro = d.a * cabe;
	vec3 luz = (veste(dec(d.rgb), q.a) * sol + veste(dec(q.rgb), q.a) * lampadas + dec(texture(fundo_led, v).rgb) * leds * pulso(v) + halo(v)) * cabe;
	vec2 g = (u - vec2(0.52, 0.60)) * vec2(1.0, 1.15);
	float n = nevoa(u * vec2(5.0, 4.0) + vec2(tempo * 0.03, -tempo * 0.02)) * 0.6 + nevoa(u * vec2(11.0, 9.0) - tempo * 0.04) * 0.4;
	vec3 fora = (leds * 0.020 + sol * 0.030 + vec3(0.004, 0.006, 0.006)) * exp(-dot(g, g) * 5.5) * (0.55 + 0.9 * n) + vec3(0.0022, 0.0036, 0.0032);
	vec3 c = tom(luz + fora * (1.0 - dentro));
	COLOR = vec4(c + (sorte(FRAGCOORD.xy) - 0.5) / 200.0, 1.0);
}
