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

## 2026-12-02: triagem (Fase 2)

O critério veio do próprio prompt do plugin do curso (`agents/adr-analyzer.md` do `adrs-management`): passo 0 (infraestrutura, framework, ORM e estilo de API sempre viram ADR), sinais de alerta (domínio, fluxo de negócio, configuração, implementação trivial, granular demais) e 3 Es (estrutural, evidente, estável). A IA aplicou isso às 17 candidatas e levou ao autor, com recomendação, os casos de julgamento:

- sessão no Redis: a IA recomendou deixar fora (configuração); **o autor decidiu ADR própria**, por ser o que deixa a aplicação sem estado;
- interface `CanalLembrete` e SMS: duas ADRs (autor seguiu a recomendação);
- Sentry: ADR com `Needs Input` (autor seguiu a recomendação);
- com isso o conjunto ia a 17; a IA recomendou cortar o envio síncrono dos lembretes, por ter sido assumido como provisório ("por enquanto síncrono mesmo"), e o autor aceitou.

Resultado em `docs/adrs/_trabalho/triagem.md`: 16 ADRs numeradas por data, 10 relações com a sustentação de cada uma, 15 descartes com a justificativa pelos 3 Es.

## 2026-12-02: ADRs (Fase 3)

As 16 ADRs foram escritas pelo Claude Code a partir da matriz e da triagem, não pelo `adr-generate` do plugin: o gerador exige a etapa `adr-identify` e, segundo o próprio enunciado, entrega fora do formato pedido (status traduzidos, data em outro formato, sem commits). Formato adotado: MADR com títulos em português, metadados `Status`/`Data`/`Decisores`/`Relações` (termos de relação em inglês, como o enunciado pede), seção de Evidências com commits, arquivos e rastros com linha, e `> **Needs Input:**` onde as fontes não respondem.

Conferência automática com um segundo script, `verificar-adrs.sh` (fora do repositório). Ele confere:

- quantidade, nome e numeração das ADRs;
- ordem das datas e status no vocabulário do curso;
- seções obrigatórias;
- pelo menos um hash e um caminho por ADR;
- data igual à de um commit ou rastro citado;
- reciprocidade das relações e status `Superseded`.

Resultado: 16 ADRs, 0 falhas, as 10 relações da triagem. O script foi testado estragando duas ADRs de propósito (data trocada e relação apagada) e acusou as 4 falhas esperadas. O `verificar-evidencias.sh` conferiu 68 hashes e 122 caminhos sem falha.

Revisão adversária: três agentes revisores, sem acesso à matriz, conferindo cada afirmação das ADRs contra as fontes (prompt abaixo, o mesmo para os três, mudando só a faixa de ADRs).

```text
Você é um revisor adversarial de ADRs reconstruídas de um sistema legado. Seu trabalho é achar afirmações que NÃO se sustentam nas fontes. Não edite nenhum arquivo; só leia e reporte.
[...]
Fontes válidas (as únicas): o código e o histórico git do repositório; contexto/ (atas, e-mail, Slack); docs/ARQUITETURA.md; docs/postmortems/. Nada mais conta como fonte, nem conhecimento geral.
Regras: motivos, alternativas e consequências vêm das fontes, o resto é Needs Input; citações entre aspas literais; referências de linha apontando para o trecho certo; descrições de commits batendo com git show --stat; atribuições corretas; nenhuma opinião nem decisão nova; data coincidindo com commit ou rastro citado.
Reporte SOMENTE problemas reais, cada um com o trecho, o problema, a evidência e a correção sugerida.
```

## 2026-12-02: índice das ADRs (Fase 4)

O `docs/adrs/README.md` traz:

- a tabela das 16 ADRs com número, título, status, data e link;
- a linha do tempo;
- o diagrama Mermaid das relações;
- 8 candidatos descartados, com evidência e justificativa pelos 3 Es.

A linha do tempo ficou em tabela, não em diagrama, de propósito: o enunciado exige que nenhuma seta do Mermaid deixe de existir nos metadados, e uma linha do tempo desenhada com setas entre ADRs criaria setas que não são relações.

O `verificar-adrs.sh` ganhou a conferência do índice:

