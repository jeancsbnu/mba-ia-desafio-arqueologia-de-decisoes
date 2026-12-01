# Mapeamento da Arquitetura do Código — Horalis

> Fase 1 (mapeamento) gerada em 2026-11-30 sobre o HEAD `683762f` da `main`.
> Fontes: código no HEAD, histórico do git (163 commits, 2019-04-01 a 2026-11-26) e rastros em `contexto/`, `docs/ARQUITETURA.md` e `docs/postmortems/`.
> Convenção deste documento: **[código]** e **[git `hash`]** marcam o que está provado; **[rastro: arquivo]** marca o que vem de atas, e-mails ou Slack e pode estar incompleto ou impreciso. Onde nenhuma fonte responde, está escrito "sem rastro".

---

## Visão Geral do Projeto

| Item | Valor |
|------|-------|
| Nome | Horalis (`composer.json`: `horalis/horalis`, "Agendamento para clínicas.") |
| Propósito | SaaS multi-clínica de agendamento: painel web da recepção/profissionais, API REST para o app do paciente e lembretes automáticos de consulta (WhatsApp com fallback para SMS) |
| Tipo | Monólito web (Laravel) com fila e scheduler em processos separados |
| Linguagem | PHP 8.2 |
| Framework | Laravel 10 (`laravel/framework ^10.10`) |
| Interface | Blade renderizado no servidor + CSS estático (`public/css/painel.css`); sem build de JavaScript |
| Tamanho | ~196 arquivos versionados fora de `vendor/`; ~2.200 linhas em `app/` |
| Período do histórico | 2019-04-01 (`c5c258b`, "projeto inicial (laravel 5.8)") a 2025-11-18 (`989d7cc`, último commit de código); 2026 só traz documentos (`c6caa5f`, `683762f`) |
| Pessoas no git | Rafael Lima (CTO, saiu em 2024-06), Juliana Prado (saiu em 2023-12), Marcos Teixeira, Beatriz Nogueira, Thiago Fonseca, Camila Rocha (tech lead desde 2024-08) |

---

## Stack Tecnológica

### Núcleo da aplicação

| Camada | Tecnologia (HEAD) | Evidência | Histórico |
|--------|-------------------|-----------|-----------|
| Linguagem | PHP 8.2 (`php:8.2.34-fpm-bookworm`) | `docker/Dockerfile`, `composer.json` | 7.3 (`c5c258b`) → 7.4 (`5f57d55`) → 8.0 (`2069974`) → 8.1 (`9cae2ef`) → 8.2 (`40d1dc9`) |
| Framework | Laravel 10 | `composer.json` | 5.8 (`c5c258b`) → 6 (`5f57d55`, 2019-12) → 8 (`2069974`, 2021-01) → 9 (`9cae2ef`, 2022-09) → 10 (`40d1dc9`, 2023-07) |
| Views | Blade + `public/css/painel.css` | `resources/views/**`, `92b00f0` ("remove frontend do skeleton, vamos de blade puro") | sem mudança desde 2019 |
| ORM | Eloquent (Active Record) | `app/Models/*` | sem mudança |
| Autenticação web | Guard `session` (`config/auth.php`) | `app/Http/Controllers/Auth/LoginController.php` | sessão em arquivo → Redis (`4e96d46`, 2021-08-17) |
| Autenticação API | Laravel Sanctum 3.3 (token opaco por dispositivo) | `composer.json`, `app/Models/Paciente.php` (`HasApiTokens`) | `4381c6b` (2021-03-02) |
| Cliente HTTP | Guzzle 7 via facade `Http` | `app/Lembretes/Canais/*.php` | Guzzle entrou com o SMS (`8aad430`, 2020-03-12) |
| Armazenamento de arquivos | Flysystem S3 v3 (`league/flysystem-aws-s3-v3 ^3.0`) | `config/filesystems.php` (disco `s3`) | disco local → S3 (`72295a3`/`1eec607`, 2021-08) |
| Cliente Redis | `predis/predis ^2.2` (`REDIS_CLIENT=predis`) | `config/database.php`, `.env.example` | `2fb26b9` (2020-02-13) trocou o default `phpredis` por `predis` |
| Observabilidade | `sentry/sentry-laravel ^4.1`, logs em `stderr` | `app/Exceptions/Handler.php`, `config/sentry.php`, `.env.example` | Sentry desde `2bc64ae` (2019-09-10); log `daily` (`abd9fdd`) → `stderr` (`69b2887`, 2021-05-11) |
| Locale / fuso | `pt_BR`, `America/Sao_Paulo`; fuso por clínica em `tenants.timezone` | `config/app.php`, `app/Models/Tenant.php` | `9657955` (2019-04-03); `Tenant::agora()` desde `e3b2252` (2025-01-21) |

### Infraestrutura (serviços externos à aplicação)

| Serviço | Desenvolvimento (HEAD, `docker-compose.yml`) | Produção (só rastros, não há IaC no repo) | Histórico |
|---------|----------------------------------------------|-------------------------------------------|-----------|
| Banco relacional | `postgres:16.15-alpine` (bancos `horalis` e `horalis_test`) | AWS RDS, uma instância [rastro: postmortem 2022-04-12; slack/arquitetura 2021-06-07] | Postgres 11 (`c5c258b`) → 13 (`ea99585`) → 15 (`3962b4f`) → 16 (`c83bd4a`) |
| Fila / cache / sessão | `redis:7.2.16-alpine` | AWS ElastiCache [rastro: slack/arquitetura 2021-06-07] | Redis 5 (`e4cf1d5`, 2020-02-12) → 7 (`3962b4f`) |
| Object storage | `adobe/s3mock:4.7.0` (bucket `horalis-anexos`, porta 9090) | AWS S3 com bloqueio de acesso público e criptografia [rastro: slack/arquitetura 2021-08-10] | MinIO no compose (`72295a3`, 2021-08-10) → S3Mock (`23ac85a`, 2025-07-08) |
| Servidor web | `nginx:1.27.5-alpine` → PHP-FPM (`app:9000`) | Duas instâncias atrás de balanceador [rastro: postmortem; slack 2021-08-10/18] | VPS única até 2021-06 [rastro]; script de deploy removido em `cad4e26` |
| Worker de fila | serviço `worker`: `queue:work redis --queue=notificacoes,default --tries=3 --timeout=60` | Contêiner de worker [rastro: postmortem] | supervisor na VPS (`e4cf1d5`) → contêiner |
| Scheduler | serviço `scheduler`: `schedule:work` | idem | cron na VPS (`48fa4b5`, `scripts/crontab`) → contêiner (`d93c79b`, 2021-06-15) |
| E-mail | `MAIL_MAILER=log`; nenhum código de aplicação envia e-mail | sem rastro | SMTP da VPS (2019) → Mailhog em dev removido (`9ca4b39`, 2024-06-11) |
| SMS | Twilio REST (`api.twilio.com/2010-04-01`) | conta Twilio [rastro: slack 2020-03-11] | `8aad430` (2020-03-12) |
| WhatsApp | Meta WhatsApp Cloud API (`graph.facebook.com/v18.0`), template `lembrete_consulta` | [rastro: slack/geral 2023-09-12] | `174d1ba`/`16d93d2` (2023-09) |
| Erros | Sentry (DSN vazio em dev) | Sentry [rastro: postmortem] | `2bc64ae` (2019-09-10) |

### Ferramentas de desenvolvimento

| Ferramenta | Evidência | Histórico |
|------------|-----------|-----------|
| PHPUnit 10, Mockery, Faker, Collision, Ignition | `composer.json` (`require-dev`), `phpunit.xml` | testes usam o banco `horalis_test` desde `5bedfc9` (2025-10-14) |
| Laravel Pint (preset `laravel`) | `pint.json` | php-cs-fixer (`d747518`, 2019-04-25) → Pint (`d179407` + `97ab0bf`, 2023-01-10) |
| `composer.lock` versionado | `composer.lock` | passou a ser versionado no upgrade para Laravel 10 (`40d1dc9`) [rastro: slack/arquitetura 2023-07-05] |
| Docker Compose como ambiente local | `docker-compose.yml`, `docker/*` | entrypoint espera o banco e roda `migrate` + `db:seed` (`eff7ee9`, 2025-03-11); imagens com tag fixa (`989d7cc`, 2025-11-18) |

Não há pipeline de CI/CD no repositório. O postmortem cita "a pipeline" de deploy, mas a definição dela não está versionada.

---

