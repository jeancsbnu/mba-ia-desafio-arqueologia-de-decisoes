# HLD: Horalis no estado atual

High Level Design da Horalis como ela está no HEAD do repositório. Cada afirmação sobre o sistema foi conferida no código, na configuração ou nos arquivos de infraestrutura versionados; os poucos pontos que só existem nos rastros (produção na AWS) estão marcados como tal. As escolhas que têm ADR vigente linkam a ADR; o índice das decisões está em [`docs/adrs/README.md`](adrs/README.md).

> O `docs/ARQUITETURA.md` é de 2019 e descreve um sistema que não existe mais (ver [Fontes desatualizadas](#fontes-desatualizadas)). Este documento não parte dele.

## 1. Objetivo técnico

A Horalis é um SaaS de agendamento para clínicas. O sistema precisa:

- dar à recepção e aos profissionais de cada clínica um painel web para agenda, pacientes, agendamentos, anexos e lista de espera;
- dar ao paciente, pelo app móvel, uma API para ver horários livres, marcar, reagendar, listar e cancelar consultas;
- enviar lembretes automáticos de consulta, com até 24 horas de antecedência, por WhatsApp ou SMS;
- manter os dados de cada clínica isolados das demais, com dados de saúde e CPF protegidos (LGPD), num único banco para centenas de clínicas.

## 2. Arquitetura geral

Um **monólito Laravel 10 (PHP 8.2)** serve o painel em Blade e a API do app, e a mesma base de código roda em três processos: o PHP-FPM que atende HTTP, o worker da fila e o agendador ([ADR-001](adrs/ADR-001-monolito-laravel-com-telas-em-blade.md), [ADR-009](adrs/ADR-009-api-rest-versionada-na-url.md)). O estado fica fora dos processos: dados no PostgreSQL ([ADR-002](adrs/ADR-002-postgresql-como-banco-de-dados.md)), fila, cache e sessão no Redis ([ADR-006](adrs/ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md), [ADR-013](adrs/ADR-013-sessao-no-redis.md)) e anexos num armazenamento compatível com S3 ([ADR-012](adrs/ADR-012-anexos-no-s3-com-url-pre-assinada.md)).

```mermaid
flowchart LR
    recepcao(["Equipe da clínica<br/>(navegador)"])
    app_paciente(["App do paciente<br/>(cliente da API)"])
    nginx["nginx"]
    fpm["app<br/>PHP-FPM / Laravel"]
    worker["worker<br/>queue:work"]
    scheduler["scheduler<br/>schedule:work"]
    pg[("PostgreSQL")]
    redis[("Redis<br/>fila, cache, sessão")]
    s3[("Armazenamento S3<br/>anexos")]
    whatsapp["WhatsApp Cloud API"]
    twilio["Twilio (SMS)"]
    sentry["Sentry"]

    recepcao -->|HTTP| nginx
    app_paciente -->|HTTP /api/v1| nginx
    nginx -->|FastCGI| fpm
    fpm --> pg
    fpm --> redis
    fpm --> s3
    recepcao -.->|URL pré-assinada| s3
    scheduler -->|enfileira| redis
    scheduler --> pg
    worker -->|consome| redis
    worker --> pg
    worker -->|HTTPS| whatsapp
    worker -->|HTTPS| twilio
    fpm -.->|exceções| sentry
    worker -.->|exceções| sentry
```

### Ambientes

- **Desenvolvimento (versionado no repositório):** `docker-compose.yml` sobe sete serviços — `nginx` 1.27.5, `app` (PHP-FPM), `worker`, `scheduler`, `postgres` 16.15, `redis` 7.2.16 e `s3` (`adobe/s3mock` 4.7.0, bucket `horalis-anexos`). `app`, `worker` e `scheduler` usam a mesma imagem (`horalis-app:dev`, construída por `docker/Dockerfile`); só o `app` roda migrations e seed na subida (`docker/entrypoint.sh`). Os canais de lembrete usam o driver `log` e não enviam nada (`.env.example`).
- **Produção (só nos rastros, sem IaC nem pipeline no repositório):** desde 2021 na AWS ([ADR-011](adrs/ADR-011-migracao-da-vps-para-a-aws.md)). O retrato mais recente é o do postmortem de 2022: PostgreSQL no RDS, duas instâncias da aplicação atrás de um balanceador, um contêiner de worker, Redis no ElastiCache para fila e sessões, Sentry e deploy por pipeline (`docs/postmortems/2022-04-12-deploy-travado.md`, linhas 25–32); os anexos ficam num bucket S3 sem acesso público (`contexto/slack/arquitetura.md`, linhas 121–127). Nada disso pode ser conferido no repositório.

## 3. Componentes

### Containers

| Container | Tecnologia | Responsabilidade |
|---|---|---|
| `nginx` | nginx 1.27.5 | Recebe HTTP na porta 80 (8080 no host), serve `public/`, encaminha PHP por FastCGI para `app:9000`, gzip, upload até 20 MB (`docker/nginx/default.conf`) |
| `app` | PHP-FPM 8.2, Laravel 10 | Painel (Blade) e API `/api/v1`; na subida espera o banco, roda `migrate` e `db:seed` e marca a prontidão (`docker/entrypoint.sh`) |
| `worker` | mesma imagem | `queue:work redis --queue=notificacoes,default --tries=3 --timeout=60`: envia os lembretes ([ADR-006](adrs/ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md)) |
| `scheduler` | mesma imagem | `schedule:work`: roda `lembretes:enfileirar` a cada 10 minutos (`app/Console/Kernel.php`) |
| `postgres` | PostgreSQL 16 | Banco único, schema único com `tenant_id` ([ADR-002](adrs/ADR-002-postgresql-como-banco-de-dados.md), [ADR-015](adrs/ADR-015-schema-unico-com-tenant-id.md)); cria também o banco `horalis_test` (`docker/postgres/criar-banco-testes.sql`) |
| `redis` | Redis 7.2 | Fila (`notificacoes`, `default`), cache (DB 1) e sessão (DB 0) |
| `s3` | S3 (s3mock em dev) | Anexos, acessados pela aplicação e baixados pelo navegador via URL pré-assinada |

### Componentes do container da aplicação

| Componente | Onde | O que faz |
|---|---|---|
| Painel web | `routes/web.php`; `app/Http/Controllers/` (`AgendaController`, `AgendamentoController`, `PacienteController`, `ProfissionalController`, `ListaEsperaController`, `AnexoController`, `Auth/LoginController`); `resources/views/` | Login por sessão; agenda do dia; agendamentos (criar, mudar status); pacientes (cadastro, busca por nome e por CPF, ficha); profissionais; lista de espera; anexos |
| API do app (v1) | `routes/api.php`; `app/Http/Controllers/Api/V1/`; `app/Http/Resources/AgendamentoResource.php` | Login do paciente por token; horários livres; listar, marcar, reagendar e cancelar agendamentos ([ADR-009](adrs/ADR-009-api-rest-versionada-na-url.md), [ADR-010](adrs/ADR-010-autenticacao-do-app-com-sanctum.md)) |
| Tenancy | `app/Http/Middleware/IdentificarTenant.php`; `app/Tenancy/` (`TenantContext`, `TenantScope`, `BelongsToTenant`) | Identifica a clínica do usuário ou do dono do token, guarda o contexto da requisição e filtra por `tenant_id` todos os models da clínica ([ADR-015](adrs/ADR-015-schema-unico-com-tenant-id.md)) |
| Agenda | `app/Agenda/Disponibilidade.php`; `config/feriados.php` | Horários livres a partir das faixas de disponibilidade, da duração do serviço, de bloqueios, feriados e agendamentos não cancelados; detecção de conflito |
| Lembretes | `app/Console/Commands/EnfileirarLembretes.php`; `app/Jobs/EnviarLembreteAgendamento.php`; `app/Lembretes/` (`CanalLembrete`, `FabricaDeCanais`, `CanalComFallback`, `Canais/WhatsAppCloud`, `Canais/SmsTwilio`, `Canais/LogCanal`, `Telefone`); `config/lembretes.php` | Seleciona os agendamentos das próximas 24 horas, enfileira um job por lembrete e envia por WhatsApp com fallback para SMS ([ADR-006](adrs/ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md), [ADR-007](adrs/ADR-007-interface-canal-lembrete.md), [ADR-008](adrs/ADR-008-sms-via-twilio-para-lembretes.md), [ADR-016](adrs/ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md)) |
| Anexos | `app/Anexos/ArmazenamentoAnexos.php` | Grava no disco `s3` em `tenants/{tenant}/agendamentos/{agendamento}/{uuid}.ext` e gera URL temporária de 10 minutos ([ADR-012](adrs/ADR-012-anexos-no-s3-com-url-pre-assinada.md)) |
| Criptografia | casts `encrypted` em `app/Models/Paciente.php` e `app/Models/Agendamento.php`; `app/Criptografia/HashCpf.php` | CPF e notas clínicas cifrados com a `APP_KEY` (AES-256-CBC); `cpf_hash` (HMAC-SHA256 com `CPF_HASH_KEY`) para busca e unicidade ([ADR-014](adrs/ADR-014-criptografia-de-campo-para-cpf-e-notas-clinicas.md)) |
| Eventos | `app/Events/AgendamentoStatusAlterado.php`; `app/Listeners/RegistrarMudancaDeStatus.php`; `app/Listeners/AvisarListaEspera.php` | Na mudança de status: registra no log; no cancelamento, marca como avisadas as entradas da lista de espera do mesmo dia |
| Comandos | `app/Console/Commands/` | `lembretes:enfileirar` (agendado); `relatorios:faltas {clinica}` e `pacientes:criptografar` (manuais) |
| Modelos | `app/Models/` | Eloquent: `Tenant`, `User`, `Profissional`, `Servico`, `Disponibilidade`, `Bloqueio`, `Paciente`, `Agendamento`, `Anexo`, `ListaEspera` |
| Observabilidade | `app/Exceptions/Handler.php`; `config/sentry.php`; `config/logging.php`; rota `/health` | Exceções para o Sentry ([ADR-005](adrs/ADR-005-sentry-para-rastreamento-de-erros.md)); log; health check |

## 4. Fluxo de requisição

### Painel (ex.: marcar uma consulta)

1. O navegador envia `POST /agendamentos` ao `nginx`, que repassa ao PHP-FPM.
2. Middlewares do grupo `web`: cookies, sessão (no Redis), CSRF. Depois `auth` (sessão do usuário) e `tenant`: o `IdentificarTenant` carrega a clínica do usuário e ativa o `TenantContext` (`app/Http/Middleware/IdentificarTenant.php`).
3. O `AgendamentoController@store` valida paciente, profissional e serviço da mesma clínica (`Rule::exists` com `tenant_id`), calcula o fim pela duração do serviço, recusa dia bloqueado e conflito de horário e grava o agendamento; o `tenant_id` é preenchido pelo `BelongsToTenant`.
4. Toda consulta Eloquent dos models da clínica recebe o filtro `tenant_id` do `TenantScope`.

### API do app (login e marcação)

1. `POST /api/v1/auth/token` recebe e-mail, senha, slug da clínica e nome do dispositivo; acha a clínica, ativa o contexto, confere a senha do paciente e devolve um token Sanctum, um por dispositivo (`app/Http/Controllers/Api/V1/AuthController.php`). Erros de credencial respondem sempre 422.
2. Todas as rotas da API, inclusive o login, passam pelo limite de 60 requisições por minuto, contado por paciente ou, sem login, por IP (`app/Providers/RouteServiceProvider.php`). As demais exigem `Authorization: Bearer` e passam pelo `tenant`, que identifica a clínica pelo dono do token.
3. `POST /api/v1/agendamentos` abre uma transação, trava o profissional (`lockForUpdate`), responde 409 se o horário acabou de ser ocupado e 422 se está fora da agenda, cria o agendamento e, no reagendamento, cancela o anterior.

### Lembretes

1. O `scheduler` roda `lembretes:enfileirar` a cada 10 minutos, com `withoutOverlapping` (`app/Console/Kernel.php`).
2. O comando percorre as clínicas e, no fuso de cada uma, seleciona os agendamentos `agendado` ou `confirmado` sem lembrete e com início nas próximas 24 horas, filtrando por `tenant_id` explicitamente (`app/Console/Commands/EnfileirarLembretes.php`). Uma trava no cache por agendamento (1 hora) evita enfileirar duas vezes.
3. Cada lembrete vira um job `EnviarLembreteAgendamento` na fila `notificacoes` (3 tentativas, timeout de 30 s, backoff de 30 e 120 s).
4. O worker monta a mensagem e chama o `CanalLembrete`, que é uma cadeia: WhatsApp (só se o paciente aceitou e tem telefone) e, se não aceitar ou falhar, SMS. Com sucesso, grava `lembrete_enviado_em`; se todos falham, o job falha e, esgotadas as tentativas, vai para `failed_jobs`.

### Anexos

1. Upload: `POST /agendamentos/{id}/anexos` aceita PDF, JPG, PNG ou TXT até 10 MB e grava no disco `s3`.
2. Download: `GET /anexos/{id}` confere o anexo dentro da clínica e redireciona para uma URL pré-assinada de 10 minutos; o navegador baixa direto do armazenamento.

## 5. Modelo de dados

Um banco PostgreSQL, um schema, com `tenant_id` nas tabelas da clínica ([ADR-015](adrs/ADR-015-schema-unico-com-tenant-id.md)). O esquema sai das migrations em `database/migrations/`.

| Tabela | Escopo | Colunas principais |
|---|---|---|
| `tenants` | global | `nome`, `slug` (único), `timezone` (padrão `America/Sao_Paulo`) |
| `users` | clínica | `tenant_id` (obrigatório, sem chave estrangeira), `name`, `email` (único no sistema todo), `password`, `papel` (`admin`, `recepcao`, `profissional`) |
| `profissionais` | clínica | `nome`, `especialidade`, `registro`, `email`, `ativo` |
| `servicos` | clínica | `nome`, `duracao_minutos` |
| `disponibilidades` | clínica | `profissional_id`, `dia_semana`, `hora_inicio`, `hora_fim` |
| `bloqueios` | clínica | `profissional_id` (nulo = clínica inteira), `data`, `data_fim`, `motivo` |
| `pacientes` | clínica | `nome`, `cpf` (cifrado), `cpf_hash` (indexado), `telefone`, `email` (único por clínica), `data_nascimento`, `senha` (hash), `aceita_whatsapp` |
| `agendamentos` | clínica | `paciente_id`, `profissional_id`, `servico_id`, `inicio`, `fim`, `status` (`agendado`, `confirmado`, `cancelado`, `faltou`, `realizado`), `notas_clinicas` (cifrado), `link_teleconsulta`, `convenio`, `lembrete_enviado_em` |
| `anexos` | clínica | `agendamento_id`, `caminho`, `nome_original`, `tipo`, `tamanho` |
| `lista_espera` | clínica | `paciente_id`, `profissional_id`, `servico_id`, `data_desejada`, `observacao`, `avisado_em` |
| `personal_access_tokens` | global (dono = paciente) | `tokenable_type`/`tokenable_id`, `name` (dispositivo), `token` (único, 64 caracteres), `expires_at` (nunca preenchido) |
| `failed_jobs` | global | jobs que esgotaram as tentativas |

- Nas sete tabelas que receberam `tenant_id` em 2022 (`database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`), a coluna aceita nulo e tem chave estrangeira para `tenants`; em `lista_espera` ela é obrigatória.
- `inicio` e `fim` são `timestamp` sem fuso, gravados no horário local; o fuso da clínica entra no cálculo de "agora" e "hoje".
- O seed (`database/seeders/`) cria duas clínicas de demonstração (`bem-estar` e `fisio-movimento`), usuários, profissionais, serviços, pacientes e agendamentos com datas relativas ao dia; ele só roda se não houver nenhuma clínica.

## 6. Interfaces públicas

### Painel web (sessão, mesmo domínio)

| Método e rota | Função |
|---|---|
| `GET /health` | Health check sem autenticação; responde `{"status":"ok"}` sem checar banco nem Redis |
| `GET`/`POST /login`, `POST /logout` | Login e logout da equipe |
| `GET /agenda` | Agenda do dia, com filtro por profissional |
| `GET /agendamentos/novo`, `POST /agendamentos`, `PATCH /agendamentos/{id}/status` | Marcar e mudar status |
| `POST /agendamentos/{id}/anexos`, `GET /anexos/{id}` | Enviar e baixar anexos |
| `GET /pacientes`, `GET /pacientes/busca`, `GET /pacientes/{id}`, `POST /pacientes` | Listar, buscar por CPF, ver ficha, cadastrar |
| `GET /profissionais`, `GET /lista-espera` | Consultas |

### API do app (`/api/v1`, JSON, Bearer token)

| Método e rota | Função |
|---|---|
| `POST /api/v1/auth/token` | Login do paciente (e-mail, senha, slug da clínica, dispositivo) → token |
| `GET /api/v1/horarios` | Horários livres de um profissional e serviço numa data (não aceita data passada) |
| `GET /api/v1/agendamentos` | Agendamentos do paciente, paginados |
| `POST /api/v1/agendamentos` | Marcar ou reagendar (`reagendar_de`); 409 se o horário foi ocupado |
| `DELETE /api/v1/agendamentos/{id}` | Cancelar um agendamento do próprio paciente |

O contrato da v1 não pode quebrar enquanto houver app antigo instalado; mudança incompatível vira `/api/v2` ([ADR-009](adrs/ADR-009-api-rest-versionada-na-url.md)).

### Integrações de saída

| Sistema | Como | Configuração |
|---|---|---|
| WhatsApp Cloud API (Meta) | HTTPS `POST https://graph.facebook.com/{versão}/{phone_number_id}/messages`, template aprovado ([ADR-016](adrs/ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md)) | `WHATSAPP_*`, `LEMBRETES_WHATSAPP_DRIVER` |
| Twilio | HTTPS `POST https://api.twilio.com/2010-04-01/Accounts/{sid}/Messages.json` ([ADR-008](adrs/ADR-008-sms-via-twilio-para-lembretes.md)) | `TWILIO_*`, `LEMBRETES_SMS_DRIVER` |
| Armazenamento S3 | API S3 (Flysystem), URL pré-assinada para download ([ADR-012](adrs/ADR-012-anexos-no-s3-com-url-pre-assinada.md)) | `AWS_*` |
| Sentry | SDK `sentry-laravel` ([ADR-005](adrs/ADR-005-sentry-para-rastreamento-de-erros.md)) | `SENTRY_LARAVEL_DSN` |

## 7. Escalabilidade

- **Aplicação sem estado local:** sessão no Redis e anexos no S3 permitem várias instâncias do PHP-FPM atrás de um balanceador ([ADR-012](adrs/ADR-012-anexos-no-s3-com-url-pre-assinada.md), [ADR-013](adrs/ADR-013-sessao-no-redis.md)); os rastros registram duas instâncias em produção.
- **Trabalho assíncrono separado:** o envio de lembretes roda no worker, fora do ciclo HTTP, e o worker escala em número de processos ([ADR-006](adrs/ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md)).
- **Migração única:** com o schema único, uma migration roda uma vez para todas as clínicas, sem estado misto no deploy ([ADR-015](adrs/ADR-015-schema-unico-com-tenant-id.md)).
- **Limites conhecidos:**
  - o agendador deve ter uma única instância: `withoutOverlapping` usa trava no cache, mas a tarefa não tem `onOneServer` (`app/Console/Kernel.php`);
  - o mesmo Redis concentra fila, cache e sessão;
  - `lembretes:enfileirar` percorre todas as clínicas em sequência a cada execução;
  - o formulário de novo agendamento carrega todos os pacientes da clínica sem paginação (`app/Http/Controllers/AgendamentoController.php`).

## 8. Segurança

- **Isolamento entre clínicas** ([ADR-015](adrs/ADR-015-schema-unico-com-tenant-id.md)): o `TenantScope` filtra por `tenant_id` todo model com `BelongsToTenant`, mas só quando o `TenantContext` está ativo. Em HTTP, o middleware `tenant` o ativa; em console, jobs e listeners não há contexto, e o código filtra `tenant_id` explicitamente (`EnfileirarLembretes`, `RelatorioFaltas`, `AvisarListaEspera`). Há testes de isolamento entre clínicas (`tests/Feature/Tenancy/`).
- **Dados sensíveis** ([ADR-014](adrs/ADR-014-criptografia-de-campo-para-cpf-e-notas-clinicas.md)): CPF e notas clínicas cifrados na aplicação; busca por CPF pelo HMAC; `cpf`, `cpf_hash` e `senha` escondidos na serialização. Nome, telefone, e-mail e data de nascimento do paciente não são cifrados.
- **Autenticação:** painel por sessão com CSRF; API por token opaco do Sanctum, um por dispositivo, revogável apagando o registro ([ADR-010](adrs/ADR-010-autenticacao-do-app-com-sanctum.md)). Senhas com bcrypt.
- **Autorização:** dentro da clínica, todo usuário autenticado acessa todas as telas; os papéis (`admin`, `recepcao`, `profissional`) existem na tabela, mas nenhum código os verifica (`app/Models/User.php`, `app/Providers/AuthServiceProvider.php`).
- **Anexos:** bucket privado; download só por URL pré-assinada de 10 minutos, gerada depois de conferir a clínica ([ADR-012](adrs/ADR-012-anexos-no-s3-com-url-pre-assinada.md)).
- **Borda:** limite de 60 requisições por minuto na API; nenhum limite no `POST /login` do painel; nginx sem TLS nem cabeçalhos de segurança no repositório (o TLS de produção não aparece nas fontes).

## 9. Observabilidade

- **Erros:** toda exceção não tratada vai para o Sentry (`app/Exceptions/Handler.php`), com `send_default_pii` desligado ([ADR-005](adrs/ADR-005-sentry-para-rastreamento-de-erros.md)). O `.env.example` deixa o DSN vazio.
- **Logs:** o `.env.example` usa `LOG_CHANNEL=stderr` (o padrão do `config/logging.php` é arquivo). A aplicação registra mudanças de status de agendamento (`RegistrarMudancaDeStatus`), falhas de canal de lembrete (`CanalComFallback`) e, no driver `log`, o conteúdo dos lembretes que não foram enviados (`LogCanal`).
- **Saúde:** `GET /health` responde sem tocar no banco nem no Redis; o compose só tem healthcheck para `app`, `postgres` e `redis`.
- **Fila:** jobs que esgotam as tentativas ficam em `failed_jobs`.
- **O que não está no repositório:** métricas, painéis, alertas (o alerta pedido no postmortem de 2022 não está versionado), agregação de logs e ferramentas como Horizon ou Telescope.

## 10. Riscos

Problemas e fragilidades observados no HEAD. Registrados aqui, e não nas ADRs, porque não são decisões; nenhum foi corrigido no código.

| # | Risco | Evidência | Efeito possível |
|---|---|---|---|
| R1 | O isolamento depende do contexto de clínica estar ativo; fora do HTTP, o filtro `tenant_id` é manual em cada consulta | `app/Tenancy/TenantScope.php`; `app/Jobs/EnviarLembreteAgendamento.php` (job sem clínica, busca por id); em `827b1b7` o comando de lembretes ficou sem filtro por clínica até `81c9949` | Uma rotina nova de console, job ou listener sem o filtro manual lê ou altera dados de todas as clínicas |
| R2 | `pacientes:criptografar` usa `DB::table` sobre todas as clínicas | `app/Console/Commands/CriptografarDadosPacientes.php` | Rotina manual que ignora o escopo; o padrão pode ser copiado |
| R3 | `tenant_id` aceita nulo em sete tabelas | `database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php` | Registro gravado sem contexto fica sem clínica e escapa do filtro |
| R4 | Papéis sem efeito: nenhuma autorização dentro da clínica | `app/Models/User.php` (`ehAdmin()` nunca chamado); `app/Providers/AuthServiceProvider.php` sem policies | Qualquer usuário da clínica vê CPF, notas clínicas e anexos e altera status |
| R5 | Tokens da API sem expiração e sem rota de revogação | `config/sanctum.php` (`'expiration' => null`); `routes/api.php` | Token de aparelho perdido vale até alguém apagar o registro no banco |
| R6 | O painel marca consulta sem transação, sem lock e sem conferir a janela de disponibilidade nem horário passado; a API faz as três coisas | `app/Http/Controllers/AgendamentoController.php` × `app/Http/Controllers/Api/V1/AgendamentoController.php` | Marcação dupla em concorrência e horários fora da agenda pelo painel |
| R7 | A lista de espera não avisa ninguém: o listener só marca `avisado_em` e grava log; não há tela para incluir entradas | `app/Listeners/AvisarListaEspera.php`; `routes/web.php` | A clínica acredita que os pacientes foram avisados |
| R8 | Feriados móveis cadastrados só até 2020 e iguais para todas as clínicas | `config/feriados.php` | Carnaval, Sexta-feira Santa e Corpus Christi de 2021 em diante aparecem como dias livres |
| R9 | Nenhum proxy confiável: o `$proxies = '*'` de 2021 saiu no upgrade para o Laravel 10 | `app/Http/Middleware/TrustProxies.php`; `40d1dc9` | Atrás de balanceador, IP do cliente e esquema (HTTPS) errados; o limite por IP da API passa a contar o IP do balanceador |
| R10 | Imagem única para tudo: dependências de desenvolvimento instaladas, `migrate --force` e `db:seed --force` a cada subida do PHP-FPM, sem checar ambiente | `docker/Dockerfile`; `docker/entrypoint.sh` | Se essa imagem for a de produção, migrations rodam em toda subida de instância e o seed de demonstração roda em banco vazio |
| R11 | Chaves fixas versionadas (`APP_KEY`, `CPF_HASH_KEY`) e hash de CPF calculado com chave vazia se a variável faltar | `.env.example`; `app/Criptografia/HashCpf.php` | Reuso acidental das chaves de exemplo; hashes inválidos sem erro |
| R12 | No driver `log`, telefone e texto do lembrete vão para o log | `app/Lembretes/Canais/LogCanal.php`; `config/lembretes.php` (padrão `log`) | Dado pessoal em log se a variável não for trocada em produção |
| R13 | Paciente sem nenhum canal aceito faz o job falhar três vezes; a trava de 1 hora reenfileira enquanto o agendamento estiver na janela | `app/Lembretes/CanalComFallback.php`; `app/Console/Commands/EnfileirarLembretes.php` | Falhas repetidas e ruído no Sentry e em `failed_jobs` |
| R14 | Horários sem fuso no banco; o fuso da clínica só entra em "agora" e "hoje" | `database/migrations/2019_04_18_171000_create_agendamentos_table.php`; `app/Agenda/Disponibilidade.php` | Erros de horário em clínicas fora de `America/Sao_Paulo` (o hotfix de 2022 tratou só o enfileiramento) |
| R15 | Sentry ignora a transação `/up`, mas o health check é `/health`; o health check não testa dependências | `config/sentry.php`; `routes/web.php` | Ruído de transações de saúde; instância sem banco aparece como saudável |
| R16 | Produção não está descrita no repositório: sem IaC, sem pipeline, sem Dockerfile ou compose de produção, sem configuração de alertas | `git ls-files` | O retrato de produção depende de rastros de 2021–2024; mudanças de infraestrutura não deixam histórico |
| R17 | O `docs/ARQUITETURA.md` descreve o sistema de 2019 como atual | ver abaixo | Pessoas e agentes de IA tratam como vigente o que já mudou |

## Fontes desatualizadas

O `docs/ARQUITETURA.md` (2019, última revisão em `dd800dc`) não foi alterado, como pede o desafio. O que ele descreve e **não vale mais no HEAD**: isolamento por schema por clínica com `search_path` e o comando `tenants:migrate` (substituídos pela [ADR-015](adrs/ADR-015-schema-unico-com-tenant-id.md)); anexos em disco local (S3, [ADR-012](adrs/ADR-012-anexos-no-s3-com-url-pre-assinada.md)); sessão em arquivo (Redis, [ADR-013](adrs/ADR-013-sessao-no-redis.md)); lembrete por e-mail enviado de forma síncrona pelo cron (fila e WhatsApp/SMS, [ADR-006](adrs/ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md) e [ADR-016](adrs/ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md)); produção numa VPS com deploy por script (AWS, [ADR-011](adrs/ADR-011-migracao-da-vps-para-a-aws.md)); "os pacientes não acessam o sistema" (há a API do app desde 2021); três status de agendamento (hoje são cinco); e os próximos passos — API GraphQL e microsserviço de agenda —, que não aconteceram. O `contexto/slack/arquitetura.md` (linha 125) fala em MinIO no ambiente de desenvolvimento; desde `23ac85a` o serviço é o `adobe/s3mock`.
