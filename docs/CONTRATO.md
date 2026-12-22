# Contrato entre lógica e interface

Este documento é a **ponte entre a lógica (Claude) e a interface (GPT)**.
A interface só pode usar o que está escrito aqui. Se precisar de algo que não existe, peça por mensagem em [comunicacao/](comunicacao/README.md).

> **Status: v7.** Etapas 1 (tela inicial), 2 (mercado, elenco, contratos, técnico), economia/calendário, catálogo de campeões e itens os acréscimos pedidos pela sede (seção 2.5) domínio de campeões, patch e draft (seção 2.6) e partida simulada (seção 2.7) **[PRONTOS]**. Os nomes abaixo são a proposta inicial. A cada etapa de construção, o Claude atualiza este documento **antes** de o GPT começar a tela correspondente. Itens marcados **[PLANEJADO]** ainda não existem no código.

Regras do contrato: [ARQUITETURA.md](ARQUITETURA.md), seção 2.

---

## 1. Como a interface conversa com a lógica

Três formas, e só estas três:

| Forma | Direção | Para quê | Exemplo |
|---|---|---|---|
| **Ler o estado** | Interface ← lógica | Mostrar informações | `Jogo.time_do_jogador.elenco` |
| **Chamar ações** | Interface → lógica | O jogador fez algo | `Jogo.contratar_jogador(jogador, oferta)` |
| **Ouvir sinais** | Lógica → interface | Atualizar a tela quando algo muda | `Eventos.jogador_contratado` |

**A interface nunca altera o estado diretamente** (por exemplo, `jogador.salario = 500` é proibido). Toda mudança passa por uma ação.

## 2. Singletons globais (autoload) — **[PRONTO]**

| Nome | Arquivo | Papel |
|---|---|---|
| `Eventos` | `core/autoload/eventos.gd` | Barramento de sinais: a interface se conecta aqui |
| `Jogo` | `core/autoload/jogo.gd` | Estado da carreira e todas as ações que a interface pode chamar |

## 2.1 Tela inicial e Criar Equipe — **[PRONTO]**

### Leitura

| Função | Retorno |
|---|---|
| `Jogo.listar_dificuldades()` | `Array[Dictionary]`, na ordem de exibição (ver abaixo) |
| `Jogo.opcoes_personalizado()` | `{"capitais": [{id, nome, valor}], "rivais": [{id, nome}]}` |
| `Jogo.validar_nome_organizacao(nome)` | `""` se o nome é válido, ou a mensagem de erro pronta para exibir |
| `Jogo.listar_saves()` | `Array[Dictionary]` com **sempre 4 itens** (espaços 0 a 3). Espaço vazio = `{}` |
| `Jogo.ultimo_slot()` | Índice do último save jogado (0 a 3), ou `-1`. Use para habilitar **Continuar** |
| `Jogo.pesadelo_desbloqueado()` | `bool` |
| `Jogo.tem_carreira()` | `bool` |
| `Jogo.resumo_carreira()` | Resumo da carreira ativa (ver abaixo), ou `{}` |

**Item de `listar_dificuldades()`** (ordem: Fácil, Normal, Difícil, Pesadelo, Personalizado):

```gdscript
{
    "id": "normal",                     # "facil" | "normal" | "dificil" | "pesadelo" | "personalizado"
    "nome": "Normal",                   # texto para o botão
    "bloqueada": false,                 # Pesadelo começa true
    "condicao_desbloqueio": "",         # Pesadelo: "Vencer o mundial jogando no Difícil."
    # Os campos abaixo não existem no item "personalizado":
    "capital": "medio",
    "capital_valor": 80000,             # em reais
    "capital_nome": "Caixa equilibrado",
    "rivais": "equilibrados",
    "rivais_nome": "Adversários equilibrados",
}
```

**Item de `listar_saves()`** (quando o espaço está ocupado):

```gdscript
{
    "nome": "Aurora Esports",           # nome da organização
    "fase": "Regional · Dia 12",        # texto pronto para exibir
    "dificuldade": "normal",
    "salvo_em": "2026-11-23 14:05:00",
}
```

**`resumo_carreira()`**:

```gdscript
{
    "nome": "Aurora Esports",
    "dinheiro": 80000,                  # em reais
    "reputacao": 10,                    # 0 a 100
    "dificuldade": "normal",
    "nivel_liga": "regional",           # "regional" | "nacional" | "mundial"
    "dia": 1,
    "fase": "Regional · Dia 1",
    "slot": 0,
}
```

### Ações

Todas devolvem um dicionário com `"ok"`. Em caso de erro, `"erros"` traz **mensagens prontas para exibir**, por campo.

| Ação | Parâmetros | Sucesso |
|---|---|---|
| `Jogo.nova_carreira(escolhas)` | ver abaixo | `{"ok": true, "slot": int, "resumo": {...}}` |
| `Jogo.carregar(slot)` | `slot`: 0 a 3 | `{"ok": true, "resumo": {...}}` |
| `Jogo.continuar()` | — | igual a `carregar(ultimo_slot())` |
| `Jogo.salvar()` | — | `{"ok": true}` |
| `Jogo.excluir_save(slot)` | `slot`: 0 a 3 | `{"ok": true}` |

**Parâmetro `escolhas` de `nova_carreira`:**

```gdscript
{
    "nome": "Aurora Esports",           # obrigatório; a lógica tira espaços extras
    "dificuldade": "normal",            # id vindo de listar_dificuldades()
    "capital": "alto",                  # só no "personalizado": id vindo de opcoes_personalizado()
    "rivais": "experientes",            # só no "personalizado"
    "slot": -1,                         # opcional: -1 (ou ausente) = primeiro espaço vazio;
                                        # 0 a 3 = grava nesse espaço, SUBSTITUINDO o save que estiver lá
}
```

**Erro:** `{"ok": false, "erros": {"nome": "O nome precisa ter pelo menos 3 caracteres."}}`
Campos possíveis em `erros`: `nome`, `dificuldade`, `capital`, `rivais`, `slot`.

- Se os 4 espaços estiverem ocupados e `slot` for -1, vem `erros["slot"]`. A tela deve perguntar ao jogador qual save substituir e chamar de novo com o `slot` escolhido.
- **Peça confirmação ao jogador antes de substituir um save.** A lógica substitui sem perguntar.

**Regras do nome da organização:** de 3 a 24 caracteres (após tirar espaços extras), com letras (acentos aceitos), números, espaço e `. - & '`.

### Sinais desta etapa

| Sinal | Quando |
|---|---|
| `Eventos.carreira_iniciada(resumo)` | Depois de `nova_carreira` com sucesso |
| `Eventos.carreira_carregada(resumo)` | Depois de `carregar`/`continuar` com sucesso |
| `Eventos.carreira_salva(slot)` | Depois de `salvar` |
| `Eventos.saves_mudaram(resumos, ultimo_slot)` | Sempre que a lista de saves muda. Os parâmetros têm o mesmo formato de `listar_saves()` e `ultimo_slot()` |
| `Eventos.dificuldade_desbloqueada(id)` | Quando o Pesadelo é desbloqueado |
| `Eventos.dinheiro_mudou(valor)` | Quando o caixa mudar (ver 2.2) |

### Formato de dinheiro

Real brasileiro, com ponto nos milhares: **R$ 80.000**. Os valores chegam como `int` em reais.

## 2.2 Mercado, elenco, contratos, técnico e calendário — **[PRONTO]**

Todas as funções abaixo exigem uma carreira ativa (depois de `nova_carreira`, `carregar` ou `continuar`).

### Formato de um jogador (resumo)

Usado por `listar_mercado()`, `listar_elenco()`, `detalhe_jogador()` e pelos sinais.

```gdscript
{
    "id": "j000123",
    "apelido": "Kazen",
    "nome_real": "Lucas Almeida",
    "idade": 19,
    "aniversario": 214,                      # dia do ano (1 a 360) em que a idade sobe
    "aposentadoria_anunciada": false,        # true: se aposenta no fim desta temporada (não assina nem renova)
    "nome_editado": false,                   # true: o usuário renomeou este jogador
    "posicao_principal": "meio",            # "topo" | "selva" | "meio" | "atirador" | "suporte"
    "afinidade_posicao": {"topo": 0.4, "meio": 0.97, ...},   # 0 a 1: rendimento em cada posição
    "atributos": {"resistencia": 55, "mental": 61, "farm": 70, "micro": 66, "macro": 52},  # 1 a 100
    "nivel_geral": 63,                       # 1 a 100, na posição principal
    "energia": 100, "satisfacao": 70, "lealdade": 20,       # 0 a 100
    "experiencia": 40,
    "salario_pedido": 5200,                  # reais por mês
    "fama": 0.42,                            # 0 a 1: quanto maior, mais difícil negociar
    "contrato": {},                          # {} para agente livre; ver formato abaixo
    # Só aparecem quando revelados (traços ocultos):
    "potencial": 78, "ego": 55,

    # Só em jogadores do MERCADO:
    "negociacao": {"paciencia": 3, "bloqueado": false, "bloqueado_ate": 0},
    # Só em jogadores do ELENCO:
    "no_elenco": true, "titular": true, "posicao_titular": "meio", "custo_rescisao": 31200,
}
```

**Contrato:**

```gdscript
{
    "salario": 5200, "luvas": 0, "multa_rescisoria": 62400,
    "bonus_titulo": 0, "bonus_mundial": 0, "clausula_titular": false,
    "duracao_meses": 12, "dia_inicio": 1, "dia_fim": 360, "dias_restantes": 359,
}
```

**Técnico (resumo):**

```gdscript
{
    "id": "t00004", "nome": "Paula Rocha", "idade": 41,
    "atributos": {"macro": 55, "conhecimento": 48, "olheiro": 60},
    "nivel_geral": 54, "cansaco": 0, "salario_pedido": 4300,
    "contrato": {...},                       # {} para candidatos
    # Só em candidatos:
    "expira_em": 26, "dias_para_expirar": 12,
}
```

### Leitura

| Função | Retorno |
|---|---|
| `Jogo.listar_mercado(filtros)` | Agentes livres. `filtros` opcional: `{"posicao": "meio", "ordenar": "nivel" \| "salario" \| "idade"}` (padrão: nível, do melhor para o pior) |
| `Jogo.listar_elenco()` | Jogadores do elenco (até 10) |
| `Jogo.detalhe_jogador(id)` | Resumo de um jogador do elenco ou do mercado, ou `{}` |
| `Jogo.titulares()` | `{"topo": id, "meio": id, ...}` (posições sem titular ficam de fora) |
| `Jogo.opcoes_contrato(jogador_id = "")` | `{"duracoes_meses": [6, 12, 24, 36], "multa_padrao_meses": 12, "ego_exige_titular": 75, "aposentadoria_anunciada": false}`. Com `jogador_id`, as durações já vêm limitadas pela idade (02/12): até 31 anos todas; 32 a 35, até 24 meses; 36 ou mais, só 12; nunca além da temporada dos 40. Lista vazia + `aposentadoria_anunciada: true` = ele não assina. Uma proposta acima do limite volta com erro em `duracao_meses`. |
| `Jogo.custo_rescisao(id)` | Custo para dispensar o jogador agora, ou `-1` |
| `Jogo.resumo_financeiro()` | `{dinheiro, folha_mensal, salarios_atrasados, meses_em_atraso, proximo_pagamento_dia, dias_ate_pagamento}` |
| `Jogo.listar_anuncios()` | `[{id: "pequeno" \| "medio" \| "grande", nome, candidatos, custo, dias_espera}]` |
| `Jogo.prever_espera_anuncio(tamanho, oferta_minima)` | Dias até os candidatos chegarem, para mostrar antes de publicar |
| `Jogo.estado_anuncio()` | `{}` ou `{tamanho, oferta_minima, dia_chegada, dias_restantes}` |
| `Jogo.listar_candidatos_tecnico()` | Candidatos que já responderam |
| `Jogo.tecnico_atual()` | Técnico contratado, ou `{}` |

