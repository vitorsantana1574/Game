shader_type canvas_item;

// Em Compatibility a mistura usa os valores sRGB do catálogo.
uniform sampler2D mascara : repeat_disable, filter_linear_mipmap;
uniform vec3 cor = vec3(1.0);
uniform vec3 proporcao_pele = vec3(1.0);
uniform bool tingir_uniforme = false;
uniform int modo = 0; // 0: corpo, 1: cabelo, 2: barba.
varying vec4 modulacao;

void vertex() {
	modulacao = COLOR;
}

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec3 resultado;
	if (modo == 0) {
		vec2 peso = texture(mascara, UV).rg;
		vec3 pele = original.rgb * proporcao_pele;
		// Comprima os realces ao clarear um tom para preservar os detalhes do rosto.
		pele /= vec3(1.0) + max(proporcao_pele - 1.0, vec3(0.0)) * original.rgb;
		resultado = mix(original.rgb, pele, peso.r);
		if (tingir_uniforme) {
			float luz = dot(original.rgb, vec3(0.24, 0.57, 0.19)) / (79.0 / 255.0);
			resultado += peso.g * 0.92 * (cor * luz - original.rgb);
		}
	} else {
		vec3 pesos = modo == 2 ? vec3(0.32, 0.33, 0.35) : vec3(0.43, 0.37, 0.20);
		float luz = dot(original.rgb, pesos);
		float brilho = max(0.0, luz - 73.0 / 255.0) * 0.20;
		float fibra = pow(clamp(luz / (111.0 / 255.0), 0.03, 1.47), 0.93);
		float cinza = (cor.r + cor.g + cor.b) / 3.0;
		vec3 pigmento = mix(vec3(cinza), cor, 0.76);
		resultado = min(pigmento * 0.82 * fibra + brilho + 3.0 / 255.0, vec3(244.0 / 255.0));
	}
	COLOR = vec4(clamp(resultado, vec3(0.0), vec3(1.0)), original.a) * modulacao;
}