## Notas de Contexto

**Arquivos de contexto analisados** (`--context-dir=contexto/`, mais os rastros fora dela citados pelo enunciado):

| Arquivo | Natureza | Período coberto |
|---------|----------|-----------------|
| `contexto/LEIA-ME.md` | Nota da tech lead sobre o material (incompleto, "fonte, não verdade absoluta") | 2026-10-02 |
| `contexto/atas/2019-04-02-kickoff-tecnico.md` | Ata do kickoff técnico (Google Docs) | 2019-04-02 |
| `contexto/atas/2022-05-20-reuniao-tenancy.md` | Ata da reunião sobre multi-tenancy (Notion) | 2022-05-20 |
| `contexto/emails/2022-05-03-dpo-criptografia.md` | E-mail da DPO sobre criptografia antes da unificação | 2022-05-03/04 |
| `contexto/slack/arquitetura.md` | Canal #arquitetura, histórico completo | 2019-05-14 a 2025-03-11 |
| `contexto/slack/geral.md` | Canal #geral, recorte de 2022 em diante | 2022-01-10 a 2025-07-22 |
| `docs/ARQUITETURA.md` | Documento de arquitetura do CTO | "julho de 2019" (`fd9a487`, `dd800dc`), nunca mais atualizado |
| `docs/postmortems/2022-04-12-deploy-travado.md` | Postmortem do deploy de 5h30 | 2022-04-14 (`a3612e0`) |

### Principais aprendizados

**Padrões arquiteturais mencionados nos rastros**
- Monólito Laravel com Blade, sem front-end separado; Node + SPA React descartado por falta de experiência e prazo de 3 meses [rastro: ata 2019-04-02]. Confirmado: `c5c258b`, `92b00f0`.
- Isolamento multi-tenant: schema por clínica (2019, por orientação jurídica/LGPD) [rastro: ata 2019-04-02; `docs/ARQUITETURA.md`] substituído por schema único com `tenant_id` + escopo global (2022, por causa do tempo de migration e do estado misto no deploy) [rastro: ata 2022-05-20; postmortem]. Confirmado: `7a4da6a`/`797ec44` e `396964c`/`e75b0d0`/`08fab1a`/`827b1b7`.
- Fila assíncrona com Redis e worker dedicado para os lembretes; driver `database` e SQS descartados [rastro: slack/arquitetura 2020-02-11/12]. Confirmado: `e4cf1d5`, `2fb26b9`, `d79772d`.
- Abstração `CanalLembrete` (Strategy) para trocar/combinar canais [rastro: slack/arquitetura 2020-03-10]. Confirmado: `850b301`; cadeia com fallback em `16d93d2`.
- API REST versionada na URL (`/api/v1`) e Sanctum em vez de JWT (`tymon/jwt-auth`) [rastro: slack/arquitetura 2021-02-17]. Confirmado: `4381c6b`, `e75f608`.
- Anexos em S3 com URL pré-assinada e sessão no Redis para permitir múltiplas instâncias [rastro: slack/arquitetura 2021-08-10]. Confirmado: `72295a3`, `1eec607`, `4e96d46`.
- Criptografia por campo (`cpf`, `notas_clinicas`) + hash com chave (HMAC-SHA256) para busca por CPF, como pré-condição da unificação [rastro: e-mail DPO 2022-05-03; ata 2022-05-20]. Confirmado: `1be1d22`, `98ff77d`, `1896d92`.
- WhatsApp Cloud API direto (sem BSP) como canal principal, com opt-in `aceita_whatsapp` e SMS de fallback [rastro: slack/geral 2023-09-12]. Confirmado: `174d1ba`, `e1dc55f`, `16d93d2`.

**Domínios de negócio identificados**
- Agenda (disponibilidade semanal, bloqueios, feriados, agendamentos com 5 status, lista de espera).
- Pacientes (cadastro, CPF, opt-in de WhatsApp, senha do app).
- Lembretes de consulta (redução de faltas: 22% em 2020-02 [rastro: slack/arquitetura 2020-03-10]; 18% → 11% no piloto de WhatsApp [rastro: slack/geral 2023-09-12]).
- Anexos clínicos (exames e documentos por agendamento).
- Relatórios (taxa de faltas por profissional).
- Clínicas como tenants (380 em 2022-04, 900 em 2025-02 [rastros]).

**Fronteiras de módulo documentadas vs. código**
- `docs/ARQUITETURA.md` descreve 5 blocos (banco/clínicas, agenda, lembretes, anexos, autenticação). Os 5 existem no código, mas quase todos mudaram de implementação (ver Discrepâncias).
- A ata de 2022 nomeia explicitamente `BelongsToTenant`, o middleware de identificação e os testes de isolamento: todos existem com esses nomes (`app/Tenancy/BelongsToTenant.php`, `app/Http/Middleware/IdentificarTenant.php`, `tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`).
- Nenhum rastro menciona `app/Agenda/Disponibilidade.php` (serviço extraído em `e3b2252`, 2025-01-21), eventos de domínio (`8aad4ed`, 2022-10-04), lista de espera (`7af58ab`, 2023-08-08) ou relatório de faltas (`da7e7f6`/`c9c0c54`, 2024-02).

**Tecnologias documentadas vs. descobertas**
- Documentadas e presentes: Laravel, Blade, Postgres, Redis, S3, Sanctum, Twilio, WhatsApp Cloud API, Sentry.
- Documentadas e ausentes no HEAD: `tenants:migrate`, `tenants:criar`, `DefinirSchemaTenant`, disco local `anexos`, sessão em arquivo, `lembretes:enviar`, envio por SMTP, Mailhog, MinIO, `scripts/deploy.sh`, Laravel Scout + Meilisearch (PoC revertida), GraphQL e microsserviço de agenda (planos que nunca existiram no código).
- Descobertas sem documentação: S3Mock no lugar do MinIO (`23ac85a`), predis como cliente Redis (`2fb26b9`), logs em `stderr` (`69b2887`), `TrustProxies = '*'` (`69b2887`), rota `/health` (`3f8c39d`), eventos/listeners de status, lock pessimista na marcação pela API (`7be0a67`).

### Discrepâncias e lacunas entre rastros e código

1. **`docs/ARQUITETURA.md` está desatualizado em quase tudo.** Escrito em 2019 e nunca revisado depois de `dd800dc` (2019-07-03). Descreve como vigentes: schema por clínica, `DefinirSchemaTenant`, `tenants:migrate`/`tenants:criar` (removidos em `827b1b7`, 2022-06-28); anexos em disco local (S3 desde 2021-08); sessão em arquivo (Redis desde `4e96d46`); VPS única com cron e `scripts/deploy.sh` (removido em `cad4e26`); lembrete síncrono por SMTP (fila desde 2020-02; e-mail removido em `5b4aca3`); Laravel 5.8; 3 status de agendamento (hoje 5, desde `fc66a73`). Os "Próximos passos" (app em React Native consumindo **GraphQL**; **microsserviço de agenda** em 2020) não se concretizaram: a API é REST (`/api/v1`) e a agenda virou um serviço interno do monólito (`app/Agenda/Disponibilidade.php`). O app é mencionado, mas a tecnologia dele não é verificável (o app não está no repositório).

2. **Motivo da unificação do banco — fontes divergem.** A ata de 2022-05-20 registra que a escolha foi pelo deploy (tempo de migration crescendo com o número de clínicas e estado misto) e que a economia de RDS "não foi motivo da escolha", com pedido explícito do Rafael para não vender a mudança como economia. No Slack #geral de 2023-10-17, Helena afirma que "a unificação do banco foi pra economizar no RDS" e Thiago concorda ("a conta caiu bastante"). A ata é contemporânea e escrita por participante; o Slack é posterior e de memória.

3. **Tenant nos jobs.** A ata de 2022-05-20 previa que "os jobs carregam o `tenant_id` no payload". No código, `827b1b7` removeu o `tenantId` do construtor de `EnviarLembreteAgendamento`; o job carrega só `agendamentoId` e o worker não ativa o `TenantContext` (o `TenantScope` só filtra quando o contexto está ativo). O isolamento nos jobs depende de o ID vir de uma consulta já filtrada (`EnfileirarLembretes` filtra explicitamente por `tenant_id`).

