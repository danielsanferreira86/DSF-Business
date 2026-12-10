# Backlog técnico da fundação de dados

## Estado vigente — MI00025 (10/12/2026)

Esta seção prevalece sobre os estados históricos abaixo.

### Baseline e aceite técnico — DSF-OC-00017

MI00025 aplicada exclusivamente em SQL Server TEST e PostgreSQL TEST. Conforme evidências da ordem: TS113–TS122, 20/20 execuções aprovadas com rollback e sem resíduos detectados; regressão .NET com cobertura 345/345 (API 17, Domain 146, Infrastructure 176, Migrator 6); auditoria estrutural com seeds sem divergências reportadas, 245 FKs e 287 mapeamentos por provedor. Preservação reportada dos 29 registros históricos anteriores por provedor. Conferência pré-staging: 58 checksums anteriores preservados e 60 atuais compatíveis com o manifesto, conforme conferência registrada. Verificação dos bytes staged e auditoria de segurança ainda pendentes. Não implica homologação de produção.

- PT.007 encerrada no escopo do contrato nominal de OrigemAuditoria (DA-PT007.01); valores 1–8 permanentes. Integração às futuras escritas permanece requisito funcional; produtor, origem e ator distintos.
- PT.003 aberta: cinco códigos cadastrais com formato ASCII e prefixo reservado DSF_, quatro limites de 1–50 e unidade de medida 1–10; CodigoCatalogo disponível, integração às escritas pendente. Índices preservados; divergência de unicidade por caixa permanece condicionante. Dois CHECKs de histórico reforçados (categorias MI/SE/MT/VD, cinco dígitos não todos zero, SHA-256 hexadecimal ASCII minúsculo).
- Documentos: preservar texto e zeros à esquerda em toda a cadeia; rejeitar controles na entrada e definir normalização por tipo e emissor. Três estratégias de unicidade preservadas; tabuladores internos e formas Unicode composta/decomposta permanecem condicionantes. Eventual chave canônica depende de análise de colisões e autorização específica.
- Geografia: MI00024 preservada; aceite físico limitado ao contrato comprovado. Validação antes da persistência, catálogos ISO/IBGE e vínculos comerciais ficam para implementação funcional. Mantida a ressalva sobre a evidência final SQL Server do TS112 não revisada independentemente.
- PT.004 aberta, próxima ordem específica: política por entidade, produtor, ator, campos protegidos, rollback e deduplicação. Demais pendências anteriores preservadas; Azure adiado até interface apresentável.

Aceite técnico condicionado da DSF-OC-00017.06/.07 aprovado por Daniel em 10/12/2026. A publicação Git ainda não foi homologada. Evidências: pacote DSF-OC-00017-20261210T115037Z.zip; matriz das 13 disposições. Não repetir testes sem alteração relevante ou necessidade justificada.

## Estado histórico — MI00024 (09/12/2026)

Registro histórico, sucedido pelo estado vigente MI00025.

Baseline MI00024 em TEST (SQL Server e PostgreSQL): 24 migrations e cinco seeds por provedor; 58/58 checksums e filtros Git conferidos na auditoria pré-commit. MI00001–MI00022 e seeds históricos preservados. Regressão .NET: 330/330 (API 17, Domain 131, Infrastructure 176, Migrator 6). Não implica homologação de produção.

MI00023: códigos de perfil de 1 a 50 caracteres ASCII (A–Z, a–z, 0–9, sublinhado); prefixo DSF_ reservado sem distinção de caixa ASCII para personalizados, prefixo canônico nos nativos protegidos. Descrições Unicode preservadas. TS110/TS111 aprovados em TEST. Preservar unicidade existente; diferença de caixa do sufixo nativo global registrada, sem ampliar o aceite para outras collations.

MI00024: país e país da cidade armazenados com dois caracteres ASCII maiúsculos; cidade brasileira exige estado. Validador de domínio com 31 casos adicionais. TS112 PostgreSQL aprovado; SQL Server aprovado conforme confirmação local após reorganização das fixtures negativas antes das positivas, sem alterar migration. Evidência JSON final do SQL Server ainda não revisada independentemente. CHECK não garante rejeição de toda entrada bruta antes de conversão/truncamento; validação de entrada no backend e integração do validador ao fluxo de gravação permanecem necessárias. Catálogo ISO oficial e IBGE ficam para os cadastros funcionais.

