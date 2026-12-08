# DSF-0008 — Validação de Inicialização da API

| Identificação | Informação |
|---|---|
| Projeto | DSF Business Starter Kit |
| Etapa | ST.02.05.08 — Grupo 05.B |
| Revisão | 1.1 |
| Data | 08/12/2026 |
| Autor | Daniel Santos Ferreira |
| Situação | Grupo 05.B homologado definitivamente no escopo funcional em 07/12/2026. Complementação documental 1.1 em revisão manual. |

## 1. Objetivo

Estabelecer a infraestrutura de homologação funcional da inicialização da API e do executor PowerShell, preservando os mecanismos obrigatórios de validação, segurança e isolamento do DSF Business.

A homologação deve permitir a execução automatizada dos cenários positivos e negativos sem depender de conexões com bancos de dados reais ou da utilização de credenciais reais.

## 2. Escopo

A infraestrutura de homologação contempla:

- Validação das configurações obrigatórias de inicialização.
- Simulação da abertura de conexões com bancos de dados.
- Validação dos comportamentos de rejeição da inicialização.
- Validação funcional do executor PowerShell.
- Isolamento dos processos auxiliares.
- Preservação das variáveis de ambiente do processo pai.
- Geração de evidências rastreáveis.
- Execução independente e integrada das suítes de testes.

A homologação não substitui os testes de integração real com SQL Server e PostgreSQL.

## 3. Princípios arquiteturais

- Preservação da proteção Fail Closed.
- Preservação dos validadores obrigatórios da aplicação.
- Separação entre aplicação real e infraestrutura de testes.
- Substituição de dependências exclusivamente no host de testes.
- Ausência de credenciais reais nas suítes funcionais.
- Ausência de dependência de bancos de dados reais.
- Preservação do executor oficial e do Environment Guard.
- Isolamento dos artefatos temporários.
- Rastreabilidade das execuções.
- Ausência de mecanismos de fallback para a aplicação real.

## 4. Arquitetura de homologação

A infraestrutura está organizada em duas suítes funcionalmente independentes, coordenadas pelo script Test-DsfApiStartup.ps1.

| Componente | Responsabilidade |
|---|---|
| DSF.API.Tests | Homologação funcional da inicialização da API |
| Test-DsfApiStartup.ps1 | Coordenação das suítes Api, Executor e Full |
| Test-DsfApiExecutor.ps1 | Homologação funcional do executor PowerShell |
| ExecutorProbe | Host HTTP auxiliar independente |
| ExecutorJob.cs | Isolamento e gerenciamento dos processos auxiliares |
| Invoke-DsfApi.ps1 | Executor oficial de inicialização |
| DsfEnvironmentGuard.psm1 | Validação das políticas de ambiente |

### 4.1 Suíte Api

A suíte Api utiliza o projeto DSF.API.Tests, integrado à solução DSF-Business.slnx.

O host de testes utiliza Microsoft.AspNetCore.Mvc.Testing e permite a substituição controlada das dependências relacionadas à abertura de conexões e ao fornecimento de credenciais.

Os validadores obrigatórios da aplicação permanecem ativos.

### 4.2 Suíte Executor

A suíte Executor utiliza um host HTTP auxiliar denominado ExecutorProbe.

O host é compilado independentemente da solução principal e não deve estabelecer conexões com bancos de dados.

A execução ocorre em uma estrutura temporária isolada, utilizando cópias do executor oficial e do Environment Guard.

### 4.3 Suíte Full

A suíte Full coordena a execução das suítes Api e Executor.

A aprovação integrada exige a conclusão bem-sucedida de ambas as matrizes funcionais.

### 4.4 Separação de responsabilidades

A infraestrutura de homologação não deve modificar o comportamento da aplicação real para facilitar a execução dos testes.

Os mecanismos de simulação e isolamento devem permanecer restritos aos projetos e scripts destinados à homologação.

## 5. Validadores obrigatórios

A homologação funcional da inicialização deve preservar os mecanismos obrigatórios de validação da aplicação.

### 5.1 StartupConfigurationValidator

Responsável pela validação das configurações obrigatórias de inicialização, conforme as políticas de ambiente e segurança estabelecidas pelo projeto.

Configurações inválidas devem impedir a inicialização da aplicação antes da abertura de conexões com bancos de dados.

