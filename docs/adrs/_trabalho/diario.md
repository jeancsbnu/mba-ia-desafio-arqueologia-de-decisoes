# Diário do trabalho com a IA

Registro feito durante o trabalho (não reconstruído no fim): o que foi pedido à IA, com que prompt, o que ela entregou e onde errou. É a fonte do `README.md` da raiz (Fase 7).

Ferramentas até aqui:

- **Claude Code** (app desktop, modelo Claude Opus 5.5), com acesso ao terminal: lê o `git log`, os rastros e o código direto no clone.
- **Plugin `adrs-management`** do curso (`fullcycle-claude-marketplace`): comando `adr-map` (agente `adr-analyzer`).
- **Plugin `diagrams-generator`** do curso: instalado, ainda não usado.
- **PlantUML** 1.2026.10 (`plantuml.jar` oficial, fora do repositório) para o `-checkonly`.
- **Script `verificar-evidencias.sh`** (fora do repositório): repete os dois comandos do critério de evidências em todo hash e caminho citado entre crases.

---

## 2026-11-30: leitura do enunciado e checklist

Prompt (do autor):

```text
rever o html "D:\Curso\IA\Desafio\Arqueologia de Decisões Reconstruindo o Porquê de um Legado com IA.txt" e planejar e fazer o checklist de implementação
```

O Claude Code leu o enunciado, o `contexto/LEIA-ME.md`, os rastros, o `git log` completo (163 commits) e o estado do código no HEAD, e montou um checklist com um mapa preliminar de decisões candidatas, descartes prováveis, armadilhas das fontes e as fases 0 a 8. O checklist fica fora do repositório (`Arqueologia de Decisões ...-Checklist.md`), porque o desafio só permite mudanças em `docs/adrs/`, `docs/HLD.md`, `docs/c4/` e `README.md`.

## 2026-11-30: setup (Fase 0)

- O clone local apontava para o `devfullcycle`; o fork foi criado no GitHub e o clone religado (`origin` = fork, `upstream` = original). As três `main` em `683762f`.
- `plantuml.jar` baixado da release oficial, SHA-256 conferido contra o publicado; `-checkonly` testado com a biblioteca C4 da stdlib (válido → 0, quebrado → 200).
- Plugins do curso instalados no escopo de **usuário**. Escopo de projeto gravaria `.claude/` no repositório e quebraria a restrição de pastas.
- Leitura dos prompts dos plugins antes de usar: o `adr-generate` grava em `docs/adrs/generated/<módulo>/` (subpasta não conta como ADR) e o `c4-generate` também gera o nível 4, que está fora de escopo.

## 2026-11-30: mapeamento com o plugin (Fase 1)

O `adr-map` grava em caminhos relativos à pasta atual, e a sessão estava aberta em outro projeto. Prompt adaptado: os argumentos do comando com caminhos absolutos, mais restrições explícitas para o agente.

```text
/adrs-management:adr-map --project-dir="<clone>" --context-dir="<clone>/contexto" --output-dir="<clone>/docs/adrs/_trabalho/plugin"

Restrições do ambiente (obrigatórias):
- Use sempre caminhos absolutos. O diretório de trabalho do shell é outro projeto; não leia, não grave e não rode git nele.
- Grave arquivos SOMENTE dentro do --output-dir acima. Não altere nenhum outro arquivo do projeto (código, configuração, testes, docs, contexto).
- Não faça commit, push nem qualquer operação git que altere o repositório; leitura (git log, git show) é permitida com `git -C "<project-dir>"`.
- Escreva o mapping.md em português.
```

Resultado: ver "Comparação com o plugin" abaixo.

## 2026-11-30: matriz de evidências (Fase 1)

Feita em paralelo ao plugin, sem olhar a saída dele: `docs/adrs/_trabalho/matriz-evidencias.md`. Para cada candidata, data, janela, commits, arquivos, rastros com número de linha, porquê, alternativas, relações, lacunas e divergências. Os números de linha saíram de `grep -n` nos rastros; os arquivos de cada commit, de `git show --name-status`.

Conferência com o script: `81 hashes, 69 caminhos; falhas: 0`.

---

## Erros da IA percebidos

### 1. Decisão inventada a partir de um commit de remoção

- **O que a IA afirmou:** no mapa preliminar do checklist, a remoção do canal de e-mail dos lembretes (`5b4aca3`, 2023-12-05, "chore: remove canal de e-mail dos lembretes") aparecia como decisão arquitetural candidata a ADR, com `Needs Input` no porquê.
- **Evidência que denunciou:** `git show ecca671:.env.example` mostra `LEMBRETES_CANAL=sms` desde 2020-03-16; `git show 8aad430:app/Providers/AppServiceProvider.php` mostra que o e-mail só era usado quando o canal configurado não era SMS; `git show 16d93d2:app/Lembretes/FabricaDeCanais.php` mostra que, desde 2023-09-12, a fábrica só conhece `whatsapp` e `sms`. O `EmailCanal` era código morto havia três meses.
- **Correção:** a remoção saiu das candidatas e foi para a lista do que não pede ADR (limpeza de código morto). As decisões reais são a troca de canal de 2020 (G2) e o WhatsApp com fallback de 2023 (M).

