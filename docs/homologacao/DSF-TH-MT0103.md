# DSF-TH-MT0103 — Termo de Homologação Técnica do Central Package Management

## 1. Identificação e controle documental

| Campo | Registro |
|---|---|
| Projeto e etapa | DSF Business Starter Kit · MT.01.03 |
| Revisão e data de referência | 1.1 · 09/12/2026 |
| Responsável técnico e autoridade de aceite | Daniel Santos Ferreira |
| Situação | H.13.06 homologada; H.14 executada e submissão confirmada em 08/12/2026. |
| Documentos de referência | [DSF-0009 — CPM](../desenvolvimento/DSF-0009-Gerenciamento-Centralizado-de-Dependencias.md), [DSF-0008 — Inicialização da API, rev. 1.1](../desenvolvimento/DSF-0008-Validacao-de-Inicializacao-da-API.md), [DSF-OC-00030 — F05, rev. 0.1](../banco-de-dados/DSF-OC-00030-Ocorrencia-e-Correcao-F05.md) |
| Precedente documental | [Termo da ST.02.05.08 — Grupo 05.B](DSF-TH-ST020508-05B.md) |

## 2. Objetivo da modernização

Estabelecer uma única fonte de versões NuGet para backend, ferramentas e testes, preservando a resolução homologada no .NET 10. A centralização prepara a revisão futura de versões e permite auditar diferenças deliberadas entre consumidores.

## 3. Escopo autorizado

A entrega abrange a raiz MSBuild, os projetos consumidores, a equivalência do grafo, o isolamento do ExecutorProbe e as validações funcionais registradas. Inclui a correção F05 autorizada durante a homologação e sua documentação. As versões dos pacotes permaneceram as mesmas. Frontend, migrations, seeds, bancos e publicação em ambiente externo permaneceram fora da entrega.

## 4. Baseline tecnológica anterior

A branch de trabalho era develop, HEAD 7b2adcf, após a baseline técnica 6f4e0fb. A solução tinha 12 projetos: sete de backend, quatro de testes e um migrador. O ExecutorProbe era um projeto auxiliar externo. O backend já usava um centralizador próprio; testes e ferramenta declaravam versões locais. A baseline era de 279 testes aprovados.

O global.json conserva o SDK 10.0.404, rollForward latestPatch e allowPrerelease false. O alvo permanece net10.0. A publicação framework-dependent continua sendo o modelo pretendido; sua execução no Azure não foi homologada.

## 5. Implementação do CPM

O Directory.Packages.props da raiz habilita ManagePackageVersionsCentrally. O antigo centralizador do backend foi removido. Dos quatro projetos de testes e do migrador foram retirados 19 atributos Version de PackageReference, preservando metadados como PrivateAssets. Foram mantidos 13 IDs de dependências diretas e quatro ajustes condicionais por MSBuildProjectName:

| Consumidor | Pacote | Padrão | Versão preservada |
|---|---|---|---|
| DSF.DatabaseMigrator | Dapper | 2.1.100 | 2.1.66 |
| DSF.DatabaseMigrator | Microsoft.Data.SqlClient | 7.1.2 | 6.1.3 |
| DSF.DatabaseMigrator | Npgsql | 10.0.4 | 10.0.0 |
| DSF.DatabaseMigrator.Tests | xunit.runner.visualstudio | 3.1.4 | 3.1.1 |

Os quatro ajustes são itens PackageVersion Update em dois grupos condicionais. Renomear esses projetos exige rever as condições. O ExecutorProbe permaneceu sem PackageReference.

## 6. Equivalência do grafo de dependências

| Indicador | Antes e depois |
|---|---:|
| Projetos da solução + auxiliar | 12 + 1 = 13 |
| Ocorrências projeto/pacote | 264 |
| IDs NuGet distintos | 73 |
| Combinações pacote/versão | 97 |
| IDs de dependências diretas | 13 |
| Divergências entre grafos | 0 |

Os arquivos MT0103-Grafo-Anterior-20261208-000929.json e MT0103-Grafo-Posterior-20261208-000929.json têm o mesmo SHA-256: `8C3CDEDA6F360334542B20C82A5E223795BDA4E169305836ED38FEFB028CAA19`. A comparação por projeto preserva o framework, as referências diretas, os pacotes transitivos, suas versões e as relações entre os nós.

