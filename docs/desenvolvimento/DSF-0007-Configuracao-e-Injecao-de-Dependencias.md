# DSF-0007 — Configuração e Injeção de Dependências

| Identificação | Informação |
|---|---|
| Projeto | DSF Business Starter Kit |
| Etapa | ST.02.04 |
| Revisão | 1.0 |
| Data | 07/12/2026 |
| Autor | Daniel Santos Ferreira |
| Situação | Homologado no escopo da etapa |

## 1. Objetivo

Estabelecer a infraestrutura fundamental de configuração, gerenciamento seguro de credenciais, injeção de dependências e validação obrigatória na inicialização do backend do DSF Business.

## 2. Princípios arquiteturais

- Separação entre configurações técnicas, credenciais, parâmetros estruturais e parâmetros operacionais.
- Independência do backend em relação ao sistema operacional.
- Suporte equivalente a SQL Server e PostgreSQL.
- Injeção de dependências organizada por camada.
- Proteção Fail Closed.
- Ausência de credenciais nos fontes, arquivos appsettings e repositório Git.
- Preservação das políticas de isolamento estabelecidas na ST.01.

## 3. Ambientes

| Ambiente ASP.NET Core | Ambiente DSF | Banco | Disponibilidade |
|---|---|---|---|
| Development | DEV | dsf_business_dev | Mediante configuração explícita |
| Test | TEST | dsf_business_test | Mediante configuração explícita |
| Staging | HML | dsf_business_hml | Bloqueado |
| Production | PROD | dsf_business | Bloqueado |

Os ambientes permanecem desabilitados por padrão.

A habilitação da aplicação exige configurações válidas, identidade esperada do ambiente e credencial técnica compatível.

## 4. Configurações tipadas

A infraestrutura utiliza o padrão Options do .NET.

### 4.1 DatabaseOptions

Responsável pela configuração técnica do destino de persistência:

- Provedor.
- Servidor.
- Porta.
- Nome do banco.
- Usuário técnico.
- Identidade esperada do ambiente.
- Timeouts.

Não armazena senhas ou strings de conexão completas.

### 4.2 EnvironmentOptions

Responsável pela identificação e habilitação explícita do ambiente.

### 4.3 DatabaseTimeoutOptions

Define os limites de tempo para conexão e execução de comandos.

Valores iniciais:

- Conexão: 15 segundos.
- Comando: 30 segundos.

### 4.4 Validadores

- DatabaseOptionsValidator.
- EnvironmentOptionsValidator.
- StartupConfigurationValidator.

As configurações inválidas devem impedir a disponibilização da aplicação.

## 5. Gerenciamento seguro de credenciais

A aplicação utiliza o contrato IDatabaseCredentialProvider e a implementação EnvironmentDatabaseCredentialProvider.

O executor PowerShell Invoke-DsfApi.ps1 é responsável pela recuperação das credenciais locais protegidas pelo DPAPI.

A senha é disponibilizada à aplicação por meio da variável de ambiente DSF_DATABASE_PASSWORD, no processo filho.

O backend não possui dependência direta do DPAPI, preservando sua capacidade de execução multiplataforma.

O mecanismo DPAPI destina-se aos ambientes locais DEV e TEST. A estratégia definitiva de gerenciamento de segredos para HML e PROD deverá ser definida antes da habilitação desses ambientes.

## 6. Environment Guard

O módulo DsfEnvironmentGuard.psm1 permanece preservado.

O executor utiliza as políticas existentes para validar o ambiente, o destino e a identidade técnica autorizada.

A aplicação não deve utilizar credenciais administrativas ou destinadas ao migrador de banco de dados.

## 7. Injeção de dependências

Cada camada possui seu próprio registrador:

| Camada | Método |
|---|---|
| Core.Application | AddCoreApplication |
| Core.Infrastructure | AddCoreInfrastructure |
| Business.Application | AddBusinessApplication |
| Business.Infrastructure | AddBusinessInfrastructure |

O Program.cs constitui a raiz de composição da aplicação.

A camada Domain permanece independente do contêiner de injeção de dependências.

Os registradores atuais não estabelecem conexões com os bancos.

## 8. Validação na inicialização

A inicialização deve ser interrompida quando forem identificadas configurações ou credenciais inválidas.

A proteção abrange:

- Ambiente desconhecido ou desabilitado.
- Ambientes ainda não autorizados.
- Provedor inválido.
- Divergência entre ambiente e destino.
- Servidor ou porta incompatível.
- Identidade técnica não autorizada.
- Identidade esperada do ambiente vazia.
- Credencial ausente ou inválida.
- Timeouts inválidos.

