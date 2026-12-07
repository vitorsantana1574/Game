extends RefCounted
## Durações em segundos e a mesma curva cúbica para toda a apresentação.

const BOTAO: float = 0.15
const PAINEL: float = 0.27
const TELA: float = 0.46
const CASCATA: float = 0.035
const ARQUIVO: String = "user://preferencias_apresentacao.cfg"


static func reduzido() -> bool:
	var config: ConfigFile = ConfigFile.new()
	return config.load(ARQUIVO) == OK and bool(config.get_value("movimento", "reduzido", false))


static func configurar_reducao(ativa: bool) -> Error:
	var config: ConfigFile = ConfigFile.new()
	config.load(ARQUIVO)
	config.set_value("movimento", "reduzido", ativa)
	return config.save(ARQUIVO)


static func velocidade() -> float:
	var config: ConfigFile = ConfigFile.new()
	if config.load(ARQUIVO) != OK:
		return 1.0
	return clampf(float(config.get_value("movimento", "velocidade", 1.0)), 0.75, 1.5)


static func configurar_velocidade(valor: float) -> Error:
	var config: ConfigFile = ConfigFile.new()
	config.load(ARQUIVO)
	config.set_value("movimento", "velocidade", clampf(valor, 0.75, 1.5))
	return config.save(ARQUIVO)


static func criar(alvo: Node, entrada: bool = true) -> Tween:
	return alvo.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if entrada else Tween.EASE_IN)


static func entrada(alvo: Control, tempo: float = PAINEL, origem: Vector2 = Vector2.INF) -> Tween:
	var leve: bool = reduzido()
	alvo.modulate.a = 0.18
	var tween: Tween = criar(alvo).set_parallel(true)
	var duracao: float = minf(0.6, tempo / velocidade())
	tween.tween_property(alvo, "modulate:a", 1.0, duracao)
	if not leve and origem.is_finite():
		alvo.pivot_offset = origem
		alvo.scale = Vector2(0.96, 0.96)
		tween.tween_property(alvo, "scale", Vector2.ONE, duracao)
	return tween


static func entrada_lista(itens: Array[Node], itens_por_linha: int = 1) -> void:
	var fator: float = velocidade()
	for i: int in range(itens.size()):
		var item: Control = itens[i] as Control
		if not item:
			continue
		item.modulate.a = 0.25
		var atraso: float = floorf(float(i) / maxi(1, itens_por_linha)) * CASCATA
		criar(item).tween_property(item, "modulate:a", 1.0, BOTAO / fator).set_delay(minf(atraso / fator, 0.36))


static func contar(alvo: Control, anterior: int, atual: int, escrever: Callable) -> Tween:
	var animacao: Tween = criar(alvo)
	animacao.tween_method(func(valor: float) -> void: escrever.call(roundi(valor)), float(anterior), float(atual), PAINEL / velocidade())
	return animacao
