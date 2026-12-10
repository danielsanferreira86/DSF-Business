# Changelog - DSF Business

Todas as alteracoes relevantes do projeto serao
documentadas neste arquivo.

## [Unreleased]

### MI00025 — Consolidação técnica (10/12/2026)

MI00025 aplicada exclusivamente em SQL Server TEST e PostgreSQL TEST. Conforme evidências da ordem: TS113–TS122, 20/20 execuções aprovadas com rollback e sem resíduos detectados; regressão .NET com cobertura 345/345 (API 17, Domain 146, Infrastructure 176, Migrator 6); auditoria estrutural com seeds sem divergências reportadas, 245 FKs e 287 mapeamentos por provedor. Preservação reportada dos 29 registros históricos anteriores por provedor. Conferência pré-staging: 58 checksums anteriores preservados e 60 atuais compatíveis com o manifesto, conforme conferência registrada. Verificação dos bytes staged e auditoria de segurança ainda pendentes. Não implica homologação de produção.

- PT.007 encerrada no escopo do contrato nominal de OrigemAuditoria (DA-PT007.01); valores 1–8 permanentes. Integração às futuras escritas permanece requisito funcional; produtor, origem e ator distintos.
- PT.003 aberta: cinco códigos cadastrais com formato ASCII e prefixo reservado DSF_, quatro limites de 1–50 e unidade de medida 1–10; CodigoCatalogo disponível, integração às escritas pendente. Índices preservados; divergência de unicidade por caixa permanece condicionante. Dois CHECKs de histórico reforçados (categorias MI/SE/MT/VD, cinco dígitos não todos zero, SHA-256 hexadecimal ASCII minúsculo).
- Documentos: preservar texto e zeros à esquerda em toda a cadeia; rejeitar controles na entrada e definir normalização por tipo e emissor. Três estratégias de unicidade preservadas; tabuladores internos e formas Unicode composta/decomposta permanecem condicionantes. Eventual chave canônica depende de análise de colisões e autorização específica.
- Geografia: MI00024 preservada; aceite físico limitado ao contrato comprovado. Validação antes da persistência, catálogos ISO/IBGE e vínculos comerciais ficam para implementação funcional. Mantida a ressalva sobre a evidência final SQL Server do TS112 não revisada independentemente.
- PT.004 aberta, próxima ordem específica: política por entidade, produtor, ator, campos protegidos, rollback e deduplicação. Demais pendências anteriores preservadas; Azure adiado até interface apresentável.

Aceite técnico condicionado da DSF-OC-00017.06/.07 aprovado por Daniel em 10/12/2026. A publicação Git ainda não foi homologada. Evidências: pacote DSF-OC-00017-20261210T115037Z.zip; matriz das 13 disposições. Não repetir testes sem alteração relevante ou necessidade justificada.


### MI00024 — Consolidação técnica (09/12/2026)

Baseline MI00024 em TEST (SQL Server e PostgreSQL): 24 migrations e cinco seeds por provedor; 58/58 checksums e filtros Git conferidos na auditoria pré-commit. MI00001–MI00022 e seeds históricos preservados. Regressão .NET: 330/330 (API 17, Domain 131, Infrastructure 176, Migrator 6). Não implica homologação de produção.

MI00023: códigos de perfil de 1 a 50 caracteres ASCII (A–Z, a–z, 0–9, sublinhado); prefixo DSF_ reservado sem distinção de caixa ASCII para personalizados, prefixo canônico nos nativos protegidos. Descrições Unicode preservadas. TS110/TS111 aprovados em TEST. Preservar unicidade existente; diferença de caixa do sufixo nativo global registrada, sem ampliar o aceite para outras collations.

MI00024: país e país da cidade armazenados com dois caracteres ASCII maiúsculos; cidade brasileira exige estado. Validador de domínio com 31 casos adicionais. TS112 PostgreSQL aprovado; SQL Server aprovado conforme confirmação local após reorganização das fixtures negativas antes das positivas, sem alterar migration. Evidência JSON final do SQL Server ainda não revisada independentemente. CHECK não garante rejeição de toda entrada bruta antes de conversão/truncamento; validação de entrada no backend e integração do validador ao fluxo de gravação permanecem necessárias. Catálogo ISO oficial e IBGE ficam para os cadastros funcionais.

