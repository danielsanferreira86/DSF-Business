# DSF-TH-MT0106 — Termo de Homologação Técnica do Npgsql e Microsoft.Extensions

| Campo | Registro |
|---|---|
| Projeto | DSF Business Starter Kit |
| Etapa | MT.01.06 |
| Revisão | 1.0 |
| Data | 09/12/2026 |
| Responsável pelo aceite | Daniel Santos Ferreira |
| Situação | Encerrada em 09/12/2026 |

## 1. Objetivo e baseline

Modernizar Npgsql e Microsoft.Extensions sem migrar SDK ou framework para 11. Baseline inicial: `474734fae881fd08839aff11fb2559968b82fdf0`. Após o encerramento documental de CU.001, HEAD de referência: `7679e4b17baabeda1be89f7e9fbc5089fae6bb6f`, branch develop. Publicação framework-dependent permanece como diretriz, ainda não homologada.

## 2. Decisão e alterações

Npgsql uniformizado em 11.0.0 nos sete projetos consumidores (duas referências diretas e cinco transitivas). Removida a exceção 10.0.0 do Migrator. Microsoft.Extensions.Options, DependencyInjection.Abstractions, Configuration.Abstractions e Options.ConfigurationExtensions atualizados para 11.0.0 no CPM. Removidas somente a configuração explícita Multiplexing=false e sua asserção correspondente; pooling convencional preservado. SDK 10.0.404 e net10.0 mantidos.

Grafo dos 12 projetos: 207 → 230 ocorrências, 59 → 60 pacotes distintos, 61 → 63 combinações pacote/versão; 37 atualizações, 23 adições, nenhuma remoção ou mudança de categoria. DiagnosticSource 11.0.0 é o único novo pacote distinto. Versões mistas Microsoft.Extensions 10.0.15/11.0.0 aceitas sem pinagem adicional.

Restore e build controlado aprovados sem erros ou avisos; 281/281 testes .NET, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico por provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas. Não somar verificações sobrepostas como testes únicos.

Integração real da API (PT.010), TM08 em instância isolada, regressão multibanco ampliada, auditoria de licenças e publicação framework-dependent com runtime .NET 10/Azure permanecem pendentes. MT.01.06 encerrada em 09/12/2026 no commit `2b59132f25aa71472aeb99d74f40dd426d64bb26` (develop), conforme aceite anterior.

Alternativa B autorizada pelo responsável. A análise de impactos registrou 201 ocorrências em 12 grupos de pesquisa, não equivalentes a 201 alterações de código. Não foram identificados usos de Large Objects ou DataSource na pesquisa realizada. A alternativa de permanecer em Npgsql 10.0.4 não foi adotada.

### Escopo técnico e hashes SHA-256 após atualização

| Arquivo | SHA-256 |
|---|---|
| Directory.Packages.props | `95943DCB592BE2877983B598A767AA41EB11457535E16FC883B14279C48965EE` |
| backend/Core/DSF.Core.Infrastructure/Persistence/ConnectionStrings/PostgreSqlConnectionStringFactory.cs | `7A7013BE488F034398C00E505AD7F214AA0DCDF08E87D9DE268440EB0CDE7AF4` |
| tests/DSF.Core.Infrastructure.Tests/Persistence/ConnectionStrings/PostgreSqlConnectionStringFactoryTests.cs | `89A2F1649296E63513600C7331FC3ED95FFDFE08EA9A51DC54D187292200AA14` |

Migrations, scripts oficiais, Dapper, SqlClient, Pkcs e infraestrutura de testes preservados. Não houve exclusão de teste.

## 3. Homologações

| Atividade | Resultado |
|---|---|
| .01–.02 | Baseline e inventário aceitos |
| .03–.05 | Alternativa B, breaking changes e impactos aceitos |
| .06 | Atualização controlada dos três arquivos |
| .07 | Restore 11,27 s; auditoria e grafo aceitos |
| .08 | Build Debug não incremental, 12/12 projetos, 27,23 s |
| .09 | Regressão 281/281, 21,87 s, zero falhas ou ignorados |
| .10 | Full 29/29 e Migrator 6/6, ambos com ExitCode 0 |
| .11 | Documentação submetida para revisão |
| .12 | Auditoria pré-publicação, commit, push e aceite final pendentes |