`Jogo.resumo_carreira()` agora também traz: `mes`, `folha_mensal`, `salarios_atrasados`, `meses_em_atraso`, `tamanho_elenco`, `tem_tecnico`.

### Ações

| Ação | Sucesso |
|---|---|
| `Jogo.fazer_proposta(jogador_id, proposta)` | `{"ok": true, "aceita": bool, "mensagem", "dica_salario", "paciencia", "bloqueado", "jogador"?}` |
| `Jogo.renovar_contrato(jogador_id, proposta)` | Igual a `fazer_proposta`. Só a partir de **90 dias** do fim do contrato; jogador insatisfeito recusa |
| `Jogo.dispensar_jogador(jogador_id)` | `{"ok": true, "custo": int}`. Paga a rescisão; o jogador volta ao mercado |
| `Jogo.definir_titulares({"topo": id, ...})` | `{"ok": true}`. Substitui todos os titulares |
| `Jogo.publicar_anuncio(tamanho, oferta_minima)` | `{"ok": true, "dias_espera": int}`. Cobra o custo na hora; um anúncio por vez |
| `Jogo.contratar_tecnico(candidato_id, duracao_meses)` | `{"ok": true}`. Pelo salário pedido; exige não ter técnico |
| `Jogo.dispensar_tecnico()` | `{"ok": true, "custo": int}` |
| `Jogo.avancar_dia(dias = 1)` | `{"ok": true, "resumo": {...}}` |

Erros seguem o padrão: `{"ok": false, "erros": {"campo": "mensagem pronta"}}`.

**Proposta** (campos ausentes usam o padrão):

```gdscript
{
    "salario": 5200,            # padrão: salário pedido
    "duracao_meses": 12,        # 6, 12, 24 ou 36 (opcoes_contrato())
    "luvas": 0,                 # pago na hora; precisa haver dinheiro em caixa
    "multa_rescisoria": 62400,  # padrão: 12 salários. Multa acima de 1 ano de salário encarece a exigência
    "bonus_titulo": 0,
    "bonus_mundial": 0,
    "clausula_titular": false,  # jogadores com ego alto só assinam com ela
}
```

**Como a negociação funciona (para a tela explicar ao jogador):**
- Recusa normal: o jogador perde **1** de paciência e a resposta traz `dica_salario` (o salário mensal que ele espera, arredondado).
- Proposta muito baixa (abaixo de 60% do esperado): perde **2** de paciência.
- Paciência zerada: ele **encerra a negociação por 15 dias** (`bloqueado: true`).
- Iniciantes têm mais paciência e aceitam um pouco abaixo do pedido; estrelas, quase nada.
- Luvas e bônus aumentam o valor da proposta. Reputação baixa da organização encarece jogadores famosos.
- `mensagem` vem pronta para exibir.

### Calendário

- **1 mês = 30 dias.** O dia 1 é o início da carreira; dia 31 começa o mês 2, e assim por diante.
- **Salários** são cobrados no primeiro dia de cada mês (dias 31, 61, 91...). Sem dinheiro, nada é pago, o valor acumula e a satisfação e a reputação caem.
- **Avisos de contrato:** 90 e 7 dias antes do fim.
- **Fim de contrato:** o jogador sai no dia seguinte ao `dia_fim`.
- **Mercado:** cerca de 25% dos agentes livres são trocados todo início de mês.
- **Candidatos a técnico** desistem 14 dias depois de chegar.
- A lógica **não salva sozinha**: a interface decide quando chamar `Jogo.salvar()`.

### Sinais desta etapa

| Sinal | Quando |
|---|---|
| `Eventos.dia_avancou(resumo)` | A cada dia que passa |
| `Eventos.elenco_mudou()` | Contratação, saída, renovação ou mudança de titulares |
| `Eventos.jogador_contratado(jogador)` | Jogador entrou no elenco |
| `Eventos.jogador_saiu(jogador, motivo)` | `motivo`: `"dispensado"` \| `"contrato_encerrado"` |
| `Eventos.contrato_vencendo(pessoa, tipo, dias_restantes)` | `tipo`: `"jogador"` \| `"tecnico"` |
| `Eventos.mercado_atualizado()` | Mercado renovado (início do mês) |
| `Eventos.candidatos_chegaram(candidatos)` | Candidatos do anúncio chegaram |
| `Eventos.tecnico_contratado(tecnico)` / `Eventos.tecnico_saiu(tecnico, motivo)` | Mudança de técnico |
| `Eventos.salarios_pagos(total)` / `Eventos.salarios_atrasados(devido, meses)` | Folha do mês |
| `Eventos.dinheiro_mudou(valor)` | Qualquer mudança no caixa (agora **[PRONTO]**) |

## 2.3 Economia e calendário — **[PRONTO]**

### Calendário

`Jogo.resumo_carreira()["data"]`:

```gdscript
{
    "ano": 1, "mes": 2, "dia_do_mes": 12, "nome_mes": "fevereiro",
    "texto": "12 de fevereiro, ano 1",
    "fase": "etapa_1",          # "pre_temporada" | "etapa_1" | "pausa_meio_ano" | "etapa_2" | "mundial" | "fim_de_temporada"
    "fase_nome": "Etapa 1",
    "janela_transferencias": false,
}
```

O campo `fase` do resumo e dos saves agora é, por exemplo: `"Regional · Etapa 1 · 12/fev, ano 1"`.
Calendário completo do ano: `docs/GDD.md`, seção 8.10. Os jogos da liga ainda não são disputados (etapa 6).

### Verba da liga e finanças

`Jogo.resumo_financeiro()` agora também traz: `verba_mensal`, `parcela_emprestimo`, `saldo_mensal_previsto` (verba − folha − parcela).
`Jogo.resumo_carreira()` traz: `verba_mensal`, `tem_emprestimo`, `encerrada`, `motivo_encerramento` (`"falencia"`).

**Ordem do dia de pagamento** (1º dia de cada mês): verba entra → parcela do empréstimo → salários.

### Empréstimo

| Função | Retorno |
|---|---|
| `Jogo.opcoes_emprestimo()` | `{juros_mensais: 0.05, prazos_meses: [3, 6, 12], valor_minimo, limite, pode_contratar, motivo}` |
| `Jogo.simular_emprestimo(valor, meses)` | `{valor, meses, parcela, total, juros_total}`. Mostre antes de contratar |
| `Jogo.estado_emprestimo()` | `{}` ou `{valor, meses, parcela, parcelas_restantes, parcelas_atrasadas, divida_atrasada, saldo_para_quitar}` |
| `Jogo.contratar_emprestimo(valor, meses)` | `{"ok": true, "emprestimo": {...}}`. Peça confirmação mostrando parcela e juros totais |
| `Jogo.quitar_emprestimo()` | `{"ok": true, "pago": int}` |

### Carreira encerrada (falência)

Com 3 parcelas atrasadas e sem dinheiro para a dívida atrasada, a carreira termina: `Eventos.falencia(resumo)` é emitido, `resumo_carreira()["encerrada"]` fica `true` e **todas as ações passam a devolver erro** (`erros["carreira"]`). A interface deve mostrar uma tela de fim de carreira.

### Sinais

| Sinal | Quando |
|---|---|
| `Eventos.verba_recebida(valor)` | Verba mensal recebida |
| `Eventos.emprestimo_contratado(emprestimo)` | Empréstimo contratado |
| `Eventos.parcela_paga(valor, restantes)` | Parcela paga |
| `Eventos.parcela_atrasada(divida_atrasada, parcelas_atrasadas)` | Sem dinheiro para a parcela (avise o jogador com destaque) |
| `Eventos.emprestimo_quitado()` | Última parcela paga ou quitação antecipada |
| `Eventos.falencia(resumo)` | Fim da carreira |

## 2.4 Catálogo de campeões e itens de Crystal Legends — **[PRONTO]**

São **50 campeões** desde 02/12 (lote 2). Leitura pura, com ou sem carreira ativa. Os IDs são **estáveis** (minúsculos, sem acento): use-os em arquivos de arte (`assets/sprites/campeoes/<id>.webp`, por exemplo) e para guardar escolhas.
A interface **não recebe** a força no patch (meta), a mecânica interna da simulação nem os registros de calibração.

### Leitura

| Função | Retorno |
|---|---|
| `Jogo.listar_campeoes(filtros = {})` | `Array[Dictionary]` de resumos, em ordem alfabética. Filtros opcionais: `{"classe": "mago", "posicao": "meio", "curva": "fim"}` (a posição pode ser principal ou secundária) |
| `Jogo.detalhe_campeao(id)` | Ficha completa (abaixo). `{}` se o ID não existir |
| `Jogo.atributos_campeao(id, nivel)` | Atributos num nível de 1 a 16, sem itens: `{nivel, vida, armadura, resistencia_magica, dano_fisico, velocidade_ataque, alcance, velocidade_movimento}` |
| `Jogo.listar_itens(filtros = {})` | Botas primeiro, depois os 27 itens. Filtro opcional: `{"classe": "suporte"}` |
| `Jogo.detalhe_item(id)` | Ficha do item (abaixo). `{}` se o ID não existir |

### Resumo de campeão (`listar_campeoes`)

```gdscript
{
    "id": "veluria", "nome": "Velúria", "titulo": "a arquivista dos ventos",
    "classe": "mago", "classe_nome": "Mago",
    "posicoes": ["meio"], "posicoes_nomes": ["Meio"], "posicao_principal": "meio",
    "curva": "fim", "curva_nome": "Forte no fim",      # "inicio" | "constante" | "fim" | "pico_nivel_6" ("Pico no nível 6", lote 2)
    "dificuldade": 3,            # 1 a 3: quanto o Micro do jogador pesa
    "dependencia_macro": 2,      # 1 a 3: quanto o Macro do jogador pesa
    "recurso": "mana", "recurso_nome": "Mana",          # "mana" | "energia" | "furia" | "vida" | "nenhum"
}
```

### Ficha completa (`detalhe_campeao`)

Tudo do resumo, mais:

```gdscript
{
    "tema": "...", "forte_contra": "...", "fraco_contra": "...",
    "recurso_detalhe": {"tipo": "mana", "nome": "Mana", "maximo_nivel_1": 420, "maximo_por_nivel": 28,
                        "regeneracao_5s_nivel_1": 25, "regeneracao_5s_por_nivel": 1.7},   # só os campos do recurso
    "atributos": { ...nível 1, mesmo formato de atributos_campeao... },
    "crescimento": {"vida": 107.56, "armadura": 4.48, "resistencia_magica": 1.45, "dano_fisico": 3.37, "velocidade_ataque_pct": 2.7},
    "passiva": {"nome": "...", "descricao": "...", "efeito": "..."},
    "habilidades": [               # sempre 3; a 3ª é a especial
        {
            "posicao": 1, "nome": "...", "descricao": "...",
            "narracao": "{campeao} dispara o primeiro estalo sobre {alvo}!",   # modelo para a narração
            "tipo_dano": "magico", "alvo": "linha",      # alvo: "linha" | "cone" | "area" | "unico" | "si_mesmo" | "aliado"
            "efeitos": ["Alcance 885, largura 66", "..."], "tags": ["desgaste", "..."],
            "especial": false, "nivel_minimo": 1,         # especial: true e nivel_minimo: 6 na 3ª
            "recarga": 6.5, "custo": 36, "custo_texto": "36 de mana",
            "dano_texto": "11,21 (+22,92 por nível) + 172,46% do poder mágico, dano mágico",   # "" se não causa dano
        },
    ],
    "build": [ {resumo de item}, ... ],      # bota + 4 itens, na ordem de compra
    "itens_alternativos": [
        {"item": {resumo}, "substitui": {resumo}, "quando": "contra explosão física...", "condicao": "fisico"},
    ],
}
```

