# ADR-016: WhatsApp pela Cloud API da Meta como canal principal, com fallback para SMS

- **Status:** Accepted
- **Data:** 2023-09-12
- **Decisores:** Rafael Lima (CTO, anúncio), com Marcos Teixeira, Juliana Prado e Beatriz Nogueira
- **Relações:** amends [ADR-008](ADR-008-sms-via-twilio-para-lembretes.md); depends on [ADR-007](ADR-007-interface-canal-lembrete.md)

## Contexto

As clínicas pediam WhatsApp desde 2020. Na época ele foi adiado por ser "bem burocrático" ([ADR-008](ADR-008-sms-via-twilio-para-lembretes.md); `contexto/slack/arquitetura.md`, linhas 49–50 e 55). Em julho e agosto de 2023, um piloto com 40 clínicas usou WhatsApp nos lembretes, e as faltas caíram de 18% para 11% (`contexto/slack/geral.md`, linha 87).

## Opções consideradas

1. **Ficar só no SMS.** O Thiago perguntou por que não, "já que funcionava". O Rafael respondeu que "o SMS é o 18% do piloto. é caro por mensagem e paciente lê muito menos que whatsapp" (linhas 93–94).
2. **WhatsApp por um BSP**, um intermediário entre o sistema e a Meta, que o Thiago achava "o caminho mais comum" (linha 95). Descartado: o time olhou dois BSPs, que "cobram por mensagem em cima do que a meta já cobra, e seria mais um intermediário guardando dado de paciente" (linha 96).
3. **WhatsApp direto pela Cloud API da Meta:** "template aprovado no gerenciador da Meta e uma chamada HTTP por lembrete" (linha 97).

## Decisão

Opção 3, anunciada em 2023-09-12 (linhas 85–86):

- o WhatsApp é o canal principal dos lembretes em todas as clínicas;
- ele só vai para paciente com `aceita_whatsapp` marcado;
- sem o aceite, ou se a mensagem falhar, sai SMS como antes.

O canal entrou como mais uma implementação do `CanalLembrete` ([ADR-007](ADR-007-interface-canal-lembrete.md)), dentro de uma cadeia que tenta o WhatsApp e cai para o SMS (linha 90). O aceite fica no cadastro do paciente no painel e chegaria ao app numa versão seguinte (linha 92).

Emenda a [ADR-008](ADR-008-sms-via-twilio-para-lembretes.md): o SMS deixa de ser o canal de todos e passa a fallback.

## Consequências

### Positivas

- No piloto, as faltas caíram de 18% para 11% (linha 87).
- Sem custo de intermediário e sem mais um terceiro guardando dado de paciente (linha 96).
- Graças à interface de canal, "quase não mexemos no job" (linha 90).

### Negativas

- O envio depende de um template aprovado no gerenciador da Meta (linha 97).
- O WhatsApp exige aceite do paciente. Sem ele, o lembrete continua saindo por SMS, com o custo maior por mensagem e a leitura menor que motivaram a mudança (linhas 86 e 94).
- O aceite pelo app ficou para uma versão futura (linha 92).

## Evidências

- **Commits:** `174d1ba` (2023-09-05, canal de WhatsApp pela Cloud API), `e1dc55f` (2023-09-06, opt-in de WhatsApp no cadastro do paciente), `16d93d2` (2023-09-12, WhatsApp como canal principal com fallback para SMS), `0e38e8f` (2023-09-19, testes do fallback).
- **Arquivos:** `app/Lembretes/Canais/WhatsAppCloud.php`, `app/Lembretes/CanalComFallback.php`, `app/Lembretes/FabricaDeCanais.php`, `config/lembretes.php`, `database/migrations/2023_09_06_104000_add_aceita_whatsapp_to_pacientes_table.php`.
- **Rastros:** `contexto/slack/geral.md` (linhas 85–97); `contexto/slack/arquitetura.md` (linhas 49–50 e 55).
