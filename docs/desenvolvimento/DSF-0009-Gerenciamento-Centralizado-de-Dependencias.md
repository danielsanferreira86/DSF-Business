# DSF-0009 — Gerenciamento Centralizado de Dependências

| Identificação | Informação |
|---|---|
| Projeto | DSF Business Starter Kit |
| Etapa | MT.01.03 |
| Revisão | 0.6 |
| Data | 09/12/2026 |
| Autor | Daniel Santos Ferreira |
| Situação | Em revisão documental |

## 1. Objetivo

Estabelecer o gerenciamento centralizado de versões NuGet (Central Package Management — CPM), preservando as versões resolvidas e a compatibilidade com .NET 10.

## 2. Escopo

A solução DSF-Business.slnx contém 12 projetos: sete de backend, quatro de testes e um migrador. O ExecutorProbe é auxiliar, externo à solução. A CPM não abrange dependências npm do frontend.

## 3. Referências

- Directory.Packages.props
- global.json
- DSF-Business.slnx
- DSF-0007 — Configuração e Injeção de Dependências
- DSF-0008 — Validação de Inicialização da API
- [Termo MT.01.03](../homologacao/DSF-TH-MT0103.md) e [termo MT.01.04](../homologacao/DSF-TH-MT0104.md) e [termo MT.01.05](../homologacao/DSF-TH-MT0105.md).

## 4. Arquitetura anterior

O centralizador estava em backend/Directory.Packages.props. Projetos de testes e ferramentas mantinham versões locais. A centralização na raiz elimina essa separação sem impor atualização de versões.

## 5. Arquitetura centralizada

O arquivo Directory.Packages.props na raiz define ManagePackageVersionsCentrally=true. Cada projeto declara os pacotes que utiliza por PackageReference, sem repetir Version. A versão padrão é definida por PackageVersion. O centralizador anterior foi removido. Não introduzir centralizadores subordinados ou VersionOverride sem decisão explícita.

## 6. Catálogo de versões

| Pacote | Versão padrão |
|---|---|
| Microsoft.Extensions.Options | 11.0.0 |
| Microsoft.Extensions.DependencyInjection.Abstractions | 11.0.0 |
| Microsoft.Extensions.Configuration.Abstractions | 11.0.0 |
| Microsoft.Extensions.Options.ConfigurationExtensions | 11.0.0 |
| Dapper | 2.1.100 |
| Microsoft.Data.SqlClient | 8.0.0 |
| Npgsql | 11.0.0 |
| System.Security.Cryptography.Pkcs | 10.0.15 |
| Microsoft.AspNetCore.Mvc.Testing | 10.0.15 |
| Microsoft.NET.Test.Sdk | 18.13.0 |
| coverlet.collector | 10.1.1 |
| xunit | 2.9.3 |
| xunit.runner.visualstudio | 3.1.4 |

## 7. Exceções condicionais

| Projeto | Pacote | Versão |
|---|---|---|
| DSF.DatabaseMigrator | Dapper | 2.1.66 (histórica; removida na MT.01.04) |
| DSF.DatabaseMigrator | Microsoft.Data.SqlClient | 6.1.3 (histórica; removida na MT.01.05) |
| DSF.DatabaseMigrator | Npgsql | 10.0.0 (histórica; removida na MT.01.06) |
| DSF.DatabaseMigrator.Tests | xunit.runner.visualstudio | 3.1.1 |

As condições utilizam MSBuildProjectName e PackageVersion Update. Preservam as versões anteriores até a homologação específica das atualizações. Não representam recomendação de permanência indefinida.

## 8. Compatibilidade com .NET 10

O global.json define SDK 10.0.404, rollForward latestPatch e allowPrerelease false. Preservar net10.0 e publicação framework-dependent. Não migrar SDK ou framework para 11 nesta fase. A disponibilidade do runtime no Azure deverá ser validada na etapa própria de publicação.

## 9. Inclusão de dependências

1. Justificar a necessidade, avaliar licença, manutenção e compatibilidade.
2. Declarar a versão estável aprovada no centralizador.
3. Adicionar PackageReference sem Version ao projeto consumidor.
4. Preservar metadados existentes, como PrivateAssets e IncludeAssets.
5. Restaurar, inspecionar o grafo, compilar e executar testes pertinentes.

## 10. Atualização de versões

