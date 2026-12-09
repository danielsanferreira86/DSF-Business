# DSF-TH-MT0104 — Termo de Homologação Técnica da Uniformização do Dapper

| Campo | Registro |
|---|---|
| Projeto | DSF Business Starter Kit |
| Etapa | MT.01.04 |
| Revisão | 1.0 |
| Data | 09/12/2026 |
| Responsável pelo aceite | Daniel Santos Ferreira |
| Situação | Homologada definitivamente em 09/12/2026 |

## 1. Objetivo e baseline

Uniformizar o Dapper em 2.1.100, preservando SDK 10.0.404, net10.0 e publicação framework-dependent pretendida. Baseline Git: develop, 89bec10869d76b80a2f497b3f7f064d6b25974bf.

## 2. Alteração

Removida exclusivamente a declaração PackageVersion Update do Dapper 2.1.66 em Directory.Packages.props. DSF.Core.Infrastructure já utilizava 2.1.100; DSF.DatabaseMigrator passou a resolver a mesma versão. Demais versões preservadas. Nenhuma migration, fonte ou teste alterado.

## 3. Resultados

Dapper 2.1.100 uniformizado no backend e DatabaseMigrator; restore e build aprovados, 281/281 testes, Full 29/29 e seis cenários do Migrator em TEST (TM11, TM12 e preservação do histórico em cada provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas pelas fontes disponíveis. Aplicação de migrations e rollback adicional não homologados nesta rodada; integração real da API e Azure permanecem pendentes.

| Controle | Resultado |
|---|---|
| Regressão automatizada | 281/281 |
| Suite Api | 17/17 |
| Suite Executor | 12/12 |
| Suite Full | 29/29 |
| SQL Server TEST | TM11, TM12 e histórico: 3/3 |
| PostgreSQL TEST | TM11, TM12 e histórico: 3/3 |

Não somar as suítes à regressão como testes distintos. Os resultados foram conferidos nos relatórios consolidados, sem inspeção independente de todos os artefatos individuais.

## 4. Evidências locais

Relatórios em _local/reports: MT0104-Validacao-*.txt, MT0104-Funcional-*.txt, MT0104-Migrator-Inspecao-*.txt e MT0104-Migrator-*.txt. Preservar logs, TRX e JSON associados localmente. Os padrões identificam famílias de evidências, não hashes individuais.

## 5. Limitações e pendências

Não foram solicitados RepeatBaseline ou TestWrongPassword. Aplicação adicional e rollback ficam para MT.01.11 em destinos autorizados. A integração real do Migrator não comprova a inicialização real da API. Preservar RT01–RT08 da MT.01.03, auditoria de licenças e dependências, migração xUnit v3 e validação Azure. Não foi realizada comparação integral dos grafos transitivos nesta rodada.

## 6. Parecer e aceite

Parecer favorável à uniformização dentro do escopo validado. Encerrada definitivamente em 09/12/2026 por Daniel Santos Ferreira; auditoria de segurança aprovada, commit `62f413ae369e150b5278672a9296226de84b2bc3`, push em origin/develop confirmado, divergência 0/0 e working tree limpa. Evidência local: `MT0104-Encerramento-20261209-110606.txt`. Próxima etapa prevista: MT.01.05 — SqlClient e Cryptography.

## 7. Histórico

| Revisão | Data | Descrição |
|---|---|---|
| 0.1 | 09/12/2026 | Emissão para revisão e aceite consolidado. |
| 1.0 | 09/12/2026 | Registro do aceite definitivo e encerramento Git. |