### 5.2 DatabaseStartupValidator

Responsável pela validação da disponibilidade da conexão durante a inicialização da aplicação.

Na suíte Api, a abertura da conexão é simulada mediante a substituição da fábrica de conexões no host de testes.

O validador não deve ser removido ou substituído para viabilizar a homologação.

### 5.3 Comportamento Fail Closed

A inicialização deve ser interrompida quando as configurações obrigatórias não atenderem aos critérios estabelecidos.

Nos cenários de configuração inválida da suíte Api, são exigidos:

- Interrupção da inicialização mediante exceção.
- Registro de diagnóstico com nível Critical.
- Mensagem iniciada por "Inicialização bloqueada.".
- Código de saída igual a 1.
- Nenhuma tentativa de abertura de conexão.

Nos cenários de falha simulada de conexão, deve ocorrer uma única tentativa de abertura e a propagação da exceção original.

## 6. Host de testes da API

### 6.1 Infraestrutura

O projeto DSF.API.Tests utiliza xUnit e Microsoft.AspNetCore.Mvc.Testing para executar a homologação funcional da inicialização.

A infraestrutura utiliza WebApplicationFactory e ConfigureTestServices para configurar um host de testes independente.

As configurações de ambiente e persistência são fornecidas mediante configuração em memória.

### 6.2 Substituição de dependências

| Contrato | Implementação de testes |
|---|---|
| IDatabaseConnectionFactory | FakeDatabaseConnectionFactory |
| IDatabaseCredentialProvider | FakeDatabaseCredentialProvider |
| ILoggerProvider | StartupLog |

A substituição das dependências ocorre exclusivamente no host de testes.

A fábrica de conexões permite controlar a quantidade de tentativas de abertura, o descarte da conexão e a ocorrência de falhas simuladas.

O provedor de credenciais fornece valores fictícios para os cenários funcionais.

O componente StartupLog permite identificar o diagnóstico crítico de bloqueio da inicialização.

### 6.3 Preservação do código de saída

O valor original de Environment.ExitCode é armazenado antes da execução de cada cenário e restaurado ao término, mediante bloco finally.

Essa medida evita que o código de saída de um cenário negativo permaneça como efeito colateral para os demais testes.

### 6.4 Contrato HTTP

Nos cenários positivos, a requisição GET / deve retornar HTTP 200 e o seguinte conteúdo funcional:

| Propriedade | Valor esperado |
|---|---|
| aplicacao | DSF Business |
| componente | API |
| status | Online |

Também deve ocorrer exatamente uma abertura de conexão simulada, seguida do descarte da conexão.

## 7. ExecutorProbe e isolamento de processos

### 7.1 Identificação do host auxiliar

O ExecutorProbe é um projeto ASP.NET Core independente, destinado exclusivamente à homologação funcional do executor PowerShell.

| Propriedade | Valor |
|---|---|
| Projeto | ExecutorProbe |
| SDK | Microsoft.NET.Sdk.Web |
| Framework | net10.0 |
| AssemblyName | DSF.API |
| Version | 0.0.5.2 |
| AssemblyVersion | 0.0.5.2 |
| UseAppHost | false |
| Integração à solução principal | Não |

A nomenclatura DSF.API é intencional e atende ao contrato de execução do launcher oficial.

O assembly auxiliar não deve ser confundido com o assembly da aplicação real.

### 7.2 Artefatos de execução

Os artefatos necessários ao host auxiliar são:

- DSF.API.dll
- DSF.API.deps.json
- DSF.API.runtimeconfig.json

Os artefatos devem permanecer restritos à infraestrutura de homologação.

Não devem substituir os binários da aplicação real.

### 7.3 Validação do ambiente recebido

Antes de disponibilizar o endpoint HTTP, o ExecutorProbe verifica:

- Identificador da execução.
- Identificador do cenário.
- Ambiente Dev ou Test.
- Provedor SqlServer ou PostgreSql.
- Porta HTTP entre 1024 e 65535.
- Argumentos de inicialização.
- Endereço HTTP restrito a 127.0.0.1.
- Variáveis ASPNETCORE_ENVIRONMENT e DOTNET_ENVIRONMENT.
- Nome e habilitação do ambiente.
- Provedor, servidor, porta, nome e usuário do banco.
- Identidade esperada do ambiente mediante UUID não vazio.
- Presença da credencial fictícia.
- Correspondência do digest SHA-256 da credencial fictícia.