- cada ADR na tabela com o mesmo status e a mesma data dos metadados;
- as setas do Mermaid iguais às relações dos metadados, inclusive no tipo;
- pelo menos 4 descartes, todos com hash ou rastro.

Resultado: 12 setas para 12 relações, 8 descartes, 0 falhas. Testado plantando uma data errada, uma seta a mais e uma a menos: acusou as 3.

A renderização não deu para testar localmente: o navegador do app abre arquivos locais como imagem estática, sem rodar o Mermaid. Foi conferida no GitHub depois do push (`79137ea`), abrindo `docs/adrs/README.md` no Chrome. O GitHub trocou o bloco pelo visualizador de Mermaid, e o diagrama aparece inteiro: 16 nós, 12 setas com o tipo no rótulo e as ADRs 003 e 004 com o estilo de substituídas.

## 2026-12-02: HLD do estado atual (Fase 5)

O HLD não partiu do `docs/ARQUITETURA.md`, que descreve 2019. Partiu de dois levantamentos do HEAD feitos em paralelo por agentes, com arquivo e linha em cada fato:

- a aplicação: rotas, autenticação, tenancy, lembretes, anexos, criptografia, agenda, eventos, comandos e configuração;
- dados e infraestrutura: o esquema final das migrations, os seeders, o compose, o Docker, o nginx, o `.env.example`, os testes e o que falta no repositório.

Prompt do levantamento da aplicação (resumido; o de infraestrutura segue o mesmo molde):

```text
Preciso de um inventário factual do código de uma aplicação Laravel 10 (PHP 8.2), como ela está no HEAD do repositório, para escrever um High Level Design. Não edite nada; só leia.
Ignore as pastas docs/ e contexto/ (são documentação, parte dela desatualizada); descreva só o que o CÓDIGO faz hoje.
Entregue, em português, em seções curtas com arquivo:linha em cada afirmação: rotas; autenticação e autorização; multi-tenancy (inclusive cada ponto em que o código contorna o escopo); lembretes; anexos; criptografia; agenda; comandos; configurações; pontos que um arquiteto deveria saber (só fatos).
Seja preciso e não especule: se algo não está no código, diga que não está.
```

Os pontos que viraram riscos foram conferidos por amostragem no código antes de entrar no texto. Exemplos: `tenant_id` aceita nulo; o painel marca consulta sem transação; nenhum código verifica papel; o login do painel não tem limite de tentativas; não há CI nem IaC.

O levantamento trouxe um fato que contradizia uma ADR: o `$proxies = '*'` de 2021 (ADR-011) saiu do `TrustProxies` no upgrade para o Laravel 10 (`40d1dc9`). A ADR-011 ganhou uma nota de evolução, e o HLD registra o efeito nos riscos (R9).

Conferências:

- 5 hashes e 55 caminhos do HLD conferidos pelo script;
- as 14 ADRs em vigor linkadas, e nenhuma substituída;
- mecanismos extintos só aparecem na seção "Fontes desatualizadas".

## 2026-12-02: diagramas C4 (Fase 6)

O gerador de C4 do curso (`diagrams-generator`, agente `c4-diagram-generator`) parte de um FDD, que o repositório não tem. A decisão foi entregar a ele o `docs/HLD.md` no lugar, com a saída numa pasta temporária fora do repositório e sem PNG, e usar o resultado como rascunho de comparação. Prompt adaptado do comando `c4-generate`:

```text
Generate C4 diagrams from the Feature Design Document located at <clone>/docs/HLD.md
Output folder: <scratchpad>/c4-plugin
PNG generation: disabled (--no-images)
[...]
Environment constraints (mandatory): the document above is a High Level Design (not an FDD) describing the system as it is today; use it as the FDD. Write files ONLY inside the output folder above (absolute path). Do not create, edit or delete anything inside the repository folder.
```

Em paralelo, os três níveis foram escritos a partir do HLD e do código, com a biblioteca C4 da stdlib do PlantUML (`!include <C4/...>`). Cada nível foi compilado com o mesmo `-checkonly` do avaliador assim que ficou pronto, e renderizado em PNG fora do repositório para conferir a legibilidade.

Comparação com o rascunho do plugin:

