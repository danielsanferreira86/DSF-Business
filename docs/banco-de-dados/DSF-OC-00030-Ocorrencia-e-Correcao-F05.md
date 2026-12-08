# DSF-OC-00030 — Ocorrência e Correção F05 — Rejeição de Inicialização da API

## 1. Identificação e controle

| Campo | Registro |
|---|---|
| Projeto e etapa | DSF Business Starter Kit · MT.01.03 · implantação do CPM |
| Revisão e data | 0.1 · 08/12/2026 |
| Responsável pela homologação | Daniel Santos Ferreira |
| Estado | Correção homologada no escopo funcional. Documento aguardando revisão e homologação manual. |
| Documentos relacionados | [DSF-0008 — Validação de inicialização](../desenvolvimento/DSF-0008-Validacao-de-Inicializacao-da-API.md) e [DSF-0009 — Gerenciamento centralizado](../desenvolvimento/DSF-0009-Gerenciamento-Centralizado-de-Dependencias.md) |

## 2. Contexto

F05 é o caso de Development, SQL Server e ambiente explicitamente desabilitado. Deve rejeitar a configuração antes da persistência. A falha apareceu durante a homologação do CPM com SDK 10.0.404 e net10.0. A comparação dos grafos registrou zero diferenças nos 13 projetos inventariados, incluindo o ExecutorProbe. Não há evidência de que uma mudança de pacote tenha provocado a falha.

## 3. Evidências da falha original

Na primeira execução H.09, a suíte Api terminou com 16/17. O TRX 6de45eb27c034f8a9f7d5624b63ad6c6 registra F05 reprovado na então linha 97 de ApiStartupTests.cs: esperado 1, observado 0 em Environment.ExitCode. A criação do cliente já havia lançado uma exceção e o coletor já havia marcado o bloqueio. A asserção posterior de zero aberturas não foi executada nesse caso. A segunda execução e outras dez passaram. O histórico pré-correção foi de 11/12 suítes aprovadas.

## 4. Investigação e reprodução

A D07 reproduziu a mesma asserção executando somente F05. O rastreio de exceções mostrou a rejeição de EnvironmentOptions, seguida de falha do Windows EventLog em OpenForWrite e AggregateException em LogCritical. No controle com o destino EventLog filtrado apenas no processo do teste, F05 passou, incluindo zero aberturas. O processo original da homologação não havia sido instrumentado.

## 5. Diagnóstico técnico

Na reprodução, o catch registrava o bloqueio antes de descartar o host e atribuir 1 ao código de saída. A exceção do logger interrompeu essa sequência. O coletor em memória podia receber a mensagem enquanto outro provedor falhava na mesma chamada. A aceitação de qualquer exceção de CreateClient permitia chegar à asserção do código de saída. Esse mecanismo foi demonstrado na D07. O TRX histórico não contém a exceção interna necessária para atribuir a mesma causa à primeira execução.

## 6. Correção implementada

StartupRejection.cs concentra a precedência de falhas na fronteira do host. Ao capturar a rejeição, define ExitCode 1 e tenta o diagnóstico primário e o descarte em blocos independentes. Uma falha em qualquer operação produz tentativa específica de diagnóstico secundário. Se stderr também falhar, a rejeição ainda prevalece. A mensagem pública usa a categoria da causa; a instância original é devolvida a Program.cs, que retorna antes de chamar DatabaseStartupValidator. Os validadores e as regras de acesso permanecem ativos.

ApiStartupTests.cs mantém o isolamento de conexão e credenciais e substitui os destinos externos de logging no host de testes. StartupRejectionChecks.cs exercita a política sob falhas controladas e executa o apphost em processo filho. StartupConfigurationValidatorTests.cs verifica a precedência quando existem dois erros de configuração simultâneos.

## 7. Matriz R01–R08

| ID | Contrato e evidência |
|---|---|
| R01 | F05 com logger funcional observa o bloqueio por EnvironmentOptions, código 1, zero aberturas e zero consultas de credenciais. |
| R02 | Logger que lança não impede o descarte. O teste verifica a identidade da causa primária e o diagnóstico de logging. |
| R03 | Descarte que lança mantém o código 1 e gera diagnóstico próprio. |
| R04 | Falhas simultâneas geram duas tentativas distintas de diagnóstico e preservam a mesma exceção primária. |
| R05 | Evento e categoria são conferidos. Dois testes do validador verificam a razão específica do ambiente desabilitado antes da identidade de banco inválida. |
| R06 | Exceção incidental de CreateClient é insuficiente para aprovação. São exigidos também evento, causa esperada, código e contador de abertura. |
| R07 | Apphost real em processo filho com configuração Test inválida e isolada, sem credenciais reais. Verifica diagnóstico e saída 1; prazo de execução de 30 s. |
| R08 | O teste restaura Environment.ExitCode em finally; os subcasos verificam o valor restaurado. |