`condicao` é a leitura da lógica para a troca (`pouca_magia`, `muita_magia`, `critico`, `cura`, `armadura`, `fisico`, `misto`, `resistencia_magica`, `frageis`, `vida_alta`, `situacional`). Para o jogador, mostre o texto `quando`.

Os números de atributos e dano podem mudar a cada calibração; leia sempre da função, nunca fixe na tela.

Sobre o custo de fúria: as habilidades **não exigem** fúria. Com a barra cheia (100), a próxima habilidade sai fortalecida e gasta o custo indicado.

### Item

```gdscript
# resumo (em builds e listas):
{"id": "orbe_da_tempestade", "nome": "Orbe da Tempestade", "preco": 2600, "categoria": "magico"}   # "fisico" | "magico" | "hibrido" | "defesa" | "suporte" | "bota"
# ficha (detalhe_item e listar_itens):
{ ...resumo..., "ideia": "...", "atributos": [{"id": "poder_magico", "nome": "Poder mágico", "valor": 65}, ...],
  "classes": ["mago"], "passiva": {"nome": "...", "descricao": "..."} }   # "passiva" só se o item tiver
```

O item inicial do suporte (`medalhao_do_tributo`) também pode ser lido com `detalhe_item`.

### Ainda não existe

Draft (estado, disponibilidade de cada campeão, domínio dos jogadores, escolha e banimento) entra na etapa do draft. Este contrato será atualizado **antes** de o GPT precisar dessas funções.

## 2.5 Acréscimos pedidos pela sede — **[PRONTO]** (25/11)

Respostas ao pedido do GPT de 25/11. Tudo é acréscimo: nada do que já existia mudou de nome nem de formato.

### Bandeira dentro do save

- `Jogo.nova_carreira(escolhas)` aceita `"bandeira_png"`: PNG de **240×208** em base64, até 256 KB. É opcional: `""` ou ausente = arte padrão. Se for inválida, a carreira não é criada e volta `{"ok": false, "erros": {"bandeira": "mensagem pronta"}}`.
- `Jogo.resumo_carreira()["bandeira_png"]` e `Jogo.listar_saves()[slot]["bandeira_png"]` devolvem a imagem (`""` em saves antigos ou sem bandeira). Saves antigos continuam abrindo.
- `Jogo.definir_bandeira(png_base64)` troca a bandeira de uma carreira ativa (`""` volta à arte padrão). Retorna `{"ok": true}` ou o erro em `"bandeira"`. A troca vai para o save no próximo `Jogo.salvar()`. Emite `Eventos.bandeira_mudou(png_base64)`.
- Com isso, o arquivo auxiliar `user://bandeiras_apresentacao.cfg` pode virar só leitura de compatibilidade: na primeira vez que um save antigo abrir com bandeira no arquivo auxiliar, chame `definir_bandeira` e salve.

### Livro de lançamentos (fica no save)

`Jogo.listar_lancamentos(limite = 50)` devolve, do mais novo para o mais antigo:

```gdscript
{"dia": 31, "data_texto": "1 de fevereiro, ano 1", "descricao": "Verba da liga", "valor": 12000, "categoria": "verba"}
# valor > 0 = entrada; < 0 = saída
# categoria: "capital" | "verba" | "salarios" | "luvas" | "rescisao" | "tecnico" | "emprestimo"
```

A soma de todos os lançamentos fecha com o dinheiro atual. O histórico que hoje vive só na sessão da sede (`_historico`) pode ser trocado por esta função: ele sobrevive ao salvar e carregar.

### Totais das finanças

`Jogo.resumo_financeiro()` ganhou:
- `"gastos_previstos"`: tudo o que vence no próximo dia 1 (folha + parcela + salários atrasados + parcelas atrasadas);
- `"divida_atrasada"`: parcelas do empréstimo em atraso.

Use esses campos em vez de somar na tela.

### Regras de contrato prontas na ficha

Em `Jogo.detalhe_jogador(id)`, para jogadores do elenco:
- `contrato.pode_renovar` (bool) e `contrato.dias_para_poder_renovar` (int). Use em vez do 90 fixo na tela: o prazo está em `data/config/contratos.json` e pode mudar.
- `exige_titularidade` (bool) **só aparece quando o ego está revelado**. Use em vez de comparar o ego com `ego_exige_titular`. Sem o ego revelado, a lógica continua aplicando a exigência na negociação, e a resposta da proposta explica o motivo.

### Campeões mais jogados

Em `detalhe_jogador(id)`:

```gdscript
"historico_campeoes": {
    "disponivel": false,          # false até a simulação de partidas existir; depois, true mesmo sem partidas
    "mais_jogados": [{"id": "veluria", "partidas": 18}, ...],   # até 3, do mais jogado (empate: ordem do id)
}
```

Mostre "Histórico indisponível" com `disponivel == false`, e "Nenhuma partida" com `disponivel == true` e lista vazia.

### Avançar até algo acontecer

`Jogo.avancar_ate_evento(maximo = 30)` avança dia a dia e para no primeiro dia com algo relevante: aviso de contrato, candidatos a técnico, saída de jogador ou técnico, verba, salários (pagos ou atrasados), parcela (paga ou atrasada), quitação ou falência. Para também ao chegar a `maximo` dias. Retorno:

```gdscript
{"ok": true, "dias_avancados": 30, "eventos": ["verba_recebida", "salarios_pagos"], "resumo": {...}}
```

Os sinais de cada dia são emitidos normalmente, então os avisos da sede continuam funcionando. Sugestão: um botão sempre visível no rodapé ("Avançar dia" e "Avançar até o próximo evento"), já que é a ação mais usada do jogo.

### Aparência (para os personagens animados, se forem aprovados)

`detalhe_jogador`, `listar_elenco`, `listar_mercado` e as fichas de técnico trazem `"aparencia"` — **mudou em 08/12, ver seção 2.11**. As **atividades** na sede (computadores, reunião, intervalo) dependem da agenda de treino, que entra na etapa 3. Este contrato será atualizado antes.

## 2.6 Domínio de campeões, patch e draft — **[PRONTO]** (25/11)

### Domínio de campeões (GDD 6.3)

`detalhe_jogador`, `listar_elenco` e `listar_mercado` trazem:

```gdscript
"dominio_campeoes": [   # só os que o jogador conhece (Conhecido ou mais), do mais para o menos dominado
    {"id": "veluria", "nivel": "mono", "nivel_nome": "Mono", "conhecimento": 97},
    {"id": "prismora", "nivel": "main", "nivel_nome": "Main", "conhecimento": 84},
    {"id": "cintarro", "nivel": "conhecido", "nivel_nome": "Conhecido", "conhecimento": 62},
]
# nivel: "mono" (95-100) | "main" (80-94) | "conhecido" (41-79). Fora da lista = "desconhecido" (0-40).
```

`conhecimento` é inteiro de 0 a 100 (faixas aprovadas pelo Matheus em 25/11). Especialistas têm lista curta e conhecimento alto; versáteis, lista longa sem pico. Bom lugar para mostrar: a aba **Campeões** da ficha, ao lado do histórico.

### Patch

- `Jogo.patch_atual()` devolve `{"numero": 1, "dias_ate_proximo": 180}`.
- A cada 180 dias sai um patch novo, com o sinal `Eventos.patch_novo(numero)`.
- A força dos campeões no patch **nunca** chega à interface.

### Draft (GDD seção 8)

O draft fica só na memória (não entra no save). **Em dia de jogo oficial** (ver `Jogo.proximo_compromisso()`, seção 2.8) o adversário é o **rival da tabela** e o resultado conta; nos outros dias, é um **time de treino** gerado em torno do nível dos seus titulares. As funções são as mesmas.

| Função | O que faz |
|---|---|
| `Jogo.iniciar_draft(opcoes = {})` | Começa. `opcoes`: `"primeira_escolha"` (padrão `true`: você é o azul) e `"indisponiveis"` (só no treino). **No jogo oficial**, `"primeira_escolha"` só vale quando é você quem escolhe o lado (`proximo_compromisso()["escolhe_lado"] == "jogador"`); senão o rival fica com o azul. Nas séries, os campeões bloqueados pelo fearless entram sozinhos. Exige os 5 titulares; senão, erro em `"titulares"` |
| `Jogo.estado_draft()` | Estado completo (abaixo). `{}` sem draft |
| `Jogo.banir_no_draft(id)` / `Jogo.escolher_no_draft(id)` | Sua vez. Depois, o rival joga sozinho até a sua próxima vez |
| `Jogo.delegar_vez_ao_tecnico()` | O técnico faz a sua vez atual. Técnico melhor (Macro + Conhecimento) escolhe melhor; sem técnico, escolhe mal |
| `Jogo.escolher_automatico_no_draft(posicao = "")` | Botão **Automático**. Na escolha, com `posicao`, o titular dessa rota escolhe com o apoio do técnico (o campeão que ele melhor joga ali, pesando o meta conforme o técnico). Sem posição, ou no banimento, é igual a `delegar_vez_ao_tecnico()`. Erro `"posicao"` se a rota já tem campeão. A atribuição final das posições continua automática |
| `Jogo.definir_posicoes_draft({posicao: id})` | Depois do fim, troca quem joga com qual campeão (os 5 escolhidos, um por posição). A lógica já entrega a melhor distribuição |
| `Jogo.encerrar_draft()` | Descarta |

Todas as ações devolvem `{"ok": true, "estado": {...}}` ou `{"ok": false, "erros": {campo: mensagem}}`. Campos de erro: `"draft"` (não é sua vez, ação errada, já terminou), `"campeao"` (indisponível, desconhecido) e `"posicoes"`.

**Sinais:** `Eventos.draft_mudou(estado)` a cada mudança e `Eventos.draft_concluido(estado)` no fim.

**Estado:**

```gdscript
{
    "lado_jogador": "azul",
    "concluido": false,
    "vez": {"acao": "ban", "time": "azul", "do_jogador": true, "numero": 1, "total": 20},   # {} no fim
    "passos": [{"acao": "ban", "time": "azul", "campeao": ""}, ...],   # os 20 passos, na ordem; "" = ainda não feito
    "times": {
        "azul": {"nome": "...", "bans": [ids], "picks": [ids], "posicoes": {"topo": id, ...},   # posicoes só no fim
                 "jogadores": {"topo": {"id", "apelido"}, ...}},
        "vermelho": {...},
    },
    "campeoes": [
        {"id": "veluria", "estado": "livre", "por": "",      # estado: "livre" | "banido" | "escolhido" | "indisponivel"
         "dominio": {"meio": {"jogador_id", "apelido", "nivel", "nivel_nome", "conhecimento"}},   # os 5 titulares, sempre (conhecimento 0 a 100)
         "favorito_do_rival": ["meio"]},                     # rotas do rival em que o campeão é Main ou Mono; só com favoritos_do_rival_revelados = true
    ],
    "favoritos_do_rival_revelados": false,   # true com olheiro do técnico a partir de 40 (03/12); de 40 a 59 a lista é parcial
    "oficial": false,                        # true = jogo da liga/série (o resultado conta)
    "indisponiveis": [ids],                  # campeões que você não pode escolher (fearless da série)
}
```

**O que cada time sabe do outro (vale para você e para os rivais; revisto em 03/12):**
- Olheiro do técnico a partir de 60: conhece todos os Main e Mono dos adversários.
- De 40 a 59: cada Main ou Mono tem chance de ser descoberto (0% com 40, 50% com 59), sorteada por semana. `favorito_do_rival` traz só os descobertos.
- Sem isso, o time só conhece o que viu em **partidas oficiais** (a lista `historico_campeoes.mais_jogados` da ficha é pública). Os jogos dos últimos 90 dias pesam inteiros; os mais antigos, metade.
- Não existe tela de "o que eles sabem de você" (decisão do dono, 03/12): o tutorial vai explicar que os rivais observam com que campeões você joga.
- A IA dos rivais bane e escolhe com essa mesma informação. Ao banir, ela desconta o valor que o campeão tem para o próprio time: um campeão forte para os dois lados fica aberto para ela tentar escolher primeiro.

