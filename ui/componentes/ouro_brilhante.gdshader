shader_type canvas_item;
// Ouro em degradê vertical com uma faixa de luz que atravessa o texto a cada ciclo.
// Use num Label de cor branca; "tamanho" é o tamanho do Label em pixels.

uniform vec2 tamanho = vec2(600.0, 60.0);
uniform float ciclo = 5.0;
uniform float travessia = 2.2;
uniform bool parado = false;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float y = clamp(local.y / max(tamanho.y, 1.0), 0.0, 1.0);
	vec3 claro = vec3(1.0, 0.953, 0.82);
	vec3 ouro = vec3(0.949, 0.769, 0.420);
	vec3 escuro = vec3(0.725, 0.514, 0.184);
	vec3 cor = mix(claro, ouro, smoothstep(0.05, 0.6, y));
	cor = mix(cor, escuro, smoothstep(0.6, 1.0, y));
	if (!parado) {
		float t = mod(TIME, ciclo) / travessia;
		float x = local.x / max(tamanho.x, 1.0) + y * 0.18;
		float faixa = exp(-pow((x - (t * 1.6 - 0.3)) * 7.0, 2.0));
		cor = mix(cor, vec3(1.0, 0.985, 0.93), faixa * 0.85);
	}
	COLOR.rgb = cor;
}