4. **Identificação do tenant na API mudou duas vezes.** Em 2021 a API usava o cabeçalho `X-Clinica` para ajustar o `search_path` [rastro: slack 2021-02-18; `e75f608`]. Na unificação, virou o middleware `IdentificarTenantPorCabecalho` (`827b1b7`), substituído 14 dias depois por identificação pelo dono do token (`9356b12`, 2022-07-12, "fix(api): tenant identificado pelo dono do token"). O porquê do `fix` não está em nenhum rastro; o login (`POST /api/v1/auth/token`) continua recebendo o slug `clinica` no corpo.

5. **Remoção do canal de e-mail dos lembretes sem rastro.** O e-mail era o canal do MVP [rastro: ata 2019-04-02]. Ele virou `EmailCanal` em 2020 (`850b301`), deixou de ser canal configurado quando a cadeia passou a ser `['whatsapp', 'sms']` (`16d93d2`, 2023-09-12) e foi apagado em `5b4aca3` (2023-12-05, "chore: remove canal de e-mail dos lembretes"). Em seguida o Mailhog saiu do compose (`9ca4b39`, 2024-06-11) e `MAIL_MAILER` virou `log`. Nenhuma ata ou mensagem explica a remoção.

6. **Storage local de dev trocado sem rastro do motivo.** O Slack de 2021-08-10 cita "minio no compose de dev". O MinIO ficou até `23ac85a` (2025-07-08), cujo título ("bucket criado na subida do s3 local") esconde a troca para `adobe/s3mock:4.7.0`. Sem rastro do porquê.

7. **Migração para a AWS sem discussão registrada.** O Slack de 2021-06-07 só anuncia que a migração da VPS para a AWS (RDS, ElastiCache, aplicação e worker) terminou. No código aparecem só efeitos colaterais: `69b2887` (2021-05-11, `TrustProxies='*'` e `LOG_CHANNEL=stderr`), `cad4e26` (2021-06-08, remove o deploy da VPS), `d93c79b` (2021-06-15, scheduler em contêiner). Em 2020-02-12 o Rafael disse que reveria SQS "se um dia a gente for pra lá"; a fila continuou em Redis/ElastiCache, sem rastro dessa reavaliação.

8. **Commits que antecedem a ata.** `c5c258b` (Postgres 11 no compose) e `92b00f0` ("vamos de blade puro") são de 2019-04-01, um dia antes da ata do kickoff (2019-04-02) que formaliza essas escolhas. É coerente com "o Rafael já deixou configurado" na ata.

9. **Ações do postmortem sem evidência no código.** Dos itens de 2022-04-14, só "registrar o tempo de cada schema no log" tem commit (`d2bbdab`, 2022-04-20). "Pausar o worker automaticamente durante deploys", "alerta no Sentry" e "janela de deploy" dependem da pipeline e de configurações que não estão versionadas.

10. **Sanctum sem expiração.** A coluna `expires_at` existe (`2023_07_11_140500_add_expires_at_to_personal_access_tokens_table.php`, vinda do upgrade `40d1dc9`), mas `config/sanctum.php` tem `'expiration' => null`. O argumento do rastro de 2021 ("revogar é apagar a linha") é coerente com tokens sem expiração; não há rastro de decisão sobre expiração.

11. **Papéis sem autorização.** `User` define `admin`, `recepcao` e `profissional` (e `docs/ARQUITETURA.md` cita os três), mas `AuthServiceProvider` não registra policies nem gates e nenhuma rota usa `can:`. Só existe o helper `ehAdmin()`.

12. **Sentry e Postgres sem discussão.** Sentry entra em `2bc64ae` (2019-09-10) e o Postgres aparece na ata só como "o Rafael já deixou configurado". Nenhum rastro explica a escolha nem as alternativas.

13. **PoC de busca rejeitada.** Laravel Scout + Meilisearch foi testado por duas semanas (`a08461f`, `0494bd3`, `8629f57`, 2023-05) e revertido (`c99efbb`, `307e564`, `a9de541`, 2023-06-06) pelo custo operacional frente ao ganho pequeno [rastro: slack/geral 2023-05-09 a 2023-06-07]. A busca atual é `ilike` por nome e hash por CPF.

---

## Módulos do Sistema

### Índice de Módulos

1. **TENANCY** – Multi-tenancy e isolamento por clínica: identificação do tenant, escopo global, coluna `tenant_id`.
2. **AUTH** – Autenticação: sessão do painel (equipe) e tokens Sanctum da API (paciente).
3. **PAINEL** – Painel web em Blade para recepção e profissionais.
4. **API** – API REST versionada `/api/v1` para o app do paciente.
5. **AGENDA** – Regras de agenda: disponibilidade, bloqueios, feriados, conflitos, status, lista de espera, relatório de faltas.
6. **LEMBRETES** – Enfileiramento e envio de lembretes multicanal (WhatsApp → SMS) via fila Redis.
7. **DADOS** – Camada de persistência: PostgreSQL, Eloquent, migrations, seeders e factories.
8. **PRIVACIDADE** – Proteção de dados sensíveis (LGPD): criptografia por campo, hash de CPF, validação de CPF.
9. **ANEXOS** – Armazenamento de arquivos clínicos em S3 com URL pré-assinada.
10. **INFRA** – Contêineres, servidor web, worker, scheduler, Redis, configuração por ambiente e observabilidade.
11. **QUALIDADE** – Suíte de testes, banco de testes e padronização de código.

---

### TENANCY: Multi-tenancy e Isolamento por Clínica

**Propósito**: garantir que nenhuma clínica enxergue dados de outra. Hoje: schema único no Postgres, coluna `tenant_id` em todas as tabelas da clínica, escopo global do Eloquent filtrando pelo tenant da requisição.

**Localização**: `app/Tenancy/*`, `app/Http/Middleware/IdentificarTenant.php`, `app/Models/Tenant.php`, `app/Http/Controllers/Controller.php` (método `tenant()`), `app/Providers/AppServiceProvider.php` (singleton `TenantContext`), migrations de tenancy.

**Componentes principais**:
- `TenantContext` — guarda o tenant da requisição (singleton no container).
- `TenantScope` — escopo global que adiciona `where tenant_id = ?` quando o contexto está ativo.
- `BelongsToTenant` — trait que registra o escopo e preenche `tenant_id` no `creating`.
- `IdentificarTenant` — middleware (alias `tenant`) que lê `tenant_id` do usuário autenticado (`User` no painel, `Paciente` na API) e ativa o contexto.
- `Tenant` — clínica (`nome`, `slug`, `timezone`) com `agora()` no fuso da clínica.

**Tecnologias**: Eloquent global scopes, container de serviços do Laravel, PostgreSQL (FK `tenant_id` → `tenants`).

**Dependências**:
- Internas: AUTH (precisa do usuário autenticado), DADOS (todos os models de clínica usam a trait), API e PAINEL (grupos de rota com `tenant`).
- Externas: nenhuma.

**Padrões**: discriminador por coluna em schema compartilhado (shared database, shared schema); contexto por requisição; escopo global com preenchimento automático; validações `Rule::exists(...)->where('tenant_id', ...)` nos controllers.

**Arquivos-chave**:
- `app/Tenancy/BelongsToTenant.php`, `app/Tenancy/TenantScope.php`, `app/Tenancy/TenantContext.php`
- `app/Http/Middleware/IdentificarTenant.php`, `app/Http/Kernel.php` (alias `tenant`)
- `database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`
- `database/migrations/2022_06_28_113000_remove_schema_from_tenants_table.php`
- `tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`, `tests/Feature/Tenancy/IdentificarTenantTest.php`

**Linha do tempo (git)**:
- Era 1, schema por clínica: `3b304c1` (2019-05-06, "wip tenancy", `GerenciadorSchemas`), `7a4da6a` (2019-05-08, `search_path` no middleware `DefinirSchemaTenant`), `797ec44` (2019-05-10, `tenants:migrate`), `47031f4` (2019-05-17, `tenants:criar`), `6d40f5d` (2019-11-05, progresso), `827eee1` (2020-12-02, segue se um schema falhar), `d2bbdab` (2022-04-20, tempo por schema no log).
- Gatilho: incidente de 2022-04-12 (`a3612e0`, postmortem).
- Era 2, schema único: `396964c` (2022-06-07, escopo global), `e75b0d0` (2022-06-08, `IdentificarTenant`), `08fab1a` (2022-06-09, migrations movidas de `database/migrations/tenant/` para a raiz + `tenant_id`), `f60eb60` (2022-06-14, `UnificarSchemas`), `f61f605` (2022-06-21, testes de isolamento), `827b1b7` (2022-06-28, remove schema por clínica), `9356b12` (2022-07-12, tenant pelo dono do token na API), `d7a7363` (2022-08-09, remove comandos de migração já executados), `e5cb391` (2024-09-10, testes do middleware).

