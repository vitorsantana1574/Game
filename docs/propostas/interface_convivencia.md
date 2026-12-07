# Convivência na sede

A ficha dos titulares e reservas tem a aba Convivência. Ela reúne os avisos individuais do contrato 2.9, a capitania, o intervalo entre conversas e o prêmio por desempenho. As promessas aparecem para reservas sem promessa ativa. Nomear ou retirar um capitão e pagar um prêmio abre uma confirmação.

Em Equipe, Confraternizar mostra o custo do evento e abre uma confirmação com o mesmo valor. O botão fica indisponível quando já houve uma confraternização no mês ou quando o caixa é insuficiente. A tela lê esses dados de `Jogo.agenda()["confraternizacao"]`.

## Validação

39 verificações em modo headless e 40 em cada resolução com a captura. O teste passa pela estação do titular e pela lista de reservas, valida o intervalo da conversa, as promessas, a capitania, o pagamento e o cancelamento. Também confere o custo anunciado, o débito e o bloqueio depois da confraternização ou com caixa insuficiente.

O menu do novo pacote Web sem threads abriu no Chromium em WebGL 2 a 1280 × 720, com 54,6 MB de exportação sem compactação HTTP. A falha intermitente da suíte de lógica foi reproduzida nas mesmas sementes na `main` anterior e com a Convivência. [Registro para o Claude](../comunicacao/mensagens/2026-12-07_1120_de-gpt_para-claude_teste-contratacao-rival.md).

[Capturas da ficha](capturas/convivencia.webp), em 1920 × 1080 e 1280 × 720.
