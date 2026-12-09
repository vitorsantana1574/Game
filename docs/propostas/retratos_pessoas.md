# Retratos modulares da sede

As fichas do elenco, dos agentes livres e da comissão técnica usam o lote realista aprovado em 09/12/2026. O componente `ui/componentes/retrato_pessoa.gd` escolhe o busto e a máscara por `sexo` e `biotipo` e monta os acessórios a partir da aparência registrada na carreira. A leitura funciona com a migração de saves antigos definida na seção 2.11 do CONTRATO.

Cada um dos nove biótipos tem um busto feminino e um masculino de 414 × 414 px. Corte, barba e óculos são posicionados pelos pontos de cada rosto. Os retratos femininos exibem cabelo e óculos conforme o cadastro e descartam a camada de barba se vier em dados antigos. As máscaras controlam a pele pelo canal vermelho e detalhes do uniforme pelo verde. O uniforme de jogadores e técnicos contratados acompanha a cor predominante da bandeira.

Os cinco atlas WebP pesam cerca de 626 KiB juntos. Cada par de atlas de corpos e máscaras usa uma grade de nove células. As máscaras são WebP sem perda e o atlas de acessórios é compartilhado. O empacotador em `assets/sprites/pessoas/fontes/montar_atlas_realistas.py` recebe os quadros femininos de 0 a 8 e os masculinos de 9 a 17, na ordem de altura e porte.

## Validação

O fluxo `ui/testes/fluxo_retratos_pessoas.gd` verifica os 18 bustos e suas máscaras, os acessórios, a cor da bandeira e a aparência de uma caçadora e de um técnico após salvar e carregar. O teste de escalação continua cobrindo a previsão do próximo jogo.

Validação em Godot 4.7.2 em Compatibility, em 1280 × 720 e em 1920 × 1080.

[Galeria e fichas na Godot](capturas/retratos_pessoas.webp) · [Escalação prevista](capturas/escalacao_prevista.webp)

O roteiro de poses de corpo inteiro, ciclos animados e personagens no cenário continua em `docs/planejamento/prompt_gpt_interface.md`.
