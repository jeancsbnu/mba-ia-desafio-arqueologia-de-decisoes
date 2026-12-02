# Matriz de evidências (Fase 1)

Intermediário de trabalho: não é ADR. A classificação final, a numeração e as relações estão em [triagem.md](triagem.md). Cada linha liga uma decisão candidata às provas (commit, arquivo, rastro com linha) e marca o que as fontes **não** respondem.

Convenções:

- Hash curto de 7 caracteres, conferido com `git cat-file -e`.
- Caminho entre crases, sempre sem sufixo de linha (o avaliador roda `git log main --oneline -- <caminho>`); a linha do rastro vai entre parênteses depois.
- **Janela** = primeiro registro nas fontes (discussão ou commit) → último commit que implementa. A data da ADR tem de cair nela e coincidir com a data de um commit ou rastro citado.
- **Lacuna** = pergunta que as fontes não respondem. Vira `Needs Input` na ADR.
- Classificação preliminar: **ADR**, **avaliar** (decidir na Fase 2 pelos 3 Es) ou **fora**.

Rastros abreviados: `kickoff` = `contexto/atas/2019-04-02-kickoff-tecnico.md`; `ata-tenancy` = `contexto/atas/2022-05-20-reuniao-tenancy.md`; `#arquitetura` = `contexto/slack/arquitetura.md`; `#geral` = `contexto/slack/geral.md`; `email-dpo` = `contexto/emails/2022-05-03-dpo-criptografia.md`; `postmortem` = `docs/postmortems/2022-04-12-deploy-travado.md`; `arquitetura-2019` = `docs/ARQUITETURA.md`.

---

## Resumo

| ID | Decisão candidata | Data candidata | Janela | Relações sustentadas | Lacunas | Divergência | Classe |
|---|---|---|---|---|---|---|---|
| A | Monólito Laravel com telas em Blade, sem front separado | 2019-04-01 (era 04-02; corrigida na Fase 3) | 2019-04-01 → 2019-04-04 | | | | ADR |
| B | PostgreSQL como banco | 2019-04-01 (era 04-02; corrigida na Fase 3) | 2019-04-01 (único commit) | D depende de B | porquê e alternativas | | avaliar |
| C | Produção numa VPS única, deploy por script | 2019-04-02 | 2019-04-02 → 2019-06-25 | substituída por I | porquê e alternativas | | avaliar |
| D | Um schema por clínica no mesmo banco | 2019-04-02 | 2019-04-02 → 2019-05-17 | substituída por K | | | ADR |
| E | Lembrete por e-mail, enviado de forma síncrona por comando agendado | 2019-06-04 | 2019-04-02 → 2019-06-04 | substituída por F | alternativas | | avaliar |
| S | Sentry para rastrear erros | 2019-09-10 | 2019-09-10 | | porquê e alternativas | | avaliar |
| F | Fila no Redis com worker dedicado para os lembretes | 2020-02-12 | 2020-02-11 → 2020-02-27 | substitui E | | | ADR |
| G1 | Interface `CanalLembrete` (canal de lembrete plugável) | 2020-03-10 | 2020-03-10 | M depende de G1 | alternativas | | avaliar |
| G2 | SMS por provedor externo (Twilio) como canal dos lembretes | 2020-03-10 | 2020-03-10 → 2020-03-16 | emendada por M | | | ADR |
| H1 | API REST no monólito com versão na URL (`/api/v1`) | 2021-02-17 | 2021-02-17 → 2021-03-23 | | GraphQL de 2019 | plano de 2019 × escolha de 2021 | ADR |
| H2 | Autenticação do app com Sanctum (token opaco por dispositivo) | 2021-02-17 | 2021-02-17 → 2021-03-04 | | | | ADR |
| I | Migração da VPS para a AWS | 2021-06-07 | 2021-05-11 → 2021-06-22 | substitui C | porquê e alternativas | | ADR |
| J1 | Anexos no S3 com download por URL pré-assinada | 2021-08-10 | 2021-08-10 → 2021-08-24 | | alternativas | | ADR |
| J2 | Sessão no Redis | 2021-08-10 | 2021-08-10 → 2021-08-17 | | alternativas | | avaliar |
| L | Criptografia de campo (CPF, notas clínicas) + `cpf_hash` | 2022-05-04 | 2022-05-03 → 2022-05-24 | K depende de L | | | ADR |
| K | Schema único com `tenant_id` e escopo global | 2022-05-20 | 2022-04-14 → 2022-08-09 | substitui D; depende de L | | **motivo**: ata × #geral | ADR |
| M | WhatsApp Cloud API como canal principal, SMS de fallback, com opt-in | 2023-09-12 | 2023-09-05 → 2023-09-19 | emenda G2; depende de G1 | | | ADR |

