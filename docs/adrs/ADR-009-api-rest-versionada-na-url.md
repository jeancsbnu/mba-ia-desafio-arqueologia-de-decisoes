# ADR-009: API REST no monólito, com a versão na URL

- **Status:** Accepted
- **Data:** 2021-02-17
- **Decisores:** Rafael Lima (CTO) e Beatriz Nogueira (proposta), com Marcos Teixeira
- **Relações:** relates to [ADR-001](ADR-001-monolito-laravel-com-telas-em-blade.md)

## Contexto

Em 2021-02-17, o Rafael e a Beatriz fecharam o escopo da primeira versão do app do paciente: ver horários livres, marcar, ver os agendamentos e cancelar (`contexto/slack/arquitetura.md`, linha 80). Até ali o sistema era todo Blade ([ADR-001](ADR-001-monolito-laravel-com-telas-em-blade.md)), e a API ficaria "no mesmo monolito, em routes/api.php" (linha 82).

A Beatriz trouxe a restrição que guiou o formato: app de loja não permite forçar atualização, e há pacientes que ficam meses com a versão antiga instalada. Por isso, a API não pode quebrar contrato (linhas 83–84).

## Opções consideradas

1. **REST com a versão na URL** (`/api/v1/...`), proposta pela Beatriz (linha 83).
2. **Versão no cabeçalho**, levantada pelo Marcos: "versão no header não seria mais "correto"?" (linha 85).

> **Needs Input:** o `docs/ARQUITETURA.md` de 2019 previa, nos próximos passos, um app em React Native consumindo uma **API GraphQL** (linha 69). A discussão de 2021 não menciona GraphQL. Falta saber se ele chegou a ser considerado e por que o plano de 2019 foi abandonado.

## Decisão

Opção 1, dentro do próprio monólito: "vai de URL. simples" (linha 87). Se o contrato precisar mudar muito, nasce uma `/api/v2`, e a v1 continua viva até os usuários atualizarem (linha 84). A escolha da URL sobre o cabeçalho foi por ser "mais fácil de enxergar no log e de rotear. e no app é só a base url" (linha 86). A decisão foi fechada junto com a autenticação: "fechado: REST, /api/v1, Sanctum com um token por dispositivo" (linha 93; ver [ADR-010](ADR-010-autenticacao-do-app-com-sanctum.md)).

## Consequências

### Positivas

- A `/api/v1` entrou em produção em 2021-03-24 (linha 100).
- O upgrade para o Laravel 10, em 2023, não mudou nada da API "pra fora" (linhas 155–156).
- O app 3.0, de 2023, "continua usando /api/v1, não precisou de v2" (linha 157).

### Negativas

- O contrato da v1 não pode quebrar enquanto houver app antigo instalado; uma mudança incompatível exige manter duas versões no ar (linhas 83–84).

## Evidências

- **Commits:** `4381c6b` (2021-03-02, instala o Sanctum), `e75f608` (2021-03-04, cria o grupo `v1` em `routes/api.php` com a rota de login), `c1f87bc` (2021-03-09, horários livres), `5d1b376` (2021-03-11, agendamentos do paciente), `b267361` (2021-03-17, cancelamento pelo app), `4f09b9c` (2021-03-23, testes da v1).
- **Arquivos:** `routes/api.php`, `app/Http/Controllers/Api/V1/HorarioController.php`, `app/Http/Controllers/Api/V1/AgendamentoController.php`.
- **Rastros:** `contexto/slack/arquitetura.md` (linhas 80–87, 93, 100 e 155–157); `docs/ARQUITETURA.md` (linha 69).
