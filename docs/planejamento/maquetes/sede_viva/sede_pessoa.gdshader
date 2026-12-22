shader_type canvas_item;
// Recorte animado de uma pessoa, desenhado por cima da sala na posição caixa.xy do sede.json.
#include "sede_luz.gdshaderinc"
uniform sampler2D cor : filter_linear, repeat_disable;    // <clipe><i>_cor.webp
uniform sampler2D luz_tex : filter_linear, repeat_disable;   // <clipe><i>_luz.webp (R = dia, G = lâmpadas e telas, B = LEDs)
uniform vec2 grade = vec2(7.0, 6.0);   // colunas e linhas do atlas
uniform float quadro = 0.0;            // com fração: o sombreador mistura dois quadros vizinhos
uniform float total = 36.0;            // quadros do clipe; a célula seguinte guarda a máscara
uniform bool repete = true;            // falso na comemoração
uniform vec4 caixa = vec4(0.0);        // x0, y0, x1, y1 em pixels da cena
uniform float opacidade = 1.0;
uniform float realce = 0.0;

vec2 celula(vec2 uv, float n) { return (vec2(mod(n, grade.x), floor(n / grade.x)) + uv) / grade; }

void fragment() {
	float a = floor(quadro);
	float b = repete ? mod(a + 1.0, total) : min(a + 1.0, total - 1.0);
	float f = repete ? fract(quadro) : step(0.5, fract(quadro));
	vec2 cena = mix(caixa.xy, caixa.zw, UV) / vec2(2560.0, 1440.0);
	vec2 h = 0.75 * grade / vec2(textureSize(cor, 0));   // não deixa a borda ler a célula vizinha
	vec2 v = clamp(UV, h, 1.0 - h);
	float m = clamp((texture(cor, celula(v, total)).r - 0.03) / 0.95, 0.0, 1.0) * opacidade;
	vec4 t = mix(texture(cor, celula(v, a)), texture(cor, celula(v, b)), f);
	vec3 c = veste(pow(t.rgb, vec3(2.2)), t.a);
	vec3 z = dec(mix(texture(luz_tex, celula(v, a)).rgb, texture(luz_tex, celula(v, b)).rgb, f));
	vec3 luz = c * (z.r * sol + z.g * lampadas + z.b * leds * pulso(cena)) * (1.0 + 0.35 * realce) + halo(cena);
	COLOR = vec4(tom(luz), m);
}