Registrar baseline anterior, versão pretendida, impactos diretos e transitivos e critérios de aceitação. Alterar o centralizador em escopo controlado. Revisar as exceções condicionais e remover somente as que se tornarem desnecessárias após homologação. Não combinar atualizações indiscriminadas com mudanças funcionais.

## 11. Dependências transitivas

Inventariar versões efetivamente resolvidas por projeto. A CPM não fixa automaticamente todas as transitivas. Não habilitar pinagem transitiva sem avaliação específica. Comparar grafos antes e depois e justificar diferenças.

## 12. Auditoria de dependências

Executar auditoria NuGet, incluindo transitivas, e avaliar vulnerabilidades conhecidas, descontinuação, licenças e compatibilidade. Falha de acesso à fonte de auditoria não equivale à ausência de vulnerabilidades. Registrar resultados e pendências. Pacotes descontinuados não são necessariamente vulneráveis.

## 13. Procedimentos de validação

Executar na raiz do repositório:

```powershell
dotnet --version
dotnet restore .\DSF-Business.slnx --force-evaluate --no-http-cache -p:NuGetAudit=true
dotnet list .\DSF-Business.slnx package --include-transitive
dotnet list .\DSF-Business.slnx package --vulnerable --include-transitive
dotnet list .\DSF-Business.slnx package --deprecated --include-transitive
dotnet build .\DSF-Business.slnx --configuration Debug --no-restore --no-incremental -m:1
dotnet test .\DSF-Business.slnx --configuration Debug --no-build --no-restore -m:1
```

Validar também o ExecutorProbe separadamente e executar as suites oficiais Api, Executor e Full conforme DSF-0008. Utilizar ambiente isolado e porta disponível. Preservar logs e TRX. Não utilizar bancos reais nesta homologação funcional.

## 14. Critérios de homologação

- Restore e build aprovados.
- Grafo equivalente para centralização sem atualização de versões; diferenças justificadas para atualizações efetivas.
- Baseline de testes preservada ou ampliada.
- Suites oficiais aprovadas.
- Escopo Git conferido, sem alterações não autorizadas.
- Evidências e ressalvas registradas.

## 15. Evidências da MT.01.03

Resultados registrados nas homologações da etapa:

| Indicador | Resultado |
|---|---|
| Projetos inventariados, incluindo ExecutorProbe | 13 |
| Ocorrências de dependências | 264 |
| Pacotes distintos | 73 |
| Combinações pacote/versão | 97 |
| Dependências diretas distintas | 13 |
| Divergências no grafo CPM | 0 |
| Regressão inicial | 279/279 |
| Regressão final | 281/281 |
| Suite Api | 17/17 |
| Suite Executor | 12/12 |
| Suite Full | 29/29 |
| Estabilidade Api | 10/10 rodadas; 170/170 aprovações |

As execuções repetidas não ampliam a quantidade de testes distintos. A correção F05 e suas ressalvas serão detalhadas em documentação complementar.

Pacote: MT0103-H1302-Consolidado-20261208-120617.zip.

SHA-256 registrado: `26EDF7343049B519EBB74B19C1DC880B8AA5D57568C3DBA07F20375173D0490C`.

O pacote contém 156 evidências, três inventários e manifesto de 159 registros, totalizando 160 arquivos. Preservar o pacote localmente; não versionar evidências indiscriminadamente.

## 16. Restrições e decisões arquiteturais

A MT.01.03 não atualiza versões NuGet. As atualizações efetivas serão tratadas nas etapas subsequentes. Preservar migrations, seeds, scripts oficiais e suporte a SQL Server e PostgreSQL. A homologação isolada não comprova conectividade real. O aviso VSTest permanece destinado à MT.01.07. A aprovação documental não implica aprovação de publicação Azure ou encerramento de pendências externas ao escopo.

## 17. Evolução na MT.01.04

Dapper 2.1.100 uniformizado no backend e DatabaseMigrator; restore e build aprovados, 281/281 testes, Full 29/29 e seis cenários do Migrator em TEST (TM11, TM12 e preservação do histórico em cada provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas pelas fontes disponíveis. Aplicação de migrations e rollback adicional não homologados nesta rodada; integração real da API e Azure permanecem pendentes.

Ao final da MT.01.04, restavam três ajustes condicionais: SqlClient, Npgsql e xunit.runner.visualstudio. A validação real do Migrator em TEST é específica desta etapa e não substitui a integração real da API.

## 18. Evolução na MT.01.05

SqlClient e SNI.runtime uniformizados em 8.0.0 e Cryptography.Pkcs em 10.0.15 nos dois projetos consumidores analisados. Removida a exceção SqlClient 6.1.3 do Migrator. Dapper 2.1.100, Npgsql (backend 10.0.4 e Migrator 10.0.0), SDK 10.0.404 e net10.0 preservados. Somente Directory.Packages.props foi alterado na implementação; migrations e fontes preservados.

Restore e build com ExitCode 0 e zero avisos técnicos detectados; auditoria NuGet em 12 projetos com zero vulnerabilidades reportadas; regressão 281/281, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico em cada provedor). Não somar suítes sobrepostas como testes distintos.

