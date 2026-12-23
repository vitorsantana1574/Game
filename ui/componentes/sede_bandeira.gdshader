shader_type canvas_item;
render_mode unshaded;
// A bandeira do clube costurada no estandarte: usa as dobras e a luz do pano que já está na parede.
#include "sede_luz.gdshaderinc"
uniform sampler2D fundo_dia : filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo_quente : filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo_led : filter_linear_mipmap, repeat_disable;
varying vec2 cena;

void vertex() { cena = VERTEX / vec2(2560.0, 1440.0); }

void fragment() {
	vec4 q = texture(fundo_quente, cena);
	float base = mix(0.80, 0.128, q.a);   // o bordado claro do pano original some
	float dia = dec(texture(fundo_dia, cena).rgb).g / base;
	float quente = dec(q.rgb).g / base;
	vec3 led = vec3(dec(texture(fundo_led, cena).rgb).g / 0.128);
	vec4 t = textureLod(TEXTURE, clamp(UV, vec2(0.004), vec2(0.996)), 0.0);
	vec3 c = pow(t.rgb, vec3(2.2)) * 0.82;
	vec3 luz = c * (dia * sol + quente * lampadas * vec3(1.0, 0.88, 0.74) + min(led, vec3(2.0)) * leds * pulso(cena)) + halo(cena);
	COLOR = vec4(tom(luz), t.a);
}
