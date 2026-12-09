# DSF Business Starter Kit

## Objetivo

Plataforma modular para desenvolvimento de sistemas
empresariais, ERP, DMS e aplicacoes operacionais.

## Baseline de trabalho

A MI00022 é a baseline de trabalho do SQL Server e do PostgreSQL. A ST.01 recebeu homologação técnica condicionada. O [manifesto](database/manifest.json) registra 22 migrations e cinco seeds por provedor. Os [contratos da MI00022](docs/banco-de-dados/MI00022-Encerramento-ST01.md) e o [backlog técnico](docs/desenvolvimento/DSF-Backlog-Tecnico.md) documentam o ponto de retomada.

A ST.02 encontra-se em desenvolvimento, com a ST.02.05.08 — Grupo 05.B homologada definitivamente em 07/12/2026, dentro do escopo funcional estabelecido.

### Modernização da fundação — MT.01.03

O Central Package Management concentra as versões NuGet no arquivo da raiz. Com o SDK .NET 10.0.404 e o alvo net10.0, os grafos anterior e posterior dos 13 projetos inventariados permaneceram idênticos. A correção F05 elevou a regressão de 279/279 para **281/281**. A suíte Api passou em 17/17, a Executor em 12/12 e a Full em 29/29. Dez rodadas consecutivas da Api somaram 170/170 execuções de estabilidade. [Ocorrência DSF-OC-00030](docs/banco-de-dados/DSF-OC-00030-Ocorrencia-e-Correcao-F05.md)

Daniel Santos Ferreira homologou a H.13.06 em 08/12/2026. H.14 concluída em 08/12/2026: commit `89bec10869d76b80a2f497b3f7f064d6b25974bf`, push em origin/develop, divergência 0/0 e working tree limpa, conforme relatório local MT0103-H14-Encerramento-20261208-130046.txt. [Termo técnico, revisão 1.1](docs/homologacao/DSF-TH-MT0103.md)

### MT.01.04 — Uniformização do Dapper (09/12/2026)

Dapper 2.1.100 uniformizado no backend e DatabaseMigrator; restore e build aprovados, 281/281 testes, Full 29/29 e seis cenários do Migrator em TEST (TM11, TM12 e preservação do histórico em cada provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas pelas fontes disponíveis. Aplicação de migrations e rollback adicional não homologados nesta rodada; integração real da API e Azure permanecem pendentes. [Termo técnico](docs/homologacao/DSF-TH-MT0104.md). Encerrada definitivamente em 09/12/2026 por Daniel Santos Ferreira; auditoria de segurança aprovada, commit `62f413ae369e150b5278672a9296226de84b2bc3`, push em origin/develop confirmado, divergência 0/0 e working tree limpa. Evidência local: `MT0104-Encerramento-20261209-110606.txt`.

### MT.01.05 — Modernização do SqlClient e Cryptography (09/12/2026)

SqlClient e SNI.runtime uniformizados em 8.0.0 e Cryptography.Pkcs em 10.0.15 nos dois projetos consumidores analisados. Removida a exceção SqlClient 6.1.3 do Migrator. Dapper 2.1.100, Npgsql (backend 10.0.4 e Migrator 10.0.0), SDK 10.0.404 e net10.0 preservados. Somente Directory.Packages.props foi alterado na implementação; migrations e fontes preservados.

Restore e build com ExitCode 0 e zero avisos técnicos detectados; auditoria NuGet em 12 projetos com zero vulnerabilidades reportadas; regressão 281/281, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico em cada provedor). Não somar suítes sobrepostas como testes distintos.

Azure.Identity, Azure.Core, Microsoft.Identity.Client, Microsoft.Identity.Client.Extensions.Msal, Microsoft.IdentityModel.JsonWebTokens, Microsoft.IdentityModel.Protocols.OpenIdConnect e Microsoft.IdentityModel.Tokens estão ausentes nos dois grafos analisados. PT009 encerrada formalmente no escopo homologado em 09/12/2026.

[Termo técnico](docs/homologacao/DSF-TH-MT0105.md). Encerrada definitivamente em 09/12/2026 por Daniel Santos Ferreira; auditoria pré-publicação aprovada, commit `474734fae881fd08839aff11fb2559968b82fdf0`, push em origin/develop confirmado, divergência 0/0 e working tree limpa. PT009 encerrada no escopo homologado. Evidência local: relatório local de encerramento MT0105.