### 2. Afirmação errada sobre o que está versionado

- **O que a IA afirmou:** na primeira versão da matriz, que `storage/app/anexos` e `storage/framework/sessions` "nunca foram versionados".
- **Evidência que denunciou:** o script de conferência (`git log main --oneline -- <caminho>`) acusou só o primeiro; `storage/framework/sessions` existe no histórico porque o Laravel versiona a pasta com um `.gitignore` dentro.
- **Correção:** a nota da matriz passou a dizer que só storage/app/anexos não pode ser citado.

### 3. Trecho atribuído ao canal errado

- **O que a IA afirmou:** na matriz, a atualização do RDS de 2024 citada como "#geral".
- **Evidência que denunciou:** `grep -n "2024-02-07" contexto/slack/*.md` encontrou a mensagem em `contexto/slack/arquitetura.md`, linha 159.
- **Correção:** referência trocada para #arquitetura (linha 159). Desde então, toda linha citada na matriz sai de um `grep -n`, nunca de memória.

---

### 4. Caminhos abreviados que o avaliador não reconhece (plugin)

- **O que a IA escreveu:** o `mapping.md` do `adr-map` cita arquivos em notação de chaves, como `app/Models/{Agendamento,Disponibilidade,...}.php` e `config/{queue,cache,session,logging,sentry}.php`.
- **Evidência que denunciou:** o `verificar-evidencias.sh` acusou 4 caminhos; `git log main --oneline -- <caminho>` não expande chaves, então o critério de evidências reprovaria a ADR que copiasse esse formato.
- **Correção:** nada copiado do mapping sem reescrever os caminhos um a um; regra anotada no checklist.

### 5. "Sem rastro" quando o rastro existe (plugin)

- **O que a IA afirmou:** que a identificação do tenant pelo dono do token na API (`9356b12`) não tem rastro do porquê, e listou isso como candidata forte a ADR.
- **Evidência que denunciou:** a ata de 2022-05-20, linha 52, já previa o middleware identificando a clínica "do token, na API". O commit é um `fix(api)` que corrige o cabeçalho usado na unificação (`827b1b7`) e alinha o código à ata.
- **Correção:** ficou na lista do que não pede ADR, como parte da implementação de K.

### 6. A mesma armadilha do e-mail, pela segunda vez (plugin)

- **O que a IA afirmou:** o plugin também listou a remoção do canal de e-mail (`5b4aca3`) como candidata forte, "sem rastro", dizendo que o e-mail deixou de ser canal só em 2023 (`16d93d2`).
- **Evidência que denunciou:** a mesma do erro 1. #arquitetura linhas 59 e 65 ("um canal pra todo mundo, configurado no .env"; SMS para todas as clínicas em março de 2020) e `LEMBRETES_CANAL=sms` no `.env.example` desde `ecca671`.
- **Correção:** já estava nos descartes. Duas passagens independentes de IA caíram no título do commit; só o `git show` do estado anterior resolve.

---

## Comparação com o plugin

O `adr-map` (agente `adr-analyzer`) rodou sem ver a matriz e gravou só `docs/adrs/_trabalho/plugin/mapping.md`: 11 módulos, 13 discrepâncias entre rastros e código, linha do tempo de 27 marcos e "sinais para a Fase 2".

- **Evidências:** 122 hashes, todos existem; 121 caminhos, 4 falhas, todas pela notação de chaves (erro 4). Nenhum hash ou arquivo inventado.
- **Convergência:** as 17 candidatas da matriz aparecem no mapping (algumas só na linha do tempo, como a VPS e o lembrete síncrono). Divergência sobre o motivo da unificação identificada igual, com a mesma fonte adotada.
- **O plugin trouxe e a matriz incorporou (conferido no código):** o job perdeu o `tenant_id` previsto na ata (`827b1b7`) e o worker não ativa o `TenantContext`; tokens do Sanctum sem expiração; papéis sem policies; ações do postmortem sem evidência no código; Postgres 11 no compose de `c5c258b`.
- **O plugin propôs e a matriz não aceitou:** tenant pelo dono do token (erro 5), remoção do e-mail (erro 6), lock + 409 na marcação (`7be0a67`, correção de concorrência) e testes de isolamento (mitigação dentro de K). Os quatro estão na lista de descartes da matriz, cada um com a justificativa.
- **`adr-identify` não foi rodado:** o mapeamento já convergiu com a matriz, e as ADRs serão escritas a partir da matriz conferida, não dos rascunhos do plugin.