- O plugin gerou também o nível 4 (`horalis-c4.puml`, diagrama de classes), que está fora do escopo do desafio. Foi descartado.
- O C2 dele tinha 4 relações sem tecnologia (paciente→app e as três relações com o Redis) e não ligava o agendador ao Sentry. O critério do C2 exige tecnologia em toda relação (erro 11).
- O C3 dele tinha 12 componentes, e o final tem 15: autenticação, disponibilidade e tratamento de exceções viraram componentes próprios.
- Aproveitado do plugin: a versão exata do nginx (1.27.5) e uma nota no C2 explicando o que é desenvolvimento (versionado) e o que é produção (só nos rastros).
- Nos dois casos, nada extinto aparece nos diagramas.

Resultado: `docs/c4/horalis-c1.puml`, `horalis-c2.puml` e `horalis-c3.puml`, com `-checkonly` terminando em 0 e as 19 relações do C2 com tecnologia.

## 2026-12-02: README do processo (Fase 7)

O `README.md` da raiz substituiu o enunciado, que fica linkado no repositório base. Ele foi escrito a partir deste diário, com:

- o mapa da entrega e uma ordem de leitura;
- as ferramentas de IA e o papel de cada uma;
- as fases na ordem em que aconteceram;
- 5 prompts (o pedido inicial, literal, e quatro escritos ou adaptados para plugins e subagentes);
- 5 dos 11 erros da IA, com a evidência e a correção de cada um;
- os `Needs Input` e a divergência;
- os comandos para repetir as conferências.

Os dois scripts de conferência foram copiados para `docs/adrs/_trabalho/ferramentas/`, uma pasta permitida para intermediários, para que quem avaliar possa repetir as conferências.

## 2026-12-02: validação final (Fase 8)

Roteiro do avaliador num clone limpo do fork (`git clone` sem `--depth`, numa pasta temporária):

| Passo | Resultado |
|---|---|
| P1: restrições | clone completo (169 commits); `git merge-base --is-ancestor 683762f main` → 0; `git diff --stat` fora das quatro pastas → vazio |
| P2: lista das ADRs | 16 arquivos, de `ADR-001` a `ADR-016`, numeração contínua e datas em ordem |
| P3: metadados, seções, datas e evidências | `verificar-adrs.sh` sem falhas; `verificar-evidencias.sh` nas ADRs, no índice e no HLD: 99 hashes, 184 caminhos, 0 falhas |
| P5: índice | tabela igual aos metadados; 12 setas no Mermaid para 12 relações; 8 descartes com evidência; Mermaid renderizado no GitHub (Fase 4) |
| P6: HLD | dez seções mais "Fontes desatualizadas"; links para as 14 ADRs vigentes; o Mermaid do HLD também renderiza no GitHub |
| P7: C4 | a release mais recente do PlantUML continua sendo a 1.2026.10, e o `-checkonly "docs/c4/*.puml"` → 0 no clone limpo; 19 relações do C2 com tecnologia |
| P8: README | cinco exigências cobertas; renderizado no GitHub |

Teste extra, mais rigoroso que o do avaliador: extrair das ADRs todo trecho entre crases que tivesse "/" ou terminasse em extensão de arquivo, e passar cada um pelo `git log main --`. Nenhuma referência real a arquivo falhou. Apareceram nove itens que não são caminhos:

- rotas: /api/v1, /api/v2, /health, POST /auth/token;
- pacotes do Composer: sentry/sentry-laravel, tymon/jwt-auth;
- o .env, que nunca é versionado.

Para que um extrator automático não os conte como "caminhos inventados", esses nove saíram das crases nas ADRs, sem mudar o texto. Depois disso, a extração ampla não acusa nada.

---

## Erros da IA percebidos

### 1. Decisão inventada a partir de um commit de remoção

