---
id: DSF-0002
title: "Padrões de desenvolvimento"
version: "0.3.0"
status: em-conferencia-documental
category: desenvolvimento
created: 2026-12-04
reviewed: 2026-12-04
---

# DSF Business — Padrões de desenvolvimento

Baseline de padrões aprovada; provisionamento DEV/TEST homologado. Implementação física das entidades pendente.

## 1. Nomenclatura

Banco: `dsf_business_dev`, `dsf_business_test`, `dsf_business_hml`, `dsf_business` (produção). Schemas: `core`, `seguranca`, `auditoria`, `cadastro`, `organizacional`; futuros `estoque`, `financeiro`, `vendas` e demais módulos. Identificadores físicos em português, singular, snake_case, ASCII, até 63 caracteres. C# PascalCase; mapeamento Dapper centralizado e testado. PK `id`, FK `entidade_id`, `uuid`, `versao`, booleanos afirmativos (`ativo`), instantes `_utc`.

| Objeto | Prefixo |
|---|---|
| PK | pk_ |
| FK | fk_ |
| Unique constraint | uq_ |
| Check | ck_ |
| Default SQL Server | df_ |
| Índice | ix_ |
| Índice único | ux_ |
| Trigger | trg_ |
| View | vw_ |
| Procedure | sp_ (revisar antes do DDL: prefixo reservado por convenção SQL Server) |
| Função | fn_ |
| Sequência | seq_ |

## 2. Matriz multibanco

| Tipo lógico | SQL Server | PostgreSQL | C# |
|---|---|---|---|
| Identificador | BIGINT | BIGINT | long |
| UUID | UNIQUEIDENTIFIER | UUID | Guid |
| Inteiro curto | SMALLINT | SMALLINT | short |
| Inteiro | INT | INTEGER | int |
| Booleano | BIT | BOOLEAN | bool |
| Texto limitado | NVARCHAR(n) | VARCHAR(n) | string |
| Texto longo | NVARCHAR(MAX) | TEXT | string |
| Decimal | DECIMAL(p,s) | NUMERIC(p,s) | decimal |
| Data | DATE | DATE | DateOnly |
| Hora | TIME(6) | TIME(6) | TimeOnly |
| Instante UTC | DATETIMEOFFSET(6) | TIMESTAMPTZ(6) | DateTimeOffset |
| Binário | VARBINARY(MAX) | BYTEA | byte[] |
| JSON textual validado | NVARCHAR(MAX) | TEXT | string/DTO |

SQL Server IDENTITY(1,1); PostgreSQL GENERATED ALWAYS AS IDENTITY. Recuperar ID com OUTPUT INSERTED (OUTPUT INTO ou alternativa quando houver trigger) e RETURNING, respectivamente. UUID v7 centralizado no C#, não depender da ordenação SQL Server. BIGINT trafega como string no JavaScript. Evitar MONEY, FLOAT financeiro, rowversion, xmin, enum nativo PG e SQL_VARIANT. UTC na persistência, fuso na apresentação. Testar Unicode, collation, comparação, nulos, paginação, transações, contexto de auditoria e pool em ambos.

## 3. Documentos e códigos

CPF 11, CNPJ 14 alfanumérico, CEP brasileiro 8, IBGE 7, IE/IM 30, código de barras 50, telefone 30 e código comercial 50 caracteres como referências de dimensionamento; campos internacionais/genéricos podem ser maiores conforme DSF-0003. Armazenar documentos normalizados sem máscara, preservar zeros iniciais. Validação por tipo e país. Código comercial independente de ID e UUID.

## 4. Precisão

| Grandeza | Armazenamento | Padrão operacional |
|---|---|---|
| Total monetário | DECIMAL(18,2) | 2 fixo inicialmente |
| Quantidade | DECIMAL(18,4) | 2, configurável 0–4 por empresa |
| Unitário/custo | DECIMAL(18,4) | 4, configurável 0–4 por empresa |
| Câmbio | DECIMAL(18,4) | 4 |
| Percentual | DECIMAL(12,6) | 6 |

Quantidade efetiva = mínimo entre precisão da empresa, unidade e capacidade física; unidade não fracionável exige inteiro. Rejeitar excesso de precisão na entrada; backend decimal é autoridade. Arredondamento explícito por operação; AwayFromZero é candidato, sujeito a regras fiscais. Não alterar histórico ao mudar precisão; validar saldos, reservas e operações pendentes antes de reduzir. Auditar alteração. Multimoeda futura exige revisão da escala monetária. Coordenadas geográficas têm precisão própria, não financeira.

## 5. Persistência e migrações

Dapper com SQL parametrizado e diferenças encapsuladas por provedor. Concorrência otimista por versao BIGINT e escopo; operações críticas atômicas, bloqueios quando necessários, idempotência. Scripts equivalentes em database/sqlserver e database/postgresql, subpastas provisioning, migrations, seeds, maintenance, validation. Padrão aprovado MI00001.sql, SE00001.sql, MT00001.sql, VD00001.sql; checksum, imutabilidade após distribuição, cargas idempotentes e recuperação controlada. ADR-017 rege o processo. Credenciais estruturais separadas da API. Testar ambos os bancos antes de homologar.

## 6. Pendências

Versões mínimas, conectividade, collation/normalização, limites físicos específicos, política final de arredondamento, nomes de procedures e equivalência das constraints serão homologados na ST.01.05–10. Na baseline original, nenhum DDL de entidades de negócio havia sido executado. O provisionamento e o DDL temporário de validação foram homologados posteriormente.

## Consolidação ST.01.05 — 04/12/2026

