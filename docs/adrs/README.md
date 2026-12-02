# Decisões arquiteturais da Horalis

Porta de entrada das ADRs (Architecture Decision Records) reconstruídas a partir do código, do histórico do git e dos rastros que sobraram: atas, e-mail, Slack, `docs/ARQUITETURA.md` e o postmortem de 2022. Cobrem as decisões de 2019 a 2023, no formato MADR.

Cada ADR traz a data da decisão, sustentada por um commit ou rastro citado nela, e uma seção de **Evidências** com commits, arquivos e trechos dos rastros com número de linha. Onde as fontes não respondem o porquê, as alternativas ou as consequências, a ADR traz a marcação **`Needs Input`**, dizendo o que falta saber, em vez de uma resposta plausível.

## Índice

| Nº | Título | Status | Data | Link |
|---|---|---|---|---|
| 001 | Monólito Laravel com telas renderizadas em Blade | Accepted | 2019-04-01 | [ADR-001](ADR-001-monolito-laravel-com-telas-em-blade.md) |
| 002 | PostgreSQL como banco de dados | Accepted | 2019-04-01 | [ADR-002](ADR-002-postgresql-como-banco-de-dados.md) |
| 003 | Produção numa VPS única, com deploy por script | Superseded | 2019-04-02 | [ADR-003](ADR-003-producao-em-uma-vps-unica.md) |
| 004 | Um schema por clínica no mesmo banco | Superseded | 2019-04-02 | [ADR-004](ADR-004-um-schema-por-clinica.md) |
| 005 | Sentry para rastreamento de erros | Accepted | 2019-09-10 | [ADR-005](ADR-005-sentry-para-rastreamento-de-erros.md) |
| 006 | Fila no Redis com worker dedicado para os lembretes | Accepted | 2020-02-12 | [ADR-006](ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md) |
| 007 | Interface `CanalLembrete` para os canais de lembrete | Accepted | 2020-03-10 | [ADR-007](ADR-007-interface-canal-lembrete.md) |
| 008 | SMS pelo Twilio como canal dos lembretes | Accepted | 2020-03-10 | [ADR-008](ADR-008-sms-via-twilio-para-lembretes.md) |
| 009 | API REST no monólito, com a versão na URL | Accepted | 2021-02-17 | [ADR-009](ADR-009-api-rest-versionada-na-url.md) |
| 010 | Autenticação do app do paciente com Laravel Sanctum | Accepted | 2021-02-17 | [ADR-010](ADR-010-autenticacao-do-app-com-sanctum.md) |
| 011 | Migração da produção da VPS para a AWS | Accepted | 2021-06-07 | [ADR-011](ADR-011-migracao-da-vps-para-a-aws.md) |
| 012 | Anexos no S3, com download por URL pré-assinada | Accepted | 2021-08-10 | [ADR-012](ADR-012-anexos-no-s3-com-url-pre-assinada.md) |
| 013 | Sessão do painel no Redis | Accepted | 2021-08-10 | [ADR-013](ADR-013-sessao-no-redis.md) |
| 014 | Criptografia de campo para CPF e notas clínicas, com hash para busca por CPF | Accepted | 2022-05-04 | [ADR-014](ADR-014-criptografia-de-campo-para-cpf-e-notas-clinicas.md) |
| 015 | Schema único com `tenant_id` e escopo global na aplicação | Accepted | 2022-05-20 | [ADR-015](ADR-015-schema-unico-com-tenant-id.md) |
| 016 | WhatsApp pela Cloud API da Meta como canal principal, com fallback para SMS | Accepted | 2023-09-12 | [ADR-016](ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md) |

**Status** (vocabulário do curso):

- `Accepted`: decisão em vigor no HEAD.
- `Superseded`: decisão substituída por outra ADR, indicada no próprio registro.

Nenhuma ADR ficou como `Proposed`, `Rejected` ou `Deprecated`: as fontes não registram decisão pendente, nem decisão abandonada sem substituta que pedisse ADR.

## Linha do tempo