**Rastros relacionados**: ata 2019-04-02 (seção 3), `docs/ARQUITETURA.md` ("Banco de dados e clínicas"), postmortem 2022-04-12, e-mail DPO 2022-05-03, ata 2022-05-20, slack/arquitetura 2019-05-14 e 2022-04-12 a 2022-06-27, slack/geral 2023-10-17.

**Escopo**: Médio — 3 arquivos em `app/Tenancy` + middleware + model + 2 migrations + 2 testes dedicados (~10 arquivos), mas atravessa todos os models de clínica.

---

### AUTH: Autenticação

**Propósito**: autenticar a equipe da clínica no painel (sessão) e o paciente no app (token Sanctum).

**Localização**: `app/Http/Controllers/Auth/LoginController.php`, `app/Http/Controllers/Api/V1/AuthController.php`, `app/Models/User.php`, `app/Models/Paciente.php`, `config/auth.php`, `config/sanctum.php`, `config/session.php`, `app/Http/Middleware/{Authenticate,RedirectIfAuthenticated}.php`, `app/Providers/{AuthServiceProvider,RouteServiceProvider}.php`.

**Componentes principais**:
- Painel: guard `web` (driver `session`, provider Eloquent `User`), `LoginController` com `Auth::attempt`, regeneração de sessão, "lembrar".
- Papéis: `admin`, `recepcao`, `profissional` (constantes em `User`; sem policies/gates).
- API: `POST /api/v1/auth/token` recebe `email`, `senha`, `clinica` (slug) e `dispositivo`; ativa o tenant pelo slug, valida a senha (`Hash::check`) e emite `createToken($dispositivo)`; rotas protegidas por `auth:sanctum` + `tenant`.
- Rate limit da API: 60 req/min por usuário ou IP (`RouteServiceProvider`).

**Tecnologias**: Laravel Auth, Laravel Sanctum 3.3 (`personal_access_tokens`, `expiration => null`), sessão em Redis, hash `bcrypt` (cast `hashed`).

**Dependências**:
- Internas: TENANCY (login do paciente ativa o tenant pelo slug; demais rotas dependem do usuário autenticado), DADOS.
- Externas: Redis (sessões).

**Padrões**: sessão stateful para o painel; token opaco por dispositivo, revogável por exclusão da linha, para a API; `Paciente` estende `Authenticatable` com coluna `senha` (`getAuthPassword`).

**Arquivos-chave**:
- `app/Http/Controllers/Api/V1/AuthController.php`
- `app/Models/Paciente.php` (`HasApiTokens`, `senha`)
- `config/sanctum.php`, `config/session.php` (`driver` redis)
- `database/migrations/2019_12_14_000001_create_personal_access_tokens_table.php`
- `database/migrations/2021_03_04_111500_add_senha_to_pacientes_table.php`
- `tests/Feature/Api/AuthTokenTest.php`, `tests/Feature/Painel/LoginTest.php`

**Linha do tempo (git)**: `4cef92a` (2019-04-08, login do painel), `4381c6b` (2021-03-02, Sanctum), `e75f608` (2021-03-04, login do paciente por token), `7e10085` (2021-04-20, senha do app na ficha), `4e96d46` (2021-08-17, sessões no Redis), `9356b12` (2022-07-12, tenant pelo dono do token), `40d1dc9` (2023-07-11, coluna `expires_at`).

**Rastros relacionados**: slack/arquitetura 2021-02-17/18 (Sanctum vs. JWT `tymon/jwt-auth`; "um token por dispositivo"), 2021-08-10 (sessão no Redis), `docs/ARQUITETURA.md` ("Autenticação", sessão em arquivo, desatualizado).

**Escopo**: Pequeno/Médio — ~10 arquivos.

---

### PAINEL: Painel Web (Blade)

**Propósito**: interface da recepção e dos profissionais: agenda do dia, novo agendamento, mudança de status, anexos, pacientes (lista, busca por nome e CPF, ficha, cadastro), profissionais e lista de espera.

**Localização**: `app/Http/Controllers/*.php` (exceto `Api/`), `resources/views/**`, `public/css/painel.css`, `routes/web.php`.

**Componentes principais**:
- Controllers: `AgendaController`, `AgendamentoController`, `AnexoController`, `PacienteController`, `ProfissionalController`, `ListaEsperaController`, `Auth/LoginController`.
- Views: `layouts/painel`, `agenda/index`, `agendamentos/create`, `auth/login`, `lista-espera/index`, `pacientes/index`, `pacientes/show`, `profissionais/index`.
- Rotas no grupo `['auth', 'tenant']`; `/health` público; `/` redireciona para `/agenda`.

**Tecnologias**: Blade, CSS estático, middleware `web` (sessão, CSRF, cookies criptografados).

**Dependências**:
- Internas: TENANCY, AUTH, AGENDA (`Disponibilidade`), PRIVACIDADE (`HashCpf`, `Rules\Cpf`), ANEXOS (`ArmazenamentoAnexos`), DADOS.
- Externas: nenhuma direta.

**Padrões**: MVC renderizado no servidor; Post/Redirect/Get com flash (`sucesso`, `aviso`); validação inline com `$request->validate` (sem Form Requests); sem JavaScript de build.

**Arquivos-chave**:
- `routes/web.php`
- `app/Http/Controllers/AgendamentoController.php`, `app/Http/Controllers/PacienteController.php`
- `resources/views/layouts/painel.blade.php`
- `public/css/painel.css`

**Linha do tempo (git)**: `92b00f0` (2019-04-01, remove frontend do skeleton), `5a498bb` (2019-04-04, layout base), `0c9512e` (2019-04-23, agenda + criar agendamento); evolução de UI contínua até `034da54` (2025-08-12). 35 commits em `resources/views`.

**Rastros relacionados**: ata 2019-04-02 (seção 2: Blade, sem front separado, Node + React descartado), `docs/ARQUITETURA.md` ("Visão geral").

**Escopo**: Médio — 7 controllers + 8 views + 1 CSS + rotas (~17 arquivos).

---

### API: API REST do App do Paciente

**Propósito**: permitir ao app do paciente consultar horários livres, marcar, reagendar, listar e cancelar agendamentos. O app não está no repositório.

**Localização**: `routes/api.php`, `app/Http/Controllers/Api/V1/*`, `app/Http/Resources/AgendamentoResource.php`.

**Componentes principais**:
- `POST /api/v1/auth/token` — `AuthController`.
- `GET /api/v1/horarios` — `HorarioController` (usa `Disponibilidade::horariosLivres`, rejeita data passada).
- `GET|POST /api/v1/agendamentos`, `DELETE /api/v1/agendamentos/{id}` — `Api\V1\AgendamentoController` (paginação de 20; `reagendar_de`; 409 quando o horário acabou de ser ocupado; 422 fora da agenda).
- `AgendamentoResource` — contrato JSON (profissional e serviço aninhados).

**Tecnologias**: Laravel routing com prefixo `api`, API Resources, Sanctum, throttle `api`.

**Dependências**:
- Internas: AUTH, TENANCY, AGENDA, DADOS.
- Externas: app mobile (cliente).

**Padrões**: REST com versão no caminho (`/api/v1`); compatibilidade retroativa (o app 3.0 continua na v1 [rastro: slack 2023-08-01]); transação com `lockForUpdate` na linha do profissional para evitar marcação dupla (`7be0a67`); escopo por dono (`$request->user()->agendamentos()`), retornando 404 para recurso de outro paciente (`c982411`).

**Arquivos-chave**:
- `routes/api.php`
- `app/Http/Controllers/Api/V1/AgendamentoController.php`
- `app/Http/Resources/AgendamentoResource.php`
- `tests/Feature/Api/AgendamentosTest.php`, `tests/Feature/Api/HorariosTest.php`

**Linha do tempo (git)**: `4381c6b`..`4f09b9c` (2021-03-02 a 2021-03-23, v1 inicial), `7be0a67` (2021-04-06, 409 + lock), `1cd87ff` (2021-07-13, paginação), `5da94bb` (2021-10-05, profissional e serviço no recurso), `a00525b` (2022-03-15, fuso da clínica), `9356b12` (2022-07-12), `0ff7246`/`70931e1` (2022-11/2023-02, correções de horários livres), `09c6423` (2024-01-16, reagendamento), `c982411` (2024-10-08), `8cd4f7d` (2025-02-18, usa o serviço de disponibilidade), `9b91cf8` (2025-06-10). 18 commits.

