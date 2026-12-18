extends Node
## Barramento de sinais da lógica. A interface se conecta aqui para saber quando algo mudou.
## Lista oficial e significado de cada sinal: docs/CONTRATO.md, seção 5.

## Uma carreira nova foi criada e já está ativa. `resumo` = Jogo.resumo_carreira().
signal carreira_iniciada(resumo: Dictionary)
## Uma carreira foi carregada de um save e está ativa.
signal carreira_carregada(resumo: Dictionary)
## A carreira ativa foi gravada no espaço `slot`.
signal carreira_salva(slot: int)
## A lista de saves mudou (criação, gravação ou exclusão).
signal saves_mudaram(resumos: Array[Dictionary], ultimo_slot: int)
## O caixa da organização mudou.
## A bandeira da organização mudou (png_base64 = "" volta à arte padrão).
signal bandeira_mudou(png_base64: String)
signal dinheiro_mudou(valor: int)
## Uma dificuldade foi desbloqueada (ex.: "pesadelo").
signal dificuldade_desbloqueada(id: String)

# --- Etapa 2: tempo, elenco, mercado, técnico, finanças ---

## Um dia passou. `resumo` = Jogo.resumo_carreira().
signal dia_avancou(resumo: Dictionary)
## O elenco mudou (contratação, saída, renovação ou titulares). Releia Jogo.listar_elenco().
signal elenco_mudou()

# --- Agenda, treino e convivência (03/12) ---
## A agenda (modelo, turnos de um jogador ou campeões do X1) mudou.
signal agenda_mudou()
## Um jogador seu ficou indisposto (gripe, dor no punho...) e não treina nem joga por `dias`.
signal indisposicao(jogador_id: String, apelido: String, dias: int, motivo: String)
## Fim da semana (domingo): {"dia", "jogadores": [{"id", "apelido", "energia", "satisfacao", "carga", "indisposto", "motivo"}]}.
signal resumo_semana(resumo: Dictionary)
## Satisfação abaixo de 25: o jogador pede para sair (uma vez, até melhorar).
signal pede_para_sair(jogador_id: String, apelido: String)
## Um reserva venceu o titular da posição em duas partidas internas seguidas.
signal pede_vaga(jogador_id: String, apelido: String, posicao: String)
signal promessa_cumprida(jogador_id: String, apelido: String)
signal promessa_quebrada(jogador_id: String, apelido: String)
## Um Main ou Mono se desgastou e mudou de faixa (ex.: Mono virou Main). faixa = nome da nova faixa.
signal maestria_mudou_de_faixa(jogador_id: String, apelido: String, campeao_id: String, faixa: String)
## O técnico voltou do treino com o atributo melhorado.
signal tecnico_voltou_do_treino(atributo: String, valor: int)
## Um jogador entrou no elenco. `jogador` = resumo do jogador.
signal jogador_contratado(jogador: Dictionary)
## Um jogador saiu do elenco. motivo: "dispensado" | "contrato_encerrado".
signal jogador_saiu(jogador: Dictionary, motivo: String)
## Aviso de contrato perto do fim (90 e 7 dias). Vale para jogadores e técnico (`tipo`: "jogador" | "tecnico").
signal contrato_vencendo(pessoa: Dictionary, tipo: String, dias_restantes: int)
## O mercado de agentes livres foi renovado.
signal mercado_atualizado()
## Os candidatos do anúncio de técnico chegaram.
signal candidatos_chegaram(candidatos: Array[Dictionary])
## Um técnico foi contratado.
signal tecnico_contratado(tecnico: Dictionary)
## O técnico saiu. motivo: "dispensado" | "contrato_encerrado".
signal tecnico_saiu(tecnico: Dictionary, motivo: String)
## Os salários do mês foram pagos (total em reais).
signal salarios_pagos(total: int)
## Não havia dinheiro para os salários. `devido` acumula os meses em atraso.
signal salarios_atrasados(devido: int, meses: int)

# --- Economia ---

## A verba mensal da liga foi recebida.
signal verba_recebida(valor: int)
## Um empréstimo foi contratado. `emprestimo` = Jogo.estado_emprestimo().
signal emprestimo_contratado(emprestimo: Dictionary)
## Uma parcela foi paga. `restantes` = parcelas que faltam.
signal parcela_paga(valor: int, restantes: int)
## Não havia dinheiro para a parcela. `divida_atrasada` já inclui a multa.
signal parcela_atrasada(divida_atrasada: int, parcelas_atrasadas: int)
## O empréstimo terminou (última parcela paga ou quitado antes).
signal emprestimo_quitado()
## A organização faliu e a carreira terminou. `resumo` = Jogo.resumo_carreira().
## Saiu um patch novo de Crystal Legends (a cada 180 dias). A força dos campeões não é informada.
signal patch_novo(numero: int)
## O draft mudou (ação do jogador ou da IA). estado = Jogo.estado_draft().
signal draft_mudou(estado: Dictionary)
## O draft terminou: estado final com as posições de cada campeão.
signal draft_concluido(estado: Dictionary)
## Uma partida foi simulada. partida = linha do tempo completa (ver docs/CONTRATO.md, seção 2.7).
signal partida_simulada(partida: Dictionary)
signal falencia(resumo: Dictionary)