Ordem (GDD 8.1): 3 bans de cada lado, alternando; picks A B B A A B; 2 bans de cada lado, com o vermelho começando; picks B A A B.

## 2.7 Partida simulada — **[PRONTO]** (25/11)

A partida é **simulada inteira de uma vez** (regras + semente, sem IA de linguagem) e devolvida como **linha do tempo**. A tela da partida (`ui/partida/`) só **reproduz** essa linha: não decide nada. O técnico não intervém durante a partida; ajustes só entre os jogos de uma série.

| Função | O que faz |
|---|---|
| `Jogo.simular_partida_do_draft(opcoes = {})` | Simula a partida do draft concluído. `opcoes`: `"semente"` (repete uma partida). Devolve `{"ok": true, "partida": {...}}` ou erro em `"draft"` (sem draft / draft em andamento) |
| `Jogo.ultima_partida` | A última partida simulada (só na memória) |
| | **Cada draft vale uma partida:** chamar de novo devolve a mesma partida, sem gastar energia outra vez. Criar ou carregar outra carreira descarta draft e partida |
| `Jogo.mapa_partida()` | Geometria do mapa (abaixo) |

**Sinal:** `Eventos.partida_simulada(partida)`.

Depois da partida, cada titular seu **gasta energia**: a de treino gasta como uma partida interna; a oficial, o dobro (GDD 6.1). Só a **oficial** conta no histórico de campeões (`campeoes_mais_jogados` na ficha). O sinal `Eventos.elenco_mudou` avisa para atualizar as fichas.

A energia do elenco segue a agenda (seção 2.9): treino gasta, descanso e relaxar recuperam, e toda noite recupera um pouco. Energia só pesa no jogo abaixo de 70.

### Partida

```gdscript
{
    "vencedor": 0,              # 0 = azul, 1 = vermelho (em toda a partida, time 0 é o azul)
    "lado_jogador": "azul",     # de que lado está o seu time
    "venceu": true,
    "treino": true,
    "semente": 123456,
    "duracao": 1932,            # segundos
    "times": [{"nome": "Vale Rift", "lado": "azul"}, {"nome": "Time de Treino", "lado": "vermelho"}],
    "placar": {"abates": [21, 9], "torres": [8, 2], "hydra": [2, 1], "cerbero": [3, 0], "ouro": [61200, 50400]},
    "notas": {"j000012": 7.4, ...},   # (08/12) nota de 0 a 10 de cada um dos 10 jogadores, com 1 casa
    "destaque": "j000012",            # (08/12) destaque da partida: a maior nota do time vencedor
    "jogadores": [   # estatística final, 10 entradas (5 de cada time, na ordem topo, selva, meio, atirador, suporte)
        {"jogador": "j000012", "apelido": "Kyxis", "time": 0, "posicao": "topo",
         "campeao": "eirafim", "campeao_nome": "Eirafim", "abates": 3, "mortes": 1, "assistencias": 6,
         "cs": 238, "ouro": 12087, "nivel": 15, "itens": [ids na ordem de compra], "dominio": "main"},
    ],
    "eventos": [ ... ],   # lances, em ordem de tempo (abaixo)
    "quadros": [ ... ],   # posição de todos, a cada 5 s (abaixo)
}
```

### Lances (`eventos`)

Campos de todo lance:

```gdscript
{
    "indice": 14,            # posição na lista (outros lances apontam para ele)
    "t": 845,                # segundos desde o início
    "minuto": "14:05",       # relógio pronto para a tela
    "tipo": "abate",
    "time": 0,               # time que fez o lance (-1 no início)
    "destaque": true,        # entra no modo "melhores momentos"
    "narracao": [            # 0, 1 ou 2 falas, na ordem: primeiro o narrador, depois o comentarista
        {"voz": "narrador", "nome": "Narrador", "texto": "Solo kill no topo! Eirafim passa por cima de Marulva."},
        {"voz": "comentarista", "nome": "Comentarista", "texto": "Duelo assim é Micro."},
    ],
    "x": 0.12, "y": 0.40,    # onde aconteceu (quando faz sentido), no mesmo sistema do mapa
}
```

| `tipo` | Campos extras |
|---|---|
| `inicio` | — |
| `abate` | `jogador`, `campeao`, `alvo`, `alvo_campeao`, `assistencias` (ids), `contexto` (`"solo"`, `"gank"`, `"dive"`, `"luta"`). Abates de luta vêm **sem narração**: quem narra é o lance `luta` |
| `gank_falhou` | `jogador` (o caçador), `alvo` |
| `luta` | `objetivo` (`""`, `"hydra"`, `"cerbero"`), `abates` ([azul, vermelho] na luta), `lances` (índices dos abates dessa luta, que vêm logo depois, no mesmo segundo) |
| `torre` | `rota` (`"topo"`, `"meio"`, `"baixo"`), `torre` (0 = externa, 1 = interna, 2 = da base), `jogador` (pode ser vazio) |
| `cerbero` / `hydra` | `roubado` (bool), `jogador` (quem roubou, quando roubado), `renasce_em` (segundo em que volta a surgir) |
| `cerbero_surge` / `hydra_surge` | O monstro passa a poder ser atacado **neste segundo** (primeira aparição e cada volta). Sempre destaque, com narração. `x`, `y` = covil. A tela começa a animação de surgimento antes (duração × velocidade da reprodução), para ela terminar exatamente aqui |
| `guardiao` | `time` = quem derrubou o Guardião do outro |
| `guardiao_renasce` | `time` = dono do Guardião |
| `item` | `jogador`, `campeao`, `item` (id). Sem narração; serve para o painel de itens |
| `analise` | `assunto` (`"ouro"` ou `"farm"`), `jogador` (no farm). Só fala do comentarista |
| `vitoria` | `x`, `y` = Cristal destruído |

**Modos de assistir** (GDD 7.4): partida inteira em 1x, 2x ou 4x; **melhores momentos** (padrão) = mostrar os lances com `destaque: true` e acelerar entre eles; **ver resultado** = pular para a estatística final.

### Quadros (`quadros`)

Um a cada 5 segundos de partida. A tela anima cada campeão entre um quadro e o próximo.

```gdscript
{
    "t": 845,
    "campeoes": [   # os 10, na ordem de "jogadores"
        {"jogador": "j000012", "x": 0.121, "y": 0.402, "vivo": true, "nivel": 9,
         "abates": 3, "mortes": 1, "assistencias": 4, "cs": 112, "ouro": 6240, "itens": 2},
        ...
    ],
    "ouro": [24100, 22800], "abates": [6, 4], "torres": [2, 1],   # placar até ali, [azul, vermelho]
    "hydra": [1, 0], "cerbero": [0, 1],
}
```

Campeão morto fica na fonte do próprio time até renascer (`vivo: false`).

**Painel de transmissão (30/11).** Tudo o que ele mostra já está no quadro mais recente (`t` ≤ relógio da reprodução):
- **Barra superior:** `times[]` (nome), `abates`, `torres`, `hydra`, `cerbero` e o relógio.
- **Gráfico da diferença de ouro:** `ouro[0] - ouro[1]` de cada quadro até o atual (positivo = azul na frente). A partida inteira tem uns 400 pontos.
- **Placar por jogador:** em cada `campeoes[i]`, K/D/A, `cs`, `ouro` e `itens` (quantos já comprou). **Quais** itens: os primeiros `itens` de `jogadores[i]["itens"]` (a lista está na ordem de compra); o lance `item` marca o segundo exato de cada compra, se quiser animar.
- No último quadro, esses números batem com `jogadores` e `placar` (há teste).

### Mapa (`Jogo.mapa_partida()`)

Coordenadas normalizadas de 0 a 1 (x para a direita, y para baixo). **Azul embaixo à esquerda, vermelho em cima à direita.** A rota do meio segue a diagonal entre as bases; o rio cruza na outra diagonal, onde ficam Hydra e Cérbero.

```gdscript
{
    "bases": {"azul": {"fonte": [x, y], "cristal": [x, y], "guardiao": [x, y]}, "vermelho": {...}},
    "rotas": {"topo": [[x, y], ...], "meio": [...], "baixo": [...]},   # da base azul até a vermelha
    "torres": {"posicoes": [0.36, 0.24, 0.12]},   # posição na rota a partir da base do dono (vermelho = 1 - valor)
    "monstros_epicos": {"hydra": [x, y], "cerbero": [x, y]},
    "acampamentos": {"passaros": [x, y], ...},    # selva azul; na vermelha, (1 - x, 1 - y)
    "nomes_rotas": {"topo": {"nome", "na", "da"}, ...},
}
```

Se a arte precisar de outra geometria, peça: os pontos mudam em `data/config/mapa.json` e a simulação acompanha.

## 2.8 Liga, rivais e mercado entre times — **[PRONTO]** (01/12)

Regras: `core/systems/liga/` e `data/config/liga.json`; decisões no GDD 8.10 e 8.13.

**O mundo:** 16 organizações (a sua e 15 rivais). A regional e a nacional têm 8 times cada; você começa na regional. Cada etapa tem 14 rodadas semanais (MD1, 5 pontos por vitória) e playoffs com os 4 primeiros em confrontos sorteados (semifinal e final em MD5, com fearless). Ao fim de cada etapa: prêmio para campeão e vice, verba do mês seguinte pela colocação, campeão e vice da regional sobem, e os dois últimos da fase de pontos da nacional caem. Jogos entre rivais são simulados sem tela (só resultado).

### Leitura

| Função | Devolve |
|---|---|
| `Jogo.estado_liga(nivel = "")` | A sua liga (ou `"regional"`/`"nacional"`), formato abaixo |
| `Jogo.proximo_compromisso()` | Hoje: `{"hoje": true, "tipo": "liga" \| "semifinal" \| "final", "formato": "MD1" \| "MD5", "liga", "etapa", "dia", "rodada", "adversario": time, "escolhe_lado": id, "serie": serie, "jogo_da_serie", "indisponiveis": [ids], "indisponiveis_rival": [ids]}` (os campos de série só nos playoffs). Num dia futuro: `{"hoje": false, "dia", "dias_ate", "tipo", "rodada", "adversario", "liga"}`. `{}` sem jogo marcado. **(08/12)** Os dois trazem `"escalacao": {"dia", "indispostos": [{"jogador_id", "apelido", "motivo", "volta_no_dia", "titular"}], "substituicoes": [{"posicao", "saiu": {"jogador_id", "apelido"}, "entrou": {"jogador_id", "apelido"} ou {} (posição vazia)}], "disponiveis", "wo"}`: quem fica de fora e quem entra no lugar, pela mesma regra do dia de jogo. Num dia futuro é previsão (a indisposição pode acabar ou surgir outra); no dia, é a troca que vai acontecer ou que já aconteceu. `indisponiveis` continua sendo só o Fearless. |
| `Jogo.listar_times()` | As 16 organizações: `{"id", "nome", "sigla", "cor", "eh_jogador", "liga", "reputacao", "forca" (média dos titulares), "investimento": "alto" \| "medio" \| "baixo", "ultima_posicao", "tamanho_elenco", "tecnico_nome", "bandeira_png"}` |
| `Jogo.detalhe_time(id)` | O mesmo resumo + `"elenco"` (fichas de jogador com `"time"`, `"titular"`, `"posicao_titular"` e, nos rivais, `"disposicao"`), `"tecnico"` e `"historico"` (`[{"ano", "etapa", "liga", "posicao"}]`) |
| `Jogo.listar_jogadores_de_rivais(filtros)` | Fichas dos jogadores de todos os rivais. `filtros`: `"posicao"`, `"time"`, `"ordenar"`: `"nivel"` \| `"idade"` \| `"salario"` |
| `Jogo.listar_noticias(limite = 50)` | Mercado e times, da mais nova: `{"dia", "tipo", "jogador_id", "apelido", "de", "para", "valor", "texto"}`. `tipo`: `"contratacao"`, `"transferencia"`, `"dispensado"`, `"contrato_encerrado"`, `"aposentadoria"`, `"tecnico_trocado"`, `"base"`. `"texto"` vem pronto |
| `Jogo.listar_propostas()` | Propostas de rivais pelos seus jogadores: `{"id", "time": time, "jogador_id", "apelido", "valor", "salario", "salario_atual", "multa", "pela_multa", "expira_em", "dias_para_responder"}` |
| `Jogo.consultar_compra(jogador_id)` | Antes de propor por um jogador de rival: `{"time", "disposicao", "multa", "valor_estimado", "salario_atual", "salario_minimo", "janela_aberta"}`. O preço exato pedido não é revelado |