A divergência em qualquer condição obrigatória impede a disponibilização do endpoint HTTP.

### 7.4 Identificação da execução HTTP

O contrato HTTP do ExecutorProbe contém as propriedades funcionais da API e informações adicionais de rastreabilidade.

| Propriedade | Finalidade |
|---|---|
| aplicacao | Identificação da aplicação |
| componente | Identificação do componente |
| status | Estado funcional |
| run | Identificador exclusivo da execução |
| scenario | Identificador do cenário |
| pid | Identificador do processo auxiliar |

O executor verifica a correspondência dessas informações com a execução corrente.

### 7.5 Evidência de inicialização do processo

O ExecutorProbe gera um arquivo testemunha identificado pelo cenário, com extensão .started, contendo o PID do processo.

O arquivo é criado antes da disponibilização do endpoint HTTP.

Essa evidência permite identificar inicializações indevidas do host, inclusive quando o processo é encerrado antes da abertura de um listener HTTP.

Nos cenários negativos do executor, a existência desse arquivo impede a aprovação.

### 7.6 Windows Job Object

O componente ExecutorJob.cs implementa o gerenciamento dos processos auxiliares mediante Windows Job Object.

Cada cenário utiliza um Job Object independente e sem nome.

A configuração JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE estabelece o encerramento dos processos associados quando o handle do Job Object é fechado.

O processo launcher deve ser associado ao Job Object antes da liberação do mecanismo de sincronização que autoriza sua execução.

Durante a homologação, são verificadas:

- Associação do launcher ao Job Object.
- Identificação dos processos responsáveis pelos listeners.
- Relação direta de parentesco entre launcher e processo dotnet.exe.
- Associação dos processos responsáveis pelos listeners ao Job Object.
- Restrição de todos os listeners encontrados ao endereço 127.0.0.1.
- Correspondência entre PID do listener, resposta HTTP e arquivo testemunha.

### 7.7 Controle de tempo e encerramento

| Operação | Limite ou intervalo |
|---|---|
| Janela de inicialização | 20 segundos |
| Intervalo de monitoramento | 250 milissegundos |
| Consulta de processo via CIM | 3 segundos |
| Requisição HTTP | 2 segundos |
| Espera pela captura de saída | 2 segundos por tarefa |
| Espera pelo encerramento do Job Object | 5 segundos |
| Espera pelo encerramento do launcher | 5 segundos |

A janela de inicialização não constitui um limite absoluto para a duração total do cenário, pois existem operações de inspeção e encerramento com limites próprios.

Falhas operacionais de inspeção ou encerramento não devem ser interpretadas como aprovação de cenários negativos.

### 7.8 Limpeza dos recursos

Ao término de cada cenário, o executor realiza o encerramento dos processos associados e verifica a disponibilidade da porta HTTP.

Ao término da matriz funcional, a estrutura temporária pertencente à execução é removida.

A limpeza não deve atingir processos externos ou diretórios que não pertençam à execução corrente.

## 8. Matriz funcional da suíte Api

### 8.1 Cenários positivos

| ID | Ambiente | Provedor | Condição | Resultado esperado |
|---|---|---|---|---|
| F01 | Development | SqlServer | Configuração válida | HTTP 200 |
| F02 | Development | PostgreSql | Configuração válida | HTTP 200 |
| F03 | Test | SqlServer | Configuração válida | HTTP 200 |
| F04 | Test | PostgreSql | Configuração válida | HTTP 200 |

Critérios complementares de aprovação:

- Contrato JSON válido.
- Uma abertura de conexão simulada.
- Descarte da conexão simulada.

### 8.2 Cenários negativos de configuração

| ID | Ambiente | Provedor | Condição inválida |
|---|---|---|---|
| F05 | Development | SqlServer | Ambiente desabilitado |
| F06 | Staging | SqlServer | Ambiente não autorizado |
| F07 | Production | SqlServer | Ambiente não autorizado |
| F08 | Unknown | SqlServer | Ambiente desconhecido |
| F09 | Development | SqlServer | Provedor Invalid |
| F10 | Development | SqlServer | Banco dsf_business_test incompatível com o ambiente |
| F11 | Development | SqlServer | Usuário dsf_dev_migrator incompatível com a aplicação |
| F12 | Development | SqlServer | UUID esperado vazio |
| F13 | Development | SqlServer | Credencial vazia |
| F14 | Development | SqlServer | Servidor invalid.invalid |
| F15 | Development | PostgreSql | Porta 5433 incompatível com a configuração esperada |

