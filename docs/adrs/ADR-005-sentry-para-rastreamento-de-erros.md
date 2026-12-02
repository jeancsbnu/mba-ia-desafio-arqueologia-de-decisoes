# ADR-005: Sentry para rastreamento de erros

- **Status:** Accepted
- **Data:** 2019-09-10
- **Decisores:** Rafael Lima (autor do commit; as fontes não registram a discussão)

## Contexto

Em 2019-09-10, depois do MVP em produção, o Rafael adicionou o Sentry ao projeto: o pacote `sentry/sentry-laravel` no `composer.json`, o `config/sentry.php` e o envio das exceções no `app/Exceptions/Handler.php`. Três semanas antes, o log tinha passado a ser diário (`abd9fdd`).

> **Needs Input:** nenhuma ata, mensagem ou e-mail fala da adoção do Sentry. Falta saber que problema motivou a escolha (quem pode responder: Rafael Lima, ex-CTO).

## Opções consideradas

> **Needs Input:** as fontes não registram alternativas ao Sentry.

## Decisão

Reportar as exceções da aplicação ao Sentry, configurado por variável de ambiente (`SENTRY_LARAVEL_DSN`).

## Consequências

### Positivas

- No incidente de 2022-04-12, "o Sentry detectou o problema em dois minutos e agrupou os erros por mensagem, o que deixou claro que era a coluna faltando" (`docs/postmortems/2022-04-12-deploy-travado.md`, linha 65).
- O time usa o Sentry para acompanhar deploys e migrações (`contexto/slack/arquitetura.md`, linhas 140 e 147).
- A integração segue em uso no HEAD, atualizada para o `sentry-laravel` 4 em 2024 (`4e03756`).

### Negativas

> **Needs Input:** as fontes não registram custos nem limitações atribuídos ao Sentry. O postmortem pediu um alerta para mais de 500 eventos do mesmo erro em 5 minutos (linha 84). Não há configuração desse alerta no repositório, e as fontes não confirmam se foi feita.

## Evidências

- **Commits:** `2bc64ae` (2019-09-10, sentry), `4e03756` (2024-09-24, sentry-laravel 4).
- **Arquivos:** `config/sentry.php`, `app/Exceptions/Handler.php`, `composer.json`, `.env.example`.
- **Rastros:** `docs/postmortems/2022-04-12-deploy-travado.md` (linhas 31, 65 e 84); `contexto/slack/arquitetura.md` (linhas 140 e 147).