A API deve retornar código de saída 1 quando a validação de inicialização for rejeitada, sem disponibilizar seus endpoints HTTP.

As mensagens externas não devem expor credenciais ou detalhes sensíveis.

## 9. Dependências NuGet

O backend utiliza gerenciamento centralizado de versões.

As seguintes dependências foram atualizadas para a versão 10.0.15:

- Microsoft.Extensions.Options.
- Microsoft.Extensions.DependencyInjection.Abstractions.
- Microsoft.Extensions.Configuration.Abstractions.
- Microsoft.Extensions.Options.ConfigurationExtensions.

A auditoria executada durante a homologação não identificou pacotes vulneráveis nas fontes consultadas.

As dependências preteridas identificadas permanecem registradas no backlog técnico.

## 10. Homologação automatizada

### 10.1 Testes .NET

| Projeto | Aprovados |
|---|---:|
| DSF.DatabaseMigrator.Tests | 6 |
| DSF.Core.Domain.Tests | 82 |
| DSF.Core.Infrastructure.Tests | 80 |
| Total | 168 |

### 10.2 Novos testes de infraestrutura

| Componente | Aprovados |
|---|---:|
| DatabaseOptionsValidator | 22 |
| EnvironmentOptionsValidator | 13 |
| EnvironmentDatabaseCredentialProvider | 7 |
| StartupConfigurationValidator | 29 |
| Dependency Injection | 9 |
| Total | 80 |

### 10.3 Homologação funcional

- API: 15/15 cenários aprovados.
- Executor PowerShell: 12/12 cenários aprovados.
- Total de cenários funcionais: 27/27.
- Total consolidado de verificações: 195/195.

As quatro combinações autorizadas de ambiente e provedor foram homologadas com credenciais e identidades de ambiente simuladas.

A homologação do executor utilizou credenciais fictícias protegidas pelo DPAPI em um diretório temporário isolado.

## 11. Rotinas de homologação

Arquivos:

- scripts/validation/Test-DsfApiStartup.ps1
- scripts/validation/Test-DsfApiExecutor.ps1

Suítes disponíveis:

- Api: 15 cenários.
- Executor: 12 cenários.
- Full: execução das duas matrizes.

Os relatórios são armazenados em _local/reports, fora do controle de versão.

## 12. Ocorrências e correções

### 12.1 Compilação R01

Identificados 26 erros, incluindo uma chave excedente no arquivo DatabaseCredentialException.cs.

### 12.2 Compilação R02

Identificados 25 erros relacionados à ausência de referências no projeto DSF.Core.Infrastructure.Tests.

### 12.3 Compilação R03

Referências corrigidas e restore seletivo realizado.

Resultado: onze projetos compilados, zero erros e zero avisos.

### 12.4 Homologação do executor R01

Onze dos doze cenários foram aprovados.

O cenário EX08 apresentou divergência entre a expressão regular do teste e a mensagem original do Environment Guard.

### 12.5 Homologação do executor R02

Critério de validação corrigido para exigir a mensagem específica:

DSF-GUARD: Credential identity mismatch.

Resultado confirmado: doze cenários aprovados.

O executor oficial e o Environment Guard permaneceram inalterados durante essa correção.

## 13. Limitações e atividades futuras

A homologação desta etapa não contempla:

- Conexões reais com SQL Server ou PostgreSQL.
- Autenticação perante os bancos.
- Verificação da identidade persistente do ambiente.
- Gerenciamento de conexões e transações.
- Gerenciamento definitivo de segredos para HML e PROD.
- Comprovação de eliminação física de segredos da memória.
- Monitoramento independente de tráfego de rede.
- Homologação comercial ou autorização de produção.

As conexões reais e a validação da identidade persistente serão tratadas na ST.02.05.

## 14. Encerramento

A ST.02.04 encontra-se tecnicamente homologada dentro de seu escopo.

A infraestrutura de configuração, injeção de dependências e validação de inicialização está preparada para receber os componentes de persistência multibanco.

Próxima etapa: ST.02.05 — Infraestrutura de Persistência Multibanco.

## 15. Documentação complementar

A infraestrutura de homologação funcional isolada da inicialização da API e do executor PowerShell, desenvolvida na ST.02.05.08 — Grupo 05.B, encontra-se documentada no DSF-0008 — Validação de Inicialização da API.

Os resultados e quantitativos registrados neste documento permanecem como baseline histórica da ST.02.04, não sendo substituídos pelos resultados das etapas posteriores.
