# ADR-001: Monólito Laravel com telas renderizadas em Blade

- **Status:** Accepted
- **Data:** 2019-04-01
- **Decisores:** Rafael Lima (CTO) e Juliana Prado (desenvolvedora), com Helena Duarte (CEO)
- **Relações:** relates to [ADR-009](ADR-009-api-rest-versionada-na-url.md)

## Contexto

A Horalis nasceu como MVP para três clínicas parceiras (Clínica Movimento, Odonto Vila Mariana e Clínica Integrar), com agenda por profissional, cadastro de pacientes, marcação pela recepção, lembrete por e-mail e um relatório simples. O prazo era de **três meses**, com as parceiras em produção no começo de julho; a Helena reforçou que ele era inegociável, porque a primeira mensalidade começava a contar em julho. O time técnico era de duas pessoas, Rafael e Juliana (`contexto/atas/2019-04-02-kickoff-tecnico.md`, linhas 20–28).

A escolha aparece primeiro no código. Em 2019-04-01, o Rafael criou o projeto em Laravel 5.8 e, no mesmo dia, removeu o front-end do esqueleto com a mensagem "remove frontend do skeleton, vamos de blade puro" (`92b00f0`). O kickoff técnico do dia seguinte registrou a decisão e os motivos.

## Opções consideradas

1. **Monólito em PHP com Laravel, telas renderizadas no servidor em Blade, sem front-end separado.**
2. **Back-end em Node com uma SPA em React.**

## Decisão

Opção 1: um monólito Laravel com as telas em Blade, sem projeto de front-end e sem build de JavaScript; cada tela é uma view Blade, com um CSS simples (`docs/ARQUITETURA.md`, linha 11). O Eloquent, ORM do Laravel, veio junto com o framework. As fontes não registram uma decisão separada sobre ele.

Motivos registrados na ata (linhas 38–40):

- o time domina PHP e Laravel e já entregou projetos assim;
- com três meses de prazo não há espaço para aprender stack nova nem para manter dois projetos (API e front);
- as telas do MVP são formulários e listagens, sem necessidade de interface muito dinâmica.

A opção 2 foi descartada porque ninguém do time tinha experiência real com essa combinação, e o prazo do MVP não comportava a curva de aprendizado (linha 43). O Rafael comentou que "pode fazer sentido rever no futuro se houver app ou front mais rico, mas não agora" (linha 43).

## Consequências

### Positivas

- Um projeto só, na stack que o time já dominava, que é o que a ata apontava como necessário para cumprir o prazo (linhas 38–39).

### Negativas

> **Needs Input:** as fontes não atribuem custos ou limitações à escolha do monólito com Blade.

### Evolução

- Quando o app do paciente chegou, em 2021, a API foi construída no mesmo monólito: "tudo blade. a api mora no mesmo monolito, em routes/api.php" (`contexto/slack/arquitetura.md`, linhas 81–82; ver [ADR-009](ADR-009-api-rest-versionada-na-url.md)).
- O documento de arquitetura de 2019 previa "separar a agenda num microsserviço em 2020, quando o número de clínicas justificar" (`docs/ARQUITETURA.md`, linha 70). No HEAD, a agenda continua dentro do monólito, num serviço interno (`app/Agenda/Disponibilidade.php`, extraído em `e3b2252`).

## Evidências

- **Commits:** `c5c258b` (2019-04-01, projeto inicial em Laravel 5.8), `92b00f0` (2019-04-01, "remove frontend do skeleton, vamos de blade puro": apaga `package.json`, `webpack.mix.js` e `resources/js/app.js`), `5a498bb` (2019-04-04, layout base do painel), `e3b2252` (2025-01-21, extrai a disponibilidade da agenda para um serviço).
- **Arquivos:** `composer.json`, `routes/web.php`, `webpack.mix.js` (removido em `92b00f0`), `app/Agenda/Disponibilidade.php`.
- **Rastros:** `contexto/atas/2019-04-02-kickoff-tecnico.md` (linhas 20–28 e 34–43); `docs/ARQUITETURA.md` (linhas 11 e 70); `contexto/slack/arquitetura.md` (linhas 81–82).