Regressão por projeto: Core.Domain 82/82, Core.Infrastructure 176/176, API 17/17 e DatabaseMigrator 6/6. F05 aprovado na regressão e na Suite Full. Executor: EX01–EX12 aprovados. Migrator: TM11, TM12 e preservação do histórico aprovados em cada provedor. Controles inicial, intermediário e final preservaram escopo Git, hashes, SDK, porta 5100 livre e ausência das variáveis protegidas verificadas.

## 4. Evidências locais

Sob `_local/reports`:

- `MT0106-Baseline-20261209-114303/`: grafo, inventário e escopo anteriores.
- `MT0106-Restore-20261209-143358/`: relatório, Restore.log, grafo e inventário posteriores, alterações, Microsoft.Extensions e auditoria JSON.
- Relatórios de impacto, atualização controlada e build MT0106; backup da atualização em `_local/backups/MT0106-20261209-143014`.
- `MT0106-Regressao-20261209-144935/`: relatório, Testes.log e quatro TRX.
- Relatório funcional MT0106 de 09/12/2026, início 14:52:40, Suite-Full.log e DatabaseMigrator.log.
- `ST020508-Startup-57f827764214495592e26c74f0c06232.trx`
- `ST020508-Executor-b5dd04fd4920494f9ac8a7b4e5af0907.log`
- `migrator-test-00c4b3c8932d4c4abee7ae8472289337.json`

| Evidência | SHA-256 registrado |
|---|---|
| Build.log | `4B21449CE308DB70C6CDC943E83BFAE2D362AA303FB309A5AE5DC76945351678` |
| Suite-Full.log | `DCB8D8C6B513048461741C222887DE4AF5F1000B11ABE843518A7CFEAB8382A3` |
| DatabaseMigrator.log | `D1F5CB83B996262273C5364F94E8C6166ADEF2617BECCE7113BE5637B97E85DA` |

Preservar evidências localmente, sem versionar logs, credenciais ou artefatos auxiliares indiscriminadamente.

## 5. Limitações e pendências

O grafo anterior foi conferido pelo executor local, sem reprodução independente integral da comparação nesta revisão. A auditoria NuGet não comprova ausência absoluta de vulnerabilidades nem substitui MT.01.09. A coexistência de versões 10 e 11 foi aceita no escopo compilado e testado; não comprova compatibilidade de todos os caminhos em produção. A publicação Release framework-dependent e execução efetiva exclusivamente no runtime 10 permanecem pendentes (MT.01.12).

Suite Full isolada não comprova conectividade real da API, certificados ou timeouts em produção. Pooling validado apenas no escopo exercitado, sem carga representativa. TM08 permanece pendente em instância isolada; RepeatBaseline e TM04 não solicitados. Aplicação adicional e rollback reservados à MT.01.11. RT01–RT08 e PT.010 preservados. Os relatórios nativos TRX/JSON da homologação funcional não foram inspecionados independentemente; os logs e relatório consolidado fundamentam o aceite. Os executores funcionais realizaram seus procedimentos internos de build/restore. Problemas de codificação nos logs não impediram interpretação.

## 6. Parecer e aceite

Daniel Santos Ferreira aceitou as atividades .01–.10 em 09/12/2026. Parecer favorável no escopo executado. MT.01.06 encerrada em 09/12/2026 no commit `2b59132f25aa71472aeb99d74f40dd426d64bb26` (develop), conforme aceite anterior. Auditoria final aceita, um falso positivo contextual e nenhuma pendência impeditiva. Não repetir homologações já aceitas sem motivo técnico.

## 7. Histórico

| Revisão | Data | Descrição |
|---|---|---|
| 0.1 | 09/12/2026 | Emissão para revisão documental e aceite consolidado. |
| 1.0 | 09/12/2026 | Consolidação do encerramento Git da MT.01.06. |
