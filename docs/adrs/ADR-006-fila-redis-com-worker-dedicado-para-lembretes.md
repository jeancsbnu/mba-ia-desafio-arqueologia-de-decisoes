# ADR-006: Fila no Redis com worker dedicado para os lembretes

- **Status:** Accepted
- **Data:** 2020-02-12
- **Decisores:** Rafael Lima (CTO), Marcos Teixeira, Juliana Prado
- **Relações:** relates to [ADR-003](ADR-003-producao-em-uma-vps-unica.md)

## Contexto

Desde o MVP, o comando `lembretes:enviar` rodava pelo cron a cada 10 minutos, buscava os agendamentos das próximas 24 horas e enviava o e-mail na hora, de forma síncrona. Em 2019 o Rafael tinha aceitado isso como provisório: "por enquanto síncrono mesmo, são 3 clínicas" (`contexto/slack/arquitetura.md`, linhas 7–8).

Em 2020-02-11, a Clínica Movimento reclamou de pacientes recebendo o lembrete duas ou três vezes. O comando tinha levado 14 minutos para rodar e, como o cron o chamava a cada 10, uma execução começava antes de a anterior terminar e as duas pegavam os mesmos agendamentos. O envio síncrono, com uma conexão SMTP por e-mail, ficava lento à tarde (linhas 12–16).

## Opções consideradas

1. **Só `withoutOverlapping` no agendamento.** Resolve a duplicação, mas a execução seguinte só pula e os lembretes atrasam: "resolve a duplicação, não o tempo" (linhas 17–18).
2. **Fila com o driver `database`.** É o mais fácil, só pede a tabela `jobs`. Descartada porque o polling e o lock do worker na tabela pesariam no Postgres, "que já fica apertado na VPS de tarde" ([ADR-003](ADR-003-producao-em-uma-vps-unica.md)), e porque não estava claro em que schema a tabela ficaria (linhas 24–26).
3. **Fila no SQS.** Descartada porque o sistema não estava na AWS: "não vou abrir conta na aws só pra ter fila. se um dia a gente for pra lá a gente revê" (linhas 27–28).
4. **Fila no Redis com um worker em contêiner separado** (linhas 29–31).

## Decisão

Opção 4, com o `withoutOverlapping` junto (linha 19):

- o comando passa a ser `lembretes:enfileirar`: só seleciona o que tem de sair e despacha um job por lembrete;
- o job `EnviarLembreteAgendamento` vai para a fila `notificacoes`, separada da `default` "pq vai ter outras coisas lá" (linha 32);
- uma trava no cache por agendamento impede despachar o mesmo lembrete duas vezes se o worker atrasar (linhas 34–35);
- as falhas ficam na tabela `failed_jobs`.

## Consequências

### Positivas

- O `lembretes:enfileirar` passou a rodar em 3 segundos (`contexto/slack/arquitetura.md`, linha 43), e no dia seguinte à entrada da fila não havia "nenhuma reclamação de duplicado" (linha 44).
- No incidente de 2022-04-12, os jobs de lembrete ficaram no Redis e puderam ser reprocessados (`docs/postmortems/2022-04-12-deploy-travado.md`, linha 68).

### Negativas

- Mais dois componentes para operar: o Redis e o contêiner do worker, mantido no ar por supervisor (`contexto/slack/arquitetura.md`, linhas 29 e 42).
- Os tempos limite do job e do worker precisam ficar alinhados. Em 2024, com o provedor de SMS instável, o worker matava o job antes do fim, o job voltava para a fila e às vezes o SMS já tinha saído (`contexto/slack/arquitetura.md`, linhas 162–166). Os limites foram recalibrados em `83763e2`.

## Evidências

- **Commits:** `2187466` (2019-06-04, envio síncrono original), `e4cf1d5` (2020-02-12, Redis e worker no compose), `2fb26b9` (2020-02-13, job de envio), `d79772d` (2020-02-17, `lembretes:enviar` vira `lembretes:enfileirar`), `6252025` (2020-02-19, tabela de failed jobs), `8142e75` (2020-02-27, evita lembrete duplicado na fila), `83763e2` (2024-03-12, timeout, tries e backoff).
- **Arquivos:** `app/Console/Commands/EnviarLembretes.php` (removido em `d79772d`), `app/Console/Commands/EnfileirarLembretes.php`, `app/Jobs/EnviarLembreteAgendamento.php`, `app/Console/Kernel.php`, `config/queue.php`, `docker-compose.yml`.
- **Rastros:** `contexto/slack/arquitetura.md` (linhas 7–8, 12–44 e 162–166); `docs/ARQUITETURA.md` (linhas 49–51); `docs/postmortems/2022-04-12-deploy-travado.md` (linha 68).
