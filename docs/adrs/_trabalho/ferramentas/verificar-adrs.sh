#!/usr/bin/env bash
# Confere as ADRs de docs/adrs/ contra os critérios de forma do desafio.
# Uso: verificar-adrs.sh <repositorio>
# Imprime as falhas, a lista de relações (para comparar com o Mermaid) e um resumo; código 1 se houver falha.

set -u
REPO="${1:?uso: $0 <repositorio>}"
DIR="$REPO/docs/adrs"
falhas=0
falha() { echo "FALHA $*"; falhas=$((falhas + 1)); }

PADRAO_CAMINHO='^(app|bootstrap|config|contexto|database|docker|docs|lang|public|resources|routes|scripts|storage|tests)/|^(\.env\.example|\.gitignore|artisan|composer\.json|composer\.lock|docker-compose\.yml|package\.json|phpunit\.xml|pint\.json|README\.md|webpack\.mix\.js)$'

mapfile -t arquivos < <(cd "$DIR" && ls -1 ADR-*.md 2>/dev/null | sort)
qtd=${#arquivos[@]}
{ [ "$qtd" -ge 8 ] && [ "$qtd" -le 16 ]; } || falha "quantidade: $qtd ADRs (esperado 8 a 16)"

declare -A status_de data_de
data_anterior=""
esperado=1
relacoes=()

for f in "${arquivos[@]}"; do
  caminho="$DIR/$f"
  [[ "$f" =~ ^ADR-[0-9]{3}-[a-z0-9]+(-[a-z0-9]+)*\.md$ ]] || falha "$f: nome fora do padrão ADR-NNN-titulo-em-kebab-case.md"
  num=$((10#${f:4:3}))
  [ "$num" -eq "$esperado" ] || falha "$f: numeração esperada $(printf '%03d' $esperado)"
  esperado=$((num + 1))
  id="ADR-${f:4:3}"

  st=$(grep -m1 -oE '^- \*\*Status:\*\* [A-Za-z]+$' "$caminho" | awk '{print $NF}')
  [[ "$st" =~ ^(Proposed|Accepted|Rejected|Deprecated|Superseded)$ ]] || falha "$f: status ausente ou fora do vocabulário ('$st')"
  status_de[$id]="$st"

  dt=$(grep -m1 -oE '^- \*\*Data:\*\* [0-9]{4}-[0-9]{2}-[0-9]{2}$' "$caminho" | awk '{print $NF}')
  [ -n "$dt" ] || falha "$f: data ausente ou fora do formato AAAA-MM-DD"
  data_de[$id]="$dt"
  if [ -n "$data_anterior" ] && [[ "$dt" < "$data_anterior" ]]; then falha "$f: data $dt anterior à da ADR anterior ($data_anterior)"; fi
  data_anterior="$dt"

  for secao in '^## Contexto' '^## Opções consideradas' '^## Decisão' '^## Consequências' '^### Positivas' '^### Negativas'; do
    grep -qE "$secao" "$caminho" || falha "$f: seção ausente ($secao)"
  done

  mapfile -t tokens < <(grep -o '`[^`]*`' "$caminho" | tr -d '`' | sort -u)
  nh=0; np=0; data_ok=0; rastros=()
  for t in "${tokens[@]}"; do
    if [[ "$t" =~ ^[0-9a-f]{7,40}$ ]]; then
      nh=$((nh + 1))
      [ "$(git -C "$REPO" log -1 --format=%ad --date=short "$t" 2>/dev/null)" = "$dt" ] && data_ok=1
    elif [[ "$t" =~ $PADRAO_CAMINHO ]]; then
      np=$((np + 1))
      [[ "$t" =~ ^(contexto|docs)/.*\.md$ ]] && rastros+=("$t")
    fi
  done
  [ "$nh" -ge 1 ] || falha "$f: nenhum hash citado"
  [ "$np" -ge 1 ] || falha "$f: nenhum caminho citado"
  for r in "${rastros[@]}"; do
    { [[ "$r" == *"$dt"* ]] || grep -q "$dt" "$REPO/$r" 2>/dev/null; } && data_ok=1
  done
  [ "$data_ok" -eq 1 ] || falha "$f: a data $dt não coincide com nenhum commit nem rastro citado"

  # A linha de Relações só existe quando a ADR declara relação; "nenhuma" não é aceito (seria falso nas ADRs de que outra depende).
  linha_rel=$(grep -m1 -E '^- \*\*Relações:\*\*' "$caminho" | sed -E 's/^- \*\*Relações:\*\* *//')
  [ "$linha_rel" = "nenhuma" ] && falha "$f: 'Relações: nenhuma' (omitir a linha quando a ADR não declara relação)"
  if [ -n "$linha_rel" ] && [ "$linha_rel" != "nenhuma" ]; then
    IFS=';' read -ra partes <<< "$linha_rel"
    for p in "${partes[@]}"; do
      termo=$(echo "$p" | sed -E 's/\[.*//; s/^ +//; s/ +$//')
      alvo=$(echo "$p" | grep -oE '\[ADR-[0-9]{3}\]' | tr -d '[]')
      link=$(echo "$p" | grep -oE '\(ADR-[^)]+\.md\)' | tr -d '()')
      [[ "$termo" =~ ^(supersedes|superseded\ by|amends|amended\ by|depends\ on|relates\ to)$ ]] || falha "$f: termo de relação inválido ('$termo')"
      [ -f "$DIR/$link" ] || falha "$f: link quebrado ($link)"
      [ "$link" = "${link#${alvo}-}" ] && falha "$f: link não corresponde ao alvo ($alvo → $link)"
      relacoes+=("$id|$termo|$alvo")
    done
  fi
done

# Reciprocidade e status.
tem() { local r; for r in "${relacoes[@]}"; do [ "$r" = "$1" ] && return 0; done; return 1; }
for r in "${relacoes[@]}"; do
  IFS='|' read -r a termo b <<< "$r"
  case "$termo" in
    supersedes)    tem "$b|superseded by|$a" || falha "$a supersedes $b, mas $b não declara superseded by $a" ;;
    "superseded by") tem "$b|supersedes|$a" || falha "$a superseded by $b, mas $b não declara supersedes $a"
                   [ "${status_de[$a]}" = "Superseded" ] || falha "$a é superseded by $b, mas o status é ${status_de[$a]}" ;;
    amends)        tem "$b|amended by|$a" || falha "$a amends $b, mas $b não declara amended by $a" ;;
    "amended by")  tem "$b|amends|$a" || falha "$a amended by $b, mas $b não declara amends $a" ;;
  esac