- **O que a IA afirmou:** no mapa preliminar do checklist, a remoção do canal de e-mail dos lembretes (`5b4aca3`, 2023-12-05, "chore: remove canal de e-mail dos lembretes") aparecia como decisão arquitetural candidata a ADR, com `Needs Input` no porquê.
- **Evidência que denunciou:** `git show ecca671:.env.example` mostra `LEMBRETES_CANAL=sms` desde 2020-03-16; `git show 8aad430:app/Providers/AppServiceProvider.php` mostra que o e-mail só era usado quando o canal configurado não era SMS; `git show 16d93d2:app/Lembretes/FabricaDeCanais.php` mostra que, desde 2023-09-12, a fábrica só conhece `whatsapp` e `sms`. O `EmailCanal` era código morto havia três meses.
- **Correção:** a remoção saiu das candidatas e foi para a lista do que não pede ADR (limpeza de código morto). As decisões reais são a troca de canal de 2020 (G2) e o WhatsApp com fallback de 2023 (M).
- **Ressalva posterior (erro 10):** o `.env.example` de `ecca671` não prova que o e-mail parou em 2020. A prova que sustenta o descarte é `16d93d2` mais o "sai SMS como antes" de 2023.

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

### 7. Benefício inferido apresentado como fato (ADR-008)

- **O que a IA escreveu:** na primeira versão da ADR-008, como consequência positiva do SMS, que "o lembrete passou a chegar num canal que o paciente lê mais que o e-mail", apoiado nos 18% de faltas com SMS citados em 2023.
- **Evidência que denunciou:** nenhuma fonte mede a leitura do SMS contra a do e-mail; os 18% são das clínicas do piloto do WhatsApp em 2023 (`contexto/slack/geral.md`, linhas 87 e 94), não um efeito medido da troca de 2020. A frase era a inferência plausível que o enunciado manda marcar como Needs Input.
- **Correção:** a consequência positiva ficou restrita ao que as fontes dizem (o pedido das clínicas atendido, o provedor escolhido), e o efeito sobre as faltas virou `Needs Input`.

### 8. O comando de lembretes "filtrava por clínica" desde a unificação (ADR-015)

- **O que a IA afirmou:** na ADR-015 e na matriz, que depois da unificação o isolamento dos lembretes dependia de `EnfileirarLembretes` percorrer as clínicas e filtrar por `tenant_id`. A afirmação vinha do mapeamento do plugin, que descreve o HEAD, e foi aplicada ao commit da unificação.
- **Evidência que denunciou (revisor adversário):** `git show 827b1b7:app/Console/Commands/EnfileirarLembretes.php` consulta os agendamentos de todas as clínicas de uma vez (`whereRaw("inicio between now() and ...")`), sem `tenant_id`. O laço por clínica só aparece em `git show 81c9949:...`, o hotfix de 2022-11-08.
- **Correção:** a ADR-015 e a matriz passaram a separar o que valia em `827b1b7` do que vale no HEAD. Lição: uma afirmação sobre o HEAD não vale para um commit antigo sem `git show <commit>:<arquivo>`.

### 9. Data fora da janela da decisão (ADR-001 e ADR-002)

- **O que a IA fez:** datou as ADRs 001 e 002 em 2019-04-02, a data do kickoff.
- **Evidência que denunciou (revisor adversário):** o único commit que implementa cada decisão é de 2019-04-01 (`c5c258b`, `92b00f0`). A janela do avaliador vai do primeiro registro ao último commit que implementa, então seria [2019-04-01, 2019-04-01], e 2019-04-02 cairia fora dela.
- **Correção:** as duas passaram para 2019-04-01, que coincide com os commits citados. As ADR-003 e ADR-004 ficaram em 2019-04-02, porque os commits delas vêm depois.

### 10. Fim do e-mail como canal datado sem prova (corrige parte do erro 1)