### MT.01.06 — Npgsql e Microsoft.Extensions (09/12/2026)

Npgsql uniformizado em 11.0.0 nos sete projetos consumidores (duas referências diretas e cinco transitivas). Removida a exceção 10.0.0 do Migrator. Microsoft.Extensions.Options, DependencyInjection.Abstractions, Configuration.Abstractions e Options.ConfigurationExtensions atualizados para 11.0.0 no CPM. Removidas somente a configuração explícita Multiplexing=false e sua asserção correspondente; pooling convencional preservado. SDK 10.0.404 e net10.0 mantidos.

Grafo dos 12 projetos: 207 → 230 ocorrências, 59 → 60 pacotes distintos, 61 → 63 combinações pacote/versão; 37 atualizações, 23 adições, nenhuma remoção ou mudança de categoria. DiagnosticSource 11.0.0 é o único novo pacote distinto. Versões mistas Microsoft.Extensions 10.0.15/11.0.0 aceitas sem pinagem adicional.

Restore e build controlado aprovados sem erros ou avisos; 281/281 testes .NET, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico por provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas. Não somar verificações sobrepostas como testes únicos.

Integração real da API (PT.010), TM08 em instância isolada, regressão multibanco ampliada, auditoria de licenças e publicação framework-dependent com runtime .NET 10/Azure permanecem pendentes. MT.01.06 encerrada em 09/12/2026 no commit `2b59132f25aa71472aeb99d74f40dd426d64bb26` (develop), conforme aceite anterior.

[Termo técnico](docs/homologacao/DSF-TH-MT0106.md).

### MT.01.07 — Infraestrutura de testes (09/12/2026)

Microsoft.NET.Test.Sdk 18.13.0 e coverlet.collector 10.1.1 nos quatro projetos de testes; TestHost, ObjectModel e Microsoft.CodeCoverage 18.13.0 transitivos. SDK 10.0.404, net10.0, VSTest, xUnit 2.9.3 e runners preservados. Restore e build 12/12, regressão 281/281, quatro TRX e quatro Cobertura únicos, integridade pós-instrumentação 24/24, Full 29/29 e Migrator TEST 6/6. RT01 encerrada por não reprodução, sem causa histórica conclusiva; reabrir se recorrente. Auditoria NuGet sem vulnerabilidades reportadas; auditoria ampliada e publicação Azure pendentes. [Termo](docs/homologacao/DSF-TH-MT0107.md).

### MT.01.08 — xUnit v3 (09/12/2026)

PT.008 encerrada no escopo técnico. Os quatro projetos usam xunit.v3.mtp-off 4.0.4 e runner 4.0.2 em VSTest. A baseline preserva 281 testes. Termo de referência: DSF-TH-MT0108.

### MT.01.09–MT.01.13

Restore e build aprovados; 281/281 testes com cobertura e Full 29/29. O Migrator confirmou 15/15 verificações em cada provedor TEST, com rollback e histórico preservado. A MT.01.12 fica adiada até existir uma interface visual apresentável; o encerramento geral aguarda homologação humana. [Termo consolidado](docs/homologacao/DSF-TH-MT0113.md).

## Arquitetura

- Backend: C# / ASP.NET Core / .NET 10
- Frontend: React / TypeScript / Vite
- Mobile: React Native / Expo
- Persistencia: Dapper 2.1.100
- Bancos: SQL Server e PostgreSQL
- Arquitetura: Monolito modular

## Caracteristicas fundamentais

- Multiempresa e multifilial
- Suporte multibanco
- Seguranca granular
- Auditoria contextual e transacional
- Parametrizacao hierarquica
- Modularidade
- Identidade visual personalizavel
- Documentacao tecnica integrada

## Documentacao

- [Arquitetura e requisitos](docs/arquitetura/DSF-0001-Arquitetura-e-Requisitos.md)
- [Padroes de desenvolvimento](docs/desenvolvimento/DSF-0002-Padroes-de-Desenvolvimento.md)
- [Modelo conceitual](docs/banco-de-dados/DSF-0003-Modelo-Conceitual.md)
- [Modelo logico](docs/banco-de-dados/DSF-0004-Modelo-Logico.md)

