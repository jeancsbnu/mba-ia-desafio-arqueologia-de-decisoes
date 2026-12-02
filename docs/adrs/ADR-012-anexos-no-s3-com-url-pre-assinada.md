# ADR-012: Anexos no S3, com download por URL pré-assinada

- **Status:** Accepted
- **Data:** 2021-08-10
- **Decisores:** Rafael Lima (CTO), com Thiago Fonseca (infraestrutura) e Juliana Prado (código)
- **Relações:** depends on [ADR-011](ADR-011-migracao-da-vps-para-a-aws.md); relates to [ADR-013](ADR-013-sessao-no-redis.md)

## Contexto

Desde 2019, os exames e documentos enviados pela recepção ficavam no disco local do servidor, e o download passava pelo Laravel, que conferia o login (`docs/ARQUITETURA.md`, linha 55). Em 2021-08-09, já na AWS ([ADR-011](ADR-011-migracao-da-vps-para-a-aws.md)), o Thiago subiu uma segunda instância da aplicação atrás do balanceador (`contexto/slack/arquitetura.md`, linha 113). No dia seguinte, a Helena repassou a queixa da Clínica Movimento: "o anexo sumiu", e o exame enviado de manhã dava 404 (linha 114). O Marcos reproduziu o erro "uma vez sim uma vez não" (linha 115). A Juliana explicou que o upload tinha caído numa instância e o download na outra (linha 116).

## Opções consideradas

1. **Voltar a uma instância só.** Adotada na hora, como paliativo, "até resolver" (linhas 119–120).
2. **Guardar os anexos no S3, com download por URL pré-assinada** (linha 121).

> **Needs Input:** as fontes não registram outra alternativa ao S3 para compartilhar os arquivos entre instâncias.

## Decisão

Opção 2: "anexos vão pro S3. download por URL pré-assinada (`temporaryUrl`), expirando em poucos minutos. o arquivo nunca fica público" (linha 121). O Thiago criou o bucket com bloqueio de acesso público e criptografia, e uma role para a aplicação só com permissão de gravar e ler nele (linhas 123 e 127). O código passou a gravar no disco `s3` e a gerar a URL temporária (`app/Anexos/ArmazenamentoAnexos.php`). O ambiente de desenvolvimento ganhou um serviço S3 local no compose (linha 125).

Os arquivos já existentes foram copiados por um comando de migração, que atualizou o caminho no banco (linha 128). Depois de conferir as contagens, os arquivos locais foram apagados (linhas 131–134).

## Consequências

### Positivas

- As duas instâncias voltaram ao balanceador, e upload e download funcionaram alternando instância (linhas 131–132).
- O arquivo não fica público, e o acesso expira em poucos minutos (linha 121).

### Negativas

- O desenvolvimento passou a depender de um serviço S3 local no `docker-compose.yml`: MinIO em 2021 (linha 125), trocado pelo S3Mock em `23ac85a`.
- A migração exigiu uma cópia única de uns 41 mil arquivos (linha 131) e um comando que depois foi removido (`d7a7363`).

## Evidências

- **Commits:** `72295a3` (2021-08-10, disco s3 e serviço s3 local no compose), `1eec607` (2021-08-11, anexos no S3 com URL temporária), `220dd2e` (2021-08-12, comando para migrar anexos locais para o S3), `6ac7756` (2021-08-24, content-type dos anexos), `d7a7363` (2022-08-09, remove comandos de migração já executados), `23ac85a` (2025-07-08, S3 local no compose).
- **Arquivos:** `app/Anexos/ArmazenamentoAnexos.php`, `app/Http/Controllers/AnexoController.php`, `config/filesystems.php`, `app/Console/Commands/MigrarAnexosParaS3.php`, `docker-compose.yml`.
- **Rastros:** `contexto/slack/arquitetura.md` (linhas 113–134); `docs/ARQUITETURA.md` (linha 55).
