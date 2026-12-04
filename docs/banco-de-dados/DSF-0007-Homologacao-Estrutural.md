# DSF-0007 — Homologação estrutural

Versão: 0.1.0 | Etapa: ST.01.06.06.05 | Data: 04/12/2026

Estado: homologação técnica TEST aprovada pelo responsável local; fechamento Git pendente.

## Escopo

SQL Server e PostgreSQL, exclusivamente `dsf_business_test`. Revisão MI00010. Referências: ADR-017, DSF-0004, DSF-0005 e DSF-0006. Não constitui autorização de implantação em DEV, HML ou PROD.

## Entregas estruturais

| Revisão | Entrega |
|---|---|
| MI00001 | Schemas e histórico de scripts |
| MI00002 | Implantação e capacidades |
| MI00003 | Módulos e dependências |
| MI00004 | Catálogos e geografia |
| MI00005 | Pessoas e organização |
| MI00006 | Compartilhamento e módulos empresariais |
| MI00007 | Segurança |
| MI00008 | Core complementar e parâmetros |
| MI00009 | Auditoria |
| MI00010 | Correção da equivalência do identificador de provedor |

## Inventário homologado

| Indicador | SQL Server | PostgreSQL |
|---|---:|---:|
| Tabelas | 63 | 63 |
| Colunas físicas | 814 | 813 |
| Chaves primárias | 63 | 63 |
| Relacionamentos FK | 224 | 224 |
| Mapeamentos de colunas FK | 245 | 245 |
| Índices distintos | 165 | 165 |
| Registros de migrations | 10 | 10 |

Cinco schemas funcionais: core, cadastro, organizacional, seguranca, auditoria. Distribuição lógica: 16, 23, 8, 12 e 4 tabelas, respectivamente. A coluna computada singleton_chave do SQL Server não possui coluna física correspondente no PostgreSQL, que usa índice de expressão.

## Auditoria semântica

O relatório estrutural MI00010 registra `inventory-conformant`, sem diferenças de inventário, cobertura completa de FKs e 575 comparações: 535 equivalentes automaticamente e 40 para revisão manual (31 CHECK e 9 INDEX). O estado automático permanece `pending-manual-review`; não deve ser reescrito como aprovação automática. A revisão manual anterior classificou as expressões e motivou MI00010. As diferenças de sintaxe, tipos booleanos, índices filtrados/parciais, representação de NOT NULL e normalização temporal não implicam por si só divergência funcional. SQL Server exige offset zero; PostgreSQL normaliza instantes. O aplicativo deve normalizar UTC.

## Testes complementares

| ID | Cenário |
|---|---|
| TS01 | Checksum válido |
| TS02 | Checksum incompleto |
| TS03 | Checksum maiúsculo |
| TS04 | Código válido |
| TS05 | Prefixo incompatível |
| TS06 | Sequência reservada 00000 |
| TS07 | Provedor incorreto |
| TS08 | Provedor com espaço final |
| TS09 | Offset UTC |
| TS10 | Singleton de implantação |
| TS11 | Papel ativo duplicado |
| TS12 | Histórico MI duplicado |

Resultado final informado pelo responsável local: SQL Server 12/12, PostgreSQL 12/12, total 24/24, históricos preservados, código de saída 0. Executor v0.1.3. Não equivale a uma regressão integral do sistema. Rollback não garante restauração de contadores identity/sequence.

## Ocorrências encerradas

| Código | Causa e correção |
|---|---|
| DSF-OC-00012 | IDENTITY indevido em identidade_genero_id; removido antes da homologação MI00005 |
| DSF-OC-00013 | Revisão do manifesto desatualizada; corrigida para MI00009 |
| DSF-OC-00014 | Desserialização de arrays JSON distintos entre provedores; normalização no auditor |
| DSF-OC-00015 | Erro SQL Server 1934, QUOTED_IDENTIFIER; opções SET e sqlcmd -I, executor v0.1.1 |
| DSF-OC-00016 | TS08 aceitou espaço final no SQL Server; MI00010 exige igualdade binária e comprimento em bytes de N'sqlserver'; PostgreSQL valida constraint existente |
| DSF-OC-00017 | Scripts TS01–TS12 de ambos os provedores exigiam nove registros; ajustados para dez no executor v0.1.3 |

MI00001–MI00009 permanecem imutáveis após publicação. Não alterar históricos para corrigir inconsistências.

## Evidências e reprodução

- Relatório estrutural inspecionado: `structure-42f465ad03db4840b83347c7ab41c878.json`.
- Relatório semântico anterior `semantics-0ff7040813fa425d923ca04dd6505182.json`: falha de baseline, evidência da OC-00017, não evidência de aprovação.
- Aprovação final v0.1.3: confirmação explícita do responsável local; JSON final não inspecionado nesta consolidação.
- Relatórios permanecem em `_local/reports/structure/`, fora do Git. Não versionar credenciais ou dados sensíveis.

```powershell
powershell.exe -NoProfile -File ".\scripts\validation\Test-DsfDatabaseStructure.ps1"
powershell.exe -NoProfile -File ".\scripts\validation\Test-DsfDatabaseSemantics.ps1" -Provider All
```

Executores vinculados à baseline MI00010 e a TEST pré-implantação; adaptar validações fixas quando a revisão evoluir. Não repetir testes apenas para fechamento documental.

## Pendências e limites

- ST.01.06.07: revisar restrições e índices, incluindo ciclos indiretos de módulos, exatamente uma matriz ativa, exclusividade PF/PJ, escopos organizacionais, políticas de compartilhamento, limites de usuários privilegiados e sessões, unicidades e concorrência. Definir camada responsável por cada invariante.
- ST.01.06.08: contexto transacional, triggers, append-only, proteção de dados sensíveis, deduplicação e permissões de auditoria.
- ST.01.06.09–12: seeds, validações, integridade e homologação final.
- Migrator: identidade persistente de ambiente, suporte DEV/HML/PROD e SE/MT/VD, registro persistente de falhas, refatoração e adaptação da regressão à revisão corrente.
- Segurança: ACL local, segredos de produção e TLS; integração dos oito testes negativos e verificação independente de resíduos.

## Fechamento Git

Branch develop; tag proposta `baseline-structure-v0.1.0`; commit `feat(database): consolidate initial database structure`. Publicar somente após revisão do diff, sem incluir `_local`. A tag identifica uma baseline técnica TEST, não uma release de produção.
