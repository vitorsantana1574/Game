shader_type canvas_item;
render_mode unshaded;
// Um quadro recortado de uma pessoa ou objeto, desenhado por cima da sala.
#include "sede_luz.gdshaderinc"
uniform sampler2D cor : filter_linear_mipmap, repeat_disable;    // cor sem luz + recorte
uniform sampler2D luz : filter_linear_mipmap, repeat_disable;    // sol, lâmpadas, LEDs + máscara (1 pele, 0,5 resto, 0 cabelo)
uniform vec4 regiao = vec4(0.0, 0.0, 1.0, 1.0);          // pedaço da página, em UV
uniform vec4 lugar = vec4(0.0);                           // retângulo na cena, em 0..1
uniform float opacidade = 1.0;
uniform float realce = 0.0;
uniform vec3 pele = vec3(1.0);                            // quanto multiplicar para chegar ao tom da pessoa
uniform vec3 cabelo = vec3(1.0);

void fragment() {
	vec2 folga = 0.6 / vec2(textureSize(cor, 0));
	vec2 a = clamp(regiao.xy + UV * regiao.zw, regiao.xy + folga, regiao.xy + regiao.zw - folga);
	vec4 t = texture(cor, a);
	vec4 z = texture(luz, a);
	vec2 cena = lugar.xy + UV * lugar.zw;
	vec3 c = pow(t.rgb, vec3(2.2));
	float m = z.a * 2.0 - 1.0;
	float e_pele = clamp(m * 1.04 - 0.02, 0.0, 1.0);
	float e_cabelo = clamp(-m * 1.04 - 0.02, 0.0, 1.0);
	float verde = (c.g - max(c.r, c.b)) / (c.g + 1e-4);
	float fraco = smoothstep(0.12, 0.38, (min(c.g, c.b) - c.r) / (c.g + 1e-4)) * smoothstep(1.28, 1.05, c.b / (c.g + 1e-4));   // reflexo da parede nas bordas
	float do_clube = max(smoothstep(0.015, 0.14, verde) * smoothstep(-0.38, -0.14, (c.b - c.r) / (c.g + 1e-4)), fraco);
	c = veste(c, do_clube * (1.0 - smoothstep(0.55, 0.95, max(e_pele, e_cabelo))));
	// O brilho verde de alguns monitores deixa a pele com cara de doente: segura só esse excesso.
	c.g = mix(c.g, min(c.g, c.r * 0.80 + c.b * 0.10), e_pele);
	c.g = mix(c.g, min(c.g, max(c.r, c.b)), e_cabelo);
	c *= mix(vec3(1.0), pele, e_pele) * mix(vec3(1.0), cabelo, e_cabelo);
	vec3 l = dec(z.rgb);
	vec3 total = c * (l.r * sol + l.g * lampadas + l.b * leds * pulso(cena)) * (1.0 + 0.18 * realce) + halo(cena);
	COLOR = vec4(tom(total), clamp((t.a - 0.02) / 0.96, 0.0, 1.0) * opacidade);
}
