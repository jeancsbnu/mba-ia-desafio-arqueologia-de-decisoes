# ADR-011: Migração da produção da VPS para a AWS

- **Status:** Accepted
- **Data:** 2021-06-07
- **Decisores:** Rafael Lima (CTO, autor do registro; as fontes não registram a discussão)
- **Relações:** supersedes [ADR-003](ADR-003-producao-em-uma-vps-unica.md)

## Contexto

Até 2021, a produção rodava numa VPS única ([ADR-003](ADR-003-producao-em-uma-vps-unica.md)). Em 2020-02-12, ao descartar o SQS para a fila, o Rafael tinha dito: "não vou abrir conta na aws só pra ter fila. se um dia a gente for pra lá a gente revê" (`contexto/slack/arquitetura.md`, linha 28).

A migração só aparece nas fontes depois de feita. Em 2021-06-07, o Rafael registrou: "a migração da VPS pra AWS terminou na sexta. RDS, ElastiCache, aplicação e worker rodando lá. a VPS desliga dia 30" (linha 105). No repositório, o commit mais antigo ligado ao balanceador é de 2021-05-11 (`69b2887`, "configuração para rodar atrás do load balancer").

> **Needs Input:** nenhuma ata, mensagem ou e-mail registra por que a produção saiu da VPS nem por que o destino foi a AWS. Falta saber o motivo, quando a decisão foi tomada e quem participou (quem pode responder: Rafael Lima, ex-CTO).

## Opções consideradas

> **Needs Input:** as fontes não registram alternativas, como outro provedor de nuvem ou uma VPS maior.

## Decisão

Mover a produção para a AWS: banco no RDS, Redis no ElastiCache, e aplicação e worker "rodando lá" (linha 105). O retrato de 2022, no postmortem, é este (`docs/postmortems/2022-04-12-deploy-travado.md`, linhas 25–32):

- uma instância do Postgres no RDS;
- duas instâncias da aplicação atrás de um balanceador;
- um contêiner de worker;
- o ElastiCache para fila e sessões;
- o deploy feito por pipeline.

No repositório, a mudança aparece em quatro commits:

- a aplicação passa a confiar no proxy do balanceador, e o log vai para a saída de erro padrão, `stderr` (`69b2887`: `app/Http/Middleware/TrustProxies.php`, `.env.example`);
- os scripts da VPS saem (`cad4e26`: `scripts/deploy.sh`, `scripts/crontab`);
- o agendador ganha contêiner próprio no `docker-compose.yml` (`d93c79b`);
- surge a rota de health check, /health (`3f8c39d`).

## Consequências

### Positivas

> **Needs Input:** as fontes não registram os ganhos esperados nem os obtidos com a migração.

### Negativas

- Rodar mais de uma instância expôs o estado guardado na própria máquina. Em 2021-08-10, com a segunda instância atrás do balanceador, anexos davam 404 e usuários eram deslogados (`contexto/slack/arquitetura.md`, linhas 113–118). Isso levou às [ADR-012](ADR-012-anexos-no-s3-com-url-pre-assinada.md) e [ADR-013](ADR-013-sessao-no-redis.md).
- Em 2024-02, uma atualização do RDS foi agendada para uma quinta às 22h, com uns 10 minutos de indisponibilidade (linha 159).

### Evolução

- No upgrade para o Laravel 10 (`40d1dc9`, 2023-07-11), a linha `$proxies = '*'` saiu do `app/Http/Middleware/TrustProxies.php`. No HEAD, a propriedade está declarada sem valor, e nenhum proxy é tratado como confiável.

### Substituição

Substitui a [ADR-003](ADR-003-producao-em-uma-vps-unica.md). O desligamento da VPS estava marcado para 30 de junho de 2021 (linha 105).

## Evidências

- **Commits:** `69b2887` (2021-05-11, configuração para rodar atrás do load balancer), `cad4e26` (2021-06-08, remove o script de deploy da VPS), `d93c79b` (2021-06-15, scheduler em contêiner próprio), `3f8c39d` (2021-06-22, rota de health check), `40d1dc9` (2023-07-11, upgrade para Laravel 10, que tira o `$proxies = '*'`).
- **Arquivos:** `app/Http/Middleware/TrustProxies.php`, `scripts/deploy.sh` (removido em `cad4e26`), `docker-compose.yml`, `routes/web.php`, `tests/Feature/HealthTest.php`.
- **Rastros:** `contexto/slack/arquitetura.md` (linhas 28, 105, 113–118 e 159); `docs/postmortems/2022-04-12-deploy-travado.md` (linhas 25–32).
