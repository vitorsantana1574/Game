shader_type canvas_item;
// Sala inteira: um retângulo de 2560 × 1440 (a câmera é a posição e a escala do nó pai).
#include "sede_luz.gdshaderinc"

void fragment() {
	vec4 d = texture(fundo_dia, UV);
	vec4 q = texture(fundo_quente, UV);
	vec3 luz = veste(dec(d.rgb), q.a) * sol + veste(dec(q.rgb), q.a) * lampadas + dec(texture(fundo_led, UV).rgb) * leds * pulso(UV);
	COLOR = vec4(tom(luz + halo(UV)), max(d.a, 0.0));
}