Inventário MI00024 conforme, zero diferenças estruturais; 245 relacionamentos FK e 287 mapeamentos de colunas por provedor, cobertura completa. 638 comparações equivalentes e 37 encaminhadas à revisão manual. PT.003 permanece aberta. PT.007: TS109 e mapeamento nominal 1–8 validados; aceite formal da adoção do enum na persistência ainda não registrado. PT.004 permanece aberta: política por entidade, produtor único, ator, campos protegidos, rollback e deduplicação. MT.01 encerrada no escopo autorizado; Azure adiado até interface apresentável. PT.001, PT.002, PT.005, PT.006, PT.010, TM08 isolado e revisão comercial SNI preservados; TM04 condicionado à política de bloqueio.


Baseline de trabalho: MI00022. A ST.01 recebeu homologação técnica condicionada. Os itens abaixo permanecem abertos na pausa da Ordem 05.03.

| Pendência | Critério para encerramento |
|---|---|
| Instalação limpa | Em destinos TEST descartáveis previamente autorizados para ambos os provedores, partir de bancos vazios, aplicar o manifesto e os seeds e verificar identidade, estrutura, histórico e ausência de resíduos. Ensaiar também a atualização em cópia descartável. |
| Backup e recuperação | Gerar backup autorizado, restaurar em destino descartável separado, reconciliar a identidade e conferir dados, histórico e regressão, preservando os TEST existentes. |
| Equivalência semântica condicionada | Decidir a política de caixa, acentos, Unicode e caracteres de controle aplicável às 12 comparações condicionadas entre as 35 classificadas. Validar os limites nos dois provedores e registrar a decisão por objeto. |
| Auditoria direta das entidades | A partir do inventário das 68 tabelas, definir as alterações diretas monitoradas, o produtor de cada evento, a atribuição do ator e os campos protegidos. Verificar cobertura, rollback e ausência de eventos duplicados. |
| Desempenho com dados representativos | Medir latência, vazão, planos e esperas com cardinalidade, distribuição e concorrência representativas, incluindo a contenção entre módulos, capacidades e parâmetros. |
| Auditoria física final | Na retomada autorizada, confrontar o estado a versionar com o manifesto, os inventários e os pacotes preservados. Registrar as diferenças desde a coleta da Ordem 05.02 e submeter o resultado ao responsável. |

Os [contratos da MI00022](../banco-de-dados/MI00022-Encerramento-ST01.md) descrevem as responsabilidades do banco e do futuro backend. O relatório local `_local/reports/DSF-Encerramento-ST01.md` reúne as evidências da última regressão.

### Conferência semântica das enumerações de auditoria

- **Origem:** ST.02.03.03.
- **Componente:** DSF.Core.Domain.
- **Situação:** Registro anterior à rodada PT.007 abaixo.
- **Descrição:** Os códigos numéricos de OrigemAuditoria foram conferidos quanto aos valores aceitos pelas constraints dos dois provedores. A associação nominal dos códigos ainda necessita de confirmação.
- **Ação necessária:** Conferir as migrations, documentação arquitetural e mecanismos de contexto transacional de auditoria, incluindo a MI00020.
- **Critério de aceite:** Correspondência nominal e numérica confirmada entre C#, SQL Server e PostgreSQL, com testes específicos.
- **Restrição:** Não utilizar a enumeração OrigemAuditoria na persistência de eventos antes da homologação semântica.

## Dependências preteridas identificadas na ST.02.04.07

**Data:** 07/12/2026  
**Situação:** Registro histórico. PT.008 encerrada na MT.01.08 e revisão do Migrator resolvida na MT.01.05.

### Migração para xUnit v3

- Prioridade: Baixa.
- Baseline histórica: xUnit 2.9.3. Situação atual: xunit.v3.mtp-off 4.0.4, runner 4.0.2, PT.008 encerrada.
- Motivo: Pacotes classificados como Legacy pelo NuGet.
- Ação concluída: migração dos projetos de testes para xUnit v3 com regressão consolidada. A baseline original da ST.02.04.07 contemplava três projetos de testes. Após a ST.02.05.08, o escopo passa a contemplar quatro projetos, incluindo DSF.API.Tests.

### Revisão das dependências do DatabaseMigrator

- Prioridade: Alta.
- Dependência direta histórica: Microsoft.Data.SqlClient 6.1.3.
- Dependência transitiva histórica: Azure.Identity 1.14.2 — Other.
- Dependência transitiva histórica: Microsoft.Identity.Client 4.73.1 — CriticalBugs.
- Ação: Investigar versões substitutas, compatibilidade e impactos sobre o DatabaseMigrator.
- Critério de encerramento: Revisão das dependências, auditoria de segurança e homologação dos componentes afetados.

### Evidência da auditoria