Azure.Identity, Azure.Core, Microsoft.Identity.Client, Microsoft.Identity.Client.Extensions.Msal, Microsoft.IdentityModel.JsonWebTokens, Microsoft.IdentityModel.Protocols.OpenIdConnect e Microsoft.IdentityModel.Tokens estão ausentes nos dois grafos analisados. PT009 encerrada formalmente no escopo homologado em 09/12/2026.

Ao final da MT.01.05, restavam duas exceções ativas: Npgsql e xunit.runner.visualstudio. A comparação integral dos grafos anterior e atual não foi realizada. A ausência dos sete pacotes não foi verificada em todos os projetos. A auditoria NuGet não substitui a auditoria de licenças e descontinuação da MT.01.09. A Suite Full é isolada e não comprova conectividade real da API, certificados, comportamento de timeouts ou pool em produção. O Migrator utiliza TrustServerCertificate=true, diferentemente do backend. TM08 (migration adicional bem-sucedida) permanece pendente em instância isolada; RepeatBaseline e TM04 (senha incorreta) não solicitados. Aplicação adicional e rollback reservados à MT.01.11. Azure e RT01–RT08 permanecem conforme seus registros. O relatório funcional contém codificação mista, mas os identificadores e resultados são legíveis; não houve repetição por esse motivo. Evidências individuais TRX/JSON não foram inspecionadas independentemente nesta revisão.

## 19. Evolução na MT.01.06

Npgsql uniformizado em 11.0.0 nos sete projetos consumidores (duas referências diretas e cinco transitivas). Removida a exceção 10.0.0 do Migrator. Microsoft.Extensions.Options, DependencyInjection.Abstractions, Configuration.Abstractions e Options.ConfigurationExtensions atualizados para 11.0.0 no CPM. Removidas somente a configuração explícita Multiplexing=false e sua asserção correspondente; pooling convencional preservado. SDK 10.0.404 e net10.0 mantidos.

Grafo dos 12 projetos: 207 → 230 ocorrências, 59 → 60 pacotes distintos, 61 → 63 combinações pacote/versão; 37 atualizações, 23 adições, nenhuma remoção ou mudança de categoria. DiagnosticSource 11.0.0 é o único novo pacote distinto. Versões mistas Microsoft.Extensions 10.0.15/11.0.0 aceitas sem pinagem adicional.

Restore e build controlado aprovados sem erros ou avisos; 281/281 testes .NET, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico por provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas. Não somar verificações sobrepostas como testes únicos.

Integração real da API (PT.010), TM08 em instância isolada, regressão multibanco ampliada, auditoria de licenças e publicação framework-dependent com runtime .NET 10/Azure permanecem pendentes. MT.01.06 encerrada em 09/12/2026 no commit `2b59132f25aa71472aeb99d74f40dd426d64bb26` (develop), conforme aceite anterior.

Encerrada definitivamente em 09/12/2026 por Daniel Santos Ferreira; auditoria pré-publicação aprovada, commit `474734fae881fd08839aff11fb2559968b82fdf0`, push em origin/develop confirmado, divergência 0/0 e working tree limpa. PT009 encerrada no escopo homologado. Evidência local: relatório local de encerramento MT0105.

Única exceção ativa no CPM: xunit.runner.visualstudio 3.1.1 no Migrator.Tests. [Termo MT.01.06](../homologacao/DSF-TH-MT0106.md).

## 20. Evolução na MT.01.07

Microsoft.NET.Test.Sdk 18.13.0 e coverlet.collector 10.1.1 nos quatro projetos de testes; TestHost, ObjectModel e Microsoft.CodeCoverage 18.13.0 transitivos. SDK 10.0.404, net10.0, VSTest, xUnit 2.9.3 e runners preservados. Restore e build 12/12, regressão 281/281, quatro TRX e quatro Cobertura únicos, integridade pós-instrumentação 24/24, Full 29/29 e Migrator TEST 6/6. RT01 encerrada por não reprodução, sem causa histórica conclusiva; reabrir se recorrente. Auditoria NuGet sem vulnerabilidades reportadas; auditoria ampliada e publicação Azure pendentes.

