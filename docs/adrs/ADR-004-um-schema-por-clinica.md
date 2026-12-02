# ADR-004: Um schema por clínica no mesmo banco

- **Status:** Superseded
- **Data:** 2019-04-02
- **Decisores:** Helena Duarte (CEO), Rafael Lima (CTO), Juliana Prado (desenvolvedora), por orientação do advogado da empresa
- **Relações:** depends on [ADR-002](ADR-002-postgresql-como-banco-de-dados.md); superseded by [ADR-015](ADR-015-schema-unico-com-tenant-id.md)

## Contexto

O sistema ia guardar dados de saúde de pacientes, que a LGPD trata como dados sensíveis. No kickoff de 2019-04-02, a Helena trouxe a orientação do advogado da empresa: isolar os dados de cada clínica "da forma mais forte que for viável", para que um erro de programação não expusesse pacientes de uma clínica para outra.

## Opções consideradas

1. **Um schema por clínica** (`clinica_<slug>`) no mesmo banco, com as mesmas tabelas em cada um.
2. **Banco único com uma coluna `clinica_id`** em cada tabela, filtrando por ela nas consultas.

## Decisão

Opção 1. Cada clínica ganha o próprio schema, e a aplicação aponta para o schema certo a cada requisição, a partir do usuário logado. O schema `public` guarda só o que é comum: a tabela `tenants` e a de usuários.

Na implementação (maio de 2019):

- o middleware `DefinirSchemaTenant` troca o `search_path` da conexão para `clinica_<slug>, public`;
- as migrations das tabelas da clínica ficam em `database/migrations/tenant` e rodam em todos os schemas pelo comando `tenants:migrate`;
- o comando `tenants:criar` cria o registro, o schema e o usuário admin de uma clínica nova.

A opção 2 foi descartada pelo risco de vazamento: "basta uma consulta sem o filtro para mostrar dados de outra clínica".

## Consequências

### Positivas

- Uma consulta esquecida não enxerga outra clínica: os dados de saúde de clínicas diferentes nunca ficam na mesma tabela (kickoff, linha 60; `docs/ARQUITETURA.md`, linha 28).

### Negativas

- Foi preciso criar um jeito de migrar todos os schemas e de criar o schema de cada clínica nova (kickoff, linha 62), daí os comandos `tenants:migrate` e `tenants:criar`.
- Toda migration de tabela da clínica tinha de ir para `database/migrations/tenant`. Em outra pasta, a tabela era criada só no `public` e a tela quebrava (`docs/ARQUITETURA.md`, linha 37).
- Em pelo menos dois recursos novos surgiu a dúvida de em que schema ficar: a tabela de uma fila no banco, avaliada em 2020, e a de tokens da API, em 2021 (`contexto/slack/arquitetura.md`, linhas 26 e 94–95).
- O tempo de migração cresceu com o número de clínicas. Em 2022-04-12, o `tenants:migrate` levou cerca de 5h30 para passar por 380 schemas, e as clínicas ainda não migradas ficaram com erro 500 (`docs/postmortems/2022-04-12-deploy-travado.md`, linhas 11, 13 e 53–58).

### Substituição

O incidente de 2022 levou à reavaliação do modelo, e a reunião de 2022-05-20 escolheu um schema único com `tenant_id` ([ADR-015](ADR-015-schema-unico-com-tenant-id.md)). O schema por clínica foi removido em `827b1b7` (2022-06-28).

## Evidências

- **Commits:** `3b304c1` (2019-05-06, wip tenancy), `7a4da6a` (2019-05-08, migrations da clínica separadas e `search_path` no middleware), `797ec44` (2019-05-10, `tenants:migrate`), `47031f4` (2019-05-17, `tenants:criar`), `827b1b7` (2022-06-28, remove o schema por clínica).
- **Arquivos:** `app/Tenancy/GerenciadorSchemas.php`, `app/Http/Middleware/DefinirSchemaTenant.php`, `app/Console/Commands/TenantsMigrate.php`, `app/Console/Commands/CriarTenant.php`, `database/migrations/tenant`.
- **Rastros:** `contexto/atas/2019-04-02-kickoff-tecnico.md` (linhas 53–62); `docs/ARQUITETURA.md` (linhas 21–37); `contexto/slack/arquitetura.md` (linhas 5–6, 26 e 94–95); `docs/postmortems/2022-04-12-deploy-travado.md` (linhas 11, 13 e 53–58).
