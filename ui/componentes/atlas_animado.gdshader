shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform sampler2D proximo_atlas : filter_linear, repeat_disable;
uniform vec4 recorte_atual;
uniform vec4 recorte_proximo;
uniform float fase : hint_range(0.0, 1.0);
varying vec4 tinta;

void vertex() {
	tinta = COLOR;
}

void fragment() {
	vec2 local = clamp((UV - recorte_atual.xy) / recorte_atual.zw, vec2(0.0), vec2(1.0));
	vec2 borda = 0.5 * TEXTURE_PIXEL_SIZE;
	vec2 atual_uv = clamp(UV, recorte_atual.xy + borda, recorte_atual.xy + recorte_atual.zw - borda);
	vec4 atual = texture(TEXTURE, atual_uv);
	vec4 cor = vec4(atual.rgb * atual.a, atual.a);
	if (fase > 0.0) {
		vec2 margem = 0.5 / vec2(textureSize(proximo_atlas, 0));
		vec2 proximo_uv = recorte_proximo.xy + mix(margem, recorte_proximo.zw - margem, local);
		vec4 proximo = texture(proximo_atlas, proximo_uv);
		cor = mix(cor, vec4(proximo.rgb * proximo.a, proximo.a), fase);
	}
	COLOR = vec4(cor.rgb * tinta.rgb * tinta.a, cor.a * tinta.a);
}
