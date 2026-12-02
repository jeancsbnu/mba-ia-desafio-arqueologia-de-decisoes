# ADR-002: PostgreSQL como banco de dados

- **Status:** Accepted
- **Data:** 2019-04-01
- **Decisores:** Rafael Lima (CTO)

## Contexto

O commit inicial do projeto, de 2019-04-01, já trazia o PostgreSQL configurado (`c5c258b`):

- `DB_CONNECTION=pgsql` no `.env.example`;
- `pgsql` como conexão padrão em `config/database.php`;
- a imagem `postgres:11` no `docker-compose.yml`.

No kickoff técnico do dia seguinte, a ata lista o banco entre os "outros pontos de stack" com uma linha só: "Banco: Postgres (o Rafael já deixou configurado)" (`contexto/atas/2019-04-02-kickoff-tecnico.md`, linha 47).

## Opções consideradas

> **Needs Input:** as fontes não registram nenhuma alternativa ao PostgreSQL nem discussão sobre a escolha. Falta saber se outro banco foi avaliado e qual (quem pode responder: Rafael Lima, ex-CTO).

## Decisão

Usar PostgreSQL como banco de dados da aplicação.

> **Needs Input:** o motivo da escolha não aparece em nenhuma fonte. A ata registra só que o banco já estava configurado pelo Rafael. Falta saber por que o PostgreSQL foi escolhido.

## Consequências

### Positivas

> **Needs Input:** as fontes não atribuem benefícios à escolha do PostgreSQL.

### Negativas

> **Needs Input:** as fontes não atribuem custos ou limitações à escolha do PostgreSQL.

### Evolução

- O isolamento por clínica de 2019 usou um schema do PostgreSQL por clínica e a troca do `search_path` a cada requisição (`docs/ARQUITETURA.md`, linhas 23–32; ver [ADR-004](ADR-004-um-schema-por-clinica.md)).
- Em 2021, a produção passou para a AWS, com o banco no RDS (`contexto/slack/arquitetura.md`, linha 105; `docs/postmortems/2022-04-12-deploy-travado.md`, linha 27).
- Em 2022, a reunião sobre multi-tenancy avaliou o Row Level Security do PostgreSQL e o descartou (`contexto/atas/2022-05-20-reuniao-tenancy.md`, linhas 35–44).
- No `docker-compose.yml` de desenvolvimento, a imagem do Postgres passou de 11 para 13 (`ea99585`), 15 (`3962b4f`) e 16 (`c83bd4a`). As fontes não dizem a versão de produção.

## Evidências

- **Commits:** `c5c258b` (2019-04-01, projeto inicial com PostgreSQL), `ea99585` (2022-01-18, postgres 13 no compose), `3962b4f` (2023-04-11, redis 7 e postgres 15 no compose), `c83bd4a` (2024-05-14, postgres 16 no compose).
- **Arquivos:** `.env.example`, `config/database.php`, `docker-compose.yml`.
- **Rastros:** `contexto/atas/2019-04-02-kickoff-tecnico.md` (linha 47); `docs/ARQUITETURA.md` (linhas 23–32); `contexto/slack/arquitetura.md` (linha 105); `docs/postmortems/2022-04-12-deploy-travado.md` (linha 27); `contexto/atas/2022-05-20-reuniao-tenancy.md` (linhas 35–44).
