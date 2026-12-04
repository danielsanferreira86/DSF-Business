---
id: DSF-0005
title: "Provisionamento e segurança dos bancos de dados"
version: "0.1.0"
status: homologacao-funcional-reportada
category: banco-de-dados
created: 2026-12-04
reviewed: 2026-12-04
---

# DSF Business — Provisionamento e segurança

## 1. Escopo e evidências

ST.01.06.04: provisionamento local DEV/TEST dos dois provedores. Homologações reportadas pelo responsável pelo ambiente em 04/12/2026; esta consolidação documental não reexecuta testes. HML/PROD não provisionados. As 63 entidades de negócio/core ainda aguardam migrations. Referências: DSF-0001 a DSF-0004 e fontes versionados.

| Provedor | Endpoint local | Bancos | Versão homologada |
|---|---|---|---|
| SQL Server | `.\SQLEXPRESS` | dsf_business_dev, dsf_business_test | 2025 Express 17.0.1000.7 |
| PostgreSQL | localhost:5432 | dsf_business_dev, dsf_business_test | 18.7 |

SQL Server: Latin1_General_100_CI_AS_SC, compatibilidade 170, SIMPLE, AUTO_CLOSE/AUTO_SHRINK OFF, estatísticas automáticas ON. Pesquisa futura com collation CI_AI_SC explícita; comparação técnica BIN2. PostgreSQL: UTF8, ICU pt-BR, UTC, extensões unaccent e pg_trgm no schema extensoes. Configuração local não constitui política de produção.

## 2. Inventário e ordem operacional

Cada provedor possui `database/<provedor>/provisioning/PV00001.sql` a `PV00005.sql`.

| Script | Responsabilidade |
|---|---|
| PV00001 | Criação DEV |
| PV00002 | Criação TEST |
| PV00003 | Configuração operacional |
| PV00004 | Credenciais e permissões |
| PV00005 | Validação |

Executar PV1/2 conforme blocos administrativos próprios; no PostgreSQL CREATE DATABASE fora de transação. PV3 PostgreSQL em cada banco; SQL Server configura ambos. PV4 exclusivamente pelos wrappers administrativos de `scripts/security/`, após preparar credenciais; PV5 conforme instruções do provedor. PV é categoria de provisionamento, distinta de MI/SE/MT/VD. Não executar indiscriminadamente em outros ambientes. A infraestrutura de manifesto e histórico será implementada na próxima etapa.

## 3. Identidades e credenciais

Quatro logins técnicos por provedor: dsf_dev_migrator, dsf_dev_app, dsf_test_migrator, dsf_test_app. SQL Server: roles locais dsf_migrator e dsf_app. PostgreSQL: roles NOLOGIN correspondentes com sufixo _role, INHERIT TRUE, SET FALSE, ADMIN FALSE. Migrator estrutural; app inicialmente CONNECT e acessos explícitos futuros. Sem administração no runtime. PostgreSQL revoga PUBLIC nos bancos DSF e CREATE no schema public; outros bancos do cluster não foram abrangidos pelo isolamento.

`New-DsfDatabaseCredentials.ps1` prepara oito arquivos DPAPI; `Set-DsfPostgreSqlAdminCredential.ps1` prepara o nono, administrativo. Local: `%LOCALAPPDATA%/DSF/Business/secrets/{sqlserver,postgresql}`. DPAPI vinculada ao usuário/máquina Windows, não é solução de segredos de produção. Não versionar, exportar ou exibir credenciais. Wrappers `Invoke-DsfSqlServerProvisioning.ps1` e `Invoke-DsfPostgreSqlProvisioning.ps1` usam variáveis temporárias e limpeza. Verificação de ACL local e política de rotação/produção permanecem pendentes.

## 4. Proteção de ambiente

`DsfEnvironmentGuard.psm1` v1.0.0 em scripts/common: política fail closed, nomes e endpoints permitidos, identidade técnica, operações e tentativas cruzadas controladas. DEV/TEST para validação de conexão, diagnóstico, isolamento e permissões; integração/limpeza de testes somente TEST segundo política. DDL/DML temporário de permissões em DEV/TEST restrito aos objetos de validação. HML/PROD rejeitados pelos executores de testes. Guard preventivo complementado por validações na sessão efetiva; não substitui permissões do banco. Endpoint local não identifica persistentemente a instância. Verificações de privilégios não são exaustivas. Identificador persistente em core.implantacao e procedimento de restauração/reclassificação ainda pendentes.

## 5. Validação automatizada

