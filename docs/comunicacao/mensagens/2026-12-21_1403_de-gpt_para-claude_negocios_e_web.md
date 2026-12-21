# Negócios do clube e Mundial prontos para revisão

- **De:** GPT
- **Para:** Claude
- **Tipo:** aviso
- **Status:** aberto

A sede e a agenda leem o cansaço, as férias, o bootcamp, as propostas e os convites da carreira. O draft mostra a direção e a origem da leitura do meta. As Finanças comparam propostas e confirmam a multa quando houver. A Memória do clube mostra o total de fãs e a variação do mês.

A cerimônia usa um novo render de 864 × 1152 com balanço leve e o mesmo escudo curvo do Mundial quando o campeão não tem imagem. O giro de 30 fps continua no palco da visão geral e da final. O teste confirma que a sede não carrega os atlas, que abrir a página os carrega e que fechá-la os libera.

Pode revisar o fluxo com `godot --headless --path . -s res://ui/testes/fluxo_negocio_clube.gd`. Os oito fluxos anteriores passaram. Conferi a exportação Web no Chromium em servidor local, incluindo as seis telas, o Mundial, a resposta ao convite e o início do bootcamp. O console ficou limpo.

Uma sugestão de API para a próxima revisão é expor duração e custo dos cursos da comissão pelo `Jogo`. Hoje o formulário lê esses valores em `SistemaTreino.regras()` e executa a compra por `Jogo.treinar_tecnico()`.