- **O que a IA afirmou:** no erro 1 e na ADR-008, que o e-mail deixou de ser canal em 2020, com base no `LEMBRETES_CANAL=sms` de `ecca671` e na frase "um canal pra todo mundo".
- **Evidência que denunciou (revisor adversário):** o `.env.example` é exemplo de desenvolvimento, não a configuração de produção, e a própria fonte fala em liberação gradual ("o resto na semana que vem se não aparecer problema", #arquitetura 65). Nenhuma fonte confirma quando o e-mail parou.
- **Correção:** a ADR-008 agora diz que o canal único era o plano, cita a frase de 2023 "sai SMS como antes" (#geral 86) e marca `Needs Input` sobre quando o e-mail deixou de ser usado. O descarte da remoção do `EmailCanal` continua de pé, apoiado em `16d93d2` (a fábrica não conhece mais o e-mail) e no "como antes".

### 11. Relações sem tecnologia no C2 (minha versão e a do plugin)

- **O que a IA fez:**
  - na minha primeira versão do C2, a relação do paciente com o app ficou sem tecnologia;
  - no rascunho do plugin, quatro relações ficaram sem tecnologia: paciente→app, aplicação→Redis, agendador→Redis e worker→Redis.
- **Evidência que denunciou:** o critério do C2 diz que "cada relação diz a tecnologia ou o protocolo usado". Contando os argumentos de cada `Rel(...)` (três em vez de quatro), as falhas apareceram. A compilação não acusa isso: o `-checkonly` passa com ou sem tecnologia.
- **Correção:** a relação do meu C2 ganhou "Interface do aplicativo móvel", e o rascunho do plugin não foi usado. As 19 relações do C2 final têm tecnologia.

## 2026-12-02: revisão adversária (Fase 3)

Os três revisores trouxeram cerca de 40 apontamentos. Todos foram conferidos na fonte antes de aplicar:

| Tipo | Exemplos | Quantos |
|---|---|---|
| Referência de linha ambígua ou errada | "linha 59" sem arquivo, depois de um trecho de outro arquivo; erro 500 na linha 13 do postmortem, não na 11 | ~10 |
| Inferência apresentada como fato | "capacidade compartilhada" da VPS; "a unificação ficou liberada"; "a VPS foi desligada" (era plano); "aplicação em contêineres" | ~9 |
| Benefício ou custo sem fonte | "Positivas" do Postgres montadas por inferência (o RLS foi descartado, não é benefício); a API no monólito como custo | ~4 |
| Commit descrito errado | `4381c6b` não cria as rotas da API (quem cria o grupo `v1` é `e75f608`); upgrades de Postgres só no compose de desenvolvimento | ~4 |
| Citação não literal | "correta" no lugar de "correto"; "quase não mexeu" no lugar de "quase não mexemos" | 2 |
| Atribuição | a clínica reproduzindo o 404 (foi o Marcos); a Helena como decisora da criptografia (estava em cópia); a Juliana no versionamento da API | 3 |
| Formal | "Relações: nenhuma" em ADR de que outra depende; ligações no corpo sem relação nos metadados | 3 |
| Fato errado sobre o histórico | erros 8, 9 e 10 acima | 3 |

Aceitos com ajuste: a sugestão de um termo fora do vocabulário ("é pré-condição da ADR-015") foi trocada por outra regra. ADR que não declara relação não tem linha de Relações, e dois `relates to` sustentados pelas fontes entraram (001↔009, 003↔006). Depois das correções, as conferências automáticas voltaram a zero falhas, agora com 12 relações.

---

## Comparação com o plugin

O `adr-map` (agente `adr-analyzer`) rodou sem ver a matriz e gravou só `docs/adrs/_trabalho/plugin/mapping.md`: 11 módulos, 13 discrepâncias entre rastros e código, linha do tempo de 27 marcos e "sinais para a Fase 2".

- **Evidências:** 122 hashes, todos existem; 121 caminhos, 4 falhas, todas pela notação de chaves (erro 4). Nenhum hash ou arquivo inventado.
- **Convergência:** as 17 candidatas da matriz aparecem no mapping (algumas só na linha do tempo, como a VPS e o lembrete síncrono). Divergência sobre o motivo da unificação identificada igual, com a mesma fonte adotada.
- **O plugin trouxe e a matriz incorporou (conferido no código):** o job perdeu o `tenant_id` previsto na ata (`827b1b7`) e o worker não ativa o `TenantContext`; tokens do Sanctum sem expiração; papéis sem policies; ações do postmortem sem evidência no código; Postgres 11 no compose de `c5c258b`.
- **O plugin propôs e a matriz não aceitou:** tenant pelo dono do token (erro 5), remoção do e-mail (erro 6), lock + 409 na marcação (`7be0a67`, correção de concorrência) e testes de isolamento (mitigação dentro de K). Os quatro estão na lista de descartes da matriz, cada um com a justificativa.
- **`adr-identify` não foi rodado:** o mapeamento já convergiu com a matriz, e as ADRs serão escritas a partir da matriz conferida, não dos rascunhos do plugin.