Inventário MI00024 conforme, zero diferenças estruturais; 245 relacionamentos FK e 287 mapeamentos de colunas por provedor, cobertura completa. 638 comparações equivalentes e 37 encaminhadas à revisão manual. PT.003 permanece aberta. PT.007: TS109 e mapeamento nominal 1–8 validados; aceite formal da adoção do enum na persistência ainda não registrado. PT.004 permanece aberta: política por entidade, produtor único, ator, campos protegidos, rollback e deduplicação. MT.01 encerrada no escopo autorizado; Azure adiado até interface apresentável. PT.001, PT.002, PT.005, PT.006, PT.010, TM08 isolado e revisão comercial SNI preservados; TM04 condicionado à política de bloqueio.


### Auditoria e equivalência na MI00022 (09/12/2026)

TS109 verifica a persistência dos oito códigos de origem, a rejeição dos limites inválidos e o rollback nos dois provedores. A rodada identificou uma diferença Unicode no prefixo de perfil e verificou a imutabilidade das três tabelas de auditoria em TEST. PT.003 e PT.004 seguem abertas. [Registro técnico](docs/banco-de-dados/PT007-PT003-PT004-Saneamento.md).

### MT.01.08 — xUnit v3 (09/12/2026)

PT.008 encerrada no escopo técnico. Os quatro projetos usam xunit.v3.mtp-off 4.0.4 e runner 4.0.2 em VSTest. A baseline preserva 281 testes. Termo de referência: DSF-TH-MT0108.

### Segurança, regressão e publicação — 09/12/2026

Restore e build aprovados; 281/281 testes com cobertura e Full 29/29. O Migrator confirmou 15/15 verificações em cada provedor TEST, com rollback e histórico preservado. A MT.01.12 fica adiada até existir uma interface visual apresentável; o encerramento geral aguarda homologação humana.

### MT.01.07 — Infraestrutura de testes (2026-12-09)

Microsoft.NET.Test.Sdk 18.13.0 e coverlet.collector 10.1.1 nos quatro projetos de testes; TestHost, ObjectModel e Microsoft.CodeCoverage 18.13.0 transitivos. SDK 10.0.404, net10.0, VSTest, xUnit 2.9.3 e runners preservados. Restore e build 12/12, regressão 281/281, quatro TRX e quatro Cobertura únicos, integridade pós-instrumentação 24/24, Full 29/29 e Migrator TEST 6/6. RT01 encerrada por não reprodução, sem causa histórica conclusiva; reabrir se recorrente. Auditoria NuGet sem vulnerabilidades reportadas; auditoria ampliada e publicação Azure pendentes. [Termo](docs/homologacao/DSF-TH-MT0107.md).


### CU.001 — Primeiro MVP comercial (09/12/2026)

Planejamento aprovado por Daniel Santos Ferreira; implementação não iniciada. [Especificação](docs/casos-de-uso/DSF-CU-0001-Gestao-Comercial-Simplificada.md), [matriz de aderência](docs/casos-de-uso/DSF-CU-0001-Matriz-de-Aderencia.md) e [plano MVP.01](docs/casos-de-uso/DSF-CU-0001-Plano-de-Entregas.md). Gestão simplificada de dois negócios sob um CNPJ, com regime de caixa e visão individual e consolidada. Preservar roadmap, MI00022 e homologações; retomada da MT.01.06.05 após o fechamento documental de CU.001 (registro histórico). Prioridades e dependências constam no plano; nenhuma pendência cancelada.


- A Ordem 05.03 consolidou a MI00022 como baseline de trabalho após a homologação técnica condicionada da ST.01. As condições remanescentes estão no [backlog técnico](docs/desenvolvimento/DSF-Backlog-Tecnico.md).

- MI00022 ajusta os parâmetros BIGINT, DECIMAL(18,6) e horário com microssegundos. A regressão em TEST cobre a reutilização física do pool de auditoria, a contenção entre grafo e parâmetros e a verificação das credenciais técnicas de TEST pelo executor central.

- Fundação de dados em TEST até MI00021, com controles de módulos e parâmetros, contexto transacional de auditoria, identidade persistente e cinco seeds por provedor. Ver `docs/banco-de-dados/Fundacao-MI00021.md` e o relatório da Ordem 05.01 para os limites de cobertura.

### MT.01.06 — Npgsql e Microsoft.Extensions (2026-12-09)

Npgsql uniformizado em 11.0.0 nos sete projetos consumidores (duas referências diretas e cinco transitivas). Removida a exceção 10.0.0 do Migrator. Microsoft.Extensions.Options, DependencyInjection.Abstractions, Configuration.Abstractions e Options.ConfigurationExtensions atualizados para 11.0.0 no CPM. Removidas somente a configuração explícita Multiplexing=false e sua asserção correspondente; pooling convencional preservado. SDK 10.0.404 e net10.0 mantidos.