**Rastros relacionados**: slack/arquitetura 2021-02-17 a 2021-03-24 (REST, versão na URL vs. cabeçalho, Sanctum), 2023-07-05 e 2023-08-01 (contrato sem quebra), `docs/ARQUITETURA.md` ("Próximos passos": GraphQL, não adotado).

**Escopo**: Pequeno — 5 arquivos de código + 3 testes.

---

### AGENDA: Regras de Agenda

**Propósito**: calcular horários livres, impedir conflitos, respeitar bloqueios e feriados, controlar o ciclo de status do agendamento, alimentar a lista de espera e gerar relatório de faltas.

**Localização**: `app/Agenda/Disponibilidade.php`, `config/feriados.php`, `app/Models/{Agendamento,Disponibilidade,Bloqueio,Profissional,Servico,ListaEspera}.php`, `app/Events/AgendamentoStatusAlterado.php`, `app/Listeners/*`, `app/Console/Commands/RelatorioFaltas.php`, `app/Providers/EventServiceProvider.php`.

**Componentes principais**:
- `Disponibilidade` (serviço): `horariosLivres`, `conflita`, `diaBloqueado`.
- `Agendamento`: status `agendado`, `confirmado`, `cancelado`, `faltou`, `realizado`; `alterarStatus()` dispara `AgendamentoStatusAlterado`; `notas_clinicas` criptografada.
- Listeners síncronos: `RegistrarMudancaDeStatus` (log estruturado) e `AvisarListaEspera` (marca `avisado_em` e registra em log; não envia mensagem ao paciente).
- `relatorios:faltas {clinica} --mes=` (comando).
- Feriados: lista fixa em configuração (`fixos` + `moveis`, estes só até 2020).

**Tecnologias**: Carbon/CarbonImmutable, eventos do Laravel (registro explícito, `shouldDiscoverEvents = false`).

**Dependências**:
- Internas: DADOS, TENANCY (`Tenant::agora()`), consumido por PAINEL, API e LEMBRETES.
- Externas: nenhuma.

**Padrões**: serviço de domínio extraído dos controllers (`e3b2252`); evento de domínio com listeners síncronos; constantes de status; checagem de sobreposição por intervalo (`inicio < fim' AND fim > inicio'`).

**Arquivos-chave**:
- `app/Agenda/Disponibilidade.php`
- `app/Models/Agendamento.php`
- `app/Events/AgendamentoStatusAlterado.php`, `app/Listeners/AvisarListaEspera.php`
- `config/feriados.php`
- `tests/Feature/Agenda/DisponibilidadeTest.php`, `tests/Feature/RelatorioFaltasTest.php`

**Linha do tempo (git)**: `97b8ad5` (2019-04-12, disponibilidade), `0c9512e` (2019-04-23), `594b7f2` (2019-05-28, bloqueios), `20ed8e7` (2019-10-16, feriados), `9a30a65` (2020-01-15, feriados de 2020), `8b34128` (2020-05-20, bloqueio de vários dias), `fc66a73` (2020-10-07, status faltou e realizado), `8aad4ed`/`9c5c3ab` (2022-10, evento + listener), `7af58ab`/`9a2bd0e`/`3f24942` (2023-08 a 2023-11, lista de espera), `da7e7f6`/`c9c0c54` (2024-02, relatório de faltas), `e3b2252`/`a09664a` (2025-01, serviço de disponibilidade).

**Rastros relacionados**: ata 2019-04-02 (escopo do MVP), `docs/ARQUITETURA.md` ("Agenda"; "microsserviço de agenda em 2020", não realizado), slack/arquitetura 2020-10-05 (PR dos status faltou/realizado). Lista de espera, eventos e extração do serviço: sem rastro.

**Escopo**: Médio — ~14 arquivos.

---

### LEMBRETES: Lembretes Multicanal

**Propósito**: avisar o paciente da consulta com até 24 h de antecedência, para reduzir faltas.

**Localização**: `app/Console/Commands/EnfileirarLembretes.php`, `app/Console/Kernel.php`, `app/Jobs/EnviarLembreteAgendamento.php`, `app/Lembretes/**`, `config/lembretes.php`, `app/Providers/AppServiceProvider.php` (binding de `CanalLembrete`).

**Componentes principais**:
- `lembretes:enfileirar` — agendado a cada 10 min com `withoutOverlapping()`; percorre os tenants, calcula a janela no fuso de cada clínica (`Tenant::agora()`), seleciona agendamentos `agendado`/`confirmado` sem `lembrete_enviado_em` e despacha um job por agendamento, protegido por `Cache::add("lembretes:enfileirado:{id}", ..., 1h)`.
- `EnviarLembreteAgendamento` — fila `notificacoes`; `$tries = 3`, `$timeout = 30`, `$backoff = [30, 120, 300]`; idempotente por `lembrete_enviado_em`.
- `CanalLembrete` (interface: `nome`, `aceita`, `enviar`), `CanalComFallback` (tenta em ordem, cai para o próximo em exceção, lança `FalhaNoEnvioDoLembrete` se todos falharem), `FabricaDeCanais` (monta a cadeia a partir de `config('lembretes.canais')` = `['whatsapp', 'sms']`), `LogCanal` (decorator para driver `log` em dev/teste).
- Canais: `WhatsAppCloud` (exige `aceita_whatsapp` + telefone; template aprovado), `SmsTwilio` (exige telefone). `Telefone::e164` normaliza o número.

**Tecnologias**: Laravel Scheduler, Queue (Redis), Cache (Redis), HTTP client (Guzzle), Twilio REST API, Meta WhatsApp Cloud API.

**Dependências**:
- Internas: DADOS (`Agendamento`, `Paciente`, `Tenant`), AGENDA (status), INFRA (worker, scheduler, Redis).
- Externas: Twilio, Meta Graph API.

**Padrões**: Strategy (canais), Chain of Responsibility/fallback, Factory, Decorator (`LogCanal`), produtor/consumidor com fila dedicada, idempotência dupla (lock em cache + marca no banco), retry com backoff, configuração por ambiente (`LEMBRETES_*_DRIVER`).

**Arquivos-chave**:
- `app/Lembretes/CanalLembrete.php`, `app/Lembretes/CanalComFallback.php`, `app/Lembretes/FabricaDeCanais.php`
- `app/Lembretes/Canais/WhatsAppCloud.php`, `app/Lembretes/Canais/SmsTwilio.php`, `app/Lembretes/Canais/LogCanal.php`
- `app/Jobs/EnviarLembreteAgendamento.php`, `app/Console/Commands/EnfileirarLembretes.php`
- `config/lembretes.php`
- `tests/Unit/CanalComFallbackTest.php`, `tests/Feature/Lembretes/*`

**Linha do tempo (git)**:
- E-mail síncrono via cron: `2187466` (2019-06-04, `lembretes:enviar`), `4115d91`, `136dc02`.
- Fila Redis: `e4cf1d5` (2020-02-12), `2fb26b9` (2020-02-13, job), `d79772d` (2020-02-17, `lembretes:enfileirar` + `withoutOverlapping`), `6252025` (failed jobs), `8142e75` (2020-02-27, lock no cache).
- Canais: `850b301` (2020-03-10, interface + `EmailCanal`), `8aad430` (2020-03-12, Twilio), `ecca671` (2020-03-16, canal no `.env`), `8e6ba6a` (2020-07-08, `LogCanal`), `13eb367` (2020-09-09, telefone sem DDD), `174d1ba` (2023-09-05, WhatsApp), `e1dc55f` (2023-09-06, opt-in), `16d93d2` (2023-09-12, cadeia WhatsApp → SMS), `0e38e8f` (testes), `5b4aca3` (2023-12-05, remove `EmailCanal`).
- Operação: `81c9949` (2022-11-08, hotfix de fuso), `83763e2` (2024-03-12, timeout/tries/backoff), `c068e49` (2025-04-15, lembrete também para `confirmado`).

**Rastros relacionados**: ata 2019-04-02, `docs/ARQUITETURA.md` ("Lembretes", desatualizado), slack/arquitetura 2019-06-03, 2020-02-11/12 (fila; `database`, SQS e Redis comparados), 2020-03-10 (SMS, interface `CanalLembrete`, canal único no `.env`), 2024-03-12 (timeouts), slack/geral 2022-11-08 (bug de fuso), 2023-09-12 (WhatsApp, BSP descartado, números do piloto), postmortem 2022-04-12 (jobs falhando com estado misto).