- [Provisionamento e segurança](docs/banco-de-dados/DSF-0005-Provisionamento-e-Seguranca.md)

- [Versionamento do banco](docs/banco-de-dados/DSF-0006-Versionamento-do-Banco.md)

- [Homologação estrutural](docs/banco-de-dados/DSF-0007-Homologacao-Estrutural.md)

- [Configuração e Injeção de Dependências](docs/desenvolvimento/DSF-0007-Configuracao-e-Injecao-de-Dependencias.md)
- [Validação de Inicialização da API](docs/desenvolvimento/DSF-0008-Validacao-de-Inicializacao-da-API.md)
- [Backlog Técnico](docs/desenvolvimento/DSF-Backlog-Tecnico.md)

- [DSF-TH-ST020508-05B — Termo de Homologação Técnica](docs/homologacao/DSF-TH-ST020508-05B.md)

## Estrutura

| Diretorio | Responsabilidade |
|---|---|
| backend | API, Core, Business e modulos |
| apps | Aplicacoes web e mobile |
| packages | Bibliotecas compartilhadas |
| database | Scripts e migrations |
| docs | Documentacao versionada |
| scripts | Automacoes |
| tools | Ferramentas independentes .NET |
| tests | Testes automatizados |
| _local | Arquivos auxiliares locais, ignorados pelo Git |

## Backend

### ST.02.04 — Configuração e Injeção de Dependências

**Situação: Homologada**

- Configurações tipadas utilizando o padrão Options.
- Configuração isolada por ambiente.
- Gerenciamento seguro de credenciais com DPAPI para DEV e TEST.
- Backend independente do sistema operacional.
- Integração com Environment Guard.
- Injeção de dependências organizada por camada.
- Validação obrigatória na inicialização.
- Proteção Fail Closed.
- 11 projetos compilados sem erros ou avisos.
- 168 testes automatizados .NET aprovados.
- 27 cenários funcionais aprovados.

**Total consolidado: 195/195 verificações aprovadas.**

Documentação: [DSF-0007 — Configuração e Injeção de Dependências](docs/desenvolvimento/DSF-0007-Configuracao-e-Injecao-de-Dependencias.md)

Próxima etapa: ST.02.05 — Infraestrutura de Persistência Multibanco.

### ST.02.05.08 — Homologação funcional da inicialização da API

**Situação: Homologada definitivamente em 07/12/2026.**

- Projeto DSF.API.Tests integrado à solução.
- Homologação funcional da inicialização da API utilizando xUnit e Microsoft.AspNetCore.Mvc.Testing.
- Preservação dos validadores obrigatórios e da proteção Fail Closed.
- Simulação controlada das dependências de persistência.
- ExecutorProbe independente da solução principal.
- Isolamento dos processos auxiliares mediante Windows Job Object.
- Preservação do executor oficial e do Environment Guard.
- Utilização exclusiva de credenciais fictícias.
- Geração de evidências rastreáveis e manifesto SHA-256.
- Execução funcional sem conexões com bancos de dados reais.

#### Baseline técnica

| Componente | Resultado |
|---|---:|
| Projetos integrados à solução | 12 |
| DSF.Core.Domain.Tests | 82/82 |
| DSF.Core.Infrastructure.Tests | 174/174 |
| DSF.DatabaseMigrator.Tests | 6/6 |
| DSF.API.Tests | 17/17 |
| Total de testes .NET | 279/279 |
| Suíte Api | 17/17 |
| Suíte Executor | 12/12 |
| Suíte Full | 29/29 |

A solução principal e o ExecutorProbe foram compilados sem erros ou avisos.

Os resultados das suítes funcionais não constituem uma contagem adicional independente da regressão .NET.

Documentação: [DSF-0008 — Validação de Inicialização da API](docs/desenvolvimento/DSF-0008-Validacao-de-Inicializacao-da-API.md), revisão 1.0.

A homologação funcional isolada não substitui os testes de integração real com SQL Server e PostgreSQL.

#### Limitações e pendências

