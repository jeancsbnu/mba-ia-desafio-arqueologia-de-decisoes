# ADR-015: Schema único com `tenant_id` e escopo global na aplicação

- **Status:** Accepted
- **Data:** 2022-05-20
- **Decisores:** Rafael Lima (CTO), Juliana Prado, Marcos Teixeira, Thiago Fonseca, Beatriz Nogueira
- **Relações:** supersedes [ADR-004](ADR-004-um-schema-por-clinica.md); depends on [ADR-014](ADR-014-criptografia-de-campo-para-cpf-e-notas-clinicas.md)

## Contexto

Em 2022-04-12, a release que criava a coluna `convenio` em `agendamentos` levou cerca de 5h30 para migrar os 380 schemas de clínica ([ADR-004](ADR-004-um-schema-por-clinica.md)). Enquanto isso, as clínicas ainda não migradas ficaram com erro 500 no painel e no app. Entre as causas, o postmortem aponta a migração schema a schema, em sequência, e o código novo publicado antes de todos os schemas migrarem. Uma das ações foi "Avaliar o modelo de multi-tenancy" (`docs/postmortems/2022-04-12-deploy-travado.md`, linhas 11, 13, 53–58 e 80).

A reunião de 2022-05-20 cumpriu essa ação. Qualquer opção precisava resolver dois problemas (`contexto/atas/2022-05-20-reuniao-tenancy.md`, linhas 14–17):

1. o tempo de migração cresce com o número de clínicas (380 na época, mais de 600 previstas até o fim de 2023);
2. durante o deploy existe um estado misto, com parte das clínicas no schema novo e parte no antigo.

A reunião também leu o e-mail da DPO de 2022-05-03, que condicionava a unificação à criptografia de campo ([ADR-014](ADR-014-criptografia-de-campo-para-cpf-e-notas-clinicas.md)).

## Opções consideradas

1. **(a) Manter um schema por clínica e migrar os schemas em paralelo.** O protótipo da Juliana reduziria 5h30 para cerca de 50 minutos com 8 processos. Descartada porque só reduz o tempo: o tempo continua crescendo, o estado misto continua e o paralelismo é limitado pela carga que o banco aguenta (linhas 23–27).
2. **(b) Um banco por clínica.** Piora a migração (380 bancos) e complica o custo e as conexões, num RDS cujo limite de conexões já preocupava (linhas 29–33).
3. **(c) Schema único com Row Level Security do PostgreSQL.** Proposta pela Beatriz e descartada por dois motivos (linhas 35–44):
   - conflita com o pool de conexões: uma requisição poderia herdar a variável de sessão da anterior e enxergar outra clínica;
   - ninguém do time dominava RLS.

   O Rafael registrou que a ideia pode ser revisitada se o time ganhar experiência.
4. **(d) Schema único com coluna `tenant_id` e escopo global na aplicação**, proposta pelo Rafael e pelo Marcos (linhas 46–53).

## Decisão

Opção (d) (linha 55):

- todas as tabelas de clínica ganham `tenant_id`;
- a trait `BelongsToTenant` aplica um escopo global que filtra por `tenant_id` e preenche o campo na criação;
- um middleware identifica a clínica do usuário logado, ou do token na API, e guarda o tenant da requisição;
- os jobs carregam o `tenant_id`;
- o `tenants:migrate` deixa de existir, e volta o `php artisan migrate` normal (linhas 48–53).

O motivo registrado é o deploy: "A migration passa a rodar uma vez só, independentemente do número de clínicas, e o deploy deixa de ter estado misto" (linha 55). A migração só começaria com a criptografia de campo em produção e os dados existentes convertidos (linhas 64–72). A cópia dos dados foi feita numa janela de sábado, concluída com as contagens batendo em todas as tabelas (`contexto/slack/arquitetura.md`, linha 147).

### Divergência entre as fontes sobre o motivo

- **Ata de 2022-05-20 (linha 62):** a redução de conexões e a possibilidade de um RDS menor foram citadas como "efeito colateral bem-vindo", e "**Não foi motivo da escolha**; Rafael pediu para não vender a mudança internamente como economia, porque o motivo é o deploy".
- **Slack #geral de 2023-10-17 (`contexto/slack/geral.md`, linhas 103–104):** a Helena, montando uma apresentação para o conselho, escreveu que "a unificação do banco foi pra economizar no RDS". O Thiago respondeu que "a conta caiu bastante depois disso".