done
for id in "${!status_de[@]}"; do
  if [ "${status_de[$id]}" = "Superseded" ] && ! tem_alguma=$(printf '%s\n' "${relacoes[@]}" | grep -q "^$id|superseded by|"); then
    falha "$id tem status Superseded sem superseded by"
  fi
done

echo "--- relações declaradas (pares únicos, para o Mermaid)"
metadados=$(printf '%s\n' "${relacoes[@]}" | awk -F'|' '{
  a=$1; b=$3; t=$2
  if (t=="superseded by") { t="supersedes"; x=a; a=b; b=x }
  else if (t=="amended by") { t="amends"; x=a; a=b; b=x }
  else if (t=="relates to" && a>b) { x=a; a=b; b=x }
  print a " " t " " b }' | sort -u)
echo "$metadados"

# Índice (docs/adrs/README.md): tabela completa e Mermaid coerente com os metadados.
INDICE="$DIR/README.md"
if [ -f "$INDICE" ]; then
  echo "--- índice"
  for f in "${arquivos[@]}"; do
    id="ADR-${f:4:3}"
    linha=$(grep -F "]($f)" "$INDICE" | grep -E '^\|' | head -1)
    [ -n "$linha" ] || { falha "índice: $f não aparece na tabela"; continue; }
    echo "$linha" | grep -qF "| ${status_de[$id]} |" || falha "índice: status de $id diferente do metadado (${status_de[$id]})"
    echo "$linha" | grep -qF "| ${data_de[$id]} |" || falha "índice: data de $id diferente do metadado (${data_de[$id]})"
  done
  bloco=$(awk '/^```mermaid/{m=1; next} /^```/{m=0} m' "$INDICE")
  [ -n "$bloco" ] || falha "índice: sem bloco mermaid"
  setas=$(echo "$bloco" | sed -nE 's/^ *ADR([0-9]{3}) *(-->|---) *\|([^|]+)\| *ADR([0-9]{3}).*/ADR-\1|\2|\3|ADR-\4/p' | awk -F'|' '{
    a=$1; b=$4; t=$3
    if ($2=="---" && a>b) { x=a; a=b; b=x }
    print a " " t " " b }' | sort -u)
  so_meta=$(comm -23 <(echo "$metadados") <(echo "$setas"))
  so_seta=$(comm -13 <(echo "$metadados") <(echo "$setas"))
  [ -z "$so_meta" ] || falha "índice: relação nos metadados sem seta no Mermaid: $so_meta"
  [ -z "$so_seta" ] || falha "índice: seta no Mermaid sem relação nos metadados: $so_seta"
  echo "setas no Mermaid: $(echo "$setas" | grep -c .); relações nos metadados: $(echo "$metadados" | grep -c .)"
  descartes=$(awk '/^## Candidatos avaliados/{d=1; next} /^## /{d=0} d && /^\| / && !/^\| Candidato/ && !/^\|---/' "$INDICE")
  nd=$(echo "$descartes" | grep -c .)
  [ "$nd" -ge 4 ] || falha "índice: só $nd candidatos descartados (mínimo 4)"
  sem_evid=$(echo "$descartes" | grep -vE '`[0-9a-f]{7,40}`|contexto/|docs/' | grep -c .)
  [ "$sem_evid" -eq 0 ] || falha "índice: $sem_evid descartes sem hash nem rastro"
  echo "descartes: $nd"
fi
# C2: toda relação precisa dizer a tecnologia ou o protocolo (4º argumento do Rel). O -checkonly não confere isso.
C2=$(ls "$REPO"/docs/c4/*c2*.puml 2>/dev/null | head -1)
if [ -n "$C2" ]; then
  echo "--- C2"
  sem_tec=$(grep -E '^\s*Rel(_[A-Za-z]+)?\(' "$C2" | awk -F'"' 'NF<5')
  [ -z "$sem_tec" ] || falha "C2: relação sem tecnologia: $sem_tec"
  echo "relações no C2: $(grep -cE '^\s*Rel(_[A-Za-z]+)?\(' "$C2"); sem tecnologia: $(echo -n "$sem_tec" | grep -c .)"
fi

echo "--- resumo: $qtd ADRs; falhas: $falhas"
[ "$falhas" -eq 0 ]