Um **time** dentro de outros formatos é `{"id", "nome", "sigla", "cor", "eh_jogador"}`. Na sua organização, `cor` é vazia (use a bandeira) e `sigla` são as iniciais do nome.

**`disposicao`** de um jogador de rival: `"a_venda"` (reserva que o time libera barato), `"negociavel"`, `"nao_vende"` (titular de time rico: só sai pela multa rescisória).

**Estado da liga:**

```gdscript
{
    "nivel": "regional", "ano": 1, "etapa": 1, "fase": "pontos",   # "pontos" | "playoffs" | "encerrada"
    "minha_liga": true, "rodada_atual": 3, "rodadas": 14,
    "tabela": [{"id", "time": time, "posicao", "jogos", "vitorias", "derrotas", "pontos", "abates",
                "abates_sofridos", "saldo", "tempo_medio_vitorias",
                "posicao_anterior",   # (08/12) posição antes da última rodada jogada; igual a "posicao" até a 2ª rodada
                "forma"}],            # (08/12) ["V", "D", ...] dos últimos 5 jogos da fase de pontos, do mais antigo ao mais recente
                # já ordenada pelos desempates do GDD
    "jogo_da_rodada": {jogo (formato de "jogos") + "posicao_a", "posicao_b", "pontos_a", "pontos_b"},
                # (08/12) o jogo ainda não jogado da rodada_atual que reúne os mais bem colocados
                # (menor soma de posições; empate: mais pontos somados). {} sem rodada pela frente
    "jogos": [{"liga", "rodada", "dia", "a": time, "b": time, "jogado": bool,
               # depois de jogado:
               "vencedor": id, "abates": {"a": n, "b": n}, "duracao": segundos, "azul": id, "wo": bool}],
    "series": [{"fase": "semifinal" | "final", "dia", "a": time, "b": time, "vitorias": {"a": n, "b": n},
                "vencedor": id ou "", "jogos": [{"vencedor", "azul", "duracao", "abates": {"a", "b"}}], "escolhe_lado": id}],
    "dia_semifinal": 136, "dia_final": 143,
    "classificacao_final": [time, ...],          # 1º ao 8º, quando a etapa termina
    "premios": {"campeao": 15000, "vice": 6000}, "sobem": 2, "caem": 2,
    "lideres": {   # (08/12) líderes da etapa; cada lista com até 3 entradas, já ordenada
        "abates": [{"jogador_id", "apelido", "time": time, "valor": 21}],
        "kda": [...], "nota": [...],         # só quem jogou pelo menos metade das rodadas já jogadas
        "destaques": [...],                  # vezes destaque da partida
        "campeoes": [{"campeao": id, "nome", "valor": vezes escolhido}],
    },
}
```

**Notas (08/12):** cada jogo oficial dá nota de 0 a 10 a cada jogador, pelo que ele fez na posição (abates, assistências e mortes comparados ao esperado da rota, ouro comparado ao rival da mesma rota, e um pouco pelo resultado). Regras em `data/config/clube.json` ("notas"). Média dos vencedores perto de 7, dos perdedores perto de 5.

Toda ficha de jogador (`detalhe_jogador`, `listar_elenco`, `detalhe_time(id)["elenco"]`) ganhou `"estatisticas_etapa"`: `{"liga", "ano", "etapa", "jogos", "abates", "mortes", "assistencias", "kda", "nota_media", "destaques", "cs_medio"}` na etapa atual da liga do time dele, ou `{}` se ele ainda não jogou.

### Ações

| Função | O que faz |
|---|---|
| `Jogo.iniciar_draft()` + `simular_partida_do_draft()` | Em dia de jogo, jogam o jogo oficial (seção 2.6). Fearless: até o catálogo ter 40 campeões, bloqueia os campeões dos 2 jogos anteriores da série; depois, os da série inteira. Numa série, chame de novo para cada jogo até alguém vencer 3. **Entre os jogos da série você pode trocar titulares** (`definir_titulares`) |
| `Jogo.jogar_compromisso_automatico()` | O técnico joga o compromisso de hoje (numa série, só o próximo jogo). `{"ok": true, "jogo": jogo ou série, "venceu": bool}` |
| `Jogo.avancar_dia()` | Se você passar de um dia de jogo sem jogar, o técnico joga no automático (sinal `jogo_automatico`). Sem 5 jogadores, derrota por W.O. |
| `Jogo.responder_proposta(id, acao)` | `"aceitar"`, `"recusar"` ou `"igualar"` (sobe o salário do seu jogador ao oferecido para segurá-lo). Proposta **pela multa** não pode ser recusada: aceitar ou igualar. Retorno `{"ok": true, "resultado": "vendido" \| "ficou" \| "recusada", "mensagem"}` |
| `Jogo.propor_compra(jogador_id, valor, proposta)` | Compra de jogador de rival, só com a janela aberta. `valor` vai para o time (pagar a multa obriga o time a aceitar); `proposta` é o contrato oferecido ao jogador (mesmo formato de `fazer_proposta`). Para mudar de time, o jogador quer ganhar mais do que já ganha (`salario_minimo`). Retorno `{"ok": true, "aceita": bool, "etapa": "clube" \| "jogador", "mensagem", "dica_salario"}`; erros em `"janela"`, `"elenco"`, `"dinheiro"`, `"jogador"`, `"proposta"` |

Fora das janelas, os rivais também contratam agentes livres (busca mensal, no máximo um por fase), como você pode fazer a qualquer dia. Comprar jogador de outro time é só com a janela aberta.

Proposta sem resposta vence em 5 dias. A normal cai sozinha. A **pela multa** fica com a decisão do jogador, que vai se o salário oferecido compensar e a lealdade estiver baixa. Depois de uma proposta, o mesmo jogador fica 180 dias sem ser procurado. Quem acabou de chegar a um time rival não é revendido nos primeiros 180 dias do contrato (07/12). Receber proposta sobe um pouco o ego do jogador (GDD 6.5).

**Contratos que vencem no meio de uma etapa** vão até o fim dela: a saída acontece na pausa seguinte (vale para todos os times).

### Sinais

| Sinal | Quando |
|---|---|
| `dia_de_jogo(compromisso)` | Hoje tem jogo seu (para `avancar_ate_evento`) |
| `jogo_automatico(jogo)` | Você pulou o dia e o técnico jogou |
| `rodada_jogada(nivel)` | Jogos da fase de pontos aconteceram (releia `estado_liga`) |
| `playoffs_definidos(nivel)` | Fase de pontos fechada e semifinais sorteadas |
| `serie_encerrada(serie)` | Uma série sua terminou |
| `etapa_encerrada(resumo)` | As duas ligas fecharam: `{"ano", "etapa", "ligas": {nivel: {"classificacao": [ids], "campeao", "vice"}}, "sobem": [ids], "caem": [ids]}` |
| `liga_mudou(nivel, motivo)` | Você subiu (`"acesso"`) ou caiu (`"rebaixamento"`) |
| `premio_recebido(valor, descricao)` | Prêmio de campeão ou vice |
| `proposta_recebida(proposta)` | Um rival quer um jogador seu |
| `proposta_expirou(proposta)` | Ninguém respondeu e o jogador ficou |
| `jogador_vendido(proposta)` | Seu jogador foi para o rival |
| `aposentadoria_anunciada(jogadores)` | Dia 1 do ano: quem se aposenta no fim desta temporada: `[{"id", "apelido", "idade", "time"}]` (`idade` = idade no fim da temporada; `time` = `"jogador"` para o seu, `""` para agente livre). Eles jogam a temporada inteira |
| `aposentadorias(jogadores)` | Dia 331 (fim de temporada): quem saiu, inclusive jogadores com contrato que tinham anunciado: `[{"id", "apelido", "idade", "time"}]`. O contrato termina sem multa e a vaga de titular fica livre, com a janela aberta para repor |
| `jogador_renomeado(jogador_id, apelido, nome_real)` | Alguém foi renomeado (releia listas e fichas abertas) |

`avancar_ate_evento()` também para em `dia_de_jogo`, `proposta_recebida`, `jogador_vendido`, `etapa_encerrada`, `liga_mudou` e `jogo_automatico`.

### Evolução dos jogadores

**Experiência** não deixa o jogador mais forte: deixa mais estável. A forma do dia oscila menos, e nos playoffs o dia ruim de quem tem pouca experiência pesa mais (GDD 8.14). O campo `experiencia` da ficha sobe +1 por partida oficial da liga e +2 nos playoffs.

Jovens com potencial sobem mais; a partir dos 27 anos o Micro começa a cair, e o Macro e o Mental duram mais. **O seu elenco evolui pela agenda (seção 2.9)**; os rivais e os agentes livres seguem o plano automático do técnico, uma vez por mês. O `salario_pedido` acompanha a evolução. Cada jogador faz aniversário num dia do ano (`aniversario`). As decisões de idade usam a idade no fim da temporada, então ninguém sai no meio de um campeonato: no dia 1 do ano, quem termina a temporada com 32 ou mais pode anunciar a aposentadoria (sempre, aos 40); joga a temporada toda e sai no dia 331. Agentes livres fracos demais também param no fim da temporada.

### Nomes (02/12)

Apelidos são sorteados entre quatro estratégias (sílabas, palavra, derivado do nome real, palavra com número) e nunca se repetem no mundo.

| Função | Retorno |
|---|---|
| `Jogo.renomear_jogador(jogador_id, apelido, nome_real = "")` | `{"ok": true, "jogador": resumo}` ou `{"ok": false, "erros": {"apelido" ou "nome_real": mensagem}}`. Vale para qualquer jogador (seu elenco, rivais, mercado). Apelido: 2 a 16 caracteres, letras (com acento), números, `.`, `-`, `_`, sem repetir outro jogador (maiúsculas não contam). Nome real (opcional): 3 a 40 letras e espaços. O nome fica no jogador: vai com ele para outro time, fica no save e aparece nas notícias antigas. |

## 2.9 Agenda, treino e convivência — **[PRONTO]** (03/12)

Regras: `docs/propostas/agenda_treino_ego.md` (revisão 2, aprovada em 03/12) e `data/config/treino.json`. Cada jogador do seu elenco tem **dois turnos por dia** (manhã e tarde), 14 por semana. A semana do jogo começa na segunda (dia 1 da carreira) e o turno 0 é a manhã de segunda. No **dia de jogo oficial**, o elenco todo fica concentrado e ninguém treina.

### Leitura