**Fonte adotada: a ata.**

- Ela foi registrada no dia da reunião ("ata da reunião de hoje tá no Notion", `contexto/slack/arquitetura.md`, linha 146), com redação do Marcos, um dos participantes (linha 8).
- A lista de participantes não inclui a Helena (linha 7), e a ata registra o ponto de forma explícita, com o pedido do Rafael.
- A mensagem de 2023 foi escrita 17 meses depois, por quem não estava na reunião.
- O Thiago, que participou da reunião e foi quem levantou o efeito colateral (linha 62), responde sobre a queda da conta e não comenta o motivo.

## Consequências

### Positivas

- A migração roda uma vez só, e o deploy deixa de ter estado misto (linha 55).
- Menos conexões e menos metadados no banco, com a possibilidade de um RDS menor, como efeito colateral (linha 62).

### Negativas

- Uma consulta que fuja do escopo global (SQL cru, `DB::table`, `withoutGlobalScopes`) pode trazer dados de outra clínica. A mitigação registrada são testes de isolamento entre clínicas e revisão obrigatória desses usos (linhas 57–60). Os testes entraram em `f61f605`.
- A separação física dos dados deixa de existir, o que aumenta o peso dos dados sensíveis em texto claro; daí a condição da [ADR-014](ADR-014-criptografia-de-campo-para-cpf-e-notas-clinicas.md) (linhas 59–60).
- A reescrita do comando de lembretes na unificação introduziu uma comparação de horário em UTC. Os lembretes passaram a sair 3 horas adiantados até o hotfix de 2022-11-08 (`contexto/slack/geral.md`, linhas 30–37; `81c9949`).

### Implementação em relação à ata

- **API:** a unificação identificou a clínica por cabeçalho (`app/Http/Middleware/IdentificarTenantPorCabecalho.php`, criado em `827b1b7`). Catorze dias depois, `9356b12` passou a identificá-la pelo dono do token, como a ata previa (linha 52).
- **Jobs:** o job de lembrete deixou de receber o identificador da clínica em `827b1b7`, ao contrário do que a ata previa (linha 52). No mesmo commit, o comando que enfileira os lembretes (`app/Console/Commands/EnfileirarLembretes.php`) passou a consultar os agendamentos de todas as clínicas de uma vez, sem filtrar por `tenant_id`. Só no hotfix `81c9949` (2022-11-08) ele passou a percorrer as clínicas e filtrar por `tenant_id`, calculando o "agora" no fuso de cada uma.

## Evidências

- **Commits:** `396964c` (2022-06-07, escopo global de tenant nos models), `e75b0d0` (2022-06-08, middleware `IdentificarTenant`), `08fab1a` (2022-06-09, tabelas da clínica no schema public com `tenant_id`), `f60eb60` (2022-06-14, comando para copiar os dados dos schemas), `f61f605` (2022-06-21, testes de isolamento entre clínicas), `827b1b7` (2022-06-28, remove o schema por clínica), `9356b12` (2022-07-12, tenant identificado pelo dono do token), `81c9949` (2022-11-08, correção dos lembretes adiantados).
- **Arquivos:** `app/Tenancy/BelongsToTenant.php`, `app/Tenancy/TenantScope.php`, `app/Tenancy/TenantContext.php`, `app/Http/Middleware/IdentificarTenant.php`, `database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`, `database/migrations/2022_06_28_113000_remove_schema_from_tenants_table.php`, `app/Console/Commands/UnificarSchemas.php`, `tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`, `app/Jobs/EnviarLembreteAgendamento.php`, `app/Console/Commands/EnfileirarLembretes.php`.
- **Rastros:** `docs/postmortems/2022-04-12-deploy-travado.md` (linhas 11, 13, 53–58 e 80); `contexto/atas/2022-05-20-reuniao-tenancy.md` (linhas 7–8 e 14–72); `contexto/emails/2022-05-03-dpo-criptografia.md` (linhas 25–31); `contexto/slack/arquitetura.md` (linhas 146–147); `contexto/slack/geral.md` (linhas 30–37 e 103–104).