## 7. Matriz de homologação até H.13.05

| Etapa | Evidência e resultado |
|---|---|
| H.01–H.04 | Preparação e conferências iniciais apresentadas em conjunto. Relatório de implementação, solução, props, diff dos consumidores e grafos sustentam a baseline, a centralização e as exceções. Esses artefatos não individualizam quatro execuções independentes. |
| H.05 | Restore da solução e do Probe e inventário de dependências. Confronto com os grafos preservados. |
| H.06 | Build da solução com zero erros e zero avisos. |
| H.07 | Regressão anterior à correção F05: quatro TRX, 279/279. |
| H.08 | Build independente do ExecutorProbe com zero erros e zero avisos. |
| H.09 | Suíte Api, ocorrência histórica, diagnóstico D07, correção D09 e complementação D1004A. D1005 a D1009 registram build, F05, regressão, Api e estabilidade independentes. |
| H.10 | Suíte Executor, 12/12. |
| H.11 | Suíte Full, 29/29. |
| H.12 | Auditoria Git com escopo aprovado, diff --check com saída zero e arquivos protegidos preservados. |
| H.13.01 | Inventário físico: 180 registros. |
| H.13.02 | Seleção de 156 evidências e geração do pacote consolidado. |
| H.13.03 | Homologação do consolidado pelo responsável. Integridade reconferida para este termo. |
| H.13.04 | Documentação do CPM em DSF-0009, revisão 0.1. |
| H.13.05 | DSF-0008 rev. 1.1 e DSF-OC-00030 rev. 0.1 homologadas pelo responsável, com as ressalvas técnicas e documentais aceitas, conforme comunicado na ordem H.13.06. |

## 8. Ocorrência F05 e correção

No TRX histórico da primeira suíte, F05 observou ExitCode 0 em vez de 1. A suíte terminou em 16/17. Na reprodução isolada D07, o Windows EventLog lançou durante LogCritical e interrompeu o tratamento antes da atribuição do código. O TRX histórico não retém a exceção interna necessária para atribuir essa causa à primeira falha.

StartupRejection preserva a instância da exceção primária, define o código 1, tenta o diagnóstico crítico e o descarte em blocos independentes. Cada falha secundária gera uma tentativa de diagnóstico sanitizado. Program encerra o fluxo antes da persistência. O teste verifica o evento 1001 StartupRejected, a categoria, o código e zero aberturas. Os subcasos cobrem falhas combinadas, canal secundário indisponível, restauração de estado e a saída do apphost real em processo filho. A ocorrência registra R01–R08 e AC01–AC05.

## 9. Resultados dos builds e testes

H.06 (solução), H.08 (Probe) e D1005 (build da correção) registraram zero erros e zero avisos de compilação.

| Projeto ou execução | Anterior | Posterior |
|---|---:|---:|
| Core.Domain.Tests | 82/82 | 82/82 |
| Core.Infrastructure.Tests | 174/174 | 176/176 |
| DatabaseMigrator.Tests | 6/6 | 6/6 |
| API.Tests | 17/17 | 17/17 |
| **Regressão distinta** | **279/279** | **281/281** |

Os dois casos adicionais verificam a precedência da rejeição de ambiente nos dois provedores. O F05 isolado passou 1/1; a suíte Api, 17/17; a Executor, 12/12; e a Full, 29/29. Full reúne as duas matrizes.

## 10. Auditoria de estabilidade

O CSV D1009 de 08/12/2026 às 11:45:43 identifica dez rodadas consecutivas e o TRX de cada uma. Os dez TRX apresentam 17/17: **10/10 rodadas e 170/170 execuções aprovadas**. F05 permanece um único caso descoberto. As repetições não aumentam a baseline de 281.

## 11. Controle de escopo Git

