# Publicação no itch.io (versão de navegador)

> Testado em 21/12 e em 23/12, já com a sede nova. O jogo abre no Chrome, cria a carreira, salva e continua depois de recarregar a página.

## O que sobe

Um único arquivo: **`moba_manager_web.zip`**, com o `index.html` na raiz.

| Peça | Tamanho | Baixado pelo jogador (comprimido) |
|---|---|---|
| Motor (`index.wasm`) | 39,5 MB | 10,1 MB |
| Jogo (`index.pck`) | 36,8 MB | 36,2 MB |
| **Até o menu** | 76 MB | **cerca de 46 MB** (o orçamento é 60 MB) |
| Arte da sede (`sede.zip`), baixada enquanto o jogador está no menu | 70,5 MB | 70,1 MB |
| **Total** | 147 MB | **cerca de 116 MB** (o orçamento é 170 MB) |

A arte da sede fica fora do `index.pck` (filtro do modelo **Web**) e vai no `sede.zip`, ao lado do `index.html`. Quem cuida disso no jogo é `ui/componentes/pacote_sede.gd`. Se o jogador chegar à sede antes de o pacote terminar, vê a sala desfocada com "Abrindo a sede", e o resto da tela já funciona. A leitura também é aos poucos, uma imagem por quadro, porque o navegador não tem segundo plano. Testado no Chrome em 23/12, com o pacote atrasado de propósito e com o elenco completo.

O motor está na versão **sem threads**. Assim, o jogo roda no itch.io sem nenhuma configuração especial de servidor, em qualquer navegador moderno.

## Como gerar o .zip de novo

**Pelo editor da Godot 4.7.2:**
1. Instale os modelos de exportação, se ainda não tiver: **Editor > Gerenciar modelos de exportação > Baixar e instalar**.
2. Abra **Projeto > Exportar**. O modelo **Web** já está configurado em `export_presets.cfg`.
3. Clique em **Exportar projeto** e salve em `build/web/index.html`. Desmarque **Exportar com depuração**.
4. Crie o `sede.zip` dentro de `build/web`, com a pasta `assets/sprites/sede/viva` (com esse caminho inteiro dentro do .zip). O terminal, abaixo, faz isso sozinho.
5. Compacte o **conteúdo** da pasta `build/web` num .zip. O `index.html` precisa ficar na raiz do .zip, não dentro de uma subpasta.

**Pelo terminal:** rode `tools/exportar_web.sh caminho/do/godot`. Ele gera `build/moba_manager_web.zip` e mostra os tamanhos.

A pasta `build/` não vai para o GitHub.

## Passo a passo no itch.io

1. Entre em [itch.io](https://itch.io) e abra **Dashboard > Create new project**.
2. Preencha:
   - **Title:** MOBA Manager
   - **Kind of project:** **HTML**
   - **Pricing:** como preferir (para começar, *No payments*)
3. Em **Uploads**:
   - envie o `moba_manager_web.zip`;
   - marque **This file will be played in the browser**.
4. Em **Embed options**:
   - **Viewport dimensions:** 1280 × 720. O jogo se ajusta ao tamanho da janela.
   - Marque **Fullscreen button**. A experiência é melhor em tela cheia.
   - Deixe **SharedArrayBuffer support** desmarcado, porque não é necessário.
   - **Mobile friendly:** deixe desmarcado por enquanto, porque a interface foi feita para computador.
5. Em **Visibility & access**, comece com **Draft** ou **Restricted** (com senha) para testar. Quando estiver tudo certo, troque para **Public**.
6. Clique em **Save** e depois em **View page** para jogar.

## Bom saber

- **Saves:** ficam guardados no navegador de quem joga, no site do itch.io. Continuam lá entre uma visita e outra. Somem se a pessoa limpar os dados do site ou jogar em aba anônima.
- **Primeiro carregamento:** baixa cerca de 46 MB. Nas visitas seguintes, o navegador usa o que já está guardado.
- **Atualizar o jogo:** gere um .zip novo e envie no mesmo projeto. Apague o upload antigo ou troque o arquivo.
- **Áudio:** os navegadores só liberam o som depois do primeiro clique na página. Isso é normal.
