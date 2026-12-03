# ADR-007: Interface `CanalLembrete` para os canais de lembrete

- **Status:** Accepted
- **Data:** 2020-03-10
- **Decisores:** Rafael Lima (CTO), com Helena Duarte, Juliana Prado e Marcos Teixeira

## Contexto

Em 2020-03-10 o time decidiu adotar SMS nos lembretes ([ADR-008](ADR-008-sms-via-twilio-para-lembretes.md)). Na mesma conversa, a Helena pediu: "um dia vai ter WhatsApp, deixa preparado" (`contexto/slack/arquitetura.md`, linha 55). Até então, o job de envio chamava diretamente o e-mail do Laravel (`app/Mail/LembreteConsulta.php`).

## Opções consideradas

1. **O job chamar o provedor de SMS diretamente**, como fazia com o e-mail. A opção aparece só pela negação: "então o job não chama o Twilio direto" (`contexto/slack/arquitetura.md`, linha 56).
2. **Uma interface de canal**, com cada canal como uma implementação (`contexto/slack/arquitetura.md`, linhas 56–57).

Sobre quem escolhe o canal, a Juliana perguntou se seria a clínica, nas configurações (`contexto/slack/arquitetura.md`, linha 58). O Rafael respondeu: "por enquanto simples: um canal pra todo mundo, configurado no .env" (linha 59).

> **Needs Input:** as fontes não registram outras alternativas de desenho. Para deixar a escolha por clínica para depois, a única justificativa registrada é "por enquanto simples" (linha 59).

## Decisão

Opção 2. O job depende de uma interface `CanalLembrete`, com `enviar($paciente, $mensagem)`. O e-mail virou uma implementação dela (`EmailCanal`), e o SMS é outra: "quando vier whatsapp é só mais uma" (`contexto/slack/arquitetura.md`, linhas 56–57).

No commit da interface (`850b301`), o container de serviços do Laravel liga a interface fixamente ao `EmailCanal` (`app/Providers/AppServiceProvider.php`). A escolha do canal por configuração, um só para todas as clínicas, entra com o canal de SMS e a configuração no arquivo de ambiente (`8aad430`, `ecca671`).

## Consequências

### Positivas

- Em 2023, o WhatsApp entrou "como mais uma implementação do `CanalLembrete`, com uma cadeia que tenta o whatsapp e cai pro sms. quase não mexemos no job" (`contexto/slack/geral.md`, linha 90). A Juliana registrou: "a interface de 2020 se pagou" (linha 91). Ver [ADR-016](ADR-016-whatsapp-como-canal-principal-com-fallback-sms.md).
- Ficou possível ter um canal que só escreve no log, usado em desenvolvimento (`8e6ba6a`, `app/Lembretes/Canais/LogCanal.php`).

### Negativas

- O canal é o mesmo para todas as clínicas. A escolha por clínica, levantada pela Juliana, não foi feita (`contexto/slack/arquitetura.md`, linhas 58–59).

## Evidências

- **Commits:** `850b301` (2020-03-10, interface de canal para os lembretes), `8aad430` (2020-03-12, canal de SMS e escolha do canal por configuração), `ecca671` (2020-03-16, configuração dos lembretes no arquivo de ambiente), `8e6ba6a` (2020-07-08, canal de log em desenvolvimento), `16d93d2` (2023-09-12, cadeia de canais com fallback).
- **Arquivos:** `app/Lembretes/CanalLembrete.php`, `app/Lembretes/Canais/EmailCanal.php` (removido em `5b4aca3`), `app/Mail/LembreteConsulta.php` (removido em `850b301`), `app/Providers/AppServiceProvider.php`, `app/Lembretes/Canais/LogCanal.php`.
- **Rastros:** `contexto/slack/arquitetura.md` (linhas 55–60); `contexto/slack/geral.md` (linhas 90–91).