| Data | ADR | O que aconteceu |
|---|---|---|
| 2019-04-01 | [001](ADR-001-monolito-laravel-com-telas-em-blade.md) | Projeto criado em Laravel 5.8; front-end do esqueleto removido: "vamos de blade puro" |
| 2019-04-01 | [002](ADR-002-postgresql-como-banco-de-dados.md) | PostgreSQL já configurado no projeto inicial (porquê: `Needs Input`) |
| 2019-04-02 | [003](ADR-003-producao-em-uma-vps-unica.md) | Kickoff técnico: produção numa VPS única (porquê: `Needs Input`) |
| 2019-04-02 | [004](ADR-004-um-schema-por-clinica.md) | Kickoff técnico: um schema por clínica, por orientação do advogado (LGPD) |
| 2019-09-10 | [005](ADR-005-sentry-para-rastreamento-de-erros.md) | Sentry adicionado ao projeto (porquê: `Needs Input`) |
| 2020-02-12 | [006](ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md) | Lembretes duplicados levam à fila no Redis com worker dedicado |
| 2020-03-10 | [007](ADR-007-interface-canal-lembrete.md) | Interface `CanalLembrete`: "um dia vai ter WhatsApp, deixa preparado" |
| 2020-03-10 | [008](ADR-008-sms-via-twilio-para-lembretes.md) | "Paciente não lê e-mail": lembretes passam a sair por SMS (Twilio) |
| 2021-02-17 | [009](ADR-009-api-rest-versionada-na-url.md) | App do paciente: API REST no monólito, versão na URL (`/api/v1`) |
| 2021-02-17 | [010](ADR-010-autenticacao-do-app-com-sanctum.md) | Autenticação do app com Sanctum, em vez de JWT |
| 2021-06-07 | [011](ADR-011-migracao-da-vps-para-a-aws.md) | Produção migrada para a AWS; **substitui a 003** (porquê: `Needs Input`) |
| 2021-08-10 | [012](ADR-012-anexos-no-s3-com-url-pre-assinada.md) | Segunda instância expõe anexos no disco local: anexos vão para o S3 |
| 2021-08-10 | [013](ADR-013-sessao-no-redis.md) | No mesmo movimento, a sessão vai para o Redis |
| 2022-05-04 | [014](ADR-014-criptografia-de-campo-para-cpf-e-notas-clinicas.md) | Orientação da DPO: CPF e notas clínicas criptografados antes de unificar |
| 2022-05-20 | [015](ADR-015-schema-unico-com-tenant-id.md) | Depois do deploy de 5h30 em 380 schemas: schema único com `tenant_id`; **substitui a 004** (fontes divergem sobre o motivo) |
| 2023-09-12 | [016](ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md) | Faltas de 18% para 11% no piloto: WhatsApp como canal principal; **emenda a 008** |

## Relações entre as ADRs

Cada seta corresponde a uma relação declarada nos metadados das ADRs, e toda relação declarada tem a sua seta. As relações de substituição e emenda aparecem nas duas ADRs do par; as de dependência, na ADR dependente; as de ligação (`relates to`), nas duas.

```mermaid
flowchart LR
    ADR001["ADR-001<br/>Monólito Laravel + Blade"]
    ADR002["ADR-002<br/>PostgreSQL"]
    ADR003["ADR-003<br/>VPS única"]
    ADR004["ADR-004<br/>Schema por clínica"]
    ADR005["ADR-005<br/>Sentry"]
    ADR006["ADR-006<br/>Fila Redis + worker"]
    ADR007["ADR-007<br/>Interface CanalLembrete"]
    ADR008["ADR-008<br/>SMS via Twilio"]
    ADR009["ADR-009<br/>API REST /api/v1"]
    ADR010["ADR-010<br/>Sanctum"]
    ADR011["ADR-011<br/>Migração para a AWS"]
    ADR012["ADR-012<br/>Anexos no S3"]
    ADR013["ADR-013<br/>Sessão no Redis"]
    ADR014["ADR-014<br/>Criptografia de campo"]
    ADR015["ADR-015<br/>Schema único com tenant_id"]
    ADR016["ADR-016<br/>WhatsApp + fallback SMS"]

    ADR011 -->|supersedes| ADR003
    ADR015 -->|supersedes| ADR004
    ADR016 -->|amends| ADR008
    ADR004 -->|depends on| ADR002
    ADR010 -->|depends on| ADR009
    ADR012 -->|depends on| ADR011
    ADR013 -->|depends on| ADR006
    ADR015 -->|depends on| ADR014
    ADR016 -->|depends on| ADR007
    ADR001 ---|relates to| ADR009
    ADR003 ---|relates to| ADR006
    ADR012 ---|relates to| ADR013

    classDef superseded fill:#eeeeee,stroke:#999999,color:#555555,stroke-dasharray: 4 3
    class ADR003,ADR004 superseded
```