**Escopo**: Médio — 12 arquivos de código + 1 config + 4 testes.

---

### DADOS: Camada de Persistência

**Propósito**: modelo relacional e acesso a dados de todas as clínicas.

**Localização**: `app/Models/*`, `database/migrations/*` (26), `database/seeders/*` (3), `database/factories/*` (2), `config/database.php`.

**Componentes principais**:
- Tabelas: `tenants`, `users`, `password_resets`, `profissionais`, `servicos`, `disponibilidades`, `pacientes`, `agendamentos`, `bloqueios`, `anexos`, `lista_espera`, `personal_access_tokens`, `failed_jobs`.
- Seeders idempotentes (não rodam se já houver clínica): `ClinicaBemEstarSeeder`, `FisioMovimentoSeeder`, com datas relativas ao dia (`d6c4aec`).
- Datas/horas gravadas no horário local da clínica, sem fuso; a comparação usa o "agora" calculado em PHP no fuso do tenant (`81c9949`, `Tenant::agora()`).

**Tecnologias**: PostgreSQL 16 (`pgsql`, `search_path = public`), Eloquent, migrations do Laravel; `DB::raw` só em agregações do relatório.

**Dependências**:
- Internas: base para todos os módulos; TENANCY injeta o filtro.
- Externas: PostgreSQL (RDS em produção [rastro]).

**Padrões**: Active Record; migrations versionadas em uma única pasta (desde `08fab1a`; antes havia `database/migrations/tenant/` aplicada por schema); casts para tipos e criptografia; FKs com `onDelete('cascade')` em `anexos`.

**Arquivos-chave**:
- `config/database.php`
- `database/migrations/2019_05_06_140000_create_tenants_table.php`
- `database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`
- `database/seeders/DatabaseSeeder.php`
- `app/Models/Agendamento.php`, `app/Models/Paciente.php`

**Linha do tempo (git)**: Postgres configurado no primeiro commit (`c5c258b`, `postgres:11`); migrations da clínica separadas para `tenant/` em `7a4da6a` (2019-05-08) e devolvidas à raiz em `08fab1a` (2022-06-09); versões do Postgres em `ea99585`, `3962b4f`, `c83bd4a`.

**Rastros relacionados**: ata 2019-04-02 ("Banco: Postgres (o Rafael já deixou configurado)"; sem alternativas registradas), ata 2022-05-20 (opções de modelagem multi-tenant), slack/geral 2022-11-08 (horário gravado em Brasília, comparação em UTC).

**Escopo**: Grande em contagem (~41 arquivos), mas majoritariamente declarativo.

---

### PRIVACIDADE: Proteção de Dados Sensíveis (LGPD)

**Propósito**: reduzir a exposição de dados sensíveis depois da unificação do banco: CPF e notas clínicas cifrados pela aplicação, busca por CPF via hash com chave.

**Localização**: `app/Criptografia/HashCpf.php`, `app/Rules/Cpf.php`, `app/Console/Commands/CriptografarDadosPacientes.php`, casts em `app/Models/Paciente.php` e `app/Models/Agendamento.php`, `config/app.php` (`cpf_hash_key`), migrations `2022_05_10_*` e `2022_05_12_*`.

**Componentes principais**:
- Cast `encrypted` (chave `APP_KEY`) em `pacientes.cpf` e `agendamentos.notas_clinicas`.
- `HashCpf::gerar` — HMAC-SHA256 dos dígitos com `CPF_HASH_KEY` (chave separada); gravado em `cpf_hash` (índice) no `saving` do `Paciente`.
- Busca e unicidade de CPF por `cpf_hash` (`PacienteController::busca` e `store`).
- `pacientes:criptografar` — conversão idempotente dos dados antigos.
- `Rules\Cpf` — validação dos dígitos verificadores (`3c1ddda`, 2022-02-15).
- `cpf`, `cpf_hash` e `senha` em `$hidden` do `Paciente`.

**Tecnologias**: Laravel Encrypter (AES-256-CBC padrão do framework), `hash_hmac('sha256')`.

**Dependências**:
- Internas: DADOS, PAINEL (busca/cadastro), TENANCY (pré-condição da unificação).
- Externas: nenhuma.

**Padrões**: criptografia por campo na aplicação; blind index (hash com chave) para busca por igualdade; chaves fora do banco (variáveis de ambiente).

**Arquivos-chave**:
- `app/Criptografia/HashCpf.php`
- `app/Models/Paciente.php`
- `app/Console/Commands/CriptografarDadosPacientes.php`
- `database/migrations/2022_05_12_110000_add_cpf_hash_to_pacientes_table.php`
- `tests/Feature/CriptografiaTest.php`, `tests/Unit/HashCpfTest.php`

**Linha do tempo (git)**: `1be1d22` (2022-05-10, casts), `98ff77d` (2022-05-12, hash e busca), `1896d92` (2022-05-17, comando de conversão), `0b019de` (2022-05-24, testes); o comando foi reescrito para o schema único em `827b1b7`.

**Rastros relacionados**: e-mail DPO 2022-05-03 (4 orientações: criptografia por campo, disco cifrado não basta, hash com chave para busca, unificar só depois) e resposta de 2022-05-04; ata 2022-05-20 ("Condição para a migração"); ata 2019-04-02 (LGPD como motivo do schema por clínica).

**Escopo**: Pequeno — ~8 arquivos.

---

### ANEXOS: Armazenamento de Arquivos Clínicos

**Propósito**: guardar exames e documentos por agendamento e servir o download sem expor o arquivo publicamente, funcionando com várias instâncias da aplicação.

**Localização**: `app/Anexos/ArmazenamentoAnexos.php`, `app/Http/Controllers/AnexoController.php`, `app/Models/Anexo.php`, `config/filesystems.php` (disco `s3`, `endpoint_publico`), serviço `s3` no `docker-compose.yml`.

**Componentes principais**:
- `guardar()` — grava em `tenants/{tenant_id}/agendamentos/{agendamento_id}/{uuid}.{ext}` com `ContentType`.
- `urlTemporaria()` — URL pré-assinada válida por 10 min; usa `AWS_PUBLIC_ENDPOINT` quando o endpoint interno não é acessível pelo navegador (dev).
- Upload: até 10 MB, `pdf, jpg, jpeg, png, txt`; nginx/PHP aceitam até 20 MB.

**Tecnologias**: Flysystem S3 v3, AWS S3 (produção [rastro]), S3Mock (dev).

**Dependências**:
- Internas: TENANCY (prefixo e escopo), DADOS, PAINEL.
- Externas: S3.

**Padrões**: object storage externo + URL pré-assinada de curta duração; chave de objeto particionada por tenant.

**Arquivos-chave**:
- `app/Anexos/ArmazenamentoAnexos.php`
- `config/filesystems.php`
- `tests/Feature/Painel/AnexoTest.php`

**Linha do tempo (git)**: `33e9bfb` (2019-06-07, disco local `anexos`), `72295a3` (2021-08-10, disco s3 + MinIO), `1eec607` (2021-08-11, URL temporária), `220dd2e` (2021-08-12, `anexos:migrar-para-s3`), `6ac7756` (2021-08-24, content-type), `d7a7363` (2022-08-09, remove o comando e o disco local), `d83fcc2` (2022-09-15, Flysystem 3), `23ac85a` (2025-07-08, S3Mock).

**Rastros relacionados**: slack/arquitetura 2021-08-10 a 2021-08-19 (incidente com segunda instância: 404 em anexo e logout; decisão de S3 + `temporaryUrl` + sessão no Redis; ~41 mil arquivos migrados), `docs/ARQUITETURA.md` ("Anexos", desatualizado).

**Escopo**: Pequeno — ~4 arquivos.

---

### INFRA: Infraestrutura, Execução e Observabilidade

**Propósito**: empacotar e executar a aplicação (web, worker, scheduler) e seus serviços de apoio; configuração por ambiente; captura de erros e logs.

**Localização**: `docker-compose.yml`, `docker/Dockerfile`, `docker/entrypoint.sh`, `docker/aguardar-banco.php`, `docker/nginx/default.conf`, `docker/php/horalis.ini`, `docker/postgres/criar-banco-testes.sql`, `.env.example`, `app/Console/Kernel.php`, `app/Exceptions/Handler.php`, `config/{queue,cache,session,logging,sentry}.php`, `app/Http/Middleware/TrustProxies.php`, rota `/health`.

