# ADR-008: SMS pelo Twilio como canal dos lembretes

- **Status:** Accepted
- **Data:** 2020-03-10
- **Decisores:** Rafael Lima (CTO), Helena Duarte (CEO), com Juliana Prado e Marcos Teixeira
- **Relações:** amended by [ADR-016](ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md)

## Contexto

Em 2020-03-10 a Helena relatou que seis clínicas diziam a mesma coisa: o paciente não lê e-mail. A Odonto Vila Mariana mediu as faltas, que subiram para 22% em fevereiro. As clínicas pediam SMS, e muitas pediam WhatsApp (`contexto/slack/arquitetura.md`, linhas 46–49).

## Opções consideradas

1. **Continuar só no e-mail, mudando texto e horário**, por exemplo 24 horas antes e de novo 2 horas antes. Proposta pelo Marcos e descartada: "o paciente não abre o e-mail, não é questão de horário" (`contexto/slack/arquitetura.md`, linhas 51–53).
2. **WhatsApp.** A Juliana avaliou que o WhatsApp oficial era "bem burocrático", enquanto o SMS dava para fazer rápido (linhas 49–50). Ficou para depois.
3. **SMS por um provedor externo** (linhas 53–54).

## Decisão

Opção 3: "ficar só no e-mail não resolve as faltas. vamos de SMS" (`contexto/slack/arquitetura.md`, linha 53). O provedor é o Twilio: "provedor externo, não vou inventar nada. olhei o Twilio, API simples e tem número brasileiro" (linha 54). O SMS fica atrás da interface da [ADR-007](ADR-007-interface-canal-lembrete.md). O plano era um canal só para todas as clínicas, configurado no arquivo de ambiente (linha 59; `LEMBRETES_CANAL=sms` no `.env.example` desde `ecca671`).

O SMS entrou em produção primeiro nas três clínicas parceiras, e a expansão para as demais estava prevista para a semana seguinte, "se não aparecer problema" (linha 65). Em 2023, o SMS era o canal "de antes": "sem aceite, ou se a mensagem falhar, sai SMS como antes" (`contexto/slack/geral.md`, linha 86).

> **Needs Input:** as fontes não registram quando o e-mail deixou de ser usado como canal de lembrete em todas as clínicas.

## Consequências

### Positivas

- O sistema passou a atender o pedido das clínicas por SMS (`contexto/slack/arquitetura.md`, linhas 46–49), com um provedor de API simples e número brasileiro (linha 54).

> **Needs Input:** as fontes não registram o efeito do SMS sobre as faltas logo depois da troca. O único número com SMS é de 2023: 18% de faltas nas clínicas do piloto do WhatsApp, antes da troca (`contexto/slack/geral.md`, linhas 87 e 94).

### Negativas

- Custo por mensagem: "uns centavos" em 2020 (`contexto/slack/arquitetura.md`, linhas 63–64) e "caro por mensagem" na avaliação de 2023 (`contexto/slack/geral.md`, linha 94).
- Dependência de um provedor externo. Em 2024, a instabilidade do Twilio deixou jobs de lembrete presos e alguns repetidos (`contexto/slack/arquitetura.md`, linha 162).

### Emenda

Em 2023-09-12, o WhatsApp passou a ser o canal principal, e o SMS ficou como fallback para quem não aceitou o WhatsApp ou quando a mensagem falha ([ADR-016](ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md)).

## Evidências

- **Commits:** `8aad430` (2020-03-12, canal de SMS pelo Twilio), `ecca671` (2020-03-16, configuração dos lembretes no arquivo de ambiente), `13eb367` (2020-09-09, telefone sem DDD no SMS), `16d93d2` (2023-09-12, SMS como fallback).
- **Arquivos:** `app/Lembretes/Canais/SmsTwilio.php`, `config/lembretes.php`, `.env.example`.
- **Rastros:** `contexto/slack/arquitetura.md` (linhas 46–65 e 162); `contexto/slack/geral.md` (linhas 85–87 e 94).