A consulta NuGet de vulnerabilidades, incluindo dependências transitivas, não identificou pacotes vulneráveis nos onze projetos da solução, considerando as fontes disponíveis na data da execução.

As dependências atuais foram temporariamente preservadas para evitar alterações não planejadas nos componentes anteriormente homologados.

## ST.02.05.08 — Homologação funcional da inicialização da API

**Data:** 07/12/2026  
**Grupo:** 05.B  
**Situação:** Homologada definitivamente em 07/12/2026, dentro do escopo funcional da ST.02.05.08 — Grupo 05.B.

### Entregas consolidadas

- Projeto DSF.API.Tests integrado à solução.
- Homologação funcional da inicialização da API com dependências simuladas.
- ExecutorProbe independente da solução principal.
- Isolamento dos processos auxiliares mediante Windows Job Object.
- Suítes Api, Executor e Full.
- Preservação dos validadores obrigatórios e da proteção Fail Closed.
- Documentação DSF-0008 consolidada na revisão 1.0.

### Baseline de homologação

| Indicador | Resultado |
|---|---:|
| Projetos da solução | 12 |
| Testes automatizados .NET | 279/279 |
| Suíte Api | 17/17 |
| Suíte Executor | 12/12 |
| Repetibilidade Executor | 12/12 |
| Suíte Full | 29/29 |

Os resultados das suítes não devem ser somados indiscriminadamente à regressão .NET, pois existem cenários executados em mais de uma modalidade.

### Integração real da inicialização da API

- **Situação:** Pendente de autorização específica.
- **Escopo:** Validação da inicialização da API com conexões reais aos provedores SQL Server e PostgreSQL.
- **Restrição:** Utilização exclusiva de ambientes TEST previamente autorizados.
- **Critério de aceite:** Comprovar a inicialização, a identidade do ambiente, a abertura efetiva da conexão e o comportamento de rejeição diante de falhas reais de conectividade.
- **Observação:** A homologação funcional isolada da ST.02.05.08 não substitui a homologação de integração real.

### Evidências e documentação

- Documento: [DSF-0008 — Validação de Inicialização da API](DSF-0008-Validacao-de-Inicializacao-da-API.md).
- Pacote local: `_local/exports/ST020508-H12-Consolidado-20261207-215557.zip`.

### Encerramento

- Etapas H.01 a H.15 integralmente homologadas.
- Parecer técnico definitivo aprovado.
- Documentação técnica e documentos de acompanhamento homologados.
- Aceite definitivo formalizado em 07/12/2026.
- [Termo de Homologação DSF-TH-ST020508-05B](../homologacao/DSF-TH-ST020508-05B.md).
- Integração real da inicialização da API pendente de autorização específica.
- Fechamento Git homologado em 07/12/2026, com commit 6f4e0fb e sincronização remota confirmada.

## MT.01.03 — Situação após a H.13.06 (08/12/2026)

O responsável homologou a H.13.06. H.14 concluída em 08/12/2026: commit `89bec10869d76b80a2f497b3f7f064d6b25974bf`, push em origin/develop, divergência 0/0 e working tree limpa, conforme relatório local MT0103-H14-Encerramento-20261208-130046.txt. [DSF-TH-MT0103, revisão 1.1](../homologacao/DSF-TH-MT0103.md)

| Pendência ou ressalva | Situação preservada |
|---|---|
| Atualizações NuGet e xUnit v3 | A centralização manteve os grafos equivalentes. A atualização efetiva das versões, a revisão das exceções por consumidor e a migração para xUnit v3 permanecem para etapas posteriores. |
| RT01 | Encerrada em MT.01.07 por não reprodução nas condições homologadas; reabrir se recorrente. |
| RT02–RT04 | Corrida entre HasExited e Kill analisada estaticamente; timeout pós-Kill não induzido; inventário independente de descendentes não realizado. |
| RT05–RT06 | Regressão homologada de 281/281, anteriormente 279/279. Os subcasos complementares continuam agregados a F05. |
| RT07 | Causa exata da falha histórica original inconclusiva. O mecanismo de falha do EventLog foi demonstrado na reprodução controlada. |
| RT08 e Azure | Conectividade real com os bancos e publicação framework-dependent no Azure permanecem sujeitas a homologações próprias. |

A suíte Api registrou 17/17, a Executor 12/12 e a Full 29/29. A estabilidade somou 170/170 execuções em dez rodadas. Esses resultados e as ressalvas aceitas estão vinculados à [DSF-OC-00030](../banco-de-dados/DSF-OC-00030-Ocorrencia-e-Correcao-F05.md).

## MT.01.04 — Uniformização do Dapper (09/12/2026)