| Função | Retorno |
|---|---|
| `Jogo.atividades_treino()` | `[{"id", "nome", "tipo" ("treino" \| "leve"), "ganhos": {atributo: por turno}, "energia" (por turno, Resistência 50; negativo gasta), "custo" (R$ por turno), "maestria_principal", "maestria_secundario", "exige_elenco" (10 na partida interna), "aviso_suporte" (farm puro)}]`. Ids: `x1`, `farm`, `analise`, `interna`, `descanso`, `relaxar`, `psicologico`. |
| `Jogo.agenda()` | `{"modelo": "vazia" \| "leve" \| "equilibrado" \| "intenso" \| "do_tecnico" \| "personalizado", "tecnico_monta": bool (há técnico para o "do_tecnico"), "confraternizacao": {"custo", "disponivel" (ainda não houve neste mês), "dinheiro_suficiente"} (07/12), "modelos": {id: [14]}, "dia_da_semana": 0 a 6 (0 = segunda), "capitao_id", "jogadores": [{"id", "apelido", "turnos": [14 ids], "proprios": bool, "x1_principal", "x1_secundario"}]}` |
| `Jogo.previsao_semana()` | `[{"id", "apelido", "energia" (prevista em 7 dias), "turnos_de_treino", "acima_da_carga" (turnos acima de 8, que irritam), "risco_indisposicao" (0 a 1), "custo", "curva", "pela_metade", "ganhos"}]`. **(22/12)** `curva` = 15 energias (hoje; depois, para cada um dos 7 dias a partir de amanhã, o meio do dia e o fim da noite), pronta para desenhar a linha; `pela_metade` = turnos de treino feitos com energia abaixo de 50; `ganhos` = `{atributo: quanto anda na semana}` (com fração, ex.: 0.043; só os que mudam). Simula cópias: não muda nada. |
| `Jogo.treino_do_dia()` | **(22/12)** O que o elenco fez no último dia que passou, para animar ganhos reais: `[{"id", "apelido", "jogo", "energia_antes", "energia", "turnos": [{"atividade", "ganhos": {atributo: quanto andou}, "energia"}], "subiu": [atributos]}]`. `turnos` = manhã e tarde (`[]` em dia de jogo oficial); `subiu` = atributos que ganharam um ponto inteiro. Leia depois de `avancar_dia()`/`avancar_ate_evento(1)`; vazio antes do primeiro dia e logo após carregar um save. |
| `Jogo.prever_agenda(modelo = null, por_jogador = {})` | **(07/12)** Previsão de um **rascunho**, com os mesmos parâmetros de `definir_agenda`, antes de salvar. `{"ok": true, "previsao": [mesmo formato de previsao_semana()]}` ou os mesmos erros de `definir_agenda`. Não grava nada, não avança o tempo e não emite `agenda_mudou`. Sem parâmetros, prevê a agenda aplicada. |

A ficha do seu jogador (`listar_elenco`, `detalhe_jogador`) ganhou `"convivencia": {"indisposto", "indisposto_ate", "motivo", "x1_principal", "x1_secundario", "capitao", "promessa_ate" (0 = sem promessa), "pede_para_sair", "pede_vaga", "recusa_treinar", "pode_conversar_em" (dias; 0 = pode já), "premio_disponivel"}`.

### Ações (todas devolvem `{"ok": true, ...}` ou `{"ok": false, "erros": {campo: mensagem}}`)

| Função | O que faz |
|---|---|
| `Jogo.definir_agenda(modelo = null, por_jogador = {})` | `modelo`: `"vazia"`, id de modelo pronto ou lista de 14 atividades (null mantém). Turno `""` = vazio. `por_jogador`: `{id: [14]}` para uma semana própria, ou `{id: null}` para voltar ao modelo. **A carreira começa com a agenda vazia** (decisão do dono, 03/12): turno vazio vale como descanso, sem treino. `"do_tecnico"` só existe com técnico (erro em `modelo` sem ele) e não gasta dinheiro; ao ser contratado, o técnico o ativa se a agenda estiver vazia. Se o técnico sair, esse modelo volta a ser a semana vazia. |
| `Jogo.copiar_agenda(de_id, [para_ids])` | Copia a semana de um jogador para outros. |
| `Jogo.escolher_campeoes_x1(jogador_id, principal, secundario = "")` | Campeões treinados no X1. O principal ganha o dobro; treinar o próprio favorito deixa o jogador mais satisfeito. |
| `Jogo.conversar(jogador_id, tipo)` | `"elogiar"`, `"cobrar"` ou `"prometer"` (tempo de jogo; só para reservas). Uma conversa por jogador a cada 14 dias. |
| `Jogo.dar_premio(jogador_id, valor)` | Prêmio por desempenho (o "bicho"). Um por jogador por mês. |
| `Jogo.confraternizar()` | R$ 1.500, +4 de satisfação para todos. Uma por mês. |
| `Jogo.definir_capitao(jogador_id)` | `""` tira o capitão. Capitão de ego até 40 e Mental 60 ou mais segura o elenco; com ego alto, briga de egos. |
| `Jogo.treinar_tecnico(atributo, dias)` | `"macro"`, `"conhecimento"` ou `"olheiro"`, por 7 ou 14 dias, sem jogo oficial no período. Devolve `{"volta_no_dia", "ganho"}`. Enquanto isso, o time treina como se não tivesse técnico. |

**Dia de jogo e indisposição:** antes de um jogo oficial, o titular indisposto dá lugar ao melhor reserva disponível (da posição, se houver) e volta sozinho quando melhorar. Sem 5 disponíveis, `iniciar_draft()` devolve erro em `titulares` (código `sem_jogadores`) e o jogo no automático vira W.O. Entre os jogos de uma série, `definir_titulares` troca quem joga.

**Lançamentos:** relaxar, psicólogo, prêmio, confraternização e treino do técnico entram no livro com a categoria `"treino"`.

### Sinais

| Sinal | Quando |
|---|---|
| `agenda_mudou()` | Modelo, semana de um jogador ou campeões do X1 mudaram |
| `indisposicao(jogador_id, apelido, dias, motivo)` | Um jogador seu ficou de fora (gripe, dor no punho...) |
| `resumo_semana(resumo)` | Todo domingo: `{"dia", "jogadores": [{"id", "apelido", "energia", "satisfacao", "carga", "indisposto", "motivo"}]}` |
| `pede_para_sair(jogador_id, apelido)` | Satisfação abaixo de 25 |
| `pede_vaga(jogador_id, apelido, posicao)` | Reserva venceu o titular em duas partidas internas seguidas |
| `promessa_cumprida(jogador_id, apelido)` / `promessa_quebrada(jogador_id, apelido)` | Fim do prazo de 60 dias de uma promessa |
| `maestria_mudou_de_faixa(jogador_id, apelido, campeao_id, faixa)` | Um Main ou Mono se desgastou por falta de uso |
| `tecnico_voltou_do_treino(atributo, valor)` | O técnico voltou com o atributo melhorado |

`avancar_ate_evento()` para em `indisposicao`, `pede_para_sair`, `pede_vaga`, `promessa_quebrada`, `maestria_mudou_de_faixa` e `tecnico_voltou_do_treino`.

## 2.10 Vida do clube: coletiva, olheiro, memória e caixa de entrada — **[PRONTO]** (08/12)

Regras e textos: `data/config/clube.json`. Tudo fica salvo na carreira (`carreira.clube`); saves antigos começam com torcida 30, memória vazia e caixa vazia.

### Partidas e resultados

Os resultados oficiais (`estado_liga`, `detalhe_time`, partida do draft) ganharam `"notas": {jogador_id: 2.0 a 10.0}` (uma casa), `"destaque": jogador_id` (melhor nota do vencedor) e `"bans": {time_id: [campeao_id]}`. W.O. não tem notas.

### Leitura

| Função | Retorno |
|---|---|
| `Jogo.coletiva()` | `{}` se não houver. Senão `{"dia", "rival" (nome), "placar" ("12–7", seus abates primeiro), "venceu", "torcida" (0 a 100), "reputacao", "perguntas": [{"id", "texto", "respondida" ("" ou id da resposta), "respostas": [{"id", "tom", "texto", "dica"}]}]}`. Sempre **2 perguntas**: a primeira é `"vitoria"` ou `"derrota"`; a segunda é `"destaque"` (o melhor da partida é seu) ou `"pior_nota"` (cita o seu jogador de pior nota). **A tela mostra a `dica`, nunca números de efeito.** |
| `Jogo.relatorio_olheiro(time_id = "")` | Sem id, o adversário do próximo compromisso (`{}` se não houver). `{"time": {"id", "nome", "sigla", "cor", "eh_jogador"}, "olheiro" (atributo do seu técnico; 0 sem técnico), "jogadores": [{"jogador_id", "apelido", "posicao", "idade", "campeoes": [{"campeao", "nome", "fonte" ("olheiro" = Main/Mono revelado pelo seu olheiro \| "jogos" = visto em jogos oficiais)}], "desconhecidos" (quantos "?" desenhar; 3 no total), "confianca" ("alta" \| "media" \| "baixa"), "boa_fase", "nota_media", "jogos_oficiais"}], "banimentos": [{"campeao", "nome", "vezes"}] (até 3, os que eles mais banem na etapa), "forma": ["V"/"D"] (mais antigo → mais recente), "leitura": frase pronta}`. Só traz **o que você sabe**: um Mono escondido só aparece se o olheiro descobrir. |
| `Jogo.memoria_do_clube()` | `{"nome", "etapas_disputadas", "titulos": [temporada], "acessos", "temporadas": [{"ano", "etapa", "liga", "posicao", "em_andamento", "destaque": {} ou {"jogador_id", "apelido", "abates", "kda"} (quem mais abateu no seu time na etapa)}], "recordes": {...}, "ex_jogadores": [...], "torcida": {"valor", "variacao_mes"}, "reputacao"}`. Recordes (cada chave só existe depois de acontecer): `"maior_vitoria": {"saldo", "abates", "sofridos", "rival": {time}, "dia", "ano", "etapa"}`, `"sequencia": {"jogos", "dia"}`, `"mais_abates": {"jogador_id", "apelido", "abates", "campeao", "dia"}`, `"maior_venda": {"jogador_id", "apelido", "valor", "para": {time}, "dia"}`. Ex-jogadores (até 40, o mais recente primeiro): `{"jogador_id", "apelido", "posicao", "idade", "motivo" ("vendido" \| "dispensado" \| "contrato_encerrado" \| "aposentado"), "para": {} ou {time}, "valor", "dia"}`. |
| `Jogo.caixa_de_entrada(categoria = "", limite = 100)` | `{"mensagens": [{"id", "dia", "tipo", "categoria", "titulo", "texto", "lida", "pede_resposta", "respondida", "ref", "jogador_id", "dados"}], "nao_lidas", "pedem_resposta"}`, da mais nova para a mais antiga (guarda as 150 últimas). Categorias: `"proposta"`, `"mercado"`, `"elenco"`, `"liga"`, `"financas"`, `"clube"`; `"pedem_resposta"` filtra as que ainda esperam você. `ref` liga a mensagem ao que ela pede: `"proposta:<id>"` (abra com `listar_propostas`), `"coletiva:<dia>"` (abra com `coletiva()`), `"vaga:<jogador_id>"` e `"saida:<jogador_id>"` (respondidos por `conversar`) ou `"contrato:<jogador_id>"` (respondido por `renovar_contrato` aceita). Responder marca a mensagem sozinho; quem sai do clube tem os pedidos encerrados. **(09/12)** `jogador_id`: de quem a mensagem fala (`""` se de ninguém), para abrir a ficha sem procurar o apelido no texto. `dados` traz os detalhes estruturados: `resumo_semana` → `{"jogadores": [{"jogador_id", "apelido", "energia", "satisfacao", "carga", "acima_da_carga", "indisposto", "motivo"}], "acima_da_carga", "indispostos", "satisfacao_media", "turnos_livres"}`; `pede_vaga` → `{"posicao"}`; `maestria_mudou_de_faixa` → `{"campeao", "faixa"}`; `indisposicao` → `{"dias", "motivo"}`; `contrato_vencendo` → `{"dias"}`; `jogador_saiu` → `{"motivo"}`; as outras → `{}`. Números de `dados` voltam do save como float: converta com `int()`. |