## 8. Complementações AC01–AC05

| ID | Verificação |
|---|---|
| AC01 | Com logging e descarte em falha, um TextWriter também indisponível registra as duas tentativas. O teste confere descarte, causa, código 1 e restauração. |
| AC02 | Quando logger e descarte funcionam, há uma chamada de cada e nenhuma escrita secundária. |
| AC03 | O provedor controlado captura os argumentos. As assertions ocorrem após o retorno do código da aplicação. |
| AC04 | O teste atua sobre o filho criado, trata término entre HasExited e Kill e limita a espera pós-Kill a cinco segundos. Falhas de limpeza são identificadas e a falha original é preservada. Aplicam-se RT02–RT04. |
| AC05 | O teste exige nível Critical, evento 1001 com nome StartupRejected, texto formatado com EnvironmentOptions e exceção nula no logger. Confere ausência do marcador privado nos diagnósticos primário e secundário. |

## 9. Homologação independente

Resultados de execuções anteriores, confrontados com o consolidado homologado na H.13.03:

| Indicador | Resultado |
|---|---:|
| Baseline anterior | 279/279 |
| Core.Domain.Tests | 82/82 |
| Core.Infrastructure.Tests | 176/176 |
| DatabaseMigrator.Tests | 6/6 |
| API.Tests | 17/17 |
| Baseline posterior | **281/281** |
| F05 isolado | 1/1 |
| Suíte Api | 17/17 |
| Suíte Executor | 12/12 |
| Suíte Full | 29/29 |
| Estabilidade da Api | 10/10 rodadas, 170/170 execuções |
| Divergências no grafo | 0 |

Os dois testes distintos adicionais são de Core.Infrastructure.Tests. F05 integra os 17 testes da API. Full reúne Api e Executor. As repetições de estabilidade não ampliam essas matrizes.

## 10. Ressalvas RT01–RT08

| ID | Alcance da conclusão |
|---|---|
| RT01 | Aviso VSTest sobre diretório de artefatos encaminhado à MT.01.07. |
| RT02 | Corrida entre HasExited e Kill analisada estaticamente. |
| RT03 | Timeout posterior a Kill não induzido. |
| RT04 | Inventário independente de processos descendentes não realizado. |
| RT05 | Regressão de 281 testes concluída e homologada. |
| RT06 | Subcenários complementares agregados a F05 no TRX. |
| RT07 | Causa exata da ocorrência histórica original inconclusiva. |
| RT08 | Conectividade real com SQL Server e PostgreSQL não homologada nesta etapa. |

## 11. Rastreabilidade das evidências

Referência física em `_local/exports/MT0103-H1302-Consolidado-20261208-120617.zip`. SHA-256 conferido: `26EDF7343049B519EBB74B19C1DC880B8AA5D57568C3DBA07F20375173D0490C`. Os nomes abaixo identificam evidências em `_local/reports` e `_local/logs`.

| Verificação | Evidência |
|---|---|
| Falha original | ST020508-Startup-6de45eb27c034f8a9f7d5624b63ad6c6.trx |
| Reprodução e controle | MT0103-H09-D07-Diagnostico-F05-20261208-010241.md e rastreios D07-all e D07-controle |
| Implementação e complementação | MT0103-H09-D09-Correcao-F05-20261208-102302.md e MT0103-H09-D1004A-Complementacao-Testes-20261208-111517.md |
| Regressões | H07-20261208-004807 e H09-D1007-20261208-114127, quatro TRX e Resumo-Regressao.csv por execução |
| F05 e Api independentes | MT0103-H09-D1006-F05-20261208-113948.trx e MT0103-H09-D1008-SuiteApi-20261208-114316.log |
| Estabilidade pós-correção | MT0103-H09-D1009-20261208-114543-Estabilidade.csv, dez TRX referenciados e logs R01–R10 |
| Executor e Full | MT0103-H10-Executor-20261208-115430.log e MT0103-H11-Full-20261208-115711.log |
| Grafo CPM | MT0103-Comparacao-Grafos-20261208-000929.json |

## 12. Conclusão e histórico de revisões

A correção funcional homologada preserva a rejeição mesmo diante de falhas secundárias. A homologação anterior do Grupo 05.B e suas evidências permanecem válidas em seu escopo. A presente consolidação aguarda revisão documental independente.

| Revisão | Data | Descrição |
|---|---|---|
| 0.1 | 08/12/2026 | Registro inicial da ocorrência, reprodução, correção, homologação funcional e ressalvas. |