Legenda: cada seta sai da ADR que declara a relação (`A --> B` = "A supersedes / amends / depends on B"). A linha sem ponta é uma ligação (`relates to`), declarada nas duas ADRs. Caixas tracejadas são ADRs `Superseded`. A ADR-005 não tem relação com outra ADR.

## Candidatos avaliados que não viraram ADR

O critério é a regra dos 3 Es: para virar ADR, a decisão precisa ser **estrutural** (muda como o sistema é construído ou integrado), **evidente** (quem chegar depois vai precisar entender o porquê) e **estável** (dura meses ou anos, não semanas). Quem falha em qualquer um dos três fica fora. A triagem completa, com o veredito de cada candidato, está em [`_trabalho/triagem.md`](_trabalho/triagem.md).

| Candidato | Evidência | Por que ficou de fora |
|---|---|---|
| Envio síncrono dos lembretes no comando agendado (2019) | `2187466`; `contexto/slack/arquitetura.md` (linhas 7–8) | **Não é estável.** Foi assumido como provisório ("por enquanto síncrono mesmo, são 3 clínicas") e substituído pela fila em oito meses. A mudança está contada no contexto da [ADR-006](ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md). |
| Remoção do canal de e-mail dos lembretes (2023) | `5b4aca3`; `16d93d2`; `contexto/slack/geral.md` (linha 86) | **Não é estrutural.** Apaga código que não era mais alcançado: desde `16d93d2` a fábrica de canais só conhece WhatsApp e SMS, e o SMS já era o canal "de antes". A troca de canal está nas [ADR-008](ADR-008-sms-via-twilio-para-lembretes.md) e [ADR-016](ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md). |
| Busca de pacientes com Laravel Scout + Meilisearch (2023) | `a08461f`, `0494bd3`, `8629f57` e os reverts `a9de541`, `307e564`, `c99efbb`; `contexto/slack/geral.md` (linhas 66–81) | **Não é estável.** Foi um teste de duas semanas, revertido por não compensar ("era pra isso que servia o teste"). Nunca chegou a valer como decisão. |
| Troca do php-cs-fixer pelo Pint (2023) | `d179407`, `97ab0bf`; `contexto/slack/geral.md` (linhas 49–53) | **Não é estrutural.** Muda a ferramenta de formatação do código, não a arquitetura. |
| Ajuste de `timeout`, `tries` e `backoff` dos jobs (2024) | `83763e2`; `contexto/slack/arquitetura.md` (linhas 162–166) | **Não é estrutural.** É calibração de configuração dentro da estratégia de fila da [ADR-006](ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md), mesmo com uma discussão rica no Slack. |
| Upgrades de Laravel/PHP e de versão do Postgres e do Redis | `5f57d55`, `2069974`, `9cae2ef`, `40d1dc9`, `ea99585`, `3962b4f`, `c83bd4a` | **Não é estrutural.** É manutenção que mantém a mesma arquitetura. |
| Clínica da API identificada pelo dono do token (2022) | `9356b12`; `contexto/atas/2022-05-20-reuniao-tenancy.md` (linha 52) | **Não é estrutural por si só.** É uma correção (`fix(api)`) dentro da implementação da [ADR-015](ADR-015-schema-unico-com-tenant-id.md), que leva o código ao que a ata já previa: o middleware identifica a clínica "do token, na API". |
| Trava e resposta 409 na marcação pela API (2021) | `7be0a67` | **Não é estrutural.** É uma correção de concorrência num endpoint, local e sem rastro de discussão. |

## Arquivos de trabalho

A pasta [`_trabalho/`](_trabalho/) guarda os intermediários do processo. Eles não são ADRs.

- [`matriz-evidencias.md`](_trabalho/matriz-evidencias.md): as 17 candidatas com commits, arquivos e rastros.
- [`triagem.md`](_trabalho/triagem.md): os 3 Es aplicados a cada candidata, as decisões tomadas e os descartes.
- [`diario.md`](_trabalho/diario.md): os prompts usados e os erros da IA percebidos.
- [`plugin/mapping.md`](_trabalho/plugin/mapping.md): o mapeamento independente feito pelo plugin do curso.