Baseline lógica aprovada por blocos; conferência documental e homologação física pendentes. Inventário: core 16, cadastro 23, organizacional 8, seguranca 12, auditoria 4; total 63. O DSF-0004 é a referência lógica complementar.

- Scripts MI00001.sql, SE00001.sql, MT00001.sql, VD00001.sql: sequências independentes de cinco dígitos, 00000 reservado; equivalência semântica entre provedores, checksum e imutabilidade após publicação. MI estrutural, SE idempotente, MT manual autorizado, VD somente leitura. Manifesto compartilhado com dependências e metadados por provedor quando necessário.
- Renomear historico_migracao para historico_script; acrescentar historico_carga_dados para API, arquivo, SQL e rotina. Cargas seletivas de países, estados e municípios na implantação ou sob demanda; IBGE local primeiro, API quando necessário, persistir seleção e pais necessários, fallback manual pendente de validação. Sem dependência externa para leitura local.
- DsfAutocomplete reutilizável: pesquisa por nome/sigla, três caracteres (UF dois), debounce 300 ms, limite inicial 20, cancelamento de respostas obsoletas; cache de referências públicas, nunca cache integral de pessoas privadas no frontend. Backend autorizado, normalização de acentos e paginação.
- Unidades nativas: UN, KG, G, MG, T, KM, M, CM, MM, M2, HA, M3, L, ML, H, MIN, S. UN inteira; demais até quatro casas conforme unidade e empresa. Outras unidades pelo contratante. API oficial homologada > arquivo oficial > seed > manual autorizado; disponibilidade de API Inmetro ainda não verificada.
- Pessoa física: nome social, identidade de gênero facultativa por catálogo e autodescrição opcional; distinguir ausência de informação de recusa explícita. Minimização e acesso restrito, sem efeitos automáticos sobre permissões ou condições comerciais. Município emissor opcional nos documentos.
- MULTIORGANIZACAO como capacidade; fuso IANA por estabelecimento; membros de grupos com períodos históricos. FKs compostas nos vínculos críticos; conflitos de compartilhamento bloqueiam acesso. Exclusão restritiva por padrão, sem cascata automática; exclusão autorizada explícita e transacional.
- Auditoria: níveis mínimos protegidos, criticidade, ordem de detalhes, evidência explícita de preservação de parâmetros em atualização; logs técnicos separados. Sem segredos. Retenção e proteção externa pendentes.
- Bootstrap: criar tabelas antes de FKs circulares, instalar proteções antes das cargas, registrar primeira MI atomicamente quando possível; autoria técnica sem usuário fictício, bloqueio exclusivo, retomada validada, credenciais estruturais separadas, operação somente após validação final.
- Roadmap pós-Starter Kit: catálogo oficial de tributos nacionais, estaduais e municipais, protegido e versionado; regras do contratante separadas, vigência e fotografia fiscal histórica. Avaliar fontes oficiais e API da Receita Federal; não confirmada API unificada. Nenhuma tabela fiscal nesta baseline.


## 7. Entregas agrupadas e homologação

Adotado em 04/12/2026: implementar por funcionalidade, executar testes seletivos nas alterações, homologar integrações em conjunto e reservar regressão completa para marcos e releases. Preservar cobertura, segurança e rastreabilidade. Testes parametrizados e reutilizáveis; não repetir suítes inalteradas sem motivo técnico. Correções exigem testes afetados e dependências relevantes. Documentação e commits por entrega funcional. Não paralelizar suítes que disputam objetos ou bancos sem isolamento comprovado.

O `scripts/validation/Invoke-DsfValidation.ps1` v1.0.0 centraliza os modos Quick, Guard, SqlServer, PostgreSql e Full. Quick exige `-Suite`; Full cobre 260 cenários previstos. Oito cenários negativos adicionais foram homologados separadamente. Contagem do centralizador baseada nas suítes com ExitCode 0; não é contagem independente de asserts. Consulte DSF-0005.

## 8. Arquivos auxiliares locais

A pasta `/_local/` na raiz deve ser ignorada pelo Git. Subpastas: `exports`, `backups`, `logs`, `reports`, `temp`. Verificar `git check-ignore` e ausência de arquivos rastreados com `git ls-files -- _local`. Não guardar credenciais nessa pasta; DPAPI permanece em `%LOCALAPPDATA%/DSF/Business/secrets`. Evidências históricas de idempotência permanecem em `%LOCALAPPDATA%/DSF/Business/validation/idempotency`. Não mover automaticamente arquivos existentes. Revisar exportações antes de compartilhar; gitignore não é controle de acesso. Documentação oficial permanece em `docs/`.

## 9. Solução .NET e ferramentas

`DSF-Business.slnx` reúne Migrator e testes. Usar SDK definido em global.json. Preferir `--tl:off` para visualizar progresso; `--no-restore` somente após restore válido. Auditoria: `dotnet list .\DSF-Business.slnx package --vulnerable --include-transitive`. Não suprimir avisos de segurança. Ferramentas independentes em `tools/`; testes em `tests/`. Não versionar bin/obj.

## Histórico

| Versão | Data | Alteração |
|---|---|---|
| 0.1.0 | 04/12/2026 | Consolidação ST.01.02 e ST.01.03 |
| 0.2.0 | 04/12/2026 | Consolidação ST.01.05 e adendos; conferência documental pendente |
| 0.3.0 | 04/12/2026 | Entregas agrupadas, Validation Manager, convenção _local e atualização do estado do provisionamento |

| 0.4.0 | 04/12/2026 | Solução SLNX e comandos .NET |
