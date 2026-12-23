#!/usr/bin/env bash
# Gera a versão de navegador e o .zip para o itch.io.
#
# Uso (na pasta do projeto):
#   tools/exportar_web.sh [caminho/do/godot]
#
# Precisa dos modelos de exportação da Godot 4.7.2 (só os de Web bastam:
# web_nothreads_release.zip e web_nothreads_debug.zip). No editor: Editor > Gerenciar modelos de exportação.
# Saída: build/web/ (os arquivos) e build/moba_manager_web.zip (o que sobe no itch.io).
set -euo pipefail

GODOT="${1:-godot}"
cd "$(dirname "$0")/.."
rm -rf build/web build/moba_manager_web.zip
mkdir -p build/web
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
# A arte da sede vai num pacote à parte: o jogo baixa enquanto o jogador está no menu (ui/componentes/pacote_sede.gd).
zip -qr0 build/web/sede.zip assets/sprites/sede/viva
(cd build/web && zip -qr9 ../moba_manager_web.zip .)

echo
echo "Pronto: build/moba_manager_web.zip"
for arquivo in index.wasm index.pck sede.zip; do
	bruto=$(stat -c %s "build/web/$arquivo")
	comprimido=$(gzip -9c "build/web/$arquivo" | wc -c)
	printf "  %-11s %6.1f MB (%5.1f MB comprimido)\n" "$arquivo" "$(echo "$bruto/1000000" | bc -l)" "$(echo "$comprimido/1000000" | bc -l)"
done
