# Arqueologia de decisões da Horalis

Reconstrução, a partir do código, do histórico do git e dos rastros que sobraram, das decisões arquiteturais da Horalis (2019 a 2023) e do retrato da arquitetura de hoje, conduzida com IA e sem inventar nada. O enunciado original está no [README do repositório base](https://github.com/devfullcycle/mba-ia-desafio-arqueologia-de-decisoes/blob/683762f/README.md).

O que foi entregue:

- **16 ADRs** em formato MADR, com status, data sustentada por commit ou rastro, evidências e 12 relações entre elas.
  - Onze trazem `Needs Input` em algum ponto que as fontes não respondem. Em cinco delas, a lacuna é o próprio porquê da decisão.
  - Uma registra a divergência entre fontes sobre o motivo de uma decisão.
- **Índice das ADRs** com tabela, linha do tempo, diagrama Mermaid das relações e 8 candidatos avaliados que não viraram ADR.
- **HLD** do sistema como está no HEAD, conferido no código, com 17 riscos.
- **Diagramas C4** dos níveis 1 a 3, em PlantUML.

## Onde está cada parte e por onde ler

```text
.
├── README.md                         este arquivo: como o trabalho foi feito
└── docs/
    ├── adrs/
    │   ├── README.md                 índice: tabela, linha do tempo, relações, descartes
    │   ├── ADR-001-....md … ADR-016-....md
    │   └── _trabalho/                intermediários (não são ADRs)
    │       ├── matriz-evidencias.md  as 17 candidatas com commits, arquivos e rastros
    │       ├── triagem.md            3 Es por candidata, decisões tomadas, descartes
    │       ├── diario.md             prompts e erros da IA, registrados durante o trabalho
    │       ├── plugin/mapping.md     mapeamento independente feito pelo plugin do curso
    │       └── ferramentas/          scripts que repetem as conferências do avaliador
    ├── HLD.md                        a Horalis de hoje
    └── c4/
        ├── horalis-c1.puml           contexto
        ├── horalis-c2.puml           containers
        └── horalis-c3.puml           componentes da aplicação
```

Ordem de leitura sugerida:

1. [`docs/adrs/README.md`](docs/adrs/README.md): visão das 16 decisões, da linha do tempo e de como elas se relacionam.
2. As ADRs, na ordem do índice. Para um caminho mais curto, comece pelas que contam a história principal:
   - [ADR-004](docs/adrs/ADR-004-um-schema-por-clinica.md) → [ADR-014](docs/adrs/ADR-014-criptografia-de-campo-para-cpf-e-notas-clinicas.md) → [ADR-015](docs/adrs/ADR-015-schema-unico-com-tenant-id.md): o isolamento entre clínicas, a divergência sobre o motivo e a condição da DPO;
   - [ADR-006](docs/adrs/ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md) → [ADR-007](docs/adrs/ADR-007-interface-canal-lembrete.md) → [ADR-008](docs/adrs/ADR-008-sms-via-twilio-para-lembretes.md) → [ADR-016](docs/adrs/ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md): os lembretes;
   - [ADR-003](docs/adrs/ADR-003-producao-em-uma-vps-unica.md) → [ADR-011](docs/adrs/ADR-011-migracao-da-vps-para-a-aws.md): a infraestrutura, com `Needs Input` onde ninguém registrou o porquê.
3. [`docs/HLD.md`](docs/HLD.md): o sistema de hoje, com links para as ADRs vigentes e os riscos.
4. [`docs/c4/`](docs/c4/): os três níveis. Renderize com `java -jar plantuml.jar -tpng "docs/c4/*.puml"`.
5. [`docs/adrs/_trabalho/`](docs/adrs/_trabalho/), para quem quiser auditar o processo: a matriz, a triagem e o diário.

## Ferramentas de IA e o papel de cada uma

| Ferramenta | Papel |
|---|---|
| **Claude Code** (app desktop, modelo Claude Opus 5.5) | Agente principal, com acesso ao terminal no clone. Fez quatro coisas: <ul><li>leu o `git log`, os rastros e o código;</li><li>montou a matriz de evidências e a triagem;</li><li>escreveu as ADRs, o índice, o HLD e o C4;</li><li>rodou as conferências.</li></ul> |
| **Subagentes do Claude Code** | Três revisores adversários, que conferiram cada afirmação das ADRs contra as fontes sem ver a matriz. Dois levantadores do estado do HEAD (aplicação; dados e infraestrutura) para o HLD. |
| **Plugin `adrs-management`** do curso (comando `adr-map`, agente `adr-analyzer`) | Mapeamento independente do código e dos rastros, usado para comparar com a matriz. |
| **Plugin `diagrams-generator`** do curso (agente `c4-diagram-generator`) | Rascunho de C4 a partir do HLD, usado no lugar do FDD que o repositório não tem. Comparado com os diagramas finais e descartado. |
| **Claude in Chrome** | Conferência de que o Mermaid do índice renderiza no GitHub. |

Ferramentas sem IA que sustentaram as conferências:

- o `plantuml.jar` oficial (1.2026.10), para o `-checkonly` e os PNGs de conferência;
- dois scripts de shell (em [`docs/adrs/_trabalho/ferramentas/`](docs/adrs/_trabalho/ferramentas/)) que repetem os comandos do avaliador.

## Como o trabalho foi organizado

O princípio foi o do enunciado: **o histórico prova o quê e quando, os rastros dizem o porquê, e o que nenhum dos dois responde vira `Needs Input`**. Toda frase da IA sobre um porquê tinha de apontar a linha da fonte.

1. **Leitura e plano.** Li o enunciado com o Claude Code e montei um checklist, mantido fora do repositório. O primeiro levantamento cobriu o `contexto/LEIA-ME.md`, os rastros, os 163 commits e o código, e rendeu um mapa preliminar de decisões candidatas e das armadilhas das fontes.
2. **Setup.** Criei o fork e religuei o clone, baixei o PlantUML e testei o `-checkonly`. Instalei os plugins do curso no escopo de usuário: no escopo de projeto eles gravariam `.claude/` no repositório e quebrariam a restrição de pastas.
3. **Levantamento: a [matriz de evidências](docs/adrs/_trabalho/matriz-evidencias.md).**
   - Em paralelo e sem ver a matriz, o plugin fez o próprio mapeamento.
   - A matriz reúne 17 candidatas. Cada uma traz data, janela (primeiro registro até o último commit que implementa), commits, arquivos, trechos dos rastros com número de linha (tirados de `grep -n`, nunca de memória), porquê, alternativas, lacunas e divergências.
   - As duas leituras chegaram às mesmas candidatas. O plugin trouxe achados de código que a matriz incorporou depois de conferir.
4. **Triagem pelos 3 Es: a [triagem](docs/adrs/_trabalho/triagem.md).** A régua veio do próprio prompt do plugin do curso: passo 0, sinais de alerta e 3 Es. A IA aplicou a régua e trouxe os casos de julgamento com uma recomendação, e eu decidi:
   - a sessão no Redis vira ADR própria (contra a recomendação, que a tratava como configuração);
   - a interface de canal e o SMS ficam em duas ADRs;
   - o Sentry vira ADR com `Needs Input`;
   - o envio síncrono dos lembretes sai, para o conjunto caber em 16.
5. **ADRs.** Foram escritas a partir da matriz, não pelo gerador de ADRs do plugin: ele exigiria uma etapa a mais e entrega fora do formato pedido.
   - Um script confere a forma: quantidade, nome, numeração, ordem das datas, status, seções, hash e caminho em cada ADR, data coincidente com commit ou rastro citado, e reciprocidade das relações.
   - Outro script confere as evidências: cada hash com `git cat-file -e`, cada caminho com `git log main --`.
   - Três revisores adversários, independentes, levantaram cerca de 40 problemas. Todos foram conferidos na fonte antes da correção.
6. **Índice.** A tabela, a linha do tempo (em tabela, para não criar setas que não são relação), o Mermaid e os descartes. O script passou a conferir também que cada seta do Mermaid corresponde a uma relação dos metadados, com o mesmo tipo, e vice-versa. A renderização foi conferida no GitHub.
7. **HLD.** Partiu de dois levantamentos do HEAD, com arquivo e linha em cada fato, e não do `docs/ARQUITETURA.md` de 2019. Os pontos que viraram riscos foram conferidos no código. O levantamento achou um fato que contradizia uma ADR: a configuração de proxy de 2021 saiu no upgrade para o Laravel 10. A ADR-011 ganhou uma nota de evolução.
8. **C4.** Os três níveis foram escritos a partir do HLD e compilados com o `-checkonly` a cada nível. O gerador do curso rodou sobre o HLD, com a saída fora do repositório, e o rascunho dele foi comparado e descartado.
9. **README.** Este texto, a partir do [diário](docs/adrs/_trabalho/diario.md), que foi escrito durante o trabalho e não reconstruído no fim.

Cada fase virou um commit na `main`, por cima do último commit do repositório base (`683762f`), sem reescrever o histórico.

## Prompts

O primeiro prompt é meu, literal. Os outros foram escritos ou adaptados na sessão do Claude Code que eu conduzi, para os plugins e para os subagentes. Estão no [diário](docs/adrs/_trabalho/diario.md) com o contexto de cada um.

**1. O pedido inicial** (o arquivo era o HTML do enunciado salvo como texto):

```text
rever o html "D:\Curso\IA\Desafio\Arqueologia de Decisões Reconstruindo o Porquê de um Legado com IA.txt" e planejar e fazer o checklist de implementação
```

**2. O comando `adr-map` do plugin, adaptado.** O padrão do plugin grava em caminhos relativos à pasta atual, e a sessão estava aberta em outro projeto. A adaptação foi passar caminhos absolutos e restrições explícitas:

```text
/adrs-management:adr-map --project-dir="<clone>" --context-dir="<clone>/contexto" --output-dir="<clone>/docs/adrs/_trabalho/plugin"

Restrições do ambiente (obrigatórias):
- Use sempre caminhos absolutos. O diretório de trabalho do shell é outro projeto; não leia, não grave e não rode git nele.
- Grave arquivos SOMENTE dentro do --output-dir acima. Não altere nenhum outro arquivo do projeto (código, configuração, testes, docs, contexto).
- Não faça commit, push nem qualquer operação git que altere o repositório; leitura (git log, git show) é permitida com `git -C "<project-dir>"`.
- Escreva o mapping.md em português.
```

**3. A revisão adversária das ADRs.** Foram três revisores com o mesmo prompt, cada um com uma faixa de ADRs (trecho):

```text
Você é um revisor adversarial de ADRs reconstruídas de um sistema legado. Seu trabalho é achar afirmações que NÃO se sustentam nas fontes. Não edite nenhum arquivo; só leia e reporte.

Fontes válidas (as únicas): o código e o histórico git do repositório; `contexto/` (atas, e-mail, Slack); `docs/ARQUITETURA.md`; `docs/postmortems/`. Nada mais conta como fonte, nem conhecimento geral.

Regras do desafio que as ADRs precisam cumprir:
- Motivos, alternativas e consequências vêm das fontes. O que as fontes não respondem deve estar marcado como "Needs Input", nunca preenchido com algo plausível.
- Citações entre aspas devem ser literais (confira o texto exato).
- Referências "(linha N)" ou "(linhas N–M)" devem apontar para o trecho certo do arquivo citado.
- Descrições de commits (data, o que fizeram, arquivos tocados) devem bater com `git show --stat <hash>`.
- Decisores e atribuições (quem disse/propôs o quê) devem bater com as fontes.
- Nenhuma opinião do autor sobre a decisão antiga, nenhuma decisão nova.

Reporte SOMENTE problemas reais, cada um com: ADR e trecho exato; o problema; a evidência (arquivo + linha, ou saída do git); a correção sugerida. Seja rigoroso, mas não invente problema: na dúvida, verifique antes de reportar.
```

**4. O levantamento do HEAD para o HLD** (trecho do prompt do levantamento da aplicação):

```text
Preciso de um inventário factual do código de uma aplicação Laravel 10 (PHP 8.2), como ela está no HEAD do repositório, para escrever um High Level Design. Não edite nada; só leia.
Ignore as pastas docs/ e contexto/ (são documentação, parte dela desatualizada); descreva só o que o CÓDIGO faz hoje.
Entregue, em português, em seções curtas com arquivo:linha em cada afirmação: rotas; autenticação e autorização; multi-tenancy (inclusive cada ponto em que o código contorna o escopo); lembretes; anexos; criptografia; agenda; comandos; configurações; pontos que um arquiteto deveria saber (só fatos).
Seja preciso e não especule: se algo não está no código, diga que não está.
```

**5. O gerador de C4 do curso sem FDD.** O comando `c4-generate`, adaptado para receber o HLD no lugar do FDD:

```text
Generate C4 diagrams from the Feature Design Document located at <clone>/docs/HLD.md
Output folder: <pasta temporária fora do repositório>
PNG generation: disabled (--no-images)
[...]
Environment constraints (mandatory): the document above is a High Level Design (not an FDD) describing the system as it is today; use it as the FDD. Write files ONLY inside the output folder above (absolute path). Do not create, edit or delete anything inside the repository folder.
```

## Erros da IA que foram pegos

O [diário](docs/adrs/_trabalho/diario.md) registra 11 erros, cada um com a evidência e a correção. Os mais instrutivos:

### 1. Uma remoção de código tratada como decisão (duas vezes)

- **O que a IA afirmou:** primeiro o meu mapa preliminar e depois, de forma independente, o mapeamento do plugin trataram o commit `5b4aca3` ("chore: remove canal de e-mail dos lembretes", 2023-12-05) como decisão arquitetural "sem rastro do porquê", candidata a ADR com `Needs Input`.
- **Evidência que denunciou:** em `git show 16d93d2:app/Lembretes/FabricaDeCanais.php` (2023-09-12), a fábrica de canais só conhece `whatsapp` e `sms`. No mesmo dia, o Slack registra que, sem aceite do WhatsApp, "sai SMS como antes" (`contexto/slack/geral.md`, linha 86). O `EmailCanal` não era mais alcançado havia três meses.
- **Correção:** foi para os descartes do índice como limpeza de código. Duas leituras de IA caíram no título do commit, e só o `git show` do estado anterior resolveu.

### 2. Um fato do HEAD aplicado a um commit de 2022

- **O que a IA afirmou:** na ADR-015, que desde a unificação do banco o comando de lembretes percorria as clínicas e filtrava por `tenant_id`. O fato veio do mapeamento, que descreve o código de hoje.
- **Evidência que denunciou (revisor adversário):** `git show 827b1b7:app/Console/Commands/EnfileirarLembretes.php` consulta os agendamentos de todas as clínicas de uma vez, sem filtro. O laço por clínica só aparece no hotfix `81c9949` (2022-11-08).
- **Correção:** a ADR-015 separa o que valia em `827b1b7` do que vale hoje, e o HLD registra o risco (R1).

### 3. Data fora da janela da decisão

- **O que a IA fez:** datou as ADR-001 (monólito com Blade) e ADR-002 (PostgreSQL) em 2019-04-02, o dia do kickoff.
- **Evidência que denunciou (revisor adversário):** o único commit que implementa cada uma é de 2019-04-01 (`c5c258b`, `92b00f0`, "vamos de blade puro"). Pela regra do avaliador, a janela vai do primeiro registro ao último commit que implementa, e 2019-04-02 cairia fora dela.
- **Correção:** as duas passaram para 2019-04-01.

### 4. "Sem rastro" quando o rastro existia

- **O que a IA afirmou:** o mapeamento do plugin listou a identificação da clínica pelo dono do token na API (`9356b12`) como decisão forte e "sem rastro do porquê".
- **Evidência que denunciou:** a ata de 2022-05-20 já previa o middleware identificando a clínica "do token, na API" (`contexto/atas/2022-05-20-reuniao-tenancy.md`, linha 52). O commit é um `fix(api)` que leva o código ao que a ata decidiu.
- **Correção:** foi para os descartes, como parte da ADR-015.

### 5. Um benefício plausível apresentado como fato

- **O que a IA escreveu:** na primeira versão da ADR-008, que o SMS era um canal "que o paciente lê mais que o e-mail".
- **Evidência que denunciou:** nenhuma fonte mede isso. O único número com SMS, 18% de faltas, é de 2023 e vem do piloto do WhatsApp (`contexto/slack/geral.md`, linhas 87 e 94).
- **Correção:** o efeito do SMS sobre as faltas virou `Needs Input`. Era exatamente o tipo de lacuna que o enunciado manda marcar em vez de preencher.

Outros, no diário:

- caminhos em notação de chaves (como app/Models/{A,B}.php), que o `git log` do avaliador não reconhece;
- atribuições trocadas;
- citações não literais;
- relações do C2 sem tecnologia, que passam no `-checkonly`, mas reprovam o critério.

## O que ficou como Needs Input e a divergência registrada

- **`Needs Input`** (as fontes não dizem o porquê ou as alternativas):
  - a escolha do PostgreSQL ([ADR-002](docs/adrs/ADR-002-postgresql-como-banco-de-dados.md));
  - a VPS ([ADR-003](docs/adrs/ADR-003-producao-em-uma-vps-unica.md));
  - o Sentry ([ADR-005](docs/adrs/ADR-005-sentry-para-rastreamento-de-erros.md));
  - a migração para a AWS, que só aparece depois de feita ([ADR-011](docs/adrs/ADR-011-migracao-da-vps-para-a-aws.md));
  - o GraphQL previsto em 2019 e não seguido ([ADR-009](docs/adrs/ADR-009-api-rest-versionada-na-url.md)).

  Lacunas menores estão marcadas dentro de outras ADRs.
- **Divergência** ([ADR-015](docs/adrs/ADR-015-schema-unico-com-tenant-id.md)): sobre o motivo da unificação do banco, a ata da reunião de 2022 diz que foi o tempo de deploy e que "economia não foi motivo". O Slack de 2023 diz que foi "pra economizar no RDS". Adotei a ata: foi registrada no dia, por um participante. A autora da mensagem de 2023 não estava na reunião.

## Como conferir

Num clone do fork, na raiz:

```bash
# restrições do desafio
git merge-base --is-ancestor 683762f main && echo ok
git diff --stat 683762f main -- . ':!docs/adrs' ':!docs/HLD.md' ':!docs/c4' ':!README.md'

# ADRs, índice e C2 (forma, datas, relações, Mermaid, tecnologia nas relações)
bash docs/adrs/_trabalho/ferramentas/verificar-adrs.sh .

# todo hash e caminho citado existe (os mesmos comandos do avaliador)
bash docs/adrs/_trabalho/ferramentas/verificar-evidencias.sh . docs/adrs/ADR-*.md docs/adrs/README.md docs/HLD.md

# diagramas
java -jar plantuml.jar -checkonly "docs/c4/*.puml"
```