Collector com PrivateAssets=all nos quatro projetos e configuração explícita em `tests/DSF.Coverage.runsettings`; sem ativação automática. Não migrar para Microsoft.Testing.Platform nesta etapa. [Termo](../homologacao/DSF-TH-MT0107.md).

## 21. Histórico de revisões

| Revisão | Data | Descrição |
|---|---|---|
| 0.1 | 08/12/2026 | Elaboração inicial para revisão na H.13.04. |
| 0.2 | 09/12/2026 | Registro da uniformização do Dapper; revisão para aceite consolidado. |
| 0.3 | 09/12/2026 | Modernização SqlClient e Pkcs; revisão para aceite consolidado. |
| 0.4 | 09/12/2026 | Modernização Npgsql e Microsoft.Extensions; revisão para aceite consolidado. |
| 0.5 | 09/12/2026 | Modernização da infraestrutura de testes. |
| 0.6 | 09/12/2026 | Matriz final, segurança, licenciamento e adiamento de publicação. |

## 22. MT.01.08 — xUnit v3 (09/12/2026)

PT.008 encerrada no escopo técnico. Os quatro projetos usam xunit.v3.mtp-off 4.0.4 e runner 4.0.2 em VSTest. A baseline preserva 281 testes. Termo de referência: DSF-TH-MT0108.

### Matriz final da MT.01.13 — 09/12/2026

| Pacote direto | Versão resolvida | Consumidores diretos |
|---|---|---|
| coverlet.collector | 10.1.1 | DSF.API.Tests, DSF.Core.Domain.Tests, DSF.Core.Infrastructure.Tests, DSF.DatabaseMigrator.Tests |
| Dapper | 2.1.100 | DSF.Core.Infrastructure, DSF.DatabaseMigrator |
| Microsoft.AspNetCore.Mvc.Testing | 10.0.15 | DSF.API.Tests |
| Microsoft.Data.SqlClient | 8.0.0 | DSF.Core.Infrastructure, DSF.DatabaseMigrator |
| Microsoft.Extensions.Configuration.Abstractions | 11.0.0 | DSF.Business.Infrastructure, DSF.Core.Infrastructure |
| Microsoft.Extensions.DependencyInjection.Abstractions | 11.0.0 | DSF.Business.Application, DSF.Business.Infrastructure, DSF.Core.Application, DSF.Core.Infrastructure |
| Microsoft.Extensions.Options | 11.0.0 | DSF.Core.Infrastructure |
| Microsoft.Extensions.Options.ConfigurationExtensions | 11.0.0 | DSF.Core.Infrastructure |
| Microsoft.NET.Test.Sdk | 18.13.0 | DSF.API.Tests, DSF.Core.Domain.Tests, DSF.Core.Infrastructure.Tests, DSF.DatabaseMigrator.Tests |
| Npgsql | 11.0.0 | DSF.Core.Infrastructure, DSF.DatabaseMigrator |
| System.Security.Cryptography.Pkcs | 10.0.15 | DSF.DatabaseMigrator |
| xunit.runner.visualstudio | 4.0.2 | DSF.API.Tests, DSF.Core.Domain.Tests, DSF.Core.Infrastructure.Tests, DSF.DatabaseMigrator.Tests |
| xunit.v3.mtp-off | 4.0.4 | DSF.API.Tests, DSF.Core.Domain.Tests, DSF.Core.Infrastructure.Tests, DSF.DatabaseMigrator.Tests |

São 244 ocorrências nos 12 projetos da solução, 63 pacotes distintos e 65 combinações pacote/versão. O inventário por projeto e a matriz de licenças estão nas evidências da MT.01.09. Publicação framework-dependent, SDK 10.0.404 e net10.0 preservados. A MT.01.12 está adiada até a disponibilidade de uma interface visual apresentável.

Restore e build aprovados; 281/281 testes com cobertura e Full 29/29. O Migrator confirmou 15/15 verificações em cada provedor TEST, com rollback e histórico preservado. A MT.01.12 fica adiada até existir uma interface visual apresentável; o encerramento geral aguarda homologação humana. [Termo final para revisão](../homologacao/DSF-TH-MT0113.md).