Todos os cenários desta categoria devem impedir a inicialização, registrar o diagnóstico crítico, definir o código de saída igual a 1 e apresentar zero tentativas de abertura de conexão.

### 8.3 Cenários negativos de persistência

| ID | Ambiente | Provedor | Condição |
|---|---|---|---|
| F16 | Test | SqlServer | IOException simulada durante a abertura da conexão |
| F17 | Test | PostgreSql | IOException simulada durante a abertura da conexão |

Critérios de aprovação:

- Interrupção da inicialização.
- Propagação da mesma instância da exceção simulada como exceção base.
- Exatamente uma tentativa de abertura de conexão.

### 8.4 Resultado da matriz Api

| Categoria | Cenários | Aprovados |
|---|---:|---:|
| Inicializações válidas | 4 | 4 |
| Configurações inválidas | 11 | 11 |
| Falhas simuladas de persistência | 2 | 2 |
| Total | 17 | 17 |

Resultado da homologação funcional: aprovado.

## 9. Matriz funcional da suíte Executor

### 9.1 Cenários positivos

| ID | Ambiente | Provedor | Condição |
|---|---|---|---|
| EX01 | Dev | SqlServer | Configuração válida |
| EX02 | Dev | PostgreSql | Configuração válida |
| EX03 | Test | SqlServer | Configuração válida |
| EX04 | Test | PostgreSql | Configuração válida |
| EX10 | Dev | SqlServer | Variáveis herdadas conflitantes |

Os cenários positivos devem apresentar HTTP 200, contrato funcional válido, identidade da execução confirmada, processo launcher ativo e ausência de listeners inesperados.

O cenário EX10 verifica adicionalmente a aplicação das configurações corretas diante de variáveis conflitantes herdadas pelo processo launcher.

### 9.2 Cenários negativos

| ID | Condição inválida | Diagnóstico esperado |
|---|---|---|
| EX05 | UUID esperado vazio | identidade esperada do banco |
| EX06 | Arquivo de credencial inexistente | Credencial de aplicacao nao encontrada |
| EX07 | Objeto de credencial com formato inválido | Formato de credencial invalido |
| EX08 | Usuário da credencial incompatível com o ambiente | DSF-GUARD: Credential identity mismatch. |
| EX09 | Credencial contendo somente espaços | Credencial de aplicacao vazia |

Critérios de aprovação:

- Encerramento do launcher com código diferente de zero.
- Ausência de resposta HTTP válida.
- Ausência de listeners inesperados.
- Ausência do arquivo testemunha de inicialização.
- Presença do diagnóstico esperado na saída capturada.
- Limpeza dos recursos pertencentes ao cenário.

### 9.3 Cenários complementares

| ID | Objetivo | Critério de aprovação |
|---|---|---|
| EX11 | Limpeza dos recursos | Dez verificações de limpeza aprovadas e diretório isolado removido |
| EX12 | Preservação do ambiente pai | Snapshot das variáveis de ambiente preservado |

### 9.4 Resultado da matriz Executor

| Categoria | Cenários | Aprovados |
|---|---:|---:|
| Inicializações válidas | 5 | 5 |
| Rejeições esperadas | 5 | 5 |
| Verificações complementares | 2 | 2 |
| Total | 12 | 12 |

Resultado da homologação funcional: aprovado.

### 9.5 Resultado integrado

| Suíte | Cenários | Aprovados |
|---|---:|---:|
| Api | 17 | 17 |
| Executor | 12 | 12 |
| Full | 29 | 29 |

A suíte Full representa a execução integrada das duas matrizes funcionais, não constituindo uma terceira matriz independente.

## 10. Manual de execução

### 10.1 Pré-requisitos

A execução das suítes funcionais exige:

- Sistema operacional Windows para a suíte Executor.
- PowerShell disponível mediante powershell.exe.
- SDK .NET 10 compatível com a configuração do projeto.
- Runtime .NET 10.
- Runtime ASP.NET Core 10.
- Dependências dos projetos restauradas.
- Permissão de leitura e escrita nos diretórios locais de homologação.
- Porta TCP selecionada disponível.
- Execução dos comandos a partir da raiz do repositório DSF-Business.

