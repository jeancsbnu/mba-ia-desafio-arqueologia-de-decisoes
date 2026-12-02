# Triagem das candidatas (Fase 2)

Intermediário de trabalho: não é ADR. Parte das 17 candidatas da [matriz de evidências](matriz-evidencias.md) e fecha a lista de ADRs, a numeração, as relações e os descartes.

## Critério aplicado

O do curso, na forma em que o plugin `adrs-management` o aplica (agente `adr-analyzer`):

1. **Passo 0 (identificação positiva):** serviço de infraestrutura (banco, cache, fila, armazenamento, nuvem), framework principal, ORM e estilo de API sempre pedem ADR. Infraestrutura crítica do domínio (autenticação de quem usa o produto) entra no mesmo grupo.
2. **Sinais de alerta** (só para o que não entrou no passo 0): modelagem de domínio, fluxo de negócio, detalhe de configuração, implementação trivial (local, reversível em poucos dias, sem efeito em contrato, segurança, desempenho ou confiabilidade) e decisão granular demais (componente de uma decisão maior).
3. **3 Es** (todas as candidatas):
   - **Estrutural:** muda como o sistema é construído ou integrado.
   - **Evidente:** quem chegar depois vai precisar entender o porquê.
   - **Estável:** dura meses ou anos, não semanas.

Falhou em qualquer E, ou caiu num sinal de alerta sem ser passo 0: fica fora e vai para a lista de descartes do índice.

## Decisões do autor nesta fase

Três casos dependiam de julgamento e foram decididos pelo autor (a IA apresentou as opções e uma recomendação):

| Caso | Recomendação da IA | Decisão do autor |
|---|---|---|
| Sessão no Redis (J2): ADR própria? | fora (configuração, parte do movimento de J1) | **ADR própria**: é o que deixa a aplicação sem estado para rodar em várias instâncias |
| Interface `CanalLembrete` (G1) e SMS via Twilio (G2): uma ou duas ADRs? | duas | **duas** |
| Sentry (S): ADR com `Needs Input`? | sim | **sim** |
| Com as três escolhas o conjunto ia a 17: qual sai? | lembretes síncronos (E) | **lembretes síncronos (E)** |

## Veredito por candidata

