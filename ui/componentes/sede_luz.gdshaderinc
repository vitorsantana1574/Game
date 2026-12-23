// Luz da sede: a mesma conta para a sala e para as pessoas. As texturas guardam luz linear como (x / 4) ^ (1 / 2.2).
uniform vec3 sol = vec3(1.18, 1.04, 0.86);
uniform float lampadas = 0.40;
uniform vec3 leds = vec3(0.12, 0.55, 0.22);      // cor do clube em luz linear × força dos LEDs da hora
uniform vec3 clube = vec3(0.14, 1.0, 0.42);      // cor do clube em luz linear, com o maior canal em 1
uniform float troca_uniforme = 0.0;              // 0 no verde da Aurora; 1 em qualquer outra cor
uniform float exposicao = 1.06;
uniform float tempo = 0.0;
uniform sampler2D brilho : filter_linear, repeat_disable;   // luz borrada da sala: R sol, G lâmpadas, B LEDs (cinza)

vec3 dec(vec3 c) { return pow(c, vec3(2.2)) * 4.0; }

vec3 tom(vec3 x) {
	x *= exposicao;
	vec3 y = clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
	return mix(12.92 * y, 1.055 * pow(max(y, vec3(1e-5)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, y));
}

vec3 veste(vec3 c, float k) {   // k = onde a cor do clube aparece
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	return mix(c, hi * 1.1 * (1.0 - min(1.0, 1.5 * (hi - lo) / (hi + 1e-4)) * (1.0 - clube)), k * troca_uniforme);
}

float pulso(vec2 cena) { return 1.0 + 0.16 * sin(cena.x * 26.0 - cena.y * 20.0 - tempo * 1.5) + 0.10 * sin(tempo * 0.9); }

vec3 halo(vec2 cena) {   // brilho em volta das luzes
	vec3 h = dec(texture(brilho, cena).rgb);
	return h.b * leds * pulso(cena) + h.g * lampadas * vec3(1.0, 0.86, 0.68) + h.r * sol;
}
