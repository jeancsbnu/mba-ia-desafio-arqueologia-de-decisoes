# ADR-014: Criptografia de campo para CPF e notas clínicas, com hash para busca por CPF

- **Status:** Accepted
- **Data:** 2022-05-04
- **Decisores:** Rafael Lima (CTO), por orientação de Paula Mendes (DPO, consultoria externa); a consulta à DPO foi feita pelo Rafael e por Helena Duarte (CEO)

## Contexto

Depois do incidente de deploy de 2022-04-12, o time passou a avaliar o modelo de multi-tenancy (`contexto/atas/2022-05-20-reuniao-tenancy.md`, linha 12; `docs/postmortems/2022-04-12-deploy-travado.md`, linha 80). Uma das possibilidades era unificar os dados das clínicas num schema só (ver [ADR-015](ADR-015-schema-unico-com-tenant-id.md)), e o Rafael e a Helena consultaram a DPO sobre isso. Na resposta por escrito, de 2022-05-03, a Paula Mendes explicou que a unificação não é proibida pela LGPD, "mas muda o nível de proteção que hoje vem 'de graça' pela separação" (`contexto/emails/2022-05-03-dpo-criptografia.md`, linhas 7–14).

## Opções consideradas

1. **Contar com a criptografia em repouso do banco gerenciado**, já ativa no RDS. A DPO a considerou insuficiente: ela protege contra levar o disco ou um backup, não contra acesso pela aplicação nem contra uma consulta que traga registros de outra clínica (linhas 19–21).
2. **Criptografar CPF e notas clínicas campo a campo, na aplicação**, guardando ao lado do CPF um hash com chave para a busca (linhas 16–23).

A DPO também recomendou não fazer a criptografia e a unificação ao mesmo tempo, nem "criptografar depois" (linhas 25–27).

## Decisão

Opção 2, antes de qualquer unificação. Em 2022-05-04 o Rafael respondeu: "Vamos fazer a criptografia de CPF e notas clínicas antes de qualquer unificação, com o hash para a busca por CPF do jeito que você descreveu" (linhas 47–52). A ata de 2022-05-20 detalha a forma (`contexto/atas/2022-05-20-reuniao-tenancy.md`, linhas 64–72):

- `cpf` e `notas_clinicas` com o cast `encrypted` do Laravel;
- coluna `cpf_hash` (HMAC-SHA256 com chave própria) para a busca por CPF;
- conversão dos dados existentes em todos os schemas.

## Consequências

### Positivas

- Quem olha diretamente a tabela vê só texto embaralhado; só a aplicação, com a chave, lê o conteúdo (e-mail, linha 17).
- A recepção continua buscando paciente por CPF, pela comparação do hash (e-mail, linha 23).
- A criptografia era a condição para a unificação do banco (ata, linhas 64–66).

### Negativas

- O CPF criptografado não pode ser pesquisado diretamente, o que exige manter a coluna de hash em sincronia (e-mail, linha 23).
- Mais um segredo para guardar fora do banco: a chave do hash (e-mail, linha 23; `CPF_HASH_KEY` no `.env.example`).
- Os dados existentes precisaram ser convertidos por um comando. Em 2022-05-20, a conversão em todos os schemas ainda estava por confirmar, com a Juliana como responsável até 2022-05-27 (ata, linhas 72 e 78).

> **Needs Input:** as fontes não registram a confirmação de que a conversão rodou em todos os schemas antes da unificação.

## Evidências

- **Commits:** `1be1d22` (2022-05-10, criptografia de CPF e notas clínicas), `98ff77d` (2022-05-12, busca de paciente por CPF com hash), `1896d92` (2022-05-17, comando para criptografar dados existentes), `0b019de` (2022-05-24, testes de criptografia e busca por CPF).
- **Arquivos:** `app/Models/Paciente.php`, `app/Models/Agendamento.php`, `app/Criptografia/HashCpf.php`, `app/Console/Commands/CriptografarDadosPacientes.php`, `database/migrations/2022_05_12_110000_add_cpf_hash_to_pacientes_table.php`, `.env.example`.
- **Rastros:** `contexto/emails/2022-05-03-dpo-criptografia.md` (linhas 7–32, 44–54 e 62–65); `contexto/atas/2022-05-20-reuniao-tenancy.md` (linhas 12, 64–72 e 78); `docs/postmortems/2022-04-12-deploy-travado.md` (linha 80).