Dapper 2.1.100 uniformizado no backend e DatabaseMigrator; restore e build aprovados, 281/281 testes, Full 29/29 e seis cenários do Migrator em TEST (TM11, TM12 e preservação do histórico em cada provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas pelas fontes disponíveis. Aplicação de migrations e rollback adicional não homologados nesta rodada; integração real da API e Azure permanecem pendentes.

Encerrada definitivamente em 09/12/2026 por Daniel Santos Ferreira; auditoria de segurança aprovada, commit `62f413ae369e150b5278672a9296226de84b2bc3`, push em origin/develop confirmado, divergência 0/0 e working tree limpa. Evidência local: `MT0104-Encerramento-20261209-110606.txt`. [DSF-TH-MT0104](../homologacao/DSF-TH-MT0104.md).

## MT.01.05 — Modernização do SqlClient e Cryptography (09/12/2026)

SqlClient e SNI.runtime uniformizados em 8.0.0 e Cryptography.Pkcs em 10.0.15 nos dois projetos consumidores analisados. Removida a exceção SqlClient 6.1.3 do Migrator. Dapper 2.1.100, Npgsql (backend 10.0.4 e Migrator 10.0.0), SDK 10.0.404 e net10.0 preservados. Somente Directory.Packages.props foi alterado na implementação; migrations e fontes preservados.

Restore e build com ExitCode 0 e zero avisos técnicos detectados; auditoria NuGet em 12 projetos com zero vulnerabilidades reportadas; regressão 281/281, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico em cada provedor). Não somar suítes sobrepostas como testes distintos.

Azure.Identity, Azure.Core, Microsoft.Identity.Client, Microsoft.Identity.Client.Extensions.Msal, Microsoft.IdentityModel.JsonWebTokens, Microsoft.IdentityModel.Protocols.OpenIdConnect e Microsoft.IdentityModel.Tokens estão ausentes nos dois grafos analisados. PT009 encerrada formalmente no escopo homologado em 09/12/2026.

A comparação integral dos grafos anterior e atual não foi realizada. A ausência dos sete pacotes não foi verificada em todos os projetos. A auditoria NuGet não substitui a auditoria de licenças e descontinuação da MT.01.09. A Suite Full é isolada e não comprova conectividade real da API, certificados, comportamento de timeouts ou pool em produção. O Migrator utiliza TrustServerCertificate=true, diferentemente do backend. TM08 (migration adicional bem-sucedida) permanece pendente em instância isolada; RepeatBaseline e TM04 (senha incorreta) não solicitados. Aplicação adicional e rollback reservados à MT.01.11. Azure e RT01–RT08 permanecem conforme seus registros. O relatório funcional contém codificação mista, mas os identificadores e resultados são legíveis; não houve repetição por esse motivo. Evidências individuais TRX/JSON não foram inspecionadas independentemente nesta revisão.

[DSF-TH-MT0105](../homologacao/DSF-TH-MT0105.md). Encerrada definitivamente em 09/12/2026 por Daniel Santos Ferreira; auditoria pré-publicação aprovada, commit `474734fae881fd08839aff11fb2559968b82fdf0`, push em origin/develop confirmado, divergência 0/0 e working tree limpa. PT009 encerrada no escopo homologado. Evidência local: relatório local de encerramento MT0105.


## CU.001 — Primeiro MVP comercial (09/12/2026)

Planejamento aprovado por Daniel Santos Ferreira; implementação não iniciada. [Especificação](../casos-de-uso/DSF-CU-0001-Gestao-Comercial-Simplificada.md), [matriz de aderência](../casos-de-uso/DSF-CU-0001-Matriz-de-Aderencia.md) e [plano MVP.01](../casos-de-uso/DSF-CU-0001-Plano-de-Entregas.md). Gestão simplificada de dois negócios sob um CNPJ, com regime de caixa e visão individual e consolidada. Preservar roadmap, MI00022 e homologações; retomada da MT.01.06.05 após o fechamento documental de CU.001 (registro histórico). Prioridades e dependências constam no plano; nenhuma pendência cancelada.

## MT.01.06 — Npgsql e Microsoft.Extensions (09/12/2026)

Npgsql uniformizado em 11.0.0 nos sete projetos consumidores (duas referências diretas e cinco transitivas). Removida a exceção 10.0.0 do Migrator. Microsoft.Extensions.Options, DependencyInjection.Abstractions, Configuration.Abstractions e Options.ConfigurationExtensions atualizados para 11.0.0 no CPM. Removidas somente a configuração explícita Multiplexing=false e sua asserção correspondente; pooling convencional preservado. SDK 10.0.404 e net10.0 mantidos.