**Componentes principais**:
- Serviços do compose: `nginx`, `app` (PHP-FPM, healthcheck por arquivo `/tmp/horalis-pronto`), `worker`, `scheduler`, `postgres`, `redis`, `s3`. `app`, `worker` e `scheduler` usam a mesma imagem (`horalis-app:dev`).
- Entrypoint: espera o Postgres, roda `migrate --force` e `db:seed --force` na subida.
- Fila: conexão `redis`, `retry_after = 90`, worker `--tries=3 --timeout=60`, filas `notificacoes,default`, `failed_jobs` no Postgres.
- Observabilidade: Sentry via `Integration::captureUnhandledException`; `LOG_CHANNEL=stderr`; logs estruturados de status e de falha de canal; `/health` retorna `{"status":"ok"}`.
- Proxy: `TrustProxies` com `$proxies = '*'` (atrás de balanceador).

**Tecnologias**: Docker, Docker Compose, nginx 1.27.5, PHP-FPM 8.2, Redis 7.2, PostgreSQL 16, S3Mock 4.7.0, Sentry.

**Dependências**:
- Internas: todos os módulos rodam sobre ela.
- Externas: AWS (RDS, ElastiCache, S3, balanceador) em produção [rastro]; Sentry.

**Padrões**: processos separados por papel (web/worker/scheduler) a partir de uma imagem única; configuração por variáveis de ambiente (12-factor); logs em stream; app stateless (sessão e arquivos fora do disco local) para escalar horizontalmente.

**Arquivos-chave**:
- `docker-compose.yml`, `docker/Dockerfile`, `docker/entrypoint.sh`
- `.env.example`
- `app/Console/Kernel.php`
- `app/Exceptions/Handler.php`, `config/sentry.php`
- `config/queue.php`

**Linha do tempo (git)**: VPS + script (`48fa4b5`, 2019-06-25, `scripts/deploy.sh` e `scripts/crontab`); Sentry (`2bc64ae`, 2019-09-10); Redis + worker + supervisor (`e4cf1d5`, 2020-02-12); preparação para balanceador (`69b2887`, 2021-05-11); remoção do deploy da VPS (`cad4e26`, 2021-06-08); scheduler em contêiner (`d93c79b`, 2021-06-15); `/health` (`3f8c39d`, 2021-06-22); sessão no Redis (`4e96d46`); timeouts (`83763e2`, 2024-03-12); Mailhog removido (`9ca4b39`, 2024-06-11); `sentry-laravel 4` (`4e03756`); gzip (`239b90b`); entrypoint (`eff7ee9`, 2025-03-11); S3Mock (`23ac85a`); tags fixas (`989d7cc`, 2025-11-18).

**Rastros relacionados**: ata 2019-04-02 (VPS, SMTP do provedor, cron, GitHub com `main` protegida), slack/arquitetura 2020-02-17 (worker com supervisor), 2021-06-07 (migração para AWS concluída), 2021-08-10 (segunda instância), 2024-03-12 (timeouts), 2025-03-11 (compose espera o Postgres), postmortem 2022-04-12 (contexto de infraestrutura: RDS, 2 instâncias, worker, ElastiCache, Sentry, pipeline).

**Escopo**: Médio — ~15 arquivos.

---

### QUALIDADE: Testes e Padronização

**Propósito**: verificar regras de negócio, isolamento entre clínicas, criptografia, lembretes e API; manter estilo de código uniforme.

**Localização**: `tests/**` (22 arquivos), `phpunit.xml`, `pint.json`, `docker/postgres/criar-banco-testes.sql`.

**Componentes principais**:
- `tests/CriaClinica.php` — trait de fixtures (clínica, usuário, paciente, profissional, serviço, agendamento).
- Suítes: `Unit` (fallback de canais, hash de CPF, telefone) e `Feature` (Agenda, Api, Lembretes, Painel, Tenancy, Criptografia, Health, Relatório).
- Ambiente de teste: banco `horalis_test`, `QUEUE_CONNECTION=sync`, cache/sessão `array`, canais em driver `log`, Sentry desligado.
- Pint com preset `laravel`.

**Tecnologias**: PHPUnit 10, `RefreshDatabase`, `Queue::fake`/relógio fixo (testes de fuso), Laravel Pint.

**Dependências**:
- Internas: todos os módulos.
- Externas: PostgreSQL de teste.

**Padrões**: testes de isolamento entre tenants como rede de segurança do escopo global (exigência da DPO e da ata de 2022); testes com relógio fixo e fuso de São Paulo após o hotfix de 2022-11-08.

**Arquivos-chave**:
- `tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`
- `tests/Feature/Lembretes/EnfileirarLembretesTest.php`
- `tests/CriaClinica.php`
- `phpunit.xml`, `pint.json`

**Linha do tempo (git)**: `04b0814` (2019-05-22, primeiros testes), `d747518` (2019-04-25, php-cs-fixer), `f61f605` (2022-06-21, testes de isolamento), `d179407`/`97ab0bf` (2023-01-10, Pint + reformatação de ~120 arquivos), `5bedfc9` (2025-10-14, banco `horalis_test`).

**Rastros relacionados**: e-mail DPO 2022-05-03 ("manter testes automatizados que garantam que uma clínica não enxerga dados de outra"), ata 2022-05-20 (testes de isolamento como mitigação), slack/geral 2023-01-10 (troca para Pint; `--ignore-rev` no blame).

**Escopo**: Médio — ~25 arquivos.

---

## Preocupações Transversais

### Infraestrutura
- **Produção (só por rastros):** AWS desde 2021-06 — RDS (uma instância), ElastiCache, S3, duas instâncias da aplicação atrás de balanceador, contêiner de worker; antes, VPS única (2019-2021). Não há Terraform/CloudFormation nem pipeline versionados.
- **Desenvolvimento:** `docker compose up -d --build` sobe 7 serviços; migrations e seed automáticos (`eff7ee9`); imagens com tag fixa (`989d7cc`).
- **Processos:** web (nginx + PHP-FPM), worker (`queue:work`), scheduler (`schedule:work`), todos com a mesma imagem.
- **Deploy:** histórico de `scripts/deploy.sh` (2019-2021: `down`, `git pull`, `migrate`, `tenants:migrate`, `queue:restart`, `up`) e, depois, uma "pipeline" citada no postmortem e não versionada. Práticas de processo nos rastros (sem deploy na sexta, congelamento de fim de ano, deploy de migration pesada depois das 20h).

### Autenticação e Autorização
- Duas populações de usuários em tabelas distintas: equipe (`users`, sessão) e pacientes (`pacientes`, Sanctum).
- Autorização limitada a: autenticado + tenant ativo (+ dono do recurso na API). Papéis existem sem enforcement.
- Tokens Sanctum sem expiração (`expiration => null`); revogação por exclusão.

### Camada de Dados
- PostgreSQL único, schema único `public`, discriminador `tenant_id` + escopo global (desde 2022-06).
- Criptografia por campo em `cpf` e `notas_clinicas`; blind index `cpf_hash`.
- Horários gravados sem fuso, no horário local da clínica; `tenants.timezone` com default `America/Sao_Paulo` desde 2019.
- Redis como cache (locks de lembrete), sessão e fila.

### Camada de API
- Duas superfícies: HTML (Blade, rotas `web`) e JSON (`/api/v1`, rotas `api`, throttle 60/min).
- Versão no caminho e compromisso de não quebrar a v1 enquanto houver app antigo instalado [rastro].
- Concorrência na marcação pelo app tratada com transação + `lockForUpdate` + 409.

### Integrações
| Integração | Uso | Arquivo | Desde |
|------------|-----|---------|-------|
| Meta WhatsApp Cloud API | lembrete principal (template) | `app/Lembretes/Canais/WhatsAppCloud.php` | `174d1ba` (2023-09-05) |
| Twilio SMS | lembrete de fallback | `app/Lembretes/Canais/SmsTwilio.php` | `8aad430` (2020-03-12) |
| AWS S3 | anexos | `app/Anexos/ArmazenamentoAnexos.php` | `72295a3` (2021-08-10) |
| Sentry | erros não tratados | `app/Exceptions/Handler.php` | `2bc64ae` (2019-09-10) |
| App mobile do paciente | cliente da API v1 | `routes/api.php` | `4381c6b` (2021-03) |