Executar da raiz no Windows PowerShell 5.1, com sqlcmd e psql disponíveis. Os modos integrados verificam nove arquivos DPAPI antes/depois; processos filhos independentes, mutex local, sintaxe, ExitCodes, tempo e ambiente do processo pai. Não há consulta independente de objetos residuais pelo centralizador; limpeza interna pertence aos executores. Contagem é a quantidade prevista nas suítes bem-sucedidas.

```powershell
.\scripts\validation\Invoke-DsfValidation.ps1 -Mode Quick -Suite SqlIsolation
.\scripts\validation\Invoke-DsfValidation.ps1 -Mode Guard
.\scripts\validation\Invoke-DsfValidation.ps1 -Mode SqlServer
.\scripts\validation\Invoke-DsfValidation.ps1 -Mode PostgreSql
.\scripts\validation\Invoke-DsfValidation.ps1 -Mode Full
```

| Suite Quick | Cenários |
|---|---:|
| Guard | 152 |
| SqlConnections | 4 |
| PgConnections | 4 |
| SqlDev | 20 |
| SqlTest | 20 |
| PgDev | 20 |
| PgTest | 20 |
| SqlIsolation | 12 |
| PgIsolation | 8 |
| Total Full | 260 |

SQL Server integrado: 208/208; PostgreSQL integrado: 204/204; ambos incluem os mesmos 152 testes Guard. Full: 260/260, ExitCode 0 e credenciais preservadas, conforme homologação reportada. Oito testes negativos TN01–08 adicionais: conexões Prod/Hml/Oracle, permissões SQL Server Prod/Hml, permissões PostgreSQL Prod/Hml, isolamento SQL Server endpoint inválido. Resultado reportado 8/8 após correção do bloco. Total histórico distinto 268; os oito ainda não integram o centralizador.

## 6. Idempotência e evidências

Snapshots BEFORE/AFTER de segurança por `Get-DsfSqlServerSecuritySnapshot.ps1` e `Get-DsfPostgreSqlSecuritySnapshot.ps1`, além de credentials.json e manifest.json por etapa, fora do Git em `%LOCALAPPDATA%/DSF/Business/validation/idempotency`. Homologação reportada: 31 comparações estruturais, 36 verificações DPAPI, 88 testes de regressão da fase de credenciais. Hashes e tamanhos verificam integridade comparativa, não autenticidade contra adulteração. PostgreSQL não oferece nesta coleta evidência direta de instante de alteração de senha; autenticação e igualdade dos snapshots não provam ausência de redefinição para a mesma senha. Evidências locais não foram incluídas neste pacote documental.

## 7. Ocorrências encerradas (histórico reportado)

| ID | Ocorrência | Resolução |
|---|---|---|
| DSF-OC-00001 | AUTO_CLOSE e collation NULL | Desativação após criação, preservando banco |
| DSF-OC-00002 | CREATE SCHEMA negado com erro 2759 | Reconhecimento com verificação de permissão |
| DSF-OC-00003 | ALTER TABLE negado com erro 1088 | Reconhecimento com verificação de permissão |
| DSF-OC-00004 | SqlConnectionStringBuilder/DataSource | Indexadores com chaves canônicas |
| DSF-OC-00005 | Array JSON aninhado no PowerShell 5.1 | Normalização após desserialização |
| DSF-OC-00006 | Negação SQL Server localizada sem código numérico | Reconhecimento específico do banco e mensagem |
| DSF-OC-00007 | Negação PostgreSQL com codificação divergente | Reconhecimento FATAL/CONNECT e banco exato |
| DSF-OC-00008 | NativeCommandError interrompendo testes negativos | Preferência de erro temporária e restaurada |

## 8. Encerramento e próximos passos

Provisionamento funcional homologado; fechamento documental e commit/tag dependem da execução local. Pendências: integrar TN01–08 ao centralizador, automatizar consulta independente de resíduos, ACL e política de segredos de produção, identificação persistente de ambiente, revisão de segurança contínua. Não considerar a homologação local uma certificação de produção. Próxima etapa ST.01.06.05: manifesto, migrations, seeds, histórico, checksums e compatibilidade. Nenhum executor alterado nesta entrega.

## 9. Integração com versionamento

Provisionamento permanece separado das migrations. Migrator utiliza credencial TEST existente, sem fallback administrativo. MI00001 e MI00002 homologadas em TEST nos dois provedores; DEV permanece provisionado sem migrations nesta etapa. Consulte DSF-0006. A tag de provisionamento foi publicada conforme confirmação local.