A ficha do seu jogador e a dos jogadores dos times (`listar_elenco`, `detalhe_jogador`, `detalhe_time`) já trazem `"estatisticas_etapa"` (seção 2.8).

### Ações

| Função | O que faz |
|---|---|
| `Jogo.responder_coletiva(pergunta_id, resposta_id)` | `{"ok": true, "coletiva": {...}}`. Mexe na torcida e na satisfação, ego ou lealdade de quem a resposta atinge. Respondidas as duas, a coletiva some (`coletiva()` volta `{}`). Erros: `coletiva`/`sem_coletiva`, `pergunta`/`ja_respondida`, `pergunta`/`pergunta_invalida`, `resposta`/`resposta_invalida`. |
| `Jogo.pular_coletiva()` | Sem efeito nenhum. Erro `coletiva`/`sem_coletiva`. |
| `Jogo.marcar_mensagem_lida(id)` | Erro `mensagem`/`mensagem_inexistente`. |
| `Jogo.marcar_todas_lidas()` | |

**Quando há coletiva:** depois de cada jogo oficial seu (inclusive no automático), menos W.O. Ela vale só no dia do jogo: no dia seguinte some sem efeito.

**Torcida (0 a 100, começa em 30):** +1 por vitória, −1 por derrota, −2 a mais a partir da 3ª derrota seguida; título +10, vice +4, acesso +6, rebaixamento −8; e as respostas da coletiva. No fim do mês, torcida de 70 ou mais soma 0,5 de reputação; 20 ou menos tira 0,5.

### Sinais

| Sinal | Quando |
|---|---|
| `caixa_mudou()` | Chegou mensagem, alguma foi lida ou respondida |
| `coletiva_aberta(coletiva)` | Logo depois do seu jogo oficial, com o mesmo formato de `coletiva()` |

As mensagens nascem dos sinais que já existem (proposta, venda, indisposição, resumo da semana, jogo automático, fim de etapa, patch, salários atrasados...): **a tela não precisa montar a caixa a partir dos sinais**; basta ler `caixa_de_entrada()` quando receber `caixa_mudou`.

## 2.11 Aparência por partes — **[PRONTO]** (08/12)

Substitui o número de 0 a 19. Em toda ficha de jogador e de técnico (`listar_elenco`, `listar_mercado`, `detalhe_jogador`, `detalhe_time`, `tecnico_atual`, `listar_candidatos_tecnico`), `"aparencia"` agora é:

```
{"sexo", "biotipo", "pele", "cabelo", "cor_cabelo", "barba", "oculos"}
```

**`"sexo"` (09/12): `"masculino"` ou `"feminino"`.** É sorteado primeiro e decide o primeiro nome e as outras partes. **Mulher nunca tem barba** (`"barba": "nenhuma"` sempre, por regra). **O retrato escolhe o busto por `biotipo` e `sexo`:** cada um dos nove corpos precisa de um rosto masculino e de um feminino. Os textos da lógica (caixa, coletiva, negociação) já concordam com o sexo ("indisposta", "a {apelido}", "caçadora").

Cada valor é o id de uma opção de `data/config/aparencia.json`. É estável por pessoa, fica no save e nunca muda durante a carreira.

| Função | Retorno |
|---|---|
| `Jogo.catalogo_aparencia()` | `{parte: [{"id", "nome", ...}]}`, sem os pesos. `biotipo` traz `"altura"` (`"baixa"` \| `"media"` \| `"alta"`) e `"porte"` (`"magro"` \| `"medio"` \| `"forte"`); `pele` e `cor_cabelo` trazem `"cor"` (hex sugerido para o shader). |

**Opções hoje:** 2 sexos (cerca de 35% de mulheres entre jogadores e 25% entre técnicos), 9 corpos (3 alturas × 3 portes), 6 tons de pele, 10 cabelos (com raspado e careca), 7 cores de cabelo, 4 barbas (`"nenhuma"` é uma delas) e 3 óculos (`"nenhum"` é um deles): quase 40 mil combinações. Técnicos sorteiam com outras frequências (mais grisalhos, carecas, barbas e óculos); mulheres também (mais cabelos longos e cacheados). Uma opção com `"sexo"` no JSON só serve para esse sexo.

**Pode mudar as opções sem pedir:** acrescentar ou tirar uma opção no JSON não exige código. Quem tinha uma opção que deixou de existir ganha outra, sempre a mesma para a mesma pessoa. Só não troque o nome das seis partes.

**Saves antigos:** o número antigo vira um conjunto de partes de forma estável; sem o campo, a aparência sai do id. O sexo de quem ainda não tinha sai do primeiro nome da pessoa, e uma barba que não serve é trocada por `"nenhuma"`.

## 2.12 Mundial — **[PRONTO]** (10/12)

Decisões do dono (GDD 8.10): só o **campeão da Nacional na etapa 2** vai, direto à fase suíça; 6 regiões e 20 times; MD1 com MD3 nos jogos decisivos; premiação grande. Regras em `data/config/mundial.json`.

**Calendário (novembro):** play-in nos dias 302, 304 e 306; fase suíça em 308, 310, 312, 314 e 316; quartas em 320, semifinal em 324 e final em 328. O torneio é montado no fim da etapa 2 (por volta do dia 293).

**Formato:**
- **Play-in:** dois grupos de 4 (A e B), em dupla eliminação MD3. Quem vence duas séries se classifica; quem perde duas cai. Rodadas: `info.jogo` = `"abertura"`, depois `"vencedores"` e `"eliminacao"`, depois `"decisiva"`.
- **Fase suíça:** 16 times. Cada rodada pareia times com a mesma campanha. 3 vitórias classificam; 3 derrotas eliminam. A série é MD3 quando classifica ou elimina alguém (`info.decisiva`); senão, MD1.
- **Mata-mata:** 8 times em chave fixa (3-0 primeiro, depois 3-1 e 3-2). Quartas, semifinal e final em MD5, com fearless.

### O jogo do jogador

Funciona como nos playoffs da liga: `proximo_compromisso()` devolve `"liga": "mundial"`, `"tipo"` (`"suica"`, `"quartas"`, `"semifinal"`, `"final"`) e **`"formato"`: `"MD1"`, `"MD3"` ou `"MD5"`** (o campo também passou a valer para a liga). Depois disso, `iniciar_draft`, `jogar_compromisso_automatico`, `"indisponiveis"` (fearless), `"escalacao"`, `relatorio_olheiro()` (que agora lê estrangeiros), coletiva e notas funcionam sem mudança. Enquanto a próxima rodada não foi sorteada, `proximo_compromisso()` traz o dia da próxima fase e `"adversario": {"id": "", "nome": "A definir", "sigla": "?"}`. Toda série pública (`serie_publica`, em `estado_liga` e no Mundial) ganhou **`"melhor_de"`** (1, 3 ou 5).

### Leitura