# --- Etapa 6: liga, rivais e mercado entre times ---

## Hoje tem jogo oficial seu (liga ou série). compromisso = Jogo.proximo_compromisso().
signal dia_de_jogo(compromisso: Dictionary)
## Você passou de um dia de jogo sem jogar: o técnico jogou no automático. jogo = jogo da liga ou série (formato de Jogo.estado_liga()).
signal jogo_automatico(jogo: Dictionary)
## Jogos da fase de pontos aconteceram numa liga ("regional" | "nacional"). Releia Jogo.estado_liga().
signal rodada_jogada(nivel: String)
## A fase de pontos terminou e as semifinais foram sorteadas.
signal playoffs_definidos(nivel: String)
## Uma série sua terminou. serie = formato de Jogo.estado_liga()["series"].
signal serie_encerrada(serie: Dictionary)
## As duas ligas fecharam a etapa. resumo = {"ano", "etapa", "ligas": {nivel: {"classificacao", "campeao", "vice"}}, "sobem", "caem"}.
signal etapa_encerrada(resumo: Dictionary)
## Sua organização mudou de liga. motivo: "acesso" | "rebaixamento".
signal liga_mudou(nivel: String, motivo: String)
## O cansaço do técnico passou do ponto em que ele começa a render menos.
signal tecnico_cansado(cansaco: int)
## O técnico chegou a 100 de cansaço e saiu de férias forçadas (sem ele por "dias").
signal tecnico_esgotado(dias: int, volta_no_dia: int)
## Você mandou o técnico de férias.
signal tecnico_saiu_de_ferias(dias: int, volta_no_dia: int)
## O técnico voltou das férias, descansado (cansaço zerado).
signal tecnico_voltou_das_ferias(forcadas: bool)
## Chegaram propostas de patrocínio (lista igual a Jogo.patrocinio()["propostas"]).
signal patrocinio_propostas(propostas: Array)
## Você assinou com um patrocinador (contrato igual a Jogo.patrocinio()["atual"]).
signal patrocinio_assinado(contrato: Dictionary)
## O patrocínio acabou. motivo: "fim_do_contrato" | "rompido".
signal patrocinio_encerrado(contrato: Dictionary, motivo: String)
## Novo convite ou acontecimento esperando sua escolha (igual a um item de Jogo.eventos_pendentes()).
signal evento_novo(evento: Dictionary)
## O elenco foi ao bootcamp (volta no dia seguinte a "ate").
signal bootcamp_iniciado(ate: int)
## O bootcamp acabou: elenco com energia cheia.
signal bootcamp_encerrado(janela: String)
## O Mundial do ano foi montado (fim da etapa 2). estado = Jogo.estado_mundial().
signal mundial_definido(estado: Dictionary)
## O Mundial passou de fase: "suica" | "mata_mata".
signal mundial_fase(fase: String)
## O Mundial acabou. resumo = item de Jogo.historico_mundial().
signal mundial_encerrado(resumo: Dictionary)
## Você recebeu um prêmio em dinheiro (campeão ou vice).
signal premio_recebido(valor: int, descricao: String)
## Um rival fez proposta por um jogador seu. proposta = item de Jogo.listar_propostas().
signal proposta_recebida(proposta: Dictionary)
## Uma proposta venceu sem resposta (e o jogador ficou).
signal proposta_expirou(proposta: Dictionary)
## Um jogador seu foi vendido (proposta aceita, ou multa paga e ele quis ir).
signal jogador_vendido(proposta: Dictionary)
## Fim de temporada (dia 331): quem se aposentou, incluindo jogadores com contrato que tinham anunciado a
## aposentadoria: [{"id", "apelido", "idade", "time"}] ("time" vazio para agente livre).
signal aposentadorias(jogadores: Array[Dictionary])
## Dia 1 do ano: jogadores que avisam que se aposentam no fim desta temporada. Cada item: {"id", "apelido",
## "idade" (no fim da temporada), "time" (id do time, "jogador" para o seu, "" para agente livre)}.
signal aposentadoria_anunciada(jogadores: Array[Dictionary])
## Um jogador foi renomeado (Jogo.renomear_jogador). Vale para qualquer jogador do mundo.
signal jogador_renomeado(jogador_id: String, apelido: String, nome_real: String)

## Vida do clube (08/12). A caixa de entrada mudou (mensagem nova, lida ou respondida).
signal caixa_mudou()
## Depois de um jogo oficial seu, a coletiva de hoje ficou disponível (Jogo.coletiva()).
signal coletiva_aberta(coletiva: Dictionary)