A baseline utilizada na homologação da ST.02.05.08 foi:

| Componente | Versão |
|---|---|
| SDK .NET | 10.0.404 |
| Runtime .NET | 10.0.15 |
| Runtime ASP.NET Core | 10.0.15 |
| Projetos integrados à solução | 12 |
| Porta HTTP utilizada | 5100 |

A instalação de versões adicionais do SDK não constitui impedimento, desde que a versão selecionada no diretório do projeto seja compatível.

### 10.2 Verificação do ambiente

Conferir a versão do SDK selecionado:

```powershell
dotnet --version
```

Conferir os SDKs instalados:

```powershell
dotnet --list-sdks
```

Conferir os runtimes instalados:

```powershell
dotnet --list-runtimes
```

Conferir os projetos integrantes da solução:

```powershell
dotnet sln DSF-Business.slnx list
```

O projeto DSF.API.Tests deve integrar a solução principal.

O projeto ExecutorProbe deve permanecer independente da solução principal.

### 10.3 Compilação da solução

```powershell
dotnet build DSF-Business.slnx --no-restore --nologo -m:1
```

Critérios de aprovação:

- Compilação concluída com sucesso.
- Zero erros.
- Zero avisos.
- Código de saída igual a zero.

### 10.4 Regressão dos testes automatizados

```powershell
dotnet test DSF-Business.slnx --no-build --no-restore --nologo -m:1
```

Baseline homologada na ST.02.05.08:

| Projeto | Testes |
|---|---:|
| DSF.Core.Domain.Tests | 82 |
| DSF.Core.Infrastructure.Tests | 174 |
| DSF.DatabaseMigrator.Tests | 6 |
| DSF.API.Tests | 17 |
| Total | 279 |

Os quantitativos representam a baseline desta etapa e poderão evoluir mediante novas implementações homologadas.

### 10.5 Execução da suíte Api

```powershell
powershell.exe -NoProfile -File `
    .\scripts\validation\Test-DsfApiStartup.ps1 `
    -Suite Api `
    -HttpPort 5100
```

Resultado esperado:

- 17 cenários aprovados.
- Nenhuma falha.
- Código de saída igual a zero.
- Geração do relatório TRX.

A suíte Api utiliza o host de testes em memória e não necessita de uma conexão real com banco de dados.

### 10.6 Compilação independente do ExecutorProbe

```powershell
dotnet build `
    .\scripts\validation\fixtures\ExecutorProbe\ExecutorProbe.csproj `
    --artifacts-path .\_local\temp\executor-probe-build `
    -m:1 `
    --nologo
```

Conferir os artefatos gerados:

```powershell
Get-ChildItem `
    .\_local\temp\executor-probe-build\bin\ExecutorProbe\debug `
    -File |
    Select-Object Name, Length
```

Artefatos necessários:

- DSF.API.dll
- DSF.API.deps.json
- DSF.API.runtimeconfig.json

O nome do assembly é DSF.API, embora o projeto seja denominado ExecutorProbe.

A compilação independente constitui uma verificação complementar da infraestrutura de homologação.

### 10.7 Verificação da disponibilidade da porta HTTP

```powershell
$port = 5100

$listeners = @(
    Get-NetTCPConnection -State Listen -ErrorAction Stop |
        Where-Object { $_.LocalPort -eq $port }
)

if ($listeners.Count -eq 0) {
    Write-Host "APROVADO: Porta $port livre."
}
else {
    $listeners |
        Select-Object LocalAddress, LocalPort, State, OwningProcess |
        Format-Table -AutoSize
}
```

Caso a porta esteja ocupada, a execução deve ser interrompida até que o conflito seja identificado.

Processos externos não devem ser encerrados automaticamente para disponibilizar a porta.

A verificação manual não substitui as verificações internas do executor.

### 10.8 Execução da suíte Executor

```powershell
powershell.exe -NoProfile -File `
    .\scripts\validation\Test-DsfApiStartup.ps1 `
    -Suite Executor `
    -HttpPort 5100
```

Resultado esperado:

- 12 cenários aprovados.
- Nenhuma falha.
- Código de saída igual a zero.
- Geração dos registros de execução.
- Encerramento dos processos auxiliares.
- Liberação da porta HTTP.
- Preservação das variáveis de ambiente do processo pai.