| Cand. | Passo 0 | Sinal de alerta | Estrutural | Evidente | Estável | Veredito |
|---|---|---|---|---|---|---|
| A. Monólito Laravel + Blade | framework principal | | sim | sim (kickoff 34–43) | sim (2019 → HEAD) | **ADR-001** |
| B. PostgreSQL | serviço de infraestrutura | | sim | sim (kickoff 47; sem porquê) | sim (Postgres 11 → 16) | **ADR-002**, com `Needs Input` |
| C. VPS única | infraestrutura | | sim | sim (kickoff 48; sem porquê) | sim (2019 → 2021) | **ADR-003**, com `Needs Input` |
| D. Schema por clínica | dados | | sim | sim (kickoff 53–62) | sim (2019 → 2022) | **ADR-004** |
| E. Envio síncrono no comando agendado | | granular (parte da estratégia de lembretes decidida em F) | sim | sim | **não**: "por enquanto síncrono mesmo, são 3 clínicas" (#arquitetura 8) | **fora**: contado no contexto da ADR-006 |
| S. Sentry | serviço externo | | sim (integração externa) | sim (postmortem: decisivo no incidente) | sim (2019 → HEAD) | **ADR-005**, com `Needs Input` |
| F. Fila Redis + worker | serviço de infraestrutura | | sim | sim (#arquitetura 12–44) | sim (2020 → HEAD) | **ADR-006** |
| G1. Interface `CanalLembrete` | | considerado "granular": não, é o ponto de extensão das integrações de mensagem | sim | sim (#geral 90–91) | sim (2020 → HEAD, base da ADR-016) | **ADR-007** |
| G2. SMS via Twilio | integração externa | | sim | sim (#arquitetura 46–65) | sim (2020 → HEAD, como fallback) | **ADR-008** |
| H1. REST com versão na URL | estilo de API | | sim | sim (#arquitetura 80–87) | sim (`/api/v1` até hoje) | **ADR-009** |
| H2. Sanctum | autenticação | | sim | sim (#arquitetura 88–93) | sim (2021 → HEAD) | **ADR-010** |
| I. Migração para a AWS | infraestrutura | | sim | sim (#arquitetura 105; sem porquê) | sim (2021 → HEAD) | **ADR-011**, com `Needs Input` |
| J1. Anexos no S3 | serviço de infraestrutura | | sim | sim (#arquitetura 113–132) | sim (2021 → HEAD) | **ADR-012** |
| J2. Sessão no Redis | | considerado "configuração": não, tem efeito estratégico (aplicação sem estado) | sim | sim (#arquitetura 118, 122, 126) | sim (2021 → HEAD) | **ADR-013** (decisão do autor) |
| L. Criptografia de campo + `cpf_hash` | | | sim (segurança de dado sensível) | sim (email-dpo 16–31) | sim (2022 → HEAD) | **ADR-014** |
| K. Schema único com `tenant_id` | dados | | sim | sim (ata-tenancy) | sim (2022 → HEAD) | **ADR-015** |
| M. WhatsApp com fallback para SMS | integração externa | | sim | sim (#geral 85–97) | sim (2023 → HEAD) | **ADR-016** |

Eloquent (ORM, passo 0) não tem rastro de decisão própria: veio com o Laravel. Fica registrado dentro da ADR-001, sem ADR separada.

## Lista final (16)

Numeração na ordem das datas; decisões do mesmo dia em qualquer ordem.

| ADR | Arquivo | Data | Status | Relações |
|---|---|---|---|---|
| 001 | `ADR-001-monolito-laravel-com-telas-em-blade.md` | 2019-04-01 | Accepted | relates to 009 |
| 002 | `ADR-002-postgresql-como-banco-de-dados.md` | 2019-04-01 | Accepted | |
| 003 | `ADR-003-producao-em-uma-vps-unica.md` | 2019-04-02 | Superseded | superseded by 011; relates to 006 |
| 004 | `ADR-004-um-schema-por-clinica.md` | 2019-04-02 | Superseded | depends on 002; superseded by 015 |
| 005 | `ADR-005-sentry-para-rastreamento-de-erros.md` | 2019-09-10 | Accepted | |
| 006 | `ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md` | 2020-02-12 | Accepted | relates to 003 |
| 007 | `ADR-007-interface-canal-lembrete.md` | 2020-03-10 | Accepted | |
| 008 | `ADR-008-sms-via-twilio-para-lembretes.md` | 2020-03-10 | Accepted | amended by 016 |
| 009 | `ADR-009-api-rest-versionada-na-url.md` | 2021-02-17 | Accepted | relates to 001 |
| 010 | `ADR-010-autenticacao-do-app-com-sanctum.md` | 2021-02-17 | Accepted | depends on 009 |
| 011 | `ADR-011-migracao-da-vps-para-a-aws.md` | 2021-06-07 | Accepted | supersedes 003 |
| 012 | `ADR-012-anexos-no-s3-com-url-pre-assinada.md` | 2021-08-10 | Accepted | depends on 011; relates to 013 |
| 013 | `ADR-013-sessao-no-redis.md` | 2021-08-10 | Accepted | depends on 006; relates to 012 |
| 014 | `ADR-014-criptografia-de-campo-para-cpf-e-notas-clinicas.md` | 2022-05-04 | Accepted | |
| 015 | `ADR-015-schema-unico-com-tenant-id.md` | 2022-05-20 | Accepted | supersedes 004; depends on 014 |
| 016 | `ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md` | 2023-09-12 | Accepted | amends 008; depends on 007 |

### Escolha das datas

- **001 e 002 (2019-04-01):** os commits `c5c258b` (Postgres configurado) e `92b00f0` ("vamos de blade puro") são o primeiro registro das duas decisões. O kickoff de 2019-04-02 as formaliza, mas o único commit que implementa cada uma é de 2019-04-01; com 2019-04-02, a data cairia fora da janela "primeiro registro → último commit que implementa". Correção feita depois da revisão adversária (ver o diário).
- **003 e 004 (2019-04-02):** ata do kickoff; os commits que implementam vêm depois (`48fa4b5`, `3b304c1` a `47031f4`).
- **005 (2019-09-10):** único registro é o commit `2bc64ae`.
- **006 (2020-02-12):** "fechado: redis + worker dedicado" (#arquitetura 31) e `e4cf1d5`, no mesmo dia.
- **007 e 008 (2020-03-10):** conversa em #arquitetura (46–60) e `850b301`, no mesmo dia.
- **009 e 010 (2021-02-17):** "fechado: REST, /api/v1, Sanctum com um token por dispositivo" (#arquitetura 93). Os commits começam em 2021-03-02.
- **011 (2021-06-07):** a mensagem que registra a migração (#arquitetura 105). O primeiro commit relacionado é de 2021-05-11 (`69b2887`), e o último é de 2021-06-22 (`3f8c39d`).
- **012 e 013 (2021-08-10):** decisão em #arquitetura (121–122) e `72295a3`, no mesmo dia.
- **014 (2022-05-04):** resposta do Rafael aceitando a orientação ("Vamos fazer a criptografia de CPF e notas clínicas antes de qualquer unificação", email-dpo, mensagem datada na linha 47). O e-mail da DPO é de 2022-05-03, e o primeiro commit (`1be1d22`) é de 2022-05-10.
- **015 (2022-05-20):** ata da reunião de tenancy.
- **016 (2023-09-12):** anúncio em #geral (85) e `16d93d2`, no mesmo dia.

### Relações (12 pares; serão as setas do Mermaid)

| De | Tipo | Para | Sustentação |
|---|---|---|---|
| 011 | supersedes | 003 | a VPS desliga com a migração (#arquitetura 105; `cad4e26` remove `scripts/deploy.sh`) |
| 015 | supersedes | 004 | ata-tenancy; `827b1b7` remove o schema por clínica |
| 016 | amends | 008 | SMS passa a fallback (#geral 85–86) |
| 004 | depends on | 002 | schema e `search_path` são recursos do Postgres (arquitetura-2019 23) |
| 010 | depends on | 009 | Sanctum autentica a API do app (#arquitetura 93) |
| 012 | depends on | 011 | bucket e role criados na AWS (#arquitetura 123) |
| 013 | depends on | 006 | "usa a conexão que já existe" (#arquitetura 122, 126): o Redis veio com a fila |
| 015 | depends on | 014 | unificar só depois da criptografia (email-dpo 25; ata-tenancy 64–72) |
| 016 | depends on | 007 | "mais uma implementação do `CanalLembrete`" (#geral 90) |
| 012 | relates to | 013 | "no mesmo movimento" (#arquitetura 122) |
| 001 | relates to | 009 | "tudo blade. a api mora no mesmo monolito" (#arquitetura 81–82) |
| 003 | relates to | 006 | o Postgres "apertado na VPS de tarde" pesou contra a fila no banco, e o Redis foi para um contêiner na VPS (#arquitetura 25 e 29) |

Os dois últimos `relates to` entraram depois da revisão adversária, que apontou ligações entre essas ADRs no corpo sem relação nos metadados.

- Substituição e emenda aparecem nas duas ADRs de cada par (`supersedes`/`superseded by`, `amends`/`amended by`).
- As dependências ficam só na ADR dependente.
- O `relates to` fica nas duas ADRs.
- ADR que não declara relação própria não tem linha de Relações. "Relações: nenhuma" seria falso nas ADRs de que outra depende.
- Relação que não está nesta tabela não entra em metadado nem no diagrama.

A fila (006) não leva `supersedes` porque o envio síncrono (E) ficou fora. Ela conta a mudança no próprio contexto.

## Descartes (vão para o índice)

Os oito primeiros entram no índice (docs/adrs/README.md, Fase 4). O enunciado pede pelo menos 4, e os demais ficam aqui como reserva.

| Candidato | Evidência | Por que não pede ADR |
|---|---|---|
| Envio síncrono dos lembretes no comando agendado (2019) | `2187466`; #arquitetura (linhas 7–8) | **não é estável:** foi assumido como provisório ("por enquanto síncrono mesmo, são 3 clínicas") e substituído pela fila em oito meses; o contexto entra na ADR-006 |
| Remoção do canal de e-mail (2023) | `5b4aca3`; `16d93d2`; #geral (linha 86) | **não é estrutural:** apaga código que não era mais alcançado. Desde `16d93d2` (2023-09-12), a fábrica de canais só conhece `whatsapp` e `sms`, e o SMS já era o canal "de antes" (#geral 86). A troca de canal está nas ADR-008 e ADR-016 |
| Busca de pacientes com Scout + Meilisearch (2023) | `a08461f`, `0494bd3`, `8629f57`, reverts `a9de541`, `307e564`, `c99efbb`; #geral (66–81) | **não é estável:** teste de duas semanas, revertido ("era pra isso que servia o teste") |
| php-cs-fixer → Pint (2023) | `d179407`, `97ab0bf`; #geral (49–53) | **não é estrutural:** ferramenta de formatação |
| Ajuste de `timeout`, `tries` e `backoff` dos jobs (2024) | `83763e2`; #arquitetura (162–166) | **detalhe de configuração** dentro da estratégia de fila (ADR-006) |
| Upgrades de Laravel/PHP e de versão de Postgres/Redis | `5f57d55`, `2069974`, `9cae2ef`, `40d1dc9`, `ea99585`, `3962b4f`, `c83bd4a` | **não é estrutural:** manutenção que não muda a arquitetura |
| Tenant da API pelo dono do token (2022) | `9356b12`; ata-tenancy (linha 52) | **granular:** correção que leva a implementação da ADR-015 ao que a ata previa |
| Trava + 409 na marcação pela API (2021) | `7be0a67` | **implementação trivial:** correção de concorrência num endpoint |
| Testes de isolamento entre clínicas | `f61f605`, `e5cb391`; ata-tenancy (57–60) | **granular:** mitigação registrada dentro da ADR-015 |
| Anexos em disco local (2019) | `33e9bfb`; arquitetura-2019 (55) | **não é evidente:** padrão do framework, sem discussão |
| Janela de deploy e congelamento de fim de ano | postmortem (Ações); #geral (124) | **não é estrutural:** processo |
| Extrair `Disponibilidade` para serviço (2025) | `e3b2252`, `8cd4f7d` | **implementação local:** refatoração interna |
| Evento de mudança de status + listener (2022) | `8aad4ed`, `9c5c3ab` | **implementação local**, sem rastro |
| Ambiente de dev (minio → s3mock, tag fixa, banco de testes, entrypoint) | `23ac85a`, `989d7cc`, `5bedfc9`, `eff7ee9` | **não é estrutural:** ferramental local |
| Correção do fuso dos lembretes (2022) | `81c9949`; #geral (30–37) | **não é estrutural:** correção de bug |