### Resiliência, Idempotência e Concorrência
- Lembretes: `withoutOverlapping` no scheduler, `Cache::add` por agendamento, `lembrete_enviado_em` checado no job, retries com backoff, `timeout` do job (30 s) < `--timeout` do worker (60 s) < `retry_after` (90 s), fallback de canal.
- Agenda: `conflita()` + lock pessimista na API.

### Observabilidade
- Sentry (erros), logs em `stderr` (coletados pela plataforma), logs de auditoria leve de mudança de status (`RegistrarMudancaDeStatus`), `/health`. Sem métricas nem tracing (`SENTRY_TRACES_SAMPLE_RATE=0`).

### Internacionalização e Tempo
- `locale = pt_BR`, `faker_locale = pt_BR`, `lang/pt_BR/*`; fuso do app `America/Sao_Paulo`; fuso por clínica usado na janela de lembretes e nos horários livres (`a00525b`, `81c9949`, `e3b2252`).

---

## Linha do Tempo Arquitetural Consolidada

| Data | Evento | Evidência no git | Rastro |
|------|--------|------------------|--------|
| 2019-04-01 | Projeto Laravel 5.8 com Postgres e Docker Compose; frontend do skeleton removido | `c5c258b`, `92b00f0` | ata 2019-04-02 |
| 2019-05-06/17 | Schema por clínica, `search_path`, `tenants:migrate`, `tenants:criar` | `3b304c1`, `7a4da6a`, `797ec44`, `47031f4` | ata 2019-04-02; slack 2019-05-14 |
| 2019-06-04 | Lembrete por e-mail síncrono via cron | `2187466` | slack 2019-06-03 |
| 2019-06-07 | Anexos em disco local | `33e9bfb` | `docs/ARQUITETURA.md` |
| 2019-06-25 | Deploy por script na VPS + crontab | `48fa4b5` | ata 2019-04-02 |
| 2019-09-10 | Sentry | `2bc64ae` | sem rastro do porquê |
| 2020-02-12/27 | Fila Redis + worker dedicado; `lembretes:enfileirar`; lock no cache | `e4cf1d5`, `2fb26b9`, `d79772d`, `8142e75` | slack 2020-02-11/12 |
| 2020-03-10/16 | Interface `CanalLembrete`; SMS Twilio; canal único via `.env` | `850b301`, `8aad430`, `ecca671` | slack 2020-03-10 |
| 2021-03-02/23 | API REST `/api/v1` + Sanctum | `4381c6b`..`4f09b9c` | slack 2021-02-17/18 |
| 2021-05/06 | Migração para AWS; app atrás de balanceador; scheduler em contêiner | `69b2887`, `cad4e26`, `d93c79b` | slack 2021-06-07 |
| 2021-08-10/17 | Anexos no S3 com URL pré-assinada; sessão no Redis | `72295a3`, `1eec607`, `220dd2e`, `4e96d46` | slack 2021-08-10 |
| 2022-04-12 | Incidente: `tenants:migrate` de 5h30 em 380 schemas | `a3612e0`, `d2bbdab` | postmortem; slack/geral 2022-04-12 |
| 2022-05-10/24 | Criptografia de CPF e notas clínicas; hash de CPF | `1be1d22`, `98ff77d`, `1896d92`, `0b019de` | e-mail DPO 2022-05-03; ata 2022-05-20 |
| 2022-06-07/28 | Schema único com `tenant_id` + escopo global; remoção do schema por clínica | `396964c`, `e75b0d0`, `08fab1a`, `f60eb60`, `f61f605`, `827b1b7` | ata 2022-05-20; slack 2022-06-27 |
| 2022-07-12 | API identifica o tenant pelo dono do token | `9356b12` | sem rastro |
| 2022-10-04 | Evento de domínio de mudança de status | `8aad4ed`, `9c5c3ab` | sem rastro |
| 2022-11-08 | "Agora" calculado no fuso da clínica (hotfix) | `81c9949` | slack/geral 2022-11-08 |
| 2023-01-10 | php-cs-fixer → Pint | `d179407`, `97ab0bf` | slack/geral 2023-01-10 |
| 2023-05-16 a 2023-06-06 | PoC Scout + Meilisearch, revertida | `a08461f`, `0494bd3`, `8629f57`, `c99efbb`, `307e564`, `a9de541` | slack/geral 2023-05-09 a 2023-06-07 |
| 2023-07-11 | Laravel 10 + PHP 8.2; `composer.lock` versionado | `40d1dc9` | slack 2023-07-05 |
| 2023-09-05/12 | WhatsApp Cloud API como canal principal, opt-in, fallback SMS | `174d1ba`, `e1dc55f`, `16d93d2` | slack/geral 2023-09-12 |
| 2023-12-05 | Canal de e-mail removido | `5b4aca3` | sem rastro |
| 2024-03-12 | Timeout/tries/backoff do job e do worker | `83763e2` | slack 2024-03-12 |
| 2024-06-11 | Mailhog removido do compose | `9ca4b39` | sem rastro |
| 2025-01-21 | Serviço `Disponibilidade` extraído | `e3b2252` | sem rastro |
| 2025-03-11 | Entrypoint espera o banco e roda migrate/seed | `eff7ee9` | slack 2025-03-11 |
| 2025-07-08 | MinIO → S3Mock no compose | `23ac85a` | sem rastro |

---

## Sinais para a Fase 2 (insumo, não conclusão)

Levantamento preliminar por módulo, para orientar a identificação de ADRs. A classificação final (Step 0, Red Flags, pontuação, 3 Es) fica para a Fase 2.

| Módulo | Candidatos com forte evidência de decisão estrutural | Candidatos que tendem a cair em Red Flags / 3 Es |
|--------|------------------------------------------------------|---------------------------------------------------|
| TENANCY | schema por clínica (2019, depois substituído); schema único com `tenant_id` + escopo global (2022); identificação do tenant pelo dono do token na API (2022, sem rastro) | tempo por schema no log (ação de postmortem, operacional) |
| AUTH | Sanctum com token opaco por dispositivo em vez de JWT (2021); sessão no Redis (2021, ligada ao escalonamento horizontal) | papéis sem policies (lacuna, não decisão registrada) |
| PAINEL | monólito Laravel + Blade, sem SPA (2019) | layout, cores por status, resumo do dia (features de UI) |
| API | REST com versão na URL `/api/v1` (2021); lock pessimista + 409 na marcação | paginação, campos do recurso (detalhes de contrato) |
| AGENDA | — (microsserviço de agenda planejado em `docs/ARQUITETURA.md` e nunca feito) | lista de espera, status faltou/realizado, relatório de faltas, feriados em config, extração do serviço `Disponibilidade` (regras de negócio ou refatoração local) |
| LEMBRETES | fila Redis + worker dedicado em vez de `database`/SQS (2020); abstração `CanalLembrete` (2020); SMS via Twilio (2020); WhatsApp Cloud API direto com fallback para SMS (2023); remoção do e-mail (2023, sem rastro) | timeout/tries/backoff (granular, parte da estratégia de fila); antecedência de 24 h (configuração); hotfix de fuso |
| DADOS | PostgreSQL como banco (2019, alternativas sem rastro); Eloquent | upgrades de versão do Postgres |
| PRIVACIDADE | criptografia por campo + hash com chave para busca por CPF (2022, pré-condição da unificação) | validação de dígitos do CPF |
| ANEXOS | S3 + URL pré-assinada em vez de disco local (2021) | troca MinIO → S3Mock (ambiente de dev) |
| INFRA | Docker Compose como ambiente; migração VPS → AWS (2021, porquê sem rastro); Sentry (2019, porquê sem rastro); processos separados web/worker/scheduler | gzip no nginx, tags fixas de imagem, `composer.lock` versionado, entrypoint com migrate |
| QUALIDADE | testes de isolamento entre clínicas como mitigação obrigatória do escopo global (2022) | php-cs-fixer → Pint (ferramenta de estilo), convenção de branch `feat/`/`fix/`, regra de não fazer deploy na sexta |

Experimentos rejeitados com rastro completo (candidatos a registro como decisão rejeitada ou a item "avaliado e descartado"): Scout + Meilisearch (2023); RLS do Postgres, banco por clínica e paralelização do `tenants:migrate` (avaliados na ata de 2022-05-20); JWT com `tymon/jwt-auth` (2021); BSP de WhatsApp (2023); Node + React (2019); GraphQL (plano de 2019 em `docs/ARQUITETURA.md`, sem discussão registrada do abandono).