ADR + avaliar = 17. O máximo é 16: a Fase 2 corta pelos 3 Es.

---

## A. Monólito Laravel com telas em Blade, sem front separado

- **Data candidata:** 2019-04-02 (ata do kickoff). Alternativa: 2019-04-01 (`92b00f0`).
- **Commits:** `c5c258b` (2019-04-01, projeto inicial Laravel 5.8), `92b00f0` (2019-04-01, "remove frontend do skeleton, vamos de blade puro": apaga `package.json`, `webpack.mix.js`, `resources/js/app.js`), `5a498bb` (2019-04-04, layout base do painel).
- **Arquivos:** `composer.json`, `routes/web.php`, `webpack.mix.js` (removido em `92b00f0`).
- **Rastros:** kickoff (linhas 34–43); arquitetura-2019 (linha 11); #arquitetura (linha 82, "a api mora no mesmo monolito").
- **Porquê:** time domina PHP/Laravel; prazo de três meses sem espaço para stack nova nem para manter API + front; telas são formulários e listagens (kickoff 38–40).
- **Alternativas:** back-end Node + SPA React, descartada por falta de experiência e curva de aprendizado; Rafael admite rever "se houver app ou front mais rico" (kickoff 42–43).
- **Decisores:** Helena Duarte, Rafael Lima, Juliana Prado (kickoff 7).
- **Consequências nas fontes:** API do app nasce dentro do mesmo monólito em 2021 (#arquitetura 82).
- **Lacunas:** nenhuma.

## B. PostgreSQL como banco

- **Data candidata:** 2019-04-02.
- **Commits:** `c5c258b` (2019-04-01: `.env.example` com `DB_CONNECTION=pgsql`; `config/database.php` com padrão `pgsql`; `docker-compose.yml` com `postgres:11`), um dia antes da ata.
- **Arquivos:** `.env.example`, `config/database.php`, `docker-compose.yml`.
- **Rastros:** kickoff (linha 47: "Banco: Postgres (o Rafael já deixou configurado)"); arquitetura-2019 (linha 23).
- **Porquê:** **nenhum**. **Alternativas:** **nenhuma**.
- **Relações:** D usa schemas e `search_path` do Postgres; K avaliou RLS do Postgres (ata-tenancy 35–44).
- **Lacunas:** por que Postgres, quais bancos foram considerados (perguntar a Rafael Lima, ex-CTO).
- **Nota para a Fase 2:** estrutural e estável (Postgres até hoje, v16), registrado na ata mas sem discussão.

## C. Produção numa VPS única, deploy por script

- **Data candidata:** 2019-04-02.
- **Commits:** `48fa4b5` (2019-06-25, `scripts/deploy.sh`, `scripts/crontab`), `e4cf1d5` (2020-02-12, `scripts/supervisor/horalis-worker.conf`); fim em `cad4e26` (2021-06-08, remove os três).
- **Arquivos:** `scripts/deploy.sh`, `scripts/crontab`.
- **Rastros:** kickoff (linha 48: "uma VPS contratada pelo Rafael; ele cuida do servidor e dos backups"); arquitetura-2019 (linhas 63–65); #arquitetura (linhas 25 e 29, VPS apertada e Redis "na VPS").
- **Porquê:** **nenhum** além de quem contratou. **Alternativas:** **nenhuma**.
- **Relações:** substituída por I.
- **Lacunas:** por que VPS e não nuvem gerenciada; critério do provedor.

## D. Um schema por clínica no mesmo banco

- **Data candidata:** 2019-04-02.
- **Commits:** `3b304c1` (2019-05-06, wip tenancy), `7a4da6a` (2019-05-08, `search_path` no middleware e migrations em `database/migrations/tenant`), `797ec44` (2019-05-10, `tenants:migrate`), `47031f4` (2019-05-17, `tenants:criar`). Evolução: `6d40f5d`, `827eee1`, `d2bbdab`. Fim: `827b1b7` (2022-06-28).
- **Arquivos:** `app/Tenancy/GerenciadorSchemas.php`, `app/Http/Middleware/DefinirSchemaTenant.php`, `app/Console/Commands/TenantsMigrate.php`, `app/Console/Commands/CriarTenant.php`, `database/migrations/tenant`.
- **Rastros:** kickoff (linhas 53–62); arquitetura-2019 (linhas 21–36, motivo na 28); #arquitetura (linhas 5–6).
- **Porquê:** LGPD; dado de saúde é sensível; orientação do advogado de isolar "da forma mais forte que for viável" para um erro de programação não expor outra clínica (kickoff 55).
- **Alternativas:** banco único com `clinica_id`, descartada pelo risco de uma consulta sem filtro vazar dados (kickoff 59–60).
- **Decisores:** Helena, Rafael, Juliana; orientação do advogado (Dr. Otávio).
- **Consequências nas fontes:** precisa de um jeito de migrar todos os schemas e de criar o schema da clínica nova (kickoff 62); em 2022, 380 schemas e 5h30 de deploy (postmortem 57–58).
- **Relações:** substituída por K.
- **Lacunas:** nenhuma.

## E. Lembrete por e-mail, enviado de forma síncrona por comando agendado

- **Data candidata:** 2019-06-04 (`2187466`). Alternativa: 2019-06-03 (#arquitetura 7–8).
- **Commits:** `2187466` (2019-06-04: `app/Console/Commands/EnviarLembretes.php`, `app/Mail/LembreteConsulta.php`, `app/Console/Kernel.php`), `136dc02` (testes do comando).
- **Arquivos:** `app/Console/Commands/EnviarLembretes.php`, `app/Mail/LembreteConsulta.php`.
- **Rastros:** kickoff (linhas 25, 49, 50); #arquitetura (linhas 7–8); arquitetura-2019 (linhas 18, 49–51).
- **Porquê:** e-mail era o canal do escopo do MVP (kickoff 25), SMTP do provedor (49); síncrono "por enquanto, são 3 clínicas" (#arquitetura 8).
- **Alternativas:** **nenhuma registrada** (a fila só aparece em 2020).
- **Relações:** substituída por F.
- **Lacunas:** alternativas consideradas em 2019.
- **Nota para a Fase 2:** o "por enquanto" mostra que foi uma escolha consciente e provisória; durou 8 meses.

## S. Sentry para rastrear erros

- **Data candidata:** 2019-09-10.
- **Commits:** `2bc64ae` (`config/sentry.php`, `app/Exceptions/Handler.php`, `composer.json`); `4e03756` (2024-09-24, sentry-laravel 4).
- **Arquivos:** `config/sentry.php`.
- **Rastros:** postmortem (linha 31 e "O que funcionou"); #arquitetura (linhas 140 e 147).
- **Porquê:** **nenhum**. **Alternativas:** **nenhuma**.
- **Lacunas:** por que Sentry, que alternativas.
- **Nota para a Fase 2:** ferramenta de observabilidade sem discussão; decidir se é estrutural.

## F. Fila no Redis com worker dedicado para os lembretes

- **Data candidata:** 2020-02-12 (discussão e `e4cf1d5` no mesmo dia).
- **Commits:** `e4cf1d5` (2020-02-12, Redis e worker no compose), `2fb26b9` (2020-02-13, job), `d79772d` (2020-02-17, `lembretes:enviar` vira `lembretes:enfileirar`), `6252025` (2020-02-19, failed jobs), `8142e75` (2020-02-27, trava contra duplicado).
- **Arquivos:** `app/Jobs/EnviarLembreteAgendamento.php`, `app/Console/Commands/EnfileirarLembretes.php`, `config/queue.php`, `docker-compose.yml`, `scripts/supervisor/horalis-worker.conf`.
- **Rastros:** #arquitetura (linhas 12–44).
- **Porquê:** lembretes duplicados porque o comando levava 14 min e o cron chamava a cada 10 (#arquitetura 12–16); envio síncrono com SMTP lento.
- **Alternativas:** só `withoutOverlapping` (17–18: resolve a duplicação, não o tempo; entra junto, 19); driver `database` (24–26: polling no Postgres apertado e dúvida de schema); SQS (27–28: não estavam na AWS); Redis escolhido (29–32).
- **Decisores:** Rafael, Marcos, Juliana.
- **Consequências nas fontes:** comando em 3 s (43); sem duplicados (44); fila `notificacoes` separada da `default` (32); novo componente para operar (Redis + contêiner do worker, 29). Mais tarde, jobs presos e repetidos por timeout mal calibrado (162–166).
- **Relações:** substitui E.
- **Lacunas:** nenhuma.

## G1. Interface `CanalLembrete` (canal de lembrete plugável)

- **Data candidata:** 2020-03-10 (discussão e `850b301` no mesmo dia).
- **Commits:** `850b301` (`app/Lembretes/CanalLembrete.php`, `app/Lembretes/Canais/EmailCanal.php`, binding em `app/Providers/AppServiceProvider.php`).
- **Arquivos:** `app/Lembretes/CanalLembrete.php`, `app/Providers/AppServiceProvider.php`.
- **Rastros:** #arquitetura (linhas 55–60); #geral (linhas 90–91, "a interface de 2020 se pagou").
- **Porquê:** "um dia vai ter WhatsApp, deixa preparado" (55); o job não chama o Twilio direto (56–57).
- **Alternativas:** **nenhuma registrada** além de chamar o provedor direto no job (implícito em 56).
- **Relações:** M depende de G1.
- **Lacunas:** alternativas.
- **Nota para a Fase 2:** decidir se é decisão arquitetural própria ou parte de G2. Se o avaliador tiver as duas e virarem uma ADR só, conta como uma.

## G2. SMS por provedor externo (Twilio) como canal dos lembretes

- **Data candidata:** 2020-03-10.
- **Commits:** `8aad430` (2020-03-12, `app/Lembretes/Canais/SmsTwilio.php`, `config/lembretes.php`), `ecca671` (2020-03-16, `LEMBRETES_CANAL=sms` no `.env.example`).
- **Arquivos:** `app/Lembretes/Canais/SmsTwilio.php`, `config/lembretes.php`, `.env.example`.
- **Rastros:** #arquitetura (linhas 46–65).
- **Porquê:** paciente não lê e-mail; faltas em 22% (46–47); "ficar só no e-mail não resolve as faltas" (53); Twilio: "API simples e tem número brasileiro" (54).
- **Alternativas:** continuar no e-mail mudando texto e horário (51–52, descartada); WhatsApp (49–50, burocrático, adiado).
- **Consequências nas fontes:** "um canal pra todo mundo, configurado no .env" (59): na prática o e-mail deixa de ser usado; custo por SMS (61–63).
- **Relações:** emendada por M (SMS vira fallback).
- **Lacunas:** nenhuma.

## H1. API REST no monólito com versão na URL (`/api/v1`)

- **Data candidata:** 2021-02-17.
- **Commits:** `4381c6b` (2021-03-02), `e75f608`, `c1f87bc`, `5d1b376`, `b267361`, `4f09b9c` (2021-03-23, testes da v1).
- **Arquivos:** `routes/api.php`, `app/Http/Controllers/Api/V1/HorarioController.php`, `app/Http/Controllers/Api/V1/AgendamentoController.php`.
- **Rastros:** #arquitetura (linhas 80–87, 93, 100, 157).
- **Porquê:** app de loja não força atualização; não quebrar contrato; se mudar muito vira `/api/v2` (83–84); URL é mais fácil de ver no log e de rotear (86).
- **Alternativas:** versão no header (85–86).
- **Decisores:** Rafael, Beatriz (Marcos e Juliana na discussão).
- **Consequências nas fontes:** app 3.0 ainda em `/api/v1` em 2023 (157).
- **Divergência/lacuna:** arquitetura-2019 (linha 69) previa "API GraphQL"; a discussão de 2021 não menciona GraphQL. Não dá para dizer que GraphQL foi considerado em 2021: registrar como plano de 2019 não seguido, motivo `Needs Input`.

## H2. Autenticação do app com Sanctum (token opaco por dispositivo)

- **Data candidata:** 2021-02-17.
- **Commits:** `4381c6b` (2021-03-02, `config/sanctum.php`, migration de `personal_access_tokens` em `database/migrations/tenant`), `e75f608` (2021-03-04, `app/Http/Controllers/Api/V1/AuthController.php`).
- **Arquivos:** `config/sanctum.php`, `app/Http/Controllers/Api/V1/AuthController.php`.
- **Rastros:** #arquitetura (linhas 88–95).
- **Porquê:** JWT stateless é difícil de revogar (paciente perde o celular, clínica bloqueia) (89); Sanctum guarda token opaco no banco, revogar é apagar a linha (91); oficial do Laravel, uma dependência a menos (92).
- **Alternativas:** JWT com `tymon/jwt-auth`, com blacklist no cache ou token curto com refresh (88–90).
- **Consequências nas fontes:** tabela de tokens no schema da clínica, slug no login e header `X-Clinica` (94–95). Depois da unificação, tenant pelo dono do token (`9356b12`, 2022-07-12).
- **Lacunas:** nenhuma.

## I. Migração da VPS para a AWS

- **Data candidata:** 2021-06-07 (#arquitetura 105). Alternativa: 2021-06-08 (`cad4e26`).
- **Commits:** `69b2887` (2021-05-11, `app/Http/Middleware/TrustProxies.php` para o balanceador), `cad4e26` (2021-06-08, remove `scripts/deploy.sh`, `scripts/crontab`, supervisor), `d93c79b` (2021-06-15, scheduler em contêiner), `3f8c39d` (2021-06-22, `/health` em `routes/web.php`).
- **Arquivos:** `app/Http/Middleware/TrustProxies.php`, `docker-compose.yml`, `tests/Feature/HealthTest.php`.
- **Rastros:** #arquitetura (linha 105, só depois de feita: "RDS, ElastiCache, aplicação e worker rodando lá"); postmortem (linhas 27–32, infra em 2022); #arquitetura (linha 159, atualização do RDS em 2024).
- **Porquê:** **nenhum**. **Alternativas:** **nenhuma**. Cuidado: em 2020 o Rafael disse "não vou abrir conta na aws só pra ter fila. se um dia a gente for pra lá a gente revê" (#arquitetura 28); isso **não** é motivo da migração.
- **Relações:** substitui C.
- **Lacunas:** por que AWS, quando foi decidido, o que mais foi avaliado.

## J1. Anexos no S3 com download por URL pré-assinada

- **Data candidata:** 2021-08-10 (discussão e `72295a3` no mesmo dia).
- **Commits:** `72295a3` (2021-08-10, disco S3 e S3 local no compose), `1eec607` (2021-08-11, `app/Anexos/ArmazenamentoAnexos.php`), `220dd2e` (2021-08-12, `app/Console/Commands/MigrarAnexosParaS3.php`), `6ac7756` (2021-08-24, content-type).
- **Arquivos:** `app/Anexos/ArmazenamentoAnexos.php`, `config/filesystems.php`, `app/Http/Controllers/AnexoController.php`.
- **Rastros:** #arquitetura (linhas 113–132).
- **Porquê:** com a 2ª instância atrás do balanceador o upload caía numa e o download na outra (113–116); URL pré-assinada curta, arquivo nunca público (121); bucket sem acesso público, criptografado, role só com put/get (123).
- **Alternativas:** tirar a 2ª instância (119, paliativo). Nenhuma outra (ex.: disco compartilhado) registrada.
- **Lacunas:** alternativas ao S3.
- **Nota:** o S3 local de dev começou como minio (#arquitetura 125, `72295a3`) e virou `adobe/s3mock` em `23ac85a` (2025-07-08).

## J2. Sessão no Redis

- **Data candidata:** 2021-08-10. Alternativa: 2021-08-17 (`4e96d46`).
- **Commits:** `4e96d46` (2021-08-17, `config/session.php`, `config/cache.php`, `.env.example`).
- **Arquivos:** `config/session.php`.
- **Rastros:** #arquitetura (linhas 118, 122, 126, 131).
- **Porquê:** sessão em arquivo se perdia ao trocar de instância (118); Redis já existia no ElastiCache (122).
- **Alternativas:** **nenhuma registrada** (sessão "grudada" na instância não aparece).
- **Lacunas:** alternativas.
- **Nota para a Fase 2:** "sessão é só SESSION_DRIVER=redis" (126) sugere configuração; por outro lado é o que torna a aplicação sem estado. Decidir pelos 3 Es; se ficar, é ADR separada de J1.

## L. Criptografia de campo (CPF, notas clínicas) + `cpf_hash`

- **Data candidata:** 2022-05-04 (resposta do Rafael dentro de `email-dpo`). Alternativas: 2022-05-03 (e-mail da DPO), 2022-05-10 (`1be1d22`).
- **Commits:** `1be1d22` (2022-05-10, casts em `app/Models/Paciente.php` e `app/Models/Agendamento.php`), `98ff77d` (2022-05-12, `app/Criptografia/HashCpf.php`), `1896d92` (2022-05-17, `app/Console/Commands/CriptografarDadosPacientes.php`), `0b019de` (2022-05-24, testes).
- **Arquivos:** `app/Criptografia/HashCpf.php`, `app/Console/Commands/CriptografarDadosPacientes.php`, `database/migrations/2022_05_12_110000_add_cpf_hash_to_pacientes_table.php`.
- **Rastros:** email-dpo (linhas 16–31, 52, 65); ata-tenancy (linhas 64–72).
- **Porquê:** com a unificação, a separação física some; dado de saúde e CPF precisam estar ilegíveis fora da aplicação (email-dpo 16–21); busca por CPF continua com hash com chave (23); unificar só depois disso (25).
- **Alternativas:** depender só da criptografia em repouso do RDS, descartada: não protege contra consulta nem acesso pela aplicação (19–21).
- **Decisores:** Rafael Lima, por orientação da DPO Paula Mendes.
- **Relações:** K depende de L (ata-tenancy 64–72).
- **Lacunas:** nenhuma.

## K. Schema único com `tenant_id` e escopo global

- **Data candidata:** 2022-05-20.
- **Commits:** `396964c` (2022-06-07, `app/Tenancy/BelongsToTenant.php`, `app/Tenancy/TenantScope.php`, `app/Tenancy/TenantContext.php`), `e75b0d0` (2022-06-08, `app/Http/Middleware/IdentificarTenant.php`), `08fab1a` (2022-06-09, `database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`), `f60eb60` (2022-06-14, `app/Console/Commands/UnificarSchemas.php`), `f61f605` (2022-06-21, `tests/Feature/Tenancy/IsolamentoEntreClinicasTest.php`), `827b1b7` (2022-06-28, remove schema por clínica), `9356b12` (2022-07-12, tenant pelo dono do token), `d7a7363` (2022-08-09, remove comandos de migração já executados).
- **Arquivos:** os acima.
- **Rastros:** postmortem (linhas 53–58 e 80); ata-tenancy (linhas 14–72); email-dpo (25–31); #arquitetura (linha 147, janela de sábado concluída).
- **Porquê:** tempo de migration crescendo com o número de clínicas e estado misto durante o deploy (ata-tenancy 16–17, 55).
- **Alternativas:** (a) migrations em paralelo por schema (23–27); (b) um banco por clínica (29–33); (c) schema único com RLS do Postgres (35–44); (d) escolhida (46–55).
- **Riscos registrados:** consulta fora do escopo global (`DB::table`, `withoutGlobalScopes`), mitigada por testes de isolamento e revisão (57–60).
- **Plano × código** (achado do `adr-map`, conferido): a ata (linha 52) previa o tenant identificado "do token, na API" e "os jobs carregam o `tenant_id` no payload". A API identificou o tenant por cabeçalho (`app/Http/Middleware/IdentificarTenantPorCabecalho.php`, criado em `827b1b7`) e passou ao dono do token 14 dias depois (`9356b12`), alinhando-se à ata. Já o job perdeu o `tenantId` em `827b1b7` e o worker não ativa o `TenantContext`; o `TenantScope` só filtra com contexto ativo. **Correção da revisão adversária:** em `827b1b7`, o `app/Console/Commands/EnfileirarLembretes.php` consultava os agendamentos de todas as clínicas de uma vez, sem filtro por `tenant_id`; o laço por clínica com filtro só entrou no hotfix `81c9949` (2022-11-08). No HEAD, o isolamento dos lembretes depende desse filtro explícito. Registrar na ADR como fato de implementação, sem juízo; o risco vai para o HLD.
- **Consequências nas fontes:** migration roda uma vez só; RDS menor como efeito colateral (62); bug de fuso nos lembretes introduzido na reescrita da unificação (#geral 30–32).
- **Relações:** substitui D; depende de L.
- **Divergência:** #geral (linha 103) diz "a unificação do banco foi pra economizar no RDS" (Helena, 2023-10-17), confirmada de passagem pelo Thiago (104). A ata (linha 62) diz que economia **não foi motivo** e que o Rafael pediu para não vender a mudança assim. **Fonte adotada: a ata**: escrita no dia da decisão por quem decidiu (participantes na linha 7, sem a Helena), com a frase explícita; a mensagem de 2023 é lembrança de quem não estava na reunião, e o Thiago confirma a queda de custo, não o motivo.
- **Lacunas:** nenhuma.

## M. WhatsApp Cloud API como canal principal, SMS de fallback, com opt-in

- **Data candidata:** 2023-09-12 (anúncio e `16d93d2` no mesmo dia).
- **Commits:** `174d1ba` (2023-09-05, `app/Lembretes/Canais/WhatsAppCloud.php`), `e1dc55f` (2023-09-06, `database/migrations/2023_09_06_104000_add_aceita_whatsapp_to_pacientes_table.php`), `16d93d2` (2023-09-12, `app/Lembretes/CanalComFallback.php`, `app/Lembretes/FabricaDeCanais.php`), `0e38e8f` (2023-09-19, testes do fallback).
- **Arquivos:** `app/Lembretes/CanalComFallback.php`, `app/Lembretes/FabricaDeCanais.php`, `config/lembretes.php`.
- **Rastros:** #geral (linhas 85–97); #arquitetura (linhas 49–50 e 55, o desejo de 2020).
- **Porquê:** piloto de 40 clínicas: faltas de 18% para 11% (87); SMS caro e pouco lido (94); Cloud API direta: sem custo extra por mensagem nem intermediário guardando dado de paciente (96–97).
- **Alternativas:** ficar só no SMS (93–94); BSP (95–96).
- **Relações:** emenda G2; depende de G1.
- **Lacunas:** nenhuma.

---

## Candidatos que não pedem ADR (para o índice)

| Candidato | Evidência | Por que fica de fora (3 Es) |
|---|---|---|
| Remoção do `EmailCanal` | `5b4aca3` (2023-12-05); `16d93d2` (`FabricaDeCanais` sem e-mail desde 2023-09-12); #geral (linha 86, "sai SMS como antes") | limpeza de código que não era mais alcançado desde 2023-09-12; o SMS já era o canal "de antes". Não há decisão nova. (Quando exatamente o e-mail deixou de ser usado em todas as clínicas as fontes não dizem: o `LEMBRETES_CANAL=sms` de `ecca671` é só o `.env.example`.) |
| php-cs-fixer → Pint | `d179407`, `97ab0bf`; #geral (linhas 49–53) | ferramenta de formatação, não estrutural |
| Upgrades de Laravel/PHP e de versão de Postgres/Redis | `5f57d55`, `2069974`, `9cae2ef`, `40d1dc9`, `ea99585`, `3962b4f`, `c83bd4a` | manutenção, não muda a arquitetura |
| Ajuste de `timeout`/`tries`/`backoff` dos jobs | `83763e2`; #arquitetura (linhas 162–166) | calibração de configuração dentro de F |
| Busca com Scout + Meilisearch (teste revertido) | `a08461f`, `0494bd3`, `8629f57`, reverts `a9de541`, `307e564`, `c99efbb`; #geral (linhas 66–81) | experimento de duas semanas, nunca estável ("era pra isso que servia o teste", 79) |
| Tenant da API pelo dono do token | `9356b12`; `app/Http/Middleware/IdentificarTenantPorCabecalho.php` (criado em `827b1b7`, removido em `9356b12`); ata-tenancy (linha 52) | correção ("fix(api)") que leva a implementação de K ao que a ata já previa; não é decisão nova |
| Lock pessimista + 409 na marcação pela API | `7be0a67` (`lockForUpdate` em `app/Http/Controllers/Api/V1/AgendamentoController.php`) | correção de concorrência num endpoint, sem rastro; detalhe de implementação |
| Testes de isolamento entre clínicas | `f61f605`, `e5cb391`; ata-tenancy (linhas 57–60) | mitigação registrada dentro de K, não decisão separada |
| Anexos em disco local (2019) | `33e9bfb`; arquitetura-2019 (linha 55) | padrão do framework, sem discussão; não é evidente como decisão |
| Janela de deploy, congelamento de fim de ano | postmortem (Ações); #geral (linha 124) | processo, não arquitetura |
| Convenção de branch, `composer.lock` versionado | #arquitetura (linhas 108–109 e 156) | prática de time |
| Extrair `Disponibilidade` para serviço | `e3b2252`, `8cd4f7d` | refatoração interna (LLD) |
| Evento de mudança de status + listener | `8aad4ed`, `9c5c3ab` | desenho interno, sem rastro |
| Ambiente de dev (minio → s3mock, tag fixa, banco de testes, entrypoint) | `23ac85a`, `989d7cc`, `5bedfc9`, `eff7ee9` | ferramental local |
| Correção do fuso dos lembretes | `81c9949`; #geral (linhas 30–37) | correção de bug |

## Fontes erradas ou desatualizadas (registrar no HLD, não corrigir)

- `docs/ARQUITETURA.md` (2019): sessão em arquivo (59), anexos em disco local (55), lembrete por e-mail síncrono via SMTP (18, 49–51), schema por clínica e `DefinirSchemaTenant` (21–36), mailhog e `scripts/deploy.sh` (65), "pacientes não acessam o sistema" (9), GraphQL e microsserviço de agenda como próximos passos (69–70).
- #arquitetura (linha 125) fala em minio no compose de dev; desde `23ac85a` é `adobe/s3mock`.
- #geral (linha 103): motivo da unificação contrariado pela ata (ver K).
- O caminho storage/app/anexos aparece nos rastros (arquitetura-2019 55, #arquitetura 116 e 125) mas **nunca** foi versionado: não citar como caminho numa ADR (o script de conferência acusa). Já `storage/framework/sessions` existe no histórico (a pasta é versionada com um `.gitignore` dentro).

## Achados para o HLD (não são ADR)

Vindos do `adr-map` e conferidos no código do HEAD:

- Worker sem `TenantContext`: `app/Jobs/EnviarLembreteAgendamento.php` só recebe `agendamentoId`; `app/Tenancy/TenantScope.php` só filtra com contexto ativo.
- Tokens do Sanctum sem expiração: `'expiration' => null` em `config/sanctum.php`, embora exista a coluna `expires_at` (`database/migrations/2023_07_11_140500_add_expires_at_to_personal_access_tokens_table.php`).
- Papéis (`admin`, `recepcao`, `profissional`) sem policies nem gates: `app/Providers/AuthServiceProvider.php` vazio; só o helper `ehAdmin()` em `app/Models/User.php`.
- Ações do postmortem sem evidência no código, exceto o log de tempo por schema (`d2bbdab`).
- Produção (AWS, balanceador, RDS, ElastiCache, S3) só aparece nos rastros: não há IaC nem pipeline no repositório.

## Perguntas para a Fase 2

1. G1 e G2 são duas decisões? (tendência: sim; G1 é o ponto de extensão, G2 a troca de canal)
2. J2 é decisão estrutural ou configuração?
3. B, C, S e E: ADR com `Needs Input` ou fora? Quais cortar para ficar em 16?
4. H2 é emendada por K (tenant pelo token) ou isso é só implementação de K?
5. Data de L: 2022-05-03, 2022-05-04 ou 2022-05-10?