Grafo dos 12 projetos: 207 → 230 ocorrências, 59 → 60 pacotes distintos, 61 → 63 combinações pacote/versão; 37 atualizações, 23 adições, nenhuma remoção ou mudança de categoria. DiagnosticSource 11.0.0 é o único novo pacote distinto. Versões mistas Microsoft.Extensions 10.0.15/11.0.0 aceitas sem pinagem adicional.

Restore e build controlado aprovados sem erros ou avisos; 281/281 testes .NET, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico por provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas. Não somar verificações sobrepostas como testes únicos.

Integração real da API (PT.010), TM08 em instância isolada, regressão multibanco ampliada, auditoria de licenças e publicação framework-dependent com runtime .NET 10/Azure permanecem pendentes. MT.01.06 encerrada em 09/12/2026 no commit `2b59132f25aa71472aeb99d74f40dd426d64bb26` (develop), conforme aceite anterior.

[Termo técnico](docs/homologacao/DSF-TH-MT0106.md).

### MT.01.05 — Modernização do SqlClient e Cryptography (2026-12-09)

SqlClient e SNI.runtime uniformizados em 8.0.0 e Cryptography.Pkcs em 10.0.15 nos dois projetos consumidores analisados. Removida a exceção SqlClient 6.1.3 do Migrator. Dapper 2.1.100, Npgsql (backend 10.0.4 e Migrator 10.0.0), SDK 10.0.404 e net10.0 preservados. Somente Directory.Packages.props foi alterado na implementação; migrations e fontes preservados.

Restore e build com ExitCode 0 e zero avisos técnicos detectados; auditoria NuGet em 12 projetos com zero vulnerabilidades reportadas; regressão 281/281, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico em cada provedor). Não somar suítes sobrepostas como testes distintos.

Azure.Identity, Azure.Core, Microsoft.Identity.Client, Microsoft.Identity.Client.Extensions.Msal, Microsoft.IdentityModel.JsonWebTokens, Microsoft.IdentityModel.Protocols.OpenIdConnect e Microsoft.IdentityModel.Tokens estão ausentes nos dois grafos analisados. PT009 encerrada formalmente no escopo homologado em 09/12/2026.

[Termo técnico](docs/homologacao/DSF-TH-MT0105.md). Encerrada definitivamente em 09/12/2026 por Daniel Santos Ferreira; auditoria pré-publicação aprovada, commit `474734fae881fd08839aff11fb2559968b82fdf0`, push em origin/develop confirmado, divergência 0/0 e working tree limpa. PT009 encerrada no escopo homologado. Evidência local: relatório local de encerramento MT0105.

### MT.01.04 — Uniformização do Dapper (2026-12-09)

