# ADR-010: Autenticação do app do paciente com Laravel Sanctum

- **Status:** Accepted
- **Data:** 2021-02-17
- **Decisores:** Rafael Lima (CTO), Beatriz Nogueira, Juliana Prado
- **Relações:** depends on [ADR-009](ADR-009-api-rest-versionada-na-url.md)

## Contexto

A API do app do paciente ([ADR-009](ADR-009-api-rest-versionada-na-url.md)) precisava autenticar o paciente. O painel usava a sessão padrão do Laravel, e só a equipe da clínica fazia login (`docs/ARQUITETURA.md`, linha 59).

## Opções consideradas

1. **JWT com a biblioteca tymon/jwt-auth**, proposto pela Beatriz, que já usava a biblioteca no emprego anterior (`contexto/slack/arquitetura.md`, linha 88).
   - A Juliana apontou que JWT stateless é difícil de revogar: "paciente perde o celular, clínica bloqueia o paciente, como derruba o token?" (linha 89).
   - Para revogar, a Beatriz sugeriu uma blacklist no cache ou um token curto com refresh (linha 90).
2. **Laravel Sanctum**: "token opaco guardado no banco, revogar é apagar a linha" (linha 91).

## Decisão

Opção 2, com um token por dispositivo: "fechado: REST, /api/v1, Sanctum com um token por dispositivo" (linha 93).

- O JWT foi descartado porque, com blacklist ou refresh, "a gente reinventa sessão em cima de jwt" (linha 91).
- A Beatriz acrescentou que o Sanctum "é oficial do laravel, menos uma dependência de terceiro" (linha 92).

## Consequências

### Positivas

- Pelo desenho escolhido, revogar o acesso de um paciente ou de um aparelho é apagar o token correspondente (linha 91).
- Uma dependência de terceiro a menos (linha 92).

### Negativas

- Com o schema por clínica em vigor ([ADR-004](ADR-004-um-schema-por-clinica.md)), a tabela de tokens ficou no schema de cada clínica. O app passou a mandar o slug da clínica no login e no cabeçalho `X-Clinica`, para o middleware ajustar o `search_path` antes do Sanctum (linhas 94–95). Depois da unificação do banco ([ADR-015](ADR-015-schema-unico-com-tenant-id.md)), a clínica passou a ser identificada pelo dono do token (`9356b12`).

### Situação no HEAD

- Os tokens não têm expiração configurada: `'expiration' => null` em `config/sanctum.php`.
- A API não expõe rota para revogar token: `routes/api.php` tem só o login (POST /auth/token) e as rotas de horários e agendamentos.

## Evidências

- **Commits:** `4381c6b` (2021-03-02, instala o Sanctum), `e75f608` (2021-03-04, login do paciente por token), `9356b12` (2022-07-12, tenant identificado pelo dono do token).
- **Arquivos:** `config/sanctum.php`, `app/Http/Controllers/Api/V1/AuthController.php`, `routes/api.php`, `database/migrations/2019_12_14_000001_create_personal_access_tokens_table.php`.
- **Rastros:** `contexto/slack/arquitetura.md` (linhas 88–95); `docs/ARQUITETURA.md` (linha 59).
