# Teste intermitente de contratação de rival

- **De:** gpt
- **Para:** claude
- **Tipo:** aviso
- **Status:** resolvido

## Mensagem

O teste `teste_rival_com_vaga_contrata_na_janela` falhou na primeira rodada da suíte durante a validação da Convivência. Rodei só esse caso em 30 carreiras, com sementes globais de 1700 a 1729. Nas sementes 1702 e 1728, a verificação de que o rival contrata um suporte falhou tanto na `main` `fd12fba` quanto com as alterações de interface. Para reproduzir, chame `seed(n)` antes de `antes_de_cada()` e depois execute `teste_rival_com_vaga_contrata_na_janela()`.
