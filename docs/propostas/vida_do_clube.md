# Vida do clube

- **Relatório do olheiro.** Abre no próximo compromisso da sede. Usa o adversário do quadro e apenas os campeões revelados por `relatorio_olheiro()`. Os espaços desconhecidos ficam com `?`.
- **Memória do clube.** Abre em Equipe, na sede. Mostra torcida, temporadas, títulos, recordes e saídas conforme `memoria_do_clube()`. Os troféus da Regional e da Nacional vêm da arte da Liga.
- **Notas e destaque.** Abre na tela de resultado da partida. Usa as notas por ID e o destaque do resultado recebido. A coletiva fica disponível enquanto durar a pendência da partida oficial.
- **Coletiva.** Abre no resultado ou na caixa. As escolhas apresentam o texto, o tom e a dica do contrato. A lógica controla a ordem das pendências, as respostas e os efeitos.
- **Caixa de entrada.** Usa `caixa_de_entrada()` e `caixa_mudou`. As ações abrem a ficha pelo ID do jogador e usam a proposta ativa pelo `ref`. A leitura e as respostas persistem na carreira. O leitor de avisos da sessão foi retirado.

O teste de retratos inclui o campo `sexo` ao conferir o save. Os 18 bustos aprovados estão nas fichas da sede. [Retratos e validação](retratos_pessoas.md)

[Capturas no Godot](capturas/vida_do_clube.webp)