O relatório H.12 de 08/12/2026 às 12:00:40 registra develop em 7b2adcf, escopo aprovado e nenhuma alteração em arquivos protegidos. Os avisos de normalização CRLF/LF em três csproj coexistem com saída zero de git diff --check. Essa fotografia antecede a documentação H.13. A produção deste termo preservou as alterações locais existentes. H.14 concluída em 08/12/2026: commit `89bec10869d76b80a2f497b3f7f064d6b25974bf`, push em origin/develop, divergência 0/0 e working tree limpa, conforme relatório local MT0103-H14-Encerramento-20261208-130046.txt. Auditoria limitada ao escopo submetido; 19 caminhos autorizados, 18 arquivos contabilizados pelo Git devido à renomeação.

## 12. Integridade e rastreabilidade

| Referência local em _local/exports | SHA-256 conferido |
|---|---|
| MT0103-H1302-Consolidado-20261208-120617.zip | `26EDF7343049B519EBB74B19C1DC880B8AA5D57568C3DBA07F20375173D0490C` |
| MT0103-H1305-Documentacao-F05-Final-20261208-122654.zip | `F43111DB8570176410E02A87A17CDACC58E2C6907BE876946D8F7355BA428AAF` |

Dos 180 registros inventariados, 156 evidências foram selecionadas e 24 históricas ficaram fora do consolidado. As 156 evidências e três inventários formam os 159 registros do manifesto. O próprio manifesto completa os 160 arquivos internos. A recomputação dos tamanhos e hashes dos 159 registros encontrou zero divergências. O pacote documental F05 contém os dois documentos e o relatório, conferidos contra os arquivos locais.

## 13. Ressalvas e limitações aceitas

| ID | Estado e alcance |
|---|---|
| RT01 | Aviso VSTest sobre diretório de artefatos transferido à MT.01.07. |
| RT02 | Corrida entre HasExited e Kill analisada estaticamente; sem indução da corrida. |
| RT03 | Timeout pós-Kill implementado; caminho de timeout não induzido. |
| RT04 | Sem inventário independente de processos descendentes. |
| RT05 | Regressão final concluída e homologada, 281/281. |
| RT06 | Subcenários complementares agregados a F05 por compatibilidade com o executor. |
| RT07 | Causa histórica original inconclusiva; mecanismo comprovado na reprodução D07. |
| RT08 | Conectividade real com SQL Server e PostgreSQL fora da homologação desta etapa. |

## 14. Pendências transferidas

Atualizações efetivas de pacotes e revisão dos ajustes condicionais pertencem às etapas posteriores da modernização. A avaliação do aviso VSTest segue para MT.01.07. Integração real com os bancos e publicação no Azure dependem de autorização e homologação próprias. Daniel Santos Ferreira homologou a H.13.06 em 08/12/2026. A H.14 foi executada e a submissão confirmada em 08/12/2026. A MT.01.04 sucede esta etapa. A migração para xUnit v3 e as atualizações de versões continuam pendentes.

## 15. Critérios de aceitação

O confronto documental verificou a centralização na raiz, quatro exceções explícitas, identidade dos grafos, isolamento do Probe, resultados de compilação, regressão final de 281/281, três suítes funcionais, dez rodadas estáveis e integridade dos dois pacotes de referência. Os limites da seção 13 permanecem vigentes após o aceite da H.13.06.

## 16. Parecer técnico

O aceite técnico da H.13.06 abrange a implantação estrutural do CPM com versões preservadas, a correção F05 e as ressalvas RT01–RT08. O parecer de encerramento da H.14 foi favorável após conferência do relatório consolidado; o registro complementar integra o próximo aceite documental.

## 17. Formalização do aceite

| Campo | Registro |
|---|---|
| Responsável pela decisão | Daniel Santos Ferreira |
| Decisão manual sobre este termo | Aceito no escopo da H.13.06 |
| Data e registro do aceite | 08/12/2026, conforme homologação comunicada por Daniel Santos Ferreira na ordem MT.01.03.H.13.07 |

## 18. Histórico de revisões

| Revisão | Data | Descrição |
|---|---|---|
| 0.1 | 08/12/2026 | Emissão para revisão e aceite manual, com confronto das evidências até H.13.05. |
| 1.0 | 08/12/2026 | Formalização do aceite técnico da H.13.06; H.14 reservada à auditoria e ao encerramento definitivo. |
| 1.1 | 09/12/2026 | Registro da execução da H.14 e sincronização Git; preservado o aceite manual da H.13.06. |