- Dapper 2.1.100 uniformizado no backend e DatabaseMigrator; restore e build aprovados, 281/281 testes, Full 29/29 e seis cenários do Migrator em TEST (TM11, TM12 e preservação do histórico em cada provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas pelas fontes disponíveis. Aplicação de migrations e rollback adicional não homologados nesta rodada; integração real da API e Azure permanecem pendentes.
- [Termo técnico](docs/homologacao/DSF-TH-MT0104.md); Encerrada definitivamente em 09/12/2026 por Daniel Santos Ferreira; auditoria de segurança aprovada, commit `62f413ae369e150b5278672a9296226de84b2bc3`, push em origin/develop confirmado, divergência 0/0 e working tree limpa. Evidência local: `MT0104-Encerramento-20261209-110606.txt`.

### MT.01.03 — Implantação do CPM e aceite da H.13.06 (2026-12-08)

- Centralizadas as versões NuGet na raiz e preservadas quatro exceções por consumidor. A comparação dos grafos encontrou zero divergências nas 264 ocorrências de dependências.
- Corrigida a rejeição de inicialização em F05. A regressão passou de 279/279 para 281/281 testes distintos. Api 17/17, Executor 12/12 e Full 29/29; dez rodadas consecutivas da Api aprovaram 170/170 execuções. [DSF-OC-00030](docs/banco-de-dados/DSF-OC-00030-Ocorrencia-e-Correcao-F05.md)
- Registrado o aceite da H.13.06 por Daniel Santos Ferreira no [termo técnico, revisão 1.0](docs/homologacao/DSF-TH-MT0103.md). H.14 concluída em 08/12/2026: commit `89bec10869d76b80a2f497b3f7f064d6b25974bf`, push em origin/develop, divergência 0/0 e working tree limpa, conforme relatório local MT0103-H14-Encerramento-20261208-130046.txt.

### ST.02.04 — Configuração e Injeção de Dependências (2026-12-07)

#### Adicionado

- Infraestrutura de configurações tipadas com Options.
- Configuração explícita dos ambientes Development, Test, Staging e Production.
- Contrato e implementação de fornecimento seguro de credenciais.
- Executor PowerShell integrado ao DPAPI e Environment Guard.
- Registradores de dependências por camada.
- Validação obrigatória na inicialização da API.
- Proteção Fail Closed.
- Projeto DSF.Core.Infrastructure.Tests com 80 novos testes.
- Rotinas de homologação funcional da API e do executor PowerShell.
- Documento técnico DSF-0007.

#### Alterado

- Centralização das dependências NuGet do backend.
- Atualização das dependências Microsoft.Extensions utilizadas na etapa para 10.0.15.
- Integração da raiz de composição no Program.cs.

#### Corrigido

- Chave excedente em DatabaseCredentialException.cs.
- Referências ausentes no projeto DSF.Core.Infrastructure.Tests.
- Critério de validação da rejeição EX08.

#### Homologação

- 11 projetos compilados.
- Zero erros e avisos.
- 168/168 testes automatizados .NET aprovados.
- 15/15 cenários funcionais da API aprovados.
- 12/12 cenários funcionais do executor aprovados.
- 195/195 verificações consolidadas.

Nenhuma conexão real com banco de dados foi necessária para a homologação desta etapa.

### ST.02.05.08 — Homologação funcional da inicialização da API — Grupo 05.B (2026-12-07)

#### Adicionado

- Projeto DSF.API.Tests integrado à solução DSF-Business.slnx.
- Infraestrutura de testes funcionais com xUnit e Microsoft.AspNetCore.Mvc.Testing.
- Host de testes com substituição controlada das dependências de persistência e fornecimento de credenciais.
- Matriz funcional da API composta por 17 cenários.
- ExecutorProbe independente da solução principal.
- Gerenciamento e isolamento dos processos auxiliares mediante Windows Job Object.
- Identificação individual das execuções, cenários e processos auxiliares.
- Verificação da identidade dos processos responsáveis pelos listeners HTTP.
- Verificação de integridade das cópias do executor oficial e do Environment Guard mediante SHA-256.
- Geração de evidências individualizadas por execução.
- Consolidação das evidências mediante manifesto SHA-256.
- Documento técnico DSF-0008 — Validação de Inicialização da API, revisão 1.0.

#### Alterado

- Test-DsfApiStartup.ps1 adaptado para coordenar as suítes Api, Executor e Full.
- Test-DsfApiExecutor.ps1 adaptado para utilizar o ExecutorProbe em ambiente temporário isolado.
- Program.cs adaptado para permitir a utilização do host de testes mediante declaração partial da classe Program.
- DSF-0007 complementado com referência à infraestrutura de homologação funcional.
- README atualizado com a baseline técnica e os procedimentos de execução.
- Backlog Técnico atualizado com as entregas e pendências da etapa.

#### Segurança e isolamento

- Preservação do StartupConfigurationValidator.
- Preservação do DatabaseStartupValidator.
- Preservação da proteção Fail Closed.
- Preservação do Invoke-DsfApi.ps1.
- Preservação do DsfEnvironmentGuard.psm1.
- Preservação do Invoke-DsfValidation.ps1.
- Preservação das migrations publicadas.
- Utilização exclusiva de credenciais fictícias nas suítes funcionais.
- Ausência de mecanismos de fallback para a aplicação real.
- Restrição dos listeners HTTP auxiliares ao endereço 127.0.0.1.
- Encerramento controlado dos processos auxiliares.
- Preservação das variáveis de ambiente do processo pai.
- Limpeza dos recursos temporários pertencentes à execução.

#### Homologação

- 12 projetos integrados à solução.
- Compilação da solução com zero erros e avisos.
- Compilação independente do ExecutorProbe com zero erros e avisos.
- 82/82 testes DSF.Core.Domain.Tests aprovados.
- 174/174 testes DSF.Core.Infrastructure.Tests aprovados.
- 6/6 testes DSF.DatabaseMigrator.Tests aprovados.
- 17/17 testes DSF.API.Tests aprovados.
- 279/279 testes automatizados .NET aprovados.
- 17/17 cenários da suíte Api aprovados.
- 12/12 cenários da suíte Executor aprovados.
- 12/12 cenários da repetição da suíte Executor aprovados.
- 29/29 cenários da suíte Full aprovados.
- 34/34 hashes do manifesto de evidências conferidos.
- Documentação técnica DSF-0008 homologada na revisão 1.0.

Os quantitativos das suítes funcionais não devem ser somados indiscriminadamente aos testes automatizados .NET, pois existem cenários executados em mais de uma modalidade.

#### Limitações e pendências

- A homologação funcional da inicialização não comprova conectividade real com SQL Server ou PostgreSQL.
- Testes de integração real permanecem condicionados à autorização específica e à utilização exclusiva dos ambientes TEST.
- Encerramento formal da ST.02.05.08 — Grupo 05.B concluído em 07/12/2026.
- Etapas H.01 a H.15 integralmente homologadas.
- Aceite definitivo formalizado no [Termo de Homologação DSF-TH-ST020508-05B](docs/homologacao/DSF-TH-ST020508-05B.md).
- Fechamento Git homologado em 07/12/2026, mediante auditoria de segurança, commit consolidado 6f4e0fb e sincronização com origin/develop.

Documentação complementar: [DSF-0008 — Validação de Inicialização da API](docs/desenvolvimento/DSF-0008-Validacao-de-Inicializacao-da-API.md).

### Fixed

- MI00017 (DSF-OC-00025): alfabeto ASCII do login em SQL Server e PostgreSQL.
- DSF-OC-00026: reconhecimento de nomes exatos entre aspas nos diagnósticos do SQL Server.
- Sondas de prontidão do SQL Server consultam o bloqueio sem ocupar o recurso da conexão A.
- Executores registram contagens das fixtures de segurança e verificam os diagnósticos por código e identificador exato.

### Planned

- Restrições e índices (ST.01.06.07), auditoria, seeds e integridade.
- Adaptar executor de homologação à revisão MI00010 e evoluir Migrator.
- Integração dos oito testes negativos ao Validation Manager.
- Identificação persistente dos ambientes e controles de produção.

## [baseline-structure-v0.1.0] - 2026-12-04 (fechamento Git pendente)

### Added

- MI00003–MI00010 nos dois provedores; 63 tabelas por banco TEST.
- Auditor estrutural, testes semânticos v0.1.3 e DSF-0007.

### Fixed

- DSF-OC-00012 a DSF-OC-00017, detalhadas no DSF-0007.

### Validation

- Inventário MI00010 conforme; 575 comparações semânticas, 40 com revisão manual.
- 24/24 testes complementares, históricos preservados e ExitCode 0, conforme confirmação local. Sem aplicação em DEV.

## [baseline-migrator-v0.1.0] - 2026-12-04

### Added

- Manifesto SHA256, MI00001 e MI00002 para ambos os provedores, Migrator .NET 10 e solução SLNX.
- Executor de homologação v1.1.0 e documentação DSF-0006.

### Fixed

- DSF-OC-00009 a 00011, conforme DSF-0006.

### Validation

- 6 testes unitários, 22 + 8 verificações integradas, matriz 24/24 incluindo MI00002 real em TEST, conforme homologação local. Tag prevista para fechamento.

## [baseline-database-v0.1.0] - 2026-12-04

### Added

- Provisionamento DEV/TEST SQL Server e PostgreSQL (PV00001–PV00005 por provedor).
- Credenciais DPAPI, roles segregadas, isolamento e snapshots de segurança.
- Environment Guard v1.0.0 e Validation Manager v1.0.0.
- DSF-0005: provisionamento, segurança e evidências reportadas.

### Changed

- DSF-0002 v0.3.0: entregas agrupadas, regressão por marco e pasta _local ignorada.
- README com comandos de validação e estado do projeto.
- Executores integrados ao Guard: conexões v1.2.0; permissões e isolamento de ambos os provedores v1.1.0.

### Fixed

- Oito ocorrências DSF-OC-00001 a DSF-OC-00008, detalhadas no DSF-0005.

### Validation

- Full 260/260, ExitCode 0, nove credenciais preservadas; oito testes negativos adicionais homologados separadamente (268 distintos). Resultados reportados pelo responsável local.

## [Fundação arquitetural] - 2026-12-04

### Added

- Arquitetura inicial do DSF Business Starter Kit.
- Definicao dos 17 ADRs iniciais.
- Modelagem conceitual e logica de 63 entidades.
- Documentacao tecnica DSF-0001 a DSF-0004.
- Suporte arquitetural ao SQL Server e PostgreSQL.
- Estrutura inicial do monorepo.
- Padronizacao das ferramentas de desenvolvimento.

### Planned

- Implementacao fisica das entidades dos bancos de dados.
- Infraestrutura de migrations e seeds.
- Seguranca e auditoria.
- Backend, frontend e aplicacao mobile.
- Automacao de builds, testes e releases.
