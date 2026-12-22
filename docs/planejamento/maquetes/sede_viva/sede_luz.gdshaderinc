// Luz da sede: a mesma conta para a sala e para as pessoas. As texturas guardam luz linear como (x / 4) ^ (1 / 2.2).
uniform vec3 sol = vec3(1.18, 1.04, 0.86);
uniform float lampadas = 0.40;
uniform vec3 leds = vec3(0.12, 0.55, 0.22);      // cor do clube em luz linear × força dos LEDs da hora
uniform vec3 clube = vec3(0.14, 1.0, 0.42);      // cor do clube em luz linear, com o maior canal em 1
uniform float troca_uniforme : hint_range(0.0, 1.0) = 0.0;   // 0 no verde da Aurora; 1 em qualquer outra cor
uniform float exposicao = 1.06;
uniform float tempo = 0.0;                        // mande o relógio da tela; parado com "reduzir animações"
uniform sampler2D fundo_dia : filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo_quente : filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo_led : filter_linear_mipmap, repeat_disable;

vec3 dec(vec3 c) { return pow(c, vec3(2.2)) * 4.0; }

vec3 tom(vec3 x) {
	x *= exposicao;
	vec3 y = clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
	return mix(12.92 * y, 1.055 * pow(max(y, vec3(1e-5)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, y));
}

vec3 veste(vec3 c, float k) {   // k = máscara do clube (uniforme, bandeira, pufe, parede), que vem na transparência da textura
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	return mix(c, hi * 1.1 * (1.0 - min(1.0, 1.5 * (hi - lo) / (hi + 1e-4)) * (1.0 - clube)), k * troca_uniforme);
}

float pulso(vec2 cena) { return 1.0 + 0.16 * sin(cena.x * 26.0 - cena.y * 20.0 - tempo * 1.5) + 0.10 * sin(tempo * 0.9); }

vec3 halo(vec2 cena) {   // brilho em volta das luzes, com os níveis menores das próprias texturas
	vec3 h = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float n = 3.6 + float(i) * 1.3;
		h += (dec(textureLod(fundo_led, cena, n).rgb) * leds * pulso(cena) * 1.25 + dec(textureLod(fundo_quente, cena, n).rgb) * lampadas * 0.8
			+ dec(textureLod(fundo_dia, cena, n).rgb) * sol * 0.16) * (0.085 - 0.012 * float(i));
	}
	return h;
}
