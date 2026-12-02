# ADR-013: Sessão do painel no Redis

- **Status:** Accepted
- **Data:** 2021-08-10
- **Decisores:** Rafael Lima (CTO), com Thiago Fonseca
- **Relações:** depends on [ADR-006](ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md); relates to [ADR-012](ADR-012-anexos-no-s3-com-url-pre-assinada.md)

## Contexto

A sessão do painel era a padrão do Laravel, em arquivo, no disco do servidor (`docs/ARQUITETURA.md`, linha 59). Em 2021-08-10, no mesmo incidente dos anexos ([ADR-012](ADR-012-anexos-no-s3-com-url-pre-assinada.md)), havia reclamações de "gente sendo deslogada do nada". Com a segunda instância atrás do balanceador, quem trocava de instância perdia a sessão (`contexto/slack/arquitetura.md`, linhas 117–118).

## Opções consideradas

1. **Voltar a uma instância só**, como paliativo (linha 119).
2. **Guardar a sessão no Redis** (linha 122).

> **Needs Input:** as fontes não registram outras alternativas para manter a sessão entre instâncias.

## Decisão

Opção 2: "no mesmo movimento a sessão vai pro Redis, que a gente já tem no ElastiCache" (linha 122). A mudança é de configuração e reaproveita a conexão Redis da fila ([ADR-006](ADR-006-fila-redis-com-worker-dedicado-para-lembretes.md)): "sessão é só SESSION_DRIVER=redis, usa a conexão que já existe" (linha 126). O mesmo commit passou o cache para o Redis.

## Consequências

### Positivas

- A sessão deixou de depender da instância, e as duas instâncias voltaram ao balanceador (linha 131).
- Nenhum serviço novo: o Redis da fila foi reaproveitado (linha 126).

### Negativas

- O mesmo Redis passou a guardar fila, cache e sessão (`config/session.php`, `config/cache.php`, `config/queue.php`).

> **Needs Input:** as fontes não registram efeitos negativos observados depois da mudança.

## Evidências

- **Commits:** `4e96d46` (2021-08-17, sessões no Redis).
- **Arquivos:** `config/session.php`, `config/cache.php`, `.env.example`, `storage/framework/sessions` (sessão em arquivo, antes da mudança).
- **Rastros:** `contexto/slack/arquitetura.md` (linhas 117–119, 122, 126 e 131); `docs/ARQUITETURA.md` (linha 59).