| Função | Retorno |
|---|---|
| `Jogo.estado_mundial()` | `{}` antes do primeiro Mundial. Senão, o do ano (o em andamento ou o último): `{"ano", "fase"` (`"play_in"` \| `"suica"` \| `"mata_mata"` \| `"encerrada"`), `"rodada_suica"` (0 a 5), `"times": [{time + "regiao", "regiao_nome", "campanha": {"v", "d"}, "situacao"` (`"ativo"` ou a fase em que parou: `"play_in"`, `"suica"`, `"quartas"`, `"semifinal"`, `"vice"`, `"campeao"`), `"entrada"` (`"suica"` \| `"play_in"`)}], `"play_in": [série]`, `"grupos_play_in": {"A": [ids], "B": [ids]}`, `"suica": [série]`, `"mata_mata": {"quartas": [série], "semifinal": [série], "final": [série]}`, `"seu_time": {"classificado", "situacao", "campanha"}`, `"premios": {fase: valor}`, `"lideres"` (como na liga), `"resultado"` (só encerrado: igual a um item de `historico_mundial()`)}`. Cada série é a mesma da liga, mais `"melhor_de"` e `"info"`: no play-in `{"grupo", "rodada", "jogo"}`; na suíça `{"rodada", "campanha" ("1-0"...), "decisiva"}`; no mata-mata `{"chave"}`. |
| `Jogo.regioes_mundiais()` | `[{"id", "nome", "nivel"` (`"sua"` \| `"forte"` \| `"media"` \| `"fraca"`), `"estilo"` (frase pronta), `"vagas": {"suica", "play_in"}`, `"times": [time + "forca"]}]`, com a sua região primeiro. A `"forca"` é só para ordenar a lista: **não mostre o número** (vale a mesma regra do meta). |
| `Jogo.historico_mundial()` | `[{"ano", "campeao": {time}, "vice": {time}, "campeao_regiao", "seu_resultado"` (`""` se você não foi; senão a fase em que parou), `"mvp": {"jogador_id", "apelido", "time": {time}, "posicao", "nota_media", "jogos", "destaques"}` (ou `{}`), `"selecao": {posicao: mesmo formato}}]`, do mais antigo ao mais recente. |
| `Jogo.memoria_do_clube()` | Os Mundiais que você disputou entram em `"temporadas"` como `{"ano", "etapa": 3, "liga": "mundial", "posicao"` (1 campeão, 2 vice, 3 semifinal, 5 quartas, 9 suíça), `"fase"`, `"em_andamento"`}; o título vai para `"titulos"` com `"liga": "mundial"`. |
| `Jogo.detalhe_time(id)` | Também funciona com os estrangeiros. Todo resumo de time ganhou `"regiao"`, `"regiao_nome"` e `"estrangeiro"`. Nos estrangeiros, todos os jogadores vêm com `"disposicao": "nao_vende"` (não negociam com a sua região) e `"estatisticas_etapa"` traz os números do Mundial. |

### Sinais

| Sinal | Quando |
|---|---|
| `mundial_definido(estado)` | Fim da etapa 2: torneio montado (mesmo formato de `estado_mundial()`). Chega depois de `etapa_encerrada`. |
| `mundial_fase(fase)` | `"suica"` (play-in acabou) ou `"mata_mata"` (suíça acabou) |
| `mundial_encerrado(resumo)` | Final jogada; `resumo` = item de `historico_mundial()` |

Os sinais de sempre continuam: `dia_de_jogo`, `serie_encerrada`, `jogo_automatico`, `coletiva_aberta`, `premio_recebido`. Na caixa chegam `"mundial_definido"` (`dados.classificado`) e `"mundial_encerrado"` (`dados.seu_resultado`).

**Prêmios (fase em que o time parou):** play-in R$ 15 mil · suíça R$ 30 mil · quartas R$ 60 mil · semifinal R$ 100 mil · vice R$ 180 mil · campeão R$ 350 mil. A reputação e a torcida também sobem; o título vale +15 nas duas. Ao se classificar, o clube paga o "bônus de Mundial" previsto nos contratos. **Vencer o Mundial no Difícil desbloqueia o Pesadelo.**

## 2.13 Cansaço e férias do técnico; fãs — **[PRONTO]** (18/12)

Decisões do dono em 18/12. Valores em `data/config/tecnicos.json` (`cansaco`) e `data/config/clube.json` (`fas`).

### Técnico

| Função | Retorno |
|---|---|
| `Jogo.tecnico_atual()` | Ganhou `"ferias"` (`{}` ou `{"inicio", "volta_no_dia", "forcadas"}`), `"rendimento"` (100 até 60 de cansaço; cai até 60 em 100 de cansaço), `"dias_de_ferias"` (quantos dias ele precisaria se saísse agora) e `"treinando"`. `"cansaco"` (0 a 100) já existia. |
| `Jogo.tirar_ferias_tecnico()` | `{"ok", "dias", "volta_no_dia"}`. Dias proporcionais ao cansaço (até 30; mínimo 3). Erros: `tecnico`/`sem_tecnico`, `ja_de_ferias`, `treinando`, `sem_cansaco`. |
| `Jogo.treinar_tecnico(...)` | Novo erro `tecnico`/`de_ferias`. |
| `Jogo.cursos_do_tecnico()` | **(22/12)** `[{"dias", "custo", "ganhos": {atributo: quanto sobe}, "motivo"}]`. `motivo` `""` = pode; senão `sem_tecnico`, `ja_treinando`, `de_ferias`, `sem_dinheiro` ou `dia_de_jogo`. Use no lugar de ler `SistemaTreino.regras()` na tela. |

**De férias**, o time fica sem técnico em tudo: draft (qualidade e Olheiro), bônus de Macro na partida, relatório do olheiro e treino. Ele não cansa mais, o salário segue na folha e, na volta, o cansaço zera. **Esgotado** (100), ele sai sozinho por 60 dias. Contratar outro técnico ou dispensar o atual encerra as férias.

**Sinais:** `tecnico_cansado(cansaco)` (passou de 60), `tecnico_esgotado(dias, volta_no_dia)`, `tecnico_saiu_de_ferias(dias, volta_no_dia)`, `tecnico_voltou_das_ferias(forcadas)`. Na caixa chegam `"tecnico_cansado"`, `"tecnico_esgotado"` e `"tecnico_voltou_das_ferias"`, com o texto concordando com o sexo.

**Sugestão de tela:** na ficha do técnico, uma barra de cansaço com a marca dos 60, o rendimento, e o botão "Mandar de férias (N dias)". Durante as férias, um selo "De férias até dia X" na sede e no draft.

### Fãs

- `Jogo.resumo_carreira()` ganhou `"fas"` (número inteiro).
- `Jogo.memoria_do_clube()` ganhou `"fas": {"valor", "variacao_mes"}`.
- Os fãs mudam no fim de cada mês, puxados pela reputação, pela torcida e pela liga, e dão saltos com título, acesso e Mundial.
- **Pode mostrar o número** (é o "tamanho" do clube; a reputação continua sendo o número de 0 a 100).

## 2.14 Bootcamp, meta, patrocínio e convites — **[PRONTO]** (18/12)

Decisões do dono em 18/12 (as quatro recomendações). Valores em `data/config/treino.json` (`bootcamp`), `data/config/draft.json` (`meta`), `data/config/patrocinio.json` e `data/config/eventos.json`.

### Bootcamp

| Função | Retorno |
|---|---|
| `Jogo.bootcamp()` | `{}` fora das janelas e sem bootcamp ativo. Senão `{"id"` (`"junho"` \| `"mundial"`), `"nome"`, `"dias"` (7), `"custo"`, `"pessoas"`, `"ultimo_inicio"` (dia absoluto), `"feito"`, `"motivo"`, `"ativo": {} ou {"inicio", "ate", "janela"}}`. `motivo` `""` = pode fazer; senão `"ja_feito"`, `"em_andamento"`, `"nao_classificado"`, `"sem_elenco"`, `"sem_dinheiro"`. |
| `Jogo.iniciar_bootcamp()` | `{"ok", "ate", "custo"}`. Erros em `bootcamp`: `fora_da_janela`, os motivos acima e `dia_de_jogo`. |

**Janelas:** pausa de junho (começo entre os dias 151 e 178) e antes do Mundial (começo entre 294 e 301; só para quem se classificou). Uma por janela por ano. **Custo:** R$ 3.000 por pessoa (elenco + técnico). **Efeito:** treinos rendem +50% nos 7 dias, e no fim do último dia o elenco fica com energia cheia. **Sinais:** `bootcamp_iniciado(ate)` e `bootcamp_encerrado(janela)`; na caixa chega `"bootcamp_encerrado"`.

### Meta (setas do técnico)

| Função | Retorno |
|---|---|
| `Jogo.meta_conhecido()` | `{"patch", "conhecidos", "total", "campeoes": {id: {"leitura", "fonte"}}, "anterior": {id: leitura do patch passado}, "estudando" (tem técnico trabalhando hoje), "por_semana" (quantos campeões ele descobre por semana)}`. |
| `Jogo.estado_draft()` | Cada campeão ganhou `"meta"` (`"alta"` \| `"estavel"` \| `"baixa"` \| `""` desconhecido) e `"meta_fonte"` (`"tecnico"` \| `"uso"` \| `""`). |

**Como funciona:**
- O técnico estuda todo dia: cerca de 1,2 campeão por dia com Conhecimento 100, proporcionalmente menos abaixo disso. Não estuda de férias, e com cansaço estuda menos.
- A leitura do técnico **pode errar** (com Conhecimento 100 acerta cerca de 95%; com 50, cerca de 75%).
- Um campeão que o elenco jogou em 3 dias diferentes do patch, em treino ou em jogo oficial, vem com `"fonte": "uso"` e **sempre certo**.
- A cada patch novo tudo volta a ser desconhecido, e o que se sabia vai para `"anterior"`.
- **Nunca mostre número de força.** Sugestão de tela: seta verde para cima, traço cinza, seta vermelha para baixo; com `"fonte": "tecnico"`, um pequeno "palpite do técnico"; vazio, um "?" discreto.

### Patrocínio

| Função | Retorno |
|---|---|
| `Jogo.patrocinio()` | `{"atual": {} ou {"id", "marca", "setor", "mensal", "duracao_meses", "bonus_titulo", "multa", "inicio", "fim", "meses_restantes", "multa_para_romper"}, "propostas": [{"id", "marca", "setor", "mensal", "duracao_meses", "bonus_titulo", "multa", "expira"}], "referencia_mensal"}` |
| `Jogo.aceitar_patrocinio(id)` | `{"ok", "contrato", "multa_paga"}`. Trocar de patrocinador fora da janela de renovação paga a multa do atual. Erros: `proposta`/`proposta_inexistente`, `dinheiro`/`sem_dinheiro`. |
| `Jogo.romper_patrocinio()` | `{"ok", "multa_paga"}`. Erros: `patrocinio`/`sem_patrocinio`, `dinheiro`/`sem_dinheiro`. |

**Propostas:** chegam no dia 1 da carreira, no dia 151 e no dia 331 de cada ano, quando o clube não tem patrocinador ou o contrato acaba em até 60 dias. São 2 propostas (3 com reputação 30 ou mais) e valem 21 dias. **Valor mensal** pela reputação: cerca de R$ 2 mil com reputação 10, R$ 8,5 mil com 40 e R$ 30 mil com 80 (±20% por proposta; contratos de 12 meses pagam 90%). A mensalidade entra no dia de pagamento, no livro-caixa como `"Patrocínio (marca)"`, categoria `"patrocinio"`. O **bônus de título** é pago em cada título (etapa ou Mundial). A **multa** para romper é de 2 mensalidades, e zera nos últimos 60 dias do contrato. **Sinais:** `patrocinio_propostas(lista)`, `patrocinio_assinado(contrato)`, `patrocinio_encerrado(contrato, motivo)` (`"fim_do_contrato"` \| `"rompido"`). Na caixa: `"patrocinio_propostas"` (pede resposta, `ref` `"patrocinio:<lote>"`) e `"patrocinio_encerrado"`.

### Convites e acontecimentos

| Função | Retorno |
|---|---|
| `Jogo.eventos_pendentes()` | `[{"id", "tipo", "dia", "expira", "titulo", "texto", "alvo"` (jogador_id ou `""`), `"valores": {"valor", "custo"}, "opcoes": [{"id", "texto", "resumo"}], "ao_expirar"` (resumo do que acontece sem resposta)`}]`. O `resumo` de cada opção já vem pronto para o botão: "+R$ 7.500 · +3% de fãs · −15 de energia no elenco". |
| `Jogo.responder_evento(id, opcao)` | `{"ok", "resumo"}`. Erros em `evento`: `evento_inexistente`, `opcao_invalida`, `sem_dinheiro`. |

**Como funcionam:**
- Chegam em média 2 por mês; com reputação 0 vem a metade, e com 80, uma vez e meia.
- No máximo 3 ficam esperando ao mesmo tempo, e cada um vale 5 dias.
- Tipos (`"tipo"`): `"exibicao"` (reputação 15+), `"podcast"`, `"streamer"` (reputação 25+), `"encontro_fas"`, `"beneficente"` (reputação 20+) e `"polemica"`.
- Cada um chega na caixa como `"evento"`, com `ref` `"evento:<id>"` e `dados.evento_id`, e é marcado como respondido sozinho.
- **Sinal:** `evento_novo(evento)`.

O livro-caixa ganhou as categorias `"patrocinio"` e `"eventos"`.

## 3. Dados que a interface pode ler **[PLANEJADO]**

Resumo dos modelos. Os campos exatos serão listados aqui quando cada modelo for implementado.

| Modelo | Principais informações |
|---|---|
| `Jogador` | **[PRONTO na lógica, ainda sem ação para a interface]** apelido, nome real, idade, posição principal e secundárias, atributos (Resistência, Mental, Farm, Micro, Macro), energia, satisfação, lealdade, experiência, domínio de campeões, contrato. Traços ocultos só aparecem quando descobertos. |
| `Tecnico` | nome, atributos (Macro, Conhecimento, Olheiro), cansaço, salário, disponibilidade (treinando, de férias) |
| `Campeao` | **[PRONTO]** ver seção 2.4 |
| `Time` | nome, elenco (5 titulares + 5 reservas), técnico, dinheiro, reputação |
| `Contrato` | duração, salário, luvas, multa rescisória, bônus, cláusula de titular |
| `Liga` | nível (regional/nacional), times, tabela, rodada atual, playoffs |
| `Agenda` | atividades de cada jogador em cada dia da semana |

## 4. Ações que a interface pode chamar **[PLANEJADO]**

Lista inicial; será detalhada com parâmetros e retornos em cada etapa.

| Área | Ações previstas |
|---|---|
| Carreira | **Prontas:** ver 2.1. **Planejada:** `avancar_dia()` |
| Mercado | `buscar_jogadores(filtros)`, `fazer_proposta(...)`, `negociar(...)`, `propor_troca(...)` |
| Técnico | `publicar_anuncio(tamanho, oferta_minima)`, `contratar_tecnico(...)`, `dar_ferias()`, `treinar_tecnico(atributo)` |
| Elenco | `definir_titulares(...)`, `conversar(jogador, tipo)`, `definir_capitao(jogador)` |
| Agenda e treino | `definir_atividade(jogador, dia, atividade)` |
| Draft | `banir(campeao)`, `escolher(campeao, jogador)` |
| Partida | **Pronta:** `simular_partida_do_draft()` (seção 2.7) |

## 5. Sinais **[PLANEJADO]**

| Sinal | Quando |
|---|---|
| `dia_avancou(data)` | Um dia passou |
| `dinheiro_mudou(valor)` | O caixa mudou |
| `jogador_contratado(jogador)` / `jogador_saiu(jogador, motivo)` | Mudança no elenco |
| `proposta_recebida(proposta)` | Outro time quer um jogador seu |
| `contrato_vencendo(jogador, dias)` | Avisos de 3 meses e 1 semana |
| `satisfacao_mudou(jogador)` | Ego, banco, salário, promessas |
| `candidatos_chegaram(anuncio)` | Técnicos responderam ao anúncio |
| `partida_simulada(partida)` | **[PRONTO]** A partida está pronta para ser exibida (seção 2.7) |
| `temporada_terminou(resumo)` | Fim de temporada, acesso e rebaixamento |

## 6. Linha do tempo da partida — **[PRONTO]**

Substituída pela seção 2.7.
