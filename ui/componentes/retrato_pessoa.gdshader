shader_type canvas_item;

uniform vec4 cor : source_color = vec4(1.0);
uniform sampler2D mascara : repeat_disable, filter_linear;
uniform bool mascara_de_pele = false;
uniform float neutro = 0.65;
varying vec4 modulacao;

void vertex() {
	modulacao = COLOR;
}

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	float intensidade = mascara_de_pele ? texture(mascara, UV).a : 1.0;
	vec3 tom = original.rgb * cor.rgb / neutro;
	vec3 reflexo = pow(clamp(original.rgb, vec3(0.0), vec3(1.0)), vec3(3.0)) * 0.10;
	COLOR = vec4(mix(original.rgb, min(tom + reflexo, vec3(1.0)), intensidade), original.a) * modulacao;
}