Grafo dos 12 projetos: 207 → 230 ocorrências, 59 → 60 pacotes distintos, 61 → 63 combinações pacote/versão; 37 atualizações, 23 adições, nenhuma remoção ou mudança de categoria. DiagnosticSource 11.0.0 é o único novo pacote distinto. Versões mistas Microsoft.Extensions 10.0.15/11.0.0 aceitas sem pinagem adicional.

Restore e build controlado aprovados sem erros ou avisos; 281/281 testes .NET, Full 29/29 (Api 17/17 e Executor 12/12), Migrator TEST 6/6 (TM11, TM12 e histórico por provedor). Auditoria NuGet: 12 projetos, zero vulnerabilidades reportadas. Não somar verificações sobrepostas como testes únicos.

Integração real da API (PT.010), TM08 em instância isolada, regressão multibanco ampliada, auditoria de licenças e publicação framework-dependent com runtime .NET 10/Azure permanecem pendentes. MT.01.06 encerrada em 09/12/2026 no commit `2b59132f25aa71472aeb99d74f40dd426d64bb26` (develop), conforme aceite anterior.

[DSF-TH-MT0106](../homologacao/DSF-TH-MT0106.md). Próxima etapa após encerramento: MT.01.07 — infraestrutura de testes; MT.01.08 — xUnit v3. Nenhuma pendência anterior cancelada.

## MT.01.07 — Infraestrutura de testes (09/12/2026)

Microsoft.NET.Test.Sdk 18.13.0 e coverlet.collector 10.1.1 nos quatro projetos de testes; TestHost, ObjectModel e Microsoft.CodeCoverage 18.13.0 transitivos. SDK 10.0.404, net10.0, VSTest, xUnit 2.9.3 e runners preservados. Restore e build 12/12, regressão 281/281, quatro TRX e quatro Cobertura únicos, integridade pós-instrumentação 24/24, Full 29/29 e Migrator TEST 6/6. RT01 encerrada por não reprodução, sem causa histórica conclusiva; reabrir se recorrente. Auditoria NuGet sem vulnerabilidades reportadas; auditoria ampliada e publicação Azure pendentes.

| Projeto de testes | Linhas | Ramificações |
|---|---:|---:|
| API.Tests | 346/802 (43,14%) | 65/148 (43,92%) |
| Core.Domain.Tests | 99/103 (96,12%) | 13/14 (92,86%) |
| Core.Infrastructure.Tests | 591/723 (81,74%) | 125/144 (86,81%) |
| DatabaseMigrator.Tests | 49/325 (15,08%) | 35/232 (15,09%) |

Sem meta mínima ou média global; módulos sobrepostos e processos externos parcialmente cobertos. Próxima etapa MT.01.08 (xUnit v3). Demais pendências preservadas. [Termo](../homologacao/DSF-TH-MT0107.md).

## MT.01.08 — xUnit v3 (09/12/2026)

PT.008 encerrada no escopo técnico. Os quatro projetos usam xunit.v3.mtp-off 4.0.4 e runner 4.0.2 em VSTest. A baseline preserva 281 testes. Termo de referência: DSF-TH-MT0108.

### Estado consolidado MT.01.13

Restore e build aprovados; 281/281 testes com cobertura e Full 29/29. O Migrator confirmou 15/15 verificações em cada provedor TEST, com rollback e histórico preservado. A MT.01.12 fica adiada até existir uma interface visual apresentável; o encerramento geral aguarda homologação humana.

Pendências: TM08 com Apply bem-sucedido em instância TEST descartável, PT.010, termos comerciais do SNI e retomada da publicação após a interface visual. TM04 com senha incorreta depende de avaliação da política de bloqueio. [Termo consolidado](../homologacao/DSF-TH-MT0113.md).

## Rodada consolidada de 09/12/2026

- PT.007 candidata à homologação. O mapeamento nominal dos oito códigos foi confrontado com os modelos e validado nos testes de domínio e persistência. A gravação pelo enum depende do aceite.
- PT.003 aberta. A política Unicode do prefixo de perfil requer decisão. As três estratégias documentais rejeitam o espaço final com diagnósticos diferentes quando há colisão.
- PT.004 aberta. O inventário foi reconciliado e as proteções de contexto, evento e detalhe foram exercitadas. Falta aprovar a política por entidade e verificar os produtores e a deduplicação por operação.

[Resultados, matriz nominal e limites dos ensaios](../banco-de-dados/PT007-PT003-PT004-Saneamento.md)
