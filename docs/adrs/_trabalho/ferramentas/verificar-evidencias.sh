#!/usr/bin/env bash
# Confere as evidências citadas em arquivos Markdown, como o avaliador do desafio:
#   - todo hash entre crases existe no repositório   (git cat-file -e <hash>)
#   - todo caminho entre crases existe na história da main (git log main --oneline -- <caminho>)
#
# Uso: verificar-evidencias.sh <repositorio> <arquivo.md> [<arquivo.md> ...]
# Saída: lista de falhas e um resumo; código 1 se houver falha.

set -u

if [ $# -lt 2 ]; then
  echo "uso: $0 <repositorio> <arquivo.md> [...]" >&2
  exit 2
fi

REPO="$1"; shift

# Raízes de caminho do repositório da Horalis (pastas e arquivos da raiz).
PADRAO_CAMINHO='^(app|bootstrap|config|contexto|database|docker|docs|lang|public|resources|routes|scripts|storage|tests)/|^(\.env\.example|\.gitignore|\.gitattributes|\.editorconfig|\.dockerignore|\.php_cs\.dist|\.styleci\.yml|artisan|composer\.json|composer\.lock|docker-compose\.yml|package\.json|phpunit\.xml|pint\.json|README\.md|webpack\.mix\.js)$'

falhas=0; hashes=0; caminhos=0

for arq in "$@"; do
  # Tokens entre crases, um por linha, sem repetição.
  while IFS= read -r token; do
    [ -z "$token" ] && continue
    if [[ "$token" =~ ^[0-9a-f]{7,40}$ ]]; then
      hashes=$((hashes + 1))
      if ! git -C "$REPO" cat-file -e "$token^{commit}" 2>/dev/null; then
        echo "FALHA hash    $token   ($arq)"
        falhas=$((falhas + 1))
      fi
    elif [[ "$token" =~ $PADRAO_CAMINHO ]]; then
      caminhos=$((caminhos + 1))
      if [ -z "$(git -C "$REPO" log main --oneline -- "$token" 2>/dev/null | head -1)" ]; then
        echo "FALHA caminho $token   ($arq)"
        falhas=$((falhas + 1))
      fi
    fi
  done < <(grep -o '`[^`]*`' "$arq" | tr -d '`' | sort -u)
done

echo "conferidos: $hashes hashes, $caminhos caminhos; falhas: $falhas"
[ "$falhas" -eq 0 ]