- A homologação funcional da inicialização não comprova conectividade real com SQL Server ou PostgreSQL.
- Testes de integração real permanecem condicionados à autorização específica e à utilização exclusiva dos ambientes TEST.
- Documentação técnica e documentos de acompanhamento integralmente homologados.
- Parecer técnico definitivo aprovado em 07/12/2026.
- Encerramento formal concluído em 07/12/2026, conforme Termo de Homologação DSF-TH-ST020508-05B.
- Fechamento Git homologado em 07/12/2026, com commit 6f4e0fb sincronizado com origin/develop.

## Situacao

Em desenvolvimento.

- Provisionamento local DEV/TEST homologado.
- MI00022 estabelecida como baseline de trabalho dos dois provedores.
- ST.01 com homologação técnica condicionada.
- ST.02.04 homologada.
- ST.02.05.08 — Grupo 05.B homologada definitivamente em 07/12/2026.
- Baseline atual de regressão automatizada .NET: 281/281 testes aprovados (MT.01.07).
- Integração real da inicialização da API condicionada à autorização específica.
- Fechamento Git concluído e sincronização remota confirmada.

Termo de aceite: [DSF-TH-ST020508-05B — Termo de Homologação Técnica](docs/homologacao/DSF-TH-ST020508-05B.md).

## Validação

Windows PowerShell 5.1, a partir da raiz:

```powershell
.\scripts\validation\Invoke-DsfValidation.ps1 -Mode Full
```

Modos adicionais: Guard, SqlServer, PostgreSql e Quick (com -Suite). Regressão Full homologada: 260/260; oito cenários negativos adicionais homologados separadamente. Consulte DSF-0005 para pré-requisitos e limitações. Credenciais fora do repositório.

### Validação funcional da inicialização da API

Executar a partir da raiz do repositório, utilizando Windows PowerShell:

**Suíte Api:**

```powershell
powershell.exe -NoProfile -File .\scripts\validation\Test-DsfApiStartup.ps1 -Suite Api -HttpPort 5100
```

**Suíte Executor:**

```powershell
powershell.exe -NoProfile -File .\scripts\validation\Test-DsfApiStartup.ps1 -Suite Executor -HttpPort 5100
```

**Suíte Full:**

```powershell
powershell.exe -NoProfile -File .\scripts\validation\Test-DsfApiStartup.ps1 -Suite Full -HttpPort 5100
```

| Suíte | Baseline homologada |
|---|---:|
| Api | 17/17 |
| Executor | 12/12 |
| Full | 29/29 |

As suítes utilizam dependências simuladas e credenciais fictícias, sem necessidade de conexão com bancos de dados reais.

Os pré-requisitos, procedimentos de execução, critérios de aprovação e limitações encontram-se no [DSF-0008](docs/desenvolvimento/DSF-0008-Validacao-de-Inicializacao-da-API.md).

## Migrator

```powershell
dotnet test .\DSF-Business.slnx --tl:off
.\scripts\database\Invoke-DsfDatabaseMigrator.ps1 -Provider SqlServer -Environment Test -Mode Plan
```

Para PostgreSQL, usar `-Provider PostgreSql`. Apply modifica o banco TEST; somente após revisão do Plan. Validate não conecta. Executor de homologação v1.1.0 requer adaptação à MI00010 antes de nova regressão. Consulte DSF-0006.

## Auditoria estrutural

Consulte DSF-0007 para os comandos, evidências e limites da baseline MI00010. DEV ainda não recebeu as migrations.

## Propriedade intelectual

Projeto privado.
Distribuicao e utilizacao sujeitas a autorizacao do titular.


## CU.001 — Primeiro MVP comercial (09/12/2026)

Planejamento aprovado por Daniel Santos Ferreira; implementação não iniciada. [Especificação](docs/casos-de-uso/DSF-CU-0001-Gestao-Comercial-Simplificada.md), [matriz de aderência](docs/casos-de-uso/DSF-CU-0001-Matriz-de-Aderencia.md) e [plano MVP.01](docs/casos-de-uso/DSF-CU-0001-Plano-de-Entregas.md). Gestão simplificada de dois negócios sob um CNPJ, com regime de caixa e visão individual e consolidada. Preservar roadmap, MI00022 e homologações; retomada da MT.01.06.05 após o fechamento documental de CU.001 (registro histórico). Prioridades e dependências constam no plano; nenhuma pendência cancelada.