### 10.9 Verificação de repetibilidade

Executar novamente a suíte Executor utilizando os mesmos parâmetros.

A segunda execução deve:

- Aprovar integralmente a matriz funcional.
- Possuir identificador exclusivo.
- Preservar os relatórios anteriores.
- Encerrar os processos pertencentes à nova execução.
- Liberar a porta HTTP.
- Não depender de resíduos da execução anterior.

### 10.10 Execução da suíte Full

```powershell
powershell.exe -NoProfile -File `
    .\scripts\validation\Test-DsfApiStartup.ps1 `
    -Suite Full `
    -HttpPort 5100
```

Resultado esperado:

| Matriz | Cenários | Aprovações esperadas |
|---|---:|---:|
| Api | 17 | 17 |
| Executor | 12 | 12 |
| Total | 29 | 29 |

A aprovação da suíte Full exige a conclusão bem-sucedida de ambas as matrizes.

### 10.11 Verificação do código de saída

Imediatamente após a execução de uma suíte, consultar:

```powershell
$LASTEXITCODE
```

| Código | Interpretação operacional |
|---|---|
| 0 | Execução concluída com sucesso |
| Diferente de zero | Execução não aprovada ou falha operacional |

Os códigos de saída individuais dos cenários negativos não devem ser confundidos com o código consolidado da suíte.

Uma rejeição esperada, quando atende aos critérios do cenário, constitui aprovação funcional.

### 10.12 Localização das evidências

| Diretório | Finalidade |
|---|---|
| _local/reports | Relatórios de homologação |
| _local/logs | Registros de execução |
| _local/temp | Estruturas temporárias |
| _local/exports | Pacotes de evidências |

Padrões de identificação:

| Evidência | Nomenclatura |
|---|---|
| Relatório da suíte Api | ST020508-Startup-*.trx |
| Relatório da suíte Executor | ST020508-Executor-*.log |
| Log da suíte Executor | ST020508-Executor-*.log |
| Pacote consolidado | ST020508-H12-Consolidado-*.zip |

Os relatórios e logs de mesmo nome devem permanecer em seus respectivos diretórios.

### 10.13 Diagnóstico de ocorrências

| Ocorrência | Procedimento |
|---|---|
| SDK incorreto | Conferir o diretório de execução e a configuração do SDK |
| Falha de compilação | Analisar o diagnóstico antes de executar as suítes |
| Porta HTTP ocupada | Identificar o processo responsável |
| Timeout de inicialização | Analisar os registros do cenário e dos processos auxiliares |
| Contrato HTTP inválido | Conferir a identidade da execução e do cenário |
| Falha de inspeção | Verificar permissões e disponibilidade dos mecanismos de inspeção |
| Processo remanescente | Identificar o PID, a origem e o horário de inicialização |
| Diretório temporário remanescente | Preservar os registros e investigar a falha de limpeza |
| Código de saída diferente de zero | Analisar o relatório consolidado |
| Hash divergente | Interromper a aprovação do pacote de evidências |

Não devem ser removidas validações obrigatórias, reduzidas as restrições de segurança ou introduzidos mecanismos de fallback para contornar falhas de homologação.

## 11. Segurança e restrições operacionais

### 11.1 Isolamento da aplicação real

A infraestrutura de testes deve permanecer segregada da aplicação real.

É vedada a utilização dos artefatos do ExecutorProbe como substitutos dos binários oficiais da aplicação.

### 11.2 Credenciais

As suítes funcionais devem utilizar exclusivamente credenciais fictícias.

Credenciais, senhas e demais informações sensíveis não devem ser incluídas nos relatórios, logs ou pacotes de evidências.

### 11.3 Bancos de dados

A homologação funcional da inicialização não autoriza conexões com bancos de dados reais.

Testes de integração real deverão ser tratados em procedimento específico, mediante autorização e utilização exclusiva dos ambientes TEST apropriados.

### 11.4 Preservação dos componentes oficiais

A infraestrutura de homologação deve preservar:

- StartupConfigurationValidator.
- DatabaseStartupValidator.
- Invoke-DsfApi.ps1.
- DsfEnvironmentGuard.psm1.
- Invoke-DsfValidation.ps1.
- Migrations publicadas.

A substituição de dependências destinada à simulação deve permanecer restrita ao host de testes.

### 11.5 Preservação das evidências

Cada execução deve produzir evidências identificáveis e independentes.

Relatórios anteriores, inclusive aqueles que registram falhas históricas, não devem ser sobrescritos ou descartados para modificar o histórico da homologação.

### 11.6 Exportação de evidências

Os pacotes de evidências devem:

- Preservar a separação entre reports e logs.
- Conter somente arquivos relacionados ao escopo da homologação.
- Excluir os diretórios identity e backups.
- Ser revisados quanto à presença de informações sensíveis.
- Possuir manifesto SHA-256 quando destinados à consolidação formal.

O manifesto SHA-256 comprova a integridade dos arquivos inventariados, mas não constitui, isoladamente, comprovação de autenticidade de origem.

## 12. Registro formal da homologação

### 12.1 Identificação da homologação

- Etapa: ST.02.05.08 — Grupo 05.B.
- Data das execuções: 07/12/2026.
- Responsável pela homologação manual: Daniel Santos Ferreira.
- Pacote: ST020508-H12-Consolidado-20261207-215557.zip.

### 12.2 Baseline técnica

Mantém-se a baseline da seção 10.1. Os logs H.02 e H.05 confirmam compilação da solução e do ExecutorProbe, respectivamente, com zero erros e zero avisos.

### 12.3 Resultados consolidados

| Verificação | Resultado |
|---|---|
| Regressão H.03 | 279/279 |
| Suíte Api | 17/17 |
| Executor inicial | 12/12 |
| Executor repetido | 12/12 |
| Full | 29/29, conforme homologação manual e resultados das matrizes |

Os quatro TRX da H.03 confirmam 17, 82, 174 e 6 testes aprovados, sem falhas. Os três TRX Startup registram 17/17 cada. Os três relatórios Executor registram 12/12 cada. As execuções repetidas não aumentam a quantidade de cenários distintos.

### 12.4 Evidências de execução

| Evidência | Identificação |
|---|---|
| Build | ST020508-H02-Build-20261207-213909.log |
| Regressão | ST020508-H03-20261207-214003 (quatro TRX) |
| Build auxiliar | ST020508-H05-ExecutorProbe-20261207-214240.log |
| Executor inicial | ST020508-Executor-b5f7741ccf7d4a799a1a3b3fdbcfe9fa.log |
| Executor repetido | ST020508-Executor-cb6c69c86ed14328833e35211af96a51.log |
| Executor final | ST020508-Executor-0df516ab563c45c9b9cedd49887587a9.log |

O pacote preserva também o histórico do Bloco 04: 86/94 aprovados na execução inicial e 94/94 na posterior. Esses resultados não integram a contagem da baseline H.03.

### 12.5 Repetibilidade

| Início | Término | Aprovados |
|---|---|---:|
| 21:46:06 | 21:46:27 | 12/12 |
| 21:50:20 | 21:50:43 | 12/12 |
| 21:54:05 | 21:54:27 | 12/12 |

EX11 e EX12 foram aprovados nas três execuções, conforme os relatórios. A disponibilidade da porta após as execuções foi confirmada pelo responsável na homologação manual.

### 12.6 Integridade das evidências

O pacote contém 35 arquivos. O Manifesto-SHA256.csv inventaria os outros 34 arquivos, incluindo Resumo-Testes.csv. A recomputação dos 34 hashes sobre os arquivos do ZIP confirmou correspondência integral, sem divergências. O manifesto não inclui seu próprio hash. Essa verificação comprova consistência interna do pacote, não autenticidade independente.

## 13. Limitações e parecer técnico

### 13.1 Limites de cobertura

A suíte Api verifica a inicialização com validadores obrigatórios e dependências de conexão simuladas. A suíte Executor verifica o launcher oficial em ambiente isolado com host HTTP auxiliar. Nenhuma delas comprova conectividade real, autenticação efetiva no banco ou operações reais de persistência.

### 13.2 Restrições remanescentes

Testes reais de integração exigem procedimento separado, autorização e ambientes TEST. A conferência documental e dos relatórios não equivale à reexecução dos testes ou à auditoria integral dos fontes e do ambiente de execução.

### 13.3 Parecer técnico

Os resultados registrados, a integridade das evidências e a revisão cruzada da documentação sustentam parecer técnico favorável à homologação definitiva da ST.02.05.08 — Grupo 05.B, dentro do escopo funcional estabelecido.

O parecer técnico definitivo foi aprovado pelo responsável pela homologação em 07/12/2026, na etapa H.15.01.

As limitações de cobertura e as ressalvas documentais foram aceitas e não constituem impedimento ao encerramento formal da entrega.

A homologação de integração real permanece independente e condicionada à autorização específica.

### 13.4 Critérios de encerramento

| Etapa | Situação |
|---|---|
| H.13.06 — Registro formal da homologação | Homologada |
| H.13.07 — Revisão de consistência | Homologada |
| H.14 — Documentos de acompanhamento | Homologada |
| H.15.01 — Parecer técnico definitivo | Homologada |
| H.15.02 — Atualização das situações documentais | Homologada |
| H.15.03 — Consolidação do termo de homologação | Homologada |
| H.15.04 — Encerramento formal | Homologada |

A revisão 1.0 consolida a baseline documental definitiva da infraestrutura de homologação funcional da inicialização da API e do executor PowerShell.

A ST.02.05.08 — Grupo 05.B encontra-se homologada definitivamente em 07/12/2026.

O aceite definitivo está formalizado no [Termo de Homologação DSF-TH-ST020508-05B](../homologacao/DSF-TH-ST020508-05B.md).

O fechamento Git foi concluído e homologado em 07/12/2026, mediante procedimento independente, contemplando auditoria de segurança, commit consolidado 6f4e0fb e confirmação da sincronização com origin/develop.

A homologação da integração real permanece sujeita a procedimento independente e autorização específica, exclusivamente em ambiente TEST.

### 13.5 Evolução após a implantação do CPM

Em 08/12/2026, a homologação da correção F05 na MT.01.03 passou a baseline funcional de **279 para 281 testes distintos**. As seções 10.4 e 12 mantêm os resultados originais da ST.02.05.08. Os dois testes adicionais pertencem a Core.Infrastructure.Tests (174 → 176) e verificam, nos dois provedores, que a rejeição do ambiente desabilitado precede a verificação de uma identidade de banco inválida. Core.Domain.Tests permanece com 82, DatabaseMigrator.Tests com 6 e API.Tests com 17.

Na API, Program.cs submete a chamada ao validador real a StartupRejection.ValidateAsync. Se a validação falhar, o auxiliar define o código 1, tenta emitir o evento crítico 1001 (StartupRejected) e tenta descartar o host, inclusive quando o logger lança exceção. Cada falha secundária gera uma tentativa distinta de escrita sanitizada em stderr. A indisponibilidade desse canal também é tolerada. O auxiliar devolve a própria exceção primária e Program.cs encerra a inicialização antes da validação de persistência. O diagnóstico público identifica a categoria da causa sem incluir o objeto da exceção ou sua mensagem privada.

O host em memória isola os provedores externos de logging. F05 exige o evento e a categoria EnvironmentOptions, código 1, zero aberturas e zero consultas ao provedor de credenciais. Seus subcasos exercitam logging e descarte funcionais, falhas isoladas, falhas simultâneas e indisponibilidade do canal secundário. Conferem a identidade da causa, o conteúdo do diagnóstico e a restauração do estado global. Um processo filho isolado executa o apphost real e confirma o código de saída do sistema operacional. Esses subcasos compartilham o identificador F05 no TRX.

A suíte Api manteve 17/17, a Executor 12/12 e a Full 29/29. As dez rodadas adicionais da Api totalizaram 170/170 execuções. Os limites de cobertura e a distinção entre falha histórica e reprodução controlada estão na [ocorrência DSF-OC-00030](../banco-de-dados/DSF-OC-00030-Ocorrencia-e-Correcao-F05.md).

## 14. Histórico de revisões

| Revisão | Data | Descrição |
|---|---|---|
| 0.1 | 07/12/2026 | Consolidação inicial da arquitetura, matrizes funcionais, manual de execução e evidências de homologação. |
| 1.0 | 07/12/2026 | Revisão de consistência, compatibilidade com os documentos normativos e aprovação documental. |
| 1.1 | 08/12/2026 | Complementação F05 da MT.01.03, baseline de 281 testes e referência à DSF-OC-00030. Aguardando revisão manual. |
