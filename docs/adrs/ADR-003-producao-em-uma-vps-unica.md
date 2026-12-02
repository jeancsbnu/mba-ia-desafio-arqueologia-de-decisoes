# ADR-003: Produção numa VPS única, com deploy por script

- **Status:** Superseded
- **Data:** 2019-04-02
- **Decisores:** Rafael Lima (CTO)
- **Relações:** superseded by [ADR-011](ADR-011-migracao-da-vps-para-a-aws.md); relates to [ADR-006](ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md)

## Contexto

No kickoff técnico de 2019-04-02, a ata registra a hospedagem entre os pontos de stack: "uma VPS contratada pelo Rafael; ele cuida do servidor e dos backups". O envio de e-mail ficou, "por enquanto", com o SMTP do provedor da VPS (`contexto/atas/2019-04-02-kickoff-tecnico.md`, linhas 48–49).

## Opções consideradas

> **Needs Input:** as fontes não registram alternativas à VPS nem discussão sobre elas. Falta saber o que foi avaliado (quem pode responder: Rafael Lima, ex-CTO).

## Decisão

Rodar a produção numa única VPS: nginx, PHP-FPM, PostgreSQL e o cron no mesmo servidor (`docs/ARQUITETURA.md`, linha 63).

Sobre os backups, as fontes se complementam:

- o documento de arquitetura fala em "backup diário do banco feito pelo provedor" (linha 63);
- a ata põe o servidor e os backups sob a responsabilidade do Rafael (linha 48);
- em 2020, o próprio Rafael limpava os dumps antigos (`contexto/slack/arquitetura.md`, linhas 68–71).

O deploy é feito por `scripts/deploy.sh` (`docs/ARQUITETURA.md`, linha 65), e o agendamento, por `scripts/crontab`. A partir de 2020, o worker da fila roda sob supervisor (`scripts/supervisor/horalis-worker.conf`).

> **Needs Input:** as fontes não dizem por que a VPS foi escolhida nem com que critério o provedor foi contratado.

## Consequências

### Positivas

> **Needs Input:** as fontes não registram benefícios atribuídos à VPS.

### Negativas

- A operação do servidor e dos backups ficou com uma pessoa só (kickoff, linha 48). Em 2020, quando o disco da VPS chegou a 85%, a limpeza foi feita pelo Rafael (`contexto/slack/arquitetura.md`, linhas 68–71).
- Em 2020, o Postgres "já fica apertado na VPS de tarde", o que pesou contra usar o banco como fila; a fila foi para um Redis em contêiner na própria VPS (`contexto/slack/arquitetura.md`, linhas 25 e 29; ver [ADR-006](ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md)).

### Substituição

Em 2021-06-07 o Rafael registrou que a migração da VPS para a AWS tinha terminado e que "a VPS desliga dia 30" (`contexto/slack/arquitetura.md`, linha 105). O script de deploy, o crontab e a configuração do supervisor saíram do repositório em `cad4e26`. Ver [ADR-011](ADR-011-migracao-da-vps-para-a-aws.md).

## Evidências

- **Commits:** `48fa4b5` (2019-06-25, script de deploy na VPS e crontab), `e4cf1d5` (2020-02-12, Redis e worker no docker-compose; cria `scripts/supervisor/horalis-worker.conf` e põe o `queue:restart` no deploy), `cad4e26` (2021-06-08, remove o script de deploy da VPS).
- **Arquivos:** `scripts/deploy.sh`, `scripts/crontab`, `scripts/supervisor/horalis-worker.conf`.
- **Rastros:** `contexto/atas/2019-04-02-kickoff-tecnico.md` (linhas 48–49); `docs/ARQUITETURA.md` (linhas 63–65); `contexto/slack/arquitetura.md` (linhas 25, 29, 68–71 e 105).
